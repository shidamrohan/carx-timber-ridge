extends Node3D

var land := preload("res://upgrade/terrain.gd").new()
var truck := preload("res://truck.gd").new()
var hud := preload("res://upgrade/hud.gd").new()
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

const SURFACES = ["Asphalt","Gravel","Sand","Mud","Grass","Cobblestone"]
const Profile = preload("res://road_profiles.gd")
const DRY = [Profile.DRY[2],Profile.DRY[4],.56,.49,.64,Profile.DRY[3]]
const WET = [Profile.WET[2],Profile.WET[4],.63,.32,.4,Profile.WET[3]]
var rain := false
var air := 0.
var vertical := 0.
var cooldown := 0.
var info := Label.new()
var dust := CPUParticles3D.new()
var lamps := []
var gps := preload("res://navigation.gd").new()
var atlas := preload("res://upgrade/atlas.gd").new()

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
	info.position=Vector2(22,19)
	info.add_theme_font_size_override("font_size",16)
	info.add_theme_constant_override("outline_size",5)
	add_child(info)
	add_child(atlas)
	add_child(dust)
	dust.amount=420
	dust.lifetime=2.1
	dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(26,2,26)
	dust.direction=Vector3.RIGHT
	dust.gravity=Vector3.ZERO
	dust.spread=9
	dust.initial_velocity_min=5.
	dust.initial_velocity_max=10.
	var sand := BoxMesh.new()
	sand.size=Vector3(.33,.018,.024)
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color=Color("edc481")
	sand.material=sand_mat
	dust.mesh=sand
	dust.emitting=false
	for i in 4:
		var light := OmniLight3D.new()
		light.light_color=Color("ffe6ab")
		light.omni_range=16.
		light.light_energy=4.
		add_child(light)
		lamps.append(light)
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
	vertical=0
	air=0
	cooldown=0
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
			KEY_T:
				rain=not rain
				daylight.weather(rain)
				land.mat.set_shader_parameter("rain",float(rain))
			KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6: visit(event.keycode-KEY_F1)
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

func visit(i: int):
	var ids := [12,13,14,15,3,6]
	var id: int=ids[i]
	var t: float=[.89,.30,.36,.17,.69,.5][i]
	p=land.roads.sample(id,t)
	heading=(land.roads.sample(id,t+.002)-p).angle()
	velocity=Vector2.ZERO
	vertical=0
	air=0
	gps.clear()
	land.stream(p,true)
	Flyover.update(self,true)
	align_car(0,0)
	camera_follow(1)
	atmosphere()
	hud.queue_redraw()

func material_at(q: Vector2) -> int:
	if land.stations.reserved(q): return 0
	var kind := land.roads.kind(q)
	if kind==2 and land.roads.urban(q): return 5
	if kind>=2: return 0
	if land.wet(q) or absf(q.y-land.channel(q.x))<85: return 3
	if q.x>2650: return 2
	if kind==0 and land.roads.at(q).r>=(6.-Profile.SOFT_EDGE)/14.: return 1
	if kind==1: return 1
	return 4

func atmosphere():
	var forest := land.in_jungle(p,absf(p.y-land.channel(p.x)))
	var sandy := p.x>2750 and not forest
	dust.emitting=sandy and not rain
	dust.position=truck.position+Vector3.UP*2
	cam.environment.fog_density=lerpf(cam.environment.fog_density,.004 if rain else (.0023 if forest or sandy else .0011),.035)
	cam.environment.fog_light_color=Color("a1b1c1") if rain else (Color("dfbd92") if sandy else Color("aecad0"))
	info.text="%s  /  %s     T   Weather     F1–F6   Explore     F7   H4"%[SURFACES[material_at(p)],"Wet" if rain else "Dry"]
	var n := 0
	for pos in land.props.lamps:
		if truck.position.distance_squared_to(pos)<900 and n<4:
			lamps[n].position=pos
			lamps[n].visible=true
			n+=1
	for i in range(n,4):
		lamps[i].visible=false

func held(a: Key,b: Key):
	return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))

# Keep generation to one tile per rendered frame even during physics catch-up.
func _process(_dt):
	if map_open: return
	land.stream(p)
	roadside.update(p)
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
	var traction: float=(WET if rain else DRY)[material_at(p)]
	atmosphere()
	heading+=steer*sqrt(traction)*clampf(speed/6,-1,1)*dt*(1.7 if brake else 1.22)/(1+abs(speed)*.019)
	var f := Vector2.from_angle(heading)
	var lateral := f.orthogonal()
	var slope := (road_point(p+f).y-road_point(p-f).y)*.5
	var power := 24. if throttle*speed<0 else float(POWER[surface])
	var drive := maxf(power*traction,(1.-smoothstep(3.,10.,absf(speed)))*9.2)
	speed+=dt*(throttle*drive-9.8*slope-(.001 if surface==3 else DRAG[surface])*speed*abs(speed))
	var crossing := land.wet(p)
	spray.emitting=crossing and absf(speed)>2
	if crossing:
		speed*=exp(-dt*.82)
	speed=move_toward(speed,0,dt*(13*traction if brake else (2.5 if throttle==0 else .65)))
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
	cooldown=maxf(0.,cooldown-dt)
	if cooldown<=0 and absf(speed)>9:
		for lip in land.jumps:
			if p.distance_to(lip)<7:
				vertical=minf(6.,absf(speed)*.23)
				cooldown=1.5
	vertical-=dt*12.
	air=maxf(0,air+vertical*dt)
	if air<=0: vertical=0.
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
	truck.transform=Transform3D(Basis.looking_at(ahead,up),road_point(p)+Vector3.UP*air)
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
