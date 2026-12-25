## "Make your hero": the page before a new tale (and from the menu later) where the player makes their own hero:
## man or woman, every part of the body and the face on sliders, skin, eyes, hair, beard and the dyes of the
## clothes. What there is to choose stands in core/hero_shape.gd; world/hero_look.gd makes it so.
class_name Creator
extends CanvasLayer

signal done(look: Dictionary)      # {} when they went back

const WIDE := 640.0
const FIRST := "Beginnings"          # the people one comes of, and what one did before: only as a tale begins
const SAYS := {"Beginnings": "Beginnings", "Body": "Body", "Head": "Head", "Skin": "Skin", "Eyes": "Eyes", "Nose": "Nose", "Mouth": "Mouth", "Jaw": "Jaw and cheeks", "Ears": "Ears", "Hair": "Hair", "Clothes": "Clothes"}

var look: Dictionary
var stage: HeroStage
var page := "Body"
var go_says := "Begin the tale"
var _others := {}                   # the other body, as they left it
var _tabs := {}
var _bodies := {}
var _list: VBoxContainer
var _scroll: ScrollContainer
var _stale := false
var _rng := RandomNumberGenerator.new()
var _view: SubViewport
var _new := true                    # a hero who has not set out yet

## Shows the page over `parent` and waits: the look made, or {} when they went back.
static func ask(parent: Node, from := {}, go := "Begin the tale", new := true) -> Dictionary:
	var c := Creator.new()
	c._new = new
	c.go_says = go
	c.look = from
	parent.add_child(c)
	var out: Dictionary = await c.done
	c.queue_free()
	return out

## The plain hero of this people and this body; what they did before the tale stays with them.
static func plain(body: String, people := "men", calling := "wanderer") -> Dictionary:
	var d := HeroShape.plain_kin(body, people, HeroLook.now(body))
	d.calling = calling
	return d

func _plain() -> Dictionary:
	return plain(look.body, look.people, look.calling)

func _init() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()

func _exit_tree() -> void:
	get_tree().root.disable_3d = false

