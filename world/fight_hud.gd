## Health and Breath bars and the sneak eye (a plain stand-in until the carved-wood HUD of stage 5). They show while
## fighting or while either bar is not full.
class_name FightHud
extends CanvasLayer

var fighter: Fighter
var director: FightDirector
var hero: Hero
var _eye: SneakEye
var _cross: Crosshair
var _health: ProgressBar
var _breath: ProgressBar
var _box: VBoxContainer
var _keys: HotkeyBar

func _ready() -> void:
	_box = VBoxContainer.new()
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = -160
	_box.offset_right = 160
	_box.offset_top = -128
	_box.offset_bottom = -88
	add_child(_box)
	_health = _bar(Color(0.62, 0.12, 0.1))
	_breath = _bar(Color(0.25, 0.5, 0.22))
	_eye = SneakEye.new()
	_eye.anchor_left = 0.5
	_eye.anchor_right = 0.5
	_eye.anchor_top = 1.0
	_eye.anchor_bottom = 1.0
	_eye.offset_left = -36
	_eye.offset_right = 36
	_eye.offset_top = -176
	_eye.offset_bottom = -140
	add_child(_eye)
	_cross = Crosshair.new()
	_cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cross)
	_keys = HotkeyBar.new()
	_keys.anchor_left = 0.5
	_keys.anchor_right = 0.5
	_keys.anchor_top = 1.0
	_keys.anchor_bottom = 1.0
	_keys.offset_left = -300
	_keys.offset_right = 300
	_keys.offset_top = -76
	_keys.offset_bottom = -16
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_keys)

func _bar(c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(320, 12)
	var fill := StyleBoxFlat.new()
	fill.bg_color = c
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.06, 0.04, 0.6)
	bg.set_corner_radius_all(3)
	bg.border_color = Color(0.75, 0.62, 0.3, 0.8)
	bg.set_border_width_all(1)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	_box.add_child(b)
	return b

func _process(_dt: float) -> void:
	if hero != null and director != null:
		var levels: Array = []
		for f in director.foes:
			if f.visible and not f.is_down():
				levels.append(f.awareness)
		_eye.set_state(hero.sneaking, Awareness.eye_open(levels))
	if hero != null:
		_cross.set_state(hero._body.is_bow_out(), hero.draw_amount, hero.quiver)
		_keys.arts = hero.arts
		_keys.note = hero.last_art_note
	if fighter == null:
		return
	_health.max_value = fighter.health_max
	_health.value = fighter.health
	_breath.max_value = Fighter.BREATH_MAX
	_breath.value = fighter.breath
	_box.visible = fighter.health < fighter.health_max or fighter.breath < Fighter.BREATH_MAX or fighter.act != Fighter.Act.IDLE
