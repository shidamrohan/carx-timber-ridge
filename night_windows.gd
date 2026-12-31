extends RefCounted

# Keep window batches local to the buildings so streaming and culling still apply.
static func build(parent:Node3D,frames:Array):
	if frames.is_empty():return
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=BoxMesh.new()
	batch.instance_count=frames.size()
	for i in frames.size():batch.set_instance_transform(i,frames[i])
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("344850")
	mat.roughness=.21
	mat.emission_enabled=true
	mat.emission=Color("ffba75")
	mat.emission_energy_multiplier=0.
	var panes:=MultiMeshInstance3D.new()
	panes.multimesh=batch
	panes.material_override=mat
	panes.visibility_range_end=480.
	panes.add_to_group("lit_windows")
	parent.add_child(panes)
