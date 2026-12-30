extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var roads=game.land.roads
	var land=game.land
	for id in roads.lines.size():
		var worst := 0.
		var location := Vector2.ZERO
		var water := 0
		var missing := 0
		var count := ceili(roads.lengths[id][-1]/4.)
		var last: float=land.ground(roads.sample(id,0))
		for i in count:
			var v: Vector2=roads.sample(id,float(i)/count)
			assert(v.abs().x<6000 and v.abs().y<5400)
			if roads.kind(v)<roads.TYPES[id]:
				missing+=1
			if land.wet(v):
				water+=1
			var h: float=land.ground(v)
			if absf(h-last)/4>worst:
				worst=absf(h-last)/4
				location=v
			last=h
		print(roads.NAMES[id]," ",roads.lengths[id][-1],"m, gaps ",missing," wet ",water," max grade ",worst," near ",location)
		assert(missing==0)
		if roads.TYPES[id]>=2:
			assert(water==0 and worst<.10)
	for id in [0,7,3]:
		game.select_route(id)
		assert(roads.kind(game.p)==roads.TYPES[id])
		for j in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://road_%d.png"%id)
		game.velocity=Vector2.from_angle(game.heading)*32.
		game.gps.set_destination(game.p,roads.sample(id,.12),roads.NAMES[id])
		for frame in 24:
			game._physics_process(1./60)
			await RenderingServer.frame_post_draw
		assert(game.gps.path.size()>1)
		assert(game.cam.position.distance_to(game.truck.position)<9.)
		root.get_texture().get_image().save_png("res://road_motion_%d.png"%id)
	game.map_open=true
	game.atlas.show()
	game.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://world_map.png")
	print("All road checks passed")
	quit()
