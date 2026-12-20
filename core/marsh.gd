## The Midgewater (chapter 2, 2 October): the old plank way through it, the keeper's lamps along
## it, the midges, and the soft ground off the way. Not in the books: Cobb Fenn, an old fowler who
## lives at the marsh's south-west edge, keeps three lamps on posts beside the plank way, burning
## tallow with bog myrtle in it (folk use it to keep midges off). Pure rules: testable headless.
class_name Marsh
extends RefCounted

## The plank way, west to east (offsets from the Midgewater's centre, metres): in by the keeper's
## hut near the Chetwood's end, out on the east side toward Weathertop. It winds between pools.
const WAY := [
	Vector2(-330, 200), Vector2(-250, 150), Vector2(-160, 172), Vector2(-70, 118), Vector2(20, 142),
	Vector2(110, 88), Vector2(200, 112), Vector2(290, 70), Vector2(380, 98), Vector2(478, 118),
]
## Which points of the way the three lamps stand beside.
const LAMP_AT := [2, 5, 8]
const LAMP_SIDE := 2.2        # metres off the way
const HUT := Vector2(-308, 168)   # on stilts at the water's edge, where the planks begin
const WAY_HALF := 0.8         # half the planks' width
const FIRM := 2.6             # within this of the way's middle the ground holds
const MIDGE_FREE := 9.0       # a lit lamp's smoke keeps midges off this far
const BITTEN := 0.55          # breath comes back this much as fast while the midges are at you
const WADE := 0.6             # walking speed in the deepest of the marsh, off the way
const IN_MARSH := 0.25        # WorldLayout.marsh() above this is the marsh

static func way() -> PackedVector2Array:
	var out := PackedVector2Array()
	for o: Vector2 in WAY:
		out.append(WorldLayout.MIDGEWATER + o)
	return out

static func hut() -> Vector2:
	return WorldLayout.MIDGEWATER + HUT

## The spot on the way the hut's door looks out at.
static func hut_faces() -> Vector2:
	var w := way()
	return w[0].lerp(w[1], 0.3)

## Distance from p to the middle of the plank way.
static func way_distance(p: Vector2) -> float:
	var w := way()
	var best := INF
	for i in w.size() - 1:
		var a := w[i]
		var b := w[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
	return best

static func on_way(p: Vector2) -> bool:
	return way_distance(p) < FIRM

static func in_marsh(p: Vector2) -> bool:
	return WorldLayout.marsh(p) > IN_MARSH

## Where lamp i stands: beside its point of the way, on the north side.
static func lamp(i: int) -> Vector2:
	var w := way()
	var k: int = LAMP_AT[i]
	var along := (w[k + 1] - w[k - 1]).normalized()
	return w[k] + Vector2(along.y, -along.x) * LAMP_SIDE

static func lamp_count() -> int:
	return LAMP_AT.size()

## How fast breath comes back here: slower in the marsh while the midges bite, unless a lit lamp's
## smoke or a fire keeps them off. `lit` holds which lamps burn.
static func breath_factor(p: Vector2, lit: Array, near_fire: bool) -> float:
	if not in_marsh(p) or near_fire:
		return 1.0
	for i in lamp_count():
		if i < lit.size() and lit[i] and p.distance_to(lamp(i)) < MIDGE_FREE:
			return 1.0
	return BITTEN

## Walking speed here: the soft ground off the way drags at your feet, more the deeper in you go.
static func speed_factor(p: Vector2) -> float:
	if on_way(p):
		return 1.0
	var m := WorldLayout.marsh(p)
	if m <= IN_MARSH:
		return 1.0
	return lerpf(1.0, WADE, clampf((m - IN_MARSH) / (1.0 - IN_MARSH), 0.0, 1.0))

## Which lamp to make for next: the first unlit one (-1 when all burn).
static func next_unlit(lit: Array) -> int:
	for i in lamp_count():
		if i >= lit.size() or not lit[i]:
			return i
	return -1

## The lamps' state from the quest flags ("lamp_0".."lamp_2").
static func lit_from(flags: Dictionary) -> Array:
	var out := []
	for i in lamp_count():
		out.append(flags.has("lamp_%d" % i))
	return out
