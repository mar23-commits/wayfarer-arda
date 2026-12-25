## The body of an animal: its model, its coat, and how it moves. Some have bones and moves of their own
## (dogs, cats, badgers, otters); the rest are still models, whose legs the shader swings as they go
## and whose necks it bends to feed (shaders/farm_animal.gdshader). Hares, squirrels and small birds hop.
class_name CreatureModel
extends Node3D

## neck: its root, up and forward (metres); neck_reach, most, drop: how it bends to feed. legs: the hip's
## height, the front and the back legs' place, how far they swing (radians). hop: a hop's length and height.
const SHAPES := {
	"hen": {"neck": Vector2(0.24, 0.04), "neck_reach": 0.09, "most": 1.3, "drop": Vector2(0.05, 0.02), "far": 45.0,
		"tints": [Color(1, 1, 1), Color(0.75, 0.62, 0.55), Color(1.5, 1.45, 1.35), Color(0.45, 0.42, 0.42)]},
	"sheep": {"neck": Vector2(0.68, 0.32), "neck_reach": 0.3, "most": 0.75, "drop": Vector2(0.3, 0.1), "legs": Vector4(0.36, 0.17, -0.42, 0.4), "far": 110.0,
		"tints": [Color(1, 1, 1), Color(0.93, 0.9, 0.84), Color(0.8, 0.74, 0.66)]},
	"cow": {"neck": Vector2(1.05, 0.62), "neck_reach": 0.5, "most": 0.7, "drop": Vector2(0.5, 0.15), "legs": Vector4(0.66, 0.42, -0.74, 0.34), "far": 140.0,
		"tints": [Color(0.5, 0.3, 0.17), Color(0.75, 0.6, 0.45), Color(0.35, 0.2, 0.12)]},
	"pig": {"neck": Vector2(0.45, 0.3), "neck_reach": 0.25, "most": 0.45, "drop": Vector2(0.12, 0.05), "legs": Vector4(0.3, 0.15, -0.49, 0.42), "far": 80.0,
		"tints": [Color(1, 0.94, 0.88), Color(0.82, 0.62, 0.5), Color(0.5, 0.42, 0.38)]},
	"goat": {"neck": Vector2(0.62, 0.22), "neck_reach": 0.2, "most": 0.9, "drop": Vector2(0.2, 0.08), "legs": Vector4(0.4, 0.2, -0.32, 0.5), "far": 130.0,
		"tints": [Color(1, 1, 1), Color(0.8, 0.68, 0.55), Color(0.62, 0.56, 0.5)]},
	"donkey": {"neck": Vector2(0.95, 0.3), "neck_reach": 0.35, "most": 0.85, "drop": Vector2(0.35, 0.12), "legs": Vector4(0.62, 0.18, -0.46, 0.4), "far": 130.0,
		"tints": [Color(1, 1, 1), Color(0.75, 0.62, 0.52), Color(0.6, 0.58, 0.56)]},
	"duck": {"neck": Vector2(0.2, 0.1), "neck_reach": 0.06, "most": 1.1, "drop": Vector2(0.03, 0.02), "waddle": true, "far": 60.0,
		"tints": [Color(1, 1, 1), Color(0.75, 0.6, 0.48)]},
	"swan": {"neck": Vector2(0.5, 0.25), "neck_reach": 0.15, "most": 0.7, "drop": Vector2(0.2, 0.06), "far": 150.0, "tints": [Color(1, 1, 1)]},
	"crow": {"neck": Vector2(0.24, 0.05), "neck_reach": 0.1, "most": 1.0, "drop": Vector2(0.06, 0.03), "hop": Vector2(0.35, 0.08), "far": 80.0,
		"tints": [Color(0.75, 0.72, 0.62)]},
	"robin": {"neck": Vector2(0.08, 0.02), "neck_reach": 0.03, "most": 0.9, "drop": Vector2(0.02, 0.01), "hop": Vector2(0.14, 0.03), "far": 40.0,
		"tints": [Color(1, 1, 1)]},
	"fox": {"neck": Vector2(0.36, 0.18), "neck_reach": 0.12, "most": 0.7, "drop": Vector2(0.08, 0.04), "legs": Vector4(0.25, 0.15, -0.13, 0.62), "far": 110.0,
		"tints": [Color(0.92, 0.86, 0.8), Color(0.78, 0.7, 0.64)]},
	"hare": {"neck": Vector2(0.19, 0.06), "neck_reach": 0.07, "most": 0.6, "drop": Vector2(0.03, 0.01), "hop": Vector2(0.75, 0.16), "far": 80.0,
		"tints": [Color(1, 1, 1), Color(0.82, 0.74, 0.64), Color(0.72, 0.7, 0.68)]},
	"squirrel": {"neck": Vector2(0.14, 0.05), "neck_reach": 0.04, "most": 0.4, "drop": Vector2(0.01, 0.0), "hop": Vector2(0.4, 0.1), "far": 60.0,
		"tints": [Color(0.95, 0.85, 0.8), Color(0.7, 0.62, 0.58)]},
	"hedgehog": {"neck": Vector2(0.08, 0.06), "neck_reach": 0.03, "most": 0.2, "drop": Vector2(0.0, 0.0), "legs": Vector4(0.045, 0.046, -0.068, 0.5), "far": 40.0,
		"tints": [Color(0.8, 0.74, 0.68)]},
	"owl": {"neck": Vector2(0.3, 0.02), "neck_reach": 0.05, "most": 0.0, "drop": Vector2(0.0, 0.0), "far": 80.0, "tints": [Color(0.95, 0.9, 0.85)]},
	"dog": {"moves": true, "far": 70.0, "tints": [Color(0.9, 1.0, 1.0), Color(0.4, 0.47, 0.5), Color(1.5, 1.8, 1.7), Color(1.2, 1.3, 1.1)]},
	"cat": {"moves": true, "far": 50.0, "tints": [Color(1, 1, 1), Color(0.55, 0.52, 0.5), Color(1.25, 0.95, 0.7)]},
	"badger": {"moves": true, "far": 90.0, "tints": [Color(1, 1, 1)]},
	"otter": {"moves": true, "far": 90.0, "tints": [Color(1, 1, 1), Color(0.8, 0.76, 0.74)]},
}

