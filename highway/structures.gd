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
	for dir in [-1,1]:
		var ahead:String=land.kind(k+dir)
		if ahead in ["Bridge","Tunnel","Ghat"] and ahead!=kind:
			warning(land,tile,k,dir,ahead)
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
		plane.subdivide_width=92
		plane.subdivide_depth=48
		var water:=ShaderMaterial.new()
		water.shader=preload("res://highway/river.gdshader")
		river.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plane.material=water
		river.mesh=plane
		river.position=at(land,k,128)-Vector3.UP*17.
		tile.add_child(river)
		for j in range(56,201,48):
			var pos:=at(land,k,j)
			part(concrete,pos-Vector3.UP*2.,Vector3(20.,1.6,3.4))
			for side in [-1.,1.]:
				part(concrete,pos+Vector3(side*6.,-17.,0),Vector3(2.6,32.,2.8))
				part(concrete,pos+Vector3(side*6.,-16.35,0),Vector3(4.8,1.55,5.2))
				beam(concrete,pos+Vector3(side*6.,-6.,0),pos+Vector3(side*9.5,-2.,0),1.1)
				part(steel,pos+Vector3(side*6.,-1.47,0),Vector3(3.4,.42,3.7))
		for side in [-1.,1.]:
			for j in range(32,224,4):
				var p:=at(land,k,j)+Vector3(side*10.31,0,0)
				var next:=at(land,k,j+4)+Vector3(side*10.31,0,0)
				beam(steel,p-Vector3.UP*1.44,next-Vector3.UP*1.44,.43)
				beam(steel,p-Vector3.UP*.89,next-Vector3.UP*.89,.19)
				if j%16==0:part(amber,p+Vector3.UP*1.39,Vector3(.22,.16,.28))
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
		for side in [-1.,1.]:
			for h in [1.26,1.56,4.77]:
				sweep(land,tile,k,[Vector2(side*10.42,h),Vector2(side*10.42,h+.12)],Color("d8a74e") if h<2. else Color("34393f"))
			for j in range(48,223,48):
				var q:=at(land,k,j)+Vector3(side*10.36,1.86,0)
				part(steel,q,Vector3(.32,1.17,1.03))
				part(lamps,q+Vector3(-side*.18,.31,0),Vector3(.045,.15,.43))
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
		var center:=p+Vector3(side*11.6,2.+side*11.6*land.crossfall(k*256.+j),0)
		land.obstacles[k].append(Vector3(center.x,center.z,.12))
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

static func warning(land,tile,k:int,dir:int,hazard:String):
	var j:=168 if dir>0 else 88
	var s:=k*256.+j
	if dir>0 and absf(s-land.station_s(s))<134.:return
	var x:=13.*dir
	var mid:Vector2=land.axis(s)
	var y:float=land.height_at(x,s,mid,land.terrain(s))
	var pos:=Vector3(mid.x+x,y+2.45,-j)
	land.obstacles[k].append(Vector3(pos.x,pos.z,.14))
	var leg:=[]
	var board:=[]
	part(leg,pos-Vector3.UP*1.43,Vector3(.18,3.1,.18))
	part(board,pos,Vector3(3.7,1.52,.12))
	land.batch(tile,land.box,Color("818991"),leg,240.)
	land.batch(tile,land.box,Color("ffbf39"),board,280.)
	var label:=Label3D.new()
	label.text={"Bridge":"BRIDGE","Tunnel":"TUNNEL","Ghat":"BENDS"}[hazard]
	label.font_size=64
	label.pixel_size=.009
	label.rotation.y=0. if dir>0 else PI
	label.modulate=Color("15191c")
	label.outline_size=0
	label.position=pos+Vector3.BACK*dir*.08
	label.visibility_range_end=245.
	tile.add_child(label)
