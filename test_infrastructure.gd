extends SceneTree
func _initialize():run.call_deferred()

func photograph(game,eye:Vector3,focus:Vector3,tag:String):
	if DisplayServer.get_name()=="headless":return
	game.cam.position=eye
	game.cam.look_at(focus)
	game.cam.reset_physics_interpolation()
	game.hud.hide()
	for i in 9:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/roads_"+tag+".png")

func run():
	var game=load("res://upgrade/valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var land=game.land
	var routes=land.roads
	print("Boards ",game.roadside.boards.size())
	assert(game.roadside.boards.size()>6)
	for pair in land.fittings.rails.values():
		for piece in pair:
			var mid:Vector2=(piece[0]+piece[1])*.5
			assert(land.fittings.contact(mid)!=Vector2.ZERO)
	for id in range(routes.lines.size()-4,routes.lines.size()):
		for q in routes.lines[id]:
			assert(land.collision(q)==Vector2.ZERO,"Blocked slip "+str(q))
	var hub:=Vector2(-1575,50)
	game.teleport(hub,Vector2.DOWN,2)
	assert(game.on_deck and game.road_point(hub).y-land.ground(hub)>7.)
	game.teleport(hub,Vector2.RIGHT,3)
	assert(not game.on_deck)
	for i in 8:land.stream(hub,true)
	var p:Vector3=land.point(hub)
	game.cam.environment.fog_density=.00069
	await photograph(game,p+Vector3(-133,88,79),p,"orchard")
	var board:=Vector2(-1930,67)
	p=land.point(board)
	await photograph(game,p+Vector3(-17,2.3,-10),p+Vector3(5,2,-4),"asphalt")
	var path:PackedVector2Array=routes.lines[0]
	var q:=path[20]
	var dir:=(path[21]-q).normalized()
	game.teleport(q,dir,1)
	game.relief.stream(q)
	var crown:float=game.relief.height(q)
	var rut:float=game.relief.height(q+dir.orthogonal()*.89)
	print("Crown and tyre path ",crown," ",rut)
	assert(crown>rut+.018)
	for node in game.relief.visible.values():
		var normals:PackedVector3Array=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		assert(normals[8].y>.5)
	var f:=Vector3(dir.x,0,dir.y)
	p=land.point(q)
	for i in 6:land.stream(q,true)
	await photograph(game,p+f*3+Vector3.UP*1.4,p+f*11.,"ruts")
	game.queue_free()
	await create_timer(.23).timeout
	game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	land=game.land
	var bank:=0.
	for s in range(3072,3584):
		var mid:Vector2=land.axis(s)
		var slope:float=(land.ground(Vector2(mid.x+6,-s))-land.ground(Vector2(mid.x-6,-s)))/12.
		assert(absf(slope)<=.141)
		bank=maxf(bank,absf(slope))
	print("Peak bank degrees ",rad_to_deg(atan(bank)))
	assert(bank>.035)
	for s in [0,3380,3700]:
		land.shift(s-land.base)
		land.stream(s,true)
		game.p=Vector2.ZERO
		game.recover()
		game.update_weather(s)
		var center:Vector2=land.axis(s)
		for obj in land.obstacles[floori(s/256.)]:
			if absf(obj.y+fposmod(s,256.))<100.:
				var pos:=Vector2(obj.x,obj.y+land.base-floori(s/256.)*256.)
				assert(land.contact(pos)!=Vector2.ZERO,"Missing contact "+str(obj))
		p=Vector3(center.x,center.y,0.)
		await photograph(game,p+Vector3(2,2.,8),p+Vector3(1,1,-15),"way_"+str(s))
	game.queue_free()
	await create_timer(.25).timeout
	print("Infrastructure passed")
	quit()
