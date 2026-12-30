extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://upgrade/valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var land=game.land
	for shot in [["prairie",Vector2(330,2600),2.35],["dunes",land.roads.sample(4,.48),0.],["forest",land.roads.sample(2,.15),0.],["upland",summit(land),1.3],["river",Vector2(-3550,land.channel(-3550)-23),.39],["meadow",Vector2(-1050,2230),-.75]]:
		var p: Vector2=shot[1]
		var dir := Vector2.from_angle(shot[2])
		if shot[0]=="forest": dir=(land.roads.sample(2,.1502)-p).normalized()
		if shot[0]=="dunes": dir=(land.roads.sample(4,.4802)-p).normalized()
		game.teleport(p,dir,land.roads.kind(p))
		for i in 12: land.stream(game.p,true)
		for i in 22:
			game.atmosphere()
			await RenderingServer.frame_post_draw
		var start := Time.get_ticks_msec()
		for i in 15: await RenderingServer.frame_post_draw
		print(shot[0]," avg ms ",(Time.get_ticks_msec()-start)/15.," kind ",land.roads.kind(game.p))
		root.get_texture().get_image().save_png("res://upgrade/land_"+shot[0]+".png")
	quit()



func summit(land) -> Vector2:
	var best := -INF
	var result := Vector2.ZERO
	for x in range(-3300,1800,25):
		for y in range(-4870,-3500,25):
			var p := Vector2(x,y)
			var h: float=land.ground(p)
			var slope := 0.
			for j in 8:
				slope=maxf(slope,absf(h-land.ground(p+Vector2.from_angle(j*PI*.25)*5.)))
			var score: float=h-85.*slope
			if score>best:
				best=score
				result=p
	return result
