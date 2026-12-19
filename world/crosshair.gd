## The crosshair while the bow is out (spec section 8): a small mark in the middle of the view, a
## ring that closes as the bow is drawn, and the arrows left in the quiver.
class_name Crosshair
extends Control

var shown := false
var drawn := 0.0
var left := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_state(bow_out: bool, draw_amount: float, arrows_left: int) -> void:
	if bow_out == shown and is_equal_approx(drawn, draw_amount) and left == arrows_left:
		return
	shown = bow_out
	drawn = draw_amount
	left = arrows_left
	queue_redraw()

func _draw() -> void:
	if not shown:
		return
	var c := size * 0.5
	var ink := Color(0.95, 0.9, 0.75, 0.85)
	draw_circle(c, 2.0, ink)
	var r := lerpf(22.0, 7.0, drawn)
	draw_arc(c, r, 0.0, TAU, 40, Color(ink, 0.35 + 0.5 * drawn), 1.5, true)
	var font := get_theme_default_font()
	draw_string(font, c + Vector2(26, 6), str(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(ink, 0.8))
