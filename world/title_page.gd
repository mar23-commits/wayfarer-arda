## The first page: go on with the tale you were in, take up another save, or begin a new tale. The
## world is built once this is chosen.
class_name TitlePage
extends CanvasLayer

signal picked(save: Dictionary)

const PICTURE := "res://assets/textures/title/bree_evening.jpg"
static var chosen := false      # asked, and answered

var _list: VBoxContainer
var _first: Button

## Shows the page over `main` and waits for the choice, which world/save_keeper.gd then holds.
static func ask(main: Node) -> void:
	var page := TitlePage.new()
	page.layer = 20
	main.add_child(page)
	page.fill(SaveGame.all())
	var d: Dictionary = {}
	while true:
		d = await page.picked
		if not d.is_empty():
			SaveKeeper.look = d.get("look", {})
			break
		SaveKeeper.look = await Creator.ask(main)      # (a new tale: who is it about?)
		if not SaveKeeper.look.is_empty():
			break
		page._first.grab_focus()
	SaveKeeper.start = d
	SaveKeeper.journey = String(d.journey) if d.has("journey") else SaveGame.new_journey()
	chosen = true
	page.queue_free()

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if ResourceLoader.exists(PICTURE):
		var pic := TextureRect.new()
		pic.texture = load(PICTURE)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(pic)
		var shade := TextureRect.new()      # darker on the side the words stand on
		var fall := Gradient.new()
		fall.offsets = PackedFloat32Array([0.0, 0.3, 0.62])
		fall.colors = PackedColorArray([Color(0.05, 0.035, 0.03, 0.88), Color(0.05, 0.035, 0.03, 0.7), Color(0.05, 0.035, 0.03, 0.0)])
		var across := GradientTexture2D.new()
		across.gradient = fall
		shade.texture = across
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(shade)
	var side := MarginContainer.new()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = 640
	for m in ["left", "top", "bottom", "right"]:
		side.add_theme_constant_override("margin_" + m, 70 if m == "left" else 60)
	add_child(side)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(v)
	v.add_child(_words("Wayfarer", 76, HudLook.GOLD, HudLook.caps()))
	v.add_child(_words("Arda", 40, HudLook.INK, HudLook.caps()))
	var gap := Control.new()
	gap.custom_minimum_size.y = 30
	v.add_child(gap)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	v.add_child(_list)

func _words(text: String, size: int, colour: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

## The choices for these saves (the newest first).
func fill(saves: Array) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if not saves.is_empty():
		_button("Go on with your tale", SaveGame.line(saves[0]), func(): picked.emit(saves[0]))
	_button("Begin a new tale", "Bree, 25 September 3018.", func(): picked.emit({}))
	if saves.size() > 1:
		_button("Take up another save", "", func(): _others(saves))
	_button("Leave", "", func(): get_tree().quit())
	_first = _list.get_child(0)
	_first.grab_focus.call_deferred()

## All the saves there are, each with its day and place, and whether the game or the player made it.
func _others(saves: Array) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_button("Back", "", func(): fill(saves))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	scroll.add_child(inner)
	for s: Dictionary in saves:
		var made := "Saved by you" if s.kind == "hand" else "Saved along the way"
		inner.add_child(_make_button(SaveGame.line(s), "%s, %s" % [made, _when(float(s.saved_at))], func(): picked.emit(s)))

static func _when(t: float) -> String:
	var bias: int = Time.get_time_zone_from_system().bias
	var d := Time.get_datetime_dict_from_unix_time(int(t) + bias * 60)
	return "%d/%d at %02d:%02d" % [d.day, d.month, d.hour, d.minute]

func _button(text: String, under: String, on: Callable) -> void:
	_list.add_child(_make_button(text, under, on))

func _make_button(text: String, under: String, on: Callable) -> Button:
	var b := Button.new()
	b.text = text + ("\n" + under if under != "" else "")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_override("font", HudLook.serif())
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", HudLook.INK)
	b.add_theme_color_override("font_hover_color", HudLook.GOLD)
	b.add_theme_color_override("font_focus_color", HudLook.GOLD)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := HudLook.wood(8, 2)
		box.set_content_margin_all(12)
		box.content_margin_left = 20
		if state == "normal":
			box.border_color = HudLook.BRASS.darkened(0.45)
		b.add_theme_stylebox_override(state, box)
	b.custom_minimum_size.x = 480
	b.pressed.connect(on)
	return b
