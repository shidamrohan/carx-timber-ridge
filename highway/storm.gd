extends Node3D
const HDR="res://public/dusk.hdr"
var rain:=ShaderMaterial.new()
var drops:=MultiMeshInstance3D.new()
var emitters:Array[GPUParticles3D]=[]
var materials:Array[ShaderMaterial]=[]
var ao:=MeshInstance3D.new()
var speed_level:=-1

func _ready():
	var game=get_parent()
	var env:Environment=game.cam.environment
	var sky:=ShaderMaterial.new()
	sky.shader=preload("res://highway/dusk.gdshader")
	var panorama:Texture2D
	if ResourceLoader.exists(HDR):
		panorama=load(HDR)
	else:
		var image:=Image.load_from_file(HDR)
		image.generate_mipmaps()
		panorama=ImageTexture.create_from_image(image)
	sky.set_shader_parameter("panorama",panorama)
	sky.set_shader_parameter("clouds",game.daylight.sky.get_shader_parameter("cloud_field"))
	env.sky.sky_material=sky
	env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=1.
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.fog_light_color=Color("53617a")
	# Brightest cloud bank at (1251,464) in the 2048 x 1024 panorama.
	var azimuth:=(1251./2048.-.555)*TAU
	var elevation:=(.5-464./1024.)*PI
	var direction:=Vector3(sin(azimuth)*cos(elevation),sin(elevation),-cos(azimuth)*cos(elevation))
	game.daylight.sun.basis=Basis.looking_at(-direction,Vector3.UP)
	game.daylight.sun.light_color=Color(1.,.40,.28).linear_to_srgb()
	game.daylight.sun.light_energy=.34
	game.daylight.headlights.show()
	for lamp in game.daylight.headlights.get_children():
		lamp.light_energy=10.
		lamp.spot_range=48.
		lamp.light_volumetric_fog_energy=0.
	make_ao(game.cam)
	make_rain()
	for mist in [false,true]:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://highway/spray.gdshader")
		mat.set_shader_parameter("mist",mist)
		materials.append(mat)
		for i in 4:make_spray(mat,mist)

func make_ao(camera:Camera3D):
	var quad:=QuadMesh.new()
	quad.size=Vector2(2,2)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://highway/contact.gdshader")
	mat.render_priority=-127
	quad.material=mat
	ao.mesh=quad
	ao.layers=2
	ao.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ao.extra_cull_margin=16384.
	camera.add_child(ao)
	ao.position.z=-1.

func make_rain():
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var mesh:=QuadMesh.new()
	rain.shader=preload("res://highway/rain.gdshader")
	mesh.material=rain
	mm.mesh=mesh
	mm.instance_count=5000
	var rng:=RandomNumberGenerator.new()
	rng.seed=417
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	drops.multimesh=mm
	drops.layers=2
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.custom_aabb=AABB(Vector3(-24,-12,-24),Vector3(48,24,48))
	add_child(drops)

func make_spray(mat:ShaderMaterial,mist:bool):
	var particles:=GPUParticles3D.new()
	particles.emitting=false
	particles.amount=175 if mist else 275
	particles.lifetime=1.18 if mist else .74
	particles.local_coords=false
	particles.fixed_fps=60
	particles.interpolate=true
	particles.fract_delta=true
	particles.layers=2
	particles.visibility_aabb=AABB(Vector3(-80,-8,-80),Vector3(160,20,160))
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process_mat:=ParticleProcessMaterial.new()
	process_mat.spread=17. if mist else 22.
	process_mat.gravity=Vector3(0,-4.8 if mist else -9.81,0)
	process_mat.scale_min=.48
	process_mat.scale_max=1.3
	var fade:=GradientTexture1D.new()
	fade.gradient=Gradient.new()
	fade.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	process_mat.color_ramp=fade
	particles.process_material=process_mat
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.05,.63) if mist else Vector2(.022,.046)
	quad.material=mat
	particles.draw_pass_1=quad
	add_child(particles)
	emitters.append(particles)

func update(game,canopy:Vector4):
	var car:Node3D=game.truck
	var s:float=game.land.base-game.p.y
	var covered:bool=game.land.covered(s)
	drops.global_position=game.cam.global_position
	drops.visible=not covered and game.land.rain>.01 and not game.visiting
	rain.set_shader_parameter("intensity",game.land.rain)
	rain.set_shader_parameter("origin_z",posmod(game.land.base,32))
	rain.set_shader_parameter("canopy",canopy)
	for mat in [rain,game.land.road]:
		mat.set_shader_parameter("car_inverse",car.global_transform.affine_inverse())
		mat.set_shader_parameter("beams",float(game.daylight.headlights.visible))
	var under_pumps:=canopy.w>.5 and absf(car.position.x-canopy.x)<6.5 and absf(car.position.z-canopy.z)<13.
	var water:float=0. if covered or under_pumps or not game.land.paved(game.p) else game.land.rain
	var speed:float=game.velocity.length()
	var intensity:=water*smoothstep(.15,32.,speed)
	var level:=ceili(intensity*32.)
	for mat in materials:
		mat.set_shader_parameter("lamp_left",car.to_global(Vector3(-.66,.74,2.1)))
		mat.set_shader_parameter("lamp_right",car.to_global(Vector3(.66,.74,2.1)))
		mat.set_shader_parameter("tail",1. if game.drive.braking else (.57 if game.daylight.headlights.visible else .05))
	for i in emitters.size():
		var jet:=emitters[i]
		var wheel:Node3D=game.truck.wheels[i%4]
		jet.global_position=wheel.global_position-car.basis.y*(game.truck.RADIUS-.045)
		if level!=speed_level:
			jet.visible=level>0
			jet.emitting=level>0
			jet.amount_ratio=level/32.
		if level==0:continue
		var proc:ParticleProcessMaterial=jet.process_material
		var back:=Vector3(-game.velocity.x,0,-game.velocity.y).normalized()
		proc.direction=(back+Vector3.UP*(.36 if i<4 else .48)).normalized()
		proc.initial_velocity_min=1.+speed*.07
		proc.initial_velocity_max=2.+minf(speed,60.)*(.23 if i<4 else .14)
	speed_level=level

func rebase():
	for jet in emitters:jet.restart(true)

