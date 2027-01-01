extends RefCounted

signal sound_event(key:String,gain:float,pitch:float)
var ignition:=true
var in_water:=false

# SI units. Wheel order follows the Evo's four hub pivots: FL, RL, FR, RR.
const RATIOS := [3.17,2.93,1.95,1.45,1.14,.92,.761]
const FINAL := 4.45
const MASS := 1380.
const TYRE := .33285
const LIMIT := 7650.
const IDLE := 900.
const RPM_PER_MS := FINAL*60./(TAU*TYRE)
const TRACK := 1.554
const BASE := 2.51
const CG := .52
const G := 9.81
const SYSTEMS := ["AWD","RWD","FWD"]
const FRONT_SHARE := [.48,0.,1.]
const RESISTANCE := [.19,.59,1.58,1.86,.94,.33]
const RPM_POINTS := [900.,2000.,3000.,3500.,4500.,5500.,6300.,7000.,7650.]
const TORQUE_NM := [163.,244.,349.,383.,372.,349.,315.,272.,214.]
var mass_kg:=MASS
var radius:=TYRE
var rpm_factor:=RPM_PER_MS
var cg_height:=CG
var ride_height:=0.
var loose_bonus:=1.
var power_scale:=1.
var automatic:=true
var drivetrain:=0
var abs_enabled:=true
var tc_enabled:=true
var rays:=preload("res://wheel_rays.gd").new()
var esc_enabled:=true
var esc_active:=false
var tuning:=false
var diff_lock:=.46
var anti_roll:=7800.
var boost:=0.
var clutch_pedal:=0.
var clutch:=1.
var air_pitch:=0.
var drive_split:=[.24,.26,.24,.26]
var wheel_slip:=[0.,0.,0.,0.]
var wheel_angle:=[0.,0.,0.,0.]
var tc_active:=false
var abs_active:=false
var gear:=1
var rpm:=IDLE
var engine_torque:=0.
var horsepower:=0.
var shift_time:=0.
var steer:=0.
var steer_angle:=0.
var yaw:=0.
var slip:=0.
var braking:=false
var stop_only:=false
var road_frame:=Basis.IDENTITY
var last_center:=Vector3.ZERO
var frame_ready:=false
var pace_ms:=0.
var hold:=0.
var travel:=0.
var tilt:=Vector3.ZERO
var spring_velocity:=Vector3.ZERO
var acceleration:=Vector2.ZERO
var loads:=[.29,.21,.29,.21]
var grip_scale:=[1.,1.,1.,1.]
var spin_speed:=[0.,0.,0.,0.]
var spin_angle:=[0.,0.,0.,0.]
var compression:=[0.,0.,0.,0.]
var damper:=[0.,0.,0.,0.]
var notice:=0.
var surface:=0
var slip_angle:=0.
var air:=0.
var vertical:=0.
var last_ground:=INF
var cooldown:=0.
var roll:=0.
var roll_rate:=0.
var impact_delay:=0.
var camera_impulse:=Vector3.ZERO
var overturned:=false
var air_basis:=Basis.IDENTITY
var last_dt:=1./60.

func reset():
	in_water=false
	rays.contact.fill(true)
	rays.distance.fill(0.)
	wheel_slip.fill(0.)
	wheel_angle.fill(0.)
	esc_active=false
	air_pitch=0.
	boost=0.
	clutch_pedal=0.
	clutch=1.
	gear=1
	rpm=IDLE
	engine_torque=0.
	horsepower=0.
	shift_time=0.
	steer=0.
	steer_angle=0.
	yaw=0.
	slip=0.
	slip_angle=0.
	braking=false
	stop_only=false
	frame_ready=false
	pace_ms=0.
	tc_active=false
	abs_active=false
	hold=0.
	travel=0.
	tilt=Vector3.ZERO
	spring_velocity=Vector3.ZERO
	acceleration=Vector2.ZERO
	for values in [spin_speed,spin_angle,compression,damper]:values.fill(0.)
	grip_scale.fill(1.)
	loads=[.29,.21,.29,.21]
	air=0.
	vertical=0.
	last_ground=INF
	cooldown=0.
	roll=0.
	roll_rate=0.
	impact_delay=0.
	camera_impulse=Vector3.ZERO
	overturned=false
	air_basis=Basis.IDENTITY

