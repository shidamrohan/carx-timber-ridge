extends Node3D
# Lancer Evolution V. Coordinates in metres, nose along -Z.
const AXLE := 1.255
const RADIUS := .33285
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var model := preload("res://coachwork.gd").new()
var wheels := []
var calipers := []
var spin := 0.
var steering := Node3D.new()
var needles := []
var vapor := CPUParticles3D.new()
var spill := SpotLight3D.new()
var body_paint:=ShaderMaterial.new()
var reflections := ReflectionProbe.new()
var brakes:StandardMaterial3D
var reverse:StandardMaterial3D
var beams:StandardMaterial3D

var collection
var eye_offset:=0.
var series_ii := false

func _ready():
	body_paint.shader=preload("res://evo_paint.gdshader")
	if collection==null:collection=preload("res://collection.gd").new()
	if "drive" in get_parent():collection.setup(get_parent().drive)
	var spec:Array=collection.builds[collection.active]
	eye_offset=collection.EYE[collection.active]
	if spec[0]!=0:
		var color:=Color(collection.PAINT[spec[0]])
		body_paint.set_shader_parameter("paint",Vector3(color.r,color.g,color.b))
	series_ii = collection.active==0 and preload("res://evo_v/series_ii.gd").mount(self)
	if series_ii:
		exhaust_effects(Vector3(.544,.201,2.18))
		preload("res://collection_body.gd").new().kit(self)
		if spec[1]!=0:
			for key in ["trim","steel","rubber","tire","rotor","silver","rim"]:
				model.material(key,"17191e" if key in ["trim","rubber","tire"] else "9ba2ae",.38,.62 if key in ["rim","steel","silver"] else 0.)
			for hub in wheels:
				hub.mesh=ArrayMesh.new()
				build_wheel(signf(hub.position.x))
				model.finish(hub)
			model.geometry.clear()
		elif spec[2]!=0:
			for hub in wheels:
				for i in hub.mesh.get_surface_count():
					if hub.mesh.surface_get_material(i).resource_name.begins_with("Enamel white"):
						hub.get_surface_override_material(i).albedo_color=Color(collection.RIMS[spec[2]])
	else:
		if collection.active==0:push_warning("Series II missing, using procedural vehicle")
		procedural_vehicle()
	setup_reflections()

func procedural_vehicle():
	model.paints["red"]=body_paint
	model.material("trim","14161a",.41,.13)
	model.material("tire","19191b",.82)
	model.material("inside","272930",.78)
	model.material("silver","bac5cf",.23,.8)
	model.material("rotor","64666b",.38,.67)
	model.material("rim","f1f2ed",.27,.37)
	model.material("amber","ff8513",.26,.21,.2)
	model.material("ruby","840615",.17,.32,.08)
	model.material("white","f4f5ef",.42)
	model.material("pointer","ff562c",.34,0.,.7)
	model.material("plate","ffbd24",.42)
	model.material("dial","a0f3ef",.32,.1,.8)
	brakes=model.material("stop","ff0a12",.18,.24,.18)
	reverse=model.material("back","b6c9d7",.22,.44,.01)
	beams=model.material("beam","e8f6ff",.18,.38,.01)
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://automotive_glass.gdshader")
	if "daylight" in get_parent():
		glass.set_shader_parameter("cloud_field",get_parent().daylight.sky.get_shader_parameter("cloud_field"))
	glass.set_shader_parameter("tint",.75)
	model.paints["glass"]=glass
	model.paints["windscreen"]=glass.duplicate()
	model.paints["windscreen"].set_shader_parameter("tint",.54)
	model.paints["lens"]=glass.duplicate()
	model.paints["lens"].set_shader_parameter("tint",.115)
	model.material("graphite","343841",.31,.54)
	model.material("rubber","101116",.89)
	model.material("steel","788799",.19,.84)
	model.material("reflector","bdccdc",.13,.54)
	model.material("bulb","ffc076",.2,.19,.22)
	if collection.active==0:
		body()
		body_details()
		cabin()
		nose()
		tail()
		interior()
		model.finish(self)
		running_gear()
		exhaust()
	else:
		var builder:=preload("res://collection_body.gd").new()
		builder.shape(self)
		model.finish(self)
		interior()
		var inside:=model.finish(self)
		inside.position.y=eye_offset
		steering.position.y+=eye_offset
		for pointer in needles:pointer.position.y+=eye_offset
		builder.kit(self)
		running_gear()
		var outlet:=Vector3(-.555,.373 if builder.tall else .248,builder.end+.103)
		if collection.active==5:
			model.rod("steel",outlet-Z*.46,outlet,.067,26)
			model.rod("rubber",outlet,outlet+Z*.003,.056,26)
			model.finish(self)
		exhaust_effects(outlet)
	model.geometry.clear()

