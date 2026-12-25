## A foe who fights with a blade (spec section 9): notices the hero, closes in, waits for a turn
## when others are already pressing (no more than two at once), winds up visibly before ordinary
## blows, glints before great ones, sometimes raises a guard, staggers, and falls.
class_name Foe
extends Node3D

enum Mind { IDLE, CLOSE, CIRCLE, PRESS, DOWN }

const CIRCLE_RANGE := 4.5
var kind := "man"
var k: Dictionary = FoeKinds.ALL.man      # what this kind is like: core/foe_kinds.gd
var in_sun := false                       # the sun is on it (world/fight_director.gd says)

var person: Person
var fighter := Fighter.new()
var hm: HeightMap
var id := 0
var mind := Mind.IDLE
var home := Vector3.ZERO
var facing := 0.0
var alerted := false
var awareness := 0.0            # 0..1, core/awareness.gd
var rng := RandomNumberGenerator.new()
var _think := 0.0
var _circle_dir := 1.0
var _guard_left := 0.0
var _speed := 0.0
var _glint: MeshInstance3D
## Story: which band this foe belongs to (e.g. "ulbert"), and what the quests call it when it falls.
var group := ""
var quest_key := ""
var nth := 0                    # which one of the band this is
## A foe who will talk first: they watch you with hands on their weapons, and only fight once the
## story says so (or once you strike one of them).
var parley := false
## A spot to walk to while unaware of the hero (a band coming up a lane); INF for none.
var goal := Vector2.INF
## A routed foe runs from the hero, blade away, and is taken out of the world once far off.
var fleeing := false
## A guard dozing at night: a sneaking hero is noticed far more slowly (still at once when close).
var dozing := false
const DOZE_QUIET := 0.12
const FLEE_GONE := 70.0
signal fell(key: String)

func setup(model: String, tints: Dictionary, heights: HeightMap, at: Vector3, foe_id: int, of_kind := "man") -> void:
	kind = of_kind
	k = FoeKinds.of(kind)
	hm = heights
	id = foe_id
	rng.seed = 7700 + foe_id
	home = at
	position = at
	person = Person.new()
	person.model_path = model
	person.tints = tints
	add_child(person)
	person.scale = Vector3.ONE * float(k.size)
	person.give_sword(k.blade)
	if k.get("shield", false):
		person.give_shield(WeaponFactory.shield(true))
	person.set_drawn(false)
	FoeKinds.lay_on(fighter, kind)
	if FoeKinds.is_orc(kind):
		person.stoop(0.32 if kind == "orc" else 0.2)
	elif kind == "troll":
		person.stoop(0.25)
	_glint = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	_glint.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1.0, 0.97, 0.85)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.95, 0.8)
	gm.emission_energy_multiplier = 8.0
	_glint.material_override = gm
	_glint.top_level = true
	_glint.visible = false
	add_child(_glint)

## Already down where they fell (a saved game taken up again), or gone, if they had fled.
func lie_down(at: Vector3, face: float, fled: bool) -> void:
	position = at
	home = at
	facing = face
	person.rotation.y = face
	fighter.health = 0.0
	fighter.act = Fighter.Act.DOWN
	mind = Mind.DOWN
	visible = not fled
	person.play_action("fall", 1.0, 0.0, true)

func is_down() -> bool:
	return fighter.act == Fighter.Act.DOWN

## How tall and how thick, for an arrow.
func body_size() -> Vector2:
	return Vector2(1.8, 0.28) * float(k.size)

func ground_pos() -> Vector2:
	return Vector2(position.x, position.z)

func forward() -> Vector2:
	return Vector2(-sin(facing), -cos(facing))

