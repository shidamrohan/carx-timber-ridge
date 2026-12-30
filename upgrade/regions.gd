extends Node3D

var land
var groups := {}
var solid := {}
var lamps := []
var monuments := PackedVector2Array()
var crags := []
var fuel := PackedVector2Array()
var fuel_frames := []
var lod := 0
const STEEL = Color("879399")
const CONCRETE = Color("9a958a")
const INK = Color("29353b")
const GOLD = Color("ffc542")
const MARKS = [Vector2(-3800,-3600),Vector2(-2000,4100),Vector2(3700,-700),Vector2(0,-1300),Vector2(3700,3800),Vector2(900,-4700),Vector2(-2700,2010)]
const TITLES = ["Cedar Lookout","Vale Silo","Amber Stack","Ridge Radio","Sunfire Spire","Summit Beacon","Lake Tower"]

func box(pos: Vector3,size: Vector3,color: Color,frame:=Basis.IDENTITY):
	var key := Vector2i((Vector2(pos.x,pos.z)/400.).floor())
	var id := str(key)+str(color)+str(lod)
	if not groups.has(id):
		groups[id]=[color,[],lod]
	groups[id][1].append(Transform3D(frame.scaled_local(size),pos))

func flush():
	for g in groups.values():
		land.batch(self,BoxMesh.new(),g[0],g[1],float(g[2]))
	groups.clear()

func block(p: Vector2,r: float):
	var cell := Vector2i((p/24.).floor())
	if not solid.has(cell):
		solid[cell]=[]
	solid[cell].append(Vector3(p.x,p.y,r))

