extends SceneTree
func _initialize():run.call_deferred()
func run():
	var room=preload("res://garage.tscn").instantiate()
	room.collection=preload("res://collection.gd").new("user://test_garage.cfg")
	root.add_child(room)
	for id in 6:
		room.select(id)
		room.reset()
		room.hover=1
		room.adjust(1)
		room.hover=6
		room.adjust(1)
		assert(room.collection.power()>room.collection.POWER[id])
		room.reset()
		room.hover=-1
		if DisplayServer.get_name()!="headless":
			for j in 12:await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/bay%d.png"%id)
		room.collection.builds[id]=[2,1,2,2,2,4,3,1,7,7]
		room.refresh()
		var d=preload("res://evo_drive.gd").new()
		room.collection.setup(d)
		assert(d.power_scale>room.collection.POWER[id] and d.drivetrain==1)
		assert(room.car.wheels.size()==4 and room.car.calipers.size()==4)
		var v:=Vector2.ZERO
		for j in 90:
			v=d.step(1./60.,v,0.,1.,0.,false,1.,false,0.,false,false)
			d.pose(room.car,Vector3.ZERO,Basis.IDENTITY,func(q):return Vector3(q.x,0,q.y))
			room.car.animate(v.x,.25,true,true,d.rpm)
		assert(v.x>4. and absf(room.car.wheels[0].global_position.y-d.radius)<.008)
		print("Drive passed ",id," ",v.x)
	assert(room.collection.save()==OK)
	var restored=preload("res://collection.gd").new("user://test_garage.cfg")
	assert(restored.active==5 and restored.builds==room.collection.builds)
	room.queue_free()
	await create_timer(.3).timeout
	for scene in ["valley","upgrade/valley","highway/drive","highway/mission"]:
		var game=load("res://"+scene+".tscn").instantiate()
		restored.active=1 if scene=="valley" else (3 if scene=="upgrade/valley" else (2 if scene=="highway/drive" else 5))
		game.truck.collection=restored
		root.add_child(game)
		game.set_physics_process(false)
		assert(game.drive.power_scale==restored.power() and game.drive.drivetrain==1)
		for i in 12:game._physics_process(1./60.)
		assert(game.truck.global_transform.is_finite())
		if DisplayServer.get_name()!="headless":
			for i in 6:await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/roadbuild%d.png"%restored.active)
		print(scene," saved vehicle passed")
		game.queue_free()
		await create_timer(.28).timeout
	print("Collection passed")
	quit()
