extends RefCounted

# Extrude a transverse section along the same centreline as the driving surface.
static func sweep(land,tile,k:int,profile:Array,color:Color,start:=32,end:=224,rock:=false,lining:=false):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w:=profile.size()
	for j in range(start,end+1):
		var s:=k*256.+j
		var mid:Vector2=land.axis(s)
		for i in w:
			var q:Vector2=profile[i]
			var y:=q.y
			if rock:
				var edge:=smoothstep(0.,1.,minf(j-start,end-j))
				var crown:=smoothstep(0.,48.,minf(j-start,end-j))
				y+=edge*(crown*(25.+land.relief.get_noise_2d(q.x*4.,s*2.)*13.)+minf(absf(q.x),22.)*.44)
			st.set_uv(Vector2(q.y,j) if lining else Vector2(q.x*.22,j*.22))
			st.add_vertex(Vector3(mid.x+q.x,mid.y+y,-j))
			if i<w-1 and j<end:
				var a:=(j-start)*w+i
				for index in [a,a+w,a+1,a+1,a+w,a+w+1]:st.add_index(index)
	st.generate_normals()
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=color
	mat.roughness=.8
	if rock:
		mat.albedo_texture=land.road.get_shader_parameter("gravel")
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*.14
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=mat
	if lining:
		var lining_mat:=ShaderMaterial.new()
		lining_mat.shader=preload("res://highway/lining.gdshader")
		lining_mat.set_shader_parameter("grain",land.road.get_shader_parameter("asphalt"))
		lining_mat.set_shader_parameter("bump",land.road.get_shader_parameter("aggregate"))
		node.material_override=lining_mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	tile.add_child(node)

static func part(items:Array,p:Vector3,size:Vector3):
	items.append(Transform3D(Basis.from_scale(size),p))

static func beam(items:Array,a:Vector3,b:Vector3,width:float):
	var frame:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	items.append(Transform3D(frame.scaled_local(Vector3(width,a.distance_to(b)+.04,width)),(a+b)*.5))

static func at(land,k:int,j:int)->Vector3:
	var mid:Vector2=land.axis(k*256.+j)
	return Vector3(mid.x,mid.y,-j)

