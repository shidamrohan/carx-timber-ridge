extends Node3D

var land := preload("res://terrain.gd").new()
var truck := preload("res://truck.gd").new()
var hud := preload("res://hud.gd").new()
var cam := Camera3D.new()
var p := Vector2.ZERO
var velocity := Vector2.ZERO
var heading := 0.0
var close_view := false
var boom := Vector3.ZERO
var spray := CPUParticles3D.new()
# Free roam, trail, local asphalt, expressway.
const POWER = [7.2,9.5,12.,15.]
const GRIP = [5.,8.,12.,15.]
const DRAG = [.012,.009,.0075,.0045]
var map_open := false
var on_deck := false
const Flyover = preload("res://flyover.gd")

func road_point(q: Vector2) -> Vector3:
	return land.point(q)+Vector3.UP*(Flyover.lift(q) if on_deck else 0.)

var gps := preload("res://navigation.gd").new()
var atlas := preload("res://atlas.gd").new()

var blur := preload("res://speed_blur.gd").new()
var fuel_index := 0
var roadside := preload("res://roadside.gd").new()
var daylight := preload("res://daylight.gd").new()

func _ready():
	daylight.install(self)
	add_child(land)
	daylight.horizon(land)
	Flyover.build(land)
	roadside.install(land)
	add_child(truck)
	truck.add_child(spray)
	spray.position=Vector3(0,.42,.6)
	spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents=Vector3(1.45,.04,1.65)
	spray.amount=350
	spray.lifetime=.48
	spray.direction=Vector3(0,1,.8)
	spray.spread=55
	spray.initial_velocity_min=1.8
	spray.initial_velocity_max=5.7
	spray.gravity=Vector3.DOWN*13
	spray.scale_amount_min=.035
	spray.scale_amount_max=.16
	spray.mesh=BoxMesh.new()
	var drops := StandardMaterial3D.new()
	drops.albedo_color=Color("a2dfec")
	spray.mesh.material=drops
	spray.emitting=false
	gps.build(land.roads.lines)
	add_child(blur)
	add_child(hud)
	add_child(atlas)
	atlas.hide()
	select_route(0)

func select_route(id: int):
	var start: Vector2=land.roads.lines[id][0]
	var forward: Vector2=(land.roads.lines[id][1]-start).normalized()
	teleport(start,forward,land.roads.TYPES[id])

func reset_car():
	travel(p,false)

func travel(destination: Vector2,clear_gps:=true):
	var nearest := INF
	var spot := p
	var forward := Vector2.from_angle(heading)
	var kind := 0
	for id in land.roads.lines.size():
		var line: PackedVector2Array=land.roads.lines[id]
		for i in range(1,line.size()):
			var q := Geometry2D.get_closest_point_to_segment(destination,line[i-1],line[i])
			var d := q.distance_squared_to(destination)
			if d>=nearest or land.wet(q) or line[i]==line[i-1]:
				continue
			nearest=d
			spot=q
			forward=(line[i]-line[i-1]).normalized()
			kind=land.roads.TYPES[id]
	if not clear_gps and forward.dot(Vector2.from_angle(heading))<0:
		forward=-forward
	teleport(spot,forward,kind,clear_gps)

func teleport(spot: Vector2,forward: Vector2,kind: int,clear_gps:=true):
	map_open=false
	atlas.hide()
	atlas.cancel_drag()
	if clear_gps:
		gps.clear()
	p=spot
	if kind>=2:
		p-=forward.orthogonal()*(2.5 if kind==3 else 2.)
	land.stream(p,true)
	if land.collision(p)!=Vector2.ZERO or land.wet(p):
		p=spot
	heading=forward.angle()
	velocity=Vector2.ZERO
	spray.emitting=false
	Flyover.update(self,true)
	align_car(0,0)
	camera_follow(1)
	truck.reset_physics_interpolation()
	cam.reset_physics_interpolation()
	hud.queue_redraw()

func _unhandled_key_input(event: InputEvent):
	if event.pressed and not event.echo:
		if event.keycode==KEY_F8 and not map_open:
			for span in land.crossings.spans:
				var id: int=span[0]
				if land.roads.TYPES[id]!=2: continue
				var length: float=land.roads.lengths[id][-1]
				var entry: float=maxf(0.,span[1]-22.)
				var start := land.roads.sample(id,entry/length)
				var ahead := land.roads.sample(id,(entry+4.)/length)
				teleport(start,(ahead-start).normalized(),2)
				break
			return
		if event.keycode==KEY_F7 and not map_open:
			teleport(Vector2(-3950,50),Vector2.RIGHT,3)
			return
		if event.keycode==KEY_M or (map_open and event.keycode==KEY_ESCAPE):
			map_open=not map_open
			if map_open: atlas.open_map()
			atlas.visible=map_open
			atlas.cancel_drag()
			atlas.queue_redraw()
			hud.queue_redraw()
			return
		if map_open:
			atlas.key(event.keycode)
			atlas.queue_redraw()
			return
		match event.keycode:
			KEY_B: blur.enabled=not blur.enabled
			KEY_F9:
				if land.stations.starts.is_empty(): return
				var stop: Array=land.stations.starts[fuel_index]
				teleport(stop[0],stop[1],0)
				fuel_index=(fuel_index+1)%land.stations.starts.size()
			KEY_L: daylight.headlights.visible=not daylight.headlights.visible
			KEY_H: hud.help=not hud.help
			KEY_R: reset_car()
			KEY_C: close_view=not close_view
			KEY_ESCAPE: get_tree().quit()

