extends RefCounted

# One real minute per game hour. Weather fronts are independent of distance.
const SECONDS_PER_DAY:=1440.
const FRONTS:=[0.,.55,1.,.23,0.,0.,.75,0.]
var hour:=15.5
var highway:=false
var intensity:=0.
var target:=0.
var wetness:=0.
var front_time:=100.
var front:=0
var storm:=false
var flash:=0.
var strike_in:=8.
var delay:=-1.
var thunder:=AudioStreamPlayer.new()
var rng:=RandomNumberGenerator.new()
var wipers:=preload("res://evo_v/wipers.gd").new()
var precipitation
var daylight:=1.
var mist:=0.
var twilight:=0.
var darkness:=0.
var override_lights:=-1
var covered:=false
var canopy:=Vector4.ZERO
var canopy_axis:=Vector2.RIGHT
var light_timer:=0.
var notice:=0.
var message:=""

func install(game):
	highway="mission" in game
	if highway:
		hour=17.45
		front=2
		target=1.
		intensity=1.
		wetness=1.
		storm=true
		precipitation=game.evening
		game.update_weather(game.land.base-game.p.y)
	else:
		precipitation=preload("res://highway/storm.gd").new()
		game.add_child(precipitation)
	wipers.install(game.truck)
	var path:="res://vehicle_audio/thunder.wav"
	thunder.stream=load(path) if ResourceLoader.exists(path) else AudioStreamWAV.load_from_file(path)
	game.add_child(thunder)
	rng.randomize()
	advance(game,0.)

func change(game,key:Key):
	match key:
		KEY_U:
			hour=fposmod(hour+3.,24.)
			message="Time"
			light_timer=0.
		KEY_T,KEY_Y:
			if key==KEY_Y:
				target=0. if storm else 1.
				storm=target>0.
			else:
				target=0. if target>.01 else .76
				storm=false
			front=2 if storm else (1 if target>0. else 0)
			front_time=150.
			strike_in=3.
			message="Thunderstorm" if storm else ("Rain" if target>0. else "Clearing")
			if not highway:game.rain=target>0.
		KEY_L:
			if override_lights<0:override_lights=int(not game.daylight.headlights.visible)
			elif override_lights==1:override_lights=0
			else:override_lights=-1
			message=["Lights auto","Lights off","Lights on"][override_lights+1]
	notice=3.
	advance(game,0.)

func clock_text()->String:
	var minutes:=int(hour*60.)%1440
	return "%02d:%02d"%[minutes/60,minutes%60]

func shelter(game):
	canopy=Vector4.ZERO
	canopy_axis=Vector2.RIGHT
	var p:Vector2=game.p
	if highway:
		var s:float=game.land.base-p.y
		covered=game.land.covered(s)
		var stop=game.land.stations.get(floori(game.land.station_s(s)/256.))
		if stop and absf(s-game.land.station_s(s))<55.:
			var at:Vector3=stop.global_position
			canopy=Vector4(at.x,at.y,at.z,1.)
	else:
		var d:Vector2=p-game.Flyover.nearest(p)
		covered=game.motor_audio.in_tunnel() or (not game.on_deck and absf(d.x)<7.2 and absf(d.y)<19.)
		for site in game.land.stations.roofs:
			var loc:Vector3=site.origin
			if p.distance_squared_to(Vector2(loc.x,loc.z))<45.*45.:
				canopy=Vector4(loc.x,loc.y,loc.z,1.)
				canopy_axis=Vector2(site.basis.z.x,site.basis.z.z)
				break
	if canopy.w>.5:
		var rel:=p-Vector2(canopy.x,canopy.z)
		covered=covered or (absf(rel.dot(canopy_axis))<6.5 and absf(rel.cross(canopy_axis))<13.)

