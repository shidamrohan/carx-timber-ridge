extends Node3D
const Textures=preload("res://materials.gd")
const LENGTH=256
const INTERVAL=2048
const FIRST=640
const REGIONS=["Cedar Valley","Sunstone Canyon","Golden Prairie","North Pass"]
const SEASONS=["Spring","Summer","Autumn","Winter"]
const Works=preload("res://highway/structures.gd")
# Twenty 256 m sections per cycle. Keep the grassland runs contiguous
# across the cycle boundary. Bridges and tunnels belong to gentle bends.
const TYPES=["Grassland","Grassland","Grassland","Grassland","Grassland","Grassland","Grassland","Grassland",
	"Bridge","Hillside","Hillside","Hillside","Ghat","Ghat","Tunnel","Hillside",
	"Grassland","Grassland","Grassland","Grassland"]
const PERIOD=LENGTH*20

func openness(s:float)->float:
	var phase:=fposmod(s,PERIOD)
	return 1.-smoothstep(7.5*LENGTH,8.5*LENGTH,phase)*(1.-smoothstep(15.5*LENGTH,16.5*LENGTH,phase))

var mission:=false
var target:=9600.
var lengths:=PackedFloat32Array()

# Solve for a 10 km road including bends, elevation and the final pump approach.
func measure_route():
	for iteration in 4:
		lengths.clear()
		lengths.append(0.)
		var prev:=axis(0.)
		var total:=0.
		for i in range(1,10001):
			var center:=axis(i)
			total+=sqrt(1.+center.distance_squared_to(prev))
			lengths.append(total)
			prev=center
			if total>=9974.:break
		var end:=float(lengths.size()-1)
		if end==target:break
		target=end

func remaining(p:Vector2)->float:
	var s:=base-p.y
	var last:=lengths.size()-1
	var straight:=Vector2(target-s,axis(target).x+32.-p.x).length()
	var t:=clampf(s,0.,last)
	var i:=floori(t)
	var road_left:=10000.-lerpf(lengths[i],lengths[mini(i+1,last)],t-i)+maxf(0.,-s)
	return lerpf(road_left,straight,smoothstep(target-125.,target-42.,s))

func kind(k:int)->String:
	return TYPES[posmod(k,TYPES.size())]

func covered(s:float)->bool:
	return kind(floori(s/LENGTH))=="Tunnel" and absf(fposmod(s,256.)-128.)<96.

var base:=0
var chunks:={}
var stations:={}
var forest:=preload("res://rainforest.gd").new()
var road:=ShaderMaterial.new()
var trunk:=CylinderMesh.new()
var post:=CylinderMesh.new()
const Detail=preload("res://highway/detail.gd")
var box:=Detail.bevel()
var obstacles:={}
var worker:=Thread.new()
var pending:=0
var relief:=FastNoiseLite.new()
var seed_id:=0
var seasonal:=0.
var rain:=0.
var snow:=0.

func _ready():
	road.shader=preload("res://highway/road.gdshader")
	if mission:measure_route()
	road.set_shader_parameter("mission",mission)
	road.set_shader_parameter("asphalt",Textures.texture("asphalt_02_diff_1k.jpg"))
	road.set_shader_parameter("aggregate",Textures.texture("asphalt_02_nor_gl_1k.jpg"))
	road.set_shader_parameter("turf",Textures.texture("grass_path_2_diff_1k.jpg"))
	road.set_shader_parameter("gravel",Textures.texture("brown_mud_03_diff_1k.jpg"))
	forest.branches=forest.limbs(16)
	forest.stone=forest.outcrop(32)
	trunk.radial_segments=24
	trunk.top_radius=.09
	trunk.bottom_radius=.28
	trunk.height=8.
	trunk.material=forest.bark
	post.radial_segments=24
	post.top_radius=.058
	post.bottom_radius=.074
	post.height=1.15
	relief.seed=seed_id
	relief.frequency=.009
	relief.fractal_octaves=4

func station_s(s:float)->float:
	if mission:return target
	return FIRST+round((s-FIRST)/INTERVAL)*INTERVAL

