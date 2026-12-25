## What the hero can wear, wield and carry (spec section 7): every piece, what it does, what it is
## worth and what it looks like, and the rules for putting it on. What is owned lies in the bag
## (QuestState.items, as everything else does); what is worn stands in QuestState.worn, slot by slot.
## Pure rules, no nodes; world/gear_look.gd puts it on the body.
class_name Gear
extends RefCounted

const SLOTS := ["blade", "bow", "shield", "head", "body", "hands", "keepsake"]
const SLOT_NAMES := {"blade": "Hand", "bow": "Bow", "shield": "Shield", "head": "Head", "body": "Body", "hands": "Arms", "keepsake": "Keepsake"}

## id: name (with its article), slot, price new, weight, and by kind:
##   blade: damage, reach, pace (1 = the arming sword's; more is quicker), skill it is used with
##   bow: damage (times the plain bow's), draw (seconds to a full draw, times the plain bow's)
##   shield: guard (share of a guarded blow's cost in Breath it takes)
##   head/body/hands: armour (see `armour_share`)
##   keepsake: one small boon (BOONS)
## `shape` is what world/gear_look.gd makes of it.
const ALL := {
	"arming_sword": {"name": "an arming sword", "slot": "blade", "price": 12, "weight": 3.0, "damage": 14.0, "reach": 1.7, "pace": 1.0, "shape": "sword", "says": "Plain Bree-land steel. It has come a long way with you."},
	"long_knife": {"name": "a long knife", "slot": "blade", "price": 6, "weight": 1.0, "damage": 10.0, "reach": 1.4, "pace": 1.35, "shape": "knife", "says": "Quick, light, and easily hidden."},
	"hand_axe": {"name": "a hand-axe", "slot": "blade", "price": 9, "weight": 3.5, "damage": 17.0, "reach": 1.5, "pace": 0.85, "shape": "axe", "says": "Made for wood. It does not mind what it meets."},
	"cudgel": {"name": "an ash cudgel", "slot": "blade", "price": 3, "weight": 2.5, "damage": 10.0, "reach": 1.55, "pace": 1.05, "shape": "club", "says": "A stout stick with iron round its head."},
	"broad_sword": {"name": "a broad sword", "slot": "blade", "price": 26, "weight": 4.0, "damage": 18.0, "reach": 1.8, "pace": 0.92, "shape": "broad", "says": "A heavier blade, for a stronger arm."},
	"ranger_knife": {"name": "the Ranger's knife", "slot": "blade", "price": 30, "weight": 1.0, "damage": 14.0, "reach": 1.4, "pace": 1.4, "shape": "knife_fine", "says": "Old northern work. The edge has never needed much help."},
	"dwarf_axe": {"name": "a Dwarf-made axe", "slot": "blade", "price": 48, "weight": 4.5, "damage": 23.0, "reach": 1.55, "pace": 0.88, "shape": "axe_dwarf", "says": "Forged in the Blue Mountains, and meant for more than wood."},
	"north_sword": {"name": "the sword of the high seat", "slot": "blade", "price": 95, "weight": 3.0, "damage": 22.0, "reach": 1.85, "pace": 1.05, "shape": "north", "says": "Made in the North-kingdom, when there was one. It has lain in the dark for an age, and wants no sharpening."},
	"elf_blade": {"name": "an Elven blade", "slot": "blade", "price": 70, "weight": 2.0, "damage": 19.0, "reach": 1.75, "pace": 1.2, "shape": "leaf", "says": "Leaf-shaped and light as a word. The smiths of the valley do not say how old it is."},

	"plain_bow": {"name": "a yew bow", "slot": "bow", "price": 10, "weight": 1.0, "damage": 1.0, "draw": 1.0, "shape": "yew", "says": "It shoots where you look, if you hold your breath."},
	"hunting_bow": {"name": "a hunter's bow", "slot": "bow", "price": 16, "weight": 0.8, "damage": 0.95, "draw": 0.75, "shape": "short", "says": "Short, and quick to the ear. Good among trees."},
	"war_bow": {"name": "a war-bow", "slot": "bow", "price": 34, "weight": 1.6, "damage": 1.35, "draw": 1.25, "shape": "long", "says": "It takes your whole back to draw."},

	"round_shield": {"name": "a round shield", "slot": "shield", "price": 10, "weight": 4.0, "guard": 0.4, "shape": "round", "says": "Lime-boards, a hide face and an iron boss."},
	"north_shield": {"name": "a shield of the North", "slot": "shield", "price": 44, "weight": 4.5, "guard": 0.55, "shape": "iron", "says": "Under the green there is a star, if you know that it is there."},
	"dwarf_shield": {"name": "a Dwarf shield", "slot": "shield", "price": 36, "weight": 6.0, "guard": 0.6, "shape": "iron", "says": "Iron all through. It has a dent, and is proud of it."},

	"wool_hood": {"name": "a padded cap", "slot": "head", "price": 4, "weight": 0.5, "armour": 4.0, "shape": "cap", "says": "Quilted linen, tied under the chin."},
	"iron_cap": {"name": "an iron cap", "slot": "head", "price": 14, "weight": 2.0, "armour": 9.0, "shape": "iron_cap", "says": "A round cap of iron with a rim and a bar before the nose."},
	"dwarf_helm": {"name": "a Dwarf helm", "slot": "head", "price": 40, "weight": 3.0, "armour": 15.0, "shape": "dwarf_helm", "says": "Banded iron with a brass edge, made to be hit."},

	"quilted_jack": {"name": "a quilted jack", "slot": "body", "price": 11, "weight": 3.0, "armour": 12.0, "shape": "quilted", "says": "Many layers of old linen, stitched through and through."},
	"leather_coat": {"name": "a leather coat", "slot": "body", "price": 18, "weight": 4.0, "armour": 18.0, "shape": "leather", "says": "Hardened hide. It creaks a little until it knows you."},
	"mail_shirt": {"name": "a mail shirt", "slot": "body", "price": 52, "weight": 10.0, "armour": 32.0, "shape": "mail", "says": "Some twenty thousand rings, and every one was somebody's evening."},
	"dwarf_mail": {"name": "Dwarf mail", "slot": "body", "price": 110, "weight": 8.0, "armour": 42.0, "shape": "mail_fine", "says": "Close steel mail from the Blue Mountains, that hangs like cloth."},

	"bracers": {"name": "leather bracers", "slot": "hands", "price": 6, "weight": 0.5, "armour": 4.0, "shape": "leather", "says": "They keep the bowstring off as well."},
	"iron_bracers": {"name": "splinted bracers", "slot": "hands", "price": 17, "weight": 1.5, "armour": 8.0, "shape": "iron", "says": "Strips of iron on leather."},

	"iron_ring": {"name": "the Dwarves' iron ring", "slot": "keepsake", "price": 8, "weight": 0.0, "boon": "guard", "says": "Plain and heavy. Dwarves know what it means, and will not tell you."},
	"leaf_pin": {"name": "the silver leaf-pin", "slot": "keepsake", "price": 14, "weight": 0.0, "boon": "spirit", "says": "From the warden of the white towers."},
	"hare_foot": {"name": "a hare's foot", "slot": "keepsake", "price": 5, "weight": 0.0, "boon": "quiet", "says": "For luck, the pedlar said. The hare had four."},
}
const BOONS := {"guard": "A guard costs you a tenth less Breath.", "spirit": "Your Spirit comes back a quarter faster.", "quiet": "You are noticed a tenth more slowly."}

