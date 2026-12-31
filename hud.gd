extends Node2D

const INK = Color("07111cc9")
const LIME = Color("dcff56")
const CYAN = Color("42edff")
const WHITE = Color("ffffffbd")
const RADIUS = 97.
const CELL = 640.
var sectors := {}
var discovery := preload("res://discovery.gd").new()

func _exit_tree():
	discovery.save()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST: discovery.save()

var bold := FontVariation.new()
var corners := PackedVector2Array()
var help := false

func _ready():
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=.9
	bold.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.15,1),Vector2.ZERO)
	for i in 80:
		corners.append(Vector2.from_angle(TAU*i/80.)*RADIUS)
	var land=get_parent().land
	discovery.setup("props" in land)
	index_line(land.river,-1)
	for id in land.roads.lines.size():
		index_line(land.roads.lines[id],id)

func index_line(line: PackedVector2Array,id: int):
	for i in range(1,line.size()):
		var key := Vector2i((line[i-1]/CELL).floor())
		if not sectors.has(key):
			sectors[key]=[]
		var dist: float=get_parent().land.roads.lengths[id][i-1] if id>=0 else 0.
		sectors[key].append([line[i-1],line[i],id,id*1000+int(dist/discovery.METRES),dist])

func label(at: Vector2,s: String,px: int,color:=Color.WHITE,heavy:=false):
	var font: Font=bold if heavy else ThemeDB.fallback_font
	var pos := at-Vector2(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,0)
	draw_string_outline(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color("00000070"))
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func segment(c: Vector2,a: Vector2,b: Vector2,col: Color,width: float):
	var delta := b-a
	var n := delta.length()
	if n<.01:
		return
	var dir := delta/n
	var t := -a.dot(dir)
	var chord := (RADIUS-width*.5)**2-(a+t*dir).length_squared()
	if chord<0:
		return
	var h := sqrt(chord)
	var lo := maxf(0,t-h)
	var hi := minf(n,t+h)
	if hi>lo:
		draw_line(c+a+dir*lo,c+a+dir*hi,col,width,true)

func minimap(game,c: Vector2,speed: float):
	var roads=game.land.roads
	var gps=game.gps
	var zoom := lerpf(.245,.18,clampf(speed/200.,0.,1.))
	var angle: float=-PI*.5-game.heading
	var turn := Transform2D(angle,Vector2.ZERO).scaled(Vector2.ONE*zoom)
	var offset := Vector2(0,29)
	var uv := PackedVector2Array()
	for corner in corners:
		var world: Vector2=game.p+(corner-offset).rotated(-angle)/zoom
		uv.append(world/Vector2(12000,10800)+Vector2.ONE*.5)
	draw_circle(c,RADIUS+3,INK)
	draw_set_transform(c)
	draw_polygon(corners,PackedColorArray([Color("c8d3d5")]),uv,game.land.relief)
	draw_set_transform(Vector2.ZERO)
	draw_circle(c,RADIUS,Color("0a16296a"))
	var cell := Vector2i((game.p/CELL).floor())
	var reach := ceili(((RADIUS+29)/zoom+26)/CELL)
	for x in range(-reach,reach+1):
		for y in range(-reach,reach+1):
			for entry in sectors.get(cell+Vector2i(x,y),[]):
				var a: Vector2=turn*(entry[0]-game.p)+offset
				if a.length_squared()>112*112:
					continue
				var b: Vector2=turn*(entry[1]-game.p)+offset
				var id: int=entry[2]
				if id<0:
					segment(c,a,b,Color("328bad"),9)
				else:
					var tier: int=roads.tiers[id]
					var color := discovery.color(tier,entry[3])
					if tier==4:
						var length := a.distance_to(b)/zoom
						var start: float=entry[4]
						var mark := floorf(start/34.)*34.
						while mark<start+length:
							if mark+21.>start:
								segment(c,a.lerp(b,maxf(0.,(mark-start)/length)),a.lerp(b,minf(1.,(mark+21.-start)/length)),color,2.2)
							mark+=34.
					elif tier==1 and discovery.seen.has(entry[3]):
						var shift := (b-a).normalized().orthogonal()*1.85
						segment(c,a+shift,b+shift,color,2.25)
						segment(c,a-shift,b-shift,color,2.25)
					else:
						segment(c,a,b,color,[0.,5.8,3.6,1.85][tier])
	for station in game.land.stations.sites.values():
		var fuel_offset: Vector2=turn*(station-game.p)+offset
		if fuel_offset.length()<85. and fuel_offset.distance_to(offset)>19.: game.land.stations.draw_pin(self,c+fuel_offset)
	if gps.target.is_finite():
		for i in range(1,gps.path.size()):
			segment(c,turn*(gps.path[i-1]-game.p)+offset,turn*(gps.path[i]-game.p)+offset,CYAN,5)
		var pin: Vector2=c+(turn*(gps.target-game.p)+offset).limit_length(87)
		draw_circle(pin,8,INK)
		draw_circle(pin,5,CYAN)
	draw_arc(c,RADIUS,0,TAU,100,WHITE,1.6,true)
	var north := c+Vector2.UP.rotated(angle)*RADIUS
	draw_circle(north,11,INK)
	label(north+Vector2(0,5),"N",13)
	var pos := c+offset
	draw_circle(pos,13,INK)
	draw_colored_polygon([pos+Vector2(0,-13),pos+Vector2(10,9),pos+Vector2(0,5),pos+Vector2(-10,9)],Color.WHITE)
	label(c+Vector2(0,126),"M   /   WORLD MAP",13,WHITE,true)
	if gps.target.is_finite():
		label(c-Vector2(0,135),gps.title,18,CYAN,true)
		label(c-Vector2(0,113),gps.distance_text(),16)

