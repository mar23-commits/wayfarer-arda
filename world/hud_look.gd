## The look shared by the HUD and the pages (spec section 10, option B: carved dark wood, brass and
## gold edges, parchment for pages). Fonts are the player's own serif system fonts (no font files).
class_name HudLook
extends RefCounted

const WOOD_TOP := Color(0.353, 0.239, 0.141)
const WOOD_BOTTOM := Color(0.231, 0.153, 0.086)
const BRASS := Color(0.722, 0.569, 0.247)
const GOLD := Color(1.0, 0.89, 0.63)
const INK := Color(0.945, 0.902, 0.8)
const DIM := Color(0.79, 0.66, 0.42)
const PARCHMENT := Color(0.91, 0.85, 0.7)
const PARCHMENT_INK := Color(0.2, 0.13, 0.07)

static var _serif: SystemFont
static var _caps: SystemFont

## A book-like serif for words (Garamond, Georgia, Palatino... whichever the player has).
static func serif() -> Font:
	if _serif == null:
		_serif = SystemFont.new()
		_serif.font_names = PackedStringArray(["EB Garamond", "Garamond", "Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "serif"])
	return _serif

## A carved-letter face for labels and the compass (Cinzel, Trajan, else the serif in bold).
static func caps() -> Font:
	if _caps == null:
		_caps = SystemFont.new()
		_caps.font_names = PackedStringArray(["Cinzel", "Trajan Pro", "Perpetua Titling MT", "Georgia", "Times New Roman", "serif"])
		_caps.font_weight = 600
	return _caps

## A carved wooden panel with a brass edge.
static func wood(radius := 10, border := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = WOOD_BOTTOM.lerp(WOOD_TOP, 0.5)
	s.border_color = BRASS
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s

## A parchment page with a dark wood edge.
static func parchment() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PARCHMENT
	s.border_color = WOOD_TOP
	s.set_border_width_all(3)
	s.set_corner_radius_all(4)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 10
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 20
	s.content_margin_bottom = 20
	return s
