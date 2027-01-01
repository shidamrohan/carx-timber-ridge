extends RefCounted

# Keep the cache weak so leaving a drive releases its textures. Stage only
# the selected mode's shared assets and drain every outstanding load.
static var cache:={}
static var jobs:={}
static var staged:={}
static var decoded:={}

static func decode_job(path:String,level:int,slot:Array):
	slot[0]=decode(path,level)

static func release():
	collect(true)
	staged.clear()
	decoded.clear()

static func decode(path:String,level:int)->Image:
	var img:=Image.load_from_file(path)
	if img and not img.is_empty():
		if level==0 and img.get_width()>=1024:
			img.resize(img.get_width()>>1,img.get_height()>>1,Image.INTERPOLATE_BILINEAR)
		img.generate_mipmaps()
	return img

static func prefetch(world:bool):
	var files:=["foliage.png","brown_mud_03_diff_1k.jpg","asphalt_02_diff_1k.jpg","asphalt_02_nor_gl_1k.jpg","grass_path_2_diff_1k.jpg","cliff_cracks.png"]
	if world:files.append("orthophoto.png")
	for id in ["bark_brown_02","grass_path_2","asphalt_02","brown_mud_03"]:
		if world or id=="bark_brown_02":
			for layer in ["diff","nor_gl","rough"]:
				files.append(id+"_"+layer+"_1k.jpg")
	for file in files:
		var path:String="res://textures/"+file
		if jobs.has(path):continue
		if ResourceLoader.exists(path):
			if ResourceLoader.load_threaded_request(path)==OK:jobs[path]=-1
		else:
			var slot:=[null]
			decoded[path]=slot
			jobs[path]=WorkerThreadPool.add_task(decode_job.bind(path,preload("res://preferences.gd").values[0],slot))

static func collect(wait:=false)->bool:
	for path in jobs.keys():
		var task:int=jobs[path]
		if task<0:
			if not wait and ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
			staged[path]=ResourceLoader.load_threaded_get(path)
		else:
			if not wait and not WorkerThreadPool.is_task_completed(task):continue
			WorkerThreadPool.wait_for_task_completion(task)
			if decoded[path][0]:staged[path]=ImageTexture.create_from_image(decoded[path][0])
			decoded.erase(path)
			if not wait:
				jobs.erase(path)
				break
		jobs.erase(path)
	return jobs.is_empty()

static func texture(file:String)->Texture2D:
	var path:="res://textures/"+file
	if cache.has(path):
		var live=cache[path].get_ref()
		if live:return live
	var tex:Texture2D=staged.get(path)
	if not tex:
		if ResourceLoader.exists(path):tex=load(path)
		else:
			var img:=decode(path,preload("res://preferences.gd").values[0])
			if img:tex=ImageTexture.create_from_image(img)
	if tex:cache[path]=weakref(tex)
	else:push_error("Missing material: "+file)
	return tex

static func surface(mat:ShaderMaterial,slot:String,id:String):
	for suffix in ["diff","nor_gl","rough"]:
		mat.set_shader_parameter(slot+"_"+suffix,texture(id+"_"+suffix+"_1k.jpg"))
