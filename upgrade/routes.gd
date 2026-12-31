extends RefCounted

# Control points in hundreds of metres. Shared points form junctions.
var NAMES = ["Heartland", "Summit Pass", "Cedar Run", "Red Basin", "Dune Rally", "South Pines H3", "Skyline H2", "Frontier H1", "Cedar Link", "Basin Spur", "Pine Valley Road", "Ridge Cut", "Red Ridge Pass", "Cedar Highway Link", "Juniper Lake Road", "Dune Traverse", "Elk circle", "West ramp", "East ramp", "Amber circle", "Valley spur"]
const CIRCUITS = 8
enum Kind { WILD, TRAIL, ROAD, HIGHWAY }
var TYPES = [Kind.TRAIL,Kind.TRAIL,Kind.TRAIL,Kind.ROAD,Kind.TRAIL,Kind.HIGHWAY,Kind.HIGHWAY,Kind.HIGHWAY,Kind.ROAD,Kind.ROAD,Kind.ROAD,Kind.TRAIL,Kind.ROAD,Kind.ROAD,Kind.ROAD,Kind.TRAIL,Kind.ROAD,Kind.ROAD,Kind.ROAD,Kind.ROAD,Kind.ROAD]
const LABELS = ["Free roam","Off-road","Normal road","Highway"]
const COLORS = [Color("bdd1bc"),Color("efbd88"),Color("f5f6ed"),Color("a99bff")]
const STROKES = [1.,1.8,3.,5.]
var WIDTHS := []
var tiers := PackedInt32Array()
const Profiles = preload("res://road_profiles.gd")
var LOOPS = [
	[0,9, -6,7, -9,1, -6,-4, -8,-9, 0,-13, 8,-9, 7,-4, 12,1, 8,7],
	[0,-13, -6,-20, -4,-26, -13,-28, -16,-34, -10,-39, -3,-38, -8,-35, 2,-32, 0,-42, 9,-47, 17,-40, 10,-35, 16,-30, 8,-26, 11,-19],
	[-9,1, -19,3, -23,-5, -30,-3, -34,-9, -42,-7, -49,-14, -44,-22, -46,-30, -38,-36, -29,-27, -30,-19, -23,-21, -16,-34, -18,-15, -8,-9],
	[8,-9, 19,-15, 25,-24, 23,-32, 32,-41, 42,-38, 47,-27, 39,-21, 44,-12, 37,-7, 28,-10, 21,-4, 12,1],
	[12,1, 26,4, 31,12, 39,6, 51,9, 48,18, 41,21, 45,30, 37,38, 28,35, 24,28, 31,24, 25,18, 15,21, 8,7],
	[-6,18, -16,15, -19,3, -28,9, -36,5, -45,12, -43,22, -35,25, -32,36, -20,41, -13,33, -3,35, 6,44, 15,36, 15,21, 7,16, 0,14],
	[-49,-14, -30,-19, -6,-20, 11,-19, 25,-24, 47,-27, 53,-14, 51,9, 31,12, 8,7, -6,7, -28,9, -45,12, -54,1],
	[22,45, 6,44, -14,46, -32,36, -45,26, -54,1, -54,-22, -46,-39, -30,-45, -10,-44, 9,-47, 32,-41, 48,-37, 55,-23, 54,0, 51,9, 50,29, 42,41],
	[-54,-22, -44,-22, -38,-17, -32,-13, -23,-5, -19,3],
	[54,0, 44,-2, 37,-7, 30,-3, 26,4, 21,11, 15,21],
	[-14,46, -13,33, -8,27, 2,26, 7,16, 8,7],
	[-30,-45, -29,-27, -21,-24, -13,-28, -6,-20],
	[11,-19, 14,-22, 21,-24, 21.4,-25.1, 15,-26, 14.6,-27.2, 21,-28.5, 21.6,-29.6, 18,-30.6, 18.5,-32, 21,-32, 23,-32],
	[-46,-39, -42,-37, -38,-36, -36,-32, -38,-27, -44,-22],
	[-35,25, -32,29, -26,31, -20,30, -13,33],
	[31,12, 35,16, 34,23, 37,28, 43,25, 48,18],
	[-23,-5],
	[-54,-22, -53.8,-21, -53.2,-20.5, -52,-21, -50,-22.55, -49,-22.8],
	[54,0, 53.2,1.1, 52,1.3, 50,.3, 48,-1.2],
	[37,-7],
	[0,-13, -5,-15, -12,-14, -17,-11, -23,-5]
]
const ORIGIN = Vector2(6400,5600)
var lines := []
var lengths := []
var mask: Image

var first_backroad := 0

