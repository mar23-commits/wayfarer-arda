## The villages of Bree-land besides Bree, laid out from Marcus's plans (docs/town_plans/staddle.md,
## combe.md, archet.md; core/*_sketch.gd): Staddle's rows of hobbit-holes round the hill's
## south-eastern side; Combe's two streets either side of the brook in its deep dale; Archet's
## timber houses along three lanes at the edge of the Chetwood. The way from one to the next is
## shorter in the game than on the plans, so each plan is drawn together by its `scale`: the streets
## shorten, while every house keeps its true size and its true distance from its street.
## Pure data, like core/town_plan.gd; made once, so do not change what the functions give back.
class_name VillagePlan
extends RefCounted

## To make a village larger, raise `scale`; to make it fuller or emptier, change `gap` (metres
## between neighbours) and `hole_gap` (metres from one hobbit-hole's door to the next).
## `round_green`: cottages put round the green besides the plan's own, so it is no bare field.
const VILLAGES := {
	"archet": {"name": "Archet", "centre": Vector2(470.0, -830.0), "radius": 190.0, "scale": 0.6, "gap": 2.4, "hole_gap": 0.0, "seed": 3019},
	"staddle": {"name": "Staddle", "centre": Vector2(990.0, 215.0), "radius": 250.0, "scale": 0.6, "gap": 3.0, "hole_gap": 19.0, "round_green": 9, "seed": 3020},
	"combe": {"name": "Combe", "centre": WorldLayout.COMBE, "radius": 200.0, "scale": 0.6, "gap": 2.4, "hole_gap": 17.0, "seed": 3021},
}
## The plan draws a palisade on Archet's wood side, but no book tells of one: left out.
const ARCHET_PALISADE := false

const WAY_CLEAR := 0.9           # metres a building keeps off the edge of a lane
const TRUE_OFFSET := 34.0        # this near its street a thing keeps its true distance from it
## How much of each plan lies in the game (in the plan's metres): past this the lanes run out or
## take up the ways between the villages (LINKS).
const WITHIN := {
	"archet": Rect2(-430.0, -300.0, 740.0, 770.0),
	"staddle": Rect2(-520.0, -400.0, 860.0, 880.0),
	"combe": Rect2(-330.0, -440.0, 580.0, 840.0),
}
## The ways that join the villages to each other, to the Road and to the Greenway: [village, kind,
## id, width, points in the world]. An end near a lane's end is laid on it.
const LINKS := [
	["archet", "lane", "R1", 4.0, [Vector2(434.0, -554.0), Vector2(380.0, -548.0), Vector2(250.0, -585.0), Vector2(90.0, -610.0), Vector2(-120.0, -640.0), Vector2(-260.0, -610.0), Vector2(-376.0, -600.0)]],
	["staddle", "lane", "R4", 3.5, [Vector2(1168.0, 184.0), Vector2(1206.0, 160.0), Vector2(1222.0, 100.0), Vector2(1214.0, 20.0), Vector2(1196.0, -90.0), Vector2(1196.0, -170.0), Vector2(1222.0, -208.0)]],
	["combe", "lane", "R2", 4.0, [Vector2(1440.0, 20.0), Vector2(1452.0, 60.0), Vector2(1446.0, 110.0), Vector2(1424.0, 176.0)]],
	# The footpath under the hobbit-holes in the dale's west bank.
	["combe", "path", "H", 2.2, [Vector2(1396.0, -252.0), Vector2(1366.0, -246.0), Vector2(1356.0, -225.0), Vector2(1355.0, -180.0), Vector2(1356.0, -130.0), Vector2(1359.0, -90.0), Vector2(1370.0, -70.0), Vector2(1399.0, -66.0)]],
]

static func sketch(id: String) -> GDScript:
	return {"archet": ArchetSketch, "staddle": StaddleSketch, "combe": CombeSketch}[id]

## A point of a village's plan in the world.
static func at(id: String, p: Vector2) -> Vector2:
	var v: Dictionary = VILLAGES[id]
	return (v.centre as Vector2) + p * float(v.scale)

## Where something on the plan stands: as far from its street as the plan has it (in true metres),
## along a street drawn together.
static func place(id: String, p: Vector2) -> Vector2:
	var best := INF
	var on := Vector2.ZERO
	for l: Array in sketch(id).LINES:
		if l[0] in ["water", "palisade"]:
			continue
		var c := WorldLayout.line_closest(PackedVector2Array(l[3]), p)
		if float(c[0]) < best:
			best = c[0]
			on = c[1]
	var off := p - on
	var keep := off.limit_length(TRUE_OFFSET)
	return at(id, on) + keep + (off - keep) * float(VILLAGES[id].scale)

