extends RefCounted
# Positions are local to the streamed tile. Highway z is rebased every few km.
const Wildlife=preload("res://wildlife.gd")
var windows:=[]
var land
var tile:Node3D
var key
var road:bool
var plots:=Rect2()
var homes:=PackedVector2Array()
var pivot:=Vector3.ZERO
var facing:=Basis.IDENTITY
var pieces:=[]
var shades:=[]
var terrain_offset:=0.
const STEEL:=Color("616467")
const IVORY:=Color("eddfbf")
const WOOD:=Color("73503a")
const GLASS:=Color("344850")

func at(q:Vector2)->Vector3:
	var h:float=land.ground(q+Vector2(0,terrain_offset))
	return Vector3(q.x,h,q.y)

func open(q:Vector2)->bool:
	if road:return absf(q.x-land.axis(key*256.-q.y).x)>20.
	var mask:Color=land.roads.at(q)
	return maxf(mask.r,mask.g)<.01 and absf(q.y-land.channel(q.x))>54. and not (land.clear_zone(q) if "props" in land else land.stations.reserved(q))

func solid(p:Vector3,r:float):
	if facing!=Basis.IDENTITY:p=pivot+facing*(p-pivot)
	var obj:=Vector3(p.x,p.z,r)
	if road:
		land.obstacles[key].append(obj)
	else:
		var cell:=Vector2i((Vector2(p.x,p.z)/land.CELL).floor())
		if not land.obstacles.has(cell):
			land.obstacles[cell]=[]
			land.tile_keys[key].append(cell)
		land.obstacles[cell].append(obj)

func part(p:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY):
	if facing!=Basis.IDENTITY:
		p=pivot+facing*(p-pivot)
		b=facing*b
	if c==GLASS and size.y>1. and minf(size.x,size.z)<.2 and sin(p.x*2.+p.z)>-.4:
		windows.append(Transform3D(b.scaled_local(size),p))
		return
	pieces.append(Transform3D(b.scaled_local(size),p))
	shades.append(c)

func beam(a:Vector3,b:Vector3,w:float,c:Color):
	var frame:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	part((a+b)*.5,Vector3(w,a.distance_to(b),w),c,frame)

func house(q:Vector2,variant_id:int):
	var p:=at(q)
	var wall:Color=[Color("a04a33"),Color("d4bd8c"),Color("aaa28b")][variant_id]
	var roof:Color=[Color("434e52"),Color("88432c"),Color("465344")][variant_id]
	part(p+Vector3.UP*1.5,Vector3(11,5.4,8),wall)
	part(p+Vector3.UP*.15,Vector3(11.25,1.2,8.25),STEEL)
	for side in [-1.,1.]:
		var tilt:=Basis(Vector3.RIGHT,side*.45)
		var plane:=p+Vector3(0,5.38,side*2.23)
		part(plane,Vector3(12,.24,5.06),roof,tilt)
		for rib in range(-9,10):
			part(plane+tilt.y*.145+Vector3.RIGHT*rib*.62,Vector3(.055,.085,5.06),roof.lightened(.12),tilt)
		part(p+Vector3(0,4.24,4.53*side),Vector3(12,.22,.14),IVORY)
		for x in [-2.,2.]:
			part(p+Vector3(side*5.55,2.55,x),Vector3(.12,1.82,1.53),IVORY)
			part(p+Vector3(side*5.63,2.55,x),Vector3(.07,1.58,1.33),GLASS)
			part(p+Vector3(side*5.7,2.55,x),Vector3(.07,1.58,.09),IVORY)
		if side>0:
			for j in 10:part(p+Vector3(0,4.3+.2*j,0),Vector3(11,.21,8.-.8*j),wall)
		for x in [-3.6,3.6]:
			part(p+Vector3(x,2.36,side*4.05),Vector3(1.92,1.94,.12),IVORY)
			part(p+Vector3(x,2.36,side*4.13),Vector3(1.7,1.72,.06),GLASS)
			part(p+Vector3(x,2.36,side*4.18),Vector3(.07,1.73,.06),IVORY)
			part(p+Vector3(x,2.36,side*4.18),Vector3(1.72,.07,.06),IVORY)
		part(p+Vector3(0,1.87,side*4.07),Vector3(1.6,2.75,.21),WOOD)
		part(p+Vector3(0,3.36,side*4.84),Vector3(5.3,.15,2.),roof,Basis(Vector3.RIGHT,side*.16))
		for x in [-2.31,2.31]:part(p+Vector3(x,1.46,side*5.5),Vector3(.15,3.53,.15),IVORY)
		for x in [-3.6,0.,3.6]:solid(p+Vector3(x,0,side*2.),2.13)
	part(p+Vector3.UP*6.5,Vector3(12.04,.18,.31),roof)
	for j in 3:
		part(p+Vector3(0,.09+.18*j,6.5-.35*j),Vector3(3,.18,.4),STEEL)
	part(p+Vector3(0,.51,4.9),Vector3(5.18,.18,1.74),WOOD)
	part(p+Vector3(3.6,5.9,1.),Vector3(.88,3,.82),Color("804232"))
	part(p+Vector3(3.6,7.41,1.),Vector3(1.04,.2,1.),STEEL)

