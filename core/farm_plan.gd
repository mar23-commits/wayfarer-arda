## The places between the towns, as Marcus's plans ask (docs/town_plans/README.md, "Lone buildings"):
## farmsteads on tracks off the Road, hay barns in their fields, a shepherd's and a charcoal-burner's
## hut, the Bridge Inn and the lodge at Buckland's gate; and the hamlets no plan was drawn for
## (Frogmorton, Stock, Tuckborough, Farmer Maggot's Bamfurlong), whose cottages stand where the tale
## has them (ShirePlan.cottages), with lanes, plots, sheds, walls, fields and orchards laid round them.
## Everything stands on a track that leads to the Road or another lane. Pure data, made once, in the
## same shapes as core/village_plan.gd's, so do not change what the functions give back.
class_name FarmPlan
extends RefCounted

## Hamlets: `ways` as VillagePlan.LINKS (kind, width, points); `works`: [kind, place, size, facing];
## `fields`: [kind, middle, size, turn]. `folk`: how many of each trade (core/day_plan.gd).
const HAMLETS := {
	"frogmorton": {
		"ways": [["lane", 3.2, [Vector2(-2234.0, 101.0), Vector2(-2231.0, 118.0), Vector2(-2233.0, 136.0), Vector2(-2237.0, 151.0), Vector2(-2240.0, 178.0), Vector2(-2236.0, 215.0)]],
			["path", 2.0, [Vector2(-2237.0, 151.0), Vector2(-2256.0, 153.0), Vector2(-2272.0, 151.0), Vector2(-2279.0, 154.0)]],
			["path", 2.0, [Vector2(-2196.0, 101.0), Vector2(-2196.0, 95.0), Vector2(-2199.0, 90.0)]],
			["path", 2.0, [Vector2(-2249.0, 101.0), Vector2(-2249.0, 93.0)]]],
		"works": [["barn", Vector2(-2262.0, 122.0), Vector2(11.0, 6.5), PI * 0.5], ["stable", Vector2(-2260.0, 107.0 + 5.0), Vector2(8.0, 4.6), PI], ["byre", Vector2(-2214.0, 172.0), Vector2(6.0, 4.2), -PI * 0.5]],
		"fields": [["orchard", Vector2(-2190.0, 140.0), Vector2(34.0, 40.0), 0.0], ["field", Vector2(-2200.0, 200.0), Vector2(52.0, 44.0), 0.0], ["pasture", Vector2(-2272.0, 200.0), Vector2(50.0, 46.0), 0.0]],
		"well": Vector2(-2223.0, 122.0), "seed": 4203,
		"folk": {"old": 2, "gardener": 3, "washer": 1, "water": 2, "sweeper": 2, "woodcutter": 1, "seller": 1, "shopper": 1, "carrier": 1, "stroller": 2, "piper": 1}},
	"stock": {
		"ways": [["lane", 4.0, [Vector2(-1722.0, 105.0), Vector2(-1716.0, 150.0), Vector2(-1724.0, 220.0), Vector2(-1718.0, 300.0), Vector2(-1728.0, 380.0), Vector2(-1716.0, 440.0), Vector2(-1711.0, 474.0), Vector2(-1705.0, 490.0), Vector2(-1690.0, 508.0), Vector2(-1682.0, 535.0), Vector2(-1690.0, 575.0), Vector2(-1712.0, 620.0), Vector2(-1742.0, 670.0), Vector2(-1772.0, 706.0), Vector2(-1798.0, 730.0)]],
			["lane", 3.4, [Vector2(-1712.0, 620.0), Vector2(-1690.0, 648.0), Vector2(-1668.0, 668.0), Vector2(-1650.0, 678.0)]],
			["path", 2.0, [Vector2(-1690.0, 508.0), Vector2(-1676.0, 507.0), Vector2(-1664.0, 512.0)]]],
		"works": [["barn", Vector2(-1712.0, 512.0), Vector2(11.0, 6.5), PI * 0.5], ["byre", Vector2(-1650.0, 530.0), Vector2(6.0, 4.2), -PI * 0.5], ["shed", Vector2(-1716.5, 491.0), Vector2(4.5, 3.2), 0.9]],
		"fields": [["orchard", Vector2(-1735.0, 495.0), Vector2(26.0, 34.0), 0.0], ["field", Vector2(-1728.0, 555.0), Vector2(40.0, 44.0), 0.0], ["pasture", Vector2(-1750.0, 440.0), Vector2(40.0, 40.0), 0.0]],
		"well": Vector2(-1677.0, 541.0), "seed": 4206,
		"folk": {"old": 1, "gardener": 3, "washer": 1, "water": 2, "sweeper": 1, "woodcutter": 1, "seller": 1, "shopper": 1, "stroller": 2, "piper": 1}},
	# Farmer Maggot's farm: his own house, the barn and byres round the yard, a wall with its gate, two
	# cottages of those who work for him, and fields in the good wet earth of the Marish.
	"bamfurlong": {
		"ways": [["lane", 3.0, [Vector2(-1798.0, 730.0), Vector2(-1806.0, 742.0), Vector2(-1806.0, 762.0)]]],
		"works": [["barn", Vector2(-1786.0, 752.0), Vector2(13.0, 7.0), -PI * 0.5], ["byre", Vector2(-1794.0, 774.0), Vector2(7.0, 4.4), PI], ["shed", Vector2(-1832.0, 738.0), Vector2(4.5, 3.2), PI * 0.5]],
		"fields": [["field", Vector2(-1758.0, 756.0), Vector2(34.0, 50.0), 0.0], ["field", Vector2(-1850.0, 778.0), Vector2(44.0, 40.0), 0.0], ["orchard", Vector2(-1844.0, 712.0), Vector2(32.0, 34.0), 0.0], ["pasture", Vector2(-1800.0, 806.0), Vector2(46.0, 34.0), 0.0]],
		"well": Vector2(-1799.0, 750.0), "seed": 4207,
		"folk": {"old": 1, "gardener": 3, "washer": 1, "water": 1, "sweeper": 1, "woodcutter": 1}},
	"tuckborough": {
		"ways": [["lane", 3.6, [Vector2(-2514.0, 42.0), Vector2(-2530.0, 80.0), Vector2(-2540.0, 150.0), Vector2(-2546.0, 220.0), Vector2(-2552.0, 300.0), Vector2(-2557.0, 361.0), Vector2(-2545.0, 420.0), Vector2(-2528.0, 480.0), Vector2(-2526.0, 540.0), Vector2(-2546.0, 578.0), Vector2(-2554.0, 603.0), Vector2(-2556.0, 640.0), Vector2(-2566.0, 690.0)]],
			["lane", 3.0, [Vector2(-2546.0, 578.0), Vector2(-2553.0, 562.0), Vector2(-2560.0, 546.0)]],
			["path", 2.0, [Vector2(-2554.0, 603.0), Vector2(-2572.0, 608.0), Vector2(-2590.0, 612.0), Vector2(-2602.0, 614.0)]]],
		"works": [["barn", Vector2(-2540.0, 622.0), Vector2(11.0, 6.5), -PI * 0.5], ["byre", Vector2(-2592.0, 632.0), Vector2(6.0, 4.2), 2.6], ["smithy", Vector2(-2536.0, 598.0), Vector2(7.0, 5.0), -PI * 0.5]],
		"fields": [["orchard", Vector2(-2624.0, 588.0), Vector2(34.0, 34.0), 0.0], ["field", Vector2(-2502.0, 618.0), Vector2(40.0, 52.0), 0.0], ["pasture", Vector2(-2600.0, 672.0), Vector2(46.0, 40.0), 0.0]],
		"well": Vector2(-2563.0, 596.0), "seed": 4209,
		"folk": {"old": 2, "smith": 1, "gardener": 3, "washer": 1, "water": 2, "sweeper": 2, "woodcutter": 1, "seller": 1, "shopper": 1, "stroller": 3, "piper": 1}},
}

