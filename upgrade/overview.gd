extends Node2D
const INK = Color("101d25")
const WHITE = Color("f3efe0")
const CYAN = Color("64dce4")
const GOLD = Color("ffc069")
const TOP = Vector2(54,105)
const MID = Vector2(654,645)
const SCALE = .1
var land
var font := ThemeDB.fallback_font

func xy(v: Vector2) -> Vector2:
	return MID+v*SCALE

func label(pos: Vector2,text: String,sz:=20,c:=WHITE):
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func tag(v: Vector2,text: String,color: Color,sz:=16):
	var p := xy(v)
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_rect(Rect2(p-Vector2(width/2+8,sz*.8),Vector2(width+16,sz+10)),Color("0a1720ed"))
	label(p+Vector2(-width*.5,sz*.38),text,sz,color)

func _draw():
	var roads=land.roads
	draw_rect(Rect2(0,0,1792,1280),INK)
	label(Vector2(54,67),"TIMBER RIDGE",40)
	label(Vector2(415,65),"REGIONAL ROAD ATLAS    /    12.0 × 10.8 km",22,CYAN)
	label(Vector2(1126,65),"NORTH  ↑",21)
	draw_texture_rect(land.relief,Rect2(TOP,Vector2(1200,1080)),false)
	for i in 13:
		draw_line(TOP+Vector2(i*100,0),TOP+Vector2(i*100,1080),Color(1,1,1,.09))
	for i in 11:
		draw_line(TOP+Vector2(0,40+i*100),TOP+Vector2(1200,40+i*100),Color(1,1,1,.09))
	var lake := PackedVector2Array()
	for i in 96:
		var a := TAU*i/96
		lake.append(xy(land.LAKE+Vector2(430,294)*Vector2.from_angle(a)*(1.-.08*sin(3*a)-.04*cos(7*a))))
	draw_colored_polygon(lake,CYAN)
	draw_set_transform(MID,0,Vector2.ONE*SCALE)
	draw_polyline(land.river.slice(80,2481),CYAN,52,true)
	for kind in [1,2,3]:
		for id in roads.lines.size():
			if roads.TYPES[id]!=kind: continue
			var width: float=[0,21,32,62][kind]
			draw_polyline(roads.lines[id],INK,width+19,true)
			draw_polyline(roads.lines[id],roads.COLORS[kind],width,true)
	draw_polyline(roads.lines[12],Color("ff7960"),47,true)
	draw_set_transform(Vector2.ZERO)
	for v in land.bridges:
		draw_circle(xy(v),5,INK)
		draw_circle(xy(v),2.8,CYAN)
	for v in land.jumps:
		draw_circle(xy(v),5,GOLD)
	for p in land.HUBS:
		draw_arc(xy(p),8,0,TAU,24,WHITE,2,true)
	for i in 3:
		var town: Vector2=land.TOWNS[i]
		draw_rect(Rect2(xy(town)-Vector2(6,6),Vector2(12,12)),GOLD)
		tag(town+Vector2(0,-244),["Cedar Hollow","Juniper Vale","Amber Basin"][i],GOLD,18)
	for i in land.props.MARKS.size():
		var p := xy(land.props.monuments[i])
		if i<3:
			draw_line(p,p+Vector2(17,15),CYAN,1.5)
			p+=Vector2(17,15)
		draw_circle(p,12,INK)
		label(p+Vector2(-5,5),str(i+1),15,CYAN)
	tag(Vector2(-3600,1960),"Juniper Lake",CYAN)
	tag(Vector2(-3880,530),"Jade River",CYAN)
	tag(Vector2(1070,-2860),"Red Ridge",Color("ff9179"))
	tag(Vector2(2150,-3350),"Tunnel",WHITE,14)
	tag(Vector2(3320,3320),"Sunfire Dunes",GOLD)
	tag(Vector2(0,-430),"Heartland",WHITE)
	tag(Vector2(-3370,-1150),"Cedar Run",WHITE)
	tag(Vector2(-1800,-3800),"Summit Pass",WHITE)
	tag(Vector2(4160,-2670),"Red Basin",WHITE)
	tag(Vector2(2840,2090),"Dune Traverse",GOLD)
	tag(Vector2(-5180,-3180),"H1",WHITE)
	tag(Vector2(-1250,-1920),"H2",WHITE)
	tag(Vector2(-2950,3400),"H3",WHITE)
	tag(Vector2(1800,50),"H4",WHITE)
	tag(Vector2(5090,3330),"H1",WHITE)
	label(Vector2(1300,140),"ROAD KEY",25)
	var names := ["H1   Frontier","H2   Skyline","H3   South Pines","H4   Crossvale","Country roads & ramps","Dirt, gravel & sand","Red Ridge Pass","River & lake"]
	for i in names.size():
		var y := 187+i*40
		draw_line(Vector2(1302,y-6),Vector2(1354,y-6),[roads.COLORS[3],roads.COLORS[3],roads.COLORS[3],roads.COLORS[3],WHITE,GOLD,Color("ff7960"),CYAN][i],6 if i<4 else 3)
		label(Vector2(1370,y),names[i],19)
	label(Vector2(1300,520),"LANDMARKS",25)
	for i in land.props.TITLES.size():
		label(Vector2(1302,571+42*i),"%02d"%[i+1],18,CYAN)
		label(Vector2(1350,571+42*i),land.props.TITLES[i],19)
	label(Vector2(1300,905),"FIELD NOTES",25)
	label(Vector2(1300,952),"■   Town with fuel stop",19,GOLD)
	label(Vector2(1300,993),"○   Roundabout",19)
	label(Vector2(1300,1034),"●   Jump",19,GOLD)
	label(Vector2(1300,1075),"●   Bridge approach",19,CYAN)
	label(Vector2(1300,1150),"Wet / dry grip     •     T",18)
	label(Vector2(54,1240),"CARX     /     TIMBER RIDGE UPGRADE",19,CYAN)
	draw_line(Vector2(1054,1229),Vector2(1254,1229),WHITE,4)
	for i in 3:
		var x := 1054+i*100
		draw_line(Vector2(x,1221),Vector2(x,1238),WHITE,3)
		label(Vector2(x-6,1260),str(i)+" km",14)
