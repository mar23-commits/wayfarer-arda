## The carved wooden compass band at the top of the view (spec section 10, option B): sun or moon
## on the left, the date and season on the right, N / NE / E... sliding as you turn, and markers
## sliding along it where things lie: places (faint until found) and foes near (red, brighter once
## they have seen you). The maths is in core/compass.gd.
class_name CompassBand
extends Control

const W := 940.0
const H := 52.0

var facing := 0.0                 # degrees, from Compass.facing(yaw)
var night := false
var date_text := ""
## [{kind, x (-1..1), shade (0..1), label}]
var marks: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(W, H)

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, Vector2(W, H))
	draw_style_box(_band(), r)
	var caps := HudLook.caps()
	# Sun or moon.
	var sc := Vector2(32, H * 0.5)
	if night:
		draw_circle(sc, 9.0, Color(0.85, 0.85, 0.75))
		draw_circle(sc + Vector2(4, -3), 8.0, HudLook.WOOD_TOP.lerp(HudLook.WOOD_BOTTOM, 0.5))
	else:
		draw_arc(sc, 5.0, 0, TAU, 20, Color(0.94, 0.75, 0.38), 1.8, true)
		for i in 8:
			var a := i * TAU / 8.0
			draw_line(sc + Vector2(cos(a), sin(a)) * 8.0, sc + Vector2(cos(a), sin(a)) * 11.0, Color(0.94, 0.75, 0.38), 1.8, true)
	# Date and season.
	var dw := caps.get_string_size(date_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(caps, Vector2(W - 18 - dw, H * 0.5 + 5), date_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.91, 0.83, 0.63))
	# The sliding strip between them.
	var x0 := 56.0
	var x1 := W - 30.0 - dw
	draw_line(Vector2(x0, 6), Vector2(x0, H - 6), Color(HudLook.BRASS, 0.5), 1.0)
	draw_line(Vector2(x1, 6), Vector2(x1, H - 6), Color(HudLook.BRASS, 0.5), 1.0)
	var mid := (x0 + x1) * 0.5
	var half := (x1 - x0) * 0.5 - 10.0
	for i in 72:   # a tick every 5 degrees
		var x := Compass.place(facing, i * 5.0)
		if is_nan(x):
			continue
		var tall := 6.0 if i % 9 == 0 else 3.0
		draw_line(Vector2(mid + x * half, H - 4 - tall), Vector2(mid + x * half, H - 4), Color(0.91, 0.78, 0.48, 0.45), 1.0)
	for l: Array in Compass.letters(facing):
		var size := 21 if l[2] else 15
		if l[0] == "N":
			size = 22
		var col := HudLook.GOLD if l[2] else HudLook.DIM
		var tw := caps.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(caps, Vector2(mid + float(l[1]) * half - tw * 0.5, H * 0.5 + size * 0.35), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	for m: Dictionary in marks:
		_marker(String(m.kind), Vector2(mid + float(m.x) * half, 15), float(m.shade))

func _band() -> StyleBoxFlat:
	var s := HudLook.wood(26, 2)
	return s

## The marker shapes (after the design canvas: house, triangle, tree, diamond...).
func _marker(kind: String, at: Vector2, shade: float) -> void:
	var line := Color(0.91, 0.78, 0.48, shade)
	var fill := Color(0.17, 0.11, 0.06, shade)
	match kind:
		"town", "gate":
			var pts := PackedVector2Array([at + Vector2(-8, 9), at + Vector2(-8, 0), at + Vector2(0, -7), at + Vector2(8, 0), at + Vector2(8, 9)])
			draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			draw_polyline(pts, line, 1.6, true)
			if kind == "gate":
				draw_arc(at + Vector2(0, 9), 3.5, PI, TAU, 8, line, 1.4, true)
		"danger":
			var red := Color(0.94, 0.47, 0.41, shade)
			var tri := PackedVector2Array([at + Vector2(0, -8), at + Vector2(9, 9), at + Vector2(-9, 9)])
			draw_colored_polygon(tri, Color(0.29, 0.08, 0.06, shade))
			tri.append(tri[0])
			draw_polyline(tri, red, 1.6, true)
			draw_line(at + Vector2(0, -2), at + Vector2(0, 3), red, 1.6)
			draw_circle(at + Vector2(0, 6), 1.0, red)
		"wood":
			var green := Color(0.62, 0.82, 0.54, shade)
			draw_line(at + Vector2(0, 2), at + Vector2(0, 10), green, 1.6)
			draw_circle(at + Vector2(0, -2), 6.0, Color(0.12, 0.23, 0.11, shade))
			draw_arc(at + Vector2(0, -2), 6.0, 0, TAU, 16, green, 1.6, true)
		"hill":
			var pts := PackedVector2Array([at + Vector2(-10, 9), at + Vector2(-3, -6), at + Vector2(1, -2), at + Vector2(4, -7), at + Vector2(10, 9)])
			draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			draw_polyline(pts, line, 1.6, true)
		"ruin":
			var pts := PackedVector2Array([at + Vector2(-7, 9), at + Vector2(-7, -6), at + Vector2(-3, -6), at + Vector2(-3, -2), at + Vector2(1, -2), at + Vector2(3, -8), at + Vector2(7, -5), at + Vector2(7, 9)])
			draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			draw_polyline(pts, line, 1.6, true)
		"marsh":
			var blue := Color(0.6, 0.74, 0.78, shade)
			for k in 3:
				var y := -4.0 + k * 5.0
				var wave := PackedVector2Array()
				for i in 9:
					wave.append(at + Vector2(-9 + i * 2.25, y + sin(i * 1.4) * 1.6))
				draw_polyline(wave, blue, 1.5, true)
		"inn":   # a house with a hanging sign
			var pts := PackedVector2Array([at + Vector2(-8, 9), at + Vector2(-8, 0), at + Vector2(0, -7), at + Vector2(8, 0), at + Vector2(8, 9)])
			draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			draw_polyline(pts, line, 1.6, true)
			draw_line(at + Vector2(8, 2), at + Vector2(12, 2), line, 1.4)
			draw_rect(Rect2(at + Vector2(10, 3), Vector2(4, 4)), line, true)
		"camp":   # a tent
			var tent := PackedVector2Array([at + Vector2(-9, 9), at + Vector2(0, -7), at + Vector2(9, 9)])
			draw_colored_polygon(tent, fill)
			tent.append(tent[0])
			draw_polyline(tent, line, 1.6, true)
			draw_line(at + Vector2(0, -7), at + Vector2(0, 9), line, 1.2)
		"cave":   # a dark mouth in a rock
			var rock := PackedVector2Array([at + Vector2(-10, 9), at + Vector2(-6, -4), at + Vector2(0, -8), at + Vector2(7, -3), at + Vector2(10, 9)])
			draw_colored_polygon(rock, fill)
			rock.append(rock[0])
			draw_polyline(rock, line, 1.6, true)
			draw_arc(at + Vector2(0, 9), 4.5, PI, TAU, 10, line, 1.4, true)
		"road":   # a crossroads signpost
			draw_line(at + Vector2(0, -8), at + Vector2(0, 10), line, 1.6)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-8, -6), at + Vector2(6, -6), at + Vector2(9, -3), at + Vector2(6, 0), at + Vector2(-8, 0)]), fill)
			draw_polyline(PackedVector2Array([at + Vector2(-8, -6), at + Vector2(6, -6), at + Vector2(9, -3), at + Vector2(6, 0), at + Vector2(-8, 0), at + Vector2(-8, -6)]), line, 1.4, true)
		"bridge":
			draw_line(at + Vector2(-10, 0), at + Vector2(10, 0), line, 1.8)
			draw_arc(at + Vector2(-5, 8), 4.0, PI, TAU, 8, line, 1.4, true)
			draw_arc(at + Vector2(5, 8), 4.0, PI, TAU, 8, line, 1.4, true)
		"quest", "mark":   # the quest you follow: a gold pin; your own mark on the map: a blue one
			var gold := Color(0.94, 0.75, 0.38, shade) if kind == "quest" else Color(0.5, 0.69, 0.83, shade)
			var pin := PackedVector2Array()
			for i in 17:
				var a := PI * 0.85 + (PI * 1.3) * i / 16.0
				pin.append(at + Vector2(cos(a), sin(a)) * 6.0 + Vector2(0, -1))
			pin.append(at + Vector2(0, 11))
			draw_colored_polygon(pin, gold)
			pin.append(pin[0])
			draw_polyline(pin, Color(0.17, 0.11, 0.06, shade), 1.4, true)
			draw_circle(at + Vector2(0, -1), 2.2, Color(0.17, 0.11, 0.06, shade))
		"horse":   # your horse: a horseshoe
			draw_arc(at + Vector2(0, 1), 6.0, PI * 0.72, PI * 2.28, 18, line, 3.2, true)
		"foe":
			var d := PackedVector2Array([at + Vector2(0, -1), at + Vector2(6, 5), at + Vector2(0, 11), at + Vector2(-6, 5)])
			draw_colored_polygon(d, Color(0.88, 0.29, 0.23, shade))
			d.append(d[0])
			draw_polyline(d, Color(0.17, 0.04, 0.02, shade), 1.2, true)
		_:
			draw_circle(at, 5.0, line)