func setup_reflections():
	# Keep the car out of its own environment capture.
	for node in find_children("*","VisualInstance3D",true,false):
		node.layers=2
	reflections.cull_mask=1
	if "reflection_mask" in reflections: reflections.set("reflection_mask",2)
	reflections.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	# Parallax-correct the cubemap as the bonnet and roof move through it.
	reflections.box_projection=true
	reflections.size=Vector3(54,18,54)
	reflections.max_distance=85.
	reflections.intensity=.94
	reflections.enable_shadows=false
	reflections.top_level=true
	add_child(reflections)
	reflections.global_position=global_position+Y*1.25

func _process(_dt):
	# Refresh the static capture by distance, never six extra views per frame.
	var center:=global_position+Y*1.25
	var distance:float=[45.,32.,23.,14.][preload("res://preferences.gd").values[0]]
	if reflections.visible and (center.distance_squared_to(reflections.global_position)>distance*distance or absf(center.y-reflections.global_position.y)>5.):
		reflections.global_position=center

# Shape the existing sections in the same coordinate space as the axles.
# The rocker, arches and bumper returns share the same edge vertices.
func panel_width(z:float,y:float) -> float:
	var dz:=absf(absf(z)-AXLE)
	var radius:=Vector2(dz,maxf(0.,y-.318)).length()
	var flare:=(1.-smoothstep(.371,.49,radius))*.043
	flare*=smoothstep(.17,.32,y)*(1.-smoothstep(.675,.73,y))
	var waist:=.833+.025*sin(clampf((y-.18)/.7,0.,1.)*PI*.84)
	var shoulder:=.01*exp(-pow((y-.698)/.039,2.))
	var skirt:=.029*(1.-smoothstep(.183,.314,y))
	var arch:=.029*(1.-smoothstep(.23,.62,dz))
	var bumper:=smoothstep(1.52,1.89,absf(z))*(.021+.021*(1.-smoothstep(.45,.588,y)))
	return waist+arch+flare+shoulder+skirt+bumper

# Differentiate the panel at fixed height. Wheel cut-outs otherwise skew the
# normal where the sampling rows fan out abruptly at the edge of the opening.
func panel_normal(v:Vector3) -> Vector3:
	if absf(v.z)>1.99 or v.y>.708 or v.y<.18: return Vector3.ZERO
	var dy:=panel_width(v.z,v.y+.006)-panel_width(v.z,v.y-.006)
	var dz:=panel_width(v.z+.006,v.y)-panel_width(v.z-.006,v.y)
	return Vector3(.012*signf(v.x),-dy,-dz).normalized()

