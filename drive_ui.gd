extends Node2D
const Pref=preload("res://preferences.gd")
const LIME:=Color("daff55")
const INK:=Color("0a121bf7")
const MUTED:=Color("adbecb")
const ITEMS:=["Resume drive","Photo mode","Cinematic camera","Settings","Keyboard","My garage","Main menu"]
var game
var menu:=false
var page:=""
var selected:=0
var listening:=false
var hint:=""
var yaw:=0.
var pitch:=.19
var radius:=6.
var lens:=48.
var elapsed:=0.
var dragging:=false
var clean:=false
var hidden_nodes:=[]
var saved_cam:Transform3D
var saved_fov:=0.
var bold:=FontVariation.new()
var old_mouse:=Input.MOUSE_MODE_VISIBLE

func _ready():
	name="DriveInterface"
	process_mode=Node.PROCESS_MODE_ALWAYS
	z_index=1000
	game=get_parent()
	menu=not ("drive" in game)
	Pref.read()
	if not menu:preload("res://materials.gd").release.call_deferred()
	Pref.apply(game)
	bold.base_font=ThemeDB.fallback_font
	if not menu and "--benchmark" in OS.get_cmdline_user_args():benchmark.call_deferred()
	bold.variation_embolden=.9

func benchmark():
	await RenderingServer.frame_post_draw
	print("First frame ms ",Time.get_ticks_msec()," scene ",game.scene_file_path)
	for warmup in 8:await RenderingServer.frame_post_draw
	print("Warm-up complete ms ",Time.get_ticks_msec())
	var times:=[]
	for i in 150:
		var start:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		times.append((Time.get_ticks_usec()-start)*.001)
	times.sort()
	print("Frame ms median %.2f p95 %.2f max %.2f"%[times[75],times[142],times[-1]])
	get_tree().quit()

func _exit_tree():
	if page!="":
		get_tree().paused=false
		Input.mouse_mode=old_mouse

func open(next:String):
	if page=="":
		if not menu:game.views.release()
		old_mouse=Input.mouse_mode
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	page=next
	listening=false
	selected=0
	hint=""
	get_tree().paused=page not in ["","film"]
	if page=="":
		Input.mouse_mode=old_mouse
	elif page in ["photo","film"]:
		saved_cam=game.cam.transform
		saved_fov=game.cam.fov
		elapsed=0.
		clean=false
		dragging=false
		yaw=0.
		pitch=.19
		radius=6.
		lens=48.
		for item in [game.hud,game.get("info")]:
			if item and item.visible:
				hidden_nodes.append(item)
				item.hide()
		view()
	queue_redraw()

func leave_camera():
	game.cam.transform=saved_cam
	game.cam.fov=saved_fov
	for item in hidden_nodes:item.show()
	hidden_nodes.clear()
	if page=="film":game.views.place(game,1.,0,false,false)
	open("")

func view():
	var cam:Camera3D=game.cam
	var car:Node3D=game.truck
	var anchor:=car.position+Vector3.UP*.82
	var angle:=yaw if page=="photo" else sin(elapsed*.31)*1.15
	var height:=pitch if page=="photo" else .22+.105*sin(elapsed*.53)
	var arm:=Vector3(sin(angle)*cos(height),sin(height),cos(angle)*cos(height))
	var eye:Vector3=anchor+car.basis*arm*(radius if page=="photo" else 7.+sin(elapsed*.48))
	if page=="photo":game.views.extension=1.
	cam.position=game.views.clear_arm(game,anchor,eye,.016)
	if cam.position.distance_to(anchor)>.1:cam.look_at(anchor,Vector3.UP)
	cam.fov=lens if page=="photo" else 44.+sin(elapsed*.45)*5.
	cam.reset_physics_interpolation()

var report:=""
var frames:=0
var peak:=0
var last:=0
var since:=0
func monitor():
	var now:=Time.get_ticks_usec()
	if last:peak=maxi(peak,now-last)
	last=now
	frames+=1
	if now-since<500000:return
	var fps:=frames*1e6/(now-since)
	report="%d FPS   %.1f ms"%[roundi(fps),1000./fps]
	if Pref.values[14]==2:
		var draws:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var vram:=Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.
		var land=game.land
		var chunks:int=land.chunks.size() if "chunks" in land else land.tiles.size()
		report+="   Peak %.1f ms   %d draws   %d tiles   %s"%[peak*.001,draws,chunks,("%.0f MB GPU"%vram) if vram>0 else "GPU memory n/a"]
	frames=0
	peak=0
	since=now
	queue_redraw()

