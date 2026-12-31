extends SceneTree

const Drive=preload("res://evo_drive.gd")
const DT:=1./60.

func _initialize():run.call_deferred()

func run():
	var d=Drive.new()
	d.automatic=false
	d.clutch_pedal=1.
	assert(d.step(DT,Vector2.ZERO,0.,1.,0.,false,1.,false,0.,false,false)==Vector2.ZERO)
	for i in 60:d.engine(DT,0.,1.,false,false)
	assert(d.clutch==0. and d.rpm>7400. and d.engine(DT,0.,1.,false,false)==0.)
	d.clutch_pedal=0.
	for i in 65:d.engine(DT,10.,1.,false,false)
	assert(d.clutch==1. and d.boost>.94)
	for i in 50:d.engine(DT,10.,0.,false,false)
	assert(d.boost<.01)
	for i in 5:
		d.change(1,10.)
		for j in 15:d.engine(DT,10.,.3,false,false)
	assert(d.gear==6)
	d.change(-1,80.)
	assert(d.gear==6)
	d.reset()
	d.grip_scale[0]=.2
	d.differential()
	assert(d.drive_split[2]>d.drive_split[0])
	assert(is_equal_approx(d.drive_split.reduce(func(a,b):return a+b),1.))
	d.diff_lock=0.
	d.differential()
	assert(d.drive_split[2]==d.drive_split[0])
	d.compression[0]=.05
	d.anti_roll=0.
	d.weight_transfer()
	var before:float=d.loads[0]-d.loads[2]
	d.anti_roll=7800.
	d.weight_transfer()
	assert(d.loads[0]-d.loads[2]>before)
	d.reset()
	d.step(DT,Vector2(18.,9.),0.,0.,0.,false,1.,false,0.,false,false)
	assert(d.esc_active)
	d.configure(KEY_Z)
	d.step(DT,Vector2(18.,9.),0.,0.,0.,false,1.,false,0.,false,false)
	assert(not d.esc_active)
	d.reset()
	for i in 10:d.step(DT,Vector2(20,0),0.,1.,1.,false,1.,false,0.,false,true)
	assert(d.air_pitch>0. and d.roll_rate<0. and d.yaw>0.)
	print("Clutch, boost, six gears, torque split, anti-roll, stability and air control passed")
	# A temporary raised collision shape verifies the optional physical surface ray.
	var body:=StaticBody3D.new()
	body.collision_layer=d.rays.ROAD_LAYER
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1.,.1,1.)
	body.add_child(shape)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var flat:=func(q:Vector2):return Vector3(q.x,0.,q.y)
	var space:=body.get_world_3d().direct_space_state
	var hub:Vector3=Vector3.UP*d.TYRE
	var raised:float=d.rays.cast(0,hub,d.TYRE,1.,flat,space)
	assert(absf(raised-.05)<.001)
	assert(absf(d.rays.cast(1,hub+Vector3.RIGHT,d.TYRE,1.,flat,space))<.001)
	d.rays.cast(2,hub+Vector3.UP,d.TYRE,1.,flat,space)
	d.weight_transfer()
	assert(not d.rays.contact[2] and d.loads[2]==0.)
	body.queue_free()
	print("Collider ray, terrain ray and full droop passed")
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var controls=game.controls
	assert(controls.axis(.08,.13)==0. and controls.axis(-1.,.13)==-1.)
	for i in 2:controls.buttons(game,1<<2)
	assert(not game.drive.automatic)
	controls.buttons(game,1<<1)
	assert(game.drive.gear==2)
	controls.buttons(game,1<<7)
	assert(game.drive.tuning)
	for i in 160:game.step(DT,1.,0.,false,false)
	game.views.place(game,1.,0,false,false)
	game.hud.queue_redraw()
	if DisplayServer.get_name()!="headless":
		for i in 10:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/physics_step1.png")
	game.queue_free()
	await create_timer(.3).timeout
	print("Gamepad button edges, dead zone and tuning panel passed")
	quit()
