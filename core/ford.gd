## The Ford of Bruinen, 20 October, as the hero sees it from afar on the Road behind. The white
## horse of the Elf comes racing down the Road with the little one alone on its back; it crosses
## the Ford and stands on the far bank. The nine black riders come after; they halt at the water,
## then ride in. The river rises in a roaring flood, crested with white like horses, and sweeps
## them away; behind them on the west bank, figures with fire. The hero only watches (a dread holds
## them back from the riders) and never takes anyone's part. Pure rules: testable headless.
class_name FordFlight
extends RefCounted

const RIDERS := 9
const NEAR := 700.0             # the hero is near enough to see it (on the west side)
const DREAD_FROM := 260.0
const DREAD_FULL := 100.0
const GALLOP_SPEED := 17.0      # m/s
const START_BACK := 420.0       # the white horse is first seen this far west of the Ford
const CHASE_GAP := 7.0          # seconds the riders come behind him
const ACROSS := 26.0            # he stands this far east of the Ford, on the far bank
const HALT := 6.0               # the riders halt at the water's edge
const WAVE_FROM := 650.0        # the flood comes down the river from this far upstream
const WAVE_SPEED := 22.0        # m/s
const SWEEP := 7.0              # seconds from the flood's coming to the riders' going under
const FIRE_AFTER := 4.0         # the fire-bearers come onto the west bank behind the riders

## Along the Road at the Ford, west to east.
static func along() -> Vector2:
	var f := WorldLayout.ford()
	var a: Vector2 = WorldLayout.road_closest(f + Vector2(-15, 0))[1]
	var b: Vector2 = WorldLayout.road_closest(f + Vector2(15, 0))[1]
	return (b - a).normalized()

static func road_point(s: float) -> Vector2:
	## s metres along the Road from the Ford (negative: west of it).
	return WorldLayout.road_closest(WorldLayout.ford() + along() * s)[1]

static func near(p: Vector2) -> bool:
	return p.distance_to(WorldLayout.ford()) < NEAR and p.x < WorldLayout.ford().x

## The white horse: down the Road, through the water, up onto the far bank, and stands.
static func white_at(t: float) -> Vector2:
	var s := -START_BACK + t * GALLOP_SPEED
	return road_point(minf(s, ACROSS))

## When he is over the water: the time the white horse reaches the Ford's middle.
static func white_crosses() -> float:
	return START_BACK / GALLOP_SPEED

## When the riders reach the water's west edge and halt.
static func riders_halt() -> float:
	return white_crosses() + CHASE_GAP

## Rider i: in a loose pack behind him, halting on the west bank, then riding into the water.
static func rider_spot(i: int) -> Vector2:
	var row := i / 3
	var col := i % 3
	var across := Vector2(-along().y, along().x)
	return road_point(-WorldLayout.LOUDWATER_WIDTH * 0.5 - 4.0 - row * 4.5) + across * (col - 1) * 3.2

static func rider_at(i: int, t: float) -> Vector2:
	var spot := rider_spot(i)
	var halt := riders_halt()
	if t < halt:
		var behind := (halt - t) * GALLOP_SPEED
		return road_point(-WorldLayout.LOUDWATER_WIDTH * 0.5 - 4.0 - (i / 3) * 4.5 - behind) + (spot - road_point(-WorldLayout.LOUDWATER_WIDTH * 0.5 - 4.0 - (i / 3) * 4.5))
	var into := halt + HALT
	if t < into:
		return spot
	# In they go, toward the far bank, slowly in the water...
	var wade := spot + along() * minf((t - into) * 3.0, WorldLayout.LOUDWATER_WIDTH * 0.5 + 4.0)
	var hit := flood_hits()
	if t < hit:
		return wade
	# ...until the flood takes them away downstream.
	var k := clampf((t - hit) / SWEEP, 0.0, 1.0)
	return wade + downstream() * k * k * 140.0

## Down the river (south-west).
static func downstream() -> Vector2:
	var z := WorldLayout.ford().y
	return Vector2(WorldLayout.loudwater_x(z + 10.0) - WorldLayout.loudwater_x(z - 10.0), 20.0).normalized()

static func swept(i: int, t: float) -> bool:
	return t >= flood_hits() + SWEEP * 0.75

## The flood's front: how far it is down the river from its source, as a point on the stream.
static func wave_starts() -> float:
	return riders_halt() + HALT + 2.5

static func flood_hits() -> float:
	return wave_starts() + WAVE_FROM / WAVE_SPEED

static func wave_at(t: float) -> Vector2:
	var travelled := clampf((t - wave_starts()) * WAVE_SPEED, 0.0, WAVE_FROM + 400.0)
	var f := WorldLayout.ford()
	var up := -downstream()
	var p := f + up * (WAVE_FROM - travelled)
	return Vector2(WorldLayout.loudwater_x(p.y), p.y)

## The fire-bearers on the west bank (the Elf, the Ranger and three little ones with brands).
static func fire_at(i: int, t: float) -> Vector2:
	var across := Vector2(-along().y, along().x)
	var come := flood_hits() - FIRE_AFTER
	var spot := road_point(-WorldLayout.LOUDWATER_WIDTH * 0.5 - 18.0) + across * (i - 2) * 3.0
	if t < come:
		return spot - along() * (come - t) * 6.0
	return spot

static func done(t: float) -> bool:
	return t > flood_hits() + SWEEP + 12.0

## The dread near the riders while they are on the west bank.
static func dread(p: Vector2, t: float) -> float:
	if t >= flood_hits() or t < 0.0:
		return 0.0
	var nearest := INF
	for i in RIDERS:
		nearest = minf(nearest, p.distance_to(rider_at(i, t)))
	return clampf((DREAD_FROM - nearest) / (DREAD_FROM - DREAD_FULL), 0.0, 1.0)
