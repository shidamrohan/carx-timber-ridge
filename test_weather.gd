extends SceneTree

func _initialize():run.call_deferred()

func shot(tag:String):
	if DisplayServer.get_name()=="headless":return
	for i in 9:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/weather_"+tag+".png")

func run():
	for scene in ["valley","upgrade/valley","highway/drive"]:
		var game=load("res://"+scene+".tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		game.hud.hide()
		if scene=="upgrade/valley":game.info.hide()
		for i in 3:await process_frame
		var c=game.climate
		assert(c.wipers.arms.size()==2 and c.precipitation.drops.multimesh.instance_count==5000)
		if c.highway:
			for s in [640,3700]:
				game.land.shift(s-game.land.base)
				game.land.stream(s,true)
				game.p=Vector2.ZERO
				game.recover()
				game.update_weather(s)
				c.hour=23.
				c.light_timer=0.
				c.advance(game,.01)
				game.align_vehicle()
				assert(game.daylight.headlights.visible)
				if s==640:
					var loc:Vector3=game.land.stations[2].global_position
					game.cam.position=loc+Vector3(-24,3,18)
					game.cam.look_at(loc+Vector3.UP*3.)
					game.align_vehicle()
					await shot("station")
					c.hour=17.52
					c.advance(game,0.)
					game.views.place(game,1.,0,false,false)
					game.align_vehicle()
					await shot("dusk")
					c.hour=23.
					c.advance(game,0.)
					await shot("night")
				else:
					assert(c.covered)
					c.advance(game,1.)
					assert(c.wipers.sweep==0.)
		else:
			c.hour=12.
			c.advance(game,0.)
			assert(not game.daylight.headlights.visible)
			c.change(game,KEY_L)
			assert(game.daylight.headlights.visible)
			c.change(game,KEY_L)
			c.change(game,KEY_L)
			assert(c.override_lights==-1)
			c.change(game,KEY_U)
			assert(is_equal_approx(c.hour,15.))
			c.hour=12.
			c.advance(game,0.)
			var noon:Vector3=game.daylight.sun.basis.z
			c.hour=6.35
			c.advance(game,0.)
			assert(c.mist>0. and noon.distance_to(game.daylight.sun.basis.z)>.5)
			if scene=="valley":
				game.cam.position=game.truck.position+Vector3(0,29,0)
				game.cam.look_at(game.cam.position+Vector3(-.62,-.09,-.78))
				await shot("dawn")
			c.hour=15.
			c.change(game,KEY_Y)
			for i in 100:c.advance(game,.06)
			assert(c.intensity>.99 and c.wetness>.5 and game.daylight.headlights.visible)
			c.strike_in=.01
			c.advance(game,.05)
			assert(c.flash>0. and c.delay>0.)
			c.advance(game,.4)
			assert(c.thunder.stream.get_length()>4.)
			c.wipers.phase=.25
			c.advance(game,0.)
			assert(c.wipers.sweep>.6)
			if scene=="valley":
				game.views.mode=game.views.COCKPIT
				game.views.place(game,1.,0,false,false)
				c.advance(game,0.)
				await shot("cockpit")
			c.change(game,KEY_T)
			for i in 80:c.advance(game,.08)
			assert(c.intensity==0. and c.wetness>.2 and c.wipers.phase==0.)
			c.advance(game,50.)
			assert(c.wetness==0.)
			if scene=="valley":
				var street:int=game.land.roads.NAMES.find("South Market")
				var path:PackedVector2Array=game.land.roads.lines[street]
				var market:=path[path.size()>>1]
				game.teleport(market,Vector2.RIGHT,2)
				for i in 3:game.land.stream(market,true)
				var town:Vector3=game.land.point(market)
				game.cam.position=town+Vector3(44,15,38)
				game.cam.look_at(town)
				c.hour=23.
				c.light_timer=0.
				c.advance(game,0.)
				assert(get_first_node_in_group("lit_windows").material_override.emission_energy_multiplier>.5)
				await shot("town")
		print(scene," weather passed")
		game.queue_free()
		await create_timer(.28).timeout
	quit()
