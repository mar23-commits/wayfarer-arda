## Those who walk with the hero, in the world (core/fellows.gd, core/fellows_book.gd): each stands at home until
## asked along, and walks after the hero from then on; their own quests' places, bands and wolves; the friends'
## key (G); what they say in passing; and the bars that show how they stand in a fight.
class_name FellowsTale
extends Node3D

const STEP := 0.5                  # metres between the hero's steps that are kept
const MADE_WITHIN := 170.0         # nobody is made up further off than this
const GONE_BEYOND := 260.0
const HEARS := 40.0                # a friend this near hears the call

var hm: HeightMap
var hero: Hero
var story: Story
var arrows: Arrows
var hud: GameHud
var sky: SkyRig
var gear_page: FellowGearPage
var made := {}                     # id -> Follower
var bands := {}                    # group -> the foes made
var _last := Vector2.INF
var _speed := 0.0
var _boons := {}
var _allied := {}
var _known_places := -1
var _to_say: Array = []            # [seconds left, words]
var _bars: FellowBars
var _wave := 0
var _wolves: Array = []
var _look_again := 0.0

var under: DeepFloor           # the hero is under the ground, and those who follow are too (world/deep.gd)

func setup(heights: HeightMap, the_hero: Hero, the_story: Story, the_arrows: Arrows, the_hud: GameHud, the_sky: SkyRig) -> void:
	hm = heights
	hero = the_hero
	story = the_story
	arrows = the_arrows
	hud = the_hud
	sky = the_sky
	hero.friends_called.connect(call_friends)
	for c: Array in FellowsBook.CLUES:
		var p := FellowsBook.spot(c[4], hm)
		if p != Vector2.INF:
			p += c[5]
			story.add_clue(c[0], c[1], Vector3(p.x, hm.height(p.x, p.y) + 0.45, p.y), "pickup", c[2], c[3])
	_bars = FellowBars.new()
	_bars.tale = self
	hud.add_child(_bars)

func state() -> QuestState:
	return story.state

func _hp() -> Vector2:
	return Vector2(hero.global_position.x, hero.global_position.z)

## The foes who are theirs to fight: awake, standing, and not in the middle of a talk.
func _foes() -> Array:
	return story.director.foes.filter(func(f: Node3D) -> bool:
		return is_instance_valid(f) and f.is_inside_tree() and f.visible and f.alerted and not f.is_down() and not (f is Foe and (f.parley or f.fleeing)) and not (f is Wolf and f.mind == Wolf.Mind.FLEE))

func _physics_process(dt: float) -> void:
	if hero == null or dt <= 0.0:
		return
	var indoors: bool = sky.indoors and under == null
	var hp := _hp()
	if not indoors:
		_speed = lerpf(_speed, minf(hp.distance_to(_last) / dt, 14.0) if _last != Vector2.INF else 0.0, 0.2)
		_last = hp
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 0.5
		if not indoors and under == null:
			_keep_house(hp)
			_quests(hp)
		_friends_worth()
	var foes := [] if indoors else _foes()
	var line := 0
	var walking: Array = made.values()
	for id: String in Fellows.ORDER:
		if not made.has(id):
			continue
		var f: Follower = made[id]
		f.visible = not indoors and (under == null or f.hm == under)
		if not f.visible:
			continue
		f.mates = walking
		f.place_in_line = line
		if f.with_hero():
			line += 1
			_steps(f)
			_catch_up(f, hp)
		f.think(dt, foes, _speed)
		_side_with(f, hp)
	_say(dt)

## The hero's steps, for one who follows in them.
func _steps(f: Follower) -> void:
	if not hero.is_on_floor() and not hero.swimming.on and not hero.riding:
		return
	var h := hero.global_position
	if f.told().wait:
		return
	var far := INF if f.path.is_empty() else Vector2(f.path[-1].x, f.path[-1].z).distance_to(Vector2(h.x, h.z))
	if far > Fellows.LOST:
		f.path = [h]
	elif far > STEP:      # (after a wait there is a gap to be walked straight over)
		var from: Vector3 = f.path[-1]
		for i in range(1, ceili(far / STEP) + 1):
			f.path.append(from.lerp(h, minf(1.0, i * STEP / far)))
		if f.path.size() > 260:
			f.path = f.path.slice(-260)

## One who has been left far behind comes round another way, out of sight.
func _catch_up(f: Follower, hp: Vector2) -> void:
	if f.told().wait or f.is_down() or f.ground_pos().distance_to(hp) < Fellows.LOST:
		return
	var back := Vector2(sin(hero.yaw), cos(hero.yaw))
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var p := hp + back.rotated(turn) * (9.0 + f.place_in_line * 1.5)
		if under and not under.stands(p, 0.4):
			continue
		var h := f.hm.height(p.x, p.y)
		if Waters.depth(p, h) < 0.4 and absf(h - hero.global_position.y) < 4.0:
			f.stand(p, atan2(-(hp - p).x, -(hp - p).y))
			return

