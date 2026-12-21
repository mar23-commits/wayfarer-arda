## The Shire in the winter of 3019 (Tale.RUFFIANS): word comes to Rivendell after the Company has
## gone; over the Brandywine the Chief's Men are gathering. The landlord of the Green Dragon, his
## sister's stores, the gatherers at her door at dusk (Bill Ferny and the squint-eyed southerner,
## who went off to the Shire with the ruffians), and word carried to the Tooks at the Great Smials.
## The hero helps the Shire-folk in small ways and never ends the Men's hold: the four hobbits do
## that in November. Places from core/shire_plan.gd; talk in core/quest_book.gd.
class_name ShireTale
extends Node3D

const GATHER_FROM := 15.6      # the gatherers come at dusk (late January: the sun is down soon after 16)

var hm: HeightMap
var hero: Node3D
var story: Story
var _stores: Array = []        # [Node3D, flag]
var _gatherers: Array = []
var _was_word := false

func setup(heights: HeightMap, the_hero: Node3D, the_story: Story) -> void:
	hm = heights
	hero = the_hero
	story = the_story
	var ls := ShirePlan.landlord_spot(hm)
	var lp: Vector2 = ls[0]
	story.place_shire_person("dragon_landlord", Vector3(lp.x, hm.height(lp.x, lp.y), lp.y), float(ls[1]))
	var tp := ShirePlan.took_spot()
	story.place_shire_person("took", Vector3(tp.x, hm.height(tp.x, tp.y), tp.y), float(ShirePlan.smials().facing))
	# The stores on the step: two sacks and a side of bacon, gone once carried.
	var sack_mat := StandardMaterial3D.new()
	sack_mat.albedo_color = Color(0.72, 0.64, 0.5)
	sack_mat.roughness = 0.95
	var labels := ["a sack of meal", "a sack of meal", "a side of bacon"]
	var spots := ShirePlan.stores_spots(hm)
	for i in 3:
		var p: Vector2 = spots[i]
		var y := hm.height(p.x, p.y)
		var mi := MeshInstance3D.new()
		if i < 2:
			var cm := CapsuleMesh.new()
			cm.radius = 0.28
			cm.height = 0.9
			mi.mesh = cm
			mi.material_override = sack_mat
			mi.position = Vector3(p.x, y + 0.42, p.y)
		else:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.6, 0.18, 0.35)
			mi.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.85, 0.8, 0.7)
			mi.material_override = m
			mi.position = Vector3(p.x, y + 0.1, p.y)
		add_child(mi)
		_stores.append([mi, "stores_%d" % (i + 1)])
		story.add_clue("stores_%d" % (i + 1), labels[i], Vector3(p.x, y + 0.4, p.y), "pickup", "gatherers", "hide")

func _process(_dt: float) -> void:
	if hero == null or story == null or story.state == null:
		return
	var st: QuestState = story.state
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	# West of the Brandywine is the Shire (for the tale's beat).
	if hp.x < WorldLayout.brandywine_x(hp.y) - WorldLayout.BRANDYWINE_WIDTH * 0.5 - 20.0 and not st.flags.has("in_shire"):
		st.flags["in_shire"] = true
	# Word from the west, once the Company has gone.
	if st.check({"quest": "the_company", "done": true}) and st.check({"quest": "word_west", "notStarted": true}):
		st.apply([{"quest": "word_west", "stage": "go_west"},
			{"msg": "In the days after, two Rangers come up the valley from the south-west, grim and tired. There is trouble in the Shire, they say: Men from the south, and wagons going out laden."}])
	# The journey west, taken as a rest (as the winter was): the hero comes to the Brandywine
	# Bridge's east end, by day, some weeks on.
	if st.flags.has("journey_west") and not st.flags.has("journey_done"):
		st.flags["journey_done"] = true
		var at := ShirePlan.journey_end()
		hero.global_position = Vector3(at.x, hm.height(at.x, at.y) + 0.3, at.y)
		if hero is Hero:
			var to := WorldLayout.brandywine_bridge() - at
			(hero as Hero).yaw = atan2(-to.x, -to.y)
			(hero as Hero).body_yaw = (hero as Hero).yaw
		if story.sky:
			story.sky.clock.hour = 10.0
			story.sky.clock.days_lived += ShirePlan.JOURNEY_DAYS
	for e: Array in _stores:
		(e[0] as Node3D).visible = not st.flags.has(String(e[1]))
	var dusk := story.sky != null and (story.sky.clock.hour >= GATHER_FROM or story.sky.clock.hour < 5.0)
	var want := st.check({"quest": "gatherers", "stage": "dusk"}) and dusk and not st.flags.has("gatherers_gone")
	if want and _gatherers.is_empty():
		_make_gatherers()
	elif not want and not _gatherers.is_empty():
		for g: Node in _gatherers:
			g.queue_free()
		_gatherers.clear()

func _make_gatherers() -> void:
	var h := ShirePlan.sister_hole(hm)
	var face := float(h.facing) + PI      # looking at the door
	for k in 2:
		var p := ShirePlan.before_door(h, 2.2, -0.8 + k * 1.6)
		var who := "ferny" if k == 0 else "southerner"
		var person := story.place_shire_person(who, Vector3(p.x, hm.height(p.x, p.y), p.y), face, false)
		if person == null:
			continue
		_gatherers.append(person)
		if k == 0:
			var u := Usable.new()
			u.verb = "Talk to"
			u.label = "Bill Ferny"
			u.position.y = 1.45
			u.on_use = func(by: Node3D) -> void:
				Usable.face_for_talk(person, by)
				story.talk_to("gatherers")
			person.add_child(u)
