extends SceneTree
func _initialize():run.call_deferred()
func run():
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.hud.hide()
	var c=game.climate
	c.hour=15.
	c.intensity=0.
	c.target=0.
	c.wetness=0.
	c.advance(game,0.)
	game.update_weather(0.)
	game.align_vehicle()
	game.cam.fov=32.
	for sign_z in [1,-1]:
		game.cam.position=game.truck.to_global(Vector3(-3.8,1.72,5.45*sign_z))
		game.cam.look_at(game.truck.to_global(Vector3(0,.71,0)))
		for i in 15:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/detail%d.png"%sign_z)
	game.queue_free()
	await create_timer(.25).timeout
	quit()
