## The moves of daily work, made in code for any person model: hoeing, sweeping, smithing, sitting
## with a mug, talking with the hands, carrying pails. No new captures and no new model files: each
## move is a few key poses (where the hands, hips and feet are, in the body's own frame), laid over
## the person's own idle or walk, and the limbs are solved from them. Elbows and knees are true
## hinges, so they can only bend the way a joint does (core/anatomy.gd; test_work_moves).
##
## The body's frame: metres for a body whose hips stand 0.88 above the ground (others are scaled),
## x to the person's left, y up from the ground, z forward.
class_name WorkMoves
extends RefCounted

const FPS := 15.0
const HIPS := 0.88
const HANDS := {"L": ["LeftArm", "LeftForeArm", "LeftHand"], "R": ["RightArm", "RightForeArm", "RightHand"]}
const LEGS := {"L": ["LeftUpLeg", "LeftLeg", "LeftFoot"], "R": ["RightUpLeg", "RightLeg", "RightFoot"]}
const SPINE := ["LowerBack", "Spine", "Spine1"]
const SEAT := 0.47                 # top of a bench or stool
const GRIP := Vector3(0.0, 0.085, -0.03)     # the hollow of the hand, in the hand bone's space
const WRIST_MOST := deg_to_rad(68.0)

## Each move: base "idle" or "walk" (the clip it is laid over), secs, and keys [share of the move,
## pose]. A pose may hold: L, R: the wrists; tool: the way the thing in the right hand points
## ("shaft": from the left hand to the right); bend, lean, twist: the back, in degrees (forward,
## to the left, to the left); look: the head's pitch, up is positive, and turn; hips: moved by;
## FL, FR: the feet's ankles, else where the base has them; toes: degrees a heel is lifted (L, R);
## elbow: how far out the elbows are held. What a key leaves out is as in the first key.
const MOVES := {
	"hoe": {"secs": 2.6, "keys": [
		[0.0, {"L": Vector3(0.06, 1.02, 0.26), "R": Vector3(-0.1, 1.06, 0.44), "tool": "shaft", "bend": 18.0, "twist": -8.0, "look": -34.0, "hips": Vector3(0, -0.04, -0.03), "FL": Vector3(0.12, 0.08, 0.2), "FR": Vector3(-0.15, 0.08, -0.2)}],
		[0.32, {"L": Vector3(0.06, 0.9, 0.3), "R": Vector3(-0.08, 0.7, 0.42), "bend": 40.0, "look": -42.0}],
		[0.62, {"L": Vector3(0.07, 0.92, 0.14), "R": Vector3(-0.09, 0.72, 0.33), "bend": 30.0, "look": -40.0}],
		[1.0, {}]]},
	"rake": {"secs": 2.8, "keys": [
		[0.0, {"L": Vector3(0.08, 1.05, 0.2), "R": Vector3(-0.1, 0.88, 0.44), "tool": "shaft", "bend": 24.0, "twist": -6.0, "look": -32.0, "FL": Vector3(0.12, 0.08, 0.2), "FR": Vector3(-0.15, 0.08, -0.18)}],
		[0.55, {"L": Vector3(0.1, 1.0, 0.0), "R": Vector3(-0.1, 0.82, 0.26), "bend": 14.0, "twist": -16.0}],
		[0.75, {"L": Vector3(0.1, 1.02, 0.05), "R": Vector3(-0.1, 0.96, 0.36), "bend": 16.0}],
		[1.0, {}]]},
	"sweep": {"secs": 1.9, "keys": [
		[0.0, {"L": Vector3(0.14, 1.12, 0.2), "R": Vector3(-0.14, 0.86, 0.34), "tool": "shaft", "bend": 16.0, "twist": -14.0, "look": -36.0}],
		[0.45, {"L": Vector3(0.04, 1.12, 0.26), "R": Vector3(0.0, 0.85, 0.4), "bend": 18.0, "twist": 12.0}],
		[1.0, {}]]},
	"stir": {"secs": 3.0, "keys": [        # a ladle round in the pot over the fire
		[0.0, {"L": Vector3(0.2, 0.92, 0.2), "R": Vector3(-0.16, 0.98, 0.4), "tool": Vector3(0.1, -0.85, 0.5), "bend": 14.0, "look": -28.0}],
		[0.25, {"R": Vector3(-0.08, 0.99, 0.46), "bend": 16.0, "twist": 3.0}],
		[0.5, {"R": Vector3(-0.02, 0.98, 0.4), "twist": 5.0}],
		[0.75, {"R": Vector3(-0.09, 0.98, 0.35), "bend": 13.0, "twist": 1.0}],
		[1.0, {}]]},
	"chop": {"secs": 3.2, "keys": [
		[0.0, {"L": Vector3(0.1, 0.92, 0.24), "R": Vector3(-0.14, 0.88, 0.36), "tool": "shaft", "bend": 10.0, "look": -26.0, "FL": Vector3(0.17, 0.08, 0.06), "FR": Vector3(-0.17, 0.08, -0.06), "elbow": 0.5}],
		[0.3, {"L": Vector3(0.05, 1.42, 0.24), "R": Vector3(-0.1, 1.62, 0.12), "bend": -4.0, "twist": -10.0, "look": -10.0}],
		[0.42, {"L": Vector3(0.04, 1.46, 0.26), "R": Vector3(-0.04, 1.66, 0.14), "bend": -6.0, "look": -12.0}],
		[0.52, {"L": Vector3(0.03, 0.86, 0.36), "R": Vector3(-0.04, 0.82, 0.5), "bend": 38.0, "look": -30.0, "hips": Vector3(0, -0.07, -0.04)}],
		[0.68, {"L": Vector3(0.03, 0.86, 0.36), "R": Vector3(-0.04, 0.82, 0.5), "bend": 36.0, "look": -32.0, "hips": Vector3(0, -0.06, -0.04)}],
		[1.0, {}]]},
	"hammer": {"secs": 1.5, "keys": [
		[0.0, {"L": Vector3(0.2, 0.9, 0.36), "R": Vector3(-0.24, 1.3, 0.24), "tool": Vector3(0.15, 0.85, 0.35), "bend": 12.0, "twist": -10.0, "look": -34.0, "FL": Vector3(0.14, 0.08, 0.12), "FR": Vector3(-0.15, 0.08, -0.1)}],
		[0.3, {"R": Vector3(-0.14, 0.95, 0.42), "tool": Vector3(0.35, 0.05, 0.9), "bend": 18.0, "twist": 2.0}],
		[0.42, {"R": Vector3(-0.15, 0.99, 0.41), "tool": Vector3(0.33, 0.25, 0.9), "bend": 17.0, "twist": 0.0}],
		[1.0, {}]]},
	"wares": {"secs": 6.0, "keys": [
		[0.0, {"L": Vector3(0.2, 0.98, 0.36), "R": Vector3(-0.2, 0.98, 0.36), "bend": 9.0, "look": -18.0}],
		[0.2, {"R": Vector3(-0.05, 0.99, 0.46), "bend": 13.0, "twist": 8.0}],
		[0.4, {"L": Vector3(0.28, 0.98, 0.4), "R": Vector3(-0.26, 1.0, 0.34), "bend": 8.0, "look": 2.0, "twist": -4.0}],
		[0.65, {"R": Vector3(-0.28, 1.12, 0.4), "bend": 3.0, "look": 4.0}],
		[1.0, {}]]},
	"browse": {"secs": 7.0, "keys": [
		[0.0, {"L": Vector3(0.12, 0.97, 0.22), "R": Vector3(-0.1, 0.97, 0.24), "bend": 6.0, "look": -24.0, "elbow": 0.35}],
		[0.3, {"R": Vector3(-0.12, 0.98, 0.46), "bend": 14.0, "twist": 10.0}],
		[0.5, {"R": Vector3(-0.08, 1.12, 0.3), "bend": 5.0, "look": -20.0, "turn": 8.0}],
		[0.75, {"L": Vector3(0.16, 1.02, 0.28), "R": Vector3(-0.12, 1.05, 0.26), "bend": 2.0, "look": -4.0, "turn": -10.0}],
		[1.0, {}]]},
	"wash": {"secs": 1.8, "keys": [
		[0.0, {"L": Vector3(0.13, 0.66, 0.4), "R": Vector3(-0.13, 0.78, 0.36), "bend": 52.0, "look": -34.0, "hips": Vector3(0, -0.08, -0.1), "FL": Vector3(0.16, 0.08, 0.06), "FR": Vector3(-0.16, 0.08, -0.08)}],
		[0.5, {"L": Vector3(0.13, 0.78, 0.36), "R": Vector3(-0.13, 0.66, 0.4), "bend": 54.0}],
		[1.0, {}]]},
	"draw_water": {"fist": true, "secs": 2.4, "keys": [
		[0.0, {"L": Vector3(0.05, 1.36, 0.36), "R": Vector3(-0.05, 0.98, 0.32), "bend": 12.0, "look": -30.0, "FL": Vector3(0.14, 0.08, 0.1), "FR": Vector3(-0.15, 0.08, -0.1)}],
		[0.5, {"L": Vector3(0.05, 0.98, 0.32), "R": Vector3(-0.05, 1.36, 0.36), "bend": 14.0}],
		[1.0, {}]]},
	"pick": {"secs": 5.0, "keys": [
		[0.0, {"L": Vector3(0.12, 1.02, 0.26), "R": Vector3(-0.12, 1.02, 0.28), "bend": 4.0, "look": -10.0}],
		[0.3, {"L": Vector3(0.14, 1.05, 0.28), "R": Vector3(-0.16, 1.68, 0.26), "bend": -8.0, "look": 36.0, "toes": Vector2(0.0, 0.0)}],
		[0.42, {"L": Vector3(0.14, 1.05, 0.28), "R": Vector3(-0.17, 1.72, 0.24), "bend": -8.0, "look": 38.0}],
		[0.72, {"L": Vector3(0.12, 1.0, 0.28), "R": Vector3(0.0, 0.98, 0.3), "bend": 10.0, "look": -30.0}],
		[1.0, {}]]},
	"weed": {"secs": 3.4, "keys": [
		[0.0, {"L": Vector3(0.14, 0.26, 0.42), "R": Vector3(-0.14, 0.22, 0.4), "bend": 62.0, "look": -24.0, "hips": Vector3(0, -0.5, -0.06), "FL": Vector3(0.15, 0.08, 0.22), "FR": Vector3(-0.13, 0.1, -0.34), "toes": Vector2(0.0, 76.0)}],
		[0.3, {"R": Vector3(-0.08, 0.19, 0.45), "bend": 68.0}],
		[0.5, {"R": Vector3(-0.26, 0.34, 0.3), "bend": 56.0, "twist": -10.0}],
		[0.8, {"L": Vector3(0.1, 0.2, 0.45), "bend": 67.0, "twist": 4.0}],
		[1.0, {}]]},
	"sit": {"secs": 5.0, "sit": true, "keys": [
		[0.0, {"L": Vector3(0.13, 0.6, 0.27), "R": Vector3(-0.13, 0.6, 0.27), "bend": 6.0, "look": -2.0, "turn": 6.0}],
		[0.5, {"bend": 8.0, "look": -6.0, "turn": -14.0}],
		[1.0, {}]]},
	"sit_drink": {"secs": 9.0, "sit": true, "keys": [
		[0.0, {"L": Vector3(0.13, 0.6, 0.27), "R": Vector3(-0.17, 0.82, 0.3), "tool": Vector3(0.0, 1.0, 0.0), "bend": 6.0, "look": -4.0, "turn": 12.0}],
		[0.3, {"R": Vector3(-0.16, 0.84, 0.3), "turn": -12.0, "look": 2.0}],
		[0.42, {"R": Vector3(-0.09, 1.0, 0.24), "tool": Vector3(0.2, 0.9, -0.3), "bend": 2.0, "look": 6.0, "turn": 0.0}],
		[0.52, {"R": Vector3(-0.08, 1.02, 0.23), "tool": Vector3(0.25, 0.7, -0.6), "bend": -2.0, "look": 14.0, "turn": 0.0}],
		[0.66, {"R": Vector3(-0.17, 0.84, 0.3), "turn": 4.0}],
		[1.0, {}]]},
	"sit_talk": {"secs": 6.4, "sit": true, "keys": [
		[0.0, {"L": Vector3(0.13, 0.6, 0.27), "R": Vector3(-0.16, 0.66, 0.28), "bend": 9.0, "look": 0.0, "turn": 16.0}],
		[0.2, {"R": Vector3(-0.2, 0.95, 0.32), "bend": 5.0, "look": 4.0, "turn": 20.0}],
		[0.34, {"R": Vector3(-0.26, 0.86, 0.36), "bend": 7.0, "turn": 14.0}],
		[0.55, {"L": Vector3(0.2, 0.9, 0.32), "R": Vector3(-0.2, 0.9, 0.32), "bend": 4.0, "look": 6.0, "turn": 18.0}],
		[0.8, {"bend": 10.0, "look": -4.0}],
		[1.0, {}]]},
	"sit_pipe": {"secs": 8.0, "sit": true, "keys": [
		[0.0, {"L": Vector3(0.13, 0.6, 0.27), "R": Vector3(-0.07, 1.0, 0.22), "tool": Vector3(0.1, 0.3, 0.9), "bend": 0.0, "look": 4.0}],
		[0.4, {"R": Vector3(-0.07, 1.0, 0.22), "look": 6.0, "turn": 6.0}],
		[0.55, {"R": Vector3(-0.18, 0.82, 0.3), "tool": Vector3(0.1, 0.4, 0.9), "look": 12.0, "turn": -8.0}],
		[0.85, {"R": Vector3(-0.17, 0.84, 0.3), "look": 8.0, "turn": -10.0}],
		[1.0, {}]]},
	"sit_fish": {"secs": 7.0, "sit": true, "keys": [
		[0.0, {"L": Vector3(0.02, 0.68, 0.3), "R": Vector3(-0.08, 0.74, 0.42), "tool": "shaft", "bend": 12.0, "look": -14.0}],
		[0.5, {"R": Vector3(-0.08, 0.77, 0.42), "bend": 14.0, "look": -18.0, "turn": 6.0}],
		[1.0, {}]]},
	"sit_read": {"secs": 7.0, "sit": true, "keys": [
		[0.0, {"L": Vector3(0.12, 0.8, 0.3), "R": Vector3(-0.12, 0.8, 0.3), "tool": Vector3(0.0, 0.8, -0.6), "bend": 8.0, "look": -30.0, "turn": 5.0}],
		[0.5, {"look": -34.0, "turn": -5.0}],
		[1.0, {}]]},
	"talk": {"secs": 7.2, "keys": [
		[0.0, {"L": Vector3(0.14, 0.95, 0.22), "R": Vector3(-0.14, 0.95, 0.22), "look": 0.0, "elbow": 0.35}],
		[0.16, {"R": Vector3(-0.2, 1.14, 0.32), "look": 3.0, "turn": 4.0}],
		[0.28, {"R": Vector3(-0.27, 1.06, 0.36), "bend": 3.0, "look": 0.0}],
		[0.45, {"L": Vector3(0.24, 1.08, 0.32), "R": Vector3(-0.24, 1.08, 0.32), "bend": -2.0, "look": 5.0}],
		[0.62, {"L": Vector3(0.16, 1.0, 0.28), "bend": 4.0, "look": -4.0, "turn": -5.0}],
		[0.8, {"R": Vector3(-0.18, 1.2, 0.3), "look": 2.0}],
		[1.0, {}]]},
	"listen": {"secs": 5.6, "keys": [
		[0.0, {"L": Vector3(0.05, 0.93, 0.22), "R": Vector3(-0.05, 0.92, 0.24), "look": 0.0, "elbow": 0.35}],
		[0.3, {"look": -9.0}],
		[0.4, {"look": 2.0}],
		[0.5, {"look": -8.0, "turn": 4.0}],
		[0.7, {"look": 0.0, "lean": 2.0, "turn": 5.0}],
		[1.0, {}]]},
	"folded": {"secs": 6.0, "keys": [      # arms folded: a man with time to spare
		[0.0, {"L": Vector3(-0.09, 1.13, 0.2), "R": Vector3(0.09, 1.08, 0.24), "look": 0.0, "turn": 14.0, "elbow": 0.5}],
		[0.5, {"turn": -18.0, "look": -3.0}],
		[1.0, {}]]},
	"watch": {"secs": 8.0, "keys": [       # by a gate, a staff or spear in the hand
		[0.0, {"L": Vector3(0.24, 0.84, 0.05), "R": Vector3(-0.3, 1.12, 0.22), "tool": Vector3(0.0, 1.0, 0.0), "look": 0.0, "turn": 26.0, "elbow": 0.3}],
		[0.4, {"turn": 24.0}],
		[0.55, {"turn": -28.0}],
		[0.9, {"turn": -24.0}],
		[1.0, {}]]},
	"pipe": {"secs": 2.4, "keys": [        # playing a wooden pipe
		[0.0, {"L": Vector3(0.03, 1.42, 0.25), "R": Vector3(-0.035, 1.33, 0.33), "tool": Vector3(0.0, -0.75, 0.6), "bend": 1.0, "look": -8.0, "elbow": 0.45}],
		[0.25, {"look": -9.0, "lean": 0.8}],
		[0.5, {"look": -7.0, "bend": 1.6}],
		[0.75, {"look": -9.0, "lean": -0.8}],
		[1.0, {}]]},
	# In deep water, made as if upright: Hero lays the body down upon the water (world/swimming.gd).
	"swim": {"secs": 2.3, "afloat": true, "keys": [      # the breaststroke: a glide, the arms round, the knees up, and a kick
		[0.0, {"L": Vector3(0.09, 1.83, 0.2), "R": Vector3(-0.09, 1.83, 0.2), "look": 50.0, "bend": 0.0, "FL": Vector3(0.09, 0.05, -0.06), "FR": Vector3(-0.09, 0.05, -0.06), "point": 34.0, "elbow": 0.6}],
		[0.16, {}],
		[0.4, {"L": Vector3(0.44, 1.5, 0.26), "R": Vector3(-0.44, 1.5, 0.26), "look": 56.0, "bend": -5.0}],
		[0.58, {"L": Vector3(0.12, 1.2, 0.27), "R": Vector3(-0.12, 1.2, 0.27), "look": 56.0, "bend": -7.0, "FL": Vector3(0.17, 0.42, -0.1), "FR": Vector3(-0.17, 0.42, -0.1), "point": 46.0}],
		[0.74, {"L": Vector3(0.08, 1.6, 0.27), "R": Vector3(-0.08, 1.6, 0.27), "FL": Vector3(0.36, 0.24, -0.06), "FR": Vector3(-0.36, 0.24, -0.06), "point": 26.0}],
		[0.88, {"FL": Vector3(0.14, 0.07, -0.06), "FR": Vector3(-0.14, 0.07, -0.06), "point": 34.0}],
		[1.0, {}]]},
	"tread": {"secs": 2.0, "afloat": true, "keys": [     # upright, the hands sculling and the legs going round
		[0.0, {"L": Vector3(0.44, 1.14, 0.24), "R": Vector3(-0.44, 1.14, 0.24), "bend": 8.0, "look": 6.0, "FL": Vector3(0.13, 0.3, 0.16), "FR": Vector3(-0.15, 0.12, -0.12), "point": 20.0, "elbow": 0.7}],
		[0.25, {"L": Vector3(0.22, 1.1, 0.36), "R": Vector3(-0.22, 1.1, 0.36), "FL": Vector3(0.2, 0.18, 0.08), "FR": Vector3(-0.12, 0.26, -0.1)}],
		[0.5, {"FL": Vector3(0.15, 0.12, -0.12), "FR": Vector3(-0.13, 0.3, 0.16)}],
		[0.75, {"L": Vector3(0.22, 1.1, 0.36), "R": Vector3(-0.22, 1.1, 0.36), "FL": Vector3(0.12, 0.26, -0.1), "FR": Vector3(-0.2, 0.18, 0.08)}],
		[1.0, {}]]},
	"sing": {"secs": 7.0, "keys": [
		[0.0, {"L": Vector3(0.12, 1.0, 0.24), "R": Vector3(-0.12, 1.0, 0.24), "look": 10.0, "elbow": 0.35}],
		[0.4, {"L": Vector3(0.32, 1.12, 0.32), "R": Vector3(-0.3, 1.1, 0.32), "bend": -5.0, "look": 18.0}],
		[0.7, {"L": Vector3(0.2, 1.06, 0.3), "R": Vector3(-0.05, 1.16, 0.2), "bend": 0.0, "look": 12.0, "turn": 10.0}],
		[1.0, {}]]},
	# On the move: the arms hold something while the legs walk. A tool's way is the body's.
	"carry_pails": {"base": "walk", "fist": true, "keys": [[0.0, {"L": Vector3(0.36, 0.76, 0.06), "R": Vector3(-0.36, 0.76, 0.06), "tool": Vector3(0.0, 0.0, 1.0), "elbow": 0.4}]]},
	"carry_basket": {"base": "walk", "keys": [[0.0, {"L": Vector3(0.17, 0.98, 0.3), "R": Vector3(-0.17, 0.98, 0.3), "elbow": 0.4}]]},
	"carry_sack": {"base": "walk", "fist": true, "keys": [[0.0, {"R": Vector3(-0.16, 1.17, 0.215), "bend": 11.0, "lean": 2.0, "elbow": 0.3}]]},
	"carry_tool": {"base": "walk", "fist": true, "keys": [[0.0, {"R": Vector3(-0.18, 1.13, 0.22), "tool": Vector3(-0.1, 0.7, -0.7), "elbow": 0.25}]]},
	"carry_light": {"base": "walk", "keys": [[0.0, {"R": Vector3(-0.27, 1.12, 0.34), "tool": Vector3(0.0, 0.0, 1.0), "elbow": 0.35}]]},
}

