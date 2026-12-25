## A wolf of a pack (spec section 9: beasts crouch and spring). The pack rings the hero, walking
## round low; one wolf at a time crouches (the tell), springs and bites, then backs off to the
## ring. A dodge or a timed block beats the spring. Hurt wolves give up and run, and the whole
## pack runs once half of it is beaten. Rules in core/wolf_pack.gd and core/fighter.gd.
class_name Wolf
extends Node3D

enum Mind { IDLE, HUNT, RING, LUNGE, BACK, FLEE, DOWN }

const BLEND := 0.2

var fighter := WolfPack.make_fighter()
var hm: HeightMap
var id := 0
var index := 0                  # place in the pack's ring
var mind := Mind.IDLE
var home := Vector3.ZERO
var facing := 0.0
var alerted := false
var awareness := 0.0            # 0..1, core/awareness.gd (wolves go by scent: no field of view)
var rng := RandomNumberGenerator.new()
var _player: AnimationPlayer
var _clip := ""
var _action := ""
var _speed := 0.0
var _back_left := 0.0
var _wander := Vector2.ZERO
var _wander_t := 0.0
var _leap_dir := Vector2.ZERO
var _was := Fighter.Act.IDLE
var _fear_left := 0.0
var _fear_from := Vector3.ZERO

## Fire or a cry: the wolf runs from `from` for a while, then comes back to the hunt.
func scare(from: Vector3, secs: float) -> void:
	_fear_left = maxf(_fear_left, secs)
	_fear_from = from

func setup(model: String, heights: HeightMap, at: Vector3, wolf_id: int, ring_index: int, fur: Color) -> void:
	hm = heights
	id = wolf_id
	index = ring_index
	rng.seed = 9100 + wolf_id
	home = at
	position = at
	var m := (load(model) as PackedScene).instantiate() as Node3D
	m.rotation.y = PI          # the model faces +Z after export; the game's forward is -Z
	m.scale = Vector3.ONE * rng.randf_range(0.92, 1.06)
	add_child(m)
	WolfLook.apply(m, fur)
	var found := m.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		_player = found[0]
		for clip: String in ["idle", "walk", "stalk", "trot", "gallop", "crouch"]:
			if _player.has_animation(clip):
				_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_play("idle", 1.0)
		_player.seek(rng.randf_range(0.0, 5.0))

## A warg of the wilds: bigger than any wolf, darker, and far harder to bring down.
const WARG_SIZE := 1.42
var warg := false
signal fell
func make_warg() -> void:
	warg = true
	scale = Vector3.ONE * WARG_SIZE
	fighter.health_max = 88.0
	fighter.health = fighter.health_max
	fighter.weapon_damage = 13.0
	fighter.reach *= 1.12

func is_down() -> bool:
	return fighter.act == Fighter.Act.DOWN

## Those it came with: when enough of these are beaten the rest lose heart (empty: the whole pack).
var kin: Array = []
var ran_off := false          # fled, and well away
const AWAY := 45.0
## Out of the fight for good: down, or run off. (A rush is over when every wolf of it is.)
func is_beaten() -> bool:
	return is_down() or ran_off

func ground_pos() -> Vector2:
	return Vector2(position.x, position.z)

func forward() -> Vector2:
	return Vector2(-sin(facing), -cos(facing))

func _play(clip: String, rate: float, blend := BLEND) -> void:
	if _player == null or not _player.has_animation(clip):
		return
	_player.play(clip, blend, rate)
	_clip = clip

func _act(clip: String, rate := 1.0) -> void:
	_action = clip
	_clip = ""
	_play(clip, rate, 0.1)