func contact(p: Vector2) -> Vector2:
	var cell := Vector2i((p/24.).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for hit in solid.get(cell+Vector2i(x,y),[]):
				var diff := p-Vector2(hit.x,hit.y)
				if diff.length()<hit.z+1:
					return diff.normalized()*(hit.z+1-diff.length())
	return Vector2.ZERO

func beam(a: Vector3,b: Vector3,width: float,height: float,color: Color):
	if a.distance_to(b)<.01:
		return
	box((a+b)*.5,Vector3(width,height,a.distance_to(b)+.07),color,Basis.looking_at(b-a))

func setup(world):
	land=world
	var lake := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size=Vector2(1030,730)
	lake.mesh=plane
	lake.position=Vector3(land.LAKE.x,-1,land.LAKE.y)
	var water := ShaderMaterial.new()
	water.shader=preload("res://upgrade/lake.gdshader")
	lake.material_override=water
	lake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	for i in 3:
		town(i)
	for hub in land.HUBS:
		block(hub,17.5)
		for i in 36:
			var p: Vector2=hub+Vector2.from_angle(i*TAU/36.)*18
			box(land.point(p)+Vector3.UP*.22,Vector3(3.3,.46,1),Color.WHITE if i%2 else INK,Basis(Vector3.UP,-i*TAU/36.+PI*.5))
	for i in MARKS.size():
		landmark(i)
	roadworks()
	var stone := SphereMesh.new()
	stone.radial_segments=9
	stone.rings=5
	stone.radius=1
	stone.height=2
	var face := StandardMaterial3D.new()
	face.albedo_texture=preload("res://materials.gd").texture("brown_mud_03_diff_1k.jpg")
	face.albedo_color=Color("dc9273")
	face.uv1_triplanar=true
	face.uv1_world_triplanar=true
	face.uv1_scale=Vector3.ONE*.15
	stone.material=face
	land.batch(self,stone,Color.WHITE,crags,1200.)
	flush()

func town(i: int):
	var hub: Vector2=land.TOWNS[i]
	var wall: Color=[Color("864e34"),Color("d4bc97"),Color("ca7950")][i]
	var roof: Color=[Color("284b43"),Color("455867"),Color("e0be87")][i]
	var station := false
	for j in 24:
		var dir := Vector2.from_angle(j*TAU/24.)
		var p := hub+dir*109.
		var clear := true
		for d in [0.,10.,-10.]:
			for w in [0.,10.,-10.]:
				var mask: Color=land.roads.at(p+Vector2(d,w))
				if mask.g>.13 or mask.r>.13:
					clear=false
		if not clear:
			continue
		var pos: Vector3=land.point(p)
		var basis := Basis.looking_at(Vector3(dir.x,0,dir.y))
		var front := basis.z
		var across := basis.x
		var height := 5.3+i*1.6+(j%3)*1.6
		box(pos+Vector3.UP*height*.5,Vector3(17,height,12),wall,basis)
		block(p,8.5)
		if i==0:
			for side in [-1,1]:
				box(pos+Vector3.UP*(height+1.5)+front*side*3.2,Vector3(18,.55,7.7),roof,basis*Basis(Vector3.RIGHT,side*.44))
		else:
			box(pos+Vector3.UP*height,Vector3(18,.55,13),roof,basis)
		lod=360
		box(pos+front*7.6+Vector3.UP*.075,Vector3(21,.19,3.1),CONCRETE,basis)
		for slot in range(-2,3):
			box(pos+front*6.08+across*slot*3.2+Vector3.UP*2.8,Vector3(1.8,2,.14),INK,basis)
		box(pos+front*6.17+Vector3.UP*1.5,Vector3(1.6,3,.22),roof,basis)
		box(pos+front*7.+Vector3.UP*3.3,Vector3(3.2,.21,2.2),roof,basis)
		var light := pos+front*8+across*9
		box(light+Vector3.UP*3.3,Vector3(.15,6.6,.15),INK)
		box(light+Vector3.UP*6.6,Vector3(1.4,.28,.55),GOLD,basis)
		lamps.append(light+Vector3.UP*6.25)
		var lot := pos+front*15
		var m: Color=land.roads.at(Vector2(lot.x,lot.z))
		if m.g<.06 and m.r<.06:
			box(lot,Vector3(20,.1,12),INK,basis)
			for slot in range(-3,4):
				box(lot+across*slot*3+Vector3.UP*.07,Vector3(.11,.04,5),Color.WHITE,basis)
			if not station:
				station=true
				fuel.append(Vector2(lot.x,lot.z))
				fuel_frames.append(basis)
		lod=0

func landmark(i: int):
	var p: Vector2=MARKS[i]+Vector2(46,-47)
	if i==6: p=MARKS[i]+Vector2(0,-375)
	for j in 40:
		var test: Color=land.roads.at(p)
		if test.r==0 and test.g==0:
			break
		p+=Vector2(7,-6)
	var pos: Vector3=land.point(p)
	var h := 55.+i*7
	var col: Color=[Color("985c34"),CONCRETE,Color("c45332"),INK,Color("af5133"),Color.WHITE,STEEL][i]
	block(p,5)
	monuments.append(p)
	lod=1580
	for j in 8:
		var width := 2. if i==3 else (12.-j*.95 if i==4 else 6.)
		box(pos+Vector3.UP*(j+.5)*h/8.,Vector3(width,h/8.+.03,width),col if j%2==0 or i==4 else col.lightened(.22))
	if i in [0,6]:
		box(pos+Vector3.UP*h,Vector3(16,7,16),INK)
		box(pos+Vector3.UP*(h+4),Vector3(18,1,18),GOLD)
	elif i==3 or i==5:
		for j in 4:
			box(pos+Vector3.UP*(h-j*6),Vector3(16-j*2,1,1),GOLD)
	elif i!=4:
		box(pos+Vector3.UP*h,Vector3(8,2,8),GOLD)
	lod=0

func chevron(edge: Vector3,f: Vector2,outside: Vector2):
	var frame := Basis.looking_at(Vector3(f.x,0,f.y))
	var center := edge+Vector3.UP*2.05
	var inward := Vector3(-outside.x,0,-outside.y)
	box(edge+Vector3.UP*1.12,Vector3(.105,2.25,.105),STEEL)
	box(center,Vector3(1.1,1.27,.11),INK,frame)
	box(center,Vector3(1.01,1.18,.13),GOLD,frame)
	for face in [-1.,1.]:
		var surface: Vector3=center+frame.z*.083*face
		for end in [-1.,1.]:
			var a: Vector3=surface-inward*.22+Vector3.UP*end*.47
			var b := surface+inward*.22
			box((a+b)*.5,Vector3(.225,a.distance_to(b)+.11,.032),Color("15191c"),Basis(frame.z,Vector3.UP.signed_angle_to((b-a).normalized(),frame.z))*frame)

func roadworks():
	var roads=land.roads
	for id in roads.lines.size():
		if roads.TYPES[id]<2:
			continue
		var length: float=roads.lengths[id][-1]
		var w: float=roads.WIDTHS[id]
		var first_portal := true
		var previous := Vector2.ZERO
		for m in range(0,int(length),6):
			var a: Vector2=roads.sample(id,m/length)
			var b: Vector2=roads.sample(id,(m+6)/length)
			var p := (a+b)*.5
			var f := (b-a).normalized()
			var side := f.orthogonal()
			var base: Vector3=land.point(p)
			var basis := Basis.looking_at(land.point(b)-land.point(a))
			var tunnel: bool = id==12 and p.x>1910 and p.x<2260 and p.y< -3160
			lod=580
			if tunnel:
				box(base+Vector3.UP*7.3,Vector3(17,1.4,6.6),CONCRETE,basis)
				var mound := sin(clampf((p.x-1900.)/360.,0.,1.)*PI)
				for signum in [-1.,1.]:
					var radius := 11.+mound*7.+2.*sin(m)
					var rock: Vector3 = base+basis.x*signum*(radius+6.)+Vector3.UP*(3.+3.*sin(.2*m))
					crags.append(Transform3D(basis.scaled_local(Vector3(radius,radius+3.,11.)),rock))
				crags.append(Transform3D(basis.scaled_local(Vector3(13.+mound*14.,8.+13.*mound,12.)),base+Vector3.UP*(16.5+13.*mound)))
				for j in 5:
					var span := (18.+mound*14.)-j*2.4
					var lift := 2.+mound*3.
					var shade := Color("91523c").lightened(.045*(j%3))
					box(base+Vector3.UP*(8.+(j+.5)*lift),Vector3(span*.75,lift+.35,7.1),shade,basis)
					for signum in [-1.,1.]:
						box(base+basis.x*signum*(10.7+j*2.8)+Vector3.UP*1.5,Vector3(5.5,14.-j*1.7+mound*5.,7.2),shade,basis)
				if first_portal:
					first_portal=false
					var sign := Label3D.new()
					sign.text="RED RIDGE    /    6.5 m"
					sign.font_size=64
					sign.pixel_size=.012
					sign.transform=Transform3D(basis,base+basis.z*3.77+Vector3.UP*7.28)
					sign.visibility_range_end=250
					add_child(sign)
					box(base+basis.z*3.55+Vector3.UP*7.28,Vector3(11.8,1.4,.34),INK,basis)
				box(base+Vector3.UP*6.55,Vector3(.36,.15,3),GOLD,basis)
			if (id==12 and m>48 and m<length-48):
				for d in [-1.,1.]:
					var offset: Vector2=side*(w+.35)*d
					var edge: Vector3=land.point(p+offset)
					if tunnel:
						box(base+basis.x*(w+1.)*d+Vector3.UP*3,Vector3(1.4,7.5,6.55),CONCRETE,basis)
					else:
						for h in [.74,.95]:
							beam(land.point(a+offset)+Vector3.UP*h,land.point(b+offset)+Vector3.UP*h,.21,.18,STEEL)
						if id==12 and m%18==0:
							var prior: Vector2=a-roads.sample(id,(m-20.)/length)
							var upcoming: Vector2=roads.sample(id,(m+26.)/length)-b
							if prior.angle_to(upcoming)*d>.19:
								chevron(edge,f,side*d)
						box(edge+Vector3.UP*.43,Vector3(.2,1,.2),INK)
						box(edge+Vector3.UP*1.1,Vector3(.24,.16,.24),GOLD)
					block(p+offset, .16)
					block(a+offset, .16)
					block(p+offset+f*1.5,.16)
					block(p+offset-f*1.5,.16)
			elif id in [8,9,10,13,14,20] and m%42==0 and absf(p.y-land.channel(p.x))>68:
				var pole: Vector3=land.point(p+side*(w+2.))
				box(pole+Vector3.UP*4.3,Vector3(.24,9,.24),Color("694831"))
				box(pole+Vector3.UP*8,Vector3(3,.2,.2),INK,basis)
				if previous!=Vector2.ZERO and m%210!=0:
					var old: Vector3=land.point(previous)
					beam(old+Vector3.UP*8,pole+Vector3.UP*8,.065,.065,INK)
				previous=p+side*(w+2.)
			if id in [10,13,14] and m%240<120:
				var left := a-side*9
				var right := b-side*9
				if land.roads.kind(left)==0 and land.roads.kind(right)==0:
					var post: Vector3=land.point(left)
					box(post+Vector3.UP*.64,Vector3(.19,1.5,.19),Color("725239"))
					for height in [.46,1.]:
						beam(post+Vector3.UP*height,land.point(right)+Vector3.UP*height,.09,.16,Color("967451"))
			lod=0

func decorate(tile: Node3D,k: Vector2i):
	var rng := RandomNumberGenerator.new()
	rng.seed=hash(k)+354
	var logs := []
	var reeds := []
	var dry := []
	var walls := []
	for i in 150:
		var p := (Vector2(k)+Vector2(rng.randf(),rng.randf()))*400
		var c: Color=land.roads.at(p)
		if c.r>.03 or c.g>.03 or land.clear_zone(p):
			continue
		var d: float=absf(p.y-land.channel(p.x))
		var pos: Vector3=land.point(p)
		if d>20 and d<31 or absf(land.lake_radius(p)-1.07)<.05:
			reeds.append(Transform3D(Basis.from_scale(Vector3(1.7,2.3,1.7)),pos))
		elif p.x>2700 and d>180:
			if p.y>1850 and p.y<3100 and absf(p.x-4050-175*sin(p.y*.006))<53 and c.g==0:
				walls.append(Transform3D(Basis.from_scale(Vector3(15,35+sin(p.x)*12,21)),pos))
			elif i%2==0:
				dry.append(Transform3D(Basis.from_scale(Vector3(1.6,.78,1.6)),pos))
		elif i<22 and land.in_jungle(p,d) and d>30:
			logs.append(Transform3D(Basis(Vector3.UP,p.x)*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(.23,4,.23)),pos+Vector3.UP*.17))
	land.batch(tile,land.cone(.76),Color("583b2a"),logs,390.)
	land.batch(tile,land.forest.grass,Color.WHITE,reeds,380.)
	land.batch(tile,land.forest.scrub,Color.WHITE,dry,355.)
	land.batch(tile,land.forest.stone,Color.WHITE,walls,980.)
