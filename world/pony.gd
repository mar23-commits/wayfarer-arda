## A Bree pony (Ponies off the Tether): the CC0 rigged horse from Grab3D, made pony-sized. It
## stands tethered, follows whoever leads it a few steps behind (walking, or cantering to catch
## up), and stands at home once brought back. Its moves come with the model (idle, walk, canter),
## checked by eye for the legs: knees bend back, hocks forward, as a horse's do.
class_name Pony
extends Node3D

const MODEL := "res://assets/creatures/pony.glb"
const SIZE := 0.74          # the horse is about 1.6 m at the withers; a Bree pony about 1.2 m
const WALK := 1.6 * SIZE    # m/s the walk clip covers at speed 1 (scaled with the body)
const CANTER := 4.6 * SIZE
const FOLLOW := 2.6         # how far behind its leader it walks

enum State { TETHERED, LED, HOME }

var state := State.TETHERED
var leader: Node3D
var hm: HeightMap
var facing := 0.0
var tint := Color(1, 1, 1)
var speed := 0.0
var size := SIZE            # a full-grown horse is 1.0 (a black horse on the Road at dusk)
var _model: Node3D
var _ap: AnimationPlayer
var _clip := ""

func setup(heights: HeightMap, at: Vector2, face: float, colour := Color(1, 1, 1)) -> void:
	hm = heights
	tint = colour
	facing = face
	var p := Vector3(at.x, hm.height(at.x, at.y), at.y)
	if is_inside_tree():
		global_position = p
	else:
		position = p     # set up before it is added (as in the tests)
	rotation.y = facing
	_apply_tint()

func _apply_tint() -> void:
	if _model == null:
		return
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m:
				var c := m.duplicate() as BaseMaterial3D
				c.albedo_color = tint
				c.metallic = 0.0
				mi.set_surface_override_material(i, c)

func _ready() -> void:
	_model = (load(MODEL) as PackedScene).instantiate()
	_model.rotation.y = PI       # the model faces +Z after export; the game's forward is -Z
	_model.scale = Vector3.ONE * size
	add_child(_model)
	_model.find_children("*", "Skeleton3D", true, false)[0].add_child(TailCarriage.new())
	_apply_tint()
	var found := _model.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		_ap = found[0]
		for n in ["idle", "walk", "canter", "run"]:
			if _ap.has_animation(n):
				_ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_play("idle", 1.0)

func forward() -> Vector2:
	return Vector2(-sin(facing), -cos(facing))

func _physics_process(dt: float) -> void:
	var want := 0.0
	if state == State.LED and leader and is_instance_valid(leader):
		var to := Vector2(leader.global_position.x - global_position.x, leader.global_position.z - global_position.z)
		var d := to.length()
		if d > FOLLOW:
			want = clampf((d - FOLLOW) * 1.6, 0.0, CANTER * 1.1)
			facing = HeroMotion.turn_toward(facing, atan2(-to.x, -to.y), 4.0, dt)
		if d > 40.0:   # left far behind (a door, a fall): it catches up
			var back := Vector2(leader.global_position.x, leader.global_position.z) - to.normalized() * FOLLOW
			global_position = Vector3(back.x, hm.height(back.x, back.y), back.y)
	speed = move_toward(speed, want, dt * 3.0)
	var step := forward() * speed * dt
	var p := global_position + Vector3(step.x, 0, step.y)
	p.y = hm.height(p.x, p.z)
	global_position = p
	rotation.y = facing
	if speed < 0.15:
		_play("idle", 1.0)
	elif speed < CANTER * 0.6:
		_play("walk", clampf(speed / WALK, 0.5, 1.8))
	else:
		_play("canter", clampf(speed / CANTER, 0.7, 1.4))

func _play(clip: String, rate: float) -> void:
	if _ap == null or not _ap.has_animation(clip):
		return
	if clip != _clip:
		_ap.play(clip, 0.3)
		_clip = clip
	_ap.speed_scale = rate
