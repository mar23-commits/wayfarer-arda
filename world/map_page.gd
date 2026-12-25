## The map (M): the land drawn in ink and thin washes (tools/map), clear where the hero has been and bare
## parchment where they have not. Drag to move it, the wheel to look closer. A place already found can be
## clicked and walked back to; the right button sets a mark of one's own, which the compass then shows.
class_name MapPage
extends CanvasLayer

signal travel(id: String)

const PICTURE := "res://assets/textures/map/arda_map.jpg"
const LEAST := 0.085             # drawn pixels to a metre
const MOST := 1.1
const PICK := 26.0

var hud: GameHud
var hero: Hero
var story: Story
var may_travel: Callable          # why not, or ""
var _panel: PanelContainer
var _sheet: Control
var _over: Control
var _foot: Label
var _go: Button
var _mid := Vector2.ZERO          # the place in the middle of the page
var _scale := 0.42
var _picked := ""
var _drag := false
var _moved := 0.0
var _seen_tex: ImageTexture
var _land: Texture2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	visible = false
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HudLook.parchment())
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top"]:
		_panel.set("offset_" + side, 50.0)
	for side: String in ["right", "bottom"]:
		_panel.set("offset_" + side, -50.0)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_sheet = Control.new()
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet.clip_contents = true
	_sheet.mouse_default_cursor_shape = Control.CURSOR_DRAG
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/map_sheet.gdshader")
	_sheet.material = m
	_sheet.draw.connect(_draw_land)
	_sheet.gui_input.connect(_on_input)
	v.add_child(_sheet)
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	_sheet.add_child(_over)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_foot = Label.new()
	_foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot.add_theme_font_override("font", HudLook.serif())
	_foot.add_theme_font_size_override("font_size", 20)
	_foot.add_theme_color_override("font_color", HudLook.PARCHMENT_INK)
	row.add_child(_foot)
	_go = Button.new()
	_go.text = "Walk there"
	_go.add_theme_font_override("font", HudLook.serif())
	_go.add_theme_font_size_override("font_size", 20)
	for state: String in ["normal", "hover", "pressed"]:
		var box := HudLook.wood(8, 2)
		box.set_content_margin_all(8)
		box.content_margin_left = 22
		box.content_margin_right = 22
		_go.add_theme_stylebox_override(state, box)
	_go.focus_mode = Control.FOCUS_NONE
	_go.pressed.connect(func():
		var id := _picked
		toggle()
		travel.emit(id))
	row.add_child(_go)

func is_open() -> bool:
	return visible

func toggle() -> void:
	if Sounds.now and Sounds.now.hero:
		Sounds.play("page", Sounds.now.hero.global_position + Vector3.UP * 1.5)
	visible = not visible
	get_tree().paused = visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
	hud.visible = not visible      # (a page hides the HUD)
	if not visible:
		return
	if _land == null:
		_land = load(PICTURE)
	var img := Image.create_from_data(Travels.NX, Travels.NZ, false, Image.FORMAT_L8, hud.seen)
	_seen_tex = ImageTexture.create_from_image(img)
	(_sheet.material as ShaderMaterial).set_shader_parameter("seen", _seen_tex)
	_mid = _here()
	_drag = false
	_pick("")

func _here() -> Vector2:
	return Vector2(hero.global_position.x, hero.global_position.z)

func to_page(p: Vector2) -> Vector2:
	return (p - _mid) * _scale + _sheet.size * 0.5

func to_land(at: Vector2) -> Vector2:
	return (at - _sheet.size * 0.5) / _scale + _mid

func _redraw() -> void:
	# Never lose the land off the page.
	var half := _sheet.size * 0.5 / _scale
	for a in 2:
		var lo := WorldLayout.MIN[a] + half[a]
		var hi := WorldLayout.MAX[a] - half[a]
		_mid[a] = clampf(_mid[a], lo, hi) if lo < hi else (WorldLayout.MIN[a] + WorldLayout.MAX[a]) * 0.5
	_sheet.queue_redraw()
	_over.queue_redraw()

func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed:
					var under := to_land(e.position)
					_scale = clampf(_scale * (1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18), LEAST, MOST)
					_mid = under - (e.position - _sheet.size * 0.5) / _scale
					_redraw()
			MOUSE_BUTTON_LEFT:
				_drag = e.pressed
				if e.pressed:
					_moved = 0.0
				elif _moved < 6.0:
					_pick(_place_at(e.position))
			MOUSE_BUTTON_RIGHT:
				if e.pressed:
					var p := to_land(e.position)
					hud.own_mark = Vector2.INF if hud.own_mark != Vector2.INF and hud.own_mark.distance_to(p) * _scale < PICK else p
					_redraw()
	elif e is InputEventMouseMotion and _drag:
		_moved += e.relative.length()
		_mid -= e.relative / _scale
		_redraw()

