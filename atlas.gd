extends Node2D

const MID = Vector2(640,360)
const BASE = .056
const INK = Color("08151dec")
const CYAN = Color("60f4ff")
const LIME = Color("61f3d9")
const SIZE = Vector2(24000,13500)
const PLACES = {
	"Frostcap Pass": Vector2(900,-4700),
	"Cedar Hollow": Vector2(-3800,-3600),
	"Amber Basin": Vector2(3700,-700),
	"Jade River": Vector2(-4500,1044),
	"Juniper Vale": Vector2(-2000,4100),
	"Sunfire Dunes": Vector2(3700,3800),
	"Ridge Junction": Vector2(0,-1300),
	"Pine Bend": Vector2(1500,2100),
	"West Fork": Vector2(-4500,1200),
	"Elk Crossing": Vector2(-2300,-500),
	"North Spur": Vector2(-1600,-3400),
	"Switchback Hill": Vector2(1000,-3500),
	"Echo Saddle": Vector2(2500,-2400),
	"Copper Flats": Vector2(4800,1800),
	"South Divide": Vector2(600,4400),
	"Willow Gap": Vector2(-3500,2500),
	"Fox Run": Vector2(-600,700)
}

var places := PLACES.duplicate()
var focus := Vector2.ZERO
var zoom := 1.52
var cursor := Vector2.INF
var press := Vector2.INF
var initial := Vector2.ZERO
var dragging := false
var tags := {}
var buttons := {}
var runs := []
var last_revision := -1
var last_spacing := -1

# Coalesce adjacent discovered sections, retaining exact spline boundaries.
func prepare_lines(roads,discovery):
	var spacing := 80 if zoom<2. else (40 if zoom<4. else 20)
	if last_revision==discovery.revision and spacing==last_spacing: return
	last_revision=discovery.revision
	last_spacing=spacing
	runs.clear()
	for tier in [4,3,2,1]:
		for id in roads.lines.size():
			if roads.tiers[id]!=tier: continue
			var pts := PackedVector2Array()
			var known := false
			var line: PackedVector2Array=roads.lines[id]
			var dist: PackedFloat32Array=roads.lengths[id]
			for j in range(1,line.size()):
				var state: bool=discovery.seen.has(id*1000+int(dist[j-1]/discovery.METRES))
				if known!=state and pts.size()>1:
					runs.append([tier,known,pts])
					pts=PackedVector2Array()
				known=state
				if tier==4:
					var mark := floorf(dist[j-1]/spacing)*spacing
					while mark<dist[j]:
						var lo := maxf(mark,dist[j-1])
						var hi := minf(mark+.67*spacing,dist[j])
						if hi>lo:
							pts.append(line[j-1].lerp(line[j],inverse_lerp(dist[j-1],dist[j],lo)))
							pts.append(line[j-1].lerp(line[j],inverse_lerp(dist[j-1],dist[j],hi)))
						mark+=spacing
				else:
					if pts.is_empty(): pts.append(line[j-1])
					pts.append(line[j])
			if pts.size()>1: runs.append([tier,known,pts])

var river := PackedVector2Array()
var photo := ShaderMaterial.new()
var labels := true
var blocks := []
var bold := FontVariation.new()
var upgraded := false
@onready var game = get_parent()

func _ready():
	var background := ColorRect.new()
	background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	background.size=MID*2.
	background.show_behind_parent=true
	photo.shader=preload("res://satellite.gdshader")
	photo.set_shader_parameter("landcover",preload("res://materials.gd").texture("orthophoto.png"))
	photo.set_shader_parameter("terrain",game.land.relief)
	background.material=photo
	add_child(background)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=.25
	bold.variation_transform=Transform2D(Vector2(.83,0),Vector2.UP*-1,Vector2.ZERO)
	upgraded="props" in game.land
	if upgraded:
		places["Red Ridge"]=Vector2(2050,-3200)
		places["Juniper Lake"]=Vector2(-2700,1680)
		places["Cedar Lookout"]=game.land.props.monuments[0]
		places["Summit Beacon"]=game.land.props.monuments[5]
		places["Sunfire Spire"]=game.land.props.monuments[4]
		for town in game.land.TOWNS:
			for j in 24:
				var angle := j*TAU/24.
				var p: Vector2=town+Vector2.from_angle(angle)*109.
				if game.land.roads.kind(p)==0: blocks.append(Vector3(p.x,p.y,angle))
	for id in range(game.land.roads.first_backroad,game.land.roads.lines.size()):
		places[game.land.roads.NAMES[id]]=game.land.roads.sample(id,.5)
	for point in game.land.river:
		if absf(point.x)<=6000: river.append(point)
	places.merge(game.land.stations.sites)
	places["Crossvale"]=Vector2(-350,50)
	places["Orchard Interchange"]=Vector2(-1575,50)