## Everything else that can lie in the bag: [name for one, for many, price new, kind].
## Kinds: food, trade (hides and the like), tale (belongs to a quest, never sold).
const GOODS := {
	"arrow_sheaf": ["a sheaf of twelve arrows", "sheaves of twelve arrows", 4, "use"],
	"salve": ["a pot of woundwort salve", "pots of woundwort salve", 5, "use"],
	"loaf": ["a brown loaf", "brown loaves", 1, "food"],
	"cheese": ["a wedge of cheese", "wedges of cheese", 1, "food"],
	"pears": ["a bag of pears", "bags of pears", 1, "food"],
	"apple": ["an apple", "apples", 0, "tale"],
	"pasty": ["a mutton pasty", "mutton pasties", 2, "food"],
	"venison": ["a haunch of venison", "haunches of venison", 4, "trade"], "boar_meat": ["a side of boar", "sides of boar", 4, "trade"],
	"goat_meat": ["a side of goat", "sides of goat", 3, "trade"], "coney": ["a coney", "coneys", 2, "trade"],
	"roast_venison": ["a roast of venison", "roasts of venison", 5, "food"], "roast_boar": ["a roast of boar", "roasts of boar", 5, "food"],
	"roast_goat": ["a roast of goat", "roasts of goat", 4, "food"], "stewed_coney": ["a dish of stewed coney", "dishes of stewed coney", 2, "food"],
	"deer_hide": ["a deer hide", "deer hides", 5, "trade"], "boar_hide": ["a boar hide", "boar hides", 6, "trade"],
	"goat_hide": ["a goat hide", "goat hides", 4, "trade"], "fox_pelt": ["a fox pelt", "fox pelts", 5, "trade"], "wolf_pelt": ["a wolf pelt", "wolf pelts", 6, "trade"],
	"warg_pelt": ["a warg pelt", "warg pelts", 12, "trade"], "orc_iron": ["a lump of orc-iron", "lumps of orc-iron", 4, "trade"],
	"troll_hoard": ["a tarnished silver cup", "tarnished silver cups", 22, "trade"], "orc_draught": ["a flask of orc-draught", "flasks of orc-draught", 3, "use"],
	"strongbox": ["Wat's strongbox", "", 0, "tale"], "halter": ["a cut halter", "", 0, "tale"], "lamp_tallow": ["marsh tallow", "marsh tallow", 0, "tale"],
	"date_stone": ["the old mill's date-stone", "", 0, "tale"], "bundle_of_bows": ["a bundle of old bows", "", 0, "tale"], "seed_corn": ["Bywater's seed corn", "", 0, "tale"],
	"mayor_basket": ["a basket for the Mayor", "", 0, "tale"], "thain_letter": ["the Thain's letter", "", 0, "tale"], "buckland_reply": ["the Master of Buckland's reply", "", 0, "tale"],
	"ranger_letter": ["the Ranger's letter", "", 0, "tale"], "ulbert_letter": ["Ulbert's letter", "", 0, "tale"], "spy_letter": ["a letter signed F.", "", 0, "tale"],
	"brother_hammer": ["Hannin's hammer", "", 0, "tale"],
	"southern_coin": ["a southern coin", "southern coins", 0, "tale"],
}
const SALVE_HEALS := 55.0
const DRAUGHT_HEALS := 36.0
const SHEAF := 12
const QUIVER_HOLDS := 48