func _process(dt):
	if not menu and page=="" and Pref.values[14] and not game.map_open:
		if not since:since=Time.get_ticks_usec()
		monitor()
	elif since:
		last=0
		since=0
		frames=0
		peak=0
		report=""
		queue_redraw()
	if page in ["film","photo"]:
		elapsed+=dt
		if page=="photo":
			yaw+=Input.get_axis("ui_left","ui_right")*dt*1.5
			pitch=clampf(pitch+Input.get_axis("ui_down","ui_up")*dt,.015,1.3)
		view()
	elif page=="settings" and selected>=6:queue_redraw()

func capture():
	if clean:return
	clean=true
	queue_redraw()
	await RenderingServer.frame_post_draw
	var file:="user://TR_"+Time.get_datetime_string_from_system().replace(":","-")+"_"+str(Time.get_ticks_msec())+".png"
	var err:=get_viewport().get_texture().get_image().save_png(file)
	clean=false
	hint="Saved   "+file if err==OK else "Could not save"
	queue_redraw()

func rows()->int:
	if page=="pause":return ITEMS.size()
	return Pref.NAMES.size()+1 if page=="keys" else Pref.LABELS.size()+1

func activate(dir:=1):
	if page=="pause":
		match selected:
			0:open("")
			1:open("photo")
			2:open("film")
			3:open("settings")
			4:open("keys")
			5,6:
				var file:="res://garage.tscn" if selected==5 else "res://modes.tscn"
				open("")
				get_tree().change_scene_to_file(file)
	elif page=="settings":
		if selected==Pref.values.size():open("keys")
		else:
			Pref.values[selected]=posmod(Pref.values[selected]+dir,Pref.count(selected))
			Pref.apply(game)
			Pref.save()
	elif page=="keys":
		if selected==Pref.KEYS.size():
			Pref.bindings=Pref.KEYS.duplicate()
			Pref.save()
		else:listening=true
	queue_redraw()

func back():
	if listening:listening=false
	elif page=="keys":open("settings")
	elif menu or page=="pause":open("")
	else:open("pause")
	queue_redraw()

