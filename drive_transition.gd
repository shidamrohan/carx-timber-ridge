extends CanvasLayer
var photo:Texture2D

func _ready():
	layer=120
	process_mode=Node.PROCESS_MODE_ALWAYS
	var cover:=TextureRect.new()
	cover.texture=photo
	cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.modulate=Color(.74,.81,.88)
	add_child(cover)
	var strip:=ColorRect.new()
	strip.color=Color("daff55")
	strip.position=Vector2(0,714)
	strip.size=Vector2(1280,6)
	add_child(strip)
	await get_tree().scene_changed
	# Draw the real scene, including its screen-space and shadow variants,
	# without advancing the vehicle, mission timer or traffic.
	var scene:=get_tree().current_scene
	var previous:=scene.process_mode
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	for i in 4:await RenderingServer.frame_post_draw
	if is_instance_valid(scene):scene.process_mode=previous
	queue_free()
