## What a new player is told, and when (Marcus's players start without a manual): one short line at a
## time, only when the key it names would help just then, and never again once it has been used or read.
## All the keys are on their own page in the menu (KEYS, shown by world/menu.gd; H opens it).
class_name Hints
extends RefCounted

const SHOWN := 9.0           # seconds a hint stays
const REST := 6.0            # and the quiet after it
const TIMES := 2             # shown at most this often, if the key is never used

## [id, words, facts that must all be so]. The first that fits is shown. A hint is learnt when the
## fact "did_<id>" comes true, whether it was shown or not.
const ALL := [
	["guard", "Hold the right mouse button to guard. Alt springs aside, from your Breath.", ["fighting", "drawn"]],
	["draw", "R draws your sword, B takes up your bow. The left button strikes; hold it for a heavy blow.", ["fighting", "sheathed"]],
	["walk", "W, A, S and D to walk, the mouse to look about. Hold Shift to run.", ["free"]],
	["journal", "J opens your journal, where your errands are written down.", ["free", "errand", "walked"]],
	["map", "M opens your map. You can walk back from it to any place you have found.", ["free", "walked", "far"]],
	["bag", "I opens your bag: what you wear, eat and sell.", ["free", "walked", "new_gear"]],
	["skills", "K shows what you know. Skills grow as you use them, and each has rungs worth reaching.", ["free", "walked", "learnt"]],
	["swim", "You swim as you walk. Shift swims harder, and tires you. Lie still to get your breath back.", ["swimming"]],
	["eat", "You are hurt. Q eats the best meal you carry.", ["free", "hurt", "food"]],
	["horse", "V whistles for your horse, E mounts and gets down. Shift urges him to a gallop.", ["free", "own_horse", "on_foot", "far"]],
	["sneak", "C to go softly. The eye over the bars opens as they notice you.", ["free", "foe_near"]],
	["zoom", "The mouse wheel brings the view nearer, and all the way in to your own eyes.", ["free", "walked", "errand", "far"]],
]

const KEYS := [
	["Going about", [["W A S D", "walk"], ["Shift", "run, gallop"], ["Space", "jump"], ["C", "go softly"], ["Wheel", "nearer or further, and your own eyes"], ["E", "use, talk, mount, get down"], ["V", "whistle for your horse"], ["G", "friends: at that foe, or wait and come"], ["Q", "eat your best meal"]]],
	["Fighting", [["R", "sword out or away"], ["B", "bow or sword"], ["Left button", "strike, hold for a heavy blow; draw the bow"], ["Right button", "guard"], ["Alt", "spring aside"], ["1 to 0, - =", "your arts"]]],
	["Pages", [["I or Tab", "your bag"], ["K", "your skills"], ["J", "journal"], ["M", "map"], ["P", "pause"], ["Esc", "this menu"], ["H", "these keys"], ["F11", "full screen"]]],
	["For trying things out", [["[ and ]", "the hour back or on"], ["T", "stop the clock"], ["Y", "the weather: storm, rain, mist, clear"], ["F", "fly"], ["F3", "how fast it runs"], ["F5", "graphics quality"]]],
]

var learnt := {}             # id: true
var times := {}              # id: how often shown
var now := ""                # the one on the screen
var _left := 0.0

## One step on; `facts` holds what is so just now. Returns the words to show, or "".
func step(dt: float, facts: Dictionary) -> String:
	for h: Array in ALL:
		if facts.get("did_" + h[0], false):
			learnt[h[0]] = true
	if now != "" and (learnt.has(now) or _left <= 0.0):
		now = ""
		_left = REST
	_left -= dt
	if now == "" and _left <= 0.0 or now != "" and facts.get("fighting", false) and not now in ["guard", "draw"]:
		now = ""
		for h: Array in ALL:
			if learnt.has(h[0]) or int(times.get(h[0], 0)) >= TIMES or not h[2].all(func(f: String) -> bool: return facts.get(f, false)):
				continue
			now = h[0]
			times[now] = int(times.get(now, 0)) + 1
			_left = SHOWN
			break
	for h: Array in ALL:
		if h[0] == now:
			return h[1]
	return ""

func to_data() -> Dictionary:
	return {"learnt": learnt.keys(), "times": times}

func from_data(d: Dictionary) -> void:
	for id in d.get("learnt", []):
		learnt[String(id)] = true
	for id in d.get("times", {}):
		times[String(id)] = int(d.times[id])