func _ready() -> void:
	get_tree().root.disable_3d = true      # (the land is not drawn behind the page)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if look.is_empty():
		look = plain("man")
	look = HeroShape.sound(look, HeroLook.now(look.get("body", "man")))
	var bg := ColorRect.new()
	bg.color = Color(0.13, 0.115, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.gui_input.connect(_on_view)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(box)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	box.add_child(_view)
	stage = HeroStage.new()
	_view.add_child(stage)
	_build()
	_show_page(FIRST if _new else "Body")
	stage.show_hero(look)
	stage.look_at_part(page, true)
	var hint := _word("Drag to turn. Wheel to come nearer.", 17, HudLook.DIM)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -36
	hint.offset_bottom = -26
	hint.offset_left = -36
	hint.offset_top = -26
	add_child(hint)

func _build() -> void:
	var side := PanelContainer.new()
	side.theme = HudLook.theme()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = WIDE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.07, 0.048, 0.97)
	back.border_color = HudLook.BRASS.darkened(0.3)
	back.border_width_right = 2
	back.content_margin_left = 40
	back.content_margin_right = 34
	back.content_margin_top = 34
	back.content_margin_bottom = 30
	side.add_theme_stylebox_override("panel", back)
	add_child(side)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	side.add_child(v)
	v.add_child(_word("Your hero", 40, HudLook.GOLD, HudLook.caps()))
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 10)
	for b: String in HeroShape.BODIES:
		var one := _button(HeroShape.BODIES[b].says, func(): _be(b))
		one.toggle_mode = true
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bodies[b] = one
		who.add_child(one)
	v.add_child(who)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	for p: String in ([FIRST] if _new else []) + HeroShape.PAGES:
		var t := _button(SAYS[p], func(): _show_page(p))
		t.toggle_mode = true
		_tabs[p] = t
		tabs.add_child(t)
	v.add_child(tabs)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	_scroll.add_child(_list)
	var mix := HBoxContainer.new()
	mix.add_theme_constant_override("separation", 10)
	for one: Array in [["By chance", _by_chance], ["This page as it was", _page_again], ["All as it was", _again]]:
		var b := _button(one[0], one[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mix.add_child(b)
	v.add_child(mix)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 10)
	last.add_child(_button("Back", func(): done.emit({})))
	var go := _button(go_says, func(): done.emit(look.duplicate(true)))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.add_theme_font_size_override("font_size", 24)
	last.add_child(go)
	v.add_child(last)
	go.grab_focus.call_deferred()

func _word(text: String, size: int, colour: Color, font: Font = HudLook.serif()) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

func _button(text: String, on: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(on)
	return b

# ------------------------------------------------------------------ the pages

func _show_page(p: String) -> void:
	var same := page == p
	page = p
	for t: String in _tabs:
		(_tabs[t] as Button).set_pressed_no_signal(t == p)
	for b: String in _bodies:
		(_bodies[b] as Button).set_pressed_no_signal(b == look.body)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if not same:
		_scroll.scroll_vertical = 0
	match p:
		FIRST:
			_beginnings()
		"Body":
			_slide("Height", "Short", "Tall", 0.0, 1.0, look.tall, 0.5, func(x): _set_one("tall", x))
		"Head":
			_choose("Shape", HeroShape.HEADS, "head")
		"Skin":
			_choose("Skin", HeroShape.SKINS[look.body], "skin")
			_slide("Colour", "Pale", "Dark", 0.0, 1.0, look.tone, 0.2, func(x): _set_one("tone", x))
		"Eyes":
			_swatches("Colour", HeroShape.EYES.map(func(e): return [e[1], Color(e[2][0], e[2][1], e[2][2]), e[0]]), look.eyes, func(x): _set_one("eyes", x))
			_choose("Brows", range(1, HeroShape.BROWS + 1).map(func(n): return [n, str(n)]), "brow")
		"Hair":
			_choose("Hair", HeroShape.HAIR, "hair")
			_swatches("Colour", HeroShape.HAIR_COLOURS.map(func(c): return [c[0], Color(minf(c[1][0] * 0.5, 0.92), minf(c[1][1] * 0.36, 0.86), minf(c[1][2] * 0.26, 0.8)) if not PersonLook.is_grey(Color(c[1][0], c[1][1], c[1][2])) else Color(c[1][0], c[1][1], c[1][2]) * (0.5 if c[1][0] < 1.3 else 0.63), c[1]]),
				look.hair_colour, func(x): _set_one("hair_colour", x))
			if look.body == "man" and not HeroShape.KIN.get(look.people, {}).get("no_beard", false):
				_choose("Beard", HeroShape.BEARDS, "beard")
		"Clothes":
			var c := CheckButton.new()
			c.text = "A cloak"
			c.button_pressed = look.wears_cloak
			c.toggled.connect(func(on): _set_one("wears_cloak", on))
			_list.add_child(c)
			for g: Array in HeroShape.CLOTHES:
				_swatches(g[1], HeroShape.DYES.map(func(d): return [d[0], Color(d[1][0], d[1][1], d[1][2]), d[1]]), look.clothes[g[0]], func(x):
					look.clothes[g[0]] = x
					_stale = true)
	for s: Array in HeroShape.sliders(p, look.body):
		_slide(s[2], s[3], s[4], -1.0, 1.0, look.shape[s[1]], _plain().shape[s[1]], func(x):
			look.shape[s[1]] = x
			_stale = true)
	if stage and not same:
		stage.look_at_part(p)
		if p == "Ears":
			stage.turn = 1.1
		elif p in ["Eyes", "Nose", "Mouth", "Jaw", "Head", "Skin"]:
			stage.turn = 0.35

## The first page: of which people, and what they did before the tale. What each brings is written out.
func _beginnings() -> void:
	_list.add_child(_word("Of which people", 19, HudLook.INK))
	_pick(Skills.PEOPLES, look.people, func(id: String):
		_others.clear()
		look = plain(look.body, id, look.calling))
	var p := Skills.people(look.people)
	_tell("%s %s" % [p.says, p.gift])
	_tell("Health %d, Breath %d, Spirit %d.%s" % [int(p.health), int(p.breath), int(p.spirit), _better(p.skills)])
	_list.add_child(_word("Before the tale", 19, HudLook.INK))
	_pick(Skills.CALLINGS, look.calling, func(id: String): look.calling = id)
	var c := Skills.calling(look.calling)
	_tell(c.says)
	_tell("%s They also train half as fast again." % _better(c.skills).strip_edges())
	var bag: Array = []
	for id: String in c.gear:
		if not Gear.name_of(id) in bag:
			bag.append(Gear.name_of(id))
	_tell("You carry an arming sword, a yew bow, %s, and %d pennies." % [", ".join(bag), int(c.gold)])

func _better(skills: Dictionary) -> String:
	var out: Array = []
	for id: String in skills:
		out.append("%s +%d" % [Skills.ALL[id].name, int(skills[id])])
	return "" if out.is_empty() else " " + ", ".join(out) + "."

func _tell(text: String) -> void:
	var l := _word(text, 18, HudLook.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)

func _pick(of: Dictionary, at: String, on: Callable) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for id: String in of:
		var b := _button(of[id].name, func():
			on.call(id)
			_stale = true
			_show_page(page))
		b.toggle_mode = true
		b.set_pressed_no_signal(id == at)
		flow.add_child(b)
	_list.add_child(flow)

func _set_one(k: String, x: Variant) -> void:
	look[k] = x
	_stale = true

func _slide(says: String, less: String, more: String, low: float, high: float, at: float, first: float, on: Callable) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var top := HBoxContainer.new()
	var name_ := _word(says, 19, HudLook.INK)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ends := _word(less, 15, HudLook.DIM)
	top.add_child(ends)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(name_)
	top.add_child(_word(more, 15, HudLook.DIM))
	v.add_child(top)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.01
	s.set_value_no_signal(at)
	s.custom_minimum_size.y = 20
	s.tooltip_text = "Right button: as it was"
	s.value_changed.connect(on)
	s.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT:
				s.value = first
			elif e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:      # (the wheel moves the list, not a face)
				_scroll.scroll_vertical += 60 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60
				s.accept_event())
	s.scrollable = false
	v.add_child(s)
	_list.add_child(v)

func _choose(says: String, of: Array, key: String) -> void:
	_list.add_child(_word(says, 19, HudLook.INK))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	var all := ButtonGroup.new()
	for o: Array in of:
		var b := _button(o[1], func(): _set_one(key, o[0]))
		b.toggle_mode = true
		b.button_group = all
		b.set_pressed_no_signal(o[0] == look[key])
		flow.add_child(b)
	_list.add_child(flow)

## Little squares of colour: [name, colour shown, what is chosen].
func _swatches(says: String, of: Array, at: Variant, on: Callable) -> void:
	_list.add_child(_word(says, 19, HudLook.INK))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 7)
	flow.add_theme_constant_override("v_separation", 7)
	var all := ButtonGroup.new()
	for o: Array in of:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = all
		b.custom_minimum_size = Vector2(38, 38)
		b.tooltip_text = o[0]
		for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = o[1]
			box.draw_center = state != "focus"
			box.set_corner_radius_all(5)
			box.set_border_width_all(3 if state in ["pressed", "hover_pressed"] else 1)
			box.border_color = HudLook.GOLD if state != "normal" else Color(0, 0, 0, 0.6)
			b.add_theme_stylebox_override(state, box)
		b.set_pressed_no_signal(o[2] == at)
		b.pressed.connect(func(): on.call(o[2]))
		flow.add_child(b)
	_list.add_child(flow)