func region(s:float)->int:
	return posmod(floori((s+384.)/3072.),4)

func climate(s:float)->int:
	return posmod(floori((s+300.)/2048.),4)

# Constant heading through the meadow. Ease both position and grade
# back to the straight before the cycle wraps, including in reverse.
func axis(s:float)->Vector2:
	var phase:=fposmod(s,PERIOD)
	if phase<8*LENGTH or phase>=16*LENGTH:return Vector2.ZERO
	var delta:=s-station_s(s)
	var t:=phase-delta*(1.-smoothstep(56.,196.,absf(delta)))
	var u:=t-8*LENGTH
	var cycle:=floori(s/PERIOD)
	var offset:=(hash(Vector2i(seed_id,cycle))%628)*.01
	var ease:=smoothstep(0.,236.,u)*(1.-smoothstep(1790.,2048.,u))
	var x:=ease*(32.*sin(u*.006+offset)+14.*sin(u*.009))
	var y:=ease*4.5*sin(u*.005+offset)
	var climb:=smoothstep(850.,1536.,u)*(1.-smoothstep(1536.,2048.,u))
	var bends:=smoothstep(1024.,1124.,u)*(1.-smoothstep(1436.,1536.,u))
	x+=bends*18.*sin((u-1024.)*.029+offset)
	return Vector2(x,y+climb*23.)

func service_edge(s:float)->float:
	return 10.+5.*(1.-smoothstep(56.,124.,absf(s-station_s(s))))

func terrain(s:float)->Vector3:
	var k:=floori(s/LENGTH)
	var j:=fposmod(s,256.)
	var amount:=smoothstep(0.,65.,minf(j,256.-j))
	var hill:=0.
	var span:=0.
	var tunnel:=0.
	match kind(k):
		"Ghat":hill=smoothstep(0.,85.,minf(fposmod(s,512.),512.-fposmod(s,512.)))
		"Hillside":hill=-amount
		"Bridge":span=smoothstep(32.,80.,minf(j,256.-j))
		"Tunnel":tunnel=smoothstep(2.,59.,minf(j,256.-j))
	return Vector3(hill,span,tunnel)

# Roll the road cross-section toward the inside of each ghat bend.
func crossfall(s:float)->float:
	var phase:=fposmod(s,PERIOD)
	var taper:=smoothstep(3072.,3152.,phase)*(1.-smoothstep(3504.,3584.,phase))
	if taper==0.:return 0.
	var bend:=axis(s+12.).x-2.*axis(s).x+axis(s-12.).x
	return -taper*clampf(bend*.064,-.14,.14)*smoothstep(65.,145.,absf(s-station_s(s)))

func height_at(x:float,s:float,center:Vector2,features:Vector3,roll:=INF)->float:
	var half_width:=absf(x)
	var flat:=1.-smoothstep(44.,62.,absf(s-station_s(s)))
	var off:=maxf(0.,half_width-(service_edge(s)+.5 if x>0 else 10.5))
	if roll==INF:roll=crossfall(s)
	var bed:=center.y+roll*x*(1.-smoothstep(10.,26.,half_width))
	if off==0.:return bed
	var hill:=relief.get_noise_2d(x+center.x,s)
	var ridge:=relief.get_noise_2d((x+center.x)*.35,s*.35) if off>75. else 0.
	var rise:=smoothstep(5.,95.,off)*(9.+hill*19.)+smoothstep(75.,460.,off)*(87.+ridge*105.+hill*22.)
	rise*=1.-.82*openness(s)
	if region(s)==1:
		var phase:=x*.058+sin(s*.038)+s*.016
		var edge:=absf(fposmod(s+384.,3072.)-1536.)
		rise+=smoothstep(15.,100.,off)*(1.-smoothstep(1300.,1536.,edge))*6.*sin(phase+.5*sin(phase))
	var ditch:=-.56*smoothstep(0.,4.,off)*(1.-smoothstep(4.,11.,off))
	var slope:=smoothstep(0.,43.,off)*(1.-smoothstep(90.,230.,off))
	var bank:=(37.+hill*23.)*slope
	rise+=bank*(-signf(x)*features.x+features.z)
	if half_width>=12.:rise-=features.y*29.*(1.-smoothstep(110.,260.,off))
	return bed+(rise+ditch)*(1.-flat*(1.-smoothstep(55.,78.,half_width)))