func think(dt: float, hero: Node3D, hero_fighter: Fighter, sneaking: bool, turns: FightTurns, pack: Array, time: float) -> void:
	fighter.update(dt)
	if _was in [Fighter.Act.RECOVER, Fighter.Act.STAGGER] and fighter.act == Fighter.Act.IDLE and mind != Mind.FLEE:
		# After a spring (or a knock) the wolf backs off to the ring and gives the turn away.
		mind = Mind.BACK
		_back_left = 1.0
		_action = ""
	_was = fighter.act
	if is_down():
		if mind != Mind.DOWN:
			mind = Mind.DOWN
			turns.release(id)
			_act("fall")
			fell.emit()
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var to_hero := hp - ground_pos()
	var dist := to_hero.length()
	if not alerted:
		awareness = Awareness.step(awareness, dt, to_hero, forward(), sneaking, true, hero.quiet(true) if hero.has_method("quiet") else 1.0)
		if awareness >= Awareness.SEEN or fighter.health < fighter.health_max:
			alerted = true
			awareness = Awareness.SEEN
	var fighters: Array = []
	for w: Variant in (pack if kin.is_empty() else kin):
		if is_instance_valid(w):
			fighters.append(w.fighter)
	if mind != Mind.FLEE and (WolfPack.should_flee(fighter) or WolfPack.pack_breaks(fighters)):
		mind = Mind.FLEE
		turns.release(id)
	var move := Vector2.ZERO
	var want := 0.0
	var stalking := false
	var face_hero := false
	match fighter.act:
		Fighter.Act.WINDUP:
			_act_once("crouch")
			face_hero = true
		Fighter.Act.STRIKE:
			_act_once("lunge", 1.0)
			# The spring: carried forward fast, straight at where the hero was.
			move = _leap_dir
			want = WolfPack.LEAP_SPEED
			_speed = want
		Fighter.Act.RECOVER:
			move = Vector2.ZERO
			_speed = 0.0
		Fighter.Act.STAGGER:
			_act_once("hurt")
			move = -to_hero.normalized()
			_speed = 2.0
			want = 2.0
		_:
			if _action != "" and not _player.is_playing():
				_action = ""
			if _action in ["crouch", "lunge"]:
				_action = ""
	var busy := fighter.act != Fighter.Act.IDLE
	_fear_left -= dt
	if not busy and _fear_left > 0.0:
		var away := ground_pos() - Vector2(_fear_from.x, _fear_from.z)
		move = away.normalized() if away.length() > 0.01 else -to_hero.normalized()
		want = WolfPack.RUN_SPEED
		turns.release(id)
		mind = Mind.BACK
		_back_left = 0.5
	elif not busy:
		if mind == Mind.FLEE:
			move = -to_hero.normalized() if dist < 80.0 else Vector2.ZERO
			want = WolfPack.RUN_SPEED
			ran_off = ran_off or dist > AWAY
			if dist > 80.0:
				visible = false
		elif alerted and hero_fighter.act != Fighter.Act.DOWN:
			face_hero = dist < WolfPack.RING * 1.6
			if mind == Mind.BACK:
				_back_left -= dt
				move = -to_hero.normalized()
				want = 2.6
				if _back_left <= 0.0 or dist > WolfPack.RING:
					mind = Mind.RING
					turns.release(id)
			elif dist > WolfPack.RING * 1.8:
				mind = Mind.HUNT
				move = to_hero.normalized()
				want = WolfPack.RUN_SPEED
			else:
				var lunging := turns.request(id)
				mind = Mind.LUNGE if lunging else Mind.RING
				if lunging:
					if dist > WolfPack.LUNGE_FROM:
						move = to_hero.normalized()
						want = 2.2
						stalking = true
					elif fighter.start_blow(Fighter.Blow.QUICK):
						_leap_dir = to_hero.normalized()
						Sounds.play("growl", global_position + Vector3.UP * 0.6)
				else:
					var spot := WolfPack.ring_point(hp, index, pack.size(), time)
					var to_spot := spot - ground_pos()
					move = to_spot.normalized() if to_spot.length() > 0.4 else Vector2.ZERO
					want = clampf(to_spot.length() * 1.2, 0.0, 3.0)
					stalking = true
		else:
			mind = Mind.IDLE
			turns.release(id)
			_wander_t -= dt
			if _wander_t <= 0.0:
				_wander_t = rng.randf_range(4.0, 9.0)
				_wander = Vector2(home.x, home.z) + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)) if rng.randf() < 0.5 else Vector2.INF
			if _wander != Vector2.INF and _wander.distance_to(ground_pos()) > 0.5:
				move = (_wander - ground_pos()).normalized()
				want = 1.1
	# Keep apart from the rest of the pack.
	for o: Wolf in pack:
		if o == self or o.is_down() or not o.visible:
			continue
		var away := ground_pos() - o.ground_pos()
		if away.length() < 1.4 and away.length() > 0.01:
			move += away.normalized() * (1.4 - away.length()) * 1.5
	if fighter.act != Fighter.Act.STRIKE:
		_speed = move_toward(_speed, want if move.length() > 0.05 else 0.0, dt * 6.0)
	var step := move.normalized() * _speed * dt if move.length() > 0.05 else Vector2.ZERO
	# A spring stops at the hero; otherwise never walk into him.
	var limit := 0.7 if fighter.act == Fighter.Act.STRIKE else 1.2
	step = Crowd.halt(ground_pos(), step, hp, limit)
	step = Waters.wade(ground_pos(), step, hm, 0.6)
	position.x += step.x
	position.z += step.y
	var ground := hm.height(position.x, position.z)
	position.y = ground
	var heading := facing
	if face_hero:
		heading = atan2(-to_hero.x, -to_hero.y)
	elif step.length() > 0.001:
		heading = atan2(-step.x, -step.y)
	facing = HeroMotion.turn_toward(facing, heading, 6.0, dt)
	rotation.y = facing
	if not busy and _action == "":
		var g := WolfPack.gait_for(step.length() / maxf(dt, 0.001), stalking)
		_play(g[0], g[1])

## True once per spring, when the bite reaches the hero: close in mid-leap, or still within
## reach as the leap ends.
var _bit := false
func bite_ready(hero_pos: Vector2) -> bool:
	if fighter.act != Fighter.Act.STRIKE:
		_bit = false
		return false
	if _bit:
		return false
	var d := ground_pos().distance_to(hero_pos)
	var ending: bool = fighter.t >= float(fighter.timing(Fighter.Blow.QUICK)[1]) - 0.04
	if d < 1.5 or (ending and d < WolfPack.LUNGE_REACH):
		_bit = true
		return true
	return false

func _act_once(clip: String, rate := 1.0) -> void:
	if _action != clip:
		_act(clip, rate)

## What happens when the hero's blow reaches this wolf.
func react(r: Dictionary) -> void:
	alerted = true
	Sounds.play(Hearing.blow(r), global_position + Vector3.UP * 0.6)
	if r.hit:
		Sounds.play("yelp", global_position + Vector3.UP * 0.6)
	if is_down() or not r.hit:
		return
	fighter.stagger()
	_act("hurt")

func stagger() -> void:
	fighter.stagger()
	_act("hurt")
	mind = Mind.BACK
	_back_left = 1.2
