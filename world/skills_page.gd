## The skills (K): all eight, how far each has come, what trains it, and every rung of it, those reached and
## those to come. Nothing about them is hidden (core/skills.gd).
class_name SkillsPage
extends OpenPage

var _all: VBoxContainer
var _one: VBoxContainer
var _over := "blades"

func _build() -> void:
	closes_on = [KEY_ESCAPE, KEY_K]
	_all = list(1.0)
	_all.add_theme_constant_override("separation", 10)
	_one = list(1.0)

func _fill() -> void:
	_head.text = "What you know"
	var c := Skills.calling(state.calling)
	var p := Skills.people(state.people)
	_under.text = "%s and %s. %s Your calling's skills train half as fast again." % [p.name, String(c.name).to_lower(), p.gift]
	_foot.text = "Skills grow by use.   K or Esc closes."
	OpenPage.empty(_all)
	for id: String in Skills.ORDER:
		var at := float(state.skills.get(id, Skills.START))
		var own: bool = c.skills.has(id)
		var b := row("%s%s" % [Skills.ALL[id].name, "  ·  your calling" if own else ""], str(Skills.level(state.skills, id)), true, _show_one.bind(id), _show_one.bind(id))
		_all.add_child(b)
		var bar := SkillBar.new()
		bar.at = at
		_all.add_child(bar)
	_show_one(_over)

func _show_one(id: String) -> void:
	_over = id
	OpenPage.empty(_one)
	var s: Dictionary = Skills.ALL[id]
	var at := Skills.level(state.skills, id)
	_one.add_child(OpenPage.word("%s  %d" % [s.name, at], 28, HudLook.GOLD, HudLook.caps()))
	_one.add_child(OpenPage.word(s.by, 19, HudLook.INK))
	_one.add_child(OpenPage.word("As it grows: " + String(s.steady), 19, HudLook.INK))
	for i in Skills.RUNGS.size():
		var has: bool = at >= Skills.RUNGS[i]
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		_one.add_child(gap)
		_one.add_child(OpenPage.word("At %d%s" % [Skills.RUNGS[i], "  (yours)" if has else ""], 17, HudLook.GOLD if has else HudLook.DIM, HudLook.caps()))
		_one.add_child(OpenPage.word(s.rungs[i], 20, HudLook.INK if has else HudLook.DIM))

## A long groove with the four rungs marked on it.
class SkillBar extends Control:
	var at := 0.0
	func _init() -> void:
		custom_minimum_size = Vector2(0, 14)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(2, 2, size.x - 4, 8)
		draw_rect(r, Color(0.05, 0.035, 0.025))
		draw_rect(Rect2(r.position, Vector2(r.size.x * at / Skills.MOST, r.size.y)), HudLook.BRASS)
		for g: int in Skills.RUNGS:
			var x := r.position.x + r.size.x * g / Skills.MOST
			draw_line(Vector2(x, 0), Vector2(x, 12), HudLook.GOLD if at >= g else HudLook.DIM.darkened(0.4), 2.0)
		draw_rect(r, HudLook.BRASS.darkened(0.45), false, 1.0)