func configure(key:Key)->bool:
	match key:
		KEY_V:drivetrain=(drivetrain+1)%3
		KEY_J:abs_enabled=not abs_enabled
		KEY_K:tc_enabled=not tc_enabled
		KEY_Z:esc_enabled=not esc_enabled
		KEY_F10:tuning=not tuning
		KEY_BRACKETLEFT,KEY_BRACKETRIGHT:
			diff_lock=clampf(diff_lock+(.05 if key==KEY_BRACKETRIGHT else -.05),0.,1.)
		KEY_COMMA,KEY_PERIOD:
			anti_roll=clampf(anti_roll+(600. if key==KEY_PERIOD else -600.),0.,18000.)
		_:return false
	notice=2.5
	return true

func change(delta:int,speed:float):
	if not ignition or gear==0 or shift_time>0.:return
	var next:=clampi(gear+delta,1,RATIOS.size()-1)
	if next==gear or (delta<0 and absf(speed)*RATIOS[next]*rpm_factor>LIMIT):return
	gear=next
	shift_time=.145
	sound_event.emit("shift",.23,1.08 if delta>0 else .86)

func torque(revs:float)->float:
	for i in range(1,RPM_POINTS.size()):
		if revs<=RPM_POINTS[i]:
			return power_scale*lerpf(TORQUE_NM[i-1],TORQUE_NM[i],clampf(inverse_lerp(RPM_POINTS[i-1],RPM_POINTS[i],revs),0.,1.))
	return 0.

func power_hp(revs:float)->float:
	return torque(revs)*revs*TAU/(60.*745.7)

func share(i:int)->float:
	var front:float=FRONT_SHARE[drivetrain]
	return .5*(front if i%2==0 else 1.-front)

# Bias each driven axle towards the tyre with usable load and less wheelspin.
# A zero lock setting gives equal axle torque. Both sides always sum to axle input.
func differential():
	for i in 2:
		var left:float=loads[i]*grip_scale[i]/(1.+absf(spin_speed[i])*.18)
		var right:float=loads[i+2]*grip_scale[i+2]/(1.+absf(spin_speed[i+2])*.18)
		var bias:=0. if left+right<.001 else diff_lock*(left-right)/(left+right)
		drive_split[i]=share(i)*(1.+bias)
		drive_split[i+2]=share(i)*(1.-bias)