func pad_key(event)->int:
	if event is InputEventJoypadButton and event.pressed:
		return {JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(event.button_index,0)
	return 0

func _input(event):
	var key:int=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	var pad:=pad_key(event)
	if page=="":
		if menu:return
		if game.map_open:
			if game.atlas.searching:
				if pad!=0:
					if pad==KEY_ESCAPE:game.atlas.searching=false
					elif pad==KEY_ENTER:game.atlas.route_to(game.atlas.match_index)
					elif pad in [KEY_DOWN,KEY_UP]:game.atlas.match_index=posmod(game.atlas.match_index+(1 if pad==KEY_DOWN else -1),maxi(1,game.atlas.matches.size()))
					game.atlas.queue_redraw()
					get_viewport().set_input_as_handled()
				return
			if pad==KEY_ESCAPE or key==Pref.bindings[Pref.KEYS.find(KEY_M)]:send_key(KEY_ESCAPE)
			elif pad==KEY_ENTER:game.atlas.key(KEY_SLASH)
			elif pad in [KEY_LEFT,KEY_RIGHT]:game.atlas.key(KEY_TAB)
			return
		if "mission" in game and (game.result!="" or game.visiting!=null):return
		if event is InputEventJoypadButton and event.pressed:
			match event.button_index:
				JOY_BUTTON_START:key=KEY_ESCAPE
				JOY_BUTTON_RIGHT_STICK:send_key(KEY_C)
				JOY_BUTTON_GUIDE,JOY_BUTTON_MISC1:
					if not ("mission" in game):send_key(KEY_M)
		match key:
			KEY_ESCAPE:open("pause")
			KEY_F11:open("photo")
			KEY_F12:open("film")
			_:
				if key!=0:
					var i:=Pref.bindings.find(key)
					if i>=0 and Pref.KEYS[i]!=key:send_key(Pref.KEYS[i])
					elif i<0 and Pref.KEYS.has(key):get_viewport().set_input_as_handled()
				return
		get_viewport().set_input_as_handled()
		return
	if page=="film":
		if key in [KEY_ESCAPE,KEY_F12,KEY_F11,KEY_M,KEY_C,KEY_P,Pref.bindings[Pref.KEYS.find(KEY_M)]] or pad==KEY_ESCAPE:
			leave_camera()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if pad:key=pad
	if page=="photo":
		if key in [KEY_ESCAPE,KEY_F11]:leave_camera()
		elif key in [KEY_ENTER,KEY_KP_ENTER]:capture()
		elif key in [KEY_MINUS,KEY_EQUAL]:lens=clampf(lens+(3 if key==KEY_MINUS else -3),20.,86.)
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_LEFT:dragging=event.pressed
			elif event.pressed:radius=clampf(radius+(-.5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .5),3.2,16.)
		elif event is InputEventMouseMotion and dragging:
			yaw+=event.relative.x*.008
			pitch=clampf(pitch+event.relative.y*.006,.015,1.3)
		return
	if key==KEY_ESCAPE:back();return
	if listening:
		if key and not pad:
			if key in [KEY_ESCAPE,KEY_F11,KEY_F12,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_TAB,KEY_H,KEY_T,KEY_Y,KEY_U,KEY_J,KEY_K,KEY_Z,KEY_V,KEY_P,KEY_F10,KEY_COMMA,KEY_PERIOD,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_BACKSPACE] or (key>=KEY_F1 and key<=KEY_F9):
				hint="Reserved key. Choose another."
			else:
				var old:=Pref.bindings.find(key)
				if old>=0:Pref.bindings[old]=Pref.bindings[selected]
				Pref.bindings[selected]=key
				listening=false
				hint=""
				Pref.save()
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==1:
		if Rect2(860,55,90,54).has_point(event.position):back();return
		if Rect2(350,127,580,rows()*row_h()).has_point(event.position):
			selected=floori((event.position.y-127)/row_h())
			activate(-1 if event.position.x<790 else 1)
	match key:
		KEY_UP,KEY_DOWN:selected=posmod(selected+(1 if key==KEY_DOWN else -1),rows())
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:activate()
		KEY_LEFT,KEY_RIGHT:
			if page=="settings":activate(-1 if key==KEY_LEFT else 1)
	queue_redraw()

func send_key(code:int):
	var press:=InputEventKey.new()
	press.pressed=true
	press.keycode=code
	game._unhandled_key_input(press)
	get_viewport().set_input_as_handled()

func row_h()->float:return 64. if page=="pause" else 501./rows()

func label(x:float,y:float,s:String,px:int,color:=Color.WHITE,strong:=false):
	draw_string(bold if strong else ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw():
	if page=="" and report!="":
		draw_rect(Rect2(16,12,615 if Pref.values[14]==2 else 166,30),INK)
		label(27,33,report,15,LIME)
	if page=="" or clean:return
	if page=="film":
		for y in [0,666]:draw_rect(Rect2(0,y,1280,54),Color.BLACK)
		return
	if page=="photo":
		draw_rect(Rect2(0,652,1280,68),INK)
		label(38,694,"PHOTO",21,LIME,true)
		label(165,693,hint if hint!="" else "Drag   Orbit      Scroll   Distance      − / +   Lens      Enter   Save PNG      Esc   Drive",17)
		return
	draw_rect(Rect2(0,0,1280,720),Color("050b1490"))
	draw_rect(Rect2(326,43,628,632),INK)
	draw_rect(Rect2(326,43,628,4),LIME)
	label(352,99,{"pause":"PAUSED","settings":"SETTINGS","keys":"KEYBOARD"}[page],32,LIME,true)
	label(864,94,"Back   ×",16,MUTED)
	for i in rows():
		var y:=127+row_h()*i
		var active:=selected==i
		var left:=""
		var right:=""
		if page=="pause":left=ITEMS[i];right="→"
		elif page=="keys":
			left=Pref.NAMES[i] if i<Pref.NAMES.size() else "Restore default keys"
			if i<Pref.NAMES.size():right="Press a key" if listening and active else OS.get_keycode_string(Pref.bindings[i])
		elif i==Pref.values.size():left="Keyboard";right="→"
		else:
			left=Pref.LABELS[i]
			var n:int=Pref.values[i]
			if i in [3,4]:right=str(n*10)+"%"
			elif i==12:right="%.1f%%"%(n*2.5)
			elif i==6:right="No input" if Pref.device()<0 else Input.get_joy_name(Pref.device()).left(17)
			elif i in [7,8,9]:
				var raw:=0. if Pref.device()<0 else Input.get_joy_axis(Pref.device(),n)
				right="Axis %d    %+.2f"%[n,raw]
			else:right=Pref.OPTIONS[i][n]
			right="‹   "+right+"   ›"
		if active:draw_rect(Rect2(350,y,580,row_h()-1),LIME)
		label(368,y+row_h()*.5+6,left,19 if page=="pause" else 16,INK if active else Color.WHITE,active)
		label(700,y+row_h()*.5+6,right,16,INK if active else MUTED)
	label(352,656,hint if hint!="" else "↑ ↓   Select       ← →   Adjust       Enter   Confirm       Esc   Back",15,MUTED)
