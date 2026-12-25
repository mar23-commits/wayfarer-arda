## Who sells what, and for how much. Every trader is a shop here: what lies on the board (`stock`), what is
## kept under it for those who can talk (`under`, the third rung of Speech), and what kinds of thing they buy.
## Prices follow from core/gear.gd and the hero's Speech, by one rule for all. Pure rules, no nodes.
class_name Traders
extends RefCounted

const SHOPS := {
	"bree_smith": {"name": "The smithy", "says": "Everything on the wall is for sale. The hammer is not.", "stock": ["arming_sword", "long_knife", "hand_axe", "broad_sword", "round_shield", "iron_cap", "bracers", "iron_bracers"], "under": ["mail_shirt"], "buys": ["gear"]},
	"bree_market": {"name": "A stall in Bree", "says": "Fresh this morning, or near enough.", "stock": ["loaf", "cheese", "pears", "pasty", "salve", "arrow_sheaf", "cudgel", "wool_hood", "quilted_jack", "leather_coat", "plain_bow", "hunting_bow", "bracers"], "under": ["hare_foot", "war_bow"], "buys": ["trade", "food", "use", "gear"]},
	"village": {"name": "What the village has", "says": "It is not much, but it is honest.", "stock": ["loaf", "cheese", "pears", "salve", "arrow_sheaf", "cudgel", "hand_axe", "wool_hood"], "under": ["hunting_bow"], "buys": ["trade", "food"]},
	"pony": {"name": "The Prancing Pony's larder", "says": "Wrapped to go, and paid for before it goes.", "stock": ["pasty", "loaf", "cheese", "pears", "roast_venison"], "under": ["salve"], "buys": ["trade", "food"]},
	"dragon": {"name": "The Green Dragon's larder", "says": "Nobody leaves here hungry who has a penny.", "stock": ["pasty", "loaf", "cheese", "pears", "stewed_coney", "salve"], "under": ["hare_foot"], "buys": ["trade", "food"]},
	"peddler": {"name": "The peddler's pack", "says": "If it is not in the pack, you do not need it.", "stock": ["salve", "arrow_sheaf", "long_knife", "wool_hood", "hare_foot", "cheese", "bracers"], "under": ["ranger_knife"], "buys": ["trade", "food", "use", "gear"]},
	"dwarves": {"name": "Out of the Dwarves' packs", "says": "It is worth more than we ask. It always is.", "stock": ["dwarf_axe", "dwarf_shield", "dwarf_helm", "iron_bracers", "arrow_sheaf"], "under": ["dwarf_mail"], "buys": ["gear"]},
	"rivendell": {"name": "The smith of the valley", "says": "We seldom sell. But a thing on a wall helps nobody.", "stock": ["elf_blade", "war_bow", "leather_coat", "iron_bracers", "arrow_sheaf", "salve"], "under": ["mail_shirt"], "buys": ["gear", "trade"]},
	"tam": {"name": "Tam's fold", "says": "Whole hides, mind. I can see a hole as well as the next Man.", "stock": ["cheese"], "under": ["quilted_jack"], "buys": ["trade"]},
}
## Hides, pelts and meat are what a trader is short of: they give more of the worth for them.
const FOR_WARES := 0.65

## Which shop someone with this trade keeps in this town ("" for none).
static func shop_of(trade: String, town: String) -> String:
	if trade == "smith":
		return "rivendell" if town == "rivendell" else "bree_smith"
	if trade == "seller":
		return "bree_market" if town == "bree" else "village"
	return ""

## What lies there for this hero to buy.
static func stock(shop: String, skills: Dictionary) -> Array:
	var s: Dictionary = SHOPS.get(shop, {})
	return s.get("stock", []) + (s.get("under", []) if Skills.has(skills, "speech", 3) else [])

static func buys(shop: String, id: String) -> bool:
	return Gear.price(id) > 0 and Gear.kind_of(id) in SHOPS.get(shop, {}).get("buys", [])

## Pennies asked for a thing: a quarter over its worth from a stranger, its worth from the last rung of Speech.
static func asked(id: String, skills: Dictionary) -> int:
	var over := 0.0 if Skills.has(skills, "speech", 4) else 0.25 - 0.2 * Skills.share(skills, "speech")
	return maxi(1, ceili(Gear.price(id) * (1.0 + over) - 0.001))

## Pennies given for a thing. Never as much as is asked for it.
static func given(id: String, skills: Dictionary) -> int:
	var worth := float(Gear.price(id)) * (FOR_WARES if Gear.kind_of(id) == "trade" else Gear.SELLS_FOR) * (1.0 + 0.2 * Skills.share(skills, "speech"))
	if id.ends_with("_hide") or id.ends_with("_pelt"):
		worth *= 1.25 if Skills.has(skills, "wildcraft", 2) else 1.0
	return clampi(roundi(worth), 0, maxi(0, asked(id, skills) - 1))

## Buys one. "" when done, else why not.
static func buy(s: QuestState, shop: String, id: String) -> String:
	if not id in stock(shop, s.skills):
		return "That is not for sale."
	var p := asked(id, s.skills)
	if s.gold < p:
		return "You have not the pennies for that."
	s.gold -= p
	s.items[id] = int(s.items.get(id, 0)) + 1
	s.learn("speech", Skills.LEARN.traded)
	return ""

## Sells one. The last blade or bow one has is not sold: nobody goes on that road with empty hands.
static func sell(s: QuestState, shop: String, id: String) -> String:
	if int(s.items.get(id, 0)) <= 0:
		return "You have none."
	if not buys(shop, id):
		return "They have no use for that."
	if Gear.is_gear(id) and Gear.ALL[id].slot in ["blade", "bow"]:
		var left := 0
		for other: String in s.items:
			if Gear.is_gear(other) and Gear.ALL[other].slot == Gear.ALL[id].slot:
				left += int(s.items[other])
		if left <= 1:
			return "You had better keep that one."
	var p := given(id, s.skills)
	if p <= 0:
		return "They would give you nothing for it."
	s.gold += p
	s.items[id] = int(s.items[id]) - 1
	if s.items[id] <= 0:
		s.items.erase(id)
	Gear.settle(s.items, s.worn)
	s.learn("speech", Skills.LEARN.traded)
	return ""
