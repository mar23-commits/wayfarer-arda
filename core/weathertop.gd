## Weathertop (chapter 2, 3 and 4 October). On the night of the 3rd the grey rider is beset on the
## hill's crown, and flashes of light are seen over it from far off; the hero sees them from the
## land east of the Midgewater, never from close by (he never takes part in that fight). The next
## morning it is over, and the hero can climb and read the signs: scorched stones, a flat stone with
## marks scratched on it (left where it lies, for those it is meant for), and the prints of heavy
## horses in the dell. Pure rules: testable headless.
class_name Weathertop
extends RefCounted

const SEEN_FROM := 600.0      # the flashes are seen from at least this far off...
const SEEN_TO := 2300.0       # ...and no further than this
const NIGHT_FROM := 20.0
const NIGHT_TO := 4.0
## What the hero can look at on the 4th, and where (offsets from the crown, or from the dell).
const SIGNS := ["wt_scorch", "wt_stone", "wt_prints"]

static func crown() -> Vector2:
	return WorldLayout.WEATHERTOP

static func on_crown(p: Vector2) -> bool:
	return p.distance_to(crown()) < WorldLayout.WEATHERTOP_SUMMIT

## Whether the flashes over the crown are in the hero's view from p (far enough, and not past it).
static func in_view(p: Vector2) -> bool:
	var d := p.distance_to(crown())
	return d > SEEN_FROM and d < SEEN_TO and p.x < crown().x

static func is_night(hour: float) -> bool:
	return hour >= NIGHT_FROM or hour < NIGHT_TO

## Where each sign lies.
static func sign_at(key: String) -> Vector2:
	match key:
		"wt_scorch":
			return crown() + Vector2(-7.0, 6.0)
		"wt_stone":
			return crown() + Vector2(4.0, -3.0)    # the flat stone near the middle of the ring
		"wt_prints":
			return WorldLayout.WEATHERTOP_DELL + Vector2(10.0, 6.0)
	return crown()

## The next sign not yet looked at ("" when all are found).
static func next_sign(flags: Dictionary) -> String:
	for k: String in SIGNS:
		if not flags.has(k):
			return k
	return ""

## How bright the flashes are at time t (seconds): dark most of the time, with sudden bursts that
## come in uneven runs, the way a fight comes in bursts. 0..1, the same for the same t.
static func flash(t: float) -> float:
	var slot := int(floor(t * 3.0))
	var run := int(floor(t / 7.0))
	if _rand(run * 31 + 7) < 0.35:   # a lull between bursts
		return 0.0
	var r := _rand(slot * 17 + 3)
	if r < 0.55:
		return 0.0
	var phase := t * 3.0 - slot
	return clampf((r - 0.55) / 0.45, 0.25, 1.0) * clampf(1.0 - phase * 1.6, 0.0, 1.0)

static func _rand(n: int) -> float:
	var h := hash(n) & 0xffff
	return float(h) / 65535.0

# ---------------------------------------------------------------- the night of 6 October
# The Ranger and the four hobbits camp in the dell under the hill's north-west side. After dark
# five black shapes come up the slopes to the dell's lip, stand there, then go in; a flare of fire
# drives them off. The hero sees it from off the hill: coming near, a dread holds them back (the
# hero never takes a hand in that fight). Timings in seconds from when the dark shapes are first seen.
const WRAITHS := 5
const APPROACH := 70.0        # from far out on the slopes to the dell's lip
const STAND := 25.0           # standing on the lip
const FLARE := 8.0            # the fight: fire and a cry
const FLEE := 50.0            # and they are gone into the dark
const LIP := 13.0             # metres from the dell's middle where they stand
const START_OUT := 170.0      # how far out they are first seen
const DREAD_FROM := 320.0     # within this of the dell while they are about, dread comes on
const DREAD_FULL := 140.0     # and holds the hero fast here

static func dell() -> Vector2:
	return WorldLayout.WEATHERTOP_DELL

static func night_phase(t: float) -> String:
	if t < 0.0:
		return "waiting"
	if t < APPROACH:
		return "approach"
	if t < APPROACH + STAND:
		return "stand"
	if t < APPROACH + STAND + FLARE:
		return "flare"
	if t < APPROACH + STAND + FLARE + FLEE:
		return "flee"
	return "gone"

## Where dark shape i is at time t: out of the west and south-west, up to the dell's lip, and away.
static func wraith_at(i: int, t: float) -> Vector2:
	var a := deg_to_rad(150.0 + 22.0 * i)          # spread round the dell's west and south (x east, y south)
	var dir := Vector2(cos(a), sin(a))
	var r: float
	if t < APPROACH:
		r = lerpf(START_OUT + 12.0 * (i % 2), LIP, smoothstep(0.0, 1.0, clampf(t / APPROACH, 0.0, 1.0)))
	elif t < APPROACH + STAND:
		r = LIP
	elif t < APPROACH + STAND + FLARE:
		r = LIP - 6.0 * clampf((t - APPROACH - STAND) / FLARE, 0.0, 1.0)
	else:
		r = lerpf(LIP - 6.0, START_OUT * 1.8, clampf((t - APPROACH - STAND - FLARE) / FLEE, 0.0, 1.0))
	return dell() + dir * r

## How strongly the dread holds the hero at p (0 none, 1 held fast) while the shapes are about.
static func dread(p: Vector2, t: float) -> float:
	var ph := night_phase(t)
	if ph in ["waiting", "gone"]:
		return 0.0
	var d := p.distance_to(dell())
	return clampf((DREAD_FROM - d) / (DREAD_FROM - DREAD_FULL), 0.0, 1.0)

## The dell's signs for the morning of 7 October.
const DELL_SIGNS := ["dell_brands", "dell_prints", "dell_withered"]

static func dell_sign_at(key: String) -> Vector2:
	match key:
		"dell_brands":
			return dell() + Vector2(1.5, 0.5)
		"dell_prints":
			return dell() + Vector2(9.0, -6.0)
		"dell_withered":
			return dell() + Vector2(-11.0, 6.0)
	return dell()

static func next_dell_sign(flags: Dictionary) -> String:
	for k: String in DELL_SIGNS:
		if not flags.has(k):
			return k
	return ""
