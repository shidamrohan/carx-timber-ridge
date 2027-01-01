extends SceneTree
func _initialize():run.call_deferred()

func shot(tag:String):
	if DisplayServer.get_name()=="headless":return
	for i in 9:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/traffic_"+tag+".png")

func run():
	for scene in ["highway/drive","upgrade/valley","valley","highway/mission"]:
		var g=load("res://"+scene+".tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g.hud.hide()
		if scene=="upgrade/valley":g.info.hide()
		var t=g.traffic
		if not t.highway:
			g.teleport(t.TOWNS[1],Vector2.RIGHT,2)
			for i in 5:g.land.stream(g.p,true)
		t.tick(.016)
		print(scene," vehicles ",t.fleet.size()," signals ",t.lights.size()," pedestrians ",t.walkers.size()," parked ",t.parking.size())
		assert(t.fleet.size()>=4 and t.ambient.size()==4)
		if t.highway:
			for i in 480:t.tick(1./60.)
			for a in t.fleet:
				assert(a.node.transform.is_finite() and absf(a.p.x)>=1.95)
				assert(a.p.distance_to(g.p)>a.half+1.8)
			for a in t.fleet:a.node.queue_free()
			t.fleet.clear()
			var car=t.spawn(0,28.,1,6.,0,32.)
			var truck=t.spawn(0,68.,1,6.,1,17.)
			t.spawn(0,56.,-1,6.,2,20.)
			t.move(car,.02)
			assert(car.goal==2.)
			for i in 165:
				t.move(car,.016)
				t.move(truck,.016)
			assert(car.lane==2.)
			g.climate.hour=13.
			g.climate.intensity=0.
			g.climate.wetness=0.
			g.climate.advance(g,0.)
			g.update_weather(0.)
			g.align_vehicle()
			g.cam.position=Vector3(-4.,3.,-66.)
			g.cam.look_at(Vector3(3,1.,-98.))
			g.cam.fov=36.
			await shot("passing")
			var blocked=t.spawn(0,-20.,1,6.,1,10.)
			blocked.cool=10.
			for i in 360:t.move(blocked,.016)
			assert(blocked.speed<.5 and blocked.s< -5.)
			if not g.mission:
				g.p.y=-640.
				t.refresh=0.
				t.tick(.02)
				assert(t.parking.size()==1)
				g.land.shift(3072)
				g.p.y+=3072.
				t.tick(.02)
				assert(t.parking.size()==1 and t.parking[0].p.distance_to(g.p)<62.)
		else:
			assert(t.lights.size()==8 and not t.walkers.is_empty() and not t.parking.is_empty())
			var w=t.walkers[0].node
			g.cam.position=w.position+Vector3(9,3,12)
			g.cam.look_at(w.position+Vector3.UP)
			g.cam.fov=44.
			await shot("town")
			var light=t.lights[2]
			var waiting=t.spawn(light.id,light.s-light.dir*35.,light.dir,2.2,0,12.)
			for i in 610:t.move(waiting,.016)
			assert(waiting.speed<.1 and (light.s-waiting.s)*light.dir>0.)
			t.clock=14.
			t.cycle()
			assert(not light.stop)
			for i in 60:t.move(waiting,.016)
			assert(waiting.speed>1.)
			var link=t.spawn(9,8.,-1,2.2,0,6.)
			t.move(link,.02)
			assert(link.turn>0.)
			for i in 360:t.move(link,.02)
			assert(link.turn==0. and link.id!=9 and link.p.is_finite())
		g.set_physics_process(true)
		for i in 4:await physics_frame
		assert(t.clock>0.)
		g.queue_free()
		await create_timer(.35).timeout
	print("Traffic checks passed")
	quit()