func water_tower(p:Vector3):
	for x in [-2.,2.]:
		for z in [-2.,2.]:
			var foot:=p+Vector3(x,-2,z)
			beam(foot,p+Vector3(x*.68,13,z*.68),.24,STEEL)
			solid(foot,.28)
			for i in 3:
				beam(p+Vector3(x,4*i,z),p+Vector3(-x,4*i+4,z),.12,STEEL)
				beam(p+Vector3(x,4*i,z),p+Vector3(x,4*i+4,-z),.12,STEEL)
	for i in 24:
		var b:=Basis(Vector3.UP,i*TAU/24.)
		part(p+b.z*2.85+Vector3.UP*14.25,Vector3(.77,4.5,.18),Color("9d4832"),b)
		for h in [12.,14.,16.5]:part(p+b.z*2.98+Vector3.UP*h,Vector3(.8,.21,.14),IVORY,b)
		part(p+b.z*1.46+Vector3.UP*17.,Vector3(.85,.16,3.36),STEEL,b*Basis(Vector3.RIGHT,.34))
	part(p+Vector3.UP*12.,Vector3(4.2,.4,4.2),STEEL)

func farm(q:Vector2,seed_id:int)->bool:
	var y:=at(q).y
	for x in range(-32,33,8):
		for z in range(-40,41,8):
			var v:=q+Vector2(x,z)
			if not open(v) or absf(at(v).y-y)>5.:return false
	var home:=q+Vector2(-16,-28)
	for site in [home,q+Vector2(13,-28)]:
		for dx in [-6.,6.]:
			for dz in [-5.,5.]:
				if absf(at(site+Vector2(dx,dz)).y-at(site).y)>.87:return false
	plots=Rect2(q-Vector2(32,40),Vector2(64,80))
	house(home,seed_id%3)
	if seed_id%2==0:water_tower(at(q+Vector2(21,-28)))
	else:house(q+Vector2(13,-28),(seed_id+1)%3)
	var crop:=Color("b7984c") if seed_id%3==0 else Color("758039")
	var plants:=[]
	for row in 28:
		var a:=q+Vector2(row*2.-27.,-14.)
		var tone:=crop.lightened(.09*sin(row*7.))
		for j in 10:
			var v:=at(a+Vector2(0,j*5))
			var w:=at(a+Vector2(0,j*5+5))
			var b:=Basis.looking_at(w-v)
			part((v+w)*.5-Vector3.UP*.245,Vector3(1.42,.64,v.distance_to(w)+.015),tone.darkened(.44),b)
			for blade in 5:
				var t:=blade*.2+.1
				plants.append(Transform3D(Basis(Vector3.UP,row*3.+j+.4*blade).scaled_local(Vector3(1.24,1.36+.21*cos(j+blade),1.24)),v.lerp(w,t)))
	land.batch(tile,land.forest.cereal,Color.WHITE,plants,175.)
	tile.get_child(-1).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in 16:
		var a:=at(q+Vector2(-30+j*4,38))
		part(a+Vector3.UP*.55,Vector3(.15,1.55,.15),WOOD)
		if j<15:
			var end:=at(q+Vector2(-26+j*4,38))
			for section in 4:solid(a.lerp(end,.25*section),.1)
			for h in [.52,1.06]:beam(a+Vector3.UP*h,end+Vector3.UP*h,.09,WOOD)
		else:solid(a,.1)
	return true

