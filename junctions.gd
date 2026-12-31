extends RefCounted

const SIZE = Vector2i(3200,2800)
const ORIGIN = Vector2(6400,5600)

static func build(roads) -> Image:
	var img := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_R8)
	var grid := {}
	for id in roads.lines.size():
		if roads.tiers[id]==4: continue
		var line: PackedVector2Array=roads.lines[id]
		for i in range(1,line.size()):
			var p := line[i]
			var cell := Vector2i((p/32.).floor())
			for x in range(-1,2):
				for y in range(-1,2):
					for entry in grid.get(cell+Vector2i(x,y),[]):
						if entry[0]==id: continue
						var q := Geometry2D.get_closest_point_to_segment(p,entry[1],entry[2])
						var reach: float=roads.WIDTHS[id]+roads.WIDTHS[entry[0]]+2.
						if q.distance_squared_to(p)>reach*reach: continue
						if p.distance_squared_to(Vector2(-1575,50))<32*32 and roads.NAMES[entry[0]]=="Orchard Lane" and roads.NAMES[id]=="Crossvale H4":continue
						if p.distance_squared_to(Vector2(-350,50))<20*20 and roads.NAMES[id]=="Crossvale Parkway": continue
						mark(img,(p+q)*.5,reach*.78+2.)
			if not grid.has(cell): grid[cell]=[]
			grid[cell].append([id,line[i-1],p])
	return img

static func mark(img: Image,p: Vector2,r: float):
	var center := (p+ORIGIN)*.25-Vector2.ONE*.5
	var cell := Vector2i(center.round())
	var span := ceili(r*.25)+2
	for x in range(-span,span+1):
		for y in range(-span,span+1):
			var pixel := cell+Vector2i(x,y)
			var amount := 1.-smoothstep(r-3.,r+6.,center.distance_to(pixel)*4.)
			if amount>img.get_pixelv(pixel).r: img.set_pixelv(pixel,Color(amount,0,0))

static func load_map(land) -> Image:
	var data: PackedByteArray=land.Bake.read(land.PREFIX,"junctions")
	if data.size()!=SIZE.x*SIZE.y: return build(land.roads)
	return Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_R8,data)

# Round the re-entrant corners of paved crossings in the physical road mask.
# Keep the through lanes, traffic islands, ramp noses and elevated spans intact.
static func fillets(roads):
	var grid:={}
	for id in roads.lines.size():
		if roads.tiers[id]==4:continue
		var path:PackedVector2Array=roads.lines[id]
		for i in range(1,path.size()):
			var a:=path[i-1]
			var b:=path[i]
			var key:=Vector2i(((a+b)/64.).floor())
			for x in range(-1,2):
				for y in range(-1,2):
					for pair in grid.get(key+Vector2i(x,y),[]):
						if id==pair[0]:continue
						var hit=Geometry2D.segment_intersects_segment(a,b,pair[1],pair[2])
						if hit==null:continue
						if absf(hit.y-50.)<26. and minf(absf(hit.x+350.),absf(hit.x+1575.))<32.:continue
						if hit.distance_to(Vector2(-2300,-500))<40 or hit.distance_to(Vector2(3700,-700))<40:continue
						var axis:Vector2=(pair[2]-pair[1]).normalized()
						if absf(axis.dot((b-a).normalized()))>.83:continue
						round_corner(roads,hit)
			if not grid.has(key):grid[key]=[]
			grid[key].append([id,a,b])

static func round_corner(roads,hit:Vector2):
	var cell:=Vector2i((hit+ORIGIN)*.5)
	for x in range(-10,11):
		for y in range(-10,11):
			var k:=cell+Vector2i(x,y)
			var data:Color=roads.mask.get_pixelv(k)
			if data.g>=.4 or data.g<.11:continue
			var best:=0.
			for d in [Vector2i(2,0),Vector2i(0,2),Vector2i(2,2),Vector2i(2,-2)]:
				best=maxf(best,minf(roads.mask.get_pixelv(k+d).g,roads.mask.get_pixelv(k-d).g))
			if best>data.g+.055:
				data.g=minf(best-.035,data.g+.13)
				roads.mask.set_pixelv(k,data)
