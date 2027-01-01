extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var prefix := "upgrade/" if "upgrade" in OS.get_cmdline_user_args() else ""
	var start := Time.get_ticks_msec()
	var game=load("res://"+prefix+"valley.tscn").instantiate()
	print("Construct ms ",Time.get_ticks_msec()-start)
	root.add_child(game)
	print("Ready ms ",Time.get_ticks_msec()-start," tiles ",game.land.tiles.size())
	await RenderingServer.frame_post_draw
	print("First draw ms ",Time.get_ticks_msec()-start)
	var worst := 0
	for i in 150:
		var now := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		worst=maxi(worst,Time.get_ticks_msec()-now)
		if game.land.tiles.size()>=69 and game.land.pending.is_empty() and game.land.streaming.queue.is_empty(): break
	print("Loaded ms ",Time.get_ticks_msec()-start," tiles ",game.land.tiles.size()," longest frame ms ",worst)
	quit()