func open_map():
	searching=false
	focus=game.p
	zoom=maxf(1.52,zoom)
	cursor=Vector2.INF
	clamp_view()

func screen(p: Vector2) -> Vector2:
	return MID+(p-focus)*BASE*zoom

func world(p: Vector2) -> Vector2:
	return focus+(p-MID)/(BASE*zoom)

func clamp_view():
	var span: Vector2=(SIZE*.5-MID/(BASE*zoom)).min(game.land.LIMIT)
	focus=focus.clamp(-span,span)

func magnify(pos: Vector2,factor: float):
	var anchor := world(pos)
	zoom=clampf(zoom*factor,1,16)
	focus+=anchor-world(pos)
	clamp_view()

func cancel_drag():
	press=Vector2.INF
	dragging=false

func key(code: int):
	match code:
		KEY_TAB:category=(category+1)%FILTERS.size()
		KEY_SLASH:
			searching=true
			query=""
			cancel_drag()
			find_places()
		KEY_ENTER,KEY_KP_ENTER:
			if game.gps.target.is_finite():
				game.travel(game.gps.target)
		KEY_X: game.gps.clear()
		KEY_L: labels=not labels
		KEY_HOME: zoom=1; focus=Vector2.ZERO
		KEY_F:
			zoom=maxf(zoom,2.)
			focus=game.p
			clamp_view()
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: magnify(MID,1.3)
		KEY_MINUS,KEY_KP_SUBTRACT: magnify(MID,1/1.3)
	queue_redraw()

func place_at(pos: Vector2) -> String:
	for name_here in tags:
		if tags[name_here].has_point(pos) or screen(places[name_here]).distance_to(pos)<10:
			return name_here
	return ""

func click(pos: Vector2):
	var place := place_at(pos)
	var point: Vector2=world(pos) if place.is_empty() else places[place]
	if point.abs().x<=6000 and point.abs().y<=5400:
		game.gps.set_destination(game.p,point,"Waypoint" if place.is_empty() else place)

func _input(event):
	if not visible or not game.map_open: return
	if search_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		cursor=event.position
		if press.is_finite():
			dragging=dragging or cursor.distance_to(press)>4
			if dragging:
				focus=initial-(cursor-press)/(BASE*zoom)
				clamp_view()
		queue_redraw()
	if not event is InputEventMouseButton: return
	cursor=event.position
	queue_redraw()
	if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		if press.is_finite() and not dragging:
			click(cursor)
		cancel_drag()
		return
	if not event.pressed: return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			for rect in buttons:
				if rect.has_point(cursor):
					key(buttons[rect])
					return
			if cursor.y<665:
				press=cursor
				initial=focus
		MOUSE_BUTTON_RIGHT: game.gps.clear()
		MOUSE_BUTTON_WHEEL_UP: magnify(cursor,1.3)
		MOUSE_BUTTON_WHEEL_DOWN: magnify(cursor,1/1.3)

func text_at(p: Vector2,s: String,px: int,col:=Color.WHITE,strong:=false):
	var f: Font=bold if strong else ThemeDB.fallback_font
	draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color("111713a0"))
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func button(rect: Rect2,s: String,code: int,accent:=false):
	buttons[rect]=code
	var lit := rect.has_point(cursor) or accent
	draw_rect(rect,LIME if lit else INK)
	var w := ThemeDB.fallback_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	draw_string(ThemeDB.fallback_font,rect.get_center()+Vector2(-w/2,6),s,HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK if lit else Color.WHITE)

func draw_places():
	tags.clear()
	if not labels: return
	var car := screen(game.p)
	for site in game.land.stations.sites:
		var pin := screen(places[site])
		if Rect2(35,60,1170,572).has_point(pin) and pin.distance_to(car)>14.:
			tags[site]=Rect2(pin-Vector2.ONE*11,Vector2.ONE*22)
			game.land.stations.draw_pin(self,pin)
	if category==4:return
	for place in places:
		if game.land.stations.sites.has(place): continue
		var major: bool = place in ["Cedar Hollow","Frostcap Pass","Amber Basin","Sunfire Dunes","Juniper Vale","Pine Bend","Ridge Junction","Jade River","Red Ridge","Juniper Lake"]
		var street: bool=place in game.land.roads.NAMES
		if street and zoom<2.6: continue
		if not major and zoom<1.38: continue
		var p := screen(places[place])
		if not Rect2(35,60,1170,572).has_point(p): continue
		var size := 15 if major else 13
		var title: String=place.to_upper()
		var width := bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var pos := Vector2(clampf(p.x-width*.5,23,1190-width),p.y-10)
		var rect := Rect2(pos-Vector2(6,size+2),Vector2(width+12,size+9))
		var hidden := rect.grow(18).has_point(car) or rect.intersects(Rect2(15,10,273,78))
		if game.gps.target.is_finite() and rect.intersects(Rect2(20,525,300,130)): hidden=true
		for taken in tags.values():
			if rect.intersects(taken): hidden=true
		if hidden: continue
		tags[place]=rect
		var hot := rect.has_point(cursor) or cursor.distance_to(p)<10
		if not street:
			draw_circle(p,5.4 if major else 4.,Color("142426cb"))
			draw_arc(p,4.6 if major else 3.,0,TAU,20,LIME if major else Color("c1a0ef"),1.6,true)
			draw_circle(p,1.5,Color.WHITE)
		text_at(pos,title,size,LIME if hot else (Color("f6f5e5ed") if major else Color("eee9d9ca")),true)