## The lone places: [id, kind, where its yard's middle is, the side its yard opens to (yaw), the track
## from there to a road, whether hobbits live there]. Sites chosen by a search for level, open land.
const LONE := [
	["farm_waymoot", "farm", Vector2(-4099.0, 205.0), PI, [Vector2(-4100.0, 160.0), Vector2(-4104.0, 130.0)], true],
	["farm_hillfoot", "farm", Vector2(-3804.0, -20.0), 0.0, [Vector2(-3800.0, 25.0), Vector2(-3793.0, 64.0)], true],
	["farm_northside", "farm", Vector2(-3370.0, 96.0), PI, [Vector2(-3362.0, 55.0), Vector2(-3355.0, 22.0)], true],
	["farm_greenfield", "farm", Vector2(-2925.0, 84.0), PI, [Vector2(-2925.0, 40.0), Vector2(-2920.0, -14.0)], true],
	["farm_brookside", "farm", Vector2(-2014.0, 36.0), 0.0, [Vector2(-2018.0, 80.0), Vector2(-2022.0, 104.0)], true],
	["farm_downsend", "farm", Vector2(-792.0, -44.0), 0.0, [Vector2(-788.0, 10.0), Vector2(-784.0, 61.0)], false],
	["farm_westroad", "farm", Vector2(-502.0, 122.0), PI, [Vector2(-498.0, 80.0), Vector2(-490.0, 50.0)], false],
	["farm_southfield", "farm", Vector2(500.0, 606.0), PI, [Vector2(503.0, 560.0), Vector2(508.0, 520.0)], false],
	["farm_chetside", "farm", Vector2(913.0, 552.0), PI, [Vector2(906.0, 510.0), Vector2(900.0, 466.0)], false],
	["farm_lastfield", "farm", Vector2(1451.0, 262.0), PI, [Vector2(1448.0, 220.0), Vector2(1439.0, 172.5)], false],
	["barn_shire", "hay_barn", Vector2(-3129.0, -31.0), 0.0, [Vector2(-3132.0, 0.0), Vector2(-3136.0, 30.0)], true],
	["barn_marish", "hay_barn", Vector2(-1790.0, 300.0), PI * 0.5, [Vector2(-1755.0, 302.0), Vector2(-1720.0, 300.0)], true],
	["barn_breeland", "hay_barn", Vector2(1277.0, 312.0), PI, [Vector2(1272.0, 285.0), Vector2(1263.0, 244.0)], false],
	["hut_downs", "shepherd", Vector2(-4560.0, -330.0), 0.6, [Vector2(-4530.0, -300.0), Vector2(-4480.0, -286.0), Vector2(-4445.0, -283.0)], true],
	["hut_chetwood", "charcoal", Vector2(690.0, -905.0), -PI * 0.5, [Vector2(664.0, -900.0), Vector2(620.0, -880.0), Vector2(585.0, -868.0), Vector2(566.0, -879.5)], false],
	["bridge_inn", "inn", Vector2(-1752.0, 124.0), PI, [Vector2(-1751.0, 112.0), Vector2(-1750.0, 103.0)], true],
	["hay_gate", "lodge", Vector2(-1262.0, 160.0), -PI * 0.5, [Vector2(-1276.0, 161.0), Vector2(-1290.0, 160.0)], true],
]
const FARM_FOLK := {"gardener": 2, "washer": 1, "water": 1, "woodcutter": 1}
const FOLK_OF := {"farm": FARM_FOLK, "shepherd": {"woodcutter": 1}, "charcoal": {"woodcutter": 2}, "lodge": {"sweeper": 1, "woodcutter": 1}, "inn": {"old": 2, "sweeper": 1, "water": 1, "woodcutter": 1, "washer": 1, "piper": 1}, "hay_barn": {}}

