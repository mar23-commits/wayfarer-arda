## The days at Rivendell before the Council, 24 and 25 October (core/council.gd), as a guest sees
## them: the hobbits, the old hobbit and the wizard about the terrace on the 24th and the feast at
## night; the Council on the porch through the morning of the 25th, with an Elf of the house at
## the steps who keeps the hero to the gardens.
class_name CouncilDays
extends Node3D

var hero: Node3D
var state: QuestState
var sky: SkyRig
var story: Story
var hud: GameHud
var _about := {}                # id -> Person on the terrace (the 24th)
var _ring := {}                 # id -> Person at the Council (the 25th)
var _said := {}
var _elf_home := Transform3D()
var _elf_moved := false

func setup(the_hero: Node3D, quests: QuestState, the_sky: SkyRig, the_story: Story) -> void:
	hero = the_hero
	state = quests
	sky = the_sky
	story = the_story

## Facing for story._place_person: so the person looks along world direction `d`.
static func _facing(d: Vector3) -> float:
	return atan2(-d.x, -d.z) + PI

func _make_about() -> void:
	var f := Rivendell.frame()
	for id: String in Council.ABOUT:
		var at: Vector3 = Council.ABOUT[id][0]
		var look: Vector3 = Council.ABOUT[id][1]
		var p := story._place_person(id, story._story_info, self, f * at, _facing(f.basis * (look - at)), id == "bilbo")
		if p:
			_about[id] = p

func _make_ring() -> void:
	var f := Rivendell.frame()
	for i in Council.SEATED.size():
		var id: String = Council.SEATED[i]
		var at := Council.seat(i)
		var p := story._place_person(id, story._story_info, self, f * at, _facing(f.basis * (Council.RING_CENTRE - at)), false)
		if p:
			_ring[id] = p

func _say(key: String, text: String, secs := 6.0) -> void:
	if _said.has(key) or hud == null:
		return
	_said[key] = true
	hud.say(text, secs)

func _show(group: Dictionary, on: bool) -> void:
	for id: String in group:
		var p: Node3D = group[id]
		if is_instance_valid(p):
			p.visible = on

func _process(_dt: float) -> void:
	if hero == null or sky == null:
		return
	var hour := sky.clock.hour
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var inside := hp.distance_to(WorldLayout.RIVENDELL_HOUSE) < Council.VALLEY
	if inside:
		state.flags["in_rivendell"] = true
	else:
		state.flags.erase("in_rivendell")
	var night := hour >= 20.0 or hour < 5.0
	if inside and night and state.check({"quest": "rivendell", "done": true}):
		state.flags["rivendell_night"] = true
	var b := Tale.beat(state)
	# The 24th: about the terrace by day; in the hall at the feast in the evening.
	var day_out := b == Tale.WAKING and hour >= 7.0 and hour < 18.0
	if day_out and _about.is_empty():
		_make_about()
	_show(_about, day_out)
	if b == Tale.WAKING:
		_say("woken", "Morning in the valley. Word has gone round the house: the little one from the Ford has woken, and is out on the terrace with his friends.", 7.0)
		if state.check({"quest": "many_meetings", "notStarted": true}):
			state.apply([{"quest": "many_meetings", "stage": "gardens"}])
		if state.check({"quest": "many_meetings", "done": true}) and inside and (hour >= 19.0 or hour < 5.0):
			state.flags["feast_night"] = true
			_say("feast", "The hall is full of light and music. There is a feast, and after it singing by a great fire, long into the night.", 8.0)
	# The 25th: the Council sits on the porch through the morning; the hero keeps to the gardens.
	var council_on := b == Tale.COUNCIL and not state.check({"quest": "the_council", "done": true})
	if council_on and _ring.is_empty():
		_make_ring()
		state.apply([{"quest": "the_council", "stage": "wait"}])
	var sitting := council_on and hour < Council.ENDS
	_show(_ring, sitting)
	_keep_steps(sitting)
	if sitting:
		_say("bell", "A clear bell rings in the house. On the porch they are gathering: Elves, Men, two Dwarves, the wizard and the hobbits, and the master of the house among them.", 8.0)
		_keep_out()
	elif council_on and hour >= Council.ENDS:
		state.apply([{"msg": "At last the Council breaks up. They come down from the porch with grave faces, and say nothing. Behind them the wizard leads out a red-eared hobbit who seems to have been sitting under a window."},
			{"quest": "the_council", "complete": "over"}, {"quest": "the_company", "stage": "winter"}])
		_show(_ring, false)

## The Elf of the house who greets the hero keeps the steps while the Council sits.
func _keep_steps(on: bool) -> void:
	var elf: Node3D = story._people.get("elf_1")
	if elf == null or not is_instance_valid(elf):
		return
	if on and not _elf_moved:
		_elf_home = elf.global_transform
		var f := Rivendell.frame()
		elf.global_position = f * Council.STEPS
		elf.global_rotation.y = _facing(f.basis * Vector3(0, 0, 1))
		_elf_moved = true
	elif not on and _elf_moved:
		elf.global_transform = _elf_home
		_elf_moved = false

func _keep_out() -> void:
	var f := Rivendell.frame()
	var local := f.affine_inverse() * hero.global_position
	var kept := Council.keep_out(local)
	if kept != local:
		hero.global_position = f * kept
		_say("steps", "The Elf at the steps lifts a hand, kindly but firmly. The Council is for those who were bidden to it; the gardens are yours.", 6.0)
