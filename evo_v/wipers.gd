extends RefCounted
var glass:=ShaderMaterial.new()
var blades:=ShaderMaterial.new()
var arms:Array[MeshInstance3D]=[]
var phase:=0.
var film:=0.
var flow:=0.
var sweep:=0.

func install(truck):
	if not truck.series_ii:return
	var shell:MeshInstance3D=truck.get_node("SeriesII").find_child("Shell",true,false)
	glass.shader=preload("res://evo_v/rain_glass.gdshader")
	blades.shader=preload("res://evo_v/wiper.gdshader")
	for i in shell.mesh.get_surface_count():
		var key:=shell.mesh.surface_get_material(i).resource_name.split(".")[0]
		if key=="Solar glass":shell.set_surface_override_material(i,glass)
		if key=="Satin ABS":shell.set_surface_override_material(i,blades)
	var rubber:=StandardMaterial3D.new()
	rubber.albedo_color=Color("171b20")
	for side in 2:
		var arm:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.material=rubber
		arm.mesh=box
		arm.layers=2
		shell.add_child(arm)
		arms.append(arm)
	update(0.,0.,true)

func update(dt:float,rain:float,powered:bool):
	if arms.is_empty():return
	film=move_toward(film,rain,dt*(1.6 if rain>film else .25))
	flow+=dt*film*1.25
	var active:=rain>.06 and powered
	if active or phase>0.:
		phase+=dt*(.49+rain*.76 if active else 1.15)
		if phase>=1.:phase=fposmod(phase,1.) if active else 0.
	sweep=.70*(1.-cos(phase*TAU))
	blades.set_shader_parameter("sweep",sweep)
	glass.set_shader_parameter("sweep",sweep)
	glass.set_shader_parameter("phase",phase)
	glass.set_shader_parameter("film",film)
	glass.set_shader_parameter("flow",flow)
	for i in 2:
		var pivot:=.672 if i==0 else .035
		var foot:=Vector3(pivot-.039,.94-.04*pivot*pivot,-.986+.18*pivot*pivot)
		var t:=.075+.29*sin(sweep)/.787
		var x:=pivot-.29*cos(sweep)
		var u:=x/lerpf(.765,.597,t)
		var joint:=Vector3(x,lerpf(.921-.023*u*u,1.367-.033*u*u,t)+.025,lerpf(-.991+.104*u*u,-.347,t)-.026*sin(PI*t)-.016)
		arms[i].transform=Transform3D(Basis.looking_at(joint-foot).scaled_local(Vector3(.016,.013,foot.distance_to(joint))),(foot+joint)*.5)