## The High Hay's north end: from the hedge's corner to the Brandywine, with Buckland's gate where the
## lane goes through (built by world/west_land.gd).
const HAY_NORTH_Z := 172.0
const HAY_NORTH_X := Vector2(-1613.0, -1224.4)
const HAY_NORTH_GATE := Vector2(-1284.25, HAY_NORTH_Z)
const HAY_NORTH_GAP := 4.2       # metres of hedge left out on either side of the gate's middle
const HAY_THICK := 3.6

static func hay_boxes() -> Array:
	var out: Array = []
	for e: Vector2 in [Vector2(HAY_NORTH_X.x, HAY_NORTH_GATE.x - HAY_NORTH_GAP), Vector2(HAY_NORTH_GATE.x + HAY_NORTH_GAP, HAY_NORTH_X.y)]:
		out.append({"pos": Vector2((e.x + e.y) * 0.5, HAY_NORTH_Z), "size": Vector2(e.y - e.x, HAY_THICK), "facing": 0.0, "kind": "hay"})
	return out

const EDGE := 1.0      # metres a building keeps off a track's edge

static var _all: Array = []
## Every place: {id, kind, hobbits, seed, pos, houses, works, plots, ways, fields: [[kind, ring]], fences, trees, ricks,
## beds, well, folk}.
static func places() -> Array:
	if _all.is_empty():
		var out: Array = []
		for id: String in HAMLETS:
			out.append(_hamlet(id))
		for l: Array in LONE:
			out.append(_lone(l))
		for p: Dictionary in out:
			_grow(p)
		_all = out
	return _all