func body():
	var cuts:=[-2.14,-.975,1.58,2.15]
	for i in range(-40,41):
		var z:=i*.05
		if absf(absf(z)-AXLE)>.372 and absf(z-1.58)>.001: cuts.append(z)
	for end in [-AXLE,AXLE]:
		cuts.append(end-.362)
		cuts.append(end+.362)
		for j in 37: cuts.append(end-.359*cos(j*PI/36.))
	for i in range(1,10):
		var t:=sin(i*PI/20.)
		cuts.append(-2.-.14*t)
		cuts.append(2.+.15*t)
	cuts.sort()
	model.box("trim",Vector3(0,.325,0),Vector3(1.25,.34,4.17),.07)
	for s:float in [-1.,1.]:
		var sections:=[]
		var liner:=[]
		for z:float in cuts:
			var dz:=absf(absf(z)-AXLE)
			var h:=.905+.048*smoothstep(-.85,1.5,z)-.184*smoothstep(.81,2.37,-z)-.066*smoothstep(1.85,2.25,z)
			h+=.03*smoothstep(1.39,2.06,-z)+.045*smoothstep(-1.48,-1.035,z)*(1.-smoothstep(-1.035,-.72,z))
			var bottom:=.15 if dz>.3591 else .318+sqrt(maxf(0.,.359*.359-dz*dz))
			var corner:=clampf((absf(z)-2.)/(.14 if z<0. else .15),0.,1.)
			var bevel:=1.-sqrt(maxf(0.,1.-corner*corner))
			var section:=[]
			for level:float in [.15,.16,.184,.21,.28,.39,.465,.50,.523,.54,.554,.59,.65,.682,.704,.716]:
				var y:=lerpf(bottom,.716,(level-.15)/.566)
				var w:=panel_width(z,y)
				var edge:=.774 if z<0. else .795
				var x:=lerpf(w,edge,bevel)
				if level==.15: x-=.018
				if level==.16: x-=.005
				var depth:=z
				if corner>0.:
					var roll:=1.-smoothstep(.49,.554,y)
					var offset:=.054+.029*roll if z<0. else .071*roll
					depth+=signf(z)*offset*corner
				section.append(Vector3(x*s,y,depth))
			var shoulder:Vector3=section[-1]
			var x:=shoulder.x
			var tip:=shoulder.z
			section.append(Vector3(x*.985,lerpf(.716,h,.47),tip))
			section.append(Vector3(x*.957,lerpf(.716,h,.78),lerpf(tip,z,.32)))
			section.append(Vector3(x*.918,h-.007,lerpf(tip,z,.6)))
			section.append(Vector3(x*.74,h+.008,z))
			section.append(Vector3(0,h+.023,z))
			sections.append(section)
			liner.append([section[0],section[0]-X*s*.263+Y*.006])
		model.strip("rubber",liner,-Y)
		var count:int=sections[0].size()-1
		for j in count:
			var rows:=[]
			for a in sections:
				var adjacent:Vector3=a[mini(j+2,count)]
				if j==count-1: adjacent=Vector3(-a[j].x,a[j].y,a[j].z)
				var row:=[a[j],a[j+1],a[maxi(0,j-1)],adjacent]
				if j<count-4:
					row.append(panel_normal(a[j]))
					row.append(panel_normal(a[j+1]))
				if j>=count-2 and a[0].z>-.9751 and a[0].z<1.5801:
					if not rows.is_empty():
						rows.append(row)
						model.strip("red",rows,Y,true)
						rows=[]
					if a[0].z<1.5799: continue
				rows.append(row)
			model.strip("red",rows,X*s if j<count-3 else Y,true)
		# Roll each end across the same profile, including the headlamp pocket.
		for idx in [0,sections.size()-1]:
			var a:Array=sections[idx]
			var cap:=[]
			for j in count:
				var v:Vector3=a[j]
				var inset:=.105*smoothstep(.523,.554,v.y)*(1.-smoothstep(.682,.716,v.y)) if idx==0 else 0.
				cap.append([v,Vector3(v.x-s*.016,v.y,v.z+inset),Vector3(0,v.y,v.z+inset)])
			for col in 2:
				var seam:=[]
				for row in cap: seam.append([row[col],row[col+1]])
				model.strip("red",seam,-Z if idx==0 else Z)
			var v:Vector3=a[count-1]
			model.quad("red",v,a[count],Vector3(0,v.y,v.z),v,-Z if idx==0 else Z)
		model.box("inside",Vector3(.775*s,.665,.266),Vector3(.064,.484,2.416),.03)
		model.box("trim",Vector3(.759*s,.895,.16),Vector3(.092,.061,2.33),.023,Basis(X,-.021))

		model.box("trim",Vector3(.858*s,.141,0),Vector3(.118,.017,1.79),.007)

		for z:float in [-.797,.15,.91]:
			var seam:=[]
			for j in 17:
				var u:=j/16.
				var y:=lerpf(.245 if z<.9 else .535,.844,u)
				var depth:=z-.035*(1.-u)
				var x:=panel_width(depth,y)
				if y>.716: x=panel_width(depth,.716)-.015*(y-.716)/.128
				seam.append(Vector3((x+.001)*s,y,depth))
				if j>0: model.rod("trim",seam[-2],seam[-1],.003,6)
		for z:float in [-.023,.776]:
			model.box("trim",Vector3(.859*s,.807,z),Vector3(.022,.042,.161),.01)
			model.box("red",Vector3(.873*s,.81,z),Vector3(.03,.032,.156),.012)
		model.box("amber",Vector3(.888*s,.75,-.991),Vector3(.023,.035,.071),.01)
		model.text("silver","EVOLUTION V",Vector3(.866*s,.416,.587),.04,Basis(Y,s*PI/2))

