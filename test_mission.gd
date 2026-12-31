extends SceneTree
func _initialize():run.call_deferred()
func snap(tag:String):
	if DisplayServer.get_name()=="headless":return
	for i in 15:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://mission_"+tag+".png")
func run():
	var game=load("res://highway/mission.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var land=game.land
	print("Goal ",land.target," centerline ",land.lengths[-1])
	assert(absf(land.lengths[-1]-9974.)<1.1)
	assert(land.stations.is_empty() and land.remaining(game.p)==10000.)
	assert(game.burn(1.,22.,6.,1.,.05)>game.burn(1.,22.,0.,1.,.05))
	print("Estimated cruise / sprint ",game.burn(10000,24,0,.35,417)," ",game.burn(10000,65,0,1,154))
	await snap("start")
	game.hud.hide()
	await snap("menu")
	game.hud.show()
	game.step(.016,1.,0.,false,false)
	game.fuel=.00000001
	game.step(.016,1.,0.,false,false)
	assert(game.result=="OUT OF FUEL")
	game.restart()
	assert(game.result=="" and game.fuel==1. and game.elapsed==0.)
	# Integrate fuel for a simulated cruise along every metre of the measured road.
	var fast:=1.
	var cruise:=1.
	for i in range(1,land.lengths.size()):
		var dist:float=land.lengths[i]-land.lengths[i-1]
		var v:=minf(26.,sqrt(4.*land.lengths[i]))
		var dt:=dist/v
		cruise-=game.burn(dist,v,2. if v<26. else 0.,1. if v<26. else .34,dt)
		fast-=game.burn(dist,61.,0.,1.,dist/61.)
		game.elapsed+=dt
		game.top_speed=maxf(game.top_speed,v*3.6)
	print("Cruise / sprint reserve ",cruise," ",fast)
	assert(cruise>0. and fast<0.)
	game.started=true
	game.fuel=cruise
	land.shift(int(land.target)-70)
	land.stream(land.base,true)
	assert(land.stations.size()==1)
	for offset in [70,40,31,15]:
		game.p=Vector2(land.axis(land.target-offset).x+(11. if offset==70 else 28.),offset-70.)
		game.heading=-PI/2 if offset!=70 else -.99
		game.step(.016,0.,0.,false,true)
		game.views.place(game,1.,0,false,false)
		assert(game.result=="")
		await snap(str(offset))
	game.p=Vector2(land.axis(land.target).x+28.,-68.)
	game.step(.016,0.,0.,false,true)
	assert(game.result=="PUMP REACHED" and not game.drive.ignition)
	await snap("finish")
	game.restart()
	assert(game.drive.ignition and land.base==0 and game.top_speed==0. and not game.started)
	print("Mission checks passed")
	game.queue_free()
	# Give the audio thread time to release stopped playbacks before engine exit.
	await create_timer(.25).timeout
	quit()
