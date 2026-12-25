## The hero's skills (spec section 7): trained by use, never by dice, each from 0 to 100, with rungs that
## everybody can see beforehand. A calling is what one did before the tale began: its skills start higher
## and train faster. A people brings a body and a gift of its own. Pure rules, no nodes; what a hero
## knows stands in QuestState.skills.
class_name Skills
extends RefCounted

const ORDER := ["blades", "bow", "guard", "stealth", "wayfaring", "wildcraft", "lore", "speech"]
const RUNGS := [25, 50, 75, 100]
const START := 10.0
const MOST := 100.0

## id: its name, what trains it, and what each rung brings (`at` 25, 50, 75, 100).
const ALL := {
	"blades": {"name": "Blades", "by": "Strike foes with what is in your hand.", "steady": "Blows do up to two fifths more harm.",
		"rungs": ["A heavy blow costs a fifth less Breath.", "Blows come a tenth quicker.", "A heavy blow throws the next foe's guard down.", "The first blow of a fight strikes half as hard again."]},
	"bow": {"name": "The bow", "by": "Hit what you shoot at.", "steady": "Arrows do up to two fifths more harm.",
		"rungs": ["You draw a tenth quicker.", "You hold a full draw twice as long.", "Half your spent arrows can be used again: every other hit goes back in the quiver.", "An unseen shot strikes half as hard again."]},
	"guard": {"name": "Guard", "by": "Take blows on your guard, or on your armour.", "steady": "A guard costs up to a third less Breath.",
		"rungs": ["You have a little longer to time a guard.", "Armour weighs nothing on your Breath.", "Great blows no longer break your guard while you have Breath.", "Armour turns a tenth more."]},
	"stealth": {"name": "Stealth", "by": "Go softly near those who have not seen you.", "steady": "You are noticed up to half as fast.",
		"rungs": ["You go a fifth faster while you go softly.", "An unseen blow strikes a third harder.", "Heavy armour no longer gives you away.", "Beasts lose half their chance to scent you."]},
	"wayfaring": {"name": "Wayfaring", "by": "Walk, run, swim and ride.", "steady": "Up to thirty more Breath.",
		"rungs": ["Springing aside costs a quarter less Breath.", "Swimming costs a third less Breath.", "Your Breath comes back a fifth faster.", "You run a tenth faster."]},
	"wildcraft": {"name": "Wildcraft", "by": "Hunt, dress what you take, and cook it.", "steady": "Meals heal up to half as much again.",
		"rungs": ["You take a second haunch from a deer or a boar.", "Hides fetch a quarter more.", "Meals feed you twice as long.", "A meal leaves you with more Health for as long as you are fed."]},
	"lore": {"name": "Lore", "by": "Use your arts, and read what the old folk left.", "steady": "Up to thirty more Spirit.",
		"rungs": ["A new art: the Song of Staunchness.", "The Song of Mending heals half as much again.", "A new art: the Word of Command.", "Your arts come back a quarter sooner."]},
	"speech": {"name": "Speech", "by": "Talk with folk, and bring your errands to an end.", "steady": "Prices up to a fifth better, both ways.",
		"rungs": ["You can talk plain men round.", "You can talk hard men round.", "Traders show you what they keep under the board.", "Nobody asks more of you than a thing is worth."]},
}
const TALK_ROUND := {"plain": 25, "hard": 50}      # what the talks ask for (always shown beforehand)

## What the hero did before the tale. `skills`: how much higher these begin; they also train half as fast again.
const CALLINGS := {
	"wanderer": {"name": "Wanderer", "says": "You have done a little of everything, and none of it for long.", "skills": {"wayfaring": 10, "speech": 10}, "gear": ["cudgel"], "gold": 8},
	"warrior": {"name": "Warrior", "says": "You have stood in a line and held it.", "skills": {"blades": 15, "guard": 15}, "gear": ["round_shield", "quilted_jack"], "gold": 2},
	"hunter": {"name": "Hunter", "says": "You know what the deer know, and go where they go.", "skills": {"bow": 15, "wildcraft": 15}, "gear": ["hunting_bow", "bracers"], "gold": 4},
	"ranger": {"name": "Ranger", "says": "You have walked the wild by night, for people who never knew it.", "skills": {"stealth": 15, "wayfaring": 10, "bow": 5}, "gear": ["long_knife", "bracers"], "gold": 3},
	"loremaster": {"name": "Loremaster", "says": "You have read what others only heard of, and remember it.", "skills": {"lore": 20, "speech": 10}, "gear": ["long_knife", "salve", "salve"], "gold": 6},
	"minstrel": {"name": "Minstrel", "says": "There is a song for most things, and you know the rest.", "skills": {"speech": 20, "lore": 10}, "gear": ["long_knife", "hare_foot"], "gold": 10},
	"smith": {"name": "Smith", "says": "Your arms are strong, and you know good iron from bad.", "skills": {"guard": 10, "blades": 10, "speech": 5}, "gear": ["hand_axe", "iron_cap"], "gold": 6},
}
const QUICKER := 1.5

