## The small card with the hint that would help just now (core/hints.gd): at the left of the view, out of
## the way of the compass and the talk, fading in and out. What has been learnt is kept with the
## player's settings, so that a second tale does not teach it again.
class_name HintCard
extends PanelContainer

const WIDE := 400.0
const LOOKS := 0.25          # seconds between looks at what is going on

var hints := Hints.new()
var hero: Hero
var director: FightDirector
var story: Story
var _words: Label
var _since := 0.0
var _walked := 0.0
var _was := Vector3.INF
var _did := {}
var _kept := 0
var _zoom := NAN

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(HudLook.WOOD_BOTTOM, 0.82)
	sb.border_color = HudLook.BRASS
	sb.border_width_left = 3
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(14)
	add_theme_stylebox_override("panel", sb)
	position = Vector2(28, 150)
	custom_minimum_size.x = WIDE
	_words = Label.new()
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = WIDE - 31.0
	_words.add_theme_font_override("font", HudLook.serif())
	_words.add_theme_font_size_override("font_size", 19)
	_words.add_theme_color_override("font_color", HudLook.INK)
	add_child(_words)
	modulate.a = 0.0
	hints.from_data(SettingsStore.get_value("hints", {}))
	_kept = hash(hints.to_data())

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		for k: Array in [[KEY_J, "journal"], [KEY_M, "map"], [KEY_I, "bag"], [KEY_TAB, "bag"], [KEY_K, "skills"], [KEY_Q, "eat"], [KEY_C, "sneak"], [KEY_CTRL, "sneak"], [KEY_R, "draw"], [KEY_B, "draw"], [KEY_V, "horse"], [KEY_ALT, "guard"]]:
			if e.physical_keycode == k[0]:
				_did["did_" + k[1]] = true

func facts() -> Dictionary:
	var f := _did.duplicate()
	var here := hero.global_position
	if _was != Vector3.INF and here.distance_to(_was) < 6.0:
		_walked += here.distance_to(_was)
	_was = here
	if is_nan(_zoom):
		_zoom = hero.zoom
	var fighting := director != null and director.any_fighting()
	var drawn := hero._body.is_drawn() or hero._body.is_bow_out()
	f.fighting = fighting
	f.drawn = drawn
	f.sheathed = not drawn
	f.free = not fighting
	f.walked = _walked > 60.0
	f.did_walk = _walked > 25.0
	f.did_zoom = not is_equal_approx(_zoom, hero.zoom)
	f.did_guard = f.get("did_guard", false) or fighting and hero.fighter.act == Fighter.Act.BLOCK
	f.hurt = hero.fighter.health < hero.fighter.health_max * 0.7
	f.swimming = hero.swimming.on
	f.on_foot = not hero.riding
	f.own_horse = hero.steed != null
	f.foe_near = director != null and not fighting and director.foes.any(func(x: Node3D) -> bool: return x.visible and not x.is_down() and x.global_position.distance_to(here) < 45.0)
	if story:
		var q := story.followed()
		f.errand = not q.is_empty()
		f.far = f.errand and q.pos is Vector3 and Vector2(q.pos.x - here.x, q.pos.z - here.z).length() > 250.0
		f.new_gear = story.state.items.keys().any(func(id: String) -> bool: return Gear.is_gear(id) and not story.state.worn.values().has(id) or id in ["salve", "arrow_sheaf"])
		f.learnt = Skills.ORDER.any(func(id: String) -> bool: return Skills.level(story.state.skills, id) > Skills.level(_first_skills(), id))
		f.food = Quarry.best_meal(story.state.items) != ""
	return f

func _first_skills() -> Dictionary:
	return Skills.begin(story.state.people, story.state.calling)

func _process(dt: float) -> void:
	if hero == null:
		return
	_since += dt
	if _since >= LOOKS:
		var text := hints.step(_since, facts())
		_since = 0.0
		if text != "" and text != _words.text:
			_words.text = text
			reset_size()
		var now := hash(hints.to_data())
		if now != _kept:
			_kept = now
			SettingsStore.set_value("hints", hints.to_data())
	modulate.a = move_toward(modulate.a, 1.0 if hints.now != "" else 0.0, dt * 2.5)
