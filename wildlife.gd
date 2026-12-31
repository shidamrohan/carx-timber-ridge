extends Node3D
# A small, non-colliding rabbit group. Flee into cover away from the car.
var animals:=[]
var land
var origin:Vector3
var time:=0.
var highway:=false
var section:=0

static func flock(tile:Node3D,pos:Vector3):
	var mesh:=ArrayMesh.new()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	var points:=PackedVector3Array()
	for side in [-1.,1.]:
		for p in [Vector3(0,0,.21),Vector3(.5,0,.24),Vector3(.48,0,-.04),Vector3(0,0,-.12),Vector3(.94,0,-.12),Vector3(0,0,-.45),Vector3(.14,0,-.39)]:
			points.append(p*Vector3(side,1,1))
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3,1,4,2,3,5,6,7,8,9,7,9,10,8,11,9,10,12,13])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://bird.gdshader")
	mesh.surface_set_material(0,shader)
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=mesh
	group.instance_count=7
	for i in 7:
		group.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos+Vector3(i*.77,sin(i*3.4)*2.,i*3.9)))
	var birds:=MultiMeshInstance3D.new()
	birds.name="Kites"
	birds.multimesh=group
	birds.extra_cull_margin=65.
	birds.visibility_range_end=680.
	birds.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.add_child(birds)

func spawn(world,tile:Node3D,p:Vector3,id):
	land=world
	highway=id is int
	if highway:section=id
	origin=p
	name="Cottontails"
	tile.add_child(self)
	for i in 3:
		var body:=Node3D.new()
		add_child(body)
		animals.append(body)
		var coat:=Color("86705a").lightened(.06*i)
		oval(body,Vector3(0,.19,0),Vector3(.148,.171,.265),coat)
		oval(body,Vector3(0,.31,-.205),Vector3(.113,.119,.132),coat)
		oval(body,Vector3(0,.18,.248),Vector3(.068,.068,.064),Color("dfcfb5"))
		for side in [-1.,1.]:
			oval(body,Vector3(side*.05,.47,-.184),Vector3(.034,.126,.026),coat).rotation.z=-side*.18
			oval(body,Vector3(side*.091,.338,-.259),Vector3.ONE*.02,Color("191412"))
			oval(body,Vector3(side*.092,.069,.034),Vector3(.067,.081,.15),coat)
	place(0.)

func oval(body:Node3D,p:Vector3,r:Vector3,tone:Color)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	var mesh:=SphereMesh.new()
	mesh.radial_segments=10
	mesh.rings=5
	mesh.radius=1.
	mesh.height=2.
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tone
	mesh.material=mat
	part.mesh=mesh
	part.scale=r
	part.position=p
	body.add_child(part)
	return part

func _process(dt:float):
	var dist:float=land.get_parent().truck.global_position.distance_to(to_global(origin))
	visible=dist<94.
	if not visible:
		time=0.
		return
	if dist<27. or time>0.:time=minf(time+dt,2.6)
	place(time)

func place(t:float):
	for i in animals.size():
		var body:Node3D=animals[i]
		var v:=maxf(0.,t-i*.12)
		var dir:=Vector2.from_angle(.46*i-.45)
		if highway and origin.x<0.:dir.x*=-1.
		var q:=Vector2(origin.x,origin.z)+Vector2(i*.7,i*1.2)+dir*v*5.
		var h:float=land.ground(q+Vector2(0,land.base-section*256. if highway else 0.))
		body.position=Vector3(q.x,h+absf(sin(v*10.))*.32,q.y)
		body.rotation.y=-dir.angle()-PI*.5
		body.scale=Vector3.ONE*maxf(.001,1.-smoothstep(1.73,2.21,v))
