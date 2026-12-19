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