## Foes may go for a friend who stands with the hero, and for nobody who sits at home.
func _side_with(f: Follower, hp: Vector2) -> void:
	var beside: bool = f.with_hero() and f.ground_pos().distance_to(hp) < Fellows.LOST
	if beside == _allied.get(f.id, false):
		return
	_allied[f.id] = beside
	if beside:
		story.director.add_ally(f, f.fighter)
	else:
		story.director.remove_ally(f)

## Makes up those who are near or with the hero, and lets go those far off.
func _keep_house(hp: Vector2) -> void:
	var s := state()
	for id: String in Fellows.ORDER:
		var f := Fellows.of(s, id)
		if id == "nat" and f.is_empty():      # he stands at the Pony with a trouble of his own (world/story.gd)
			continue
		var home := FellowsBook.spot(Fellows.ALL[id].home, hm)
		var along: bool = f.get("with", false)
		var at := home
		if along and not (f.at as Array).is_empty():
			at = Vector2(f.at[0], f.at[1])
		elif along:
			at = hp + Vector2(sin(hero.yaw), cos(hero.yaw)) * 3.0
		if at == Vector2.INF:
			continue
		if not made.has(id):
			if along and not f.get("wait", false) or hp.distance_to(at) < MADE_WITHIN:
				_make(id, at, along)
			continue
		var b: Follower = made[id]
		if along:
			f.at = [b.global_position.x, b.global_position.z]
		elif b.ground_pos().distance_to(home) > 3.0 and (b.ground_pos().distance_to(hp) > 25.0 or not _in_sight(b)):
			b.stand(home, _home_facing(id, home))      # they have gone home
		elif b.ground_pos().distance_to(hp) > GONE_BEYOND:
			_unmake(id)

func _in_sight(b: Follower) -> bool:
	return hero.cam.is_position_in_frustum(b.global_position + Vector3.UP)

func _home_facing(_id: String, home: Vector2) -> float:
	var to := WorldLayout.road_closest(home)[1] as Vector2 - home
	return atan2(-to.x, -to.y)

func _make(id: String, at: Vector2, along: bool) -> void:
	var b := Follower.new()
	add_child(b)
	b.setup(id, state(), hm, hero, story.director, arrows)
	b.stand(at, _home_facing(id, at) if not along else hero.body_yaw)
	b.fighter.health = b.fighter.health_max * clampf(float(Fellows.of(state(), id).get("health", 1.0)), 0.2, 1.0)
	b.speaks.on_use = func(by: Node3D) -> void:
		Usable.face_for_talk(b, by)
		story.talk_to(FellowsBook.talk_of(id))
	made[id] = b

func _unmake(id: String) -> void:
	story.director.remove_ally(made[id])
	_allied.erase(id)
	made[id].queue_free()
	made.erase(id)

## What their company is worth goes into what the hero is worth.
func _friends_worth() -> void:
	var b := Fellows.boons(state())
	if b != _boons:
		_boons = b
		hero.refresh()
	while not state().fittings.is_empty() and not story.talk_page.is_open():
		var id: String = state().fittings.pop_front()
		if gear_page:
			gear_page.of(id)

# ------------------------------------------------------------------ orders

## G: at the foe the hero looks at, or the nearest; with no foe about, wait here, or come.
func call_friends() -> void:
	var near: Array = made.values().filter(func(f: Follower) -> bool: return f.with_hero() and not f.is_down())
	if near.is_empty():
		hud.say("Nobody walks with you.", 2.0)
		return
	var foe := _looked_at()
	if foe:
		for f: Follower in near:
			f.sent = foe
		hud.say("Your friends go for him." if foe is Foe else "Your friends go for the wolf.", 2.0)
		return
	var stay: bool = near.any(func(f: Follower) -> bool: return not f.told().wait and f.ground_pos().distance_to(_hp()) < HEARS)
	for f: Follower in near:
		Fellows.apply(state(), f.id, "wait" if stay else "come")
		if not stay:
			f.rejoin()
	var who := " and ".join(near.map(func(f: Follower) -> String: return Fellows.ALL[f.id].short))
	hud.say(("%s wait%s here." if stay else "%s come%s along.") % [who, "" if near.size() > 1 else "s"], 2.5)

func _looked_at() -> Node3D:
	var from := hero.cam.global_position
	var look := -hero.cam.global_transform.basis.z
	var best: Node3D = null
	var score := 0.88
	for f: Node3D in _foes():
		var to := f.global_position + Vector3.UP - from
		if to.length() < 45.0 and to.normalized().dot(look) > score:
			score = to.normalized().dot(look)
			best = f
	if best == null:
		var near := 14.0
		for f: Node3D in _foes():
			if f.global_position.distance_to(hero.global_position) < near:
				near = f.global_position.distance_to(hero.global_position)
				best = f
	return best

