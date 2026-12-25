## Layout of the land: Bree-land (4 x 4 km round Bree) and, from chapter 2, the Road east past
## the Midgewater and Weathertop to the Last Bridge and Rivendell; from 21 Dec 2026 the Shire and
## the west (Buckland, the Old Forest, the Brandywine, Hobbiton, Michel Delving), at the same scale.
## Pure data and geometry helpers. No nodes, no scene access, so it can be tested headless.
## Axes: +X is east, -Z is north, +Y is up. One unit is one metre.
class_name WorldLayout
extends RefCounted

## The land is a rectangle from MIN to MAX (it can grow east along the Road, chapter by chapter).
const MIN := Vector2(-10240.0, -2048.0)
const EXTENT := Vector2(18432.0, 4096.0)   # metres east-west, north-south
const MAX := MIN + EXTENT
const EDGE_RISE := 380.0        # the rim zone: no herds, camps or tests of the Road this near the edge
const EDGE_WALL := 30.0         # an unseen wall keeps the hero this far inside the land

## The country round about, as in the books (no mountains anywhere near: the Misty Mountains lie
## far beyond the eastern edge). The land carries on past the edges to the horizon (world/horizon.gd).
## The Barrow-downs: bare rounded downs south-west of Bree, south of the Road, crowned with barrows.
## They lie between the Old Forest (west) and Bree, south of the Road.
const BARROW_DOWNS := Vector2(-640.0, 1320.0)
const BARROW_DOWNS_RADII := Vector2(420.0, 760.0)
const BARROW_DOWNS_HEIGHT := 75.0
const BARROWS := [Vector2(-660.0, 960.0), Vector2(-540.0, 1240.0), Vector2(-740.0, 1460.0), Vector2(-600.0, 1700.0)]

## The west (21 Dec 2026), at the same scale as the east (about 32 m to the books' mile).
## The Brandywine (the Baranduin): a broad slow river running south, the Shire's eastern border,
## crossed by the Road at the Brandywine Bridge.
const BRANDYWINE_X := -1640.0
const BRANDYWINE_WIDTH := 46.0
const BRANDYWINE_LEVEL := 9.0
const BRANDYWINE_VALLEY := 420.0
## Buckland: the east bank south of the Bridge, between the river and the High Hay, a great hedge
## that keeps out the Old Forest. Brandy Hall stands on Buck Hill above the river.
const BUCKLAND_Z := Vector2(170.0, 1250.0)      # its north and south ends
const HIGH_HAY_OFF := 390.0                       # the Hay's distance east of the river
const BRANDY_HALL := Vector2(-1440.0, 620.0)     # the middle of its three front doors
## The Old Forest: old, close, unfriendly trees east of the Hay, west of the Barrow-downs.
const OLD_FOREST := Vector2(-1010.0, 760.0)
const OLD_FOREST_RADII := Vector2(265.0, 560.0)
## The Water: a small river that rises north-west of Hobbiton, runs past the Hill and through
## Bywater's pool, and east to the Brandywine north of the Bridge.
const THE_WATER := [Vector2(-3760.0, -900.0), Vector2(-3700.0, -610.0), Vector2(-3590.0, -380.0), Vector2(-3370.0, -341.0),
	Vector2(-3060.0, -336.5), Vector2(-2932.0, -324.0), Vector2(-2779.0, -335.5), Vector2(-2626.0, -330.0),
	Vector2(-2512.0, -315.0), Vector2(-2366.0, -305.0), Vector2(-1960.0, -270.0), Vector2(-1720.0, -300.0)]
const WATER_WIDTH := 8.0
## Hobbiton, laid out from Marcus's plan (docs/town_plans/hobbiton_bywater.md; core/village_plan.gd):
## the wide Hill, with Bag End dug into its south side near the top; rows of holes round its foot;
## the Water, the bridge and the mill below it.
const HOBBITON_HILL := Vector2(-3060.0, -580.0)
const HOBBITON_HILL_HEIGHT := 32.0
const HOBBITON_HILL_RADIUS := 250.0
const BAG_END := HOBBITON_HILL + Vector2(0.0, 42.0)
const HOBBITON := Vector2(-3036.0, -300.0)       # the crossroads by the bridge and the mill
## Bywater, by its pool on the Water, between Hobbiton and the Road; the lane before the Green Dragon.
const BYWATER := Vector2(-2552.0, -228.0)
const BYWATER_POOL := Vector2(-2566.0, -328.0)
const BYWATER_POOL_RADIUS := 44.0
## Frogmorton and the Three-Farthing Stone, and Michel Delving under the White Downs.
const FROGMORTON := Vector2(-2240.0, 120.0)
const MICHEL_DELVING := Vector2(-4300.0, -146.0)     # its market place
const TOWN_HOLE := Vector2(-4300.0, -226.0)          # at the foot of the scarp, at the head of the street
const WHITE_DOWNS := Vector2(-4450.0, -655.0)
const WHITE_DOWNS_RADII := Vector2(760.0, 460.0)
const WHITE_DOWNS_HEIGHT := 55.0
## The far west (22 Dec 2026; Marcus chose "Finish the tale to the last ship"): past Michel Delving
## the Far Downs, then the Tower Hills with the three white Elf-towers on their crest, and the
## Grey Havens on the Gulf of Lhun at the Road's end. The sea fills the land's western edge.
const FAR_DOWNS := Vector2(-6750.0, -150.0)
const FAR_DOWNS_RADII := Vector2(520.0, 1100.0)
const FAR_DOWNS_HEIGHT := 42.0
const TOWER_HILLS := Vector2(-8000.0, -250.0)
const TOWER_HILLS_RADII := Vector2(600.0, 1300.0)
const TOWER_HILLS_HEIGHT := 95.0
## The three towers along the crest north of the Road; the tallest, Elostirion, in the middle.
const ELF_TOWERS := [Vector2(-8040.0, -580.0), Vector2(-7990.0, -390.0), Vector2(-8060.0, -210.0)]
const SEA_LEVEL := 0.0
const COAST_X := -9330.0        # the shore's mean line; the Gulf lies west of it
const MITHLOND := Vector2(-9300.0, 70.0)    # the Havens, at the shore where the Road ends
const MITHLOND_FLAT := 130.0               # a level shelf of land for the quays and halls
## The shore's line at z: wandering a little, with the Havens' bay cut into it.
static func coast_x(z: float) -> float:
	return COAST_X + sin(z / 640.0) * 90.0 + sin(z / 210.0) * 25.0
