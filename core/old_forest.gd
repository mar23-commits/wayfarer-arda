## The Old Forest's edge by the High Hay: the gate in the Hay, the old path from it into the trees,
## and the Bonfire Glade, where the Bucklanders once burned the trees that came at the Hedge and
## cleared a wide space. Grass and nettles grow there now, round old burnt ground; no tree grows
## in it, and few grow on the path. Pure data, no nodes (world/bonfire_glade.gd draws it).
class_name OldForest
extends RefCounted

## The gate in the High Hay (world/west_land.gd builds the gap at this z).
const GATE_Z := 640.0
## The glade: its middle, as an offset east and along from the gate, and its radius.
const GLADE_FROM_GATE := Vector2(112.0, -12.0)
const GLADE_RADIUS := 24.0
## The path: a narrow way kept from the gate to the glade.
const PATH_HALF := 2.2

static func gate() -> Vector2:
	return Vector2(WorldLayout.high_hay_x(GATE_Z), GATE_Z)

static func glade() -> Vector2:
	return gate() + GLADE_FROM_GATE

## The path's points, gate first, bending a little as an old path does.
static func path() -> PackedVector2Array:
	var a := gate() + Vector2(4.0, 0.0)
	var b := glade()
	var out := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var p := a.lerp(b, t)
		p.y += sin(t * PI) * 9.0
		out.append(p)
	return out

static func path_distance(p: Vector2) -> float:
	var pts := path()
	var best := INF
	for i in pts.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])))
	return best

## Nothing grows here: the glade and the path.
static func is_clear(p: Vector2) -> bool:
	if p.distance_squared_to(glade()) > 200.0 * 200.0:
		return false
	return p.distance_to(glade()) < GLADE_RADIUS or path_distance(p) < PATH_HALF

## The old burnt places in the glade: [centre, radius], seeded so they never change.
static func burns() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1018
	var out: Array = []
	for i in 4:
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.0, GLADE_RADIUS - 8.0)
		out.append([glade() + Vector2(cos(a), sin(a)) * r, rng.randf_range(2.2, 4.0)])
	return out
