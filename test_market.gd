extends SceneTree

func _initialize():run.call_deferred()

func capture(file:String):
	if DisplayServer.get_name()=="headless":return
	for i in 12:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+file+".png")

func run():
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var stop=game.land.stations[2]
	var paint_count:=0
	for part in game.truck.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat=part.get_active_material(i)
			if mat is ShaderMaterial and mat.shader==preload("res://evo_paint.gdshader"):
				assert(part.mesh.surface_get_material(i).resource_name.begins_with("Rally red pearl"))
				paint_count+=1
	assert(paint_count>0 and game.truck.reflections.box_projection)
	print("Red paint surfaces ",paint_count)
	game.land.shift(512)
	game.update_weather(0.)
	game.hud.hide()
	for j in [0,5,10]:
		game.p=Vector2(game.land.axis(640.).x+36.,-116.-j)
		game.heading=-PI/2
		game.align_vehicle()
		game.cam.position=game.truck.position+Vector3(3.45,3.55,-4.15)
		game.cam.look_at(game.truck.position+Vector3.UP*.78)
		game.cam.fov=40.
		await capture("pearl_"+str(j))
	game.hud.show()
	for z in range(-24,25):
		var lane=stop.to_global(Vector3(z,0,20.))
		assert(stop.contact(lane)==Vector2.ZERO)
		assert(game.land.paved(Vector2(lane.x,lane.z)))
	assert(stop.contact(stop.to_global(Vector3(12.,0,23.)))!=Vector2.ZERO)
	for side in [-1.,1.]:
		var p=stop.to_global(Vector3(side*18.5,0,-12.75))
		game.p=Vector2(p.x,p.z)
		game.heading=0.
		game.step(.016,0,0,false,false)
		game.views.place(game,1.,0,false,false)
		assert(game.can_park)
		await capture("parking")
		game.park()
		assert(game.visiting==stop)
		var before:Vector3=game.truck.position
		for i in 61:
			var q:=Vector2(side*18.5*(1.-i/60.),-9.65)
			assert(stop.walkable(q))
			game.foot=q
		game.yaw=0.
		game.walk(0.)
		await capture("market_entry")
		for i in 42:
			game.foot.y-=.1
			assert(stop.walkable(game.foot))
		assert(not stop.walkable(Vector2(0,-16)) and not stop.walkable(Vector2(4,-11.5)))
		game.walk(0.)
		await capture("market")
		game.return_to_car()
		assert(game.visiting==null and game.truck.position.distance_to(before)<.01)
	print("Parking, shop access and return passed")
	quit()