static func has(move: String) -> bool:
	return MOVES.has(move)

## Whether the skirt lies over the lap in it: sitting, kneeling and crouching.
static func lays_skirt(move: String) -> bool:
	return MOVES.has(move) and (MOVES[move].get("sit", false) or MOVES[move].keys[0][1].has("toes"))

## Someone who stops with a load keeps hold of it: "carry_sack" standing is "carry_sack_still".
const STILL := "_still"

static func move_of(move: String) -> Dictionary:
	if not move.ends_with(STILL):
		return MOVES[move]
	return {"secs": 8.0, "breath": 0.8, "fist": MOVES[move.trim_suffix(STILL)].get("fist", false), "keys": MOVES[move.trim_suffix(STILL)].keys.duplicate(true)}

static func is_walk(move: String) -> bool:
	return MOVES.has(move) and MOVES[move].get("base", "idle") == "walk"

static func is_seated(move: String) -> bool:
	return MOVES.has(move) and bool(MOVES[move].get("sit", false))

## The height of seat a person's own legs would choose: set on another, they are raised or lowered.
static func seat_of(p: Person) -> float:
	var sk := p.skeleton()
	return SEAT * p.scale.y * (sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / HIPS if sk else 1.0)

## Made once for each model and move: every person of that model shares it.
static var _made := {}

