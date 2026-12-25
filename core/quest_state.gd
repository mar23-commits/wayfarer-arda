## The story's state (spec section 6): quests and their stages and endings, flags, the bag, gold,
## and the day. Conditions and effects are data, as in the old game's content, so quests, talk and
## places all speak the same small language. Pure rules, no nodes: the tests play quests through.
##
## Condition: {quest: id, stage: [ids] | done: bool | notStarted: true}, {flag: id, not: bool},
##   {hasItem: id}, {minGold: n}, {before: day.hour}, {after: day.hour}, {all: [...]}, {any: [...]},
##   {fellow: id, is: how}, {room: bool} (for one more to walk along), {skill: id, min: n}, {people: id}, {calling: id}, {wears: item}, {not: cond}. An empty condition is true.
## Effect: {quest: id, stage: id}, {quest: id, complete: outcome}, {setFlag: id}, {clearFlag: id},
##   {give: item}, {take: item}, {gold: n}, {learn: skill, points: n}, {trade: shop}, {fellow: id, do: what} (core/fellows.gd), {msg: text}.
class_name QuestState
extends RefCounted

var book: Dictionary = {}          # quest id -> {title, stages: {id: text}, outcomes: {id: text}, echo?}
var quests := {}                   # quest id -> {stage, done, outcome}
var flags := {}
var items := {}                    # item id -> count
var gold := 0
var worn := {}                     # slot -> item id (core/gear.gd)
var skills := Skills.begin()       # core/skills.gd
var people := "men"                # of what people the hero comes
var calling := "wanderer"          # and what they did before
var lessons: Array = []            # rungs just reached, for the screen: [skill, rung]
var trades: Array = []             # shops the story should open now
var fellows := {}                  # those who walk along, or have (core/fellows.gd)
var fittings: Array = []           # friends whose gear the story should open now
var time := CanonDays.START         # day of year + hour/24 (268 = 25 September)
var messages: Array = []           # what effects said, for the screen
var talks: Array = []               # talks the story should open now (startDialogue)
var sneaking := false               # the hero keeps low (set by the world before firing triggers)
var echoes: Array = []             # [{quest, outcome, at, text}] waiting for their day

func _init(quest_book: Dictionary = {}) -> void:
	book = quest_book

## True when a condition holds now.
func check(c: Variant) -> bool:
	if c == null or (c is Dictionary and c.is_empty()):
		return true
	var d: Dictionary = c
	if d.has("all"):
		for x in d.all:
			if not check(x):
				return false
		return true
	if d.has("any"):
		for x in d.any:
			if check(x):
				return true
		return false
	if d.has("not") and not d.has("flag"):
		return not check(d["not"])
	if d.has("quest"):
		var q: Dictionary = quests.get(d.quest, {})
		if d.get("notStarted", false):
			return q.is_empty()
		if q.is_empty():
			return false
		if d.has("done") and bool(q.done) != bool(d.done):
			return false
		if d.has("stage"):
			var want: Array = d.stage if d.stage is Array else [d.stage]
			if not (q.stage in want) or q.done:
				return false
		if d.has("outcome") and q.get("outcome", "") != d.outcome:
			return false
		return true
	if d.has("flag"):
		return flags.has(d.flag) != bool(d.get("not", false))
	if d.has("hasItem"):
		return int(items.get(d.hasItem, 0)) > 0
	if d.has("skill"):
		return Skills.level(skills, d.skill) >= int(d.min)
	if d.has("people"):
		return people == d.people
	if d.has("calling"):
		return calling == d.calling
	if d.has("wears"):
		return worn.values().has(d.wears)
	if d.has("fellow"):
		return Fellows.check(self, d.fellow, d.is)
	if d.has("room"):
		return Fellows.has_room(self) == bool(d.room)
	if d.has("minGold"):
		return gold >= int(d.minGold)
	if d.has("dusk"):
		return CanonDays.is_dusk(time) == bool(d.dusk)
	if d.has("night"):
		return is_night() == bool(d.night)
	if d.has("sneaking"):
		return sneaking == bool(d.sneaking)
	if d.has("tale"):        # the main tale has reached at least this beat (core/tale.gd)
		return int(flags.get("tale", 0)) >= int(d.tale)
	if d.has("taleBefore"):  # the main tale has not yet reached this beat
		return int(flags.get("tale", 0)) < int(d.taleBefore)
	if d.has("before"):
		return time < float(d.before)
	if d.has("after"):
		return time >= float(d.after)
	return true

## Night in Bree: from dusk (20:00) to the first light (05:30).
func is_night() -> bool:
	var hour := fposmod(time, 1.0) * 24.0
	return hour >= 20.0 or hour < 5.5

## Practice in a skill (Skills.LEARN has what each deed is worth).
func learn(skill: String, points: float) -> void:
	for r: int in Skills.train(skills, skill, points, calling, people):
		lessons.append([skill, r])