## How far west of the shore p lies (negative inland).
static func sea_depth(p: Vector2) -> float:
	return coast_x(p.y) - p.x
## The Green Hill Country: wooded hills south of the Road in the middle of the Shire.
const GREEN_HILLS := Vector2(-2400.0, 760.0)
const GREEN_HILLS_RADII := Vector2(640.0, 440.0)
const GREEN_HILLS_HEIGHT := 60.0
## Where the Shire is (0 east of the Brandywine, 1 well west of it): gentle, farmed, lived-in land.
static func shire(p: Vector2) -> float:
	return 1.0 - smoothstep(brandywine_x(p.y) - 240.0, brandywine_x(p.y) - 40.0, p.x)
## The South Downs: long grassy downs to the south-east of Bree, south of the Road.
const SOUTH_DOWNS := Vector2(1300.0, 2400.0)
const SOUTH_DOWNS_RADII := Vector2(1900.0, 950.0)
const SOUTH_DOWNS_HEIGHT := 100.0
## The Trollshaws: steep wooded hills beyond the Last Bridge.
const TROLLSHAWS_X := 5650.0
const TROLLSHAWS_END := 7600.0
## Up in the hills north of the Road: the clearing where three trolls stand turned to stone.
const TROLL_CLEARING := Vector2(6480.0, -560.0)
const TROLL_CLEARING_RADIUS := 26.0
## Combe: the village in a deep valley east of Bree-hill.
const COMBE := Vector2(1420.0, -160.0)   # the bridge over Combe's brook, in the dale's middle
## The Greenway: the old North-South Road, grass-grown, crossing the East Road just west of Bree.
const GREENWAY := [Vector2(-640.0, -2300.0), Vector2(-470.0, -1300.0), Vector2(-360.0, -500.0), Vector2(-380.0, 46.0), Vector2(-420.0, 700.0), Vector2(-620.0, 1500.0), Vector2(-900.0, 2300.0)]

## Bree, laid out at full size from Marcus's plan (docs/town_plans, core/bree_sketch.gd; 24 Dec 2026).
## The plan's origin, the Road before the Prancing Pony, stands here; the West-gate stays where it was.
const BREE := Vector2(152.0, 62.0)
## Bree-hill: the town lies on its western slope, the Road bends round its foot.
const HILL_TOP := BREE + Vector2(520.0, -150.0)
const HILL_HEIGHT := 100.0
const HILL_RADIUS := 640.0
## Its height at so many metres from the top (the plan's contours; a tenth narrower north to south).
const HILL_CUT := [Vector2(0.0, 100.0), Vector2(130.0, 92.0), Vector2(240.0, 75.0), Vector2(350.0, 55.0), Vector2(460.0, 33.0), Vector2(560.0, 11.0), Vector2(660.0, 0.0)]

## The town of Bree, ringed by a deep dike with a thick hedge on its inner side: more than half a
## circle, from the hill and back to it. Its middle, and about how far the dike lies from it.
const TOWN_CENTRE := BREE + Vector2(20.0, -40.0)
const TOWN_RADII := Vector2(402.0, 430.0)
## The town's edge on the hill, where there is no dike (from the dike's south end to its north end).
const TOWN_HILL_SIDE := [Vector2(452.0, 60.0), Vector2(440.0, -60.0), Vector2(420.0, -180.0), Vector2(385.0, -290.0), Vector2(310.0, -380.0)]