func ground(q:Vector2)->float:
	var s:=base-q.y
	var mid:=axis(s)
	return height_at(q.x-mid.x,s,mid,terrain(s))

func point(q:Vector2)->Vector3:
	return Vector3(q.x,ground(q),q.y)

func paved(q:Vector2)->bool:
	var s:=base-q.y
	var x:=q.x-axis(s).x
	return absf(x)<10. or (x>0 and (x<service_edge(s) or (x<54 and absf(s-station_s(s))<(46. if mission else 32.))))

func road_arrays(k:int)->Array:
	var verts:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var sides:=[0.,1.,2.,3.,4.,5.,5.25,6.,7.,8.,9.,10.,10.5,12.,14.,15.5,17.,21.,26.,32.,40.,48.,60.,78.,94.,110.,127.,145.,165.,186.,208.,231.,256.,283.,312.,343.,376.,411.,448.,487.,528.,571.,616.,663.,712.,763.,820.]
	var row:=sides.duplicate()
	for i in range(1,sides.size()):row.push_front(-sides[i])
	var w:=row.size()
	for j in LENGTH+1:
		var s:=float(k*LENGTH+j)
		var mid:=axis(s)
		var features:=terrain(s)
		var inside:=float(covered(s))
		var roll:=crossfall(s)
		var sand:=(1.-openness(s))*smoothstep(2688.,3000.,fposmod(s,12288.))*(1.-smoothstep(5450.,5760.,fposmod(s,12288.)))
		for i in w:
			var x:float=row[i]
			verts.append(Vector3(mid.x+x,height_at(x,s,mid,features,roll),-j))
			uv.append(Vector2(x,s-target+640. if mission else posmod(k,8)*LENGTH+j))
			colors.append(Color(sand,inside,features.y))
			if kind(k)=="Bridge" and j>=32 and j<224 and (x==-12. or x==10.5):continue
			if j<LENGTH and i<w-1:
				var a:=j*w+i
				indices.append_array([a,a+w,a+1,a+1,a+w,a+w+1])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var tool:=SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit_to_arrays()

