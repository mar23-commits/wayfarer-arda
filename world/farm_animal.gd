## One of the towns' and farms' animals: hens that peck and dart about, dogs and cats that doze, walk
## a few steps and look up as you pass, sheep and cows grazing in the pastures. It keeps to the free
## ground it was given (core/day_plan.gd): `home` and `reach`. Dogs and cats have bones and moves of
## their own; the others are still models whose necks the shader bends to feed.
class_name FarmAnimal
extends Node3D

## `size`: times the model's own; `tints`: coats; `moves`: what it does when it is not walking.
const KINDS := {
	"hen": {"model": "res://assets/creatures/hen.glb", "size": 1.0, "still": true, "neck": Vector2(0.24, 0.04), "neck_reach": 0.09, "most": 1.3, "drop": Vector2(0.05, 0.02), "walk": 0.55, "far": 45.0, "shy": 2.2,
		"tints": [Color(1, 1, 1), Color(0.75, 0.62, 0.55), Color(1.5, 1.45, 1.35), Color(0.45, 0.42, 0.42)]},
	"dog": {"model": "res://assets/creatures/dog.glb", "size": 1.0, "still": false, "walk": 0.9, "far": 70.0, "shy": 0.0, "moves": ["idle", "wag-tail", "idle", "eat"],
		"tints": [Color(0.9, 1.0, 1.0), Color(0.4, 0.47, 0.5), Color(1.5, 1.8, 1.7), Color(1.2, 1.3, 1.1)]},
	"cat": {"model": "res://assets/creatures/cat.glb", "size": 1.0, "still": false, "walk": 0.6, "far": 50.0, "shy": 1.6, "moves": ["sleep", "idle", "sleep", "idle"],
		"tints": [Color(1, 1, 1), Color(0.55, 0.52, 0.5), Color(1.25, 0.95, 0.7)]},
	"sheep": {"model": "res://assets/creatures/sheep.glb", "size": 1.0, "still": true, "neck": Vector2(0.68, 0.32), "neck_reach": 0.3, "most": 0.75, "drop": Vector2(0.3, 0.1), "walk": 0.0, "far": 110.0, "shy": 0.0,
		"tints": [Color(1, 1, 1), Color(0.93, 0.9, 0.84), Color(0.8, 0.74, 0.66)]},
	"cow": {"model": "res://assets/creatures/cow.glb", "size": 1.0, "still": true, "neck": Vector2(1.05, 0.62), "neck_reach": 0.5, "most": 0.7, "drop": Vector2(0.5, 0.15), "walk": 0.0, "far": 140.0, "shy": 0.0,
		"tints": [Color(0.5, 0.3, 0.17), Color(0.75, 0.6, 0.45), Color(0.35, 0.2, 0.12)]},
}
const TURN := 5.0

var kind := "hen"
var home := Vector2.ZERO
var reach := 2.0
var hm: HeightMap
var rng := RandomNumberGenerator.new()
var _k: Dictionary
var _model: Node3D
var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _to := Vector2.INF
var _wait := 0.0
var _feed := 0.0
var _feed_to := 0.0
var _face := 0.0
var _clock := 0.0

static var _materials := {}

func setup(kind_: String, seed_no: int) -> void:
	kind = kind_
	_k = KINDS[kind]
	rng.seed = seed_no
	_model = (load(_k.model) as PackedScene).instantiate() as Node3D
	_model.rotation.y = PI      # the models face +Z; the game's forward is -Z
	_model.scale = Vector3.ONE * float(_k.size) * rng.randf_range(0.9, 1.08)
	add_child(_model)
	var coat := rng.randi() % (_k.tints as Array).size()
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		_mesh = mi
		mi.visibility_range_end = _k.far
		mi.set_surface_override_material(0, _material(mi, coat))
	var found := _model.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		_player = found[0]
		for clip in _player.get_animation_list():
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_rest()
		_player.seek(rng.randf_range(0.0, 2.0))
	_wait = rng.randf_range(0.5, 6.0)

