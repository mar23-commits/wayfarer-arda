## What there is to take from those who have fallen: a few pennies and what they had about them, the same for the
## same foe however often the tale is taken up again. A wolf gives its pelt. Pure rules, no nodes.
class_name Spoils
extends RefCounted

## [item, one in so many have it]
const MEN := [["loaf", 5], ["cheese", 6], ["arrow_sheaf", 6], ["salve", 9], ["long_knife", 9], ["cudgel", 8], ["wool_hood", 12], ["hand_axe", 16]]

const ORCS := [["orc_iron", 2], ["orc_draught", 6], ["arrow_sheaf", 7], ["long_knife", 14]]

## {gold, items: {id: how many}}. `who`: a name of its own for each foe.
static func of(kind: String, who: String) -> Dictionary:
	if kind == "wolf":
		return {"gold": 0, "items": {"wolf_pelt": 1}}
	if kind == "warg":
		return {"gold": 0, "items": {"warg_pelt": 1}}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spoils " + who)
	var out := {"gold": rng.randi_range(1, 4), "items": {}}
	if kind == "troll":            # (a troll's bag: what is left of others' goods)
		out.gold = rng.randi_range(18, 40)
		out.items = {"troll_hoard": 1}
		return out
	if kind == "orc_captain":
		out.gold = rng.randi_range(8, 16)
	for m: Array in ORCS if FoeKinds.is_orc(kind) else MEN:
		if rng.randi() % int(m[1]) == 0 and out.items.size() < 2:
			out.items[m[0]] = 1
	return out

static func words(got: Dictionary) -> String:
	var parts: Array = []
	if int(got.gold) > 0:
		parts.append("%d silver %s" % [int(got.gold), "penny" if int(got.gold) == 1 else "pennies"])
	for id: String in got.items:
		parts.append(Gear.name_of(id, int(got.items[id])))
	return "nothing" if parts.is_empty() else " and ".join([", ".join(parts.slice(0, -1)), parts[-1]]) if parts.size() > 1 else String(parts[0])
