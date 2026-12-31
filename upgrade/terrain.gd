extends Node3D

const LIMIT = Vector2(6000,5400)
const CELL = 10
const TILE = 400
const STEP = 10
const N = 41
var roads := preload("res://upgrade/routes.gd").new()
var obstacles := {}
var tiles := {}
var tile_keys := {}
var mat := ShaderMaterial.new()
var detail := {}
const Materials = preload("res://materials.gd")
var indices := PackedInt32Array()
var relief: ImageTexture

var crags := FastNoiseLite.new()
var forest := preload("res://rainforest.gd").new()
const LAKE = Vector2(-2700,2010)
const TOWNS = [Vector2(-3800,-3600),Vector2(-2000,4100),Vector2(3700,-700)]
const HUBS = [Vector2(-2300,-500),Vector2(3700,-700)]
var bridges := PackedVector2Array()
var trails := {}
var jumps := PackedVector2Array()
var props := preload("res://upgrade/regions.gd").new()
var stations := preload("res://service_areas.gd").new()
var crossings := preload("res://river_bridges.gd").new()
var river := PackedVector2Array()

func channel(x: float) -> float:
	return 850-320*sin(.002*x)-65*sin(.006*x)

func level(x: float) -> float:
	return -5-.0025*x

func lake_radius(p: Vector2) -> float:
	var q := (p-LAKE)/Vector2(430,294)
	return q.length()+.08*sin(q.angle()*3)+.04*cos(q.angle()*7)

func clear_zone(p: Vector2) -> bool:
	if stations.reserved(p): return true
	if p.distance_squared_to(LAKE)<550*550 and lake_radius(p)<1.04:
		return true
	for town in TOWNS:
		if p.distance_squared_to(town)<195*195:
			return true
	return false

func wet(p: Vector2) -> bool:
	return (p.distance_squared_to(LAKE)<500*500 and lake_radius(p)<1.08 and ground(p)<-1.) or absf(p.y-channel(p.x))<28 and ground(p)<level(p.x)

func make_river():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for x in range(-6400,6401,5):
		var z := channel(x)
		river.append(Vector2(x,z))
		for side in [-1,1]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x,level(x),z+side*36))
	var water := MeshInstance3D.new()
	water.mesh=st.commit()
	var shader := ShaderMaterial.new()
	shader.shader=preload("res://river.gdshader")
	water.material_override=shader
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

# Coarse distances blend broad cuts into the hills. A finer grid projects
# the roadbed onto the centerline, keeping the pavement level side to side.
var corridor := {}
var pavement := {}
const GRID = 40

# Cache the fixed terrain lattice, including the streamed border.
const SIDE = 1665
var heights := PackedFloat32Array()
func _init():
	crags.seed=18247
	crags.frequency=.00172
	crags.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	crags.fractal_octaves=4
	crags.fractal_gain=.305
	crags.domain_warp_enabled=true
	crags.domain_warp_amplitude=33.
	crags.domain_warp_frequency=.004
	heights.resize(SIDE*SIDE)
	heights.fill(INF)

