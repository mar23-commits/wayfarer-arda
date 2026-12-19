## How a wolf pack fights (spec section 9: beasts crouch and spring). Pure rules, no nodes.
## The pack rings the prey at a distance and only one wolf lunges at a time. A lunge is told
## by a crouch, then the wolf springs a few metres; a dodge or a timed block beats it, and a
## wolf hit while it lands is knocked back. Hurt wolves give up and run.
class_name WolfPack
extends RefCounted

## [crouch (the tell), leap (the bite can land), recover]
const LUNGE_TIMING := {Fighter.Blow.QUICK: [0.55, 0.3, 0.9]}
const BITE_DAMAGE := 8.0
const HEALTH := 40.0
const LUNGE_REACH := 2.4        # bite reach at the end of a spring
const LUNGE_FROM := 4.2         # a wolf crouches to spring when this close
const LEAP_SPEED := 7.0         # metres a second during the leap
const RING := 6.0               # wolves circle the prey at about this distance
const CIRCLE_SPEED := 2.2
const RUN_SPEED := 6.5          # a wolf outruns a walking man but not a sprinting one (7.5)
const NOTICE := 25.0
const NOTICE_SNEAK := 9.0
const FLEE_HEALTH := 0.3        # share of health left when a wolf gives up
const FLEE_PACK := 0.5          # the whole pack runs once half of it is down or fleeing

static func make_fighter() -> Fighter:
	var f := Fighter.new()
	f.timing_table = LUNGE_TIMING
	f.health = HEALTH
	f.health_max = HEALTH
	f.weapon_damage = BITE_DAMAGE
	f.reach = LUNGE_REACH
	return f

## Where wolf i of n should stand on the ring around the prey: spread evenly, slowly turning,
## so the pack walks around its prey rather than standing still.
static func ring_point(prey: Vector2, i: int, n: int, time: float) -> Vector2:
	var a := TAU * float(i) / float(maxi(n, 1)) + time * CIRCLE_SPEED / RING
	return prey + Vector2(cos(a), sin(a)) * RING

static func should_flee(f: Fighter) -> bool:
	return f.act == Fighter.Act.DOWN or f.health <= f.health_max * FLEE_HEALTH

static func pack_breaks(fighters: Array) -> bool:
	if fighters.is_empty():
		return true
	var gone := 0
	for f in fighters:
		if should_flee(f):
			gone += 1
	return float(gone) / float(fighters.size()) >= FLEE_PACK