func _init():
	first_backroad=LOOPS.size()
	preload("res://backroads.gd").append_to(self)
	Profiles.configure(self)
	var data := preload("res://world_bake.gd").read("upgrade/","surface")
	var cached := data.size()==6400*5600*4
	mask=Image.create_from_data(6400,5600,false,Image.FORMAT_RGBA8,data) if cached else Image.create(6400,5600,false,Image.FORMAT_RGBA8)
	for id in LOOPS.size():
		var pts := PackedVector2Array()
		var raw: Array=LOOPS[id]
		for i in range(0,raw.size(),2):
			pts.append(Vector2(raw[i],raw[i+1])*100)
		var circle := pts.size()==1
		if circle:
			var hub := pts[0]
			pts.clear()
			for j in 24:
				pts.append(hub+Vector2.from_angle(TAU*j/24.)*25.)
		var line := PackedVector2Array([pts[0]])
		var distances := PackedFloat32Array([0.0])
		var n := pts.size()
		var closed := id<CIRCUITS or circle
		for i in (n if closed else n-1):
			var before := pts[(i+n-1)%n] if closed or i>0 else pts[0]
			var after := pts[(i+2)%n] if closed or i+2<n else pts[-1]
			var steps := ceili(pts[i].distance_to(pts[(i+1)%n])/(12. if id>=first_backroad else (6. if id>=12 else 20.)))
			for j in range(1,steps+1):
				var v := pts[i].cubic_interpolate(pts[(i+1)%n],before,after,float(j)/steps)
				
				distances.append(distances[-1]+line[-1].distance_to(v))
				line.append(v)
		if id==12:
			line=round_hairpins(pts)
		if not circle:
			for hub in [Vector2(-2300,-500),Vector2(3700,-700)]:
				line=bypass(line,hub)
				if id in [20,first_backroad+29] and line[-1].distance_to(hub)<80.:
					line.append(hub+(line[-1]-hub).normalized()*25.)
		distances=PackedFloat32Array([0.])
		for j in range(1,line.size()):
			if not cached and id not in [17,18]: stamp(line[j-1],line[j],id,distances[-1])
			distances.append(distances[-1]+line[j-1].distance_to(line[j]))
		lines.append(line)
		lengths.append(distances)
	# Meet the exact existing splines rather than ending near the shoulder.
	for pair in [[17,8],[18,9]]:
		var ramp: int=pair[0]
		var point: Vector2=lines[ramp][-1]
		var best := INF
		var end := point
		for q in lines[pair[1]]:
			if point.distance_squared_to(q)<best:
				end=q
				best=point.distance_squared_to(q)
		# Let the ramp turn progressively into the receiving lane. Do not
		# stamp the original straight stub into the road texture.
		var path:PackedVector2Array=lines[ramp]
		var target:PackedVector2Array=lines[pair[1]]
		var idx:=target.find(end)
		var cut:=path.size()-1
		while cut>1 and path[cut].distance_to(point)<112.:cut-=1
		path.resize(cut+1)
		var first:=path[cut]
		var approach:=(first-path[cut-1]).normalized()
		var depart:=(target[idx+1]-target[idx-1]).normalized()
		var direction:=1 if approach.dot(depart)>0. else -1
		idx=clampi(idx+direction*16,1,target.size()-2)
		end=target[idx]
		depart=(target[idx+1]-target[idx-1]).normalized()*direction
		var handle:=first.distance_to(end)*.36
		for j in range(1,41):
			path.append(first.bezier_interpolate(first+approach*handle,end-depart*handle,end,j/40.))
		var distances:=PackedFloat32Array([0.])
		for j in range(1,path.size()):
			if not cached:stamp(path[j-1],path[j],ramp,distances[-1])
			distances.append(distances[-1]+path[j-1].distance_to(path[j]))
		lengths[ramp]=distances
	# Clear the paved spokes inside the two roundabout islands.
	for hub in [Vector2(-2300,-500),Vector2(3700,-700)]:
		for x in range(-10,11):
			for y in range(-10,11):
				var q := Vector2(x+.5,y+.5)*2
				if q.length()<20:
					var pixel := Vector2i((hub+ORIGIN+q)*.5)
					mask.set_pixelv(pixel,Color(0,maxf(0,(q.length()-14.5)/17.),.5,0))

	if not cached:preload("res://junctions.gd").fillets(self)