## The Great East Road, west to east. It enters Bree by the West-gate, leaves by the South-gate,
## and bends round the southern foot of the hill before running on east.
const ROAD := [
	Vector2(-9250.0, 70.0),    # the Road's end, at the gates of the Grey Havens
	Vector2(-8800.0, 40.0),
	Vector2(-8350.0, 80.0),
	Vector2(-7980.0, 130.0),   # over the saddle of the Tower Hills, south of the towers
	Vector2(-7500.0, 60.0),
	Vector2(-6950.0, 110.0),   # through the Far Downs
	Vector2(-6300.0, 40.0),
	Vector2(-5400.0, 110.0),
	Vector2(-4700.0, 60.0),
	Vector2(-4250.0, 130.0),   # past Michel Delving
	Vector2(-3700.0, 60.0),    # Waymeet
	Vector2(-3200.0, 20.0),
	Vector2(-2880.0, -10.0),   # by Bywater
	Vector2(-2500.0, 60.0),
	Vector2(-2240.0, 90.0),    # Frogmorton
	Vector2(-1900.0, 100.0),
	Vector2(-1640.0, 105.0),   # over the Brandywine Bridge
	Vector2(-1300.0, 90.0),
	Vector2(-700.0, 60.0),
	Vector2(-260.0, 40.0),
	Vector2(-210.0, 32.0),   # West-gate
	Vector2(-107.3, 36.6),
	Vector2(-48.0, 40.0),
	Vector2(-8.9, 43.2),
	Vector2(42.0, 48.7),
	Vector2(92.0, 54.0),
	Vector2(133.0, 57.5),
	Vector2(152.0, 62.0),
	Vector2(167.2, 67.0),
	Vector2(182.6, 73.0),
	Vector2(197.7, 81.5),
	Vector2(212.0, 94.0),
	Vector2(225.4, 111.5),
	Vector2(244.4, 144.9),
	Vector2(262.0, 182.0),
	Vector2(272.7, 208.0),
	Vector2(297.0, 277.4),
	Vector2(321.2, 346.6),
	Vector2(343.0, 396.0),   # South-gate
	Vector2(370.6, 443.5),
	Vector2(412.0, 482.0),
	Vector2(478.8, 514.8),
	Vector2(572.0, 532.0),
	Vector2(712.0, 514.0),
	Vector2(852.0, 480.0),
	Vector2(1152.0, 352.0),
	Vector2(1400.0, 180.0),
	Vector2(2100.0, 120.0),
	Vector2(2700.0, 90.0),
	Vector2(3150.0, 110.0),    # under Weathertop's southern feet
	Vector2(3700.0, 70.0),
	Vector2(4500.0, 140.0),
	Vector2(5200.0, 180.0),
	Vector2(5420.0, 185.0),    # over the Last Bridge
	Vector2(5820.0, 150.0),
	Vector2(6120.0, 70.0),     # into the Trollshaws, along a valley between wooded hills
	Vector2(6430.0, 105.0),
	Vector2(6760.0, 30.0),
	Vector2(7100.0, 55.0),
	Vector2(7480.0, -10.0),
	Vector2(7900.0, 20.0),
	Vector2(8300.0, -20.0),
]
const ROAD_WIDTH := 7.0
const OLD_ROAD_START := 6       # where the Road began before the far west (its swings keep their places)
const WEST_GATE_INDEX := 20
const SOUTH_GATE_INDEX := 38
## The Road's long swings are laid out by distance along it. Bree's longer way through must not move
## the swings of the whole Road east of it, so between the West-gate and here they are stretched.
const SWING_KEEP := Vector2(2100.0, 120.0)
const SWING_KEEP_AT := 8578.92

## Chapter 2's land east of Bree (scale: the Road from Hobbiton to Rivendell is a 45-60 minute walk).
## Weathertop: a bald hill just north of the Road, about 3 km east of Bree, a ring of stone on top.
const WEATHERTOP := Vector2(3150.0, -170.0)
const WEATHERTOP_HEIGHT := 115.0
const WEATHERTOP_RADIUS := 230.0
const WEATHERTOP_SUMMIT := 34.0          # the flat crown, ringed by the broken tower's stones
## The dell under Weathertop's north-west side, where travellers camp.
const WEATHERTOP_DELL := Vector2(3020.0, -330.0)
## The Weather Hills run north from Weathertop, a ridge of bare hills.
const WEATHER_HILLS := [Vector2(3150.0, -170.0), Vector2(3260.0, -800.0), Vector2(3210.0, -1400.0), Vector2(3380.0, -2100.0)]
const WEATHER_HILLS_HEIGHT := 80.0
const WEATHER_HILLS_WIDTH := 230.0
## The Midgewater Marshes, north of the Road where the Chetwood ends: reeds, pools and midges.
const MIDGEWATER := Vector2(2150.0, -560.0)
const MIDGEWATER_RADII := Vector2(520.0, 330.0)
## The Forsaken Inn: the roofless shell of an old inn, a day east of Bree on the Road.
const FORSAKEN_INN := Vector2(1560.0, 186.0)
## The Mitheithel (the Hoarwell) runs south across the Road, crossed by the Last Bridge.
const RIVER_X := 5300.0
const RIVER_WIDTH := 34.0
const RIVER_LEVEL := 6.0
const LAST_BRIDGE := Vector2(5300.0, 182.0)
const BRIDGE_HALF_SPAN := RIVER_WIDTH * 0.5 + 20.0   # the deck reaches this far each side of the stream
const RIVER_VALLEY := 450.0     # the river's valley falls gently over this many metres to its banks

## The Loudwater (the Bruinen) comes down from the north-east out of the hills and runs south-west;
## the Road crosses it at the Ford, wide and stony and shallow, before climbing toward Rivendell.
const LOUDWATER_X := 7860.0
const LOUDWATER_WIDTH := 24.0
const LOUDWATER_LEVEL := 26.0
const LOUDWATER_VALLEY := 320.0
const FORD_REACH := 26.0        # along the Road either side of the Ford, the banks come down gently

