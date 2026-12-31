extends RefCounted

var sites := {}
var starts := []
var blocks := []
var boxes := {}
var roofs:Array[Transform3D]=[]
var lots := PackedVector4Array()
var land


const NAVY = Color("132835")
const WHITE = Color("eee9dd")
const RED = Color("db3e21")
const GOLD = Color("ffad24")
const CHARCOAL = Color("24282a")
const GLASS = Color("245262")
const LIT = Color("fff0ca")
const CONCRETE = Color("93948c")
var origin: Vector3
var frame: Basis
var dispenser := preload("res://fuel_dispenser.gd").new()


func install(world):
	land=world
	for entry in [["Westfield Fuel",Vector2(-2860,50),1],["Mesa Fuel",Vector2(3180,50),-1],["Frontier Fuel",Vector2(-5400,-1130),1],["Eastgate Fuel",Vector2(5400,-630),1]]:
		choose(entry[0],entry[1],entry[2])
	land.mat.set_shader_parameter("lots",lots)
	if "props" in land:
		var names := ["Cedar Fuel","Juniper Fuel","Amber Fuel"]
		for i in land.props.fuel_frames.size():
			var q: Vector2=land.props.fuel[i]
			origin=land.point(q)
			frame=land.props.fuel_frames[i]
			sites[names[i]]=q
			canopy(true)
			flush()
		for site in lots: land.props.fuel.append(Vector2(site.x,site.y))

func choose(title: String,target: Vector2,signum: int):
	var roads=land.roads
	var id: int=7 if absf(target.x)>4900. else roads.NAMES.find("Crossvale H4")
	var nearest := INF
	var index := 0
	var line: PackedVector2Array=roads.lines[id]
	for i in line.size():
		var dist := line[i].distance_squared_to(target)
		if dist<nearest:
			index=i
			nearest=dist
	for j in 120:
		var i := clampi(index+(1 if j%2==0 else -1)*ceili(j*.5),1,line.size()-2)
		var axis := (line[i+1]-line[i-1]).normalized()
		for side in [signum,-signum]:
			var front: Vector2=axis.orthogonal()*side
			var p := line[i]-front*30.
			if absf(p.y-land.channel(p.x))<150.: continue
			var ok := true
			for x in range(-30,31,5):
				for z in range(-22,17,5):
					var q := p+axis*x+front*z
					var c: Color=roads.at(q)
					if c.r>.01 or c.g>.32 or absf(land.ground(q)-land.ground(p))>.62 or land.fittings.contact(q)!=Vector2.ZERO:
						ok=false
						break
				if not ok: break
			if not ok: continue
			frame=Basis.looking_at(Vector3(-front.x,0,-front.y))
			origin=land.point(p)
			lots.append(Vector4(p.x,p.y,axis.x,axis.y))
			sites[title]=p+front.orthogonal()*4.
			var drive := p+front*16.+front.orthogonal()*20.
			starts.append([drive,(p-drive).normalized()])
			canopy(false)
			storefront()
			flush()
			return
	push_error("No flat lot for "+title)

func box(at: Vector3,size: Vector3,color: Color,basis:=Basis.IDENTITY):
	if not boxes.has(color): boxes[color]=[]
	boxes[color].append(Transform3D((frame*basis).scaled_local(size),origin+frame*at))

func label(at: Vector3,title: String,height: float,color:=WHITE,yaw:=0.):
	var node := Label3D.new()
	node.text=title
	node.font_size=72
	node.outline_size=0
	node.pixel_size=height/72.
	node.modulate=color
	node.transform=Transform3D(frame*Basis(Vector3.UP,yaw),origin+frame*at)
	node.visibility_range_end=280. if height>.35 else 62.
	land.add_child(node)

func flush(walkable:=false):
	for color in boxes:
		if color==GLASS and not walkable:
			preload("res://night_windows.gd").build(land,boxes[color])
			continue
		var mesh := BoxMesh.new()
		if color==LIT:
			var mat := StandardMaterial3D.new()
			mat.albedo_color=color
			mat.roughness=.45
			mat.emission_enabled=true
			mat.emission=LIT
			mat.emission_energy_multiplier=1.4
			mesh.material=mat
		land.batch(land,mesh,color,boxes[color],500.)
	boxes.clear()

