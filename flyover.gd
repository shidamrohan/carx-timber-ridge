extends RefCounted

const HUB = Vector2(-350,50)

const ORCHARD=Vector2(-1575,50)

static func nearest(q:Vector2)->Vector2:
	return ORCHARD if q.x< -962.5 else HUB

static func lift(q: Vector2) -> float:
	return 7.2*(1.-smoothstep(17.,88.,absf(q.y-HUB.y)))

static func update(game,spawn: bool):
	var d: Vector2=game.p-nearest(game.p)
	if spawn or absf(d.y)>=86.:
		game.on_deck=absf(d.x)<7.1 and absf(d.y)<96. and (absf(d.y)>15 or absf(sin(game.heading))>.7)
	if game.on_deck and absf(d.x)>6.:
		game.p.x=nearest(game.p).x+signf(d.x)*6.
		game.velocity.x=0.
	if not game.on_deck and absf(d.x)<8. and absf(d.y)>16 and absf(d.y)<86:
		game.p.x=nearest(game.p).x+signf(d.x if d.x!=0 else 1.)*8.
		game.velocity.x=0.

static func build(land):
	for hub in [HUB,ORCHARD]:build_span(land,hub)

static func build_span(land,hub:Vector2):
	var deck := []
	var rails := []
	var stripe := []
	var gold := []
	for z in range(-88,88,4):
		var a := hub+Vector2(0,z)
		var b := a+Vector2(0,4)
		var u: Vector3=land.point(a)+Vector3.UP*lift(a)
		var v: Vector3=land.point(b)+Vector3.UP*lift(b)
		var mid := (u+v)*.5
		var basis := Basis.looking_at(v-u)
		var length := v.distance_to(u)+.04
		deck.append(Transform3D(basis.scaled_local(Vector3(14.4,.84,length)),mid-Vector3.UP*.39))
		if absi(z)>18 and z%32==0:
			rails.append(Transform3D(Basis.from_scale(Vector3(10,8,1.7)),mid-Vector3.UP*4.5))
		for side in [-1.,1.]:
			rails.append(Transform3D(basis.scaled_local(Vector3(.54,.64,length)),mid+Vector3.RIGHT*side*5.8-Vector3.UP*1.08))
			if z%12==0:
				gold.append(Transform3D(basis.scaled_local(Vector3(.12,.17,.18)),mid+Vector3.RIGHT*side*6.82+Vector3.UP*.71))
			rails.append(Transform3D(basis.scaled_local(Vector3(.3,.88,length)),mid+Vector3.RIGHT*side*7.+Vector3.UP*.46))
			stripe.append(Transform3D(basis.scaled_local(Vector3(.15,.025,length)),mid+Vector3.RIGHT*side*4.+Vector3.UP*.055))
		if z%12==0: gold.append(Transform3D(basis.scaled_local(Vector3(.16,.025,3.8)),mid+Vector3.UP*.055))
	for group in [[deck,"39393c"],[rails,"94928a"],[stripe,"f6f5eb"],[gold,"f3ae38"]]:
		land.batch(land,BoxMesh.new(),Color(group[1]),group[0],1400.)
