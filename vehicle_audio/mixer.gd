extends Node

# One private mix bus per active car. Static loops are pitch-shifted by
# Godot's audio thread, and physics only updates gains and event triggers.
const ANCHORS:=[960.,2400.,4320.,6480.]
const LOOPS:=["motor_960","motor_2400","motor_4320","motor_6480","exhaust","turbo","horn","screech","road","gravel","mud","grass","sand","wind","water"]
const EVENTS:=["start","stop","shift","vent","pop","hit","landing","splash"]
const GROUND:=["road","gravel","sand","mud","grass","road"]
var players:={}
var gains:={}
var bus:StringName
var echo:=AudioEffectDelay.new()
var cabin:=AudioEffectLowPassFilter.new()
var running:=false
var startup:=0.
var boost:=0.
var previous_load:=0.
var water_before:=false
var tunnel_mix:=0.
var highway:=false
var car_game:Node
var last_vent:=0.
var inside:=0.

func _ready():
	car_game=get_parent()
	highway="mission" in car_game
	bus=StringName("Evo_%d"%get_instance_id())
	AudioServer.add_bus()
	var index:=AudioServer.bus_count-1
	AudioServer.set_bus_name(index,bus)
	echo.tap1_delay_ms=81.
	echo.tap2_delay_ms=143.
	echo.tap1_pan=-.55
	echo.tap2_pan=.52
	echo.tap1_level_db=-70.
	echo.tap2_level_db=-70.
	echo.feedback_active=true
	echo.feedback_delay_ms=193.
	echo.feedback_level_db=-70.
	echo.feedback_lowpass=3800.
	cabin.cutoff_hz=19000.
	cabin.resonance=.15
	AudioServer.add_bus_effect(index,echo)
	AudioServer.add_bus_effect(index,cabin)
	var limiter:=AudioEffectLimiter.new()
	limiter.ceiling_db=-2.
	AudioServer.add_bus_effect(index,limiter)
	for key in LOOPS+EVENTS:
		var path:String="res://vehicle_audio/"+key+".wav"
		var stream:AudioStreamWAV
		if ResourceLoader.exists(path):
			stream=load(path)
		else:
			stream=AudioStreamWAV.load_from_file(path)
		if not stream:
			push_error("Vehicle sound missing: "+path)
			continue
		var player:=AudioStreamPlayer.new()
		player.bus=bus
		if key in LOOPS:
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin=0
			stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
			player.volume_db=-80.
			gains[key]=0.
		player.stream=stream
		players[key]=player
		add_child(player)
	car_game.drive.sound_event.connect(trigger)
	ignition(true)

func _exit_tree():
	for player in players.values():player.stop()
	var index:=AudioServer.get_bus_index(bus)
	if index>0:AudioServer.remove_bus(index)

func trigger(key:String,gain:float,pitch:=1.):
	if not players.has(key) or gain<.001:return
	var player:AudioStreamPlayer=players[key]
	player.volume_db=linear_to_db(gain)
	player.pitch_scale=pitch
	player.play()

func ignition(on:bool):
	if on==running:return
	running=on
	car_game.drive.ignition=on
	boost=0.
	previous_load=0.
	startup=.84 if on else 0.
	if on:
		if players.has("stop"):players.stop.stop()
		trigger("start",.4)
	else:
		if players.has("start"):players.start.stop()
		trigger("stop",.38)

func toggle():
	if car_game.velocity.length()<.55 and not car_game.drive.overturned and car_game.drive.air<.025:
		ignition(not running)

func layer(key:String,level:float,pitch:float,dt:float,response:=16.):
	if not players.has(key):return
	var player:AudioStreamPlayer=players[key]
	var amplitude:=lerpf(gains[key],level,1.-exp(-dt*response))
	gains[key]=amplitude
	if amplitude<.0006:
		if player.playing:player.stop()
		return
	player.pitch_scale=clampf(pitch,.24,2.25)
	player.volume_db=linear_to_db(amplitude)
	if not player.playing:player.play()

func in_tunnel()->bool:
	if highway:
		var s:float=car_game.land.base-car_game.p.y
		return car_game.land.covered(s) and absf(car_game.p.x-car_game.land.axis(s).x)<10.65
	if "props" in car_game.land:
		var p:Vector2=car_game.p
		if p.x>1910. and p.x<2260. and p.y< -3160.:
			for pt in car_game.land.props.tunnel_path:
				if p.distance_squared_to(pt)<105.:return true
	return false