## Rivendell: a deep, hidden valley of the Loudwater cut into high moorland north-east of the
## Ford; the house of Elrond on a shelf above the east bank.
const RIVENDELL_HIGH := Vector2(8010.0, -780.0)   # the middle of the high land round the valley
const RIVENDELL_HOUSE := Vector2(8082.0, -590.0)
const RIVENDELL_SHELF := 24.0                       # its middle, where the house itself stands
const RIVENDELL_FLOOR := LOUDWATER_LEVEL + 12.0     # how high the house stands: terraces go down from it

## The Chetwood lies east and north-east of the hill.
const CHETWOOD_CENTRE := Vector2(1200.0, -900.0)
const CHETWOOD_RADIUS := 1100.0

static func west_gate() -> Vector2:
	return ROAD[WEST_GATE_INDEX]

static func south_gate() -> Vector2:
	return ROAD[SOUTH_GATE_INDEX]

## Where the player starts: on the Road west of Bree, looking east at the town and hill.
static func start_position() -> Vector2:
	return road_closest(Vector2(-620.0, 58.0))[1]

## Where the ruffians camp (chapter 1, Trouble on the Archet Road): an old woodcutters' clearing
## inside the Chetwood, east of Bree, about a kilometre from the town and away from the Road.
## Every camp in the wild (chapter 1): Ulbert's ruffians, and Ferny's friends holding stolen
## ponies (Ponies off the Tether) on the south-west edge of the Chetwood. Each is a level clearing.
const CAMP_CLEARING := 16.0      # metres kept free of trees round a camp
const CAMPS := {
	"ulbert": Vector2(925.0, -585.0),
	"pony_thieves": Vector2(1150.0, -95.0),
}
static func camp(id: String) -> Vector2:
	return CAMPS[id]

static func brigand_camp() -> Vector2:
	return CAMPS["ulbert"]

## A wolf pack's den in the wild west of the start, away from Bree (the brigands lie east, toward
## the town): a traveller who goes the other way, or strays off the Road there, meets the pack.
static func wolf_den() -> Vector2:
	var c: Vector2 = road_closest(Vector2(-820.0, 0.0))[1]
	return c + Vector2(0, 38.0)

## The town's edge round its middle, as a distance for each of RING_STEPS directions.
const RING_STEPS := 1440
static var _ring := PackedFloat32Array()
static var _dike := PackedVector2Array()

## The dike's line, from the hill's north side round the west and south and back to the hill.
static func dike_line() -> PackedVector2Array:
	if _dike.is_empty():
		var out := PackedVector2Array()
		for l: Array in BreeSketch.LINES:
			if l[0] == "dike":
				for p: Vector2 in l[3]:
					out.append(BREE + p)
		_dike = out
	return _dike

static func _build_ring() -> void:
	var edge := dike_line().duplicate()
	for p: Vector2 in TOWN_HILL_SIDE:
		edge.append(BREE + p)
	var ring := PackedFloat32Array()
	for k in RING_STEPS:
		var a := TAU * k / RING_STEPS
		var dir := Vector2(cos(a), sin(a))
		var best := 0.0
		for i in edge.size():
			var hit: Variant = Geometry2D.segment_intersects_segment(TOWN_CENTRE, TOWN_CENTRE + dir * 2000.0, edge[i], edge[(i + 1) % edge.size()])
			if hit != null:
				best = maxf(best, TOWN_CENTRE.distance_to(hit))
		ring.append(best)
	_ring = ring

## How far out p lies as a share of the way to the town's edge: < 1 inside, 1 on the dike, > 1 outside.
static func town_ellipse(p: Vector2) -> float:
	if _ring.is_empty():
		_build_ring()
	var d := p - TOWN_CENTRE
	var f := fposmod(d.angle() / TAU, 1.0) * RING_STEPS
	var i := int(f) % RING_STEPS
	return d.length() / lerpf(_ring[i], _ring[(i + 1) % RING_STEPS], f - floorf(f))

## Metres from p to the dike's line (not the open side on the hill).
static func dike_distance(p: Vector2) -> float:
	var line := dike_line()
	var best := INF
	for i in line.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best

## The hedge on the dike's inner side, points about a metre apart.
const HEDGE_IN := 0.972
static func hedge_line() -> PackedVector2Array:
	var out := PackedVector2Array()
	var line := dike_line()
	for i in line.size() - 1:
		var a := TOWN_CENTRE + (line[i] - TOWN_CENTRE) * HEDGE_IN
		var b := TOWN_CENTRE + (line[i + 1] - TOWN_CENTRE) * HEDGE_IN
		var n := maxi(1, int(round(a.distance_to(b))))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	return out

## Bree's streets, lanes and paths (not the Road): [{kind, id, half (width), pts, box}].
static var _streets: Array = []
static func streets() -> Array:
	if _streets.is_empty():
		var out: Array = []
		for l: Array in BreeSketch.LINES:
			if not l[0] in ["street", "lane", "path"] or l[1] == "R3":   # R3 is the Greenway
				continue
			var pts := PackedVector2Array()
			var box := Rect2(BREE + (l[3][0] as Vector2), Vector2.ZERO)
			for p: Vector2 in l[3]:
				pts.append(BREE + p)
				box = box.expand(BREE + p)
			out.append({"kind": l[0], "id": l[1], "half": float(l[2]) * 0.5, "pts": pts, "box": box})
		_streets = out
	return _streets