func body_details():
	for s:float in [-1.,1.]:
		# Tapered bonnet pressings and edge seams.
		var ridge:=[]
		var last:=Vector3.ZERO
		for i in 21:
			var t:=i*.05
			var z:=lerpf(-2.11,-1.045,t)
			var h:=.905-.184*smoothstep(.81,2.37,-z)+.03*smoothstep(1.39,2.06,-z)+.045*smoothstep(-1.48,-1.035,z)
			var p:=Vector3(s*(.435+t*.109),h+.012,z)
			ridge.append([p-X*s*.076,p+Y*(.019*sin(t*PI))])
			var q:=Vector3(s*(.58+.089*t),h+.009,z)
			if i>0: model.rod("trim",last,q,.0035,6)
			last=q
		model.strip("red",ridge,Y)

		model.box("graphite",Vector3(.863*s,.157,0),Vector3(.06,.02,1.737),.01)
		model.box("trim",Vector3(.689*s,.256,2.226),Vector3(.178,.057,.021),.009)
		model.box("ruby",Vector3(.689*s,.256,2.238),Vector3(.144,.029,.008),.004)
		model.box("trim",Vector3(.515*s,.178,2.197),Vector3(.037,.094,.143),.015)
		for i in 3:
			model.box("graphite",Vector3(s*(.116+i*.126),.163,2.151),Vector3(.017,.067,.166),.007,Basis(X,.1))
		for i in 6:
			model.box("graphite",Vector3(s*.748,.269+i*.031,-2.237),Vector3(.093,.008,.009))
		for i in 17:
			var x:=s*(.013+.0193*i)
			model.box("graphite",Vector3(x,.622,-2.134),Vector3(.006,.117,.004),0.,Basis(Z,.28*s))
	# Rear quarter fuel door follows the flare.
	for i in 4:
		var a:=Vector3(-.888,.827,1.541)
		var v:=[Vector3(0,-.071,-.073),Vector3(.005,.058,-.073),Vector3(.011,.058,.058),Vector3(.005,-.071,.058)]
		model.rod("trim",a+v[i],a+v[(i+1)%4],.0028,6)

func cabin():
	var roof:=[]
	for i in 19:
		var t:=i/18.
		var q:=sin(t*PI)
		roof.append([-.40+t*1.17,1.387+.044*q,.59+.025*q])
	for s:float in [-1.,1.]:
		var top:=[]
		var rail:=[]
		for r in roof:
			var corner:=Vector3(s*r[2],r[1]-.027,r[0])
			var crown:=Vector3(0,r[1],r[0])
			var lip:=corner+Vector3(s*.042,-.053,0)
			top.append([corner,crown,lip,Vector3(-corner.x,corner.y,corner.z)])
			rail.append([lip,corner,lip-Y*.034,crown])
		model.strip("red",top,Y,true)
		model.strip("red",rail,X*s+Y,true)
		var a:=Vector3(.782*s,.93,-1.022)
		var b:=Vector3(.627*s,1.337,-.391)
		var c:=Vector3(.63*s,1.337,.754)
		var d:=Vector3(.783*s,.948,1.354)
		var e:=Vector3(.786*s,.949,1.592)
		var panes:=[]
		for j in 17:
			var u:=j/16.
			var bow:=X*s*.012*sin(PI*u)
			panes.append([a.lerp(d,u)+bow,b.lerp(c,u)+bow*.3])
		model.strip("glass",panes,X*s)
		model.quad("red",c,d,e,c+Z*.076,X*s)
		model.rod("red",a,b,.038)
		var trim_line:=[]
		var drip:=[]
		for i in 25:
			var u:=i/24.
			var path:=b.lerp(c,u)
			var drop:=.062*pow(absf(u*2.-1.),9.)
			var edge:=path+Vector3(s*drop*.36,-drop-.019,.065*(1.-2.*u)*drop/.062)
			var top_edge:=path+Vector3(.008*s,.012+.039*sin(PI*u),0.)
			trim_line.append([edge,top_edge])
			drip.append([edge-Y*.013,edge])
		model.strip("red",trim_line,X*s)
		model.strip("trim",drip,X*s)
		model.rod("red",b,c,.028)
		model.rod("trim",a,d,.017)
		model.rod("trim",a+Z*.061,b+Z*.061-Y*.012,.017)
		model.rod("trim",b-Y*.021,c-Y*.021,.021)
		model.rod("trim",a.lerp(d,.49),b.lerp(c,.47),.037)
		model.rod("trim",a.lerp(d,.49)+X*s*.031,b.lerp(c,.47)+X*s*.032,.019)
		model.rod("trim",a.lerp(d,.879),c-Z*.055,.011)
		model.rod("red",c,e,.051)
		model.rod("trim",c-Z*.036,d-Z*.04,.025)
		model.rod("trim",a+Z*.13,Vector3(.947*s,1.,-.763),.028)
		model.box("red",Vector3(.948*s,1.026,-.768),Vector3(.207,.107,.126),.048)
		model.box("trim",Vector3(.949*s,1.023,-.714),Vector3(.185,.091,.023),.011)
		model.box("silver",Vector3(.949*s,1.024,-.701),Vector3(.158,.073,.009),.004)
	for end:float in [-1.,1.]:
		var front:=end<0
		var rows:=[]
		for i in 25:
			var u:=i/12.-1.
			var curve:=1.-u*u
			var low:=Vector3(.782*u,.931+.021*curve if front else .949,(-1.022 if front else 1.592)+end*(.12 if front else .051)*curve)
			var high:=Vector3(.621*u,1.354+.033*curve,-.4 if front else .77)
			rows.append([low,high])
			if i>0:
				for j in 2: model.rod("trim",rows[i-1][j],rows[i][j],.014,8)
		model.strip("windscreen" if front else "glass",rows,Z*end)
		if front:
			for i in [2,12]:
				var pivot:Vector3=rows[i+2][0].lerp(rows[i+2][1],.048)-Z*.009
				var blade:Vector3=rows[i+5][0].lerp(rows[i+5][1],.094)-Z*.009
				model.rod("trim",pivot,blade,.008)
				model.rod("trim",blade-X*.237,blade+X*.237+Y*.022,.009)
		if not front:
			for i in range(1,10): model.rod("trim",rows[2][0].lerp(rows[2][1],i*.087),rows[22][0].lerp(rows[22][1],i*.087),.0015,5)

