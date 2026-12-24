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
	# The Shire: one plan holds Hobbiton and Bywater, with half a mile of fields between them that the
	# game leaves out. `origin` is the point of the plan that stands at `centre`.
	"hobbiton": {"name": "Hobbiton", "centre": WorldLayout.BAG_END + Vector2(0.0, 62.0), "origin": Vector2(0.0, 100.0), "radius": 330.0, "scale": 0.62, "gap": 7.0, "hole_gap": 17.0, "seed": 4101},
	"bywater": {"name": "Bywater", "centre": WorldLayout.BYWATER, "origin": Vector2(1050.0, 480.0), "radius": 175.0, "scale": 0.62, "gap": 6.0, "hole_gap": 17.0, "seed": 4102},
	"michel_delving": {"name": "Michel Delving", "centre": WorldLayout.MICHEL_DELVING, "origin": Vector2(0.0, 55.0), "radius": 330.0, "scale": 0.62, "gap": 3.5, "hole_gap": 17.0, "seed": 4104},
	# Buckland is narrower here than on the plan, between the Brandywine and the High Hay: `squeeze` draws
	# it together more from west to east than from north to south.
	"bucklebury": {"name": "Bucklebury", "centre": WorldLayout.BRANDY_HALL, "radius": 330.0, "scale": 0.62, "squeeze": Vector2(0.28, 0.62), "gap": 4.0, "hole_gap": 17.0, "seed": 4105},
}
const SHIRE := ["hobbiton", "bywater", "michel_delving", "bucklebury"]
const WAY_KINDS := ["street", "lane", "road", "path"]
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
	"hobbiton": Rect2(-620.0, -620.0, 1080.0, 1230.0),
	"bywater": Rect2(800.0, 150.0, 560.0, 545.0),
	"michel_delving": Rect2(-500.0, -300.0, 1010.0, 790.0),
	"bucklebury": Rect2(-370.0, -620.0, 1230.0, 1240.0),
}
## Where a plan's fields and pastures reach further out than its streets do.
const FIELDS := {
	"hobbiton": Rect2(-850.0, -620.0, 1555.0, 1380.0),
	"bywater": Rect2(1070.0, -620.0, 290.0, 1330.0),
	"michel_delving": Rect2(-680.0, -530.0, 1360.0, 950.0),
	"bucklebury": Rect2(-190.0, -620.0, 1020.0, 1240.0),
}
## The ways that join the villages to each other, to the Road and to the Greenway: [village, kind,
## id, width, points in the world]. An end near a lane's end is laid on it.
const LINKS := [
	["archet", "lane", "R1", 4.0, [Vector2(434.0, -554.0), Vector2(380.0, -548.0), Vector2(250.0, -585.0), Vector2(90.0, -610.0), Vector2(-120.0, -640.0), Vector2(-260.0, -610.0), Vector2(-376.0, -600.0)]],
	["staddle", "lane", "R4", 3.5, [Vector2(1168.0, 184.0), Vector2(1206.0, 160.0), Vector2(1222.0, 100.0), Vector2(1214.0, 20.0), Vector2(1196.0, -90.0), Vector2(1196.0, -170.0), Vector2(1222.0, -208.0)]],
	["combe", "lane", "R2", 4.0, [Vector2(1440.0, 20.0), Vector2(1452.0, 60.0), Vector2(1446.0, 110.0), Vector2(1424.0, 176.0)]],
	# The footpath under the hobbit-holes in the dale's west bank.
	["combe", "path", "H", 2.2, [Vector2(1396.0, -252.0), Vector2(1366.0, -246.0), Vector2(1356.0, -225.0), Vector2(1355.0, -180.0), Vector2(1356.0, -130.0), Vector2(1359.0, -90.0), Vector2(1370.0, -70.0), Vector2(1399.0, -66.0)]],
	# The Bywater road goes on from Hobbiton; lanes come up from the East Road; footpaths run along the
	# north bank of the Water to the holes over the Pool, and back across it by a footbridge.
	["bywater", "road", "R3", 5.0, [Vector2(-2786.0, -239.0), Vector2(-2740.0, -236.0), Vector2(-2700.0, -243.0), Vector2(-2650.0, -258.0)]],
	["bywater", "road", "R3", 5.0, [LANE_TOP, LANE_FOOT]],
	["bywater", "lane", "R11", 3.5, [Vector2(-2694.0, -129.0), Vector2(-2702.0, -90.0), Vector2(-2700.0, -40.0), Vector2(-2706.0, 14.0)]],
	["bywater", "lane", "R6", 3.5, [Vector2(-2515.0, -156.0), Vector2(-2511.0, -140.0), LANE_TOP]],
	["bywater", "path", "F", 2.0, [Vector2(-2607.0, -147.0), Vector2(-2618.0, -140.0), Vector2(-2650.0, -138.0), Vector2(-2691.0, -140.0)]],
	["hobbiton", "lane", "R9", 3.5, [Vector2(-3187.0, -160.0), Vector2(-3196.0, -110.0), Vector2(-3190.0, -50.0), Vector2(-3196.0, 20.0)]],
	# Round Bag End's hedge to the lane that goes over the Hill to Overhill.
	["hobbiton", "path", "G", 2.0, [Vector2(-3058.0, -510.0), Vector2(-3085.0, -505.0), Vector2(-3109.0, -518.0), Vector2(-3112.0, -545.0), Vector2(-3096.0, -568.0), Vector2(-3060.5, -577.0)]],
	["hobbiton", "path", "E", 1.6, [Vector2(-3060.0, -533.0), Vector2(-3060.0, -526.0), Vector2(-3058.5, -518.0), Vector2(-3058.0, -510.0)]],
	# In Michel Delving the ways run together in the market place, and steps climb to the upper row.
	["michel_delving", "lane", "M1", 5.0, [Vector2(-4300.0, -176.0), Vector2(-4298.0, -160.0), Vector2(-4298.0, -140.0), Vector2(-4300.0, -120.0), Vector2(-4300.0, -110.0)]],
	["michel_delving", "lane", "M2", 4.0, [Vector2(-4359.0, -143.0), Vector2(-4330.0, -141.0), Vector2(-4298.0, -142.0), Vector2(-4268.0, -145.0), Vector2(-4238.0, -149.0)]],
	["michel_delving", "path", "S", 2.0, [Vector2(-4260.0, -203.0), Vector2(-4256.0, -222.0), Vector2(-4238.0, -243.0), Vector2(-4212.0, -258.0), Vector2(-4190.0, -286.5)]],
	["michel_delving", "path", "S", 2.0, [Vector2(-4380.0, -199.0), Vector2(-4383.0, -222.0), Vector2(-4400.0, -240.0), Vector2(-4425.0, -258.0), Vector2(-4445.0, -283.0)]],
	# Buckland: up from the Ferry to the Hall's doors and round its south end to the town; the road from
	# the Bridge; Crickhollow's quiet lane; the way to the gate in the Hay; the path under the hill's holes.
	["bucklebury", "lane", "R1", 4.0, [Vector2(-1540.0, 680.0), Vector2(-1518.0, 676.0), Vector2(-1494.0, 660.0), Vector2(-1472.0, 636.0), Vector2(-1454.0, 620.0)]],
	["bucklebury", "lane", "R2", 4.0, [Vector2(-1454.0, 575.0), Vector2(-1453.0, 598.0), Vector2(-1454.0, 620.0), Vector2(-1453.0, 645.0), Vector2(-1454.0, 670.0), Vector2(-1452.0, 700.0), Vector2(-1443.0, 722.0), Vector2(-1429.0, 733.0)]],
	["bucklebury", "road", "R4", 5.0, [Vector2(-1272.0, 236.0), Vector2(-1274.0, 200.0), Vector2(-1290.0, 160.0), Vector2(-1312.0, 125.0), Vector2(-1330.0, 91.0)]],
	["bucklebury", "lane", "R6", 3.0, [Vector2(-1283.0, 562.0), Vector2(-1268.0, 552.0), Vector2(-1254.0, 536.0), Vector2(-1243.0, 522.0), Vector2(-1234.0, 514.0)]],
	["bucklebury", "path", "G", 2.2, [Vector2(-1283.0, 640.0), Vector2(-1250.0, 636.0), Vector2(-1215.0, 641.0), Vector2(-1192.0, 640.0)]],
	["bucklebury", "path", "H", 2.0, [Vector2(-1422.0, 741.0), Vector2(-1406.0, 728.0), Vector2(-1380.0, 727.0), Vector2(-1352.0, 721.0), Vector2(-1328.0, 706.0), Vector2(-1312.0, 684.0), Vector2(-1306.0, 655.0), Vector2(-1304.0, 620.0), Vector2(-1306.0, 585.0), Vector2(-1312.0, 555.0)]],
	["bywater", "path", "N", 2.0, [Vector2(-2837.0, -350.0), Vector2(-2780.0, -356.0), Vector2(-2720.0, -362.0), Vector2(-2680.0, -374.0), Vector2(-2650.0, -386.0)]],
	["bywater", "path", "H", 2.0, [Vector2(-2650.0, -386.0), Vector2(-2608.0, -394.0), Vector2(-2566.0, -397.0), Vector2(-2520.0, -389.0), Vector2(-2480.0, -372.0), Vector2(-2440.0, -350.0)]],
	["bywater", "path", "B", 2.0, [Vector2(-2494.0, -378.0), Vector2(-2489.0, -350.0), Vector2(-2489.0, -313.0), Vector2(-2492.0, -285.0), Vector2(-2512.0, -262.0), Vector2(-2530.0, -248.0)]],
]

