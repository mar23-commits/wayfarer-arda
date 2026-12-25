## The Graphics page of the settings: a preset at the top and every part of the picture below it, each
## with a line that says what it does and what it costs. The land goes on being drawn beside it, so each
## choice is seen at once.
class_name GraphicsPage
extends PanelContainer

signal preset_chosen(level: int)
signal choice_made              # one part, or the brightness
signal closed

const PARTS := [["Picture", "Camera"], ["Light and shadow", "Detail"]]      # the two columns

var level := 1
var _preset: OptionButton
var _boxes := {}                # key -> OptionButton
var _bright: HSlider
var _help: Label
var _cols: HBoxContainer
var _roll: ScrollContainer
var _filling := false

func _init() -> void:
	theme = HudLook.theme()
	visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.11, 0.07, 0.96)
	sb.border_color = Color(0.72, 0.56, 0.27)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(24)
	add_theme_stylebox_override("panel", sb)
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var title := _word("Graphics", 30, HudLook.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_preset = OptionButton.new()
	for n: String in Quality.NAMES:
		_preset.add_item(n)
	_preset.add_item("Your own")
	_preset.set_item_disabled(Quality.NAMES.size(), true)
	_preset.item_selected.connect(func(i: int) -> void:
		if i < Quality.NAMES.size():
			preset_chosen.emit(i))
	_tells(_preset, "A preset sets every part that costs speed. Change any part below to make it your own. Medium suits most gaming PCs.")
	_bright = HSlider.new()
	_bright.min_value = 0.6
	_bright.max_value = 1.6
	_bright.step = 0.05
	_bright.value_changed.connect(func(x: float) -> void:
		if not _filling:
			SettingsStore.set_value(Graphics.BRIGHT, x)
			choice_made.emit())
	_tells(_bright, "How bright the land is shown. In the middle it is as it was made to be.")
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 40)
	top.add_child(_row("Preset", _preset))
	top.add_child(_row("Brightness", _bright))
	v.add_child(top)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	_cols = cols
	_roll = ScrollContainer.new()      # on a low window the choices scroll; title, help and Back stay
	_roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roll.follow_focus = true
	_roll.add_child(cols)
	v.add_child(_roll)
	for names: Array in PARTS:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		cols.add_child(col)
		for part: String in names:
			col.add_child(_word(part, 22, HudLook.GOLD))
			for key: String in Graphics.OPTIONS:
				var o: Dictionary = Graphics.OPTIONS[key]
				if o.part != part:
					continue
				var box := OptionButton.new()
				for c: String in o.choices:
					box.add_item(c)
				box.item_selected.connect(func(i: int) -> void:
					Graphics.choose(key, i, level)
					choice_made.emit())
				_tells(box, o.help)
				_boxes[key] = box
				col.add_child(_row(o.name, box))
	_help = _word("", 18, HudLook.INK)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.custom_minimum_size = Vector2(860, 56)
	v.add_child(_help)
	var back := Button.new()
	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: closed.emit())
	v.add_child(back)

func _word(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", HudLook.serif())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

func _row(text: String, control: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := _word(text, 18, HudLook.DIM)
	l.custom_minimum_size.x = 205
	h.add_child(l)
	control.custom_minimum_size.x = 220
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(control)
	return h

## The line at the foot of the page while the mouse or the keys are on `c`.
func _tells(c: Control, text: String) -> void:
	c.mouse_entered.connect(func() -> void: _help.text = text)
	c.focus_entered.connect(func() -> void: _help.text = text)

func open(at_level: int) -> void:
	fill(at_level)
	_help.text = "Changes show at once. Point at a choice to read what it does."
	visible = true
	_fit()

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)

func _fit() -> void:
	const REST := 320.0      # the title, the preset, the help, Back and the frame
	var want := _cols.get_combined_minimum_size()
	var room := maxf(get_viewport_rect().size.y - REST, 160.0)
	_roll.custom_minimum_size = Vector2(want.x + (16.0 if want.y > room else 0.0), minf(want.y, room))
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

## Shows the choices as they stand.
func fill(at_level: int) -> void:
	level = at_level
	_filling = true
	_preset.select(Quality.NAMES.size() if Graphics.is_custom(level) else level)
	_bright.set_value_no_signal(float(SettingsStore.get_value(Graphics.BRIGHT, 1.0)))
	var v := Graphics.values(level)
	for key: String in _boxes:
		(_boxes[key] as OptionButton).select(v[key])
	# What this computer cannot do is shown, but cannot be chosen.
	for one: Array in [["hdr", Graphics.hdr_can(), "HDR screen: Windows does not show an HDR screen here."], ["ray", Graphics.ray_can(), "Ray tracing: this graphics card or its driver cannot do it."]]:
		var box: OptionButton = _boxes[one[0]]
		box.disabled = not one[1]
		if box.disabled:
			box.select(0)
			box.tooltip_text = one[2]
	_filling = false
