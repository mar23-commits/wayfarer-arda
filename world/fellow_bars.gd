## How the hero's friends stand, while there is a fight or one of them is hurt: a name and a thin bar each,
## at the left edge over the Breath.
class_name FellowBars
extends Control

const WIDE := 150.0
var tale: FellowsTale
var _shown := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _with() -> Array:
	return tale.made.values().filter(func(f: Follower) -> bool: return f.with_hero() or FellowsTale.stands_here(tale.state(), f.id))

func _process(dt: float) -> void:
	var want: bool = _with().any(func(f: Follower) -> bool: return f.target != null or f.fighter.health < f.fighter.health_max * 0.98)
	_shown = move_toward(_shown, 1.0 if want else 0.0, dt * 2.0)
	visible = _shown > 0.0
	if visible:
		queue_redraw()

func _draw() -> void:
	var font := HudLook.serif()
	var y := size.y - 118.0
	for f: Follower in _with():
		var part := clampf(f.fighter.health / maxf(f.fighter.health_max, 1.0), 0.0, 1.0)
		var at := Vector2(38.0, y)
		draw_string_outline(font, at + Vector2(0, -7), Fellows.ALL[f.id].short + ("  (down)" if f.is_down() else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0, 0, 0.7 * _shown))
		draw_string(font, at + Vector2(0, -7), Fellows.ALL[f.id].short + ("  (down)" if f.is_down() else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(HudLook.INK, _shown))
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(WIDE + 2, 8)), Color(HudLook.BRASS.darkened(0.3), 0.9 * _shown))
		draw_rect(Rect2(at, Vector2(WIDE, 6)), Color(0.08, 0.05, 0.04, 0.85 * _shown))
		draw_rect(Rect2(at, Vector2(WIDE * part, 6)), Color(0.72, 0.2, 0.14, _shown))
		y -= 36.0
