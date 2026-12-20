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