func engine(dt:float,speed:float,pedal:float,hand:bool,flying:bool)->float:
	var pace:=absf(speed)
	var changing:=pedal!=0. and (pedal<0.)!=(gear==0)
	braking=hand or pedal*speed<-.02 or changing
	if changing and pace<.15 and not stop_only:
		hold+=dt
		if hold>=.22:
			gear=0 if pedal<0 else 1
			sound_event.emit("shift",.19,.83)
			hold=0.
	else:hold=0.
	var throttle:=0. if changing or pedal*speed<-.02 else absf(pedal)
	shift_time=maxf(0.,shift_time-dt)
	var driven:=pace
	for i in 4:driven+=share(i)*absf(spin_speed[i])
	var shaft:float=driven*RATIOS[gear]*rpm_factor
	if automatic and gear>0 and not flying and clutch_pedal<.1:
		if shaft>7000. and slip<.23:change(1,speed)
		elif shaft<(3150. if throttle>0. else 1920.):change(-1,speed)
	var target:=maxf(IDLE+throttle*2100.,shaft)
	var free_rev:=IDLE+throttle*(LIMIT-IDLE)
	var coupling:=0. if shift_time>.055 else 1.-clutch_pedal
	clutch=minf(coupling,clutch+dt*9.)
	target=lerpf(free_rev,target,clutch) if not flying else free_rev
	if shift_time>0.:target=maxf(IDLE,pace*RATIOS[gear]*rpm_factor)
	rpm=lerpf(rpm,minf(target,LIMIT),1.-exp(-dt*14.))
	# The torque table is the full-boost envelope, not additional boost.
	var demand:=throttle*smoothstep(1400.,3300.,rpm)*clutch if shift_time<=0. and not flying else 0.
	boost=lerpf(boost,demand,1.-exp(-dt*(4.8 if demand>boost else 10.)))
	engine_torque=torque(rpm)*throttle*(.74+.26*boost)
	if shift_time>0. or (shaft>=LIMIT and clutch>.5) or (gear==0 and pace>12.):engine_torque=0.
	horsepower=engine_torque*rpm*TAU/(60.*745.7)
	return clutch*engine_torque*RATIOS[gear]*FINAL*.89/radius*(-1. if gear==0 else 1.)

func weight_transfer():
	var front:=clampf(.58-acceleration.x*cg_height/(BASE*G),.19,.86)
	var transfer:=acceleration.y*cg_height/(TRACK*G)
	var total:=0.
	for i in 4:
		var axle:=front if i%2==0 else 1.-front
		var outer:=1. if i<2 else -1.
		var sprung:float=compression[i]*21500.+damper[i]*1650.
		var other:=i^2
		if rays.contact[other]:
			sprung+=anti_roll*(compression[i]-compression[other])*(1. if i%2==0 else .82)
		loads[i]=maxf(0.,axle*(.5+outer*transfer)+sprung/(mass_kg*G)) if rays.contact[i] else 0.
		total+=loads[i]
	for i in 4:loads[i]/=maxf(1.,total)