static func place(id: String) -> Dictionary:
	for p: Dictionary in places():
		if p.id == id:
			return p
	return {}

static func is_hobbits(id: String) -> bool:
	return HAMLETS.has(id) or LONE.any(func(l): return l[0] == id and l[5])

static func has(id: String) -> bool:
	return HAMLETS.has(id) or LONE.any(func(l): return l[0] == id)

## The places where people live, for core/day_plan.gd.
static func lived_in() -> Array:
	return HAMLETS.keys() + LONE.filter(func(l): return not (FOLK_OF[l[1]] as Dictionary).is_empty()).map(func(l): return l[0])

## The Bridge Inn: pulled down by the Chief's Men in the year the Shire was held, up again when it was put right.
static func bridge_inn_up(beat: int) -> bool:
	return not ShirePlan.gate_house_up(beat)

static func buildings() -> Array:
	var out: Array = []
	for p: Dictionary in places():
		out += p.houses + p.works
	return out

static func ways() -> Array:
	var out: Array = []
	for p: Dictionary in places():
		out += p.ways
	return out

static func _ring(mid: Vector2, size: Vector2, turn: float) -> PackedVector2Array:
	return TownPlan.corners({"pos": mid, "size": size, "facing": turn})

static func _work(id: String, kind: String, pos: Vector2, size: Vector2, facing: float) -> Dictionary:
	return {"pos": pos, "size": size, "facing": facing, "kind": kind, "id": "", "roof": "slate" if kind == "smithy" else "thatch", "storeys": 1, "village": id}

static func _hamlet(id: String) -> Dictionary:
	var d: Dictionary = HAMLETS[id]
	var out := {"id": id, "kind": "hamlet", "hobbits": true, "seed": d.seed, "pos": ShirePlan.VILLAGES[id].centre, "well": d.well, "folk": d.folk, "houses": ShirePlan.cottages(null, id), "works": [], "ways": [], "fields": [], "plots": []}
	for w: Array in d.ways:
		out.ways.append(VillagePlan._way(id, w[0], "T", w[1], VillagePlan._smooth(PackedVector2Array(w[2]))))
	for w: Array in d.works:
		out.works.append(_work(id, w[0], w[1], w[2], w[3]))
	for f: Array in d.fields:
		out.fields.append([f[0], _ring(f[1], f[2], f[3])])
	for h: Dictionary in out.houses:
		if h.kind == "house":
			out.plots.append(VillagePlan._plot(h, Vector2(15.0, 17.0)))
	return out

