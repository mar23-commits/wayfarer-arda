## The plan of Bree, built from Marcus's town plan (docs/town_plans/bree.md, core/bree_sketch.gd):
## some hundred and twenty stone houses of the Big Folk in rows along the Road, Hill Street, Upper
## Lane and the lanes between them, most of them uphill of the Road; the Pony at the bend; behind
## the houses their plots, with walls, sheds, beds and a fruit tree or two; orchards and paddocks
## inside the hedge; hobbit-holes higher up the slope (ShirePlan.holes).
## Deterministic and node-free, so the tests can check it.
class_name TownPlan
extends RefCounted

const WAY_CLEAR := 0.6            # metres a building keeps off the edge of a street
const HOUSE_GAP := 1.6            # and off the next house, so there is a way through to the yard
const WIDEST := 14.5
const WING := Vector2(11.0, 27.0) # the Pony's two wings, running back into the hill
static var _houses: Array = []
static var _works: Array = []
static var _plots: Array = []

## Each house: {pos: Vector2 (centre), size: Vector2 (width along the front, depth), facing: float
## (radians, the way the front looks), storeys: int, roof: "thatch"|"slate", kind: "house"|"inn"|
## "lodge", id: the plan's number or ""}. The inn comes first. The list is made once: do not change it.
static func houses(_hm: HeightMap = null) -> Array:
	if not _houses.is_empty():
		return _houses
	var out: Array = [inn()]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3018
	for b: Array in BreeSketch.BUILDINGS:
		if not b[0] in ["stone_house", "lodge"]:
			continue
		var h := {"pos": WorldLayout.BREE + (b[2] as Vector2), "size": b[3], "facing": float(b[4]), "kind": "lodge" if b[0] == "lodge" else "house", "id": b[1]}
		var on_road := WorldLayout.road_distance(h.pos) < 22.0
		h["storeys"] = 1 if h.kind == "lodge" else (2 if rng.randf() < (0.85 if on_road else 0.65) else 1)
		h["roof"] = "thatch" if h.kind == "lodge" or rng.randf() < (0.2 if on_road else 0.34) else "slate"
		if _settle(h, out):
			out.append(h)
	_infill(out, rng)
	# A row of houses, not a scatter: each is as broad as its place in the row allows.
	for h: Dictionary in out:
		if h.kind != "house" or h.id == "5":
			continue
		var narrow: Vector2 = h.size
		for more: float in [4.0, 3.0, 2.0, 1.0]:
			h.size = Vector2(minf(narrow.x + more, WIDEST), narrow.y)
			if h.size.x > narrow.x and _off_ways(h) and not touches(h, out, HOUSE_GAP):
				break
			h.size = narrow
	_houses = out
	return out

const HOUSES := 125               # stone houses, as the plan has (the books: about a hundred)
static var _more_plots: Array = []
## Where the plan's rows cross a lane or each other a house has no room. As many are put back in the
## gaps along the same streets, uphill side first, each with its plot behind it.
static func _infill(out: Array, rng: RandomNumberGenerator) -> void:
	var ways: Array = [[TownsfolkPlan.town_road(), WorldLayout.ROAD_WIDTH * 0.5]]
	for id: String in ["R5", "R6", "R7", "R11"]:
		for s: Dictionary in WorldLayout.streets():
			if s.id == id:
				ways.append([s.pts, s.half])
	var taken := out.duplicate()
	for p: Dictionary in _sketch_plots():
		if out.any(func(h): return _near_box(p, h.pos) < 0.5):
			taken.append(p)
	for wing: Dictionary in wings():
		taken.append(wing)
	for way: Array in ways:
		var pts: PackedVector2Array = way[0]
		for i in pts.size() - 1:
			var n := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 3.0))
			for k in n:
				var q := pts[i].lerp(pts[i + 1], float(k) / n)
				var dir := (pts[i + 1] - pts[i]).normalized()
				var up := Vector2(-dir.y, dir.x)
				if up.dot(WorldLayout.HILL_TOP - q) < 0.0:
					up = -up
				for side: Vector2 in [up, -up]:
					if out.size() > HOUSES:
						return
					var size := Vector2(rng.randf_range(9.0, 12.0), rng.randf_range(6.4, 7.6))
					var back: float = float(way[1]) + 4.2 + size.y * 0.5
					var h := {"pos": q + side * back, "size": size, "facing": atan2(-side.x, -side.y), "kind": "house", "id": "", "storeys": 2 if rng.randf() < 0.6 else 1, "roof": "thatch" if rng.randf() < 0.3 else "slate"}
					var plot := {"pos": q + side * (float(way[1]) + 1.5 + 12.0), "size": Vector2(size.x + 5.0, 24.0), "facing": h.facing}
					if in_yard(h.pos) or in_yard(plot.pos) or not _off_ways(h) or not _fits_inside(h) or not _off_holes(plot) or touches(h, taken, HOUSE_GAP + 1.0):
						continue
					var gate_near := minf(q.distance_to(WorldLayout.west_gate()), q.distance_to(WorldLayout.south_gate()))
					if gate_near < 34.0 or (inn().pos as Vector2).distance_to(h.pos) < 48.0:
						continue
					out.append(h)
					taken.append(h)
					_more_plots.append(plot)

