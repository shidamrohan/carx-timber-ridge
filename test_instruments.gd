extends SceneTree

func _initialize():run.call_deferred()

func capture(game,tag:String):
	if DisplayServer.get_name()=="headless":return
	game.hud.queue_redraw()
	for i in 6:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/dial_"+tag+".png")

func run():
	var d=preload("res://evo_drive.gd").new()
	var gauges=preload("res://instruments.gd").new()
	gauges.update(0.,d,0.)
	d.clutch_pedal=1.
	for i in 60:
		d.engine(1./60.,0.,1.,false,false)
		gauges.update(0.,d,1./60.)
	assert(gauges.needle==0. and gauges.tach>7000. and not gauges.shift_light(d))
	d.clutch=1.
	assert(gauges.shift_light(d))
	d.gear=6
	assert(not gauges.shift_light(d) and gauges.gear_text(d)=="D6")
	d.gear=0
	assert(gauges.gear_text(d)=="R")
	gauges.update(40.,d,.016)
	assert(gauges.needle>0. and gauges.needle<40.)
	d.ignition=false
	gauges.update(0.,d,.016)
	assert(gauges.needle==0. and gauges.tach==0.)
	for scene in ["valley","upgrade/valley","highway/drive","highway/mission"]:
		var game=load("res://"+scene+".tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game._physics_process(1./60.)
		assert(game.hud.gauges.initialized)
		if scene=="upgrade/valley":await capture(game,"idle")
		if scene=="highway/drive":
			game.drive.automatic=false
			game.drive.gear=4
			game.velocity=Vector2.from_angle(game.heading)*45.
			for i in 45:game.step(1./60.,1.,0.,false,false)
			assert(absf(game.hud.gauges.needle-game.velocity.length()*3.6)<2.)
			assert(game.hud.gauges.gear_text(game.drive)=="M4")
			game.views.place(game,1.,0,false,false)
			await capture(game,"moving")
		print(scene," instruments passed")
		game.queue_free()
		await create_timer(.25).timeout
	quit()
