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
	var optics:={}
	for lens in ["Headlamp | pressed glass","Tail | sealed lens"]:
		var cover:=ShaderMaterial.new()
		cover.shader=preload("res://evo_v/optic.gdshader")
		cover.set_shader_parameter("rear",lens.begins_with("Tail"))
		optics[lens]=cover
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
					if key=="Tail | ruby acrylic":
						light.albedo_color=Color("740919")
						light.roughness=.28
					if key=="Headlamp | silver reflector":
						light.albedo_color=Color("929ca5")
						light.roughness=.42
					if key=="Reverse lamp":light.albedo_color=Color("9cabb1")
					lamps[key] = light
				mesh.set_surface_override_material(i, lamps[key])
			elif key == "Rally red pearl":
				mesh.set_surface_override_material(i, paint)
			elif optics.has(key):
				mesh.set_surface_override_material(i,optics[key])
			elif key=="Enamel white" and String(mesh.name).begins_with("Wheel_"):
				var rim:=mat.duplicate() as StandardMaterial3D
				rim.albedo_color=Color("969da5")
				rim.metallic=.67
				rim.roughness=.39
				mesh.set_surface_override_material(i,rim)
			elif key=="Solar glass":
				mat.albedo_color=Color(.037,.062,.083,.68)
				mat.roughness=.09
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			elif key=="Polished chrome" or key=="Machined aluminium":
				var metal:=mat.duplicate() as StandardMaterial3D
				metal.roughness=.29
				mesh.set_surface_override_material(i,metal)
			elif key=="Clear optics":
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if lamps.size() != 3 or parts.size() != 18:
		push_warning("Unexpected Series II mesh layout: %s %s" % [parts.keys(), lamps.keys()])
		body.free()
		return false
	body.name = "SeriesII"
	car.add_child(body)
	lower_trim(parts.Shell)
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

# Bevelled lip follows the bumper return on either side of the air intake.
static func lower_trim(shell:MeshInstance3D):
	var edge:=[Vector2(0,-2.21),Vector2(.42,-2.218),Vector2(.54,-2.212),Vector2(.62,-2.19),Vector2(.68,-2.149),Vector2(.74,-2.087),Vector2(.806,-2.026),Vector2(.854,-1.974),Vector2(.88,-1.902),Vector2(.88,-1.71)]
	var section:=[Vector2(-.085,.181),Vector2(-.007,.166),Vector2(0,.158),Vector2(-.003,.14),Vector2(-.014,.135),Vector2(-.085,.143)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		var prev:=[]
		for i in edge.size():
			var tangent:Vector2=(edge[mini(i+1,edge.size()-1)]-edge[maxi(0,i-1)]).normalized()
			var row:=[]
			for offset in section:
				var pt:Vector2=edge[i]+tangent.orthogonal()*offset.x
				row.append(Vector3(side*pt.x,offset.y,pt.y))
			if i>0:
				for a in row.size():
					var b:=(a+1)%row.size()
					var quad:=[prev[a],row[a],row[b],prev[b]]
					for index in ([0,1,2,0,2,3] if side>0 else [0,2,1,0,3,2]):
						st.add_vertex(quad[index])
			prev=row
	st.generate_normals()
	var lip:=MeshInstance3D.new()
	lip.mesh=st.commit()
	lip.layers=shell.layers
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=Color("22262b")
	finish.roughness=.38
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	lip.material_override=finish
	shell.add_child(lip)
