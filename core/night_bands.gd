## What walks by night in the empty lands east of the Weather Hills (spec section 9): orcs out of the mountains in
## the Trollshaws and the eastern Lone-lands, wargs with them, and a troll or two not yet turned to stone. Each has
## a haunt of its own; which of them are out on a given night is settled by the day alone, so a tale taken up again
## finds the same night. By day the haunts are empty: orcs lie up under the hills, trolls in their holes.
## A haunt that has been cleared stays quiet for some nights. Pure rules, no nodes: world/night_tale.gd is the body.
class_name NightBands
extends RefCounted

const ORC_HUNT := ["orc", "orc", "orc_fighter"]
const ORC_BAND := ["orc", "orc", "orc_fighter", "orc", "orc_captain"]

## kinds: those of core/foe_kinds.gd, or "warg". out: so many nights in ten. All well off the Road (test-checked).
const HAUNTS := [
	{"id": "shaws_troll", "pos": Vector2(5944.0, -347.0), "kinds": ["troll"], "out": 6},
	{"id": "hill_troll", "pos": Vector2(6537.0, -244.0), "kinds": ["troll"], "out": 5},
	{"id": "shaws_orcs", "pos": Vector2(5532.0, 540.0), "kinds": ORC_BAND, "out": 6, "fire": true},
	{"id": "bridge_orcs", "pos": Vector2(5488.0, -194.0), "kinds": ORC_HUNT, "out": 7, "fire": true},
	{"id": "ford_orcs", "pos": Vector2(6749.0, 492.0), "kinds": ORC_HUNT, "out": 6, "fire": true},
	{"id": "shaws_wargs", "pos": Vector2(5908.0, 648.0), "kinds": ["warg", "warg", "warg"], "out": 6},
	{"id": "lone_orcs", "pos": Vector2(5094.0, -172.0), "kinds": ORC_HUNT, "out": 6, "fire": true},
	{"id": "lone_wargs", "pos": Vector2(4585.0, -296.0), "kinds": ["warg", "warg", "orc_fighter"], "out": 5},
	{"id": "south_orcs", "pos": Vector2(4003.0, 564.0), "kinds": ["orc", "orc"], "out": 5, "fire": true},
]
const COMES_WITHIN := 210.0       # the hero this near: they are in the world
const GOES_BEYOND := 330.0
const NOT_IN_SIGHT := 60.0        # they never come into being nearer than this
const QUIET_NIGHTS := 6           # a cleared haunt is empty this long
const DUSK := 20.0
const DAWN := 5.0

## The night a time belongs to: from noon to noon, so that one night has one number.
static func night_of(time: float) -> int:
	return int(floor(time - 0.5))

static func is_dark(hour: float) -> bool:
	return hour >= DUSK or hour < DAWN

## Whether a haunt's own are abroad on a night. `beaten`: the night they were last cleared out (-99: never).
static func abroad(h: Dictionary, night: int, beaten := -99) -> bool:
	if night - beaten < QUIET_NIGHTS and night >= beaten:
		return false
	return absi(hash("%s %d" % [h.id, night])) % 10 < int(h.out)

static func flag(id: String) -> String:
	return "cleared_" + id

## The name a band goes by for one night, for those who fell in it.
static func group(id: String, night: int) -> String:
	return "night_%s_%d" % [id, night]