func _physics_process(dt:float):
	var game=car_game
	var parked:bool=highway and (game.visiting!=null or game.result!="")
	var horn:bool=not parked and not game.map_open and preload("res://preferences.gd").held(KEY_N)
	var rain:float=game.land.rain if highway else game.climate.intensity
	var speed:float=game.velocity.length()
	var contact:bool=game.drive.air<.05 and not game.drive.overturned
	var wet:bool=game.drive.in_water and contact
	var puddles:float=rain if contact else 0.
	mix_frame(dt,game.drive,speed,horn,wet,puddles,contact)

func mix_frame(dt:float,d,speed:float,horn:bool,water:bool,rain:float,contact:bool):
	var game=car_game
	var tunnel:=in_tunnel()
	if tunnel:rain=0.
	tunnel_mix=lerpf(tunnel_mix,float(tunnel),1.-exp(-dt*5.))
	echo.tap1_level_db=linear_to_db(.0002+.32*tunnel_mix)
	echo.tap2_level_db=linear_to_db(.0002+.20*tunnel_mix)
	echo.feedback_level_db=linear_to_db(.0002+.27*tunnel_mix)
	inside=lerpf(inside,float(game.views.active==game.views.COCKPIT),1.-exp(-dt*9.))
	cabin.cutoff_hz=lerpf(19000.,3100.,inside)
	var index:=AudioServer.get_bus_index(bus)
	if index>0:AudioServer.set_bus_volume_db(index,-15. if game.map_open else -2.-inside*2.5+linear_to_db(maxf(.001,preload("res://preferences.gd").values[4]*.1)))
	startup=maxf(0.,startup-dt)
	last_vent=maxf(0.,last_vent-dt)
	var power:=float(running)*smoothstep(0.,.41,.53-startup)
	var throttle:=clampf(d.engine_torque/maxf(1.,d.torque(d.rpm)),0.,1.)
	var rev:float=clampf(d.rpm,900.,7650.)
	var rpm_level:=smoothstep(900.,7100.,rev)
	for i in ANCHORS.size():
		var base:float=ANCHORS[i]
		var a:=1. if i==0 else smoothstep(ANCHORS[i-1],base,rev)
		var b:=1. if i==3 else 1.-smoothstep(base,ANCHORS[i+1],rev)
		var gain:=power*(.225+.126*throttle+.048*rpm_level)
		layer(LOOPS[i],gain*sqrt(a*b),rev/base,dt)
	var spool:=throttle*smoothstep(1450.,4100.,rev)*power
	if running and previous_load>.54 and throttle<.15 and last_vent<=0.:
		if boost>.23:trigger("vent",boost*.19,.91+boost*.14)
		if rev>4550.:trigger("pop",.11+boost*.085,.93+rev*.000019)
		last_vent=.38
	previous_load=throttle
	boost=lerpf(boost,spool,1.-exp(-dt*(3.3 if spool>boost else 6.2)))
	layer("turbo",boost*.091,.52+boost*.74+rpm_level*.28,dt)
	layer("exhaust",power*(.041+.15*throttle+.053*rpm_level)*(1.-inside*.42),rev/3600.,dt)
	layer("horn",.33 if horn else 0.,1.,dt,42.)
	layer("wind",.24*smoothstep(10.,65.,speed)*(1.-.58*inside),.75+speed*.009,dt,6.)
	var rolling:=smoothstep(.15,15.,speed)*float(contact)
	var skid:=maxf(smoothstep(.105,.55,absf(d.slip_angle)),smoothstep(.12,.64,d.slip))
	var hard:bool=d.surface in [0,5]
	var squeal:=skid*rolling*(.21 if hard else .028)*(1.-.46*rain)
	layer("screech",squeal,.79+.25*skid+minf(.19,speed*.004),dt,21.)
	for surface in ["road","gravel","mud","grass","sand"]:
		var gain:=rolling*(.088 if hard else .205)*(.74+.55*skid)
		layer(surface,gain if surface==GROUND[d.surface] else 0.,.68+minf(.82,speed*.021),dt,12.)
	if water and not water_before and speed>1.5:trigger("splash",.42*smoothstep(1.,12.,speed))
	water_before=water
	layer("water",rolling*(.25 if water else rain*.083),.71+minf(.66,speed*.017),dt)
