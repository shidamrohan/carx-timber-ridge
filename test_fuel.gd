extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var prefix := "upgrade/" if "upgrade" in OS.get_cmdline_user_args() else ""
	var game=load("res://"+prefix+"valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var land=game.land
	var kit=land.stations
	assert(kit.dispenser.shell.get_surface_count()==1)
	assert(kit.dispenser.trim.get_surface_count()==2)
	assert(kit.dispenser.trim.surface_get_array_len(1)>100)
	print("Stations ",kit.sites)
	assert(kit.starts.size()==4)
	for line in land.roads.lines:
		for point in line: assert(kit.contact(point)==Vector2.ZERO)
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F9
	for j in 4:
		game._unhandled_key_input(key)
		print("Stop ",game.p," hit ",land.collision(game.p))
		assert(land.collision(game.p)==Vector2.ZERO)
		if j==0:
			for i in 12: land.stream(game.p,true)
			for i in 5: await RenderingServer.frame_post_draw
			assert(not game.blur.visible)
			if "pump-preview" in OS.get_cmdline_user_args():
				var driving_view: Transform3D=game.cam.transform
				var driving_fov: float=game.cam.fov
				var lot: Vector4=kit.lots[0]
				var center: Vector3=land.point(Vector2(lot.x,lot.y))
				var forward: Vector2=(game.p-Vector2(lot.x,lot.y)).slide(Vector2(lot.z,lot.w)).normalized()
				var frame := Basis.looking_at(Vector3(-forward.x,0,-forward.y))
				game.hud.hide()
				game.cam.fov=43.
				game.cam.position=center+frame*Vector3(3.55,1.61,2.66)
				game.cam.look_at(center+frame*Vector3(0,1.25,1.38))
				for i in 5: await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://"+prefix+"pump_detail.png")
				game.cam.transform=driving_view
				game.cam.fov=driving_fov
				game.hud.show()
				for i in 2: await RenderingServer.frame_post_draw
			if not "no-capture" in OS.get_cmdline_user_args():
				root.get_texture().get_image().save_png("res://"+prefix+"fuel_preview.png")
	key.keycode=KEY_F7
	game._unhandled_key_input(key)
	game.velocity=Vector2.from_angle(game.heading)*85.
	for i in 12: land.stream(game.p,true)
	for i in 6: await RenderingServer.frame_post_draw
	print("Speed blur ",game.blur.size,game.blur.visible)
	assert(game.blur.visible and game.blur.size.x>0)
	var fast: float=game.blur.effect.get_shader_parameter("strength")
	if not "no-capture" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://"+prefix+"speed_preview.png")
	key.keycode=KEY_M
	game._unhandled_key_input(key)
	for i in 3: await RenderingServer.frame_post_draw
	assert(not game.blur.visible)
	var pins := 0
	for site in kit.sites:
		if game.atlas.tags.has(site):
			assert(game.atlas.place_at(game.atlas.screen(kit.sites[site]))==site)
			pins+=1
	print("Selectable station pins ",pins)
	assert(pins>0)
	game._unhandled_key_input(key)
	for i in 2: await RenderingServer.frame_post_draw
	assert(game.blur.visible)
	game.velocity=Vector2.from_angle(game.heading)*35.
	for i in 2: await RenderingServer.frame_post_draw
	var slower: float=game.blur.effect.get_shader_parameter("strength")
	assert(game.blur.visible and slower>0. and slower<fast)
	game.velocity=Vector2.RIGHT*15.
	for i in 2: await RenderingServer.frame_post_draw
	assert(not game.blur.visible)
	print("Fuel test complete")
	quit()