func elevation(x: float,z: float) -> float:
	var index := (int(z/STEP)+832)*SIDE+int(x/STEP)+832
	if heights[index]==INF:
		var p := Vector2(x,z)
		var h := compute_height(x,z)
		var trail_dist: float=trails.get(Vector2i(x,z),80.)
		if trail_dist<72. and not pavement.has(Vector2i(x,z)):
			var influence := (1.-smoothstep(24,72,trail_dist))*smoothstep(42,185,absf(z-channel(x)))
			h=lerpf(h,road_height(p),.63*influence)
			h+=.105*sin(.83*x+.31*z)*cos(.48*z-.22*x)*influence*(1.-smoothstep(4,12,trail_dist))
		if p.x>3650 and p.x<4530 and p.y>1800 and p.y<3150:
			var cliff := absf(p.x-4050-175*sin(p.y*.006))
			var cut := smoothstep(0,90,p.y-1800)*smoothstep(0,90,3150-p.y)
			var street := roads.at(p)
			if street.g==0 and trail_dist>22 and not pavement.has(Vector2i(x,z)):
				h+=cut*22*smoothstep(22,60,trail_dist)*(1.-smoothstep(12,67,cliff))
		if p.distance_squared_to(LAKE)<660*660:
			var d := lake_radius(p)
			h=lerpf(-1.6+smoothstep(.9,1.14,d)*2.2,h,smoothstep(1.14,1.43,d))
		for town in TOWNS:
			var d := p.distance_squared_to(town)
			if d<600*600:
				var slope := road_height(p)-road_height(town)
				var pad := road_height(town)+slope*.65*smoothstep(138.,410.,sqrt(d))
				h=lerpf(pad,h,smoothstep(150,600,sqrt(d)))
		for jump in jumps:
			var dist := p.distance_squared_to(jump)
			if dist<625:
				h+=2.45*(1.-smoothstep(0,24,sqrt(dist)))
		heights[index]=h
	if sand_ready and x>2550. and x<6060. and absf(z-channel(x))>110.:
		return heights[index]+sand.dunes(self,x,z,index)
	return heights[index]

var sand_ready:=false
var sand:=preload("res://dunes.gd").new()

func compute_height(x: float,z: float) -> float:
	# Let the river continue through the graded road embankments.
	var bank := absf(z-channel(x))
	if bank<44.:
		var data := roads.at(Vector2(x,z))
		if data.r==0. and data.g==0.:
			var width := 1.+.13*sin(x*.016)+.07*cos(x*.049)
			var bed := level(x)-.49+smoothstep(12*width,33*width,bank)*1.55
			return lerpf(bed,graded_height(x,z),smoothstep(25.,44.,bank))
	return graded_height(x,z)

func graded_height(x: float,z: float) -> float:
	var key := Vector2i(x,z)
	if pavement.has(key):
		return pavement[key]
	var q := Vector2(x,z)/GRID
	var k := Vector2i(q.floor())
	var d: float=corridor.get(k,400.)
	if d>=400.:
		return natural_height(x,z)
	var t := q-q.floor()
	d=lerpf(lerpf(d,corridor.get(k+Vector2i.RIGHT,400.),t.x),
		lerpf(corridor.get(k+Vector2i.DOWN,400.),corridor.get(k+Vector2i.ONE,400.),t.x),t.y)
	var h := road_height(Vector2(x,z))
	var blend := smoothstep(48,365,d)
	var bank := absf(z-channel(x))
	if bank<120:
		blend=maxf(blend,smoothstep(25,60,d)*(1.-smoothstep(50,120,bank)))
	return lerpf(h,natural_height(x,z),blend)

func road_height(p: Vector2) -> float:
	var x := p.x
	var z := p.y
	var north := smoothstep(0,4700,-z)
	var waves := 11*sin(x*.0021+z*.0007)+8*cos(z*.0026-x*.001)
	var south := smoothstep(1400,3200,z)
	return level(x)+1.4+north*(210.+waves)+south*(26.+waves)