## The move as an animation for this skeleton, whose clips are found with `find` (a clip's name ->
## Animation). `key` names the model.
static func make(move: String, key: String, sk: Skeleton3D, base: Animation) -> Animation:
	var id := key + ":" + move
	if not _made.has(id):
		_made[id] = _build(move_of(move), sk, base)
		_grips[id] = _tool_in_hand(move_of(move), sk, base)
	return _made[id]

## How a tool lies in the right hand's own space, for a move already made: +Y along it to its
## working end, +Z the way its blade looks (down and back toward the worker).
static var _grips := {}
static func grip(move: String, key: String) -> Transform3D:
	return _grips.get(key + ":" + move, WeaponFactory.GRIP_XFORM())

static func _tool_in_hand(m: Dictionary, sk: Skeleton3D, base: Animation) -> Transform3D:
	var share: float = m.keys[1][0] if m.keys.size() > 1 else 0.0
	var secs: float = m.get("secs", base.length)
	var hand := _global(sk, pose_at(m, sk, base, secs * share, secs), sk.find_bone("RightHand")).basis.orthonormalized()
	var y := Vector3.RIGHT
	var way: Variant = _values(m, share).get("tool")
	if way is Vector3:      # (however little the wrist can turn, a staff stands upright and a hoe lies over the shoulder)
		y = (hand.inverse() * (way as Vector3)).normalized()
	var blade := hand.inverse() * Vector3(0.0, -1.0, -0.5)
	var z := (blade - y * blade.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), GRIP)