## A new hero, of this people and calling: what they know, and what they carry.
func set_out(of_people: String, of_calling: String) -> void:
	people = of_people if Skills.PEOPLES.has(of_people) else "men"
	calling = of_calling if Skills.CALLINGS.has(of_calling) else "wanderer"
	skills = Skills.begin(people, calling)
	Gear.outfit_out(items, worn)
	var c := Skills.calling(calling)
	gold += int(c.gold)
	for id: String in c.gear:
		items[id] = int(items.get(id, 0)) + 1
		Gear.put_on(id, items, worn)

## Applies effects in order.
func apply(effects: Array) -> void:
	for e: Dictionary in effects:
		if e.has("quest") and e.has("stage"):
			_set_stage(e.quest, e.stage)
		elif e.has("quest") and e.has("complete"):
			_complete(e.quest, e.complete)
		elif e.has("quest") and e.has("recast"):
			_recast(e.quest, e.recast)
		elif e.has("setFlag"):
			flags[e.setFlag] = true
		elif e.has("clearFlag"):
			flags.erase(e.clearFlag)
		elif e.has("give"):
			items[e.give] = int(items.get(e.give, 0)) + 1
		elif e.has("take"):
			items[e.take] = maxi(0, int(items.get(e.take, 0)) - 1)
			if items[e.take] == 0:
				items.erase(e.take)
			Gear.settle(items, worn)
		elif e.has("learn"):
			learn(e.learn, float(e.points))
		elif e.has("fellow"):
			Fellows.apply(self, e.fellow, e.do)
		elif e.has("trade"):
			trades.append(String(e.trade))
		elif e.has("gold"):
			gold = maxi(0, gold + int(e.gold))
		elif e.has("msg"):
			messages.append(String(e.msg))
		elif e.has("startDialogue"):
			talks.append(String(e.startDialogue))

func _set_stage(id: String, stage: String) -> void:
	var q: Dictionary = quests.get(id, {})
	if q.get("done", false):
		return
	if q.is_empty():
		q = {"stage": stage, "done": false, "outcome": ""}
		quests[id] = q
		messages.append("New quest: %s" % title(id))
	else:
		q.stage = stage
	messages.append(stage_text(id))

func _complete(id: String, outcome: String) -> void:
	var q: Dictionary = quests.get(id, {"stage": "", "done": false, "outcome": ""})
	if q.get("done", false):
		return
	q.done = true
	q.outcome = outcome
	quests[id] = q
	messages.append("Quest done: %s" % title(id))
	learn("speech", Skills.LEARN.quest_done)
	# What you did comes back later: each ending's echo waits for its day.
	var echo: Dictionary = book.get(id, {}).get("echoes", {}).get(outcome, {})
	if not echo.is_empty():
		echoes.append({"quest": id, "outcome": outcome, "at": time + float(echo.get("after_days", 3)), "text": String(echo.text)})

## A done quest whose ending changes later (the barrow gold laid back): the new outcome stands in
## the journal and the ending, with its own echo; the old one's echo, if still waiting, is dropped.
func _recast(id: String, outcome: String) -> void:
	var q: Dictionary = quests.get(id, {})
	if not q.get("done", false) or q.outcome == outcome:
		return
	q.outcome = outcome
	echoes = echoes.filter(func(e: Dictionary) -> bool: return e.quest != id)
	var echo: Dictionary = book.get(id, {}).get("echoes", {}).get(outcome, {})
	if not echo.is_empty():
		echoes.append({"quest": id, "outcome": outcome, "at": time + float(echo.get("after_days", 3)), "text": String(echo.text)})

## Echoes whose day has come (and removes them from the waiting list).
func due_echoes() -> Array:
	var out: Array = []
	var keep: Array = []
	for e: Dictionary in echoes:
		(out if time >= float(e.at) else keep).append(e)
	echoes = keep
	return out

func title(id: String) -> String:
	return String(book.get(id, {}).get("title", id))

## The journal line for a quest now: its stage's text, or its ending's.
func stage_text(id: String) -> String:
	var q: Dictionary = quests.get(id, {})
	var b: Dictionary = book.get(id, {})
	if q.is_empty():
		return ""
	if q.done:
		return String(b.get("outcomes", {}).get(q.outcome, ""))
	return String(b.get("stages", {}).get(q.stage, ""))

## The journal: quests under way first, then finished ones. [{id, title, text, done}]
func journal() -> Array:
	var open: Array = []
	var done: Array = []
	for id in quests:
		var e := {"id": id, "title": title(id), "text": stage_text(id), "done": bool(quests[id].done)}
		(done if e.done else open).append(e)
	return open + done

## World events ("enter" a region, "pickup" an item, "kill" a foe or group, "overhear"...): runs the
## matching triggers' effects. triggers: [{on, key, cond?, effects}]
func fire(triggers: Array, on: String, key: String) -> void:
	for t: Dictionary in triggers:
		if t.on == on and t.key == key and check(t.get("cond", {})):
			apply(t.effects)