# ------------------------------------------------------------------ the larger choices

func _be(body: String) -> void:
	if body != look.body:
		_others[look.body] = look
		var worn := look
		look = _others.get(body, plain(body, worn.people, worn.calling))
		look.people = worn.people
		look.calling = worn.calling
		look.clothes = worn.clothes.duplicate()
		look.wears_cloak = worn.wears_cloak
		_stale = true
	_show_page(page)

func _by_chance() -> void:
	var worn := look
	look = HeroShape.by_chance(look.body, _rng, {"clothes": worn.clothes, "wears_cloak": worn.wears_cloak, "people": worn.people, "calling": worn.calling})
	_stale = true
	_show_page(page)

func _again() -> void:
	look = _plain()
	_stale = true
	_show_page(page)

const ON_PAGE := {"Body": ["tall"], "Head": ["head"], "Skin": ["skin", "tone"], "Eyes": ["eyes", "brow"], "Hair": ["hair", "hair_colour", "beard"], "Clothes": ["clothes", "wears_cloak"]}
func _page_again() -> void:
	var first := _plain()
	for k: String in ON_PAGE.get(page, []):
		look[k] = first[k]
	for s: Array in HeroShape.sliders(page, look.body):
		look.shape[s[1]] = first.shape[s[1]]
	_stale = true
	_show_page(page)

func _on_view(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		stage.turn += e.relative.x * 0.008
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
		stage.zoom = maxf(0.6, stage.zoom * 0.92)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		stage.zoom = minf(1.7, stage.zoom * 1.08)

func _process(_dt: float) -> void:
	if _stale:
		_stale = false
		stage.show_hero(look.duplicate(true))
	# (the hero stands in the middle of what the page leaves free)
	var wide := get_viewport().get_visible_rect().size
	stage.side = -WIDE / wide.y * 0.5