## `at_rest`: from the model's own rest pose, and only the names of the bones from the base.
static func build(m: Dictionary, sk: Skeleton3D, base: Animation, at_rest: bool) -> Animation:
	return _build(m, sk, base, at_rest)

static func _build(m: Dictionary, sk: Skeleton3D, base: Animation, at_rest := false) -> Animation:
	var walk: bool = m.get("base", "idle") == "walk"
	var secs: float = base.length if walk else float(m.secs)
	var n := maxi(2, int(round(secs * FPS)))
	var out := Animation.new()
	out.length = secs
	out.loop_mode = Animation.LOOP_LINEAR
	var prefix := ""
	for i in base.get_track_count():
		var path := str(base.track_get_path(i))
		if path.contains(":"):
			prefix = path.get_slice(":", 0)
			break
	# Every bone the base moves, and those a move turns itself.
	var bones := {}
	var hips := sk.find_bone("Hips")
	for i in base.get_track_count():
		if base.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			bones[sk.find_bone(String(base.track_get_path(i).get_concatenated_subnames()))] = -1
	for b: String in SPINE + HANDS.L + HANDS.R + LEGS.L + LEGS.R + ["LeftShoulder", "RightShoulder", "Neck", "Neck1", "Head", "LeftFingerBase", "RightFingerBase", "LeftHandFinger1", "RightHandFinger1", "LThumb", "RThumb"]:
		bones[sk.find_bone(b)] = -1
	if m.get("sit", false) or m.keys[0][1].has("toes"):
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).begins_with("Skirt"):
				bones[b] = -1
	bones.erase(-1)
	for b: int in bones:
		bones[b] = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(bones[b], NodePath("%s:%s" % [prefix, sk.get_bone_name(b)]))
	var at := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(at, NodePath("%s:Hips" % prefix))
	var from := Animation.new() if at_rest else base
	for f in n + 1:
		var t := secs * f / n
		var local := pose_at(m, sk, from, t, secs)
		for b: int in bones:
			out.rotation_track_insert_key(bones[b], t, (local[b] as Transform3D).basis.get_rotation_quaternion())
		out.position_track_insert_key(at, t, (local[hips] as Transform3D).origin)
	return out