func emblem(p:Vector3,normal:Vector3):
	for i in 3:
		var v:=Y.rotated(Z,i*TAU/3.)
		model.quad("silver",p,p+v.rotated(Z,PI/6)*.029,p+v*.05,p+v.rotated(Z,-PI/6)*.029,normal)

func nose():

	model.box("trim",Vector3(0,.148,-2.148),Vector3(1.57,.028,.193),.018)

	model.box("trim",Vector3(0,.622,-2.114),Vector3(.715,.143,.033),.016)
	model.box("trim",Vector3(0,.337,-2.224),Vector3(.819,.262,.024),.011)
	for j in 12:
		model.box("silver",Vector3(0,.229+.018*j,-2.242),Vector3(.73,.006,.005))
	emblem(Vector3(0,.621,-2.141),-Z)
	model.box("white",Vector3(0,.49,-2.252),Vector3(.47,.118,.018),.008)
	model.text("trim","TR  05 EVO",Vector3(0,.49,-2.264),.081,Basis(Y,PI))
	for s:float in [-1.,1.]:
		var p:=Vector3(.565*s,.622,-2.111)
		model.box("trim",p,Vector3(.377,.151,.052),.025)
		model.box("silver",p-Z*.025,Vector3(.361,.13,.027),.013)
		for j in [-1.,1.]:
			var lamp:Vector3=p+X*(j*.071-.031)*s
			model.rod("trim",lamp,lamp-Z*.041,.059,32)
			model.rod("reflector",lamp-Z*.041,lamp-Z*.044,.053,32)
			model.rod("steel",lamp-Z*.044,lamp-Z*.046,.039,32)
			model.rod("beam",lamp-Z*.046,lamp-Z*.049,.028,32)
		model.box("amber",p+Vector3(.145*s,0,-.041),Vector3(.065,.112,.016),.007)
		for j in 8:
			model.box("bulb",p+Vector3(s*(j*.007+.12),0,-.052),Vector3(.0016,.097,.004))
		model.box("lens",p-Z*.065,Vector3(.375,.149,.028),.013)
		var fog:=Vector3(.55*s,.339,-2.223)
		model.rod("trim",fog+Z*.02,fog-Z*.017,.123,40)
		model.rod("silver",fog,fog-Z*.022,.104,40)
		model.rod("steel",fog-Z*.022,fog-Z*.025,.093,40)
		model.rod("reflector",fog-Z*.025,fog-Z*.027,.079,40)
		model.rod("beam",fog-Z*.027,fog-Z*.031,.054,40)
		for j in [-1.,1.]:
			model.box("silver",fog+Vector3(0,.046*j,-.033),Vector3(.133,.004,.003))
		model.box("trim",Vector3(.748*s,.351,-2.221),Vector3(.12,.226,.027),.013)
		var vent:=Vector3(.182*s,.847,-1.498)
		model.box("trim",vent,Vector3(.29,.023,.293),.009,Basis(X,-.172))
		for j in 5:
			model.box("red",vent+Vector3(0,-.004+.0087*j,-.101+.05*j),Vector3(.285,.012,.023),.006,Basis(X,.18))

