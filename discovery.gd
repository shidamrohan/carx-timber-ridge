extends RefCounted

const KNOWN = [Color.WHITE,Color.WHITE,Color("ffe8c9"),Color.WHITE,Color("ff9045")]
const UNKNOWN = [Color.GRAY,Color("b0b5ba"),Color("a7aaae"),Color("95999d"),Color("69696a")]
const METRES = 60.
var seen := {}
var dirty := false
var filename := ""
var last := Vector2.INF
var last_save := 0
var revision := 0

func setup(upgrade: bool):
	if "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args(): return
	filename="user://roads_"+("ridge" if upgrade else "valley")+"_v1.dat"
	restore()

func restore():
	if FileAccess.file_exists(filename):
		var file := FileAccess.open(filename,FileAccess.READ)
		if file:
			var data=file.get_var(false)
			if data is Dictionary: seen=data

func save():
	if not dirty or filename.is_empty(): return
	var f := FileAccess.open(filename,FileAccess.WRITE)
	if f:
		f.store_var(seen)
		dirty=false
		last_save=Time.get_ticks_msec()

func color(tier: int,key: int) -> Color:
	return KNOWN[tier] if seen.has(key) else UNKNOWN[tier]

func visit(game,sectors: Dictionary,cell_size: float):
	if dirty and Time.get_ticks_msec()-last_save>3000: save()
	var p: Vector2=game.p
	if last.distance_squared_to(p)<4: return
	last=p
	var roads=game.land.roads
	var cell := Vector2i((p/cell_size).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for entry in sectors.get(cell+Vector2i(x,y),[]):
				var id: int=entry[2]
				if id<0 or seen.has(entry[3]) or p.distance_squared_to(entry[0])>75*75: continue
				if minf(absf(p.x+350),absf(p.x+1575))<15 and absf(p.y-50)<15 and (game.on_deck!=(roads.NAMES[id] in ["Crossvale Parkway","Orchard Lane"])): continue
				var direction: Vector2=entry[1]-entry[0]
				if absf(direction.normalized().dot(game.velocity.normalized()))<.75: continue
				var q := Geometry2D.get_closest_point_to_segment(p,entry[0],entry[1])
				if q.distance_to(p)<=roads.WIDTHS[id]+1.:
					seen[entry[3]]=true
					dirty=true
					revision+=1
