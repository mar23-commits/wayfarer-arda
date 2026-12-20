## Spies on the Road (chapter 2): how the squint-eyed southerner notices someone following him.
## Pure rules, testable headless. He hears or sees anyone close at hand; every so often he stops
## and looks back down the Road, and then he sees much further, unless you keep low.
class_name SpyWatch
extends RefCounted

const WALK := 1.9              # m/s: a brisk walk east
const RUN := 4.6               # m/s: running off south once he knows he is followed
const LOOK_EVERY := 18.0       # seconds between looks back
const LOOK_FOR := 2.6          # seconds each look lasts
const NEAR := 9.0              # metres: he hears or sees you this close
const NEAR_LOW := 4.0          # ... or this close when you keep low
const LOOK_FAR := 45.0         # metres: looking back, he sees you this far off
const LOOK_FAR_LOW := 18.0     # ... or this far when you keep low
const LOOK_CONE := 0.5         # cosine of the half-angle he looks over (60 degrees)
const LOST := 220.0            # metres: further than this, you lose sight of him
const WRITE_FOR := 40.0        # seconds he sits writing at the inn's hearth once you are near

## True while he is looking back, at `t` seconds since he set off.
static func looking_back(t: float) -> bool:
	return t > 0.0 and fposmod(t, LOOK_EVERY) > LOOK_EVERY - LOOK_FOR

## Whether he notices the hero. `facing` is the way he walks (a unit vector on the ground).
static func notices(spy: Vector2, facing: Vector2, hero: Vector2, sneaking: bool, looking: bool) -> bool:
	var d := spy.distance_to(hero)
	if d < (NEAR_LOW if sneaking else NEAR):
		return true
	if not looking or d < 0.01:
		return false
	var behind := -facing
	var to_hero := (hero - spy) / d
	return d < (LOOK_FAR_LOW if sneaking else LOOK_FAR) and behind.dot(to_hero) > LOOK_CONE