## A lone place in its own frame: x to the right, z out of the yard toward its track.
static func _lone(l: Array) -> Dictionary:
	var id: String = l[0]
	var kind: String = l[1]
	var mid: Vector2 = l[2]
	var f: float = l[3]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var m := 1.0 if rng.randf() < 0.5 else -1.0      # (every other farm is the other way about)
	var at := func(x: float, z: float) -> Vector2:
		return mid + Vector2(x * m, z).rotated(-f)
	var hob: bool = l[5]
	var out := {"id": id, "kind": kind, "hobbits": hob, "seed": absi(hash(id)) % 100000, "pos": mid, "well": Vector2.INF, "folk": FOLK_OF[kind], "houses": [], "works": [], "ways": [], "fields": [], "plots": []}
	var house := func(x: float, z: float, size: Vector2, turn: float, more := {}) -> void:
		out.houses.append({"pos": at.call(x, z), "size": size, "facing": f + turn * m, "storeys": 1, "roof": "thatch", "kind": "house", "village": id, "id": "", "walls": "lime" if hob else "stone"}.merged(more, true))
	var work := func(k: String, x: float, z: float, size: Vector2, turn: float) -> void:
		out.works.append(_work(id, k, at.call(x, z), size, f + turn * m))
	var gate: Vector2 = at.call(0.0, 13.0)
	match kind:
		"farm":
			house.call(-2.0, -9.0, Vector2(rng.randf_range(10.5, 12.5), rng.randf_range(5.8, 6.4)), 0.0, {"storeys": 1 if hob or rng.randf() < 0.5 else 2, "roof": "thatch" if hob or rng.randf() < 0.5 else "slate"})
			work.call("barn", 15.5, 1.5, Vector2(rng.randf_range(11.0, 13.0), 6.8), -PI * 0.5)
			work.call("byre", -14.5, 3.5, Vector2(rng.randf_range(6.5, 8.0), 4.4), PI * 0.5)
			work.call("shed", 10.0, -11.0, Vector2(4.2, 3.2), 0.0)
			out.well = at.call(-6.5, 3.0)
			out.plots.append({"pos": at.call(-15.0, -10.0), "size": Vector2(12.0, 15.0), "facing": f, "garden": true})
			out.fields = [["orchard", _ring(at.call(0.0, -30.0), Vector2(40.0, 24.0), f)], ["field", _ring(at.call(42.0, -8.0), Vector2(36.0, 44.0), f)], ["pasture", _ring(at.call(-42.0, -10.0), Vector2(34.0, 42.0), f)]]
			out["yard"] = [_ring(at.call(0.0, -1.0), Vector2(44.0, 31.0), f), "hedge" if hob else "stone"]
		"hay_barn":
			work.call("barn", 0.0, 0.0, Vector2(11.0, 6.4), 0.0)
			out.fields = [["pasture", _ring(at.call(0.0, -8.0), Vector2(46.0, 38.0), f)]]
		"shepherd":
			house.call(0.0, 0.0, Vector2(6.0, 4.4), 0.0, {"walls": "stone"})
			work.call("shed", -7.5, 0.0, Vector2(4.0, 3.0), 0.0)
			var fold := PackedVector2Array()      # a round fold of dry stone, open toward the hut
			for k in 13:
				fold.append((at.call(15.0, -3.0) as Vector2) + Vector2.from_angle(f + 0.35 + (TAU - 0.7) * k / 12.0) * 6.5)
			out["fold"] = fold
			gate = at.call(-1.0, 5.0)
		"charcoal":
			house.call(0.0, -3.0, Vector2(6.5, 4.6), 0.0, {"walls": "timber"})
			work.call("woodyard", 12.0, -1.0, Vector2(8.0, 4.5), 0.0)
			work.call("shed", -8.5, -2.0, Vector2(4.0, 3.0), 0.0)
			gate = at.call(0.0, 5.0)
		"inn":
			house.call(0.0, 0.0, Vector2(15.0, 8.0), 0.0, {"kind": "inn_small", "storeys": 2, "name": "The Bridge Inn"})
			work.call("stable", -19.0, -5.0, Vector2(10.0, 5.0), PI * 0.5)
			work.call("barn", -6.0, -17.0, Vector2(10.0, 6.0), 0.0)
			out.well = at.call(-9.5, -8.0)
			out.fields = [["pasture", _ring(at.call(3.0, -38.0), Vector2(48.0, 26.0), f)]]
			gate = at.call(0.0, 7.5)
		"lodge":
			house.call(0.0, 0.0, Vector2(7.5, 5.0), 0.0)
			work.call("shed", 7.5, -1.0, Vector2(3.6, 2.8), 0.0)
			gate = at.call(-1.5, 4.0)
	var line := PackedVector2Array([gate])
	line.append_array(PackedVector2Array(l[4]))
	if kind == "farm":      # into the yard, to the house's door
		line.insert(0, at.call(-1.0, 1.0))
	elif kind == "charcoal" or kind == "shepherd" or kind == "lodge":
		line.insert(0, gate.lerp(mid, 0.2))
	out.ways.append(VillagePlan._way(id, "path" if kind in ["shepherd", "charcoal", "lodge"] else "lane", "T", 2.6, VillagePlan._smooth(line)))
	if kind == "inn":
		out.ways.append(VillagePlan._way(id, "path", "T", 2.4, VillagePlan._smooth(PackedVector2Array([at.call(-11.0, 20.0), at.call(-11.0, 7.5), at.call(-11.5, 0.0), at.call(-11.5, -7.0), at.call(-6.0, -12.0)]))))
	return out

