## A carved bar with a gold edge (spec section 10): Breath (Stamina) on the left, Health in the
## middle, Spirit on the right. `grow` says which way the fill grows from: left, centre or right.
class_name CarvedBar
extends Control

var value := 1.0
var max_value := 1.0
var top := Color(0.65, 0.82, 0.54)
var bottom := Color(0.31, 0.54, 0.23)
var grow := "left"
var bar_h := 16.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var r := Rect2(Vector2(0, (size.y - bar_h) * 0.5), Vector2(size.x, bar_h))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.09, 0.05, 0.92)
	bg.border_color = HudLook.BRASS
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(int(bar_h * 0.5) + 1)
	draw_style_box(bg, r)
	var share := clampf(value / maxf(max_value, 0.001), 0.0, 1.0)
	var inner := r.grow(-2)
	var w := inner.size.x * share
	var x := inner.position.x
	if grow == "right":
		x = inner.end.x - w
	elif grow == "centre":
		x = inner.position.x + (inner.size.x - w) * 0.5
	if w < 1.0:
		return
	var fill := StyleBoxFlat.new()
	fill.set_corner_radius_all(int(inner.size.y * 0.5))
	fill.bg_color = bottom
	fill.border_color = top
	fill.border_width_top = int(inner.size.y * 0.45)   # a lighter top half, like the design's gradient
	draw_style_box(fill, Rect2(Vector2(x, inner.position.y), Vector2(w, inner.size.y)))