func batch(tile:Node3D,mesh:Mesh,color:Color,items:Array,limit:float):
	if items.is_empty():return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=items.size()
	for i in items.size():mm.set_instance_transform(i,items[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.visibility_range_end=limit
	if mesh==forest.scrub or mesh==forest.meadow or limit==190.0 or mesh==forest.bush:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh==box or mesh==post:
		var material:=StandardMaterial3D.new()
		material.albedo_color=color
		node.material_override=material
	tile.add_child(node)

func populate(tile:Node3D,k:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i(k,seed_id))
	var zone:=region(k*LENGTH+128.)
	var solids:=PackedVector3Array()
	obstacles[k]=solids
	Works.build(self,tile,k,kind(k))
	solids=obstacles[k]
	var side_rail:=Detail.rail_side(self,k)
	if side_rail:Detail.rail(self,tile,k,side_rail)
	if not mission and posmod(k,8) in [1,3]:
		var forward:=posmod(k,8)==1
		Detail.signboard(self,tile,k,forward)
		var j:=240 if forward else 16
		for x in [11.92,14.68]:solids.append(Vector3(axis(k*LENGTH+j).x+x,-j,.09))
	obstacles[k]=solids
	var rural:=preload("res://countryside.gd").new()
	rural.build(self,tile,k)
	solids=obstacles[k]
	var trunks:=[]
	var crowns:=[]
	var rocks:=[]
	var grass:=[]
	var cliffs:=[]
	var studs:=[]
	for j in range(4,256,8):
		var s:=k*256.+j
		if mission and s>target-40:continue
		var mid:=axis(s)
		var roll:=crossfall(s)
		for x in [-.46,.46]:
			studs.append(Transform3D(Basis.from_scale(Vector3(.17,.044,.24)),Vector3(mid.x+x,mid.y+.024+x*roll,-j)))
		if absf(s-station_s(s))<120.:
			var edge:=service_edge(s)-.58
			studs.append(Transform3D(Basis.from_scale(Vector3(.15,.047,.19)),Vector3(mid.x+edge,mid.y+.023,-j)))
	var lens:=BoxMesh.new()
	var amber:=StandardMaterial3D.new()
	amber.albedo_color=Color("e8a441")
	amber.emission_enabled=true
	amber.emission=Color("ffac2a")
	amber.emission_energy_multiplier=.42
	lens.material=amber
	batch(tile,lens,Color.WHITE,studs,190.)
	var markers:=[]
	var reflectors:=[]
	var meadow:=kind(k)=="Grassland"
	var amount:int=12 if meadow else [225,26,45,153][zone]
	for i in amount+(670 if meadow else 395):
		var z:=rng.randf_range(0.,LENGTH)
		var s:=k*LENGTH+z
		var side:=1. if rng.randf()>.5 else -1.
		var x:=side*(rng.randf_range(55. if meadow else 17.,130.) if i<amount else rng.randf_range(10.9,31.))
		if x>0 and x<65. and absf(s-station_s(s))<55.:continue
		if x>0 and x<17. and absf(s-station_s(s))<130.:continue
		if kind(k) in ["Bridge","Tunnel"] and absf(z-128.)<108. and absf(x)<54.:continue
		var mid:=axis(s)
		var pos:=Vector3(mid.x+x,height_at(x,s,mid,terrain(s)),-z)
		if rural.plots.has_point(Vector2(pos.x,pos.z)):continue
		var size:=rng.randf_range(.67,1.48)
		var b:=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3.ONE*size)
		if i<amount:
			solids.append(Vector3(pos.x,-z,.27*size))
			trunks.append(Transform3D(b,pos+Vector3.UP*3.52*size))
			crowns.append(Transform3D(b,pos))
		elif i%(109 if meadow else 13)==0 and absf(x)>10:
			solids.append(Vector3(pos.x,-z,.83*size))
			rocks.append(Transform3D(b,pos-Vector3.UP*.34))
		else:grass.append(Transform3D(b,pos-Vector3.UP*.065))
	if kind(k) in ["Hillside","Ghat"]:
		for j in 23:
			var z:=rng.randf_range(0.,LENGTH)
			var s:=k*LENGTH+z
			var x:=rng.randf_range(20.,36.)*(1. if kind(k)=="Hillside" else -1.)
			if x>0 and absf(s-station_s(s))<55:continue
			var mid:=axis(s)
			var size:=Vector3(6,9,10)*rng.randf_range(.81,1.16)
			solids.append(Vector3(mid.x+x,-z,size.x))
			cliffs.append(Transform3D(Basis.from_scale(size),Vector3(mid.x+x,height_at(x,s,mid,terrain(s)),-z)))
		forest.cliff_mesh.place(self,tile,cliffs,Vector2i(k,0))
	for j in range(0,LENGTH,32):
		var s:=float(k*LENGTH+j)
		var mid:=axis(s)
		for x in [-10.36,10.36]:
			if kind(k) in ["Tunnel","Bridge"] or (x>0 and absf(s-station_s(s))<130):continue
			var pos:=Vector3(mid.x+x,mid.y+x*crossfall(s),-j)
			solids.append(Vector3(pos.x,pos.z,.074))
			markers.append(Transform3D(Basis.IDENTITY,pos+Vector3.UP*.48))
			reflectors.append(Transform3D(Basis.from_scale(Vector3(.138,.16,.138)),pos+Vector3.UP*.88))
	obstacles[k]=solids
	batch(tile,trunk,Color.WHITE,trunks,650.)
	var canopy:float=[185.,265.,365.,485.][preload("res://preferences.gd").values[0]]
	batch(tile,forest.pine if zone==3 else forest.tree,Color.WHITE,crowns,canopy)
	if not crowns.is_empty():
		var far:=[]
		for t in crowns:
			far.append(Transform3D(t.basis.scaled_local(Vector3(2.5,2.8,2.5)),t.origin+t.basis.y*6.))
		batch(tile,forest.bush,Color.WHITE,far,660.)
		tile.get_child(-1).visibility_range_begin=canopy
	batch(tile,forest.branches,Color.WHITE,crowns,170.)
	batch(tile,forest.stone,Color.WHITE,rocks,290.)
	batch(tile,forest.scrub if zone==1 and not meadow else forest.meadow,Color.WHITE,grass,105.)
	batch(tile,post,Color.WHITE,markers,430.)
	batch(tile,box,Color("ffac30"),reflectors,310.)
	if (k==floori(target/LENGTH) if mission else posmod(k,8)==2):
		var stop:=preload("res://highway/station.gd").new()
		tile.add_child(stop)
		var center:=target if mission else k*LENGTH+128.
		var mid:=axis(center)
		stop.position=Vector3(mid.x+32.,mid.y,k*LENGTH-center)
		stop.rotation.y=-PI/2
		stop.build()
		if mission:stop.terminus()
		stations[k]=stop

func contact(p:Vector2)->Vector2:
	var s:=base-p.y
	var k:=floori(s/LENGTH)
	var j:=s-k*LENGTH
	var x:=p.x-axis(s).x
	var side:=Detail.rail_side(self,k)
	if kind(k) in ["Bridge","Tunnel"] and j>=32 and j<=224 and absf(x)>9.15:
		return Vector2(signf(x)*9.15-x,0)
	if side and j>16 and j<240 and absf(x-side*10.16)<.97:
		return Vector2(side*(9.19 if side*x<10.16 else 11.13)-x,0)
	if absf(x)<9.:return Vector2.ZERO
	for section in range(floori((s-9.)/LENGTH),floori((s+9.)/LENGTH)+1):
		if not obstacles.has(section):continue
		var local:=Vector2(p.x,section*LENGTH-s)
		for obj in obstacles[section]:
			var d:=local-Vector2(obj.x,obj.y)
			if d.length_squared()<.000001:return Vector2.RIGHT*(obj.z+.88)
			if d.length_squared()<pow(obj.z+.88,2):
				return d.normalized()*(obj.z+.88-d.length())
	return Vector2.ZERO

func attach_tile(k:int,arrays:Array):
	var tile:=MeshInstance3D.new()
	tile.name="Section_%d"%k
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	tile.mesh=mesh
	tile.material_override=road
	tile.position.z=base-k*LENGTH
	add_child(tile)
	chunks[k]=tile
	populate(tile,k)

func _exit_tree():
	if worker.is_started():worker.wait_to_finish()

func stream(s:float,instant:=false,startup:=false,speed:=0.):
	# Bias the nine-section window up to 180 m into the direction of travel.
	var lead:=0. if instant else clampf(speed*2.,-180.,180.)
	var center:=floori((s+lead)/LENGTH)
	for k in chunks.keys():
		if absi(k-center)>4:
			chunks[k].queue_free()
			chunks.erase(k)
			stations.erase(k)
			obstacles.erase(k)
	if worker.is_started():
		if not instant and worker.is_alive():return
		var result:Array=worker.wait_to_finish()
		if absi(pending-center)<=4:attach_tile(pending,result)
	# Initialize the immediate road and first stop. Stream the horizon afterwards.
	var order:=[0,1,-1,2] if startup else [0,1,-1,2,-2,3,-3,4,-4]
	if not instant and absf(speed)>32.:
		order=[0,1,-1,2,3,-2,4,-3,-4]
	for offset in order:
		if not instant and speed< -32.:offset=-offset
		var k:int=center+offset
		if chunks.has(k):continue
		if not instant:
			pending=k
			if worker.start(road_arrays.bind(k))==OK:return
		attach_tile(k,road_arrays(k))

func shift(delta:int):
	base+=delta
	for k in chunks:chunks[k].position.z=base-k*LENGTH
