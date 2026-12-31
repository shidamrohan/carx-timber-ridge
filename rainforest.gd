extends RefCounted

const Materials = preload("res://materials.gd")
var cereal: Mesh
var meadow: Mesh
var scrub: Mesh
var branches: Mesh
var stone: Mesh
var cliff_mesh := preload("res://cliff_mesh.gd").new()
var pine: Mesh
var flowers: Mesh
var reeds: Mesh
var tree: Mesh
var palm: Mesh
var fern: Mesh
var grass: Mesh
var bush: Mesh
var leaves := ShaderMaterial.new()
var bark := StandardMaterial3D.new()
var st := SurfaceTool.new()

func _init():
	leaves.shader=preload("res://leaves.gdshader")
	leaves.set_shader_parameter("foliage",Materials.texture("foliage.png"))
	bark.albedo_texture=Materials.texture("bark_brown_02_diff_1k.jpg")
	bark.normal_enabled=true
	bark.normal_texture=Materials.texture("bark_brown_02_nor_gl_1k.jpg")
	bark.roughness_texture=Materials.texture("bark_brown_02_rough_1k.jpg")
	bark.uv1_scale=Vector3(1,5,1)
	bark.albedo_color=Color("b1a58e")
	meadow=tuft(18,.57,.61)
	cereal=tuft(13,.49,.78,true)
	scrub=tuft(42,.72,.36)
	stone=outcrop()
	branches=limbs()
	pine=evergreen()
	flowers=flower_patch()
	reeds=tuft(23,.48,1.38)
	tree=canopy()
	palm=fronds()
	fern=cluster(3,2.8,1.75,3)
	grass=cluster(2,1.26,.67,2)
	bush=cluster(0,4.5,3.4,3)

func begin():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(leaves)

func strip(id: int,a: Vector3,b: Vector3,half: Vector3,v0:=1.,v1:=0.):
	var uv := Vector2(id%2,id/2)*.5+Vector2.ONE*.006
	var points := [a-half,a+half,b+half,b-half]
	var coords := [Vector2(0,v0),Vector2(1,v0),Vector2(1,v1),Vector2(0,v1)]
	for i in [0,1,2,0,2,3]:
		st.set_uv(uv+coords[i]*.488)
		st.set_normal(Vector3.UP)
		st.add_vertex(points[i])

func cluster(id: int,width: float,height: float,n: int) -> Mesh:
	begin()
	for i in n:
		var angle := PI*i/n
		strip(id,Vector3.DOWN*.085,Vector3.UP*height,Vector3(cos(angle),0,sin(angle))*width*.5)
	return st.commit()

func canopy() -> Mesh:
	begin()
	for i in 13:
		var angle := i*2.4
		var dir := Vector3(cos(angle),0,sin(angle))
		var offset := dir*(2.32+.78*sin(i*4.3) if i<7 else 1.4+.64*cos(i*3.))
		var base := offset+Vector3.UP*(5.9+i*.47+.82*cos(i*7.))
		var top := base+Vector3.UP*(5.6+1.12*sin(i*2.8))+dir*1.1
		strip(0,base,top,dir.cross(Vector3.UP)*(3.25+.62*cos(i*2.)))
		strip(0,base,top,dir*(3.+.64*sin(i*1.4)))
	return st.commit()

func fronds() -> Mesh:
	begin()
	for i in 15:
		var a := i*2.4
		var dir := Vector3(cos(a),0,sin(a))
		var base := Vector3.UP*8.8
		for j in 4:
			var t := (j+1)*.25
			var tip := Vector3.UP*(8.8+sin(PI*t)*1.4+t*(i*.32-2.2))+dir*t*(5.6-.14*i)
			strip(1,base,tip,dir.cross(Vector3.UP)*1.13,1.-j*.25,1.-t)
			base=tip
	return st.commit()



func tuft(count: int,radius: float,height: float,crop:=false) -> Mesh:
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://meadow.gdshader")
	mat.set_shader_parameter("cereal",crop)
	var rng := RandomNumberGenerator.new()
	rng.seed=count*300
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for i in count:
		var theta := i*2.39996
		var dir := Vector3(cos(theta),0,sin(theta))
		var r := sqrt(rng.randf())
		var root := dir*r*radius-Vector3.UP*.068
		var width := dir.cross(Vector3.UP)*rng.randf_range(.009,.023)*(2.4 if crop else 1.)
		var h := height*rng.randf_range(.55,1.35)*(1.-.39*r)
		var tip := root+Vector3.UP*h+dir*r*h*.84
		var value := rng.randf()
		var mid := root.lerp(tip,.52)-dir*r*h*.19
		var points := [root-width,root+width,mid+width*.69,mid-width*.69,tip]
		for j in [0,1,2,0,2,3,3,2,4]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(value,1. if j==4 else (.52 if j>=2 else 0.)))
			st.add_vertex(points[j])
	return st.commit()

func outcrop(sides:=10) -> Mesh:
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://outcrop.gdshader")
	mat.set_shader_parameter("rock_tex",Materials.texture("brown_mud_03_diff_1k.jpg"))
	var sphere := SphereMesh.new()
	sphere.radial_segments=sides
	sphere.rings=sides>>1
	sphere.radius=1.
	sphere.height=2.
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		var shape := .91+.18*sin(v.x*4.+v.y*3.)*cos(v.z*6.-v.x)
		v*=shape
		v.y=minf(v.y,.68+.27*v.x+.14*v.z)
		v.x+=v.y*.27
		verts[i]=v
	arrays[Mesh.ARRAY_VERTEX]=verts
	var normals:=PackedVector3Array()
	normals.resize(verts.size())
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for j in range(0,ids.size(),3):
		var a:=ids[j]
		var b:=ids[j+1]
		var c:=ids[j+2]
		var n:=(verts[c]-verts[a]).cross(verts[b]-verts[a])
		for index in [a,b,c]:normals[index]+=n
	for j in normals.size():
		normals[j]=normals[j].normalized() if normals[j].length_squared()>.000001 else verts[j].normalized()
	arrays[Mesh.ARRAY_NORMAL]=normals
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,mat)
	return result