## The people are modelled with the arms held out, and the shoulders raised with them: let down again.
static func shoulder_drop(side: String, degrees: float) -> Quaternion:
	return Quaternion(Vector3.BACK, deg_to_rad(-degrees if side == "Left" else degrees))

## The base clip's pose at time t, each bone in its parent's space.
static func _base_pose(sk: Skeleton3D, base: Animation, t: float) -> Array:
	var out: Array = []
	for b in sk.get_bone_count():
		out.append(sk.get_bone_rest(b))
	for i in base.get_track_count():
		var b := sk.find_bone(String(base.track_get_path(i).get_concatenated_subnames()))
		if b < 0:
			continue
		match base.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				out[b] = Transform3D(Basis(base.rotation_track_interpolate(i, t)), out[b].origin)
			Animation.TYPE_POSITION_3D:
				out[b] = Transform3D(out[b].basis, base.position_track_interpolate(i, t))
	return out

static func _global(sk: Skeleton3D, local: Array, b: int) -> Transform3D:
	var out: Transform3D = local[b]
	var p := sk.get_bone_parent(b)
	while p >= 0:
		out = (local[p] as Transform3D) * out
		p = sk.get_bone_parent(p)
	return out

## Turns bone b so its global basis is `basis`.
static func _set_global(sk: Skeleton3D, local: Array, b: int, basis: Basis) -> void:
	var p := sk.get_bone_parent(b)
	var up := _global(sk, local, p).basis if p >= 0 else Basis()
	local[b] = Transform3D((up.orthonormalized().inverse() * basis).orthonormalized(), (local[b] as Transform3D).origin)

