extends Node3D
@export var mission:=false
var elapsed:=0.
var top_speed:=0.
var started:=false
var result:=""
var land:=preload("res://highway/route.gd").new()
var truck:=preload("res://truck.gd").new()
var daylight:=preload("res://daylight.gd").new()
var climate:=preload('res://climate.gd').new()
var motor_audio:=preload("res://vehicle_audio/mixer.gd").new()
var traffic:=preload('res://traffic.gd').new()
var controls:=preload("res://driver_input.gd").new()
var drive:=preload("res://evo_drive.gd").new()
var views:=preload("res://drive_camera.gd").new()
var cam:=Camera3D.new()
var hud:=preload("res://highway/instruments.gd").new()
var evening:=preload('res://highway/storm.gd').new()
var flakes:=CPUParticles3D.new()
var map_open:=false
var close_view:=false
var p:=Vector2.ZERO
var heading:=-PI/2
var velocity:=Vector2.ZERO
var fuel:=1.
var distance:=0.
var at_pump:=false
var filling:=false
var can_park:=false
var visiting:Node3D
var foot:=Vector2.ZERO
var yaw:=0.
var pitch:=0.
var previous_lights:=false
var previous_mouse:=Input.MOUSE_MODE_VISIBLE
var season:=0
var weather:="Clear"
var forward_sign:=1

func _ready():
	land.mission=mission
	land.seed_id=randi_range(1,999999)
	daylight.install(self)
	add_child(land)
	add_child(truck)
	add_child(preload("res://speed_blur.gd").new())
	# Recapture the tone-mapped frame after speed blur, before drawing any UI.
	var copy:=BackBufferCopy.new()
	copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var grade:=ColorRect.new()
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://highway/grade.gdshader")
	grade.material=mat
	add_child(grade)
	add_child(hud)
	add_child(evening)
	add_child(flakes)
	flakes.emitting=false
	flakes.amount=1250
	flakes.lifetime=1.8
	flakes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents=Vector3(14,6,26)
	flakes.direction=Vector3.DOWN
	flakes.spread=7.
	flakes.gravity=Vector3(.24,-1,0)
	flakes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drop:=BoxMesh.new()
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(.84,.92,1,.58)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material=material
	flakes.mesh=drop
	land.stream(0,true,true)
	update_weather(0.)
	recover()
	add_child(motor_audio)
	climate.install(self)
	add_child(traffic)
	add_child(preload("res://drive_ui.gd").new())


func station_ahead()->float:
	var s:=land.base-p.y
	var d:=forward_sign*(land.station_s(s)-s)
	return d if d>=-25. else d+land.INTERVAL

func recover():
	var s:=land.base-p.y
	p.x=land.axis(s).x+6.*forward_sign
	var dir:=Vector2(land.axis(s+1).x-land.axis(s-1).x,-2)*forward_sign
	heading=dir.angle()
	drive.reset()
	velocity=Vector2.ZERO
	align_vehicle()
	views.place(self,1.,0,false,false)
	truck.reset_physics_interpolation()

func _unhandled_key_input(event:InputEvent):
	if not event.pressed or event.echo:return
	if mission and event.keycode==KEY_R:
		restart()
		return
	if result!="":
		if event.keycode==KEY_ESCAPE:get_tree().change_scene_to_file("res://modes.tscn")
		return
	if visiting:
		if event.keycode in [KEY_P,KEY_ESCAPE]:return_to_car()
		return
	if drive.configure(event.keycode):return
	match event.keycode:
		KEY_P:
			if not mission:park()
		KEY_BACKSPACE:recover()
		KEY_ESCAPE:get_tree().change_scene_to_file("res://modes.tscn")
		KEY_R:recover()
		KEY_H:hud.help=not hud.help
		KEY_C:views.cycle(self)
		KEY_L,KEY_T,KEY_Y,KEY_U:climate.change(self,event.keycode)
		KEY_I:motor_audio.toggle()
		KEY_G:drive.automatic=not drive.automatic
		KEY_Q,KEY_E:
			if not drive.automatic:drive.change(1 if event.keycode==KEY_E else -1,velocity.length())

func held(key:Key)->float:
	return float(preload("res://preferences.gd").held(key))

