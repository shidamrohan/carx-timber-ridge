extends Node3D
const NEON=Color("ff1022")
var rounded:=preload("res://highway/detail.gd").bevel()
var site := preload("res://service_areas.gd").new()

func build():
	site.land=self
	site.origin=Vector3.ZERO
	site.frame=Basis.IDENTITY
	site.canopy(false)
	illuminate()
	site.storefront(true)
	market()
	site.flush(true)

func batch(parent: Node3D, mesh: Mesh, color: Color, items: Array, limit: float):
	if mesh is CylinderMesh: mesh.radial_segments=32
	var batch_node := MultiMeshInstance3D.new()
	var group := MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=rounded if mesh is BoxMesh else mesh
	group.instance_count=items.size()
	for i in items.size(): group.set_instance_transform(i,items[i])
	if color==site.GLASS or color==NEON:
		var accent:=StandardMaterial3D.new()
		accent.albedo_color=color
		accent.roughness=.12
		if color==site.GLASS:
			accent.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			accent.albedo_color=Color(.41,.61,.74,.22)
		else:
			accent.emission_enabled=true
			accent.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			accent.emission=Color("ff0000")
			accent.emission_energy_multiplier=.38
		batch_node.material_override=accent
	elif mesh.surface_get_material(0):
		batch_node.material_override=mesh.surface_get_material(0)
	else:
		var material:=StandardMaterial3D.new()
		material.albedo_color=color
		material.roughness=.47
		batch_node.material_override=material
	batch_node.multimesh=group
	batch_node.visibility_range_end=limit
	parent.add_child(batch_node)

func contact(world: Vector3) -> Vector2:
	var q:=to_local(world)
	var force:Vector2=site.contact(Vector2(q.x,q.z))
	var result:=global_basis*Vector3(force.x,0,force.y)
	return Vector2(result.x,result.z)

func at_pump(world: Vector3) -> bool:
	var q:=to_local(world)
	return absf(q.z)<5. and absf(q.x)<13. and absf(fposmod(q.x+4.,8.)-4.)>1.9

# Station-local coordinates. The pumps sit at z=0 and the market faces +Z.
func market():
	var plaster:=Color("ded4bb")
	site.box(Vector3(0,.1,-15),Vector3(24,.28,7.7),Color("b6ada2"))
	site.box(Vector3(0,2.,-18.45),Vector3(24,4.,.18),plaster)
	site.box(Vector3(0,3.81,-15),Vector3(24,.16,7.6),plaster)
	site.box(Vector3(0,3.37,-11.46),Vector3(24,.93,.16),site.NAVY)
	for side in [-1.,1.]:
		site.box(Vector3(side*11.9,2.,-15),Vector3(.22,4.,7.),plaster)
		site.box(Vector3(side*11.48,2.,-11.5),Vector3(1.12,4.,.21),plaster)
		site.box(Vector3(side*6.,.22,-11.5),Vector3(10.4,.44,.24),plaster)
		site.box(Vector3(side*6.,3.65,-14.7),Vector3(8.,.08,.35),site.LIT)
		for i in 3:
			var x:float=side*(15.5+i*3.)
			site.box(Vector3(x,.08,-15.48),Vector3(1.9,.16,.18),site.GOLD)
		site.solid(side*18.5,-15.85,9.,.25)
		var sign_pos:=Vector3(side*18.5,2.12,-16.52)
		site.box(sign_pos-Vector3.UP,Vector3(.09,2.3,.09),site.NAVY)
		site.box(sign_pos,Vector3(1.16,1.16,.1),Color("1657ab"))
		site.label(sign_pos+Vector3.BACK*.06,"P",.86)
		# The through service lane runs between the main carriageway and the forecourt.
		var divider:=Vector3(side*15.,.09,23.)
		site.box(divider,Vector3(24.,.2,.85),site.CONCRETE)
		site.solid(divider.x,divider.z,24.,.85)
		for i in 12:
			site.box(divider+Vector3(i*2.-11.,.105,0),Vector3(1.96,.025,.84),site.GOLD if i%2==0 else site.CHARCOAL)
	site.box(Vector3(0,1.06,-16.95),Vector3(6.,1.65,.87),site.NAVY)
	site.box(Vector3(0,1.25,-15.98),Vector3(5.,.12,1.3),site.GOLD)
	site.box(Vector3(0,.73,-15.98),Vector3(4.85,1.,1.2),site.RED)
	site.label(Vector3(0,2.79,-18.29),"A P E X    /    C O F F E E",.42,site.CHARCOAL)
	site.label(Vector3(0,.81,-15.36),"FRESH   •   DAILY",.23)
	for x in [-1.6,1.6]:
		site.box(Vector3(x,1.62,-16.),Vector3(.64,.65,.54),site.CHARCOAL)
		site.box(Vector3(x,1.7,-15.72),Vector3(.45,.22,.025),site.LIT)
	var packs:=[Color("e16829"),site.RED,site.GOLD,Color("168c86"),Color("315891")]
	for side in [-1.,1.]:
		site.label(Vector3(side*7.,2.98,-18.28),"SNACKS" if side<0 else "COLD DRINKS",.32,site.CHARCOAL)
		site.box(Vector3(side*7.,1.41,-18.15),Vector3(7.4,2.38,.18),site.NAVY)
		for row in 4:
			var y:=.47+row*.53
			site.box(Vector3(side*7.,y,-17.84),Vector3(7.4,.07,.7),site.WHITE)
			for col in 19:
				var loc:=Vector3(side*7.+(col-9)*.38,y+.23,-17.81)
				site.box(loc,Vector3(.3,.39,.29),packs[(row+col/4)%5])
				site.box(loc+Vector3.BACK*.15,Vector3(.245,.098,.014),site.WHITE)
	for x in [-7.,0.,7.]:
		var light:=OmniLight3D.new()
		light.position=Vector3(x,3.22,-14.68)
		light.omni_range=5.5
		light.light_energy=1.2
		light.light_specular=.12
		light.light_color=site.LIT
		light.distance_fade_enabled=true
		light.distance_fade_begin=32.
		add_child(light)
		light.add_to_group("night_lamps")