func _place_at(at: Vector2) -> String:
	var best := ""
	var near := PICK
	for pl: Dictionary in Places.all():
		var d := to_page(pl.pos).distance_to(at)
		if hud.found_ids.has(pl.id) and d < near:
			near = d
			best = pl.id
	return best

func _pick(id: String) -> void:
	_picked = id
	_go.visible = false
	_foot.text = "Click a place you have found to walk back there. The right button sets your own mark. M closes the map."
	for pl: Dictionary in Places.all():
		if pl.id == id:
			var to: Vector2 = hud.found_ids[id]
			var name := String(pl.name)
			name = name[0].to_upper() + name.substr(1)
			if _here().distance_to(to) < Travels.NEAR:
				_foot.text = "%s. You are here." % name
			else:
				var why: String = may_travel.call()
				_foot.text = "%s: %s %s.%s" % [name, Travels.hours_words(Travels.hours(_here(), to, hero.riding)), "in the saddle" if hero.riding else "on foot", "" if why == "" else "  " + why]
				_go.text = "Ride there" if hero.riding else "Walk there"
				_go.visible = why == ""
	_redraw()

func _draw_land() -> void:
	var a := to_page(WorldLayout.MIN)
	_sheet.draw_texture_rect(_land, Rect2(a, WorldLayout.EXTENT * _scale), false)

func _draw_over() -> void:
	var font := HudLook.serif()
	var ink := HudLook.PARCHMENT_INK
	var halo := Color(HudLook.PARCHMENT, 0.9)
	var used: Array[Rect2] = []
	var places := Places.all()
	places.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _weight(x) > _weight(y))
	for pl: Dictionary in places:
		var at := to_page(pl.pos)
		if not Rect2(Vector2.ZERO, _over.size).grow(80).has_point(at):
			continue
		if not hud.found_ids.has(pl.id):
			if pl.kind == "town":      # heard of, never seen
				_over.draw_string(font, at + Vector2(-6, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(ink, 0.45))
			continue
		var size := 24 if pl.kind == "town" else 19
		var name := String(pl.name).trim_prefix("the ")
		name = name[0].to_upper() + name.substr(1)
		var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var box := Rect2(at + Vector2(-w.x * 0.5, -14.0 - w.y), w)
		var clear := not used.any(func(r: Rect2) -> bool: return r.intersects(box))
		var picked: bool = pl.id == _picked
		_over.draw_circle(at, 6.5 if picked else 5.0, Color(0.6, 0.16, 0.1) if picked else ink)
		_over.draw_arc(at, 9.0, 0, TAU, 24, Color(0.6, 0.16, 0.1) if picked else Color(ink, 0.5), 1.6, true)
		if clear or picked:
			used.append(box)
			var base := Vector2(box.position.x, box.position.y + w.y * 0.8)
			_over.draw_string_outline(font, base, name, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, halo)
			_over.draw_string(font, base, name, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.5, 0.12, 0.07) if picked else ink)
	var q := story.followed() if story else {}
	if not q.is_empty() and q.pos != null:
		var at := _on_page(to_page(Vector2(q.pos.x, q.pos.z)))
		_pin(at, Color(0.86, 0.62, 0.16))
		used.append(Rect2(at - Vector2(8, 24), Vector2(16, 24)))
	if hud.own_mark != Vector2.INF:
		_pin(_on_page(to_page(hud.own_mark)), Color(0.28, 0.42, 0.55))
	# The hero: an arrow the way they look.
	var at := to_page(_here())
	var way := Vector2(-sin(hero.yaw), -cos(hero.yaw))
	var side := Vector2(-way.y, way.x)
	var arrow := PackedVector2Array([at + way * 17.0, at + side * 9.0 - way * 9.0, at - way * 4.0, at - side * 9.0 - way * 9.0])
	_over.draw_colored_polygon(arrow, Color(0.68, 0.13, 0.08))
	arrow.append(arrow[0])
	_over.draw_polyline(arrow, HudLook.PARCHMENT, 2.0, true)

func _weight(pl: Dictionary) -> float:
	return (1000.0 if pl.kind == "town" else 0.0) + float(pl.found_within)

func _on_page(at: Vector2) -> Vector2:
	return at.clamp(Vector2(14, 28), _over.size - Vector2(14, 6))

func _pin(at: Vector2, colour: Color) -> void:
	var pin := PackedVector2Array()
	for i in 17:
		var a := PI * 0.85 + (PI * 1.3) * i / 16.0
		pin.append(at + Vector2(cos(a), sin(a)) * 9.0 + Vector2(0, -17))
	pin.append(at)
	_over.draw_colored_polygon(pin, colour)
	pin.append(pin[0])
	_over.draw_polyline(pin, HudLook.PARCHMENT_INK, 1.8, true)
	_over.draw_circle(at + Vector2(0, -17), 3.0, HudLook.PARCHMENT_INK)

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_M, KEY_ESCAPE]:
		toggle()
		get_viewport().set_input_as_handled()
