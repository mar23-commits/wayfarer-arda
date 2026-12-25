## A trader's board (core/traders.gd): what they have to the left with what they ask, what you have that they
## would buy to the right with what they give. One click, one thing. All of it is said beforehand.
class_name TradePage
extends OpenPage

var shop := ""
var _theirs: VBoxContainer
var _yours: VBoxContainer
var _what: Label

func _build() -> void:
	closes_on = [KEY_ESCAPE, KEY_E]
	_theirs = list(1.0)
	_yours = list(1.0)
	_what = OpenPage.word("", 19, HudLook.INK)
	_what.custom_minimum_size.y = 76
	_foot.get_parent().add_child(_what)
	_foot.get_parent().move_child(_what, _foot.get_index())
	var out := Button.new()
	out.text = "That is all, thank you"
	out.size_flags_horizontal = Control.SIZE_SHRINK_END
	out.pressed.connect(close)
	_foot.get_parent().add_child(out)

func trade(at: String) -> void:
	shop = at
	open()

func _fill() -> void:
	var s: Dictionary = Traders.SHOPS[shop]
	_head.text = s.name
	_under.text = "\"%s\"" % s.says
	_purse()
	for v: VBoxContainer in [_theirs, _yours]:
		OpenPage.empty(v)
	_theirs.add_child(OpenPage.word("For sale", 21, HudLook.GOLD, HudLook.caps()))
	for id: String in Traders.stock(shop, state.skills):
		var p := Traders.asked(id, state.skills)
		_theirs.add_child(row(BagPage._capital(Gear.plain_name(id)), "%d" % p, p <= state.gold, _buy.bind(id), _say.bind(id)))
	_yours.add_child(OpenPage.word("What you have that they would buy", 21, HudLook.GOLD, HudLook.caps()))
	var ids := state.items.keys().filter(func(id: String) -> bool: return int(state.items[id]) > 0 and Traders.buys(shop, id))
	ids.sort()
	for id: String in ids:
		var n := int(state.items[id])
		var worn: bool = state.worn.values().has(id)
		_yours.add_child(row(BagPage._capital(Gear.plain_name(id)) + ("" if n == 1 else "  (%d)" % n) + ("  ·  worn" if worn else ""), "%d" % Traders.given(id, state.skills), true, _sell.bind(id), _say.bind(id)))
	if ids.is_empty():
		_yours.add_child(OpenPage.word("Nothing, just now.", 19, HudLook.DIM))

func _purse() -> void:
	_foot.text = "Your purse: %d silver %s." % [state.gold, "penny" if state.gold == 1 else "pennies"]

func _say(id: String) -> void:
	var t := Gear.does(id)
	if Gear.is_gear(id):
		var c := BagPage.compare(state, id)
		t += ".  " + (c + ".  " if c != "" else "") + String(Gear.ALL[id].says)
	_what.text = t

func _buy(id: String) -> void:
	_done(Traders.buy(state, shop, id))

func _sell(id: String) -> void:
	_done(Traders.sell(state, shop, id))

func _done(why: String) -> void:
	if why == "":
		if hero:
			hero.refresh()
		_fill()
	else:
		_what.text = why