func pylon(q:Vector2,next:Vector2):
	if not open(q):return
	for home in homes:
		if q.distance_squared_to(home)<200.:return
	var p:=at(q)
	for i in 4:
		var b:=Basis(Vector3.UP,i*PI*.5)
		var corner:=p+b*Vector3(3,0,3)
		solid(corner,.3)
		beam(corner-Vector3.UP*3,p+b*Vector3(.86,28,.86),.23,STEEL)
		for j in 7:
			var r:=3.-j*.305
			for side in [-1.,1.]:
				beam(p+b*Vector3(side*r,j*4,r),p+b*Vector3(-side*(r-.305),j*4+4,r-.305),.117,STEEL)
	var crossbar:=Vector3.RIGHT if road else Vector3.BACK
	var end:=at(next)
	var link:=next!=q and open(next)
	for i in range(1,10):
		var u:=i*.1
		if at(q.lerp(next,u)).y>lerpf(p.y,end.y,u)+6.:link=false
	for h in [21.,26.]:
		beam(p+Vector3.UP*h-crossbar*6,p+Vector3.UP*h+crossbar*6,.34,STEEL)
		for side in [-1.,1.]:
			var tip:Vector3=crossbar*side*5.7+Vector3.UP*h
			beam(p+tip,p+Vector3.UP*(h+2.),.16,STEEL)
			beam(p+tip,p+tip-Vector3.UP*1.5,.24,GLASS)
			if not link:continue
			var last:=p+tip-Vector3.UP*1.5
			for j in range(1,17):
				var t:=j/16.
				var pt:=p.lerp(end,t)+tip-Vector3.UP*(1.5+31.*t*(1.-t))
				beam(last,pt,.072,STEEL)
				last=pt

func shop(style:int):
	var wall:Color=[Color("ad664c"),Color("bdaa85"),Color("657b77")][style]
	var fabric:Color=[Color("274940"),Color("a5402d"),Color("364558")][style]
	var height:=4.6 if style==1 else 8.
	part(pivot+Vector3.UP*(height*.5-.5),Vector3(13,height+1.,8.5),wall)
	part(pivot+Vector3.UP*height,Vector3(13.4,.37,8.9),IVORY)
	part(pivot+Vector3.UP*(height+.26),Vector3(13.,.32,8.5),STEEL)
	part(pivot+Vector3(-3,height+1.,.4),Vector3(2.,1.45,2.),GLASS)
	part(pivot+Vector3(0,1.82,4.31),Vector3(11.9,2.98,.12),GLASS)
	part(pivot+Vector3(0,.09,5.5),Vector3(13.8,.45,2.78),Color("a69d91"))
	for i in range(-3,4):
		part(pivot+Vector3(i*1.94,1.82,4.42),Vector3(.13,3.02,.12),IVORY)
	for i in range(-9,10):
		var c:Color=fabric if i%2==0 else IVORY
		part(pivot+Vector3(i*.65,3.51,5.07),Vector3(.65,.15,1.86),c,Basis(Vector3.RIGHT,.26))
		part(pivot+Vector3(i*.65,3.13,5.96),Vector3(.65,.32,.11),c)
	for x in range(-5,6,2):
		if height>6.:
			part(pivot+Vector3(x,5.97,4.28),Vector3(1.42,1.98,.13),IVORY)
			part(pivot+Vector3(x,5.97,4.37),Vector3(1.22,1.76,.07),GLASS)
			part(pivot+Vector3(x,5.97,4.44),Vector3(.07,1.76,.09),IVORY)
		for z in [-2.,2.]:solid(pivot+Vector3(x,0,z),2.18)
	var label:=Label3D.new()
	label.text=["PROVISIONS","MOTOR WORKS","BAKERY"][style]
	label.font_size=56
	label.pixel_size=.013
	label.outline_size=5
	label.visibility_range_end=115.
	label.transform=Transform3D(facing,pivot+facing.z*4.36+Vector3.UP*4.16)
	tile.add_child(label)

