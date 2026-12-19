## Arts on the hotkeys (spec sections 7 and 8; Marcus chose quiet, book-like arts, 19 Dec 2026).
## Spirit pays for them; each has its own cooldown; 1-0, - and = hold them. The arts themselves are
## data in ARTS, and the slots in DEFAULT_SLOTS, so new arts (songs, lore, items, abilities) are
## added or swapped here without touching the code that runs them. Pure rules, no nodes.
class_name Arts
extends RefCounted

const SPIRIT_MAX := 100.0
const SPIRIT_REGEN := 1.5        # per second, always (rest and songs will change it later)

## id: name, Spirit cost, cooldown (s), what it does (`kind`) and its numbers.
const ARTS := {
	"heal_song": {"name": "Song of Mending", "cost": 30.0, "cooldown": 20.0, "kind": "heal",
		"amount": 35.0, "over": 4.0},
	"kindle": {"name": "Kindling", "cost": 20.0, "cooldown": 8.0, "kind": "fire",
		"reach": 25.0, "radius": 1.6, "burn": 12.0, "dps": 8.0},
	"beast_cry": {"name": "Cry against Beasts", "cost": 25.0, "cooldown": 30.0, "kind": "scare",
		"range": 20.0, "for": 8.0},
	"hush": {"name": "Hush", "cost": 15.0, "cooldown": 25.0, "kind": "hush",
		"for": 15.0, "mult": 0.4},
}
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]
const DEFAULT_SLOTS := ["heal_song", "kindle", "beast_cry", "hush", "", "", "", "", "", "", "", ""]

var slots: Array = DEFAULT_SLOTS.duplicate()
var spirit := SPIRIT_MAX
var _cool := {}                  # art id -> seconds left

func update(dt: float) -> void:
	spirit = minf(SPIRIT_MAX, spirit + SPIRIT_REGEN * dt)
	for k in _cool.keys():
		_cool[k] = maxf(0.0, float(_cool[k]) - dt)

func cooldown_left(id: String) -> float:
	return float(_cool.get(id, 0.0))

## Share of the cooldown still to run, 0..1 (for drawing the slot).
func cooldown_share(id: String) -> float:
	if not ARTS.has(id):
		return 0.0
	return cooldown_left(id) / float(ARTS[id].cooldown)

## Why an art in a slot cannot be used now ("" when it can).
func blocked(slot: int) -> String:
	if slot < 0 or slot >= slots.size() or slots[slot] == "" or not ARTS.has(slots[slot]):
		return "empty"
	var id: String = slots[slot]
	if cooldown_left(id) > 0.0:
		return "cooling"
	if spirit < float(ARTS[id].cost):
		return "spirit"
	return ""

## Uses the art in a slot: pays its Spirit and starts its cooldown. Returns its id, or "".
func use(slot: int) -> String:
	if blocked(slot) != "":
		return ""
	var id: String = slots[slot]
	spirit -= float(ARTS[id].cost)
	_cool[id] = float(ARTS[id].cooldown)
	return id

static func slot_for_key(key: String) -> int:
	return KEYS.find(key)
