extends RefCounted
const FILE:="user://collection.cfg"
const NAMES:=["Series II","Kestrel GT","Vesper RS","Cairn 4X","Mesa XT","Dune Fox"]
const TYPES:=["Rally sedan","Sports coupe","Supercar","SUV","Pickup","Buggy"]
const PAINT:=["b50919","ed6425","ffbf2d","236669","254ac1","84948a","e4e5de","222631"]
const COLORS:=["Ruby","Ember","Solar","Lagoon","Cobalt","Sage","Pearl","Graphite"]
const RIMS:=["acb5be","343b43","bb9054","eceeea"]
const TRIM:=["Alloy","Carbon","Bronze","White"]
const LABELS:=["Paint","Wheels","Rim finish","Body kit","Spoiler","Ride height","Engine","Drive","Diff lock","Anti-roll"]
const COUNTS:=[8,3,4,3,3,6,4,3,11,11]
const POWER:=[1.,1.18,1.86,1.07,1.24,.74]
const MASS:=[1380.,1280.,1480.,1940.,2060.,830.]
const RADIUS:=[.33285,.33285,.33285,.392,.395,.414]
const EYE:=[0.,-.06,-.115,.18,.16,.065]
const STOCK:=[
	[0,0,0,0,0,1,0,0,5,6],
	[4,1,0,0,0,1,0,1,4,7],
	[1,2,1,1,1,1,0,0,6,8],
	[5,1,1,0,0,2,0,0,5,4],
	[6,2,0,0,0,2,0,1,5,5],
	[2,1,2,0,0,3,0,0,7,3]]
var active:=0
var builds:=[]
var path:String

func _init(file:=FILE):
	path=file
	var data:=ConfigFile.new()
	if FileAccess.file_exists(path):data.load(path)
	active=clampi(int(data.get_value("garage","selected",0)),0,NAMES.size()-1)
	for i in NAMES.size():
		var spec:Array=STOCK[i].duplicate()
		for j in LABELS.size():
			var v=data.get_value(NAMES[i],LABELS[j],spec[j])
			if v is int:spec[j]=clampi(v,0,COUNTS[j]-1)
		builds.append(spec)

func save()->Error:
	var data:=ConfigFile.new()
	data.set_value("garage","selected",active)
	for i in builds.size():
		for j in LABELS.size():data.set_value(NAMES[i],LABELS[j],builds[i][j])
	return data.save(path)

func lift()->float:return (builds[active][5]-1)*.025
func power()->float:return POWER[active]*[1.,1.12,1.26,1.44][builds[active][6]]
func lock()->float:return .46 if builds[active][8]==5 else builds[active][8]*.1
func bar()->float:return 2400.+900.*builds[active][9]
func setup(d):
	var b:Array=builds[active]
	d.drivetrain=b[7]
	d.diff_lock=lock()
	d.anti_roll=bar()
	d.power_scale=power()
	d.mass_kg=MASS[active]
	d.ride_height=lift()
	d.radius=RADIUS[active]
	d.cg_height=[.52,.46,.41,.72,.69,.5][active]+lift()
	d.rpm_factor=d.FINAL*60./(TAU*d.radius)
	d.loose_bonus=[1.,.96,.89,1.12,1.09,1.24][active]

func values()->Array:
	var b:Array=builds[active]
	return [COLORS[b[0]],["Touring","Five spoke","Turbine"][b[1]],TRIM[b[2]],["Factory","Sport","Trail"][b[3]],["Factory","Lip","Wing"][b[4]],"%+d mm"%roundi(lift()*1000.),["Standard","Stage 1","Stage 2","Stage 3"][b[6]],["AWD","RWD","FWD"][b[7]],"%d%%"%roundi(lock()*100.),"%.1f kN/m"%(bar()/1000.)]
