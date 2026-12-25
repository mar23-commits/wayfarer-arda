## How a horse goes under the hero (spec section 9): it gathers speed and slows over some lengths, turns
## wide when it runs, and will not go up what a horse cannot climb or into deep water. Pure rules.
class_name Riding
extends RefCounted

const WALK := 1.9               # metres a second
const CANTER := 6.4
const GALLOP := 11.0
const BACK := -0.9
const GATHER := 4.2             # metres a second, each second
const SLOW := 6.5
const TURN_SLOW := 2.6          # radians a second at a walk ...
const TURN_FAST := 1.05         # ... and at a gallop
const STEEP := 0.75             # rise over run that turns a horse back
const DEEP := 0.9               # metres of water it will wade
const WAITS := Vector2(1.7, 2.0)      # metres to the side and ahead of the hero, where it comes to
const NEAR := 0.8                     # and it stops this close to that
const REACH := 3.8                    # mounted from here: a horse is a big thing
const CONE := 65.0                    # degrees either side of the view
const HEARS := 160.0            # it comes on its own feet from this near; from further it is found behind you
const PRICE := 30
const SIZE := 0.94              # of the full-grown horse: a cob, strong and not tall

const SWORD := 2.5             # metres a blow reaches from the saddle, leaning out
const BEHIND := 125.0          # degrees either side of the horse's head: not over its tail
const CHARGE := 0.9            # a blow at the gallop is this much heavier
const TRAMPLE := 6.0           # from this speed a horse knocks a man off his feet
const TRAMPLES := 14.0         # what it does to them
const BREADTH := 1.25          # metres from the hero: in the horse's way

## Whether a foe at `to` can be struck from the saddle at `from`, the horse facing `ahead`.
static func strikes(from: Vector2, ahead: Vector2, to: Vector2) -> bool:
	return from.distance_to(to) <= SWORD and Fighter.in_arc(from, ahead, to, SWORD, BEHIND)

static func weight(speed: float) -> float:
	return 1.0 + CHARGE * clampf(absf(speed) / GALLOP, 0.0, 1.0)

static func tramples(from: Vector2, ahead: Vector2, to: Vector2, speed: float) -> bool:
	return speed >= TRAMPLE and Fighter.in_arc(from, ahead, to, BREADTH + 0.6, 50.0)

## The speed asked for: forward input -1..1 (positive ahead), whether it is urged on or held to a walk.
static func wanted(ahead: float, urged: bool, held: bool) -> float:
	if ahead > 0.1:
		return WALK if held else (GALLOP if urged else CANTER)
	return BACK if ahead < -0.1 else 0.0

static func gather(speed: float, want: float, dt: float) -> float:
	# Asked to back, it stops first.
	if want < 0.0 and speed > 0.05:
		return move_toward(speed, 0.0, SLOW * 1.4 * dt)
	return move_toward(speed, want, (GATHER if want > speed else SLOW) * dt)

## The new facing, turning toward `to` (radians) no quicker than a horse can at this speed.
static func turn(facing: float, to: float, speed: float, dt: float) -> float:
	var rate := lerpf(TURN_SLOW, TURN_FAST, clampf(absf(speed) / GALLOP, 0.0, 1.0))
	return facing + clampf(wrapf(to - facing, -PI, PI), -rate * dt, rate * dt)

## Which move shows it, and how fast it plays: [clip, rate], for a horse of `size`.
static func gait(speed: float, size: float) -> Array:
	var v := absf(speed)
	if v < 0.15:
		return ["idle", 1.0]
	if v < 3.4:
		return ["walk", clampf(v / (1.6 * size), 0.5, 2.0)]
	if v < 8.6:
		return ["canter", clampf(v / (6.2 * size), 0.75, 1.6)]
	return ["run", clampf(v / (10.5 * size), 0.8, 1.3)]

## Whether it will go on from height a to height b over `run` metres, with the water's level there (or -INF).
static func goes(a: float, b: float, run: float, water: float) -> bool:
	if water - b > DEEP and b < a:
		return false
	return (b - a) / maxf(run, 0.01) < STEEP
