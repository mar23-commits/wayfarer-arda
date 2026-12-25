## The body of one who walks with the hero (core/fellows.gd): at home until asked along; then in the hero's
## steps, so that wherever the hero got through they get through too; and in a fight at the hero's side, with
## blade and guard or with a bow from further off. Struck down, they lie until it is over and get up again.
class_name Follower
extends Node3D

const TOO_NEAR := 3.2             # an archer with a foe this close takes to the blade
const SHOT_KEEPS := 9.0           # and otherwise keeps this far off

var id := ""
var state: QuestState
var hm: HeightMap
var hero: Hero
var arrows: Arrows
var director: FightDirector
var person: Person
var fighter := Fighter.new()
var facing := 0.0
var place_in_line := 0             # the first walks nearer the hero than the second
var target: Node3D                 # the foe they are at
var sent: Node3D                   # the foe they were sent at
var path: Array = []               # the hero's steps still to be walked: Vector3
var mates: Array = []              # the other followers
var speaks: Usable
var _bow: AllyArcher
var _speed := 0.0
var _think := 0.0
var _guard := 0.0
var _calm := 0.0
var _afloat := false
var _worn := {}
var _down_shown := false
var _rng := RandomNumberGenerator.new()

func setup(who: String, s: QuestState, heights: HeightMap, the_hero: Hero, fights: FightDirector, the_arrows: Arrows) -> void:
	id = who
	state = s
	hm = heights
	hero = the_hero
	director = fights
	arrows = the_arrows
	_rng.seed = hash(id)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	person = Person.new()
	person.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var d: Dictionary = Fellows.ALL[id]
	if d.has("model"):
		person.model_path = d.model
	else:
		person.look = look_of(id)
	add_child(person)
	person.give_sword()
	person.give_bow()
	person.set_drawn(false)
	wear()
	speaks = Usable.new()
	speaks.verb = "Talk to"
	speaks.label = d.name
	speaks.position.y = 1.45 * (0.75 if d.people in ["hobbits", "dwarves"] else 1.0)
	add_child(speaks)
	set_meta("face_height", 1.6 * float(Skills.people(d.people).size))

## How one of them is made (world/hero_look.gd).
static func look_of(who: String) -> Dictionary:
	var d: Dictionary = Fellows.ALL[who]
	if d.has("model"):
		return {}
	var now := HeroLook.now(d.body)
	var whole := HeroShape.plain_kin(d.body, d.people, now)
	for k: String in d.look:
		if d.look[k] is Dictionary:
			(whole[k] as Dictionary).merge(d.look[k], true)
		else:
			whole[k] = d.look[k]
	return HeroShape.sound(whole, now)

func told() -> Dictionary:
	return Fellows.of(state, id)

func worn() -> Dictionary:
	return told().get("worn", Fellows.ALL[id].worn)

## Puts on what they have now, and gives them the strength that goes with it.
func wear() -> void:
	_worn = worn().duplicate()
	GearLook.dress(person, _worn, Fellows.ALL[id].people)
	Fellows.lay_on(fighter, id, _worn, state.skills)
	_bow = null

func with_hero() -> bool:
	return told().get("with", false)

func is_down() -> bool:
	return fighter.act == Fighter.Act.DOWN

func ground_pos() -> Vector2:
	return Vector2(global_position.x, global_position.z)

func forward() -> Vector2:
	return Vector2(-sin(facing), -cos(facing))

## Set down somewhere, on the ground (the hero has come a long way at once, or a fight is over).
func stand(p: Vector2, face: float) -> void:
	global_position = Vector3(p.x, hm.height(p.x, p.y), p.y)
	facing = face
	person.rotation.y = facing
	path.clear()
	_speed = 0.0

func think(dt: float, foes: Array, hero_speed: float) -> void:
	if worn() != _worn:
		wear()
	if is_down():
		_lie(dt, foes)
		return
	fighter.breath_own = 1.3
	target = _pick(foes)
	speaks.reach = 0.0 if target else UsePick.REACH      # (nobody chats in a fight)
	if target:
		_calm = 0.0
		_fight(dt)
	else:
		_calm += dt
		if _calm > 2.0:
			fighter.health = minf(fighter.health_max, fighter.health + fighter.health_max * Fellows.MENDS * dt)
			if person.is_drawn():
				person.set_drawn(false)
			if person.is_bow_out():
				person.set_bow_out(false)
		if fighter.act == Fighter.Act.BLOCK:
			fighter.end_block()
			person.stance = ""
		_follow(dt, hero_speed)
	if state.fellows.has(id):
		state.fellows[id].health = clampf(fighter.health / maxf(fighter.health_max, 1.0), 0.0, 1.0)