func advance(game,dt:float):
	hour=fposmod(hour+dt*24./SECONDS_PER_DAY,24.)
	notice=maxf(0.,notice-dt)
	front_time-=dt
	if front_time<=0.:
		front=(front+1)%FRONTS.size()
		target=FRONTS[front]
		front_time=rng.randf_range(65.,155.)
		storm=target>.9
		if not highway:game.rain=target>0.
	intensity=move_toward(intensity,target,dt*.18)
	var snow:float=game.land.snow if highway else 0.
	var rain:=intensity*(1.-snow)
	var angle:float=(hour-6.)*TAU/24.
	var direction:=Vector3(-cos(angle)*.62,sin(angle)*.83,-cos(angle)*.78+.34*sin(angle)).normalized()
	daylight=smoothstep(-.12,.18,direction.y)
	twilight=1.-smoothstep(.02,.32,absf(direction.y-.035))
	darkness=1.-smoothstep(.015,.29,direction.y)
	wetness=move_toward(wetness,rain,dt*(.104 if rain>wetness else .009+.023*daylight))
	shelter(game)
	var high:=smoothstep(135.,255.,game.truck.position.y)
	if highway:high=smoothstep(8.,22.,game.truck.position.y)
	var dawn:=1.-smoothstep(.18,2.2,absf(hour-6.15))
	var valley:=1.-smoothstep(15.,145.,game.truck.position.y)
	mist=clampf(.64*high+.81*dawn*valley,0.,1.)
	var automatic:=darkness>.35 or rain>.3 or mist>.58 or covered or snow>.35
	var enabled:=automatic if override_lights<0 else override_lights==1
	game.daylight.headlights.visible=enabled and game.drive.ignition and not (highway and game.visiting!=null)
	for head in game.daylight.headlights.get_children():
		head.light_energy=lerpf(5.,14.,maxf(darkness,float(covered)))
		head.spot_range=52.
	var strike:=storm and rain>.6
	flash=maxf(0.,flash-dt*3.8)
	if strike:
		strike_in-=dt
		if strike_in<=0.:
			flash=1.
			strike_in=rng.randf_range(12.,26.)
			delay=rng.randf_range(.72,2.6)
	if delay>=0.:
		delay-=dt
		if delay<=0.:
			delay=-1.
			thunder.volume_db=-13. if covered or game.views.active==game.views.COCKPIT else -8.
			thunder.pitch_scale=rng.randf_range(.82,1.07)
			thunder.play()
	light_scene(game,direction,rain,snow,dt)
	var shader:ShaderMaterial=precipitation.rain
	shader.set_shader_parameter("gust",intensity if storm else intensity*.3)
	shader.set_shader_parameter("daylight",daylight+flash)
	if not highway:
		precipitation.drops.global_position=game.cam.global_position
		precipitation.drops.visible=rain>.008 and (not covered or canopy.w>.5)
		shader.set_shader_parameter("intensity",rain)
		shader.set_shader_parameter("car_inverse",game.truck.global_transform.affine_inverse())
		shader.set_shader_parameter("beams",float(game.daylight.headlights.visible))
		shader.set_shader_parameter("canopy",canopy)
		shader.set_shader_parameter("canopy_axis",canopy_axis)
		game.land.mat.set_shader_parameter("rain",wetness)
		game.land.mat.set_shader_parameter("canopy",canopy)
		game.land.mat.set_shader_parameter("canopy_axis",canopy_axis)
		game.land.mat.set_shader_parameter("lamp_power",darkness)
		game.truck.body_paint.set_shader_parameter("wetness",wetness)
		game.land.forest.stone.surface_get_material(0).set_shader_parameter("wetness",wetness)
		game.land.forest.cliff_mesh.material.set_shader_parameter("wetness",wetness)
	wipers.update(dt,0. if covered else rain,game.drive.ignition)

func light_scene(game,direction:Vector3,rain:float,snow:float,dt:float):
	var env:Environment=game.cam.environment
	var sun:DirectionalLight3D=game.daylight.sun
	var sky:ShaderMaterial=game.daylight.sky
	var clouds:=maxf(rain,snow*.8)
	sky.set_shader_parameter("sun_dir",direction)
	sky.set_shader_parameter("daylight",daylight)
	sky.set_shader_parameter("twilight",twilight)
	sky.set_shader_parameter("overcast",clouds*.94)
	sky.set_shader_parameter("flash",flash)
	if highway:sky.set_shader_parameter("hdr_mix",smoothstep(15.,17.,hour)*(1.-smoothstep(17.7,19.,hour)))
	var source:=direction if direction.y>=0. else -direction
	sun.basis=Basis.looking_at(-source,Vector3.UP)
	var warm:=Color("ffefd6").lerp(Color("ff9b56"),twilight)
	sun.light_color=Color("8daaff").lerp(warm,daylight).lerp(Color("d5e3ff"),clouds*.48+flash*.45)
	sun.light_energy=lerpf(.14,1.32,daylight)*(1.-clouds*.7)*smoothstep(0.,.13,absf(direction.y))+flash*1.43
	env.ambient_light_color=Color("97afdc").lerp(Color("cadbf0"),daylight)
	env.ambient_light_energy=lerpf(.255 if highway else .155,.51,daylight)+flash*.43
	var haze:=Color("aec4d5").lerp(Color("eeae82"),twilight*.32)
	var rain_haze:=Color("788593").lerp(Color("494e64"),twilight)
	env.fog_light_color=Color("273448").lerp(haze.lerp(rain_haze,clouds),daylight)
	env.fog_light_energy=lerpf(.74,1.,daylight)+flash*.52
	var fog:=.00063+.0027*clouds+mist*.0047
	if not highway:
		var forest:bool=game.land.in_jungle(game.p,absf(game.p.y-game.land.channel(game.p.x)))
		if forest:fog+=.00084
		fog=maxf(fog,.005*(1.-smoothstep(9.,49.,game.land.tiles.size())))
	if covered and canopy.w==0.:
		env.ambient_light_energy*=.42
		fog=.00086
	env.fog_density=lerpf(env.fog_density,fog,1.-exp(-dt*4.) if dt>0. else 1.)
	light_timer-=dt
	if light_timer<=0.:
		light_timer=.3
		var amount:=maxf(darkness,.65*rain)
		for lamp in game.get_tree().get_nodes_in_group("night_lamps"):
			if not lamp.has_meta("rated"):lamp.set_meta("rated",lamp.light_energy)
			lamp.light_energy=float(lamp.get_meta("rated"))*lerpf(.13,1.42,amount)
		for node in game.get_tree().get_nodes_in_group("lit_windows"):
			node.material_override.emission_energy_multiplier=.54*amount
