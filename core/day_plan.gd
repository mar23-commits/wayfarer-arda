## The days of the townsfolk: who lives where, what each does from rising to bed, and the things they
## do it with (stalls, anvils, tubs, benches). A town is described by a few lists (`town`): its ways,
## houses, walls, beds, trees, water, its green, inn and gates. From these each person gets a home, a
## trade near it, a meal at noon and an evening (the inn, a bench, a talk, or home), and the walks
## between, laid along the streets by TownGround. Made once by tools/bake_days.gd into
## world/data/days_<town>.bin and played by world/town_life.gd. Node-free and deterministic.
##
## The plan: {homes: [see homes_of], things: [{kind, pos, facing, scale}], folk: [{who: {model, tints, scale, kind, female},
##   trade, slots: [{from: hour, stops: [stop], enter: [way from each stop of the slot before]}]}]}
## A stop: {do: a WorkMoves move or "inside", pos, facing, secs, by: how it is walked to (a carrying
##   move or ""), seat: the seat's height, floor: the doorsill's height, way: the way to the next stop}.
class_name DayPlan
extends RefCounted

## The towns, and with them the farms and hamlets between (`places`).
const TOWNS := ["bree", "archet", "staddle", "combe", "hobbiton", "bywater", "michel_delving", "bucklebury", "rivendell"]
static func places() -> Array:
	return TOWNS + FarmPlan.lived_in()

const SEAT_TOP := 0.47        # metres: the top of a bench or stool

static func path_of(id: String) -> String:
	return "res://world/data/days_%s.bin" % id

