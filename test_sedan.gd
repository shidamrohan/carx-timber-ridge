extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var prefix:="upgrade/" if "upgrade" in OS.get_cmdline_user_args() else ""
	var game=load("res://"+prefix+"valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.teleport(Vector2(-1220,50),Vector2.RIGHT,3)
	for i in 15: game.land.stream(game.p,true)
	var car=game.truck
	assert(car.wheels.size()==4)
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_G
	game._unhandled_key_input(key)
	assert(not game.drive.automatic)
	key.keycode=KEY_E
	game._unhandled_key_input(key)
	assert(game.drive.gear==2)
	key.keycode=KEY_G
	game._unhandled_key_input(key)
	assert(game.drive.automatic)
	game.drive.reset()
	for i in 7: await RenderingServer.frame_post_draw
	var cam=game.cam
	for code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		var arrow:=InputEventKey.new()
		arrow.keycode=code
		arrow.physical_keycode=code
		arrow.pressed=true
		Input.parse_input_event(arrow)
		await process_frame
		assert(game.held(KEY_W)==0. and game.held(KEY_A)==0. and game.held(KEY_S)==0. and game.held(KEY_D)==0.)
		for i in 24: game.camera_follow(.11)
		var eye:Vector3=car.to_local(cam.position)
		print("View ",OS.get_keycode_string(code),eye)
		match code:
			KEY_LEFT: assert(eye.x< -4.)
			KEY_RIGHT: assert(eye.x>4.)
			KEY_UP: assert(game.views.hood)
			KEY_DOWN: assert(eye.z< -4.)
		for i in 2: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://"+prefix+"evo_"+OS.get_keycode_string(code)+".png")
		arrow.pressed=false
		Input.parse_input_event(arrow)
		await process_frame
		for i in 32: game.camera_follow(.11)
		assert(not game.views.looking and car.to_local(cam.position).z>6.)
	await RenderingServer.frame_post_draw
	var shots:={"drive":Vector3.ZERO,"front":Vector3(4.3,1.39,-5.8),"rear":Vector3(-4.6,1.52,5.5),"side":Vector3(7,1.,0),"cabin":Vector3(.32,1.29,.045)}
	for view in shots:
		if view!="drive":
			game.hud.hide()
			cam.near=.023
			cam.fov=26. if view!="cabin" else 73.
			cam.position=car.to_global(shots[view])
			cam.look_at(car.to_global(Vector3(0,.726,0) if view!="cabin" else Vector3(.252,1.,-.566)))
		for i in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://"+prefix+"evo_"+view+".png")
	car.animate(-4.,.5,true,true)
	assert(car.spill.visible)
	cam.position=car.to_global(Vector3(-3.8,1.35,5.85))
	cam.fov=27.
	cam.look_at(car.to_global(Vector3(0,.71,0)))
	for i in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+prefix+"evo_lights.png")
	assert(car.reverse.emission_energy_multiplier>1. and car.brakes.emission_energy_multiplier>1. and car.beams.emission_energy_multiplier>1.)
	assert(absf(car.steering.rotation.z)>.5)
	car.animate(15.,0.,false,false)
	assert(not car.spill.visible)
	assert(car.reverse.emission_energy_multiplier<.1 and car.brakes.emission_energy_multiplier<.2)
	game.velocity=Vector2.from_angle(game.heading)*32.
	var start:Vector2=game.p
	for i in 65:
		if i==0 or i==34:
			var glance:=InputEventKey.new()
			glance.keycode=KEY_RIGHT
			glance.pressed=i==0
			Input.parse_input_event(glance)
			await process_frame
		game._physics_process(1./60.)
		if i==30: assert(car.to_local(cam.position).x>5.)
		assert(car.transform.is_finite())
		for j in car.wheels.size():
			var hub:Vector3=car.wheels[j].global_position
			assert(absf(hub.y-game.road_point(Vector2(hub.x,hub.z)).y-car.RADIUS)<.05)
			assert(car.calipers[j].position==car.wheels[j].position)
	assert(game.p.distance_to(start)>15. and absf(car.spin)>45.)
	assert(not game.views.looking)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(car.reflections.global_position.distance_to(car.position)<23.)
	print("Sedan checks passed")
	quit()