func town(mid:Vector2):
	# Only fill existing urban streets in the original valley. The expanded
	# map already has hand-placed town centres.
	for street in ["Vale Market","South Market","Stonemill","Flats Parkway"]:
		var route:int=land.roads.NAMES.find(street)
		if route<0:continue
		var path:PackedVector2Array=land.roads.lines[route]
		var center:=path.size()>>1
		if mid.distance_squared_to(path[center])>580.*580.:continue
		for j in range(maxi(1,center-14),mini(center+15,path.size()-1),2):
			var dir:=(path[j+1]-path[j-1]).normalized()
			for side in [-1.,1.]:
				var normal:Vector2=dir.orthogonal()*side
				var q:=path[j]+normal*25.
				if absf(q.x-mid.x)>188.:continue
				if absf(q.y-mid.y)>188. or not open(q):continue
				var safe:=true
				pivot=at(q)
				for v in [Vector2(7,7),Vector2(-7,7),Vector2(7,-7),Vector2(-7,-7)]:
					var pt:Vector2=q+v.x*dir+v.y*normal
					if not open(pt) or absf(at(pt).y-pivot.y)>1.:safe=false
				for other in homes:
					if q.distance_squared_to(other)<18.*18.:safe=false
				if not safe:continue
				facing=Basis.looking_at(Vector3(normal.x,0,normal.y))
				var style:=posmod(j+route+int(side),3)
				if posmod(j+int(side)*3,7)<3:shop(style)
				else:house(q,style)
				facing=Basis.IDENTITY
				for step in 6:
					var start:=at(q-normal*(6.+step*2.))
					var end:=at(q-normal*(8.+step*2.))
					var b:=Basis.looking_at(end-start)
					part((start+end)*.5-Vector3.UP*.05,Vector3(2.6,.19,start.distance_to(end)-.015),Color("ad9d87"),b)
				homes.append(q)
	if homes.size()>0:tile.set_meta("homes",homes)

func build(world,parent,id):
	land=world
	tile=parent
	key=id
	road=id is int
	var seed_id:=absi(hash(id))
	if road:
		terrain_offset=land.base-id*256.
		if land.kind(id)!="Grassland":return
		var x:float=land.axis(id*256.+128.).x
		if posmod(id,4)==0:Wildlife.flock(tile,at(Vector2(x,-128))+Vector3.UP*52.)
		if posmod(id,3)==1:Wildlife.new().spawn(land,tile,at(Vector2(x-23,-129)),key)
		if posmod(id,3)==0 and land.region(id*256.+128.)!=1:farm(Vector2(x-64.,-128.),seed_id)
		if land.kind(id+1)=="Grassland":
			pylon(Vector2(x+93,-128),Vector2(land.axis(id*256.+384.).x+93,-384))
		elif land.kind(id-1)=="Grassland":
			pylon(Vector2(x+93,-128),Vector2(x+93,-128))
	else:
		var mid:Vector2=Vector2(id)*400.+Vector2(200,200)
		if not "props" in land:town(mid)
		if seed_id%6==0:Wildlife.flock(tile,at(mid)+Vector3.UP*88.)
		if seed_id%4==0 and mid.x<2520. and mid.y> -2200.:
			var burrow:=mid+Vector2(54,-48)
			if open(burrow) and open(burrow+Vector2(15,0)):Wildlife.new().spawn(land,tile,at(burrow),id)
		if posmod(id.y,5)==0 and absf(mid.x)<5500.:
			for offset in [-100.,100.]:
				var q:=mid+Vector2(offset,110.)
				pylon(q,q+Vector2(200,0))
		if homes.is_empty() and absf(mid.x)<2450 and mid.y> -1800 and mid.y<4900 and (seed_id%4==0 or id==Vector2i(-2,3)):
			for offset in [Vector2.ZERO,Vector2(-98,-95),Vector2(98,-90),Vector2(90,25)]:
				if farm(mid+offset,seed_id):break
	preload("res://night_windows.gd").build(tile,windows)
	if pieces.is_empty():return
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=BoxMesh.new()
	mesh.instance_count=pieces.size()
	for i in pieces.size():
		mesh.set_instance_transform(i,pieces[i])
		mesh.set_instance_color(i,shades[i])
	var node:=MultiMeshInstance3D.new()
	node.name="Countryside"
	node.multimesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.82
	node.material_override=mat
	node.visibility_range_end=920.
	tile.add_child(node)