func highway_signs():
	var roads=game.land.roads
	for id in [7,6,5,roads.NAMES.find("Crossvale H4")]:
		if roads.TYPES[id]!=roads.Kind.HIGHWAY: continue
		var badge: String="H4" if id>7 else ["H3","H2","H1"][id-5]
		for t in [.074,.39,.68,.89]:
			var pos := screen(roads.sample(id,t))
			if not Rect2(60,108,1115,485).has_point(pos): continue
			if pos.distance_to(screen(game.p))<65: continue
			if game.gps.target.is_finite() and pos.distance_to(screen(game.gps.target))<52: continue
			var bounds := Rect2(pos-Vector2(12,8),Vector2(24,16))
			var taken := false
			for rect in tags.values():
				if rect.grow(16).intersects(bounds): taken=true
			if taken: continue
			draw_rect(bounds,Color("3d3266"))
			draw_rect(bounds,Color.WHITE,false,1.5)
			text_at(pos+Vector2(-7,4),badge,11,Color.WHITE,true)
			break

func draw_land():
	photo.set_shader_parameter("focus",focus)
	photo.set_shader_parameter("zoom",zoom)
	photo.set_shader_parameter("metres",1./(BASE*zoom))
	for block in blocks:
		var p := screen(Vector2(block.x,block.y))
		if not Rect2(-20,-20,1320,760).has_point(p): continue
		var size := Vector2(14,18)*BASE*zoom
		draw_set_transform(p,block.z)
		draw_rect(Rect2(-size*.45+Vector2(1,1),size),Color("131415ac"))
		draw_rect(Rect2(-size*.5,size),Color("b8a490cb"))
	draw_set_transform(Vector2.ZERO)
	var scale_map := BASE*zoom
	draw_set_transform(screen(Vector2.ZERO),0,Vector2.ONE*scale_map)
	var water := Color("27515c")
	draw_polyline(river,Color("9b986f"),maxf(54.,3.8/scale_map),true)
	draw_polyline(river,water,maxf(41.,2.6/scale_map),true)
	if upgraded:
		var lake := PackedVector2Array()
		for i in 96:
			var a := TAU*i/96.
			lake.append(game.land.LAKE+Vector2(430,294)*Vector2.from_angle(a)*(1.-.08*sin(3*a)-.04*cos(7*a)))
		draw_colored_polygon(lake,water)
		lake.append(lake[0])
		draw_polyline(lake,Color("9e9a73"),10,true)
	var roads=game.land.roads
	var discovery=game.hud.discovery
	prepare_lines(roads,discovery)
	for run in runs:
		var tier: int=run[0]
		if (category==1 and tier!=1) or (category==2 and tier not in [2,3]) or (category==3 and tier!=4):continue
		var known: bool=run[1]
		var tint: Color=discovery.KNOWN[tier] if known else discovery.UNKNOWN[tier]
		var width: float=[0.,3.45,1.6,.9,1.1][tier]+zoom*.19
		if tier==4:
			draw_multiline(run[2],Color("181411ae"),(width+1.)/scale_map,true)
			draw_multiline(run[2],tint,width/scale_map,true)
		else:
			draw_polyline(run[2],Color("121313b0"),(width+1.15)/scale_map,true)
			draw_polyline(run[2],tint,width/scale_map,true)
			if tier==1 and known:
				draw_polyline(run[2],Color("494a49"),(width*.26)/scale_map,true)
	if game.gps.path.size()>1:
		draw_polyline(game.gps.path,INK,5/scale_map,true)
		draw_polyline(game.gps.path,CYAN,3.6/scale_map,true)
	draw_set_transform(Vector2.ZERO)

