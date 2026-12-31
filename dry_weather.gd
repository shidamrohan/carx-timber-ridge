extends Node3D
var sand:=CPUParticles3D.new()
var dust:=CPUParticles3D.new()
var game
var previous:=Vector3.ZERO

func _ready():
	game=get_parent()
	var texture:=GradientTexture2D.new()
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1.,.5)
	texture.gradient=Gradient.new()
	texture.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	for puff in [sand,dust]:
		var airborne:bool=puff==sand
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=texture
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale=true
		mat.albedo_color=Color(.83,.69,.51,.12 if airborne else .21)
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		var quad:=QuadMesh.new()
		quad.material=mat
		quad.size=Vector2(12,1.35) if airborne else Vector2(1.8,1.3)
		puff.mesh=quad
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		puff.emission_box_extents=Vector3(46,1.1,46) if airborne else Vector3(.91,.04,.16)
		puff.amount=105 if airborne else 52
		puff.lifetime=3.6 if airborne else 1.18
		puff.direction=Vector3(1,.02,.26) if airborne else Vector3(.44,1,.18)
		puff.spread=4. if airborne else 41.
		puff.initial_velocity_min=7. if airborne else .49
		puff.initial_velocity_max=12. if airborne else 1.68
		puff.gravity=Vector3(.6,-.12,.18)
		puff.scale_amount_min=.6
		puff.scale_amount_max=1.65
		puff.color_ramp=Gradient.new()
		puff.color_ramp.colors=PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,0)])
		puff.color_ramp.offsets=PackedFloat32Array([0.,.19,1.])
		puff.emitting=false
		add_child(puff)

func _process(_dt):
	var p:Vector3=game.truck.position
	if previous.distance_squared_to(p)>4900.:
		for emitter in [dust,sand]:
			emitter.emitting=false
			emitter.restart()
	previous=p
	var dry:bool=not ("rain" in game and game.rain) and not game.drive.in_water
	var f:=Vector2.from_angle(game.heading)
	dust.position=p-Vector3(f.x,0,f.y)*1.44+Vector3.UP*.18
	dust.emitting=dry and game.drive.surface in [1,2] and game.velocity.length()>4. and game.drive.air<.08
	sand.position=p+Vector3(-9,1.22,0)
	sand.emitting=dry and p.x>2770. and absf(p.z-game.land.channel(p.x))>270.
