extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var upgrade := "upgrade" in OS.get_cmdline_user_args()
	var prefix := "upgrade/" if upgrade else ""
	var game=load("res://"+prefix+"valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	assert(game.truck.series_ii)
	assert(game.daylight.sun.shadow_enabled)
	var land=game.land
	var focus := Vector2(4050,2450) if upgrade else Vector2(-1200,-4000)
	game.teleport(focus,Vector2.RIGHT,1)
	for i in 10: land.stream(focus,true)
	var best := INF
	var center := Vector3.ZERO
	var face := Vector3.ZERO
	var count := 0
	for tile in land.tiles.values():
		var node := tile.get_node_or_null("DisplacedCliffs") as MultiMeshInstance3D
		if not node: continue
		assert(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		var mm := node.multimesh
		var data := mm.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		assert(vertices.size()>3000)
		for i in normals.size():
			assert(normals[i].is_normalized() and vertices[i].is_finite())
		for j in mm.instance_count:
			count+=1
			var pose:=mm.get_instance_transform(j)
			var d:=Vector2(pose.origin.x,pose.origin.z).distance_to(focus)
			if d<best:
				best=d
				center=pose.origin
				face=pose.basis.x.normalized() if upgrade else -pose.basis.x.normalized()
	assert(count>0)
	print(prefix,"cliffs ",count," nearest ",center)
	if DisplayServer.get_name()!="headless":
		game.hud.hide()
		game.cam.position=center+face*(49. if upgrade else 23.)+Vector3.UP*(23. if upgrade else 5.)
		game.cam.look_at(center+Vector3.UP*(15. if upgrade else 3.))
		game.cam.fov=52.
		for i in 8: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://"+prefix+"cliff_view.png")
		if upgrade:
			var rocks: Array = land.props.crags
			assert(rocks.size()>0)
			var entry: Transform3D=rocks[0]
			var centerline: Vector3=(entry.origin+rocks[1].origin)*.5-Vector3.UP*3.
			var forward: Vector3=-entry.basis.z.normalized()
			var portal:=Vector2(centerline.x,centerline.z)
			game.teleport(portal,Vector2(forward.x,forward.z),1)
			for j in 10: land.stream(portal,true)
			game.cam.position=centerline-forward*32.+Vector3.UP*3.8
			game.cam.look_at(centerline+Vector3.UP*5.)
			for j in 8: await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://upgrade/tunnel_view.png")
	print("Cliff checks passed")
	quit()
