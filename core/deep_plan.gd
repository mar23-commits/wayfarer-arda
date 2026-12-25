## The deep places under the ruined keep in the Trollshaws (spec: optional deep dungeons): the cellars where orcs
## have settled in, the North-kingdom's flooded cistern with its three wheels, and the great hall below, where a
## troll has his hole. Worked out as a floor of square metres: every wall, step and way through follows from it
## (world/deep.gd builds it, core/deep_floor.gd is what feet and arrows ask). Pure rules, no nodes.
##
## Local metres: x east, z south; the way in is at z 0 and all goes north (-z) and down.
class_name DeepPlan
extends RefCounted

const KEEP := "trollshaw_keep"
const DEPTH := -600.0                 # the top step's height in the world

## [id, x from, z from, x to, z to, height at the north end, height at the south end, room overhead]
const AREAS := [
	["stair", -2, -12, 2, 0, -4.0, 0.0, 3.2],
	["cellars", -9, -28, 9, -12, -4.0, -4.0, 4.6],
	["west_way", -15, -21, -9, -18, -4.0, -4.0, 2.9],
	["store", -27, -26, -15, -13, -4.0, -4.0, 3.7],
	["east_way", 9, -21, 15, -18, -4.0, -4.0, 2.9],
	["records", 15, -26, 26, -13, -4.0, -4.0, 4.0],
	["water_way", -2, -40, 2, -28, -7.0, -4.0, 3.2],
	["cistern", -12, -62, 12, -40, -7.0, -7.0, 7.0],
	["pool", -7, -56, 7, -46, -9.4, -9.4, 9.4],
	["pool_steps", -2, -51, 2, -46, -9.4, -7.0, 8.2],
	["hall_way", -2, -74, 2, -62, -10.0, -7.0, 3.4],
	["hall", -15, -102, 15, -74, -10.0, -10.0, 10.5],
]
const UNDER_WATER := ["pool", "pool_steps"]        # no one walks there until the cistern is drained
const FULL := -7.35                                 # where the water stands
const EMPTY := -9.75
const GATE_Z := -63                                 # the iron gate beyond the cistern: opens when it is drained
## Square pillars: [middle x, middle z, half width]
const PILLARS := [
	[-4.0, -16.0, 1.0], [4.0, -16.0, 1.0], [-4.0, -24.0, 1.0], [4.0, -24.0, 1.0],
	[-9.0, -44.0, 1.0], [9.0, -44.0, 1.0], [-9.0, -58.0, 1.0], [9.0, -58.0, 1.0],
	[-9.0, -80.0, 1.0], [9.0, -80.0, 1.0], [-9.0, -88.0, 1.0], [9.0, -88.0, 1.0], [-9.0, -96.0, 1.0], [9.0, -96.0, 1.0],
]

const ARRIVE := Vector2(0.0, -1.6)
const WAY_UP := Vector2(0.0, -0.4)
const BACK_STAIR := Vector2(13.6, -100.5)           # behind the hall: up again into the keep

## The three wheels of the cistern, each with its sign, and the order the builders cut in the wall of the records.
const WHEELS := [
	{"id": "river", "label": "the wheel with the wave on it", "at": Vector2(-11.4, -51.0)},
	{"id": "snow", "label": "the wheel with the star of ice on it", "at": Vector2(11.4, -47.0)},
	{"id": "rain", "label": "the wheel with the cloud on it", "at": Vector2(11.4, -55.0)},
]
const ORDER := ["snow", "rain", "river"]
const RHYME := "The letters are cut deep, by someone who expected fools: \"Snow sleeps upon the hill, and must be woken first. Rain comes when it is called. The river goes last, and takes the others home.\""

## The shaft over the hall: a shutter of bronze, and a chain that still runs. By day it lets the sun in.
const CHAIN := Vector2(-14.4, -84.0)
const SHAFT := Vector2(0.0, -86.0)
const SHAFT_WIDE := 5.0

