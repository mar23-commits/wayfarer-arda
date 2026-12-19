## How foes notice the hero (spec section 9: sneaking; foes notice you later; an eye on screen
## shows whether you are seen). Each foe has an awareness from 0 (unaware) to 1 (has seen you).
## It grows while you are within its sight, faster when you are near, in front of it and on your
## feet; it fades slowly when you are out of sight. Pure rules, no nodes.
class_name Awareness
extends RefCounted

const SEEN := 1.0
const SIGHT := 18.0           # metres a man sees you at, walking upright
const SIGHT_SNEAK := 8.0      # ... and when you sneak
const NOSE := 25.0            # wolves scent you further
const NOSE_SNEAK := 11.0
const FOV_DEG := 120.0        # whole field of view; behind it you are much harder to notice
const BEHIND := 0.25          # share of the rate when you are outside the field of view
const RATE := 2.4             # per second at point-blank, upright
const RATE_SNEAK := 0.9
const CLOSE := 2.0            # nearer than this you are noticed at once, sneaking or not
const FADE := 0.2             # per second, out of sight

## Awareness after dt seconds. `facing` is the foe's forward; `to_hero` the vector to the hero.
## `quiet` scales how fast you are noticed (a hush makes it smaller).
static func step(a: float, dt: float, to_hero: Vector2, facing: Vector2, sneaking: bool, beast := false, quiet := 1.0) -> float:
	var d := to_hero.length()
	if d < CLOSE:
		return SEEN
	var reach := (NOSE_SNEAK if sneaking else NOSE) if beast else (SIGHT_SNEAK if sneaking else SIGHT)
	if d > reach:
		return maxf(0.0, a - FADE * dt)
	var rate := (RATE_SNEAK if sneaking else RATE) * (1.0 - d / reach) + 0.15
	if not beast and facing.length() > 0.01 and rad_to_deg(facing.angle_to(to_hero)) > FOV_DEG * 0.5:
		rate *= BEHIND
	rate *= quiet
	return minf(SEEN, a + rate * dt)

## What the eye on screen shows for the most aware foe: 0 hidden (closed), up to 1 seen (open).
static func eye_open(levels: Array) -> float:
	var m := 0.0
	for v in levels:
		m = maxf(m, float(v))
	return m