## The keys, eased: every value of a pose at share u of the move.
static func _values(m: Dictionary, u: float) -> Dictionary:
	var keys: Array = m.keys
	var first: Dictionary = keys[0][1]
	if keys.size() == 1:
		return first
	var i := 0
	while i < keys.size() - 2 and u >= float(keys[i + 1][0]):
		i += 1
	var a: Dictionary = keys[i][1]
	var b: Dictionary = keys[i + 1][1]
	var k := smoothstep(0.0, 1.0, clampf((u - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0])), 0.0, 1.0))
	var out := first.duplicate()
	for name: String in a.keys() + b.keys() + first.keys():
		var none: Variant = Vector3.ZERO if name == "hips" else (Vector2.ZERO if name == "toes" else 0.0)
		var x: Variant = a.get(name, first.get(name, none))
		var y: Variant = b.get(name, first.get(name, none))
		out[name] = x if x is String else lerp(x, y, k)
	return out

static func pose_at(m: Dictionary, sk: Skeleton3D, base: Animation, t: float, secs: float) -> Array:
	var walk: bool = m.get("base", "idle") == "walk"
	var v := _values(m, clampf(t / secs, 0.0, 1.0))
	if m.has("breath"):      # in and out, some four seconds each
		v["bend"] = float(v.get("bend", 0.0)) - float(m.breath) * sin(TAU * t / (secs / roundf(secs / 4.0)))
	# A move is not as long as the idle it lies over: the idle is held still, so nothing jumps.
	var local := _base_pose(sk, base, t if walk else 0.0)
	var hips := sk.find_bone("Hips")
	var tall := sk.get_bone_global_rest(hips).origin.y
	var k := tall / HIPS
	# Where the feet stand before the hips move.
	var feet := {}
	var foot_turn := {}
	for s: String in LEGS:
		var g := _global(sk, local, sk.find_bone(LEGS[s][2]))
		feet[s] = g.origin
		foot_turn[s] = g.basis.orthonormalized()
	if not walk:
		var g := _global(sk, local, hips)
		var move: Vector3 = (v.get("hips", Vector3.ZERO) as Vector3) * k
		if m.get("sit", false):
			# On the seat, whatever the person's height (the crowd's seats are made to their size).
			move = Vector3(0.0, SEAT * k + 0.1 * k - g.origin.y, -g.origin.z)
			for s: String in feet:
				feet[s] = Vector3((0.13 if s == "L" else -0.13) * k, feet[s].y, 0.4 * k)
		var to := g.translated(move)
		var p := sk.get_bone_parent(hips)
		local[hips] = (_global(sk, local, p).affine_inverse() if p >= 0 else Transform3D()) * to
		for s: String in LEGS:
			var f: String = "F" + s
			if v.has(f):
				feet[s] = (v[f] as Vector3) * k
			var lift: float = 0.0
			if v.has("toes"):
				lift = v.toes.x if s == "L" else v.toes.y
			lift += float(v.get("point", 0.0))
			var turned: Basis = Basis(Vector3.RIGHT, deg_to_rad(lift)) * (foot_turn[s] as Basis)
			_limb(sk, local, LEGS[s], feet[s], Vector3(0.0, 0.0, 1.0) + Vector3(0.25 if s == "L" else -0.25, 0, 0), Vector3.RIGHT)
			_set_global(sk, local, sk.find_bone(LEGS[s][2]), turned)
		if m.get("sit", false) or m.keys[0][1].has("toes"):
			_lay_skirt(sk, local)
	# The back bends a third in each of its joints; the head keeps its own look.
	var turn := Basis(Vector3.UP, deg_to_rad(float(v.get("twist", 0.0))) / 3.0) * Basis(Vector3.RIGHT, deg_to_rad(float(v.get("bend", 0.0))) / 3.0) * Basis(Vector3.BACK, deg_to_rad(-float(v.get("lean", 0.0))) / 3.0)
	for b: String in SPINE:
		var i := sk.find_bone(b)
		_set_global(sk, local, i, turn * _global(sk, local, i).basis.orthonormalized())
	if not walk or v.has("bend"):
		var i := sk.find_bone("Head")
		var neck := sk.find_bone("Neck")
		var want := Basis(Vector3.UP, deg_to_rad(float(v.get("turn", 0.0)))) * Basis(Vector3.RIGHT, deg_to_rad(-float(v.get("look", 0.0)))) * sk.get_bone_global_rest(i).basis.orthonormalized()
		var now := _global(sk, local, neck).basis.orthonormalized()
		# The neck takes a share of it, so no head is folded back on a straight neck.
		var head_now := _global(sk, local, i).basis.orthonormalized()
		var step := Quaternion(want * head_now.inverse())
		_set_global(sk, local, neck, Basis(Quaternion.IDENTITY.slerp(step, 0.5)) * now)
		_set_global(sk, local, i, want)
	if m.has("drop"):
		for s: String in ["Left", "Right"]:
			var i := sk.find_bone(s + "Shoulder")
			_set_global(sk, local, i, Basis(shoulder_drop(s, float(m.drop))) * _global(sk, local, i).basis.orthonormalized())
	for s: String in HANDS:
		if not v.has(s):
			continue
		var out_by := Vector3(1.0 if s == "L" else -1.0, 0.0, 0.0) * float(v.get("elbow", 0.2))
		var target: Vector3 = (v[s] as Vector3) * k
		if walk:      # it goes with the walker's own rise and fall
			target += _global(sk, local, hips).origin - Vector3(0.0, tall, 0.0)
		_limb(sk, local, HANDS[s], target, Vector3(0.0, -1.0, -0.35) + out_by * 2.0, Vector3.ZERO)
	for s: String in HANDS:
		if v.has(s):
			_curl(sk, local, s, 1.0 if v.has("tool") and s == "R" or v.get("tool") is String or m.get("fist", false) else float(m.get("open", 0.3)))
	if v.has("tool"):
		var i := sk.find_bone("RightHand")
		var way: Vector3
		if v.tool is String:
			way = (_grip(sk, local, "R") - _grip(sk, local, "L")).normalized()
		else:
			way = (v.tool as Vector3).normalized()
		var now := _global(sk, local, i).basis.orthonormalized()
		var step := Quaternion(now.x.normalized(), way)
		var angle := step.get_angle()
		if angle > WRIST_MOST:
			step = Quaternion(step.get_axis().normalized(), WRIST_MOST)
		_set_global(sk, local, i, Basis(step) * now)
	return local

