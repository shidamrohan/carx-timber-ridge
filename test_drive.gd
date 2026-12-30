extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	if DisplayServer.get_name()!="headless":
		for frame in 10:
			await RenderingServer.frame_post_draw
		assert(game.truck.basis.y.y > 0)
		root.get_texture().get_image().save_png("res://capture.png")
		game.map_open=true
		game.atlas.show()
		game.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://world_map.png")
		game.map_open=false
		game.atlas.hide()
	var start=game.p
	game.velocity=Vector2.from_angle(game.heading)*21
	for i in 60:
		game._physics_process(1.0/60)
	assert(game.p.distance_to(start)>15)
	game.reset_car()
	assert(game.land.roads.kind(game.p)>0 and game.velocity==Vector2.ZERO)
	var obstacle=game.land.obstacles.values()[0][0]
	assert(game.land.collision(Vector2(obstacle.x+.1,obstacle.y))!=Vector2.ZERO)
	var roads=game.land.roads
	for id in roads.CIRCUITS:
		game.select_route(id)
		print(roads.NAMES[id]," ",roads.lengths[id][-1]," m")
		for v in roads.lines[id]:
			assert(v.abs().x<6000 and v.abs().y<5400)
			var road=roads.at(v)
			assert(roads.kind(v)!=roads.Kind.WILD)
		assert(not game.gps.target.is_finite())
		assert(game.land.tiles.size()<=69)
	print("Drive, recovery, obstacle detection and free roam passed")
	quit()
