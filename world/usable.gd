## Something E can use (spec section 8): a person to talk to, an arrow to pick up, later doors,
## chests and items. Put one under the thing, at the height the eye should aim for. The hero finds
## them through the "usable" group and core/use_pick.gd chooses which one is meant.
class_name Usable
extends Node3D

var verb := "Use"
var label := ""
var reach := UsePick.REACH
var cone := UsePick.CONE
var on_use: Callable          # called with the hero

func _ready() -> void:
	add_to_group("usable")

func candidate() -> Dictionary:
	return {"pos": global_position, "verb": verb, "name": label, "reach": reach, "cone": cone}

func use(hero: Node) -> void:
	if on_use.is_valid():
		on_use.call(hero)

## Rule for every talk: the speaker turns to face the hero and the talk camera frames their face.
## Townsfolk, story people and foes who parley all start a talk through this.
static var speaking: WeakRef = null      # the Person now talked to: world/talk_page.gd keeps them moving

static func speaks(speaker: Node) -> void:
	var p: Node = speaker
	if not p is Person:
		p = speaker.person if "person" in speaker and speaker.person is Person else null
		for c in speaker.get_children():
			p = c if p == null and c is Person else p
	speaking = weakref(p) if p else null

static func _at(n: Node3D) -> Vector3:
	return n.global_position if n.is_inside_tree() else n.position

static func face_for_talk(speaker: Node3D, by: Node3D) -> void:
	speaks(speaker)
	var to := _at(by) - _at(speaker)
	var yaw := atan2(-to.x, -to.z)
	if "facing" in speaker:      # a Foe turns its body through facing
		speaker.facing = yaw
		if "person" in speaker and speaker.person:
			speaker.person.rotation.y = yaw
	elif speaker.is_inside_tree():      # they turn round; they are not set down turned
		var from := speaker.rotation.y
		var by_ := wrapf(yaw - (speaker.global_rotation.y - from) - from, -PI, PI)
		var turn := speaker.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)      # (talking stops time)
		turn.tween_method(func(f: float): speaker.rotation.y = from + by_ * f, 0.0, 1.0, 0.15 + 0.2 * absf(by_)).set_trans(Tween.TRANS_SINE)
	else:
		speaker.rotation.y = yaw
	if by.has_method("frame_talk"):
		by.frame_talk(_at(speaker) + Vector3.UP * float(speaker.get_meta("face_height", 1.6)) * speaker.scale.y)
