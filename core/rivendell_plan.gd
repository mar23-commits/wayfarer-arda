## Rivendell laid out from Marcus's plan (docs/town_plans/rivendell.md, core/rivendell_sketch.gd): the
## Last Homely House with its wings on a level shelf over the Loudwater, terraces, gardens and an orchard
## before it, stables and a smithy upstream of it, a guest-house and stores downstream, and the steep
## winding path down the western side to the narrow bridge. The plan's river runs from east to west and
## the game's from north to south, so everything is turned with the house and drawn together to 0.62.
## Places are in the house's own frame (world/rivendell.gd): x along its front, z out toward the river.
## No streets: it is a house, not a town. Pure data, like core/village_plan.gd.
class_name RivendellPlan
extends RefCounted

const FACING := -PI * 0.5       # the house looks west over the river
## The parts of the house and its outbuildings: [id, middle x and z, size along x and z, wall height,
## roof's rise, windows along the front and back]. The great hall itself, with its porch, is world/rivendell.gd's.
const HOUSE := [
	["north range", Vector2(-19.5, -1.0), Vector2(15.0, 11.0), 6.6, 6.0, 4],
	["south range", Vector2(19.5, -1.0), Vector2(15.0, 11.0), 6.6, 6.0, 4],
	["north wing", Vector2(-34.0, 1.0), Vector2(14.0, 28.0), 7.4, 7.0, 3],
	["south wing", Vector2(34.5, -1.0), Vector2(15.0, 25.0), 7.4, 7.0, 3],
	["back range", Vector2(5.0, -17.0), Vector2(26.0, 11.0), 6.0, 6.0, 6],
]
const OUTBUILDINGS := [
	["stable", Vector2(-82.0, -8.0), Vector2(20.0, 8.0), 3.4, 3.6, 0],
	["smithy", Vector2(-98.0, 10.0), Vector2(9.0, 7.0), 3.2, 3.2, 0],
	["guest-house", Vector2(74.0, -20.0), Vector2(15.0, 9.0), 5.6, 4.6, 4],
	["store", Vector2(92.0, -10.0), Vector2(8.0, 6.0), 3.0, 3.0, 1],
]
const PORCH := [Vector2(45.5, -1.0), Vector2(7.0, 16.0)]      # the plan's second porch, looking down the valley
const SHELF := Vector2(108.0, 24.0)     # the level ground: half its length, and how far it reaches toward the river
const SHELF_BACK := 32.0

## How far the river has swung east of its line at the house, for the grounds up and down the valley,
## which keep beside it (the house itself stands square).
static func swing(x: float) -> float:
	var h := WorldLayout.RIVENDELL_HOUSE
	return smoothstep(36.0, 70.0, absf(x)) * (WorldLayout.loudwater_x(h.y + x) - WorldLayout.loudwater_x(h.y))

## A place of the plan in the house's own frame, and in the world.
static func laid(p: Vector2) -> Vector2:
	return p - Vector2(0.0, swing(p.x))

static func at(p: Vector2) -> Vector2:
	var q := laid(p)
	return WorldLayout.RIVENDELL_HOUSE + Vector2(-q.y, q.x)

## The place of the plan at a point of the world.
static func local(p: Vector2) -> Vector2:
	var d := p - WorldLayout.RIVENDELL_HOUSE
	return Vector2(d.y, swing(d.y) - d.x)

## 1 on the level shelf the house stands on, easing to 0 round it: gently to the river and along the
## valley, soon into the hillside behind.
static func shelf(p: Vector2) -> float:
	var q := local(p)
	var out := Vector2(maxf(absf(q.x) - SHELF.x, 0.0) / 42.0, maxf(q.y - SHELF.y, 0.0) / 17.0 if q.y > 0.0 else maxf(-q.y - SHELF_BACK, 0.0) / 14.0)
	return 1.0 - smoothstep(0.0, 1.0, out.length())

## How much wider the valley's floor is on the house's side, in metres from the river.
static func widening(p: Vector2) -> float:
	var q := local(p)
	return 54.0 * (1.0 - smoothstep(SHELF.x + 10.0, SHELF.x + 110.0, absf(q.x))) if p.x > WorldLayout.loudwater_x(p.y) else 0.0

