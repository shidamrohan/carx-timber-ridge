extends RefCounted

# Shared survey anchors in 100 m units. All connectors use the same road
# stamping, terrain grading and GPS data as the original drives.
const COUNTRY = {
	"West Rim": [-54,-22,-56,-15,-55,-11,-50,-8,-49,-4,-44,0,-45,6,-45,12],
	"Mill Road": [-49,-14,-43,-13,-40,-10,-34,-9,-32,-5,-30,-3,-25,1,-19,3],
	"Timberline": [-46,-30,-42,-32,-38,-36,-35,-38,-32,-37,-31,-32,-29,-27],
	"Quarry Cut": [-30,-19,-26,-15,-22,-16,-18,-15,-15,-18,-11,-18,-6,-20],
	"Orchard Lane": [-19,3,-16.6,2.8,-15.95,2.4,-15.75,1.85,-15.75,1.55,-15.75,.5,-15.75,-.55,-15.75,-.85,-15.6,-1.6,-15,-3,-12,-4,-9,1],
	"Stonemill": [-8,-9,-4,-10,0,-8,3,-8,7,-4,12,-5,16,-10,19,-15],
	"River Plain": [12,1,16,4,20,3,22,0,26,4],
	"Sandstone Road": [25,-24,31,-22,33,-18,39,-21,42,-18,47,-18,53,-14],
	"East Mesa": [32,-41,35,-36,34,-32,38,-29,43,-30,47,-27],
	"Flats Parkway": [44,-12,49,-9,48,-4,50,1,48,2,44,-2],
	"Grain Exchange": [-45,12,-40,17,-39,21,-35,25,-33,27,-34,32,-32,36],
	"Lakeside Drive": [-45,12,-39,15,-36,18,-32,16,-30,15,-24,15,-21,19,-22,24,-27,26,-32,24,-35,25],
	"Vale Market": [-32,36,-28,36,-25,39,-20,41,-17,40,-14,36,-13,33],
	"Willow Parkway": [-16,15,-18,20,-14,23,-13,27,-8,27,-5,24,-6,18],
	"South Market": [-13,33,-8,36,-6,39,0,40,6,44],
	"Cottonwood Road": [7,16,4,19,6,22,12,25,15,21,19,23,24,28],
	"Salt Valley": [15,36,19,39,23,38,28,35,33,32,37,38,42,41],
	"Copper Canyon": [48,18,53,15,53,21,48,23,44,26,45,30],
	"High Pasture": [-16,-34,-18,-39,-22,-40,-26,-39,-30,-45],
	"North Traverse": [9,-47,14,-44,21,-44,26,-39,24,-35,23,-32]
}
const DIRT = {
	"Old Forest Spur": [-54,-22,-52,-28,-48,-29,-46,-30,-45,-34,-42,-33,-41,-36,-38,-36],
	"Cedar Switchbacks": [-29,-27,-27,-30,-23,-30,-22,-32,-27,-34,-26,-35,-20,-34,-16,-34],
	"Lookout Ridge": [-30,-19,-33,-22,-37,-21,-39,-24,-37,-27,-34,-26,-29,-27],
	"West Fork Trail": [-54,1,-51,4,-52,9,-49,15,-51,19,-48,23,-45,26],
	"Birch Valley": [-42,-7,-39,-4,-41,0,-38,2,-36,5,-32,2,-30,-3],
	"Raven Peak": [-16,-34,-14,-38,-17,-41,-14,-43,-9,-42,-10,-39],
	"Cloud Steps": [-13,-28,-10,-31,-6,-30,-3,-28,1,-28,4,-25,8,-26],
	"Glacier Track": [17,-40,21,-38,18,-35,20,-33,17,-32,16,-30],
	"Echo Wash": [23,-32,28,-34,30,-31,28,-28,33,-27,39,-21],
	"Painted Hills": [19,-15,23,-16,26,-14,30,-16,34,-14,37,-7],
	"Farm Track": [-6,-4,-2,-2,0,2,3,3,4,6,8,7],
	"South Bank": [-19,3,-23,8,-21,13,-16,15,-12,12,-10,14,-6,18],
	"Marsh Cut": [-45,26,-40,24,-38,27,-35,25],
	"Juniper Climb": [-20,41,-22,37,-20,34,-22,30,-19,27,-14,23],
	"Pasture Trail": [-3,35,1,32,6,33,8,30,11,32,15,36],
	"Sunfire Ridge": [15,36,18,32,16,29,19,27,23,30,28,35],
	"Sand Snake": [25,18,24,14,26,12,28,14,31,12,30,16,34,18,31,24],
	"Dry Lake": [37,38,40,34,38,31,41,27,45,30,48,26,50,29],
	"Ember Pass": [39,6,39,2,35,0,37,-3,33,-4,28,-10],
	"Spine Trail": [42,-38,45,-34,49,-33,48,-28,51,-25,47,-27]
}

static func append_to(roads):
	for group in [COUNTRY,DIRT]:
		for title in group:
			var paved: bool=COUNTRY.has(title)
			roads.NAMES.append(title)
			roads.TYPES.append(2 if paved else 1)
			roads.LOOPS.append(group[title])


	# The east-west expressway stays level through the flyover.
	add(roads,"Crossvale H4",3,[-54,1,-46,.5,-40,.5,-10,.5,10,.5,40,.5,46,.5,54,0])
	add(roads,"Crossvale Parkway",2,[0,-13,-2.8,-9,-3.5,-6,-3.5,-4,-3.5,-2,-3.5,.5,-3.5,3,-3.5,5,-3.5,7,-4,14,-6,18])
	for sx in [-1,1]:
		for sz in [-1,1]:
			var quadrant := ("North" if sz<0 else "South")+("west" if sx<0 else "east")
			var loop := [24,0,58,6,94,13,125,16,155,17]
			for i in range(1,25):
				var phi := -PI*.5+1.5*PI*i/24.
				loop.append_array([155+138*cos(phi),155+138*sin(phi)])
			loop.append_array([14,130,7,108,0,88])
			for path in [loop,[680,0,570,32,485,78,398,145,310,230,230,310,145,398,78,485,32,570,0,680]]:
				var raw := []
				for i in range(0,path.size(),2):
					raw.append((-350.+sx*path[i])*.01)
					raw.append((50.+sz*path[i+1])*.01)
				add(roads,quadrant+(" loop" if path==loop else " slip"),2,raw)

	# Four directional slips meet the flat approaches beyond the Orchard deck.
	for sx in [-1,1]:
		for sz in [-1,1]:
			var name := "Orchard "+("N" if sz<0 else "S")+("W" if sx<0 else "E")
			var raw := []
			for pt in [Vector2(230,0),Vector2(175,9),Vector2(113,23),Vector2(72,39),Vector2(39,65),Vector2(16,94),Vector2(0,135)]:
				raw.append((-1575.+sx*pt.x)*.01)
				raw.append((50.+sz*pt.y)*.01)
			add(roads,name,2,raw)

static func add(roads,title: String,kind: int,raw: Array):
	roads.NAMES.append(title)
	roads.TYPES.append(kind)
	roads.LOOPS.append(raw)
