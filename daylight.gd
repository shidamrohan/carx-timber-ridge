extends RefCounted

var headlights := Node3D.new()
var sun := DirectionalLight3D.new()
var sky := ShaderMaterial.new()

func install(game):
	var env := Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	sky.shader=preload("res://highland_sky.gdshader")
	var clouds := NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.frequency=.021
	noise.fractal_octaves=5
	clouds.width=512
	clouds.height=512
	clouds.noise=noise
	clouds.seamless=true
	sky.set_shader_parameter("cloud_field",clouds)
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cadbf0")
	env.ambient_light_energy=.46
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_density=.00125
	env.fog_sky_affect=.09
	env.fog_light_color=Color("b8c5cf")
	env.fog_sun_scatter=.19
	game.cam.environment=env
	game.get_world_3d().environment=env
	game.cam.near=.2
	game.cam.far=6500
	game.add_child(game.cam)
	sun.rotation_degrees=Vector3(-17,73,0)
	sky.set_shader_parameter("sun_dir",sun.basis.z)
	sun.light_color=Color("ffe0b4")
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance=230
	sun.directional_shadow_split_1=.07
	sun.directional_shadow_split_2=.20
	sun.directional_shadow_split_3=.48
	sun.directional_shadow_blend_splits=true
	sun.shadow_bias=.035
	sun.shadow_normal_bias=.73
	sun.shadow_blur=1.35
	game.add_child(sun)
	weather(false)
	game.truck.add_child(headlights)
	for side in [-1.,1.]:
		var lamp := SpotLight3D.new()
		headlights.add_child(lamp)
		lamp.position=Vector3(side*.55,.622,-2.27)
		lamp.rotation_degrees=Vector3(-3.,-side*4.,0)
		lamp.spot_range=40.
		lamp.spot_angle=22.
		lamp.light_energy=3.3
		lamp.light_color=Color("ffeed2")
		lamp.spot_attenuation=1.9
		lamp.light_specular=.36

func weather(wet: bool):
	sky.set_shader_parameter("overcast",.88 if wet else 0.)
	sun.light_energy=.61 if wet else 1.12
	sun.light_color=Color("d6e2ee") if wet else Color("ffdfb8")


# Draw the actual terrain beyond the streamed tiles with one coarse mesh.
func horizon(land):
	if land.heights[0]==INF: return
	var plane := PlaneMesh.new()
	plane.size=Vector2(16640,16640)
	plane.subdivide_width=415
	plane.subdivide_depth=415
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://far_terrain.gdshader")
	var map := Image.create_from_data(land.SIDE,land.SIDE,false,Image.FORMAT_RF,land.heights.to_byte_array())
	mat.set_shader_parameter("heights",ImageTexture.create_from_image(map))
	var surface := MeshInstance3D.new()
	surface.mesh=plane
	surface.material_override=mat
	surface.extra_cull_margin=800.
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(surface)