## The whole ground of the house: no wild tree or stone stands on it.
static func is_grounds(p: Vector2) -> bool:
	var q := local(p)
	return absf(q.x) < SHELF.x + 14.0 and q.y > -SHELF_BACK - 4.0 and q.y < SHELF.y + 20.0

const LEGS := 6
const LEG := 58.0                # metres of a leg of the path along the valley's side
const LEG_STEP := 12.0           # and how far up the slope the next turn is
static var _path := PackedVector2Array()
## The path from the high moor down the valley's western side in steep turns to the bridge.
static func path() -> PackedVector2Array:
	if _path.is_empty():
		var out := PackedVector2Array()
		var foot := Company.bridge_west()
		out.append(foot)
		out.append(foot + Vector2(-13.0, 0.0))
		for k in LEGS + 1:
			var z := foot.y - 6.0 + (LEG * 0.5 if k % 2 == 1 else -LEG * 0.5)
			var d := 44.0 + LEG_STEP * k
			var turn := Vector2(WorldLayout.loudwater_x(z) - d / 0.958, z)
			out.append(out[-1].lerp(turn, 0.5))
			out.append(turn)
		var top := out[-1]
		for q: Vector2 in [Vector2(-34.0, 14.0), Vector2(-74.0, 46.0), Vector2(-104.0, 96.0)]:
			out.append(top + q)
		_path = out
	return _path

static func path_distance(p: Vector2) -> float:
	if p.distance_squared_to(path()[path().size() / 2]) > 190.0 * 190.0:
		return INF
	return WorldLayout.line_closest(path(), p)[0]

static var _ways: Array = []
## The ways: the path (R1), the way up from the bridge to the porch (R2), and walks through the gardens.
static func ways() -> Array:
	if _ways.is_empty():
		_ways.append(VillagePlan._way("rivendell", "path", "R1", 2.6, path()))
		var up := PackedVector2Array([Company.bridge_east(), at(Vector2(30.0, 38.0)), at(Vector2(18.0, 29.0)), at(Vector2(4.0, 23.5))])
		_ways.append(VillagePlan._way("rivendell", "lane", "R2", 3.0, VillagePlan._smooth(up)))
		for w: Array in [
				[Vector2(4.0, 23.5), Vector2(-22.0, 22.5), Vector2(-46.0, 21.0), Vector2(-60.0, 10.0), Vector2(-80.0, 6.0), Vector2(-89.0, 13.0), Vector2(-98.0, 16.5)],
				[Vector2(4.0, 23.5), Vector2(24.0, 22.5), Vector2(48.0, 20.0), Vector2(56.0, 6.0), Vector2(60.0, -8.0), Vector2(74.0, -12.0), Vector2(92.0, -3.0)],
				[Vector2(48.0, 20.0), Vector2(66.0, 16.0), Vector2(84.0, 14.0), Vector2(106.0, 12.0)],
				[Vector2(-60.0, 10.0), Vector2(-52.0, -10.0), Vector2(-46.0, -24.0), Vector2(-20.0, -26.5), Vector2(4.0, -26.0), Vector2(30.0, -24.0), Vector2(52.0, -22.0), Vector2(60.0, -8.0)]]:
			_ways.append(VillagePlan._way("rivendell", "path", "G", 2.0, VillagePlan._smooth(PackedVector2Array(w.map(at)))))
	return _ways

## House, wings and outbuildings as TownPlan.houses' dicts, facing the river.
static func blocks() -> Array:
	var out: Array = [{"pos": at(Vector2(0.0, 2.5)), "size": Vector2(24.0, 17.0), "facing": FACING, "kind": "hall"}]
	for b: Array in HOUSE + OUTBUILDINGS:
		out.append({"pos": at(b[1]), "size": b[2], "facing": FACING, "kind": b[0]})
	out.append({"pos": at(PORCH[0]), "size": PORCH[1], "facing": FACING, "kind": "porch"})
	return out

## The doors of the house: [place on the ground before it, the way it faces].
const DOORS := [[Vector2(-34.0, 15.0), 0.0], [Vector2(34.5, 11.5), 0.0], [Vector2(-41.0, 0.0), -PI * 0.5], [Vector2(-3.0, -22.5), PI], [Vector2(74.0, -15.5), 0.0], [Vector2(13.0, -22.5), PI]]