## The free peoples a hero may come of. `size`: how tall beside a Man; `eye`: their own height of eye follows from it.
const PEOPLES := {
	"men": {"name": "Man", "of": "Men", "says": "Of Bree-land or the lands about. Men learn whatever they set their hands to.", "gift": "All skills train a tenth faster.",
		"size": 1.0, "health": 100.0, "breath": 100.0, "spirit": 100.0, "learns": 1.1, "skills": {}},
	"hobbits": {"name": "Hobbit", "of": "Hobbits", "says": "Small, quick and quiet, and harder to daunt than anyone supposes.", "gift": "You are noticed far more slowly, and aim well.",
		"size": 0.62, "health": 85.0, "breath": 105.0, "spirit": 110.0, "quiet": 0.65, "bare_feet": true, "skills": {"stealth": 10, "bow": 5}},
	"dwarves": {"name": "Dwarf", "of": "Dwarves", "says": "Of the Blue Mountains, broad and enduring, and made to carry iron.", "gift": "More Health, and armour never weighs on you.",
		"size": 0.78, "health": 125.0, "breath": 100.0, "spirit": 90.0, "quiet": 1.2, "bears_armour": true, "skills": {"guard": 10, "blades": 5}},
	"elves": {"name": "Elf", "of": "Elves", "says": "Of the hidden valley, or the Havens. Light of foot, and long of memory.", "gift": "More Spirit, and your footfall makes no sound.",
		"size": 1.04, "health": 95.0, "breath": 110.0, "spirit": 130.0, "quiet": 0.8, "skills": {"lore": 10, "bow": 5}},
}

## What each deed teaches (points of learning; see `need`).
const LEARN := {"hit": 5.0, "heavy_hit": 8.0, "felled": 14.0, "arrow_hit": 9.0, "guarded": 8.0, "timed": 14.0, "armour_hit": 4.0, "unseen_second": 1.1, "unseen_blow": 20.0,
	"hundred_metres": 3.0, "swum_second": 0.5, "dressed": 25.0, "cooked": 6.0, "art": 9.0, "read": 20.0, "talked": 6.0, "quest_done": 45.0, "traded": 3.0}

## Points of learning that take a skill from `at` to the next: the higher, the longer.
static func need(at: float) -> float:
	return 14.0 + at * 1.15

## A new hero's skills: START everywhere, and what their people and calling bring.
static func begin(people := "men", calling := "wanderer") -> Dictionary:
	var out := {}
	for id: String in ORDER:
		out[id] = START + float(PEOPLES.get(people, PEOPLES.men).skills.get(id, 0)) + float(CALLINGS.get(calling, CALLINGS.wanderer).skills.get(id, 0))
	return out

## Practice in a skill. `skills` holds each with its share of the way to the next (12.4: two fifths of the way
## to 13). Returns the rungs reached by it, as whole numbers (usually none).
static func train(skills: Dictionary, id: String, points: float, calling := "wanderer", people := "men") -> Array:
	if not ALL.has(id) or points <= 0.0:
		return []
	var at := float(skills.get(id, START))
	var was := at
	var left := points * float(PEOPLES.get(people, PEOPLES.men).get("learns", 1.0)) * (QUICKER if CALLINGS.get(calling, {}).get("skills", {}).has(id) else 1.0)
	while left > 0.0 and at < MOST:
		var room := floorf(at) + 1.0 - at
		var step := minf(room, left / need(floorf(at)))
		left -= step * need(floorf(at))
		at += step
		if room - step < 0.00001:
			at = roundf(at)
	skills[id] = minf(at, MOST)
	return RUNGS.filter(func(r: int) -> bool: return was < r and skills[id] >= r)

static func level(skills: Dictionary, id: String) -> int:
	return int(floorf(float(skills.get(id, START)) + 0.00001))

## Whether rung 1 to 4 of a skill has been reached.
static func has(skills: Dictionary, id: String, rung: int) -> bool:
	return level(skills, id) >= RUNGS[rung - 1]

## How far up a skill is, 0..1, for what grows with it steadily.
static func share(skills: Dictionary, id: String) -> float:
	return clampf(float(skills.get(id, START)) / MOST, 0.0, 1.0)

## How seasoned the hero is, 0 for one who has just set out: foes harden with it.
static func seasoned(skills: Dictionary) -> float:
	var all := 0.0
	for id: String in ORDER:
		all += float(skills.get(id, START))
	return clampf((all - 115.0) / 685.0, 0.0, 1.0)

const FOES_HARDEN := 1.3         # the health of a common foe at the very top is this much more
static func foe_health(skills: Dictionary) -> float:
	return 1.0 + FOES_HARDEN * seasoned(skills)

static func foe_harm(skills: Dictionary) -> float:
	return 1.0 + 0.9 * seasoned(skills)

static func people(id: String) -> Dictionary:
	return PEOPLES.get(id, PEOPLES.men)

static func calling(id: String) -> Dictionary:
	return CALLINGS.get(id, CALLINGS.wanderer)
