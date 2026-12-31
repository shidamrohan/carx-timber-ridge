extends RefCounted

var by_tile := {}
var rails := {}
var junctions: Image
const Crossings = preload("res://junctions.gd")

func setup(land):
	junctions=Crossings.load_map(land)
	land.mat.set_shader_parameter("junctions",ImageTexture.create_from_image(junctions))
	var roads=land.roads
	for id in roads.lines.size():
		if roads.tiers[id]!=1: continue
		var length: float=roads.lengths[id][-1]
		for m in range(0,int(length)-8,8):
			var a: Vector2=roads.sample(id,m/length)
			var b: Vector2=roads.sample(id,(m+8)/length)
			var p := (a+b)*.5
			if junctions.get_pixelv(Vector2i((p+Crossings.ORIGIN)*.25)).r>.03: continue
			if absf(p.y-land.channel(p.x))<65 or p.distance_squared_to(preload("res://flyover.gd").nearest(p))<32*32: continue
			var tile := Vector2i((p/land.TILE).floor())
			if not by_tile.has(tile): by_tile[tile]=[]
			var f := (b-a).normalized()
			var past: Vector2=roads.sample(id,(m-40.)/length)
			var turn := (a-past).angle_to(f)
			var offset := Vector2.ZERO
			if absf(turn)>.055:
				var side := f.rotated(-signf(turn)*PI*.5)
				var clear := true
				for t in [-8.,-4.,0.,4.,8.]:
					var data: Color=roads.at(p+side*15.5+f*t)
					if data.r>.01 or data.g>.26:
						clear=false
						break
				if clear:
					offset=side*14.7
					var cell := Vector2i(((p+offset)/16.).floor())
					if not rails.has(cell): rails[cell]=[]
					rails[cell].append([a+offset,b+offset])
			by_tile[tile].append([a,b,offset,m])

func register(a:Vector2,b:Vector2):
	var key:=Vector2i(((a+b)/32.).floor())
	if not rails.has(key):rails[key]=[]
	rails[key].append([a,b])

func contact(p: Vector2) -> Vector2:
	var k := Vector2i((p/16.).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			var cell := k+Vector2i(x,y)
			if not rails.has(cell): continue
			for pair in rails[cell]:
				var diff := p-Geometry2D.get_closest_point_to_segment(p,pair[0],pair[1])
				if diff.length_squared()<.000001:return (pair[1]-pair[0]).normalized().orthogonal()*1.1
				if diff.length_squared()<1.21: return diff.normalized()*(1.1-diff.length())
	return Vector2.ZERO

func populate(land,tile,k: Vector2i):
	if not by_tile.has(k): return
	var steel := []
	var posts := []
	var amber := []
	var white := []
	var studs := []
	for part in by_tile[k]:
		var a: Vector2=part[0]
		var b: Vector2=part[1]
		var offset: Vector2=part[2]
		var f := (b-a).normalized()
		var frame := Basis.looking_at(Vector3(f.x,0,f.y))
		for signum in [-1.,1.]:
			var side: Vector2=f.orthogonal()*signum
			var q: Vector3=land.point(a+side*.77)
			studs.append(Transform3D(frame.scaled_local(Vector3(.19,.05,.25)),q+Vector3.UP*.022))
			amber.append(Transform3D(frame.scaled_local(Vector3(.14,.052,.18)),q+Vector3.UP*.038))
			if part[3]%16==0:
				var edge: Vector3=land.point(a+side*10.24)
				white.append(Transform3D(frame.scaled_local(Vector3(.14,.055,.21)),edge+Vector3.UP*.02))
		if offset==Vector2.ZERO: continue
		var start: Vector3=land.point(a+offset)
		var end: Vector3=land.point(b+offset)
		var basis := Basis.looking_at(end-start)
		for height in [.57,.76]:
			steel.append(Transform3D(basis.scaled_local(Vector3(.18,.16,end.distance_to(start)+.22)),(start+end)*.5+Vector3.UP*height))
		for base in [start,(start+end)*.5]:
			posts.append(Transform3D(frame.scaled_local(Vector3(.15,1.,.17)),base+Vector3.UP*.4))
		if part[3]%16==0:
			amber.append(Transform3D(frame.scaled_local(Vector3(.2,.13,.12)),start+Vector3.UP*.95))
	for group in [[steel,"acb3b9",450.],[posts,"515962",330.],[studs,"303438",95.],[amber,"ffac27",175.],[white,"f6f4db",125.]]:
		land.batch(tile,BoxMesh.new(),Color(group[1]),group[0],group[2])
