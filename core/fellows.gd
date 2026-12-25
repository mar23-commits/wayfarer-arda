## Those who will walk with the hero (Marcus, 25 Dec 2026: "companions with their own quests who fight beside
## you"). Who they are, how they look, how they fight, what walking with them is worth, and the rules for
## taking one along, sending one home and giving one something to wear. Their quests and all they say are in
## core/fellows_book.gd; world/follower.gd is the body that walks. Pure rules, no nodes.
##
## All of them are invented. None bears a name from the books, and none takes any part in the great tale.
## Nobody dies: one who is struck down lies until the fight is over, and gets up again.
##
## In the tale (QuestState.fellows): id -> {with, wait, far, bond, worn, health, at}.
class_name Fellows
extends RefCounted

const MOST := 2                  # at one's side at once: more than that is a crowd, and a fight nobody can read

## id: name, people, body and look (core/hero_shape.gd: only what differs from their kin) or a model of their own;
##   how they fight ("blade": closes with the foe, "bow": keeps off and shoots); health; the boon of their
##   company (BOONS); what they wear when met; home: a spot of core/fellows_book.gd where they are found, and go
##   back to; quest: their own.
const ALL := {
	"nat": {"name": "Nat Rushlight", "short": "Nat", "people": "men", "model": "res://assets/people/nat.glb", "fights": "bow", "health": 85.0,
		"boon": "draw", "worn": {"blade": "long_knife", "bow": "hunting_bow"}, "home": "archet_farm", "quest": "grey_cloak"},
	"sorrel": {"name": "Sorrel Brockhouse", "short": "Sorrel", "people": "hobbits", "body": "woman", "fights": "bow", "health": 75.0,
		"boon": "quiet", "worn": {"blade": "long_knife", "bow": "hunting_bow", "hands": "bracers"}, "home": "staddle", "quest": "missing_things",
		"look": {"head": "round", "hair": "hair_tail", "skin": "townsfolk_05", "tone": 0.35, "hair_colour": [0.72, 0.5, 0.36], "eyes": "green", "tall": 0.45,
			"shape": {"cheeks": 0.3, "cheeks_up": 0.3, "nose_tip_up": 0.35, "mouth_wide": 0.3, "mouth_corners": 0.5, "eye_open": 0.25, "brow_angle": 0.55, "brow_out": -0.3, "chin_out": -0.1},
			"clothes": {"tunic": [0.62, 0.36, 0.26], "breeches": [0.42, 0.36, 0.28], "cloak": [0.3, 0.36, 0.24], "trim": [0.3, 0.22, 0.15]}}},
	"hannar": {"name": "Hannar", "short": "Hannar", "people": "dwarves", "body": "man", "fights": "blade", "health": 135.0,
		"boon": "guard", "worn": {"blade": "hand_axe", "bow": "plain_bow", "shield": "round_shield", "body": "leather_coat", "head": "iron_cap"}, "home": "forsaken_inn", "quest": "brothers_hammer",
		"look": {"head": "square", "hair": "hair_long", "beard": "beard_long", "hair_colour": [0.45, 0.36, 0.3], "eyes": "grey", "tall": 0.6,
			"shape": {"nose_out": 0.5, "nose_hump": 0.35, "brow_out": 0.6, "age": 0.35, "eye_deep": -0.2},
			"clothes": {"tunic": [0.34, 0.38, 0.45], "breeches": [0.36, 0.32, 0.28], "cloak": [0.28, 0.24, 0.2], "trim": [0.62, 0.48, 0.24]}}},
	"saerwen": {"name": "Saerwen", "short": "Saerwen", "people": "men", "body": "woman", "fights": "blade", "health": 110.0,
		"boon": "breath", "worn": {"blade": "broad_sword", "bow": "plain_bow", "body": "leather_coat", "hands": "bracers"}, "home": "lone_steading", "quest": "the_long_watch",
		"look": {"head": "oval", "hair": "hair_braid", "hair_colour": [0.3, 0.27, 0.25], "eyes": "grey", "tall": 0.85,
			"shape": {"cheekbones": 0.45, "cheeks": -0.3, "nose_long": 0.2, "nose_out": 0.15, "jaw": 0.15, "age": 0.2, "muscle": 0.3, "eye_open": -0.1},
			"clothes": {"tunic": [0.32, 0.36, 0.28], "breeches": [0.32, 0.29, 0.25], "cloak": [0.33, 0.35, 0.35], "trim": [0.26, 0.22, 0.18]}}},
	"thavrel": {"name": "Thavrel", "short": "Thavrel", "people": "elves", "body": "woman", "fights": "bow", "health": 95.0,
		"boon": "spirit", "worn": {"blade": "long_knife", "bow": "plain_bow"}, "home": "rivendell", "quest": "old_verses",
		"look": {"head": "oval", "hair": "hair_long", "hair_colour": [0.45, 0.36, 0.3], "eyes": "grey", "tall": 0.6,
			"shape": {"cheekbones": 0.35, "eye_size": 0.15, "nose_long": 0.1, "lip_low": 0.15, "neck": -0.25, "eye_outer": 0.25},
			"clothes": {"tunic": [0.44, 0.53, 0.6], "breeches": [0.5, 0.5, 0.48], "cloak": [0.42, 0.48, 0.5], "trim": [0.78, 0.76, 0.66]}}},
}
const ORDER := ["nat", "sorrel", "hannar", "saerwen", "thavrel"]

