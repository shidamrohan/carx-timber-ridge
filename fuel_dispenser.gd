extends RefCounted

# Build one reusable dispenser in local metres. +Z faces the customer.
const INK = Color("142536")
const RUBBER = Color("171b20")
const STEEL = Color("a9b9be")
const CERAMIC = Color("eeeae0")
const VERMILION = Color("d73421")
const AMBER = Color("ffb631")
const GREEN = Color("009469")
const ICE = Color("bcfff0")

var shell: ArrayMesh
var trim: ArrayMesh
var tool: SurfaceTool
var face := Basis.IDENTITY

var fonts := {}

func _init():
	begin()
	face=Basis(Vector3.UP,PI*.5)
	panel(0,.28,0,.69,.15,1.26,INK,.04)
	panel(0,.73,0,.63,.82,1.19,VERMILION,.045)
	panel(0,1.57,0,.68,1.02,1.27,CERAMIC,.075)
	panel(0,2.13,0,.78,.23,1.44,INK,.065)
	panel(0,2.24,0,.79,.044,1.45,AMBER,.018)
	for angle in [0.,PI]:
		face=Basis(Vector3.UP,angle)
		panel(0,1.59,.346,.89,.85,.048,INK,.05)
		panel(0,.74,.319,.91,.69,.027,VERMILION,.035)
	shell=finish(.39,.16)
	begin()
	for angle in [0.,PI]:
		face=Basis(Vector3.UP,angle)
		fascia()
		nozzle(-1.,GREEN)
		nozzle(1.,AMBER)
	trim=finish(.52,.09)
	begin()
	for angle in [0.,PI]:
		face=Basis(Vector3.UP,angle)
		letter("A P E X    /    F U E L",0,2.083,.727,.095,CERAMIC)
		letter("0.00",.154,1.863,.388,.123,ICE)
		letter("0.000",.13,1.728,.388,.105,ICE)
		letter("TOTAL",-.22,1.86,.388,.047,ICE)
		letter("LITRES",-.22,1.726,.388,.047,ICE)
		panel(0,2.017,.402,.80,.022,.023,ICE,.009)
	finish(.32,0.,trim,true)

	fonts.clear()
	tool=null

func begin():
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(rough: float,metal: float,mesh: ArrayMesh=null,lit:=false) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=rough
	mat.metallic=metal
	if lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tool.set_material(mat)
	tool.index()
	return tool.commit(mesh)

func vert(v: Vector3,n: Vector3,c: Color):
	tool.set_color(c)
	tool.set_normal(face*n)
	tool.add_vertex(face*v)

# Rounded front and back with a continuous curved edge.
func panel(x: float,y: float,z: float,w: float,h: float,d: float,c: Color,r:=.005):
	var mid := Vector3(x,y,z)
	var dz := Vector3.BACK*d*.5
	var ring := PackedVector3Array()
	var normals := PackedVector3Array()
	var steps := 3 if r>.015 else 1
	for corner in 4:
		var center := mid+Vector3(1 if corner==0 or corner==3 else -1,1 if corner<2 else -1,0)*Vector3(w*.5-r,h*.5-r,0)
		for j in steps+1:
			var a := (corner+float(j)/steps)*PI*.5
			var n := Vector3(cos(a),sin(a),0)
			ring.append(center+n*r)
			normals.append(n)
	for i in ring.size():
		var j := (i+1)%ring.size()
		var a := ring[i]
		var b := ring[j]
		for v in [mid,b,a]: vert(v+dz,Vector3.BACK,c)
		for v in [mid,a,b]: vert(v-dz,Vector3.FORWARD,c)
		vert(a-dz,normals[i],c)
		vert(a+dz,normals[i],c)
		vert(b+dz,normals[j],c)
		vert(a-dz,normals[i],c)
		vert(b+dz,normals[j],c)
		vert(b-dz,normals[j],c)

func letter(title: String,x: float,y: float,z: float,height: float,c: Color):
	if not fonts.has(title):
		var text := TextMesh.new()
		text.font=ThemeDB.fallback_font
		text.font_size=48
		text.pixel_size=1./48.
		text.depth=0.
		text.text=title
		fonts[title]=text
	var data: Array=fonts[title].get_mesh_arrays()
	var points: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	for i in data[Mesh.ARRAY_INDEX]:
		vert(points[i]*height+Vector3(x,y,z),Vector3.BACK,c)

