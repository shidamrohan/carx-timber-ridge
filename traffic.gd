extends Node3D
const Fly=preload("res://flyover.gd")
const LENGTH:=[4.44,8.4,10.6]
const HUBS:=[Vector2(3900,-2100),Vector2(-800,2700)]
var models:=preload("res://traffic_models.gd").new()
var game
var land
var highway:bool
var grid:={}
var fleet:=[]
var lights:=[]
var walkers:=[]
var clock:=0.
var refresh:=0.
var serial:=0
var district:=-1
var town_layer:=Node3D.new()
var ambient:=[]
var obstacle_velocity:=Vector2.ZERO
var traffic_sound:=AudioStreamPlayer3D.new()

func _ready():
	game=get_parent()
	land=game.land
	highway="mission" in game
	add_child(town_layer)
	if not highway:
		for id in land.roads.lines.size():
			if land.roads.tiers[id]==4 or land.roads.NAMES[id].contains("ramp"):continue
			var line:PackedVector2Array=land.roads.lines[id]
			for i in range(0,line.size(),3):
				var key:=Vector2i((line[i]/256.).floor())
				if not grid.has(key):grid[key]=[]
				grid[key].append(Vector2i(id,i))
		for j in HUBS.size():
			var pair:=[3,land.roads.NAMES.find("Sandstone Road")] if j==0 else [10,land.roads.NAMES.find("Willow Parkway")]
			for phase in 2:
				if pair[phase]>=0:signals(HUBS[j],pair[phase],phase)
	for key in ["breeze","birds","rainfall","city"]:
		var audio:=AudioStreamPlayer.new()
		audio.stream=sound(key)
		audio.volume_db=-65.
		add_child(audio)
		audio.play()
		ambient.append(audio)
	traffic_sound.stream=sound("passing")
	traffic_sound.max_distance=85.
	traffic_sound.unit_size=8.
	traffic_sound.volume_db=-60.
	add_child(traffic_sound)
	traffic_sound.play()

func sound(key:String)->AudioStream:
	var path:="res://vehicle_audio/"+key+".wav"
	var audio:AudioStreamWAV=load(path) if ResourceLoader.exists(path) else AudioStreamWAV.load_from_file(path)
	audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.loop_end=audio.get_length()*audio.mix_rate
	return audio

func center(id:int,s:float)->Vector2:
	if highway:return Vector2(land.axis(s).x,land.base-s)
	return land.roads.sample(id,s/land.roads.lengths[id][-1])

func tangent(id:int,s:float)->Vector2:
	return (center(id,s+3.)-center(id,s-3.)).normalized()

func lane_point(id:int,s:float,dir:int,lane:float)->Vector2:
	return center(id,s)-tangent(id,s).orthogonal()*dir*lane

func point(id:int,p:Vector2)->Vector3:
	var v:Vector3=land.point(p)
	if not highway and id>=0 and land.roads.NAMES[id]!="Crossvale H4":
		var rel:=p-Fly.nearest(p)
		if absf(rel.x)<7.1 and absf(rel.y)<88.:v.y+=Fly.lift(p)
	return v

func pose(a):
	a.p=lane_point(a.id,a.s,a.dir,a.lane)
	var tip:=lane_point(a.id,a.s+2.*a.dir,a.dir,a.lane)
	var tail:=lane_point(a.id,a.s-2.*a.dir,a.dir,a.lane)
	a.f=(tip-tail).normalized()
	var axis:=point(a.id,tip)-point(a.id,tail)
	var pos:=point(a.id,a.p)
	if axis.length_squared()>.001:a.node.transform=Transform3D(Basis.looking_at(axis),pos)

func spawn(id:int,s:float,dir:int,lane:float,kind:int,cruise:float):
	var node:=models.model(kind,serial)
	add_child(node)
	var lamp:=models.lamps(node,kind)
	var a:={"probe":0.,"block":INF,"turn":0.,"id":id,"s":s,"dir":dir,"lane":lane,"goal":lane,"kind":kind,"node":node,"lamp":lamp.mesh.material,"cruise":cruise,"speed":cruise,"half":float(LENGTH[kind])*.5,"serial":serial,"cool":0.}
	serial+=1
	pose(a)
	fleet.append(a)
	return a

