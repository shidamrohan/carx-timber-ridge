extends Node3D

var collection:=preload("res://collection.gd").new()
var car
var camera:=Camera3D.new()
var panel:=preload("res://garage_panel.gd").new()
var turn:=-.82
var pitch:=.238
var distance:=9.05
var drag:=false
var hover:=-1
var dirty:=false

func _ready():
	add_child(camera)
	camera.fov=33.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("303947")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ccd6e4")
	env.ambient_light_energy=.54
	camera.environment=env
	get_world_3d().environment=env
	room()
	add_child(panel)
	refresh()

func refresh():
	if car:car.free()
	car=preload("res://truck.gd").new()
	car.collection=collection
	add_child(car)
	car.position.y=collection.lift()
	for hub in car.wheels:hub.position.y-=collection.lift()
	car.animate(0.,0.,false,false)
	car.vapor.emitting=false
	car.reflections.intensity=.8
	update_view()
	panel.queue_redraw()

func update_view():
	var aim:=Vector3(0,.76,0)
	var axis:=Vector3(sin(turn)*cos(pitch),sin(pitch),-cos(turn)*cos(pitch))
	camera.position=aim+axis*distance
	camera.look_at(aim)
	camera.position+=camera.basis.x*distance*.129

func _input(event):
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER:select(collection.active-1)
			JOY_BUTTON_RIGHT_SHOULDER:select(collection.active+1)
			JOY_BUTTON_DPAD_UP: hover=posmod(hover-1 if hover>=0 else 9,10)
			JOY_BUTTON_DPAD_DOWN:hover=posmod(hover+1,10)
			JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
				hover=maxi(0,hover)
				adjust(1 if event.button_index==JOY_BUTTON_DPAD_RIGHT else -1)
			JOY_BUTTON_A:save()
			JOY_BUTTON_B:leave()
		panel.queue_redraw()
	elif event is InputEventMouseMotion:
		if drag:
			turn+=event.relative.x*.009
			pitch=clampf(pitch+event.relative.y*.006,.04,.86)
			update_view()
		var row:=panel.row_at(event.position)
		if row>=0 and row!=hover:
			hover=row
			panel.queue_redraw()
	elif event is InputEventMouseButton:
		if not event.pressed:
			drag=false
			return
		var p:Vector2=event.position
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distance=clampf(distance+(-.47 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .47),5.,10.)
			update_view()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			var row:=panel.row_at(p)
			if row>=0:
				hover=row
				adjust(-1 if p.x<1090 else 1)
			elif panel.save_box.has_point(p):save()
			elif panel.exit_box.has_point(p):leave()
			elif panel.reset_box.has_point(p):reset()
			elif p.y>=599 and p.y<=686 and p.x>=40 and p.x<1240:select(floori((p.x-40)/200.))
			else:drag=true
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_Q:select(collection.active-1)
			KEY_E:select(collection.active+1)
			KEY_UP: hover=posmod(hover-1 if hover>=0 else 9,10)
			KEY_DOWN:hover=posmod(hover+1,10)
			KEY_LEFT,KEY_RIGHT:
				hover=maxi(0,hover)
				adjust(1 if event.keycode==KEY_RIGHT else -1)
			KEY_R:reset()
			KEY_ENTER,KEY_KP_ENTER:save()
			KEY_ESCAPE:leave()
		panel.queue_redraw()

func select(id:int):
	collection.active=posmod(id,6)
	dirty=true
	refresh()

func adjust(dir:int):
	var spec:Array=collection.builds[collection.active]
	spec[hover]=posmod(spec[hover]+dir,collection.COUNTS[hover])
	dirty=true
	if hover<6:refresh()
	else:panel.queue_redraw()

func reset():
	collection.builds[collection.active]=collection.STOCK[collection.active].duplicate()
	dirty=true
	refresh()

func save():
	if collection.save()==OK:
		dirty=false
		leave()
	else:
		panel.failed=true
		panel.queue_redraw()

func leave():
	get_tree().change_scene_to_file("res://modes.tscn")

