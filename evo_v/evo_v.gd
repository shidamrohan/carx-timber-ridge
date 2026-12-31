extends Node3D

const MODELS = [
	preload("res://evo_v/EvoV_LOD0.glb"),
	preload("res://evo_v/EvoV_LOD1.glb"),
	preload("res://evo_v/EvoV_LOD2.glb")
]
@export var automatic_lod := true
var level := -1
var meshes := []

func _ready() -> void:
	# Keep the original hinge nodes while swapping only their mesh resources.
	for source in MODELS:
		var model: Node = source.instantiate()
		var detail := {}
		for part in model.find_children("*", "MeshInstance3D", true, false):
			detail[part.name] = part.mesh
			if meshes.is_empty():
				var pivot := MeshInstance3D.new()
				pivot.name = part.name
				pivot.transform = part.transform
				add_child(pivot)
		meshes.append(detail)
		model.free()
	set_detail(0)

func set_detail(index: int) -> void:
	index = clampi(index, 0, 2)
	if level == index:
		return
	level = index
	for part in meshes[level]:
		get_node(NodePath(part)).mesh = meshes[level][part]

func _process(_delta: float) -> void:
	if not automatic_lod:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		var d := global_position.distance_to(camera.global_position)
		if d > (46.0 if level == 2 else 50.0):
			set_detail(2)
		elif d > (16.0 if level > 0 else 18.0):
			set_detail(1)
		else:
			set_detail(0)

func set_open(part: String, fraction: float) -> void:
	var t := clampf(fraction, 0, 1)
	match part:
		"Bonnet": $Bonnet.rotation_degrees.x = 52.0 * t
		"Boot": $Boot.rotation_degrees.x = -50.0 * t
		"Door_FL", "Door_FR", "Door_RL", "Door_RR":
			get_node(part).rotation_degrees.y = (48.0 if part.ends_with("R") else -48.0) * t
		_: push_error("Unknown opening panel " + part)
