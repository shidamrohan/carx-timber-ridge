extends RefCounted

# Stock roads are analytic height fields, including the active bridge deck.
# A vertical ray intersects those exactly at sample(x,z). Layer 8 optionally
# adds physical driving surfaces above them, without hitting scenery or cars.
const TRAVEL_DOWN:=.119
const TRAVEL_UP:=.105
const MOUNT:=.18
const ROAD_LAYER:=1 << 7
var query:=PhysicsRayQueryParameters3D.new()
var contact:=[true,true,true,true]
var distance:=[0.,0.,0.,0.]

func _init():
	query.collision_mask=ROAD_LAYER

func cast(i:int,hub:Vector3,radius:float,up_y:float,sample:Callable,space:PhysicsDirectSpaceState3D)->float:
	var axis:=maxf(.55,up_y)
	var top:=hub+Vector3.UP*MOUNT
	var reach:=MOUNT+radius+TRAVEL_DOWN*axis
	var surface:Vector3=sample.call(Vector2(hub.x,hub.z))
	var depth:=top.y-surface.y
	if space:
		query.from=top
		query.to=top-Vector3.UP*reach
		var hit:=space.intersect_ray(query)
		if not hit.is_empty() and hit.normal.y>.35:
			depth=minf(depth,top.y-hit.position.y)
	distance[i]=depth
	contact[i]=depth>=0. and depth<=reach
	if not contact[i]:return -TRAVEL_DOWN
	return clampf((MOUNT+radius-depth)/axis,-TRAVEL_DOWN,TRAVEL_UP)
