extends RefCounted
# Combine the fixed panels of each moving assembly into one mesh.
var surfaces := {}
var paints := {}
var geometry := {}
func material(key:String, color:String, rough:=.45, metal:=.0, light:=0.) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=rough
	m.metallic=metal
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if light>0.:
		m.emission_enabled=true
		m.emission=Color(color)
		m.emission_energy_multiplier=light
	paints[key]=m
	return m

func surface(key:String) -> SurfaceTool:
	if not surfaces.has(key):
		var t:=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		t.set_material(paints[key])
		surfaces[key]=t
	return surfaces[key]

func finish(parent:Node3D) -> MeshInstance3D:
	var mesh:=ArrayMesh.new()
	for t in surfaces.values():
		t.index()
		t.commit(mesh)
	surfaces.clear()
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	parent.add_child(node)
	return node

func quad(k:String,a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3):
	var t:=surface(k)
	t.set_normal(normal.normalized())
	var pts:=[a,b,c,a,c,d] if (b-a).cross(c-a).dot(normal)<0 else [a,d,c,a,c,b]
	for p in pts: t.add_vertex(p)

# Smooth longitudinal strips with normals shared between adjacent sections.
func strip(k:String,rows:Array,outward:Vector3,blend_edges:=false):
	var t:=surface(k)
	for i in rows.size()-1:
		var a:Vector3=rows[i][0]
		var b:Vector3=rows[i][1]
		var c:Vector3=rows[i+1][1]
		var n:Vector3=(b-a).cross(c-a)
		var order:=[0,1,3,0,3,2] if n.dot(outward)<0. else [0,2,3,0,3,1]
		for j in order:
			var r:int=i+(j>>1)
			var col:int=j%2
			var along:Vector3=rows[mini(r+1,rows.size()-1)][col]-rows[maxi(r-1,0)][col]
			var across:Vector3=rows[r][1]-rows[r][0]
			if blend_edges:
				# Average adjoining tangents before computing the clearcoat normal.
				var neighbor:Vector3=rows[r][3]-rows[r][1] if col==1 else rows[r][0]-rows[r][2]
				across=across.normalized()+neighbor.normalized()
			var norm:Vector3=across.cross(along).normalized()
			if rows[r].size()==6 and rows[r][4+col]!=Vector3.ZERO:
				norm=rows[r][4+col]
			t.set_normal(norm if norm.dot(outward)>0. else -norm)
			t.add_vertex(rows[r][col])

func box(k:String,p:Vector3,size:Vector3,r:=.0,rot:=Basis.IDENTITY):
	var id:=[size,r]
	if not geometry.has(id):
		var mesh:=BoxMesh.new()
		mesh.size=size
		if r>0.:
			mesh.subdivide_width=2
			mesh.subdivide_height=2
			mesh.subdivide_depth=2
		var data:=mesh.get_mesh_arrays()
		if r>0.:
			var inner:=size*.5-Vector3.ONE*r
			var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var ns:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			for i in v.size():
				var d:=v[i]/size
				for j in 3:
					if absf(d[j])<.4: v[i][j]=signf(d[j])*inner[j]
				var q:=v[i].clamp(-inner,inner)
				ns[i]=(v[i]-q).normalized()
				v[i]=q+ns[i]*r
			data[Mesh.ARRAY_VERTEX]=v
			data[Mesh.ARRAY_NORMAL]=ns
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		geometry[id]=m
	append(k,geometry[id],Transform3D(rot,p))

func append(k:String,m:Mesh,pose:Transform3D):
	var t:=surface(k)
	var arr:=m.surface_get_arrays(0)
	var ns:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
	var vs:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	for i in arr[Mesh.ARRAY_INDEX]:
		t.set_normal(pose.basis*ns[i])
		t.add_vertex(pose*vs[i])

func rod(k:String,a:Vector3,b:Vector3,r:float,segments:=12):
	var id:=[r,a.distance_to(b),segments]
	if not geometry.has(id):
		var m:=CylinderMesh.new()
		m.top_radius=r
		m.bottom_radius=r
		m.height=id[1]
		m.radial_segments=segments
		m.rings=0
		geometry[id]=m
	append(k,geometry[id],Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5))

func text(k:String,title:String,p:Vector3,height:float,rot:=Basis.IDENTITY):
	var font:=TextMesh.new()
	font.font=ThemeDB.fallback_font
	font.text=title
	font.depth=.001
	font.font_size=64
	font.pixel_size=height/64.
	append(k,font,Transform3D(rot,p))