var kind := ""
var player: AnimationPlayer
var _k: Dictionary
var _mesh: MeshInstance3D
var _model: Node3D
var _phase := 0.0
var _swing := 0.0
var _feed := 0.0
static var _materials := {}

func setup(kind_: String, rng: RandomNumberGenerator, size := 1.0) -> void:
	kind = kind_
	_k = SHAPES[kind]
	_model = (load("res://assets/creatures/%s.glb" % kind) as PackedScene).instantiate() as Node3D
	_model.rotation.y = PI      # the models face +Z; the game's forward is -Z
	_model.scale = Vector3.ONE * size * rng.randf_range(0.9, 1.08)
	add_child(_model)
	var coat := rng.randi() % (_k.tints as Array).size()
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		_mesh = mi
		mi.visibility_range_end = _k.far
		mi.set_surface_override_material(0, _material(mi, coat))
	var found := _model.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		player = found[0]
		for clip in player.get_animation_list():
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

## The coat: one material for each kind and colour, shared by all who have it.
func _material(mi: MeshInstance3D, coat: int) -> Material:
	var key := [kind, coat]
	if not _materials.has(key):
		var own := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var c: Color = _k.tints[coat]
		if _k.has("moves"):
			var m := own.duplicate() as BaseMaterial3D
			m.albedo_color = c
			m.metallic = 0.0
			_materials[key] = m
		else:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/farm_animal.gdshader")
			m.set_shader_parameter("albedo_tex", own.albedo_texture)
			m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
			m.set_shader_parameter("neck", _k.neck)
			m.set_shader_parameter("reach", _k.neck_reach)
			m.set_shader_parameter("most", _k.most)
			m.set_shader_parameter("drop", _k.drop)
			m.set_shader_parameter("legs", _k.get("legs", Vector4.ZERO))
			if _k.has("legs"):
				m.set_shader_parameter("between", _between(mi.mesh, _k.legs))
			_materials[key] = m
	return _materials[key]

