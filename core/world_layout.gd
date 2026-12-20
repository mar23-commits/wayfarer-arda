## Layout of the stage-1 test region: Bree-land, about 4 x 4 km.
## Pure data and geometry helpers. No nodes, no scene access, so it can be tested headless.
## Axes: +X is east, -Z is north, +Y is up. One unit is one metre.
class_name WorldLayout
extends RefCounted

## The land is a rectangle from MIN to MAX (it can grow east along the Road, chapter by chapter).
const MIN := Vector2(-2048.0, -2048.0)
const EXTENT := Vector2(4096.0, 4096.0)    # metres east-west, north-south
const MAX := MIN + EXTENT
const EDGE_RISE := 380.0        # the land rises into fells over this many metres at the rim

## Bree-hill: the town lies on its western slope, the Road bends round its foot.
const HILL_TOP := Vector2(320.0, -160.0)
const HILL_HEIGHT := 78.0
const HILL_RADIUS := 420.0

## The town of Bree, ringed by a deep dike with a thick hedge on its inner side.
const TOWN_CENTRE := Vector2(40.0, 10.0)
const TOWN_RADII := Vector2(250.0, 200.0)   # the dike's ellipse (east-west, north-south)

## The Great East Road, west to east. It enters Bree by the West-gate, leaves by the South-gate,
## and bends round the southern foot of the hill before running on east.
const ROAD := [
	Vector2(-2100.0, 120.0),
	Vector2(-1300.0, 90.0),
	Vector2(-700.0, 60.0),
	Vector2(-260.0, 40.0),
	Vector2(-210.0, 32.0),   # West-gate
	Vector2(-60.0, 40.0),
	Vector2(40.0, 90.0),
	Vector2(90.0, 170.0),
	Vector2(110.0, 210.0),   # South-gate
	Vector2(200.0, 300.0),
	Vector2(420.0, 330.0),
	Vector2(800.0, 260.0),
	Vector2(1400.0, 180.0),
	Vector2(2100.0, 120.0),
]
const ROAD_WIDTH := 7.0
const WEST_GATE_INDEX := 4
const SOUTH_GATE_INDEX := 8

## The Chetwood lies east and north-east of the hill.
const CHETWOOD_CENTRE := Vector2(1200.0, -900.0)
const CHETWOOD_RADIUS := 1100.0

static func west_gate() -> Vector2:
	return ROAD[WEST_GATE_INDEX]

static func south_gate() -> Vector2:
	return ROAD[SOUTH_GATE_INDEX]

## Where the player starts: on the Road west of Bree, looking east at the town and hill.
static func start_position() -> Vector2:
	return Vector2(-620.0, 58.0)

## Where the ruffians camp (chapter 1, Trouble on the Archet Road): an old woodcutters' clearing
## inside the Chetwood, east of Bree, about a kilometre from the town and away from the Road.
## Every camp in the wild (chapter 1): Ulbert's ruffians, and Ferny's friends holding stolen
## ponies (Ponies off the Tether) on the south-west edge of the Chetwood. Each is a level clearing.
const CAMP_CLEARING := 16.0      # metres kept free of trees round a camp
const CAMPS := {
	"ulbert": Vector2(900.0, -560.0),
	"pony_thieves": Vector2(700.0, 80.0),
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

## Signed distance-like value for the town's dike ellipse: < 1 inside, 1 on the dike, > 1 outside.
static func town_ellipse(p: Vector2) -> float:
	var d := (p - TOWN_CENTRE) / TOWN_RADII
	return d.length()

static func is_inside_town(p: Vector2) -> bool:
	return town_ellipse(p) < 1.0

## Closest point on the Road to p. Returns [distance, closest_point, segment_index, t].
static func road_closest(p: Vector2) -> Array:
	var best_d := INF
	var best_p := Vector2.ZERO
	var best_i := 0
	var best_t := 0.0
	for i in range(ROAD.size() - 1):
		var a: Vector2 = ROAD[i]
		var b: Vector2 = ROAD[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var c := a + ab * t
		var d := p.distance_to(c)
		if d < best_d:
			best_d = d
			best_p = c
			best_i = i
			best_t = t
	return [best_d, best_p, best_i, best_t]

static func road_distance(p: Vector2) -> float:
	return road_closest(p)[0]

## Points along the Road every `step` metres, for building meshes and tests.
static func road_samples(step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(ROAD.size() - 1):
		var a: Vector2 = ROAD[i]
		var b: Vector2 = ROAD[i + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for k in range(n):
			out.append(a.lerp(b, float(k) / n))
	out.append(ROAD[ROAD.size() - 1])
	return out

## Where the town's dike is broken by a gate: true if p on the dike ring is within a gate gap.
## How far a place is from the nearest edge of the land (negative outside it).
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
	return dens
