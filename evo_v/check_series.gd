extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var car = preload("res://truck.gd").new()
	root.add_child(car)
	assert(car.series_ii)
	assert(car.wheels.size()==4)
	for w in car.wheels:
		assert(is_equal_approx(w.position.y,car.RADIUS))
	car.animate(-2.,.5,true,true)
	assert(car.reverse.emission_energy_multiplier>1 and car.brakes.emission_energy_multiplier>1)
	assert(car.beams.emission_energy_multiplier>1 and car.spill.visible)
	assert(car.needles[0].rotation.z<0 and car.steering.rotation.z<0)
	print("Series II drive bindings passed")
	quit()
