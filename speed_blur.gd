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

func _process(_dt):
	var game=get_parent()
	var speed: float=game.velocity.length()
	visible=not game.map_open and not game.views.looking and speed>START_SPEED
	if not visible: return
	var target: Vector3=game.truck.position+Vector3(game.velocity.x,0.,game.velocity.y)*2.
	var focus := Vector2(.5,.4)
	if not game.cam.is_position_behind(target):
		focus=(game.cam.unproject_position(target)/get_viewport_rect().size).clamp(Vector2(.34,.27),Vector2(.66,.55))
	effect.set_shader_parameter("vanishing_point",focus)
	effect.set_shader_parameter("close_view",float(game.close_view))
	# Bring out passing scenery early, reserving the strongest streaks for straights.
	var roadside := smoothstep(START_SPEED,CRUISE_SPEED,speed)
	var high_speed := smoothstep(START_SPEED,FULL_SPEED,speed)
	effect.set_shader_parameter("strength",.014*roadside+.032*high_speed)
