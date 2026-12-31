extends RefCounted

# Reusable rounded unit block. Scale instances to fit station trim and signs.
static func bevel()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid:=[-.5,-.494,-.488,-.482,.482,.488,.494,.5]
	var n:=grid.size()
	var start:=0
	for face in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
		var u:=Vector3.RIGHT if face.x==0 else Vector3.UP
		var v:Vector3=u.cross(face)
		for y in n:
			for x in n:
				var p:Vector3=face*.5+u*grid[x]+v*grid[y]
				var inner:=p.clampf(-.482,.482)
				var normal:=(p-inner).normalized()
				st.set_normal(normal)
				st.add_vertex(inner+normal*.018)
				if x<n-1 and y<n-1:
					var a:=start+y*n+x
					for idx in [a,a+1,a+n,a+1,a+n+1,a+n]:st.add_index(idx)
		start+=n*n
	return st.commit()

static func rail_side(land,k:int)->int:
	if land.kind(k) in ["Bridge","Tunnel"]:return 0
	if land.kind(k)=="Ghat":return 1
	if land.kind(k)=="Hillside":return -1
	if posmod(k,8) in [1,2,3]:return 0
	if land.mission and k>=34:return 0
	match land.region(k*256.+128.):
		1:return -1
		3:return 0 if posmod(k,8)==2 else 1
	return 0

static func rail(land,tile,k:int,side:int):
	var steel:=StandardMaterial3D.new()
	steel.albedo_color=Color("aeb6b9")
	steel.metallic=.68
	steel.roughness=.39
	steel.cull_mode=BaseMaterial3D.CULL_DISABLED
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile:=[.04,.0,-.05,-.05,.025,.035,.025,-.05,-.05,.0,.04]
	var w:=profile.size()
	var posts:=[]
	for j in range(16,241):
		var mid:Vector2=land.axis(k*256.+j)
		var h:=.75*smoothstep(0.,5.,minf(j-16.,240.-j))
		var pos:=Vector3(mid.x+side*10.16,mid.y+h,-j)
		if j%4==0 and h>.1:
			posts.append(Transform3D(Basis.from_scale(Vector3(.13,1.31,.15)),pos+Vector3(side*.108,-.55,0)))
		for i in w:
			st.add_vertex(pos+Vector3(profile[i]*side,(i-5)*.034,0))
			if i<w-1 and j<240:
				var a:=(j-16)*w+i
				for idx in [a,a+w,a+1,a+1,a+w,a+w+1]:st.add_index(idx)
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=steel
	node.visibility_range_end=515.
	tile.add_child(node)
	land.batch(tile,land.box,Color("808689"),posts,515.)

static func signboard(land,tile,k:int,forward:bool):
	var j:=240 if forward else 16
	var mid:Vector2=land.axis(k*256.+j)
	var pos:=Vector3(mid.x+13.3,mid.y+2.65,-j)
	var legs:=[]
	for x in [-1.38,1.38]:
		legs.append(Transform3D(Basis.from_scale(Vector3(.095,4.6,.095)),pos+Vector3(x,-1.74,0)))
	land.batch(tile,land.box,Color("899195"),legs,360.)
	land.batch(tile,land.box,Color.WHITE,[Transform3D(Basis.from_scale(Vector3(4.24,1.52,.11)),pos)],360.)
	var face:=1 if forward else -1
	land.batch(tile,land.box,Color("154180"),[Transform3D(Basis.from_scale(Vector3(4.13,1.41,.11)),pos+Vector3.BACK*.025*face)],360.)
	var label:=Label3D.new()
	label.text="APEX    FUEL\n150 m   →" if forward else "APEX    FUEL\n←   150 m"
	label.pixel_size=.008
	label.font_size=50
	label.outline_size=0
	label.rotation.y=0. if forward else PI
	label.position=pos+Vector3.BACK*.10*face
	label.visibility_range_end=290.
	tile.add_child(label)
