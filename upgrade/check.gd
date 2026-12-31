extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://upgrade/valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var roads=game.land.roads
	var land=game.land
	var radii := FileAccess.open("res://upgrade/spline-audit.csv",FileAccess.WRITE)
	radii.store_csv_line(["Route","Tier","Width m","Design radius m","Estimated tightest radius m","Review"])
	var csv := FileAccess.open("res://upgrade/road-survey.csv",FileAccess.WRITE)
	csv.store_csv_line(["Route","Length (km)","Full width (m)","Maximum absolute grade (%)","Samples under water","Centerline obstruction samples"])
	for id in roads.lines.size():
		var tier: int=roads.tiers[id]
		var minimum: float=roads.Profiles.MIN_RADIUS[tier]
		assert(roads.WIDTHS[id]*2==roads.Profiles.WIDTH[tier])
		var radius := INF
		var length: float=roads.lengths[id][-1]
		for m in range(10,int(length)-10,5):
			var a: Vector2=roads.sample(id,(m-10.)/length)
			var b: Vector2=roads.sample(id,m/length)
			var c: Vector2=roads.sample(id,(m+10.)/length)
			var twice_area := absf((b-a).cross(c-a))
			if twice_area>.001:
				radius=minf(radius,a.distance_to(b)*b.distance_to(c)*a.distance_to(c)/(2.*twice_area))
		radii.store_csv_line([roads.NAMES[id],str(tier),str(roads.WIDTHS[id]*2),str(minimum),"%.1f"%radius,"Tight curve" if radius<minimum else ""])
		var worst := 0.
		var location := Vector2.ZERO
		var water := 0
		var missing := 0
		var hits := 0
		var count := ceili(roads.lengths[id][-1]/4.)
		var last: float=land.ground(roads.sample(id,0))
		var step: float=roads.lengths[id][-1]/count
		for i in range(count+1):
			var v: Vector2=roads.sample(id,float(i)/count)
			assert(v.abs().x<6000 and v.abs().y<5400)
			if roads.kind(v)<roads.TYPES[id]:
				missing+=1
			if land.collision(v)!=Vector2.ZERO: hits+=1
			if land.wet(v):
				water+=1
			var h: float=land.ground(v)
			if roads.NAMES[id] in ["Crossvale Parkway","Orchard Lane"]: h+=game.Flyover.lift(v)
			if absf(h-last)/step>worst:
				worst=absf(h-last)/step
				location=v
			last=h
		print(roads.NAMES[id]," ",roads.lengths[id][-1],"m, hits ",hits," gaps ",missing," wet ",water," max grade ",worst," near ",location)
		csv.store_csv_line([roads.NAMES[id],"%.3f"%(roads.lengths[id][-1]*.001),"%.1f"%(roads.WIDTHS[id]*2),"%.2f"%(worst*100),str(water),str(hits)])
		assert(missing==0 and hits==0)
		var graph=game.gps.graph
		assert(not graph.get_id_path(0,graph.get_closest_point(roads.sample(id,.5))).is_empty())
		if roads.TYPES[id]>=2:
			assert(water==0)
	csv.close()
	radii.close()
	assert(land.props.fuel.size()==7 and land.props.monuments.size()==7)
	print("FUEL ",land.props.fuel," BRIDGES ",land.bridges.size()," JUMPS ",land.jumps)
	if DisplayServer.get_name()=="headless":
		game.queue_free()
		await create_timer(.35).timeout
		quit()
		return
	var vp := SubViewport.new()
	vp.size=Vector2i(1792,1280)
	vp.disable_3d=true
	root.add_child(vp)
	var page := preload("res://upgrade/overview.gd").new()
	page.land=land
	vp.add_child(page)
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://upgrade/Timber-Ridge.png")
	for i in [0,1,2,3]:
		game.visit(i)
		game.hud.queue_redraw()
		for frame in 4:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://upgrade/region_%d.png"%i)
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_T
	game._unhandled_key_input(key)
	assert(game.rain)
	for index in game.DRY.size():
		assert(game.WET[index]!=game.DRY[index])
	game.p=land.jumps[0]
	game.velocity=Vector2.from_angle(game.heading)*20
	game._physics_process(1./60)
	assert(game.air>0)
	game._unhandled_key_input(key)
	assert(not game.rain)
	print("Wet grip switch and jump lift passed")
	for id in [7]:
		game.select_route(id)
		assert(roads.kind(game.p)==roads.TYPES[id])
		for j in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://upgrade/road_%d.png"%id)
		game.velocity=Vector2.from_angle(game.heading)*32.
		game.gps.set_destination(game.p,roads.sample(id,.12),roads.NAMES[id])
		for frame in 24:
			game._physics_process(1./60)
			await RenderingServer.frame_post_draw
		assert(game.gps.path.size()>1)
		assert(game.cam.position.distance_to(game.truck.position)<9.)
		root.get_texture().get_image().save_png("res://upgrade/road_motion_%d.png"%id)
	game.map_open=true
	game.atlas.show()
	game.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://upgrade/world_map.png")
	print("All road checks passed")
	quit()