# Distance field in 2 m texels, shared by the shader, traction and vegetation.
# R trail coverage, G pavement coverage, B lateral position, A class + lane dash.
func stamp(a: Vector2,b: Vector2,id: int,start: float):
	var heading := (b-a).normalized()
	var pad := 10 if TYPES[id]==Kind.HIGHWAY else 7
	a=(a+ORIGIN)*.5-Vector2.ONE*.5
	b=(b+ORIGIN)*.5-Vector2.ONE*.5
	var lo := (a.min(b)-Vector2.ONE*pad).floor()
	var hi := (a.max(b)+Vector2.ONE*pad).ceil()
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var q := Vector2(x,y)
			var nearest := Geometry2D.get_closest_point_to_segment(q,a,b)
			var d := q.distance_to(nearest)*2
			var strength: float=(WIDTHS[id]+6-d)/14
			if strength<=0:
				continue
			var c := mask.get_pixel(x,y)
			if TYPES[id]==Kind.TRAIL:
				c.r=maxf(c.r,strength)
			else:
				var coverage: float = (WIDTHS[id]+6.-d)/17.
				var highway: bool = TYPES[id]==Kind.HIGHWAY
				if not highway and c.a>.5 and c.g>=6./17.:
					continue
				if coverage<=c.g and (not highway or c.a>.5 or d>12.):
					continue
				c.g=minf(1.,coverage)
				c.b=.5+heading.cross(q-nearest)/18.
				var along := start+a.distance_to(nearest)*2.
				c.a=.41 if tiers[id]==3 else (.7 if highway else 0.)+.3*(.5+.5*cos(along*TAU/12.))
			mask.set_pixel(x,y,c)

# Circular fillets at the original pass control points. Keep tangent joins
# and 40–52 m centre radii through the switchbacks.
func round_hairpins(pts: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array([pts[0]])
	for i in range(1,pts.size()-1):
		var a := pts[i]-pts[i-1]
		var b := pts[i+1]-pts[i]
		var turn := a.angle_to(b)
		if absf(turn)<.001: continue
		var ratio := tan(absf(turn)*.5)
		var radius := minf(52.,.49*minf(a.length(),b.length())/ratio)
		var start := pts[i]-a.normalized()*radius*ratio
		straight(result,start)
		var center := start+a.normalized().rotated(signf(turn)*PI*.5)*radius
		var steps := ceili(absf(turn)*radius/4.)
		for j in range(1,steps+1):
			result.append(center+(start-center).rotated(turn*j/steps))
	straight(result,pts[-1])
	return result

func straight(path: PackedVector2Array,end: Vector2):
	var start := path[-1]
	var count := ceili(start.distance_to(end)/5.)
	for j in range(1,count+1):
		path.append(start.lerp(end,float(j)/count))

func bypass(line: PackedVector2Array,hub: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	var inside := false
	for v in line:
		if v.distance_to(hub)<52.:
			inside=true
			continue
		if inside and result.size()>0:
			var start := (result[-1]-hub).angle()
			var sweep := angle_difference(start,(v-hub).angle())
			# Use tangent cubic entries and exits around the existing 25 m island.
			var bend:=signf(sweep)*minf(.89,absf(sweep)*.47)
			var first:=result[-1]
			var entry:=hub+Vector2.from_angle(start+bend)*25.
			var exit:=hub+Vector2.from_angle(start+sweep-bend)*25.
			var entry_tangent:=(entry-hub).normalized().rotated(signf(sweep)*PI*.5)
			var exit_tangent:=(exit-hub).normalized().rotated(signf(sweep)*PI*.5)
			var u:=(first-result[-2]).normalized()
			var head:=first+u*first.distance_to(entry)*.44
			for j in range(1,13):
				result.append(first.bezier_interpolate(head,entry-entry_tangent*12.,entry,j/12.))
			var arc:=sweep-2.*bend
			var steps:=maxi(1,ceili(absf(arc)*7.))
			for j in range(1,steps+1):
				result.append(hub+Vector2.from_angle(start+bend+arc*j/steps)*25.)
			var tail:=v+(hub-v).normalized()*v.distance_to(exit)*.44
			for j in range(1,12):
				result.append(exit.bezier_interpolate(exit+exit_tangent*12.,tail,v,j/12.))
		inside=false
		result.append(v)
	return result

func at(p: Vector2) -> Color:
	var q := (p+ORIGIN)*.5
	return mask.get_pixel(clampi(int(q.x),0,6399),clampi(int(q.y),0,5599))

func urban(p: Vector2) -> bool:
	var c := at(p)
	return c.g>=6./17. and c.a>.35 and c.a<.5

func kind(p: Vector2) -> int:
	var c := at(p)
	if c.g>=6./17.:
		return Kind.HIGHWAY if c.a>.5 else Kind.ROAD
	return Kind.TRAIL if c.r>=6./14. else Kind.WILD

func sample(id: int,t: float) -> Vector2:
	var dist: PackedFloat32Array=lengths[id]
	var s := (fposmod(t,1.0) if id<CIRCUITS or id in [16,19] else clampf(t,0,1))*dist[-1]
	var i := maxi(1,dist.bsearch(s))
	return lines[id][i-1].lerp(lines[id][i],inverse_lerp(dist[i-1],dist[i],s))
