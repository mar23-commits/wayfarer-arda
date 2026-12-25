## The pause page and Settings (Esc, then Esc again; P pauses). Opening any page frees the
## mouse and stops time. Dark wood and parchment colours, in keeping with the game's look.
class_name GameMenu
extends CanvasLayer

signal quality_changed(level: int)
signal fov_changed(fov: float)
signal sensitivity_changed(s: float)
signal save_asked              # answered through say()
signal title_asked
signal leave_asked

var _panel: PanelContainer
var _paused_label: Label
var _quality: OptionButton
var _fov: HSlider
var _fov_val: Label
var _sens: HSlider
var _full: CheckButton
var _said: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_paused_label = Label.new()
	_paused_label.text = "Paused   (P to go on)"
	_paused_label.add_theme_font_size_override("font_size", 30)
	_paused_label.add_theme_color_override("font_color", Color(0.93, 0.86, 0.68))
	_paused_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_paused_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_paused_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_paused_label.position.y = 80
	_paused_label.visible = false
	add_child(_paused_label)

	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.11, 0.07, 0.96)
	sb.border_color = Color(0.72, 0.56, 0.27)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(28)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH      # (else it hangs down and right of the middle)
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.visible = false
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(460, 0)
	_panel.add_child(v)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.93, 0.86, 0.68))
	v.add_child(title)

	_quality = OptionButton.new()
	for n in Quality.NAMES:
		_quality.add_item(n)
	_quality.item_selected.connect(func(i): quality_changed.emit(i))
	v.add_child(_row("Graphics quality", _quality))

	var fov_box := HBoxContainer.new()
	_fov = HSlider.new()
	_fov.min_value = 60
	_fov.max_value = 100
	_fov.step = 1
	_fov.custom_minimum_size = Vector2(200, 0)
	_fov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fov_val = Label.new()
	_fov_val.custom_minimum_size = Vector2(48, 0)
	_fov.value_changed.connect(func(x):
		_fov_val.text = "%d°" % int(x)
		fov_changed.emit(x))
	fov_box.add_child(_fov)
	fov_box.add_child(_fov_val)
	v.add_child(_row("Field of view", fov_box))

	_sens = HSlider.new()
	_sens.min_value = 0.3
	_sens.max_value = 2.5
	_sens.step = 0.05
	_sens.custom_minimum_size = Vector2(200, 0)
	_sens.value_changed.connect(func(x): sensitivity_changed.emit(x))
	v.add_child(_row("Mouse sensitivity", _sens))

	for one: Array in [["Sounds of deeds", "sound"], ["Wind, water and birds", "land_sound"]]:
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(200, 0)
		s.value = float(SettingsStore.get_value(one[1], 0.8))
		s.value_changed.connect(func(x):
			Sounds.set_volume(one[1], x)
			SettingsStore.set_value(one[1], x))
		v.add_child(_row(one[0], s))

	_full = CheckButton.new()
	_full.toggled.connect(func(on):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		SettingsStore.set_value("fullscreen", on))
	v.add_child(_row("Full screen", _full))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	var resume := Button.new()
	resume.text = "Return to the road"
	resume.pressed.connect(close)
	var quit := Button.new()
	quit.text = "Leave the game"
	quit.pressed.connect(func(): leave_asked.emit())
	var keep := Button.new()
	keep.text = "Save"
	keep.pressed.connect(func(): save_asked.emit())
	var tales := Button.new()
	tales.text = "Other tales"
	tales.pressed.connect(func(): title_asked.emit())
	for b: Button in [resume, keep, tales, quit]:
		buttons.add_child(b)
	v.add_child(buttons)
	_said = Label.new()
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.add_theme_color_override("font_color", Color(0.93, 0.86, 0.68))
	v.add_child(_said)

func _row(label: String, control: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(190, 0)
	l.add_theme_color_override("font_color", Color(0.93, 0.86, 0.68))
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(control)
	return h

func sync(quality: int, fov: float, sens: float) -> void:
	_quality.select(quality)
	_fov.set_value_no_signal(fov)
	_fov_val.text = "%d°" % int(fov)
	_sens.set_value_no_signal(sens)
	_full.set_pressed_no_signal(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)

func is_open() -> bool:
	return _panel.visible or _paused_label.visible

## A line under the buttons (whether the game was saved).
func say(what: String) -> void:
	_said.text = what

func open_settings() -> void:
	say("The game saves itself as you go.")
	_paused_label.visible = false
	_panel.visible = true
	_stop()

func toggle_pause() -> void:
	if _panel.visible:
		return
	if _paused_label.visible:
		close()
	else:
		_paused_label.visible = true
		_stop()

func _stop() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func close() -> void:
	_panel.visible = false
	_paused_label.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.physical_keycode == KEY_ESCAPE and _panel.visible:
		close()
		get_viewport().set_input_as_handled()
	elif e.physical_keycode == KEY_P and _paused_label.visible:
		close()
		get_viewport().set_input_as_handled()
