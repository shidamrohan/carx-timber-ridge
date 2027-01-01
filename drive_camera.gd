extends RefCounted

enum { FAR, CLOSE, COCKPIT, BONNET, BUMPER, REAR }
const NAMES:=["Far chase","Close chase","Cockpit","Bonnet","Bumper","Rear view"]
const BASE_FOV:=[61.,65.,76.,68.,72.,72.]
const FOV_GAIN:=[11.,10.,5.,8.,9.,4.]
var mode:=FAR
var active:=-1
var boom:=Vector3.ZERO
var orbit:=0.
var elevation:=0.
var hood:=false
var looking:=false
var dragging:=false
var mouse_yaw:=0.
var mouse_pitch:=0.
var previous_mouse:=Input.MOUSE_MODE_VISIBLE
var speed:=0.
var extension:=1.
var kick:=Vector3.ZERO
var kick_velocity:=Vector3.ZERO
var notice:=0.
var steering_lead:=0.

func cycle(game):
	release()
	mode=(mode+1)%REAR
	game.close_view=mode==CLOSE
	notice=1.6

func release():
	if dragging:Input.mouse_mode=previous_mouse
	dragging=false

func mouse(event:InputEvent):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		if not event.pressed:
			release()
		elif not dragging:
			previous_mouse=Input.mouse_mode
			dragging=true
			mouse_yaw=orbit
			mouse_pitch=elevation
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	elif dragging and event is InputEventMouseMotion:
		mouse_yaw=wrapf(mouse_yaw-event.relative.x*.005,-PI,PI)
		mouse_pitch=clampf(mouse_pitch+event.relative.y*.004,-.18,.85)

func update(game,weight:float):
	if dragging and not game.get_window().has_focus():release()
	var horizontal:=int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT))
	place(game,weight,horizontal,Input.is_key_pressed(KEY_DOWN),Input.is_key_pressed(KEY_UP))

func motion(game,dt:float,snap:bool):
	var drive=game.drive
	var impulse:Vector3=drive.camera_impulse
	drive.camera_impulse=Vector3.ZERO
	if snap:
		kick=Vector3.ZERO
		kick_velocity=Vector3.ZERO
		speed=game.velocity.length()
		steering_lead=0.
		extension=1.
		return
	kick_velocity+=impulse
	kick_velocity-=dt*(kick*172.+kick_velocity*15.)
	kick=(kick+kick_velocity*dt).limit_length(.21)
	speed=lerpf(speed,game.velocity.length(),1.-exp(-dt*4.5))
	steering_lead=lerpf(steering_lead,clampf(drive.yaw,-1.,1.)*smoothstep(2.,16.,speed),1.-exp(-dt*5.))

# Terrain and roadside objects use analytic contacts in this game. Sweep
# the camera arm against those contacts, allowing for the smaller camera.
func blocked(game,point:Vector3,highway:bool)->bool:
	var q:=Vector2(point.x,point.z)
	var floor_y:float=game.land.ground(q) if highway else game.road_point(q).y
	if point.y<floor_y+.28:return true
	if highway:
		var s:float=game.land.base-q.y
		if game.land.covered(s) and point.y>floor_y+5.25:return true
		if absf(s-game.land.station_s(s))<50.:
			var stop=game.land.stations.get(floori(game.land.station_s(s)/256.))
			if stop:
				var local:Vector3=stop.to_local(point)
				if absf(local.x)<13.4 and absf(local.z)<6.9 and local.y>4.79:return true
				if stop.contact(point).length_squared()>.28:return true
		return game.land.contact(q).length_squared()>.25
	if game.on_deck and minf(absf(q.x+350.),absf(q.x+1575.))<7.:return false
	return game.land.collision(q).length_squared()>.3

func clear_arm(game,anchor:Vector3,desired:Vector3,dt:float)->Vector3:
	var arm:=desired-anchor
	var length:=arm.length()
	var count:=maxi(1,ceili(length/.38))
	var highway:bool="mission" in game
	var limit:=1.
	for i in range(1,count+1):
		var t:=float(i)/count
		if blocked(game,anchor+arm*t,highway):
			limit=maxf(0.,float(i-1)/count-.08/maxf(length,.1))
			break
	# Pull in immediately on contact, ease out after passing the obstruction.
	extension=minf(limit,extension+dt*1.8)
	var result:=anchor+arm*extension
	if length*extension<2.55:
		var lift:=Vector3.UP*(2.55-length*extension)*.82
		for i in range(1,7):
			var test:=anchor+arm*extension+lift*float(i)/6.
			if blocked(game,test,highway):break
			result=test
	return result

