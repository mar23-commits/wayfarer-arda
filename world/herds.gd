## The herds of Bree-land (core/quarry.gd): each herd's beasts come into the world when the hero
## is near their ground and leave when he is far. A herd you have hunted is thinner until the next
## day. Dressing a beast puts meat and a hide in the bag; a hearth cooks the meat (Fire.cook_at);
## Q eats the best meal you carry.
class_name Herds
extends Node3D

var hm: HeightMap
var hero: Hero
var director: FightDirector
var state: QuestState
var hud: GameHud
var fed_left := 0.0
var _herds: Array = []
var _live := {}                 # herd id -> [Beast]
var taken := {}                # herd id -> [day, count taken that day]
var _check := 0.0
var _cells := {}                # Vector2i -> Quarry.small_in of that cell, looked up once
var _free: Array = []           # the beasts no one hunts: they think here, not in the fights

func setup(heights: HeightMap, the_hero: Hero, fights: FightDirector, quests: QuestState) -> void:
	hm = heights
	hero = the_hero
	director = fights
	state = quests
	_herds = Quarry.herds()
	Fire.cook_at = cook

func _physics_process(dt: float) -> void:
	if hero == null:
		return
	for b: Beast in _free:
		b.think(dt, hero, hero.sneaking, hero.quiet(true))
	if fed_left > 0.0:
		fed_left -= dt
		hero.fighter.breath_regen = Quarry.FED_BREATH if fed_left > 0.0 else 1.0
		if fed_left <= 0.0:
			hero.well_fed = false
	_check -= dt
	if _check > 0.0:
		return
	_check = 1.0
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	for h: Dictionary in _herds:
		var d: float = (h.pos as Vector2).distance_to(hp)
		if d < Quarry.SPAWN_WITHIN and not _live.has(h.id):
			_spawn(h)
		elif d > Quarry.DESPAWN_BEYOND and _live.has(h.id):
			_despawn(h.id)
	_small(hp)

## The smaller beasts, cell by cell round the hero, each at its own hours.
func _small(hp: Vector2) -> void:
	var hour := fposmod(state.time, 1.0) * 24.0 if state else 12.0
	var at := Vector2i(((hp - WorldLayout.MIN) / Quarry.SMALL_GRID).floor())
	for z in range(-2, 3):
		for x in range(-2, 3):
			var c := at + Vector2i(x, z)
			if not _cells.has(c):
				_cells[c] = Quarry.small_in(c)
			var h: Dictionary = _cells[c]
			if h.is_empty() or _live.has(h.id):
				continue
			var d: float = (h.pos as Vector2).distance_to(hp)
			if d < Quarry.SMALL_WITHIN and d > 30.0 and Quarry.is_out(h.kind, hour):
				_spawn(h)
	for id: String in _live.keys():
		if id.begins_with("small_"):
			var left: Array = _live[id].filter(func(b): return is_instance_valid(b) and b.ground_pos().distance_to(hp) < (Quarry.SMALL_BEYOND if Quarry.is_out(b.kind, hour) else 60.0))
			if left.is_empty():
				_despawn(id)

func _day() -> int:
	return int(state.time) if state else 0

func _spawn(h: Dictionary) -> void:
	var had: Array = taken.get(h.id, [-1, 0])
	var count: int = h.count - (int(had[1]) if int(had[0]) == _day() else 0)
	var made: Array = []
	for i in maxi(0, count):
		var b := Beast.new()
		add_child(b)
		var a := TAU * i / maxf(count, 1)
		var at: Vector2 = h.pos + Vector2(cos(a), sin(a)) * (3.0 + i * 1.7) * minf(1.0, float(Quarry.KINDS[h.kind].get("roam", 14.0)) / 14.0)
		b.setup(h.kind, hm, at, hash(h.id) + i, h.id)
		b.dressed.connect(_on_dressed)
		made.append(b)
		if Quarry.is_hunted(h.kind):
			director.game.append(b)
		else:
			_free.append(b)
	_live[h.id] = made

func _despawn(id: String) -> void:
	for b: Beast in _live[id]:
		if is_instance_valid(b):
			director.game.erase(b)
			_free.erase(b)
			b.queue_free()
	_live.erase(id)

func _on_dressed(b: Beast, got: Dictionary) -> void:
	director.game.erase(b)
	if _live.has(b.herd_id):
		_live[b.herd_id].erase(b)
	var had: Array = taken.get(b.herd_id, [_day(), 0])
	if int(had[0]) != _day():
		had = [_day(), 0]
	had[1] = int(had[1]) + 1
	taken[b.herd_id] = had
	if Skills.has(state.skills, "wildcraft", 1) and b.kind in ["deer", "boar"]:
		for k: String in got:
			if Quarry.COOKS.has(k):
				got[k] = int(got[k]) + 1
	for k: String in got:
		state.items[k] = int(state.items.get(k, 0)) + int(got[k])
	hero.learn("wildcraft", Skills.LEARN.dressed)
	if hud:
		hud.say("You dress the %s: %s." % [Quarry.KINDS[b.kind].name, Quarry.list_words(got)], 4.0)

## E at a hearth or a fire: every raw meat you carry becomes a meal.
func cook(_by: Node) -> void:
	var made := Quarry.cook(state.items)
	for m: String in made:
		hero.learn("wildcraft", Skills.LEARN.cooked * int(made[m]))
	if hud:
		hud.say(("You cook %s over the fire. Q to eat." % Quarry.list_words(made)) if not made.is_empty() else "You have nothing to cook.", 4.0)

## Q: eat the best meal you carry: it heals at once and leaves you fed (breath comes back faster).
func eat_best() -> void:
	var m := Quarry.best_meal(state.items)
	if m == "":
		if hud:
			hud.say("You have nothing cooked to eat.", 2.5)
		return
	eat(m)

func eat(m: String) -> void:
	var meal := Quarry.eat(state.items, m)
	if meal.is_empty():
		return
	fed_left = maxf(fed_left, float(meal.fed) * hero.prowess.meal_lasts())
	hero.well_fed = Skills.has(state.skills, "wildcraft", 4)
	hero.fighter.health = minf(hero.fighter.health_max, hero.fighter.health + float(meal.heal) * hero.prowess.meal_heals())
	if hud:
		hud.say("You eat %s, and feel the better for it." % meal.name, 3.0)
