## Room among people (seen 25 Dec 2026: hero and horse went straight through those in the street). Whoever
## is on their feet steps out of the way of one coming at them, further for a horse; and one who sits or
## works stays, and is gone round. Pure rules.
class_name Crowd
extends RefCounted

const ROOM := 0.62           # metres between two people passing
const HORSE_ROOM := 1.35
const LOOK_ON := 1.1         # seconds ahead they see it coming
const STEP := 4.0            # how quickly they step (share a second)
const TOUCH := 0.48          # nobody comes nearer to another's middle than this
const HORSE_TOUCH := 0.85

## How far someone at `at` steps aside for a hero at `from` going at `v` (metres a second).
static func aside(at: Vector2, from: Vector2, v: Vector2, mounted: bool) -> Vector2:
	var room := HORSE_ROOM if mounted else ROOM
	if v.length() < 0.4 or at.distance_to(from) > room + v.length() * LOOK_ON:
		return Vector2.ZERO
	var t := clampf((at - from).dot(v) / v.length_squared(), 0.0, LOOK_ON)
	var off := at - (from + v * t)
	if off.length() >= room:
		return Vector2.ZERO
	# Out of its path, to the side they already are on.
	var side := Vector2(-v.y, v.x).normalized()
	if off.dot(side) < 0.0:
		side = -side
	return side * (room - absf(off.dot(side)))

## Where a hero at `at` is put so as not to stand in the people at `others`.
static func clear_of(at: Vector2, others: Array, mounted: bool) -> Vector2:
	var touch := HORSE_TOUCH if mounted else TOUCH
	for o: Vector2 in others:
		var d := at - o
		if d.length() < touch:
			at = o + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * touch
	return at

## A step that would end nearer to someone than `limit` is not taken. One who already stands closer than that
## can always step away from them (a wolf whose spring ends at one's very feet must be able to run).
static func halt(at: Vector2, step: Vector2, whom: Vector2, limit: float) -> Vector2:
	var after := (at + step).distance_to(whom)
	return Vector2.ZERO if after < limit and after <= at.distance_to(whom) else step
