## A beast of the herds (core/quarry.gd): red deer on the open land, wild boar in the Chetwood.
## It grazes and wanders near its herd's ground, lifts its head when it scents you, and runs. A
## boar that is hurt, or that you walk right up on, turns and charges: a short run, a gore, and it
## breaks off. Brought down, it lies on its side (no death throes in the moves, see
## make_beast.py) and E dresses it for meat and a hide.
class_name Beast
extends Node3D

enum Mind { GRAZE, WARY, FLEE, CHARGE, BACK, DOWN }

const BLEND := 0.25
const WARY_TIME := 0.7          # head up, looking, before it bolts
const GORE_REACH := 1.5
const LIE_TIME := 0.7

signal dressed(beast: Beast, got: Dictionary)
const DRESS_TIME := 1.6        # seconds the hero stays crouched over the beast

var kind := "deer"
var herd_id := ""
var fighter := Fighter.new()
var hm: HeightMap
var mind := Mind.GRAZE
var home := Vector2.ZERO
var facing := 0.0
var alerted := false
var awareness := 0.0
var rng := RandomNumberGenerator.new()
var _k: Dictionary
var _player: AnimationPlayer
var _model: Node3D
var _look: CreatureModel     # the smaller beasts (Quarry.KINDS with a `look`)
var _clip := ""
var _speed := 0.0
var _wander := Vector2.INF
var _wander_t := 0.0
var _graze_clip := "idle"
var _wary_left := 0.0
var _back_left := 0.0
var _gored := false
var _lie := 0.0
var _use: Usable

func setup(beast_kind: String, heights: HeightMap, at: Vector2, seed_no: int, herd := "") -> void:
	kind = beast_kind
	herd_id = herd
	_k = Quarry.KINDS[kind]
	hm = heights
	rng.seed = seed_no
	home = at
	position = Vector3(at.x, hm.height(at.x, at.y), at.y)
	facing = rng.randf_range(-PI, PI)
	rotation.y = facing
	fighter.health = float(_k.health)
	fighter.health_max = fighter.health
	fighter.weapon_damage = float(_k.get("tusk", 0.0))
	fighter.timing_table = {Fighter.Blow.QUICK: [0.25, 0.2, 0.6]}
	if _k.has("look"):
		_look = CreatureModel.new()
		_model = _look
		add_child(_look)
		_look.setup(_k.look, rng)
	else:
		_model = (load(_k.model) as PackedScene).instantiate() as Node3D
		_model.rotation.y = PI          # the model faces +Z after export; the game's forward is -Z
		_model.scale = Vector3.ONE * float(_k.scale) * rng.randf_range(0.9, 1.06)
		add_child(_model)
	var found := _model.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		_player = found[0]
		for clip: String in ["idle", "walk", "run", "sniff"]:
			if _player.has_animation(clip):
				_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_play("idle", 1.0)
		_player.seek(rng.randf_range(0.0, 2.0))

func is_down() -> bool:
	return fighter.act == Fighter.Act.DOWN

func ground_pos() -> Vector2:
	return Vector2(position.x, position.z)

func forward() -> Vector2:
	return Vector2(-sin(facing), -cos(facing))

## How big a mark it makes for an arrow: [height, radius].
func body_size() -> Vector2:
	return _k.get("body", Vector2(1.5, 0.4) if kind == "deer" else Vector2(0.85, 0.35))

func _play(clip: String, rate: float, blend := BLEND) -> void:
	if _player == null or not _player.has_animation(clip):
		return
	if clip == _clip and is_equal_approx(_player.speed_scale, rate):
		return
	_player.play(clip, blend, rate)
	_clip = clip

