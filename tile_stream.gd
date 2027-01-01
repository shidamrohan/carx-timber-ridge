extends RefCounted
# Jobs are prioritized on each tile crossing. Finish collision-critical details
# synchronously near the driver, split distant scenery across frames.
var queue:Array[Vector2i]=[]
var center:=Vector2i.MAX
var phase:={}
var focus:=Vector2.ZERO

func nearer(a:Vector2i,b:Vector2i)->bool:
	return focus.distance_squared_to(Vector2(a))<focus.distance_squared_to(Vector2(b))

func update(land,p:Vector2,instant:bool,velocity:Vector2):
	var current:=Vector2i((p/land.TILE).floor())
	if center!=current or instant:
		center=current
		focus=(p+velocity.limit_length(110.)*2.)/land.TILE-Vector2.ONE*.5
		queue.clear()
		for k in land.tiles.keys():
			if (k-center).length_squared()>22:
				for key in land.tile_keys[k]:land.obstacles.erase(key)
				land.tile_keys.erase(k)
				land.tiles[k].queue_free()
				land.tiles.erase(k)
				phase.erase(k)
		for x in range(-4,5):
			for z in range(-4,5):
				var k:=center+Vector2i(x,z)
				if x*x+z*z<=22 and (not land.tiles.has(k) or phase.has(k)):queue.append(k)
		queue.sort_custom(nearer)
	var deadline:=Time.get_ticks_usec()+3900
	var count:=0
	while not queue.is_empty():
		var k:Vector2i=queue.front()
		var urgent:=instant or (k-center).length_squared()<=2
		if not land.tiles.has(k):
			land.build(k)
			phase[k]=1
		elif phase[k]==1:
			land.populate(k)
			phase[k]=2
		else:
			land.decorate(k)
			phase.erase(k)
			queue.pop_front()
			count+=1
			if instant and count>=9:return
		if not instant and Time.get_ticks_usec()>=deadline and (not urgent or count>0):return
