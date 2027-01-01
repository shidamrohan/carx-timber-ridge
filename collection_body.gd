extends RefCounted

const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var m
var id:int
var wide:float
var belt:float
var roof:float
var end:float
var tall:bool

func shape(car):
	m=car.model
	id=car.collection.active
	tall=id in [3,4]
	wide=[.89,.925,.974,.967,.975,.72][id]
	belt=[.93,.86,.79,1.1,1.12,.76][id]
	roof=[1.42,1.35,1.27,1.79,1.72,1.54][id]
	end=[2.18,2.14,2.19,2.21,2.33,1.78][id]
	if id==5:
		buggy()
		return
	var bottom:=.27 if tall else .145
	var arch:float=car.collection.RADIUS[id]+.055
	var deck:=.68 if id==4 else (1.94 if id==3 else 1.57)
	var front:float=-1.24 if id==2 else -1.
	for side:float in [-1.,1.]:
		var sections:=[]
		for j in 193:
			var z:=lerpf(-end,end,j/192.)
			var distance:=absf(absf(z)-1.255)
			var edge:=smoothstep(end-.39,end,absf(z))
			var width:=wide+.032*(1.-smoothstep(.18,.72,distance))-.096*edge
			var top:=belt+.056*(1.-smoothstep(.08,.61,distance))-.075*edge
			if id==2:top-=.084*smoothstep(1.57,2.18,-z)
			if id==1:top-=.037*smoothstep(1.5,2.14,-z)
			var low:float=bottom if distance>arch else car.collection.RADIUS[id]+sqrt(maxf(0.,arch*arch-distance*distance))
			top=maxf(top,low+.06)
			var section:=[]
			for pair in [Vector2(.94,0),Vector2(.99,.05),Vector2(.98,.4),Vector2(1.,.81),Vector2(.991,.91),Vector2(.94,.985),Vector2(.77,1.),Vector2(0,1.045)]:
				section.append(Vector3(width*side*pair.x,lerpf(low,top,pair.y),z))
			sections.append(section)
		for k in 7:
			var rows:=[]
			for section in sections:
				var z:float=section[0].z
				if k==6 and z>front and z<deck:
					if rows.size()>1:m.strip("red",rows,Y)
					rows=[]
					continue
				rows.append([section[k],section[k+1],section[maxi(0,k-1)],section[mini(7,k+2)]])
			m.strip("red",rows,X*side if k<5 else Y,k>0 and k<6)
		# Close the returns between the quarter panels and wheel wells.
		for axle:float in [-1.255,1.255]:
			var liner:=[]
			for j in 49:
				var angle:float=(j/48.-.5)*PI
				var q:=Vector3(side*(wide+.023),car.collection.RADIUS[id],axle)+Y.rotated(X,angle)*arch
				liner.append([q,q-X*side*.354])
			m.strip("trim",liner,-Y)
		var r:=arch+.018
		for axle:float in [-1.255,1.255]:
			var lip:=[]
			for j in 49:
				var dir:=Y.rotated(X,(j/48.-.5)*PI)
				var center:=Vector3(side*(wide+.031),car.collection.RADIUS[id],axle)
				lip.append([center+dir*(r-.026),center+dir*(r+.023)])
			m.strip("trim" if tall else "red",lip,X*side)
		m.box("trim",Vector3(side*wide,bottom+.024,0),Vector3(.053,.068,1.65),.017)
		m.box("trim",Vector3(side*(wide+.042),belt+.096,front+.36),Vector3(.234,.108,.16),.038)
		m.box("silver",Vector3(side*(wide+.001),belt-.1,.36),Vector3(.022,.034,.17),.01)
		if id==2:m.box("trim",Vector3(side*.976,.48,.677),Vector3(.044,.285,.31),.02,Basis(X,.31))
	var a:float=[0.,-.32,-.49,-.63,-.62][id]
	var b:float=[0.,.54,.34,1.66,.43][id]
	var rw:=wide*(.81 if tall else .735)
	m.box("red",Vector3(0,roof,(a+b)*.5),Vector3(rw*2.06,.081,b-a+.087),.039)
	for side:float in [-1.,1.]:
		var sill:=Vector3(side*wide*.92,belt-.023,front)
		var rear:=Vector3(sill.x,belt,deck)
		var top:=Vector3(rw*side,roof,a)
		var back:=Vector3(top.x,roof,b)
		m.quad("glass",sill,top,back,rear,X*side)
		for pair in [[sill,top],[top,back],[back,rear],[rear,sill]]:
			m.rod("red",pair[0],pair[1],.033,10)
		m.rod("trim",sill.lerp(rear,.56),top.lerp(back,.58),.036)
		if id==3:m.rod("steel",top+Y*.076,back+Y*.076,.026)
	for rear in [false,true]:
		var z:float=deck if rear else front
		var base:=Vector3(wide*.92,belt-.025,z)
		var top:=Vector3(rw,roof,b if rear else a)
		m.quad("glass" if rear else "windscreen",base,top,top-2*X*top.x,base-2*X*base.x,Z if rear else -Z)
		m.box("red",Vector3(0,belt-.031,z),Vector3(wide*1.87,.09,.15),.026)
		var sign_z:=1. if rear else -1.
		var drop:=0. if rear or tall else (.084 if id==2 else .037)
		var nose:=Vector3(0,(bottom+belt-.06-drop)*.5,end*sign_z)
		m.box("red",nose,Vector3((wide-.075)*2,belt-bottom-.06-drop,.125),.054)
		m.box("trim",Vector3(0,bottom+.123,sign_z*(end+.062)),Vector3(wide*1.5,.19,.051),.025)
		m.box("trim",Vector3(0,belt-.205-drop,sign_z*(end+.067)),Vector3(wide*1.73,.153,.039),.019)
		for side:float in [-1.,1.]:
			var lamp:=Vector3(side*(wide-.324),belt-.202-drop,sign_z*(end+.089))
			m.box("stop" if rear else "beam",lamp,Vector3(.422,.063,.031),.014)
			m.box("back" if rear else "bulb",lamp-Y*.052-X*side*.125,Vector3(.158,.023,.022),.009)
			if tall:m.box("steel",Vector3(side*.655,bottom+.068,sign_z*(end+.08)),Vector3(.238,.127,.13),.03)
	m.box("trim",Vector3(0,bottom+.038,0),Vector3(1.32,.16,end*1.9),.055)
	# Split rear valance, number plate, exhaust surrounds and vertical diffuser fins.
	var plate_y:=belt-.364
	m.box("trim",Vector3(0,plate_y,end+.076),Vector3(.538,.167,.049),.021)
	m.box("plate",Vector3(0,plate_y,end+.105),Vector3(.485,.131,.013),.006)
	m.text("trim","TR  %03d"%int(id*108+11),Vector3(0,plate_y,end+.114),.092)
	m.text("silver","T I M B E R",Vector3(0,belt-.205,end+.102),.061)
	for side:float in [-1.,1.]:
		var tip:=Vector3(side*.555,bottom+.103,end+.103)
		m.rod("steel",tip-Z*.09,tip,.074,28)
		m.rod("trim",tip,tip+Z*.002,.057,28)
		for j in 2:
			m.box("trim",Vector3(side*(.178+.143*j),bottom+.027,end+.054),Vector3(.02,.14,.193),.006)
		m.box("trim",Vector3(side*(wide-.1),belt+.106,front+.358),Vector3(.262,.036,.049),.014)
		if id!=4:m.rod("trim",Vector3(side*wide*.914,belt,deck),Vector3(side*rw,roof,b),.067)
	if tall:
		m.box("trim",Vector3(0,.673,-end-.066),Vector3(1.06,.545,.081),.04)
		for j in range(-5,6):m.box("steel",Vector3(j*.09,.674,-end-.116),Vector3(.029,.462,.023),.008)
		for side:float in [-1.,1.]:
			m.box("trim",Vector3(.711*side,.738,-end-.096),Vector3(.35,.303,.095),.045)
			for j in [-1,1]:
				var head:=Vector3(side*.711+j*.078,.727,-end-.152)
				m.rod("bulb",head,head-Z*.017,.066,24)
			m.box("trim",Vector3(.96*side,.242,0),Vector3(.21,.069,1.68),.027)
			m.box("trim",Vector3(.97*side,.932,.42),Vector3(.022,.042,.21),.01)
	elif id==2:
		for side:float in [-1.,1.]:
			m.box("trim",Vector3(.652*side,.325,-end-.071),Vector3(.381,.208,.072),.034,Basis(Z,-side*.27))
			for j in 3:
				m.box("steel",Vector3(.652*side,.287+j*.045,-end-.109),Vector3(.29,.012,.023),.004,Basis(Z,-side*.27))
			for j in 4:
				m.box("trim",Vector3(side*.49,.852,-1.349-j*.054),Vector3(.295,.021,.029),.009)
	else:
		m.box("trim",Vector3(0,.385,-end-.083),Vector3(.96,.304,.088),.042)
		for j in 7:m.box("steel",Vector3(0,.283+j*.036,-end-.13),Vector3(.856,.009,.015))
		for side:float in [-1.,1.]:
			m.rod("bulb",Vector3(side*.669,.341,-end-.107),Vector3(side*.669,.341,-end-.129),.063,24)
	if id==4:
		m.box("trim",Vector3(0,belt+.01,1.43),Vector3(1.61,.079,1.42),.021)
		for side:float in [-1.,1.]:m.box("red",Vector3(.85*side,belt+.062,1.45),Vector3(.125,.15,1.57),.037)
	if id==2:
		for j in 7:m.box("trim",Vector3(0,.873,1.6+j*.057),Vector3(1.12,.033,.039),.01)

