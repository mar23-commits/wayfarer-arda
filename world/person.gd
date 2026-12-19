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
