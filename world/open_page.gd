## What the bag, the skills and the trader's board have in common: a wide page of dark wood over the still
## world, with a heading, a body, and a foot. It hides the HUD, stops time and frees the mouse while open.
class_name OpenPage
extends CanvasLayer

signal shut

var hud: CanvasLayer
var hero: Hero
var state: QuestState
var closes_on: Array = [KEY_ESCAPE]
var _panel: PanelContainer
var _head: Label
var _under: Label
var _body: HBoxContainer
var _foot: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 6
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.015, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.theme = HudLook.theme()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.048, 0.98)
	sb.border_color = HudLook.BRASS.darkened(0.2)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(30)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 110
	_panel.offset_right = -110
	_panel.offset_top = 70
	_panel.offset_bottom = -70
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)
	_head = word("", 36, HudLook.GOLD, HudLook.caps())
	v.add_child(_head)
	_under = word("", 19, HudLook.DIM)
	v.add_child(_under)
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 34)
	v.add_child(_body)
	_foot = word("", 18, HudLook.INK)
	v.add_child(_foot)
	visible = false
	_build()

## The page's own parts, once.
func _build() -> void:
	pass

## What stands on it, whenever something has changed.
func _fill() -> void:
	pass

func is_open() -> bool:
	return visible

func open() -> void:
	if visible:
		return
	if Sounds.now and Sounds.now.hero:
		Sounds.play("page", Sounds.now.hero.global_position + Vector3.UP * 1.5)
	visible = true
	if hud:
		hud.visible = false
	_hold(true)
	_fill()

func close() -> void:
	if not visible:
		return
	visible = false
	if hud:
		hud.visible = true
	_hold(false)
	shut.emit()

## The world stands still behind a page, and the mouse is free.
func _hold(on: bool) -> void:
	if is_inside_tree():
		get_tree().paused = on
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in closes_on:
		close()
		get_viewport().set_input_as_handled()

static func word(text: String, size: int, colour: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font if font else HudLook.serif())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

## A list that scrolls when it is long. Returns where its rows go.
func list(wide: float, into: Container = null) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = wide
	(into if into else _body).add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	scroll.add_child(v)
	return v

static func empty(c: Node) -> void:
	for x in c.get_children():
		c.remove_child(x)
		x.queue_free()

## One thing in a list: its name to the left and a word to the right (worn, a price).
func row(left: String, right: String, bright: bool, on: Callable, over: Callable) -> Button:
	var b := Button.new()
	b.text = left
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	if not bright:
		b.add_theme_color_override("font_color", HudLook.DIM.darkened(0.15))
	var r := word(right, 17, HudLook.GOLD if bright else HudLook.DIM.darkened(0.15))
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	r.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	r.grow_vertical = Control.GROW_DIRECTION_BOTH
	r.offset_right = -16
	b.add_child(r)
	b.pressed.connect(on)
	b.mouse_entered.connect(over)
	return b
