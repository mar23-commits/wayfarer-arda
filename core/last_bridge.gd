## The Last Bridge over the Mitheithel (8 to 11 October). Three black riders hold the bridge; the
## hero cannot come near them (a dread holds them back, as at Weathertop). On the 11th a rider of
## the Elves on a white horse comes down the Road from the east, shining; the black riders break
## and fly west along the Road and off it into the wild, and he lays a pale green stone on the
## bridge and rides after them. The stone is a token for the Ranger, who comes two days later; the
## hero only looks at it. The hero never fights the riders nor takes the Elf's part.
## Pure rules: testable headless.
class_name LastBridge
extends RefCounted

const RIDERS := 3
const SEEN_FROM := 1100.0      # the riders on the bridge are seen from this far (from the west)
const DREAD_FROM := 300.0
const DREAD_FULL := 110.0
# The 11th, in seconds from when the white rider is first seen.
const GALLOP := 26.0           # from far down the Road to the bridge
const ROUT := 22.0             # the black riders break and fly from the bridge, out of sight
const HALT := 12.0             # he stands on the bridge, and lays the stone
const BACK := 30.0             # and rides after them out of sight
const START_OUT := 520.0

## The bridge's middle (on the Road over the river).
static func centre() -> Vector2:
	var c := WorldLayout.LAST_BRIDGE
	var mid := Vector2(WorldLayout.river_x(c.y), c.y)
	return WorldLayout.road_closest(mid)[1]

## Along the Road at the bridge, west to east.
static func along() -> Vector2:
	var a: Vector2 = WorldLayout.road_closest(centre() + Vector2(-20, 0))[1]
	var b: Vector2 = WorldLayout.road_closest(centre() + Vector2(20, 0))[1]
	return (b - a).normalized()

static func across() -> Vector2:
	var al := along()
	return Vector2(-al.y, al.x)

## Where black rider i stands watch: on the bridge's west end, across the way, facing west.
static func rider_post(i: int) -> Vector2:
	return centre() - along() * (8.0 + 3.0 * (i % 2)) + across() * (i - 1) * 2.2

static func in_view(p: Vector2) -> bool:
	return p.distance_to(centre()) < SEEN_FROM and p.x < centre().x

## Dread near the black riders while they hold the bridge (0 none, 1 held fast).
static func dread(p: Vector2, held: bool) -> float:
	if not held:
		return 0.0
	return clampf((DREAD_FROM - p.distance_to(centre())) / (DREAD_FROM - DREAD_FULL), 0.0, 1.0)

static func phase(t: float) -> String:
	if t < 0.0:
		return "waiting"
	if t < GALLOP:
		return "gallop"
	if t < GALLOP + HALT:
		return "halt"
	if t < GALLOP + HALT + BACK:
		return "pursue"
	return "gone"

## Where the black riders fly: west along the Road from the bridge, then off it to the south-west
## into the wild (point k of their way, 0 at the post, 1 out of sight).
static func flight(i: int, k: float) -> Vector2:
	var post := rider_post(i)
	var road_end: Vector2 = WorldLayout.road_closest(centre() - along() * 140.0)[1]
	var wild := road_end - along() * 120.0 + across() * (220.0 + 25.0 * i)
	if k < 0.45:
		return post.lerp(road_end, smoothstep(0.0, 1.0, k / 0.45))
	return road_end.lerp(wild, (k - 0.45) / 0.55)

## The white rider: down the Road from the east onto the bridge; a halt there (the stone); then
## after the black riders the way they went.
static func white_rider_at(t: float) -> Vector2:
	var far := centre() + along() * START_OUT
	var on := centre() + along() * 1.5
	if t < GALLOP:
		return far.lerp(on, smoothstep(0.0, 1.0, clampf(t / GALLOP, 0.0, 1.0)))
	if t < GALLOP + HALT:
		return on
	var k := clampf((t - GALLOP - HALT) / BACK, 0.0, 1.0)
	var start := centre() - along() * 6.0
	if k < 0.12:
		return on.lerp(start, k / 0.12)
	var into := (k - 0.12) / 0.88
	var road_end: Vector2 = WorldLayout.road_closest(centre() - along() * 140.0)[1]
	var wild := road_end - along() * 120.0 + across() * 245.0
	if into < 0.4:
		return start.lerp(road_end, into / 0.4)
	return road_end.lerp(wild, (into - 0.4) / 0.6)

## The black riders: at their posts until he is near, then away before him; gone out of sight.
static func rider_at(i: int, t: float) -> Vector2:
	var start := GALLOP * 0.7
	if t < start:
		return rider_post(i)
	return flight(i, clampf((t - start) / ROUT, 0.0, 1.0))

## The stone he leaves: a pale green stone in the middle of the bridge.
static func stone_at() -> Vector2:
	return centre() + across() * 0.8