const STARTS_WITH := ["arming_sword", "plain_bow"]
const ARMOUR_HALF := 70.0        # so much armour turns half of a blow...
const ARMOUR_MOST := 0.55        # ...and none turns more: a well-armoured veteran still takes real harm
const HEAVY := 7.0               # a coat of this weight is heavy: it is heard, and it drags in water
const SELLS_FOR := 0.4           # of the price new, to one who trades fairly well

static func is_gear(id: String) -> bool:
	return ALL.has(id)

static func name_of(id: String, n := 1) -> String:
	if ALL.has(id):
		return String(ALL[id].name) if n == 1 else "%d x %s" % [n, plain_name(id)]
	if GOODS.has(id):
		return String(GOODS[id][0]) if n == 1 else "%d %s" % [n, GOODS[id][1]]
	return id.replace("_", " ")

## The name without its article, as on a label.
static func plain_name(id: String) -> String:
	var s := name_of(id)
	for a: String in ["a ", "an ", "the "]:
		if s.begins_with(a):
			s = s.substr(a.length())
			break
	return s[0].to_upper() + s.substr(1)

static func price(id: String) -> int:
	return int(ALL[id].price) if ALL.has(id) else int(GOODS[id][2]) if GOODS.has(id) else 0

## The kind a thing is listed under in the bag.
static func kind_of(id: String) -> String:
	if ALL.has(id):
		return "gear"
	return String(GOODS[id][3]) if GOODS.has(id) else "tale"