static var _ways: Array = []
## Every lane, street and footpath of the villages, like WorldLayout.streets: {village, kind, id,
## half, pts, box}. A lane that reaches the Road stops there.
static func ways() -> Array:
	if not _ways.is_empty():
		return _ways
	var out: Array = []
	for id: String in VILLAGES:
		for l: Array in sketch(id).LINES:
			if l[0] in ["water", "palisade"]:
				continue
			var pts := PackedVector2Array()
			var line := PackedVector2Array(l[3])
			var gone := false
			# From the end nearest the village's middle outward, so the far end is the one cut off.
			if line[-1].length() < line[0].length():
				line.reverse()
			for k in line.size():
				var p := line[k]
				var w := at(id, p)
				if not (WITHIN[id] as Rect2).has_point(p):
					if not pts.is_empty():
						break
					continue
				if gone:
					break
				gone = not pts.is_empty() and WorldLayout.road_distance(w) < 3.0 or (not pts.is_empty() and _crosses_road(pts[-1], w))
				pts.append(WorldLayout.road_closest(w)[1] if gone else w)
			if pts.size() > 1:
				out.append(_way(id, l[0], l[1], float(l[2]), pts))
	for l: Array in LINKS:
		out.append(_way(l[0], l[1], l[2], l[3], _smooth(PackedVector2Array(l[4]))))
	# Ends that all but meet are joined.
	for w: Dictionary in out:
		for e: int in [0, w.pts.size() - 1]:
			var best := 14.0
			var to: Vector2 = w.pts[e]
			for o: Dictionary in out:
				if o == w:
					continue
				var c := WorldLayout.line_closest(o.pts, w.pts[e])
				if float(c[0]) < best:
					best = c[0]
					to = c[1]
			var pts: PackedVector2Array = w.pts
			pts[e] = to
			w.pts = pts
	_ways = out
	return out

static func _crosses_road(a: Vector2, b: Vector2) -> bool:
	for k in 7:
		if WorldLayout.road_distance(a.lerp(b, k / 6.0)) < 3.0:
			return true
	return false

static func _way(id: String, kind: String, name_: String, width: float, pts: PackedVector2Array) -> Dictionary:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		box = box.expand(p)
	return {"village": id, "kind": kind, "id": name_, "half": width * 0.5, "pts": pts, "box": box.grow(1.0)}

