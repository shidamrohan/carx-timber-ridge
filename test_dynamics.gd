extends SceneTree
const DT:=1./60.
func _initialize():run.call_deferred()
func key(game,code:Key):
	var input:=InputEventKey.new()
	input.keycode=code
	input.pressed=true
	game._unhandled_key_input(input)

func run():
	for scene in ["valley","upgrade/valley","highway/drive","highway/mission"]:
		var game=load("res://"+scene+".tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		for i in 5:await process_frame
		var d=game.drive
		var audio=game.motor_audio
		key(game,KEY_I)
		assert(not d.ignition and audio.players.stop.playing)
		if scene=="highway/mission":
			game.started=true
			game.step(DT,1.,0.,false,false)
			assert(game.elapsed>0. and game.fuel==1. and game.velocity==Vector2.ZERO)
		key(game,KEY_I)
		assert(d.ignition and audio.players.start.playing)
		audio.mix_frame(DT,d,0.,true,false,0.,true)
		assert(audio.players.horn.playing)
		if scene=="upgrade/valley":
			var path=game.land.props.tunnel_path
			assert(path.size()>0)
			var before=game.p
			game.p=path[path.size()/2]
			assert(audio.in_tunnel())
			game.p=before
		for code in [KEY_V,KEY_J,KEY_K,KEY_G]:key(game,code)
		assert(d.drivetrain==1 and not d.abs_enabled and not d.tc_enabled and not d.automatic)
		for code in [KEY_V,KEY_V,KEY_J,KEY_K,KEY_G]:key(game,code)
		assert(d.drivetrain==0 and d.abs_enabled and d.tc_enabled and d.automatic)
		if scene=="upgrade/valley":
			game.p=game.land.jumps[0]
			game.velocity=Vector2.from_angle(game.heading)*20.
			game._physics_process(DT)
			assert(game.air>0.)
			for j in 120:game._physics_process(DT)
			assert(game.air<.01)
		elif scene.begins_with("highway"):
			for j in 320:game.step(DT,1.,0.,false,false)
			print(scene," 5.33s wet speed ",game.velocity.length()*3.6," gear ",d.gear)
			assert(game.velocity.length()>21. and d.gear>=2)
			if scene=="highway/mission" and DisplayServer.get_name()!="headless":
				key(game,KEY_H)
				for i in 8:await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://handling_hud.png")
			var f:=Vector2.from_angle(game.heading)
			game.velocity=d.impact(-f.orthogonal()*42.,f.orthogonal(),game.heading,1.)
			for j in 180:game.step(DT,0.,0.,false,false)
			assert(d.overturned and game.truck.basis.y.y<0.)
			key(game,KEY_BACKSPACE)
			assert(not d.overturned and game.truck.basis.y.y>.9)
		else:
			for i in 12:game._physics_process(DT)
		print(scene," dynamics passed")
		game.queue_free()
		for i in 4:await process_frame
	# Give the audio thread time to release stopped playbacks before engine exit.
	await create_timer(.25).timeout
	quit()
