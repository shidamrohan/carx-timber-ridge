extends SceneTree

func _initialize():
	run.call_deferred()

func mouse(map,at,button,down=true):
	var e := InputEventMouseButton.new()
	e.position=at
	e.button_index=button
	e.pressed=down
	map._input(e)

func run():
	var prefix := "upgrade/" if "upgrade" in OS.get_cmdline_user_args() else ""
	var game=load("res://"+prefix+"valley.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var map=game.atlas
	assert(not game.gps.target.is_finite())
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+prefix+"free_drive.png")
	var m := InputEventKey.new()
	m.pressed=true
	m.keycode=KEY_M
	game._unhandled_key_input(m)
	game.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+prefix+"explore.png")
	map.key(KEY_L)
	assert(not map.labels)
	map.key(KEY_L)
	map.magnify(map.MID,2.2)
	map.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+prefix+"detail.png")
	map.key(KEY_HOME)
	await RenderingServer.frame_post_draw
	var pos=map.screen(map.PLACES["Cedar Hollow"])
	mouse(map,pos,1)
	mouse(map,pos,1,false)
	assert(game.gps.title=="Cedar Hollow" and game.gps.path.size()>10)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://"+prefix+"world_map.png")
	var toggle := InputEventKey.new()
	toggle.keycode=KEY_M
	toggle.pressed=true
	game._unhandled_key_input(toggle)
	game._physics_process(.016)
	await RenderingServer.frame_post_draw
	assert(not map.visible and game.gps.path.size()>10)
	root.get_texture().get_image().save_png("res://"+prefix+"gps_preview.png")
	game._unhandled_key_input(toggle)
	map.key(KEY_HOME)
	mouse(map,pos,MOUSE_BUTTON_WHEEL_UP)
	assert(map.zoom>1 and map.screen(game.gps.target).distance_to(pos)<1)
	mouse(map,map.MID,1)
	var move := InputEventMouseMotion.new()
	move.position=map.MID+Vector2(60,40)
	map._input(move)
	mouse(map,move.position,1,false)
	assert(game.gps.title=="Cedar Hollow" and map.screen(game.gps.target).distance_to(pos)>20)
	mouse(map,map.MID,2)
	assert(game.gps.path.is_empty())
	mouse(map,map.MID,1)
	mouse(map,map.MID,1,false)
	assert(game.gps.target.distance_to(map.focus)<1)
	map.key(KEY_F)
	assert(map.focus==game.p)
	map.key(KEY_HOME)
	assert(map.zoom==1)
	var destination=map.PLACES["Cedar Hollow"]
	map.click(map.screen(destination))
	map.key(KEY_ENTER)
	assert(not map.visible and game.p.distance_to(destination)<70 and not game.gps.target.is_finite())
	game.reset_car()
	assert(game.velocity==Vector2.ZERO)
	print("Free roam, map input, navigation, recovery and travel passed")
	quit()
