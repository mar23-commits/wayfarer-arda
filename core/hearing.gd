## What is heard where, and what a step sounds like: the rules only (world/sounds.gd plays them).
## Marcus chose sound effects for fighting and movement (docs/DECISIONS.md); the land's own sounds
## (wind, water, birds) have a slider of their own.
class_name Hearing
extends RefCounted

## Every kind of sound: how many recordings, how far off it is heard (m), how much its pitch varies.
const KINDS := {
	"step_grass": [5, 22.0, 0.08], "step_hard": [5, 26.0, 0.06], "step_wood": [5, 26.0, 0.06], "step_bare": [5, 14.0, 0.08],
	"step_leaves": [5, 24.0, 0.08], "step_water": [4, 28.0, 0.1], "hoof": [4, 45.0, 0.08], "stroke": [4, 26.0, 0.08], "splash": [2, 60.0, 0.05],
	"thunder_near": [2, 9000.0, 0.05], "thunder_far": [3, 9000.0, 0.08],
	"hit_body": [5, 45.0, 0.08], "hit_soft": [5, 40.0, 0.08], "kick": [5, 40.0, 0.06], "parry": [5, 60.0, 0.05], "clash": [5, 60.0, 0.05],
	"swing": [4, 24.0, 0.1], "draw": [3, 24.0, 0.04], "sheathe": [2, 20.0, 0.04], "bow_draw": [3, 16.0, 0.05], "bow_loose": [3, 40.0, 0.04],
	"arrow_wood": [5, 45.0, 0.06], "arrow_earth": [5, 30.0, 0.06], "land": [5, 24.0, 0.06], "cloth": [4, 14.0, 0.06],
	"door_open": [2, 26.0, 0.03], "door_close": [4, 26.0, 0.03], "latch": [1, 18.0, 0.03], "coins": [2, 14.0, 0.03], "page": [3, 10.0, 0.04], "take": [2, 14.0, 0.05],
	"anvil": [5, 85.0, 0.03], "hammer": [5, 55.0, 0.05], "chop": [1, 60.0, 0.07], "log": [5, 45.0, 0.06],
	"growl": [3, 40.0, 0.08], "yelp": [3, 60.0, 0.08], "howl": [2, 900.0, 0.05],
	"robin": [4, 70.0, 0.03], "blackbird": [3, 90.0, 0.03], "pigeon": [2, 110.0, 0.02], "owl": [3, 220.0, 0.02], "crow": [3, 160.0, 0.05],
}
## Sounds that go on: each a file that joins on to itself.
const LOOPS := ["wind", "rain", "stream", "fire", "crickets"]

static func file(kind: String, i: int) -> String:
	return "res://assets/sounds/%s_%d.ogg" % [kind, i]

## What a foot falls on. `mask` is the ground mask's pixel there (core/ground_mask.gd), `depth` how
## deep the water stands (m), `path` whether a trodden path runs there.
static func ground(mask: Color, depth: float, path: bool, paved: bool) -> String:
	if depth > 0.03:
		return "step_water"
	if paved or mask.r > 0.45 or mask.g > 0.6 or path:
		return "step_hard"
	return "step_leaves" if mask.b > 0.4 else "step_grass"

## Bare feet are soft on anything dry.
static func step(on: String, bare: bool) -> String:
	return "step_bare" if bare and on in ["step_hard", "step_wood"] else on

## How loud a step is, in dB: a creeping foot is hardly heard, a running one well.
static func step_loudness(speed: float, sneaking: bool) -> float:
	return -13.0 if sneaking else clampf(lerpf(-5.0, 4.0, inverse_lerp(1.0, 6.0, speed)), -5.0, 4.0)

## Which bird might call now: [kind, how likely against the others]. Owls by night, the blackbird in
## spring and summer, the robin all the year.
static func callers(hour: float, month: int, wood: float, town: bool) -> Array:
	if hour < 5.0 or hour > 20.5:
		return [["owl", 1.0]] if wood > 0.1 else [["owl", 0.35]]
	var out := [["robin", 1.0], ["crow", 0.5 if town else 0.8]]
	if month >= 3 and month <= 7:
		out.append(["blackbird", 1.2])
	if month >= 3 and month <= 10:
		out.append(["pigeon", 0.6 + wood])
	return out

static func crickets(hour: float, month: int) -> float:
	return smoothstep(19.5, 21.5, hour if hour > 12.0 else hour + 24.0) * (1.0 - smoothstep(27.5, 29.5, hour if hour > 12.0 else hour + 24.0)) if month >= 6 and month <= 10 else 0.0

## The blow of each daily work: the share of the move at which it falls, and its sound.
const WORK_BLOWS := {"hammer": [0.3, "anvil"], "chop": [0.52, "chop"]}

## Whether a move that has gone from share `a` to share `b` of itself has passed its blow.
static func struck(move: String, a: float, b: float) -> bool:
	if not WORK_BLOWS.has(move):
		return false
	var at: float = WORK_BLOWS[move][0]
	return passed(at, a, b)

## Whether the share `at` of a move lies between two moments of it.
static func passed(at: float, a: float, b: float) -> bool:
	return a < at and b >= at and b - a < 0.5

## What is heard when a blow is taken (Fighter.receive's answer).
static func blow(r: Dictionary, kick := false) -> String:
	if r.get("timed", false):
		return "clash"
	if r.get("blocked", false):
		return "kick" if kick else "parry"
	return "" if not r.get("hit", false) else "kick" if kick else "hit_body"