func grade_roads():
	var nearest := {}
	for id in roads.lines.size():
		if roads.TYPES[id]<roads.Kind.ROAD:
			for v in roads.lines[id]:
				var origin := Vector2i((v/STEP).round())
				for x in range(-7,8):
					for y in range(-7,8):
						var key := (origin+Vector2i(x,y))*STEP
						var d := Vector2(key).distance_to(v)
						if d<trails.get(key,72.):
							trails[key]=d
			continue
		var line: PackedVector2Array=roads.lines[id]
		for i in range(1,line.size()):
			var a := line[i-1]
			var b := line[i]
			var bank:=0.
			if a.y< -1550. and roads.tiers[id]==2 and i>5 and i+5<line.size():
				var in_tunnel:bool=roads.NAMES[id]=="Red Ridge Pass" and a.x>1860 and a.x<2310 and a.y< -3110
				if not in_tunnel:
					var incoming:=a-line[i-5]
					var outgoing:=line[i+5]-a
					var curve:=incoming.angle_to(outgoing)/maxf(1.,.5*(incoming.length()+outgoing.length()))
					var rate:=smoothstep(.0015,.022,absf(curve))
					bank=-signf(curve)*tan(deg_to_rad(roads.Profiles.BANK_DEG))*rate
			var center := Vector2i((a/GRID).round())
			for z in range(-10,11):
				for x in range(-10,11):
					var k := center+Vector2i(x,z)
					var d := a.distance_to(Vector2(k*GRID))
					if d<corridor.get(k,400.):
						corridor[k]=d
			center=Vector2i(((a+b)*.5/STEP).round())
			for z in range(-5,6):
				for x in range(-5,6):
					var k := (center+Vector2i(x,z))*STEP
					var p := Vector2(k)
					var q := Geometry2D.get_closest_point_to_segment(p,a,b)
					var d := q.distance_to(p)
					if d>=38 or d>=nearest.get(k,40.):
						continue
					nearest[k]=d
					pavement[k]=lerpf(road_height(q)+bank*(b-a).normalized().cross(p-q)*(1.-smoothstep(7.,18.,d)),road_height(p),smoothstep(18,38,d))

func natural_height(x: float,z: float) -> float:
	var north := 1-smoothstep(-4300,-600,z)
	var east := smoothstep(1200,4000,x)
	var edge := smoothstep(0,700,maxf(absf(x)-LIMIT.x,absf(z)-LIMIT.y))
	var hills := sin(x*.004+sin(z*.003))*cos(z*.0035)
	var ridge := 1-absf(sin(x*.002+z*.0012+.48*cos(z*.003)))
	var dunes := sin(z*.038+3*sin(x*.009))+.46*cos(z*.069+x*.014)+.28*sin(.097*z-.017*x)
	var natural := 34*hills+17*sin(z*.008+x*.003)+9*cos(x*.012-z*.006)+3*sin(.028*x)*sin(.034*z)+north*(130+168*ridge+52*hills)+east*(58*ridge+6*dunes)+edge*310

	var d := absf(z-channel(x))
	if north>0.:
		var relief := crags.get_noise_2d(x,z)
		var buffer := smoothstep(23.,72.,trails.get(Vector2i(x,z),72.))
		natural+=north*north*buffer*(12.+relief*38.+10.*relief*relief)
	var width := 1.+.13*sin(x*.016)+.07*cos(x*.049)
	var bed := level(x)-.49+smoothstep(12*width,33*width,d)*1.55
	return lerpf(bed,natural,smoothstep(48,370,d))

func ground(p: Vector2) -> float:
	var a := (p/STEP).floor()*STEP
	var uv := (p-a)/STEP
	var b := elevation(a.x+STEP,a.y)
	var c := elevation(a.x,a.y+STEP)
	if uv.x+uv.y<1:
		return elevation(a.x,a.y)*(1-uv.x-uv.y)+b*uv.x+c*uv.y
	return elevation(a.x+STEP,a.y+STEP)*(uv.x+uv.y-1)+b*(1-uv.y)+c*(1-uv.x)

func point(p: Vector2) -> Vector3:
	return Vector3(p.x,ground(p),p.y)

const Bake = preload("res://world_bake.gd")
const PREFIX = "upgrade/"

func prepare_ground():
	var data := Bake.read(PREFIX,"elevation")
	if data.size()==SIDE*SIDE*4:
		heights=data.to_float32_array()
	else:
		grade_roads()
	for t in [.21,.49,.78]:
		jumps.append(roads.sample(15,t))
	jumps.append(roads.sample(2,.23))

