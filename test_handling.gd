extends SceneTree

const Drive=preload("res://evo_drive.gd")
const DT:=1./60.

func stop_distance(grip:float) -> float:
	var drive=Drive.new()
	var v:=Vector2.RIGHT*27.778
	var distance:=0.
	for i in 600:
		v=drive.step(DT,v,0.,-1.,0.,false,grip,false,0.,false,false)
		assert(v.x>=0. and drive.braking)
		distance+=v.x*DT
		if v.is_zero_approx(): return distance
	return INF

func _initialize():
	var d=Drive.new()
	var v:=Vector2.ZERO
	var launch:=0.
	for i in 3600:
		v=d.step(DT,v,0.,1.,0.,false,1.,false,0.,false,false)
		if launch==0. and v.x>=27.778: launch=(i+1)*DT
		assert(d.rpm<=Drive.LIMIT and v.is_finite())
	print("0-100 ",launch," s, 60s speed ",v.x*3.6," km/h, gear ",d.gear)
	assert(launch>3. and launch<8. and d.gear==6)
	var dry:=stop_distance(1.)
	var wet:=stop_distance(.78)
	print("100-0 dry ",dry," m / wet ",wet," m")
	assert(dry<wet and wet<80.)
	d.reset()
	d.automatic=false
	d.change(1,10.)
	assert(d.gear==2)
	d.shift_time=0.
	d.change(-1,35.)
	assert(d.gear==2)
	d.reset()
	v=Vector2.ZERO
	for i in 100:
		v=d.step(DT,v,0.,-1.,0.,false,1.,false,0.,false,false)
	assert(v.x<0. and d.gear==0)
	for mu in [1.,.74,.49]:
		d.reset()
		v=Vector2.RIGHT*22.
		var a:=0.
		for i in 60:
			v=d.step(DT,v,a,1.,1.,false,mu,mu<1.,0.,false,false)
			a+=d.yaw*DT
		print("Grip ",mu," heading ",a," speed ",v.length())
		assert(a>0. and d.tilt.z>0.)
		var before:=absf(v.dot(Vector2.from_angle(a).orthogonal()))
		for i in 20:
			v=d.step(DT,v,a,1.,1.,true,mu,mu<1.,0.,false,false)
			a+=d.yaw*DT
		assert(absf(v.dot(Vector2.from_angle(a).orthogonal()))>before)
	assert(d.step(DT,v,0.,1.,1.,false,1.,false,0.,false,true)==v)
	assert(d.impact(Vector2(-10,10),Vector2.RIGHT).y>8.)
	dynamics()
	print("Handling checks passed")
	quit()

func dynamics():
	var d=Drive.new()
	var v:=Vector2.ZERO
	var peak:=0.
	for rpm in range(900,7651,10):peak=maxf(peak,d.power_hp(rpm))
	print("Peak power ",peak," hp")
	assert(peak>=270. and peak<300. and d.torque(3500.)==383.)
	for system in 3:
		d.reset()
		d.drivetrain=system
		d.tc_enabled=false
		v=Vector2.ZERO
		for i in 30:v=d.step(DT,v,0.,1.,0.,false,.55,true,0.,false,false)
		print(d.SYSTEMS[system]," wheel slip ",d.spin_speed)
		assert(d.spin_speed[0]>0. if system!=1 else d.spin_speed[0]==0.)
		assert(d.spin_speed[1]>0. if system!=2 else d.spin_speed[1]==0.)
		assert(d.loads[0]+d.loads[2]<.58)
		d.tc_enabled=true
		v=d.step(DT,v,0.,1.,0.,false,.55,true,0.,false,false)
		assert(d.tc_active)
	d.reset()
	v=Vector2.RIGHT*20.
	for i in 15:v=d.step(DT,v,0.,-1.,0.,false,.75,false,0.,false,false)
	assert(d.abs_active and d.loads[0]+d.loads[2]>.58 and d.tilt.x<0.)
	d.abs_enabled=false
	v=d.step(DT,v,0.,-1.,0.,false,.75,false,0.,false,false)
	assert(not d.abs_active and d.spin_speed[0]<0.)
	d.reset()
	d.spring(2,.085)
	d.weight_transfer()
	assert(d.compression[2]>0. and d.loads[2]>d.loads[0] and d.compression[0]==0.)
	d.reset()
	d.elevation(DT,0.,5.)
	var peak_air:=0.
	for i in 70:
		peak_air=maxf(peak_air,d.air)
		d.elevation(DT,0.)
	print("Jump apex ",peak_air," m")
	assert(peak_air>1.2 and peak_air<1.3 and d.air==0. and d.spring_velocity.y<0.)
	for speed in [6.,42.]:
		d.reset()
		d.impact(Vector2.DOWN*speed,Vector2.UP,0.,1.)
		for i in 240:d.integrate_roll(DT,false)
		print("Impact ",speed," roll ",rad_to_deg(d.roll))
		assert(d.overturned==(speed>40.))
	d.reset()
	assert(not d.overturned and d.roll==0.)
	print("Power, drivetrains, assists, suspension, jump and rollover passed")
	d.drivetrain=1
	d.automatic=true
	d.tc_enabled=false
	d.abs_enabled=true
	var heading:=0.
	var peak_slide:=0.
	v=Vector2.RIGHT*20.
	for j in 180:
		var steer:=1. if j<27 else clampf(d.slip_angle*2.,-1.,1.)
		v=d.step(DT,v,heading,.32 if j>35 else 0.,steer,j>=10 and j<27,.86,false,0.,false,false)
		heading+=d.yaw*DT
		peak_slide=maxf(peak_slide,absf(d.slip_angle))
	print("Handbrake peak / settled slip degrees ",rad_to_deg(peak_slide)," / ",rad_to_deg(d.slip_angle))
	assert(peak_slide>.14 and absf(d.slip_angle)<.08 and v.length()>5.)