func tail():

	model.box("trim",Vector3(0,.504,2.203),Vector3(1.625,.012,.047),.005)
	model.box("trim",Vector3(0,.208,2.218),Vector3(1.113,.053,.036),.014)
	model.box("red",Vector3(0,.879,2.123),Vector3(1.486,.103,.111),.043)
	model.box("trim",Vector3(0,.65,2.155),Vector3(.533,.175,.022),.01)
	model.box("plate",Vector3(0,.65,2.17),Vector3(.487,.131,.014),.006)
	model.text("trim","TR  05 EVO",Vector3(0,.65,2.181),.089)
	model.text("silver","MITSUBISHI",Vector3(-.465,.818,2.164),.041)
	model.text("silver","LANCER",Vector3(.472,.818,2.164),.046)
	emblem(Vector3(0,.81,2.165),Z)
	for s:float in [-1.,1.]:
		var p:=Vector3(.543*s,.649,2.157)
		model.box("trim",p-Z*.011,Vector3(.535,.233,.05),.024)
		model.box("lens",p+Z*.046,Vector3(.516,.209,.019),.009)
		model.box("ruby",p,Vector3(.516,.215,.052),.025)
		model.box("stop",p+Vector3(.035*s,.065,.025),Vector3(.416,.065,.018),.009)
		model.box("stop",p+Vector3(.035*s,-.066,.025),Vector3(.418,.039,.018),.008)
		model.box("back",p+Vector3(-.059*s,0,.03),Vector3(.206,.048,.011),.005)
		model.box("amber",p+Vector3(.136*s,0,.03),Vector3(.168,.048,.011),.005)
		model.box("ruby",Vector3(.805*s,.65,2.06),Vector3(.079,.204,.229),.039,Basis(Y,-s*.354))
		model.box("ruby",p+Vector3(.224*s,0,-.008),Vector3(.066,.194,.07),.031)
		for j in 16: model.box("ruby",p+Vector3((j*.024-.145)*s,0,.037),Vector3(.0015,.111,.003))
		for j in 9:
			model.box("stop",p+Vector3((j*.043-.14)*s,.065,.036),Vector3(.024,.035,.008),.004)
		# Swept wing end plates, broad feet and a thin adjustable blade.
		model.box("red",Vector3(.684*s,.937,1.995),Vector3(.10,.064,.299),.026,Basis(X,.14))
		model.box("red",Vector3(.684*s,1.09,2.042),Vector3(.051,.284,.133),.025,Basis(X,.46))
		model.box("red",Vector3(.684*s,1.207,2.092),Vector3(.049,.152,.124),.024,Basis(X,-.31))
	# Keep the blade centre and mounts. Camber the chord and taper the trailing edge.
	var blade:=[]
	for i in 33:
		var a:=TAU*i/32.
		var u:=.5-.5*cos(a)
		var height:=1.237+.011*sin(PI*u)-.016*u+.016*sin(a)*(1.3-u)
		var depth:=1.974+.176*u
		blade.append([Vector3(-.695,height,depth),Vector3(.695,height,depth)])
	model.strip("red",blade.slice(0,17),Y)
	model.strip("graphite",blade.slice(16),-Y)
	model.box("stop",Vector3(0,.912,2.179),Vector3(.323,.025,.018),.008)

func interior():
	model.box("inside",Vector3(0,.787,-.77),Vector3(1.565,.365,.591),.074)
	model.box("trim",Vector3(0,.827,-.516),Vector3(1.49,.143,.153),.035)
	if collection.active not in [4,5]:model.box("inside",Vector3(0,.786,.951),Vector3(1.44,.49,.25),.084)
	if collection.active not in [4,5]:model.box("inside",Vector3(0,.881,1.352),Vector3(1.57,.149,.561),.046)
	model.box("trim",Vector3(0,.679,.22),Vector3(.203,.16,1.27),.047)
	model.rod("silver",Vector3(0,.738,-.155),Vector3(0,.871,-.12),.014)
	model.box("trim",Vector3(0,.89,-.12),Vector3(.061,.067,.064),.03)
	model.box("trim",Vector3(.364,.992,-.555),Vector3(.425,.24,.164),.07)
	model.box("trim",Vector3(0,1.265,-.408),Vector3(.237,.069,.044),.018)
	model.rod("trim",Vector3(0,1.271,-.42),Vector3(0,1.385,-.339),.012)
	for s:float in [-1.,1.]:
		var x:=.383*s
		model.box("inside",Vector3(x,.859,.162),Vector3(.48,.549,.162),.071,Basis(X,.215))
		for j:float in [-1.,1.]:
			model.box("trim",Vector3(x+j*.192,.914,.11),Vector3(.093,.422,.172),.044,Basis(X,.215))
		model.box("trim",Vector3(x,1.167,.236),Vector3(.273,.201,.145),.06)
		if collection.active not in [4,5]:model.box("inside",Vector3(x,1.083,.982),Vector3(.256,.153,.15),.05)
		var center:=Vector3(.364+.086*s,1.018,-.466)
		model.rod("trim",center-Z*.065,center,.082,32)
		for i in 13:
			var dir:=Y.rotated(Z,(i-6)*.39)
			model.rod("dial",center+dir*.058,center+dir*.069,.002,5)
		var needle:=Node3D.new()
		needle.position=center+Z*.004
		add_child(needle)
		var pointer:=MeshInstance3D.new()
		var dial_hand:=BoxMesh.new()
		dial_hand.size=Vector3(.005,.062,.004)
		pointer.mesh=dial_hand
		pointer.material_override=model.paints["pointer"]
		pointer.position.y=.029
		needle.add_child(pointer)
		needles.append(needle)
	model.box("trim",Vector3(0,.926,-.431),Vector3(.226,.127,.046),.02)
	model.text("dial","TIMBER RIDGE",Vector3(0,.942,-.404),.021)
	for i in 4: model.box("dial",Vector3(-.01,.897+i*.007,-.405),Vector3(.135-i*.015,.003,.005))
	model.rod("trim",Vector3(.365,.938,-.536),Vector3(.365,1.004,-.269),.04)
	steering.position=Vector3(.365,1.004,-.269)
	steering.rotation.x=-.28
	add_child(steering)

