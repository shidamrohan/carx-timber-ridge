extends SceneTree

const DT:=1./60.
func _initialize():run.call_deferred()

func run():
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var a=game.motor_audio
	a.set_physics_process(false)
	var d=game.drive
	assert(a.players.size()==23 and a.players.start.playing)
	var bus:StringName=a.bus
	if "--preview" in OS.get_cmdline_user_args():
		await preview(a,d)
	d.reset()
	var key:=InputEventKey.new()
	key.keycode=KEY_I
	key.pressed=true
	game._unhandled_key_input(key)
	assert(not d.ignition and a.players.stop.playing)
	assert(d.step(DT,Vector2.ZERO,0.,1.,0.,false,1.,false,0.,false,false)==Vector2.ZERO)
	game._unhandled_key_input(key)
	assert(d.ignition and a.players.start.playing)
	game.velocity=Vector2(30.,0.)
	game._unhandled_key_input(key)
	assert(d.ignition)
	for i in 75:a.mix_frame(DT,d,0.,false,false,0.,true)
	assert(a.gains.motor_960>.15)
	d.rpm=5500.
	d.engine_torque=d.torque(d.rpm)
	d.slip=.8
	for i in 60:a.mix_frame(DT,d,50.,true,false,0.,true)
	assert(a.gains.turbo>.05 and a.gains.wind>.1 and a.gains.screech>.15 and a.gains.horn>.2)
	d.engine_torque=0.
	a.mix_frame(DT,d,21.,false,true,0.,true)
	assert(a.players.vent.playing and a.players.pop.playing and a.players.splash.playing)
	for i in 5:
		d.surface=i
		for j in 36:a.mix_frame(DT,d,20.,false,false,0.,true)
		assert(a.gains[a.GROUND[i]]>.07)
	assert(not a.players.horn.playing)
	d.change(1,10.)
	d.impact(Vector2.LEFT*20.,Vector2.RIGHT)
	d.landing(9.)
	assert(a.players.shift.playing and a.players.hit.playing and a.players.landing.playing)
	game.p=Vector2(game.land.axis(3700.).x,game.land.base-3700.)
	for i in 60:a._physics_process(DT)
	assert(a.tunnel_mix>.95)
	game.p=Vector2.ZERO
	for i in 60:a._physics_process(DT)
	assert(a.tunnel_mix<.02)
	game.queue_free()
	for i in 8:await process_frame
	assert(AudioServer.get_bus_index(bus)==-1)
	print("Vehicle audio passed")
	# Give the audio thread time to release stopped playbacks before engine exit.
	await create_timer(.25).timeout
	quit()

func preview(a,d):
	var cap:=AudioEffectCapture.new()
	cap.buffer_length=16.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(a.bus),cap)
	var velocity:=Vector2.ZERO
	for i in 660:
		await physics_frame
		var pedal:=1. if i>=100 and i<435 else (-1. if i>=435 and i<580 else 0.)
		velocity=d.step(DT,velocity,0.,pedal,0.,false,1.,false,0.,false,false)
		if i==592:a.ignition(false)
		a.mix_frame(DT,d,velocity.length(),i>530 and i<558,false,0.,true)
	var count:=cap.get_frames_available()
	print("Captured frames ",count)
	assert(count>0)
	var frames:=cap.get_buffer(count)
	var data:=PackedByteArray()
	data.resize(count*4)
	for i in count:
		data.encode_s16(i*4,clampi(roundi(frames[i].x*32767.),-32767,32767))
		data.encode_s16(i*4+2,clampi(roundi(frames[i].y*32767.),-32767,32767))
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=int(AudioServer.get_mix_rate())
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.stereo=true
	clip.data=data
	assert(clip.save_to_wav("res://.godot/vehicle_audio_preview.wav")==OK)
	a.ignition(true)