## One step of thinking and moving. `others` are the other foes (to keep apart).
func think(dt: float, hero: Node3D, hero_fighter: Fighter, sneaking: bool, turns: FightTurns, others: Array) -> void:
	fighter.update(dt)
	if is_down():
		if mind != Mind.DOWN:
			mind = Mind.DOWN
			turns.release(id)
			fell.emit(quest_key)
			person.play_action("fall", 1.0, 0.1, true)
		person.animate(dt, 0.0, false, true)
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var to_hero := hp - ground_pos()
	var dist := to_hero.length()
	if fleeing:
		_flee(dt, to_hero)
		return
	var girth := 0.4 if kind != "troll" else 0.85
	var seen := hm.sees(ground_pos(), hp)
	var lead := to_hero if seen else hm.way(ground_pos(), hp, girth) - ground_pos()      # (round the corner to him)
	if not alerted and seen:
		var quiet: float = hero.quiet() if hero.has_method("quiet") else 1.0
		awareness = Awareness.step(awareness, dt, to_hero, forward(), sneaking, false, quiet * (DOZE_QUIET if dozing else 1.0))
		if awareness >= Awareness.SEEN or fighter.health < fighter.health_max:
			alerted = true
			awareness = Awareness.SEEN
			person.set_drawn(true)
	var move := Vector2.ZERO
	var want_speed := 0.0
	var busy := fighter.act in [Fighter.Act.WINDUP, Fighter.Act.STRIKE, Fighter.Act.RECOVER, Fighter.Act.STAGGER]
	if fighter.health < fighter.health_max:
		parley = false
	if alerted and parley:
		# Watch the hero, blade out, and wait to talk.
		mind = Mind.IDLE
		turns.release(id)
		facing = HeroMotion.turn_toward(facing, atan2(-to_hero.x, -to_hero.y), 4.0, dt)
	elif alerted and hero_fighter.act != Fighter.Act.DOWN:
		var pressing := turns.request(id) if seen and dist < CIRCLE_RANGE + 3.0 else false
		mind = Mind.PRESS if pressing else (Mind.CIRCLE if seen and dist < CIRCLE_RANGE + 3.0 else Mind.CLOSE)
		if lead.length() > 0.01:
			facing = HeroMotion.turn_toward(facing, atan2(-lead.x, -lead.y), 8.0, dt)
		if not busy:
			match mind:
				Mind.CLOSE:
					move = lead.normalized()
					want_speed = k.run
				Mind.CIRCLE:
					# Keep a wary distance and step round the hero, waiting for a turn.
					var side := Vector2(-to_hero.y, to_hero.x).normalized() * _circle_dir
					var radial := to_hero.normalized() * clampf(dist - CIRCLE_RANGE, -1.0, 1.0)
					move = (side * 0.6 + radial).normalized()
					want_speed = float(k.walk) * 0.7
					_think -= dt
					if _think < 0.0:
						_think = rng.randf_range(1.5, 3.5)
						_circle_dir = -_circle_dir if rng.randf() < 0.4 else _circle_dir
				Mind.PRESS:
					if dist > float(k.strike):
						move = to_hero.normalized()
						want_speed = float(k.walk) if dist < float(k.strike) + 1.4 else float(k.run)
					else:
						_fight(dt, hero_fighter, dist)
	else:
		mind = Mind.IDLE
		turns.release(id)
		if not alerted and goal != Vector2.INF and ground_pos().distance_to(goal) > 0.6:
			move = (goal - ground_pos()).normalized()
			want_speed = k.walk
			facing = HeroMotion.turn_toward(facing, atan2(-move.x, -move.y), 4.0, dt)
		if alerted and hero_fighter.act == Fighter.Act.DOWN:
			alerted = false
			awareness = 0.0
			person.set_drawn(false)
	# Keep apart from the other foes.
	for o: Foe in others:
		if o == self or o.is_down():
			continue
		var away := ground_pos() - o.ground_pos()
		if away.length() < 1.2 and away.length() > 0.01:
			move += away.normalized() * (1.2 - away.length()) * 2.0
	if fighter.act == Fighter.Act.BLOCK:
		want_speed *= 0.4
	want_speed *= FoeKinds.in_sun(kind, in_sun)[1]
	_speed = move_toward(_speed, want_speed if move.length() > 0.05 else 0.0, dt * 8.0)
	var step := move.normalized() * _speed * dt if move.length() > 0.05 else Vector2.ZERO
	# Never walk into the hero.
	step = Crowd.halt(ground_pos(), step, hp, 1.0 if kind != "troll" else 1.9)
	step = hm.within(ground_pos(), Waters.wade(ground_pos(), step, hm), girth)
	position.x += step.x
	position.z += step.y
	position.y = hm.height(position.x, position.z)
	person.rotation.y = facing
	_glint.visible = fighter.glinting() and fmod(fighter.t, 0.5) < 0.3
	if _glint.visible:
		_glint.global_position = person.blade_tip()
		var k := 1.0 + 1.5 * sin(fighter.t * 12.0)
		_glint.scale = Vector3.ONE * k
	# A dozing guard sits hunched on his heels, chin down (the low crouch), until he is roused.
	person.animate(dt, step.length() / maxf(dt, 0.001), dozing and not alerted, true)

