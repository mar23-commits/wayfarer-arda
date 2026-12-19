## The twelve hotkey slots (1-0, - and =) with each art's short sign, a cooldown shade sweeping down,
## a dim when Spirit is too low, and the Spirit bar above. A plain stand-in until the carved-wood HUD.
class_name HotkeyBar
extends Control

const SLOT := 40.0
const GAP := 6.0
## Short signs for the arts, drawn in the slot (art id -> letters). New arts fall back to initials.
const SIGNS := {"heal_song": "Mend", "kindle": "Fire", "beast_cry": "Cry", "hush": "Hush"}

var arts: Arts
var note := ""

func width() -> float:
	return Arts.KEYS.size() * SLOT + (Arts.KEYS.size() - 1) * GAP

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	if arts == null:
		return
	var font := get_theme_default_font()
	var w := width()
	var x0 := (size.x - w) * 0.5
	# Spirit bar
	var sb := Rect2(x0, 0, w, 8)
	draw_rect(sb, Color(0.08, 0.06, 0.04, 0.6))
	draw_rect(Rect2(sb.position, Vector2(w * arts.spirit / Arts.SPIRIT_MAX, 8)), Color(0.32, 0.45, 0.75))
	draw_rect(sb, Color(0.75, 0.62, 0.3, 0.8), false, 1.0)
	for i in Arts.KEYS.size():
		var r := Rect2(x0 + i * (SLOT + GAP), 14, SLOT, SLOT)
		draw_rect(r, Color(0.08, 0.06, 0.04, 0.55))
		var id: String = arts.slots[i]
		if id != "":
			var sign: String = SIGNS.get(id, String(Arts.ARTS[id].name).left(4))
			var why := arts.blocked(i)
			var col := Color(0.95, 0.9, 0.75) if why == "" else Color(0.6, 0.55, 0.45)
			draw_string(font, r.position + Vector2(0, 26), sign, HORIZONTAL_ALIGNMENT_CENTER, SLOT, 12, col)
			var share := arts.cooldown_share(id)
			if share > 0.0:
				draw_rect(Rect2(r.position, Vector2(SLOT, SLOT * share)), Color(0, 0, 0, 0.55))
			if why == "spirit":
				draw_rect(r, Color(0.1, 0.15, 0.4, 0.35))
		draw_rect(r, Color(0.75, 0.62, 0.3, 0.8), false, 1.0)
		draw_string(font, r.position + Vector2(3, 11), Arts.KEYS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 0.75, 0.5))
	if note != "":
		draw_string(font, Vector2(0, -6), note, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.95, 0.9, 0.75))
