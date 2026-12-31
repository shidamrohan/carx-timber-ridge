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
	assert(launch>3. and launch<8. and d.gear==5)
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
	print("Handling checks passed")
	quit()