func held(a: Key,b: Key):
	return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))

# Keep generation to one tile per rendered frame even during physics catch-up.
func _process(_dt):
	if map_open: return
	land.stream(p)
	roadside.update(p)
	cam.environment.fog_density=lerpf(cam.environment.fog_density,.00125,.06)
	if land.tiles.size()<49:
		var haze := .005*(1.-smoothstep(9.,49.,land.tiles.size()))
		cam.environment.fog_density=maxf(cam.environment.fog_density,haze)

func _physics_process(dt):
	if map_open:
		return
	gps.update(p,dt)
	var throttle: float=held(KEY_W,KEY_UP)-held(KEY_S,KEY_DOWN)
	var steer: float=held(KEY_D,KEY_RIGHT)-held(KEY_A,KEY_LEFT)
	var brake := Input.is_physical_key_pressed(KEY_SPACE)
	var speed := velocity.dot(Vector2.from_angle(heading))
	var surface := 2 if on_deck or land.stations.reserved(p) else land.roads.kind(p)
	var traction: float=land.roads.Profiles.DRY[3] if surface==2 and land.roads.urban(p) else (land.roads.Profiles.DRY[4] if surface==1 else 1.)
	heading+=steer*clampf(speed/6,-1,1)*dt*(1.7 if brake else 1.22)/(1+abs(speed)*.019)
	var f := Vector2.from_angle(heading)
	var lateral := f.orthogonal()
	var slope := (road_point(p+f).y-road_point(p-f).y)*.5
	var power := 24. if throttle*speed<0 else float(POWER[surface])
	speed+=dt*(throttle*power-9.8*slope-(.001 if surface==3 else DRAG[surface])*speed*abs(speed))
	var crossing := land.wet(p)
	spray.emitting=crossing and absf(speed)>2
	if crossing:
		speed*=exp(-dt*.82)
	speed=move_toward(speed,0,dt*(13 if brake else (2.5 if throttle==0 else .65)))
	speed=clampf(speed,-12,119)
	velocity=f*speed+lateral*velocity.dot(lateral)*exp(-dt*(1.5 if brake else float(GRIP[surface])*traction))
	p+=velocity*dt
	Flyover.update(self,false)
	if velocity.length_squared()>1.: hud.discovery.visit(self,hud.sectors,hud.CELL)
	for offset in [-1.13,0,1.13]:
		var push := land.collision(p+f*offset)
		if push!=Vector2.ZERO:
			p+=push
			velocity=velocity.bounce(push.normalized())*.19
	if p.abs().x>land.LIMIT.x or p.abs().y>land.LIMIT.y:
		p=p.clamp(-land.LIMIT,land.LIMIT)
		velocity=Vector2.ZERO
	align_car(speed*dt,steer)
	camera_follow(1-exp(-7*dt))
	hud.queue_redraw()

func align_car(distance: float,steer: float):
	var f := Vector2.from_angle(heading)
	var car := Vector4(p.x,p.y,f.x,f.y)
	land.mat.set_shader_parameter("chassis",car)
	land.forest.meadow.surface_get_material(0).set_shader_parameter("vehicle",car)
	land.forest.scrub.surface_get_material(0).set_shader_parameter("vehicle",car)
	land.forest.flowers.surface_get_material(0).set_shader_parameter("vehicle",car)
	land.forest.leaves.set_shader_parameter("vehicle",car)
	var side := -f.orthogonal()
	var ahead := (road_point(p+f*1.39)-road_point(p-f*1.39)).normalized()
	var right := road_point(p+side)-road_point(p-side)
	var up := right.cross(ahead).normalized()
	truck.transform=Transform3D(Basis.looking_at(ahead,up),road_point(p))
	truck.spin-=distance/.51
	for wheel in truck.wheels:
		var wp: Vector3=wheel.global_position
		wheel.position.y+=clampf(road_point(Vector2(wp.x,wp.z)).y+.51-wp.y,-.1,.1)
		wheel.position.y=clampf(wheel.position.y,.34,.69)
		wheel.rotation=Vector3(truck.spin,-steer*.4 if wheel.position.z<0 else 0,0)

func camera_follow(weight: float):
	var back := truck.basis.z
	var rush := clampf(velocity.length()/55.,0.,1.)
	var distance := 4.95 if close_view else 7.22
	var height := 2.55 if close_view else 3.26
	# Smooth the boom independently of translation so the view stays close at speed.
	boom=boom.lerp(back*distance+Vector3.UP*height,weight)
	cam.position=truck.position+boom
	cam.position.y=maxf(cam.position.y,land.ground(Vector2(cam.position.x,cam.position.z))+1.15)
	cam.fov=lerpf(cam.fov,64.+rush*6.,weight)
	cam.look_at(truck.position+Vector3.UP*1.42-back*2.45)
