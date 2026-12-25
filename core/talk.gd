## A conversation (spec section 6, "Talk"): a person's opening words, the questions you may ask, and
## their answers. The rules the user asked for:
## - questions you have heard out are greyed, marked "(asked)" and listed last;
## - a choice rules out its alternatives (`rules_out`);
## - one way to say goodbye, always last;
## - nothing offered twice; every question gets an answer;
## - a reply at the end of a thread returns to the person's other questions.
## Talking stops time (the page pauses the game). Pure rules, no nodes.
##
## A talk is data: {who: String, hello: String, goodbye: String (the button), farewell: String
## (their last words), topics: {id: {ask: String, say: String, then: [ids] (follow-up questions,
## offered only after this one), rules_out: [ids], needs: [ids] (asked first)}}, start: [ids]}.
class_name Talk
extends RefCounted

const GOODBYE := "__bye"
const TRADE := "__trade"      # to see what a trader has (data.shop: core/traders.gd)

var data: Dictionary
var asked := {}          # topic id -> true
var ruled_out := {}      # topic id -> true
var opened := {}         # topic ids offered (start ones and follow-ups unlocked)
var said := ""           # what the person says now
var ended := false
var trades := false       # it ended because the board is to be seen

func _init(d: Dictionary) -> void:
	data = d
	said = String(d.get("hello", ""))
	for id in d.get("start", []):
		opened[id] = true

## The choices now: [{id, text, asked: bool}], new questions first (in the order written), asked ones
## greyed after them, goodbye last. Ruled-out ones and ones not yet opened are not offered.
func choices() -> Array:
	var fresh: Array = []
	var old: Array = []
	var topics: Dictionary = data.get("topics", {})
	for id in _order():
		if not opened.has(id) or ruled_out.has(id) or not topics.has(id):
			continue
		var t: Dictionary = topics[id]
		var ok := true
		for n in t.get("needs", []):
			if not asked.has(n):
				ok = false
		if not ok:
			continue
		if asked.has(id):
			old.append({"id": id, "text": "%s (asked)" % t.ask, "asked": true})
		else:
			fresh.append({"id": id, "text": String(t.ask), "asked": false})
	var out := fresh + old
	if String(data.get("shop", "")) != "":
		out.append({"id": TRADE, "text": "Let me see what you have.", "asked": false})
	out.append({"id": GOODBYE, "text": String(data.get("goodbye", "Farewell.")), "asked": false})
	return out

## Every topic in the order written: start topics, then follow-ups in the order they appear.
func _order() -> Array:
	var out: Array = []
	var topics: Dictionary = data.get("topics", {})
	for id in data.get("start", []):
		if not out.has(id):
			out.append(id)
	for id in topics:
		if not out.has(id):
			out.append(id)
	return out

## Chooses a question (or goodbye). Returns what the person says.
func choose(id: String) -> String:
	if id == TRADE and String(data.get("shop", "")) != "":
		trades = true
		ended = true
		said = ""
		return said
	if id == GOODBYE:
		ended = true
		said = String(data.get("farewell", ""))
		return said
	var topics: Dictionary = data.get("topics", {})
	if not topics.has(id) or ruled_out.has(id) or not opened.has(id):
		return said
	var t: Dictionary = topics[id]
	said = String(t.say)
	asked[id] = true
	for o in t.get("rules_out", []):
		ruled_out[o] = true
	for n in t.get("then", []):
		opened[n] = true
	return said

## True once every question that can still be asked has been asked.
func heard_all() -> bool:
	for c in choices():
		if not c.id in [GOODBYE, TRADE] and not c.asked:
			return false
	return true
