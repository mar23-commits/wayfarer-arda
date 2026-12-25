## The screen while playing (spec section 10, option B, carved wood and gold):
## - top: the compass band with places and foes near; the line "New place found: ..." under it;
## - bottom: Breath (Stamina) left, Health middle, Spirit right; the twelve hotkey slots under them;
## - the E prompt above the bars, a line for what was just said or done, the sneak eye, the crosshair.
## Breath and Health fade away when full and calm; nothing on screen the player does not need.
class_name GameHud
extends CanvasLayer

var hero: Hero
var director: FightDirector
var sky: SkyRig
var story: Story
var _quest: Label
var _compass: CompassBand
var _found: Label
var _found_time := 0.0
var found_ids := {}         # the places the hero has found (core/places.gd), and where they stood then
var seen := Travels.nothing_seen()      # the land the map shows (core/travels.gd)
var own_mark := Vector2.INF              # set on the map
var _prompt: Label
const MARGIN := 0.18     # text lines keep this share of the width clear on each side
var _line: Label
var _line_time := 0.0
var _breath: CarvedBar
var _health: CarvedBar
var _spirit: CarvedBar
var _health_text: Label
var _bars: Control
var _keys: HotkeyBar
var _eye: SneakEye
var _cross: Crosshair
var _bars_alpha := 0.0

func _ready() -> void:
	_compass = CompassBand.new()
	_compass.anchor_left = 0.5
	_compass.anchor_right = 0.5
	_compass.offset_left = -CompassBand.W * 0.5
	_compass.offset_right = CompassBand.W * 0.5
	_compass.offset_top = 16
	_compass.offset_bottom = 16 + CompassBand.H
	add_child(_compass)
	_quest = _text_line(17)
	_quest.anchor_left = MARGIN
	_quest.anchor_right = 1.0 - MARGIN
	_quest.offset_top = 74
	_quest.offset_bottom = 98
	_found = _text_line(16)
	_found.anchor_left = MARGIN
	_found.anchor_right = 1.0 - MARGIN
	_found.offset_top = 102
	_found.offset_bottom = 124
	_bars = Control.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.anchor_right = 1.0
	_bars.anchor_top = 1.0
	_bars.anchor_bottom = 1.0
	_bars.offset_top = -132
	_bars.offset_bottom = -100
	add_child(_bars)
	_breath = _bar(Color(0.65, 0.82, 0.54), Color(0.31, 0.54, 0.23), "left", 300, 16)
	_breath.anchor_left = 0.0
	_breath.offset_left = 40
	_breath.offset_right = 340
	_health = _bar(Color(0.94, 0.47, 0.41), Color(0.63, 0.16, 0.13), "centre", 380, 20)
	_health.anchor_left = 0.5
	_health.anchor_right = 0.5
	_health.offset_left = -190
	_health.offset_right = 190
	_spirit = _bar(Color(0.67, 0.61, 0.94), Color(0.35, 0.28, 0.66), "right", 300, 16)
	_spirit.anchor_left = 1.0
	_spirit.anchor_right = 1.0
	_spirit.offset_left = -340
	_spirit.offset_right = -40
	_health_text = _text_line(14, HudLook.caps())
	_health_text.anchor_right = 1.0
	_health_text.anchor_top = 1.0
	_health_text.anchor_bottom = 1.0
	_health_text.offset_top = -156
	_health_text.offset_bottom = -134
	_keys = HotkeyBar.new()
	_keys.anchor_left = 0.5
	_keys.anchor_right = 0.5
	_keys.anchor_top = 1.0
	_keys.anchor_bottom = 1.0
	_keys.offset_left = -HotkeyBar.width() * 0.5
	_keys.offset_right = HotkeyBar.width() * 0.5
	_keys.offset_top = -88
	_keys.offset_bottom = -16
	add_child(_keys)
	_prompt = _text_line(20, HudLook.caps())
	_prompt.anchor_left = MARGIN
	_prompt.anchor_right = 1.0 - MARGIN
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_top = -196
	_prompt.offset_bottom = -168
	_line = _text_line(19)
	_line.anchor_left = MARGIN
	_line.anchor_right = 1.0 - MARGIN
	_line.anchor_top = 1.0
	_line.anchor_bottom = 1.0
	_line.offset_top = -300
	_line.offset_bottom = -204
	_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_eye = SneakEye.new()
	_eye.anchor_left = 0.5
	_eye.anchor_right = 0.5
	_eye.anchor_top = 1.0
	_eye.anchor_bottom = 1.0
	_eye.offset_left = -36
	_eye.offset_right = 36
	_eye.offset_top = -172
	_eye.offset_bottom = -136
	add_child(_eye)
	_cross = Crosshair.new()
	_cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cross)

func _bar(top: Color, bottom: Color, grow: String, w: float, h: float) -> CarvedBar:
	var b := CarvedBar.new()
	b.top = top
	b.bottom = bottom
	b.grow = grow
	b.bar_h = h
	b.anchor_top = 0.0
	b.anchor_bottom = 1.0
	_bars.add_child(b)
	return b