## What a hero begins with, or an old save has that never heard of gear.
static func outfit_out(items: Dictionary, worn: Dictionary) -> void:
	for id: String in STARTS_WITH:
		if not worn.has(ALL[id].slot):
			items[id] = maxi(1, int(items.get(id, 0)))
			worn[ALL[id].slot] = id

## Puts a piece on (taking off what was there). False if it is not owned or cannot be worn.
static func put_on(id: String, items: Dictionary, worn: Dictionary) -> bool:
	if not ALL.has(id) or int(items.get(id, 0)) <= 0:
		return false
	worn[ALL[id].slot] = id
	return true

## Takes off what is in a slot. A hero is never without some blade: the hand is not emptied.
static func take_off(slot: String, worn: Dictionary) -> bool:
	if slot in ["blade", "bow"] or not worn.has(slot):
		return false
	worn.erase(slot)
	return true

## What is worn must be owned: anything sold, given or lost comes off, and the hand finds the best that is left.
static func settle(items: Dictionary, worn: Dictionary) -> void:
	for slot: String in worn.keys():
		if int(items.get(worn[slot], 0)) <= 0 or not ALL.has(worn[slot]) or ALL[worn[slot]].slot != slot:
			worn.erase(slot)
	for slot: String in ["blade", "bow"]:
		if not worn.has(slot):
			var best := ""
			for id: String in items:
				if int(items[id]) > 0 and ALL.has(id) and ALL[id].slot == slot and (best == "" or float(ALL[id].damage) > float(ALL[best].damage)):
					best = id
			if best != "":
				worn[slot] = best

static func piece(worn: Dictionary, slot: String) -> Dictionary:
	return ALL.get(worn.get(slot, ""), {})

static func armour(worn: Dictionary) -> float:
	var a := 0.0
	for slot: String in worn:
		a += float(piece(worn, slot).get("armour", 0.0))
	return a

## The share of a blow that armour turns: each further piece helps, but less than the one before.
static func armour_share(points: float) -> float:
	return minf(ARMOUR_MOST, points / (points + ARMOUR_HALF)) if points > 0.0 else 0.0

static func weight(worn: Dictionary) -> float:
	var w := 0.0
	for slot: String in worn:
		w += float(piece(worn, slot).get("weight", 0.0))
	return w

static func is_heavy(worn: Dictionary) -> bool:
	return float(piece(worn, "body").get("weight", 0.0)) >= HEAVY

static func boon(worn: Dictionary) -> String:
	return String(piece(worn, "keepsake").get("boon", ""))

## One line of what a piece does, for the bag and the shop.
static func does(id: String) -> String:
	if ALL.has(id):
		var g: Dictionary = ALL[id]
		match String(g.slot):
			"blade":
				return "Harm %d, reach %.1f m, %s" % [int(g.damage), g.reach, "quick" if g.pace > 1.1 else "slow" if g.pace < 0.95 else "even"]
			"bow":
				return "Harm %d, %s to draw" % [int(round(Archery.damage(1.0) * float(g.damage))), "quick" if g.draw < 0.95 else "slow" if g.draw > 1.05 else "even"]
			"shield":
				return "Takes %d parts in a hundred of a guarded blow's weight" % int(round(float(g.guard) * 100.0))
			"keepsake":
				return BOONS[g.boon]
			_:
				return "Armour %d%s" % [int(g.armour), ", heavy" if float(g.weight) >= HEAVY else ""]
	if Quarry.MEALS.has(id):
		return "Heals %d, and leaves you fed for %d minutes" % [int(Quarry.MEALS[id].heal), int(Quarry.MEALS[id].fed / 60.0)]
	return {"arrow_sheaf": "Twelve arrows for your quiver", "salve": "Heals %d" % int(SALVE_HEALS), "orc_draught": "Burns going down (6), then heals %d, and gives back all your breath" % int(DRAUGHT_HEALS)}.get(id, "")