func driving_status(game,c:Vector2):
	var d=game.drive
	if game.climate.notice>0. or help:
		var hint:String=game.climate.message if not help else "U   Time     T   Rain     Y   Storm     L   Lights"
		label(Vector2(get_viewport_rect().size.x*.5,201),game.climate.clock_text()+"     "+hint,16,LIME,true)
	if game.views.notice>0.:
		label(c-Vector2(0,226),game.views.NAMES[game.views.mode].to_upper(),16,LIME,true)
	if help:
		label(Vector2(get_viewport_rect().size.x*.5,176),"C   Cycle view      Right drag   Orbit      B   Rear camera      Arrows   Look      I   Ignition      N   Horn",16,WHITE)
	if not d.ignition:
		label(c-Vector2(0,125),"I   Start engine",16,LIME,true)
		return
	if d.overturned:
		var key:="Backspace" if "mission" in game and game.mission else "R"
		label(c-Vector2(0,125),key+"   Recover",17,LIME,true)
		return
	if help or d.notice>0.:
		var at:=c-Vector2(0,163)
		draw_rect(Rect2(at-Vector2(126,42),Vector2(252,86)),INK)
		label(at-Vector2(0,17),"%s    •    %d hp    •    %d Nm"%[d.SYSTEMS[d.drivetrain],roundi(d.horsepower),roundi(d.engine_torque)],16,LIME,true)
		label(at+Vector2(0,5),"J   ABS %s      K   TC %s"%["ON" if d.abs_enabled else "OFF","ON" if d.tc_enabled else "OFF"],14)
		label(at+Vector2(0,28),"V   Drive    •    Shift   35% gas",14,WHITE)
	elif d.abs_active or d.tc_active or d.air>.15 or absf(d.slip_angle)>.18 and game.velocity.length()>6.:
		var status:="ABS" if d.abs_active else ("TC" if d.tc_active else "SLIDE")
		if d.air>.15:status="AIR   %.1f m"%d.air
		label(c-Vector2(0,114),status,14,LIME,true)

func speedometer(game,c: Vector2,speed: float):
	driving_status(game,c)
	var start := deg_to_rad(140)
	var sweep := deg_to_rad(260)
	var frac := clampf(speed/440.,0,1)
	draw_circle(c,99,Color("081321a0"))
	draw_arc(c,95,start,start+sweep,100,WHITE,2,true)
	draw_arc(c,95,start+sweep*.82,start+sweep,30,Color("ff5672"),4,true)
	if frac>.001:
		draw_arc(c,95,start,start+sweep*frac,90,LIME,5,true)
	for i in 45:
		var f := Vector2.from_angle(start+sweep*i/44.)
		draw_line(c+f*(78 if i%4==0 else 87),c+f*92,WHITE,2 if i%4==0 else 1,true)
		if i%8==0:
			label(c+f*68+Vector2(0,4),str(i*10),11)
	var tip := Vector2.from_angle(start+sweep*frac)
	draw_line(c+tip*72,c+tip*103,LIME,4,true)
	label(c+Vector2(0,23),str(roundi(speed)),58,Color.WHITE,true)
	label(c+Vector2(0,47),"KM/H",14,WHITE,true)
	var mode := "D" if game.drive.automatic else "M"
	var gear := "R" if game.drive.gear==0 else mode+str(game.drive.gear)
	label(c-Vector2(0,32),gear+"   "+str(roundi(game.drive.rpm/50.)*50)+" RPM",12,LIME,true)
	label(c+Vector2(0,92),surface_label(game),14,Color.WHITE,true)

func surface_label(game)->String:
	var roads=game.land.roads
	return roads.LABELS[roads.kind(game.p)].to_upper()

func _draw():
	var game=get_parent()
	if game.map_open:
		return
	var size := get_viewport_rect().size
	var speed: float=game.velocity.length()*3.6
	minimap(game,Vector2(132,size.y-154),speed)
	speedometer(game,size-Vector2(136,139),speed)
	if game.gps.arrived>0:
		label(Vector2(size.x*.5,54),"DESTINATION REACHED",22,CYAN,true)
	elif game.p.abs().x>5900 or game.p.abs().y>5300:
		label(Vector2(size.x*.5,54),"MAP EDGE    /    TURN BACK",20,LIME,true)
	if help:
		label(Vector2(size.x*.5,148),"Hold arrows     Left / Right   Side views      Up   Bonnet      Down   Look back",17)
		label(Vector2(size.x*.5,122),"G   Auto / Manual      Q / E   Shift down / up      F9   Highway fuel stops",17)
		label(Vector2(size.x*.5,96),"WASD   Drive      SPACE   Handbrake      C   Camera      R   Recover      M   Map      Esc   Menu",17)
	else:
		label(size-Vector2(135,20),"H   /   CONTROLS",13,WHITE,true)
