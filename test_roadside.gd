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
	var kit=game.roadside
	print("Poles ",kit.poles.size()," divider segments ",kit.dividers)
	for hub in [Vector2(-2300,-500),Vector2(3700,-700)]:
		var count := 0
		for p in kit.poles:
			if p.distance_to(hub)<36: count+=1
		print("Roundabout ",hub," lamps ",count)
	var bad := 0
	var samples := 0
	for id in roads.lines.size():
		var length: float=roads.lengths[id][-1]
		for m in range(0,int(length),2):
			var p: Vector2=roads.sample(id,m/length)
			var side: Vector2=(roads.sample(id,(m+1.)/length)-p).normalized().orthogonal()
			for k in [-1.,0.,1.]:
				var q: Vector2=p+side*k*(roads.WIDTHS[id]-1.2)
				if land.fittings.contact(q)!=Vector2.ZERO:
					if bad<6: print("Contact ",roads.NAMES[id],q)
					bad+=1
				samples+=1
	print("Clearance samples ",samples," failures ",bad)
	for view in ([] if DisplayServer.get_name()=="headless" else ["crossvale","bridge"]):
		if view=="crossvale":
			game.teleport(Vector2(-1220,50),Vector2.RIGHT,3)
		else:
			var key := InputEventKey.new()
			key.pressed=true
			key.keycode=KEY_F8
			game._unhandled_key_input(key)
		for i in 12: land.stream(game.p,true)
		for i in 8: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://"+prefix+"roadside_"+view+".png")
	kit.update(Vector2(kit.heads[0].x,kit.heads[0].z))
	assert(kit.pool[0].visible and kit.pool[0].light_energy>0.)
	kit.update(Vector2(5800,-5100))
	assert(not kit.pool[0].visible)
	game.queue_free()
	await create_timer(.25).timeout
	quit(int(bad>0))