func think(dt: float, hero: Node3D, sneaking: bool, quiet: float) -> void:
	fighter.update(dt)
	if is_down():
		_lie_down(dt)
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var to_hero := hp - ground_pos()
	var dist := to_hero.length()
	awareness = Quarry.notice(kind, awareness, dt, to_hero, sneaking, quiet)
	var hurt := fighter.health < fighter.health_max
	var spent := fighter.health < fighter.health_max * 0.3     # badly hurt: past charging
	if (awareness >= Awareness.SEEN or hurt) and not alerted:
		alerted = true
		_wary_left = 0.0 if hurt else WARY_TIME
		mind = Mind.WARY
	var move := Vector2.ZERO
	var want := 0.0
	var face_to := Vector2.INF
	match mind:
		Mind.GRAZE:
			_wander_t -= dt
			if _wander_t <= 0.0:
				_wander_t = rng.randf_range(5.0, 12.0)
				_wander = home + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(_k.get("roam", 14.0)) if rng.randf() < 0.45 else Vector2.INF
				_graze_clip = "sniff" if kind in ["boar", "badger", "otter"] and rng.randf() < 0.5 else "idle"
			if _wander != Vector2.INF and _wander.distance_to(ground_pos()) > 0.6:
				move = (_wander - ground_pos()).normalized()
				want = float(_k.walk)
		Mind.WARY:
			_wary_left -= dt
			face_to = to_hero
			if _wary_left <= 0.0:
				mind = Mind.CHARGE if Quarry.turns_on_you(kind, hurt, dist) else Mind.FLEE
		Mind.FLEE:
			move = Quarry.flee_dir(ground_pos(), hp)
			want = float(_k.run)
			if not spent and Quarry.turns_on_you(kind, hurt, dist):
				mind = Mind.CHARGE
			elif dist > float(_k.get("until", Quarry.FLEE_UNTIL)):
				# Far enough: settle here and graze again, slowly forgetting you.
				mind = Mind.GRAZE
				alerted = false
				awareness = 0.5
				home = ground_pos()
		Mind.CHARGE:
			face_to = to_hero
			if fighter.act == Fighter.Act.IDLE and dist < GORE_REACH + 0.6:
				fighter.start_blow(Fighter.Blow.QUICK)
				_gored = false
			if fighter.act in [Fighter.Act.IDLE, Fighter.Act.WINDUP, Fighter.Act.STRIKE]:
				move = to_hero.normalized()
				want = float(_k.run) if dist > 2.0 else 3.0
			if fighter.act == Fighter.Act.RECOVER:
				mind = Mind.BACK
				_back_left = rng.randf_range(1.5, 2.5)
			if dist > 30.0:
				mind = Mind.FLEE
		Mind.BACK:
			move = -to_hero.normalized()
			want = float(_k.walk) * 2.5
			face_to = to_hero
			_back_left -= dt
			if _back_left <= 0.0:
				# Hurt badly, it gives up and runs; otherwise it comes again.
				mind = Mind.FLEE if spent else Mind.CHARGE
	_speed = move_toward(_speed, want if move.length() > 0.05 else 0.0, dt * (14.0 if mind == Mind.FLEE else 6.0))
	var step := move.normalized() * _speed * dt if move.length() > 0.05 else Vector2.ZERO
	if (ground_pos() + step).distance_to(hp) < 0.9:
		step = Vector2.ZERO
	if kind != "otter" and step != Vector2.ZERO and Quarry.is_wet(ground_pos() + step * 8.0, 1.0) and not Quarry.is_wet(ground_pos(), 1.0):
		step = Vector2.ZERO if mind == Mind.GRAZE else step.rotated(PI * 0.5 if step.cross(to_hero) > 0.0 else -PI * 0.5)      # (it turns along the bank)
		_wander = Vector2.INF
	position.x += step.x
	position.z += step.y
	position.y = hm.height(position.x, position.z)
	var heading := facing
	if face_to != Vector2.INF and face_to.length() > 0.01 and (mind != Mind.BACK):
		heading = atan2(-face_to.x, -face_to.y)
	elif step.length() > 0.001:
		heading = atan2(-step.x, -step.y)
	facing = HeroMotion.turn_toward(facing, heading, 7.0, dt)
	rotation.y = facing
	var v := step.length() / maxf(dt, 0.001)
	if _look:
		_look.go(v, v > float(_k.walk) * 2.2, dt)
		_look.feed(1.0 if mind == Mind.GRAZE and v < 0.05 and _wander_t > 2.0 else 0.0, dt)
	if v > float(_k.walk) * 2.2:
		_play("run", clampf(v / float(_k.run), 0.6, 1.3))
	elif v > 0.2:
		_play("walk", clampf(v / float(_k.walk), 0.6, 1.6))
	else:
		_play(_graze_clip if mind == Mind.GRAZE else "idle", 1.0)

## True once per charge, when the tusks reach the hero.
func gore_ready(hero_pos: Vector2) -> bool:
	if fighter.act != Fighter.Act.STRIKE or _gored:
		return false
	if ground_pos().distance_to(hero_pos) < GORE_REACH:
		_gored = true
		return true
	return false

## The hero's arrow or blade reached it.
func react(r: Dictionary) -> void:
	alerted = true
	Sounds.play(Hearing.blow(r), global_position + Vector3.UP * 0.6)
	awareness = Awareness.SEEN
	if is_down() or not r.get("hit", false):
		return
	if Quarry.turns_on_you(kind, true, 0.0) and fighter.health >= fighter.health_max * 0.3:
		if mind != Mind.CHARGE and mind != Mind.BACK:
			mind = Mind.CHARGE
	elif mind in [Mind.GRAZE, Mind.WARY]:
		mind = Mind.FLEE

## Rolls onto its side over LIE_TIME, then holds still; E dresses it.
func _lie_down(dt: float) -> void:
	if mind != Mind.DOWN:
		mind = Mind.DOWN
		_lie = 0.0
		if _player:
			_player.pause()
		_use = Usable.new()
		_use.verb = "Dress"
		_use.label = "the " + String(_k.name)
		_use.reach = 2.6
		_use.position.y = 0.4
		_use.on_use = _dress
		add_child(_use)
	if _lie < 1.0:
		_lie = minf(1.0, _lie + dt / LIE_TIME)
		var k := _lie * _lie * (3.0 - 2.0 * _lie)
		_model.rotation.z = k * PI * 0.5
		_model.position.y = k * body_size().x * 0.18

func _dress(by: Node) -> void:
	# The hero crouches over the beast while dressing it (the crouched pose, held a moment).
	if by and "_body" in by and by._body is Person:
		var body: Person = by._body
		body.play_action("sneak_still", 1.0, 0.2)
		body._action_left = maxf(body._action_left, DRESS_TIME)
	var got := Quarry.gives(kind)
	dressed.emit(self, got)
	queue_free()
