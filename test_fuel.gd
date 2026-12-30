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
			root.get_texture().get_image().save_png("res://"+prefix+"fuel_preview.png")
	key.keycode=KEY_F7
	game._unhandled_key_input(key)
	game.velocity=Vector2.from_angle(game.heading)*85.
	for i in 12: land.stream(game.p,true)
	for i in 6: await RenderingServer.frame_post_draw
	print("Speed blur ",game.blur.size,game.blur.visible)
	assert(game.blur.visible and game.blur.size.x>0)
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
	key.keycode=KEY_B
	game._unhandled_key_input(key)
	for i in 2: await RenderingServer.frame_post_draw
	assert(not game.blur.visible)
	print("Fuel test complete")
	quit()