func place(game,weight:float,horizontal:int,rear:bool,forward:bool):
	var car:Node3D=game.truck
	var cam:Camera3D=game.cam
	var snap:=weight>=.999
	var dt:=clampf(-log(maxf(.00001,1.-weight))/7.,.001,.04) if not snap else 1./60.
	if snap:release()
	notice=maxf(0.,notice-dt)
	motion(game,dt,snap)
	var rush:=smoothstep(5.,69.,speed)
	var glance:=rear or horizontal!=0 or dragging
	var view:=mode
	if glance:view=CLOSE if mode==CLOSE else FAR
	elif forward:view=BONNET
	elif preload("res://preferences.gd").held(KEY_B):view=REAR
	if car.basis.y.y<.55 and view>=COCKPIT:view=FAR
	var cut:=active!=view or snap
	active=view
	hood=view==BONNET
	var target:=horizontal*PI*.5
	if rear:target=PI-horizontal*PI*.25
	elif forward:target*=.5
	if dragging:target=mouse_yaw
	var response:=1.-pow(1.-weight,3.7)
	orbit=wrapf(lerp_angle(orbit,target,response),-PI,PI)
	elevation=lerpf(elevation,mouse_pitch if dragging else 0.,response)
	if absf(orbit)<.001:orbit=0.
	if absf(elevation)<.001:elevation=0.
	looking=glance or orbit!=0. or elevation!=0. or view==REAR
	var fov:float=BASE_FOV[view]+FOV_GAIN[view]*rush
	cam.near=.028 if view>=COCKPIT else .12
	var lean:Vector3=game.drive.tilt
	if view>=COCKPIT:
		var pos:=Vector3(.36,1.215,.035)
		var pitch:=-.13
		var yaw:=-steering_lead*.055
		var movement:=.24
		match view:
			BONNET:
				pos=Vector3(0,1.092,-.925)
				pitch=-.094
				movement=.14
			BUMPER:
				pos=Vector3(0,.54,-2.235)
				pitch=-.027
				movement=.1
			REAR:
				pos=Vector3(0,1.12,2.27)
				pitch=-.082
				yaw=PI
				movement=.09
		pos.y+=game.truck.eye_offset if view!=BUMPER else 0.
		pos+=kick*movement
		cam.position=car.to_global(pos)
		cam.basis=car.basis*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch-lean.x*.43)*Basis(Vector3.BACK,-lean.z*.55)
	else:
		var close:=view==CLOSE
		var back:=car.basis.z.normalized()
		var forward_speed:float=-game.velocity.dot(Vector2(back.x,back.z))
		if forward_speed>4. and not glance:
			var trail:=Vector3(-game.velocity.x,0,-game.velocity.y).normalized()
			back=back.lerp(trail,.24*smoothstep(4.,23.,speed)).normalized()
		var distance:float=(4.95 if close else 7.22)+rush*.65
		var height:float=(2.45 if close else 3.18)+rush*.22
		var desired:=back*distance+Vector3.UP*height
		boom=desired if cut else boom.lerp(desired,weight)
		var blend:=smoothstep(0.,1.25,absf(orbit))
		var stable:=back
		if not glance and not cut:
			stable.y=lerpf(back.y,(boom.y-height)/distance,.82*rush)
		var radial:=stable.normalized().rotated(Vector3.UP,orbit)
		var arm:=radial*(5.55+.5*absf(sin(orbit)))+Vector3.UP*1.57
		var anchor:=car.position+Vector3.UP*clampf(1.1-game.drive.air*.12,.68,1.1)
		if car.basis.y.y<0.:anchor=car.position
		var offset:=boom.rotated(Vector3.UP,orbit).lerp(arm,blend)-Vector3.UP*1.1
		offset=offset.rotated(Vector3.UP.cross(radial).normalized(),-elevation)
		var aim:=anchor+Vector3.UP*lerpf(.32,-.31,blend)-radial*lerpf(2.45+.8*rush,0.,blend)
		aim+=car.basis.x*steering_lead*.74*(1.-blend)
		var eye:=anchor+offset+car.basis*kick+Vector3.UP*(-lean.y*.58+lean.x*.9)
		cam.position=clear_arm(game,anchor,eye,dt)
		if cam.position.distance_squared_to(aim)>.001:
			cam.look_at(aim,Vector3.UP)
			cam.rotate_object_local(Vector3.BACK,lean.z*(.16-.1*rush)+kick.x*.08)
		fov=lerpf(fov,48.+rush*4.,blend)
	cam.fov=fov if cut else lerpf(cam.fov,fov,1.-exp(-dt*6.))
	if cut:cam.reset_physics_interpolation()
