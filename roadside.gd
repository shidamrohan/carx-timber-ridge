extends RefCounted

const STEEL = Color("59616a")
const BASE = Color("343b41")
const CONCRETE = Color("aaa99e")
const AMBER = Color("ffb128")
const LED = Color("fff0c6")
const HUB = Vector2(-350,50)
var groups := {}
var heads := PackedVector3Array()
var pool := []
var dividers := 0
var poles := PackedVector2Array()
var walls := []

func part(kind: String,color: Color,at: Vector3,frame: Basis,size: Vector3):
	var key := Vector2i((Vector2(at.x,at.z)/400.).floor())
	var group := str(key)+kind+str(color)
	if not groups.has(group): groups[group]=[kind,color,[]]
	groups[group][2].append(Transform3D(frame.scaled_local(size),at))

func lamp(land,p: Vector2,inward: Vector2,tall: bool):
	for other in poles:
		if other.distance_squared_to(p)<24.*24.: return
	if not clear_site(land,p): return
	var base: Vector3=land.point(p)
	var height := 9.6 if tall else 7.4
	var reach := 3.6 if tall else 2.8
	var arm := Vector3(inward.x,0,inward.y)
	var frame := Basis.looking_at(arm)
	var top := base+Vector3.UP*height
	var tip := top+arm*reach+Vector3.UP*.74
	part("box",CONCRETE,base+Vector3.UP*.13,frame,Vector3(.62,.52,.62))
	part("post",STEEL,base+Vector3.UP*(height*.5),frame,Vector3(.24,height,.24))
	part("box",BASE,base+Vector3.UP*.67,frame,Vector3(.3,.91,.3))
	part("box",AMBER,base+Vector3.UP*1.03,frame,Vector3(.31,.12,.31))
	part("box",STEEL,(top+tip)*.5,Basis.looking_at(tip-top),Vector3(.113,.135,tip.distance_to(top)+.13))
	part("box",BASE,tip,frame,Vector3(.62,.19,1.5))
	part("box",LED,tip-Vector3.UP*.107,frame,Vector3(.52,.048,1.26))
	heads.append(tip-Vector3.UP*.22)
	poles.append(p)
	register(land,p-inward*.11,p+inward*.11)

func register(land,a: Vector2,b: Vector2):
	var cell := Vector2i(((a+b)/32.).floor())
	if not land.fittings.rails.has(cell): land.fittings.rails[cell]=[]
	land.fittings.rails[cell].append([a,b])

func clear_site(land,p: Vector2) -> bool:
	var c: Color=land.roads.at(p)
	if c.r>.045 or c.g>.335 or land.wet(p): return false
	if land.crossings.contact(p)!=Vector2.ZERO or land.fittings.contact(p)!=Vector2.ZERO: return false
	if "props" in land and land.props.contact(p)!=Vector2.ZERO: return false
	return true

func barrier(land,a: Vector2,b: Vector2,index: int,last: int):
	var start: Vector3=land.point(a)
	var end: Vector3=land.point(b)
	var mid := (start+end)*.5
	var frame := Basis.looking_at(end-start)
	var length := start.distance_to(end)
	part("box",CONCRETE,mid+Vector3.UP*.135,frame,Vector3(.78,.44,length-.014))
	part("box",CONCRETE,mid+Vector3.UP*.52,frame,Vector3(.43,.67,length-.027))
	part("box",STEEL,mid+Vector3.UP*.86,frame,Vector3(.42,.046,length-.02))
	if index==0 or index==last:
		var pos := start if index==0 else end
		part("box",BASE,pos+Vector3.UP*.43,frame,Vector3(.55,.88,.23))
		for j in 3:
			part("box",AMBER,pos+Vector3.UP*(.17+j*.265),frame,Vector3(.56,.132,.25))
	if index%2==0:
		part("box",AMBER,mid+Vector3.UP*.91,frame,Vector3(.33,.09,.19))
	register(land,a,b)
	walls.append([a,b])
	dividers+=1

func shoulder(roads,id: int,m: float,side: float,offset: float) -> Vector2:
	var length: float=roads.lengths[id][-1]
	var f: Vector2=roads.sample(id,(m+2.)/length)-roads.sample(id,(m-2.)/length)
	return roads.sample(id,m/length)+f.normalized().orthogonal()*side*(roads.WIDTHS[id]+offset)

