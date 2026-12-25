## The bow (spec section 8): hold the left button to draw, release to loose. Arrows fly in an
## arc under gravity and take time to arrive, so far shots aim higher. Arrows come out of the
## quiver and are used up. Pure rules, no nodes.
class_name Archery
extends RefCounted

const FULL_DRAW := 0.9          # seconds to draw fully
const MIN_DRAW := 0.25          # loosed sooner than this, the arrow just drops off the string
const SPEED_MIN := 18.0         # m/s at the least draw that flies
const SPEED_MAX := 58.0         # m/s at full draw (a strong longbow)
const DAMAGE_MIN := 6.0
const DAMAGE_MAX := 30.0
const GRAVITY := 9.81
const DRAG := 0.012             # share of speed lost per second (keeps long shots honest)
const HOLD_BREATH_AFTER := 2.5  # holding a full draw longer than this costs Breath
const HOLD_COST := 12.0         # Breath per second while over-holding
const SHAKE_PER_SECOND := 0.4   # degrees of wobble added per second of over-holding
const QUIVER := 24
const LIFE := 12.0              # seconds before a flying arrow is forgotten

## How far drawn, 0..1, after holding for `held` seconds (eases in: the last bit is the hardest).
static func draw_amount(held: float) -> float:
	var k := clampf(held / FULL_DRAW, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)

static func can_loose(held: float) -> bool:
	return held >= MIN_DRAW

static func speed(draw: float) -> float:
	return lerpf(SPEED_MIN, SPEED_MAX, clampf(draw, 0.0, 1.0))

static func damage(draw: float) -> float:
	return lerpf(DAMAGE_MIN, DAMAGE_MAX, clampf(draw, 0.0, 1.0) * clampf(draw, 0.0, 1.0))

## Weather spoils the aim, for everyone: a wet string and wet feathers in the rain, and nothing sure
## to aim at in a mist. Degrees that an arrow may stray to any side; none in fair weather.
static func stray(rain: float, mist: float) -> float:
	return clampf(rain, 0.0, 1.0) * 1.5 + clampf(mist, 0.0, 1.0) * 0.9

## `dir` led astray: `turn` (0..1) round the way it goes, `far` (0..1) how much of the stray.
static func astray(dir: Vector3, degrees: float, turn: float, far: float) -> Vector3:
	if degrees <= 0.0:
		return dir
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	return dir.rotated(side.rotated(dir.normalized(), turn * TAU), deg_to_rad(degrees) * far)

## One step of an arrow's flight: returns [position, velocity].
static func fly(pos: Vector3, vel: Vector3, dt: float) -> Array:
	var v := vel * (1.0 - DRAG * dt) + Vector3(0, -GRAVITY * dt, 0)
	return [pos + (vel + v) * 0.5 * dt, v]

## Where an arrow loosed with velocity `vel` from `pos` comes back down to height `ground`
## (a quick check for tests and aiming help): returns [distance, seconds].
static func range_on_flat(pos: Vector3, vel: Vector3, ground := 0.0, dt := 1.0 / 120.0) -> Array:
	var p := pos
	var v := vel
	var t := 0.0
	while t < LIFE:
		var r := fly(p, v, dt)
		p = r[0]
		v = r[1]
		t += dt
		if p.y <= ground:
			break
	return [Vector2(p.x - pos.x, p.z - pos.z).length(), t]

## Did a segment of flight (a -> b) pass through a body: a standing capsule at `foot`?
static func hits_body(a: Vector3, b: Vector3, foot: Vector3, height: float, radius: float) -> bool:
	var p := Geometry3D.get_closest_points_between_segments(a, b, foot + Vector3(0, radius, 0), foot + Vector3(0, height - radius, 0))
	return p[0].distance_to(p[1]) <= radius
