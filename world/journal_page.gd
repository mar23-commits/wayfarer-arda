## The journal (J): a parchment page with the quests you are on and the ones you have finished,
## each with what you know now or how it ended. Opening it stops time (spec section 8).
class_name JournalPage
extends CanvasLayer

var story: Story
var _panel: PanelContainer
var _text: RichTextLabel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HudLook.parchment())
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(760, 520)
	_panel.offset_left = -380
	_panel.offset_right = 380
	_panel.offset_top = -260
	_panel.offset_bottom = 260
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

func toggle() -> void:
	if Sounds.now and Sounds.now.hero:
		Sounds.play("page", Sounds.now.hero.global_position + Vector3.UP * 1.5)
	if story and story.hud:
		story.hud.visible = visible      # (a page hides the HUD)
	if visible:
		visible = false
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	_fill()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _fill() -> void:
	var t := "[center][b]Journal[/b][/center]\n\n"
	var list: Array = story.state.journal() if story else []
	if list.is_empty():
		t += "[i]Nothing written yet. Folk in Bree may have work for someone who asks.[/i]\n\n"
	for j: Dictionary in list:
		var title := String(j.title).replace("[", "(")
		var text := String(j.text).replace("[", "(")
		t += "[b]%s[/b]%s\n%s\n\n" % [title, "   (done)" if j.done else "", text]
	if story:
		t += "[i]Purse: %d pennies[/i]" % story.state.gold
	_text.text = t + "\n\n[center][i]J or Esc to close[/i][/center]"

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_J, KEY_ESCAPE]:
		toggle()
		get_viewport().set_input_as_handled()
