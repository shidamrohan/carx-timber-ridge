extends RefCounted

# The speed sensor reads chassis velocity, independent of driven wheel spin.
const FULL_SCALE:=300.
const SHIFT_RPM:=7000.
var needle:=0.
var tach:=0.
var initialized:=false

func update(speed:float,drive,dt:float):
	var rpm:float=drive.rpm if drive.ignition else 0.
	var target:=clampf(speed,0.,FULL_SCALE)
	if not initialized or speed<.5:
		needle=target
	else:
		needle=lerpf(needle,target,1.-exp(-dt*16.))
	tach=lerpf(tach,rpm,1.-exp(-dt*24.)) if initialized and drive.ignition else rpm
	initialized=true

func gear_text(d)->String:
	if not d.ignition:return "–"
	if d.gear==0:return "R"
	return ("D" if d.automatic else "M")+str(d.gear)

func shift_light(d)->bool:
	return d.ignition and d.gear>0 and d.gear<d.RATIOS.size()-1 and d.rpm>=SHIFT_RPM and d.shift_time<=0. and d.clutch>.8