func solid(x: float,z: float,w: float,d: float):
	var pos := origin+frame*Vector3(x,0,z)
	blocks.append([Vector2(pos.x,pos.z),Vector2(frame.x.x,frame.x.z),Vector2(w,d)*.5])

func contact(p: Vector2) -> Vector2:
	for item in blocks:
		var delta: Vector2=p-item[0]
		if delta.length_squared()>225.: continue
		var right: Vector2=item[1]
		var front := -right.orthogonal()
		var local := Vector2(delta.dot(right),delta.dot(front))
		var half: Vector2=item[2]
		var v := local-local.clamp(-half,half)
		if v.length_squared()<1.:
			if v.is_zero_approx(): return right*signf(local.x+.001)
			return (right*v.x+front*v.y).normalized()*(1.-v.length())
	return Vector2.ZERO

func canopy(compact: bool):
	roofs.append(Transform3D(frame,origin))
	var width := 17. if compact else 26.
	var depth := 9. if compact else 13.
	box(Vector3(0,5.76,0),Vector3(width,.96,depth),NAVY)
	box(Vector3(0,6.28,0),Vector3(width+.15,.16,depth+.15),RED)
	box(Vector3(0,6.4,0),Vector3(width+.2,.095,depth+.2),GOLD)
	box(Vector3(0,5.28,0),Vector3(width+.08,.09,depth+.08),WHITE)
	for side in [-1.,1.]:
		var yaw: float=0. if side>0 else PI
		label(Vector3(0,5.78,side*(depth*.5+.025)),"A P E X    /    F U E L",.66,WHITE,yaw)
		label(Vector3(side*(width*.5+.025),5.78,0),"A P E X",.59,GOLD,side*PI*.5)
		box(Vector3(0,5.19,side*depth*.34),Vector3(width-.65,.052,.13),LIT)
	var pumps := []
	var guards := []
	var bands := []
	var number := 0
	for slot in ([-5.,5.] if compact else [-8.,0.,8.]):
		number+=1
		var x: float=slot
		box(Vector3(x,.04,0),Vector3(1.92,.28,5.6),CONCRETE)
		box(Vector3(x,.155,0),Vector3(1.95,.078,5.63),GOLD)
		box(Vector3(x,.197,0),Vector3(1.78,.026,5.45),CONCRETE)
		box(Vector3(x,2.7,0),Vector3(.86,5.4,.75),WHITE)
		box(Vector3(x,3.75,0),Vector3(.91,.86,.82),RED)
		solid(x,0,1.7,5.4)
		for side in [-1.,1.]:
			var z: float=side*1.34
			pumps.append(Transform3D(frame*Basis(Vector3.UP,PI*.5),origin+frame*Vector3(x,0,z)))
			var yaw: float=0. if side>0 else PI
			label(Vector3(x,3.76,side*.431),"%02d"%number,.48,WHITE,yaw)
			for k in [-1.,1.]:
				var foot := origin+frame*Vector3(x+k*.77,.21,side*2.51)
				guards.append(Transform3D(frame.scaled_local(Vector3(.085,1.05,.085)),foot+Vector3.UP*.525))
				bands.append(Transform3D(frame.scaled_local(Vector3(.115,.065,.115)),foot+Vector3.UP*.032))
				for h in [.72,.91]:
					bands.append(Transform3D(frame.scaled_local(Vector3(.087,.083,.087)),foot+Vector3.UP*h))
			box(Vector3(x,5.17,z),Vector3(3.2,.063,.34),LIT)
			for k in [-1.,1.]: box(Vector3(x+k*1.35,.07,z),Vector3(.105,.035,3.1),WHITE)
	var post := CylinderMesh.new()
	post.height=1.
	post.top_radius=1.
	post.bottom_radius=1.
	post.radial_segments=12
	post.rings=0
	land.batch(land,post,GOLD,guards,210.)
	land.batch(land,post,NAVY,bands,75.)
	land.batch(land,dispenser.shell,WHITE,pumps,500.)
	land.batch(land,dispenser.trim,WHITE,pumps,65.)
	for x in [-4.,4.]:
		var light := SpotLight3D.new()
		light.transform=Transform3D(Basis(Vector3.RIGHT,-PI*.5),origin+frame*Vector3(x,5.,0))
		light.light_color=LIT
		light.spot_angle=58.
		light.spot_range=11.
		light.light_energy=3.
		light.distance_fade_enabled=true
		light.distance_fade_begin=48.
		light.distance_fade_length=34.
		land.add_child(light)
		light.add_to_group("night_lamps")

