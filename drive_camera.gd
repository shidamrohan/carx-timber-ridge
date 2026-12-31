extends RefCounted

var boom := Vector3.ZERO
var orbit := 0.
var hood := false
var looking := false

func update(game,weight:float):
	var horizontal:=int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT))
	place(game,weight,horizontal,Input.is_key_pressed(KEY_DOWN),Input.is_key_pressed(KEY_UP))

func place(game,weight:float,horizontal:int,rear:bool,forward:bool):
	var car:Node3D=game.truck
	var cam:Camera3D=game.cam
	var rush:=clampf(game.velocity.length()/55.,0.,1.)
	var back:=car.basis.z
	var distance:=4.95 if game.close_view else 7.22
	var height:=2.55 if game.close_view else 3.26
	boom=boom.lerp(back*distance+Vector3.UP*height,weight)
	var was_hood:=hood
	hood=forward and not rear and horizontal==0
	# Interpolate the angle instead of cutting through the cabin on a reversal.
	var target:=horizontal*PI*.5
	if rear: target=PI-horizontal*PI*.25
	elif forward: target*=.5
	orbit=lerp_angle(orbit,target,1.-pow(1.-weight,3.7))
	orbit=wrapf(orbit,-PI,PI)
	if absf(orbit)<.001: orbit=0.
	looking=hood or orbit!=0.
	if hood:
		cam.position=car.to_global(Vector3(0,1.14,-1.065))
		cam.basis=car.basis*Basis(Vector3.RIGHT,-.075)
		cam.fov=72.+rush*5.
	else:
		var blend:=smoothstep(0.,1.25,absf(orbit))
		var radial:=back.rotated(Vector3.UP,orbit)
		var arm:=radial*(5.55+.5*absf(sin(orbit)))+Vector3.UP*1.57
		cam.position=car.position+boom.rotated(Vector3.UP,orbit).lerp(arm,blend)
		cam.position.y=maxf(cam.position.y,game.land.ground(Vector2(cam.position.x,cam.position.z))+.65)
		cam.fov=lerpf(cam.fov,lerpf(64.+rush*6.,43.,blend),minf(1.,weight*2.))
		cam.look_at(car.position+Vector3.UP*lerpf(1.42,.79,blend)-radial*lerpf(2.45,0.,blend))
	if was_hood!=hood: cam.reset_physics_interpolation()