func step(dt:float,v:Vector2,heading:float,pedal:float,turn:float,hand:bool,grip:float,loose:bool,slope:float,water:bool,airborne:bool)->Vector2:
	last_dt=clampf(dt,.001,1./40.)
	notice=maxf(0.,notice-dt)
	in_water=water
	esc_active=false
	if not ignition:
		boost=0.
		clutch=0.
		rpm=0.
		engine_torque=0.
		horsepower=0.
		yaw=0.
		spin_speed.fill(0.)
		return Vector2.ZERO
	impact_delay=maxf(0.,impact_delay-dt)
	var f:=Vector2.from_angle(heading)
	var right:=-f.orthogonal()
	var speed:=v.dot(f)
	var side:=v.dot(right)
	var pace:=absf(speed)
	pace_ms=pace
	var flying:=airborne or air>.025
	abs_active=false
	tc_active=false
	slip_angle=atan2(side,maxf(pace,1.))
	if absf(roll)>.01 or absf(roll_rate)>.01:integrate_roll(dt,flying)
	var thrust:=engine(dt,speed,0. if overturned else pedal,hand,flying)
	var fast:=smoothstep(20.,58.,pace)
	var rate:=6. if turn*steer<=0. else lerpf(4.6,3.1,fast)
	steer=move_toward(steer,turn,dt*rate)
	steer_angle=steer*.55/(1.+.00335*pace*pace)
	if flying or absf(roll)>.72:
		loads.fill(0.)
		if flying and not overturned:
			air_pitch=move_toward(air_pitch,pedal*.21,dt*.56)
			roll_rate=clampf(roll_rate-turn*dt*1.8,-8.,8.)
			yaw+=turn*dt*.65
		yaw*=exp(-dt*(.3 if flying else 3.))
		travel=speed*dt
		for i in 4:
			var spin:float=rpm/(RATIOS[gear]*rpm_factor)*signf(thrust) if share(i)>0. and thrust!=0. else speed
			spin_angle[i]-=spin*dt/radius
		return v if flying else v.move_toward(Vector2.ZERO,dt*6.9)
	air_pitch=move_toward(air_pitch,0.,dt*2.)
	weight_transfer()
	differential()
	var fx:=0.
	var fy:=0.
	var moment:=0.
	var peak:=0.
	var service:=braking and pedal!=0. and (pedal*speed<0. or (pedal<0.)!=(gear==0))
	for i in 4:
		var front:=i%2==0
		var arm:=BASE*(.42 if front else -.58)
		var lateral:=TRACK*(-.5 if i<2 else .5)
		var angle:=steer_angle if front else 0.
		var local:=Vector2(speed-yaw*lateral,side+yaw*arm).rotated(-angle)
		# Modest aero load on pavement, limited to the tyre force circle.
		var grip_limit:=11.15*loose_bonus if loose else 12.45+.00037*pace*pace
		var cap:float=grip_limit*mass_kg*loads[i]*grip*grip_scale[i]*(.72 if water else 1.)
		var request:float=thrust*drive_split[i]
		var locked:=hand and not front
		var brake_force:=0.
		if service:
			var demand:=mass_kg*absf(pedal)*16.2*(.35 if front else .15)
			if abs_enabled and pace>1.:
				var reserve:=lerpf(.98,.80,smoothstep(.01,.115,absf(atan2(local.y,pace))))
				abs_active=abs_active or demand>cap*reserve
				brake_force=minf(demand,cap*reserve)
			else:
				locked=locked or demand>cap and pace>1.
				brake_force=minf(demand,cap)
		if locked:
			request=0.
			brake_force=cap*.72
		var excess:=maxf(0.,absf(request)-cap)
		if tc_enabled and excess>0. and not locked:
			tc_active=true
			request=signf(request)*cap*.95
		var spin_target:=0.
		if locked:spin_target=-local.x
		elif excess>0.:spin_target=signf(request)*minf(22.,excess*.0045 if not tc_enabled else 1.1)
		spin_speed[i]=lerpf(spin_speed[i],spin_target,1.-exp(-dt*15.))
		wheel_slip[i]=spin_speed[i]/maxf(5.,absf(local.x))
		var ratio:=absf(float(wheel_slip[i]))
		peak=maxf(peak,ratio)
		var sliding:=smoothstep(.1,.62,ratio)
		var longitudinal:=clampf(request,-cap,cap)*(1.-.23*sliding)-signf(local.x)*brake_force
		var lat_limit:=sqrt(maxf(0.,cap*cap-longitudinal*longitudinal))
		var alpha:=atan2(local.y,maxf(4.,absf(local.x)))
		wheel_angle[i]=alpha
		var lateral_force:float=-cap*tanh(alpha*(9. if loose else 14.))
		# Progressive grip loss past the peak slip angle, with some residual bite.
		lateral_force*=1.-.18*smoothstep(.18,.6,absf(alpha))
		lateral_force=clampf(lateral_force,-lat_limit,lat_limit)
		lateral_force*=.08 if locked else 1.-.66*sliding
		var force:=Vector2(longitudinal,lateral_force).rotated(angle)
		fx+=force.x
		fy+=force.y
		moment+=arm*force.y-lateral*force.x
		spin_angle[i]-=(local.x+spin_speed[i])*dt/radius
	slip=peak
	var ax:=fx/mass_kg-G*clampf(slope,-.8,.8)
	var ay:=fy/mass_kg
	var resistance:float=RESISTANCE[surface]+(.46 if pedal==0 else 0.)+pace*pace*(.00165 if loose else .000361)
	var next:=move_toward(speed+ax*dt,0.,resistance*dt)
	if (braking or thrust==0.) and (speed*next<0. or absf(next)<.15):next=0.
	if water:next*=exp(-dt*.78)
	side+=ay*dt
	if absf(side)<.008:side=0.
	# Tyre moments steer the car. A light yaw damper helps countersteering.
	# Bounded corrective yaw moment. Leave handbrake initiation unassisted.
	if esc_enabled and not hand and speed>5.:
		var reference:=clampf(speed*tan(steer_angle)/BASE,-G*grip/speed,G*grip/speed)
		var error:=yaw-reference-clampf(slip_angle,-.5,.5)*1.6
		var intervention:=smoothstep(.085,.29,absf(slip_angle))*smoothstep(.08,.48,absf(error))
		esc_active=intervention>.02
		moment-=clampf(error*4100.,-2800.,2800.)*intervention*minf(1.,grip)
	yaw+=moment/(2180.*mass_kg/1380.)*dt
	# As lock is released, countersteering transfers lateral authority back
	# to the front. Blend out this arcade assist once the rear hooks up.
	if esc_enabled and not hand and speed>3. and turn*slip_angle>0.:
		var counter:=smoothstep(.08,.38,absf(slip_angle))*absf(turn)
		yaw=lerpf(yaw,clampf(slip_angle*2.,-1.6,1.6),1.-exp(-dt*counter*8.))
	yaw*=exp(-dt*(.32 if hand else .84+fast*.58))
	yaw=clampf(yaw,-2.65,2.65)*smoothstep(.03,1.6,v.length())
	travel=dt*next
	acceleration=acceleration.lerp(Vector2((next-speed)/dt,ay).limit_length(15.),1.-exp(-12.*dt))
	var goal:=Vector3(clampf(acceleration.x*.004,-.052,.041),0.,clampf(ay*.006,-.083,.083))
	spring_velocity+=((goal-tilt)*165.-spring_velocity*18.)*dt
	tilt+=spring_velocity*dt
	tilt.y=clampf(tilt.y,-.095,.08)
	return f*next+right*side