## Moves a house back from the street until it stands clear of every way and every other house
## (the plan's lanes meet at corners the rows run through); false if there is no room for it.
static func _settle(h: Dictionary, others: Array) -> bool:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var from: Vector2 = h.pos
	for back in 13:
		h.pos = from - fwd * back * 0.5
		if _off_ways(h) and _fits_inside(h) and not touches(h, others, HOUSE_GAP) and _off_holes(h):
			return true
	return false

static func _off_ways(h: Dictionary) -> bool:
	for p: Vector2 in _rim(h):
		if WorldLayout.street_distance(p, 8.0) < WAY_CLEAR or WorldLayout.road_distance(p) < WorldLayout.ROAD_WIDTH * 0.5 + 1.0:
			return false
	return true

static func _off_holes(h: Dictionary) -> bool:
	for d: Vector2 in BreeSketch.HOLES:
		if (h.pos as Vector2).distance_to(WorldLayout.BREE + d) < 9.0 + (h.size as Vector2).length() * 0.5:
			return false
	return true

## A building's corners and the points half way between them.
static func _rim(h: Dictionary) -> PackedVector2Array:
	var c := corners(h)
	var out := PackedVector2Array()
	for i in 4:
		out.append(c[i])
		out.append(c[i].lerp(c[(i + 1) % 4], 0.5))
	return out

## The Prancing Pony, on the Road at the bend, its wings running back into the rising ground.
static func inn() -> Dictionary:
	for b: Array in BreeSketch.BUILDINGS:
		if b[0] == "inn" and b[1] == "1":
			return {"pos": WorldLayout.BREE + (b[2] as Vector2), "size": b[3], "facing": float(b[4]), "storeys": 3, "roof": "slate", "kind": "inn", "id": "1"}
	return {}

## The inn's two wings as house-like dicts, for keeping things clear of them.
static func wings() -> Array:
	var i := inn()
	var fwd := Vector2(sin(i.facing), cos(i.facing))
	var right := Vector2(fwd.y, -fwd.x)
	var out: Array = []
	for side: float in [-1.0, 1.0]:
		out.append({"pos": i.pos - fwd * (float(i.size.y) + WING.y) * 0.5 + right * side * (float(i.size.x) - WING.x) * 0.5, "size": WING, "facing": i.facing, "kind": "wing"})
	return out