## The x midway between its front feet, and between its back feet (some stand a little askew).
static func _between(mesh: Mesh, legs: Vector4) -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y < legs.x * 0.3:
			var i := 0 if v.z > (legs.y + legs.z) * 0.5 else 1
			lo[i] = minf(lo[i], v.x)
			hi[i] = maxf(hi[i], v.x)
	return (lo + hi) * 0.5

func can_walk() -> bool:
	return _k.has("moves") or _k.has("legs") or _k.has("hop") or kind in ["hen", "duck"]

func play(clip: String, blend := 0.3, rate := 1.0) -> void:
	if player and player.has_animation(clip) and (player.current_animation != clip or not is_equal_approx(player.speed_scale, rate)):
		player.play(clip, blend)
		player.speed_scale = rate

## Its going, `speed` metres a second; at a run the legs reach out in pairs, front and back.
func go(speed: float, running: bool, dt: float) -> void:
	if _k.has("moves"):
		return
	var k: float = _model.scale.x
	if _k.has("legs"):
		var legs: Vector4 = _k.legs
		var most := legs.w * (1.5 if running else 1.0)
		_swing = move_toward(_swing, clampf(speed / 0.4, 0.0, 1.0), dt * 5.0)
		# A foot covers four times hip x sine of the swing in one turn of the gait, so it does not slide.
		_phase = fposmod(_phase + speed * dt / maxf(4.0 * legs.x * k * sin(most), 0.02) * TAU, TAU)
		_mesh.set_instance_shader_parameter("gait", Vector3(_phase, _swing * most, 1.0 if running else 0.0))
		_model.position.y = absf(sin(_phase)) * legs.x * (0.18 if running else 0.03) * _swing
	elif _k.has("hop"):
		var hop: Vector2 = _k.hop * k
		if speed > 0.05:
			_phase = fposmod(_phase + speed * dt / (hop.x * (1.6 if running else 1.0)) * PI, PI)
		else:      # (it comes down before it rests)
			_phase = minf(PI, _phase + dt * 9.0) if _phase > 0.0 else 0.0
			if _phase >= PI:
				_phase = 0.0
		var up := sin(_phase)
		_model.position.y = up * hop.y * (1.4 if running else 1.0)
		_model.rotation.x = -cos(_phase) * 0.3 * up if speed > 0.05 else 0.0
		_swing = move_toward(_swing, 1.0 if speed > 0.05 and kind in ["hare", "squirrel"] else 0.0, dt * 6.0)
		_model.scale = Vector3(k, k * lerpf(1.0, 0.8, _swing), k * lerpf(1.0, 1.0 + 0.3 * up, _swing))
	elif speed > 0.05:      # hens and ducks rock as they step, and a hen's head goes back and forth
		_phase += speed * dt * (29.0 if kind == "hen" else 22.0)
		_model.rotation.z = sin(_phase) * (0.05 if kind == "hen" else 0.12)
		if kind == "hen":
			feed_at(0.12 + 0.12 * sin(_phase))

## Head down to feed: 0 is up, 1 is down.
func feed(want: float, dt: float) -> void:
	feed_at(move_toward(_feed, want, dt * (6.0 if kind in ["hen", "crow", "robin", "duck"] else 0.7)))

func feed_at(v: float) -> void:
	_feed = v
	if _mesh and not _k.has("moves"):
		_mesh.set_instance_shader_parameter("feed", v)
