extends RefCounted

# Only use a bake made from the matching generation inputs.
static func signature(prefix: String) -> String:
	var key := ""
	for script in ["junctions","backroads","road_profiles",prefix+"routes",prefix+"terrain"]:
		key+=FileAccess.get_md5("res://"+script+".gd")
	return key

static func read(prefix: String,part: String) -> PackedByteArray:
	var path := "res://"+prefix+part+".bake"
	if not FileAccess.file_exists(path) or "--bake" in OS.get_cmdline_user_args(): return []
	var f := FileAccess.open_compressed(path,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if f==null or f.get_line()!=signature(prefix): return []
	return f.get_buffer(f.get_length()-f.get_position())

static func save(prefix: String,part: String,data: PackedByteArray):
	var f := FileAccess.open_compressed("res://"+prefix+part+".bake",FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	f.store_line(signature(prefix))
	f.store_buffer(data)
	f.close()