## A long skirt lies over the lap of whoever sits or kneels, and falls from the knees: its springs
## (Person.SPRING) rest in this pose.
static func _lay_skirt(sk: Skeleton3D, local: Array) -> void:
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if not n.begins_with("Skirt"):
			continue
		var rest := sk.get_bone_global_rest(sk.find_bone(n.left(6) + "1")).origin
		var front := smoothstep(-0.06, 0.1, rest.z)
		var down := Vector3(rest.x * 0.8, -1.0, -0.12)
		var over := Vector3(rest.x * 1.1, 0.02, 1.0) if n.ends_with("1") else Vector3(rest.x * 0.5, -1.0, 0.1)
		var way := down.lerp(over, front).normalized()
		var g := sk.get_bone_global_rest(b).basis.orthonormalized()
		_set_global(sk, local, b, Basis(Quaternion(g.y.normalized(), way)) * g)

static func _grip(sk: Skeleton3D, local: Array, s: String) -> Vector3:
	return _global(sk, local, sk.find_bone(HANDS[s][2])) * GRIP

## The fingers and thumb closed round what they hold (much 1), or only a little, as a hand at ease is.
const CURLS := {"FingerBase": Vector2(12.0, 58.0), "HandFinger1": Vector2(20.0, 84.0), "Thumb": Vector2(8.0, 34.0)}
static func _curl(sk: Skeleton3D, local: Array, s: String, much: float) -> void:
	for part: String in CURLS:
		var i := sk.find_bone((s if part == "Thumb" else "Left" if s == "L" else "Right") + part)
		if i >= 0:
			var rest := sk.get_bone_rest(i)
			local[i] = Transform3D(rest.basis * Basis(Vector3.RIGHT, deg_to_rad(lerpf(CURLS[part].x, CURLS[part].y, much))), rest.origin)

