## Something E can use (spec section 8): a person to talk to, an arrow to pick up, later doors,
## chests and items. Put one under the thing, at the height the eye should aim for. The hero finds
## them through the "usable" group and core/use_pick.gd chooses which one is meant.
class_name Usable
extends Node3D

var verb := "Use"
var label := ""
var reach := UsePick.REACH
var on_use: Callable          # called with the hero

func _ready() -> void:
	add_to_group("usable")

func candidate() -> Dictionary:
	return {"pos": global_position, "verb": verb, "name": label, "reach": reach}

func use(hero: Node) -> void:
	if on_use.is_valid():
		on_use.call(hero)

## Rule for every talk: the speaker turns to face the hero and the talk camera frames their face.
## Townsfolk, story people and foes who parley all start a talk through this.
static func face_for_talk(speaker: Node3D, by: Node3D) -> void:
	var to := by.global_position - speaker.global_position
	var yaw := atan2(-to.x, -to.z)
	if "facing" in speaker:      # a Foe turns its body through facing
		speaker.facing = yaw
		if "person" in speaker and speaker.person:
			speaker.person.rotation.y = yaw
	else:
		speaker.rotation.y = yaw
	if by.has_method("frame_talk"):
		by.frame_talk(speaker.global_position + Vector3.UP * float(speaker.get_meta("face_height", 1.6)) * speaker.scale.y)
