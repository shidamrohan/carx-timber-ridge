extends SceneTree
func _initialize():run.call_deferred()
func run():
	var game=load("res://highway/drive.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.hud.hide()
	for s in [0,580,637,665,1150,1650]:
		game.land.shift(s-game.land.base)
		game.land.stream(s,true)
		game.p=Vector2.ZERO
		game.update_weather(s)
		game.recover()
		if s==637:game.p.x+=30.
		game.velocity=Vector2.from_angle(game.heading)*(0. if s==637 else 26.)
		game.align_vehicle()
		game.views.place(game,1.,0,false,false)
		assert(game.evening.drops.multimesh.instance_count==5000)
		assert(game.evening.emitters[0].emitting==(s not in [637,1650]))
		for i in 24:
			if s==580:
				game.p+=game.velocity/60.
				game.views.place(game,1.,0,false,false)
			game.align_vehicle()
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dusk_%d.png"%s)
		print("Captured ",s)
	game.velocity=Vector2.ZERO
	game.align_vehicle()
	for jet in game.evening.emitters:assert(not jet.emitting)
	game.truck.vapor.visible=false
	game.views.place(game,1.,0,false,false)
	for i in 5:await RenderingServer.frame_post_draw
	var shaded:=root.get_texture().get_image()
	game.evening.ao.hide()
	for i in 3:await RenderingServer.frame_post_draw
	var plain:=root.get_texture().get_image()
	var changed:=0
	for y in range(0,plain.get_height(),3):
		for x in range(0,plain.get_width(),3):
			if plain.get_pixel(x,y).r-shaded.get_pixel(x,y).r>.003:changed+=1
	print("AO pixels darkened on 3 px grid: ",changed)
	assert(changed>40)
	print("Storm checks passed")
	quit()
