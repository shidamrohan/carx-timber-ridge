extends SceneTree

func _initialize():run.call_deferred()

func run():
	# Move 100 m/s in synthetic 30 Hz frames. Do not wait for a full ring
	# between positions. The drivable tile must always have its obstacles.
	for path in ["valley","upgrade/valley"]:
		var game=load("res://"+path+".tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		var land=game.land
		var velocity:=Vector2(80,60)
		for frame in 390:
			var p:Vector2=game.p+velocity*frame/30.
			land.stream(p,false,velocity)
			var k:=Vector2i((p/400.).floor())
			assert(land.tiles.has(k) and not land.streaming.phase.has(k))
			assert(land.tiles.size()<=69)
			if frame%12==0:await process_frame
		print(path," 1.3 km stream passed")
		game.queue_free()
		await create_timer(.4).timeout
	var highway=load("res://highway/drive.tscn").instantiate()
	root.add_child(highway)
	highway.set_physics_process(false)
	var road=highway.land
	for direction in [1,-1]:
		for i in 450:
			var s:float=(i if direction==1 else 450-i)*100./30.
			road.stream(s,false,direction*100.)
			assert(road.chunks.has(floori(s/256.)))
			assert(road.chunks.size()<=9)
			if i%4==0:await create_timer(.015).timeout
	print("Highway 1.5 km both directions passed")
	highway.queue_free()
	await create_timer(.4).timeout
	quit()
