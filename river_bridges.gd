extends RefCounted

var spans := []
var walls := {}
var parts := {}
const CONCRETE = Color("918e82")
const METAL = Color("7e8990")
const DARK = Color("272a2c")
const AMBER = Color("ffb22d")

func build(land):
	var roads=land.roads
	for id in roads.lines.size():
		if roads.TYPES[id]<2: continue
		var length: float=roads.lengths[id][-1]
		var start := -1
		var nearest := INF
		for m in range(0,ceili(length)+5,4):
			var p: Vector2=roads.sample(id,minf(1.,m/length))
			var bank: float=absf(p.y-land.channel(p.x))
			if bank<58 and m<length:
				if start<0: start=m
				nearest=minf(nearest,bank)
			elif start>=0:
				if nearest<43:
					span(land,id,maxi(0,start-4),mini(m,int(length)),length)
				start=-1
				nearest=INF

func box(pos: Vector3,size: Vector3,color: Color,basis:=Basis.IDENTITY):
	if not parts.has(color): parts[color]=[]
	parts[color].append(Transform3D(basis.scaled_local(size),pos))

func beam(a: Vector3,b: Vector3,width: float,height: float,color: Color):
	if a.distance_squared_to(b)<.001: return
	box((a+b)*.5,Vector3(width,height,a.distance_to(b)+.035),color,Basis.looking_at(b-a))

func span(land,id: int,start: int,end: int,length: float):
	var roads=land.roads
	var w: float=roads.WIDTHS[id]
	spans.append([id,start,end])
	land.bridges.append(roads.sample(id,start/length))
	if roads.tiers[id]==2:
		for side in [1,-1]:
			var m: float=start-12. if side==1 else end+12.
			if m<5. or m>length-5.: continue
			var pos: Vector2=roads.sample(id,m/length)
			var forward: Vector2=(roads.sample(id,(m+side*3.)/length)-pos).normalized()
			if land.fittings.junctions.get_pixelv(Vector2i((pos+roads.ORIGIN)*.25)).r>.12: continue
			var right := -forward.orthogonal()
			var lane := pos+right*1.76
			var paint := Color("d7d4bd")
			var lift := Vector3.UP*.025
			var tip: Vector3=land.point(lane+forward*2.3)+lift
			beam(land.point(lane-forward*2.4)+lift,tip,.19,.016,paint)
			for d in [-1.,1.]:
				beam(land.point(lane+forward*.92+right*d*.65)+lift,tip,.21,.018,paint)
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var prev := []
	var count := ceili((end-start)/3.)
	for i in range(count+1):
		var m := lerpf(start,end,float(i)/count)
		var p: Vector2=roads.sample(id,m/length)
		var f: Vector2=(roads.sample(id,(m+1)/length)-roads.sample(id,(m-1)/length)).normalized()
		var axis := f.orthogonal()
		var frame := Basis.looking_at(Vector3(f.x,0,f.y))
		var center: Vector3=land.point(p)
		var ends := []
		for signum in [-1.,1.]:
			var side: Vector2=axis*signum
			var q: Vector2=p+side*(w+.55)
			var edge: Vector3=land.point(q)
			var top := edge+Vector3.UP*.033
			deck.set_normal(Vector3.UP)
			deck.add_vertex(top)
			ends.append(top)
			if i%7==3:
				box(center+frame.x*signum*(w*.68)-Vector3.UP*2.,Vector3(1.25,3.4,1.35),CONCRETE,frame)
			var open: bool=land.fittings.junctions.get_pixelv(Vector2i((q+roads.ORIGIN)*.25)).r>.1 or roads.at(q).r>.19
			if open: continue
			if i==0 or i==count:
				box(edge+Vector3.UP*1.35,Vector3(.51,1.22,.12),DARK,frame)
				for j in 4:
					box(edge+Vector3.UP*(.97+j*.25),Vector3(.48,.106,.15),AMBER,frame.rotated(frame.z,signum*.37))
			box(edge+Vector3.UP*.58,Vector3(.14,1.1,.15),METAL,frame)
			if i%3==0: box(edge+Vector3.UP*1.14,Vector3(.18,.09,.19),AMBER,frame)
			if i==0: continue
			var old: Vector3=prev[ends.size()-1]
			beam(old+Vector3.UP*.18,top+Vector3.UP*.18,.48,.4,CONCRETE)
			for y in [.69,.99]:
				beam(old+Vector3.UP*y,top+Vector3.UP*y,.15,.125,METAL)
			var key := Vector2i((q/12.).floor())
			if not walls.has(key): walls[key]=[]
			walls[key].append([Vector2(old.x,old.z),q])
		if i>0:
			var a: Vector3=(prev[0]+prev[1])*.5
			var b: Vector3=(ends[0]+ends[1])*.5
			beam(a-Vector3.UP*.36,b-Vector3.UP*.36,2*w+1.4,.48,CONCRETE)
			for j in 2:
				beam(prev[j]-Vector3.UP*.075,ends[j]-Vector3.UP*.075,.43,.19,CONCRETE)
		if i%7==3:
			box(center-Vector3.UP*1.15,Vector3(w*1.65,.55,1.51),DARK,frame)
			for side in [-1.,1.]:
				box(center+frame.x*side*w*.68-Vector3.UP*2.84,Vector3(1.86,1.2,2.04),CONCRETE,frame)
		if i>0:
			for j in 2:
				beam(prev[j]-Vector3.UP*.78,ends[j]-Vector3.UP*.78,.36,.61,DARK)
				beam(prev[j]-Vector3.UP*1.08,ends[j]-Vector3.UP*1.08,.65,.12,METAL)
		if i%7==3: box(center-Vector3.UP*.7,Vector3(2*w,.4,1.85),CONCRETE,frame)
		if i==1 or i==count-1: beam(ends[0],ends[1],.11,.031,DARK)
		prev=ends
	var surface := MeshInstance3D.new()
	surface.mesh=deck.commit()
	surface.material_override=land.mat
	land.add_child(surface)
	for color in parts: land.batch(surface,BoxMesh.new(),color,parts[color],670.)
	parts.clear()

func contact(p: Vector2) -> Vector2:
	var k := Vector2i((p/12.).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			var cell := k+Vector2i(x,y)
			if not walls.has(cell): continue
			for ends in walls[cell]:
				var d := p-Geometry2D.get_closest_point_to_segment(p,ends[0],ends[1])
				if d.length_squared()<.000001:return (ends[1]-ends[0]).normalized().orthogonal()*1.2
				if d.length_squared()<1.44: return d.normalized()*(1.2-d.length())
	return Vector2.ZERO
