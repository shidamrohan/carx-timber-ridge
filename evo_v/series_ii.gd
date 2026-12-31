extends RefCounted

const PATH := "res://evo_v/SeriesII.glb"

static func instantiate_model() -> Node3D:
	# The Windows launchers also support running from a fresh checkout, before import.
	if ResourceLoader.exists(PATH, "PackedScene"):
		var packed := load(PATH) as PackedScene
		if packed:
			return packed.instantiate()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(PATH, state) != OK:
		return null
	return doc.generate_scene(state) as Node3D

static func mount(car) -> bool:
	var body := instantiate_model()
	if not body:
		return false
	var paint:ShaderMaterial=car.body_paint
	var parts := {}
	var lamps := {}
	for mesh in body.find_children("*", "MeshInstance3D", true, false):
		parts[String(mesh.name)] = mesh
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if not mat:
				continue
			var key := mat.resource_name.split(".")[0]
			if key in ["Reverse lamp", "Tail | ruby acrylic", "Headlamp | silver reflector"]:
				if not lamps.has(key):
					var light := mat.duplicate() as StandardMaterial3D
					light.emission_enabled = true
					light.emission = Color("ff1015") if key == "Tail | ruby acrylic" else Color("e9f4ff")
					lamps[key] = light
				mesh.set_surface_override_material(i, lamps[key])
			elif key == "Rally red pearl":
				mesh.set_surface_override_material(i, paint)
			elif key in ["Solar glass", "Clear optics", "Headlamp | pressed glass", "Tail | sealed lens"]:
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if lamps.size() != 3 or parts.size() != 18:
		push_warning("Unexpected Series II mesh layout: %s %s" % [parts.keys(), lamps.keys()])
		body.free()
		return false
	body.name = "SeriesII"
	car.add_child(body)
	for corner in ["FL","RL","FR","RR"]:
		car.wheels.append(parts["Wheel_"+corner])
		car.calipers.append(parts["Caliper_"+corner])
	car.steering.free()
	car.steering = parts.Steering
	car.needles = [parts.SpeedPointer,parts.TachPointer]
	car.brakes = lamps["Tail | ruby acrylic"]
	car.beams = lamps["Headlamp | silver reflector"]
	car.reverse = lamps["Reverse lamp"]
	return true
