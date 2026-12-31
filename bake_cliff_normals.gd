extends SceneTree
# Bake a tileable fracture field once. No per-frame procedural noise.
func _initialize():
	var n := FastNoiseLite.new()
	n.seed = 972
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.frequency = .016
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 7.
	n.domain_warp_frequency = .032
	var img := n.get_seamless_image(512,512,false,false,.18)
	img.convert(Image.FORMAT_RGBA8)
	for y in 512:
		for x in 512:
			var f := img.get_pixel(x,y).r
			var height := .76*smoothstep(.0,.067,f)+.24*f
			img.set_pixel(x,y,Color(height,height,height))
	img.bump_map_to_normal_map(2.2)
	assert(img.save_png("res://textures/cliff_cracks.png")==OK)
	quit()
