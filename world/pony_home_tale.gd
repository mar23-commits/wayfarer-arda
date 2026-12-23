## A Pony Comes Home (core/pony_home.gd): the stray at the Chetwood's edge, who shies from a hero
## coming on fast, takes an apple from one who comes slowly, follows to Brannock's stable, and
## stands there until the four come home (then he is theirs again, and goes into the Shire with them).
class_name PonyHomeTale
extends Node

var hm: HeightMap
var hero: Node3D
var story: Story
var _pony: Pony
var _mark: Node3D
var _home: Vector2
var _last_hero := Vector2.INF

func setup(heights: HeightMap, the_hero: Node3D, the_story: Story) -> void:
	hm = heights
	hero = the_hero
	story = the_story
	_home = PonyHome.grazing(hm)

func _process(dt: float) -> void:
	if hero == null or story == null or story.state == null or dt <= 0.0:
		return
	var st: QuestState = story.state
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var hero_speed := 0.0 if _last_hero == Vector2.INF else hp.distance_to(_last_hero) / dt
	_last_hero = hp
	var beat := Tale.beat(st)
	var done := st.check({"quest": PonyHome.QUEST, "done": true})
	var want := PonyHome.open(beat) and (not done or not story.stable.is_empty())
	if want and _pony == null and hp.distance_to(_home) > 80.0:
		_make(done)
	elif not want and _pony != null and hp.distance_to(Vector2(_pony.global_position.x, _pony.global_position.z)) > 80.0:
		_pony.queue_free()
		_pony = null
	if _pony == null:
		return
	var pp := Vector2(_pony.global_position.x, _pony.global_position.z)
	var leading := st.check({"quest": PonyHome.QUEST, "stage": "lead"})
	if leading and _pony.state != Pony.State.HOME and not st.flags.has("stray_stabled"):
		_pony.leader = hero
		_pony.state = Pony.State.LED
		if not story.stable.is_empty() and pp.distance_to(story.stable.pos) < 10.0:
			st.apply([{"setFlag": "stray_stabled"}, {"msg": "The pony walks into Brannock's stable as if he knew it, and puts his nose straight into the manger."}])
			_stable()
		return
	if _pony.state == Pony.State.HOME:
		return
	# Wild: he shies from a hero who comes on fast, and settles where he stops.
	if PonyHome.shies(pp.distance_to(hp), hero_speed):
		_mark.global_position = Vector3(0, 0, 0)
		var to := PonyHome.shy_to(pp, hp, _home)
		_mark.global_position = Vector3(to.x, hm.height(to.x, to.y), to.y)
		_pony.leader = _mark
		_pony.state = Pony.State.LED
	elif _pony.state == Pony.State.LED and pp.distance_to(Vector2(_mark.global_position.x, _mark.global_position.z)) < Pony.FOLLOW + 0.5:
		_pony.state = Pony.State.TETHERED

func _make(stabled: bool) -> void:
	_pony = Pony.new()
	add_child(_pony)
	_pony.setup(hm, _home, 0.7, PonyHome.COLOUR)
	_mark = Node3D.new()
	add_child(_mark)
	var u := Usable.new()
	u.verb = "Go up to"
	u.label = "the thin pony"
	u.reach = PonyHome.TAKE_NEAR
	u.position.y = 1.0
	_pony.add_child(u)
	u.on_use = func(_by) -> void:
		var st: QuestState = story.state
		if st.check({"quest": PonyHome.QUEST, "notStarted": true}):
			if story.hud:
				story.hud.say("A thin brown pony, shaggy and burr-tangled, all ribs. He backs off, watching you.")
			return
		st.fire(QuestBook.TRIGGERS, "use", "stray_pony")
	if stabled or story.state.flags.has("stray_stabled"):
		_stable()

func _stable() -> void:
	if story.stable.is_empty():
		return
	_pony.state = Pony.State.HOME
	_pony.leader = null
	_pony.setup(hm, story.stable.pos, float(story.stable.facing) + PI, PonyHome.COLOUR)
