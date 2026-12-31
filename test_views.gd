extends SceneTree
func _initialize():run.call_deferred()

func capture(game,tag:String):
	for frame in 12:
		game.views.update(game,.11)
		await RenderingServer.frame_post_draw
	print(tag," ",game.cam.position," FOV ",game.cam.fov)
	root.get_texture().get_image().save_png("res://camera_"+tag+".png")

func run():
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.hud.hide()
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_C
	var v=game.views
	for mode in 5:
		if mode>0:game._unhandled_key_input(key)
		assert(v.mode==mode)
		await capture(game,v.NAMES[mode].replace(" ","_"))
		assert(v.active==mode)
	key.keycode=KEY_B
	Input.parse_input_event(key)
	await process_frame
	await capture(game,"rear")
	assert(v.active==v.REAR)
	key.pressed=false
	Input.parse_input_event(key)
	await process_frame
	v.cycle(game)
	assert(v.mode==v.FAR)
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_RIGHT
	mouse.pressed=true
	game._unhandled_input(mouse)
	var move:=InputEventMouseMotion.new()
	move.relative=Vector2(1500,45)
	game._unhandled_input(move)
	v.place(game,.11,0,false,false)
	assert(v.dragging and absf(v.orbit)>.2)
	mouse.pressed=false
	game._unhandled_input(mouse)
	assert(not v.dragging)
	game.velocity=Vector2(0,-63)
	for i in 70:v.update(game,.11)
	assert(game.cam.fov>69. and not v.looking)
	await capture(game,"fast")
	var blur
	for child in game.get_children():
		if child.get_script()==preload("res://speed_blur.gd"):blur=child
	assert(blur.visible and blur.strength>0.)
	v.place(game,.11,1,false,false)
	blur._process(.016)
	assert(not blur.visible)
	v.place(game,1.,0,false,false)
	game.drive.landing(8.)
	v.update(game,.11)
	assert(v.kick.y<-.01)
	game.drive.impact(Vector2(22,0),Vector2.LEFT,-PI/2)
	v.update(game,.11)
	assert(absf(v.kick.x)>.01)
	game.land.shift(640)
	game.p=Vector2(game.land.axis(640.).x+32.,-4.)
	game.heading=-PI/2
	game.velocity=Vector2.ZERO
	game.align_vehicle()
	v.place(game,1.,0,false,false)
	assert(v.extension<.8)
	await capture(game,"pump")
	print("Camera checks passed")
	quit()
