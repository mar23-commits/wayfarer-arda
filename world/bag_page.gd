## The bag (I or Tab): all that the hero carries, by kind, and the hero beside it wearing what is worn. A click
## puts a piece on or takes it off, rubs in a salve, eats, or fills the quiver. What everything does and what the
## hero comes to with it stand beside the list, so nothing has to be worked out.
class_name BagPage
extends OpenPage

const KINDS := [["gear", "To wear and bear"], ["use", "To use"], ["food", "To eat"], ["trade", "To sell"], ["tale", "Of your errands"]]

var eat: Callable               # (meal id) -> void: world/herds.gd
var _things: VBoxContainer
var _what: VBoxContainer
var _stage: HeroStage
var _view: SubViewport
var _over := ""

func _build() -> void:
	closes_on = [KEY_ESCAPE, KEY_I, KEY_TAB]
	_things = list(1.15)
	var mid := SubViewportContainer.new()
	mid.stretch = true
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_stretch_ratio = 0.9
	mid.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion and e.button_mask != 0 and _stage:
			_stage.turn += e.relative.x * 0.008)
	_body.add_child(mid)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mid.add_child(_view)
	_what = list(0.8)
	shut.connect(func():
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if _stage:      # (nobody stands in the dark behind a closed page)
			_stage.queue_free()
			_stage = null)

func _fill() -> void:
	_head.text = "Your bag"
	var c := Skills.calling(state.calling)
	_under.text = "%s and %s.  %s" % [Skills.people(state.people).name, String(c.name).to_lower(), "%d silver pennies." % state.gold if state.gold != 1 else "One silver penny."]
	_foot.text = "Click to wear, to take off, or to use.   I or Esc closes."
	OpenPage.empty(_things)
	for k: Array in KINDS:
		var ids: Array = state.items.keys().filter(func(id: String) -> bool: return int(state.items[id]) > 0 and Gear.kind_of(id) == k[0])
		if ids.is_empty():
			continue
		if k[0] == "gear":
			ids.sort_custom(func(a: String, b: String) -> bool: return Gear.SLOTS.find(Gear.ALL[a].slot) * 100 - Gear.price(a) < Gear.SLOTS.find(Gear.ALL[b].slot) * 100 - Gear.price(b))
		else:
			ids.sort()
		_things.add_child(OpenPage.word(k[1], 21, HudLook.GOLD, HudLook.caps()))
		for id: String in ids:
			var n := int(state.items[id])
			var worn: bool = state.worn.values().has(id)
			var says := _capital(Gear.plain_name(id))
			_things.add_child(row(says + ("" if n == 1 else "  (%d)" % n), "worn" if worn else "", k[0] != "tale" and k[0] != "trade", use_it.bind(id), _show_what.bind(id)))
	if _stage == null and hero and hero._body and DisplayServer.get_name() != "headless":
		_stage = HeroStage.new()
		_view.add_child(_stage)
		_stage.show_hero(_look())
		_stage.hero.give_sword()
		_stage.hero.give_bow()
		_stage.look_at_part("Body", true)
	if _stage:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		GearLook.dress(_stage.hero, state.worn, state.people)
	_show_what(_over)

func _look() -> Dictionary:
	return hero._body.look if not hero._body.look.is_empty() else HeroShape.plain("man", HeroLook.now("man"))

static func _capital(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)

## The thing under the mouse, and what the hero comes to.
func _show_what(id: String) -> void:
	_over = id if int(state.items.get(id, 0)) > 0 else ""
	OpenPage.empty(_what)
	if _over != "":
		_what.add_child(OpenPage.word(_capital(Gear.name_of(id)), 24, HudLook.GOLD))
		if Gear.does(id) != "":
			_what.add_child(OpenPage.word(Gear.does(id) + ".", 18, HudLook.INK))
		if Gear.is_gear(id):
			_what.add_child(OpenPage.word(Gear.ALL[id].says, 18, HudLook.DIM))
			var line := compare(state, id)
			if line != "":
				_what.add_child(OpenPage.word(line, 18, HudLook.INK))
		if Gear.price(id) > 0:
			_what.add_child(OpenPage.word("Worth %d" % Gear.price(id), 16, HudLook.DIM))
		var gap := Control.new()
		gap.custom_minimum_size.y = 18
		_what.add_child(gap)
	_what.add_child(OpenPage.word("As you stand", 21, HudLook.GOLD, HudLook.caps()))
	for l: String in sums(state):
		_what.add_child(OpenPage.word(l, 18, HudLook.INK))

## What the hero comes to, in lines.
static func sums(s: QuestState) -> Array:
	var p := Prowess.new(s.people, s.calling, s.skills, s.worn)
	var out := ["Health %d" % roundi(p.health_max()), "Breath %d" % roundi(p.breath_max()), "Spirit %d" % roundi(p.spirit_max()),
		"A quick blow does %d harm" % roundi(p.weapon_damage()), "A full-drawn arrow does %d" % roundi(Archery.damage(1.0) * p.bow_damage()),
		"Armour turns %d parts in a hundred" % roundi(p.armour_share() * 100.0)]
	if p.burdened():
		out.append("Your armour is heavy: it costs you Breath, and it is heard")
	return out

## What would change if this were put on ("" when it is on, or nothing would).
static func compare(s: QuestState, id: String) -> String:
	var slot: String = Gear.ALL[id].slot
	if s.worn.get(slot, "") == id:
		return ""
	var with: Dictionary = s.worn.duplicate()
	with[slot] = id
	var a := Prowess.new(s.people, s.calling, s.skills, s.worn)
	var b := Prowess.new(s.people, s.calling, s.skills, with)
	var parts: Array = []
	for one: Array in [["harm", a.weapon_damage(), b.weapon_damage()], ["arrow harm", Archery.damage(1.0) * a.bow_damage(), Archery.damage(1.0) * b.bow_damage()],
			["armour", a.armour_share() * 100.0, b.armour_share() * 100.0], ["ease on your guard", (1.0 - a.guard_cost()) * 100.0, (1.0 - b.guard_cost()) * 100.0]]:
		var by := roundi(one[2]) - roundi(one[1])
		if by != 0:
			parts.append("%s %s%d" % [one[0], "+" if by > 0 else "", by])
	return "" if parts.is_empty() else "If you wear it: " + ", ".join(parts)

## What a click does.
func use_it(id: String) -> void:
	match Gear.kind_of(id):
		"gear":
			var slot: String = Gear.ALL[id].slot
			if state.worn.get(slot, "") == id:
				if not Gear.take_off(slot, state.worn):
					_foot.text = "You do not go without one. Click another to change it."
					return
			else:
				Gear.put_on(id, state.items, state.worn)
			if hero:
				hero.refresh()
		"use":
			var why := hero.use_goods(id) if hero else ""
			if why != "":
				_foot.text = why
				return
		"food":
			if eat.is_valid():
				eat.call(id)
		_:
			return
	_fill()