func _ready():
	prepare_ground()
	add_child(props)
	props.setup(self)
	make_river()
	mat.shader=preload("res://upgrade/grass.gdshader")
	Materials.surface(mat,"tar","asphalt_02")
	Materials.surface(mat,"earth","brown_mud_03")
	Materials.surface(mat,"meadow","grass_path_2")
	mat.set_shader_parameter("roads",ImageTexture.create_from_image(roads.mask))
	fittings.setup(self)
	crossings.build(self)
	stations.install(self)
	sand_ready=true
	highway_furniture()
	for y in N-1:
		for x in N-1:
			var i := y*N+x
			indices.append_array([i,i+1,i+N,i+1,i+N+1,i+N])
	relief=ImageTexture.create_from_image(relief_image())

func relief_image() -> Image:
	var data := Bake.read(PREFIX,"relief")
	if data.size()==600*540*3:
		return Image.create_from_data(600,540,false,Image.FORMAT_RGB8,data)
	var img := Image.create(600,540,false,Image.FORMAT_RGB8)
	for y in 540:
		for x in 600:
			var h := elevation(x*20-6000,y*20-5400)
			var base := Color("244b42").lerp(Color("815536"),smoothstep(345,520,x))
			base=base.lerp(Color("709099"),smoothstep(65,340,h))
			var shade := clampf((h-elevation(x*20-6020,y*20-5420))*.024,-.28,.28)
			img.set_pixel(x,y,base*(1+shade-.16*float(fposmod(h,40)<3)))
	return img

var fittings := preload("res://road_fittings.gd").new()

func highway_furniture():
	for id in roads.TYPES.size():
		if roads.TYPES[id]==roads.Kind.HIGHWAY:
			furnish(id)

func furnish(id: int):
	var length: float=roads.lengths[id][-1]
	var posts := []
	var reflectors := []
	var bands := []
	var panels := []
	var rims := []
	for meter in range(0,int(length)-30,25):
		var p := roads.sample(id,(meter+30)/length)
		var f := (roads.sample(id,(meter+32)/length)-p).normalized()
		var right := -f.orthogonal()
		var basis := Basis.looking_at(Vector3(f.x,0,f.y))
		for side in [-1.,1.]:
			var q: Vector2=p+right*side*15.3
			var data := roads.at(q)
			if data.r>.10 or data.g>.295 or stations.reserved(q):
				continue
			var base := point(q)
			fittings.register(q-f*.08,q+f*.08)
			posts.append(Transform3D(Basis.from_scale(Vector3(.15,1.02,.15)),base+Vector3.UP*.47))
			bands.append(Transform3D(Basis.from_scale(Vector3(.158,.27,.158)),base+Vector3.UP*.77))
			reflectors.append(Transform3D(Basis.from_scale(Vector3(.165,.115,.165)),base+Vector3.UP*.79))
			if meter%1000!=0 or side<0:
				continue
			var panel := base+Vector3.UP*3.45
			var face := basis
			rims.append(Transform3D(face.scaled_local(Vector3(5.78,2.18,.13)),panel))
			posts.append(Transform3D(Basis.from_scale(Vector3(.17,2.6,.17)),base+Vector3.UP*1.25))
			panels.append(Transform3D(face.scaled_local(Vector3(5.6,2.,.15)),panel))
			var label := Label3D.new()
			label.text="%s\nKM  %02d"%[roads.NAMES[id].to_upper(),meter/1000]
			label.font_size=52
			label.pixel_size=.011
			label.outline_size=2
			label.visibility_range_end=220
			label.transform=Transform3D(face,panel+face.z*.17)
			add_child(label)
			var reverse := label.duplicate() as Label3D
			reverse.transform=Transform3D(face.rotated(Vector3.UP,PI),panel-face.z*.17)
			add_child(reverse)
	batch(self,BoxMesh.new(),Color("e2ece3"),rims)
	batch(self,BoxMesh.new(),Color("e6e6dc"),posts)
	batch(self,BoxMesh.new(),Color("192630"),bands)
	batch(self,BoxMesh.new(),Color("ff992c"),reflectors)
	batch(self,BoxMesh.new(),Color("096449"),panels)

