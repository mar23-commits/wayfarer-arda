## What a friend wears, and what you could give them: a click gives a piece out of the bag, or takes one back.
class_name FellowGearPage
extends OpenPage

var who := ""
var _theirs: VBoxContainer
var _yours: VBoxContainer
var _what: VBoxContainer

func _build() -> void:
	_theirs = list(1.0)
	_yours = list(1.0)
	_what = list(0.8)

func of(id: String) -> void:
	who = id
	open()

func _fill() -> void:
	var f := Fellows.of(state, who)
	if f.is_empty():
		return
	var d: Dictionary = Fellows.ALL[who]
	_head.text = d.name
	_under.text = Fellows.boon_line(state, who)
	_foot.text = "Click to give a piece, or to take one back.   Esc closes."
	OpenPage.empty(_theirs)
	OpenPage.empty(_yours)
	_theirs.add_child(OpenPage.word("%s wears" % d.short, 21, HudLook.GOLD, HudLook.caps()))
	for slot: String in Gear.SLOTS:
		if not f.worn.has(slot):
			continue
		var fixed: bool = slot in ["blade", "bow"]
		_theirs.add_child(row(BagPage._capital(Gear.plain_name(f.worn[slot])), "" if fixed else "take back", not fixed, _take.bind(slot), _show.bind(f.worn[slot])))
	_yours.add_child(OpenPage.word("In your bag", 21, HudLook.GOLD, HudLook.caps()))
	var ids: Array = state.items.keys().filter(func(id: String) -> bool: return Gear.is_gear(id) and Gear.ALL[id].slot != "keepsake" and Fellows.spare(state, id) > 0)
	ids.sort_custom(func(a: String, b: String) -> bool: return Gear.SLOTS.find(Gear.ALL[a].slot) * 100 - Gear.price(a) < Gear.SLOTS.find(Gear.ALL[b].slot) * 100 - Gear.price(b))
	for id: String in ids:
		_yours.add_child(row(BagPage._capital(Gear.plain_name(id)), "give", true, _give.bind(id), _show.bind(id)))
	if ids.is_empty():
		_yours.add_child(OpenPage.word("Nothing that you do not wear yourself.", 18, HudLook.DIM))
	_show("")

func _show(id: String) -> void:
	OpenPage.empty(_what)
	if id != "":
		_what.add_child(OpenPage.word(BagPage._capital(Gear.name_of(id)), 24, HudLook.GOLD))
		_what.add_child(OpenPage.word(Gear.does(id) + ".", 18, HudLook.INK))
		_what.add_child(OpenPage.word(Gear.ALL[id].says, 18, HudLook.DIM))
	_what.add_child(OpenPage.word("As %s stands" % Fellows.ALL[who].short, 21, HudLook.GOLD, HudLook.caps()))
	for l: String in sums(state, who):
		_what.add_child(OpenPage.word(l, 18, HudLook.INK))

## What a friend comes to, in lines.
static func sums(s: QuestState, id: String) -> Array:
	var f := Fighter.new()
	var w: Dictionary = Fellows.of(s, id).worn
	Fellows.lay_on(f, id, w, s.skills)
	var out := ["Health %d" % roundi(f.health_max), "A blow does %d harm" % roundi(f.weapon_damage)]
	if Fellows.ALL[id].fights == "bow":
		out.append("An arrow does %d" % roundi(Archery.damage(0.8) * Fellows.shot(w, s.skills)))
	out.append("Armour turns %d parts in a hundred" % roundi(f.armour * 100.0))
	return out

func _give(id: String) -> void:
	Fellows.give(state, who, id)
	_fill()

func _take(slot: String) -> void:
	if not Fellows.take_back(state, who, slot):
		_foot.text = "They keep that, unless you have another for them."
		return
	_fill()
