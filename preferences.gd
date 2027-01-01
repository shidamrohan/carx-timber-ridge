extends RefCounted
static var path:="user://settings.cfg"
const KEYS:=[KEY_W,KEY_S,KEY_A,KEY_D,KEY_SPACE,KEY_X,KEY_SHIFT,KEY_F,KEY_Q,KEY_E,KEY_C,KEY_G,KEY_M,KEY_R,KEY_L,KEY_I,KEY_N,KEY_B]
const NAMES:=["Accelerate","Brake / reverse","Left","Right","Handbrake","Clutch","Light throttle","Refuel","Shift down","Shift up","Camera","Gearbox","World map","Recover / retry","Lights","Ignition","Horn","Look back"]
const LABELS:=["Graphics","Motion blur","Frame limit","Master volume","Engine & tyres","Controller","Device","Steering axis","Throttle axis","Brake axis","Throttle range","Brake range","Steering dead zone","Invert steering","Performance overlay"]
const OPTIONS:=[["Low","Medium","High","Ultra"],["Off","On"],["Unlimited","60 fps","90 fps","120 fps"],[],[],["Gamepad","Wheel"],[],[],[],[],["0 to 1","−1 to 1","1 to −1","0 to −1"],["0 to 1","−1 to 1","1 to −1","0 to −1"],[],["Off","On"],["Off","FPS","Detailed"]]
const DEFAULTS:=[2,1,0,10,10,0,0,0,4,5,0,0,3,0,0]
static var values:=DEFAULTS.duplicate()
static var bindings:Array=KEYS.duplicate()
static var loaded:=false

static func count(i:int)->int:
	if i in [3,4,12]:return 11
	if i in [7,8,9]:return JOY_AXIS_MAX
	if i==6:return maxi(1,Input.get_connected_joypads().size())
	return OPTIONS[i].size()

static func read():
	if loaded:return
	loaded=true
	var cfg:=ConfigFile.new()
	if cfg.load(path)!=OK:return
	for i in values.size():values[i]=clampi(int(cfg.get_value("options",LABELS[i],DEFAULTS[i])),0,count(i)-1)
	for i in bindings.size():bindings[i]=int(cfg.get_value("keys",NAMES[i],KEYS[i]))

static func save():
	var cfg:=ConfigFile.new()
	for i in values.size():cfg.set_value("options",LABELS[i],values[i])
	for i in bindings.size():cfg.set_value("keys",NAMES[i],bindings[i])
	if cfg.save(path)!=OK:push_warning("Settings could not be saved")

static func held(key:Key)->bool:
	var i:=KEYS.find(key)
	return Input.is_key_pressed(bindings[i] if i>=0 else key)

static func device()->int:
	var ids:=Input.get_connected_joypads()
	return -1 if ids.is_empty() else ids[mini(values[6],ids.size()-1)]

static func pedal(raw:float,mode:int)->float:
	return clampf([raw,(raw+1.)*.5,(1.-raw)*.5,-raw][mode],0.,1.)

static func apply(game):
	var level:int=values[0]
	var view:Viewport=game.get_viewport()
	view.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
	view.scaling_3d_scale=[.75,.9,1.,1.][level]
	Engine.max_fps=[0,60,90,120][values[2]]
	AudioServer.set_bus_mute(0,values[3]==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,values[3]*.1)))
	if "truck" in game:
		game.truck.reflections.visible=level>0
		game.truck.reflections.max_distance=[38.,48.,65.,85.][level]
	if "daylight" in game:
		game.daylight.sun.directional_shadow_max_distance=[65.,110.,170.,245.][level]
		game.daylight.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if level>=2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		if "evening" in game:game.evening.ao.visible=level!=0
		var bus:=AudioServer.get_bus_index(game.motor_audio.bus)
		if bus>0:AudioServer.set_bus_mute(bus,values[4]==0)