# ------------------------------------------------------------------ what they say in passing

func _say(dt: float) -> void:
	var n := hud.found_ids.size()
	if _known_places < 0:
		_known_places = n
	elif n > _known_places:
		var fresh: Array = hud.found_ids.keys().slice(_known_places)
		_known_places = n
		for place: String in fresh:
			var who := Fellows.with_hero(state()).filter(func(id: String) -> bool: return made.has(id) and FellowsBook.remark(place, id) != "")
			if not who.is_empty():
				var id: String = who[randi() % who.size()]
				_to_say.append([5.0, "%s: \"%s\"" % [Fellows.ALL[id].short, FellowsBook.remark(place, id)]])
	if _to_say.is_empty():
		return
	_to_say[0][0] -= dt
	if _to_say[0][0] <= 0.0:
		if not story.director.any_fighting():
			hud.say(_to_say[0][1], 6.0)
		_to_say.pop_front()

# ------------------------------------------------------------------ their quests

func _quests(hp: Vector2) -> void:
	var s := state()
	for group: String in FellowsBook.BANDS:
		var b: Array = FellowsBook.BANDS[group]
		var on: bool = s.check({"quest": b[0], "stage": b[1]})
		var at := FellowsBook.spot(b[2], hm) + (b[5] as Vector2)
		if on and not bands.has(group) and not s.flags.has(group + "_left") and hp.distance_to(at) < 320.0:
			_make_band(group, b, at)
		if not bands.has(group):
			continue
		var men: Array = bands[group].filter(func(f: Variant) -> bool: return is_instance_valid(f))
		if s.flags.has(group + "_left"):
			if not story.talk_page.is_open():
				story.director.send_away(group)
				bands.erase(group)
			continue
		if not on:
			continue
		if s.flags.has(group + "_hostile"):
			if men.any(func(f: Foe) -> bool: return f.parley):
				story.director.make_hostile(group)
		elif men.any(func(f: Foe) -> bool: return f.fighter.health < f.fighter.health_max):
			story._event("struck", group)
		if men.all(func(f: Foe) -> bool: return f.is_down()):
			story._event("cleared", group)
	_night_watch(hp)

func _make_band(group: String, b: Array, at: Vector2) -> void:
	var all: Array = Townsfolk.read_list("res://assets/people/brigands.json")
	var who: Array = []
	for i in int(b[3]):
		who.append(all[(i + hash(group)) % all.size()])
	var men: Array = story.director.add_band(get_parent(), who, at, hm, group, not state().flags.has(group + "_hostile"))
	bands[group] = men
	for f: Foe in men:
		var talk := Usable.new()
		talk.verb = "Talk to"
		talk.label = String(QuestBook.DIALOGUES[b[4]].speaker).replace("A Man", "the Man")
		talk.position.y = 1.5
		talk.reach = 4.0
		talk.on_use = func(by: Node3D) -> void:
			if f.is_down() or not f.parley:
				return
			Usable.face_for_talk(f, by)
			story.talk_to(b[4])
		f.add_child(talk)
		f.fell.connect(func(_k: String) -> void: talk.queue_free())

## The night at the fallen steading: two rushes of wolves, the second behind a great one.
func _night_watch(hp: Vector2) -> void:
	var s := state()
	var at := FellowsBook.spot("lone_steading", hm)
	if s.check({"quest": FellowsBook.WATCH, "stage": "dusk"}):
		if s.is_night() and hp.distance_to(at) < 16.0:
			story._event("enter", "steading_night")
		return
	if not s.check({"quest": FellowsBook.WATCH, "stage": "hold"}):
		return
	if _wolves.is_empty():
		_wave += 1
		var from := at + (Vector2(12.0, -52.0) if _wave == 1 else Vector2(-46.0, -30.0))
		_wolves = story.director.add_wave(get_parent(), Story.WOLF_MODEL, 3, from, hm, 1.0 if _wave == 1 else 1.4)
		if made.has("saerwen"):      # she stands with you tonight, whoever else walks with you
			story.director.add_ally(made.saerwen, made.saerwen.fighter)
			_allied["saerwen"] = false
	elif _wolves.all(func(w: Variant) -> bool: return not is_instance_valid(w) or w.is_beaten()):
		_wolves = []
		if _wave >= 2:
			_wave = 0
			if made.has("saerwen") and not made.saerwen.with_hero():
				story.director.remove_ally(made.saerwen)
			story._event("cleared", "steading_wolves")

## Whether one who is not walking along fights here all the same (Saerwen, on her watch).
static func stands_here(s: QuestState, id: String) -> bool:
	return id == "saerwen" and s.check({"quest": FellowsBook.WATCH, "stage": "hold"})
