extends RefCounted

var graph := AStar2D.new()
var target := Vector2.INF
var title := ""
var path := PackedVector2Array()
var remaining := 0.0
var origin := Vector2.INF
var arrived := 0.0

func build(lines: Array):
	# Join sampled road segments at shared anchors and crossing points.
	var buckets := {}
	var elevated := {}
	for line in lines:
		var previous := -1
		for p in line:
			var id := graph.get_point_count()
			graph.add_point(id,p)
			if previous>=0 and minf(absf(p.x+350),absf(p.x+1575))<1 and absf(p.y-50)<82:
				var delta:Vector2=p-graph.get_point_position(previous)
				if absf(delta.y)>absf(delta.x):elevated[id]=true
			if previous>=0:
				graph.connect_points(previous,id)
			var cell := Vector2i((p/20).floor())
			for x in range(-1,2):
				for y in range(-1,2):
					for neighbor in buckets.get(cell+Vector2i(x,y),[]):
						if neighbor!=previous and elevated.has(neighbor)==elevated.has(id) and p.distance_to(graph.get_point_position(neighbor))<15:
							graph.connect_points(neighbor,id)
			if not buckets.has(cell):
				buckets[cell]=[]
			buckets[cell].append(id)
			previous=id

func clear():
	target=Vector2.INF
	origin=Vector2.INF
	path.clear()
	title=""
	arrived=0
	remaining=0

func set_destination(p: Vector2,where: Vector2,name: String):
	clear()
	target=where
	title=name
	update(p,0)

func update(p: Vector2,dt: float):
	arrived=maxf(0,arrived-dt)
	if not target.is_finite():
		return
	if p.distance_to(target)<18:
		clear()
		arrived=3
		return
	if p.distance_to(origin)>18:
		origin=p
		path=graph.get_point_path(graph.get_closest_point(p),graph.get_closest_point(target))
		path.insert(0,p)
		path.append(target)
		remaining=0
		for i in range(1,path.size()):
			remaining+=path[i-1].distance_to(path[i])
		if remaining>p.distance_to(target)*2.4 or p.distance_to(target)<100:
			path=PackedVector2Array([p,target])
			remaining=p.distance_to(target)
	else:
		remaining+=p.distance_to(path[1])-path[0].distance_to(path[1])
		path[0]=p

func distance_text() -> String:
	return "%.2f km"%(remaining/1000) if remaining>=1000 else "%d m"%roundi(remaining)

# Sample both sides of a bend over metres, independent of road vertex spacing.
func guidance(heading:float)->Array:
	if path.size()<2:return ["","",0.]
	var along:=0.
	var first:=Vector2.ZERO
	for i in range(1,path.size()):
		along+=path[i-1].distance_to(path[i])
		if along>950.:break
		if along>=26. and first==Vector2.ZERO:
			first=path[i]-path[0]
			if absf(Vector2.from_angle(heading).angle_to(first))>2.44:return ["↶","Turn around",0.]
		if along<14. or i==path.size()-1:continue
		var a:=i-1
		var b:=i+1
		while a>0 and path[a].distance_to(path[i])<28.:a-=1
		while b<path.size()-1 and path[b].distance_to(path[i])<28.:b+=1
		if b==path.size()-1 and path[i].distance_to(path[b])<14.:break
		var angle:=(path[i]-path[a]).angle_to(path[b]-path[i])
		if absf(angle)>.61:
			var side:="right" if angle>0 else "left"
			return ["→" if angle>0 else "←",("Sharp " if absf(angle)>1.85 else "Turn ")+side,along]
	return ["↑","Destination" if remaining<110. else "Continue",remaining]
