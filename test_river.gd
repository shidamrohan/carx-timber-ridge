extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://jungle.png")
	for frame in 8:
		await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	for frame in 60:
		game._physics_process(.016)
		await RenderingServer.frame_post_draw
	print("Static crossing view, ms/frame: ",(Time.get_ticks_usec()-start)/60000.0)
	var wet_frames := 0
	var exited := false
	for i in 220:
		game.p=game.land.roads.sample(0,i/7160.0)
		game.velocity=Vector2.from_angle(game.heading)*15
		game._physics_process(.016)
		if game.land.wet(game.p):
			wet_frames+=1
			assert(game.velocity.length()<15)
			if wet_frames==22:
				assert(game.spray.emitting)
				game.camera_follow(1)
				for j in 24:
					await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://crossing.png")
		elif wet_frames>0:
			exited=true
	assert(wet_frames>22 and exited)
	print("Heartland ford passed. Wet samples ",wet_frames)
	quit()