## The nearest point on a line of points: [distance, point].
static func line_closest(pts: PackedVector2Array, p: Vector2) -> Array:
	var best := INF
	var at := Vector2.ZERO
	for i in pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		var d := p.distance_squared_to(q)
		if d < best:
			best = d
			at = q
	return [sqrt(best), at]

## Metres from p to the edge of the nearest street, lane or path of Bree (negative on it); INF if
## none is within `reach`.
## The nearest point of the Road's or a street's middle.
static func nearest_way(p: Vector2) -> Vector2:
	var at: Vector2 = road_closest(p)[1]
	for s: Dictionary in streets():
		var c := line_closest(s.pts, p)
		if (c[1] as Vector2).distance_to(p) < at.distance_to(p):
			at = c[1]
	return at

static func street_distance(p: Vector2, reach := 60.0) -> float:
	var best := INF
	for s: Dictionary in streets():
		if (s.box as Rect2).grow(reach).has_point(p):
			best = minf(best, float(line_closest(s.pts, p)[0]) - float(s.half))
	return best if best <= reach else INF

static func is_inside_town(p: Vector2) -> bool:
	return town_ellipse(p) < 1.0

## Closest point on the Road to p. Returns [distance, closest_point, segment_index, t].
## The Road as travelled: a winding line through the ROAD points (an old cart road, not a
## surveyor's line). Between the gates it keeps Bree's streets; out in the country it swings in
## long curves with smaller bends on them, most in the empty lands east. Built once, cached.
const PATH_STEP := 4.0
const MEANDER := 20.0           # metres: the largest swing either side of the line through the points
const _GRID := 64.0
static var _path := PackedVector2Array()
static var _path_s := PackedFloat32Array()   # distance along the Road at each path point
static var _grid := {}                        # Vector2i -> PackedInt32Array of segment starts

static func road_path() -> PackedVector2Array:
	if _path.is_empty():
		_build_path()
	return _path

## How far the Road may swing from its line here: none in and near Bree or on the Last Bridge.
static func meander_amount(p: Vector2) -> float:
	var town := smoothstep(450.0, 900.0, minf(p.distance_to(TOWN_CENTRE), p.distance_to(Vector2(40.0, 10.0))))
	var bridge := smoothstep(110.0, 260.0, p.distance_to(LAST_BRIDGE))
	var edge := smoothstep(0.0, 200.0, rim_distance(p))
	return town * bridge * edge

static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)

static func _build_path() -> void:
	var raw := PackedVector2Array()
	var straight := PackedByteArray()
	var n_pts := ROAD.size()
	var start_j := 0
	for i in range(n_pts - 1):
		var p0: Vector2 = ROAD[maxi(i - 1, 0)] if i != OLD_ROAD_START else ROAD[i]
		var p1: Vector2 = ROAD[i]
		var p2: Vector2 = ROAD[i + 1]
		var p3: Vector2 = ROAD[mini(i + 2, n_pts - 1)]
		var in_town := i >= WEST_GATE_INDEX and i < SOUTH_GATE_INDEX
		var n := maxi(1, int(ceil(p1.distance_to(p2) / PATH_STEP)))
		if i == OLD_ROAD_START:
			start_j = raw.size()
		for k in range(n):
			var t := float(k) / n
			raw.append(p1.lerp(p2, t) if in_town else _catmull(p0, p1, p2, p3, t))
			straight.append(1 if in_town else 0)
	raw.append(ROAD[n_pts - 1])
	straight.append(0)
	# Swing it: long curves with shorter bends on them, by distance along the Road.
	var s := 0.0
	var s0 := 0.0
	var gate_s := 0.0
	var keep_s := 0.0
	for j in range(1, raw.size()):
		s += raw[j].distance_to(raw[j - 1])
		if raw[j].distance_to(ROAD[WEST_GATE_INDEX]) < 0.01:
			gate_s = s
		elif raw[j].distance_to(SWING_KEEP) < 0.01:
			keep_s = s
	s = 0.0
	for j in range(1, start_j + 1):
		s0 += raw[j].distance_to(raw[j - 1])
	_path.resize(raw.size())
	_path_s.resize(raw.size())
	for j in raw.size():
		if j > 0:
			s += raw[j].distance_to(raw[j - 1])
		var q := raw[j]
		if straight[j] == 0:
			var a := raw[maxi(j - 1, 0)]
			var b := raw[mini(j + 1, raw.size() - 1)]
			var dir := (b - a).normalized()
			var side := Vector2(-dir.y, dir.x)
			var sw := s - s0
			if s > gate_s:
				var gate_sw := gate_s - s0
				sw = SWING_KEEP_AT + s - keep_s if s > keep_s else remap(s, gate_s, keep_s, gate_sw, SWING_KEEP_AT)
			var w := sin(sw / 170.0 + 1.3) * 0.5 + sin(sw / 70.0 + 0.4) * 0.33 + sin(sw / 31.0 + 2.1) * 0.17
			q += side * w * MEANDER * meander_amount(q)
		_path[j] = q
	# Distance along the Road as it is drawn (after the swings), so road_along() matches walking it.
	var walked := 0.0
	for j in _path.size():
		if j > 0:
			walked += _path[j].distance_to(_path[j - 1])
		_path_s[j] = walked
	_grid.clear()
	for j in range(_path.size() - 1):
		var a := _path[j]
		var b := _path[j + 1]
		var c0 := Vector2i(floori(minf(a.x, b.x) / _GRID), floori(minf(a.y, b.y) / _GRID))
		var c1 := Vector2i(floori(maxf(a.x, b.x) / _GRID), floori(maxf(a.y, b.y) / _GRID))
		for cy in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				var key := Vector2i(cx, cy)
				if not _grid.has(key):
					_grid[key] = PackedInt32Array()
				var arr: PackedInt32Array = _grid[key]
				arr.append(j)
				_grid[key] = arr

