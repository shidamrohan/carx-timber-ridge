extends RefCounted

# The standalone launcher can run before the editor has imported the project.
static func texture(file: String) -> Texture2D:
	var path := "res://textures/"+file
	if ResourceLoader.exists(path) and not OS.has_feature("editor"):
		return load(path)
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		push_error("Missing material: "+file)
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func surface(mat: ShaderMaterial,slot: String,id: String):
	for suffix in ["diff","nor_gl","rough"]:
		mat.set_shader_parameter(slot+"_"+suffix,texture(id+"_"+suffix+"_1k.jpg"))
