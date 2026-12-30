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