## What it is worth to walk with them, and what it is worth once their own errand is done: [share, share, words].
const BOONS := {
	"draw": [0.07, 0.14, "You draw a bow %d parts in a hundred quicker."],
	"quiet": [0.08, 0.16, "You are noticed %d parts in a hundred more slowly."],
	"guard": [0.08, 0.16, "A guard costs you %d parts in a hundred less Breath."],
	"breath": [0.1, 0.2, "Your Breath comes back %d parts in a hundred faster."],
	"spirit": [0.15, 0.3, "Your Spirit comes back %d parts in a hundred faster."],
}
const RISES_WITH := 0.4          # of full health, once the fight is over
const MENDS := 0.02              # of full health a second, when there is no fight

static func exists(id: String) -> bool:
	return ALL.has(id)

static func new_one(id: String) -> Dictionary:
	return {"with": false, "wait": false, "far": false, "bond": 0, "worn": (ALL[id].worn as Dictionary).duplicate(), "health": 1.0, "at": []}

## What the tale knows of one of them ({} when they are not yet known).
static func of(s: QuestState, id: String) -> Dictionary:
	return s.fellows.get(id, {})

static func with_hero(s: QuestState) -> Array:
	return ORDER.filter(func(id: String) -> bool: return of(s, id).get("with", false))

static func has_room(s: QuestState) -> bool:
	return with_hero(s).size() < MOST

## {fellow: id, is: "known" | "with" | "home" | "waiting" | "far" | "bonded"}
static func check(s: QuestState, id: String, what: String) -> bool:
	var f := of(s, id)
	match what:
		"known":
			return not f.is_empty()
		"with":
			return f.get("with", false)
		"home":
			return not f.is_empty() and not f.with
		"waiting":
			return f.get("with", false) and f.wait
		"far":
			return f.get("with", false) and f.far
		"bonded":
			return int(f.get("bond", 0)) > 0
	return false

## {fellow: id, do: "join" | "leave" | "wait" | "come" | "near" | "far" | "bond" | "gear"}. False when it cannot be.
static func apply(s: QuestState, id: String, what: String) -> bool:
	if not ALL.has(id):
		return false
	if what == "join":
		var room: bool = of(s, id).get("with", false) or has_room(s)
		if of(s, id).is_empty():      # (with no room now, they are found at home when there is)
			s.fellows[id] = new_one(id)
		if not room:
			return false
		var j: Dictionary = s.fellows[id]
		j.with = true
		j.wait = false
		j.at = []
		return true
	var f := of(s, id)
	if f.is_empty():
		if what != "bond":
			return false
		f = new_one(id)
		s.fellows[id] = f
	match what:
		"leave":
			f.with = false
			f.wait = false
			f.at = []
		"wait":
			f.wait = true
		"come":
			f.wait = false
		"near":
			f.far = false
		"far":
			f.far = true
		"bond":
			f.bond = 1
		"gear":
			s.fittings.append(id)
		_:
			return false
	return true

## Gives a piece out of the bag to one of them, who puts it on; what they wore in its place comes back.
static func give(s: QuestState, id: String, piece: String) -> bool:
	var f := of(s, id)
	if f.is_empty() or not Gear.is_gear(piece) or int(s.items.get(piece, 0)) <= 0:
		return false
	if Gear.ALL[piece].slot == "keepsake":      # (a boon of one's own is one's own)
		return false
	if spare(s, piece) <= 0:
		return false
	s.apply([{"take": piece}])
	take_back(s, id, Gear.ALL[piece].slot, true)
	f.worn[Gear.ALL[piece].slot] = piece
	return true

## How many of a piece are not on the hero.
static func spare(s: QuestState, piece: String) -> int:
	return int(s.items.get(piece, 0)) - (1 if s.worn.values().has(piece) else 0)