func _pick(foes: Array) -> Node3D:
	if not with_hero() and not FellowsTale.stands_here(state, id):
		return null
	if sent and (not is_instance_valid(sent) or sent.is_down()):
		sent = null
	var view: Array = []
	var at := -1
	for i in foes.size():
		var n := 0
		for m: Follower in mates:
			if m != self and m.target == foes[i]:
				n += 1
		view.append([foes[i].ground_pos(), true, n])
		if foes[i] == sent:
			at = i
	var round_whom := Vector2(hero.global_position.x, hero.global_position.z) if with_hero() else ground_pos()
	var c := Fellows.choose(ground_pos(), round_whom, view, at)
	return foes[c] if c >= 0 else null

# ------------------------------------------------------------------ walking

func _follow(dt: float, hero_speed: float) -> void:
	var f := told()
	if not with_hero() or f.wait or path.is_empty():
		_move(Vector2.ZERO, 0.0, dt)
		return
	var keep := (Fellows.APART if f.far else Fellows.NEAR) + place_in_line * 1.7
	while path.size() > 1 and ground_pos().distance_to(Vector2(path[0].x, path[0].z)) < 0.45:
		path.pop_front()
	var to := Vector2(path[0].x, path[0].z) - ground_pos()
	var behind := to.length() + maxf(0.0, path.size() - 1) * FellowsTale.STEP
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	if ground_pos().distance_to(hp) < keep * 0.8:      # (the hero has come back to them)
		behind = 0.0
	var v := Fellows.pace_to(behind, keep, hero_speed)
	_move(to, v, dt)

## The nearest of the hero's steps, when a fight has led them off: what lies before it is not walked again.
func rejoin() -> void:
	var best := 0
	var d := INF
	for i in path.size():
		var e := ground_pos().distance_to(Vector2(path[i].x, path[i].z))
		if e < d:
			d = e
			best = i
	path = path.slice(best)

func _move(to: Vector2, speed: float, dt: float, face := Vector2.ZERO) -> void:
	_speed = move_toward(_speed, speed if to.length() > 0.05 else 0.0, dt * 9.0)
	var step := to.normalized() * minf(_speed * dt, to.length()) if to.length() > 0.01 else Vector2.ZERO
	for m: Follower in mates:      # not in one another's boots
		if m == self or m.is_down():
			continue
		var away := ground_pos() - m.ground_pos()
		if away.length() < 0.8 and away.length() > 0.01:
			step += away.normalized() * (0.8 - away.length()) * dt * 3.0
	var p := ground_pos() + hm.within(ground_pos(), step)
	var look := face if face != Vector2.ZERO else to if _speed > 0.15 else Vector2.ZERO
	if look.length() > 0.05:
		facing = HeroMotion.turn_toward(facing, atan2(-look.x, -look.y), 8.0, dt)
	var y := hm.height(p.x, p.y)
	if not path.is_empty() and p.distance_to(Vector2(path[0].x, path[0].z)) < 1.6 and path[0].y > y:
		y = path[0].y      # on a bridge, a step or a floor the hero stood on
	var deep := Waters.depth(p, y) > Waters.STANDS
	if deep:
		y = Waters.level_at(p) - Waters.SINK
	if deep != _afloat:
		_afloat = deep
		person.work = ""
	if deep:
		person.work = "swim" if _speed > 0.2 else "tread"
		person.transform = Transform3D(Basis(Vector3.UP, facing) * Basis(Vector3.RIGHT, -1.25 if _speed > 0.2 else -0.2), Vector3(0, 0.95 if _speed > 0.2 else 0.0, 0))
	else:
		person.position = Vector3.ZERO
		person.rotation = Vector3(0, facing, 0)
	global_position = Vector3(p.x, lerpf(global_position.y, y, 1.0 - exp(-14.0 * dt)) if absf(global_position.y - y) < 1.5 else y, p.y)
	var low: bool = hero.sneaking and with_hero() and not told().wait and target == null
	person.animate(dt, 0.0 if deep else step.length() / maxf(dt, 0.001), low, true)

# ------------------------------------------------------------------ fighting