## The Bywater lane, from the East Road straight up towards the village: the tale's battle is on it.
const LANE_FOOT := Vector2(-2514.0, 42.0)
const LANE_TOP := Vector2(-2509.0, -100.0)

static func sketch(id: String) -> GDScript:
	return {"archet": ArchetSketch, "staddle": StaddleSketch, "combe": CombeSketch, "hobbiton": HobbitonSketch, "bywater": HobbitonSketch, "michel_delving": DelvingSketch, "bucklebury": BucklandSketch}[id]

## A point of a village's plan in the world.
static func at(id: String, p: Vector2) -> Vector2:
	var v: Dictionary = VILLAGES[id]
	return (v.centre as Vector2) + (p - (v.get("origin", Vector2.ZERO) as Vector2)) * drawn(id)

## How much a plan is drawn together, from west to east and from north to south.
static func drawn(id: String) -> Vector2:
	return VILLAGES[id].get("squeeze", Vector2.ONE * float(VILLAGES[id].scale))

## Where something on the plan stands: as far from its street as the plan has it (in true metres),
## along a street drawn together.
static func place(id: String, p: Vector2) -> Vector2:
	var best := INF
	var on := Vector2.ZERO
	for l: Array in sketch(id).LINES:
		if not is_way(id, l):
			continue
		var c := WorldLayout.line_closest(PackedVector2Array(l[3]), p)
		if float(c[0]) < best:
			best = c[0]
			on = c[1]
	var off := p - on
	var keep := off.limit_length(TRUE_OFFSET)
	return at(id, on) + keep + (off - keep) * drawn(id)

