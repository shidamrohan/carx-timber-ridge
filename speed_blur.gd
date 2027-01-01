extends ColorRect

const START_SPEED := 15.0 # 54 km/h
const CRUISE_SPEED := 40.0 # 144 km/h
const FULL_SPEED := 85.0 # 306 km/h
var effect := ShaderMaterial.new()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effect.shader=preload("res://speed_blur.gdshader")
	material=effect
	visible=false

var strength:=0.
var focus:=Vector2(.5,.42)

func _process(dt):
	var game=get_parent()
	var views=game.views
	var speed:float=game.velocity.length()
	var blocked:bool=preload("res://preferences.gd").values[1]==0 or game.map_open or views.looking or game.drive.overturned or speed<START_SPEED
	if blocked:
		strength=0.
		visible=false
		return
	var target:Vector3=game.truck.position+Vector3(game.velocity.x,0.,game.velocity.y)*2.
	var aim:=Vector2(.5,.42)
	if not game.cam.is_position_behind(target):
		aim=(game.cam.unproject_position(target)/get_viewport_rect().size).clamp(Vector2(.33,.24),Vector2(.67,.58))
	focus=focus.lerp(aim,1.-exp(-dt*9.))
	var blend:=smoothstep(START_SPEED,CRUISE_SPEED,speed)
	var high:=smoothstep(CRUISE_SPEED,FULL_SPEED,speed)
	var scale:=1. if views.active<views.COCKPIT else .62
	var goal:float=(.012*blend+.023*high)*scale/(1.+absf(game.drive.yaw)*.52)
	strength=lerpf(strength,goal,1.-exp(-dt*8.))
	visible=strength>.0003
	if not visible:return
	var center:=Vector2(.5,.7)
	if views.active<views.COCKPIT:
		center=game.cam.unproject_position(game.truck.position+Vector3.UP*.7)/get_viewport_rect().size
	effect.set_shader_parameter("vanishing_point",focus)
	effect.set_shader_parameter("car_center",center)
	effect.set_shader_parameter("view",views.active)
	effect.set_shader_parameter("strength",strength)