func room():
	var m:=preload("res://coachwork.gd").new()
	m.material("wall","37404b",.67)
	m.material("dark","131b24",.5,.3)
	m.material("steel","7b8992",.32,.62)
	m.material("floor","485161",.38,.24)
	m.material("light","f1faff",.2,.1,2.)
	m.material("gold","d2ef3f",.39)
	m.material("tools","b73225",.34,.4)
	m.material("oak","a08058")
	m.box("dark",Vector3(0,-.24,0),Vector3(24,.22,22))
	for x in range(-6,6):
		for z in range(-5,5):m.box("floor",Vector3(x*2+1,-.126,z*2+1),Vector3(1.992,.125,1.992))
	for side:float in [-1.,1.]:
		m.box("wall",Vector3(0,3.1,side*8.6),Vector3(23,6.5,.18))
		m.box("wall",Vector3(10*side,3.1,0),Vector3(.18,6.5,17.4))
		for j in range(-5,6):
			m.box("dark",Vector3(9.87*side,3,j*1.61),Vector3(.12,6,.13))
			m.box("light",Vector3(9.78*side,2.45,j*1.61),Vector3(.055,3.8,.054))
		for j in range(-4,5):
			var x:=j*2.09
			m.box("dark",Vector3(x,3,8.43*side),Vector3(.147,6,.21))
			m.box("steel",Vector3(x,5.48,0),Vector3(.105,.162,17.))
			if abs(j)>1:
				m.box("light",Vector3(x+.22,2.77,8.25*side),Vector3(.066,3.84,.054))
				m.box("dark",Vector3(x+1,1.45,8.23*side),Vector3(1.55,2.63,.23))
				for k in 5:
					m.box("steel",Vector3(x+1,.32+k*.51,8.02*side),Vector3(1.54,.04,.57))
					for b in 4:m.box("oak" if (j+k+b)%3 else "tools",Vector3(x+.51+b*.32,.5+k*.51,8.02*side),Vector3(.28,.31,.341),.022)
		for j in 19:m.box("steel",Vector3(0,.1+j*.216,side*8.33),Vector3(5.88,.208,.14),.01)
		for j in [-1,1]:
			m.box("dark",Vector3(j*3.08,2,side*8.27),Vector3(.21,4.4,.29))
			m.box("gold",Vector3(j*3.08,1.,side*8.08),Vector3(.13,1.92,.062))
		m.box("light",Vector3(0,4.37,8.11*side),Vector3(6.22,.074,.087))
		m.box("dark",Vector3(side*5.7,.52,3.69),Vector3(2.,1.12,.79),.055)
		for k in 6:
			m.box("tools",Vector3(side*5.7,.08+k*.168,3.27),Vector3(1.89,.155,.047),.012)
			m.box("steel",Vector3(side*5.7,.127+k*.168,3.23),Vector3(1.7,.02,.04))
		for j in 4:
			var tire:=TorusMesh.new()
			tire.inner_radius=.196
			tire.outer_radius=.35
			m.append("dark",tire,Transform3D(Basis.IDENTITY,Vector3(side*4.15,.02+j*.158,3.95)))
		for x in [-2.9,0.,2.9]:
			m.box("dark",Vector3(x,4.67,side*2.04),Vector3(.61,.16,3.84))
			for k in [-1,1]:m.box("light",Vector3(x+k*.14,4.58,side*2.04),Vector3(.143,.055,3.72))
		m.box("gold",Vector3(side*3.82,-.06,0),Vector3(.08,.01,14.))
	m.box("dark",Vector3(0,5.94,0),Vector3(21,.3,18))
	m.rod("dark",Vector3(0,-.094,0),Vector3.ZERO,3.37,128)
	m.material("stage","323c46",.36,.26)
	m.rod("stage",Vector3.ZERO,Vector3.UP*.004,3.25,128)
	for j in 96:
		var rot:=Basis(Vector3.UP,j*TAU/96.)
		m.box("gold" if j%12==0 else "steel",rot*Vector3(0,.002,3.31),Vector3(.151,.009,.038),0.,rot)
	m.finish(self)
	for p in [Vector3(-3,4,-3),Vector3(3,3,2),Vector3(-2,3,4)]:
		var light:=OmniLight3D.new()
		light.position=p
		light.light_color=Color("ffe2ba") if p.z>3 else Color("dceaff")
		light.light_energy=2.25
		light.omni_range=10.
		light.shadow_enabled=p.z<0
		add_child(light)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-55,-32,0)
	sun.light_energy=.41
	add_child(sun)
	var decal:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.9,5.7)
	var shader:=Shader.new()
	shader.code="shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never; void fragment(){ALBEDO=vec3(.006);ALPHA=.86*(1.-smoothstep(.46,1.,length(pow(abs(UV-.5)*2.,vec2(3.)))));}"
	var shadow:=ShaderMaterial.new()
	shadow.shader=shader
	plane.material=shadow
	decal.mesh=plane
	decal.position.y=.009
	decal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(decal)