## Two bones and what hangs from them: the end goes to `target` (as near as it reaches), the middle
## joint toward `pole`. Both turn about one hinge. `axis0` is that hinge at rest (zero: found from the
## bend the limb has at rest).
static func _limb(sk: Skeleton3D, local: Array, names: Array, target: Vector3, pole: Vector3, axis0: Vector3) -> void:
	var a := sk.find_bone(names[0])
	var b := sk.find_bone(names[1])
	var c := sk.find_bone(names[2])
	var ra := sk.get_bone_global_rest(a)
	var rb := sk.get_bone_global_rest(b)
	var rc := sk.get_bone_global_rest(c)
	var up0 := (rb.origin - ra.origin)
	var low0 := (rc.origin - rb.origin)
	var la := up0.length()
	var lb := low0.length()
	var from := _global(sk, local, a).origin
	var to := target - from
	var d := clampf(to.length(), absf(la - lb) + 0.02, (la + lb) * 0.985)
	var dir := to.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var along := (la * la - lb * lb + d * d) / (2.0 * d)
	var off := sqrt(maxf(la * la - along * along, 0.0))
	var mid := from + dir * along + side * off
	var up := (mid - from).normalized()
	var low := (from + dir * d - mid).normalized()
	var hinge0 := axis0 if axis0 != Vector3.ZERO else up0.normalized().cross(low0.normalized())
	hinge0 = (hinge0 - up0.normalized() * hinge0.dot(up0.normalized())).normalized()
	var hinge := up.cross(low).normalized()
	_set_global(sk, local, a, _frame(up, hinge) * _frame(up0.normalized(), hinge0).inverse() * ra.basis.orthonormalized())
	var low_hinge0 := (hinge0 - low0.normalized() * hinge0.dot(low0.normalized())).normalized()
	_set_global(sk, local, b, _frame(low, hinge) * _frame(low0.normalized(), low_hinge0).inverse() * rb.basis.orthonormalized())

static func _frame(y: Vector3, x: Vector3) -> Basis:
	return Basis(x, y, x.cross(y)).orthonormalized()