func running_gear():
	var ring:=TorusMesh.new()
	ring.inner_radius=.145
	ring.outer_radius=.178
	model.append("trim",ring,Transform3D(Basis(X,PI/2),Vector3.ZERO))
	for i in 3: model.rod("silver",Vector3.ZERO,-Y.rotated(Z,i*TAU/3.)*.16,.018)
	model.rod("trim",-Z*.025,Z*.026,.059,24)
	if collection.active==0:emblem(Z*.029,Z)
	model.finish(steering)
	for side:float in [-1.,1.]:
		var wheel_mesh:MeshInstance3D
		for axle:float in [-AXLE,AXLE]:
			var hub:=Node3D.new()
			hub.position=Vector3(side*.777,collection.RADIUS[collection.active],axle)
			add_child(hub)
			wheels.append(hub)
			var caliper:=Node3D.new()
			add_child(caliper)
			calipers.append(caliper)
			model.box("red",Vector3(side*.101,0,.14),Vector3(.013,.157,.063),.006)
			model.finish(caliper)
			if wheel_mesh==null:
				build_wheel(side)
				wheel_mesh=model.finish(hub)
			else: hub.add_child(wheel_mesh.duplicate())
			hub.get_child(0).scale=Vector3.ONE*collection.RADIUS[collection.active]/.321

func build_wheel(s:float):
	var spec:Array=collection.builds[collection.active]
	model.paints["rim"].albedo_color=Color(collection.RIMS[spec[2]])
	var axis:=X*s
	var rot:=Basis(Z,PI/2)
	model.rod("tire",-axis*.095,axis*.095,.312,52)
	for j:float in [-1.,1.]:
		var tire:=TorusMesh.new()
		tire.inner_radius=.214
		tire.outer_radius=.318
		tire.rings=52
		tire.ring_segments=12
		model.append("tire",tire,Transform3D(rot,axis*.064*j))
	for i in 64:
		var turn:=Basis(X,i*TAU/64.)
		for j:float in [-1.,1.]:
			model.box("rubber",turn*Vector3(.078*j,.312,0),Vector3(.048,.011,.024),0.,turn*Basis(Y,.21*j))
			model.box("tire",turn*Vector3(.028*j,.316,0),Vector3(.043,.01,.024),0.,turn*Basis(Y,-.31*j))
	for radius:float in [.244,.279,.302]:
		var ring:=TorusMesh.new()
		ring.inner_radius=radius-.002
		ring.outer_radius=radius+.002
		ring.rings=56
		ring.ring_segments=5
		var depth:=.064+sqrt(.052*.052-pow(radius-.266,2.))
		model.append("rubber",ring,Transform3D(rot,axis*depth))
	model.rod("trim",axis*.087,axis*.091,.231,48)
	model.rod("rotor",axis*.092,axis*.096,.174,48)
	model.rod("steel",axis*.096,axis*.097,.093,40)
	for i in 24:
		for j in 2:
			var hole:=Y.rotated(X,i*PI/12.+j*.084)*(.129+.025*j)
			model.rod("trim",axis*.096+hole,axis*.097+hole,.0042,6)
	var lip:=TorusMesh.new()
	lip.inner_radius=.208
	lip.outer_radius=.23
	lip.rings=48
	lip.ring_segments=8
	model.append("rim",lip,Transform3D(rot,axis*.113))
	var spokes:int=[10,5,15][spec[1]]
	for i in spokes:
		var turn:=Basis(X,i*TAU/spokes)
		var width:float=[.029,.056,.019][spec[1]]
		model.box("rim",axis*.119+turn*Y*.136,Vector3(.021,.169,width),.008,turn*Basis(X,.22 if spokes==15 else 0.))
		model.box("silver",axis*.129+turn*Y*.145,Vector3(.003,.118,.005),0.,turn)
		if i%2==0 and spokes==10:
			model.rod("trim",axis*.127+turn*Y*.038,axis*.138+turn*Y*.038,.011,10)
			model.rod("silver",axis*.138+turn*Y*.038,axis*.14+turn*Y*.038,.007,6)
	model.rod("rim",axis*.097,axis*.129,.066,24)
	model.rod("trim",axis*.129,axis*.135,.023,24)
	model.rod("red",axis*.135,axis*.137,.013,20)

