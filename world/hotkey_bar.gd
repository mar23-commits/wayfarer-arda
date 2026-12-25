## The row of twelve hotkey slots (1-0, - and =) in a carved wooden frame (spec section 10). Each
## slot shows its art's sign, a cooldown shade sweeping down, and dims when Spirit is too low.
class_name HotkeyBar
extends Control

const SLOT := 52.0
const GAP := 6.0
const PAD := 10.0

var arts: Arts

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(width(), SLOT + PAD * 2)

static func width() -> float:
	return Arts.KEYS.size() * SLOT + (Arts.KEYS.size() - 1) * GAP + PAD * 2

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	if arts == null:
		return
	draw_style_box(HudLook.wood(10, 2), Rect2(Vector2.ZERO, Vector2(width(), SLOT + PAD * 2)))
	var caps := HudLook.caps()
	var slot_box := StyleBoxFlat.new()
	slot_box.bg_color = Color(0.2, 0.13, 0.07)
	slot_box.border_color = Color(0.54, 0.42, 0.19)
	slot_box.set_border_width_all(1)
	slot_box.set_corner_radius_all(6)
	for i in Arts.KEYS.size():
		var r := Rect2(PAD + i * (SLOT + GAP), PAD, SLOT, SLOT)
		draw_style_box(slot_box, r)
		var id: String = arts.slots[i]
		if id != "":
			var why := arts.blocked(i)
			var col := Color(0.95, 0.9, 0.78) if why == "" else Color(0.55, 0.5, 0.42)
			_sign(id, r.get_center() + Vector2(0, -2), col)
			var share := arts.cooldown_share(id)
			if share > 0.0:
				draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(SLOT - 2, (SLOT - 2) * share)), Color(0, 0, 0, 0.55))
			if why == "spirit":
				draw_rect(r.grow(-1), Color(0.15, 0.12, 0.4, 0.35))
		var k: String = Arts.KEYS[i]
		draw_string(caps, r.position + Vector2(SLOT - 12, SLOT - 4), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.91, 0.78, 0.48))

## Each art's sign, drawn in lines like the design's icons. An art without one shows its initials.
func _sign(id: String, c: Vector2, col: Color) -> void:
	match id:
		"heal_song":   # a leaf
			var leaf := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				leaf.append(c + Vector2(-9, 9).lerp(Vector2(9, -9), t) + Vector2(-1, -1) * sin(t * PI) * 6.0)
			for i in 13:
				var t := 1.0 - i / 12.0
				leaf.append(c + Vector2(-9, 9).lerp(Vector2(9, -9), t) + Vector2(1, 1) * sin(t * PI) * 6.0)
			draw_polyline(leaf, Color(0.65, 0.82, 0.54) if col.r > 0.9 else col, 1.7, true)
			draw_line(c + Vector2(-9, 9), c + Vector2(3, -3), Color(0.65, 0.82, 0.54) if col.r > 0.9 else col, 1.5, true)
		"kindle":      # a flame with a smaller tongue inside
			var fc := Color(0.94, 0.63, 0.38) if col.r > 0.9 else col
			var outer := PackedVector2Array([Vector2(0, -11), Vector2(3, -6), Vector2(7, -2), Vector2(8, 3), Vector2(5, 9),
				Vector2(-5, 9), Vector2(-8, 3), Vector2(-6, -3), Vector2(-4, 0), Vector2(-3, -6), Vector2(0, -11)])
			var inner := PackedVector2Array([Vector2(0, -1), Vector2(3, 3), Vector2(2, 8), Vector2(-2, 8), Vector2(-3, 3), Vector2(0, -1)])
			for i in outer.size():
				outer[i] += c
			for i in inner.size():
				inner[i] += c
			draw_polyline(outer, fc, 1.7, true)
			draw_polyline(inner, fc, 1.4, true)
		"beast_cry":   # a horn
			var h := PackedVector2Array([c + Vector2(-9, -2), c + Vector2(5, -8), c + Vector2(5, 8), c + Vector2(-9, 3), c + Vector2(-9, -2)])
			draw_polyline(h, Color(0.94, 0.75, 0.38) if col.r > 0.9 else col, 1.7, true)
			draw_arc(c + Vector2(5, 0), 5.0, -PI * 0.4, PI * 0.4, 8, Color(0.94, 0.75, 0.38) if col.r > 0.9 else col, 1.5, true)
		"hush":        # a closed eye
			draw_arc(c + Vector2(0, -6), 11.0, PI * 0.2, PI * 0.8, 12, col, 1.7, true)
			for i in 3:
				var x := -5.0 + i * 5.0
				draw_line(c + Vector2(x, 4.5), c + Vector2(x * 1.25, 8), col, 1.4, true)
		"staunch":     # a shield with a bar across it
			var sc := Color(0.7, 0.78, 0.92) if col.r > 0.9 else col
			var s := PackedVector2Array([Vector2(-8, -9), Vector2(8, -9), Vector2(8, 0), Vector2(0, 11), Vector2(-8, 0), Vector2(-8, -9)])
			for i in s.size():
				s[i] += c
			draw_polyline(s, sc, 1.7, true)
			draw_line(c + Vector2(-8, -3), c + Vector2(8, -3), sc, 1.5, true)
		"command":     # a raised hand's breadth of rays from one word
			var wc := Color(1.0, 0.86, 0.5) if col.r > 0.9 else col
			draw_arc(c + Vector2(0, 7), 4.0, PI, TAU, 10, wc, 1.7, true)
			for i in 5:
				var a := PI + PI * (i + 0.5) / 5.0
				draw_line(c + Vector2(0, 7) + Vector2(cos(a), sin(a)) * 8.0, c + Vector2(0, 7) + Vector2(cos(a), sin(a)) * 17.0, wc, 1.5, true)
		_:
			var t := String(Arts.ARTS[id].name).left(2) if Arts.ARTS.has(id) else "?"
			draw_string(HudLook.caps(), c + Vector2(-SLOT * 0.5, 5), t, HORIZONTAL_ALIGNMENT_CENTER, SLOT, 14, col)
