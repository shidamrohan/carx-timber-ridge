extends SceneTree
func _initialize():run.call_deferred()
func run():
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.land.seed_id=146
	game.land.relief.seed=146
	for node in game.land.chunks.values():node.free()
	game.land.chunks.clear()
	game.land.stations.clear()
	for s in [0,265,360,540,585,1120,1340,1530,1630,3400,7400,-612,0]:
		game.land.shift(s-game.land.base)
		game.p=Vector2.ZERO
		game.land.stream(s,true)
		game.recover()
		game.update_weather(s)
		print(s," ",game.land.REGIONS[game.land.region(s)]," ",game.weather," ",game.land.chunks.size())
		assert(game.land.chunks.size()==9)
		if DisplayServer.get_name()!="headless":
			game.hud.visible=s not in [265,585,1120,1630]
			game.hud.queue_redraw()
			for i in 9:await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://highway_%d.png"%s)
	for s in [390.,640.,1150.,1650.,-1940.]:
		var mid:Vector2=game.land.axis(s)
		for lane in [-6.,-2.,2.,6.]:
			var pos:=Vector2(mid.x+lane,-s)
			assert(game.land.paved(pos) and game.land.contact(pos)==Vector2.ZERO)
			assert(absf(game.land.ground(pos)-mid.y)<.001)
		if s in [390.,1650.]:
			assert(game.land.contact(Vector2(mid.x+9.6,-s)).x<0.)
	assert(game.land.covered(1650.) and not game.land.covered(1150.))
	assert(game.land.paved(Vector2(game.land.axis(580.).x+12.,-580.)))
	game.p=Vector2(game.land.axis(640.).x+32.,-644.)
	game.fuel=.5
	game.step(.1,0,0,false,true)
	assert(game.filling and game.fuel>.5)
	game.p.y=-255.95
	game.land.shift(-game.land.base)
	game.recover()
	game.velocity=Vector2(0,-32)
	game.step(.016,1,0,false,false)
	assert(game.land.base==256 and absf(game.p.y)<1.)
	for k in range(1,13):
		game.land.shift(k*256-game.land.base)
		game.land.stream(k*256.)
		while game.land.worker.is_started():
			await create_timer(.02).timeout
			game.land.stream(k*256.)
		assert(game.land.chunks.size()==9 and game.land.chunks.has(k+4))
		assert(game.land.obstacles.size()==9)
		await process_frame
	var rail_x:float=game.land.axis(12*256.+116.).x+9.85
	assert(game.land.contact(Vector2(rail_x,-116.)).x<0)
	print("Highway checks passed including worker streaming and guardrail contact")
	quit()