func section(land,id: int,from: float,to: float,side: float):
	var roads=land.roads
	var run := PackedVector2Array()
	for m in range(int(from),int(to)+1,4):
		var q := shoulder(roads,id,m,side,2.)
		var data: Color=land.fittings.junctions.get_pixelv(Vector2i((q+roads.ORIGIN)*.25))
		var clear := data.r<.05 and clear_site(land,q)
		if clear and not run.is_empty():
			clear=clear_site(land,q.lerp(run[-1],.5))
		if clear: run.append(q)
		if not clear or m+4>to:
			if run.size()>=5:
				for i in range(1,run.size()):
					barrier(land,run[i-1],run[i],i-1,run.size()-2)
			run.clear()

func road_light(land,id: int,m: float,side: float):
	var roads=land.roads
	if m<4. or m>roads.lengths[id][-1]-4.: return
	var p := shoulder(roads,id,m,side,3.7)
	var center: Vector2=roads.sample(id,m/roads.lengths[id][-1])
	lamp(land,p,(center-p).normalized(),roads.tiers[id]==1)

func install(land):
	var roads=land.roads
	var h4: int=roads.NAMES.find("Crossvale H4")
	var hub_m: float=roads.lengths[h4][-1]*.5+HUB.x
	for signum in [-1.,1.]:
		for side in [-1.,1.]:
			for limits in [[196.,416.],[768.,904.]]:
				var a: float=hub_m+signum*limits[0]
				var b: float=hub_m+signum*limits[1]
				section(land,h4,minf(a,b),maxf(a,b),side)
		for j in 19:
			road_light(land,h4,hub_m+signum*(64.+j*48.),1. if j%2 else -1.)
	for span in land.crossings.spans:
		var id: int=span[0]
		if roads.tiers[id]!=2: continue
		for end in [false,true]:
			var signum := 1. if end else -1.
			var m: float=span[2] if end else span[1]
			for side in [-1.,1.]:
				if m>38. and m<roads.lengths[id][-1]-38.:
					section(land,id,m+(4. if end else -36.),m+(36. if end else -4.),side)
				road_light(land,id,m+signum*8.,side)
			road_light(land,id,m+signum*51.,signum)
	for id in roads.lines.size():
		var title: String=roads.NAMES[id]
		if title.ends_with(" loop") or title.ends_with(" slip"):
			var length: float=roads.lengths[id][-1]
			for i in range(1,6):
				var m := length*i/6.
				var a := shoulder(roads,id,m,1.,3.7)
				var b := shoulder(roads,id,m,-1.,3.7)
				road_light(land,id,m,1. if a.distance_to(HUB)>b.distance_to(HUB) else -1.)
		elif title.ends_with(" circle"):
			var center := Vector2(roads.LOOPS[id][0],roads.LOOPS[id][1])*100.
			for i in 4:
				var before := poles.size()
				for offset in [.68,.35,1.05,.06,1.38]:
					var v := Vector2.from_angle(i*PI*.5+offset)
					lamp(land,center+v*33.,-v,false)
					if poles.size()>before: break
	flush(land)
	for i in 4:
		var light := SpotLight3D.new()
		light.rotation_degrees.x=-90.
		light.spot_range=19.
		light.spot_angle=54.
		light.spot_attenuation=1.3
		light.light_color=LED
		light.visible=false
		land.add_child(light)
		pool.append(light)

func flush(land):
	for group in groups.values():
		var mesh: Mesh
		if group[0]=="post":
			var post := CylinderMesh.new()
			post.height=1.
			post.radial_segments=7
			post.top_radius=.27
			post.bottom_radius=.5
			mesh=post
		else:
			mesh=BoxMesh.new()
		if group[1]==LED:
			var mat := StandardMaterial3D.new()
			mat.emission_enabled=true
			mat.emission=LED
			mat.emission_energy_multiplier=1.45
			mesh.material=mat
		land.batch(land,mesh,group[1],group[2],520.)
	groups.clear()

func update(p: Vector2):
	var n := 0
	for pos in heads:
		var d := p.distance_squared_to(Vector2(pos.x,pos.z))
		if d>=48.*48.: continue
		pool[n].position=pos
		pool[n].light_energy=5.5*(1.-smoothstep(28.*28.,48.*48.,d))
		pool[n].visible=true
		n+=1
		if n==pool.size(): break
	for i in range(n,pool.size()): pool[i].visible=false
