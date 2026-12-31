extends SceneTree

func _initialize():run.call_deferred()

func shot(game,eye:Vector3,target:Vector3,tag:String):
	if DisplayServer.get_name()=="headless":return
	game.cam.position=eye
	game.cam.look_at(target)
	game.cam.reset_physics_interpolation()
	game.hud.hide()
	for frame in 8:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/environment_"+tag+".png")

func run():
	for scene in ["valley","upgrade/valley","highway/drive"]:
		var game=load("res://"+scene+".tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		var land=game.land
		if scene=="highway/drive":
			assert(land.chunks[0].has_node("Kites"))
			assert(land.chunks[1].has_node("Cottontails"))
			var fields=land.chunks[0].get_node("Countryside")
			print("Highway instance count ",fields.multimesh.instance_count)
			assert(fields.multimesh.instance_count>400)
			await shot(game,Vector3(-17,10,-83),Vector3(-65,3,-130),"highway")
			land.shift(2176)
			land.stream(2176.,true)
			game.recover()
			await shot(game,Vector3(65,8,52),Vector3(0,-9,0),"bridge")
		else:
			assert(land.stations.lots.size()==4)
			for lot in land.stations.lots:
				var q:=Vector2(lot.x,lot.y)
				assert(land.stations.reserved(q))
				assert(absf(land.ground(q)-land.ground(q+Vector2(7,0)))<.8)
			var extent:=0.
			for x in range(4100,4600,10):
				extent=maxf(extent,absf(land.sand.dunes(land,x,2600.,(x/10+832)+1092*1665)))
			assert(extent>2.)
			var focus:=Vector2(-600,1400)
			game.teleport(focus,Vector2.RIGHT,0)
			for i in 7:land.stream(focus,true)
			var farm_count:=0
			var line_count:=0
			for tile in land.tiles.values():
				var group=tile.get_node_or_null("Countryside")
				if group:
					if group.multimesh.instance_count>410:farm_count+=1
					else:line_count+=1
			assert(line_count>0)
			if scene=="valley":
				game.cam.environment.fog_density=.00068
				var p:Vector3=land.point(focus)
				await shot(game,p+Vector3(50,15,49),p+Vector3(0,3,-17),"farm")
				var street:int=land.roads.NAMES.find("South Market")
				var path:PackedVector2Array=land.roads.lines[street]
				var center:=path.size()>>1
				var market:=path[center]
				game.teleport(market,Vector2.RIGHT,2)
				for i in 3:land.stream(market,true)
				var homes:=0
				for tile in land.tiles.values():
					if tile.has_meta("homes"):homes+=tile.get_meta("homes").size()
				print("Market buildings ",homes)
				assert(homes>0)
				for j in range(center-12,center+12):
					assert(land.collision(path[j])==Vector2.ZERO)
				var town:Vector3=land.point(market)
				await shot(game,town+Vector3(44,15,38),town,"market")
				var sand:=Vector2(4400,2600)
				game.teleport(sand,Vector2.RIGHT,0)
				for i in 5:land.stream(sand,true)
				var ridge:Vector3=land.point(sand)
				await shot(game,ridge+Vector3(-12,7,5),ridge+Vector3(64,0,15),"dunes")
			print(scene," farms ",farm_count," sites ",land.stations.lots.size()," dune peak ",extent)
			assert(farm_count>0)
			if scene=="upgrade/valley":
				var q:=Vector2(-3550.,land.channel(-3550.))
				game.teleport(q,Vector2.RIGHT,0)
				for i in 6:land.stream(q,true)
				game.cam.environment.fog_density=.00087
				var pos:Vector3=land.point(q)
				await shot(game,pos+Vector3(-9,4,11),pos+Vector3(28,1,-9),"river")
		game.queue_free()
		await create_timer(.22).timeout
	print("Environment passed")
	quit()
