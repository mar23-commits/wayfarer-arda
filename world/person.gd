## A realistic person: a MakeHuman model (tools/people/make_person.py) playing motion-capture
## clips. Same animate() call as the old stand-in body, so the hero and townsfolk share it.
class_name Person
extends Node3D

const BLEND := 0.22   # seconds to cross-fade between clips

@export var model_path := "res://assets/people/hero.glb"
## Garment colours, multiplied over the fabric textures.
@export var tints := {
	"tunic": Color(0.5, 0.5, 0.33),       # linen dyed a dull green
	"breeches": Color(0.55, 0.47, 0.38),  # brown wool
	"boots": Color(0.9, 0.85, 0.8),
	"belt": Color(0.75, 0.68, 0.6),
}

var speeds := {}           # clip -> natural speed in m/s, from the .anim.json beside the model
var choice := "idle"
var _player: AnimationPlayer
var _air := 0.0
var _skel: Skeleton3D
var _hider: HeadHider
var _head := -1
## In first person the head is hidden and the camera goes to eye_point().
var first_person := false:
	set(v):
		first_person = v
		if _hider:
			_hider.active = v

## Eyes in front of and above the head joint (MakeHuman proportions, metres).
const EYE_UP := 0.085
const EYE_FORWARD := 0.11
const NECK_BEND := 0.2

func _ready() -> void:
	var scene := load(model_path) as PackedScene
	var model := scene.instantiate() as Node3D
	# MakeHuman faces +Z after export; the game's forward is -Z.
	model.rotation.y = PI
	add_child(model)
	var unknown := PersonLook.apply(model, tints)
	if not unknown.is_empty():
		push_warning("Person %s: no material rule for %s" % [model_path, unknown])
	speeds = read_speeds(model_path)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		_skel = sks[0]
		_head = _skel.find_bone("Head")
		_hider = HeadHider.new()
		_hider.active = first_person
		_skel.add_child(_hider)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return
	_player = found[0]
	for clip: String in speeds:
		var key := _anim_key(clip)
		if key != "":
			var a := _player.get_animation(key)
			a.loop_mode = Animation.LOOP_NONE if clip == "jump" else Animation.LOOP_LINEAR
	_play("idle", 0.0, 1.0)

## Where the eyes are, relative to this person's parent (the hero body), after this frame's
## animation. `pitch` is the look angle (radians, negative is down).
## Falls back to a standing eye height before the model has loaded.
func eye_point_local(pitch := 0.0) -> Vector3:
	if _skel == null or _head < 0:
		return Vector3(0, 1.66, 0)
	# Skeleton to this node, through the model's own nodes (works before it is in the tree too).
	var chain := Transform3D()
	var n: Node = _skel
	while n != null and n != self:
		if n is Node3D:
			chain = (n as Node3D).transform * chain
		n = n.get_parent()
	var local := transform * chain * _skel.get_bone_global_pose(_head).origin
	var fwd := (transform.basis * Vector3(0, 0, -1)).normalized()
	# Looking down bends the neck: the eyes move forward and a little down, past the chest,
	# so you can see your own belly, legs and feet.
	var down := maxf(0.0, -sin(pitch))
	return local + Vector3(0, EYE_UP - 0.06 * down, 0) + fwd * (EYE_FORWARD + NECK_BEND * down)

## Clip speeds from "<model>.anim.json".
static func read_speeds(path: String) -> Dictionary:
	var f := FileAccess.open(path.get_basename() + ".anim.json", FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func _anim_key(clip: String) -> String:
	if _player == null:
		return ""
	if _player.has_animation(clip):
		return clip
	for lib in _player.get_animation_library_list():
		var k := "%s/%s" % [lib, clip] if lib != "" else clip
		if _player.has_animation(k):
			return k
	return ""

func _play(c: String, blend: float, rate: float) -> void:
	var key := _anim_key(Gait.clip_of(c))
	if key == "":
		return
	if _player.current_animation != key or c == "jump" and choice != "jump":
		_player.play(key, blend)
		if c == "jump":
			_player.seek(0.0, true)
	_player.speed_scale = rate
	choice = c

func animate(dt: float, speed: float, sneaking: bool, grounded: bool) -> void:
	if _player == null:
		return
	_air = 0.0 if grounded else _air + dt
	var c := Gait.pick(speed, sneaking, _air, choice, speeds)
	_play(c, BLEND, Gait.rate(c, speed, speeds))
