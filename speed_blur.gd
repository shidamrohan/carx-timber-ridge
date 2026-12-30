extends ColorRect

var enabled := true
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
	visible=enabled and not game.map_open and speed>15.
	if not visible: return
	var target: Vector3=game.truck.position+Vector3(game.velocity.x,0.,game.velocity.y)*2.
	var focus := Vector2(.5,.4)
	if not game.cam.is_position_behind(target):
		focus=(game.cam.unproject_position(target)/get_viewport_rect().size).clamp(Vector2(.34,.27),Vector2(.66,.55))
	effect.set_shader_parameter("vanishing_point",focus)
	effect.set_shader_parameter("close_view",float(game.close_view))
	effect.set_shader_parameter("strength",.046*smoothstep(15.,94.,speed))