func in_bay(world:Vector3)->bool:
	var q:=to_local(world)
	return absf(q.x)>14.4 and absf(q.x)<22.6 and absf(q.z+12.85)<2.1

func walkable(q:Vector2)->bool:
	if absf(q.x)>24.8 or q.y> -5. or q.y< -17.2:return false
	if absf(q.x)>12. and q.y< -10.:return false
	if q.y> -10.95:return true
	if q.y> -11.87:return absf(q.x)<.68
	return absf(q.x)<11.45 and (absf(q.x)>2.83 or q.y> -15.07)


func illuminate():
	for side in [-1.,1.]:
		site.box(Vector3(0,6.17,side*6.55),Vector3(26.2,.16,.095),NEON)
		site.box(Vector3(side*13.06,6.17,0),Vector3(.1,.16,13.2),NEON)
		for x in [-12.,-6.,0.,6.,12.]:
			site.box(Vector3(x,5.13,side*3.6),Vector3(2.55,.1,1.12),site.LIT)
		for x in [-8.,0.,8.]:
			var lamp:=OmniLight3D.new()
			lamp.position=Vector3(x,4.85,side*3.6)
			lamp.light_color=Color("fff3e0")
			lamp.light_energy=3.8
			lamp.omni_range=9.
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=55.
			add_child(lamp)
			lamp.add_to_group("night_lamps")
		site.box(Vector3(side*7.,2.7,-17.48),Vector3(7.36,.08,.15),site.LIT)
	for side in [-1.,1.]:
		site.box(Vector3(side*12.79,7.71,0),Vector3(.48,2.52,13.2),site.NAVY)
		site.box(Vector3(side*12.79,8.96,0),Vector3(.58,.105,13.25),NEON)
		site.label(Vector3(side*13.06,7.79,0),"PETROL PUMP",1.45,site.LIT,side*PI*.5)
		var spill:=OmniLight3D.new()
		spill.position=Vector3(side*13.32,6.35,0)
		spill.light_color=Color("ff1421")
		spill.light_energy=1.3
		spill.omni_range=5.5
		add_child(spill)
		spill.add_to_group("night_lamps")

func terminus():
	# Local negative X points along the highway towards the end of the run.
	for z in range(-24,49,4):
		site.box(Vector3(-43,.56,z),Vector3(.65,1.12,3.98),site.CONCRETE)
		site.box(Vector3(-42.65,.76,z),Vector3(.07,.45,3.9),site.RED)
		site.box(Vector3(-42.6,.76,z),Vector3(.04,.45,1.8),site.WHITE)
		site.box(Vector3(-43,1.22,z),Vector3(.23,.22,.3),NEON)
	site.flush()