func _fight(dt: float) -> void:
	var to: Vector2 = hm.way(ground_pos(), target.ground_pos()) - ground_pos()
	var d := to.length()
	var busy := fighter.act in [Fighter.Act.WINDUP, Fighter.Act.STRIKE, Fighter.Act.RECOVER, Fighter.Act.STAGGER]
	if Fellows.ALL[id].fights == "bow" and arrows and (d > TOO_NEAR or person.is_bow_out() and d > TOO_NEAR * 0.7) and not busy:
		_shoot(dt, to, d)
		return
	if person.is_bow_out():
		if _bow:
			_bow.stop()
		person.set_bow_out(false)
	if not person.is_drawn():
		person.set_drawn(true)
	if fighter.act == Fighter.Act.BLOCK:
		_guard -= dt
		if _guard <= 0.0:
			fighter.end_block()
			person.stance = "guard"
		_move(Vector2.ZERO, 0.0, dt, to)
		return
	if busy:
		_move(Vector2.ZERO, 0.0, dt, to)
		return
	var near := maxf(0.95, fighter.reach - 0.2)      # (a hobbit's arm and knife must come closer than a long sword)
	if d > near:
		_move(to, 1.8 if d < near + 1.0 else 5.2, dt, to)
		return
	_move(Vector2.ZERO, 0.0, dt, to)
	# A blow is coming: up with the guard, more often than not. Behind a shield, nearly always.
	if target.fighter.act == Fighter.Act.WINDUP and not target.fighter.glinting() and _rng.randf() < (4.5 if _worn.has("shield") else 2.5) * dt:
		fighter.start_block()
		person.stance = "block"
		_guard = 0.55
		return
	if target.fighter.glinting():      # (a great blow is better not waited for)
		_move(-to, 2.4, dt, to)
		return
	_think -= dt
	if _think > 0.0 or not fighter.can_act():
		return
	_think = _rng.randf_range(0.25, 0.8)
	var hard := _rng.randf() < 0.28 and fighter.breath > 50.0
	var b := Fighter.Blow.POWER if hard else Fighter.Blow.QUICK
	if fighter.start_blow(b):
		person.stance = "guard"
		person.play_action("attack_power" if hard else "attack_quick", (0.42 if hard else 0.2) / float(fighter.timing(b)[0]))

func _shoot(dt: float, to: Vector2, d: float) -> void:
	if person.is_drawn():
		person.set_drawn(false)
	if not person.is_bow_out():
		person.set_bow_out(true)
	if _bow == null:
		_bow = AllyArcher.new(person, arrows)
		_bow.damage = 0.8
		_bow.strength = Fellows.shot(_worn, state.skills)
		_bow.reach = 45.0
	if d < SHOT_KEEPS * 0.6:      # back a little, still facing them
		_move(-to, 2.2, dt, to)
	elif d > 32.0:
		_move(to, 4.0, dt, to)
		return
	else:
		_move(Vector2.ZERO, 0.0, dt, to)
	if absf(angle_difference(facing, atan2(-to.x, -to.y))) < 0.3:
		_bow.aim_height = 0.45 if target is Wolf else 1.15
		_bow.step(dt, [target])
		facing = person.global_rotation.y      # (it turns the archer onto the mark)
		person.rotation.y = facing

## A foe's blow has reached them (world/fight_director.gd).
func on_blow(r: Dictionary) -> void:
	if r.get("staggered", false):
		fighter.stagger()
	elif r.hit or r.blocked:
		Sounds.play(Hearing.blow(r), global_position + Vector3.UP)
	if _bow:
		_bow.stop()
	if is_down():
		return
	if fighter.act == Fighter.Act.STAGGER:
		person.stance = "guard" if person.is_drawn() else person.stance
		person.play_action("stagger", 1.2)
	elif r.hit and not r.blocked:
		person.play_action("hit", 1.0)

func _lie(dt: float, foes: Array) -> void:
	target = null
	if not _down_shown:
		_down_shown = true
		person.play_action("fall", 1.0, 0.1, true)
	person.animate(dt, 0.0, false, true)
	_calm = _calm + dt if foes.is_empty() else 0.0
	if _calm > 3.0:
		rise()

func rise() -> void:
	_down_shown = false
	_calm = 0.0
	fighter.act = Fighter.Act.IDLE
	fighter.t = 0.0
	fighter.health = fighter.health_max * Fellows.RISES_WITH
	person.action = ""
	person.stance = ""
	person.set_drawn(false)
	person.set_bow_out(false)
	rejoin()