## Who holds it: [kind, where, group]
const HOLDERS := [
	["orc", Vector2(-2.0, -20.5), "cellars"], ["orc", Vector2(2.4, -21.6), "cellars"], ["orc_fighter", Vector2(0.4, -23.4), "cellars"],
	["orc", Vector2(-21.0, -17.5), "store"], ["orc", Vector2(-23.5, -22.0), "store"],
	["orc", Vector2(-4.5, -59.0), "cistern"], ["orc_fighter", Vector2(4.5, -59.0), "cistern"], ["orc_captain", Vector2(0.0, -59.6), "cistern"],
	["troll", Vector2(0.0, -94.0), "hall"],
]
const FIRES := [Vector2(0.0, -20.6), Vector2(-21.5, -20.0)]
const TORCHES := [Vector2(-8.8, -26.0), Vector2(8.8, -14.0), Vector2(-1.8, -34.0), Vector2(-11.8, -42.0), Vector2(11.8, -60.0), Vector2(1.8, -70.0), Vector2(-14.8, -77.0), Vector2(14.8, -90.0)]

## What lies there: [flag, what E says, at, effects]
const FINDS := [
	["deep_stores", "the orcs' stores", Vector2(-25.6, -24.6), [{"give": "salve"}, {"give": "salve"}, {"give": "arrow_sheaf"}, {"give": "arrow_sheaf"}, {"give": "orc_draught"}, {"give": "orc_iron"}, {"give": "orc_iron"}]],
	["deep_shield", "a chest on the cistern's floor", Vector2(5.4, -54.6), [{"give": "north_shield"}, {"gold": 14}]],
	["deep_sword", "a long chest under the high seat", Vector2(0.0, -100.4), [{"give": "north_sword"}, {"gold": 45}]],
]
const WRITING := Vector2(25.4, -19.5)

# ------------------------------------------------------------------ the floor

static var _cells := {}          # Vector2i -> index into AREAS (the later area wins where two lie over each other)

static func cells() -> Dictionary:
	if _cells.is_empty():
		for i in AREAS.size():
			var a: Array = AREAS[i]
			for x in range(int(a[1]), int(a[3])):
				for z in range(int(a[2]), int(a[4])):
					_cells[Vector2i(x, z)] = i
		for p: Array in PILLARS:
			for x in range(int(p[0] - p[2]), int(p[0] + p[2])):
				for z in range(int(p[1] - p[2]), int(p[1] + p[2])):
					_cells.erase(Vector2i(x, z))
	return _cells

static func cell(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x)), int(floor(p.y)))

static func area_at(p: Vector2) -> String:
	var i: int = cells().get(cell(p), -1)
	return "" if i < 0 else String(AREAS[i][0])

## The floor's height of one area at a depth z into it.
static func level(i: int, z: float) -> float:
	var a: Array = AREAS[i]
	return lerpf(float(a[5]), float(a[6]), clampf((z - float(a[2])) / (float(a[4]) - float(a[2])), 0.0, 1.0))

static func ceiling(i: int, z: float) -> float:
	return level(i, z) + float(AREAS[i][7])

## Whether feet may stand in a cell as things are now.
static func open(c: Vector2i, drained: bool) -> bool:
	var i: int = cells().get(c, -1)
	if i < 0:
		return false
	return drained or not (AREAS[i][0] in UNDER_WATER or AREAS[i][0] == "hall_way" and c.y == GATE_Z)

## The wheels turned so far, after one more: what is left standing of it. (A wrong one lets them all run back.)
static func turn(done: Array, wheel: String) -> Array:
	if ORDER[mini(done.size(), ORDER.size() - 1)] == wheel and done.size() < ORDER.size():
		return done + [wheel]
	return [wheel] if ORDER[0] == wheel else []

## Whether the sun falls through the shaft onto the hall's floor.
static func sun_in_hall(shutter: bool, day: bool, p: Vector2) -> bool:
	return shutter and day and p.distance_to(SHAFT) < SHAFT_WIDE
