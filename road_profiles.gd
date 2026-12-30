extends RefCounted

# Indexed by tier. Width includes hard shoulders, excludes soft run-off.
const WIDTH = [0.,24.,14.,9.,8.]
const DRY = [1.,1.,1.,.88,.74]
const WET = [1.,.78,.78,.64,.61]
const MIN_RADIUS = [0.,500.,35.,0.,0.]
const BANK_DEG = 8.
const SOFT_EDGE = 3.
const STREETS = ["Elk circle","Amber circle","Valley spur","Vale Market","South Market","Stonemill","Flats Parkway"]

static func configure(roads):
	for id in roads.NAMES.size():
		var tier := 2
		match roads.TYPES[id]:
			3: tier=1
			1: tier=4
			2: tier=3 if roads.NAMES[id] in STREETS else 2
		roads.tiers.append(tier)
		roads.WIDTHS.append(WIDTH[tier]*.5)
