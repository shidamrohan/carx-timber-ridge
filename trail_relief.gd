extends RefCounted
# Short strips follow the exact centreline. Each tyre samples the same
# metre-space profile as the mesh, including the crown and displaced lips.
const OFFSETS:=[-3.4,-2.7,-1.75,-1.33,-1.11,-.89,-.68,-.48,0.,.48,.68,.89,1.11,1.33,1.75,2.7,3.4]
const CELL:=32.
var segments:={}
var visible:={}
var last:=Vector2.INF
var land

func setup(world):
	land=world
	for id in land.roads.lines.size():
		if land.roads.tiers[id]!=4:continue
		var line:PackedVector2Array=land.roads.lines[id]
		for i in range(1,line.size()):
			var cell:=Vector2i(((line[i]+line[i-1])/(2.*CELL)).floor())
			if not segments.has(cell):segments[cell]=[]
			segments[cell].append(Vector2i(id,i))

func relief(p:Vector2,d:float)->float:
	if d>=3.4:return 0.
	var mask:Color=land.roads.at(p)
	if mask.g>.12 or mask.r<.22:return 0.
	var bank:=absf(p.y-land.channel(p.x))
	var wet:=1.-smoothstep(45.,155.,bank)
	var rough:=.5+.29*sin(p.x*.87+p.y*.63)+.21*cos(p.y*1.45-p.x*.79)
	var rut:=1.-smoothstep(.085,.36,absf(d-.89))
	var lip:=1.-smoothstep(.03,.28,absf(d-1.32))
	var crown:=(.047+.049*rough+.035*wet)*(1.-rut*.94)+.037*lip
	return (.009+crown)*(1.-smoothstep(1.76,3.4,d))*smoothstep(21.,34.,bank)*(1.-smoothstep(.01,.12,mask.g))

func height(p:Vector2)->float:
	if land==null or land.roads.at(p).r<.22:return 0.
	var cell:=Vector2i((p/CELL).floor())
	var best:=3.4
	for x in range(-1,2):
		for y in range(-1,2):
			for key in segments.get(cell+Vector2i(x,y),[]):
				var line:PackedVector2Array=land.roads.lines[key.x]
				var q:=Geometry2D.get_closest_point_to_segment(p,line[key.y-1],line[key.y])
				best=minf(best,p.distance_to(q))
	return relief(p,best)

func stream(p:Vector2):
	if last.distance_squared_to(p)<100.:return
	last=p
	var cell:=Vector2i((p/CELL).floor())
	var wanted:={}
	for x in range(-3,4):
		for y in range(-3,4):
			for key in segments.get(cell+Vector2i(x,y),[]):
				var line:PackedVector2Array=land.roads.lines[key.x]
				if p.distance_squared_to(line[key.y])<85.*85.:
					wanted[Vector2i(key.x,(key.y-1)>>2)]=true
	for key in visible.keys():
		if not wanted.has(key):
			visible[key].queue_free()
			visible.erase(key)
	for key in wanted:
		if not visible.has(key):visible[key]=strip(key)

func strip(key:Vector2i)->MeshInstance3D:
	var path:PackedVector2Array=land.roads.lines[key.x]
	var start:=key.y*4
	var end:=mini(start+4,path.size()-1)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width:=OFFSETS.size()
	var count:=0
	for i in range(start,end):
		var a:=path[i]
		var b:=path[i+1]
		var steps:=maxi(1,ceili(a.distance_to(b)))
		var n1:=(b-path[maxi(i-1,0)]).normalized().orthogonal()
		var n2:=(path[mini(i+2,path.size()-1)]-a).normalized().orthogonal()
		for j in steps+int(i==end-1):
			var t:=float(j)/steps
			var normal:=n1.lerp(n2,t).normalized()
			for u in width:
				var d:float=OFFSETS[u]
				var p:=a.lerp(b,t)+normal*d
				var h:=relief(p,absf(d))
				var pos:Vector3=land.point(p)
				pos.y+=h if h>.002 else -.025
				st.add_vertex(pos)
				if count>=width and u>0:
					var v:=count-width-1
					for idx in [v,v+1,v+width,v+1,v+width+1,v+width]:st.add_index(idx)
				count+=1
	st.generate_normals()
	var section:=MeshInstance3D.new()
	section.name="TrailRuts"
	section.mesh=st.commit()
	section.material_override=land.mat
	land.add_child(section)
	return section
