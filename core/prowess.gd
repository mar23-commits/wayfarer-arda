## What the hero is worth in a fight and on the road: the sum of their people, their skills and what they
## wear (core/skills.gd, core/gear.gd), worked out afresh whenever one of these changes. Every number the
## world uses for the hero is read from here, so no rule of a skill or a coat stands in two places.
## Pure rules, no nodes.
class_name Prowess
extends RefCounted

var people := "men"
var calling := "wanderer"
var skills := {}
var worn := {}
var friends := {}                 # what those who walk along are worth: kind -> share (core/fellows.gd)

func _init(p := "men", c := "wanderer", s := {}, w := {}) -> void:
	people = p if Skills.PEOPLES.has(p) else "men"
	calling = c if Skills.CALLINGS.has(c) else "wanderer"
	skills = s
	worn = w

func _has(id: String, rung: int) -> bool:
	return Skills.has(skills, id, rung)

func _share(id: String) -> float:
	return Skills.share(skills, id)

func _friend(kind: String) -> float:
	return float(friends.get(kind, 0.0))

func kin() -> Dictionary:
	return Skills.people(people)

func size() -> float:
	return float(kin().size)

func health_max() -> float:
	return float(kin().health)

func breath_max() -> float:
	return float(kin().breath) + 30.0 * _share("wayfaring")

func spirit_max() -> float:
	return float(kin().spirit) + 30.0 * _share("lore")

func spirit_regen() -> float:
	return Arts.SPIRIT_REGEN * (1.25 if Gear.boon(worn) == "spirit" else 1.0) * (1.0 + _friend("spirit"))

func weapon_damage() -> float:
	return float(Gear.piece(worn, "blade").get("damage", 6.0)) * (1.0 + 0.4 * _share("blades"))

## (A short arm reaches less far.)
func reach() -> float:
	return float(Gear.piece(worn, "blade").get("reach", 1.2)) - 0.55 * maxf(0.0, 1.0 - size())

## How quickly blows come: 1 is the arming sword in an unpractised hand.
func pace() -> float:
	return float(Gear.piece(worn, "blade").get("pace", 1.1)) * (1.1 if _has("blades", 2) else 1.0)

func power_cost() -> float:
	return 0.8 if _has("blades", 1) else 1.0

func bow_damage() -> float:
	return float(Gear.piece(worn, "bow").get("damage", 1.0)) * (1.0 + 0.4 * _share("bow"))

## Seconds to a full draw, beside the plain bow's.
func draw_time() -> float:
	return float(Gear.piece(worn, "bow").get("draw", 1.0)) * (0.9 if _has("bow", 1) else 1.0) * (1.0 - _friend("draw"))

func hold_time() -> float:
	return 2.0 if _has("bow", 2) else 1.0

func armour_share() -> float:
	return minf(Gear.ARMOUR_MOST, Gear.armour_share(Gear.armour(worn)) * (1.1 if _has("guard", 4) else 1.0))

## How much of a guarded blow's weight still falls on one's Breath.
func guard_cost() -> float:
	var c := 1.0 - _share("guard") / 3.0
	c *= 1.0 - float(Gear.piece(worn, "shield").get("guard", 0.0))
	return c * (0.9 if Gear.boon(worn) == "guard" else 1.0) * (1.0 - _friend("guard"))

func timed_window() -> float:
	return Fighter.TIMED_BLOCK * (1.3 if _has("guard", 1) else 1.0)

func holds_great_blows() -> bool:
	return _has("guard", 3)

func burdened() -> bool:
	return Gear.is_heavy(worn) and not kin().get("bears_armour", false) and not _has("guard", 2)

func breath_regen() -> float:
	return (1.2 if _has("wayfaring", 3) else 1.0) * (0.8 if burdened() else 1.0) * (1.0 + _friend("breath"))

func roll_cost() -> float:
	return (0.75 if _has("wayfaring", 1) else 1.0) * (1.25 if burdened() else 1.0)

## Metal in the water drags one down, whatever one is used to.
func swim_cost() -> float:
	return (0.67 if _has("wayfaring", 2) else 1.0) * (1.8 if Gear.is_heavy(worn) else 1.0)

func sprint() -> float:
	return (1.1 if _has("wayfaring", 4) else 1.0) * lerpf(1.0, size(), 0.3)

func soft_step() -> float:
	return 1.2 if _has("stealth", 1) else 1.0

## How fast one is noticed (1: as any Man). `beast`: by scent.
func quiet(beast := false) -> float:
	var q := float(kin().get("quiet", 1.0)) * (1.0 - 0.5 * _share("stealth"))
	if Gear.is_heavy(worn) and not _has("stealth", 3):
		q *= 1.4
	if Gear.boon(worn) == "quiet":
		q *= 0.9
	q *= 1.0 - _friend("quiet")
	return q * (0.5 if beast and _has("stealth", 4) else 1.0)

func unseen_blow() -> float:
	return 1.33 if _has("stealth", 2) else 1.0

func unseen_shot() -> float:
	return 1.5 if _has("bow", 4) else 1.0

func meal_heals() -> float:
	return 1.0 + 0.5 * _share("wildcraft")

func meal_lasts() -> float:
	return 2.0 if _has("wildcraft", 3) else 1.0

func mending() -> float:
	return 1.5 if _has("lore", 2) else 1.0

func art_rest() -> float:
	return 0.75 if _has("lore", 4) else 1.0

## Lays it all on the one who fights. Health and Breath keep their share of the whole.
func lay_on(f: Fighter, ceiling := 1.0) -> void:
	var h := f.health / maxf(f.health_max, 1.0)
	var b := f.breath / maxf(f.breath_max, 1.0)
	f.health_max = health_max() * ceiling
	f.breath_max = breath_max()
	f.health = f.health_max * h
	f.breath = f.breath_max * b
	f.weapon_damage = weapon_damage()
	f.reach = reach()
	f.pace = pace()
	f.power_cost = power_cost()
	f.armour = armour_share()
	f.guard_cost = guard_cost()
	f.timed_block = timed_window()
	f.holds_great = holds_great_blows()
	f.roll_cost = roll_cost()
	f.breath_own = breath_regen()