static func _free(p: Dictionary, q: Vector2, room: float, off_way: float) -> bool:
	if WorldLayout.road_distance(q) < 7.0 or VillagePlan.way_distance(q, 8.0) < off_way:
		return false
	for w: Dictionary in p.ways:
		if float(WorldLayout.line_closest(w.pts, q)[0]) - float(w.half) < off_way:
			return false
	for h: Dictionary in p.houses + p.works:
		if TownPlan._near_box(h, q) < room:
			return false
		if h.kind != "shed" and q.distance_to(TownPlan.door_point(h)) < room + 1.0:
			return false
	if p.well != Vector2.INF and q.distance_to(p.well) < 3.0:
		return false
	for s: Array in story_spots(p.id):
		if q.distance_to(s[0]) < float(s[1]) + room:
			return false
	for h: Dictionary in ShirePlan.holes():
		if h.village == p.id and TownPlan._near_box(_mound(h), q) < room:
			return false
	return true

static func _mound(h: Dictionary) -> Dictionary:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	return {"pos": (h.pos as Vector2) - fwd * float(h.width) * 0.4, "size": Vector2(float(h.width) * 1.4, float(h.width) * 1.2), "facing": h.facing}

## Ground the tale uses at a hamlet, kept open: [middle, how far round it].
static func story_spots(id: String) -> Array:
	match id:
		"bamfurlong":
			return [[ShirePlan.maggot_spot(null)[0], 3.0], [ShirePlan.maggot_dogs_gate(null), 3.0], [ShirePlan.watchers_camp(null), 7.0]]
		"frogmorton":
			var house := ShirePlan.shirriff_house(null)
			return [[ShirePlan.rules_board(null)[0], 3.0]] + ([[house.pos, 7.0]] if not house.is_empty() else [])
		"tuckborough":
			return [[ShirePlan.took_spot(), 3.0], [ShirePlan.took_post(), 4.0], [ShirePlan.bounds_stone(), 5.0]]
	return []

static func _field_gate(ring: PackedVector2Array, ways_: Array) -> Vector2:
	var best := INF
	var at := ring[0]
	for i in ring.size():
		for k in range(2, 9):      # (never at a corner)
			var q := ring[i].lerp(ring[(i + 1) % ring.size()], k / 10.0)
			for w: Dictionary in ways_:
				var d: float = WorldLayout.line_closest(w.pts, q)[0]
				if d < best:
					best = d
					at = q
	return at