func landing(impact_speed:float):
	sound_event.emit("landing",.52*smoothstep(1.,10.,impact_speed),1.08-minf(.3,impact_speed*.022))
	spring_velocity.y=-minf(2.5,impact_speed*.25)
	camera_impulse.y=-minf(3.5,impact_speed*.32)

func impact(v:Vector2,push:Vector2,heading:=0.,offset:=0.)->Vector2:
	var n:=push.normalized()
	var incoming:=v.dot(n)
	if incoming>=0.:return v
	var lateral:=n.dot(-Vector2.from_angle(heading).orthogonal())
	if impact_delay<=0.:
		sound_event.emit("hit",.64*smoothstep(1.,21.,-incoming),1.11-minf(.32,-incoming*.014))
		yaw=clampf(yaw*.42-offset*lateral*incoming*.21,-3.,3.)
		roll_rate=clampf(roll_rate+incoming*lateral*.19,-8.,8.)
		var longitudinal:=n.dot(Vector2.from_angle(heading))
		camera_impulse=Vector3(lateral,-.26,-longitudinal)*clampf(incoming*.17,-4.,0.)
		impact_delay=.18
	return v.slide(n)*.88-n*incoming*.16

func integrate_roll(dt:float,flying:bool):
	# Rock about the tyre edge, then pivot onto the roof beyond the tipping point.
	if not flying:
		var folded:=wrapf(roll+PI*.5,0.,PI)-PI*.5
		roll_rate-=dt*19.*sin(folded*2.)
		roll_rate*=exp(-dt*(1.05 if absf(roll_rate)>2. else 5.))
	roll=wrapf(roll+roll_rate*dt,-PI,PI)
	overturned=absf(roll)>PI*.5
	if absf(roll_rate)<.015 and absf(roll)<.015:
		roll_rate=0.
		roll=0.

func sample_grip(p:Vector2,heading:float,center_grip:float,sampler:Callable):
	var forward:=Vector2.from_angle(heading)
	for i in 4:
		var pt:=p+forward*(1.255 if i%2==0 else -1.255)-forward.orthogonal()*(-.777 if i<2 else .777)
		grip_scale[i]=sampler.call(pt)/maxf(.05,center_grip)

