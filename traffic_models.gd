extends RefCounted
# Shared vertex-colour meshes. Local front is -Z.
var cache:={}
var st:SurfaceTool
var cube:=BoxMesh.new()
var wheel:=CylinderMesh.new()
var ball:=SphereMesh.new()
const DARK:=Color("171c24")
const GLASS:=Color("294152")
const METAL:=Color("abb6bc")
const COLORS:=[Color("b3472b"),Color("ccd5da"),Color("1d546a"),Color("c48c37"),Color("505868"),Color("528877")]

func _init():
	wheel.radial_segments=16
	wheel.rings=1
	ball.radial_segments=12
	ball.rings=6

func part(p:Vector3,size:Vector3,c:Color,mesh:PrimitiveMesh=null,b:=Basis.IDENTITY):
	if mesh==null:mesh=cube
	var a:=mesh.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_normal(b*a[Mesh.ARRAY_NORMAL][i])
		st.set_color(c)
		st.add_vertex(p+b*(a[Mesh.ARRAY_VERTEX][i]*size))

func vehicle(kind:int,c:Color):
	var big:=kind>0
	var w:=2.36 if big else 1.84
	var l:float=[4.44,8.4,10.6][kind]
	part(Vector3(0,.49,0),Vector3(w-.23,.43,l-.1),DARK)
	part(Vector3(0,.78,0),Vector3(w,.57,l),c)
	part(Vector3(0,.38,0),Vector3(w-.03,.18,l+.03),c)
	if kind==0:
		part(Vector3(0,1.22,.09),Vector3(1.64,.54,2.12),GLASS)
		for side in [-1.,1.]:
			part(Vector3(0,1.23,.09+side*1.27),Vector3(1.64,.075,.79),GLASS,null,Basis(Vector3.RIGHT,-side*.74))
			part(Vector3(side*.83,1.22,.12),Vector3(.048,.52,.125),DARK)
			part(Vector3(side*.94,1.12,-1.01),Vector3(.23,.114,.16),c)
			part(Vector3(0,.99,side*1.72),Vector3(1.82,.16,.96),c,null,Basis(Vector3.RIGHT,side*.09))
		part(Vector3(0,1.49,.09),Vector3(1.68,.095,2.13),c)
	elif kind==1:
		part(Vector3(0,1.61,-2.96),Vector3(w,1.65,2.45),c)
		part(Vector3(0,2.11,-3.22),Vector3(w+.02,.82,2),GLASS)
		part(Vector3(0,2.69,-2.94),Vector3(w,.38,2.48),c)
		part(Vector3(0,2.,1.28),Vector3(w+.07,2.55,5.81),METAL)
		for i in 10:part(Vector3(0,.94+i*.226,4.2),Vector3(w,.029,.035),DARK)
		for side in [-1.,1.]:part(Vector3(side*1.23,1.4,1.28),Vector3(.04,.22,5.8),c)
	else:
		part(Vector3(0,1.48,0),Vector3(w,1.24,l),Color("e4e1d4"))
		part(Vector3(0,2.16,0),Vector3(w+.025,1.15,l+.02),GLASS)
		part(Vector3(0,2.9,0),Vector3(w,.36,l),c)
		part(Vector3(0,3.17,1),Vector3(1.72,.24,4.),METAL)
		for j in 9:part(Vector3(0,2.15,-5.21+j*1.3),Vector3(w+.05,1.19,.089),DARK)
	for end in [-1.,1.]:
		part(Vector3(0,.57,end*(l*.5+.015)),Vector3(.48,.13,.04),Color("ede4c6"))
		for side in [-1.,1.]:
			var r:=.455 if big else .326
			var hub:=Vector3(side*(w*.5-.085),r,end*l*.31)
			var rot:=Basis(Vector3.BACK,PI*.5)
			part(hub,Vector3(r*2.,.13,r*2.),DARK,wheel,rot)
			part(hub+Vector3.RIGHT*side*.13,Vector3(r*1.37,.008,r*1.37),METAL,wheel,rot)
			part(hub+Vector3.RIGHT*side*.14,Vector3(r*.59,.009,r*.59),DARK,wheel,rot)
	part(Vector3(0,.79,-l*.5-.02),Vector3(w*.46,.23,.045),DARK)