## The walls, trees, ricks and beds, once the buildings and the tracks lie.
static func _grow(p: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.seed)
	var runs: Array = []
	for k in p.plots.size():
		runs.append_array(TownPlan.plot_runs(p.plots[k], "hedge" if p.hobbits else "rails", k))
	for f: Array in p.fields:
		var ring: PackedVector2Array = f[1].duplicate()
		ring.append(ring[0])
		runs.append([ring, "hedge" if p.hobbits else ("rails" if f[0] == "orchard" else "stone"), -1])
	if p.has("yard"):
		var ring: PackedVector2Array = p.yard[0].duplicate()
		ring.append(ring[0])
		runs.append([ring, p.yard[1], -1])
	if p.has("fold"):
		runs.append([p.fold, "stone", -1])
	var gates := PackedVector2Array()      # each field's way in, on the side nearest a track
	for f: Array in p.fields:
		gates.append(_field_gate(f[1], p.ways))
	p["fences"] = TownPlan.lay_fences(runs, p.plots, func(a: Vector2, b: Vector2) -> bool:
		for q: Vector2 in gates:
			if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < 1.6:
				return false
		return _free(p, (a + b) * 0.5, 0.9, 0.5) and _free(p, a, 0.4, 0.4) and _free(p, b, 0.4, 0.4))
	var trees: Array = []
	p["trees"] = trees
	var open := func(q: Vector2, room: float) -> bool:
		return _free(p, q, room, 2.2) and not trees.any(func(t): return t.pos.distance_squared_to(q) < 18.0)
	for f: Array in p.fields:
		if f[0] == "orchard":
			TownPlan.plant_orchard(f[1], rng, open, trees)
	if p.kind != "charcoal":
		TownPlan.plant_plots(p.plots, rng, open, trees)
		for f: Array in p.fields:      # hedgerow trees
			for i in 4:
				var q: Vector2 = f[1][i].lerp(f[1][(i + 1) % 4], rng.randf())
				if f[0] != "orchard" and rng.randf() < 0.6 and open.call(q, 4.0):
					trees.append({"pos": q, "size": rng.randf_range(6.0, 12.0), "kind": "great"})
	var ricks: Array = []
	p["ricks"] = ricks
	for f: Array in p.fields:
		if f[0] == "pasture":
			TownPlan.stack_ricks(f[1], 3, rng, func(q: Vector2) -> bool:
				return _free(p, q, 4.0, 4.0) and Geometry2D.is_point_in_polygon(q, f[1]) and not trees.any(func(t): return t.pos.distance_to(q) < 5.0), ricks)
	var beds: Array = []
	p["beds"] = beds
	var lay := func(b: Dictionary) -> void:
		if Array(TownPlan.corners(b)).all(func(c): return _free(p, c, 0.7, 0.7)) and _free(p, b.pos, 0.9, 0.9) and not TownPlan.touches(b, beds, 0.3) and not trees.any(func(t): return TownPlan._near_box(b, t.pos) < 0.8):
			beds.append(b)
	for pl: Dictionary in p.plots:
		var right := Vector2(cos(pl.facing), -sin(pl.facing))
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		for k in (5 if pl.has("garden") else rng.randi_range(1, 4)):
			lay.call({"pos": pl.pos + right * side * (float(pl.size.x) * 0.5 - 1.9 - 1.8 * k), "size": Vector2(1.0, minf(float(pl.size.y) - 5.0, rng.randf_range(5.0, 8.0))), "facing": pl.facing})
	for f: Array in p.fields:      # the field's crop, in long rows down one side of it
		if f[0] == "field":
			var a: PackedVector2Array = f[1]
			var along := (a[1] - a[0]).normalized()
			var down := (a[3] - a[0]).normalized()
			for r in 7:
				for part in 2:
					var mid: Vector2 = a[0] + along * (4.0 + 2.4 * r) + down * (9.0 + 13.0 * part)
					lay.call({"pos": mid, "size": Vector2(1.1, 11.0), "facing": atan2(down.x, down.y)})

# ---- for the others -----------------------------------------------------------------------------

