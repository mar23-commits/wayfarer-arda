## Runs the story in the world (chapter 1): holds the QuestState, puts the story's people and
## things where they belong, opens their talk, turns world events into quest triggers, and tells
## the HUD what to show (messages, echoes, the quest you follow and where it lies).
class_name Story
extends Node3D

var state := QuestState.new(QuestBook.QUESTS)
var hm: HeightMap
var hero: Hero
var director: FightDirector
var hud: GameHud
var talk_page: TalkPage
var sky: SkyRig
var _people := {}            # story id -> Person
var _box: Node3D
var _band_gone := false
var _in_camp := false

const CAMP_RADIUS := 14.0

## Where quests point on the compass, by quest stage: a place id resolved by place_pos().
const TARGETS := {
	"chetwood_thieves": {"start": "wat", "camp_known": "camp", "found_camp": "camp", "have_box": "barliman"},
}

func setup(heights: HeightMap, the_hero: Hero, fights: FightDirector) -> void:
	hm = heights
	hero = the_hero
	director = fights
	var story: Dictionary = _read("res://assets/people/story.json")
	var inn := TownPlan.inn()
	var door := TownPlan.door_point(inn)
	var fwd := Vector2(sin(inn.facing), cos(inn.facing))
	var right := Vector2(cos(inn.facing), -sin(inn.facing))
	# Barliman stands at the Pony's door; Wat sits it out on the bench to one side, head bandaged.
	_place_person("barliman", story, door + fwd * 1.8 + right * 1.2, inn.facing)
	_place_person("wat", story, door + fwd * 1.6 - right * 4.0, inn.facing + 0.5)
	# Ulbert's band in the Chetwood clearing, around their fire, ready to talk first.
	var band: Array = Townsfolk.read_list("res://assets/people/brigands.json")
	if story.has("ulbert"):
		var u: Dictionary = story["ulbert"].duplicate()
		u["key"] = "ulbert"
		band.push_front(u)
	var made: Array = director.add_band(get_parent(), band, WorldLayout.brigand_camp(), hm, "ulbert", true)
	if not made.is_empty():
		var ulbert: Foe = made[0]
		var talk := Usable.new()
		talk.verb = "Talk to"
		talk.label = "Ulbert"
		talk.position.y = 1.5
		talk.reach = 4.0
		talk.on_use = func(_by): _talk("ulbert")
		ulbert.add_child(talk)
		_people["ulbert"] = ulbert
	director.foe_fell.connect(func(k: String): _event("kill", k))
	_make_camp()

static func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func _place_person(id: String, story: Dictionary, at: Vector2, facing: float) -> void:
	if not story.has(id):
		return
	var info: Dictionary = story[id]
	var p := Person.new()
	p.model_path = info.model
	p.tints = Townsfolk.to_tints(info.tints)
	add_child(p)
	p.global_position = Vector3(at.x, hm.height(at.x, at.y), at.y)
	p.rotation.y = facing + PI
	var u := Usable.new()
	u.verb = "Talk to"
	u.label = String(QuestBook.DIALOGUES[id].speaker)
	u.position.y = 1.45
	u.on_use = func(by: Node3D) -> void:
		var to := by.global_position - p.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		if by.has_method("frame_talk"):
			by.frame_talk(p.global_position + Vector3.UP * 1.6 * p.scale.y)
		_talk(id)
	p.add_child(u)
	_people[id] = p

