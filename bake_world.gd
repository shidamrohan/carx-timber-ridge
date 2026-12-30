extends SceneTree

func _initialize():
	if not "--bake" in OS.get_cmdline_user_args():
		quit(1)
		return
	for prefix in ["upgrade/",""]:
		var land=load("res://"+prefix+"terrain.gd").new()
		land.Bake.save(prefix,"surface",land.roads.mask.get_data())
		land.Bake.save(prefix,"junctions",preload("res://junctions.gd").build(land.roads).get_data())
		land.prepare_ground()
		for z in range(-832,833):
			for x in range(-832,833):
				land.elevation(x*land.STEP,z*land.STEP)
		land.Bake.save(prefix,"elevation",land.heights.to_byte_array())
		land.Bake.save(prefix,"relief",land.relief_image().get_data())
		print("Baked ",prefix," routes ",land.roads.lines.size())
		if "props" in land: land.props.free()
		land.free()
	quit()