func limbs(sides:=5) -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.radial_segments=sides
	mesh.top_radius=.048
	mesh.bottom_radius=.215
	mesh.height=1.
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var d := Vector3(cos(i*2.4),0,sin(i*2.4))
		var a := Vector3.UP*(3.7+i*.67)
		var b := a+d*(2.6+.58*cos(i*2.3))+Vector3.UP*(3.9+sin(i))
		var frame := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
		st.append_from(mesh,0,Transform3D(frame.scaled_local(Vector3(1.,a.distance_to(b),1.)),(a+b)*.5))
	st.set_material(bark)
	return st.commit()



func evergreen() -> Mesh:
	begin()
	for j in 7:
		var width := 3.38-.429*j
		for i in 4:
			var a := i*TAU/4.+j*2.4
			var dir := Vector3(cos(a),0,sin(a))
			var base := Vector3.UP*(3.1+j*1.61+.42*sin(a*3.))+dir*width*.82
			var top := Vector3.UP*(6.6+j*1.55)+dir*width*.09
			strip(0,base,top,dir.cross(Vector3.UP)*width*.72)
	return st.commit()

func flower_patch() -> Mesh:
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://wildflowers.gdshader")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for i in 7:
		var theta := i*2.4
		var axis := Vector3(cos(theta),0,sin(theta))
		var root := axis*(.14+.09*i)
		var tip := root+axis*.17+Vector3.UP*(.49+.12*sin(i*4.))
		var side := axis.cross(Vector3.UP)
		for v in [root+side*.009,root-side*.009,tip]:
			st.set_normal(Vector3.UP)
			st.set_color(Color("68763a"))
			st.add_vertex(v)
		for j in 5:
			var a := j*TAU/5.
			var petal := Vector3(cos(a),.41,sin(a))
			var edge := petal.cross(Vector3.UP)*.019
			for v in [tip,tip+petal*.052+edge,tip+petal*.052-edge]:
				st.set_normal(Vector3.UP)
				st.set_color(Color("ffe2a2") if i%3 else Color("edb43b"))
				st.add_vertex(v)
	return st.commit()

func details(land,tile,k: Vector2i):
	var origin: Vector2=Vector2(k)*land.TILE
	var rng := RandomNumberGenerator.new()
	rng.seed=hash(k)+9208
	var rushes := []
	var stones := []
	var cliffs := []
	if origin.y<1250 and origin.y+land.TILE>420:
		for i in 520:
			var x := origin.x+rng.randf()*400.
			var signum := -1. if i%2 else 1.
			var width := 1.+.13*sin(x*.016)+.07*cos(x*.049)
			var p := Vector2(x,land.channel(x)+signum*width*rng.randf_range(15.,27.))
			if p.y<origin.y or p.y>=origin.y+400.: continue
			var data: Color=land.roads.at(p)
			if data.g>.01 or data.r>.02: continue
			var pos: Vector3=land.point(p)
			var depth: float=pos.y-land.level(x)
			if depth>1.55 or depth< -.32: continue
			var b := Basis(Vector3.UP,rng.randf()*TAU)
			var clump := sin(x*.071+signum)+.46*cos(x*.29)
			if clump>-.15 and i%3!=1:
				var size := rng.randf_range(.55,1.38)
				rushes.append(Transform3D(b.scaled_local(Vector3(size,size*1.14,size)),pos))
			if i%9==0:
					for j in 5:
						var q:=p+Vector2.from_angle(j*2.4)*(.32+j*.23)
						var pebble:=Vector3(.29,.14,.21)*rng.randf_range(.48,1.29)
						stones.append(Transform3D(b.scaled_local(pebble),land.point(q)))
			elif clump<.2:
				var size := rng.randf_range(.14,.75)
				stones.append(Transform3D(b.scaled_local(Vector3(1.14,.71,.86)*size),pos))
	if origin.y< -1700:
		for j in 75:
			var p := origin+Vector2(rng.randf(),rng.randf())*400.
			var pos: Vector3=land.point(p)
			if pos.y<178.: continue
			var slope := Vector2(land.ground(p+Vector2(6,0))-land.ground(p-Vector2(6,0)),land.ground(p+Vector2(0,6))-land.ground(p-Vector2(0,6)))/12.
			if slope.length()<.46: continue
			var blocked := false
			for i in 13:
				var q := p+Vector2.from_angle(i*TAU/12.)*(0. if i==12 else 14.)
				var road: Color=land.roads.at(q)
				if maxf(road.g,road.r)>.01:
					blocked=true
					break
			if blocked: continue
			var b := Basis(Vector3.UP,-slope.angle())
			var size := rng.randf_range(.48,1.15)
			var cell := Vector2i((p/land.CELL).floor())
			if not land.obstacles.has(cell):
				land.obstacles[cell]=[]
				land.tile_keys[k].append(cell)
			land.obstacles[cell].append(Vector3(p.x,p.y,5.8*size))
			cliffs.append(Transform3D(b.scaled_local(Vector3(6.,rng.randf_range(5.,10.),11.)*size),pos-Vector3.UP*3.3))
	land.batch(tile,reeds,Color.WHITE,rushes,210.)
	land.batch(tile,stone,Color.WHITE,stones,290.)
	cliff_mesh.place(land,tile,cliffs,k)