## Routed: run from the hero with the blade put away.
func _flee(dt: float, to_hero: Vector2) -> void:
	mind = Mind.IDLE
	alerted = false
	parley = false
	person.set_drawn(false)
	var away := -to_hero.normalized() if to_hero.length() > 0.01 else forward()
	facing = HeroMotion.turn_toward(facing, atan2(-away.x, -away.y), 6.0, dt)
	_speed = move_toward(_speed, float(k.run) * 1.1, dt * 8.0)
	var step := hm.within(ground_pos(), Waters.wade(ground_pos(), forward() * _speed * dt, hm))
	position.x += step.x
	position.z += step.y
	position.y = hm.height(position.x, position.z)
	person.rotation.y = facing
	_glint.visible = false
	person.animate(dt, _speed, false, true)

## Whether a routed foe has run far enough to be taken out of the world.
func fled_from(hero_at: Vector2) -> bool:
	return fleeing and hero_at.distance_to(ground_pos()) > FLEE_GONE

func _fight(dt: float, hero_fighter: Fighter, dist: float) -> void:
	# Raise the guard against a blow that is coming, sometimes.
	if fighter.act == Fighter.Act.BLOCK:
		_guard_left -= dt
		if _guard_left <= 0.0:
			fighter.end_block()
			person.stance = "guard"
		return
	if hero_fighter.act == Fighter.Act.WINDUP and rng.randf() < float(k.guard) * dt * 6.0:
		fighter.start_block()
		person.stance = "block"
		_guard_left = 0.9
		return
	_think -= dt
	if _think > 0.0 or not fighter.can_act():
		return
	_think = rng.randf_range(0.6, 1.6) * float(k.rest)
	# Their own move: against a hero who hides behind the guard, close in and kick it open.
	if hero_fighter.act == Fighter.Act.BLOCK and dist < Fighter.KICK_REACH + 0.2 and rng.randf() < float(k.kick):
		if fighter.start_blow(Fighter.Blow.KICK):
			person.stance = "guard"
			Sounds.play("cloth", global_position + Vector3.UP, 6.0)
			person.play_action("kick", 0.42 / float(fighter.timing(Fighter.Blow.KICK)[0]))
			return
	var great := rng.randf() < float(k.great)
	var b := Fighter.Blow.GREAT if great else Fighter.Blow.QUICK
	if fighter.start_blow(b):
		person.stance = "guard"
		# Play the posed move so its strike lands when the rules say the blade hits.
		var clip_wind := 0.42 if great else 0.2
		var rate := clip_wind / float(fighter.timing(b)[0])
		person.play_action("attack_power" if great else "attack_quick", rate)

## What happens when the hero's blow reaches this foe.
func react(r: Dictionary) -> void:
	alerted = true
	Sounds.play(Hearing.blow(r), global_position + Vector3.UP * 1.2)
	if not person.is_drawn():
		person.set_drawn(true)
	if is_down():
		return
	if r.timed or (r.blocked and not r.hit):
		return
	if fighter.act == Fighter.Act.STAGGER:
		fighter.end_block()
		person.stance = "guard"
		person.play_action("stagger", 1.2)
	elif r.hit:
		person.play_action("hit", 1.0)

func stagger() -> void:
	fighter.stagger()
	person.play_action("stagger", 1.2)

## The dawn has found a troll: he stands as he stood, and is stone (core/foe_kinds.gd).
func turn_to_stone() -> void:
	mind = Mind.DOWN
	fighter.act = Fighter.Act.DOWN
	_glint.visible = false
	var stone := TrollshawsWorld.stone_material()
	for mi: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = stone
	for ap: AnimationPlayer in person.find_children("*", "AnimationPlayer", true, false):
		ap.pause()
	person.set_process(false)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.5 * float(k.size)
	shape.height = 1.9 * float(k.size)
	cs.shape = shape
	cs.position.y = shape.height * 0.5
	body.add_child(cs)
	add_child(body)
	Sounds.play("hit_soft", global_position + Vector3.UP)