func distant(kind:int,color:Color)->ArrayMesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w:=1.84 if kind==0 else 2.36
	var l:float=[4.44,8.4,10.6][kind]
	part(Vector3(0,.66,0),Vector3(w,.85,l),color)
	if kind==0:
		part(Vector3(0,1.25,.09),Vector3(1.65,.48,2.1),GLASS)
	else:
		part(Vector3(0,1.98,0),Vector3(w,1.9,l),color)
		part(Vector3(0,2.24,-l*.5),Vector3(w*.91,.75,.03),GLASS)
	for z in [-.31,.31]:
		part(Vector3(0,.25,z*l),Vector3(w,.5,.55),DARK)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	st.set_material(mat)
	st.index()
	return st.commit()

func model(id:int,variant:int)->MeshInstance3D:
	var key:=Vector2i(id,variant%COLORS.size())
	if not cache.has(key):
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c:Color=COLORS[key.y]
		match id:
			3:
				part(Vector3(0,.98,0),Vector3(.455,.76,.32),c,ball)
				part(Vector3(0,.84,0),Vector3(.355,.29,.225),c)
				part(Vector3(0,1.33,0),Vector3(.147,.18,.14),Color("b87c59"))
				part(Vector3(0,1.48,0),Vector3(.26,.32,.27),Color("b87c59"),ball)
				part(Vector3(0,1.59,.02),Vector3(.27,.18,.28),DARK,ball)
			4:
				part(Vector3(0,-.33,0),Vector3(.14,.64,.17),DARK)
				part(Vector3(0,-.65,-.04),Vector3(.15,.1,.25),DARK)
			5:
				part(Vector3(0,-.26,0),Vector3(.13,.59,.165),c,ball)
				part(Vector3(0,-.56,0),Vector3(.104,.15,.114),Color("b87c59"),ball)
			6:
				part(Vector3(0,1.85,0),Vector3(.105,3.7,.105),METAL)
				part(Vector3(0,3.34,0),Vector3(.5,1.32,.33),DARK)
				for y in [2.95,3.34,3.73]:part(Vector3(0,y+.16,.205),Vector3(.43,.05,.29),DARK)
			_:vehicle(id,c)
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=.34 if id<3 else .81
		mat.metallic=.25 if id<3 else 0.
		st.set_material(mat)
		st.index()
		cache[key]=st.commit()
	var node:=MeshInstance3D.new()
	node.mesh=cache[key]
	if id<3:
		var far_key:=Vector2i(id+10,key.y)
		if not cache.has(far_key):cache[far_key]=distant(id,COLORS[key.y])
		var far:=MeshInstance3D.new()
		far.mesh=cache[far_key]
		var distance:float=[48.,76.,102.,145.][preload("res://preferences.gd").values[0]]
		node.visibility_range_end=distance
		far.visibility_range_begin=distance
		far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(far)
	return node

func lamps(parent:Node3D,kind:int)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.emission_enabled=true
	mesh.material=mat
	if kind==6:
		var lights:=MeshInstance3D.new()
		lights.mesh=mesh
		mesh.size=Vector3(.27,.26,.045)
		parent.add_child(lights)
		return lights
	var l:float=[4.44,8.4,10.6][kind]
	mesh.size=Vector3(.39,.147,.052)
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var lamp:=MeshInstance3D.new()
			lamp.mesh=mesh
			lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lamp.visibility_range_end=165.
			if end<0:
				var white:=StandardMaterial3D.new()
				white.emission_enabled=true
				white.emission=Color("ffe8bd")
				lamp.material_override=white
			lamp.position=Vector3(side*(.68 if kind==0 else .93),.82,end*(l*.5+.024))
			parent.add_child(lamp)
	return parent.get_child(-1)