func update_weather(s:float):
	season=land.climate(s)
	var blend:=smoothstep(0.,230.,fposmod(s+300.,2048.))
	var previous:=posmod(season-1,4)
	land.snow=lerpf(float(previous==3),float(season==3),blend)
	land.seasonal=lerpf(float(previous==2),float(season==2),blend)
	land.rain=climate.intensity*(1.-land.snow)
	var snowing:=land.snow>.35
	var storm:=land.rain
	land.road.set_shader_parameter("rainfall",storm)
	weather="Snow" if snowing else ("Storm" if climate.storm and storm>.5 else ("Rain" if storm>.08 else "Clear"))
	land.road.set_shader_parameter("snow",land.snow)
	land.road.set_shader_parameter("wet",climate.wetness*(1.-land.snow))
	land.road.set_shader_parameter("autumn",land.seasonal)
	land.forest.leaves.set_shader_parameter("fall_tint",land.seasonal)
	land.forest.leaves.set_shader_parameter("snow_cover",land.snow)
	truck.body_paint.set_shader_parameter("wetness",storm)
	land.forest.stone.surface_get_material(0).set_shader_parameter("wetness",storm)
	land.forest.cliff_mesh.material.set_shader_parameter("wetness",storm)
	flakes.visible=not land.covered(s)
	flakes.emitting=snowing and not land.covered(s)
	if flakes.emitting:
		flakes.position=truck.position+Vector3.UP*(6. if snowing else 10.)+Vector3(velocity.x,0,velocity.y)*.16
		flakes.mesh.size=Vector3.ONE*.038 if snowing else Vector3(.009,.24,.009)
		flakes.initial_velocity_min=2. if snowing else 12.
		flakes.initial_velocity_max=3. if snowing else 16.

func park():
	if velocity.length()>.6 or drive.overturned or drive.air>.025:return
	var s:=land.base-p.y
	var stop=land.stations.get(floori(land.station_s(s)/land.LENGTH))
	if not stop or not stop.in_bay(truck.position):return
	visiting=stop
	motor_audio.ignition(false)
	velocity=Vector2.ZERO
	drive.reset()
	truck.animate(0.,0.,false,false,0.)
	previous_lights=daylight.headlights.visible
	daylight.headlights.hide()
	foot=Vector2(stop.to_local(truck.position).x,-9.65)
	yaw=atan2(foot.x,1.8)
	pitch=0.
	views.release()
	previous_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	flakes.visible=false
	evening.update(self,Vector4.ZERO)
	walk(0.)
	cam.reset_physics_interpolation()

func _exit_tree():
	views.release()
	if visiting:Input.mouse_mode=previous_mouse

func return_to_car():
	visiting=null
	motor_audio.ignition(true)
	daylight.headlights.visible=previous_lights
	Input.mouse_mode=previous_mouse
	update_weather(land.base-p.y)
	align_vehicle()
	views.place(self,1.,0,false,false)
	cam.reset_physics_interpolation()
	hud.queue_redraw()

func _unhandled_input(event:InputEvent):
	if not visiting and result=="":views.mouse(event)
	if visiting and event is InputEventMouseMotion:
		yaw-=event.relative.x*.0025
		pitch=clampf(pitch-event.relative.y*.0025,-1.25,1.25)

func walk(dt:float):
	yaw+=dt*1.85*(held(KEY_LEFT)-held(KEY_RIGHT))
	var move:=Vector2(held(KEY_D)-held(KEY_A),held(KEY_S)-held(KEY_W)).normalized().rotated(-yaw)*dt*3.6
	for d in [Vector2(move.x,0.),Vector2(0.,move.y)]:
		if visiting.walkable(foot+d):foot+=d
	cam.fov=77.
	var level:=.24*smoothstep(9.91,10.59,-foot.y)
	cam.global_transform=visiting.global_transform*Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch),Vector3(foot.x,1.63+level,foot.y))
	hud.queue_redraw()

func restart():
	motor_audio.ignition(true)
	land.shift(-land.base)
	p=Vector2.ZERO
	forward_sign=1
	fuel=1.
	elapsed=0.
	distance=0.
	top_speed=0.
	started=false
	result=""
	at_pump=false
	can_park=false
	filling=false
	land.stream(0.,true)
	evening.rebase()
	update_weather(0.)
	recover()
	hud.queue_redraw()

func finish(status:String):
	result=status
	motor_audio.ignition(false)
	velocity=Vector2.ZERO
	drive.reset()
	align_vehicle()
	views.place(self,1.,0,false,false)
	hud.queue_redraw()

# A steady cruise leaves a reserve. Full throttle and repeated launches spend it.
func burn(metres:float,speed:float,accel:float,throttle:float,dt:float)->float:
	var load:=clampf(accel/5.,0.,1.)*throttle
	return metres*(.000073+.000047*smoothstep(30.,65.,speed)+.000018*throttle)+dt*(.00007+.0028*load*load)

func wheel_grip(q:Vector2)->float:
	return 1. if land.covered(land.base-q.y) else (1. if land.paved(q) else .56)*(1.-climate.wetness*(1.-land.snow)*.19-land.snow*.4)

func _physics_process(dt):
	if result!="":return
	climate.advance(self,dt)
	if visiting:
		update_weather(land.base-p.y)
		walk(dt)
		return
	controls.sample(self)
	step(dt,controls.pedal,controls.steer,controls.hand,controls.refuel)

