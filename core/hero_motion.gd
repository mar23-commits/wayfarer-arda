## The hero's movement rules, as pure functions: testable headless.
## Spec section 8: WASD in any direction relative to the camera, Shift sprints (forward only),
## Space jumps, Ctrl or C toggles sneaking.
class_name HeroMotion
extends RefCounted

const WALK := 4.0          # m/s, a brisk walk
const RUN_BACK := 3.0      # moving backwards is slower
const SPRINT := 7.5        # a real sprint (CMU 143_01 runs at 6.8 m/s)
const SNEAK := 1.3         # a crouched walk
const JUMP_SPEED := 4.4    # clears fences, low rocks and streams (about 1 m)
const GRAVITY := 9.8
const DODGE_SPEED := 5.0      # m/s during a dodge
const TURN_RATE := 10.0    # how quickly the body turns toward where it walks (third person)

## World-space direction (unit or zero) for stick/keys input relative to the camera's yaw.
## input.x: right positive; input.y: back positive (Godot's get_vector convention).
static func move_direction(input: Vector2, camera_yaw: float) -> Vector3:
	if input.length() < 0.01:
		return Vector3.ZERO
	var v := Vector3(input.x, 0.0, input.y).limit_length(1.0)
	return Basis(Vector3.UP, camera_yaw) * v

## Sprint only counts when the hero is going forward (straight or diagonally).
static func can_sprint(input: Vector2) -> bool:
	return input.y < -0.3

static func speed(input: Vector2, sprint_held: bool, sneaking: bool) -> float:
	if input.length() < 0.01:
		return 0.0
	if sneaking:
		return SNEAK
	if sprint_held and can_sprint(input):
		return SPRINT
	if input.y > 0.3 and absf(input.x) < 0.3:
		return RUN_BACK
	return WALK

## Turn `from` toward `to` (radians) by at most rate*dt, along the shorter way round.
static func turn_toward(from: float, to: float, rate: float, dt: float) -> float:
	var d := wrapf(to - from, -PI, PI)
	var step := rate * dt
	if absf(d) <= step:
		return to
	return from + signf(d) * step

## Head-bob offset for the third-person camera: gentle, tied to distance walked.
static func bob(distance_walked: float, speed_now: float) -> Vector2:
	var amount := clampf(speed_now / SPRINT, 0.0, 1.0)
	var phase := distance_walked * 1.7
	return Vector2(sin(phase) * 0.025, absf(cos(phase)) * 0.04) * amount

## How fast the hero may move while fighting: slowed by a blow or a raised guard, stopped when
## staggered or down.
static func fight_speed_factor(act: int) -> float:
	match act:
		Fighter.Act.WINDUP, Fighter.Act.STRIKE, Fighter.Act.RECOVER:
			return 0.3
		Fighter.Act.BLOCK:
			return 0.5
		Fighter.Act.STAGGER, Fighter.Act.DOWN:
			return 0.0
	return 1.0