func nearest(p:Vector2)->Dictionary:
	if highway:return {0:land.base-p.y}
	var result:={}
	var best:={}
	var cell:=Vector2i((p/256.).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for entry in grid.get(cell+Vector2i(x,y),[]):
				var d:=p.distance_squared_to(land.roads.lines[entry.x][entry.y])
				if d<minf(250.*250.,best.get(entry.x,INF)):
					best[entry.x]=d
					result[entry.x]=land.roads.lengths[entry.x][entry.y]
	return result

func arterial(id:int)->bool:
	return highway or land.roads.tiers[id]==1

func outer(id:int)->float:
	if highway:return 6.
	return [0.,8.5,2.2,1.85][land.roads.tiers[id]]

func populate():
	var paths:=nearest(game.p)
	var count:int=[12,7,10,6][land.region(land.base-game.p.y)] if highway else (12 if district>=0 else (5 if game.p.x>2600. else 8))
	for j in 60:
		if fleet.size()>=count or paths.is_empty():break
		var id:int=paths.keys()[j%paths.size()]
		var dir:=1 if (j/paths.size())%2==0 else -1
		var large:=arterial(id)
		var lane:=outer(id)
		if large and j%4>=2:lane-=4. if highway else 3.
		var kind:int=[0,1,0,2,0,0,1][serial%7]
		if not large and land.roads.tiers[id]==3 and kind==1:kind=0
		var radius:=((74. if fleet.size()<4 else 155.)+float((j*47+serial*21)%148)) if clock<1. or fleet.size()<3 else 228.+float(j*11%90)
		var s:float=paths[id]+radius*(1 if (j/4)%2==0 else -1)
		if not highway and id>=land.roads.CIRCUITS and (s<10. or s>land.roads.lengths[id][-1]-10.):continue
		var p:=lane_point(id,s,dir,lane)
		if p.distance_to(game.p)<60. or p.distance_to(game.p)>350.:continue
		var clear:=true
		for b in fleet:
			if p.distance_to(b.p)<26.:clear=false
		if not clear:continue
		var cruise:float=[32.,20.,23.][kind] if large else (10. if land.roads.tiers[id]==3 else 16.)
		spawn(id,s,dir,lane,kind,cruise)

func signals(hub:Vector2,id:int,phase:int):
	var line:PackedVector2Array=land.roads.lines[id]
	var idx:=0
	for i in line.size():
		if line[i].distance_squared_to(hub)<line[idx].distance_squared_to(hub):idx=i
	if line[idx].distance_to(hub)>12.:return
	var cross_s:float=land.roads.lengths[id][idx]
	for dir in [-1,1]:
		var s:float=cross_s-dir*13.
		var p:=lane_point(id,s,dir,land.roads.WIDTHS[id]+.65)
		var f:Vector2=tangent(id,s)*dir
		var pole:=models.model(6,0)
		add_child(pole)
		pole.transform=Transform3D(Basis.looking_at(Vector3(f.x,0,f.y)),land.point(p))
		pole.visibility_range_end=300.
		lights.append({"id":id,"dir":dir,"s":s,"phase":phase,"lamp":models.lamps(pole,6),"stop":true})

func cycle():
	for light in lights:
		var t:=fposmod(clock+light.phase*14.,28.)
		var state:=0 if t<10. else (1 if t<13. else 2)
		light.stop=state!=0
		var lamp:MeshInstance3D=light.lamp
		lamp.position=Vector3(0,2.95+state*.39,.18)
		var mat:StandardMaterial3D=lamp.mesh.material
		mat.albedo_color=[Color("14ff82"),Color("ffb514"),Color("ff1914")][state]
		mat.emission=mat.albedo_color
		mat.emission_energy_multiplier=2.

func free_lane(a,lane:float)->bool:
	var p:=lane_point(a.id,a.s,a.dir,lane)
	if p.distance_to(game.p)<26.:return false
	for b in fleet:
		if b.serial==a.serial:continue
		if p.distance_to(b.p)<38. and (b.id!=a.id or (b.dir==a.dir and (absf(b.lane-lane)<2.6 or absf(b.goal-lane)<2.6))):return false
	return true

func join_road(a):
	var end:=center(a.id,0. if a.dir<0 else land.roads.lengths[a.id][-1])
	var best:=-INF
	var paths:=nearest(end)
	a.exit={"id":a.id,"dir":-a.dir,"s":a.s,"lane":outer(a.id),"p":lane_point(a.id,a.s,-a.dir,outer(a.id))}
	for id in paths:
		if id==a.id:continue
		var line:PackedVector2Array=land.roads.lines[id]
		var at:int=land.roads.lengths[id].bsearch(paths[id])
		for i in range(maxi(0,at-4),mini(at+5,line.size())):
			if line[i].distance_to(end)>9.:continue
			var s:float=land.roads.lengths[id][i]
			for dir in [-1,1]:
				var dest:=lane_point(id,s+dir*13.,dir,outer(id))
				if dest.distance_to(end)<10.:continue
				var score:float=a.f.dot(tangent(id,s)*dir)-.1*end.distance_to(line[i])
				if score>best:
					best=score
					a.exit={"id":id,"s":s+dir*13.,"dir":dir,"lane":outer(id),"p":dest}
	a.start=a.p
	a.bend=end
	a.turn=.001
	a.duration=maxf(2.,a.p.distance_to(a.exit.p)/6.)

func junction_turn(a,dt:float):
	if a.p.distance_to(game.p)<7. and (game.p-a.p).dot(a.f)>0.:return
	for b in fleet:
		if b.serial!=a.serial and b.p.distance_to(a.p)<a.half+b.half+2. and (b.p-a.p).dot(a.f)>0. and (b.turn==0. or b.serial<a.serial):return
	a.turn=minf(1.,a.turn+dt/a.duration)
	var q:Vector2=a.start.lerp(a.bend,a.turn).lerp(a.bend.lerp(a.exit.p,a.turn),a.turn)
	if q.distance_to(a.p)>.0001:
		a.f=(q-a.p).normalized()
		a.node.transform=Transform3D(Basis.looking_at(Vector3(a.f.x,0,a.f.y)),land.point(q))
	a.p=q
	if a.turn>=1.:
		a.merge(a.exit,true)
		a.turn=0.
		a.goal=a.lane
		a.cruise=22. if arterial(a.id) else 13.
		a.speed=5.
		pose(a)

func move(a,dt:float):
	if a.turn>0.:
		junction_turn(a,dt)
		return
	var target:float=a.cruise
	var gap:=INF
	var lead:=0.
	a.cool-=dt
	var right:Vector2=-a.f.orthogonal()
	var player:Vector2=game.p-a.p
	if absf(player.dot(right))<2.25 and player.dot(a.f)>0. and absf(game.truck.position.y-a.node.position.y)<2.6:
		gap=player.dot(a.f)-a.half-2.3
		lead=maxf(0.,game.velocity.dot(a.f))
	for b in fleet:
		if b.serial==a.serial:continue
		var rel:Vector2=b.p-a.p
		var dist:float=rel.dot(a.f)
		if dist<=0. or dist>85.:continue
		if b.id!=a.id and b.speed>1. and a.speed>1.:
			# Predict an unsignalled crossing and yield to the first arrival.
			var crossing:float=a.f.cross(b.f)
			if absf(crossing)>.3:
				var here:float=rel.cross(b.f)/crossing
				var there:float=rel.cross(a.f)/crossing
				var eta:float=here/a.speed
				var other:float=there/b.speed
				if here>5. and there>0. and eta<4. and absf(eta-other)<1.25 and (other<eta-.12 or (absf(eta-other)<=.12 and b.serial<a.serial)):
					if here-a.half-4.<gap:
						gap=here-a.half-4.
						lead=0.
		if b.id==a.id:
			if b.dir!=a.dir or absf(b.lane-a.lane)>2.5:continue
		elif absf(rel.dot(right))>2.6 or absf(a.node.position.y-b.node.position.y)>2.:continue
		var room:float=dist-b.half-a.half
		if room<gap:
			gap=room
			lead=maxf(0.,a.f.dot(b.f)*b.speed)
	# Stagger static checks and use the same obstacle data as the player.
	a.probe-=dt
	if a.probe<=0.:
		a.probe=.17+.014*(a.serial%5)
		a.block=INF
		if not highway:
			for metres in range(4,65,4):
				var check:=lane_point(a.id,a.s+a.dir*metres,a.dir,a.lane)
				if not land.collision(check).is_zero_approx():
					a.block=metres-a.half
					break
	else:a.block-=a.speed*dt
	if a.block<gap:
		gap=a.block
		lead=0.
	var normal:=outer(a.id)
	if arterial(a.id) and a.cool<=0.:
		var inner:=normal-(4. if highway else 3.)
		if gap<62. and lead<target-1. and a.lane==normal and free_lane(a,inner):
			a.goal=inner
			a.cool=4.
		elif gap>55. and a.lane==inner and free_lane(a,normal):
			a.goal=normal
			a.cool=3.
	for light in lights:
		if light.id==a.id and light.dir==a.dir and light.stop:
			var left:float=(light.s-a.s)*a.dir-a.half
			if left>=0. and left<gap:
				gap=left
				lead=0.
	if gap<90.:
		target=minf(target,sqrt(maxf(0.,lead*lead+10.*(gap-2.5))))
		target=minf(target,maxf(0.,lead+(gap-3.-a.speed*.55)*1.5))
	if not highway and a.id>=land.roads.CIRCUITS and not land.roads.lines[a.id][0].is_equal_approx(land.roads.lines[a.id][-1]):
		var left:float=land.roads.lengths[a.id][-1]-a.s if a.dir>0 else a.s
		if left<30.:target=minf(target,7.)
		if left<10. and gap>8.:
			join_road(a)
			return
	if highway and land.kind(floori((a.s+a.dir*55.)/256.))=="Ghat":target=minf(target,17.)
	var old:float=a.speed
	a.speed=move_toward(old,target,dt*(9. if gap<12. else 5.5) if old>target else dt*2.6)
	a.lamp.albedo_color=Color("960819")
	a.lamp.emission=Color("ff1018")
	a.lamp.emission_energy_multiplier=2. if target<old-.1 or a.speed<.3 else .12+game.climate.darkness*.52
	a.lane=move_toward(a.lane,a.goal,dt*1.75)
	a.s+=a.dir*a.speed*dt
	if not highway and (a.id<land.roads.CIRCUITS or land.roads.lines[a.id][0].is_equal_approx(land.roads.lines[a.id][-1])):
		a.s=fposmod(a.s,land.roads.lengths[a.id][-1])
	pose(a)


const TOWNS:=[Vector2(-3800,-3600),Vector2(-2000,4100),Vector2(3700,-700),Vector2(-800,2700)]
var parking:=[]
var previous_base:=0

func park(p:Vector2,f:Vector2):
	var car:=models.model(0,parking.size()+1)
	town_layer.add_child(car)
	car.transform=Transform3D(Basis.looking_at(Vector3(f.x,0,f.y)),land.point(p))
	parking.append({"node":car,"p":p,"f":f,"half":2.22,"kind":0})

func neighborhood():
	var index:=-1
	if highway:
		var s:float=land.base-game.p.y
		if absf(s-land.station_s(s))<180.:index=roundi(land.station_s(s))+10000000
	else:
		for i in TOWNS.size():
			if game.p.distance_to(TOWNS[i])<320.:index=i
	if index==district and (not highway or previous_base==land.base):return
	district=index
	for child in town_layer.get_children():child.queue_free()
	parking.clear()
	walkers.clear()
	if index==-1:return
	if highway:
		var stop:float=land.station_s(land.base-game.p.y)
		var origin:=center(0,stop)+Vector2(32,0)
		park(origin+Vector2(18,-12.85),Vector2.RIGHT)
		return
	var hub:Vector2=TOWNS[index]
	var id:int=land.roads.NAMES.find(["Timberline","Vale Market","Basin Spur","Willow Parkway"][index])
	if id<0:return
	var line:PackedVector2Array=land.roads.lines[id]
	var idx:=0
	for i in line.size():
		if line[i].distance_squared_to(hub)<line[idx].distance_squared_to(hub):idx=i
	var mid:float=land.roads.lengths[id][idx]
	var width:float=land.roads.WIDTHS[id]
	for side in [-1,1]:
		for k in [-76.,-37.,36.,72.]:
			var p:=lane_point(id,mid+k,side,width+1.6)
			if land.roads.kind(p)<2 and land.collision(p).is_zero_approx() and not land.wet(p):
				park(p,tangent(id,mid+k)*side)
			var clear:=true
			for j in range(-12,13,2):
				var q:=lane_point(id,mid+k+j,side,width+3.6)
				if land.roads.kind(q)>=2 or land.wet(q) or not land.collision(q).is_zero_approx():clear=false
			if not clear:continue
			var person:=models.model(3,walkers.size())
			town_layer.add_child(person)
			for i in 4:
				var limb:=models.model(4 if i<2 else 5,walkers.size())
				person.add_child(limb)
				limb.position=Vector3((-1 if i%2 else 1)*(.1 if i<2 else .231),.69 if i<2 else 1.28,0)
			walkers.append({"node":person,"id":id,"s":mid+k,"side":side,"offset":width+3.6,"phase":walkers.size()*4.1})

func walk():
	for w in walkers:
		var t:=fposmod(clock*1.25+w.phase,48.)
		var s:float=w.s+12.-absf(24.-t)
		var p:=lane_point(w.id,s,w.side,w.offset)
		var f:=tangent(w.id,s)*(1. if t<24. else -1.)
		var stride:=sin(t*4.8)
		w.node.visible=p.distance_squared_to(game.p)>8.
		w.node.transform=Transform3D(Basis.looking_at(Vector3(f.x,0,f.y)),land.point(p)+Vector3.UP*.032*absf(stride))
		for i in 4:w.node.get_child(i).rotation.x=stride*[.5,-.5,-.31,.31][i]

func contact(q:Vector2)->Vector2:
	obstacle_velocity=Vector2.ZERO
	if game.drive.air>1.5:return Vector2.ZERO
	for group in [fleet,parking]:
		for a in group:
			var rel:Vector2=q-a.p
			if rel.length_squared()>52. or absf(game.truck.position.y-a.node.position.y)>2.6:continue
			var v:Vector2=rel-a.f*clampf(rel.dot(a.f),-a.half+.88,a.half-.88)
			var size:=1.83 if a.kind==0 else 2.08
			if v.length_squared()<size*size:
				obstacle_velocity=a.f*a.get("speed",0.)
				return (v.normalized() if not v.is_zero_approx() else a.f.orthogonal())*(size-v.length())
	return Vector2.ZERO

func mix_audio(dt:float):
	var weather=game.climate
	var enclosed:bool=game.views.active==game.views.COCKPIT or weather.covered
	var levels:=[.072,.038*weather.daylight*(1.-weather.intensity),.17*weather.intensity,.115 if district!=-1 else .0]
	for i in ambient.size():
		var db:=linear_to_db(maxf(.0002,levels[i]))-(9. if enclosed else 0.)
		ambient[i].volume_db=lerpf(ambient[i].volume_db,db,1.-exp(-dt*3.))
	var distance:=84.
	var near
	for a in fleet:
		var gap:float=game.p.distance_to(a.p)
		if gap<distance:
			distance=gap
			near=a
	if near:
		traffic_sound.position=near.node.position
		traffic_sound.pitch_scale=.75+near.speed*.018
	traffic_sound.volume_db=lerpf(traffic_sound.volume_db,(-22. if enclosed else -14.) if near else -60.,1.-exp(-dt*8.))

func _physics_process(dt):
	if not game.is_physics_processing():return
	if highway:
		if game.result!="":return
	elif game.map_open:return
	tick(dt)

func tick(dt:float):
	clock+=dt
	refresh-=dt
	if highway and previous_base!=land.base:
		for a in fleet:pose(a)
		neighborhood()
		previous_base=land.base
		refresh=0.
	if refresh<=0.:
		refresh=.55
		for a in fleet.duplicate():
			if game.p.distance_to(a.p)>375.:
				a.node.queue_free()
				fleet.erase(a)
		neighborhood()
		populate()
	cycle()
	for a in fleet:move(a,dt)
	walk()
	mix_audio(dt)
