## E to use (spec section 8): which thing the hero means when E is pressed, and what the prompt at
## the foot of the view says. A thing can be used when it is near and the view points at it, or
## when it is right beside the hero (so people can be talked to without walking into them).
## Pure rules, no nodes: candidates are dictionaries {pos: Vector3, verb: String, name: String,
## reach: float, cone: float (both optional; a big thing such as a horse is meant from wider)}.
class_name UsePick
extends RefCounted

const REACH := 3.0         # metres from the eye (people and things), unless a thing sets its own
const CONE := 30.0         # degrees either side of the view's centre
const BESIDE := 1.3        # metres: this close counts even outside the cone (not behind)

## The index of the candidate meant, or -1. The one nearest the view's centre wins; distance breaks ties.
static func pick(eye: Vector3, look: Vector3, candidates: Array) -> int:
	var best := -1
	var best_score := INF
	var flat_look := Vector3(look.x, 0, look.z).normalized()
	for i in candidates.size():
		var c: Dictionary = candidates[i]
		var to: Vector3 = c.pos - eye
		var d := to.length()
		var reach := float(c.get("reach", REACH))
		if d > reach or d < 0.001:
			continue
		var along := to.normalized().dot(look)
		var flat := Vector3(to.x, 0, to.z)
		var beside := flat.length() < BESIDE and (flat.length() < 0.01 or flat_look.length() < 0.01 or flat.normalized().dot(flat_look) > 0.0)
		if along < cos(deg_to_rad(float(c.get("cone", CONE)))) and not beside:
			continue
		var score := (1.0 - along) * 10.0 + d / reach
		if score < best_score:
			best_score = score
			best = i
	return best

## The prompt for a candidate: "E  Talk to Barliman Butterbur".
static func prompt(c: Dictionary) -> String:
	var name := String(c.get("name", ""))
	return "E  %s" % (String(c.verb) if name == "" else "%s %s" % [c.verb, name])
