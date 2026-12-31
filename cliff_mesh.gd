extends RefCounted
const Materials = preload("res://materials.gd")
# Grid divisions sized for maximum full extents, in metres, of each placement group.
# Keep multiples of four so the simplified levels share all edge samples.
enum { MOUNTAIN, CANYON, TUNNEL }
const GRID := [Vector3i(16,28,32),Vector3i(40,108,52),Vector3i(64,56,32)]
const EXTENT := [Vector3(6,8,11),Vector3(15,36,21),Vector3(20,20,12)]
const AXES := [Vector3i.RIGHT,Vector3i.UP,Vector3i.BACK]
var noise := FastNoiseLite.new()
var cache := {}
var material := ShaderMaterial.new()

func _init():
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 1.
	material.shader = preload("res://cliff.gdshader")
	material.set_shader_parameter("stone",Materials.texture("brown_mud_03_diff_1k.jpg"))
	material.set_shader_parameter("cracks",Materials.texture("cliff_cracks.png"))

func ridge(p: Vector3) -> float:
	var v := 1. - absf(noise.get_noise_3dv(p))
	return v*v - .47

func displace(q: Vector3, profile: int) -> Vector3:
	# Rounded rock core. Stretch vertical noise to form long fractured ribs.
	var core := q.clamp(Vector3(-.55,-.58,-.69),Vector3(.55,.48,.69))
	var outward := (q-core).normalized()
	var pos := core + outward*.36
	var extent: Vector3 = EXTENT[profile]
	var p := pos * extent * Vector3(1.,.39,1.)
	var large := ridge(p*.14)
	var medium := ridge(p*.43+Vector3(12.,large*.42,5.))
	var small := ridge(p*.88+Vector3(medium*.36,8.,17.))
	var metres := large*1.24 + medium*.54 + small*.19
	# Bedding planes interrupted by erosion and vertical faults.
	var strata:=p.y*3.8+.42*p.x+.19*p.z+large*.72
	metres+=.24*tanh(4.*sin(strata))+.11*sin(strata*2.1)
	if profile != MOUNTAIN:
		metres += 2.15*ridge(p*.072)
		# Taper the crest and keep the tunnel clearance inside the old envelope.
		pos.x *= 1.-.18*smoothstep(.22,.9,pos.y)
		pos.y += .06*pos.z
	pos += outward / extent * metres
	pos.x += pos.y*.11
	if profile == TUNNEL:
		pos.x = clampf(pos.x,-.98,.98)
		pos.y = maxf(pos.y,-.985)
	pos.y += .085*pos.z
	return pos

func index_grid(ids: Dictionary, stride: int, cells: Vector3i) -> PackedInt32Array:
	var idx := PackedInt32Array()
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		var du: Vector3i = AXES[u]*stride
		var dv: Vector3i = AXES[v]*stride
		for end in [0,1]:
			for j in range(0,cells[v],stride):
				for i in range(0,cells[u],stride):
					var p: Vector3i = AXES[axis]*cells[axis]*end+AXES[u]*i+AXES[v]*j
					var a: int = ids[p]
					var b: int = ids[p+du]
					var c: int = ids[p+dv]
					var d: int = ids[p+du+dv]
					# Godot uses clockwise front faces.
					if end: idx.append_array([a,c,b,b,c,d])
					else: idx.append_array([a,b,c,b,d,c])
	return idx

func get_mesh(variant: int, profile := MOUNTAIN) -> ArrayMesh:
	var key_id := Vector2i(profile,variant)
	if cache.has(key_id): return cache[key_id]
	var cells: Vector3i = GRID[profile]
	noise.seed = 731+variant*157
	var ids := {}
	var vertices := PackedVector3Array()
	for z in cells.z+1:
		for y in cells.y+1:
			for x in cells.x+1:
				if x!=0 and y!=0 and z!=0 and x!=cells.x and y!=cells.y and z!=cells.z: continue
				var key := Vector3i(x,y,z)
				ids[key] = vertices.size()
				vertices.append(displace(Vector3(key)/Vector3(cells)*2.-Vector3.ONE,profile))
	var idx := index_grid(ids,1,cells)
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	for i in range(0,idx.size(),3):
		var a := idx[i]
		var b := idx[i+1]
		var c := idx[i+2]
		var face := (vertices[c]-vertices[a]).cross(vertices[b]-vertices[a])
		normals[a] += face
		normals[b] += face
		normals[c] += face
	for i in normals.size(): normals[i] = normals[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	# Object-space error thresholds, scaled with the instance by Godot.
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.046:index_grid(ids,2,cells), .135:index_grid(ids,4,cells)})
	mesh.surface_set_material(0,material)
	cache[key_id] = mesh
	return mesh

func place(land,tile: Node3D,transforms: Array,k: Vector2i,profile := MOUNTAIN):
	if transforms.is_empty(): return
	var variant := posmod(hash(k),3) if profile==MOUNTAIN else 0
	land.batch(tile,get_mesh(variant,profile),Color.WHITE,transforms,980. if profile==CANYON else 1200.)
	var node := tile.get_child(-1) as MultiMeshInstance3D
	node.name = "DisplacedCliffs"
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