## The streams that fall down the valley's sides: how far from the river they start, and where along it.
const FALLS := [Vector2(-112.0, -60.0), Vector2(-112.0, 96.0), Vector2(100.0, 250.0)]

## A stream's course from the valley's rim down to the river, close over the ground all the way.
static func fall(hm: HeightMap, spot: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	var z := WorldLayout.RIVENDELL_HOUSE.y + spot.y
	for k in 49:
		var far := lerpf(absf(spot.x), WorldLayout.LOUDWATER_WIDTH * 0.5 - 1.0, k / 48.0)
		var x := WorldLayout.loudwater_x(z) + signf(spot.x) * far
		var bend := z + sin(k * 0.55) * 1.1
		out.append(Vector3(x, maxf(hm.height(x, bend), WorldLayout.LOUDWATER_LEVEL) + 0.3, bend))
	return out

static func beds() -> Array:
	var out: Array = []
	# Herbs and flowers in short rows either side of the terrace, and the kitchen garden by the orchard.
	for side: float in [-1.0, 1.0]:
		for k in 4:
			out.append({"pos": at(Vector2(side * (47.0 + 2.8 * k) + (3.0 if side > 0.0 else -3.0), 13.5)), "size": Vector2(1.1, 7.0), "facing": FACING})
	for k in 7:
		out.append({"pos": at(Vector2(66.0 + 2.6 * k, 5.0)), "size": Vector2(1.1, 9.0), "facing": FACING})
	return out

## Planted trees: the orchard's rows downstream, shade trees on the lawns, and the wood's edge above.
static var _trees: Array = []
static func trees() -> Array:
	if _trees.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 1019
		for i in 5:
			for j in 3:
				_trees.append({"pos": at(Vector2(70.0 + i * 8.0 + rng.randf(), 20.5 + j * 7.0 + rng.randf())), "size": rng.randf_range(3.8, 5.2), "kind": "fruit"})
		for q: Vector2 in [Vector2(-26.0, 31.0), Vector2(-50.0, 33.0), Vector2(-66.0, 25.0), Vector2(-72.0, -24.0), Vector2(-110.0, -12.0), Vector2(-112.0, 22.0),
				Vector2(-50.0, -28.0), Vector2(48.0, 32.0), Vector2(60.0, -28.0), Vector2(104.0, -22.0), Vector2(112.0, 2.0), Vector2(-88.0, 32.0), Vector2(-14.0, 36.0), Vector2(20.0, -31.0), Vector2(-28.0, -32.0)]:
			_trees.append({"pos": at(q), "size": rng.randf_range(8.0, 15.0), "kind": "great"})
	return _trees

## The house as a town for core/day_plan.gd: its folk garden, forge, gather apples, keep the porch
## swept, read and sing.
static func town(hm: HeightMap) -> Dictionary:
	var homes: Array = []
	for d: Array in DOORS:
		var door := at(d[0])
		homes.append({"door": door, "facing": FACING + float(d[1]), "floor": hm.height(door.x, door.y), "hobbit": false})
	var smithy: Dictionary = blocks().filter(func(b): return b.kind == "smithy")[0]
	return {"id": "rivendell", "box": Rect2(WorldLayout.RIVENDELL_HOUSE - Vector2(80.0, 150.0), Vector2(150.0, 300.0)), "ways": ways().filter(func(w): return w.id != "R1"),
		"homes": homes, "blocks": blocks(), "holes": [], "fences": [], "beds": beds(), "trees": trees(), "ricks": [],
		"wet": func(p: Vector2) -> bool: return WorldLayout.loudwater_distance(p) < WorldLayout.LOUDWATER_WIDTH * 0.5 + 1.0,
		"kept": [{"pos": at(Vector2(0.0, 13.0)), "size": Vector2(42.0, 18.0), "facing": FACING, "open": true}],      # (the terrace is the tale's)
		"green": at(Vector2(-34.0, 24.0)), "well": Vector2.INF, "inn": {}, "gates": [], "smithy": smithy, "barns": blocks().filter(func(b): return b.kind in ["stable", "store"]),
		"fish": [], "wares": [], "scale": 1.0, "hobbits": 0.0, "seed": 1018,
		"trades": {"smith": 1, "old": 5, "gardener": 6, "picker": 3, "sweeper": 2, "stroller": 6, "piper": 1}}
