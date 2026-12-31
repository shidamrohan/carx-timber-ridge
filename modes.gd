extends Node2D
const LIME=Color("daff55")
const MUTED=Color("a9b7c7")
const CARDS=[Rect2(64,194,564,385),Rect2(652,194,564,385)]
var bold:=FontVariation.new()
var photos:=[]
var selected:=0
var loading:=false

func _ready():
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=.95
	bold.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.16,1),Vector2.ZERO)
	for file in ["world","road"]:
		var path:String="res://highway/"+file+".png"
		photos.append(load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(path)))

func _input(event):
	if loading:return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		for i in 2:
			if CARDS[i].has_point(event.position):
				selected=i
				queue_redraw()
				if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:launch()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:get_tree().quit()
			KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_TAB:selected=1-selected
			KEY_1,KEY_KP_1:selected=0;launch()
			KEY_2,KEY_KP_2:selected=1;launch()
			KEY_F:selected=1;launch(true)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:launch()
		queue_redraw()

func launch(free_drive:=false):
	loading=true
	queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var world:="res://upgrade/valley.tscn" if "upgrade" in OS.get_cmdline_user_args() else "res://valley.tscn"
	var road:="res://highway/drive.tscn" if free_drive else "res://highway/mission.tscn"
	get_tree().change_scene_to_file(road if selected==1 else world)

func title(pos:Vector2,txt:String,px:int,col:=Color.WHITE,heavy:=false):
	draw_string(bold if heavy else ThemeDB.fallback_font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _draw():
	draw_rect(Rect2(0,0,1280,720),Color("09111a"))
	for i in 8:
		var x:=870+i*62
		draw_line(Vector2(x,0),Vector2(x-355,720),Color("101c29"),31)
	title(Vector2(64,62),"CARX",31,LIME,true)
	title(Vector2(175,60),"T I M B E R    R I D G E",16,MUTED)
	draw_line(Vector2(64,86),Vector2(1216,86),Color("354152"))
	title(Vector2(64,156),"CHOOSE YOUR DRIVE",50,Color.WHITE,true)
	for i in 2:
		var card:Rect2=CARDS[i]
		var pos:=card.position
		var active:=selected==i
		var accent:=LIME if active else Color.WHITE
		draw_rect(card,Color("202e3b") if active else Color("14212d"))
		draw_texture_rect_region(photos[i],Rect2(pos,Vector2(564,258)),Rect2(0,70,1152,527),Color.WHITE if active else Color(.77,.81,.86))
		draw_rect(Rect2(pos+Vector2(18,18),Vector2(48,36)),accent)
		title(pos+Vector2(28,44),"0"+str(i+1),21,Color("09111a"),true)
		title(pos+Vector2(23,314),["OPEN WORLD","HIGHWAY ROAD"][i],38,accent,true)
		title(pos+Vector2(24,351),["Explore Timber Ridge, from towns to trails.","10 km to the pump. Make one tank last."][i],18,Color("c5d0db"))
		if active:
			draw_rect(card,LIME,false,3.)
			draw_polyline(PackedVector2Array([pos+Vector2(508,283),pos+Vector2(524,299),pos+Vector2(508,315)]),LIME,4,true)
	title(Vector2(65,647),"LOADING ROAD…" if loading else "1 / 2   Drive     •     F   Highway free drive     •     Esc   Quit",19,LIME if loading else MUTED)
	title(Vector2(1030,647),"LANCER  EVO  V",21,Color.WHITE,true)