static func load_days(id: String) -> Dictionary:
	var f := FileAccess.open_compressed(path_of(id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	return f.get_var() if f else {}

static func save_days(id: String, days: Dictionary) -> void:
	var f := FileAccess.open_compressed(path_of(id), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(days)

# ---- the towns --------------------------------------------------------------------------------

## What a town is to those who live in it. `trades`: how many of each (see _trade).
## (`bare`: without what PlotPlan adds to it, for PlotPlan itself.)
static func town(id: String, hm: HeightMap, bare := false) -> Dictionary:
	var t := _town(id, hm)
	if not bare and not t.is_empty():
		var more := PlotPlan.of(id)
		t.beds = t.beds + more.beds
		t.trees = t.trees + more.trees
		t["plots"] = more
	if id != "bree" and not t.is_empty():      # the great Road is a street too, where it passes a place
		var on := PackedVector2Array()
		for p: Vector2 in WorldLayout.road_samples(6.0):
			if t.box.has_point(p):
				on.append(p)
		if on.size() > 1:
			t.ways = t.ways + [{"pts": on, "half": WorldLayout.ROAD_WIDTH * 0.5}]
	return t

static func _town(id: String, hm: HeightMap) -> Dictionary:
	if id == "bree":
		return _bree(hm)
	if id == "rivendell":
		return RivendellPlan.town(hm)
	if FarmPlan.has(id):
		return FarmPlan.town(id, hm)
	return _village(id, hm)

static func _home(h: Dictionary, hm: HeightMap, hobbit: bool) -> Dictionary:
	var out := {"door": TownPlan.door_point(h), "facing": float(h.facing), "floor": TownPlan.floor_height(hm, h), "hobbit": hobbit, "size": h.size}
	if h.kind == "inn_small":      # an inn has its name over the door
		out["inn"] = String(h.get("name", "the inn")).replace("alehouse", "the alehouse")
	return out

static func _hole_home(h: Dictionary, hm: HeightMap) -> Dictionary:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var door: Vector2 = h.pos + fwd * 0.3
	return {"door": door, "facing": float(h.facing), "floor": hm.height(door.x + fwd.x, door.y + fwd.y), "hobbit": true, "hole": true, "size": Vector2(float(h.width), 6.4)}

static func _bree(hm: HeightMap) -> Dictionary:
	var road := {"pts": TownsfolkPlan.town_road(), "half": WorldLayout.ROAD_WIDTH * 0.5}
	var ways: Array = [road]
	for s: Dictionary in WorldLayout.streets():
		ways.append({"pts": s.pts, "half": s.half})
	var homes: Array = []
	for h: Dictionary in TownPlan.houses(hm):
		if h.kind == "house" and h.id != "5":         # (no one goes home to Bill Ferny's)
			homes.append(_home(h, hm, false))
	var holes: Array = []
	for h: Dictionary in ShirePlan.holes():
		if WorldLayout.is_inside_town(h.pos):
			homes.append(_hole_home(h, hm))
			holes.append(h)
	var gates: Array = []
	for g: Array in [[WorldLayout.west_gate(), 1.0], [WorldLayout.south_gate(), -1.0]]:
		var near := WorldLayout.road_closest(g[0])
		var pts := WorldLayout.road_samples(3.0)
		var k := 0
		for i in pts.size():
			if pts[i].distance_to(near[1]) < pts[k].distance_to(near[1]):
				k = i
		var inward: Vector2 = (pts[mini(k + 3, pts.size() - 1)] - pts[maxi(k - 3, 0)]).normalized() * float(g[1])
		gates.append({"pos": pts[k] + inward * 7.0 + inward.orthogonal() * (WorldLayout.ROAD_WIDTH * 0.5 + 0.2), "facing": atan2(-inward.x, -inward.y)})
	var smithy := {}
	var barns: Array = []
	for w: Dictionary in TownPlan.works(hm):
		if w.kind == "smithy":
			smithy = w
		elif w.kind in ["barn", "stable"]:
			barns.append(w)
	var inn: Dictionary = _home(TownPlan.inn(), hm, false)
	return {"id": "bree", "box": Rect2(WorldLayout.BREE - Vector2(470, 470), Vector2(940, 960)), "ways": ways, "homes": homes,
		"blocks": TownPlan.buildings(hm), "holes": holes, "fences": TownPlan.fences(hm), "beds": TownPlan.beds(hm), "trees": TownPlan.trees(hm), "ricks": TownPlan.ricks(hm), "pastures": TownPlan.areas("pasture"),
		"out": func(p: Vector2) -> bool: return WorldLayout.town_ellipse(p) > 0.93 and WorldLayout.road_distance(p) > 3.5,
		"green": TownPlan.well(), "well": TownPlan.well(), "inn": inn, "gates": gates, "smithy": smithy, "barns": barns, "fish": [],
		"wares": ["bread", "greens", "pots", "cloth", "greens"], "scale": 1.0,
		"trades": {"smith": 1, "seller": 5, "gatekeeper": 4, "watchman": 2, "woodcutter": 5, "washer": 6, "water": 4, "carrier": 4, "sweeper": 9,
			"gardener": 14, "picker": 4, "shopper": 9, "old": 6, "stroller": 10, "piper": 1, "passer": 14}, "hobbits": 0.25, "seed": 3018}

static func _village(id: String, hm: HeightMap) -> Dictionary:
	var ways: Array = []
	var v: Dictionary = VillagePlan.VILLAGES[id]
	for w: Dictionary in VillagePlan.ways():
		if w.village == id or w.pts[0].distance_to(v.centre) < v.radius:
			ways.append({"pts": w.pts, "half": w.half})
	var homes: Array = []
	var inn := {}
	for h: Dictionary in VillagePlan.houses(hm, id):
		if h.kind in ["inn", "inn_small"]:
			inn = _home(h, hm, TownPlan.hobbit_built(h))
		elif h.kind == "house" and h.id != "11":      # (Farmer Cotton's is the tale's)
			homes.append(_home(h, hm, TownPlan.hobbit_built(h)))
	var holes: Array = VillagePlan.holes().filter(func(h): return h.village == id)
	for h: Dictionary in holes:
		if not h.id in ["1", "row1", "row2", "row3", "sister", "town_hole"] and h.pos != ShirePlan.lockholes().pos:      # (nor Bag End and the Row, whose folk it knows)
			homes.append(_hole_home(h, hm))
	if id == "bucklebury":      # Brandy Hall is home to a great many: some come and go by each front door
		var hall: Dictionary = ShirePlan.holes().filter(func(h): return h.kind == "brandy_hall")[0]
		for x: float in ShirePlan.hole_layout(hall).doors:
			for k in 2:
				homes.append(_hole_home(hall.merged({"pos": hall.pos + Vector2(0.0, x)}, true), hm))
		holes.append(hall)
	var smithy := {}
	var barns: Array = []
	for w: Dictionary in VillagePlan.works(id):
		if w.kind == "smithy":
			smithy = w
		elif w.kind in ["barn", "mill", "woodyard", "stable"]:
			barns.append(w)
	barns.append_array(VillagePlan.houses(hm, id).filter(func(h): return h.kind == "mill"))
	if barns.is_empty():      # no barn in the town: its sacks are fetched at the hall or the inn
		barns = VillagePlan.houses(hm, id).filter(func(h): return h.kind in ["hall", "inn", "inn_small"])
		if id == "bucklebury":      # (here Brandy Hall's cellars, by its middle door)
			barns = [{"pos": WorldLayout.BRANDY_HALL, "size": Vector2(6.0, 2.0), "facing": -PI * 0.5}]
	var well := VillagePlan.well(id)
	var green: Vector2 = well if well != Vector2.INF else (inn.door if not inn.is_empty() else v.centre)
	var shire: bool = id in VillagePlan.SHIRE
	if shire:
		green = {"hobbiton": WorldLayout.HOBBITON, "bywater": WorldLayout.BYWATER}.get(id, well)
	var small: bool = id == "staddle" or shire
	var trades := {"archet": {"smith": 1, "seller": 1, "woodcutter": 6, "washer": 2, "water": 2, "carrier": 2, "sweeper": 2, "gardener": 5, "picker": 1, "shopper": 2, "old": 2, "stroller": 2, "passer": 3},
		"staddle": {"seller": 2, "woodcutter": 1, "washer": 2, "water": 3, "carrier": 1, "sweeper": 4, "gardener": 9, "picker": 2, "shopper": 3, "old": 3, "stroller": 2, "piper": 1, "passer": 3},
		"combe": {"smith": 1, "seller": 1, "woodcutter": 1, "washer": 3, "water": 1, "carrier": 4, "sweeper": 3, "gardener": 5, "picker": 1, "shopper": 2, "old": 2, "stroller": 2, "fisher": 2, "passer": 3},
		"hobbiton": {"seller": 2, "woodcutter": 3, "washer": 4, "water": 3, "carrier": 3, "sweeper": 6, "gardener": 13, "picker": 4, "shopper": 5, "old": 5, "stroller": 5, "fisher": 2, "piper": 1, "passer": 5},
		"bywater": {"seller": 2, "woodcutter": 2, "washer": 3, "water": 2, "carrier": 2, "sweeper": 3, "gardener": 7, "picker": 1, "shopper": 3, "old": 4, "stroller": 3, "fisher": 3, "piper": 1, "passer": 4},
		"michel_delving": {"seller": 4, "woodcutter": 4, "washer": 5, "water": 3, "carrier": 3, "sweeper": 8, "gardener": 9, "picker": 1, "shopper": 8, "old": 6, "stroller": 8, "piper": 1, "passer": 8},
		"bucklebury": {"seller": 2, "woodcutter": 3, "washer": 4, "water": 3, "carrier": 2, "sweeper": 6, "gardener": 10, "picker": 2, "shopper": 5, "old": 5, "stroller": 8, "fisher": 3, "piper": 1, "passer": 5}}
	var wet := func(p: Vector2) -> bool:
		return VillagePlan.wet_distance(id, p) < 1.4 and not VillagePlan.bridges().any(func(b): return p.distance_to(b.pos) < (5.0 if id == "combe" else 7.5) and absf((p - b.pos).cross(b.dir)) < float(b.width) * 0.5)
	var fish: Array = [VillagePlan.mere()] if id == "combe" else [WorldLayout.BYWATER_POOL] if id == "bywater" else [Vector2(-3160.0, -335.5)] if id == "hobbiton" else [Vector2(WorldLayout.brandywine_x(715.0) + 4.0, 715.0)] if id == "bucklebury" else []
	return {"id": id, "box": Rect2(v.centre - Vector2.ONE * (float(v.radius) + 40.0), Vector2.ONE * (float(v.radius) + 40.0) * 2.0), "ways": ways, "homes": homes,
		"blocks": VillagePlan.houses(hm, id) + VillagePlan.works(id), "holes": holes, "fences": VillagePlan.fences(id), "beds": VillagePlan.beds(id),
		"trees": VillagePlan.trees(id), "ricks": VillagePlan.ricks(id), "pastures": VillagePlan.areas(id, "pasture"),
		"wet": wet, "kept": VillagePlan.story_ground(id),
		"green": green, "well": well, "inn": inn, "gates": [], "smithy": smithy, "barns": barns,
		"fish": fish,
		"wares": ["bread", "greens", "pots", "cloth"] if id == "michel_delving" else ["greens", "bread"], "scale": 0.82 if small else 1.0, "trades": trades[id], "hobbits": {"archet": 0.0, "staddle": 1.0, "combe": 0.35}.get(id, 1.0), "seed": int(v.seed)}

# ---- laying the ground --------------------------------------------------------------------------

static func ground(t: Dictionary, hm: HeightMap) -> TownGround:
	var g := TownGround.new(hm, t.box)
	if t.has("out"):
		g.add_where(t.out, 2)
	if t.has("wet"):
		g.add_where(t.wet)
	for b: Dictionary in t.beds:
		g.add_box(b, TownGround.BED, 0.1)
	for w: Dictionary in t.ways:
		for i in w.pts.size() - 1:
			g.add_line(w.pts[i], w.pts[i + 1], w.half, TownGround.WAY)
	for b: Dictionary in t.blocks:
		g.add_box(b, TownGround.SOLID)
	for h: Dictionary in t.get("holes", []):       # the mound behind a round door
		var fwd := Vector2(sin(h.facing), cos(h.facing))
		g.add_box({"pos": h.pos - fwd * 2.6, "size": Vector2(8.0, 5.0), "facing": h.facing}, TownGround.SOLID, 0.0)
	for f: Array in t.fences:
		g.add_line(f[0], f[1], 0.2, TownGround.SOLID)
	for k: Dictionary in t.get("kept", []):        # where the tale has its own business
		g.add_box(k, TownGround.KEPT if k.get("open", false) else TownGround.SOLID, 0.0)
	for r: Dictionary in t.get("ricks", []):
		g.add_disc(r.pos, (r.size as Vector2).x * 0.5 + 0.6, TownGround.SOLID)
	for tr: Dictionary in t.trees:
		g.add_disc(tr.pos, 0.9, TownGround.SOLID)
	if t.well != Vector2.INF:
		g.add_disc(t.well, 1.3, TownGround.SOLID)
	var more: Dictionary = t.get("plots", PlotPlan.EMPTY)
	for k: Dictionary in more.things:
		g.add_box({"pos": k.pos, "size": (PlotPlan.SIZES[k.kind] as Vector2) * float(k.scale), "facing": k.facing}, TownGround.THING, 0.1)
	for b: Dictionary in more.beasts:
		g.add_disc(b.pos, maxf(b.reach, 0.8), TownGround.KEPT)
	for p: Dictionary in more.paths:
		for i in p.pts.size() - 1:
			g.add_line(p.pts[i], p.pts[i + 1], 0.0, TownGround.PATH)
	return g

static func _off(at: Vector2, facing: float, x: float, z: float) -> Vector2:
	return at + Vector2(cos(facing), -sin(facing)) * x + Vector2(sin(facing), cos(facing)) * z

static func _to(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)

static func _stop(do: String, pos: Vector2, facing: float, secs: float, by := "", seat := 0.0) -> Dictionary:
	return {"do": do, "pos": pos, "facing": facing, "secs": secs, "by": by, "seat": seat, "floor": -INF}

static func inside(h: Dictionary, secs: float, by := "") -> Dictionary:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var s := _stop("inside", h.door - fwd * 0.75, h.facing + PI, secs, by)
	s.floor = h.floor
	s["step"] = h.door + fwd * 1.2
	return s

## Sets the town's things out on free ground and gathers the places to work, sit and meet.
static func _set_out(t: Dictionary, g: TownGround, rng: RandomNumberGenerator) -> Dictionary:
	var things: Array = t.get("plots", PlotPlan.EMPTY).things.duplicate(true)
	var k: float = t.scale
	var out := {"things": things, "stalls": [], "anvils": [], "blocks": [], "tubs": [], "seats": [], "meets": [], "wells": [], "fish": [], "steps": []}
	# Doors and the walk up to them stay free of everything.
	for h: Dictionary in t.homes + ([t.inn] if not t.inn.is_empty() else []):
		for i in 3:
			g.add_disc(_off(h.door, h.facing, 0.0, 0.6 + i), 0.9, TownGround.WAY)
	var put := func(kind: String, near: Vector2, facing: float, r: float, reach: float, not_on := TownGround.SOLID | TownGround.THING | TownGround.WAY | TownGround.BED | TownGround.KEPT | TownGround.PATH) -> Vector2:
		var p := g.find(near, r, reach, not_on)
		if p != Vector2.INF:
			things.append({"kind": kind, "pos": p, "facing": facing, "scale": k})
		return p
	# The market: stalls along the road by the green, their fronts to it.
	var road: Dictionary = t.ways[0]
	for w: Dictionary in t.ways:
		if _way_near(w, t.green).distance_to(t.green) < _way_near(road, t.green).distance_to(t.green):
			road = w
	var line := _around(road, t.green, 46.0 if t.wares.size() > 2 else 26.0)
	for i in t.wares.size():
		var best := Vector2.INF
		var mid := Vector2.ZERO
		for tries in 24:
			var a: Vector2 = line[(i * 5 + tries * 3) % line.size()]
			var n: Vector2 = (line[mini(line.find(a) + 1, line.size() - 1)] - line[maxi(line.find(a) - 1, 0)]).normalized().orthogonal() * (1.0 if (i + tries) % 2 == 0 else -1.0)
			var p := a + n * (float(road.half) + 1.5)
			if g.clear(p, 1.5 * k, TownGround.SOLID | TownGround.THING) and g.is_level(p, 1.5, 0.16) and not things.any(func(q): return q.pos.distance_to(p) < 5.0) \
					and not t.ways.any(func(w): return float(WorldLayout.line_closest(w.pts, p)[0]) < float(w.half) + 0.9):
				best = p
				mid = a
				break
		if best == Vector2.INF:
			continue
		var f := _to(best, mid)
		things.append({"kind": "stall_" + t.wares[i], "pos": best, "facing": f, "scale": k})
		g.add_box({"pos": best, "size": Vector2(2.7, 1.3) * k, "facing": f}, TownGround.THING, 0.05)
		g.add_disc(_off(best, f, 0.0, -0.9 * k), 0.8, TownGround.KEPT)
		g.add_disc(_off(best, f, 0.0, 1.1 * k), 1.2, TownGround.KEPT)
		out.stalls.append({"sell": _off(best, f, 0.0, -0.85 * k), "buy": [_off(best, f, -0.6 * k, 1.05 * k), _off(best, f, 0.55 * k, 1.05 * k)], "facing": f})
	# The smithy: forge and anvil before its door.
	if not t.smithy.is_empty():
		var f: float = t.smithy.facing
		var p: Vector2 = g.find(_off(t.smithy.pos, f, 0.0, float(t.smithy.size.y) * 0.5 + 2.6), 1.3, 9.0, TownGround.SOLID | TownGround.THING)
		if p != Vector2.INF and t.ways.any(func(w): return float(WorldLayout.line_closest(w.pts, p)[0]) < float(w.half) + 1.3):
			var off := g.find(p, 1.6, 12.0, TownGround.SOLID | TownGround.THING | TownGround.WAY)
			p = off if off != Vector2.INF else p
		if p != Vector2.INF:
			var fp := _off(p, f, 1.5 * k, 0.0)
			g.add_disc(p, 1.6, TownGround.KEPT)
			things.append({"kind": "anvil", "pos": p, "facing": f, "scale": k})
			g.add_disc(p, 0.5, TownGround.THING)
			var forge: bool = g.clear(fp, 0.7, TownGround.SOLID | TownGround.THING)
			if forge:
				things.append({"kind": "forge", "pos": fp, "facing": f, "scale": k})
				g.add_box({"pos": fp, "size": Vector2(1.3, 0.95) * k, "facing": f}, TownGround.THING, 0.1)
			out.anvils.append({"pos": p, "facing": f, "forge": fp if forge else Vector2.INF})
	# Tables and benches before the inn (or on the green), benches here and there along the ways.
	var sit := func(at: Vector2, facing: float, table: bool, reach: float) -> void:
		var p := g.find(at, (1.9 if table else 1.5) * k, reach, TownGround.SOLID | TownGround.THING | TownGround.BED | TownGround.KEPT | TownGround.WAY)
		if p == Vector2.INF:
			return
		if table:
			things.append({"kind": "table", "pos": p, "facing": facing, "scale": k})
			for side: float in [-1.0, 1.0]:
				things.append({"kind": "bench", "pos": _off(p, facing, 0.0, 0.72 * k * side), "facing": facing, "scale": k})
				for x: float in [-0.42, 0.42]:
					out.seats.append({"pos": _off(p, facing, x * k, 0.72 * k * side), "facing": facing + (PI if side > 0.0 else 0.0), "table": true, "seat": SEAT_TOP * k})
			g.add_box({"pos": p, "size": Vector2(1.9, 1.8) * k, "facing": facing}, TownGround.THING, 0.0)
		else:
			things.append({"kind": "bench", "pos": p, "facing": facing, "scale": k})
			for x: float in [-0.45, 0.45]:
				out.seats.append({"pos": _off(p, facing, x * k, 0.0), "facing": facing, "table": false, "seat": SEAT_TOP * k})
			g.add_box({"pos": p, "size": Vector2(1.7, 0.4) * k, "facing": facing}, TownGround.THING, 0.0)
	if not t.inn.is_empty():
		for x: float in [-6.0, 6.0, 10.5]:
			sit.call(_off(t.inn.door, t.inn.facing, x, 2.6), t.inn.facing, true, 9.0)
	else:
		sit.call(t.green + Vector2(4.5, 2.0), rng.randf() * TAU, true, 9.0)
	for a: float in [0.6, 2.7, 4.6]:
		var p: Vector2 = t.green + Vector2.from_angle(a) * 5.5
		sit.call(p, _to(p, t.green), false, 6.0)
	for w: Dictionary in t.ways:
		var n: int = w.pts.size()
		if TownsfolkPlan.path_length(w.pts) > 90.0 and _way_near(w, t.green).distance_to(t.green) < 220.0:
			var a: Vector2 = w.pts[n / 2]
			var side: Vector2 = (w.pts[mini(n / 2 + 1, n - 1)] - a).normalized().orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
			var p := a + side * (float(w.half) + 1.1)
			sit.call(p, _to(p, a), false, 7.0)
	# By the houses: chopping blocks, tubs with a line of washing, and the doorsteps themselves.
	var order := range(t.homes.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var was: int = order[i]
		order[i] = order[j]
		order[j] = was
	for n in maxi(order.size(), 4):      # (a lone farm has them all at its one house)
		var h: Dictionary = t.homes[order[n % order.size()]]
		if n % 5 == 0 and out.blocks.size() < int(t.trades.get("woodcutter", 0)) + 3:
			var p: Vector2 = put.call("block", _off(h.door, h.facing, 5.0, 0.0), rng.randf() * TAU, 1.2, 7.0)
			if p != Vector2.INF:
				g.add_disc(p, 0.45, TownGround.THING)
				var f := rng.randf() * TAU
				var lp: Vector2 = put.call("logs", p + Vector2.from_angle(rng.randf() * TAU) * 1.8, rng.randf() * TAU, 0.7, 2.0)
				if lp != Vector2.INF:
					g.add_disc(lp, 0.7, TownGround.THING)
				for turn in 8:
					var at := p + Vector2.from_angle(f + TAU * turn / 8.0) * 0.95 * k
					if g.clear(at, 0.3, TownGround.SOLID | TownGround.THING):
						out.blocks.append({"pos": at, "facing": _to(at, p), "logs": lp})
						break
		elif n % 5 == 2 and out.tubs.size() < int(t.trades.get("washer", 0)) + 2:
			var p: Vector2 = put.call("tub", _off(h.door, h.facing, -4.0, 1.0), h.facing, 1.0, 7.0)
			if p != Vector2.INF:
				g.add_disc(p, 0.45, TownGround.THING)
				var lf := rng.randf() * TAU
				var lp: Vector2 = put.call("washing", p + Vector2.from_angle(rng.randf() * TAU) * 3.0, lf, 1.6, 4.0)
				if lp != Vector2.INF:
					g.add_box({"pos": lp, "size": Vector2(3.2, 0.2) * k, "facing": lf}, TownGround.THING, 0.1)
				for turn in 8:
					var at := p + Vector2.from_angle(TAU * turn / 8.0) * 0.66 * k
					if g.clear(at, 0.3, TownGround.SOLID | TownGround.THING):
						out.tubs.append({"pos": at, "facing": _to(at, p), "line": _off(lp, lf, 0.3, 0.55) if lp != Vector2.INF else Vector2.INF, "line_facing": lf + PI})
						break
		else:
			out.steps.append(h)
	# A cart or two, and crates by the stalls.
	for b: Dictionary in t.barns.slice(0, 4):
		var p: Vector2 = put.call("cart", _off(b.pos, b.facing, 2.0, float(b.size.y) * 0.5 + 3.0), float(b.facing) + rng.randf_range(-0.6, 0.6), 1.7, 8.0)
		if p != Vector2.INF:
			g.add_disc(p, 1.3, TownGround.THING)
	for s: Dictionary in out.stalls:
		var p: Vector2 = put.call("crate_apples", _off(s.sell, s.facing, 1.9 * k, 0.4), s.facing, 0.5, 2.0, TownGround.SOLID | TownGround.THING | TownGround.KEPT)
		if p != Vector2.INF:
			g.add_disc(p, 0.4, TownGround.THING)
	if t.id != "rivendell":
		_dress_yards(t, g, out, put, rng)
	if t.well != Vector2.INF:
		for a in 6:
			var at: Vector2 = t.well + Vector2.from_angle(TAU * a / 6.0) * 1.45
			out.wells.append({"pos": at, "facing": _to(at, t.well)})
	for water: Vector2 in t.fish:      # on the bank: the last dry ground on a line out from the middle
		for a in 14:
			var dir := Vector2.from_angle(TAU * a / 14.0)
			for r in range(4, 60):
				var p := water + dir * float(r)
				if g.clear(p, 0.6) and g.is_level(p, 0.8, 0.35):
					out.fish.append({"pos": p, "facing": _to(p, water)})
					break
	# Where people stop to talk: at the side of a way, by the well, before the inn.
	var spots: Array = []
	for w: Dictionary in t.ways:
		for i in range(2, w.pts.size() - 1, 4):
			var side: Vector2 = (w.pts[i + 1] - w.pts[i]).normalized().orthogonal() * (1.0 if i % 8 == 2 else -1.0)
			spots.append(w.pts[i] + side * maxf(float(w.half) - 0.6, 0.8))
	spots.sort_custom(func(a, b): return a.distance_to(t.green) < b.distance_to(t.green))
	# Close by the green, and then here and there out along the lanes.
	var spread := spots.slice(0, 40)
	for i in range(40, spots.size(), maxi(1, (spots.size() - 40) / 24)):
		spread.append(spots[i])
	for p: Vector2 in spread:
		if out.meets.size() < (10 if p in spots.slice(0, 40) else 26) and g.clear(p, 1.0, TownGround.SOLID | TownGround.THING | TownGround.KEPT) and not out.meets.any(func(m): return m[0].pos.distance_to(p) < 11.0):
			var a := rng.randf() * TAU
			var ring: Array = []
			for j in 3:
				var q := p + Vector2.from_angle(a + TAU * j / 3.0) * 0.72
				ring.append({"pos": q, "facing": _to(q, p)})
			out.meets.append(ring)
	return out

## What people leave about their houses: a rain-butt or pots of flowers by the door, a barrow, beehives
## or a hen-coop in the yard, hay and sacks by the barns, and lamps on posts by the gates, the inn, the
## smithy, the green and along the streets. Nothing stands in a street, a bed or a doorway.
const BY_DOOR := ["barrel", "flowerpots", "woodstack", "flowerpots", "barrel", "sacks", "pumpkins"]
const IN_YARD := ["barrow", "coop", "woodstack", "grindstone", "skeps", "hay", "pumpkins"]
const TAKES := {"barrel": 0.42, "flowerpots": 0.5, "woodstack": 0.85, "sacks": 0.6, "pumpkins": 0.65, "barrow": 0.75, "coop": 0.85, "grindstone": 0.5, "skeps": 0.65, "hay": 1.15, "lamp_post": 0.25}
const LAMPS_APART := 34.0      # metres, along the streets of the towns; the villages have half as many
static func _dress_yards(t: Dictionary, g: TownGround, out: Dictionary, put: Callable, rng: RandomNumberGenerator) -> void:
	var set_down := func(kind: String, near: Vector2, facing: float, reach: float) -> Vector2:
		var p: Vector2 = put.call(kind, near, facing, float(TAKES[kind]) * float(t.scale), reach)
		if p != Vector2.INF and (t.ways.any(func(w): return float(WorldLayout.line_closest(w.pts, p)[0]) < float(w.half) + 0.1) \
				or t.blocks.any(func(b): return b.pos.distance_squared_to(p) < 900.0 and TownPlan._near_box(b, p) < 0.3)):
			out.things.pop_back()
			return Vector2.INF
		if p != Vector2.INF:
			g.add_disc(p, float(TAKES[kind]) * float(t.scale), TownGround.THING)
		return p
	var lone: bool = t.homes.size() < 3
	for i in t.homes.size():
		var h: Dictionary = t.homes[i]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		if lone or rng.randf() < 0.8:
			set_down.call(BY_DOOR[(i + rng.randi() % 2) % BY_DOOR.size()], _off(h.door, h.facing, side * 1.9, 0.75), h.facing, 2.2 if not lone else 8.0)
		if rng.randf() < 0.55:
			set_down.call(IN_YARD[(i * 3 + rng.randi() % 2) % IN_YARD.size()], _off(h.door, h.facing, -side * rng.randf_range(4.0, 7.0), rng.randf_range(0.5, 4.0)), float(h.facing) + rng.randf_range(-0.5, 0.5), 6.0)
	for b: Dictionary in t.barns:
		for k: String in ["hay", "sacks", "barrow"]:
			set_down.call(k, _off(b.pos, b.facing, rng.randf_range(-3.0, 3.0), float(b.size.y) * 0.5 + 1.6), float(b.facing) + rng.randf_range(-0.4, 0.4), 7.0)
	for s: Dictionary in out.anvils:
		for k: String in ["grindstone", "barrel"]:
			set_down.call(k, s.pos + Vector2.from_angle(rng.randf() * TAU) * 2.6, s.facing, 5.0)
	for s: Dictionary in out.stalls:
		set_down.call("sacks" if rng.randf() < 0.6 else "barrel", _off(s.sell, s.facing, -1.9 * float(t.scale), -0.5), s.facing, 2.5)
	if not t.inn.is_empty():
		for x: float in [-3.0, 3.4]:
			set_down.call("barrel", _off(t.inn.door, t.inn.facing, x, 0.8), t.inn.facing, 2.5)
	# The lamps. (A lone farm has the one, by its door.)
	var lamps: Array = []
	var light := func(near: Vector2, toward: Vector2, reach: float) -> void:
		if lamps.any(func(q): return q.distance_to(near) < 14.0):
			return
		var p: Vector2 = set_down.call("lamp_post", near, _to(near, toward), reach)
		if p != Vector2.INF:
			out.things[-1].facing = _to(p, toward)
			lamps.append(p)
	for gate: Dictionary in t.gates:
		light.call(gate.pos, _way_near(t.ways[0], gate.pos), 5.0)
	if not t.inn.is_empty():
		light.call(_off(t.inn.door, t.inn.facing, 2.2, 1.6), t.inn.door, 4.0)
	for s: Dictionary in out.anvils:
		light.call(s.pos + Vector2(2.5, 0.0), s.pos, 5.0)
	if lone:
		for h: Dictionary in t.homes.slice(0, 1):
			light.call(_off(h.door, h.facing, 2.0, 1.4), h.door, 12.0)
		return
	light.call(t.green + Vector2(3.0, 0.0), t.green, 6.0)
	var apart := LAMPS_APART * (1.0 if t.id in ["bree", "michel_delving"] else 2.0)
	for w: Dictionary in t.ways:
		var gone := apart * 0.5
		var side := 1.0
		for i in w.pts.size() - 1:
			gone += w.pts[i].distance_to(w.pts[i + 1])
			var a: Vector2 = w.pts[i + 1]
			if gone < apart or not t.homes.any(func(h): return h.door.distance_to(a) < 22.0):
				continue
			gone = 0.0
			side = -side
			light.call(a + (a - w.pts[i]).normalized().orthogonal() * side * (float(w.half) + 0.6), a, 3.0)

static func _way_near(w: Dictionary, p: Vector2) -> Vector2:
	var best: Vector2 = w.pts[0]
	for i in w.pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, w.pts[i], w.pts[i + 1])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best

## Points about 3 m apart along a way, those within `reach` of p, nearest first.
static func _around(w: Dictionary, p: Vector2, reach: float) -> PackedVector2Array:
	var all: Array = []
	for i in w.pts.size() - 1:
		var n := maxi(1, int(w.pts[i].distance_to(w.pts[i + 1]) / 3.0))
		for k in n:
			var q: Vector2 = w.pts[i].lerp(w.pts[i + 1], float(k) / n)
			if q.distance_to(p) < reach:
				all.append(q)
	if all.is_empty():
		all.append(_way_near(w, p))
	return PackedVector2Array(all)

# ---- the people ---------------------------------------------------------------------------------

## The whole town's days. `people`: those to choose from (TownsfolkPlan.crowd's kind of list).
static func make(id: String, hm: HeightMap, people: Array, children: Array = []) -> Dictionary:
	return make_for(town(id, hm), hm, people, children)

static func make_for(t: Dictionary, hm: HeightMap, people: Array, children: Array = []) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.seed) * 7 + 1
	var g := ground(t, hm)
	var set_out := _set_out(t, g, rng)
	g.make_net()
	set_out.fish = set_out.fish.filter(func(f): return not g.way(f.pos, t.green).is_empty())      # (this side of the river)
	var homes: Array = t.homes.filter(func(h): return not g.way(inside(h, 1.0).step, t.green).is_empty())      # (some doors are walled in)
	t = t.duplicate()
	t.beds = t.beds.filter(func(b): return not g.way(_off(b.pos, b.facing, 0.95, 0.0), t.green).is_empty())      # (nor is there a way into every garden)
	var free := {"seats_noon": set_out.seats.duplicate(), "seats_eve": set_out.seats.duplicate(), "seats_day": set_out.seats.duplicate(),
		"meets_noon": _pairs(set_out.meets), "meets_eve": _pairs(set_out.meets), "meets_day": _pairs(set_out.meets)}
	free.meets_eve.reverse()
	var lodgers := {}      # home number -> how many live there
	var used := {}         # person number -> times used, so all get a turn
	var folk: Array = []
	var hobbits_left := 0.0
	var trades: Array = t.trades.keys()
	if trades.has("old"):
		trades.erase("old")
		trades.push_front("old")      # the old folk have first choice of the benches
	for trade: String in trades:
		for i in int(t.trades[trade]):
			hobbits_left += float(t.hobbits)
			var hobbit := hobbits_left >= 1.0 and trade != "gatekeeper"
			if hobbit:
				hobbits_left -= 1.0
			var who := _choose(people, used, trade, hobbit, rng)
			for turn in 3:      # (where no way leads to the work, the next place for it is tried)
				var work := _trade(trade, i + turn * int(t.trades[trade]), t, set_out, free, rng)
				if work.is_empty():
					break
				var near: Vector2 = work[0].stops[0].pos
				var home := _choose_home(homes, lodgers, near, hobbit)
				var one := _day(trade, i, work, home, t, g, free, rng)
				if not one.is_empty():
					one["who"] = who
					folk.append(one)
					break
	if t.id == "rivendell":      # no pipe-weed for the Elves
		for one: Dictionary in folk:
			for slot: Dictionary in one.slots:
				for stop: Dictionary in slot.stops:
					if stop.do == "sit_pipe":
						stop.do = "sit"
	var animals := _animals(t, g, int(t.seed) * 11 + 5)
	if not children.is_empty() and t.id != "rivendell":
		folk.append_array(_children(t.merged({"homes": homes}, true), g, set_out, animals, children))
	return {"things": set_out.things, "folk": folk, "animals": animals, "homes": homes_of(homes, folk) + _inn_door(t)}

## The inn's own door, open to all (the Prancing Pony has its own room in the tale, world/story.gd).
static func _inn_door(t: Dictionary) -> Array:
	return [t.inn.merged({"folk": []})] if t.inn.has("inn") and not t.homes.has(t.inn) else []

## The doors one can knock at (world/homes.gd): each home, and its folk's numbers in the list. (Where
## no one of ours lives, no one answers.)
static func homes_of(homes: Array, folk: Array) -> Array:
	var out: Array = []
	for h: Dictionary in homes:
		if not h.has("size"):
			continue      # (the halls of Rivendell are the tale's)
		var at: Vector2 = inside(h, 1.0).pos
		var who: Array = []
		for i in folk.size():
			if folk[i].slots.any(func(s): return not s.inn and s.stops.any(func(q): return q.do == "inside" and q.pos == at)):
				who.append(i)
		out.append(h.merged({"folk": who}))
	return out

## The children: they play in twos to fours on the grass near their homes, running from one to the
## next round a ring, go in to eat at noon, watch the smith or hang about the stalls, play again, and
## are home before it is dark. Few enough that a street is never full of them.
const PLAY_ROOM := 3.4       # metres: the half-width of the ground they play on
const HOMES_A_CHILD := 6.0
static func _children(t: Dictionary, g: TownGround, s: Dictionary, animals: Array, faces: Array) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.seed) * 17 + 3
	var many := clampi(roundi(t.homes.size() / HOMES_A_CHILD), 2, 14)
	if t.homes.size() < 3:
		many = 2 if int(t.seed) % 3 != 0 and t.homes.size() > 0 else 0
	var order: Array = t.homes.duplicate()
	order.sort_custom(func(a, b): return a.door.distance_to(t.green) < b.door.distance_to(t.green))
	var grounds: Array = []
	var group := 0
	var nth := 0
	while many > 1 and group < 8:
		var home: Dictionary = order[(group * maxi(3, order.size() / 4)) % order.size()]
		group += 1
		var mid := Vector2.INF
		for tries in 14:
			var near: Vector2 = (t.green if grounds.is_empty() else home.door) + Vector2.from_angle(rng.randf() * TAU) * (6.0 + 2.0 * tries)
			var p := g.find(near, PLAY_ROOM, 9.0)
			if p != Vector2.INF and g.is_level(p, PLAY_ROOM, 0.3) and not grounds.any(func(q): return q.distance_to(p) < 20.0) \
					and not animals.any(func(a): return a.pos.distance_to(p) < PLAY_ROOM + float(a.reach) + 0.5) and not g.way(p, t.green).is_empty():
				mid = p
				break
		if mid == Vector2.INF:
			continue
		grounds.append(mid)
		var size := mini(many, rng.randi_range(2, 4))
		if many - size == 1:
			size += 1
		for i in size:
			var own: Dictionary = order[0]
			for h: Dictionary in order:      # they live near by, two to a house
				if h.door.distance_to(mid) + rng.randf() * 12.0 + (0.0 if bool(h.hobbit) == bool(home.hobbit) else 200.0) < own.door.distance_to(mid) + (0.0 if bool(own.hobbit) == bool(home.hobbit) else 200.0):
					own = h
			var like := faces.filter(func(f): return (f.kind in ["hobbit", "shire"]) == bool(own.hobbit))
			if like.is_empty():
				break
			var up := rng.randf_range(8.2, 9.0)
			var noon := 12.0 + rng.randf() * 0.4
			var back := noon + rng.randf_range(0.8, 1.2)
			var again := rng.randf_range(14.6, 15.4)
			var slots: Array = [{"from": up, "stops": _play(mid, i, rng), "work": true}, {"from": noon, "stops": [inside(own, 3600.0)]}]
			var look := _look_on(t, s, nth, rng)
			if not look.is_empty():
				slots.append({"from": back, "stops": look})
				slots.append({"from": again, "stops": _play(mid, i, rng)})
			else:
				slots.append({"from": back, "stops": _play(mid, i, rng)})
			slots.append({"from": rng.randf_range(17.2, 18.0), "stops": [inside(own, 3600.0)]})
			var one := _lay_ways("child", slots, own, g)
			if not one.is_empty():
				one["who"] = like[(nth + int(t.seed)) % like.size()]
				out.append(one)
				nth += 1
				many -= 1
	return out

## Tag: across and round the ring in short runs, with a breath here and there. `i`: which of them.
static func _play(mid: Vector2, i: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var turn := rng.randf() * TAU
	for k in 9:
		var p := mid + Vector2.from_angle(TAU * (k * 4 + i * 2) / 9.0 + 0.35 * i) * (PLAY_ROOM - 0.5) * (0.72 + 0.28 * float((k + i) % 2))
		var rest := k % 3 == i % 3
		var one := _stop("talk" if rest and k % 2 == 0 else "", p, _to(p, mid) if rest else turn, rng.randf_range(1.5, 5.0) if rest else rng.randf_range(0.1, 0.5))
		one["run"] = true
		out.append(one)
	return out

## Something to look at of an afternoon: the smith at the anvil, or the stalls.
static func _look_on(t: Dictionary, s: Dictionary, nth: int, rng: RandomNumberGenerator) -> Array:
	if nth % 2 == 0 and not s.anvils.is_empty():
		var a: Dictionary = s.anvils[0]
		var p := _off(a.pos, a.facing, -0.9 + 0.9 * (nth % 4), 2.4 * float(t.scale) + 0.4)
		return [_stop("listen", p, _to(p, a.pos), 60.0)]
	if not s.stalls.is_empty():
		var a: Dictionary = s.stalls[nth % s.stalls.size()]
		var p := _off(a.sell, a.facing, (1.9 if nth % 4 < 2 else -1.9) * float(t.scale), 2.6 * float(t.scale))
		return [_stop("listen" if rng.randf() < 0.5 else "folded", p, _to(p, a.sell), 60.0)]
	return []

## The hens by the houses, a dog or a cat here and there, and the beasts in the pastures: [{kind, pos,
## reach (how far round it the ground is free), facing}]. Played by world/town_life.gd (FarmAnimal).
static func _animals(t: Dictionary, g: TownGround, seed_no: int) -> Array:
	var out: Array = []
	if t.id == "rivendell":
		return out
	out.append_array(t.get("plots", PlotPlan.EMPTY).beasts)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	const TAKEN := TownGround.SOLID | TownGround.THING | TownGround.WAY | TownGround.BED | TownGround.KEPT | TownGround.PATH
	var put := func(kind: String, near: Vector2, room: float, search: float) -> Vector2:
		var p := g.find(near, room, search, TAKEN)
		if p == Vector2.INF or not g.is_level(p, minf(room, 1.5), 0.4):
			return Vector2.INF
		out.append({"kind": kind, "pos": p, "reach": room, "facing": rng.randf() * TAU})
		return p
	var homes: Array = t.homes
	var n := homes.size()
	for i in n:
		var h: Dictionary = homes[i]
		if i % 6 == 0:
			var p: Vector2 = put.call("hen", _off(h.door, h.facing, rng.randf_range(-6.0, 6.0), rng.randf_range(2.0, 5.0)), 2.2, 9.0)
			if p != Vector2.INF:
				for k in rng.randi_range(2, 4):      # a flock keeps to one ground
					out.append({"kind": "hen", "pos": p + Vector2.from_angle(TAU * k / 5.0) * 0.8, "reach": 1.4, "facing": rng.randf() * TAU})
				g.add_disc(p, 2.0, TownGround.THING)
		elif i % 9 == 1:
			var p: Vector2 = put.call("dog", _off(h.door, h.facing, 2.5, 2.0), 1.4, 6.0)
			if p != Vector2.INF:
				g.add_disc(p, 1.2, TownGround.THING)
		elif i % 9 == 5:
			var p: Vector2 = put.call("cat", _off(h.door, h.facing, -1.8, 0.8), 0.7, 4.0)
			if p != Vector2.INF:
				g.add_disc(p, 0.6, TownGround.THING)
		# A pig or two, a goat on the grass, ducks that have walked up from the pond, crows and robins; and
		# when it is dark, a hedgehog.
		var yard: Array = [["pig", 1.6], [], ["goat", 1.8], ["duck", 1.8], [], ["robin", 1.6], ["crow", 2.0], [], ["hedgehog", 2.5]][(i * 2 + int(t.seed)) % 9]
		if not yard.is_empty() and i % 2 == 0:
			var p: Vector2 = put.call(yard[0], _off(h.door, h.facing, rng.randf_range(-9.0, 9.0), rng.randf_range(4.0, 9.0)), yard[1], 9.0)
			if p != Vector2.INF:
				if yard[0] != "robin":
					for k in rng.randi_range(0, 2) if yard[0] != "duck" else 3:
						if yard[0] != "hedgehog":
							out.append({"kind": yard[0], "pos": p + Vector2.from_angle(TAU * k / 3.0 + 0.4) * float(yard[1]) * 0.62, "reach": float(yard[1]) * 0.4, "facing": rng.randf() * TAU})
				g.add_disc(p, float(yard[1]), TownGround.THING)
	for b: Dictionary in t.barns.slice(0, 1 if n < 12 else 3):      # the carrier's donkey, by the barn
		var p: Vector2 = put.call("donkey", _off(b.pos, b.facing, -3.0, float(b.size.y) * 0.5 + 2.4), 1.3, 8.0)
		if p != Vector2.INF:
			out[-1].reach = 0.0
			g.add_disc(p, 1.3, TownGround.THING)
	if n < 3 and n > 0:      # every farm has its hens and its dog
		put.call("dog", _off(homes[0].door, homes[0].facing, 3.0, 3.0), 1.4, 7.0)
	var pastures: Array = t.get("pastures", [])
	for k in pastures.size():
		var ring: PackedVector2Array = pastures[k]
		var box := Rect2(ring[0], Vector2.ZERO)
		for q: Vector2 in ring:
			box = box.expand(q)
		var kind := "cow" if (k + int(t.seed)) % 5 in [1, 3] and not String(t.id).begins_with("hut") else "sheep"
		var edge := ring.duplicate()
		edge.append(ring[0])
		var want := rng.randi_range(3, 5) if kind == "cow" else rng.randi_range(5, 9)
		var mid := box.position + box.size * Vector2(rng.randf_range(0.35, 0.65), rng.randf_range(0.35, 0.65))
		for tries in 60:
			if want == 0:
				break
			var p := mid + Vector2.from_angle(rng.randf() * TAU) * (3.0 + 16.0 * rng.randf())
			var r := 1.5 if kind == "cow" else 0.9
			if not Geometry2D.is_point_in_polygon(p, ring) or float(WorldLayout.line_closest(edge, p)[0]) < r + 0.6 or not g.is_level(p, r, 0.5):
				continue
			if t.box.grow(-3.0).has_point(p):
				if not g.clear(p, r):
					continue
			elif out.any(func(o): return o.pos.distance_to(p) < r * 2.0) or t.trees.any(func(q): return q.pos.distance_to(p) < r + 1.0) or t.ricks.any(func(q): return q.pos.distance_to(p) < r + 3.0) \
					or t.blocks.any(func(b): return TownPlan._near_box(b, p) < r) or VillagePlan.way_distance(p, 8.0) < r:      # (a pasture beyond the ground known to the walkers)
				continue
			# (each has the ground between it and the fence and the next beast to graze over)
			var free := minf(float(WorldLayout.line_closest(edge, p)[0]) - r - 0.6, 5.0)
			for tr: Dictionary in t.trees + t.ricks:
				free = minf(free, tr.pos.distance_to(p) - r - (3.0 if tr.has("size") and tr.size is Vector2 else 1.0))
			for b: Dictionary in t.blocks:
				free = minf(free, TownPlan._near_box(b, p) - r)
			for o: Dictionary in out:
				free = minf(free, o.pos.distance_to(p) - r * 2.0 - float(o.reach))
			if t.box.grow(-3.0).has_point(p) and not g.clear(p, r + maxf(free, 0.0)):
				free = 0.0
			out.append({"kind": kind, "pos": p, "reach": maxf(free, 0.0), "facing": rng.randf() * TAU})
			g.add_disc(p, r, TownGround.THING)
			want -= 1
	return _thinned(out, t)

const BEASTS_TOGETHER := 34      # within 50 metres of any one of them
## Not so many in one place that they weigh, and none in a wall or on a street: the hens give way first.
static func _thinned(all_: Array, t: Dictionary) -> Array:
	var out: Array = []
	var near: Array[int] = []
	for a: Dictionary in all_.filter(func(q): return q.kind != "hen") + all_.filter(func(q): return q.kind == "hen"):
		if t.blocks.any(func(b): return b.pos.distance_squared_to(a.pos) < 900.0 and TownPlan._near_box(b, a.pos) < 0.35) \
				or t.ways.any(func(w): return float(WorldLayout.line_closest(w.pts, a.pos)[0]) < float(w.half)):
			continue
		var by: Array[int] = []
		for i in out.size():
			if out[i].pos.distance_squared_to(a.pos) < 2500.0:
				by.append(i)
		if by.size() >= BEASTS_TOGETHER or by.any(func(i): return near[i] >= BEASTS_TOGETHER):
			continue
		for i in by:
			near[i] += 1
		near.append(by.size())
		out.append(a)
	return out

static func _pairs(meets: Array) -> Array:
	var out: Array = []
	for m: Array in meets:
		out.append(m.duplicate())
	return out

const WOMEN := ["washer", "shopper", "sweeper", "water"]
const MEN := ["smith", "gatekeeper", "watchman", "woodcutter", "carrier"]
static func _choose(people: Array, used: Dictionary, trade: String, hobbit: bool, rng: RandomNumberGenerator) -> Dictionary:
	var best := -1
	var least := INF
	for i in people.size():
		var p: Dictionary = people[i]
		var score := float(used.get(i, 0)) * 2.0 + rng.randf()
		if (p.get("kind", "") in ["hobbit", "shire"]) != hobbit:
			score += 100.0
		if trade in WOMEN and not p.get("female", false) or trade in MEN and p.get("female", false):
			score += 1.5 if trade in WOMEN else 20.0
		if score < least:
			least = score
			best = i
	used[best] = int(used.get(best, 0)) + 1
	return people[best]

static func _choose_home(homes: Array, lodgers: Dictionary, near: Vector2, hobbit: bool) -> Dictionary:
	var best := 0
	var least := INF
	for i in homes.size():
		var d: float = (homes[i].door as Vector2).distance_to(near) + int(lodgers.get(i, 0)) * 90.0
		if bool(homes[i].hobbit) != hobbit:
			d += 160.0
		if d < least:
			least = d
			best = i
	lodgers[best] = int(lodgers.get(best, 0)) + 1
	return homes[best]

## A trade's working day: [{from, stops}]. Empty if the town has no place for it.
static func _trade(trade: String, i: int, t: Dictionary, s: Dictionary, free: Dictionary, rng: RandomNumberGenerator) -> Array:
	var start := rng.randf_range(7.0, 8.4)
	var stops: Array = []
	match trade:
		"smith":
			if s.anvils.is_empty():
				return []
			var a: Dictionary = s.anvils[0]
			var k: float = t.scale
			var stand := _off(a.pos, a.facing, 0.0, -0.62 * k)
			stops = [_stop("hammer", stand, a.facing, 34.0)]
			if a.forge != Vector2.INF:
				stops.append(_stop("rake", _off(a.forge, a.facing, 0.0, -1.0 * k), a.facing, 10.0))
		"seller":
			if i >= s.stalls.size():
				return []
			stops = [_stop("wares", s.stalls[i].sell, s.stalls[i].facing, 60.0)]
			start = rng.randf_range(6.8, 7.6)
		"shopper", "carrier":
			if s.stalls.is_empty():
				return []
			var a: Dictionary = s.stalls[i % s.stalls.size()]
			var b: Dictionary = s.stalls[(i * 2 + 1) % s.stalls.size()]
			if trade == "shopper":
				stops = [_stop("browse", a.buy[i % 2], a.facing + PI, rng.randf_range(16.0, 30.0), "carry_basket")]
				if b != a:
					stops.append(_stop("browse", b.buy[(i + 1) % 2], b.facing + PI, rng.randf_range(14.0, 24.0), "carry_basket"))
				stops.append({"home": true, "secs": rng.randf_range(12.0, 40.0), "by": "carry_basket"})
				start = rng.randf_range(8.0, 10.5)
			else:
				if t.barns.is_empty():
					return []
				var barn: Dictionary = t.barns[i % t.barns.size()]
				var at := _off(barn.pos, barn.facing, 0.6 * (i % 3) - 0.6, float(barn.size.y) * 0.5 + 1.1)
				stops = [_stop("browse", at, float(barn.facing) + PI, 9.0), _stop("talk", _off(a.sell, a.facing, [1.0, -1.0, 1.75, -1.75][i % 4], -0.7), a.facing + PI * 0.75, 10.0, "carry_sack")]
				if not t.inn.is_empty() and i % 2 == 1:
					stops[1] = inside(t.inn, 14.0, "carry_sack")
		"water":
			if s.wells.is_empty():
				return []
			var w: Dictionary = s.wells[i % s.wells.size()]
			stops = [_stop("draw_water", w.pos, w.facing, rng.randf_range(12.0, 18.0)), {"home": true, "secs": rng.randf_range(10.0, 30.0), "by": "carry_pails"}]
		"woodcutter":
			if i >= s.blocks.size():
				return []
			var b: Dictionary = s.blocks[i]
			stops = [_stop("chop", b.pos, b.facing, rng.randf_range(40.0, 70.0), "carry_tool")]
			if i % 2 == 0:
				stops.append({"home": true, "secs": 9.0, "by": "carry_sack"})
		"washer":
			if i >= s.tubs.size():
				return []
			var b: Dictionary = s.tubs[i]
			stops = [_stop("wash", b.pos, b.facing, rng.randf_range(30.0, 50.0))]
			if b.line != Vector2.INF:
				stops.append(_stop("pick", b.line, b.line_facing, 15.0, "carry_basket"))
		"sweeper":
			var h: Dictionary = s.steps[(i * 3) % s.steps.size()]
			stops = [_stop("sweep", _off(h.door, h.facing, 1.0, 1.5), float(h.facing) + 0.5, rng.randf_range(20.0, 34.0)),
				_stop("sweep", _off(h.door, h.facing, -0.9, 1.9), float(h.facing) - 0.6, rng.randf_range(18.0, 30.0)),
				{"home": true, "secs": rng.randf_range(15.0, 60.0), "by": ""}]
		"gardener":
			if t.beds.is_empty():
				return []
			var near: Array = t.beds.duplicate()
			near.sort_custom(func(a, b): return a.pos.distance_to(t.green) < b.pos.distance_to(t.green))
			var first: Dictionary = near[mini(i * maxi(1, near.size() / int(t.trades.gardener)), near.size() - 1)]
			near.sort_custom(func(a, b): return a.pos.distance_to(first.pos) < b.pos.distance_to(first.pos))
			var moves: Array = [["hoe", "weed", "rake"], ["weed", "hoe", "weed"], ["rake", "hoe", "weed"]][i % 3]
			for j in mini(3, near.size()):
				var b: Dictionary = near[j]
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				var far := 0.95 if moves[j] != "weed" else 0.8
				stops.append(_stop(moves[j], _off(b.pos, b.facing, side * far, rng.randf_range(-0.3, 0.3) * float(b.size.y)), float(b.facing) - side * PI * 0.5, rng.randf_range(24.0, 48.0), "carry_tool" if j == 0 else ""))
		"picker":
			var fruit: Array = t.trees.filter(func(q): return q.kind == "fruit")
			if fruit.size() < 3:
				return []
			fruit.sort_custom(func(a, b): return a.pos.distance_to(t.green) < b.pos.distance_to(t.green))
			var first: Dictionary = fruit[mini(6 + i * 14, fruit.size() - 1)]
			fruit.sort_custom(func(a, b): return a.pos.distance_to(first.pos) < b.pos.distance_to(first.pos))
			for j in 3:
				var p: Vector2 = fruit[j].pos + Vector2.from_angle(rng.randf() * TAU) * 1.35
				stops.append(_stop("pick", p, _to(p, fruit[j].pos), rng.randf_range(25.0, 45.0), "carry_basket"))
		"gatekeeper":
			if t.gates.is_empty():
				return []
			var gate: Dictionary = t.gates[i % t.gates.size()]
			var early: bool = i < t.gates.size()
			return [{"from": 5.6 if early else 13.8, "stops": [_stop("watch", gate.pos, gate.facing, 60.0)], "until": 14.0 if early else 22.4, "whole": true}]
		"watchman":
			var pts: PackedVector2Array = t.ways[0].pts
			for j in 6:
				var p := pts[int((pts.size() - 1) * (0.12 + 0.76 * (j if j < 4 else 6 - j) / 3.0))]
				stops.append(_stop("watch", p + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), rng.randf() * TAU, 9.0, "carry_light"))
			if i % 2 == 1:
				stops.reverse()
			return [{"from": 19.2 if i % 2 == 0 else 0.4, "stops": stops, "until": 0.6 if i % 2 == 0 else 5.4, "whole": true}]
		"fisher":
			if i >= s.fish.size():
				return []
			var f: Dictionary = s.fish[i * s.fish.size() / int(t.trades.fisher)]
			s.things.append({"kind": "stool", "pos": f.pos, "facing": f.facing, "scale": t.scale})
			stops = [_stop("sit_fish", f.pos, f.facing, 60.0, "", SEAT_TOP * float(t.scale))]
			start = 6.4
		"old":
			var seat := _take(free.seats_day, t.green, func(q): return not q.table or i % 3 == 2)
			if seat.is_empty():
				return []
			for when: String in ["seats_noon", "seats_eve"]:
				free[when] = free[when].filter(func(q): return q.pos != seat.pos)
			stops = [_stop(["sit_pipe", "sit", "sit_talk"][i % 3], seat.pos, seat.facing, 60.0, "", seat.seat)]
			start = rng.randf_range(8.5, 9.6)
		"stroller", "piper":
			var m: Array = free.meets_day[(i * 3) % free.meets_day.size()]
			var from: Vector2 = m[0].pos
			var ways: Array = t.ways.duplicate()
			ways.sort_custom(func(a, b): return _way_near(a, from).distance_to(from) < _way_near(b, from).distance_to(from))
			for j in 3:
				var w: Dictionary = ways[(i + j) % mini(5, ways.size())]
				var around := _around(w, from, 120.0)
				var p: Vector2 = around[rng.randi() % around.size()]
				stops.append(_stop("folded" if j != 1 else "listen", p + Vector2(rng.randf_range(-1.4, 1.4), rng.randf_range(-1.4, 1.4)), rng.randf() * TAU, rng.randf_range(4.0, 12.0)))
		"passer":
			stops = _passing(i, t, rng)
			if stops.is_empty():
				return []
	return [{"from": start, "stops": stops}]

## Those on an errand from one end of the town to the other: always on the main street, seldom still,
## so that it is never empty by day. Half of them set out from the far end.
const IN_TOWN := 230.0        # metres from the green
const IN_BOX := 45.0          # metres in from the edge of the ground the town is laid on
static func _passing(i: int, t: Dictionary, rng: RandomNumberGenerator) -> Array:
	var way := main_street(t)
	var pts: PackedVector2Array = way.pts
	if pts.size() < 12:
		return []
	var stops: Array = []
	var by: String = ["", "carry_basket", "", "carry_sack", "", "carry_tool", ""][i % 7]
	for part: float in [rng.randf_range(0.1, 0.24), rng.randf_range(0.42, 0.58), rng.randf_range(0.76, 0.9)]:
		var k := clampi(int(part * (pts.size() - 1)), 1, pts.size() - 2)
		var along := (pts[k + 1] - pts[k - 1]).normalized()
		var side := (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.55, 0.85)
		var p := pts[k] + along.orthogonal() * side * float(way.half)
		stops.append(_stop("listen" if i % 2 == 0 else "folded", p, _to(p, pts[k]), rng.randf_range(4.0, 11.0), by))
	if i % 2 == 1:
		stops.reverse()
	return stops

## The street that most pass along: that with the most of its length in the town itself, with a
## point every three metres or so, whatever it is drawn with.
static func main_street(t: Dictionary) -> Dictionary:
	var best := {"pts": PackedVector2Array(), "half": 1.0}
	for w: Dictionary in t.ways:
		var pts := PackedVector2Array()
		for k in range(1, w.pts.size()):
			var a: Vector2 = w.pts[k - 1]
			var b: Vector2 = w.pts[k]
			var n := maxi(1, int(a.distance_to(b) / 3.0))
			for j in n:
				var p := a.lerp(b, float(j) / n)
				if p.distance_to(t.green) < IN_TOWN and (t.box as Rect2).grow(-IN_BOX).has_point(p):
					pts.append(p)
		if pts.size() > best.pts.size():
			best = {"pts": pts, "half": w.half}
	return best

static func _take(list: Array, near: Vector2, fits: Callable) -> Dictionary:
	var best := -1
	for i in list.size():
		if fits.call(list[i]) and (best < 0 or list[i].pos.distance_to(near) < list[best].pos.distance_to(near)):
			best = i
	return list.pop_at(best) if best >= 0 else {}

## A place in a talk: the ring that has begun to fill, or the next one near.
static func _join(meets: Array, near: Vector2) -> Dictionary:
	var best := -1
	var least := INF
	for i in meets.size():
		if meets[i].is_empty():
			continue
		var d: float = meets[i][0].pos.distance_to(near) - (150.0 if meets[i].size() == 2 else 0.0) + (60.0 if meets[i].size() == 1 else 0.0)
		if d < least:
			least = d
			best = i
	return meets[best].pop_back() if best >= 0 else {}

static func _talk_stops(p: Dictionary, nth: int) -> Array:
	var a := _stop("talk", p.pos, p.facing, 13.0)
	var b := _stop("listen", p.pos, p.facing, 13.0)
	var c := _stop("folded", p.pos, p.facing, 13.0)
	return [[a, b, c], [c, a, b], [b, c, a]][nth % 3]

## A whole day round the work: out of the door in the morning, a bite at noon, the evening, home.
static func _day(trade: String, i: int, work: Array, home: Dictionary, t: Dictionary, g: TownGround, free: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var slots: Array = []
	var bed := func(from: float) -> Dictionary: return {"from": from, "stops": [inside(home, 3600.0)]}
	if work[0].get("whole", false):
		slots = [work[0], bed.call(float(work[0].until))]
	else:
		var from: float = work[0].from
		slots.append(work[0])
		work[0]["work"] = true
		var noon := rng.randf_range(11.8, 12.6)
		var back := noon + rng.randf_range(0.9, 1.4)
		var here: Vector2 = work[0].stops[0].pos
		var pick := rng.randf()
		if trade == "seller":
			pass                 # eats behind the stall
		elif pick < 0.45:
			var m := _join(free.meets_noon, here)
			slots.append({"from": noon, "stops": _talk_stops(m, i)} if not m.is_empty() else bed.call(noon))
			slots.append({"from": back, "stops": work[0].stops.duplicate(true)})
		elif pick < 0.8:
			var seat := _take(free.seats_noon, here, func(q): return q.pos.distance_to(here) < 140.0)
			free.seats_day = free.seats_day.filter(func(q): return seat.is_empty() or q.pos != seat.pos)
			slots.append({"from": noon, "stops": [_stop("sit_drink" if seat.table else "sit_talk", seat.pos, seat.facing, 60.0, "", seat.seat)]} if not seat.is_empty() else bed.call(noon))
			slots.append({"from": back, "stops": work[0].stops.duplicate(true)})
		else:
			slots.append(bed.call(noon))
			slots.append({"from": back, "stops": work[0].stops.duplicate(true)})
		var done := rng.randf_range(16.0, 17.4)      # (it is dark by seven in the story's autumn)
		var late := rng.randf_range(18.6, 19.9)
		var eve := rng.randf()
		if trade == "piper" and not t.inn.is_empty():
			slots.append({"from": 16.4, "stops": [_stop("pipe", _off(t.inn.door, t.inn.facing, 3.0, 2.4), t.inn.facing, 40.0), _stop("sing", _off(t.inn.door, t.inn.facing, 3.0, 2.4), t.inn.facing, 16.0)]})
			late = 21.0
		elif trade == "piper":
			slots.append({"from": 16.4, "stops": [_stop("pipe", t.green + Vector2(2.6, 1.6), _to(t.green, t.green + Vector2(1, 1)), 60.0)]})
		elif eve < 0.32 and not t.inn.is_empty():
			slots.append({"from": done, "stops": [inside(t.inn, 3600.0)], "inn": true})
			late = rng.randf_range(20.6, 23.2)
		elif eve < 0.62:
			var seat := _take(free.seats_eve, t.inn.door if not t.inn.is_empty() else t.green, func(q): return q.pos.distance_to(home.door) < 260.0)
			free.seats_day = free.seats_day.filter(func(q): return seat.is_empty() or q.pos != seat.pos)
			if not seat.is_empty():
				slots.append({"from": done, "stops": [_stop("sit_drink" if seat.table else ("sit_pipe" if i % 2 == 0 else "sit_talk"), seat.pos, seat.facing, 60.0, "", seat.seat)]})
		elif eve < 0.9:
			var m := _join(free.meets_eve, home.door)
			if not m.is_empty():
				slots.append({"from": done, "stops": _talk_stops(m, i)})
			late = minf(late, 19.4)
		else:
			late = done
		slots.append(bed.call(late))
		if from > 7.6 and rng.randf() < 0.4:        # first thing: the step swept, before the day's work
			slots.push_front({"from": from - rng.randf_range(0.7, 1.3), "stops": [_stop("sweep", _off(home.door, home.facing, 0.9, 1.5), float(home.facing) + 0.4, 40.0)]})
	return _lay_ways(trade, slots, home, g)

## Fills in the stops at home, drops what cannot be reached, and lays every walk of the day.
static func _lay_ways(trade: String, slots: Array, home: Dictionary, g: TownGround) -> Dictionary:
	var door := inside(home, 1.0)
	var kept: Array = []
	for s: Dictionary in slots:
		var stops: Array = []
		for q: Dictionary in s.stops:
			var one := q
			if q.has("home"):
				one = inside(home, q.secs, q.by)
			if one.do == "inside" and one.pos == door.pos or not _walk(g, door, one).is_empty():
				stops.append(one)
		if stops.is_empty() or stops.all(func(q): return q.do == "inside") and not s.stops.all(func(q): return q.has("home") or q.do == "inside"):
			if s.get("whole", false) or s.get("work", false) or s == slots[0] and slots.size() < 3:      # (no way to the day's work: someone else's job)
				return {}
			continue
		kept.append({"from": fposmod(float(s.from), 24.0), "stops": stops, "inn": s.get("inn", false)})
	if kept.size() < 2:
		return {}
	kept.sort_custom(func(a, b): return a.from < b.from)
	for k in kept.size():
		var s: Dictionary = kept[k]
		for i in s.stops.size():
			s.stops[i]["way"] = _walk(g, s.stops[i], s.stops[(i + 1) % s.stops.size()])
		var enter: Array = []
		for q: Dictionary in kept[(k - 1 + kept.size()) % kept.size()].stops:
			enter.append(_walk(g, q, s.stops[0]))
		s["enter"] = enter
	return {"trade": trade, "slots": kept}

## The walk from one stop to another, over the doorsteps at either end. Empty if there is none; a
## single point if they are the same place.
static func _walk(g: TownGround, a: Dictionary, b: Dictionary) -> PackedVector2Array:
	if (a.pos as Vector2).distance_to(b.pos) < 0.05:
		return PackedVector2Array([b.pos])
	var mid := g.way(a.get("step", a.pos), b.get("step", b.pos))
	if mid.is_empty():
		return mid
	if a.has("step"):
		mid.insert(0, a.pos)
	if b.has("step"):
		mid.append(b.pos)
	return mid

# ---- reading a day ------------------------------------------------------------------------------

## Which slot of a person's day holds at this hour.
static func slot_at(one: Dictionary, hour: float) -> int:
	var out: int = one.slots.size() - 1       # before the first, the last of the day before
	for i in one.slots.size():
		if hour >= float(one.slots[i].from):
			out = i
	return out

## Whether someone is out of doors in this slot at all.
static func is_out(slot: Dictionary) -> bool:
	return slot.stops.any(func(s): return s.do != "inside")