## [distance, closest point, path segment index, t along it] to the Road's centre line.
static func road_closest(p: Vector2) -> Array:
	if _path.is_empty():
		_build_path()
	var best_d := INF
	var best_p := Vector2.ZERO
	var best_i := 0
	var best_t := 0.0
	var cell := Vector2i(floori(p.x / _GRID), floori(p.y / _GRID))
	for ring in range(1, 5):
		for cy in range(cell.y - ring, cell.y + ring + 1):
			for cx in range(cell.x - ring, cell.x + ring + 1):
				if ring > 1 and absi(cy - cell.y) < ring and absi(cx - cell.x) < ring:
					continue   # the inner cells were searched on the last ring
				var segs = _grid.get(Vector2i(cx, cy))
				if segs == null:
					continue
				for j in segs:
					var a := _path[j]
					var ab := _path[j + 1] - a
					var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
					var c := a + ab * t
					var d := p.distance_to(c)
					if d < best_d:
						best_d = d
						best_p = c
						best_i = j
						best_t = t
		# Anything nearer than the searched square's inner edge is found for certain.
		if best_d <= (ring - 0.0) * _GRID:
			break
	if best_d == INF:
		# Far from the Road: the line through its points is near enough.
		for i in range(ROAD.size() - 1):
			var a: Vector2 = ROAD[i]
			var ab: Vector2 = ROAD[i + 1] - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d := p.distance_to(a + ab * t)
			if d < best_d:
				best_d = d
				best_p = a + ab * t
	return [best_d, best_p, best_i, best_t]

static func road_distance(p: Vector2) -> float:
	return road_closest(p)[0]

## Distance along the Road from its west end to the point of it nearest p.
static func road_along(p: Vector2) -> float:
	return road_along_at(road_closest(p))

## The same, from what road_closest gave.
static func road_along_at(rc: Array) -> float:
	var j: int = rc[2]
	return lerpf(_path_s[j], _path_s[mini(j + 1, _path_s.size() - 1)], rc[3])

## The Road's point `s` metres along it from its west end (the inverse of road_along).
static func road_at(s: float) -> Vector2:
	var path := road_path()
	for j in range(path.size() - 1):
		if s <= _path_s[j + 1] or j == path.size() - 2:
			var seg := maxf(_path_s[j + 1] - _path_s[j], 0.001)
			return path[j].lerp(path[j + 1], clampf((s - _path_s[j]) / seg, 0.0, 1.0))
	return path[0]

## Points along the Road every `step` metres, for building meshes and tests.
static func road_samples(step: float) -> PackedVector2Array:
	var path := road_path()
	var out := PackedVector2Array()
	var carry := 0.0
	out.append(path[0])
	for j in range(path.size() - 1):
		var a := path[j]
		var b := path[j + 1]
		var seg := a.distance_to(b)
		var at := step - carry
		while at <= seg:
			out.append(a.lerp(b, at / seg))
			at += step
		carry = seg - (at - step)
	if out[out.size() - 1] != path[path.size() - 1]:
		out.append(path[path.size() - 1])
	return out

## Half the Road's width where it passes p: broad and well kept by Bree, narrower and more
## grass-grown the further east it runs into the empty lands, never quite the same for long.
static func road_half_width(p: Vector2) -> float:
	var east := smoothstep(900.0, 3400.0, p.x)
	var wobble := sin(p.x / 53.0 + p.y / 71.0) * 0.35 + sin(p.x / 19.0 - p.y / 23.0) * 0.15
	return ROAD_WIDTH * 0.5 * lerpf(1.0, 0.72, east) + wobble * (0.4 + east * 0.6)

## How worn the Road is where it passes p (1 = bare packed earth, lower = grass coming back).
static func road_wear(p: Vector2) -> float:
	var near_bree := 1.0 - smoothstep(600.0, 1300.0, p.distance_to(TOWN_CENTRE))
	var east := smoothstep(1300.0, 3600.0, p.x)
	return clampf(lerpf(0.82, 0.5, east) + near_bree * 0.18 + sin(p.x / 37.0 + p.y / 29.0) * 0.06, 0.35, 1.0)

## Where the town's dike is broken by a gate: true if p on the dike ring is within a gate gap.
## How far a place is from the nearest edge of the land (negative outside it).
## The river's centre line at a given z (it winds gently).
static func river_x(z: float) -> float:
	return RIVER_X + sin(z / 310.0) * 38.0 + sin(z / 97.0) * 9.0

static func river_distance(p: Vector2) -> float:
	return absf(p.x - river_x(p.y))

