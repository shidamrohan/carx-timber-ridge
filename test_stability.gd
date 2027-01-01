extends SceneTree

func _initialize():run.call_deferred()

func run():
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var d=game.drive
	var controls=game.controls
	var v:=Vector2.RIGHT*60.
	var start:=game.p as Vector2
	var pitch_peak:=0.
	var raw_peak:=0.
	d.gear=6
	game.velocity=Vector2.from_angle(game.heading)*60.
	for i in 180:
		game.step(1./60.,1.,0.,false,false)
		assert(game.velocity.length()>54. and game.cam.transform.is_finite())
		if i>30:assert(absf(game.p.x-start.x)<.4)
	print("216 km/h straight, lateral drift in metres ",absf(game.p.x-start.x))
	var flat:=func(q:Vector2):return Vector3(q.x,0.,q.y)
	for i in 90:
		var pitch:=.018 if i%2==0 else -.018
		d.pose(game.truck,Vector3.ZERO,Basis(Vector3.RIGHT,pitch),flat)
		if i>40:
			raw_peak=maxf(raw_peak,absf(pitch))
			pitch_peak=maxf(pitch_peak,absf(d.road_frame.z.y))
	print("Alternating seam pitch input / body degrees ",rad_to_deg(raw_peak)," / ",rad_to_deg(pitch_peak))
	assert(pitch_peak<raw_peak*.25)
	for i in 80:
		var height:=.025 if i%2==0 else -.025
		d.pose(game.truck,Vector3.UP*height,Basis.IDENTITY,flat)
		if i>40:assert(absf(d.last_center.y)<.008)
	d.reset()
	for i in 480:
		v=d.step(1./60.,v,0.,controls.resolve_pedals(d,1.,1.),0.,false,1.,false,0.,false,false)
	assert(v.is_zero_approx() and d.gear==1)
	print("Simultaneous throttle and brake stop passed")
	game.queue_free()
	await create_timer(.3).timeout
	quit()