## Takes back what one of them wears in a slot. They keep a blade, and an archer a bow, unless there is another for it.
static func take_back(s: QuestState, id: String, slot: String, for_another := false) -> bool:
	var f := of(s, id)
	if f.is_empty() or not f.worn.has(slot) or slot in ["blade", "bow"] and not for_another:
		return false
	s.apply([{"give": f.worn[slot]}])
	f.worn.erase(slot)
	return true

## The boons the hero has of those who walk along: kind -> share.
static func boons(s: QuestState) -> Dictionary:
	var out := {}
	for id: String in with_hero(s):
		var kind: String = ALL[id].boon
		out[kind] = float(BOONS[kind][1 if int(of(s, id).bond) > 0 else 0])
	return out

static func boon_line(s: QuestState, id: String) -> String:
	var b: Array = BOONS[ALL[id].boon]
	return String(b[2]) % roundi(float(b[1 if int(of(s, id).get("bond", 0)) > 0 else 0]) * 100.0)

## Lays on one who fights what they are and wear. They grow with the hero, so that nobody is outgrown.
static func lay_on(f: Fighter, id: String, worn: Dictionary, skills: Dictionary) -> void:
	var share := f.health / maxf(f.health_max, 1.0)
	var k := Skills.seasoned(skills)
	f.health_max = float(ALL[id].health) * lerpf(1.0, 1.5, k)
	f.health = f.health_max * share
	var blade := Gear.piece(worn, "blade")
	f.weapon_damage = float(blade.get("damage", 8.0)) * lerpf(0.85, 1.3, k)
	f.reach = float(blade.get("reach", 1.5)) - (0.25 if ALL[id].people in ["hobbits", "dwarves"] else 0.0)
	f.pace = float(blade.get("pace", 1.0))
	f.armour = Gear.armour_share(Gear.armour(worn))
	f.guard_cost = 1.0 - float(Gear.piece(worn, "shield").get("guard", 0.0))

## The harm of an arrow of theirs, beside the hero's plain bow at a full draw.
static func shot(worn: Dictionary, skills: Dictionary) -> float:
	return float(Gear.piece(worn, "bow").get("damage", 1.0)) * lerpf(0.65, 1.15, Skills.seasoned(skills))

## Brings what a save says of them into order.
static func sound(d: Variant) -> Dictionary:
	var out := {}
	if not d is Dictionary:
		return out
	for id: String in d:
		if not ALL.has(id) or not d[id] is Dictionary:
			continue
		var f := new_one(id)
		var was: Dictionary = d[id]
		for k: String in ["with", "wait", "far"]:
			f[k] = bool(was.get(k, false))
		f.bond = int(was.get("bond", 0))
		f.health = clampf(float(was.get("health", 1.0)), 0.0, 1.0)
		f.at = was.get("at", [])
		if was.get("worn") is Dictionary:
			f.worn = {}
			for slot: String in was.worn:
				if Gear.is_gear(str(was.worn[slot])) and Gear.ALL[was.worn[slot]].slot == slot:
					f.worn[slot] = was.worn[slot]
			for slot: String in ["blade", "bow"]:
				if not f.worn.has(slot) and ALL[id].worn.has(slot):
					f.worn[slot] = ALL[id].worn[slot]
		out[id] = f
	return out

# ------------------------------------------------------------------ walking and fighting

const NEAR := 2.2                # how far behind the hero they keep
const APART := 7.0               # when told to keep back
const LOST := 60.0               # further than this and they have come round another way
const SEES := 24.0               # a foe who has noticed the hero or a friend within this is theirs too
const LEASH := 30.0              # they do not run further than this from the hero after a foe

## Which foe one of them goes for: the one they were sent at, if he still stands; else the nearest within reach
## of the hero, but rather one whom no other friend has. `foes`: [pos, standing, taken by how many friends].
static func choose(me: Vector2, hero: Vector2, foes: Array, sent_at := -1) -> int:
	if sent_at >= 0 and sent_at < foes.size() and foes[sent_at][1]:
		return sent_at
	var best := -1
	var score := INF
	for i in foes.size():
		if not foes[i][1] or hero.distance_to(foes[i][0]) > LEASH:
			continue
		var d: float = me.distance_to(foes[i][0]) + 6.0 * int(foes[i][2])
		if d < score and me.distance_to(foes[i][0]) < SEES + LEASH:
			score = d
			best = i
	return best

## How fast to go to be where one should: a walk behind a walking hero, a run to catch up. 0: near enough.
static func pace_to(behind: float, keep: float, hero_speed: float) -> float:
	if behind <= keep:
		return 0.0
	return clampf(hero_speed + (behind - keep) * 0.9, 1.3, 7.5)
