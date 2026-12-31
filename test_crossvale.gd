extends SceneTree

class Driver extends "res://upgrade/valley.gd":
	func held(a: Key):
		return float(a==KEY_W)

func _initialize():
	run.call_deferred()

func run():
	var game := Driver.new()
	root.add_child(game)
	game.set_physics_process(false)
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F7
	game._unhandled_key_input(key)
	var discovery=game.hud.discovery
	assert(discovery.filename.is_empty() and discovery.seen.is_empty())
	var peak := 0.
	# Compare the eight kilometre run against the same Evo on level pavement.
	var reference:=preload("res://evo_drive.gd").new()
	var ideal:=Vector2.ZERO
	for i in 9000:
		ideal=reference.step(1./60.,ideal,0.,1.,0.,false,1.,false,0.,false,false)
		game._physics_process(1./60.)
		if i%120==0: game.land.stream(game.p,true)
		peak=maxf(peak,game.velocity.length())
		assert(not game.on_deck)
		if game.p.x>3900: break
	print("H4 ",game.p," peak km/h ",peak*3.6," discovered ",discovery.seen.size())
	assert(game.p.x>3900 and peak>ideal.x*.97 and ideal.x>60. and discovery.seen.size()>120)
	for hub in [game.Flyover.HUB,game.Flyover.ORCHARD]:
		game.teleport(hub+Vector2.UP*128.,Vector2.DOWN,2)
		var max_height:=0.
		for i in 600:
			game._physics_process(1./60.)
			max_height=maxf(max_height,game.truck.position.y-game.land.ground(game.p))
			if game.p.y>180:break
		print("Flyover ",game.p," height ",max_height)
		assert(max_height>=7 and game.p.y>180 and not game.on_deck)
	discovery.filename="user://test_road_sections.dat"
	discovery.save()
	var previous: Dictionary= discovery.seen.duplicate()
	discovery.seen.clear()
	discovery.restore()
	assert(not previous.is_empty() and discovery.seen==previous)
	print("Section save and reload passed")
	if DisplayServer.get_name()=="headless":
		game.queue_free()
		await process_frame
		await create_timer(.4).timeout
		quit()
		return
	key.keycode=KEY_M
	game._unhandled_key_input(key)
	game.atlas.focus=Vector2(-350,50)
	game.atlas.zoom=12.
	game.atlas.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://upgrade/crossvale.png")
	quit()