## The Brandywine's centre line at a given z: running a little east of south, in wide bends.
static func brandywine_x(z: float) -> float:
	return BRANDYWINE_X + 0.1 * (z - 105.0) + sin(z / 420.0) * 40.0 + sin(z / 133.0) * 9.0 - sin(105.0 / 420.0) * 40.0 - sin(105.0 / 133.0) * 9.0

static func brandywine_distance(p: Vector2) -> float:
	return absf(p.x - brandywine_x(p.y)) * 0.995

## The Brandywine Bridge: where the Road crosses the river.
static func brandywine_bridge() -> Vector2:
	return road_closest(Vector2(brandywine_x(105.0), 105.0))[1]

const BRANDYWINE_BRIDGE_HALF := BRANDYWINE_WIDTH * 0.5 + 22.0

## True where the Road runs over the Brandywine Bridge's deck.
static func on_brandywine_bridge(p: Vector2) -> bool:
	return brandywine_distance(p) < BRANDYWINE_BRIDGE_HALF and road_distance(p) < ROAD_WIDTH

## Distance to the Water's line, and how far along it that point is (metres from its source).
static func water_closest(p: Vector2) -> Vector2:
	var best := INF
	var at := 0.0
	var run := 0.0
	for i in THE_WATER.size() - 1:
		var a: Vector2 = THE_WATER[i]
		var b: Vector2 = THE_WATER[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d := p.distance_to(a.lerp(b, t))
		if d < best:
			best = d
			at = run + a.distance_to(b) * t
		run += a.distance_to(b)
	return Vector2(best, at)

## The point on the Water's line `at` metres from its source (clamped to its ends).
static func water_point(at: float) -> Vector2:
	var run := 0.0
	for i in THE_WATER.size() - 1:
		var a: Vector2 = THE_WATER[i]
		var b: Vector2 = THE_WATER[i + 1]
		var l := a.distance_to(b)
		if at <= run + l:
			return a.lerp(b, clampf((at - run) / l, 0.0, 1.0))
		run += l
	return THE_WATER[THE_WATER.size() - 1]

static func water_length() -> float:
	var run := 0.0
	for i in THE_WATER.size() - 1:
		run += (THE_WATER[i] as Vector2).distance_to(THE_WATER[i + 1])
	return run

## The High Hay's line: a great hedge running south from the Bridge's east end, east of Buckland.
static func high_hay_x(z: float) -> float:
	return brandywine_x(z) + HIGH_HAY_OFF + sin(z / 160.0) * 12.0

static func in_buckland(p: Vector2) -> bool:
	return p.y > BUCKLAND_Z.x and p.y < BUCKLAND_Z.y and p.x > brandywine_x(p.y) + BRANDYWINE_WIDTH * 0.5 and p.x < high_hay_x(p.y)

## 0 outside the Old Forest, 1 in its heart.
static func old_forest(p: Vector2) -> float:
	return 1.0 - smoothstep(0.75, 1.0, ((p - OLD_FOREST) / OLD_FOREST_RADII).length())

## The Loudwater's centre line at a given z: north-east to south-west, winding.
static func loudwater_x(z: float) -> float:
	return LOUDWATER_X - 0.3 * z + sin(z / 230.0) * 22.0 + sin(z / 71.0) * 5.0

## Across the stream (the line leans, so the distance is measured square to it).
static func loudwater_distance(p: Vector2) -> float:
	return absf(p.x - loudwater_x(p.y)) * 0.958

## The Ford: where the Road crosses the Loudwater.
static var _ford := Vector2.INF
## How much the valley is Rivendell's gorge here (0 down by the Ford, 1 among the high moors).
## Paved ground where no grass grows (x, z, radius): the house of Elrond, its porch and terraces.
static func paved_spots() -> Array[Vector3]:
	return [Vector3(RIVENDELL_HOUSE.x, RIVENDELL_HOUSE.y, 30.0),
		Vector3(RIVENDELL_HOUSE.x, RIVENDELL_HOUSE.y - 34.0, 13.0), Vector3(RIVENDELL_HOUSE.x, RIVENDELL_HOUSE.y + 35.0, 13.0)]

static func rivendell_gorge(p: Vector2) -> float:
	return 1.0 - smoothstep(330.0, 650.0, p.distance_to(RIVENDELL_HIGH))

static func ford() -> Vector2:
	if _ford == Vector2.INF:
		var best := INF
		for q: Vector2 in road_samples(2.0):
			var d := loudwater_distance(q)
			if d < best:
				best = d
				_ford = q
	return _ford

## True where the Road runs over a bridge's deck (not on the ground): the Last Bridge or the
## Brandywine Bridge.
static func on_bridge(p: Vector2) -> bool:
	return (river_distance(p) < BRIDGE_HALF_SPAN and road_distance(p) < ROAD_WIDTH) or on_brandywine_bridge(p)

## 0 outside the Midgewater, 1 in its heart.
static func marsh(p: Vector2) -> float:
	var d := ((p - MIDGEWATER) / MIDGEWATER_RADII).length()
	return 1.0 - smoothstep(0.7, 1.0, d)

## Distance to the Weather Hills' ridge line.
static func greenway_distance(p: Vector2) -> float:
	var best := INF
	for i in GREENWAY.size() - 1:
		var a: Vector2 = GREENWAY[i]
		var b: Vector2 = GREENWAY[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
	return best

## 0..1: how far into a stretch of downs p lies (an ellipse with a soft edge).
static func downs(p: Vector2, centre: Vector2, radii: Vector2) -> float:
	return 1.0 - smoothstep(0.55, 1.0, ((p - centre) / radii).length())

## 0..1: how far into the Trollshaws p lies.
static func trollshaws(p: Vector2) -> float:
	return smoothstep(TROLLSHAWS_X - 150.0, TROLLSHAWS_X + 450.0, p.x) * (1.0 - smoothstep(TROLLSHAWS_END - 500.0, TROLLSHAWS_END + 500.0, p.x))

static func weather_hills_distance(p: Vector2) -> float:
	var best := INF
	for i in WEATHER_HILLS.size() - 1:
		var a: Vector2 = WEATHER_HILLS[i]
		var b: Vector2 = WEATHER_HILLS[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
	return best

static func rim_distance(p: Vector2) -> float:
	return minf(minf(p.x - MIN.x, MAX.x - p.x), minf(p.y - MIN.y, MAX.y - p.y))

static func is_gate_gap(p: Vector2, gap: float = 9.0) -> bool:
	return p.distance_to(west_gate()) < gap or p.distance_to(south_gate()) < gap

## 0..1: how strongly a place is woodland (Chetwood and scattered copses).
static func forest_density(p: Vector2, noise: float) -> float:
	var cw := 1.0 - clampf(p.distance_to(CHETWOOD_CENTRE) / CHETWOOD_RADIUS, 0.0, 1.0)
	cw = smoothstep(0.0, 0.6, cw)
	var copse := smoothstep(0.35, 0.7, noise) * 0.55
	var dens := maxf(cw, copse)
	if is_inside_town(p) or town_ellipse(p) < 1.25:
		dens = 0.0
	if road_distance(p) < 14.0:
		dens = 0.0
	# East of the Chetwood the land opens: marsh, bare hills and the empty heath of the Lone-lands.
	if p.x > 2300.0:
		dens *= 0.35 if p.x < 3400.0 else 0.2
	dens *= 1.0 - marsh(p)
	# Weathertop and the Weather Hills are bare: grass and heather, a few thorns, no woods.
	if p.distance_to(WEATHERTOP) < WEATHERTOP_RADIUS * 1.3:
		dens = 0.0
	elif weather_hills_distance(p) < WEATHER_HILLS_WIDTH:
		dens *= 0.1
	# The downs are bare grass; the Trollshaws are thick with old trees.
	dens *= 1.0 - downs(p, BARROW_DOWNS, BARROW_DOWNS_RADII) * 0.95
	dens *= 1.0 - downs(p, SOUTH_DOWNS, SOUTH_DOWNS_RADII) * 0.8
	dens = maxf(dens, trollshaws(p) * smoothstep(0.25, 0.6, noise + 0.25) * 0.9)
	# The Shire is farmed: fields and hedgerows, the odd copse; woods in the Green Hill Country.
	var sh := shire(p)
	dens *= 1.0 - sh * 0.75
	dens = maxf(dens, downs(p, GREEN_HILLS, GREEN_HILLS_RADII) * smoothstep(0.3, 0.6, noise + 0.15) * 0.8)
	dens *= 1.0 - downs(p, WHITE_DOWNS, WHITE_DOWNS_RADII) * 0.9
	if in_buckland(p):
		dens *= 0.3
	# The Old Forest: close-set old trees, dark and thick.
	dens = maxf(dens, old_forest(p) * (0.85 + noise * 0.15))
	# Rivendell's valley sides are wooded (pines and birches on the slopes).
	dens = maxf(dens, rivendell_gorge(p) * smoothstep(0.2, 0.55, noise + 0.2) * 0.75)
	if greenway_distance(p) < 6.0 or VillagePlan.near_village(p):
		dens = 0.0
	if road_distance(p) < 14.0:
		dens = 0.0
	if river_distance(p) < RIVER_WIDTH or loudwater_distance(p) < LOUDWATER_WIDTH or brandywine_distance(p) < BRANDYWINE_WIDTH:
		dens = 0.0
	if water_closest(p).x < WATER_WIDTH * 1.5 or p.distance_to(BYWATER_POOL) < BYWATER_POOL_RADIUS + 8.0:
		dens = 0.0
	if ShirePlan.near_village(p) or p.distance_to(HOBBITON) < 120.0 or p.distance_to(BYWATER) < 90.0 or p.distance_to(FROGMORTON) < 80.0 or p.distance_to(MICHEL_DELVING) < 120.0 or p.distance_to(BRANDY_HALL) < 90.0:
		dens = 0.0
	if absf(p.x - high_hay_x(p.y)) < 8.0 and p.y > BUCKLAND_Z.x and p.y < BUCKLAND_Z.y:
		dens = 0.0
	if p.distance_to(TROLL_CLEARING) < TROLL_CLEARING_RADIUS + 6.0 or p.distance_to(RIVENDELL_HOUSE) < RIVENDELL_SHELF + 16.0 or p.x > RIVENDELL_HOUSE.x - 250.0 and (RivendellPlan.is_grounds(p) or RivendellPlan.path_distance(p) < 5.0):
		dens = 0.0
	return dens
