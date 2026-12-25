## One of the towns' and farms' animals: hens that peck and dart about, dogs and cats that doze, walk
## a few steps and look up as you pass, pigs, donkeys and goats, sheep and cows grazing in the pastures,
## ducks on the water, crows and robins on the ground. It keeps to the free ground it was given
## (core/day_plan.gd, core/bird_life.gd): `home` and `reach`. Its body is a CreatureModel.
class_name FarmAnimal
extends Node3D

## `walk`: metres a second; `shy`: how near you may come before it moves off; `rest`: how long it stands
## between walks, times a hen's; `moves`: what those with bones do when they are not walking; `hours`:
## when it is out and about (all day and night without them).
const KINDS := {
	"hen": {"walk": 0.55, "shy": 2.2, "rest": 1.0, "hours": Vector2(6.0, 18.5)},
	"dog": {"walk": 0.9, "shy": 0.0, "rest": 4.0, "moves": ["idle", "wag-tail", "idle", "eat"]},
	"cat": {"walk": 0.6, "shy": 1.6, "rest": 4.0, "moves": ["sleep", "idle", "sleep", "idle"]},
	"sheep": {"walk": 0.45, "shy": 2.5, "rest": 5.0},
	"cow": {"walk": 0.5, "shy": 0.0, "rest": 7.0},
	"pig": {"walk": 0.5, "shy": 0.0, "rest": 2.5},
	"goat": {"walk": 0.6, "shy": 1.8, "rest": 3.0},
	"donkey": {"walk": 0.5, "shy": 0.0, "rest": 8.0},
	"duck": {"walk": 0.4, "shy": 3.0, "rest": 1.5},
	"swan": {"walk": 0.4, "shy": 2.5, "rest": 2.0},
	"crow": {"walk": 0.5, "shy": 0.0, "rest": 1.2},
	"robin": {"walk": 0.5, "shy": 0.0, "rest": 0.6},
	"hedgehog": {"walk": 0.12, "shy": 0.0, "rest": 0.8, "hours": Vector2(20.0, 5.5)},
}
const TURN := 5.0

var kind := "hen"
var home := Vector2.ZERO
var reach := 2.0
var afloat := NAN      # the water's level, for one that swims
var hm: HeightMap
var rng := RandomNumberGenerator.new()
var body: CreatureModel
var _k: Dictionary
var _to := Vector2.INF
var _wait := 0.0
var _feed_to := 0.0
var _face := 0.0
var _clock := 0.0

## Whether one of this kind is out at an hour.
static func is_out(kind_: String, hour: float) -> bool:
	var h: Vector2 = KINDS[kind_].get("hours", Vector2(0.0, 24.0))
	return hour >= h.x and hour < h.y if h.x < h.y else hour >= h.x or hour < h.y

func setup(kind_: String, seed_no: int) -> void:
	kind = kind_
	_k = KINDS[kind]
	rng.seed = seed_no
	body = CreatureModel.new()
	add_child(body)
	body.setup(kind, rng)
	_rest()
	if body.player:
		body.player.seek(rng.randf_range(0.0, 2.0))
	_wait = rng.randf_range(0.5, 6.0)

func stand_at(at: Vector2, facing: float, heights: HeightMap) -> void:
	hm = heights
	home = at
	_face = facing
	rotation.y = facing
	_stand(at)

func _stand(at: Vector2) -> void:
	# (a swimmer sits in the water to its breast)
	var y := hm.height(at.x, at.y) if is_nan(afloat) else afloat - (0.3 if kind == "swan" else 0.12) + sin(_clock * 1.3 + home.x) * 0.012
	position = Vector3(at.x, y, at.y)

func here() -> Vector2:
	return Vector2(position.x, position.z)

func _rest() -> void:
	if _k.has("moves"):
		body.play(_k.moves[rng.randi() % (_k.moves as Array).size()], 0.4)

## For tools/creature_shot.gd: held in a move, or in the midst of a step.
func pose(clip: String, at: float, feed: float) -> void:
	if body.player and body.player.has_animation(clip):
		body.player.play(clip)
		body.player.seek(at, true)
		body.player.pause()
	elif clip in ["walk", "run"]:
		for i in 30:
			body.go(1.0, clip == "run", 0.01 * at)
			body.go(0.4, clip == "run", 0.2 if i < 3 else 0.0)
	else:
		body.feed_at(feed)

func live(dt: float, hero: Vector2) -> void:
	_clock += dt
	var at := here()
	var walk := float(_k.walk) if reach > 0.0 and body.can_walk() or not is_nan(afloat) else 0.0
	var scared: bool = walk > 0.0 and float(_k.shy) > 0.0 and hero.distance_to(at) < float(_k.shy)
	if scared and _to == Vector2.INF:      # off to the far side of its ground
		_to = home + (home - hero).normalized().rotated(rng.randf_range(-0.7, 0.7)) * reach * 0.9
	var speed := 0.0
	if _to != Vector2.INF:
		var way := _to - at
		speed = walk * (3.0 if scared or kind == "hen" and hero.distance_to(at) < 4.0 else 1.0)
		if way.length() < speed * dt + 0.05:
			_to = Vector2.INF
			_wait = rng.randf_range(2.0, 7.0) * float(_k.rest)
			speed = 0.0
			_rest()
		else:
			_face = atan2(-way.x, -way.y)
			var turned := absf(wrapf(_face - rotation.y, -PI, PI))
			speed *= clampf(1.4 - turned, 0.0, 1.0)
			at += way.normalized() * speed * dt
			_stand(at)
			body.play("walk", 0.3)
			_feed_to = 0.0
	else:
		_wait -= dt
		if not is_nan(afloat):
			_stand(at)
		if _wait <= 0.0:
			if walk > 0.0 and rng.randf() < 0.6:
				_to = home + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf())
			else:
				_wait = rng.randf_range(3.0, 11.0)
				_feed_to = 1.0 if rng.randf() < 0.7 else 0.0
				_rest()
				if walk == 0.0:
					_face += rng.randf_range(-0.25, 0.25)
	body.go(speed if is_nan(afloat) else 0.0, false, dt)
	if kind != "hen" or _to == Vector2.INF:
		var want := _feed_to
		if kind in ["hen", "crow", "robin"] and _feed_to > 0.0:      # pecks: quickly down, and up to look
			want = 1.0 if fposmod(_clock * 1.3, 1.0) < 0.45 else 0.15
		body.feed(want, dt)
	rotation.y = lerp_angle(rotation.y, _face, minf(1.0, dt * (TURN if walk > 0.0 and kind != "cow" else 0.8)))
