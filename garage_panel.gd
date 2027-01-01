extends Node2D
const lime:=Color("daff55")
const ink:=Color("0b131c")
const muted:=Color("b0bfcd")
const save_box:=Rect2(940,508,286,52)
const exit_box:=Rect2(32,23,130,42)
const reset_box:=Rect2(1111,33,120,34)
var failed:=false
var bold:=FontVariation.new()

func _ready():
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=.94

func row_at(p:Vector2)->int:
	return floori((p.y-89.)/40.) if Rect2(928,89,310,400).has_point(p) else -1

func text(x:float,y:float,value:String,size:int,color:=Color.WHITE,heavy:=false):
	var font:Font=bold if heavy else ThemeDB.fallback_font
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw():
	var garage=get_parent()
	var db=garage.collection
	var id:int=db.active
	var data:Array=db.values()
	draw_rect(Rect2(0,0,1280,80),ink)
	draw_rect(exit_box,Color("23303c"))
	text(49,50,"ESC   /   Back",16,Color.WHITE,true)
	text(184,52,"MY GARAGE",28,lime,true)
	text(397,50,"TIMBER RIDGE     /     COLLECTION     0%d   OF   06"%(id+1),15,muted)
	draw_rect(Rect2(924,22,318,555),Color("0b131cf5"))
	text(943,57,"BUILD",22,Color.WHITE,true)
	draw_rect(reset_box,Color("24313d"))
	text(1129,56,"R    Reset",15,muted,true)
	for i in 10:
		var y:=89+i*40
		var focus:bool=garage.hover==i
		if focus:draw_rect(Rect2(935,y,295,40),Color("2c3944"))
		draw_line(Vector2(943,y),Vector2(1226,y),Color("34404d"))
		text(944,y+25,db.LABELS[i],15,lime if focus else muted)
		text(1057,y+26,"‹",22,lime,true)
		text(1082,y+25,data[i],15,Color.WHITE,true)
		text(1211,y+26,"›",22,lime,true)
	draw_rect(Rect2(1031,102,13,13),Color(db.PAINT[db.builds[id][0]]))
	draw_rect(save_box,lime)
	text(956,541,"SAVE & EQUIP" if not failed else "SAVE FAILED",21,ink,true)
	text(1153,540,"ENTER",15,ink,true)
	draw_rect(Rect2(37,102,327,91),Color("0b131ce6"))
	draw_rect(Rect2(37,102,5,91),lime)
	text(58,145,db.NAMES[id].to_upper(),31,Color.WHITE,true)
	text(58,174,"%d HP     /     %d KG     /     %s"%[roundi(db.power()*278.69),db.MASS[id],data[7]],16,lime,true)
	draw_rect(Rect2(0,585,1280,135),ink)
	for i in 6:
		var x:=40+i*200
		draw_rect(Rect2(x,599,192,79),lime if i==id else Color("1b2733"))
		text(x+14,629,db.NAMES[i],20,ink if i==id else Color.WHITE,true)
		text(x+14,656,db.TYPES[i],15,ink if i==id else muted)
	text(41,707,"Q / E    Vehicle        ↑ ↓    Select        ← →    Change        Drag    Orbit        Scroll    Zoom",15,muted)
	text(1096,707,"UNSAVED" if garage.dirty else "EQUIPPED",15,lime,true)
