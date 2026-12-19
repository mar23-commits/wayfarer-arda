## The talk page (spec section 6, "Talk"): a parchment page at the foot of the view with the
## person's name, what they say, and your questions. New questions first, asked ones greyed and
## marked "(asked)" after them, one goodbye last (core/talk.gd keeps those rules). Number keys pick
## a line too. Talking stops time.
class_name TalkPage
extends CanvasLayer

signal closed(farewell: String)

var talk: Talk
var _panel: PanelContainer
var _who: Label
var _said: Label
var _list: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HudLook.parchment())
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -380
	_panel.offset_right = 380
	_panel.offset_bottom = -30
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_who = Label.new()
	_who.add_theme_font_override("font", HudLook.caps())
	_who.add_theme_font_size_override("font_size", 22)
	_who.add_theme_color_override("font_color", Color(0.45, 0.16, 0.08))
	box.add_child(_who)
	_said = Label.new()
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.custom_minimum_size = Vector2(700, 0)
	_said.add_theme_font_override("font", HudLook.serif())
	_said.add_theme_font_size_override("font_size", 21)
	_said.add_theme_color_override("font_color", HudLook.PARCHMENT_INK)
	box.add_child(_said)
	var rule := ColorRect.new()
	rule.color = Color(0.45, 0.3, 0.15, 0.5)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	box.add_child(_list)
	visible = false

## Opens the page for a talk. The world stops until goodbye.
func open(t: Talk) -> void:
	talk = t
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()

func is_open() -> bool:
	return visible

func _refresh() -> void:
	_who.text = String(talk.data.get("who", ""))
	_said.text = talk.said
	for c in _list.get_children():
		c.queue_free()
	var n := 1
	for ch: Dictionary in talk.choices():
		var b := Button.new()
		b.text = "%d.  %s" % [n, ch.text]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", HudLook.serif())
		b.add_theme_font_size_override("font_size", 19)
		var col := Color(0.42, 0.36, 0.28) if ch.asked else Color(0.28, 0.12, 0.05)
		b.add_theme_color_override("font_color", col)
		b.add_theme_color_override("font_hover_color", Color(0.6, 0.18, 0.06))
		b.add_theme_color_override("font_pressed_color", Color(0.6, 0.18, 0.06))
		var id: String = ch.id
		b.pressed.connect(func(): _choose(id))
		_list.add_child(b)
		n += 1

func _choose(id: String) -> void:
	talk.choose(id)
	if talk.ended:
		visible = false
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		closed.emit(talk.said)
		return
	_refresh()

func _unhandled_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	var ch := talk.choices()
	var k: int = e.physical_keycode
	if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < ch.size():
		_choose(ch[k - KEY_1].id)
	elif k == KEY_ESCAPE or k == KEY_E:
		_choose(Talk.GOODBYE)   # the one way out is goodbye, also from the keys
	get_viewport().set_input_as_handled()
