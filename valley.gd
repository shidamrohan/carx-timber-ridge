extends Node3D

var land := preload("res://terrain.gd").new()
var truck := preload("res://truck.gd").new()
var hud := preload("res://hud.gd").new()
var cam := Camera3D.new()
var p := Vector2.ZERO
var velocity := Vector2.ZERO
var heading := 0.0
var close_view := false
var views := preload("res://drive_camera.gd").new()
var spray := CPUParticles3D.new()
var climate:=preload('res://climate.gd').new()
var motor_audio:=preload("res://vehicle_audio/mixer.gd").new()
var traffic:=preload('res://traffic.gd').new()
var controls:=preload("res://driver_input.gd").new()
var drive := preload("res://evo_drive.gd").new()
var rain:=false
var map_open := false
var on_deck := false
var relief:=preload("res://trail_relief.gd").new()
const Flyover = preload("res://flyover.gd")

func road_point(q: Vector2) -> Vector3:
	return land.point(q)+Vector3.UP*(Flyover.lift(q) if on_deck else relief.height(q))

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
	relief.setup(land)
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
	add_child(motor_audio)
	climate.install(self)
	add_child(traffic)
	add_child(preload("res://drive_ui.gd").new())
	add_child(preload("res://dry_weather.gd").new())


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
	drive.reset()
	align_car(0,0)
	truck.animate(0,0,false,daylight.headlights.visible)
	camera_follow(1)
	truck.reset_physics_interpolation()
	cam.reset_physics_interpolation()
	hud.queue_redraw()

func _exit_tree():
	views.release()

func _unhandled_input(event:InputEvent):
	if not map_open:views.mouse(event)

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
			views.release()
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
		if drive.configure(event.keycode):return
		match event.keycode:
			KEY_I:motor_audio.toggle()
			KEY_G: drive.automatic=not drive.automatic
			KEY_Q,KEY_E:
				if not drive.automatic: drive.change(1 if event.keycode==KEY_E else -1,velocity.length())
			KEY_F9:
				if land.stations.starts.is_empty(): return
				var stop: Array=land.stations.starts[fuel_index]
				teleport(stop[0],stop[1],0)
				fuel_index=(fuel_index+1)%land.stations.starts.size()
			KEY_L,KEY_T,KEY_Y,KEY_U:climate.change(self,event.keycode)
			KEY_H: hud.help=not hud.help
			KEY_R: reset_car()
			KEY_C: views.cycle(self)
			KEY_ESCAPE: get_tree().change_scene_to_file("res://modes.tscn")

func held(a: Key):
	return float(preload("res://preferences.gd").held(a))

# Keep generation to one tile per rendered frame even during physics catch-up.
func _process(_dt):
	if map_open: return
	land.stream(p,false,velocity)
	roadside.update(p,climate.darkness,climate.intensity)
	relief.stream(p)
	if land.tiles.size()<49:
		var haze := .005*(1.-smoothstep(9.,49.,land.tiles.size()))
		cam.environment.fog_density=maxf(cam.environment.fog_density,haze)

func wheel_grip(q:Vector2)->float:
	var wet:=climate.wetness
	if on_deck or land.stations.reserved(q):return 1.-.22*wet
	var kind:=land.roads.kind(q)
	if kind>=2:return .88-.24*wet if kind==2 and land.roads.urban(q) else 1.-.22*wet
	if land.wet(q):return .44
	return .74-.15*wet if kind==1 else (.56+.07*wet if q.x>2650. else .64-.19*wet)

func _physics_process(dt):
	if map_open:
		return
	climate.advance(self,dt)
	gps.update(p,dt)
	controls.sample(self)
	var throttle:=controls.pedal
	var steer:=controls.steer
	var brake:=controls.hand
	var surface := 2 if on_deck or land.stations.reserved(p) else land.roads.kind(p)
	var traction:=wheel_grip(p)
	drive.surface=0 if surface>=2 else (1 if surface==1 else (2 if p.x>2650. else 4))
	var f := Vector2.from_angle(heading)
	var slope := (road_point(p+f).y-road_point(p-f).y)*.5
	var crossing := not on_deck and land.wet(p)
	spray.emitting=crossing and velocity.length()>2. and drive.air<.05
	drive.sample_grip(p,heading,traction,wheel_grip)
	velocity=drive.step(dt,velocity,heading,throttle,steer,brake,traction,surface<2,slope,crossing,drive.air>.025)
	heading+=drive.yaw*dt
	f=Vector2.from_angle(heading)
	# Sweep the three body samples in short increments to catch narrow posts at speed.
	var steps:=maxi(1,ceili(velocity.length()*dt/.75))
	for step in steps:
		p+=velocity*(dt/steps)
		Flyover.update(self,false)
		for offset in [-1.13,0.,1.13]:
			var push:=land.collision(p+f*offset)
			var relative:=Vector2.ZERO
			if push.is_zero_approx():
				push=traffic.contact(p+f*offset)
				relative=traffic.obstacle_velocity
			if push!=Vector2.ZERO:
				p+=push
				velocity=relative+drive.impact(velocity-relative,push,heading,offset)
	if velocity.length_squared()>1.:hud.discovery.visit(self,hud.sectors,hud.CELL)
	if p.abs().x>land.LIMIT.x or p.abs().y>land.LIMIT.y:
		p=p.clamp(-land.LIMIT,land.LIMIT)
		velocity=Vector2.ZERO
	drive.elevation(dt,road_point(p).y)
	align_car(drive.travel,drive.steer)
	truck.animate(velocity.dot(f),drive.steer,drive.braking,daylight.headlights.visible,drive.rpm)
	camera_follow(1-exp(-7*dt))
	hud.gauges.update(velocity.length()*3.6,drive,dt)
	hud.queue_redraw()

func align_car(_distance: float,_steer: float):
	var f := Vector2.from_angle(heading)
	var car := Vector4(p.x,p.y,f.x,f.y)
	land.mat.set_shader_parameter("chassis",car)
	land.forest.meadow.surface_get_material(0).set_shader_parameter("vehicle",car)
	land.forest.scrub.surface_get_material(0).set_shader_parameter("vehicle",car)
	land.forest.flowers.surface_get_material(0).set_shader_parameter("vehicle",car)
	land.forest.leaves.set_shader_parameter("vehicle",car)
	var side := -f.orthogonal()
	var ahead := (road_point(p+f*truck.AXLE)-road_point(p-f*truck.AXLE)).normalized()
	var right := road_point(p+side)-road_point(p-side)
	var up := right.cross(ahead).normalized()
	drive.pose(truck,road_point(p),Basis.looking_at(ahead,up),road_point)

func camera_follow(weight: float):
	views.update(self,weight)