func _draw():
	buttons.clear()
	draw_land()
	draw_places()
	if labels and category in [0,1]:highway_signs()
	var gps=game.gps
	if gps.target.is_finite():
		var pin := screen(gps.target)
		draw_circle(pin,11,INK)
		draw_arc(pin,8,0,TAU,32,CYAN,4,true)
		draw_circle(pin,3,Color.WHITE)
	var car := screen(game.p)
	var f := Vector2.from_angle(game.heading)
	draw_circle(car,17,Color("49efc947"))
	draw_circle(car,11,Color("102226c9"))
	draw_arc(car,12,0,TAU,40,LIME,2.3,true)
	draw_colored_polygon([car+f*9,car-f*6+f.orthogonal()*6,car-f*3,car-f*6-f.orthogonal()*6],Color.WHITE)
	text_at(Vector2(29,38),"TIMBER RIDGE",23,Color.WHITE,true)
	text_at(Vector2(30,58),"128.4 km²    /    "+("%.1f×"%zoom),13,Color("ede9db"))
	var compass := Vector2(1240,44)
	draw_circle(compass,19,Color("11242e87"))
	draw_colored_polygon([compass+Vector2(0,-15),compass+Vector2(-5,-2),compass+Vector2(5,-2)],Color.WHITE)
	text_at(compass+Vector2(-5,13),"N",12)
	button(Rect2(1223,81,34,34),"+",KEY_PLUS)
	button(Rect2(1223,117,34,34),"−",KEY_MINUS)
	if gps.target.is_finite():
		draw_rect(Rect2(24,532,285,116),INK)
		text_at(Vector2(39,562),gps.title,19,Color.WHITE,true)
		text_at(Vector2(39,585),gps.distance_text(),16,CYAN)
		button(Rect2(37,598,162,38),"Enter   Fast travel",KEY_ENTER,true)
		button(Rect2(204,598,92,38),"X   Clear",KEY_X)
	var meters := 2000 if zoom<1.4 else (1000 if zoom<3 else (500 if zoom<6 else 150))
	var start := Vector2(1242-meters*BASE*zoom,638)
	draw_line(start,Vector2(1242,638),INK,6)
	draw_line(start,Vector2(1242,638),Color.WHITE,2)
	text_at(start-Vector2(0,9),"%d m"%meters,14)
	draw_rect(Rect2(0,676,1280,44),Color("0c1215b0"))
	text_at(Vector2(27,703),"M   Back       Click   Set GPS       Right click   Clear       Wheel   Zoom       Drag   Pan",14)
	text_at(Vector2(812,703),"L   Labels         F   Center car         Home   Full map",14)
	draw_search()

const FILTERS:=["All roads","Highways","Backroads","Dirt trails","Fuel stops"]
var category:=0
var searching:=false
var query:=""
var match_index:=0
var matches:=[]
var search_index:={}

func find_places():
	if search_index.is_empty():
		search_index=places.duplicate()
		for id in game.land.roads.NAMES.size():
			search_index[game.land.roads.NAMES[id]]=game.land.roads.sample(id,.5)
	matches.clear()
	for place in search_index:
		if query.to_lower() in place.to_lower():matches.append(place)
	matches.sort()
	match_index=0

func route_to(index:int):
	if index<0 or index>=matches.size():return
	var place:String=matches[index]
	focus=search_index[place]
	zoom=maxf(2.8,zoom)
	clamp_view()
	game.gps.set_destination(game.p,search_index[place],place)
	searching=false
	queue_redraw()

func search_input(event)->bool:
	if searching and event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:searching=false
			KEY_BACKSPACE:query=query.left(-1);find_places()
			KEY_ENTER,KEY_KP_ENTER:route_to(match_index)
			KEY_DOWN,KEY_UP:match_index=posmod(match_index+(1 if event.keycode==KEY_DOWN else -1),maxi(1,matches.size()))
			_:
				if event.unicode>=32 and query.length()<28:
					query+=String.chr(event.unicode)
					find_places()
		queue_redraw()
		return true
	if searching and event is InputEventMouseButton and event.pressed:
		var pos:Vector2=event.position
		var begin:=floori(match_index/6.)*6
		if Rect2(347,67,392,216).has_point(pos):
			route_to(begin+floori((pos.y-67.)/36.))
		else:searching=false
		cancel_drag()
		queue_redraw()
		return true
	return false

func draw_search():
	button(Rect2(754,20,183,39),"Tab    "+FILTERS[category],KEY_TAB)
	if not searching:
		button(Rect2(347,20,392,39),"/    Search destinations and roads",KEY_SLASH)
		return
	draw_rect(Rect2(347,20,392,43),INK)
	text_at(Vector2(364,48),query+"│",18,CYAN)
	var begin:=floori(match_index/6.)*6
	for i in range(begin,mini(begin+6,matches.size())):
		var y:=67+36*(i-begin)
		draw_rect(Rect2(347,y,392,36),Color("1d5264") if i==match_index else INK)
		text_at(Vector2(363,y+24),matches[i],16)
		if i==match_index:text_at(Vector2(638,y+24),"Route   ↵",15,CYAN)
	if matches.is_empty():
		draw_rect(Rect2(347,67,392,36),INK)
		text_at(Vector2(365,91),"No matching places",15)
