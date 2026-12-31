# Keep baked height data immutable. Driving and rendering use the same relief.
extends RefCounted
var sand_cache:={}
func dunes(land,x:float,z:float,index:int)->float:
	if sand_cache.has(index):return sand_cache[index]
	var p:=Vector2(x,z)
	var weight:=smoothstep(2550.,3450.,x)*smoothstep(110.,330.,absf(z-land.channel(x)))
	if "props" in land and land.clear_zone(p):weight=0.
	for lot in land.stations.lots:
		weight*=smoothstep(56.,98.,p.distance_to(Vector2(lot.x,lot.y)))
	for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		var m:Color=land.roads.at(p+offset*14.)
		if maxf(m.r,m.g)>.001:
			weight=0.
			break
	var phase:=.026*x+.013*z+1.95*sin(z*.012)+.65*sin(x*.009-z*.021)
	var crest:=sin(phase+.55*sin(phase))
	var height:=weight*(4.2*crest+1.14*sin(phase*2.7+.7*cos(z*.043)))
	sand_cache[index]=height
	return height
