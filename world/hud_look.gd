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

const DRAWN_FOR := Vector2(1700.0, 1080.0)      # the least view the HUD and the pages are drawn for

## How much larger or smaller than drawn everything on the glass is, for a window of `size` pixels:
## the same share of the view on a small laptop, at 1080 lines and on a 4K screen.
static func scale_for(size: Vector2) -> float:
	return clampf(minf(size.x / DRAWN_FOR.x, size.y / DRAWN_FOR.y), 0.4, 3.0)

## Keeps a window's HUD and pages to that scale, now and whenever it is resized.
static func fit(window: Window) -> void:
	window.content_scale_factor = scale_for(Vector2(window.size))
	if not window.size_changed.is_connected(_refit):
		window.size_changed.connect(_refit.bind(window))

static func _refit(window: Window) -> void:
	window.content_scale_factor = scale_for(Vector2(window.size))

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

static var _theme: Theme

## The same wood and brass on every button, slider and list of the pages.
static func theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font = serif()
	_theme.default_font_size = 18
	for kind: String in ["Button", "OptionButton"]:
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var box := wood(6, 1 if state == "normal" else 2)
			box.shadow_size = 0
			box.content_margin_left = 16
			box.content_margin_right = 16
			box.content_margin_top = 7
			box.content_margin_bottom = 7
			if state == "normal":
				box.border_color = BRASS.darkened(0.45)
			elif state == "focus":
				box.draw_center = false
			_theme.set_stylebox(state, kind, box)
		_theme.set_color("font_color", kind, INK)
		for state: String in ["hover", "pressed", "focus", "hover_pressed"]:
			_theme.set_color("font_%s_color" % state, kind, GOLD)
	var list := wood(4, 1)
	list.set_content_margin_all(8)
	_theme.set_stylebox("panel", "PopupMenu", list)
	_theme.set_color("font_color", "PopupMenu", INK)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.09, 0.055, 0.03)
	groove.border_color = BRASS.darkened(0.45)
	groove.set_border_width_all(1)
	groove.set_corner_radius_all(4)
	groove.content_margin_top = 4
	groove.content_margin_bottom = 4
	_theme.set_stylebox("slider", "HSlider", groove)
	for part: String in ["grabber_area", "grabber_area_highlight"]:
		var full := groove.duplicate() as StyleBoxFlat
		full.bg_color = BRASS.darkened(0.1 if part == "grabber_area" else 0.0)
		_theme.set_stylebox(part, "HSlider", full)
	return _theme
