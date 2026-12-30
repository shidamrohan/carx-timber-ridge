extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var prefix := "upgrade/" if "upgrade" in OS.get_cmdline_user_args() else ""
	var game=load("res://"+prefix+"valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var land=game.land
	var roads=land.roads
	var missing := 0
	var contacts := 0
	var wet := 0
	var normal := 0
	for span in land.crossings.spans:
		print(roads.NAMES[span[0]]," ",span[1]," - ",span[2])
		if roads.TYPES[span[0]]==2: normal+=1
	for id in roads.lines.size():
		if roads.TYPES[id]<2: continue
		var length: float=roads.lengths[id][-1]
		for m in range(0,int(length),2):
			var p: Vector2=roads.sample(id,m/length)
			if absf(p.y-land.channel(p.x))>36: continue
			var found := false
			for span in land.crossings.spans:
				if span[0]==id and m>=span[1] and m<=span[2]: found=true
			if not found: missing+=1
			if land.wet(p): wet+=1
			if land.crossings.contact(p)!=Vector2.ZERO: contacts+=1
	print("Paved spans ",land.bridges.size()," normal ",normal," missing ",missing," wet ",wet," contacts ",contacts)
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F8
	game._unhandled_key_input(key)
	for i in 15: land.stream(game.p,true)
	for frame in 12: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+prefix+"bridge_drive.png")
	for span in land.crossings.spans:
		if roads.TYPES[span[0]]!=2: continue
		var id: int=span[0]
		var length: float=roads.lengths[id][-1]
		var m: float=(span[1]+span[2])*.5
		var center: Vector2=roads.sample(id,m/length)
		var side := Vector2(center.x+36,land.channel(center.x+36))
		game.cam.position=Vector3(side.x,land.level(side.x)+3.6,side.y)
		game.cam.look_at(land.point(center))
		for frame in 4: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://"+prefix+"bridge_bank.png")
		break
	quit(int(missing+wet+contacts>0))