func fascia():
	panel(0,1.793,.373,.766,.275,.017,Color("0c2126"),.022)
	panel(0,1.793,.384,.713,.006,.003,STEEL,.001)
	panel(0,1.454,.374,.76,.321,.016,Color("344654"),.018)
	panel(-.206,1.485,.389,.25,.05,.022,RUBBER)
	panel(-.206,1.506,.403,.225,.009,.008,AMBER,.002)
	letter("CARD",-.21,1.558,.386,.038,CERAMIC)
	panel(-.205,1.354,.389,.235,.028,.02,RUBBER)
	for i in 4:
		for j in 3:
			panel(.069+j*.067,1.548-i*.061,.392,.054,.045,.025,STEEL)
			letter("123456789*0#"[i*3+j],.069+j*.067,1.548-i*.061,.407,.032,INK)
		panel(.285,1.548-i*.061,.392,.089,.045,.025,[VERMILION,AMBER,STEEL,GREEN][i])
	for side in [-1.,1.]:
		panel(.2*side,1.215,.386,.34,.087,.026,GREEN if side<0 else AMBER,.012)
		letter("REG  1.89" if side<0 else "DSL  1.75",.2*side,1.215,.403,.052,CERAMIC if side<0 else INK)
		panel(.451*side,.748,.337,.012,.645,.016,INK)
	letter("A P E X",0,.805,.34,.153,CERAMIC)
	panel(0,.695,.341,.58,.017,.012,AMBER)
	for i in 4: panel(0,.43+i*.04,.338,.58,.017,.01,INK)

# Sweep a circular profile along a hose, keeping the ring orientation continuous.
func tube(path: PackedVector3Array,radius: float,c: Color):
	var u := Vector3.BACK
	var last := PackedVector3Array()
	for i in path.size():
		var t := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		if absf(t.dot(u))>.995: u=Vector3.UP if absf(t.y)<.9 else Vector3.RIGHT
		u=u.slide(t).normalized()
		var v := t.cross(u)
		var ring := PackedVector3Array()
		for k in 8:
			var angle := k*TAU/8.
			ring.append(u*cos(angle)+v*sin(angle))
		if i>0:
			for k in 8:
				var j := (k+1)%8
				for idx in [k,k+8,j+8,k,j+8,j]:
					var n := last[idx] if idx<8 else ring[idx-8]
					vert(path[i-1 if idx<8 else i]+n*radius,n,c)
		last=ring

func nozzle(s: float,c: Color):
	var x := s*.535
	panel(x,1.488,.352,.154,.652,.035,RUBBER,.045)
	panel(x,1.677,.385,.118,.18,.064,INK,.026)
	var curve := Curve3D.new()
	curve.add_point(Vector3(.68*s,2.046,.223),Vector3.ZERO,Vector3(.205*s,-.34,.037))
	curve.add_point(Vector3(.801*s,1.09,.252),Vector3(0,.35,0),Vector3(0,-.45,0))
	curve.add_point(Vector3(.674*s,.384,.385),Vector3(.13*s,0,-.06),Vector3(-.16*s,0,.074))
	curve.add_point(Vector3(x,1.265,.489),Vector3(0,-.33,0))
	tube(curve.tessellate_even_length(5,.1),.023,RUBBER)
	tube([Vector3(x,1.18,.489),Vector3(x,1.277,.489)],.031,STEEL)
	tube([Vector3(x,1.25,.489),Vector3(x,1.47,.526)],.038,RUBBER)
	tube([Vector3(x,1.28,.48),Vector3(x,1.305,.407),Vector3(x,1.47,.418),Vector3(x,1.49,.506)],.015,STEEL)
	tube([Vector3(x,1.57,.531),Vector3(x,1.638,.51),Vector3(x,1.7,.39)],.025,STEEL)
	tube([Vector3(x,1.423,.521),Vector3(x,1.54,.542),Vector3(x,1.593,.524),Vector3(x,1.618,.486)],.056,c)
