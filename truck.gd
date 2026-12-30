extends Node3D

const PAINT = Color("e75718")
const BLACK = Color("20242b")
const GLASS = Color("263e4a")
var wheels := []
var spin := 0.0

func box(pos: Vector3,size: Vector3,color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size=size
	node.mesh=mesh
	node.position=pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.42
	node.material_override=mat
	add_child(node)
	return node

func cylinder(parent: Node3D,x: float,r: float,w: float,c: Color):
	var n := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.radial_segments=16
	m.height=w
	m.top_radius=r
	m.bottom_radius=r
	n.mesh=m
	n.rotation.z=PI/2
	n.position.x=x
	var mat := StandardMaterial3D.new()
	mat.albedo_color=c
	n.material_override=mat
	parent.add_child(n)

func _ready():
	box(Vector3(0,.66,0),Vector3(1.75,.36,4.3),BLACK)
	box(Vector3(0,1,0),Vector3(1.94,.6,4.36),PAINT)
	box(Vector3(0,1.65,-.26),Vector3(1.79,.76,1.96),GLASS)
	box(Vector3(0,2.06,-.26),Vector3(1.91,.12,2.04),PAINT)
	box(Vector3(0,1.32,1.45),Vector3(1.71,.07,1.32),BLACK)
	box(Vector3(0,1.32,2.13),Vector3(1.94,.14,.12),PAINT)
	box(Vector3(0,1,-2.19),Vector3(1.24,.32,.06),BLACK)
	box(Vector3(0,.98,2.2),Vector3(.58,.18,.04),Color("ffde92"))
	for side in [-1,1]:
		box(Vector3(.91*side,1.33,1.43),Vector3(.13,.16,1.5),PAINT)
		box(Vector3(.72*side,2.18,-.26),Vector3(.07,.12,1.84),BLACK)
		box(Vector3(1.07*side,1.54,-.96),Vector3(.28,.2,.16),BLACK)
		box(Vector3(.83*side,1.08,2.2),Vector3(.22,.34,.09),Color("ff2510"))
		box(Vector3(.78*side,1.08,-2.2),Vector3(.32,.25,.09),Color("fff4cd"))
		for end in [-1,1]:
			box(Vector3(.86*side,1.64,-.26+.94*end),Vector3(.105,.78,.1),PAINT)
			box(Vector3(.97*side,1.08,1.39*end),Vector3(.34,.14,1.17),BLACK)
			var wheel := Node3D.new()
			add_child(wheel)
			wheel.position=Vector3(1.01*side,.51,1.39*end)
			wheels.append(wheel)
			cylinder(wheel,0,.51,.43,Color("15181b"))
			cylinder(wheel,.22*side,.31,.04,Color("899197"))
			cylinder(wheel,.25*side,.19,.04,BLACK)
		box(Vector3(0,.65,2.21*side),Vector3(2.04,.24,.23),BLACK)
	for i in 4:
		box(Vector3(0,2.25,-.98+i*.48),Vector3(1.58,.06,.08),BLACK)
	for i in 6:
		box(Vector3(0,1.36,.89+i*.21),Vector3(1.5,.03,.045),Color("404043"))