# Integrate in world height. A dropping road cannot pull an airborne car down.
func elevation(dt:float,ground:float,launch:=0.):
	cooldown=maxf(0.,cooldown-dt)
	if last_ground==INF:last_ground=ground
	var rise:=ground-last_ground
	var road_v:=rise/dt
	if air<=0. and cooldown<=0. and launch>0. and not overturned:
		vertical=maxf(vertical,road_v)+launch
		cooldown=1.5
	if air>0. or vertical-road_v>.72:
		air+=vertical*dt-.5*G*dt*dt-rise
		vertical-=G*dt
		if air<=0.:
			var hit:=clampf(road_v-vertical,0.,22.)
			air=0.
			if hit>1.:landing(hit)
			vertical=clampf(road_v,-8.,8.)
	else:
		vertical=clampf(road_v,-8.,8.)
	last_ground=ground

func spring(i:int,goal:float):
	# Independent unsprung mass at each hub. Substep the stiff tyre contact.
	var steps:=ceili(last_dt*120.)
	var h:=last_dt/steps
	for j in steps:
		damper[i]+=((goal-compression[i])*5100.-damper[i]*115.)*h
		compression[i]=clampf(compression[i]+damper[i]*h,-.119,.105)

func pose(car:Node3D,center:Vector3,ground_basis:Basis,sample:Callable):
	# Smooth road pitch and bank over short mesh seams, retaining steering yaw.
	var upright:=ground_basis
	if air<.001:
		if frame_ready and road_frame.y.dot(ground_basis.y)>.88:
			# Predict height along the previous slope, leaving abrupt bumps to the springs.
			var delta:=center-last_center
			var rise_error:=delta.dot(road_frame.y)/maxf(.5,road_frame.y.y)
			if delta.length()<3. and absf(rise_error)<.12 and surface==0 and absf(roll)<.1:
				center.y-=rise_error*smoothstep(12.,52.,pace_ms)*exp(-last_dt*16.)
			var up:=road_frame.y.lerp(ground_basis.y,1.-exp(-last_dt*lerpf(42.,11.,smoothstep(12.,55.,pace_ms)))).normalized()
			var right:=up.cross(ground_basis.z).normalized()
			upright=Basis(right,up,right.cross(up))
		frame_ready=true
		last_center=center
		road_frame=upright
		air_basis=upright
	else:
		frame_ready=false
		air_basis=Basis(Vector3.UP,-yaw*last_dt)*air_basis
		var pitch:=clampf(vertical*.015,-.16,.16)+air_pitch
		upright=air_basis*Basis(Vector3.RIGHT,pitch)
	var body:=upright*Basis(Vector3.RIGHT,tilt.x)*Basis(Vector3.BACK,tilt.z+roll)
	var lift:=.88*absf(sin(roll))+.72*absf(cos(roll))-.72
	var pivot:=upright.y*.72-body.y*.72
	car.transform=Transform3D(body,center+pivot+Vector3.UP*(air+tilt.y+lift+ride_height))
	car.spin-=travel/radius
	var space:PhysicsDirectSpaceState3D
	if car.is_inside_tree() and Engine.is_in_physics_frame():
		space=car.get_world_3d().direct_space_state
	for i in 4:
		var hub:Node3D=car.wheels[i]
		var neutral:=car.to_global(Vector3(hub.position.x,radius-ride_height,hub.position.z))
		var target:=rays.cast(i,neutral,radius,body.y.y,sample,space)
		if absf(roll)>.72:
			rays.contact[i]=false
			target=-.105
		spring(i,target)
		hub.position.y=radius-ride_height+compression[i]
		hub.rotation=Vector3(spin_angle[i],-steer_angle if i%2==0 else 0.,0.)
