extends Node2D
const LIME:=Color("daff55")
const MUTED:=Color("b7c7d6")
const INK:=Color("0a131e")
const TITLES:=["Open World","Highway Road","Highway Free Drive","My Garage","Settings","Quit"]
const INFO:=["Explore 128.4 km² of Timber Ridge","10 km   /   Reach the pumps before empty","Endless roads   /   Changing seasons","Choose a car and tune your build","Graphics, audio and controls","Exit to desktop"]
const SHORT:=["1","2","F","G","S","Esc"]
var bold:=FontVariation.new()
var collection:=preload("res://collection.gd").new()
var selected:=0
var loading:=false
var room
var ui:=preload("res://drive_ui.gd").new()
var clock:=0.
var image:Texture2D
var scene:=""
var destination:PackedScene
const Materials=preload("res://materials.gd")
func _exit_tree():
	if loading and not destination:
		Materials.release()
		if Bake.worker.is_started():Bake.worker.wait_to_finish()
const Bake=preload("res://world_bake.gd")
var error:=""

func _ready():
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=.98
	room=preload("res://garage.tscn").instantiate()
	add_child(room)
	room.set_process_input(false)
	room.panel.hide()
	room.distance=8.95
	add_child(ui)
	var args:=OS.get_cmdline_user_args()
	if "--benchmark" in args:
		selected=1 if "mission" in args else (2 if "free" in args else 0)
		choose.call_deferred()

func _input(event):
	if loading or ui.page!="":return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		if Rect2(53,204,386,354).has_point(event.position):
			selected=floori((event.position.y-204)/59.)
			if event is InputEventMouseButton and event.button_index==1 and event.pressed:choose()
		return
	var key:int=event.keycode if event is InputEventKey and event.pressed and not event.echo else ui.pad_key(event)
	match key:
		KEY_UP,KEY_LEFT,KEY_A:selected=posmod(selected-1,6)
		KEY_DOWN,KEY_RIGHT,KEY_D,KEY_TAB:selected=posmod(selected+1,6)
		KEY_1,KEY_KP_1:selected=0;choose()
		KEY_2,KEY_KP_2:selected=1;choose()
		KEY_F:selected=2;choose()
		KEY_G,KEY_3:selected=3;choose()
		KEY_S:selected=4;choose()
		KEY_ESCAPE:
			if event is InputEventKey:get_tree().quit()
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:choose()
	queue_redraw()

func choose():
	match selected:
		3:get_tree().change_scene_to_file("res://garage.tscn")
		4:ui.open("settings")
		5:get_tree().quit()
		_:launch(selected==2)

func launch(free_drive:=false):
	if loading:return
	var path:="res://highway/"+("world" if selected==0 else "road")+".png"
	image=load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(path))
	scene="res://upgrade/valley.tscn" if "upgrade" in OS.get_cmdline_user_args() else "res://valley.tscn"
	if selected!=0:scene="res://highway/drive.tscn" if free_drive else "res://highway/mission.tscn"
	loading=true
	if selected==0:Bake.stage("upgrade/" if scene.contains("upgrade/") else "")
	Materials.prefetch(selected==0)
	room.visible=not loading
	clock=0.
	destination=null
	queue_redraw()

func _process(dt):
	clock+=dt
	if loading:
		# Present the transition before loading script-backed scenes on the main thread.
		var prepared:=Materials.collect()
		if clock>.04 and not destination:
			destination=load(scene)
			if not destination:
				error="Drive failed to load"
				room.show()
				loading=false
				Materials.release()
				if Bake.worker.is_started():Bake.worker.wait_to_finish()
		elif prepared and destination and clock>.32:
			set_process(false)
			if DisplayServer.get_name()!="headless":
				# Keep first-use shader variants and reflection captures behind the transition.
				var cover:=preload("res://drive_transition.gd").new()
				cover.photo=image
				get_tree().root.add_child(cover)
			get_tree().change_scene_to_packed(destination)
	else:
		room.turn=-.94+.32*sin(clock*.19)
		room.update_view()
		room.camera.position-=room.camera.basis.x*2.55
	queue_redraw()

func title(x:int,y:int,s:String,size:int,color:=Color.WHITE,heavy:=false):
	draw_string(bold if heavy else ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw():
	if loading:
		var offset:=28.+sin(clock*.4)*24.
		draw_texture_rect(image,Rect2(-offset,-offset*.56,1280+2.*offset,720+1.12*offset),false,Color(.74,.81,.88))
		draw_rect(Rect2(0,0,1280,66),INK)
		draw_rect(Rect2(0,556,1280,164),INK)
		title(57,43,"CARX    /    TIMBER RIDGE",20,LIME,true)
		title(57,620,TITLES[selected].to_upper(),38,Color.WHITE,true)
		title(58,658,INFO[selected],18,MUTED)
		title(1035,651,"PREPARING DRIVE",16,LIME,true)
		draw_rect(Rect2(58,681,1164,4),Color("2f424f"))
		draw_rect(Rect2(58+924*smoothstep(0.,.32,clock),681,240,4),LIME)
		return
	for i in 80:draw_rect(Rect2(i*10,0,10,720),Color(.023,.045,.074,.975*(1.-smoothstep(23.,71.,i))))
	draw_rect(Rect2(0,626,1280,94),INK)
	title(59,82,"CARX",49,LIME,true)
	title(60,117,"T I M B E R    R I D G E",17,Color.WHITE,true)
	title(59,181,"SELECT A MODE",15,MUTED,true)
	for i in 6:
		var y:=204+i*59
		var active:=i==selected
		var col:=INK if active else Color.WHITE
		if active:draw_rect(Rect2(53,y,386,55),LIME)
		else:draw_line(Vector2(57,y+56),Vector2(436,y+56),Color("425162"))
		title(73,y+36,SHORT[i],15,INK if active else MUTED,true)
		title(128,y+36,TITLES[i],23,col,true)
		if active:title(394,y+36,"→",24,col,true)
	title(59,584,INFO[selected] if error=="" else error,16,MUTED)
	title(59,680,"↑ ↓    Navigate          Enter    Select          G    Garage",17,MUTED)
	title(882,663,"EQUIPPED    /    "+collection.TYPES[collection.active].to_upper(),14,LIME,true)
	title(881,698,collection.NAMES[collection.active].to_upper(),26,Color.WHITE,true)