func buggy():
	m.box("trim",Vector3(0,.447,0),Vector3(1.14,.24,3.26),.097)
	m.box("red",Vector3(0,.712,-1.14),Vector3(1.06,.339,1.2),.117,Basis(X,-.22))
	m.box("steel",Vector3(0,.6,1.13),Vector3(1.03,.56,.835),.09)
	for side:float in [-1.,1.]:
		var points:=[Vector3(.56*side,.46,-1.79),Vector3(.68*side,.91,-.91),Vector3(.63*side,1.54,-.36),Vector3(.61*side,1.54,.6),Vector3(.58*side,.63,1.69),Vector3(.64*side,.39,0)]
		for i in points.size():
			m.rod("trim",points[i],points[(i+1)%points.size()],.042)
			if side>0:m.rod("trim",points[i],points[i]-X*points[i].x*2.,.035)
		m.rod("red",points[1],points[4],.051)
		m.rod("red",points[3],points[5],.047)
		m.box("red",Vector3(side*.602,.576,0),Vector3(.146,.338,1.43),.06)
		for z:float in [-1.255,1.255]:
			m.rod("steel",Vector3(side*.45,.8,z),Vector3(side*.793,.44,z),.046)
			m.box("red",Vector3(side*.78,.926,z),Vector3(.356,.089,.785),.043)
		m.rod("beam",Vector3(side*.39,.762,-1.68),Vector3(side*.39,.762,-1.753),.113,24)
		m.box("stop",Vector3(.426*side,.742,1.7),Vector3(.26,.11,.076),.037)
		m.box("back",Vector3(.426*side,.634,1.7),Vector3(.14,.058,.07))
	m.box("red",Vector3(0,1.568,.115),Vector3(1.324,.06,1.044),.028)