func exhaust():
	var outlet:=Vector3(-.59,.183,2.268)
	model.rod("steel",outlet-Z*.34,outlet-Z*.05,.071,40)
	model.rod("rubber",outlet-Z*.05,outlet-Z*.047,.059,40)
	for i in 40:
		var a:=X.rotated(Z,i*TAU/40.)
		var b:=X.rotated(Z,(i+1)*TAU/40.)
		model.quad("silver",outlet+a*.071,outlet+b*.071,outlet+b*.071-Z*.058,outlet+a*.071-Z*.058,a)
		model.quad("graphite",outlet+a*.059,outlet+b*.059,outlet+b*.059-Z*.05,outlet+a*.059-Z*.05,-a)
	var rolled:=TorusMesh.new()
	rolled.inner_radius=.058
	rolled.outer_radius=.072
	rolled.rings=40
	rolled.ring_segments=8
	model.append("silver",rolled,Transform3D(Basis(X,PI/2),outlet))
	model.finish(self)
	exhaust_effects(outlet)

func exhaust_effects(outlet: Vector3):
	add_child(spill)
	spill.position=Vector3(0,.55,2.27)
	spill.rotation=Vector3(-.4,PI,0)
	spill.spot_range=3.2
	spill.spot_angle=59.
	spill.light_specular=.15
	spill.visible=false
	add_child(vapor)
	vapor.position=outlet
	vapor.amount=26
	vapor.lifetime=.68
	vapor.direction=Z
	vapor.spread=13.
	vapor.initial_velocity_min=.65
	vapor.initial_velocity_max=1.24
	vapor.gravity=Y*.32
	vapor.scale_amount_min=.19
	vapor.scale_amount_max=.33
	var growth:=Curve.new()
	growth.add_point(Vector2(0,.45))
	growth.add_point(Vector2(1.,1.))
	vapor.scale_amount_curve=growth
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(.82,.85,.9,.21),Color(.74,.79,.84,0)])
	vapor.color_ramp=fade
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale=true
	var plume:=GradientTexture2D.new()
	plume.gradient=Gradient.new()
	plume.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	plume.fill=GradientTexture2D.FILL_RADIAL
	plume.fill_from=Vector2(.5,.5)
	plume.fill_to=Vector2(1.,.5)
	mat.albedo_texture=plume
	var puff:=QuadMesh.new()
	puff.material=mat
	vapor.mesh=puff
	vapor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func animate(speed:float,steer:float,braking:bool,lights:bool,rpm:=900.):
	for i in wheels.size():
		calipers[i].position=wheels[i].position
		calipers[i].rotation.y=wheels[i].rotation.y
	steering.rotation.z=-steer*2.37
	needles[0].rotation.z=(0. if series_ii else 2.3)-clampf(absf(speed)*.036,0.,4.6)
	needles[1].rotation.z=(.47 if series_ii else 2.3)-clampf(rpm/8000.,0.,1.)*4.6
	brakes.emission_energy_multiplier=2.25 if braking else (.26 if lights else .025)
	reverse.emission_energy_multiplier=2. if speed<-.2 else .01
	beams.emission_energy_multiplier=2.4 if lights else .015
	spill.visible=braking or speed<-.2
	spill.light_color=Color("e6f1ff") if speed<-.2 else Color("ff1510")
	spill.light_energy=2.4 if speed<-.2 else 1.3
	vapor.emitting=absf(speed)<14.
	vapor.initial_velocity_max=1.2+rpm*.00033
