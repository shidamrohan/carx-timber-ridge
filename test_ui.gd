extends SceneTree
func _initialize():run.call_deferred()
func snap(tag:String):
	for i in 6:await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/ui_"+tag+".png")
func key(code:int,unicode:=0):
	var k:=InputEventKey.new()
	k.keycode=code
	k.unicode=unicode
	k.pressed=true
	root.push_input(k)
	k.pressed=false
	root.push_input(k)
const Pref=preload("res://preferences.gd")
func pad(button:int):
	var press:=InputEventJoypadButton.new()
	press.button_index=button
	press.pressed=true
	root.push_input(press)
	press.pressed=false
	root.push_input(press)
func run():
	Pref.path="user://ui_test_settings.cfg"
	Pref.loaded=true
	assert(Pref.pedal(-1.,2)==1. and Pref.pedal(1.,2)==0.)
	var gps:=preload("res://navigation.gd").new()
	gps.path=PackedVector2Array([Vector2.ZERO,Vector2(85,0),Vector2(85,150)])
	assert(gps.guidance(0.)[1]=="Turn right")
	var menu=load("res://modes.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	await snap("main")
	key(KEY_S)
	assert(paused and menu.ui.page=="settings")
	await snap("settings")
	menu.ui.selected=0
	key(KEY_RIGHT)
	assert(Pref.values[0]==3 and root.msaa_3d==Viewport.MSAA_4X)
	key(KEY_RIGHT)
	assert(Pref.values[0]==0 and root.msaa_3d==Viewport.MSAA_DISABLED)
	key(KEY_LEFT)
	key(KEY_LEFT)
	menu.ui.selected=14
	key(KEY_LEFT)
	assert(Pref.values[14]==2)
	menu.ui.selected=Pref.LABELS.size()
	key(KEY_ENTER)
	assert(menu.ui.page=="keys")
	key(KEY_ENTER)
	key(KEY_O)
	assert(Pref.bindings[0]==KEY_O)
	Pref.bindings=Pref.KEYS.duplicate()
	Pref.loaded=false
	Pref.read()
	assert(Pref.bindings[0]==KEY_O)
	menu.ui.selected=Pref.KEYS.size()
	key(KEY_ENTER)
	assert(Pref.bindings==Pref.KEYS)
	key(KEY_ESCAPE)
	assert(menu.ui.page=="settings")
	key(KEY_ESCAPE)
	assert(not paused)
	key(KEY_1)
	assert(menu.loading)
	await snap("load")
	for i in 300:
		await process_frame
		if is_instance_valid(current_scene) and "drive" in current_scene:break
	var game=current_scene
	assert(game!=null and "drive" in game)
	var ui=game.get_node("DriveInterface")
	await create_timer(.62).timeout
	assert("FPS" in ui.report and "draws" in ui.report)
	await snap("drive")
	pad(JOY_BUTTON_START)
	assert(paused and ui.page=="pause")
	pad(JOY_BUTTON_DPAD_DOWN)
	assert(ui.selected==1)
	pad(JOY_BUTTON_B)
	assert(not paused)
	key(KEY_ESCAPE)
	assert(paused and ui.page=="pause")
	await snap("pause")
	key(KEY_ENTER)
	assert(not paused)
	key(KEY_M)
	assert(game.map_open)
	key(KEY_SLASH)
	for letter in "amber":key(letter.to_upper().unicode_at(0),letter.unicode_at(0))
	assert(game.atlas.query=="amber" and game.atlas.matches.size()>0)
	await snap("search")
	key(KEY_ENTER)
	assert(game.gps.target.is_finite())
	key(KEY_M)
	await snap("gps")
	key(KEY_F11)
	assert(paused and ui.page=="photo")
	await snap("photo")
	if DisplayServer.get_name()!="headless":
		key(KEY_ENTER)
		await process_frame
		await process_frame
		assert(ui.hint.begins_with("Saved"))
	key(KEY_ESCAPE)
	key(KEY_F12)
	assert(ui.page=="film" and not paused)
	await snap("film")
	key(KEY_F12)
	assert(ui.page=="" and game.hud.visible)
	game.queue_free()
	await create_timer(.3).timeout
	for scene in ["upgrade/valley","highway/drive","highway/mission"]:
		game=load("res://"+scene+".tscn").instantiate()
		root.add_child(game)
		current_scene=game
		await process_frame
		ui=game.get_node("DriveInterface")
		key(KEY_ESCAPE)
		assert(paused and ui.page=="pause")
		key(KEY_ESCAPE)
		key(KEY_F11)
		assert(paused and not game.hud.visible)
		key(KEY_F11)
		key(KEY_F12)
		assert(not paused and ui.page=="film")
		key(KEY_F12)
		assert(game.hud.visible)
		game.queue_free()
		await create_timer(.35).timeout
		print(scene," UI checks passed")
	print("UI checks passed")
	quit()