static func build(land,tile,k:int,kind:String):
	if kind=="Ghat":chevrons(land,tile,k)
	if kind not in ["Bridge","Tunnel"]:return
	var concrete:=[]
	var steel:=[]
	var amber:=[]
	var lamps:=[]
	for side in [-1.,1.]:
		sweep(land,tile,k,[Vector2(side*9.98,0),Vector2(side*10.16,.38),Vector2(side*10.2,.77),Vector2(side*10.5,.77),Vector2(side*10.5,-.1)],Color("999994"))
		for j in range(32,225,8):
			part(amber,at(land,k,j)+Vector3(side*10.11,.63,0),Vector3(.12,.12,.18))
	if kind=="Bridge":
		sweep(land,tile,k,[Vector2(-10.5,0),Vector2(-10.5,-1.45),Vector2(10.5,-1.45),Vector2(10.5,0)],Color("777978"))
		var river:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2(370,192)
		var water:=StandardMaterial3D.new()
		water.albedo_color=Color("276070")
		water.roughness=.23
		water.normal_enabled=true
		water.normal_texture=land.road.get_shader_parameter("aggregate")
		water.uv1_scale=Vector3(23,12,1)
		water.normal_scale=.18
		plane.material=water
		river.mesh=plane
		river.position=at(land,k,128)-Vector3.UP*17.
		tile.add_child(river)
		for j in range(56,201,48):
			var pos:=at(land,k,j)
			part(concrete,pos-Vector3.UP*2.,Vector3(20.,1.6,3.4))
			for side in [-1.,1.]:
				part(concrete,pos+Vector3(side*6.,-17.,0),Vector3(2.6,32.,2.8))
		for side in [-1.,1.]:
			for j in range(32,224,4):
				var p:=at(land,k,j)+Vector3(side*10.31,0,0)
				var next:=at(land,k,j+4)+Vector3(side*10.31,0,0)
				part(steel,p+Vector3.UP,Vector3(.12,.62,.12))
				beam(steel,p+Vector3.UP*1.31,next+Vector3.UP*1.31,.14)
				var y:=15.*sin(PI*(j-32.)/192.)
				var y2:=15.*sin(PI*(j-28.)/192.)
				beam(steel,p+Vector3.UP*y,next+Vector3.UP*y2,.52)
				if y>1.4:beam(steel,p+Vector3.UP*.74,p+Vector3.UP*y,.09)
	else:
		var arch:=[Vector2(-10.6,-.1)]
		var cap:=[]
		for i in 41:
			var a:=PI*i/40.
			arch.append(Vector2(-10.6*cos(a),5.8+4.4*sin(a)))
			cap.append(Vector2(-10.6*cos(a),6.64+4.4*sin(a)))
		arch.append(Vector2(10.6,-.1))
		sweep(land,tile,k,arch,Color("7e8285"),32,224,false,true)
		var hill:=[]
		for i in range(-50,51):
			var rim:=6.64+4.4*sqrt(maxf(0.,1.-i*i/112.36))
			hill.append(Vector2(i,rim-6.9*smoothstep(11.,14.,absf(i))-38.*smoothstep(28.,50.,absf(i))))
		sweep(land,tile,k,hill,Color("b8ac95"),32,224,true)
		for j in range(32,225,16):
			var pos:=at(land,k,j)
			for side in [-1.,1.]:
				part(concrete,pos+Vector3(side*10.51,2.9,0),Vector3(.58,5.95,.48))
				part(lamps,pos+Vector3(side*5.,9.37,0),Vector3(.42,.16,3.6))
			for i in range(1,41):
				beam(concrete,pos+Vector3(arch[i].x,arch[i].y,0),pos+Vector3(arch[i+1].x,arch[i+1].y,0),.46 if j in [32,224] else .2)
			var light:=OmniLight3D.new()
			light.position=pos+Vector3.UP*7.
			light.light_color=Color("ffe1b2")
			light.light_energy=3.8
			light.omni_range=15.
			light.distance_fade_enabled=true
			light.distance_fade_begin=55.
			tile.add_child(light)
		for j in [32,224]:
			for i in 40:
				beam(concrete,at(land,k,j)+Vector3(cap[i].x,cap[i].y,0),at(land,k,j)+Vector3(cap[i+1].x,cap[i+1].y,0),1.4)
			for side in [-1.,1.]:
				part(concrete,at(land,k,j)+Vector3(side*12.,3.35,0),Vector3(3.,7.,2.))
				for h in [1.,2.,3.,4.,5.]:
					part(amber,at(land,k,j)+Vector3(side*10.83,h,0),Vector3(.6,.32,2.1))
		var bright:=StandardMaterial3D.new()
		bright.emission_enabled=true
		bright.emission=Color("fff4da")
		bright.emission_energy_multiplier=3.
		var fixture:=BoxMesh.new()
		fixture.material=bright
		land.batch(tile,fixture,Color.WHITE,lamps,450.)
	land.batch(tile,land.box,Color("b1b1a9"),concrete,620.)
	land.batch(tile,land.box,Color("993e25"),steel,600.)
	land.batch(tile,land.box,Color("ffb12f"),amber,320.)

static func chevrons(land,tile,k:int):
	var yellow:=[]
	var black:=[]
	var supports:=[]
	for j in range(20,238,17):
		var p:=at(land,k,j)
		var left:=at(land,k,j-10)
		var right:=at(land,k,j+10)
		var bend:=right.x+left.x-2.*p.x
		if absf(bend)<1.15:continue
		var side:=-signf(bend)
		var forward:=(right-left).normalized()
		var frame:=Basis.looking_at(Vector3(forward.x,0,forward.z),Vector3.UP)
		var center:=p+Vector3(side*11.6,2.,0)
		part(supports,center-Vector3.UP*1.3,Vector3(.095,2.85,.095))
		yellow.append(Transform3D(frame.scaled_local(Vector3(1.1,1.22,.07)),center))
		for face in [-1.,1.]:
			for h in [-1.,1.]:
				var a:=center+frame*Vector3(side*.23,h*.44,face*.07)
				var b:=center+frame*Vector3(-side*.17,0,face*.07)
				beam(black,a,b,.17)
	land.batch(tile,land.box,Color("ffbc15"),yellow,260.)
	land.batch(tile,land.box,Color("181a1e"),black,260.)
	land.batch(tile,land.box,Color("909597"),supports,260.)
