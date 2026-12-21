## The Trollshaws after the Last Bridge (13 October on). On the 13th the Ranger's party comes down
## the Road from the west and crosses the bridge: the Ranger stoops and takes up the pale green
## stone, and soon after they leave the Road northward into the hills. The hero only watches, and
## may follow their trail days behind them, up to a clearing where three trolls stand turned to
## stone: one stooping, two standing as if staring, an old bird's nest behind one's ear; the ashes
## of a small fire where someone ate not long ago. Pure rules: testable headless.
class_name StoneTrolls
extends RefCounted

## The three trolls: where each stands in the clearing (from its middle), which way it faces
## (yaw, radians), and how it stands ("stoop" or "stand").
const TROLLS := [
	{"at": Vector2(-4.5, 2.0), "yaw": 0.6, "pose": "stoop"},
	{"at": Vector2(3.5, -3.5), "yaw": -0.5, "pose": "stand"},
	{"at": Vector2(5.0, 4.0), "yaw": -2.2, "pose": "stand"},
]
const SIZE := 3.0              # times a man's size: five metres and more
const NEST_ON := 1             # the troll with the bird's nest behind its ear

## The party on the 13th: walking pace, and when the Ranger stoops on the bridge.
const PACE := 1.35             # m/s
const START_BACK := 420.0      # they are first seen this far west of the bridge, on the Road
const STOOP := 3.5             # seconds he stoops on the bridge
## Where they leave the Road, north into the hills.
static func turn_off() -> Vector2:
	return WorldLayout.road_closest(Vector2(5860.0, 150.0))[1]
const WARY := 30.0             # nearer than this, the Ranger turns and looks hard at the hero

static func centre() -> Vector2:
	return WorldLayout.TROLL_CLEARING

static func troll_at(i: int) -> Vector2:
	return centre() + (TROLLS[i].at as Vector2)

## The trail north from the Road to the clearing: how the party went, winding up the hills.
static func trail() -> Array:
	var c := centre()
	var t := turn_off()
	return [t, t + Vector2(90.0, -170.0), Vector2(6080.0, -330.0), Vector2(6290.0, -420.0), Vector2(6400.0, -590.0), c + Vector2(-22.0, 6.0)]

## Signs along the trail and in the clearing, to look at.
const SIGNS := ["trail_turn", "trail_prints", "troll_stoop", "troll_nest", "troll_fire"]
static func sign_at(k: String) -> Vector2:
	var tr := trail()
	match k:
		"trail_turn":
			return (tr[0] as Vector2) + Vector2(4.0, -8.0)
		"trail_prints":
			return tr[2]
		"troll_stoop":
			return troll_at(0) + Vector2(2.4, 1.2)
		"troll_nest":
			return troll_at(NEST_ON) + Vector2(-1.6, 1.4)
		"troll_fire":
			return centre() + Vector2(-8.0, -6.0)
	return centre()

## The next sign the hero has not looked at yet ("" when all are seen).
static func next_sign(flags: Dictionary) -> String:
	for k: String in SIGNS:
		if not flags.has(k):
			return k
	return ""

## The party's way on the 13th: down the Road from the west, over the bridge, on to the turn-off,
## then up the trail; s metres along it.
static func party_path() -> Array:
	var c := LastBridge.centre()
	var pts: Array = []
	var start := WorldLayout.road_closest(c - LastBridge.along() * START_BACK)[1] as Vector2
	for k in 12:
		pts.append(WorldLayout.road_closest(start.lerp(c, k / 12.0))[1])
	pts.append(c)
	for k in range(1, 9):
		pts.append(WorldLayout.road_closest(c.lerp(turn_off(), k / 8.0))[1])
	var tr := trail()
	for k in range(1, tr.size()):
		pts.append(tr[k])
	return pts

static func path_length(pts: Array) -> float:
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector2).distance_to(pts[i + 1])
	return total

static func along_path(pts: Array, s: float) -> Vector2:
	for i in pts.size() - 1:
		var l := (pts[i] as Vector2).distance_to(pts[i + 1])
		if s <= l:
			return (pts[i] as Vector2).lerp(pts[i + 1], s / maxf(l, 0.01))
		s -= l
	return pts[pts.size() - 1]

## How far along the path the bridge's middle is.
static func bridge_s(pts: Array) -> float:
	var s := 0.0
	for i in pts.size() - 1:
		if (pts[i] as Vector2).distance_to(LastBridge.centre()) < 0.01:
			return s
		s += (pts[i] as Vector2).distance_to(pts[i + 1])
	return s

## Where the leader (the Ranger) is t seconds after they are first seen: walking, with a halt
## on the bridge while he stoops for the stone.
static func leader_s(pts: Array, t: float) -> float:
	var at_bridge := bridge_s(pts)
	var reach := at_bridge / PACE
	if t < reach:
		return t * PACE
	if t < reach + STOOP:
		return at_bridge
	return minf(at_bridge + (t - reach - STOOP) * PACE, path_length(pts))

## True while the Ranger is stooping for the stone.
static func stooping(pts: Array, t: float) -> bool:
	var reach := bridge_s(pts) / PACE
	return t >= reach and t < reach + STOOP

## True once he has taken the stone up.
static func stone_taken(pts: Array, t: float) -> bool:
	return t >= bridge_s(pts) / PACE + STOOP * 0.6

## Once they are up the trail out of sight: gone.
static func party_gone(pts: Array, t: float) -> bool:
	return leader_s(pts, t) >= path_length(pts) - 1.0 or leader_s(pts, t) > bridge_s(pts) + turn_off().distance_to(LastBridge.centre()) + 260.0