## Everything that is not a dwelling: the smithy, the Pony's stables, barns, and a shed or byre
## behind most houses. {pos, size, facing, kind, id, roof}.
static func works(_hm: HeightMap = null) -> Array:
	if not _works.is_empty():
		return _works
	var out: Array = []
	var solid: Array = houses() + wings()
	for b: Array in BreeSketch.BUILDINGS:
		if not b[0] in ["smithy", "stable", "barn", "shed"]:
			continue
		var w := {"pos": WorldLayout.BREE + (b[2] as Vector2), "size": b[3], "facing": float(b[4]), "kind": b[0], "id": b[1], "roof": "slate" if b[0] in ["smithy", "stable"] else "thatch", "storeys": 1}
		if b[0] == "shed":
			continue   # sheds stand in the plots, below
		if _settle_near(w, solid + out):
			out.append(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1420
	for p: Dictionary in plots():
		if rng.randf() < 0.18:
			continue
		# In a back corner of the plot, its door to the yard: a shed, or a byre where there is room.
		var fwd := Vector2(sin(p.facing), cos(p.facing))
		var right := Vector2(fwd.y, -fwd.x)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		for size: Vector2 in ([Vector2(7.0, 4.4), Vector2(4.4, 3.4)] if rng.randf() < 0.45 else [Vector2(4.4, 3.4), Vector2(3.2, 2.6)]):
			var at: Vector2 = p.pos - fwd * (float(p.size.y) * 0.5 - size.y * 0.5 - 0.9) + right * side * (float(p.size.x) * 0.5 - size.x * 0.5 - 0.9)
			var w := {"pos": at, "size": size, "facing": float(p.facing), "kind": "byre" if size.x > 6.0 else "shed", "id": "", "roof": "thatch" if rng.randf() < 0.6 else "slate", "storeys": 1}
			if _off_ways(w) and _fits_inside(w) and _off_holes(w) and not touches(w, solid + out, 0.8):
				out.append(w)
				break
	_works = out
	return out

static func _settle_near(w: Dictionary, others: Array) -> bool:
	var from: Vector2 = w.pos
	for ring in 10:
		for k in maxi(1, ring * 6):
			w.pos = from + Vector2.from_angle(TAU * k / maxi(1, ring * 6)) * ring * 1.5
			if _off_ways(w) and _fits_inside(w) and not touches(w, others, 0.5):
				return true
	return false

## Every building of Bree, with Brannock's stable.
static func buildings(hm: HeightMap) -> Array:
	return houses() + wings() + works() + [brannock_stable(hm)]

static var _brannock := {}
## Brannock's stable: a shed open to the lane, on a free plot between the Pony and the South-gate.
static func brannock_stable(hm: HeightMap) -> Dictionary:
	if _brannock.is_empty():
		_brannock = free_spot(hm, (inn().pos as Vector2).lerp(WorldLayout.south_gate(), 0.45), Vector2(6.0, 4.0), houses() + wings() + works())
	return _brannock

## The plots behind the houses, as the plan has them, each with a house on it: {pos, size, facing}.
static func plots() -> Array:
	if _plots.is_empty():
		var built := houses()
		_plots = (_sketch_plots() + _more_plots).filter(func(p): return built.any(func(h): return _near_box(p, h.pos) < 1.5))
	return _plots

static func _sketch_plots() -> Array:
	var out: Array = []
	for p: Array in BreeSketch.PLOTS:
		out.append({"pos": WorldLayout.BREE + (p[0] as Vector2), "size": p[1], "facing": float(p[2])})
	return out

## The plan's areas of one kind, in the world: orchards, garths ("pasture"), the green, the yard.
static func areas(kind: String, inside_only := true) -> Array:
	var out: Array = []
	for a: Array in BreeSketch.AREAS:
		if a[0] != kind:
			continue
		var pts := PackedVector2Array()
		var mid := Vector2.ZERO
		for p: Vector2 in a[1]:
			pts.append(WorldLayout.BREE + p)
			mid += (WorldLayout.BREE + p) / float(a[1].size())
		if not inside_only or WorldLayout.is_inside_town(mid):
			out.append(pts)
	return out

static var _crofts: Array = []
## The crofts: strips of the townsfolk's own ground behind their plots, as long as there is room:
## {pos, size, facing, of: the plot's number}.
static func crofts(hm: HeightMap) -> Array:
	if not _crofts.is_empty():
		return _crofts
	var out: Array = []
	var solid := buildings(hm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in plots().size():
		var p: Dictionary = plots()[i]
		var fwd := Vector2(sin(p.facing), cos(p.facing))
		var right := Vector2(fwd.y, -fwd.x)
		var long := rng.randf_range(24.0, 44.0)
		while long >= 12.0:
			var c := {"pos": p.pos - fwd * (float(p.size.y) + long) * 0.5, "size": Vector2(p.size.x, long), "facing": p.facing, "of": i}
			var clear := not touches(c, out, -0.6) and not touches(c, plots().slice(0, i) + plots().slice(i + 1), -0.6) and not touches(c, solid, 0.0)
			for j in 6:
				for side: float in [-0.5, 0.0, 0.5]:
					var q: Vector2 = c.pos + fwd * (j / 5.0 - 0.5) * long + right * side * float(p.size.x)
					clear = clear and WorldLayout.town_ellipse(q) < 0.9 and WorldLayout.street_distance(q, 6.0) > 3.0 and WorldLayout.road_distance(q) > 9.0 and _off_holes({"pos": q, "size": Vector2.ZERO}) and not in_yard(q)
			if clear:
				out.append(c)
				break
			long -= 4.0
	_crofts = out
	return out

const FENCE_STEP := 2.4
static var _fences: Array = []
## The walls and fences of the town: [from, to, kind] for each short length, kind "stone" (a dry
## stone wall round a plot) also round the garths) or "rails" (a post-and-rail fence round an orchard). Plots
## are walled at the back and sides and, to one side of the house, along the street; the other
## side is left open for the way in. Nothing crosses a street, a building or another wall.
static func fences(hm: HeightMap) -> Array:
	if not _fences.is_empty():
		return _fences
	var solid := buildings(hm)
	var runs: Array = []
	var k := 0
	for p: Dictionary in plots():
		runs.append_array(plot_runs(p, "rails" if k % 4 == 3 else "stone", k))
		k += 1
	# Behind each plot its croft: a long narrow walled strip running back, with a gap to go through.
	for c: Dictionary in crofts(hm):
		var q := corners(c)     # back left, back right, front right, front left
		var kind := "stone" if int(c.of) % 3 != 1 else "rails"
		runs.append([PackedVector2Array([q[3], q[0], q[0].lerp(q[1], 0.35)]), kind, int(c.of)])
		runs.append([PackedVector2Array([q[0].lerp(q[1], 0.65), q[1], q[2]]), kind, int(c.of)])
	for kind: String in ["orchard", "pasture", "garden"]:
		for a: PackedVector2Array in areas(kind):
			var ring := a.duplicate()
			ring.append(a[0])
			runs.append([ring, "stone" if kind == "pasture" else "rails", -1])
	_fences = lay_fences(runs, plots(), func(a: Vector2, b: Vector2) -> bool:
		var m := (a + b) * 0.5
		if WorldLayout.town_ellipse(m) > 0.94 or WorldLayout.road_distance(m) < WorldLayout.ROAD_WIDTH * 0.5 + 1.6:
			return false
		if minf(minf(WorldLayout.street_distance(a, 4.0), WorldLayout.street_distance(b, 4.0)), WorldLayout.street_distance(m, 4.0)) < 0.5:
			return false
		if solid.any(func(h): return h.pos.distance_squared_to(m) < 1600.0 and (_near_box(h, m) < 0.9 or _near_box(h, a) < 0.35 or _near_box(h, b) < 0.35)):
			return false
		return _off_holes({"pos": m, "size": Vector2.ZERO}) and not in_yard(m))
	return _fences

## The lines a plot is fenced along: its back and sides, and half its front, for lay_fences.
static func plot_runs(p: Dictionary, kind: String, own: int) -> Array:
	var c := corners(p)     # back left, back right, front right, front left
	return [[PackedVector2Array([c[3], c[0], c[1], c[2]]), kind, own],
		[PackedVector2Array([c[2].lerp(c[3], 0.5), c[2] if own % 2 == 0 else c[3]]), kind, own]]

## Cuts lines ([points, kind, the plot it is round or -1]) into lengths of wall or fence, leaving out
## those where `free` (from, to) says something stands, in another plot, or beside another's wall.
static func lay_fences(runs: Array, plots_: Array, free: Callable) -> Array:
	var out: Array = []
	var cells := {}       # Vector2i of 4 m -> middles of the lengths already standing there
	for r: Array in runs:
		var line: PackedVector2Array = r[0]
		for i in line.size() - 1:
			var n := maxi(1, int(round(line[i].distance_to(line[i + 1]) / FENCE_STEP)))
			for j in n:
				var a := line[i].lerp(line[i + 1], float(j) / n)
				var b := line[i].lerp(line[i + 1], float(j + 1) / n)
				var m := (a + b) * 0.5
				if _in_other_plot(m, r[2], plots_) or not free.call(a, b):
					continue
				var cell := Vector2i(floori(m.x / 4.0), floori(m.y / 4.0))
				var near := false
				for cy in range(-1, 2):
					for cx in range(-1, 2):
						for q: Array in cells.get(cell + Vector2i(cx, cy), []):
							if q[1] != r[2] and (q[0] as Vector2).distance_to(m) < 1.5:
								near = true
				if near:
					continue
				if not cells.has(cell):
					cells[cell] = []
				cells[cell].append([m, r[2]])
				out.append([a, b, r[1]])
	return out

## Metres from p to a building's walls (0 inside it).
static func _near_box(h: Dictionary, p: Vector2) -> float:
	var q := (p - (h.pos as Vector2)).rotated(float(h.facing)).abs() - (h.size as Vector2) * 0.5
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()

static func _in_other_plot(p: Vector2, own: int, plots_: Array) -> bool:
	for i in plots_.size():
		if i != own and p.distance_squared_to(plots_[i].pos) < 2500.0:
			var o: Dictionary = plots_[i]
			var q := (p - (o.pos as Vector2)).rotated(float(o.facing)).abs() - (o.size as Vector2) * 0.5
			if q.x < -1.0 and q.y < -1.0:
				return true
	return false

## The Pony's yard and the green are open ground.
static func in_yard(p: Vector2) -> bool:
	for kind: String in ["yard", "green"]:
		for a: PackedVector2Array in areas(kind):
			if Geometry2D.is_point_in_polygon(p, a):
				return true
	return false

## The well on the green, as the plan has it.
static func well() -> Vector2:
	for b: Array in BreeSketch.BUILDINGS:
		if b[0] == "well":
			return WorldLayout.BREE + (b[2] as Vector2)
	return Vector2.INF

static var _trees: Array = []
## Trees inside the hedge: {pos, size (metres tall), kind: "fruit"|"great"}: rows in the orchards,
## one or two behind most houses, and the great tree on the green. Clear of ways, walls and buildings.
static func trees(hm: HeightMap) -> Array:
	if not _trees.is_empty():
		return _trees
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var solid := buildings(hm)
	var free := func(p: Vector2, room: float) -> bool:
		if WorldLayout.town_ellipse(p) > 0.93 or WorldLayout.road_distance(p) < 7.0 or WorldLayout.street_distance(p, 8.0) < 2.4 or not _off_holes({"pos": p, "size": Vector2.ZERO}):
			return false
		return not solid.any(func(h): return h.pos.distance_squared_to(p) < 1600.0 and _near_box(h, p) < room) and not out.any(func(t): return t.pos.distance_squared_to(p) < 20.0)
	var w := well()
	out.append({"pos": w + Vector2(-20.0, 4.0), "size": 13.0, "kind": "great"})
	for a: PackedVector2Array in areas("orchard"):
		plant_orchard(a, rng, free, out)
	plant_plots(plots(), rng, free, out)
	# Hedgerow trees along the garths' walls and inside the town's hedge, and one here and there in
	# the open ground, so no part of the town is bare grass.
	for a: PackedVector2Array in areas("pasture") + areas("garden"):
		for i in a.size():
			var p := a[i].lerp(a[(i + 1) % a.size()], rng.randf()) + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			if rng.randf() < 0.75 and free.call(p, 5.0):
				out.append({"pos": p, "size": rng.randf_range(6.0, 11.0), "kind": "great"})
	for k in 1200:
		var p := WorldLayout.TOWN_CENTRE + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * WorldLayout.TOWN_RADII
		if out.size() > 740 or not WorldLayout.is_inside_town(p) or in_yard(p):
			continue
		if areas("pasture").any(func(a): return Geometry2D.is_point_in_polygon(p, a)) and k % 6 != 0:
			continue
		if free.call(p, 6.0) and not out.any(func(t): return t.pos.distance_squared_to(p) < (900.0 if k < 700 else 100.0)):
			out.append({"pos": p, "size": rng.randf_range(4.0, 10.5), "kind": "great" if k % 3 == 0 else "fruit"})
	_trees = out
	return out

## Fruit trees in rows over an orchard, where `free` (point, room) allows.
static func plant_orchard(a: PackedVector2Array, rng: RandomNumberGenerator, free: Callable, out: Array) -> void:
	var box := Rect2(a[0], Vector2.ZERO)
	for p: Vector2 in a:
		box = box.expand(p)
	for j in int(box.size.y / 8.0):
		for i in int(box.size.x / 8.0):
			var p := box.position + Vector2(i + 0.5, j + 0.5) * 8.0 + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
			var tall := rng.randf_range(3.6, 5.6)
			if rng.randf() < 0.9 and Geometry2D.is_point_in_polygon(p, a) and free.call(p, 3.0):
				out.append({"pos": p, "size": tall, "kind": "fruit"})

## A fruit tree or two behind each house.
static func plant_plots(plots_: Array, rng: RandomNumberGenerator, free: Callable, out: Array) -> void:
	for pl: Dictionary in plots_:
		var fwd := Vector2(sin(pl.facing), cos(pl.facing))
		var right := Vector2(fwd.y, -fwd.x)
		for k in 2:
			var p: Vector2 = pl.pos + right * rng.randf_range(-0.38, 0.38) * float(pl.size.x) - fwd * rng.randf_range(0.0, 0.4) * float(pl.size.y)
			var tall := rng.randf_range(3.2, 6.2)
			if rng.randf() < 0.6 and free.call(p, 2.2):
				out.append({"pos": p, "size": tall, "kind": "fruit"})

## Hayricks in the garths: {pos, size (metres across, metres tall)}.
static func ricks(hm: HeightMap) -> Array:
	var out: Array = []
	var solid := buildings(hm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for a: PackedVector2Array in areas("pasture"):
		stack_ricks(a, 7, rng, func(p: Vector2) -> bool:
			return WorldLayout.town_ellipse(p) < 0.9 and WorldLayout.street_distance(p, 8.0) > 7.0 and not solid.any(func(h): return _near_box(h, p) < 5.0) \
				and not trees(hm).any(func(t): return t.pos.distance_to(p) < 5.0), out)
	return out

## Up to `count` hayricks in a field, where `free` (point) allows.
static func stack_ricks(a: PackedVector2Array, count: int, rng: RandomNumberGenerator, free: Callable, out: Array) -> void:
	var mid := Vector2.ZERO
	for p: Vector2 in a:
		mid += p / a.size()
	for k in count:
		var p := mid.lerp(a[rng.randi() % a.size()], rng.randf_range(0.2, 0.8))
		if free.call(p) and not out.any(func(r): return r.pos.distance_to(p) < 9.0):
			out.append({"pos": p, "size": Vector2(rng.randf_range(3.2, 4.4), rng.randf_range(3.4, 4.6))})

## The vegetable beds behind the houses: {pos, size, facing}, long and narrow, in rows.
static func beds(hm: HeightMap) -> Array:
	var solid := buildings(hm)
	return lay_beds(plots(), 512, func(b: Dictionary) -> bool:
		return _off_ways(b) and not touches(b, solid, 0.7) and not trees(hm).any(func(t): return _near_box(b, t.pos) < 0.8) and _off_holes(b))

## Rows of beds down one side of each plot, those for which `free` (bed) holds.
static func lay_beds(plots_: Array, seed_: int, free: Callable) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for pl: Dictionary in plots_:
		var rows := rng.randi_range(0, 4)
		var fwd := Vector2(sin(pl.facing), cos(pl.facing))
		var right := Vector2(fwd.y, -fwd.x)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var long := rng.randf_range(4.0, 6.5)
		for k in rows:
			var b := {"pos": pl.pos + right * side * (float(pl.size.x) * 0.5 - 1.8 - k * 1.7) - fwd * float(pl.size.y) * 0.08, "size": Vector2(1.0, long), "facing": pl.facing}
			if free.call(b):
				out.append(b)
	return out

## True where two buildings (turned boxes on the ground) come within `gap` metres of each other.
static func touches(h: Dictionary, others: Array, gap: float) -> bool:
	var a := corners(h)
	for o: Dictionary in others:
		if o == h or (h.pos as Vector2).distance_to(o.pos) > ((h.size as Vector2).length() + (o.size as Vector2).length()) * 0.5 + gap:
			continue
		var b := corners(o)
		var apart := false
		for f: float in [h.facing, o.facing]:
			for axis: Vector2 in [Vector2(sin(f), cos(f)), Vector2(cos(f), -sin(f))]:
				var a0 := INF
				var a1 := -INF
				var b0 := INF
				var b1 := -INF
				for p in a:
					a0 = minf(a0, p.dot(axis))
					a1 = maxf(a1, p.dot(axis))
				for p in b:
					b0 = minf(b0, p.dot(axis))
					b1 = maxf(b1, p.dot(axis))
				if a0 - b1 >= gap or b0 - a1 >= gap:
					apart = true
		if not apart:
			return true
	return false

## A free building plot near `near`: not touching any building, inside the dike, off the Road and
## the streets, on gentle ground. Searches outward in rings. Returns a house-like dict, facing the
## nearest way.
static func free_spot(hm: HeightMap, near: Vector2, size: Vector2, others: Array, kind := "stable") -> Dictionary:
	for ring in range(0, 40):
		var r := ring * 3.0
		var n := maxi(1, ring * 6)
		for k in n:
			var a := TAU * k / n
			var p := near + Vector2(cos(a), sin(a)) * r
			var cp: Vector2 = WorldLayout.road_closest(p)[1]
			var h := {"pos": p, "size": size, "facing": _facing_to(p, cp), "storeys": 1, "roof": "thatch", "kind": kind}
			if not _off_ways(h) or not _fits_inside(h) or touches(h, others, 2.5) or p.distance_to(cp) > 30.0 or in_yard(p):
				continue
			if plots().any(func(o): return _near_box(o, p) < 3.0):
				continue
			if hm and _slope_under(hm, h) > 2.5:
				continue
			return h
	return {}

## Facing angle (rotation about +Y) so the front (local +Z) looks from p toward target.
static func _facing_to(p: Vector2, target: Vector2) -> float:
	var d := target - p
	return atan2(d.x, d.y)

static func corners(h: Dictionary) -> PackedVector2Array:
	var s: Vector2 = h.size * 0.5
	var f: float = h.facing
	var out := PackedVector2Array()
	for c in [Vector2(-s.x, -s.y), Vector2(s.x, -s.y), Vector2(s.x, s.y), Vector2(-s.x, s.y)]:
		out.append((h.pos as Vector2) + c.rotated(-f))
	return out

static func _overlaps(h: Dictionary, others: Array) -> bool:
	for o in others:
		var gap := 4.0
		var r1: float = (h.size as Vector2).length() * 0.5 + gap
		var r2: float = (o.size as Vector2).length() * 0.5
		if (h.pos as Vector2).distance_to(o.pos) < r1 + r2 - 3.0:
			return true
	return false

static func _fits_inside(h: Dictionary) -> bool:
	for c in corners(h):
		if WorldLayout.town_ellipse(c) > 0.95:
			return false
		if WorldLayout.road_distance(c) < WorldLayout.ROAD_WIDTH * 0.5 + 1.5:
			return false
	return true

static func _slope_under(hm: HeightMap, h: Dictionary) -> float:
	var lo := INF
	var hi := -INF
	for c in corners(h):
		var y := hm.height(c.x, c.y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo

## The floor of a house. Bree is built on a hillside, so a house is set into the slope: its floor
## is level with the ground at its front door, and its back wall runs into the rising ground (at
## most BURY of its height, so the back still shows). Where even that leaves the door above the
## ground, door_steps() makes steps down.
const BURY := 0.65
static func floor_height(hm: HeightMap, h: Dictionary) -> float:
	var top := -INF
	for c in corners(h):
		top = maxf(top, hm.height(c.x, c.y))
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var door := door_point(h) + fwd * 0.4
	var front := hm.height(door.x, door.y)
	var wall_h := 3.0 * float(h.storeys)
	return clampf(front + 0.15, top - wall_h * BURY, top + 0.3)

## Hobbits build lower than Men: the Shire's and Buckland's cottages, and Staddle's (a hobbit
## village in Bree-land). Archet's and Combe's folk, like Bree's, are mostly Men.
static func hobbit_built(h: Dictionary) -> bool:
	var v := String(h.get("village", ""))
	return v != "" and (ShirePlan.VILLAGES.has(v) or v == "staddle" or FarmPlan.is_hobbits(v))

## A house's storey height and door height (hobbits' are lower).
static func storey_height(h: Dictionary) -> float:
	return 2.4 if hobbit_built(h) else 3.0

static func door_height(h: Dictionary) -> float:
	return 1.75 if hobbit_built(h) else 2.1

## The windows on a house's front, per storey: x positions along the front (local, metres from
## the middle). Spaced evenly, none over the door on the ground floor, none within a frame's
## width of a corner.
static func window_xs(h: Dictionary, storey: int) -> Array:
	var w := float(h.size.x)
	var n := maxi(2, int(w / (2.5 if h.kind == "inn_small" else 3.2)))
	var out: Array = []
	for k in n:
		var x := -w * 0.5 + (k + 0.5) * w / n
		if storey == 0 and absf(x - w * DOOR_X) < 1.2:
			continue
		if absf(x) > w * 0.5 - 0.75:
			continue
		out.append(x)
	return out

const DOOR_X := -0.2          # the door sits this share of the width left of centre, on the front
const STEP_RISE := 0.2        # most a step may rise
const STEP_TREAD := 0.32

## Where the front door is on the ground plan (just outside the front wall).
static func door_point(h: Dictionary) -> Vector2:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var right := Vector2(cos(h.facing), -sin(h.facing))
	return h.pos + right * (float(h.size.x) * DOOR_X) + fwd * (float(h.size.y) * 0.5)

## Stone steps from the door down to the ground in front of it, in the house's own space (+Z out of
## the front): [[centre: Vector3, size: Vector3]], top step first. Each step rises at most STEP_RISE
## and comes STEP_TREAD further out, until its top is near the ground below it, so no door hangs
## in the air on sloping ground.
static func door_steps(hm: HeightMap, h: Dictionary) -> Array:
	var out: Array = []
	var floor_y := floor_height(hm, h)
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var door := door_point(h)
	var top := 0.0                       # top of the next step, relative to the floor
	for i in 40:
		var out_by := STEP_TREAD * (i + 1)
		var g := hm.height(door.x + fwd.x * out_by, door.y + fwd.y * out_by) - floor_y
		if top - g <= STEP_RISE * 0.6:
			break
		var rise := minf(STEP_RISE, (top - g) / ceilf((top - g) / STEP_RISE))
		top -= rise
		var z := float(h.size.y) * 0.5 + STEP_TREAD * (i + 0.5)
		var bottom := g - 0.3
		out.append([Vector3(float(h.size.x) * DOOR_X, (top + bottom) * 0.5, z), Vector3(1.5, top - bottom, STEP_TREAD)])
	return out