## The ground of these places, for VillagePlan.near_village: [[middle, how far round it]] and the fields' rings.
static func lived_ground() -> Array:
	var spots: Array = []
	var rings: Array = []
	for p: Dictionary in places():
		for h: Dictionary in p.houses + p.works:
			spots.append([h.pos, 12.0 if p.kind == "charcoal" else 18.0])
		for f: Array in p.fields:
			rings.append(f[1])
		for w: Dictionary in p.ways:
			for q: Vector2 in w.pts:
				spots.append([q, 6.0])
	var x := HAY_NORTH_X.x
	while x < HAY_NORTH_X.y:      # (nothing wild grows through the High Hay)
		spots.append([Vector2(x, HAY_NORTH_Z), 7.0])
		x += 5.0
	return [spots, rings]

## A place as DayPlan.town wants it.
static func town(id: String, hm: HeightMap) -> Dictionary:
	var p := place(id)
	var homes: Array = []
	var inn := {}
	for h: Dictionary in p.houses:
		if h.kind == "inn_small":
			inn = DayPlan._home(h, hm, p.hobbits)
			if p.kind == "inn":      # its own folk sleep there
				homes.append(inn)
		else:
			homes.append(DayPlan._home(h, hm, p.hobbits))
	var holes: Array = ShirePlan.holes().filter(func(h): return h.village == id)
	for h: Dictionary in holes:
		if h.kind == "great_smials":
			for x: float in ShirePlan.hole_layout(h).doors:
				homes.append(DayPlan._hole_home(h.merged({"pos": h.pos + Vector2(x, 0.0).rotated(-float(h.facing))}, true), hm))
		else:
			homes.append(DayPlan._hole_home(h, hm))
	var box := Rect2(p.pos, Vector2.ZERO)
	for h: Dictionary in p.houses + p.works:
		box = box.expand(h.pos)
	for f: Array in p.fields:
		for c: Vector2 in f[1]:
			box = box.expand(c)
	for h: Dictionary in holes:
		box = box.expand(h.pos)
	box = box.grow(22.0)
	var smithy := {}
	for w: Dictionary in p.works:
		if w.kind == "smithy":
			smithy = w
	var near: Array = p.ways.duplicate()
	for w: Dictionary in VillagePlan.ways() + ways():
		if not near.has(w) and Array(w.pts).any(func(q): return box.has_point(q)):
			near.append(w)
	var ways_: Array = []
	for w: Dictionary in near:      # only as far as the place goes
		var pts := PackedVector2Array()
		for q: Vector2 in w.pts:
			if box.has_point(q):
				pts.append(q)
		if pts.size() > 1:
			ways_.append({"pts": pts, "half": w.half})
	var kept: Array = []
	for s: Array in story_spots(id):
		kept.append({"pos": s[0], "size": Vector2.ONE * float(s[1]) * 2.0, "facing": 0.0, "open": true})
	return {"id": id, "box": box, "ways": ways_, "homes": homes, "blocks": p.houses + p.works + (hay_boxes() if id == "hay_gate" else []), "holes": holes, "fences": p.fences, "beds": p.beds, "trees": p.trees, "ricks": p.ricks, "pastures": p.fields.filter(func(f): return f[0] == "pasture").map(func(f): return f[1]) + ([p.fold] if p.has("fold") else []),
		"wet": func(q: Vector2) -> bool: return WorldLayout.brandywine_distance(q) < WorldLayout.BRANDYWINE_WIDTH * 0.5 + 2.0 or WorldLayout.water_closest(q).x < 6.0,
		"grounds": p.fields.filter(func(f): return f[0] != "pasture").map(func(f): return f[1]),
		"kept": kept, "green": p.well if p.well != Vector2.INF else ways_[0].pts[0], "well": p.well, "inn": inn, "gates": [], "smithy": smithy,
		"barns": p.works.filter(func(w): return w.kind in ["barn", "stable", "byre"]), "fish": [], "wares": ["greens"] if p.folk.has("seller") else [],
		"scale": 0.82 if p.hobbits else 1.0, "trades": p.folk, "hobbits": 1.0 if p.hobbits else 0.0, "seed": p.seed}