var streamed_center := Vector2i.MAX
func stream(p: Vector2,instant := false):
	ground_cover(p,instant)
	var center := Vector2i((p/TILE).floor())
	if center==streamed_center:
		return
	streamed_center=Vector2i.MAX
	for k in tiles.keys():
		if Vector2(k-center).length()>4.7:
			for key in tile_keys[k]:
				obstacles.erase(key)
			tile_keys.erase(k)
			tiles[k].queue_free()
			tiles.erase(k)
	var budget := 9 if instant else 1
	for radius in 5:
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var k := center+Vector2i(x,y)
				if tiles.has(k) or x*x+y*y>22:
					continue
				build(k)
				budget-=1
				if budget==0:
					return

	streamed_center=center

func build(k: Vector2i):
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var start := k*TILE
	for z in range(start.y,start.y+TILE+1,STEP):
		for x in range(start.x,start.x+TILE+1,STEP):
			var h := elevation(x,z)
			var bank := absf(z-channel(x))
			if bank<31 and roads.at(Vector2(x,z)).g>0.:
				h=lerpf(level(x)-.6,h,smoothstep(18,31,bank))
			verts.append(Vector3(x,h,z))
			normals.append(Vector3(elevation(x-STEP,z)-elevation(x+STEP,z),2*STEP,elevation(x,z-STEP)-elevation(x,z+STEP)).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var surface := MeshInstance3D.new()
	surface.mesh=ArrayMesh.new()
	surface.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surface.material_override=mat
	add_child(surface)
	tiles[k]=surface
	tile_keys[k]=[]
	var rural:=preload("res://countryside.gd").new()
	rural.build(self,surface,k)
	scatter(surface,k,rural.plots)
	fittings.populate(self,surface,k)
	forest.details(self,surface,k)
	props.decorate(surface,k)

func batch(tile: Node3D,mesh: Mesh, color: Color, transforms: Array, limit := 0.0):
	if transforms.is_empty():
		return
	var m := MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=mesh
	m.instance_count=transforms.size()
	for i in transforms.size():
		m.set_instance_transform(i,transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh=m
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	if mesh.surface_get_material(0)==null:
		node.material_override=mat
	node.visibility_range_end=limit
	if limit>0 and (limit<65 or mesh==forest.meadow or mesh==forest.scrub):
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.add_child(node)

func cone(top: float) -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.radial_segments=7
	mesh.top_radius=top
	mesh.bottom_radius=1
	mesh.height=1
	return mesh

func scatter(tile: Node3D,k: Vector2i,plot:=Rect2()):
	var rng := RandomNumberGenerator.new()
	rng.seed=715+k.x*101+k.y
	var trunks := []
	
	var rocks := []
	var scrub := []
	var crowns := []
	var palms := []
	var pines := []
	var understory := []
	
	var mid := (Vector2(k)+Vector2.ONE*.5)*TILE
	var lush := absf(mid.y-channel(mid.x))<750 or (mid.x< -900 and mid.y> -1000 and mid.y<3500)
	for i in (1900 if lush else 820):
		var p := Vector2(k)*TILE+Vector2(rng.randf(),rng.randf())*TILE
		if plot.has_point(p):continue
		if clear_zone(p):
			continue
		var road := roads.at(p)
		if maxf(road.r,road.g*17./14.)>.055:
			continue
		var s := rng.randf_range(.6,1.65)
		var pos := point(p)
		var bank := absf(p.y-channel(p.x))
		if bank<27:
			continue
		var jungle := in_jungle(p,bank)
		if not jungle and i>=820:
			continue
		var r := .26*s
		var arid := p.x>2500. and not jungle
		var grove := sin(p.x*.016+.9*cos(.013*p.y))+cos(p.y*.022+p.x*.005)+.54*sin(p.x*.058+p.y*.032)
		if i%8==0 and (grove>.89 or pos.y>185 or rng.randf()<.12):
			s*=rng.randf_range(.34,1.21)
			var dimensions := Vector3(1.3,rng.randf_range(.46,1.18),rng.randf_range(.73,1.47))*s
			rocks.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(dimensions),pos-Vector3.UP*.06))
			r=1.04*s
		elif pos.y>121 and pos.y<320 and p.x<2480 and grove>.58+(pos.y-120.)*.004:
			var factor := s*(1.-smoothstep(215.,360.,pos.y)*.48)
			trunks.append(Transform3D(Basis.from_scale(Vector3(.28,11.,.28)*factor),pos+Vector3.UP*4.5*factor))
			pines.append(Transform3D(Basis(Vector3.UP,p.x).scaled_local(Vector3(factor,factor*(.96+.15*cos(p.y)),factor)),pos))
			r=.28*factor
		elif arid:
			if grove>.45 and i%2==0:
				scrub.append(Transform3D(Basis(Vector3.UP,p.x).scaled(Vector3(1.,.63,1.)*s),pos))
			continue
		elif jungle:
			var palm := i%7==0 and bank<220
			s*=rng.randf_range(.77,1.25)
			var h := 9.05 if palm else 10.5
			trunks.append(Transform3D(Basis.from_scale(Vector3(.36,h+1,.36)*s),pos+Vector3.UP*(h-1)*.5*s))
			var t := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),pos)
			if i%3==0: understory.append(Transform3D(Basis(Vector3.UP,p.x).scaled(Vector3.ONE*(.72+.54*s)),pos+Vector3(1.2,0,.3)))
			if palm:
				palms.append(t)
			else:
				crowns.append(t)
			r=.36*s
		elif p.x<2320 and pos.y<240 and (grove>1.38+.25*sin(p.y*.003) or i%101==0):
			s*=rng.randf_range(.94,1.46)
			trunks.append(Transform3D(Basis.from_scale(Vector3(.22,5.5,.22)*s),pos+Vector3.UP*2.1*s))
			var shape := Vector3(.58,.52,.58)*s
			crowns.append(Transform3D(Basis(Vector3.UP,p.y).scaled(shape),pos-Vector3.UP*.18*s))
		else:
			continue
		var key := Vector2i((p/CELL).floor())
		if not obstacles.has(key):
			obstacles[key]=[]
			tile_keys[k].append(key)
		obstacles[key].append(Vector3(p.x,p.y,r))
	batch(tile,forest.bush,Color.WHITE,understory,580.)
	batch(tile,forest.pine,Color.WHITE,pines,980.)
	batch(tile,forest.tree,Color.WHITE,crowns,650.)
	batch(tile,forest.branches,Color.WHITE,crowns,235.)
	batch(tile,forest.bush,Color.WHITE,scrub,330.)
	if not crowns.is_empty():
		var far := []
		for t in crowns:
			far.append(Transform3D(t.basis.scaled_local(Vector3(2.5,2.8,2.5)),t.origin+t.basis.y*6.))
		batch(tile,forest.bush,Color.WHITE,far,1350.)
		tile.get_child(-1).visibility_range_begin=650.
	batch(tile,forest.palm,Color.WHITE,palms,870.)
	var trunk_mesh := cone(.53)
	trunk_mesh.material=forest.bark
	batch(tile,trunk_mesh,Color.WHITE,trunks,870.)
	batch(tile,forest.stone,Color.WHITE,rocks,825.)