## The camp: a fire ring, a lean-to, and Wat's strongbox by it.
func _make_camp() -> void:
	var c := WorldLayout.brigand_camp()
	var base := Vector3(c.x, hm.height(c.x, c.y), c.y)
	var fire := Fire.new()
	fire.radius = 0.5
	fire.burn = 1.0e9          # a camp fire burns on
	fire.dps = 0.0
	add_child(fire)
	fire.global_position = base
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.26, 0.17)
	wood.roughness = 0.9
	# A lean-to of poles and hides.
	var lean := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.2, 0.08, 2.4)
	lean.mesh = bm
	var hide := StandardMaterial3D.new()
	hide.albedo_color = Color(0.42, 0.33, 0.24)
	hide.roughness = 1.0
	lean.material_override = hide
	add_child(lean)
	var lp := c + Vector2(6.0, 2.0)
	lean.global_position = Vector3(lp.x, hm.height(lp.x, lp.y) + 1.0, lp.y)
	lean.rotation = Vector3(deg_to_rad(38.0), 0.4, 0)
	# The strongbox, with Wat's mark burned into its lid.
	_box = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.55, 0.32, 0.36)
	(_box as MeshInstance3D).mesh = box
	(_box as MeshInstance3D).material_override = wood
	add_child(_box)
	var bp := c + Vector2(6.3, 3.0)
	_box.global_position = Vector3(bp.x, hm.height(bp.x, bp.y) + 0.16, bp.y)
	var take := Usable.new()
	take.verb = "Take"
	take.label = "Wat's strongbox"
	take.position.y = 0.1
	take.on_use = func(_by):
		var seen := director.band_sees_hero("ulbert") and not state.flags.has("ulbert_dead")
		_event("pickup", "strongbox")
		if seen:
			_event("seen", "strongbox_thief")
		_box.queue_free()
		_box = null
	_box.add_child(take)

func _talk(id: String) -> void:
	var d := Dialogue.new(QuestBook.DIALOGUES[id], state)
	if hud:
		hud.visible = false
	talk_page.open_dialogue(d)

## A world event for the quests ("enter", "pickup", "kill", "seen").
func _event(on: String, key: String) -> void:
	state.fire(QuestBook.TRIGGERS, on, key)

func _process(_dt: float) -> void:
	if sky:
		state.time = float(sky.clock.day_of_year) + sky.clock.hour / 24.0
	if hero:
		var c := WorldLayout.brigand_camp()
		var inside := Vector2(hero.global_position.x, hero.global_position.z).distance_to(c) < CAMP_RADIUS + 10.0
		if inside and not _in_camp:
			_event("enter", "ulbert_camp")
		_in_camp = inside
	# What the story decided about Ulbert's band.
	if state.flags.has("ulbert_hostile") and not _band_gone:
		director.make_hostile("ulbert")
	if not _band_gone and (state.flags.has("ulbert_spared") or state.flags.has("ulbert_bribed")) and not talk_page.is_open():
		_band_gone = true
		director.send_away("ulbert")
		if state.flags.has("ulbert_bribed") and _box:
			_box.queue_free()
			_box = null
	if hud:
		for m in state.messages:
			hud.say(m, 4.0)
		state.messages.clear()
		for e: Dictionary in state.due_echoes():
			hud.say(String(e.text), 9.0)

## The quest the compass follows: the first one under way. {title, task, pos} or {}.
func followed() -> Dictionary:
	for j: Dictionary in state.journal():
		if j.done:
			continue
		var q: Dictionary = state.quests[j.id]
		var place: String = TARGETS.get(j.id, {}).get(q.stage, "")
		return {"title": j.title, "task": _task(j.id, q.stage), "pos": place_pos(place)}
	return {}

func _task(id: String, stage: String) -> String:
	match [id, stage]:
		["chetwood_thieves", "start"]:
			return "Ask Wat Thistlewool at the Pony"
		["chetwood_thieves", "camp_known"]:
			return "Find the ruffians' camp in the Chetwood"
		["chetwood_thieves", "found_camp"]:
			return "Get Wat's strongbox back"
		["chetwood_thieves", "have_box"]:
			return "Bring the strongbox to Barliman"
	return ""

func place_pos(place: String) -> Variant:
	if place == "camp":
		var c := WorldLayout.brigand_camp()
		return Vector3(c.x, 0, c.y)
	if _people.has(place) and is_instance_valid(_people[place]):
		return (_people[place] as Node3D).global_position
	return null
