## The feast at the end of the tale (core/ending.gd): a parchment page read out at the supper in
## the Party Field after the ride home from the Havens. Every finished quest's ending, then "What
## became of them". Opening it stops time; play goes on afterwards.
class_name FeastPage
extends CanvasLayer

var _panel: PanelContainer
var _text: RichTextLabel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 6
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HudLook.parchment())
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(820, 600)
	_panel.offset_left = -410
	_panel.offset_right = 410
	_panel.offset_top = -300
	_panel.offset_bottom = 300
	add_child(_panel)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = true
	_text.add_theme_font_override("normal_font", HudLook.serif())
	_text.add_theme_font_override("bold_font", HudLook.caps())
	_text.add_theme_font_override("italics_font", HudLook.serif())
	_text.add_theme_font_size_override("normal_font_size", 19)
	_text.add_theme_font_size_override("bold_font_size", 21)
	_text.add_theme_color_override("default_color", HudLook.PARCHMENT_INK)
	_panel.add_child(_text)
	visible = false

func is_open() -> bool:
	return visible

static func page_text(st: QuestState) -> String:
	var t := "[center][b]The Feast in the Party Field[/b][/center]\n\n"
	t += "[i]A week after the Havens, on a clear autumn evening, the whole of Hobbiton and Bywater sits down at long tables under the silver tree. When the eating is done, Sam stands up, very red, and asks the Bree-lander to tell them how it all went, from the beginning. And so it is told.[/i]\n\n"
	for r: Array in Ending.readings(st):
		t += "[b]%s[/b]\n%s\n\n" % [String(r[0]).replace("[", "("), String(r[1]).replace("[", "(")]
	t += "[center][b]What became of them[/b][/center]\n\n"
	for line: String in Ending.what_became(st):
		t += "%s\n\n" % line.replace("[", "(")
	return t + "[center][i]The tale is told. The Road goes on: Esc to close.[/i][/center]"

func open_feast(st: QuestState) -> void:
	_text.text = page_text(st)
	_text.scroll_to_line(0)
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		visible = false
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