func _text_line(size: int, font: Font = null) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Rule: no HUD line may run off the screen. Lines keep to the middle of the view and wrap.
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("outline_size", 6)      # (read over snow, stubble and sky alike)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.035, 0.02, 0.7))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font if font else HudLook.serif())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 3)
	add_child(l)
	return l

## Writes a line in the middle of the view for a few seconds (a farewell, an art's name...).
func say(text: String, secs := 3.5) -> void:
	_line.text = text
	_line_time = secs

func _process(dt: float) -> void:
	if hero == null:
		return
	var f := hero.fighter
	# Bars: Breath and Health fade in when not full or in a fight; Spirit shows with them.
	var calm := f.health >= f.health_max and f.breath >= Fighter.BREATH_MAX and f.act == Fighter.Act.IDLE \
		and hero.arts.spirit >= Arts.SPIRIT_MAX and not (director and director.any_fighting())
	_bars_alpha = move_toward(_bars_alpha, 0.0 if calm else 1.0, dt * (0.7 if calm else 4.0))
	_bars.modulate.a = _bars_alpha
	_health_text.modulate.a = _bars_alpha
	_breath.max_value = Fighter.BREATH_MAX
	_breath.value = f.breath
	_health.max_value = f.health_max
	_health.value = f.health
	_spirit.max_value = Arts.SPIRIT_MAX
	_spirit.value = hero.arts.spirit
	for b in [_breath, _health, _spirit]:
		b.queue_redraw()
	_health_text.text = "Health %d / %d" % [ceili(f.health), int(f.health_max)]
	_keys.arts = hero.arts
	_prompt.text = hero.use_prompt
	if hero.last_art_note != "":
		say(hero.last_art_note, 0.2)
	_line_time -= dt
	_line.visible = _line_time > 0.0
	_cross.set_state(hero._body.is_bow_out(), hero.draw_amount, hero.quiver)
	_compass_step(dt)
	if director:
		var levels: Array = []
		for foe in director.foes:
			if foe.visible and not foe.is_down():
				levels.append(foe.awareness)
		_eye.set_state(hero.sneaking, Awareness.eye_open(levels))

func _compass_step(dt: float) -> void:
	_compass.facing = Compass.facing(hero.yaw)
	var here := Vector2(hero.global_position.x, hero.global_position.z)
	if sky:
		_compass.night = sky.clock.is_night()
		var d := Places.date(sky.clock.day_of_year)
		_compass.date_text = "%d %s · %s" % [d[0], d[1], Places.season(sky.clock.day_of_year)]
	if not (sky and sky.indoors):
		Travels.see(seen, here)
	for id in Places.newly_found(here, found_ids) if not (sky and sky.indoors) else []:
		found_ids[id] = here      # (a spot one can stand on, and come back to)
		for pl: Dictionary in Places.all():
			if pl.id == id:
				_found.text = "New place found: %s" % pl.name
				_found_time = 4.0
	_found_time -= dt
	_found.visible = _found_time > 0.0
	var marks: Array = []
	for pl: Dictionary in Places.all():
		var to: Vector2 = pl.pos - here
		if to.length() > Places.SHOW_WITHIN or to.length() < float(pl.found_within) * 0.6:   # not while you stand in it
			continue
		var x := Compass.place(_compass.facing, Compass.bearing(to))
		if not is_nan(x):
			marks.append({"kind": pl.kind, "x": x, "shade": 1.0 if found_ids.has(pl.id) else 0.45})
	if director:
		for foe in director.foes:
			if not foe.visible or foe.is_down():
				continue
			var to := Vector2(foe.global_position.x, foe.global_position.z) - here
			var shade := Compass.foe_shade(to.length(), foe.awareness >= 1.0)
			var x := Compass.place(_compass.facing, Compass.bearing(to))
			if shade > 0.0 and not is_nan(x):
				marks.append({"kind": "foe", "x": x, "shade": shade})
	if own_mark != Vector2.INF:
		var x := Compass.place(_compass.facing, Compass.bearing(own_mark - here))
		if not is_nan(x) and own_mark.distance_to(here) > 8.0:
			marks.append({"kind": "mark", "x": x, "shade": 1.0})
	if hero.steed and not hero.riding:
		var to := Vector2(hero.steed.global_position.x, hero.steed.global_position.z) - here
		var x := Compass.place(_compass.facing, Compass.bearing(to))
		if not is_nan(x) and to.length() > 12.0:
			marks.append({"kind": "horse", "x": x, "shade": 0.9})
	# The quest you follow: a gold pin on the band, and its name, task and distance under it.
	_quest.text = ""
	if story:
		var q := story.followed()
		if not q.is_empty():
			var line := "%s  ·  %s" % [q.title, q.task]
			if q.pos != null:
				var p: Vector3 = q.pos
				var to := Vector2(p.x, p.z) - here
				line += "  ·  %d m" % int(to.length())
				var x := Compass.place(_compass.facing, Compass.bearing(to))
				if not is_nan(x) and to.length() > 3.0:
					marks.append({"kind": "quest", "x": x, "shade": 1.0})
			_quest.text = line
	_compass.marks = marks
