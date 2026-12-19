## The eye on screen while sneaking (spec section 9): closed when no foe has noticed you,
## opening as the most watchful foe grows aware of you, wide open and red-rimmed once you are seen.
class_name SneakEye
extends Control

var open := 0.0          # 0..1 from Awareness.eye_open
var shown := false

func _ready() -> void:
	custom_minimum_size = Vector2(72, 36)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_state(sneaking: bool, level: float) -> void:
	shown = sneaking
	open = level
	visible = sneaking
	queue_redraw()

func _draw() -> void:
	if not shown:
		return
	var c := size * 0.5
	var w := 30.0
	var h := 3.0 + 13.0 * open      # how wide the lids are apart
	var seen := open >= 1.0
	var rim := Color(0.85, 0.2, 0.15, 0.95) if seen else Color(0.86, 0.74, 0.45, 0.9)
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 25:
		var x := -w + 2.0 * w * i / 24.0
		var y := h * (1.0 - (x / w) * (x / w))
		top.append(c + Vector2(x, -y))
		bottom.append(c + Vector2(x, y * 0.8))
	var shape := top.duplicate()
	var rev := bottom.duplicate()
	rev.reverse()
	shape.append_array(rev)
	draw_colored_polygon(shape, Color(0.05, 0.04, 0.03, 0.55))
	if open > 0.05:
		var r := minf(9.0, h * 0.9)
		draw_circle(c, r, Color(0.55, 0.42, 0.22, 0.9) if not seen else Color(0.75, 0.15, 0.1, 0.95))
		draw_circle(c, r * 0.45, Color(0.02, 0.02, 0.02, 1.0))
	draw_polyline(top, rim, 2.0, true)
	draw_polyline(bottom, rim, 2.0, true)
