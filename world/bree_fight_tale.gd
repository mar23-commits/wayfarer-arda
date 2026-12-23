## The Fight at Bree (core/bree_fight.gd): Ferny's friends waiting on the Road for a hero who faced
## Ferny down; at the West-gate, the hold at dusk; the southerners (and Ulbert's men, if he was paid
## off) coming in along the Road, until all are down or fled.
class_name BreeFightTale
extends Node

var hm: HeightMap
var hero: Node3D
var story: Story
const BAND := "bree_southerners"
const AMBUSH := "ferny_friends"
var _band: Array = []
var _ambush: Array = []
var _gate_folk: Array = []

func setup(heights: HeightMap, the_hero: Node3D, the_story: Story) -> void:
	hm = heights
	hero = the_hero
	story = the_story

func _down(list: Array) -> bool:
	return list.all(func(g): return not is_instance_valid(g) or (g as Foe).is_down() or (g as Foe).fleeing)

func _brigands(n: int) -> Array:
	var all: Array = Townsfolk.read_list("res://assets/people/brigands.json")
	var out: Array = []
	for k in n:
		out.append(all[k % all.size()])
	return out

## Harry, and Nat Rushlight if he went back to watch the Chetwood, behind the bar while it is held.
func _folk_at_gate(st: QuestState, hp: Vector2) -> void:
	var want := st.check({"quest": BreeFight.QUEST, "stage": ["hold", "after"]})
	var gate := BreeFight.gate()
	if want and _gate_folk.is_empty() and hp.distance_to(gate) > 25.0:
		var ids := ["harry"]
		if st.check({"quest": "archet_wolves", "outcome": "watch"}):
			ids.append("nat")
		for k in ids.size():
			var p := BreeFight.inside_gate(k)
			var look := BreeFight.west_of_gate(20.0) - p
			var person := story.place_shire_person(String(ids[k]), Vector3(p.x, hm.height(p.x, p.y), p.y), atan2(look.x, look.y), false)
			if person:
				_gate_folk.append(person)
	elif not want and not _gate_folk.is_empty() and hp.distance_to(gate) > 60.0:
		for p in _gate_folk:
			if is_instance_valid(p):
				p.queue_free()
		_gate_folk.clear()

func _process(_dt: float) -> void:
	if hero == null or story == null or story.state == null:
		return
	var st: QuestState = story.state
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var hour := story.sky.clock.hour if story.sky else 12.0
	var gate := BreeFight.gate()
	# On the Road: Ferny's friends, for the one who faced Ferny down behind his house.
	if st.check({"quest": BreeFight.QUEST, "stage": "go"}) and BreeFight.ambushed(st.flags) and not st.flags.has("bree_ambush_done"):
		var at := BreeFight.west_of_gate(BreeFight.AMBUSH_AT)
		if _ambush.is_empty() and hp.distance_to(at) < BreeFight.AMBUSH_NEAR:
			_ambush = story.director.add_band(get_parent(), _brigands(2), at + Vector2(0.0, -14.0), hm, AMBUSH, false)
			story.director.make_hostile(AMBUSH)
			st.apply([{"msg": "Two Men step out of the bushes beside the Road ahead, blades out. \"Bill Ferny sends his regards,\" one of them says. \"He said you'd come this way, sooner or later.\""}])
		elif not _ambush.is_empty() and _down(_ambush):
			st.apply([{"setFlag": "bree_ambush_done"}, {"msg": "The last of Ferny's friends is down or gone into the bushes. Ferny has a long memory. So has Bree."}])
	# At the West-gate: the hold begins.
	if st.check({"quest": BreeFight.QUEST, "stage": "go"}) and hp.distance_to(gate) < BreeFight.GATE_NEAR:
		st.apply([{"quest": BreeFight.QUEST, "stage": "hold"}, {"msg": "Harry Goatleaf is at the West-gate with a cudgel and a dozen Bree-folk behind the bar, hobbits and Men, with bows and pitchforks. \"You came!\" he says. \"They'll be along at dusk. They always come at dusk.\""}])
	_folk_at_gate(st, hp)
	if not st.check({"quest": BreeFight.QUEST, "stage": "hold"}):
		return
	if _band.is_empty() and BreeFight.dusk(hour) and hp.distance_to(gate) < BreeFight.HOLD_NEAR:
		var side := BreeFight.ulbert_side(st.flags)
		_band = story.director.add_band(get_parent(), _brigands(BreeFight.band_size(st.flags)), BreeFight.west_of_gate(BreeFight.COME_FROM), hm, BAND, false)
		story.director.make_hostile(BAND)
		var msg := "Lanterns on the Road, west of the gate, and then no lanterns: the southerners have put them out, and they are coming."
		if side == "away":
			msg += " Fewer than Harry feared. Somebody says Ulbert's men were asked, and would not come."
		elif side == "with_them":
			msg += " And among them, a scarred face you know: Ulbert, and his men from the Chetwood, with Barliman's money still in their purses."
		st.apply([{"msg": msg}])
	elif not _band.is_empty() and _down(_band):
		st.apply([{"quest": BreeFight.QUEST, "stage": "after"}, {"msg": "They break, and run back along the Road into the dark, and the Bree-folk behind the gate raise a ragged cheer, and then go quiet, looking for who is missing."}])