## The coat: one material for each kind and colour, shared by all who have it.
func _material(mi: MeshInstance3D, coat: int) -> Material:
	var key := [kind, coat]
	if not _materials.has(key):
		var own := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var c: Color = _k.tints[coat]
		if _k.still:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/farm_animal.gdshader")
			m.set_shader_parameter("albedo_tex", own.albedo_texture)
			m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
			m.set_shader_parameter("neck", _k.neck)
			m.set_shader_parameter("reach", _k.neck_reach)
			m.set_shader_parameter("most", _k.most)
			m.set_shader_parameter("drop", _k.drop)
			_materials[key] = m
		else:
			var m := own.duplicate() as BaseMaterial3D
			m.albedo_color = c
			m.metallic = 0.0
			_materials[key] = m
	return _materials[key]

func stand_at(at: Vector2, facing: float, heights: HeightMap) -> void:
	hm = heights
	home = at
	_face = facing
	rotation.y = facing
	position = Vector3(at.x, hm.height(at.x, at.y), at.y)

func here() -> Vector2:
	return Vector2(position.x, position.z)

func _rest() -> void:
	if _player:
		var moves: Array = _k.moves
		_player.play(moves[rng.randi() % moves.size()], 0.4)

## For tools/creature_shot.gd: held in a move.
func pose(clip: String, at: float, feed: float) -> void:
	if _player and _player.has_animation(clip):
		_player.play(clip)
		_player.seek(at, true)
		_player.pause()
	elif _mesh and _k.still:
		_mesh.set_instance_shader_parameter("feed", feed)

func live(dt: float, hero: Vector2) -> void:
	_clock += dt
	var at := here()
	var walk := float(_k.walk)
	var scared: bool = float(_k.shy) > 0.0 and hero.distance_to(at) < float(_k.shy)
	if scared and _to == Vector2.INF:      # off to the far side of its ground
		_to = home + (home - hero).normalized().rotated(rng.randf_range(-0.7, 0.7)) * reach * 0.9
	if _to != Vector2.INF:
		var way := _to - at
		var go := walk * (3.0 if scared or kind == "hen" and hero.distance_to(at) < 4.0 else 1.0)
		if way.length() < go * dt + 0.05:
			_to = Vector2.INF
			_wait = rng.randf_range(2.0, 7.0) * (1.0 if kind == "hen" else 4.0)
			_rest()
		else:
			_face = atan2(-way.x, -way.y)
			var turned := absf(wrapf(_face - rotation.y, -PI, PI))
			at += way.normalized() * go * dt * clampf(1.4 - turned, 0.0, 1.0)
			position = Vector3(at.x, hm.height(at.x, at.y), at.y)
			if _player and _player.current_animation != "walk":
				_player.play("walk", 0.3)
			_feed_to = 0.0
			if kind == "hen":       # its head goes back and forth as it steps, and it rocks
				_model.rotation.z = sin(_clock * 16.0) * 0.05
				_feed = 0.12 + 0.12 * sin(_clock * 16.0)
	else:
		_wait -= dt
		if _wait <= 0.0:
			if walk > 0.0 and rng.randf() < 0.6:
				_to = home + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf())
			else:
				_wait = rng.randf_range(3.0, 11.0)
				_feed_to = 1.0 if rng.randf() < 0.7 else 0.0
				_rest()
				if walk == 0.0:
					_face += rng.randf_range(-0.25, 0.25)
	if _k.still:
		var want := _feed_to
		if kind == "hen" and _to == Vector2.INF and _feed_to > 0.0:      # pecks: quickly down, and up to look
			want = 1.0 if fposmod(_clock * 1.3, 1.0) < 0.45 else 0.15
		_feed = move_toward(_feed, want, dt * (6.0 if kind == "hen" else 0.7))
		_mesh.set_instance_shader_parameter("feed", _feed)
	rotation.y = lerp_angle(rotation.y, _face, minf(1.0, dt * (TURN if walk > 0.0 else 0.5)))
