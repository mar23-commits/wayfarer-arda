## Whom a beast goes for when the hero is not alone (Nat at the Archet farm). Pure rules, no
## nodes: a wolf takes the nearest one standing, but sticks with its choice unless another is
## clearly nearer, and no ally has more than MAX_ON_ALLY wolves on him at once.
class_name Prey
extends RefCounted

const HERO := -1
const SWITCH := 4.0      # metres nearer another must be before a wolf changes its mind
const MAX_ON_ALLY := 1
const MEN_ON_ALLY := 2    # Men gang up; a wolf wants its own

## `allies`: [position (Vector2), standing (bool)] per ally. `taken`: how many other wolves are on
## each ally now. Returns HERO or the ally's index.
static func pick(wolf: Vector2, hero: Vector2, allies: Array, current: int, taken: Array, most := MAX_ON_ALLY) -> int:
	var best := HERO
	var best_d := wolf.distance_to(hero)
	var cur_d := best_d if current == HERO else INF
	for i in allies.size():
		var a: Array = allies[i]
		if not a[1]:
			continue
		var d := wolf.distance_to(a[0])
		if i == current:
			cur_d = d
		if i != current and int(taken[i]) >= most:
			continue
		if d < best_d:
			best_d = d
			best = i
	if current != HERO and (current >= allies.size() or not allies[current][1]):
		return best
	if cur_d < INF and best != current and best_d > cur_d - SWITCH:
		return current
	return best
