extends RefCounted

# Arcade AWD calibration in metres, seconds, kg and N·m. Index 0 is reverse.
const RATIOS := [3.17,2.93,1.95,1.41,1.03,.761]
const FINAL := 4.45
const MASS := 1380.
const TYRE := .321
const LIMIT := 7650.
const IDLE := 900.
const RPM_PER_MS := FINAL*60./(TAU*TYRE)
var automatic := true
var gear := 1
var rpm := IDLE
var shift_time := 0.
var steer := 0.
var yaw := 0.
var slip := 0.
var braking := false
var hold := 0.
var travel := 0.
var tilt := Vector3.ZERO
var spring_velocity := Vector3.ZERO

func reset():
	gear=1
	rpm=IDLE
	shift_time=0.
	steer=0.
	yaw=0.
	slip=0.
	braking=false
	hold=0.
	travel=0.
	tilt=Vector3.ZERO
	spring_velocity=Vector3.ZERO

func change(delta:int,speed:float):
	if gear==0 or shift_time>0.: return
	var next:=clampi(gear+delta,1,5)
	if next==gear or (delta<0 and absf(speed)*RATIOS[next]*RPM_PER_MS>LIMIT): return
	gear=next
	shift_time=.145

func torque(revs:float) -> float:
	return 175.+208.*smoothstep(900.,3450.,revs)-137.*smoothstep(4700.,7700.,revs)

func step(dt:float,v:Vector2,heading:float,pedal:float,turn:float,hand:bool,grip:float,loose:bool,slope:float,water:bool,airborne:bool) -> Vector2:
	var f:=Vector2.from_angle(heading)
	var right:=-f.orthogonal()
	var speed:=v.dot(f)
	var side:=v.dot(right)
	var pace:=absf(speed)
	var starting:=speed
	var reverse_request:=pedal<0.
	var changing_direction:=pedal!=0. and reverse_request!=(gear==0)
	braking=hand or pedal*speed<-.02 or changing_direction
	if changing_direction and pace<.15:
		hold+=dt
		if hold>=.22:
			gear=0 if reverse_request else 1
			hold=0.
	else: hold=0.
	var throttle:=absf(pedal) if not braking else 0.
	shift_time=maxf(0.,shift_time-dt)
	var shaft:float=pace*RATIOS[gear]*RPM_PER_MS
	if automatic and gear>0 and not airborne:
		if shaft>7040.: change(1,speed)
		elif shaft<(3250. if throttle>0. else 1950.): change(-1,speed)
	var target:=maxf(IDLE+throttle*2350.,pace*RATIOS[gear]*RPM_PER_MS)
	rpm=lerpf(rpm,minf(target,LIMIT),1.-exp(-dt*14.))
	var thrust:float=throttle*torque(rpm)*RATIOS[gear]*FINAL*.88/(MASS*TYRE)
	if shift_time>0. or shaft>LIMIT or (gear==0 and pace>12.): thrust=0.
	steer=move_toward(steer,turn,dt*(5.8 if turn*steer<=0. else 3.65))
	var budget:=11.9*grip
	var angle:=steer*.53/(1.+.0049*pace*pace)
	var desired:=speed*tan(angle)/2.51
	var max_rate:=budget/maxf(pace,6.)
	var rate:=clampf(desired,-max_rate,max_rate)
	if hand: rate*=1.84
	if airborne:
		yaw*=exp(-dt*2.)
		travel=speed*dt
		return v
	yaw=lerpf(yaw,rate,1.-exp(-dt*(8. if hand else 11.)))
	# Limit total tyre force. ABS keeps some lateral grip under heavy braking.
	var lateral_cap:=budget*(.32 if hand else 1.)
	var lateral_accel:=clampf(-side*(3. if hand else 16.*grip),-lateral_cap,lateral_cap)
	var reserve:=sqrt(maxf(0.,budget*budget-lateral_accel*lateral_accel))
	var force:=minf(thrust,maxf(budget*.16,reserve))
	slip=lerpf(slip,clampf((thrust-force)/budget,0.,.32),1.-exp(-dt*9.))
	var drag:=pace*pace*(.00038 if not loose else .0026)
	var rolling:=(.24 if not loose else 1.45)+(.6 if pedal==0 else 0.)
	speed+=dt*((-force if gear==0 else force)-9.81*slope)
	if braking:
		rolling+=budget*.51 if hand else maxf(budget*.73,reserve)
		if not hand: lateral_accel*=.65
	speed=move_toward(speed,0.,dt*(drag+rolling))
	if absf(speed)<.15 and throttle==0.: speed=0.
	if water: speed*=exp(-dt*.82)
	side+=lateral_accel*dt
	if absf(side)<.01: side=0.
	travel=dt*(speed+signf(speed)*slip*maxf(5.,pace))
	var accel:=(speed-starting)/dt
	# Pitch, roll and compression use a damped spring with limited travel.
	var goal:=Vector3(clampf(accel*.0024,-.027,.021),0.,clampf(lateral_accel*.003,-.035,.035))
	spring_velocity+=((goal-tilt)*196.-spring_velocity*21.)*dt
	tilt+=spring_velocity*dt
	return f*speed+right*side

func landing(impact:float):
	spring_velocity.y=-minf(.95,impact*.16)

func impact(v:Vector2,push:Vector2) -> Vector2:
	var n:=push.normalized()
	var incoming:=v.dot(n)
	if incoming>=0.: return v
	yaw*=.45
	return v.slide(n)*.88-n*incoming*.16