func in_jungle(p: Vector2,bank: float) -> bool:
	return bank<270 or (p.x< -1200 and p.y> -700 and p.y<3200)

# Stream small plots independently so the dense understory follows the camera.
const PLOT = 24
var previous_plot := Vector2i.MAX
var pending := []
func ground_cover(p: Vector2,instant: bool):
	var center := Vector2i((p/PLOT).floor())
	if previous_plot!=center:
		previous_plot=center
		pending.clear()
		for k in detail.keys():
			if Vector2(center-k).length()>3.7:
				detail[k].queue_free()
				detail.erase(k)
		for ring in 4:
			for x in range(-ring,ring+1):
				for z in range(-ring,ring+1):
					var key := center+Vector2i(x,z)
					if maxi(absi(x),absi(z))==ring and x*x+z*z<=13 and not detail.has(key):
						pending.append(key)
	for i in (mini(9 if instant else 1,pending.size())):
		plant_plot(pending.pop_front())

func plant_plot(k: Vector2i):
	var node := Node3D.new()
	add_child(node)
	detail[k]=node
	var rng := RandomNumberGenerator.new()
	rng.seed=hash(k)
	var blades := []
	var ferns := []
	var tufts := []
	var blooms := []
	var dry := []
	var bushes := []
	var middle := (Vector2(k)+Vector2.ONE*.5)*PLOT
	var near_water := absf(middle.y-channel(middle.x))<310
	var count := 240 if middle.x>2650 and not near_water else (980 if near_water else 1180)
	for i in count:
		var p := (Vector2(k)+Vector2(rng.randf(),rng.randf()))*PLOT
		if clear_zone(p):
			continue
		var road := roads.at(p)
		if maxf(road.r,road.g*17./14.)>rng.randf_range(.19,.23):
			continue
		var bank := absf(p.y-channel(p.x))
		if bank<18:
			continue
		var jungle := in_jungle(p,bank)
		var arid := not jungle and p.x>2500.
		var cover := sin(p.x*.34+sin(p.y*.11))+cos(p.y*.27+.12*p.x)
		if arid and (i>120 or cover<.35): continue
		if not jungle and not arid and cover< -1.25 and i>400: continue
		var pos := point(p)
		if (pos.y>255 and i>110) or pos.y<level(p.x) and bank<32:
			continue
		var size := rng.randf_range(.53,1.35)
		var turn := Basis(Vector3.UP,rng.randf()*TAU)
		if arid or pos.y>255:
			dry.append(Transform3D(turn.scaled(Vector3(size,size*.96,size)),pos))
		elif not jungle or i%3==0:
			var h := size*(1.15+.28*cover+.22*sin(.063*p.x))*clampf((road.g*17.-6.)*-.24,.42,1.)
			tufts.append(Transform3D(turn.scaled(Vector3(size,h,size)),pos))
			if not jungle and i%23==0 and cover>.08 and pos.y<220 and sin(p.x*.115+.49*cos(p.y*.22))+cos(p.y*.13)>.35:
				blooms.append(Transform3D(turn.scaled(Vector3(size,h,size)),pos))
		elif jungle and i%62==0 and bank>27 and maxf(road.r,road.g*17./14.)<.18:
			bushes.append(Transform3D(turn.scaled(Vector3.ONE*size),pos))
		elif jungle and i%14==0 and bank>23:
			ferns.append(Transform3D(turn.scaled(Vector3.ONE*size),pos))
		else:
			var h := size*(.97+.33*sin(.45*p.x)*sin(.3*p.y))
			blades.append(Transform3D(turn.scaled(Vector3(size,h,size)),pos))
	batch(node,forest.flowers,Color.WHITE,blooms,54.)
	batch(node,forest.meadow,Color.WHITE,tufts,84.)
	batch(node,forest.scrub,Color.WHITE,dry,84.)
	batch(node,forest.grass,Color.WHITE,blades,58.)
	batch(node,forest.fern,Color.WHITE,ferns,84.)
	batch(node,forest.bush,Color.WHITE,bushes,95.)

func collision(p: Vector2) -> Vector2:
	var stop_hit := stations.contact(p)
	if stop_hit!=Vector2.ZERO: return stop_hit
	var barrier_hit := crossings.contact(p)
	if barrier_hit!=Vector2.ZERO: return barrier_hit
	var rail := fittings.contact(p)
	if rail!=Vector2.ZERO: return rail
	var barrier := props.contact(p)
	if barrier!=Vector2.ZERO:
		return barrier
	var k := Vector2i((p/CELL).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			for obj in obstacles.get(k+Vector2i(x,z),[]):
				var d := p-Vector2(obj.x,obj.y)
				if d.length_squared()<.000001:return Vector2.RIGHT*(obj.z+1.04)
				if d.length()<obj.z+1.04:
					return d.normalized()*(obj.z+1.04-d.length())
	return Vector2.ZERO