## Whether a line of the plan is one of the village's ways (its R4 at Hobbiton is the East Road itself).
static func is_way(id: String, l: Array) -> bool:
	return l[0] in WAY_KINDS and not (id in ["hobbiton", "bywater"] and l[1] == "R4") \
		and not (id == "bucklebury" and l[1] in ["R1", "R2", "R5", "R6"])

static var _ways: Array = []
## Every lane, street and footpath of the villages, like WorldLayout.streets: {village, kind, id,
## half, pts, box}. A lane that reaches the Road stops there.
static func ways() -> Array:
	if not _ways.is_empty():
		return _ways
	var out: Array = []
	for id: String in VILLAGES:
		for l: Array in sketch(id).LINES:
			if not is_way(id, l):
				continue
			var pts := PackedVector2Array()
			var line := PackedVector2Array(l[3])
			if id in SHIRE:
				line = _in_steps(line, 40.0)
			var gone := false
			# From the end nearest the village's middle outward, so the far end is the one cut off.
			var from: Vector2 = VILLAGES[id].get("origin", Vector2.ZERO)
			if line[-1].distance_to(from) < line[0].distance_to(from):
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

## A line with a point at least every `step` metres.
static func _in_steps(line: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in line.size() - 1:
		var n := maxi(1, int(ceil(line[i].distance_to(line[i + 1]) / step)))
		for k in n:
			out.append(line[i].lerp(line[i + 1], float(k) / n))
	out.append(line[-1])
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

## Metres from p to the Water or Bywater's pool (0 in them); INF far from both.
static func shire_water(p: Vector2) -> float:
	if p.x > -1700.0 or p.x < -3800.0:
		return INF
	return maxf(0.0, minf(WorldLayout.water_closest(p).x - WorldLayout.WATER_WIDTH * 0.5, p.distance_to(WorldLayout.BYWATER_POOL) - WorldLayout.BYWATER_POOL_RADIUS))

## Metres from p to the water that runs by a village.
static func wet_distance(id: String, p: Vector2) -> float:
	return water_distance(p) if id == "combe" else maxf(0.0, WorldLayout.brandywine_distance(p) - WorldLayout.BRANDYWINE_WIDTH * 0.5) if id == "bucklebury" else shire_water(p) if id in SHIRE else INF

static func _off_area(a: PackedVector2Array, p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, a):
		return 0.0
	var ring := a.duplicate()
	ring.append(a[0])
	return WorldLayout.line_closest(ring, p)[0]

static var _bridges: Array = []
## Where the villages' ways cross water, on a bridge each: [{village, pos, dir (the way it runs), half
## (its length's), width}]. Combe's is an old stone one, and so is Hobbiton's by the mill; footpaths
## go over on planks.
static func bridges() -> Array:
	if not _bridges.is_empty():
		return _bridges
	var out: Array = []
	for w: Dictionary in ways():
		var line := brook() if w.village == "combe" else PackedVector2Array(WorldLayout.THE_WATER) if w.village in SHIRE else PackedVector2Array()
		if w.village == "combe" and w.id != "R1":
			continue
		for i in w.pts.size() - 1:
			for j in line.size() - 1:
				var x: Variant = Geometry2D.segment_intersects_segment(w.pts[i], w.pts[i + 1], line[j], line[j + 1])
				if x != null and not out.any(func(b): return b.pos.distance_to(x) < 12.0):
					out.append({"village": w.village, "pos": x, "dir": (w.pts[i + 1] - w.pts[i]).normalized(), "half": 9.0,
						"width": 4.6 if w.kind != "path" else 2.0, "foot": w.kind == "path"})
	_bridges = out
	return out

## Combe's bridge: [middle, the way it runs].
static func bridge() -> Array:
	for b: Dictionary in bridges():
		if b.village == "combe":
			return [b.pos, b.dir]
	return []

## Height of a bridge's deck `along` metres from its middle, between its ends on the banks.
const HUMP := 1.0
static func deck_height(hm: HeightMap, b: Dictionary, along: float) -> float:
	var a: Vector2 = b.pos - b.dir * float(b.half)
	var c: Vector2 = b.pos + b.dir * float(b.half)
	var t := clampf(along / float(b.half), -1.0, 1.0)
	return lerpf(hm.height(a.x, a.y), hm.height(c.x, c.y), (t + 1.0) * 0.5) - 0.05 + (0.35 if b.foot else HUMP) * pow(cos(t * PI * 0.5), 2.0)

## How high one stands at p: on a bridge's deck where there is one, or on the ground.
static func stand_height(hm: HeightMap, p: Vector2) -> float:
	var y := hm.height(p.x, p.y)
	for b: Dictionary in bridges():
		if absf(p.x - b.pos.x) < 10.0 and absf(p.y - b.pos.y) < 10.0:
			var off: Vector2 = p - b.pos
			if absf(off.dot(b.dir)) < float(b.half) and absf(off.cross(b.dir)) < float(b.width) * 0.5 + 0.3:
				y = maxf(y, deck_height(hm, b, off.dot(b.dir)))
	return y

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
	if id in SHIRE:
		_shire_places(id, houses_, solid)
		solid.append_array(story_ground(id))
		for h: Dictionary in houses_:
			if h.kind == "house":
				plots_.append(_plot(h, Vector2(22.0, 26.0)))
		solid.append({"pos": WELLS[id], "size": Vector2(9.0, 9.0), "facing": 0.0})
	var list: Array = sketch(id).BUILDINGS.duplicate()
	list = list.filter(func(b): return b[1] != "") + list.filter(func(b): return b[1] == "")
	for b: Array in list:
		if not (WITHIN[id] as Rect2).has_point(b[2]):
			continue
		if id in SHIRE and b[1] in ["2", "4", "5", "7", "8", "9", "11"] or b[0] in ["ferry", "landing"]:
			continue      # (laid below, _shire_places)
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
				h.size = Vector2(9.0, 5.6) if id == "staddle" else Vector2(rng.randf_range(8.0, 11.5), rng.randf_range(5.2, 6.2))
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
			if id in SHIRE:      # no house of the rows stands off by itself across a field
				var on: Vector2 = nearest_way(h.pos, false)[0]
				if h.pos.distance_to(on) > 18.0 and h.pos.distance_to(on) < 60.0:
					h.pos = on + (h.pos - on).normalized() * rng.randf_range(9.0, 14.0)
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

# --- Hobbiton's and Bywater's own places -------------------------------------------------------

## Ground the tale needs (core/shire_plan.gd puts things there): no house, wall, bed or tree of the
## village stands on it. {pos, size, facing} each.
const OLD_GRANGE := {"pos": Vector2(-3100.0, -307.0), "size": Vector2(17.0, 8.5), "facing": 0.0}
const NEW_MILL := Vector2(-3068.0, -326.0)
const SEED_SHED := {"pos": Vector2(-2612.0, -286.0), "size": Vector2(9.0, 5.0), "facing": -2.3}
const COTTON_FARM := Vector2(-2607.0, -157.0)
const PARTY_TREE := Vector2(-3122.0, -406.0)
static func story_ground(id: String) -> Array:
	if id == "hobbiton":
		return [{"pos": OLD_GRANGE.pos, "size": Vector2(25.0, 23.0), "facing": 0.0}, {"pos": NEW_MILL + Vector2(0.0, 4.0), "size": Vector2(20.0, 22.0), "facing": 0.0},
			{"pos": PARTY_TREE + Vector2(0.0, 6.0), "size": Vector2(48.0, 44.0), "facing": 0.0, "open": true}, {"pos": WorldLayout.BAG_END + Vector2(0.0, 8.0), "size": Vector2(54.0, 22.0), "facing": 0.0, "open": true}]
	if id == "bywater":
		return [{"pos": SEED_SHED.pos, "size": Vector2(17.0, 17.0), "facing": SEED_SHED.facing}, {"pos": COTTON_FARM + Vector2(8.0, 8.0), "size": Vector2(48.0, 12.0), "facing": 0.0, "open": true}]
	if id == "bucklebury":      # Brandy Hall in its hill, its gardens, which lie open to the river, and Crickhollow
		return [{"pos": WorldLayout.BRANDY_HALL + Vector2(26.0, 0.0), "size": Vector2(136.0, 70.0), "facing": -PI * 0.5, "open": true},
			{"pos": WorldLayout.BRANDY_HALL + Vector2(-46.0, 0.0), "size": Vector2(112.0, 74.0), "facing": -PI * 0.5, "open": true},
			{"pos": ShirePlan.VILLAGES.crickhollow.centre, "size": Vector2(17.0, 13.0), "facing": 0.35}]
	return []

## The named places of the plan: the mill by the bridge, the Ivy Bush, the Green Dragon, Farmer
## Cotton's (whose yard and barn are south and east of it).
static func _shire_places(id: String, houses_: Array, solid: Array) -> void:
	var inn := {"size": Vector2(14.0, 8.0), "storeys": 2, "roof": "thatch", "kind": "inn_small", "village": id, "walls": "timber"}
	var made: Array = []
	if id == "hobbiton":
		made.append({"pos": Vector2(-3036.0, -334.0 + 10.2), "size": Vector2(9.0, 7.0), "facing": PI, "storeys": 2, "roof": "thatch", "kind": "mill", "village": id, "id": "4", "walls": "stone"})
		made.append(inn.merged({"pos": place(id, Vector2(250.0, 430.0)), "facing": -0.314, "id": "8", "name": "The Ivy Bush"}))
	elif id == "michel_delving":
		# The Mathom-house, a long low hall on the market's east side; and the inn across from it.
		made.append({"pos": Vector2(-4250.0, -170.0), "size": Vector2(30.0, 9.0), "facing": 0.0, "storeys": 1, "roof": "thatch", "kind": "hall", "village": id, "id": "2", "name": "The Mathom-house", "walls": "timber"})
		made.append(inn.merged({"pos": Vector2(-4366.0, -163.0), "facing": 0.0, "id": "7", "name": "The Market Inn", "size": Vector2(16.0, 8.5)}))
	elif id == "bucklebury":
		pass
	else:
		made.append(inn.merged({"pos": place(id, Vector2(1046.0, 460.0)), "facing": 2.967, "id": "9", "name": "The Green Dragon", "size": Vector2(17.0, 9.0)}))
		made.append({"pos": COTTON_FARM, "size": Vector2(13.0, 6.5), "facing": 0.0, "storeys": 1, "roof": "thatch", "kind": "house", "village": id, "id": "11", "walls": "lime"})
	for h: Dictionary in made:
		if h.kind == "inn_small":
			_face_way(h)
			_settle(h, solid, 2.0)
		if h.kind != "mill":
			solid.append({"pos": h.pos, "size": h.size + Vector2(14.0, 14.0), "facing": h.facing})
		houses_.append(h)
		solid.append(h)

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
	for p: Vector2 in TownPlan._rim(h):
		if wet_distance(h.village, p) < room:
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
		if way_distance(c, 6.0) < -0.5 or WorldLayout.road_distance(c) < 8.0 or water_distance(c) < 1.5 or shire_water(c) < 1.5:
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
	# Bag End near the top of the Hill, and Bagshot Row on the uphill side of its lane (Nos 1 to 3).
	out.append({"pos": WorldLayout.BAG_END, "facing": 0.0, "village": "hobbiton", "id": "1", "kind": "bag_end", "width": 9.0})
	for k in 3:
		var on: Vector2 = Vector2.ZERO
		for w: Dictionary in ways():
			if w.village == "hobbiton" and w.id == "R2":
				on = WorldLayout.line_closest(w.pts, at("hobbiton", Vector2(-126.0 + 43.0 * k, 104.0)))[1]
		var up := (WorldLayout.HOBBITON_HILL - on).normalized()
		out.append({"pos": on + up * (HOLE_BACK + 0.8), "facing": atan2(-up.x, -up.y), "village": "hobbiton", "id": "row%d" % (k + 1), "kind": "hole", "width": 6.0})
	out.append({"pos": WorldLayout.TOWN_HOLE, "facing": 0.0, "village": "michel_delving", "id": "town_hole", "kind": "town_hole", "width": 20.0})
	# The landlord's sister's, in the bank across the green from the Green Dragon.
	out.append({"pos": Vector2(-2494.0, -230.0), "facing": -PI * 0.5, "village": "bywater", "id": "sister", "kind": "hole", "width": 6.5})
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
				var hill: Vector2 = {"staddle": WorldLayout.HILL_TOP - q, "combe": Vector2(-1.0, 0.0), "hobbiton": WorldLayout.HOBBITON_HILL - q, "bywater": Vector2(0.0, -1.0), "michel_delving": Vector2(0.0, -1.0), "bucklebury": ShirePlan.buck_hill() - q}[w.village]
				if up.dot(hill) < 0.0:
					up = -up
				run += gap * (1.0 if not w.village in SHIRE else 1.0 + 0.7 * pow(fposmod(q.x * 12.9898 + q.y * 78.233, 1.0), 2.0))
				if q.distance_to(PARTY_TREE) < 55.0:      # (the Party Field lies open)
					continue
				if w.village == "combe" and absf(up.x) < 0.9:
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
			if id in SHIRE and not kind in ["green", "square"] and _way_through(id, a[1]):
				continue
			var w: Rect2 = FIELDS.get(id, WITHIN[id])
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

## Whether a lane of either Shire village runs through a field of the plan (it is then left out).
static func _way_through(id: String, ring: Array) -> bool:
	var there := PackedVector2Array()
	for p: Vector2 in ring:
		there.append(at(id, p))
	return ways().any(func(w): return w.kind != "path" and Array(w.pts).any(func(p): return Geometry2D.is_point_in_polygon(p, there)))

## The well on a village's green, or INF.
const WELLS := {"hobbiton": Vector2(-3019.0, -297.0), "bywater": Vector2(-2518.0, -238.0), "michel_delving": Vector2(-4316.0, -128.0), "bucklebury": Vector2(-1468.0, 722.0)}
static func well(id: String) -> Vector2:
	if WELLS.has(id):
		return WELLS[id]
	for b: Array in sketch(id).BUILDINGS:
		if b[0] == "well":
			return at(id, b[2])
	return Vector2.INF

## Whether nothing of the village stands within `room` of p (for walls, trees, beds and ricks).
static func _free(id: String, p: Vector2, room: float, off_way: float) -> bool:
	if way_distance(p, 8.0) < off_way or WorldLayout.road_distance(p) < 8.0 or WorldLayout.town_ellipse(p) < 1.15:
		return false
	if wet_distance(id, p) < room:
		return false
	for h: Dictionary in story_ground(id):
		if TownPlan._near_box(h, p) < room:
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
		var kind := "stone" if id == "combe" and k % 4 != 3 else "hedge" if id in SHIRE and k % 5 != 4 else "rails"
		runs.append_array(TownPlan.plot_runs(list[k], kind, k))
	for kind: String in ["orchard", "pasture", "field"]:
		for a: PackedVector2Array in areas(id, kind):
			var ring := a.duplicate()
			ring.append(a[0])
			runs.append([ring, "hedge" if id in SHIRE else "stone" if id == "combe" or (id == "staddle" and kind != "orchard") else "rails", -1])
	if id == "hobbiton":      # Bag End's hedge, with its gate into the lane
		var ring := PackedVector2Array()
		for l: Array in sketch(id).LINES:
			if l[0] == "hedge" and l[2] == 4.5 and (l[3][0] as Vector2).distance_to(Vector2(-60.0, 38.0)) < 1.0:
				for p: Vector2 in l[3]:
					ring.append(at(id, p))
		if not ring.is_empty():
			runs.append([ring, "hedge", -2])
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
	if id in SHIRE:        # willows by the Water and round the Pool
		var w: Rect2 = WITHIN[id]
		var frame := Rect2(at(id, w.position), w.size * drawn(id))
		for i in WorldLayout.THE_WATER.size() - 1:
			var a: Vector2 = WorldLayout.THE_WATER[i]
			var b: Vector2 = WorldLayout.THE_WATER[i + 1]
			for k in int(a.distance_to(b) / 15.0):
				var p := a.lerp(b, (k + rng.randf()) * 15.0 / a.distance_to(b)) + (b - a).normalized().orthogonal() * rng.randf_range(6.5, 11.0) * (1.0 if k % 2 == 0 else -1.0)
				if frame.has_point(p) and rng.randf() < 0.6 and free.call(p, 2.2) and bridges().all(func(q): return p.distance_to(q.pos) > 13.0):
					out.append({"pos": p, "size": rng.randf_range(5.0, 10.0), "kind": "great"})
		for k in 260:          # and single trees over the slopes and the meadows, as the plan has them
			var p := frame.position + frame.size * Vector2(rng.randf(), rng.randf())
			if not (areas(id, "green") + areas(id, "square")).any(func(g): return Geometry2D.is_point_in_polygon(p, g)) and p.distance_to(WorldLayout.BAG_END) > 45.0 and way_distance(p, 12.0) > 6.0 and free.call(p, 5.0):
				out.append({"pos": p, "size": rng.randf_range(4.5, 13.0), "kind": "great" if k % 4 != 0 else "fruit"})
		if id == "bywater":
			for k in 16:
				var p := WorldLayout.BYWATER_POOL + Vector2.from_angle(TAU * (k + rng.randf() * 0.6) / 16.0) * (WorldLayout.BYWATER_POOL_RADIUS + rng.randf_range(3.5, 9.0))
				if rng.randf() < 0.6 and free.call(p, 2.5):
					out.append({"pos": p, "size": rng.randf_range(5.0, 10.0), "kind": "great"})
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
	var out: Array = []
	if id == "hobbiton":       # Bag End's garden, either side of the path to the gate
		for row: Array in [[9.0, 5.0, [4.5, 6.2, 7.9, 13.0, 14.7, 16.4, 18.1, -4.5, -6.2]], [17.0, 6.0, [5.5, 7.2, 8.9, 14.0, 15.7, 17.4, -34.0, -32.3]]]:
			for x: float in row[2]:
				out.append({"pos": WorldLayout.BAG_END + Vector2(x, row[0]), "size": Vector2(1.0, row[1]), "facing": 0.0})
	if id == "bucklebury":     # Brandy Hall's gardens, in rows below the lane, with the way to the ferry between them
		for col in 4:
			for z: float in [-48.0, -36.0, -24.0, 32.0, 44.0]:
				out.append({"pos": WorldLayout.BRANDY_HALL + Vector2(-24.0 - 2.6 * col, z), "size": Vector2(1.1, 9.0), "facing": 0.0})
	return out + TownPlan.lay_beds(plots(id), int(VILLAGES[id].seed) + 9, func(b: Dictionary) -> bool:
		return _off_ways(b) and _off_holes(b, 1.0) and _free(id, b.pos, 1.2, 0.5) and not TownPlan.touches(b, _lay(id).houses + _lay(id).works, 0.7) and not trees(id).any(func(t): return TownPlan._near_box(b, t.pos) < 0.8))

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
		mark.call(VILLAGES[id].centre, 95.0 if id == "bucklebury" else 40.0)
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
	var farms := FarmPlan.lived_ground()      # the farms, huts and hamlets between
	for q: Array in farms[0]:
		mark.call(q[0], q[1])
	for a: PackedVector2Array in farms[1]:
		var box := Rect2(a[0], Vector2.ZERO)
		for p: Vector2 in a:
			box = box.expand(p)
		for j in int(box.size.y / 4.0) + 1:
			for i in int(box.size.x / 4.0) + 1:
				var p := box.position + Vector2(i, j) * 4.0
				if Geometry2D.is_point_in_polygon(p, a):
					lived[Vector2i((p / LIVED_CELL).floor())] = true
	for p: Vector2 in brook():
		mark.call(p, 9.0)
	mark.call(mere(), MERE_RADIUS + 8.0)
	return lived