func step(dt:float,pedal:float,turn:float,brake:bool,refuel:bool):
	if result!="":return
	if mission:
		started=started or (drive.ignition and pedal!=0.)
		if started:elapsed+=dt
	var prior:=velocity.length()
	var s:=land.base-p.y
	update_weather(s)
	var stop=land.stations.get(floori(land.station_s(s)/land.LENGTH))
	can_park=stop!=null and stop.in_bay(land.point(p)) and velocity.length()<.6 and not drive.overturned and drive.air<.025
	at_pump=stop!=null and stop.at_pump(land.point(p)) and velocity.length()<.6 and not drive.overturned and drive.air<.025
	filling=not mission and at_pump and refuel and fuel<1.
	if filling:
		fuel=minf(1.,fuel+dt*.24)
		pedal=0.
		brake=true
	var f:=Vector2.from_angle(heading)
	var slope:=(land.ground(p+f)-land.ground(p-f))*.5
	var loose:=not land.paved(p)
	var grip:=wheel_grip(p)
	drive.surface=(2 if land.region(s)==1 else 4) if loose else 0
	drive.sample_grip(p,heading,grip,wheel_grip)
	if fuel<=0. and absf(velocity.dot(f))>6.:pedal=0.
	velocity=drive.step(dt,velocity,heading,pedal,turn,brake,grip,loose,slope,false,false)
	heading=wrapf(heading+drive.yaw*dt,-PI,PI)
	if absf(sin(heading))>.45:forward_sign=1 if sin(heading)<0 else -1
	var travel:=velocity.length()*dt
	if mission:
		var speed:=velocity.length()
		top_speed=maxf(top_speed,speed*3.6)
		if started and drive.ignition:fuel=maxf(0.,fuel-burn(travel,speed,(speed-prior)/dt,absf(pedal),dt))
	else:fuel=maxf(0.,fuel-travel/13500.)
	distance+=travel
	f=Vector2.from_angle(heading)
	var steps:=maxi(1,ceili(travel/.75))
	for step in steps:
		p+=velocity*(dt/steps)
		for offset in [-1.15,0.,1.15]:
			var push:=land.contact(p+f*offset)
			var relative:=Vector2.ZERO
			if push.is_zero_approx():
				push=traffic.contact(p+f*offset)
				relative=traffic.obstacle_velocity
			if push!=Vector2.ZERO:
				p+=push
				velocity=relative+drive.impact(velocity-relative,push,heading,offset)
			if stop:
				push=stop.contact(land.point(p+f*offset))
				if push!=Vector2.ZERO:
					p+=push
					velocity=drive.impact(velocity,push,heading,offset)
	if absf(p.y)>land.LENGTH:
		var delta:=-signi(roundi(p.y))*land.LENGTH
		land.shift(delta)
		p.y+=delta
		cam.position.z+=delta
		truck.reflections.global_position.z+=delta
		evening.rebase()
	s=land.base-p.y
	if mission:
		if s>land.target+41. or s< -12.:
			s=clampf(s,-12.,land.target+41.)
			p.y=land.base-s
			velocity=Vector2.ZERO
		if fuel<=0.:
			finish("OUT OF FUEL")
			return
		if stop:
			var loc:Vector3=stop.to_local(land.point(p))
			if absf(loc.x)<13. and absf(loc.z)<6.5 and not drive.overturned and drive.air<.3:
				finish("PUMP REACHED")
				return
	land.stream(s,false,false,-velocity.y)
	if absf(p.x-land.axis(s).x)>58.:recover()
	drive.elevation(dt,land.ground(p))
	align_vehicle()
	views.update(self,1.-exp(-7.*dt))
	var camera_s:=land.base-cam.position.z
	if land.covered(camera_s):
		var center:=land.axis(camera_s).x
		cam.position.x=clampf(cam.position.x,center-9.7,center+9.7)
	hud.gauges.update(velocity.length()*3.6,drive,dt)
	hud.queue_redraw()

func align_vehicle():
	var s:=land.base-p.y
	var station=land.stations.get(floori(land.station_s(s)/land.LENGTH))
	var origin:=Vector4.ZERO
	if station and absf(s-land.station_s(s))<60.:
		var at:Vector3=station.global_position
		origin=Vector4(at.x,at.y,at.z,1.)
	truck.body_paint.set_shader_parameter("canopy_origin",origin)
	var f:=Vector2.from_angle(heading)
	var right:=-f.orthogonal()
	var ahead:=(land.point(p+f*truck.AXLE)-land.point(p-f*truck.AXLE)).normalized()
	var up:=(land.point(p+right)-land.point(p-right)).cross(ahead).normalized()
	drive.pose(truck,land.point(p),Basis.looking_at(ahead,up),land.point)
	truck.animate(velocity.dot(f),drive.steer,drive.braking,daylight.headlights.visible,drive.rpm)
	evening.update(self,origin)
	land.forest.leaves.set_shader_parameter("vehicle",Vector4(p.x,p.y,f.x,f.y))
