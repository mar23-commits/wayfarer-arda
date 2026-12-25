## Talk with a person, as the old game wrote it: nodes of what they say, each with options that may
## need a condition, change the story (effects on QuestState) and lead to another node. The talk
## rules (spec section 6) are kept here for every conversation:
## - questions already heard out are greyed, marked "(asked)" and listed after new ones;
## - one way to say goodbye (an option that leads nowhere and changes nothing), always last;
## - nothing offered twice; every question leads to an answer.
## Pure rules, no nodes.
##
## An option may ask a skill of the hero (`asks`: [skill, level]). It always shows what it asks, and cannot be
## taken with less: no luck, no surprise.
##
## Data: {id, speaker, entries: [{cond?, node}], nodes: {id: {text, onEnter?: [effects],
##   options: [{text, next?, cond?, effects?, asks?}]}}}
class_name Dialogue
extends RefCounted

const FAREWELL := "Farewell."
## What hobbits of the Shire call the hero's own people ({folk} in what is said).
const FOLK := {"men": "big folk", "hobbits": "Bree hobbits", "dwarves": "Dwarves", "elves": "Elves"}

var data: Dictionary
var state: QuestState
var node_id := ""
var visited := {}
var ended := false
var name := "friend"           # what people call the hero ({name} in their lines)

func _init(d: Dictionary, s: QuestState) -> void:
	data = d
	state = s
	for e: Dictionary in d.get("entries", []):
		if s.check(e.get("cond", {})):
			_go(String(e.node))
			break

func _go(id: String) -> void:
	node_id = id
	visited[id] = true
	var n: Dictionary = data.nodes.get(id, {})
	state.apply(n.get("onEnter", []))

func speaker() -> String:
	return String(data.get("speaker", ""))

## What they say now.
func said() -> String:
	return String(data.nodes.get(node_id, {}).get("text", "")).replace("{name}", name).replace("{folk}", String(FOLK.get(state.people, FOLK.men)))

static func is_goodbye(o: Dictionary) -> bool:
	return not o.has("next") and not o.has("effects")

## What there is to choose from here: the node's own, and, wherever one could also take one's leave, what can
## be asked of this person at any time (`always`, beside `nodes`: a trader's wares).
func _all() -> Array:
	var own: Array = data.nodes.get(node_id, {}).get("options", [])
	return own + data.get("always", []) if own.any(is_goodbye) else own

func is_way_out(index: int) -> bool:
	return is_goodbye(_all()[index])

## The options now: [{index, text, asked}] new first, asked after, one goodbye last.
func options() -> Array:
	var fresh: Array = []
	var old: Array = []
	var seen := {}
	var bye := {}
	var opts := _all()
	for i in opts.size():
		var o: Dictionary = opts[i]
		if not state.check(o.get("cond", {})):
			continue
		if seen.has(o.text):
			continue
		seen[o.text] = true
		if is_goodbye(o):
			if bye.is_empty():
				bye = {"index": i, "text": String(o.text), "asked": false}
			continue
		var asked: bool = o.has("next") and visited.has(o.next) and not o.has("effects") and o.next != node_id
		var entry := {"index": i, "text": asks_line(o) + String(o.text) + (" (asked)" if asked else ""), "asked": asked, "locked": not can(o)}
		(old if asked else fresh).append(entry)
	var out: Array = fresh + old
	if not bye.is_empty():
		out.append(bye)
	return out

## Whether the hero is up to an option.
func can(o: Dictionary) -> bool:
	return not o.has("asks") or Skills.level(state.skills, o.asks[0]) >= int(o.asks[1])

static func asks_line(o: Dictionary) -> String:
	return "(%s %d) " % [Skills.ALL[o.asks[0]].name, int(o.asks[1])] if o.has("asks") else ""

## Picks an option by its index in the node's list. Returns what they say next ("" if the talk ends).
func choose(index: int) -> String:
	var opts := _all()
	if index < 0 or index >= opts.size():
		return said()
	var o: Dictionary = opts[index]
	if not state.check(o.get("cond", {})) or not can(o):
		return said()
	state.apply(o.get("effects", []))
	if o.has("next") and data.nodes.has(o.next):
		_go(String(o.next))
		return said()
	ended = true
	return ""
