extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://upgrade/valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var land=game.land
	var roads=land.roads
	var checked := 0
	for id in roads.lines.size():
		var line: PackedVector2Array=roads.lines[id]
		for j in range(1,line.size()):
			var n := ceili(line[j-1].distance_to(line[j])/2.)
			for i in n:
				var p := line[j-1].lerp(line[j],float(i)/n)
				assert(land.fittings.contact(p)==Vector2.ZERO,roads.NAMES[id]+" "+str(p))
				checked+=1
	print("Guardrail clearance ",checked," samples, ",land.fittings.rails.size()," occupied cells")
	for spot in [[7,.215,"motorway"],[12,.30,"pass"],[3,.43,"country"],[4,.48,"trail"],[61,.437,"approach"],[7,.215,"rain"]]:
		var id: int=spot[0]
		var p: Vector2=roads.sample(id,spot[1])
		var f: Vector2=(roads.sample(id,spot[1]+5./roads.lengths[id][-1])-p).normalized()
		game.teleport(p,f,roads.TYPES[id])
		if spot[2]=="rain":
			game.rain=true
			game.daylight.weather(true)
			land.mat.set_shader_parameter("rain",1.)
		game.atmosphere()
		for i in 15:
			land.stream(game.p,true)
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://upgrade/paving_"+spot[2]+".png")
	print("Pavement views passed")
	quit()
