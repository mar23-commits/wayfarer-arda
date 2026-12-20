## Which motion-capture clip a person plays for how they move, and how fast to play it.
## Pure rules (no nodes), so they are tested headless. Clip speeds come from the person's
## .anim.json (metres per second the actor really moved in the capture).
class_name Gait
extends RefCounted

const IDLE_ENTER := 0.2     # below this a walker stops and stands
const IDLE_LEAVE := 0.35    # and must go above this to start walking again (no flicker)
const HYSTERESIS := 0.15    # m/s either side of a boundary between two clips
const AIR_DELAY := 0.12     # seconds off the ground before the jump pose shows (not on every bump)
const MIN_RATE := 0.4
const MAX_RATE := 1.7
const JUMP_RATE := 0.75     # the capture leaps faster than the game's (longer) jump

## Speed where two moving clips meet: the geometric mean, so each plays as little off its own
## speed as possible.
static func boundary(slow: float, fast: float) -> float:
	return sqrt(slow * fast)

## Picks the clip. `current` is the clip now playing (for hysteresis).
static func pick(speed: float, sneaking: bool, air_time: float, current: String, speeds: Dictionary) -> String:
	if air_time > AIR_DELAY and speeds.has("jump"):
		return "jump"
	var still := speed < (IDLE_LEAVE if current in ["idle", "sneak_still"] else IDLE_ENTER)
	if sneaking:
		return "sneak_still" if still else "sneak"
	if still:
		return "idle"
	var order := ["walk", "jog", "run", "sprint"]
	var have: Array[String] = []
	for c: String in order:
		if speeds.has(c):
			have.append(c)
	if have.is_empty():
		return "idle"
	var pick_i := 0
	for i in range(1, have.size()):
		var b := boundary(float(speeds[have[i - 1]]), float(speeds[have[i]]))
		var ci := have.find(current)
		# Stay in the current clip until clearly past the boundary.
		if ci >= i:
			b -= HYSTERESIS
		else:
			b += HYSTERESIS
		if speed > b:
			pick_i = i
	return have[pick_i]

## The real clip name to play: "sneak_still" is its own low crouch where the model has one, else
## the sneak clip held nearly still.
static func clip_of(choice: String, speeds := {}) -> String:
	if choice == "sneak_still" and not speeds.has("sneak_still"):
		return "sneak"
	return choice

## Playback rate so the feet keep pace with the ground.
const STILL_RATE := 0.03

static func rate(choice: String, speed: float, speeds: Dictionary) -> float:
	match choice:
		"idle":
			return 1.0
		"sneak_still":
			# Never quite 0: a stopped player also stops the blend into the crouch, and the body
			# would stay standing (Marcus, 20 Dec: the first-person view did not come down).
			return 1.0 if speeds.has("sneak_still") else STILL_RATE
		"jump":
			return JUMP_RATE
	var natural := float(speeds.get(choice, 0.0))
	if natural <= 0.01:
		return 1.0
	return clampf(speed / natural, MIN_RATE, MAX_RATE)
