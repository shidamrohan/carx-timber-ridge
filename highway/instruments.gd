extends "res://hud.gd"

func _ready():
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=.9
	bold.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.15,1),Vector2.ZERO)

func _exit_tree():pass
func _notification(_what):pass

func _draw():
	var game=get_parent()
	var size:=get_viewport_rect().size
	if game.mission and game.result!="":
		draw_result(game,size)
		return
	if game.visiting:
		draw_rect(Rect2(size.x*.5-287,size.y-67,574,42),INK)
		label(Vector2(size.x*.5,size.y-40),"WASD   Walk      Mouse / arrows   Look      P   Return to car",17,Color.WHITE,true)
		return
	var s:float=game.land.base-game.p.y
	var c:=Vector2(126,size.y-148)
	draw_circle(c,97,INK)
	draw_arc(c,97,0,TAU,100,WHITE,1.6,true)
	var t:=Transform2D(-PI*.5-game.heading,Vector2.ZERO).scaled(Vector2.ONE*.24)
	var last:=Vector2.ZERO
	for i in range(-480,485,8):
		var rel:=Vector2(game.land.axis(s+i).x-game.p.x,-i)
		if game.mission:
			if s+i>game.land.target:break
			rel.x+=32.*smoothstep(game.land.target-65.,game.land.target,s+i)
		var current:=t*rel+Vector2(0,28)
		if i> -480:segment(c,last,current,CYAN,4.)
		last=current
	var d:float=game.land.remaining(game.p) if game.mission else game.station_ahead()
	var stop:float=game.land.station_s(s)
	var pin:=t*Vector2(game.land.axis(stop).x+32.-game.p.x,s-stop)+Vector2(0,28)
	if pin.length()<89:draw_circle(c+pin,7,LIME)
	var tip:=c+Vector2(0,28)
	draw_colored_polygon([tip+Vector2(0,-13),tip+Vector2(-9,8),tip+Vector2(0,5),tip+Vector2(9,8)],Color.WHITE)
	label(c-Vector2(0,113),"FUEL   /   %.2f km"%(maxf(0.,d)*.001),16,LIME,true)
	draw_rect(Rect2(c+Vector2(-80,112),Vector2(160,7)),INK)
	draw_rect(Rect2(c+Vector2(-80,112),Vector2(160*game.fuel,7)),LIME if game.fuel>.2 else Color.ORANGE_RED)
	label(c+Vector2(0,138),"%d%%    •    %.1f km driven"%[roundi(100*game.fuel),game.distance*.001],13)
	speedometer(game,size-Vector2(136,139),game.velocity.length()*3.6)
	draw_rect(Rect2(24,24,252,70),INK)
	label(Vector2(150,54),game.land.REGIONS[game.land.region(s)].to_upper(),22,Color.WHITE,true)
	label(Vector2(150,80),game.land.SEASONS[game.season]+"   /   "+game.weather,15,CYAN)
	if not game.can_park and not game.at_pump and d<550. and d>40. and game.forward_sign>0:
		draw_rect(Rect2(24,111,252,46),INK)
		label(Vector2(150,141),"↗   Fuel lane   ·   %d m"%roundi(d),18,CYAN,true)
	if game.mission:
		if d<175.:
			label(Vector2(size.x*.5,size.y-76),"Drive under the PETROL PUMP sign",18,LIME,true)
		elif game.fuel<.16:
			label(Vector2(size.x*.5,size.y-76),"LOW FUEL",18,Color.ORANGE_RED,true)
	elif game.can_park:
		label(Vector2(size.x*.5,size.y-76),"P    PARK & VISIT MARKET",22,LIME,true)
	elif game.at_pump or game.fuel<=0.:
		var msg:="RESERVE   /   Limited speed"
		if game.at_pump:msg="TANK FULL" if game.fuel>=1. else ("REFUELLING" if game.filling else "HOLD F TO REFUEL")
		label(Vector2(size.x*.5,size.y-76),msg,23,LIME,true)
	elif game.land.paved(game.p) and game.p.x-game.land.axis(s).x>10. and absf(s-stop)<86.:
		label(Vector2(size.x*.5,size.y-76),"APEX    /    F at pumps     •     P in a marked parking bay",17,WHITE,true)
	if help and game.mission:
		label(Vector2(size.x*.5,118),"WASD   Drive     Space   Handbrake     Backspace   Recover     R   Restart     Esc   Menu",17)
	elif help:
		label(Vector2(size.x*.5,118),"WASD   Drive     Space   Handbrake     R   Recover     C   Camera     Arrows   Look",17)
		label(Vector2(size.x*.5,142),"G   Gearbox     Q / E   Shift     L   Lights     F   Refuel at pump     Esc   Menu",17)
	else:label(size-Vector2(135,20),"H   /   CONTROLS",13,WHITE,true)

func surface_label(game)->String:
	var s:float=game.land.base-game.p.y
	if not game.land.paved(game.p):return "VERGE"
	if game.p.x-game.land.axis(s).x>10.:return "FUEL LANE"
	return game.land.kind(floori(s/256.)).to_upper()


func draw_result(game,size:Vector2):
	var center:=size*.5
	var accent:=LIME if game.fuel>.18 else Color("ff825e")
	var seconds:float=game.elapsed
	var ticks:=floori(seconds*100.)
	var clock:="%02d:%02d.%02d"%[ticks/6000,(ticks/100)%60,ticks%100]
	var won:bool=game.result=="PUMP REACHED"
	draw_rect(Rect2(Vector2.ZERO,size),Color("05091766"))
	draw_rect(Rect2(center-Vector2(283,141),Vector2(566,282)),Color("081421eb"))
	draw_rect(Rect2(center-Vector2(283,141),Vector2(566,4)),LIME if won else accent)
	label(center+Vector2(0,-90),"HIGHWAY ROAD    /    10 KM",16,WHITE,true)
	label(center+Vector2(0,-31),game.result,46,LIME if won else accent,true)
	label(center+Vector2(-117,14),"TIME",14,WHITE,true)
	label(center+Vector2(117,14),"TOP SPEED",14,WHITE,true)
	label(center+Vector2(-117,48),clock,26,Color.WHITE,true)
	label(center+Vector2(117,48),"%.0f km/h"%game.top_speed,26,Color.WHITE,true)
	label(center+Vector2(0,104),"R    Restart          Esc    Menu",18,WHITE)
