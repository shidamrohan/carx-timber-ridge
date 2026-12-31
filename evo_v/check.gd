extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var car = load("res://evo_v/EvoV.tscn").instantiate()
	root.add_child(car)
	assert(car.get_child_count() == 16)
	for panel in ["Door_FR","Door_FL","Door_RR","Door_RL","Bonnet","Boot"]:
		car.set_open(panel, 1.0)
	var cam := Camera3D.new()
	root.add_child(cam)
	for i in 3:
		cam.position.z = [5, 30, 75][i]
		car._process(0.0)
		assert(car.level == i)
		assert(car.get_node("Wheel_FL").position.is_equal_approx(Vector3(-.755,.317,-1.255)))
		assert(is_equal_approx(car.get_node("Door_FR").rotation_degrees.y,48.0))
		assert(is_equal_approx(car.get_node("Boot").rotation_degrees.x,-50.0))
		var triangles := 0
		for part in car.get_children():
			var mesh: Mesh = part.mesh
			for j in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(j)
				triangles += int(arrays[Mesh.ARRAY_INDEX].size()/3.0)
				assert(arrays[Mesh.ARRAY_TEX_UV].size() == arrays[Mesh.ARRAY_VERTEX].size())
		print("LOD ",i," triangles ",triangles)
		assert(triangles == [134712,53812,30608][i])
	print("Evo V checks passed")
	quit()