## A line through the points without sharp corners, a point about every 8 m.
static func _smooth(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in line.size() - 1:
		var before := line[maxi(i - 1, 0)]
		var after := line[mini(i + 2, line.size() - 1)]
		var n := maxi(1, int(line[i].distance_to(line[i + 1]) / 8.0))
		for k in n:
			out.append(line[i].cubic_interpolate(line[i + 1], before, after, float(k) / n))
	out.append(line[-1])
	return out

## Metres from p to the edge of the nearest village way (negative on it); INF past `reach`.
static func way_distance(p: Vector2, reach := 60.0) -> float:
	var best := INF
	for s: Dictionary in ways():
		if (s.box as Rect2).grow(reach + float(s.half)).has_point(p):
			best = minf(best, float(WorldLayout.line_closest(s.pts, p)[0]) - float(s.half))
	return best if best <= reach else INF

## The nearest point of a village way's middle to p, and its way: [point, way].
static func nearest_way(p: Vector2, paths := true) -> Array:
	var best := INF
	var out: Array = [p, {}]
	for s: Dictionary in ways():
		if not paths and s.kind == "path":
			continue
		var c := WorldLayout.line_closest(s.pts, p)
		if float(c[0]) < best:
			best = c[0]
			out = [c[1], s]
	return out

## The village an outlying point belongs to (the nearest middle within its radius), or "".
static func village_at(p: Vector2) -> String:
	for id: String in VILLAGES:
		if p.distance_to(VILLAGES[id].centre) < float(VILLAGES[id].radius) + 60.0:
			return id
	return ""

# --- Combe's brook -----------------------------------------------------------------------------

const BROOK_HALF := 2.4          # half its width at the bank
const MERE_RADIUS := 17.0        # the still pool at the dale's south end, by the washing green
static var _brook := PackedVector2Array()
## The brook's line, from its spring at the dale's head to the mere.
static func brook() -> PackedVector2Array:
	if _brook.is_empty():
		var out := PackedVector2Array()
		for l: Array in CombeSketch.LINES:
			if l[0] == "water":
				for p: Vector2 in l[3]:
					if (WITHIN.combe as Rect2).has_point(p):
						out.append(at("combe", p))
		out.append(mere())
		_brook = out
	return _brook

static func mere() -> Vector2:
	return at("combe", Vector2(-4.0, 392.0))

static func brook_distance(p: Vector2) -> float:
	if absf(p.x - WorldLayout.COMBE.x) > 120.0 or absf(p.y - WorldLayout.COMBE.y) > 340.0:
		return INF
	return WorldLayout.line_closest(brook(), p)[0]

## The mill-pond on the brook above the mill.
static func mill_pond() -> PackedVector2Array:
	var out := PackedVector2Array()
	for a: Array in CombeSketch.AREAS:
		if a[0] == "water":
			for p: Vector2 in a[1]:
				out.append(at("combe", p))
	return out

## Metres from p to Combe's water: the brook, the mill-pond or the mere (0 in it).
static func water_distance(p: Vector2) -> float:
	var d := brook_distance(p)
	if d == INF:
		return d
	d = minf(maxf(d - BROOK_HALF, 0.0), maxf(p.distance_to(mere()) - MERE_RADIUS, 0.0))
	return minf(d, _off_area(mill_pond(), p))

static func _off_area(a: PackedVector2Array, p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, a):
		return 0.0
	var ring := a.duplicate()
	ring.append(a[0])
	return WorldLayout.line_closest(ring, p)[0]

## Where Combe's lane crosses the brook on its stone bridge: [middle, the way it runs].
static func bridge() -> Array:
	for w: Dictionary in ways():
		if w.village != "combe" or w.id != "R1":
			continue
		var line := brook()
		for i in w.pts.size() - 1:
			for j in line.size() - 1:
				var x: Variant = Geometry2D.segment_intersects_segment(w.pts[i], w.pts[i + 1], line[j], line[j + 1])
				if x != null:
					return [x, (w.pts[i + 1] - w.pts[i]).normalized()]
	return []

# --- The buildings -----------------------------------------------------------------------------

static var _made := {}
## A village's houses, works, plots and holes, laid out once: {houses, works, plots}.
static func _lay(id: String) -> Dictionary:
	if _made.has(id):
		return _made[id]
	var v: Dictionary = VILLAGES[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(v.seed)
	var houses_: Array = []
	var works_: Array = []
	var plots_: Array = []
	var solid: Array = []        # everything built so far
	# The named places first (the mill, the alehouse, the smithy, the headman's house), then the rows.
	var list: Array = sketch(id).BUILDINGS.duplicate()
	list = list.filter(func(b): return b[1] != "") + list.filter(func(b): return b[1] == "")
	for b: Array in list:
		if b[0] in ["bridge", "well"] or (b[0] == "shed" and b[1] == ""):
			continue
		var h := {"pos": place(id, b[2]), "size": b[3], "facing": float(b[4]), "storeys": 1, "roof": "thatch", "kind": "house", "village": id, "id": b[1], "walls": "stone"}
		match b[0]:
			"stone_house":
				h.storeys = 2 if rng.randf() < 0.4 else 1
				h.roof = "slate" if rng.randf() < 0.55 else "thatch"
			"thatch_house":
				h.walls = "lime" if rng.randf() < 0.7 else "stone"
			"timber_house":
				h.walls = "timber"
				h.storeys = 2 if b[1] != "" or rng.randf() < 0.22 else 1
			"hobbit_house":
				h.walls = "lime"
				h.size = Vector2(9.0, 5.6)
			"inn":
				h.merge({"kind": "inn_small", "storeys": 2, "roof": "slate", "size": Vector2(15.0, 8.0), "name": "alehouse"}, true)
			"mill":
				h.merge({"kind": "mill", "storeys": 2, "roof": "slate", "size": Vector2(11.0, 7.5), "facing": PI * 0.5}, true)
				h.pos = _by_brook(h.pos + Vector2(0.0, 11.0), float(h.size.y) * 0.5 + 2.6)
			_:
				h.kind = {"shed": "woodyard"}.get(b[0], b[0])
				h.roof = "slate" if b[0] == "smithy" else "thatch"
		var plan_plot := _plot_of(id, b[2])
		if h.kind != "mill":
			_face_way(h)
			if not _settle(h, solid, float(v.gap)):
				continue
		solid.append(h)
		if h.kind in ["house", "inn_small", "mill"]:
			houses_.append(h)
			if h.kind == "house":
				plots_.append(_plot(h, plan_plot))
		else:
			works_.append(h)
	for g: PackedVector2Array in areas(id, "green"):
		var mid := Vector2.ZERO
		for p: Vector2 in g:
			mid += p / g.size()
		var count := int(v.get("round_green", 0))
		for k in count:
			var out := Vector2.from_angle(TAU * (k + 0.5) / count)
			var edge := mid
			while Geometry2D.is_point_in_polygon(edge, g):
				edge += out
			var h := {"pos": edge + out * 4.0, "size": Vector2(rng.randf_range(8.0, 10.0), 5.6), "facing": atan2(-out.x, -out.y), "storeys": 1, "roof": "thatch", "kind": "house", "village": id, "id": "", "walls": "lime"}
			if _settle(h, solid, 4.0):
				solid.append(h)
				houses_.append(h)
				plots_.append(_plot(h, Vector2(14.0, 18.0)))
	if id == "archet":
		_make_farm(houses_, works_, plots_)
	# The gardens of the hobbit-holes, over the path from their doors.
	for h: Dictionary in holes():
		if h.village == id and rng.randf() < 0.85:
			var down := Vector2(sin(h.facing), cos(h.facing))
			var long := rng.randf_range(11.0, 17.0)
			plots_.append({"pos": h.pos + down * (HOLE_BACK + 2.2 + long * 0.5), "size": Vector2(minf(float(v.hole_gap) - 3.0, 15.0), long), "facing": h.facing + PI, "garden": true})
	# Two neighbours' plots do not lie on each other: the later one is narrowed, or goes without.
	var clear: Array = []
	for p: Dictionary in plots_:
		for w: float in [1.0, 0.85, 0.7]:
			var q := p.duplicate()
			q.size = Vector2(p.size.x * w, p.size.y)
			if not TownPlan.touches(q, clear, -0.4) and _clear_plot(q) and not (q.has("garden") and (TownPlan.touches(q, solid, 0.5) or not _off_holes(q, 1.0))):
				clear.append(q)
				break
	# Behind most houses a shed or a byre, in a back corner of the plot.
	solid = houses_ + works_
	if id == "archet":
		solid.append(farm_ground(houses_))
	for p: Dictionary in clear:
		var fwd := Vector2(sin(p.facing), cos(p.facing))
		var right := Vector2(fwd.y, -fwd.x) * (1.0 if rng.randf() < 0.5 else -1.0)
		if rng.randf() < (0.6 if p.has("garden") else 0.2):
			continue
		for size: Vector2 in [Vector2(6.0, 4.2), Vector2(4.5, 3.5), Vector2(3.2, 2.6)].slice(1 if p.has("garden") or rng.randf() > 0.4 else 0):
			var w := {"pos": p.pos - fwd * (float(p.size.y) * 0.5 - size.y * 0.5 - 0.9) + right * (float(p.size.x) * 0.5 - size.x * 0.5 - 0.9), "size": size, "facing": float(p.facing), "kind": "byre" if size.x > 5.0 else "shed", "id": "", "roof": "thatch", "storeys": 1, "village": id}
			if _off_ways(w) and _off_holes(w, 1.0) and not TownPlan.touches(w, solid, 0.8):
				solid.append(w)
				works_.append(w)
				break
	_made[id] = {"houses": houses_, "works": works_, "plots": clear}
	return _made[id]

static func _by_brook(p: Vector2, off: float) -> Vector2:
	return Vector2(WorldLayout.line_closest(brook(), p)[1]) + Vector2(-off, 0.0)

## Turns a house to look straight at its lane.
static func _face_way(h: Dictionary) -> void:
	var to: Vector2 = (nearest_way(h.pos, false)[0] as Vector2) - (h.pos as Vector2)
	if to.length() > 1.0 and to.length() < 40.0:
		h.facing = atan2(to.x, to.y)

## Moves a building back from its lane, or a little along it, until it stands clear of everything;
## false if there is no room.
static func _settle(h: Dictionary, others: Array, gap: float) -> bool:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var right := Vector2(fwd.y, -fwd.x)
	var from: Vector2 = h.pos
	for along: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5]:
		for back in 8:
			h.pos = from - fwd * back * 0.7 + right * along
			if _off_ways(h) and _off_holes(h, 1.5) and WorldLayout.road_distance(h.pos) > 14.0 and _off_water(h, 3.0) and not TownPlan.touches(h, others, gap):
				return true
	return false

static func _off_ways(h: Dictionary) -> bool:
	for p: Vector2 in TownPlan._rim(h):
		if way_distance(p, 8.0) < WAY_CLEAR:
			return false
	return true

static func _off_water(h: Dictionary, room: float) -> bool:
	if h.village != "combe":
		return true
	for p: Vector2 in TownPlan._rim(h):
		if water_distance(p) < room:
			return false
	return true

## Clear of every hole's bank and yard.
static func _off_holes(h: Dictionary, room: float) -> bool:
	for o: Dictionary in _hole_boxes(h.pos):
		if TownPlan._near_box(o, h.pos) < room or TownPlan.touches(o, [h], room):
			return false
	return true

static var _boxes: Array = []
## The ground each village hole takes up (its yard, and the bank behind it), those near p.
static func _hole_boxes(p: Vector2) -> Array:
	if _boxes.is_empty():
		var made: Array = []
		for h: Dictionary in holes():
			var sh := ShirePlan.hole_shape(h)
			var fwd := Vector2(sin(h.facing), cos(h.facing))
			made.append({"pos": h.pos + fwd * (float(sh.yard) - float(sh.rz) - ShirePlan.HOOD) * 0.5, "size": Vector2(float(sh.rx) * 2.0 + 1.0, float(sh.yard) + float(sh.rz) + ShirePlan.HOOD), "facing": h.facing})
		_boxes = made
	return _boxes.filter(func(b): return (b.pos as Vector2).distance_squared_to(p) < 2500.0)

## The plan's plot a building stands on: its size, or a small garden where the plan has none.
static func _plot_of(id: String, p: Vector2) -> Vector2:
	var best := 9.0
	var size := Vector2(15.0, 20.0)
	for q: Array in sketch(id).PLOTS:
		var d := TownPlan._near_box({"pos": q[0], "size": q[1], "facing": q[2]}, p) + (q[0] as Vector2).distance_to(p) * 0.1
		if d < best:
			best = d
			size = q[1]
	return Vector2(size.x, clampf(size.y * 0.7, 18.0, 32.0))

## The plot of a house: from a little before its front back behind it, as wide as it has room for.
static func _plot(h: Dictionary, size: Vector2) -> Dictionary:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var front: float = h.size.y * 0.5 + 0.9
	return {"pos": (h.pos as Vector2) + fwd * (front - size.y * 0.5), "size": Vector2(maxf(size.x, h.size.x + 3.0), size.y), "facing": h.facing}

static func _clear_plot(p: Dictionary) -> bool:
	for c: Vector2 in TownPlan.corners(p):
		if way_distance(c, 6.0) < -0.5 or WorldLayout.road_distance(c) < 8.0 or water_distance(c) < 1.5:
			return false
	return true

## The farm the wolves come to: the Archet house furthest north, toward the wild. It has no garden
## plot; its yard, well and barn are the tale's own (world/story.gd), so nothing else stands there.
static func _make_farm(houses_: Array, works_: Array, plots_: Array) -> void:
	var farm_: Dictionary = houses_[0]
	for h: Dictionary in houses_:
		if (h.pos as Vector2).y < (farm_.pos as Vector2).y:
			farm_ = h
	farm_.kind = "farm"
	farm_.storeys = 1
	var ground := farm_ground(houses_)
	for list: Array in [houses_, works_, plots_]:
		for h: Dictionary in list.duplicate():
			if h.kind != "farm" if h.has("kind") else true:
				if TownPlan.touches(h, [ground], 0.0):
					list.erase(h)

## The ground the farm's yard, well and barn take up, as a building-like dict.
static func farm_ground(houses_: Array) -> Dictionary:
	for h: Dictionary in houses_:
		if h.kind == "farm":
			var fwd := Vector2(sin(h.facing), cos(h.facing))
			var right := Vector2(cos(h.facing), -sin(h.facing))
			return {"pos": h.pos + fwd * 3.5 + right * 3.5, "size": Vector2(float(h.size.x) + 16.0, float(h.size.y) + 9.0), "facing": h.facing, "kind": "yard"}
	return {}

## The houses of a village (same dicts as TownPlan.houses, and `walls`: "stone", "lime" or
## "timber"). One at Archet is the farm the wolves come to ("kind": "farm").
static func houses(_hm: HeightMap, id: String) -> Array:
	return _lay(id).houses

## Its sheds, byres and barns, the smithy and Archet's woodyard.
static func works(id: String) -> Array:
	return _lay(id).works

static func plots(id: String) -> Array:
	return _lay(id).plots

static func farm(hm: HeightMap) -> Dictionary:
	for h: Dictionary in houses(hm, "archet"):
		if h.kind == "farm":
			return h
	return {}

const HOLE_BACK := 7.6           # a hole's door from the middle of its footpath
static var _holes: Array = []
## The villages' hobbit-holes, along the footpaths on the slopes, each door looking down over the
## path: {pos, facing, village, id}. Staddle's oldest and largest is the Underhills' (id "5").
static func holes() -> Array:
	if not _holes.is_empty():
		return _holes
	var out: Array = []
	for w: Dictionary in ways():
		var gap: float = VILLAGES[w.village].hole_gap
		if gap <= 0.0 or w.kind != "path" or not w.id in ["", "H"]:
			continue
		var run := gap * 0.5
		for i in w.pts.size() - 1:
			var a: Vector2 = w.pts[i]
			var b: Vector2 = w.pts[i + 1]
			var long := a.distance_to(b)
			while run < long:
				var q := a.lerp(b, run / long)
				var up := (b - a).normalized().orthogonal()
				var hill := WorldLayout.HILL_TOP - q if w.village == "staddle" else Vector2(-1.0, 0.0)
				if up.dot(hill) < 0.0:
					up = -up
				run += gap
				if w.id == "H" and absf(up.x) < 0.9:
					continue      # (only where the path runs along the bank)
				var h := {"pos": q + up * HOLE_BACK, "facing": atan2(-up.x, -up.y), "village": w.village, "id": "", "kind": "hole", "width": 6.0 + 0.25 * (out.size() % 4)}
				var others := ways().filter(func(o): return o != w)
				if others.any(func(o): return (o.box as Rect2).grow(16.0).has_point(h.pos) and minf(WorldLayout.line_closest(o.pts, h.pos)[0], WorldLayout.line_closest(o.pts, h.pos + up * 7.0)[0]) < 10.0):
					continue
				if WorldLayout.road_distance(h.pos) < 20.0 or out.any(func(o): return o.pos.distance_to(h.pos) < 14.0):
					continue
				out.append(h)
			run -= long
	# The Underhills' great old smial: the hole nearest the plan's, in the middle row.
	var big := at("staddle", Vector2(-120.0, -16.0))
	var best := INF
	var who := {}
	for h: Dictionary in out:
		if h.village == "staddle" and h.pos.distance_to(big) < best:
			best = h.pos.distance_to(big)
			who = h
	if not who.is_empty():
		who.id = "5"
		who.width = 9.0
	_holes = out
	return out

## The plan's areas of one kind, in the world.
static func areas(id: String, kind: String) -> Array:
	var out: Array = []
	for a: Array in sketch(id).AREAS:
		if a[0] == kind:
			var w: Rect2 = WITHIN[id]
			var frame := PackedVector2Array([w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array(a[1]), frame):
				var pts := PackedVector2Array()
				var wide := Rect2(part[0], Vector2.ZERO)
				for p: Vector2 in part:
					pts.append(at(id, p))
					wide = wide.expand(p)
				if minf(wide.size.x, wide.size.y) > 60.0:      # (no slivers)
					out.append(pts)
	return out

## The well on a village's green, or INF.
static func well(id: String) -> Vector2:
	for b: Array in sketch(id).BUILDINGS:
		if b[0] == "well":
			return at(id, b[2])
	return Vector2.INF

## Whether nothing of the village stands within `room` of p (for walls, trees, beds and ricks).
static func _free(id: String, p: Vector2, room: float, off_way: float) -> bool:
	if way_distance(p, 8.0) < off_way or WorldLayout.road_distance(p) < 8.0 or WorldLayout.town_ellipse(p) < 1.15:
		return false
	if id == "combe" and water_distance(p) < room:
		return false
	for h: Dictionary in _lay(id).houses + _lay(id).works:
		if (h.pos as Vector2).distance_squared_to(p) < 900.0 and TownPlan._near_box(h, p) < room:
			return false
	if id == "archet" and TownPlan._near_box(farm_ground(_lay(id).houses), p) < room:
		return false
	var w := well(id)
	if w != Vector2.INF and p.distance_to(w) < 5.0:
		return false
	return _off_holes({"pos": p, "size": Vector2.ZERO, "facing": 0.0}, minf(room, 1.0))

static var _fences := {}
## The village's walls and fences, as TownPlan.fences: dry stone in Combe, rails in Archet and
## Staddle; round the plots, the orchards, the pastures and the fields.
static func fences(id: String) -> Array:
	if _fences.has(id):
		return _fences[id]
	var runs: Array = []
	var list := plots(id)
	for k in list.size():
		var kind := "stone" if id == "combe" and k % 4 != 3 else "rails"
		runs.append_array(TownPlan.plot_runs(list[k], kind, k))
	for kind: String in ["orchard", "pasture", "field"]:
		for a: PackedVector2Array in areas(id, kind):
			var ring := a.duplicate()
			ring.append(a[0])
			runs.append([ring, "stone" if id == "combe" or (id == "staddle" and kind != "orchard") else "rails", -1])
	_fences[id] = TownPlan.lay_fences(runs, list, func(a: Vector2, b: Vector2) -> bool:
		var m := (a + b) * 0.5
		return _free(id, m, 0.9, 0.5) and _free(id, a, 0.35, 0.5) and _free(id, b, 0.35, 0.5))
	return _fences[id]

static var _trees := {}
## Its planted trees, as TownPlan.trees: rows in the orchards, one or two behind most houses, trees
## along the lanes and the pastures' edges, and the great oak on Archet's green.
static func trees(id: String) -> Array:
	if _trees.has(id):
		return _trees[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(VILLAGES[id].seed) + 7
	var out: Array = []
	if id == "archet":
		out.append({"pos": at(id, Vector2(2.0, 4.0)), "size": 19.0, "kind": "great"})
	var free := func(p: Vector2, room: float) -> bool:
		return _free(id, p, room, 2.4) and not out.any(func(t): return t.pos.distance_squared_to(p) < (20.0 if t.size < 15.0 else 150.0))
	for a: PackedVector2Array in areas(id, "orchard"):
		TownPlan.plant_orchard(a, rng, free, out)
	TownPlan.plant_plots(plots(id), rng, free, out)
	for a: PackedVector2Array in areas(id, "pasture") + areas(id, "field"):
		for i in a.size():
			for k in 2:
				var p := a[i].lerp(a[(i + 1) % a.size()], rng.randf()) + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
				if rng.randf() < 0.55 and free.call(p, 4.0):
					out.append({"pos": p, "size": rng.randf_range(6.0, 11.0), "kind": "great"})
	if id == "combe":      # willows and alders by the brook
		var line := brook()
		for i in line.size() - 1:
			var p := line[i].lerp(line[i + 1], rng.randf()) + Vector2(rng.randf_range(4.8, 8.0) * (1.0 if i % 2 == 0 else -1.0), 0.0)
			if free.call(p, 2.2) and p.distance_to(bridge()[0]) > 13.0:
				out.append({"pos": p, "size": rng.randf_range(4.5, 9.0), "kind": "great"})
	# Along the lanes, and among the holes: a tree here and there.
	for w: Dictionary in ways():
		if w.village != id:
			continue
		for i in w.pts.size() - 1:
			var side: Vector2 = (w.pts[i + 1] - w.pts[i]).orthogonal().normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
			var p: Vector2 = w.pts[i].lerp(w.pts[i + 1], rng.randf()) + side * rng.randf_range(5.0, 22.0)
			if rng.randf() < 0.5 and free.call(p, 4.5):
				out.append({"pos": p, "size": rng.randf_range(3.8, 10.0), "kind": "great" if i % 3 == 0 else "fruit"})
	_trees[id] = out
	return out

static func ricks(id: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(VILLAGES[id].seed) + 8
	var out: Array = []
	for a: PackedVector2Array in areas(id, "pasture") + areas(id, "field"):
		TownPlan.stack_ricks(a, 4, rng, func(p: Vector2) -> bool:
			return _free(id, p, 5.0, 7.0) and not trees(id).any(func(t): return t.pos.distance_to(p) < 5.0), out)
	return out

static func beds(id: String) -> Array:
	return TownPlan.lay_beds(plots(id), int(VILLAGES[id].seed) + 9, func(b: Dictionary) -> bool:
		return _off_ways(b) and _off_holes(b, 1.0) and _free(id, b.pos, 1.2, 0.5) and not TownPlan.touches(b, _lay(id).houses + _lay(id).works, 0.7) and not trees(id).any(func(t): return TownPlan._near_box(b, t.pos) < 0.8))

## About in each village by day: Men in Archet, hobbits in Staddle, both in Combe.
const FOLK := {"archet": 9, "staddle": 9, "combe": 9}
## Who they are and what they do: {list: people (drawn from `people`, TownsfolkPlan.crowd's kind of
## list), plan: TownsfolkPlan.plan's entries, plus their village}. Half of them walk a stretch of
## their lane and back, the rest stand by a door.
static func folk(people: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2942
	var list: Array = []
	var plan: Array = []
	var big := people.filter(func(p): return p.get("kind", "") != "hobbit")
	var small := people.filter(func(p): return p.get("kind", "") == "hobbit")
	for id: String in VILLAGES:
		var lanes := ways().filter(func(w): return w.village == id and (id == "staddle" or w.kind != "path"))
		var doors: Array = []
		for h: Dictionary in houses(null, id):
			if h.kind != "farm":
				doors.append([TownPlan.door_point(h) + Vector2(sin(h.facing), cos(h.facing)) * 1.5, h.facing])
		for h: Dictionary in holes():
			if h.village == id:
				doors.append([h.pos + Vector2(sin(h.facing), cos(h.facing)) * 2.6, h.facing])
		for i in int(FOLK[id]):
			var hobbit: bool = id == "staddle" or (id == "combe" and i % 3 == 2)
			var from := small if hobbit else big
			if from.is_empty():
				continue
			list.append(from[(i * 5 + rng.randi() % from.size()) % from.size()])
			var e := {"person": list.size() - 1, "village": id}
			var walk := PackedVector2Array()
			if i % 2 == 0:
				var w: Dictionary = lanes[(i / 2) % lanes.size()]
				for q: Vector2 in TownsfolkPlan.offset_path(w.pts, 0.9 if i % 4 == 0 else -0.9):
					# Within the village, and in Combe on their own side of the bridge.
					if q.distance_to(VILLAGES[id].centre) < float(VILLAGES[id].radius) and (id != "combe" or water_distance(q) > 9.0) \
							and TownsfolkPlan.path_length(walk) < 110.0:
						walk.append(q)
					elif TownsfolkPlan.path_length(walk) < 40.0:
						walk = PackedVector2Array()
					else:
						break
			if TownsfolkPlan.path_length(walk) > 40.0:
				e.merge({"mode": "walk", "path": walk, "phase": rng.randf(), "speed": (TownsfolkPlan.HOBBIT_WALK if hobbit else TownsfolkPlan.WALK_SPEED) * rng.randf_range(0.9, 1.1)})
			else:
				var d: Array = doors[rng.randi() % doors.size()]
				e.merge({"mode": "stand", "pos": d[0], "facing": float(d[1]) + rng.randf_range(-0.5, 0.5)})
			plan.append(e)
	return {"list": list, "plan": plan}

static var _lived := {}
const LIVED_CELL := 8.0
## Whether p is in or close round a village: on its lanes, by its houses and holes, in its fields,
## orchards and pastures. No wild trees grow there, and the wood's floor stops at its edge.
static func near_village(p: Vector2) -> bool:
	if _lived.is_empty():
		_lived = _mark_lived()
	return _lived.has(Vector2i((p / LIVED_CELL).floor()))

static func _mark_lived() -> Dictionary:
	var lived := {}
	var mark := func(at_: Vector2, r: float) -> void:
		var a := ((at_ - Vector2(r, r)) / LIVED_CELL).floor()
		var b := ((at_ + Vector2(r, r)) / LIVED_CELL).floor()
		for j in range(int(a.y), int(b.y) + 1):
			for i in range(int(a.x), int(b.x) + 1):
				if ((Vector2(i, j) + Vector2(0.5, 0.5)) * LIVED_CELL).distance_to(at_) < r + LIVED_CELL * 0.5:
					lived[Vector2i(i, j)] = true
	for id: String in VILLAGES:
		mark.call(VILLAGES[id].centre, 40.0)
		for h: Dictionary in _lay(id).houses:
			mark.call(h.pos, 30.0)
		for h: Dictionary in _lay(id).works + _lay(id).plots:
			mark.call(h.pos, 18.0)
		for kind: String in ["orchard", "pasture", "field", "green"]:
			for a: PackedVector2Array in areas(id, kind):
				var box := Rect2(a[0], Vector2.ZERO)
				for p: Vector2 in a:
					box = box.expand(p)
				var y := box.position.y
				while y < box.end.y:
					var x := box.position.x
					while x < box.end.x:
						if Geometry2D.is_point_in_polygon(Vector2(x, y), a):
							lived[Vector2i((Vector2(x, y) / LIVED_CELL).floor())] = true
						x += LIVED_CELL * 0.5
					y += LIVED_CELL * 0.5
	for h: Dictionary in holes():
		mark.call(h.pos, 20.0)
	for w: Dictionary in ways():
		for i in w.pts.size() - 1:
			var n := maxi(1, int(w.pts[i].distance_to(w.pts[i + 1]) / 6.0))
			for k in n:
				mark.call(w.pts[i].lerp(w.pts[i + 1], float(k) / n), 7.0)
	for p: Vector2 in brook():
		mark.call(p, 9.0)
	mark.call(mere(), MERE_RADIUS + 8.0)
	return lived