func kit(car):
	m=car.model
	id=car.collection.active
	var spec:Array=car.collection.builds[id]
	if id==0:
		wide=.89
		belt=.94
		end=2.18
		m.paints["red"]=car.body_paint
		m.material("trim","171d24",.38,.33)
		m.material("steel","929ca5",.29,.72)
	if spec[3]==1:
		m.box("trim",Vector3(0,.139,-end-.014),Vector3(wide*1.91,.054,.293),.025)
		for side:float in [-1.,1.]:m.box("trim",Vector3(side*wide,.145,0),Vector3(.159,.075,1.69),.031)
	elif spec[3]==2:
		for side:float in [-1.,1.]:
			m.rod("steel",Vector3(.56*side,.19,-end-.14),Vector3(.56*side,.689,-end-.14),.037)
			m.rod("trim",Vector3(.56*side,.289,-end+.24),Vector3(.56*side,.289,-end-.14),.048)
		for h in [.31,.662]:m.rod("steel",Vector3(-.874,h,-end-.14),Vector3(.874,h,-end-.14),.039)
	if spec[4]>0:
		var height:=belt+.098 if spec[4]==1 else belt+.384
		var z:=end-.195
		if id==3:height=roof+(.094 if spec[4]==1 else .29)
		if id==0:height=1.274 if spec[4]==1 else 1.43
		for side:float in [-1.,1.]:
			var base:=roof if id==3 else belt
			m.box("trim",Vector3(side*.61,(base+height)*.5,z),Vector3(.043,height-base,.154),.014)
			if spec[4]==2:m.box("trim",Vector3(side*.959,height,z),Vector3(.022,.164,.273),.009)
		m.box("trim" if spec[4]==2 else "red",Vector3(0,height,z),Vector3(1.936,.063,.225),.028,Basis(X,-.104))
	if not m.surfaces.is_empty():m.finish(car)
