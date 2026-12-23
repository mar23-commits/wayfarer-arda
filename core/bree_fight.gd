## The Fight at Bree (autumn 3019, while the Shire is under the Chief): in the book, Ferny's
## southerners fought the Bree-folk and were driven out, and men of Bree died. A side quest from the
## Green Dragon in the harvest beat: word from Bree (a letter from Barliman for a friend of Bree, or
## a carter's news), the Road back east, and the West-gate held at dusk. What the hero did in 3018
## comes back: facing Ferny down brings his friends out on the Road first; Ulbert, spared, keeps his
## men out of it; Ulbert paid off brings his men in with the southerners. Bill Ferny himself is never
## in the fight (he is still in Bree when the four come home). Pure rules, no nodes.
class_name BreeFight
extends RefCounted

const QUEST := "bree_fight"
const GATE_NEAR := 30.0          # at the West-gate: the hold begins
const HOLD_NEAR := 70.0          # near enough at dusk for them to come
const COME_FROM := 85.0          # metres out along the Road west of the gate, where they gather
const AMBUSH_AT := 420.0         # metres west of the gate along the Road: Ferny's friends wait there
const AMBUSH_NEAR := 70.0

static func gate() -> Vector2:
	return WorldLayout.west_gate()

## A point `d` metres west of the West-gate along the Road.
static func west_of_gate(d: float) -> Vector2:
	return WorldLayout.road_at(WorldLayout.road_along(gate()) - d)

static func dusk(hour: float) -> bool:
	return hour >= 18.5 or hour < 4.0

## Where Ulbert stands in the fight: "away" (spared, he keeps out), "with_them" (paid off), "none".
static func ulbert_side(flags: Dictionary) -> String:
	if flags.has("ulbert_dead"):
		return "none"
	if flags.has("ulbert_bribed"):
		return "with_them"
	if flags.has("ulbert_spared"):
		return "away"
	return "none"

## How many come at the gate: four southerners, two fewer if Ulbert has kept his men away, two more
## if they are with them.
static func band_size(flags: Dictionary) -> int:
	match ulbert_side(flags):
		"away":
			return 2
		"with_them":
			return 6
	return 4

static func ambushed(flags: Dictionary) -> bool:
	return flags.has("ferny_enemy")

## Which ending: how it went with Ulbert's band shapes the tale told after.
static func outcome(flags: Dictionary) -> String:
	match ulbert_side(flags):
		"away":
			return "ulbert_away"
		"with_them":
			return "ulbert_came"
	return "held"

## Where Harry and Nat stand, behind the gate's bar on the town side, one each side of the Road.
static func inside_gate(k: int) -> Vector2:
	var along := WorldLayout.road_along(gate())
	var c := WorldLayout.road_at(along + 6.0)
	var dir := (WorldLayout.road_at(along + 7.0) - c).normalized()
	return c + Vector2(dir.y, -dir.x) * (2.5 if k == 0 else -2.5)
