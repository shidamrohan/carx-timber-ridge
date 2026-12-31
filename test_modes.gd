extends SceneTree
func _initialize():run.call_deferred()
func key(code:Key):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	e.pressed=false
	Input.parse_input_event(e)
	for i in 6:await process_frame

func run():
	change_scene_to_file("res://modes.tscn")
	for i in 6:await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://choose_drive.png")
	await key(KEY_1)
	assert(current_scene.scene_file_path==("res://upgrade/valley.tscn" if "upgrade" in OS.get_cmdline_user_args() else "res://valley.tscn"))
	await key(KEY_ESCAPE)
	assert(current_scene.name=="DriveModes")
	await key(KEY_2)
	assert(current_scene.name=="Highway" and current_scene.mission)
	await key(KEY_ESCAPE)
	await key(KEY_F)
	assert(current_scene.name=="Highway" and not current_scene.mission)
	await key(KEY_ESCAPE)
	assert(current_scene.name=="DriveModes")
	print("Both modes and return to menu passed")
	quit()