func storefront(walkable:=false):
	if not walkable:
		box(Vector3(0,2.,-15),Vector3(24,5.1,7.),Color("c2b8a5"))
	solid(0,-15,24.,7.)
	box(Vector3(0,4.34,-15),Vector3(24.5,1.1,7.8),NAVY)
	box(Vector3(0,4.92,-15),Vector3(24.65,.14,7.95),RED)
	label(Vector3(0,4.37,-11.055),"M A R K E T    +    C O F F E E",.56)
	for i in range(-5,6):
		if walkable and i==0:continue
		box(Vector3(i*2.,1.9,-11.45),Vector3(1.91,3.18,.15),GLASS)
		box(Vector3(i*2.,2.75,-11.35),Vector3(1.95,.075,.07),NAVY)
		box(Vector3(i*2.,3.65,-11.19),Vector3(1.77,.067,.15),LIT)
	box(Vector3(0,.12,-10.92),Vector3(24.3,.28,1.34),CONCRETE)
	for i in [-1.,1.]:
		box(Vector3(i*.96,1.8,-11.32),Vector3(.1,3.1,.14),WHITE)
		if not walkable:box(Vector3(i*.13,1.54,-11.21),Vector3(.055,.69,.08),WHITE)
		box(Vector3(i*6.,1.12,-11.34),Vector3(9.8,.15,.06),RED)
		box(Vector3(i*6.,1.26,-11.34),Vector3(9.8,.055,.06),GOLD)
		box(Vector3(i*11.55,1.9,-11.43),Vector3(.58,4.,.42),RED)
		for j in 4: box(Vector3(i*(14.+j*3.),.06,-13.),Vector3(.12,.05,6.),WHITE)
	var x := -20.
	var z := 12.
	solid(x,z,1.25,3.9)
	box(Vector3(x,4.7,z),Vector3(.64,10.4,3.7),NAVY)
	box(Vector3(x,10.,z),Vector3(.78,.23,3.97),GOLD)
	box(Vector3(x,8.86,z),Vector3(.7,2.,3.91),RED)
	for side in [-1.,1.]:
		var yaw: float=side*PI*.5
		label(Vector3(x+.38*side,8.92,z),"APEX",1.02,WHITE,yaw)
		label(Vector3(x+.38*side,7.02,z),"FUEL",.62,GOLD,yaw)
		label(Vector3(x+.38*side,5.14,z),"REG  1.89\nDSL  1.75",.63,WHITE,yaw)
		label(Vector3(x+.38*side,2.4,z),"24 H",.45,GOLD,yaw)

func reserved(p: Vector2) -> bool:
	for site in lots:
		var delta := p-Vector2(site.x,site.y)
		if delta.length_squared()>43.*43.: continue
		var axis := Vector2(site.z,site.w)
		if absf(delta.dot(axis))<29. and absf(delta.dot(axis.orthogonal()))<23.: return true
	return false


func draw_pin(canvas: CanvasItem,p: Vector2):
	canvas.draw_circle(p,11.,NAVY)
	canvas.draw_arc(p,10.,0.,TAU,32,GOLD,1.3,true)
	canvas.draw_rect(Rect2(p+Vector2(-5,-6),Vector2(8,12)),GOLD)
	canvas.draw_rect(Rect2(p+Vector2(-4,-5),Vector2(6,4)),NAVY)
	canvas.draw_polyline(PackedVector2Array([p+Vector2(2,0),p+Vector2(4,0),p+Vector2(4,4),p+Vector2(6,4),p+Vector2(6,-3),p+Vector2(4,-5)]),GOLD,1.5,true)
