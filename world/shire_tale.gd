## The Shire in the winter of 3019 (Tale.RUFFIANS): word comes to Rivendell after the Company has
## gone; over the Brandywine the Chief's Men are gathering. The landlord of the Green Dragon, his
## sister's stores, the gatherers at her door at dusk (Bill Ferny and the squint-eyed southerner,
## who went off to the Shire with the ruffians), and word carried to the Tooks at the Great Smials.
## The hero helps the Shire-folk in small ways and never ends the Men's hold: the four hobbits do
## that in November. Places from core/shire_plan.gd; talk in core/quest_book.gd.
## 2 February 3019 (Tale.BOUNDS): a night's watch with the young Took at the bounds-stone on the
## Bywater lane. Four of the Chief's Men come up the lane with a lantern; their leader hails the
## hedge. Turned back by words (and an arrow at his feet), or fought, the Took shooting from the
## hedge, until half are down and the rest run. Tookland holds, as it does in the books.
## 17 February 3019 (Tale.LOCKHOLES): the Mayor shut in the Lockholes at Michel Delving; the Green
## Dragon's basket through the grating, past the guard: unseen while he dozes at night, bought, or
## fought. The Mayor will not come out (the Men would take it out on the town).
## After that, the Chief's gate on the Brandywine Bridge: a bar across the Road, a hut, two Men;
## pay their toll or fight (the one left standing runs).
## Early March 3019 (Tale.MARISH): the Thain's letter to Farmer Maggot, past two Men camped on his
## lane watching the farm: unseen (by night, low, or round by the fields), seen, or fought.
## 20 March 3019 (Tale.SOWING): Bywater's seed corn, gathered by the Men, out of their shed by the
## pool and back to the Green Dragon: lifted while the guard sleeps, bought, or fought for.
## 6 April 3019 (Tale.RULES): three Shirriffs with feathers in their caps stop the hero on the Road
## at Frogmorton for breaking the Chief's Rules: talked round, fined, or walked past (they are
## hobbits, not the Chief's Men, and never fight). A notice board of the Rules at the Floating Log.
## 24 April 3019 (Tale.MILL): the Chief's new mill going up beside the old one at Hobbiton; the old
## mill's date-stone out of the rubble for the landlord of the Green Dragon: Ted Sandyman, who is to
## run the new mill, lets it go when he finds his grandfather's name on it, or sells it; or it is
## taken by night, when the site is empty. Nobody fights: Ted is a hobbit.
class_name ShireTale
extends Node3D

const GATHER_FROM := 15.6      # the gatherers come at dusk (late January: the sun is down soon after 16)

var hm: HeightMap
var hero: Node3D
var story: Story
var _stores: Array = []        # [Node3D, flag]
var _gatherers: Array = []
var _was_word := false
var _took: Person
var _took_bow: AllyArcher
var _men: Array = []
var _lantern: Node3D
var _watched := 0.0           # seconds the hero has kept watch at the stone
var _hailed := false
var _routed := false
var _took_set := false

const WATCH_NEAR := 30.0      # the hero is at the bounds within this of the stone
const WATCH_SECONDS := 35.0   # the Men come once the watch has waited this long in the dark
const MEN_DARK_FROM := 17.4
const MEN := "bounds_men"
const GUARD := "lock_guard"
var _guard: Foe
var _guard_hostile := false
const GATE := "gate_men"
var _gate_hut: Array = []     # the first hut's mesh, roof and body
var _gate_house: Node3D       # the brick gate-house that takes its place
var _gate: Node3D             # posts, bar and hut; shown once the Men have built it
var _bar_pivot: Node3D
var _bar_block: CollisionShape3D
var _keepers: Array = []
var _keepers_hostile := false
var _keepers_routed := false
var _gate_hailed := false
const WATCH := "watchers"
var _watchers: Array = []
var _dogs_gate := false
var _watch_fire: Node3D
var _watch_hailed := false
var _watch_hostile := false
var _watch_routed := false
const SHED := "shed_guard"
var _shed: Dictionary
var _shed_bar: Node3D
var _shed_door: Node3D
var _shed_guard: Foe
var _lads: Array = []
var _shed_hostile := false
var _shed_hailed := false
var _shirriffs: Array = []
var _shirriff_hailed := false
var _board: Node3D
var _site: Dictionary
var _site_root: Node3D
var _date_stone: Node3D
var _ted: Person
var _ted_hailed := false
const TED_FROM := 8.0          # Ted Sandyman sits by the site from morning...
const TED_TO := 19.0           # ... till the evening; by night the site is empty
const FOREMAN := "row_foreman"
var _row_stuff: Node3D        # stakes and the handcart, from the ROW beat
var _row_things: Array = []   # [Node3D, flag]
var _gaffer: Person
var _gaffer_hailed := false
var _foreman: Foe
var _foreman_hostile := false
const GATHERER := "gatherer"
var _harvest_stuff: Node3D    # stooks and the Gatherer's cart, from the HARVEST beat
var _harvest_sacks: Array = []   # [Node3D, flag]
var _cotton: Person
var _cotton_hailed := false
var _gatherer: Foe
var _harvest_rosie: Person
var _wain: Node3D
var _row_doors := false
var _neighbours: Dictionary = {}
var _jolly: Person
var _harvest_picked := 0
var _gatherer_hostile := false
const SEARCHER := "searcher"
const SEARCH_FROM := 8.0       # the Man stops folk in the top lane from morning...
const SEARCH_TO := 19.0        # ... till dusk, then goes off to the Green Dragon's back door
var _searcher: Foe
var _searcher_hostile := false
var _new_row_things: Array = []   # [Node3D, flag]: old Gamgee's things down the lane, spring 3020
var _grange: Array = []            # [the Old Grange, the tarred sheds in its place]
var _shirriff_house: Node3D        # the Shirriff-house at Frogmorton
var _chief_row: Node3D             # the Chief's mean new houses by the Road at Bywater
var _huts: Node3D                  # the Chief's Men's huts in Bag End's garden
var _quarry: Node3D                # Bagshot Row dug away, from the homecoming to the spring
var _quarry_state := -1
var _party_state := -1             # 0 standing, 1 felled, 2 cleared (a young mallorn)
var _party_field: Array = []      # [felled tree Node3D, young mallorn Node3D] where the Party Tree stood
var _stumps: Array = []           # [stump Node3D, sapling Node3D, flag, Usable] along the Bywater lane
var _wed_things: Array = []       # [Node3D, flag]: the wedding things by Cotton's door
var _wed_tables: Node3D           # the feast in the Party Field
var _wed_garland: Node3D          # the garland round the young mallorn, once carried up
var _wed_folk: Array = []         # the wedding guests, while the wedding lasts
var _rosie: Person                # Rosie at her mother's door before the wedding
var _plenty: Array = []           # [Node3D, flag]: baskets of apples at Cotton's, the year of plenty
const WAYMEET_MEN := "waymeet_men"
var _home: Dictionary = {}    # the four at Cotton's, by person id
var _waymeet: Array = []      # the Men on the Road for the battle
var _lane: Node3D             # carts across the Bywater lane and archers behind the hedges, battle morning

func setup(heights: HeightMap, the_hero: Node3D, the_story: Story) -> void:
	hm = heights
	hero = the_hero
	story = the_story
	var ls := ShirePlan.landlord_spot(hm)
	var lp: Vector2 = ls[0]
	story.place_shire_person("dragon_landlord", Vector3(lp.x, hm.height(lp.x, lp.y), lp.y), float(ls[1]))
	var tp := ShirePlan.took_spot()
	_took = story.place_shire_person("took", Vector3(tp.x, hm.height(tp.x, tp.y), tp.y), float(ShirePlan.smials().facing))
	if _took:
		_took.give_bow()
	_build_bounds()
	_build_lockholes()
	_build_gate()
	_build_shed()
	_build_board()
	_build_mill_site()
	_build_row()
	_build_harvest()
	_build_new_row()
	_build_lane_hedges()
	_build_stumps()
	_build_party_field()
	_build_wedding()
	_build_plenty()
	_build_quarry()
	_build_bag_end_huts()
	_build_chief_row()
	_build_grange()
	var shh := ShirePlan.shirriff_house(hm)
	if not shh.is_empty():
		_shirriff_house = _brick_house(self, shh, "ShirriffHouse")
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

	_bounds(_dt, st, hp)
	_lockholes(st, hp)
	_bridge_gate(st, hp)
	_marish(st, hp)
	_sowing(st, hp)
	_rules(st, hp)
	_mill(st, hp)
	_lobelia(st, hp)
	_deserter(st, hp)
	_apple_thief(st, hp)
	_row(st, hp)
	_harvest(st, hp)
	_arms(st, hp)
	_rising(st, hp)
	_saplings(st)
	_party_tree(st)
	_wedding(st, hp)
	for e: Array in _plenty:
		(e[0] as Node3D).visible = Tale.beat(st) >= Tale.PLENTY and not st.flags.has(String(e[1])) \
				and not st.check({"quest": "year_of_plenty", "done": true})
	_bagshot_quarry(st)
	if not _grange.is_empty():
		var gs := ShirePlan.grange_stage(Tale.beat(st))
		for i in 2:
			var n: Node3D = _grange[i]
			if n.visible != (gs == i):
				n.visible = gs == i
				n.process_mode = Node.PROCESS_MODE_INHERIT if gs == i else Node.PROCESS_MODE_DISABLED
	if _shirriff_house:
		var sh_up := ShirePlan.gate_house_up(Tale.beat(st))
		if _shirriff_house.visible != sh_up:
			_shirriff_house.visible = sh_up
			_shirriff_house.process_mode = Node.PROCESS_MODE_INHERIT if sh_up else Node.PROCESS_MODE_DISABLED
	if _chief_row:
		var up := ShirePlan.chief_row_standing(Tale.beat(st))
		if _chief_row.visible != up:
			_chief_row.visible = up
			_chief_row.process_mode = Node.PROCESS_MODE_INHERIT if up else Node.PROCESS_MODE_DISABLED
	if _huts:
		var spoiled := ShirePlan.bag_end_spoiled(Tale.beat(st))
		if _huts.visible != spoiled:
			_huts.visible = spoiled
			_huts.process_mode = Node.PROCESS_MODE_INHERIT if spoiled else Node.PROCESS_MODE_DISABLED
	for e: Array in _new_row_things:
		(e[0] as Node3D).visible = Tale.beat(st) >= Tale.NEW_ROW and not st.flags.has(String(e[1])) \
				and not st.check({"quest": "new_row", "done": true})

## The bounds-stone in the gap of a low hedge across the Bywater lane, at the foot of the hills.
func _build_bounds() -> void:
	var o := ShirePlan.bounds_out()
	var side := Vector2(o.y, -o.x)
	var hedge := SurfaceTool.new()
	hedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3019
	var t := -ShirePlan.BOUNDS_HEDGE_HALF
	while t <= ShirePlan.BOUNDS_HEDGE_HALF:
		if absf(t) > ShirePlan.BOUNDS_GAP_HALF:
			var p := ShirePlan.bounds_stone() + side * t
			var y := hm.height(p.x, p.y)
			for k in 6:
				var c := Vector3(p.x + rng.randf_range(-0.6, 0.6), y + rng.randf_range(0.3, 1.5), p.y + rng.randf_range(-0.6, 0.6))
				var out := Vector3(o.x * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-0.2, 0.5), o.y * (1.0 if rng.randf() < 0.5 else -1.0)).normalized()
				TreeFactory._card(hedge, rng, c, rng.randf_range(1.1, 1.6), out)
		t += 0.6
	var m := MeshKit.finish(hedge)
	m.surface_set_material(0, TreeFactory.hedge_material())
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.name = "BoundsHedge"
	add_child(mi)
	# The stone: a weathered block, leaning a little, with the Took mark cut in its face.
	var sp := ShirePlan.bounds_stone() + side * (ShirePlan.BOUNDS_GAP_HALF - 0.3)
	var stone := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.45, 1.0, 0.3)
	stone.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.53, 0.48)
	sm.roughness = 1.0
	stone.material_override = sm
	add_child(stone)
	stone.global_position = Vector3(sp.x, hm.height(sp.x, sp.y) + 0.4, sp.y)
	stone.global_rotation = Vector3(0.06, ShirePlan.bounds_facing(), 0.04)
	stone.name = "BoundsStone"

## The night's watch at the bounds: where the Took stands, the Men on the lane, the fight.
func _bounds(dt: float, st: QuestState, hp: Vector2) -> void:
	var near := hp.distance_to(ShirePlan.bounds_stone()) < WATCH_NEAR
	if near:
		st.flags["near_bounds"] = true
	else:
		st.flags.erase("near_bounds")
	var stage: String = st.quests.get("thain_bounds", {}).get("stage", "")
	var on_watch: bool = st.check({"quest": "thain_bounds", "stage": ["post", "wait", "men", "fight"]})
	if _took:
		var want := ShirePlan.took_post() if on_watch else ShirePlan.took_spot()
		var at := Vector2(_took.global_position.x, _took.global_position.z)
		# Moved between the Smials' step and the post only while the hero is not by to see it
		# (or on the first frame, so pictures find him where the tale has him).
		if at.distance_to(want) > 1.0 and (not _took_set or hp.distance_to(at) > 40.0 and hp.distance_to(want) > 25.0):
			_took.global_position = Vector3(want.x, hm.height(want.x, want.y), want.y)
			_took.global_rotation.y = (ShirePlan.bounds_facing() if on_watch else float(ShirePlan.smials().facing)) + PI
			_took.set_bow_out(on_watch)
		_took_set = true
	# The watch waits in the dark; then a lantern comes up the lane.
	if stage == "wait" and near:
		var hour := story.sky.clock.hour if story.sky else 20.0
		if hour >= MEN_DARK_FROM or hour < 4.0:
			_watched += dt
		if _watched >= WATCH_SECONDS and _men.is_empty():
			_make_men()
			st.apply([{"quest": "thain_bounds", "stage": "men"},
				{"msg": "\"There,\" the young Took breathes. Far down the lane a light is coming, swinging as it comes: a lantern, and big shapes walking round it."}])
	# Come to the night already under way (a picture, or a stage set by hand): the Men are near.
	if _men.is_empty() and stage in ["men", "fight"] and not _routed:
		_make_men()
		for f: Foe in _men:
			var p: Vector2 = f.goal + ShirePlan.bounds_out() * (0.0 if stage == "fight" else 6.0)
			f.position = Vector3(p.x, hm.height(p.x, p.y), p.y)
	# The lantern left burning in the lane goes out once the night is over and the hero has gone.
	if _lantern and is_instance_valid(_lantern) and _lantern.get_parent() == self and st.check({"quest": "thain_bounds", "done": true}) and not near:
		_lantern.queue_free()
		_lantern = null
	if _men.is_empty():
		return
	var leader: Foe = _men[0] if is_instance_valid(_men[0]) else null
	# The leader hails the hedge once they have halted and the hero is near.
	if stage == "men" and not _hailed and near and leader != null and (leader.alerted or leader.ground_pos().distance_to(leader.goal) < 1.0) and story.talk_page and not story.talk_page.is_open():
		_hailed = true
		Usable.face_for_talk(leader, hero)
		story.talk_to("bounds_leader")
	# Striking one of them while they talk starts the fight.
	if stage == "men":
		for f: Foe in _men:
			if is_instance_valid(f) and f.fighter.health < f.fighter.health_max:
				st.fire(QuestBook.TRIGGERS, "struck", MEN)
				break
	if st.flags.has("bounds_hostile") and stage == "fight" and leader != null and leader.parley:
		_drop_lantern()
		story.director.make_hostile(MEN)
	if stage == "fight" and _took_bow:
		_took_bow.step(dt, _men)
	# Half of them down, and the rest break and run.
	var down := _men.filter(func(f): return not is_instance_valid(f) or f.is_down()).size()
	if not _routed and stage == "fight" and down * 2 >= _men.size():
		_routed = true
		story.director.rout(MEN)
		st.fire(QuestBook.TRIGGERS, "cleared", MEN)
	if not _routed and st.flags.has("bounds_turned"):
		_routed = true
		if _took_bow and leader != null:
			_took_bow.loose_at(leader.global_position - Vector3(ShirePlan.bounds_out().x * 0.8, 0.0, ShirePlan.bounds_out().y * 0.8))
		story.director.rout(MEN)

## The Chief's gate at the west end of the Brandywine Bridge: two posts, a bar that swings up,
## and a rough hut beside the Road. Hidden until the Men have built it (after the Lockholes).
func _build_gate() -> void:
	var g := ShirePlan.bridge_gate()
	var at: Vector2 = g[0]
	var along: Vector2 = g[1]
	var side := Vector2(along.y, -along.x)
	var yaw := atan2(along.x, along.y)
	var y := hm.height(at.x, at.y)
	_gate = Node3D.new()
	_gate.name = "BridgeGate"
	add_child(_gate)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.24, 0.16)
	wood.roughness = 0.95
	var half := WorldLayout.ROAD_WIDTH * 0.5 + 0.6
	for s_: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.3, 2.2, 0.3)
		post.mesh = pm
		post.material_override = wood
		_gate.add_child(post)
		var pp := at + side * half * s_
		post.global_position = Vector3(pp.x, hm.height(pp.x, pp.y) + 1.1, pp.y)
		post.global_rotation.y = yaw
	# The bar pivots on the left post; spikes along its top.
	_bar_pivot = Node3D.new()
	_gate.add_child(_bar_pivot)
	var pivot := at - side * half
	_bar_pivot.global_position = Vector3(pivot.x, hm.height(pivot.x, pivot.y) + 1.1, pivot.y)
	_bar_pivot.global_rotation.y = yaw
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half * 2.0, 0.18, 0.18)
	bar.mesh = bm
	bar.material_override = wood
	bar.position = Vector3(half, 0.0, 0.0)    # the bar runs across the Road along the pivot's +x (the side)
	_bar_pivot.add_child(bar)
	for k in 7:
		var spike := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.0
		sm.bottom_radius = 0.05
		sm.height = 0.35
		spike.mesh = sm
		spike.material_override = wood
		spike.position = Vector3(0.4 + k * (half * 2.0 - 0.8) / 6.0, 0.25, 0.0)
		_bar_pivot.add_child(spike)
	var body := StaticBody3D.new()
	_bar_block = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(half * 2.0, 3.0, 0.6)
	_bar_block.shape = bs
	body.add_child(_bar_block)
	_gate.add_child(body)
	body.global_position = Vector3(at.x, y + 1.0, at.y)
	body.global_rotation.y = yaw
	# The hut: rough planks under a turf roof.
	var hp := ShirePlan.gate_hut()
	var hy := hm.height(hp.x, hp.y)
	var hut := MeshInstance3D.new()
	var hm_ := BoxMesh.new()
	hm_.size = Vector3(3.2, 2.2, 2.6)
	hut.mesh = hm_
	hut.material_override = wood
	_gate.add_child(hut)
	hut.global_position = Vector3(hp.x, hy + 1.0, hp.y)
	hut.global_rotation.y = yaw
	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(3.8, 1.1, 3.1)
	roof.mesh = rm
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color(0.3, 0.33, 0.2)
	turf.roughness = 1.0
	roof.material_override = turf
	_gate.add_child(roof)
	roof.global_position = Vector3(hp.x, hy + 2.65, hp.y)
	roof.global_rotation.y = yaw
	var hut_body := StaticBody3D.new()
	var hcs := CollisionShape3D.new()
	var hbs := BoxShape3D.new()
	hbs.size = hm_.size
	hcs.shape = hbs
	hut_body.add_child(hcs)
	_gate.add_child(hut_body)
	hut_body.global_position = hut.global_position
	hut_body.global_rotation.y = yaw
	_gate_hut = [hut, roof, hut_body]
	_gate_house = _build_gate_house()
	_gate.visible = false
	_bar_block.disabled = true

## The gate: built after the Lockholes; its keepers hail the hero; paid, or forced.
func _bridge_gate(st: QuestState, hp: Vector2) -> void:
	if _gate == null:
		return
	var built := st.check({"quest": "lockholes", "done": true})
	_gate.visible = built
	var house := ShirePlan.gate_house_up(Tale.beat(st))
	if _gate_house and _gate_house.visible != house:
		_gate_house.visible = house
		_gate_house.process_mode = Node.PROCESS_MODE_INHERIT if house else Node.PROCESS_MODE_DISABLED
		for n: Node3D in _gate_hut:
			n.visible = not house
			n.process_mode = Node.PROCESS_MODE_DISABLED if house else Node.PROCESS_MODE_INHERIT
	var open := st.flags.has("gate_open")
	_bar_block.disabled = not built or open
	_bar_pivot.rotation.z = lerpf(_bar_pivot.rotation.z, 1.35 if open else 0.0, 0.05)
	if not built:
		return
	var at: Vector2 = ShirePlan.bridge_gate()[0]
	var d := hp.distance_to(at)
	if d < 45.0 and st.check({"quest": "bridge_gate", "notStarted": true}):
		st.apply([{"quest": "bridge_gate", "stage": "gate"}])
	if _keepers.is_empty() and not _keepers_routed:
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(2, 4)
		_keepers = story.director.add_band(get_parent(), band, at, hm, GATE, true)
		var spots := ShirePlan.gate_men()
		var along: Vector2 = ShirePlan.bridge_gate()[1]
		for i in _keepers.size():
			var f: Foe = _keepers[i]
			var p: Vector2 = spots[i % spots.size()]
			f.position = Vector3(p.x, hm.height(p.x, p.y), p.y)
			f.facing = atan2(along.x, along.y)    # looking west, into the Shire
			var u := Usable.new()
			u.verb = "Talk to"
			u.label = "the Man at the gate"
			u.position.y = 1.6
			u.reach = 4.0
			u.on_use = func(by: Node3D) -> void:
				if not _keepers_hostile and not f.is_down():
					Usable.face_for_talk(f, by)
					story.talk_to("gate_keeper")
			f.add_child(u)
	if _keepers.is_empty():
		return
	# They hail a hero who comes up to the bar while it is shut (again after the hero goes off).
	if d > 30.0:
		_gate_hailed = false
	var first: Foe = _keepers[0] if is_instance_valid(_keepers[0]) else null
	if not open and not _keepers_hostile and not _gate_hailed and d < 11.0 and first and not first.is_down() and story.talk_page and not story.talk_page.is_open():
		_gate_hailed = true
		Usable.face_for_talk(first, hero)
		story.talk_to("gate_keeper")
	if not _keepers_hostile:
		for f: Foe in _keepers:
			if is_instance_valid(f) and f.fighter.health < f.fighter.health_max:
				st.fire(QuestBook.TRIGGERS, "struck", GATE)
				break
	if not _keepers_hostile and st.flags.has("gate_hostile"):
		_keepers_hostile = true
		story.director.make_hostile(GATE)
	# One down, and the other runs off towards Hobbiton.
	if _keepers_hostile and not _keepers_routed and _keepers.any(func(f): return not is_instance_valid(f) or f.is_down()):
		_keepers_routed = true
		story.director.rout(GATE)
		st.fire(QuestBook.TRIGGERS, "cleared", GATE)

## Two of the Chief's Men by a fire on Maggot's lane, watching his gate (from the tale's MARISH beat
## until the letter is given).
func _marish(st: QuestState, hp: Vector2) -> void:
	var mspot: Vector2 = ShirePlan.maggot_spot(hm)[0]
	if hp.distance_to(mspot) < 120.0:
		st.flags["near_bamfurlong"] = true
	else:
		st.flags.erase("near_bamfurlong")
	var on := st.check({"quest": "word_buckland", "stage": "watch"})
	if on and _watchers.is_empty() and not _watch_routed:
		var camp := ShirePlan.watchers_camp(hm)
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(0, 2)
		_watchers = story.director.add_band(get_parent(), band, camp, hm, WATCH, true)
		for f: Foe in _watchers:
			var to := mspot - f.ground_pos()
			f.facing = atan2(-to.x, -to.y)     # watching the farm
			var u := Usable.new()
			u.verb = "Talk to"
			u.label = "the Man by the fire"
			u.position.y = 1.6
			u.reach = 4.0
			u.on_use = func(by: Node3D) -> void:
				if not _watch_hostile and not f.is_down():
					Usable.face_for_talk(f, by)
					story.talk_to("watcher")
			f.add_child(u)
		var fire := Fire.new()
		fire.radius = 0.4
		fire.burn = 1.0e9
		fire.dps = 0.0
		add_child(fire)
		fire.global_position = Vector3(camp.x, hm.height(camp.x, camp.y), camp.y)
		_watch_fire = fire
	if on and not _dogs_gate:
		_dogs_gate = true
		var dg := ShirePlan.maggot_dogs_gate(hm)
		story.add_clue("maggot_dogs", "the gate of Maggot's dogs' yard", Vector3(dg.x, hm.height(dg.x, dg.y) + 0.9, dg.y), "pickup", "word_buckland", "watch")
	if _watchers.is_empty():
		return
	if on and st.flags.has("watch_dogs") and not _watch_routed:
		_watch_routed = true
		story.director.rout(WATCH)
	if not on and not st.check({"quest": "word_buckland", "done": true}):
		return
	var hour := story.sky.clock.hour if story.sky else 12.0
	var night := hour >= 20.5 or hour < 5.5
	var seen := false
	for f: Foe in _watchers:
		if not is_instance_valid(f) or f.is_down():
			continue
		if not f.alerted:
			f.dozing = night
		if f.alerted:
			seen = true
	if on and seen:
		st.flags["watch_saw"] = true
	# The one by the fire calls out to a hero he has seen coming up the lane.
	var first: Foe = _watchers[0] if is_instance_valid(_watchers[0]) else null
	if on and seen and not _watch_hailed and not _watch_hostile and first and not first.is_down() and hp.distance_to(first.ground_pos()) < 14.0 and story.talk_page and not story.talk_page.is_open():
		_watch_hailed = true
		Usable.face_for_talk(first, hero)
		story.talk_to("watcher")
	if not _watch_hostile:
		for f: Foe in _watchers:
			if is_instance_valid(f) and f.fighter.health < f.fighter.health_max:
				st.fire(QuestBook.TRIGGERS, "struck", WATCH)
				break
	if not _watch_hostile and st.flags.has("watch_hostile"):
		_watch_hostile = true
		story.director.make_hostile(WATCH)
	if _watch_hostile and not _watch_routed and _watchers.any(func(f): return not is_instance_valid(f) or f.is_down()):
		_watch_routed = true
		story.director.rout(WATCH)
		st.fire(QuestBook.TRIGGERS, "cleared", WATCH)

## An iron grating over the Lockholes' round door, and the guard's stool.
func _build_lockholes() -> void:
	var h := ShirePlan.lockholes()
	if h.is_empty():
		return
	var f := float(h.facing)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.12, 0.11)
	iron.metallic = 0.7
	iron.roughness = 0.55
	# Bars across the round door, just proud of it (the door sits ~0.5 m out from the hole's
	# centre, its middle door_r above the yard: world/shire.gd).
	var lay := ShirePlan.hole_layout(h)
	var r: float = float(lay.door_r) + 0.06
	var door := ShirePlan.before_door(h, 0.68)
	var y := hm.height((h.pos as Vector2).x, (h.pos as Vector2).y) + float(lay.door_r) + 0.05
	var right := Vector2(cos(f), -sin(f))
	for k in 9:
		var t := -0.8 * r + k * 0.2 * r
		var half := sqrt(maxf(0.0, r * r - t * t))
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, half * 2.0, 0.035)
		bar.mesh = bm
		bar.material_override = iron
		add_child(bar)
		var p := door + right * t
		bar.global_position = Vector3(p.x, y, p.y)
		bar.global_rotation.y = f
	for k in 3:
		var dy := (k - 1) * 0.45 * r
		var cross := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(2.0 * sqrt(maxf(0.0, r * r - dy * dy)), 0.05, 0.04)
		cross.mesh = cm
		cross.material_override = iron
		add_child(cross)
		cross.global_position = Vector3(door.x, y + dy, door.y)
		cross.global_rotation.y = f
	var u := Usable.new()
	u.verb = "Pass the basket through"
	u.label = "the grating"
	u.reach = 3.0
	add_child(u)
	u.global_position = Vector3(door.x, y + 0.2, door.y)
	u.on_use = func(by: Node3D) -> void:
		if story.state.check({"quest": "lockholes", "stage": "door"}) and story.state.items.has("mayor_basket"):
			story.talk_to("mayor")
		elif story.hud:
			story.hud.say("The grating is locked fast, and it is dark behind it.")
	# A lantern on a post by the door, so the guard can see who comes at night.
	var lp := ShirePlan.before_door(h, 1.0, 1.7)
	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.09, 1.8, 0.09)
	post.mesh = pm
	var post_wood := StandardMaterial3D.new()
	post_wood.albedo_color = Color(0.3, 0.22, 0.14)
	post.material_override = post_wood
	add_child(post)
	post.global_position = Vector3(lp.x, hm.height(lp.x, lp.y) + 0.9, lp.y)
	var lamp := _make_lantern()
	add_child(lamp)
	lamp.global_position = Vector3(lp.x, hm.height(lp.x, lp.y) + 1.62, lp.y) + Vector3(sin(f), 0.0, cos(f)) * 0.12
	# The guard's stool.
	var gs := ShirePlan.lock_guard_spot()
	var stool := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.2
	sm.bottom_radius = 0.22
	sm.height = 0.45
	stool.mesh = sm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.4, 0.28, 0.17)
	stool.material_override = wood
	add_child(stool)
	var sp := gs + Vector2(0.0, 0.6)
	stool.global_position = Vector3(sp.x, hm.height(sp.x, sp.y) + 0.22, sp.y)

## The guard at the Lockholes: out once the tale has come to Michel Delving; dozing by night.
func _lockholes(st: QuestState, hp: Vector2) -> void:
	var h := ShirePlan.lockholes()
	if h.is_empty():
		return
	if hp.distance_to(h.pos) < 80.0:
		st.flags["near_lockholes"] = true
	else:
		st.flags.erase("near_lockholes")
	var want := st.check({"quest": "lockholes", "stage": "door"}) or (st.check({"quest": "lockholes", "done": true}) and not st.flags.has("lock_guard_down"))
	if want and _guard == null:
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(1, 2)
		var made: Array = story.director.add_band(get_parent(), band, ShirePlan.lock_guard_spot(), hm, GUARD, true)
		if made.is_empty():
			return
		_guard = made[0]
		var gp := ShirePlan.lock_guard_spot()
		_guard.position = Vector3(gp.x, hm.height(gp.x, gp.y), gp.y)
		var u := Usable.new()
		u.verb = "Talk to"
		u.label = "the guard"
		u.position.y = 1.6
		u.reach = 4.0
		u.on_use = func(by: Node3D) -> void:
			if _guard and not _guard.is_down() and not _guard_hostile:
				Usable.face_for_talk(_guard, by)
				story.talk_to("lock_guard")
		_guard.add_child(u)
	if _guard == null or not is_instance_valid(_guard):
		_guard = null
		return
	var hour := story.sky.clock.hour if story.sky else 12.0
	var night := hour >= 20.5 or hour < 5.5
	if not _guard.alerted and not _guard.is_down():
		_guard.dozing = night
		# Awake by day he watches the row; dozing at night his chin is on his chest, turned away.
		_guard.facing = PI * 0.5 if not night else -PI * 0.5
	if _guard.alerted or _guard.is_down() or st.flags.has("lock_bribed"):
		st.flags.erase("lock_unseen")
	else:
		st.flags["lock_unseen"] = true
	if not _guard_hostile and _guard.fighter.health < _guard.fighter.health_max:
		st.fire(QuestBook.TRIGGERS, "struck", GUARD)
	if not _guard_hostile and st.flags.has("lock_hostile"):
		_guard_hostile = true
		story.director.make_hostile(GUARD)
	# Bought: he sits with his back to the grating and sees nothing.
	if st.flags.has("lock_bribed") and not _guard_hostile:
		_guard.parley = true
		_guard.alerted = false
		_guard.awareness = 0.0
		_guard.facing = -PI * 0.5
		_guard.person.set_drawn(false)

## Four of the Chief's Men down the lane, walking up to the stone; the first carries a lantern.
func _make_men() -> void:
	var band: Array = Townsfolk.read_list("res://assets/people/brigands.json")
	_men = story.director.add_band(get_parent(), band, ShirePlan.men_from(), hm, MEN, true)
	var o := ShirePlan.bounds_out()
	var side := Vector2(o.y, -o.x)
	for i in _men.size():
		var f: Foe = _men[i]
		f.goal = ShirePlan.men_halt() + o * (0.0 if i == 0 else 2.2) + side * [0.0, -1.6, 1.6, 0.0][i % 4] + (o * 1.8 if i == 3 else Vector2.ZERO)
		f.facing = atan2(o.x, o.y)    # facing up the lane, toward the stone
	if _men.is_empty():
		return
	var leader: Foe = _men[0]
	_lantern = _make_lantern()
	leader.add_child(_lantern)
	_lantern.position = Vector3(0.38, 0.72, -0.1)
	var u := Usable.new()
	u.verb = "Talk to"
	u.label = "the big Man"
	u.position.y = 1.6
	u.reach = 5.0
	u.on_use = func(by: Node3D) -> void:
		if story.state.check({"quest": "thain_bounds", "stage": "men"}):
			_hailed = true
			Usable.face_for_talk(leader, by)
			story.talk_to("bounds_leader")
	leader.add_child(u)
	if _took:
		_took_bow = AllyArcher.new(_took, story.arrows)
		_took_bow.aim_height = 1.1
		_took_bow.cool_time = 3.2

func _make_lantern() -> Node3D:
	var n := Node3D.new()
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.12, 0.11, 0.1)
	iron.metallic = 0.6
	iron.roughness = 0.6
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.78, 0.45)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.28)
	glow.emission_energy_multiplier = 1.4
	# Horn panes lit from within, an iron cap and foot, corner posts and a ring to carry it by.
	var pane := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.055
	pm.bottom_radius = 0.065
	pm.height = 0.15
	pm.radial_segments = 6
	pane.mesh = pm
	pane.material_override = glow
	n.add_child(pane)
	for y: float in [-0.085, 0.085]:
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03 if y > 0.0 else 0.075
		cm.bottom_radius = 0.075
		cm.height = 0.035 if y < 0.0 else 0.05
		cm.radial_segments = 6
		cap.mesh = cm
		cap.material_override = iron
		cap.position.y = y + (0.01 if y > 0.0 else 0.0)
		n.add_child(cap)
	for k in 6:
		var a := TAU * k / 6.0
		var post := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.16, 0.012)
		post.mesh = bm
		post.material_override = iron
		post.position = Vector3(cos(a) * 0.064, 0.0, sin(a) * 0.064)
		n.add_child(post)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.02
	tm.outer_radius = 0.03
	ring.mesh = tm
	ring.material_override = iron
	ring.rotation.x = PI * 0.5
	ring.position.y = 0.14
	n.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.38)
	light.light_energy = 1.8
	light.omni_range = 8.0
	light.shadow_enabled = false
	n.add_child(light)
	return n

## "Sets the lantern down in the lane": it stays there, burning, through the fight.
func _drop_lantern() -> void:
	if _lantern == null or _lantern.get_parent() == self:
		return
	var at := _lantern.global_position
	_lantern.get_parent().remove_child(_lantern)
	add_child(_lantern)
	_lantern.global_position = Vector3(at.x, hm.height(at.x, at.z) + 0.12, at.z)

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

## The Chief's Men's shed by Bywater's pool: raw planks under a tarred roof, a barred door.
func _build_shed() -> void:
	_shed = ShirePlan.seed_shed(hm)
	var at: Vector2 = _shed.pos
	var size: Vector2 = _shed.size
	var f := float(_shed.facing)
	var y := hm.height(at.x, at.y)
	for c: Vector2 in TownPlan.corners(_shed):
		y = minf(y, hm.height(c.x, c.y))
	var root := Node3D.new()
	root.name = "SeedShed"
	add_child(root)
	root.global_position = Vector3(at.x, y, at.y)
	root.global_rotation.y = f
	var planks := _planks(Color(0.78, 0.7, 0.6))     # raw new planks (Poly Haven, CC0)
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color(0.09, 0.08, 0.07)
	tar.roughness = 0.8
	var dark := _planks(Color(0.42, 0.33, 0.25))
	const WALL := 2.6
	var walls := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(size.x, WALL + 1.0, size.y)   # a metre sunk into the ground for uneven banks
	walls.mesh = wm
	walls.material_override = planks
	walls.position = Vector3(0.0, (WALL - 1.0) * 0.5, 0.0)
	root.add_child(walls)
	# Uprights along the walls, so it reads as planks and posts rather than a block.
	for i in 6:
		for side: float in [-1.0, 1.0]:
			var up := MeshInstance3D.new()
			var um := BoxMesh.new()
			um.size = Vector3(0.16, WALL, 0.08)
			up.mesh = um
			up.material_override = dark
			up.position = Vector3(-size.x * 0.5 + 0.1 + i * (size.x - 0.2) / 5.0, WALL * 0.5, side * (size.y * 0.5 + 0.04))
			root.add_child(up)
	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(size.y + 0.8, 1.5, size.x + 0.6)
	roof.mesh = rm
	roof.material_override = tar
	roof.position = Vector3(0.0, WALL + 0.75, 0.0)
	roof.rotation.y = PI * 0.5
	root.add_child(roof)
	# The door in the middle of the front, hung on its left edge; the bar across it.
	_shed_door = Node3D.new()
	_shed_door.position = Vector3(-0.8, 0.0, size.y * 0.5 + 0.05)
	root.add_child(_shed_door)
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.6, 2.1, 0.08)
	door.mesh = dm
	door.material_override = dark
	door.position = Vector3(0.8, 1.05, 0.0)
	_shed_door.add_child(door)
	_shed_bar = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 0.16, 0.12)
	(_shed_bar as MeshInstance3D).mesh = bm
	(_shed_bar as MeshInstance3D).material_override = dark
	_shed_bar.position = Vector3(0.0, 1.1, size.y * 0.5 + 0.16)
	root.add_child(_shed_bar)
	for side: float in [-1.0, 1.0]:
		var cleat := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.12, 0.3, 0.14)
		cleat.mesh = cm
		cleat.material_override = dark
		cleat.position = Vector3(side * 1.05, 1.1, size.y * 0.5 + 0.12)
		root.add_child(cleat)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, WALL + 1.0, size.y)
	cs.shape = bs
	body.add_child(cs)
	body.position = walls.position
	root.add_child(body)
	# The guard's bucket.
	var gs := ShirePlan.shed_guard_spot(_shed)
	var bucket := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.2
	km.bottom_radius = 0.24
	km.height = 0.42
	bucket.mesh = km
	bucket.material_override = dark
	add_child(bucket)
	var bp := gs + Vector2(sin(f), cos(f)) * -0.6
	bucket.global_position = Vector3(bp.x, hm.height(bp.x, bp.y) + 0.21, bp.y)
	var u := Usable.new()
	u.verb = "Lift the bar"
	u.label = "the shed door"
	u.reach = 3.0
	add_child(u)
	var dp := ShirePlan.before_shed(_shed, 0.2)
	u.global_position = Vector3(dp.x, y + 1.1, dp.y)
	u.on_use = func(_by: Node3D) -> void:
		_open_shed()

func _planks(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/oak_wood_planks/oak_wood_planks"
	m.albedo_texture = load(p + "_diff.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.6
	return m

## Lifting the bar: refused while the guard is watching (he calls out instead), else the seed corn.
func _open_shed() -> void:
	var st: QuestState = story.state
	if not st.check({"quest": "seed_corn", "stage": "go"}):
		if story.hud:
			story.hud.say("Sacks and barrels in the dark, and a smell of meal. Nothing you have come for." if st.check({"quest": "seed_corn", "notStarted": true}) else "The shed is bare now but for the smell of meal.")
		return
	var g := _shed_guard if _shed_guard and is_instance_valid(_shed_guard) and not _shed_guard.is_down() else null
	if g and not (st.flags.has("seed_bribed") or st.flags.has("seed_drawn_off")):
		if _shed_hostile:
			if story.hud:
				story.hud.say("Not with him at your back.")
			return
		if g.alerted:
			Usable.face_for_talk(g, hero)
			story.talk_to("shed_guard")
			return
	st.apply([{"give": "seed_corn"}, {"quest": "seed_corn", "stage": "back"},
		{"msg": "The bar comes up with a scrape. Inside, behind the Chief's barrels, the seed corn is still in its sacks, marked with the farms' own marks. You take what you can carry, and it is most of it."}])

## The shed's guard: out once the tale has come to the sowing; asleep on his bucket by night.
func _sowing(st: QuestState, hp: Vector2) -> void:
	if _shed.is_empty():
		return
	if hp.distance_to(_shed.pos) < 50.0:
		st.flags["near_seed_shed"] = true
	else:
		st.flags.erase("near_seed_shed")
	var taken := not st.check({"quest": "seed_corn", "notStarted": true}) and not st.check({"quest": "seed_corn", "stage": "go"})
	_shed_bar.visible = not taken
	_shed_door.rotation.y = -1.2 if taken else 0.0
	var want := Tale.beat(st) >= Tale.SOWING and not st.flags.has("seed_guard_down")
	if want and _shed_guard == null:
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(3, 4)
		var gs := ShirePlan.shed_guard_spot(_shed)
		var made: Array = story.director.add_band(get_parent(), band, gs, hm, SHED, true)
		if made.is_empty():
			return
		_shed_guard = made[0]
		_shed_guard.position = Vector3(gs.x, hm.height(gs.x, gs.y), gs.y)
		var u := Usable.new()
		u.verb = "Talk to"
		u.label = "the Man at the shed"
		u.position.y = 1.6
		u.reach = 4.0
		u.on_use = func(by: Node3D) -> void:
			if _shed_guard and not _shed_guard.is_down() and not _shed_hostile:
				Usable.face_for_talk(_shed_guard, by)
				story.talk_to("shed_guard")
		_shed_guard.add_child(u)
	if _shed_guard == null or not is_instance_valid(_shed_guard):
		_shed_guard = null
		return
	var g := _shed_guard
	var hour := story.sky.clock.hour if story.sky else 12.0
	var night := hour >= 20.5 or hour < 5.5
	var f := float(_shed.facing)
	if not g.alerted and not g.is_down() and not (st.flags.has("seed_bribed") or st.flags.has("seed_drawn_off")):
		g.dozing = night
		g.facing = f + PI      # looking out from the door, over the green (a foe faces -z)
	if not _shed_hostile and g.fighter.health < g.fighter.health_max:
		st.fire(QuestBook.TRIGGERS, "struck", SHED)
	if not _shed_hostile and st.flags.has("seed_hostile"):
		_shed_hostile = true
		story.director.make_hostile(SHED)
	# He calls out to a hero he has seen coming to his door.
	if st.check({"quest": "seed_corn", "stage": "go"}) and g.alerted and not g.is_down() and not _shed_hailed and not _shed_hostile \
			and not (st.flags.has("seed_bribed") or st.flags.has("seed_drawn_off")) and hp.distance_to(g.ground_pos()) < 10.0 and story.talk_page and not story.talk_page.is_open():
		_shed_hailed = true
		Usable.face_for_talk(g, hero)
		story.talk_to("shed_guard")
	# The Cotton lads: by day, with the hero near the shed and unseen, they fall out by the pool.
	if st.check({"quest": "seed_corn", "stage": "go"}) and ShirePlan.lads_start(st.flags, hour, hp.distance_to(_shed.pos), g.alerted) and not _shed_hostile:
		st.apply([{"setFlag": "seed_drawn_off"}, {"msg": "Down by the pool two young hobbits start shouting at each other, and then they are rolling in the reeds. The Man at the shed swears, heaves himself up off his bucket and stumps down the bank to pull them apart."}])
		var lp := ShirePlan.lads_spot(_shed)
		for k in 2:
			var lad := story.place_shire_person("cotton_lad" if k == 0 else "cotton_lad_2", Vector3(lp.x + k * 0.9, hm.height(lp.x + k * 0.9, lp.y), lp.y), PI * 0.5 - PI * k, false)
			if lad:
				_lads.append(lad)
	if st.flags.has("seed_drawn_off") and not _lads.is_empty() and not st.check({"quest": "seed_corn", "stage": "go"}) and hp.distance_to(_shed.pos) > 80.0:
		for lad in _lads:
			if is_instance_valid(lad):
				lad.queue_free()
		_lads.clear()
	# Bought, or drawn off by the lads: he goes to the pool, his back to the shed.
	if (st.flags.has("seed_bribed") or st.flags.has("seed_drawn_off")) and not _shed_hostile:
		g.parley = true
		g.alerted = false
		g.awareness = 0.0
		var pool := WorldLayout.BYWATER_POOL
		var by_pool := pool + ((_shed.pos as Vector2) - pool).normalized() * (WorldLayout.BYWATER_POOL_RADIUS + 3.0)
		g.goal = by_pool
		var to := pool - g.ground_pos()
		if g.ground_pos().distance_to(by_pool) < 1.5:
			g.facing = atan2(-to.x, -to.y)

## The Chief's Rules, nailed up on a board before the Floating Log (from the tale's RULES beat).
func _build_board() -> void:
	var b := ShirePlan.rules_board(hm)
	var at: Vector2 = b[0]
	var f := float(b[1])
	var y := hm.height(at.x, at.y)
	_board = Node3D.new()
	_board.name = "RulesBoard"
	add_child(_board)
	_board.global_position = Vector3(at.x, y, at.y)
	_board.global_rotation.y = f
	var wood := _planks(Color(0.5, 0.4, 0.3))
	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.1, 1.9, 0.1)
	post.mesh = pm
	post.material_override = wood
	post.position = Vector3(0.0, 0.95, -0.06)
	_board.add_child(post)
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 0.65, 0.04)
	board.mesh = bm
	board.material_override = wood
	board.position = Vector3(0.0, 1.45, 0.0)
	_board.add_child(board)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.82, 0.7)
	paper.roughness = 1.0
	for k in 3:
		var sheet := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.22, 0.3, 0.005)
		sheet.mesh = sm
		sheet.material_override = paper
		sheet.position = Vector3(-0.28 + k * 0.28, 1.45 + (0.03 if k == 1 else -0.02), 0.024)
		sheet.rotation.z = (k - 1) * 0.06
		_board.add_child(sheet)
	var u := Usable.new()
	u.verb = "Read"
	u.label = "the Rules"
	u.reach = 2.5
	u.position = Vector3(0.0, 1.4, 0.2)
	_board.add_child(u)
	u.on_use = func(_by: Node3D) -> void:
		var bs: QuestState = story.state
		if bs.check({"quest": "robin_feather", "stage": "board"}):
			if bs.is_night():
				story.talk_to("rules_board")
				return
			if story.hud:
				story.hud.say("Not by day, with folk at every window of the Floating Log. Some night.")
			return
		if story.hud:
			story.hud.say("RULES, by order of the Chief. No folk from outside the Shire to go about the Farthings without leave. No food or goods to be carried from one Farthing to another without leave. No gathering of more than three, save at the Chief's Shirriff-houses. All produce to be brought in for fair sharing. Below, in a smaller hand somebody has tried to rub out: and no beer.")
	_board.visible = false

## The Shirriffs on the Road at Frogmorton: out from the tale's RULES beat until the hero has gone
## by them; they hail a hero who comes near, and leave once it is settled and the hero is away.
func _rules(st: QuestState, hp: Vector2) -> void:
	var post: Array = ShirePlan.shirriff_post(hm)
	var at: Vector2 = post[0]
	if hp.distance_to(at) < 90.0:
		st.flags["near_frogmorton"] = true
	else:
		st.flags.erase("near_frogmorton")
	if _board:
		_board.visible = Tale.beat(st) >= Tale.RULES and not st.flags.has("rules_board_down")
	var on := st.check({"quest": "the_rules", "stage": "stopped"})
	var settled := st.check({"quest": "the_rules", "done": true})
	if on and _shirriffs.is_empty():
		var along: Vector2 = post[1]
		var spots: Array = ShirePlan.shirriff_spots(hm)
		var ids := ["shirriff", "shirriff_2", "shirriff_3"]
		var caps := [Color(0.25, 0.2, 0.14), Color(0.3, 0.32, 0.2), Color(0.35, 0.26, 0.18)]
		for i in 3:
			var sp: Vector2 = spots[i]
			# Facing west down the Road, towards a hero coming from Bywater.
			var p := story.place_shire_person(ids[i], Vector3(sp.x, hm.height(sp.x, sp.y), sp.y), atan2(-along.x, -along.y), i == 0)
			if p:
				p.give_cap(caps[i])
				_shirriffs.append(p)
	elif settled and not _shirriffs.is_empty() and hp.distance_to(at) > 60.0:
		for p: Node in _shirriffs:
			p.queue_free()
		_shirriffs.clear()
	if on and not _shirriff_hailed and not _shirriffs.is_empty() and hp.distance_to(at) < 9.0 and story.talk_page and not story.talk_page.is_open():
		_shirriff_hailed = true
		Usable.face_for_talk(_shirriffs[0], hero)
		story.talk_to("shirriff")

func _stone(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/stacked_stone_wall/stacked_stone_wall"
	m.albedo_texture = load(p + "_diff.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.5
	return m

func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

## The Chief's new mill going up beside the old one (shown from the tale's MILL beat): stone
## footings, a raw frame of new timber taller than the old mill, scaffold poles and planks, a
## stack of timber where Ted Sandyman sits, and the rubble of the old outbuildings with the
## old mill's date-stone on it.
func _build_mill_site() -> void:
	_site = ShirePlan.mill_site(hm)
	if _site.is_empty():
		return
	var at: Vector2 = _site.pos
	var size: Vector2 = _site.size
	var f := float(_site.facing)
	var y := hm.height(at.x, at.y)
	for c: Vector2 in TownPlan.corners(_site):
		y = minf(y, hm.height(c.x, c.y))
	_site_root = Node3D.new()
	_site_root.name = "MillSite"
	add_child(_site_root)
	_site_root.global_position = Vector3(at.x, y, at.y)
	_site_root.global_rotation.y = f
	var footing_mat := _stone(Color(0.95, 0.9, 0.82))
	var raw := _planks(Color(0.84, 0.8, 0.72))    # new-sawn timber, pale
	var old_mat := _stone(Color(1.0, 0.98, 0.95))   # broken grey stone of the old outbuildings
	# Footings: a stone platform, a step above the ground, with the stumps of new walls on it.
	var top := 0.5
	_part(_site_root, _boxm(Vector3(size.x, 1.5, size.y)), footing_mat, Vector3(0, top - 0.75, 0))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, 1.5, size.y)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, top - 0.75, 0)
	_site_root.add_child(body)
	# Going up (Tale.MILL): unfinished walls, a raw timber frame and scaffold. Built (from the
	# harvest): a great ugly brick mill with a tall chimney pouring dark smoke. Knocked down in the
	# spring of 3020 (ShirePlan.mill_stage).
	var frame := Node3D.new()
	frame.name = "Frame"
	_site_root.add_child(frame)
	_site_root.set_meta("frame", frame)
	_site_root.set_meta("built", _build_new_mill(size, top))
	var hx := size.x * 0.5 - 0.35
	var hz := size.y * 0.5 - 0.35
	for sd: float in [-1.0, 1.0]:
		# The long walls, built up unevenly; a gap for the door on the landward side.
		if sd > 0.0:
			_part(frame, _boxm(Vector3(size.x - 0.7, 1.6, 0.6)), footing_mat, Vector3(0, top + 0.8, hz))
		else:
			for k: float in [-1.0, 1.0]:
				_part(frame, _boxm(Vector3(size.x * 0.5 - 1.4, 1.0 + (0.6 if k > 0.0 else 0.0), 0.6)), footing_mat, Vector3(k * (size.x * 0.25 + 0.35), top + (0.8 if k > 0.0 else 0.5), -hz))
		_part(frame, _boxm(Vector3(0.6, 0.9, size.y - 0.7)), footing_mat, Vector3(sd * hx, top + 0.45, 0))
	# The frame: posts round the walls, tie beams at the eaves, two trusses for the roof.
	const POST_H := 7.5
	var xs := [-hx, -hx * 0.33, hx * 0.33, hx]
	for x: float in xs:
		for z: float in [-hz, hz]:
			_part(frame, _boxm(Vector3(0.28, POST_H, 0.28)), raw, Vector3(x, top + POST_H * 0.5, z))
		_part(frame, _boxm(Vector3(0.24, 0.3, size.y)), raw, Vector3(x, top + POST_H, 0))
	for z: float in [-hz, hz]:
		_part(frame, _boxm(Vector3(size.x, 0.3, 0.24)), raw, Vector3(0, top + POST_H, z))
		_part(frame, _boxm(Vector3(size.x, 0.22, 0.2)), raw, Vector3(0, top + POST_H * 0.5, z))
	var rise := 3.2
	var rafter := sqrt(hz * hz + rise * rise)
	var pitch := atan2(rise, hz)
	for x: float in [-hx, hx]:
		for sd: float in [-1.0, 1.0]:
			_part(frame, _boxm(Vector3(0.2, 0.24, rafter)), raw, Vector3(x, top + POST_H + rise * 0.5, sd * hz * 0.5), Vector3(sd * pitch, 0, 0))
		_part(frame, _boxm(Vector3(0.18, rise, 0.18)), raw, Vector3(x, top + POST_H + rise * 0.5, 0))
	_part(frame, _boxm(Vector3(size.x + 0.4, 0.26, 0.26)), raw, Vector3(0, top + POST_H + rise, 0))
	# Scaffold on the landward side: poles and two runs of planks.
	for x: float in [-hx, 0.0, hx]:
		_part(frame, _boxm(Vector3(0.14, POST_H + 1.0, 0.14)), raw, Vector3(x, top + (POST_H + 1.0) * 0.5 - 0.3, -hz - 1.3))
	for h: float in [2.6, 5.2]:
		_part(frame, _boxm(Vector3(size.x, 0.06, 0.9)), raw, Vector3(0, top + h, -hz - 0.9))
		_part(frame, _boxm(Vector3(size.x, 0.08, 0.08)), raw, Vector3(0, top + h + 0.9, -hz - 1.3))
	# A stack of new timber; Ted Sandyman stands by it, on the side folk come from.
	var tp := ShirePlan.ted_spot(_site)
	var ty := hm.height(tp.x, tp.y)
	var stack := Node3D.new()
	frame.add_child(stack)
	stack.global_position = Vector3(tp.x, ty, tp.y)
	stack.global_rotation.y = f
	for row in 3:
		for k in 4 - row:
			var beam := CylinderMesh.new()
			beam.top_radius = 0.16
			beam.bottom_radius = 0.16
			beam.height = 4.2
			beam.radial_segments = 8
			_part(stack, beam, raw, Vector3(0, 0.16 + row * 0.28, 0.45 + k * 0.32 + row * 0.16), Vector3(0, 0, PI * 0.5))
	# The rubble of the old outbuildings, and the date-stone on it.
	var rp := ShirePlan.mill_rubble(_site)
	var ry := hm.height(rp.x, rp.y)
	var heap := Node3D.new()
	add_child(heap)
	heap.global_position = Vector3(rp.x, ry, rp.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3019
	for i in 22:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 1.8
		var sz := Vector3(rng.randf_range(0.35, 0.7), rng.randf_range(0.2, 0.4), rng.randf_range(0.25, 0.5))
		var hgt := (1.0 - r / 1.8) * 0.9 + sz.y * 0.3
		_part(heap, _boxm(sz), old_mat, Vector3(cos(a) * r, hgt, sin(a) * r), Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
	var bit := StaticBody3D.new()
	var bcs := CollisionShape3D.new()
	var sph := CylinderShape3D.new()
	sph.radius = 1.6
	sph.height = 1.0
	bcs.shape = sph
	bit.add_child(bcs)
	bit.position = Vector3(0, 0.3, 0)
	heap.add_child(bit)
	_date_stone = Node3D.new()
	heap.add_child(_date_stone)
	_date_stone.position = Vector3(0, 0.95, 0)
	_date_stone.global_rotation.y = f + PI   # its face towards the site, where folk come from
	var face := _part(_date_stone, _boxm(Vector3(0.95, 0.42, 0.16)), _stone(Color(1.15, 1.08, 0.95)), Vector3.ZERO, Vector3(-0.9, 0, 0.08))
	# The cut letters: four dark lines under a year, worn shallow.
	var cut := StandardMaterial3D.new()
	cut.albedo_color = Color(0.2, 0.18, 0.16)
	cut.roughness = 1.0
	for k in 5:
		var w := 0.36 if k == 0 else 0.62 - (k % 2) * 0.12
		_part(face, _boxm(Vector3(w, 0.035, 0.01)), cut, Vector3(0, 0.14 - k * 0.07, 0.081))
	var u := Usable.new()
	u.verb = "Take"
	u.label = "the old date-stone"
	u.reach = 3.2
	_date_stone.add_child(u)
	u.on_use = func(_by: Node3D) -> void:
		_take_date_stone()
	_site_root.visible = false
	heap.visible = false
	_site_root.set_meta("heap", heap)

## The finished new mill on its footings: brick walls two storeys high with rows of small dark
## windows, a slate roof, a tall square chimney at the landward end with dark smoke, and a sluice
## letting foul water out into the Water. Hidden until the harvest.
func _build_new_mill(size: Vector2, top: float) -> Node3D:
	var built := Node3D.new()
	built.name = "NewMill"
	_site_root.add_child(built)
	var brick := _stone(Color(0.78, 0.45, 0.36))
	var slate := StandardMaterial3D.new()
	slate.albedo_color = Color(0.22, 0.23, 0.26)
	slate.roughness = 0.8
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.08, 0.08)
	dark.roughness = 1.0
	const WALL_H := 7.5
	var w := size.x - 0.4
	var d := size.y - 0.4
	_part(built, _boxm(Vector3(w, WALL_H, d)), brick, Vector3(0, top + WALL_H * 0.5, 0))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, WALL_H, d)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, top + WALL_H * 0.5, 0)
	built.add_child(body)
	# A slate roof, low-pitched, two slabs meeting at the ridge, the gables filled with brick.
	var rise := 2.6
	var half := d * 0.5 + 0.4
	var slab := sqrt(half * half + rise * rise)
	var pitch := atan2(rise, half)
	for sd: float in [-1.0, 1.0]:
		_part(built, _boxm(Vector3(w + 0.6, 0.18, slab)), slate, Vector3(0, top + WALL_H + rise * 0.5, sd * half * 0.5), Vector3(sd * pitch, 0, 0))
	var gable := PrismMesh.new()
	gable.size = Vector3(d, rise, w)
	_part(built, gable, brick, Vector3(0, top + WALL_H + rise * 0.5 - 0.05, 0), Vector3(0, PI * 0.5, 0))
	# Two rows of small dark windows down both long walls, and a wide door on the landward side.
	for row in 2:
		var y := top + 2.0 + row * 3.2
		for k in 5:
			var x := lerpf(-w * 0.4, w * 0.4, k / 4.0)
			for sd: float in [-1.0, 1.0]:
				if row == 0 and k == 2 and sd < 0.0:
					continue
				_framed(built, Vector2(0.7, 1.0), Vector3(x, y, sd * (d * 0.5 + 0.02)))
	_part(built, _boxm(Vector3(2.4, 2.8, 0.06)), _planks(Color(0.45, 0.38, 0.3)), Vector3(0, top + 1.4, -d * 0.5 - 0.03))
	# The chimney: tall and square, at one end, standing well over the roof.
	const CHIM_H := 17.0
	var cx := w * 0.5 - 1.0
	_part(built, _boxm(Vector3(1.6, CHIM_H, 1.6)), brick, Vector3(cx, top + CHIM_H * 0.5, -d * 0.5 + 1.0))
	_part(built, _boxm(Vector3(1.9, 0.4, 1.9)), brick, Vector3(cx, top + CHIM_H, -d * 0.5 + 1.0))
	Bree.add_smoke(built, [Vector3(cx, top + CHIM_H + 0.4, -d * 0.5 + 1.0)], Color(0.2, 0.19, 0.18, 0.6), 2.2)
	# The sluice on the water side: a dark stone channel letting the mill's foul water out.
	_part(built, _boxm(Vector3(1.4, 0.5, 2.2)), _stone(Color(0.55, 0.52, 0.48)), Vector3(-w * 0.25, top - 0.2, d * 0.5 + 1.0))
	var foul := StandardMaterial3D.new()
	foul.albedo_color = Color(0.22, 0.2, 0.12)
	foul.roughness = 0.3
	_part(built, _boxm(Vector3(1.0, 0.06, 2.2)), foul, Vector3(-w * 0.25, top + 0.06, d * 0.5 + 1.0))
	built.visible = false
	_site_root.set_meta("foul", _build_foul_water())
	return built

## The Water fouled below the new mill while it runs: a dark, oily scum on the stream from the
## mill's sluice some sixty metres downstream, fading out.
const FOUL_RUN := 60.0
func _build_foul_water() -> Node3D:
	var foul := Node3D.new()
	foul.name = "FoulWater"
	add_child(foul)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.13, 0.06, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.9
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var start := WorldLayout.water_closest(_site.pos).y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(FOUL_RUN / 2.0)
	var prev: Array = []
	for k in n + 1:
		var at := start + k * 2.0
		var c := WorldLayout.water_point(at)
		var nxt := WorldLayout.water_point(at + 1.0)
		var dir := (nxt - c).normalized() if nxt.distance_to(c) > 0.01 else Vector2(0, 1)
		var side := Vector2(dir.y, -dir.x)
		var f := float(k) / n
		var half := WorldLayout.WATER_WIDTH * 0.36 * minf(0.25 + f * 4.0, 1.0) * (1.0 - f * 0.3)   # out of the sluice, spreading
		var y := hm.height(c.x, c.y) + 1.0
		var a := minf(f * 12.0, 1.0) * (1.0 - 0.75 * f)
		var l := Vector3(c.x - side.x * half, y, c.y - side.y * half)
		var r := Vector3(c.x + side.x * half, y, c.y + side.y * half)
		if not prev.is_empty():
			for v: Array in [[prev[0], prev[2]], [prev[1], prev[2]], [r, a], [prev[0], prev[2]], [r, a], [l, a]]:
				st.set_color(Color(1, 1, 1, float(v[1])))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
		prev = [l, r, a]
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foul.add_child(mi)
	foul.visible = false
	return foul

## Taking the stone: Ted, if he is there and has not let it go, gets up to stop the hero.
func _take_date_stone() -> void:
	var st: QuestState = story.state
	if not st.check({"quest": "old_mill", "stage": "go"}):
		if story.hud:
			story.hud.say("A worn stone out of the old mill, cut with a year and four names.")
		return
	if _ted and is_instance_valid(_ted):
		Usable.face_for_talk(_ted, hero)
		story.talk_to("ted")
		return
	st.apply([{"give": "date_stone"}, {"quest": "old_mill", "stage": "back"},
		{"msg": "Nobody about but an owl. The stone is heavier than it looks; you get it up onto your shoulder, and the rubble shifts and clatters behind you, loud in the dark."}])

## The new mill's site: shown from the MILL beat; Ted Sandyman sits by it by day, and calls out to
## a hero who comes near while the stone is still wanted.
func _mill(st: QuestState, hp: Vector2) -> void:
	if _site.is_empty():
		return
	var at: Vector2 = _site.pos
	var d := hp.distance_to(at)
	if d < 45.0:
		st.flags["near_mill"] = true
	else:
		st.flags.erase("near_mill")
	var stage := ShirePlan.mill_stage(Tale.beat(st))
	var shown := stage == 1 or stage == 2
	_site_root.visible = shown
	(_site_root.get_meta("frame") as Node3D).visible = stage == 1
	(_site_root.get_meta("built") as Node3D).visible = stage == 2
	if _site_root.has_meta("foul"):
		(_site_root.get_meta("foul") as Node3D).visible = stage == 2
	(_site_root.get_meta("heap") as Node3D).visible = shown
	_date_stone.visible = shown and st.check({"quest": "old_mill", "stage": "go"})
	var hour := story.sky.clock.hour if story.sky else 12.0
	var day := hour >= TED_FROM and hour < TED_TO
	var want := shown and day
	if want and _ted == null and (d > 40.0 or not _seen(at)):
		var tp := ShirePlan.ted_spot(_site)
		var toward := hp - tp
		_ted = story.place_shire_person("ted", Vector3(tp.x, hm.height(tp.x, tp.y), tp.y), atan2(toward.x, toward.y))
	elif not want and _ted and (d > 40.0 or not _seen(at)):
		_ted.queue_free()
		_ted = null
	if _ted and st.check({"quest": "old_mill", "stage": "go"}) and not _ted_hailed \
			and hp.distance_to(ShirePlan.ted_spot(_site)) < 8.0 and story.talk_page and not story.talk_page.is_open():
		_ted_hailed = true
		Usable.face_for_talk(_ted, hero)
		story.talk_to("ted")

## Whether a spot is in the camera's view (people come and go only out of sight).
func _seen(p: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return false
	return cam.is_position_in_frustum(Vector3(p.x, hm.height(p.x, p.y) + 1.0, p.y))

## Bagshot Row from the ROW beat: stakes with rags along the front of the holes, the foreman's
## handcart in the lane, and old Gamgee's chair, tools and sack of seed potatoes on his step.
func _build_row() -> void:
	_row_stuff = Node3D.new()
	_row_stuff.name = "BagshotRowDig"
	add_child(_row_stuff)
	var wood := _planks(Color(0.6, 0.5, 0.38))
	var rag := StandardMaterial3D.new()
	rag.albedo_color = Color(0.75, 0.68, 0.55)
	rag.roughness = 1.0
	rag.cull_mode = BaseMaterial3D.CULL_DISABLED
	for p: Vector2 in ShirePlan.row_stakes():
		var y := hm.height(p.x, p.y)
		_part(_row_stuff, _boxm(Vector3(0.07, 1.2, 0.07)), wood, Vector3(p.x, y + 0.5, p.y))
		_part(_row_stuff, _boxm(Vector3(0.3, 0.14, 0.01)), rag, Vector3(p.x + 0.15, y + 1.0, p.y), Vector3(0, 0.4, -0.2))
	# The handcart, its shafts on the ground, by the foreman.
	var fs := ShirePlan.row_foreman_spot()
	var cp := fs + Vector2(2.2, 0.8)
	var cy := hm.height(cp.x, cp.y)
	var cart := Node3D.new()
	_row_stuff.add_child(cart)
	cart.position = Vector3(cp.x, cy, cp.y)
	cart.rotation.y = 0.5
	_part(cart, _boxm(Vector3(1.2, 0.5, 1.8)), wood, Vector3(0, 0.75, 0), Vector3(0.12, 0, 0))
	for sd: float in [-1.0, 1.0]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.5
		wheel.bottom_radius = 0.5
		wheel.height = 0.08
		wheel.radial_segments = 14
		_part(cart, wheel, wood, Vector3(sd * 0.68, 0.5, 0.2), Vector3(0, 0, PI * 0.5))
		_part(cart, _boxm(Vector3(0.07, 0.07, 1.8)), wood, Vector3(sd * 0.45, 0.35, -1.4), Vector3(-0.3, 0, 0))
	# Old Gamgee's things on his step.
	var spots := ShirePlan.gaffer_things()
	var labels := ["old Gamgee's chair", "old Gamgee's tools", "a sack of seed potatoes"]
	var f := float(ShirePlan.gaffer_hole().facing)
	var sack := StandardMaterial3D.new()
	sack.albedo_color = Color(0.66, 0.58, 0.44)
	sack.roughness = 1.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.3, 0.3, 0.3)
	iron.metallic = 0.6
	iron.roughness = 0.5
	for i in 3:
		var p: Vector2 = spots[i]
		var y := hm.height(p.x, p.y)
		var thing := Node3D.new()
		add_child(thing)
		thing.position = Vector3(p.x, y, p.y)
		thing.rotation.y = f + 0.3 * (i - 1)
		match i:
			0:   # a low wooden chair with a back
				_part(thing, _boxm(Vector3(0.5, 0.06, 0.5)), wood, Vector3(0, 0.42, 0))
				_part(thing, _boxm(Vector3(0.5, 0.5, 0.05)), wood, Vector3(0, 0.7, -0.23))
				for x: float in [-0.21, 0.21]:
					for z: float in [-0.21, 0.21]:
						_part(thing, _boxm(Vector3(0.05, 0.42, 0.05)), wood, Vector3(x, 0.21, z))
			1:   # spade, hoe and fork leaning together
				for k in 3:
					var tool := Node3D.new()
					thing.add_child(tool)
					tool.position = Vector3((k - 1) * 0.12, 0, 0)
					tool.rotation = Vector3(-0.25, 0, (k - 1) * 0.15)
					_part(tool, _boxm(Vector3(0.04, 1.15, 0.04)), wood, Vector3(0, 0.75, 0))
					_part(tool, _boxm(Vector3(0.2 if k != 1 else 0.14, 0.24 if k == 0 else 0.06, 0.02)), iron, Vector3(0, 0.12, 0))
			2:
				var cm := CapsuleMesh.new()
				cm.radius = 0.26
				cm.height = 0.8
				_part(thing, cm, sack, Vector3(0, 0.38, 0))
		_row_things.append([thing, "row_%d" % (i + 1)])
		story.add_clue("row_%d" % (i + 1), labels[i], Vector3(p.x, y + 0.5, p.y), "pickup", "bagshot_row", "carry")
	_row_stuff.visible = false
	for e: Array in _row_things:
		(e[0] as Node3D).visible = false

func _row(st: QuestState, hp: Vector2) -> void:
	var gh := ShirePlan.gaffer_hole()
	var d := hp.distance_to(gh.pos)
	if d < 60.0:
		st.flags["near_bagshot"] = true
	else:
		st.flags.erase("near_bagshot")
	var new_row := Tale.beat(st) >= Tale.NEW_ROW   # the Row dug out fresh; old Gamgee home
	var on := Tale.beat(st) >= Tale.ROW and not new_row
	var done := st.check({"quest": "bagshot_row", "done": true})
	var stays := st.check({"quest": "bagshot_row", "outcome": "bought"})   # till the autumn
	_row_stuff.visible = on
	for e: Array in _row_things:
		(e[0] as Node3D).visible = on and not st.flags.has(String(e[1])) and (not done or stays)
	# Old Gamgee on his step from the beat; once he has gone down the lane, no more (unless he stays).
	var want_gaffer := on and (not done or stays) or new_row
	if want_gaffer and _gaffer == null and (d > 40.0 or not _seen(gh.pos)):
		var gs := ShirePlan.gaffer_spot()
		_gaffer = story.place_shire_person("gaffer", Vector3(gs.x, hm.height(gs.x, gs.y), gs.y), float(gh.facing))
	elif not want_gaffer and _gaffer and (d > 40.0 or not _seen(gh.pos)):
		_gaffer.queue_free()
		_gaffer = null
	if _gaffer and st.check({"quest": "bagshot_row", "stage": "go"}) and not _gaffer_hailed \
			and hp.distance_to(ShirePlan.gaffer_spot()) < 7.0 and story.talk_page and not story.talk_page.is_open():
		_gaffer_hailed = true
		Usable.face_for_talk(_gaffer, hero)
		story.talk_to("gaffer")
	# The Men's foreman, by his handcart, from the beat until he is down or it is settled.
	var want_foreman := on and not done and not st.flags.has("row_foreman_down") and not st.flags.has("row_stood")
	if want_foreman and _foreman == null:
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(2, 3)
		var fs := ShirePlan.row_foreman_spot()
		var made: Array = story.director.add_band(get_parent(), band, fs, hm, FOREMAN, true)
		if made.is_empty():
			return
		_foreman = made[0]
		_foreman.position = Vector3(fs.x, hm.height(fs.x, fs.y), fs.y)
		_foreman.facing = float(gh.facing) + PI   # looking up at the Row (a foe faces -z)
		var u := Usable.new()
		u.verb = "Talk to"
		u.label = "the Man with the paper"
		u.position.y = 1.6
		u.reach = 4.0
		u.on_use = func(by: Node3D) -> void:
			if _foreman and not _foreman.is_down() and not _foreman_hostile:
				Usable.face_for_talk(_foreman, by)
				story.talk_to(FOREMAN)
		_foreman.add_child(u)
	_row_neighbours(st, hp, on and not done)
	if _foreman == null or not is_instance_valid(_foreman):
		_foreman = null
		return
	var g := _foreman
	if st.flags.has("row_stood") and not _foreman_hostile and (hp.distance_to(g.ground_pos()) > 40.0 or not _seen(g.ground_pos())):
		story.director.send_away(FOREMAN)
		_foreman = null
		return
	if not _foreman_hostile and g.fighter.health < g.fighter.health_max:
		st.fire(QuestBook.TRIGGERS, "struck", FOREMAN)
	if not _foreman_hostile and st.flags.has("row_hostile"):
		_foreman_hostile = true
		story.director.make_hostile(FOREMAN)


## Farmer Cotton's farm from the HARVEST beat: stooks of barley in the field beside the house, the
## Gatherer's cart in the lane, and three sacks of threshed barley by the door, not yet counted.
func _build_harvest() -> void:
	_harvest_stuff = Node3D.new()
	_harvest_stuff.name = "CottonHarvest"
	add_child(_harvest_stuff)
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color(0.86, 0.72, 0.42)
	straw.roughness = 1.0
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.62, 0.5, 0.3)
	band.roughness = 1.0
	for p: Vector2 in ShirePlan.harvest_stooks(hm):
		var y := hm.height(p.x, p.y)
		# A stook: sheaves leaned together in a cone, tied round the middle.
		var cone := CylinderMesh.new()
		cone.top_radius = 0.12
		cone.bottom_radius = 0.55
		cone.height = 1.3
		cone.radial_segments = 9
		_part(_harvest_stuff, cone, straw, Vector3(p.x, y + 0.62, p.y), Vector3(0, fmod(p.x, 1.0) * TAU, 0))
		var tie := CylinderMesh.new()
		tie.top_radius = 0.34
		tie.bottom_radius = 0.36
		tie.height = 0.1
		tie.radial_segments = 9
		_part(_harvest_stuff, tie, band, Vector3(p.x, y + 0.85, p.y))
		var tuft := CylinderMesh.new()
		tuft.top_radius = 0.22
		tuft.bottom_radius = 0.1
		tuft.height = 0.3
		tuft.radial_segments = 7
		_part(_harvest_stuff, tuft, straw, Vector3(p.x, y + 1.38, p.y))
	# The Gatherer's cart, its shafts down, beside him in the lane, with a few sacks in it already.
	var wood := _planks(Color(0.58, 0.48, 0.36))
	var sack := StandardMaterial3D.new()
	sack.albedo_color = Color(0.7, 0.62, 0.47)
	sack.roughness = 1.0
	var h := ShirePlan.cotton_farm(hm)
	var gp := ShirePlan.gatherer_spot(hm)
	var cp := gp + Vector2(cos(float(h.facing)), -sin(float(h.facing))) * 2.4
	var cart := Node3D.new()
	_harvest_stuff.add_child(cart)
	cart.position = Vector3(cp.x, hm.height(cp.x, cp.y), cp.y)
	cart.rotation.y = float(h.facing) + 0.4
	_part(cart, _boxm(Vector3(1.3, 0.12, 2.0)), wood, Vector3(0, 0.75, 0), Vector3(0.1, 0, 0))
	for sd: float in [-1.0, 1.0]:
		_part(cart, _boxm(Vector3(0.06, 0.4, 2.0)), wood, Vector3(sd * 0.62, 0.98, 0), Vector3(0.1, 0, 0))
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.52
		wheel.bottom_radius = 0.52
		wheel.height = 0.08
		wheel.radial_segments = 14
		_part(cart, wheel, wood, Vector3(sd * 0.72, 0.52, 0.2), Vector3(0, 0, PI * 0.5))
		_part(cart, _boxm(Vector3(0.07, 0.07, 1.8)), wood, Vector3(sd * 0.45, 0.4, -1.5), Vector3(-0.3, 0, 0))
	for k in 3:
		var cm := CapsuleMesh.new()
		cm.radius = 0.26
		cm.height = 0.8
		_part(cart, cm, sack, Vector3(-0.3 + k * 0.3, 1.05, -0.5 + (k % 2) * 0.7), Vector3(0, 0.15 * k, PI * 0.5))
	# The three uncounted sacks by the farm door.
	var spots := ShirePlan.harvest_sacks(hm)
	for i in 3:
		var p: Vector2 = spots[i]
		var y := hm.height(p.x, p.y)
		var thing := Node3D.new()
		add_child(thing)
		thing.position = Vector3(p.x, y, p.y)
		thing.rotation.y = float(h.facing) + 0.4 * i
		var cm := CapsuleMesh.new()
		cm.radius = 0.27
		cm.height = 0.85
		_part(thing, cm, sack, Vector3(0, 0.4, 0))
		_part(thing, _boxm(Vector3(0.14, 0.12, 0.14)), band, Vector3(0, 0.86, 0))
		_harvest_sacks.append([thing, "harvest_%d" % (i + 1)])
		story.add_clue("harvest_%d" % (i + 1), "a sack of barley", Vector3(p.x, y + 0.5, p.y), "pickup", "cotton_harvest", "carry")
	_harvest_stuff.visible = false
	for e: Array in _harvest_sacks:
		(e[0] as Node3D).visible = false

func _harvest(st: QuestState, hp: Vector2) -> void:
	var h := ShirePlan.cotton_farm(hm)
	var d := hp.distance_to(h.pos)
	if d < 60.0:
		st.flags["near_cotton"] = true
	else:
		st.flags.erase("near_cotton")
	var on := Tale.beat(st) >= Tale.HARVEST
	var done := st.check({"quest": "cotton_harvest", "done": true})
	_harvest_stuff.visible = on and not done
	for e: Array in _harvest_sacks:
		(e[0] as Node3D).visible = on and not done and not st.flags.has(String(e[1]))
	# Farmer Cotton at his gate by day, from the beat (and after, a friend).
	var hour := story.sky.clock.hour if story.sky else 12.0
	var want_cotton := on and (hour >= 7.0 and hour < 20.0 or not done or st.check({"quest": "bows_for_bywater", "stage": "carry"}))
	var cs := ShirePlan.cotton_spot(hm)
	if want_cotton and _cotton == null and (d > 40.0 or not _seen(cs)):
		_cotton = story.place_shire_person("cotton", Vector3(cs.x, hm.height(cs.x, cs.y), cs.y), float(h.facing))
	elif not want_cotton and _cotton and (d > 40.0 or not _seen(cs)):
		_cotton.queue_free()
		_cotton = null
	if _cotton and st.check({"quest": "cotton_harvest", "stage": "go"}) and not _cotton_hailed \
			and hp.distance_to(cs) < 8.0 and story.talk_page and not story.talk_page.is_open():
		_cotton_hailed = true
		Usable.face_for_talk(_cotton, hero)
		story.talk_to("cotton")
	# The Gatherer at the wall, from the beat until he is down, paid off and gone, or it is settled.
	var want_gatherer := on and not done and not st.flags.has("harvest_gatherer_down") and not st.flags.has("harvest_bribed")
	if not want_gatherer and _gatherer and is_instance_valid(_gatherer) and not _gatherer.is_down() \
			and (d > 40.0 or not _seen(ShirePlan.gatherer_spot(hm))):
		story.director.send_away(GATHERER)
		_gatherer = null
	if want_gatherer and _gatherer == null:
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(3, 4)
		var gp := ShirePlan.gatherer_spot(hm)
		var made: Array = story.director.add_band(get_parent(), band, gp, hm, GATHERER, true)
		if made.is_empty():
			return
		_gatherer = made[0]
		_gatherer.position = Vector3(gp.x, hm.height(gp.x, gp.y), gp.y)
		_gatherer.facing = float(h.facing) + PI   # looking at the farm (a foe faces -z)
		var u := Usable.new()
		u.verb = "Talk to"
		u.label = "the Gatherer"
		u.position.y = 1.6
		u.reach = 4.0
		u.on_use = func(by: Node3D) -> void:
			if _gatherer and not _gatherer.is_down() and not _gatherer_hostile:
				Usable.face_for_talk(_gatherer, by)
				story.talk_to(GATHERER)
		_gatherer.add_child(u)
	if _gatherer == null or not is_instance_valid(_gatherer):
		_gatherer = null
		return
	var g := _gatherer
	if not _gatherer_hostile and g.fighter.health < g.fighter.health_max:
		st.fire(QuestBook.TRIGGERS, "struck", GATHERER)
	if not _gatherer_hostile and st.flags.has("harvest_hostile"):
		_gatherer_hostile = true
		story.director.make_hostile(GATHERER)
	_harvest_ways(st, hp, g)

## The Gatherers' Share, beyond pay or fight: Rosie on her step, who can keep the Gatherer talking;
## and a Gatherer who sees a sack go by (unless Rosie has him) catches the hero at it.
func _harvest_ways(st: QuestState, hp: Vector2, g: Foe) -> void:
	var active := st.check({"quest": "cotton_harvest", "stage": ["go", "carry"]})
	var rs := ShirePlan.harvest_rosie_spot(hm, st.flags.has("harvest_rosie"))
	var want := active and not st.flags.has("harvest_bribed") and not st.flags.has("harvest_gatherer_down") and not _gatherer_hostile
	if want and _harvest_rosie == null and (hp.distance_to(rs) > 40.0 or not _seen(rs)):
		_harvest_rosie = story.place_shire_person("rosie", Vector3(rs.x, hm.height(rs.x, rs.y), rs.y), float(ShirePlan.cotton_farm(hm).facing))
	elif not want and _harvest_rosie and (hp.distance_to(rs) > 40.0 or not _seen(rs)):
		_harvest_rosie.queue_free()
		_harvest_rosie = null
	if _harvest_rosie and st.flags.has("harvest_rosie"):
		var gp := g.ground_pos()
		var to := gp - Vector2(_harvest_rosie.global_position.x, _harvest_rosie.global_position.z)
		if to.length() > 1.6:   # she walks down the yard to him
			var step := to.normalized() * minf(to.length() - 1.5, 1.2 * get_process_delta_time())
			_harvest_rosie.global_position += Vector3(step.x, 0.0, step.y)
			_harvest_rosie.global_position.y = hm.height(_harvest_rosie.global_position.x, _harvest_rosie.global_position.z)
		_harvest_rosie.rotation.y = atan2(to.x, to.y)
		g.parley = true
		g.alerted = false
		g.awareness = 0.0
		var back := Vector2(_harvest_rosie.global_position.x, _harvest_rosie.global_position.z) - gp
		g.facing = atan2(-back.x, -back.y)
	var picked := 0
	for k in 3:
		if st.flags.has("harvest_%d" % (k + 1)):
			picked += 1
	if picked > _harvest_picked and active and ShirePlan.harvest_caught(st.flags, g.alerted) and not g.is_down() \
			and story.talk_page and not story.talk_page.is_open():
		st.apply([{"setFlag": "harvest_caught"}])
		Usable.face_for_talk(g, hero)
		story.talk_to(GATHERER)
	_harvest_picked = picked


## The Man stopping folk in Farmer Cotton's lane from the ARMS beat, by day only, until he is
## down, paid off and gone, or the bows are hidden.
func _arms(st: QuestState, hp: Vector2) -> void:
	var gp := ShirePlan.gatherer_spot(hm)
	var d := hp.distance_to(gp)
	var hour := story.sky.clock.hour if story.sky else 12.0
	var by_day := hour >= SEARCH_FROM and hour < SEARCH_TO
	var want := Tale.beat(st) >= Tale.ARMS and by_day and not st.check({"quest": "bows_for_bywater", "done": true}) \
			and not st.flags.has("arms_searcher_down") and not st.flags.has("arms_bribed")
	if _searcher and not is_instance_valid(_searcher):
		_searcher = null
	if not want and _searcher and not _searcher.is_down() and not _searcher_hostile and (d > 40.0 or not _seen(gp)):
		story.director.send_away(SEARCHER)
		_searcher = null
	if want and _searcher == null and (d > 40.0 or not _seen(gp)):
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(0, 1)
		var made: Array = story.director.add_band(get_parent(), band, gp, hm, SEARCHER, true)
		if made.is_empty():
			return
		_searcher = made[0]
		_searcher.position = Vector3(gp.x, hm.height(gp.x, gp.y), gp.y)
		_searcher.facing = float(ShirePlan.cotton_farm(hm).facing)   # his back to the farm, watching the lane
		var u := Usable.new()
		u.verb = "Talk to"
		u.label = "the Man in the lane"
		u.position.y = 1.6
		u.reach = 4.0
		u.on_use = func(by: Node3D) -> void:
			if _searcher and not _searcher.is_down() and not _searcher_hostile:
				Usable.face_for_talk(_searcher, by)
				story.talk_to(SEARCHER)
		_searcher.add_child(u)
	if _searcher == null:
		return
	if not _searcher_hostile and _searcher.fighter.health < _searcher.fighter.health_max:
		st.fire(QuestBook.TRIGGERS, "struck", SEARCHER)
	if not _searcher_hostile and st.flags.has("arms_hostile"):
		_searcher_hostile = true
		story.director.make_hostile(SEARCHER)
	_hay_wain(st, hp, by_day)

## Apples in the Night: in the year of plenty, by night, a starving Man left over from the Chief's
## at Farmer Cotton's trees; he is caught by a hero who comes near.
var _thief: Person
var _thief_hailed := false
func _apple_thief(st: QuestState, hp: Vector2) -> void:
	var hour := story.sky.clock.hour if story.sky else 12.0
	var sp := ShirePlan.apple_thief_spot(hm)
	var want := st.check({"quest": "apple_thief", "notStarted": true}) and ShirePlan.apple_thief_time(Tale.beat(st), hour)
	if want and _thief == null and (hp.distance_to(sp) > 40.0 or not _seen(sp)):
		var farm: Vector2 = ShirePlan.cotton_farm(hm).pos
		var look := farm - sp
		_thief = story.place_shire_person("apple_thief", Vector3(sp.x, hm.height(sp.x, sp.y), sp.y), atan2(look.x, look.y), false)
	elif _thief and not want and not story.talk_page.is_open() and (hp.distance_to(sp) > 40.0 or not _seen(sp)):
		_thief.queue_free()
		_thief = null
	if _thief and want and not _thief_hailed and hp.distance_to(sp) < 10.0 and story.talk_page and not story.talk_page.is_open():
		_thief_hailed = true
		st.apply([{"quest": "apple_thief", "stage": "caught"}])
		Usable.face_for_talk(_thief, hero)
		story.talk_to("apple_thief")

## The Man Who Wants Out: behind the Green Dragon at dusk, from the sowing until the harvest; he
## stops a hero who comes near, once.
var _deserter_p: Person
var _deserter_hailed := false
func _deserter(st: QuestState, hp: Vector2) -> void:
	var hour := story.sky.clock.hour if story.sky else 12.0
	var sp := Deserter.spot(hm)
	var want := st.check({"quest": Deserter.QUEST, "notStarted": true}) and Deserter.about(Tale.beat(st), hour)
	if want and _deserter_p == null and (hp.distance_to(sp) > 40.0 or not _seen(sp)):
		var inn: Dictionary = ShirePlan.green_dragon(hm)
		var look: Vector2 = (inn.pos as Vector2) - sp
		_deserter_p = story.place_shire_person("deserter", Vector3(sp.x, hm.height(sp.x, sp.y), sp.y), atan2(-look.x, -look.y), false)
	elif _deserter_p and not want and not story.talk_page.is_open() and (hp.distance_to(sp) > 40.0 or not _seen(sp)):
		_deserter_p.queue_free()
		_deserter_p = null
	if _deserter_p and want and not _deserter_hailed and hp.distance_to(sp) < Deserter.NEAR and story.talk_page and not story.talk_page.is_open():
		_deserter_hailed = true
		st.apply([{"quest": Deserter.QUEST, "stage": "met"}])
		Usable.face_for_talk(_deserter_p, hero)
		story.talk_to("deserter")

## Lobelia's Umbrella: at Bag End's gate by day between the mill and the harvest, two of the
## Chief's Men taking old Lobelia to the Lockholes; the hero coming near opens the scene.
const LOBELIA_MEN := "lobelia_men"
var _lobelia_p: Person
var _lobelia_men: Array = []
var _lobelia_gone := false
func _lobelia(st: QuestState, hp: Vector2) -> void:
	var hour := story.sky.clock.hour if story.sky else 12.0
	var e: Array = ShirePlan.lobelia_spots()
	var lp: Vector2 = e[0]
	if st.check({"quest": "lobelia", "notStarted": true}) and ShirePlan.lobelia_time(Tale.beat(st), hour):
		if _lobelia_p == null and hp.distance_to(lp) > 60.0:
			_lobelia_p = story.place_shire_person("lobelia", Vector3(lp.x, hm.height(lp.x, lp.y), lp.y), PI, false)
			var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(1, 3)
			_lobelia_men = story.director.add_band(get_parent(), band, (e[1][0] + e[1][1]) * 0.5, hm, LOBELIA_MEN, true)
			for k in _lobelia_men.size():
				var m: Foe = _lobelia_men[k]
				var mp: Vector2 = e[1][k]
				m.position = Vector3(mp.x, hm.height(mp.x, mp.y), mp.y)
				var to := lp - mp
				m.facing = atan2(-to.x, -to.y)
		if _lobelia_p and hp.distance_to(lp) < 22.0 and story.talk_page and not story.talk_page.is_open():
			st.apply([{"quest": "lobelia", "stage": "scene"}])
			Usable.face_for_talk(_lobelia_p, hero)
			story.talk_to("lobelia")
		return
	if st.flags.has("lobelia_hostile") and not st.check({"quest": "lobelia", "done": true}):
		story.director.make_hostile(LOBELIA_MEN)
		if _lobelia_men.all(func(g): return not is_instance_valid(g) or (g as Foe).is_down() or (g as Foe).fleeing):
			st.apply([{"quest": "lobelia", "complete": "stood"}, {"msg": "Lobelia looks at the Men in the grass, and then at you, and sniffs. \"Well. I suppose I must thank you.\" She goes in and bangs the round door. In the night, they say, more of them came for her."}])
		return
	# Settled: she and the Men go, once out of sight.
	if not _lobelia_gone and (_lobelia_p or not _lobelia_men.is_empty()) and (hp.distance_to(lp) > 50.0 or not _seen(lp)):
		_lobelia_gone = true
		if _lobelia_p:
			_lobelia_p.queue_free()
			_lobelia_p = null
		story.director.send_away(LOBELIA_MEN)
		_lobelia_men.clear()

## Bagshot Row's neighbours: their doors to knock on once the Gaffer has named them, and once all
## three are asked, the three of them out on the slope before the Row (the foreman faces them).
func _row_neighbours(st: QuestState, hp: Vector2, on: bool) -> void:
	if on and not _row_doors and st.flags.has("row_asking"):
		_row_doors = true
		var names := ["Daddy Twofoot's door", "old Noakes's door", "the Proudfoots' door"]
		var doors := ShirePlan.row_neighbour_doors(hm)
		for k in doors.size():
			var dp: Vector2 = doors[k]
			story.add_clue("row_ask_%d" % (k + 1), names[k], Vector3(dp.x, hm.height(dp.x, dp.y) + 1.0, dp.y), "pickup", "", "")
	var want := on and st.flags.has("row_neighbours") or st.flags.has("row_stood") and not st.check({"quest": "bagshot_row", "done": true})
	var fs := ShirePlan.row_foreman_spot()
	var ids := ["twofoot", "noakes", "proudfoot"]
	var spots := ShirePlan.row_neighbour_spots()
	for k in 3:
		var id: String = ids[k]
		var sp: Vector2 = spots[k]
		if want and not _neighbours.has(id):
			var look := fs - sp
			var p := story.place_shire_person(id, Vector3(sp.x, hm.height(sp.x, sp.y), sp.y), atan2(look.x, look.y), false)
			if p:
				_neighbours[id] = p
		elif not want and _neighbours.has(id) and (hp.distance_to(sp) > 40.0 or not _seen(sp)):
			(_neighbours[id] as Node).queue_free()
			_neighbours.erase(id)

## Jolly Cotton and his father's hay-wain at the lane's foot, by day in the ARMS beat, until the
## bows have gone up under the hay (then the wain is gone up the lane, once unseen).
func _hay_wain(st: QuestState, hp: Vector2, by_day: bool) -> void:
	var w: Array = ShirePlan.hay_wain()
	var wp: Vector2 = w[0]
	var want := Tale.beat(st) >= Tale.ARMS and by_day and not st.flags.has("arms_wain") and not st.check({"quest": "bows_for_bywater", "done": true})
	var far := hp.distance_to(wp) > 50.0 or not _seen(wp)
	if want and _wain == null and far:
		_wain = _build_wain(wp, float(w[1]))
		var js := ShirePlan.jolly_spot()
		var look := wp - js
		_jolly = story.place_shire_person("jolly", Vector3(js.x, hm.height(js.x, js.y), js.y), atan2(look.x, look.y))
	elif not want and _wain != null and far:
		_wain.queue_free()
		_wain = null
		if _jolly:
			_jolly.queue_free()
			_jolly = null

func _build_wain(at: Vector2, yaw: float) -> Node3D:
	var wood := _planks(Color(0.55, 0.45, 0.33))
	var hay := StandardMaterial3D.new()
	hay.albedo_color = Color(0.8, 0.7, 0.42)
	hay.roughness = 1.0
	var n := Node3D.new()
	n.name = "HayWain"
	add_child(n)
	n.position = Vector3(at.x, hm.height(at.x, at.y), at.y)
	n.rotation.y = yaw
	_part(n, _boxm(Vector3(1.6, 0.12, 3.0)), wood, Vector3(0, 0.85, 0))
	for sd: float in [-1.0, 1.0]:
		_part(n, _boxm(Vector3(0.07, 0.45, 3.0)), wood, Vector3(sd * 0.78, 1.12, 0))
		for e: float in [-1.0, 1.0]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.55
			wheel.bottom_radius = 0.55
			wheel.height = 0.1
			wheel.radial_segments = 14
			_part(n, wheel, wood, Vector3(sd * 0.88, 0.55, e * 1.0), Vector3(0, 0, PI * 0.5))
		_part(n, _boxm(Vector3(0.07, 0.07, 1.9)), wood, Vector3(sd * 0.4, 0.6, 2.3), Vector3(0.18, 0, 0))
	var mound := SphereMesh.new()
	mound.radius = 1.0
	mound.height = 1.3
	mound.radial_segments = 12
	mound.rings = 6
	var mi := _part(n, mound, hay, Vector3(0, 1.3, -0.2))
	mi.scale = Vector3(0.85, 1.0, 1.45)
	return n


## From the HOMECOMING beat the four are at Farmer Cotton's; from the BYWATER beat Men come up
## the Road from Waymeet at the hero holding it, and once they are all down or fled the Road is held.
func _rising(st: QuestState, hp: Vector2) -> void:
	var hold := ShirePlan.waymeet_hold()
	if hp.distance_to(hold) < 40.0:
		st.flags["near_waymeet_road"] = true
	else:
		st.flags.erase("near_waymeet_road")
	var beat := Tale.beat(st)
	if beat >= Tale.HOMECOMING:
		var farm: Vector2 = ShirePlan.cotton_farm(hm).pos
		var far := hp.distance_to(farm) > 40.0
		var f := float(ShirePlan.cotton_farm(hm).facing)
		var at_wedding := _wedding_on(st)
		for e: Array in ShirePlan.homecoming_spots(hm):
			var id: String = e[0]
			var p: Vector2 = e[1]
			if at_wedding and id == "sam_home":   # Sam is up in the Party Field
				if _home.has(id) and (far or not _seen(p)):
					(_home[id] as Node).queue_free()
					_home.erase(id)
				continue
			if not _home.has(id) and (far or not _seen(p)):
				var look := farm - p if id != "sam_home" else Vector2(sin(f), cos(f))
				_home[id] = story.place_shire_person(id, Vector3(p.x, hm.height(p.x, p.y), p.y), atan2(look.x, look.y))
	_battle_lane(beat >= Tale.BYWATER and not st.check({"quest": "the_rising", "done": true}), hp)
	if beat < Tale.BYWATER or not st.check({"quest": "the_rising", "stage": "hold"}) or st.flags.has("rising_held"):
		return
	if _waymeet.is_empty():
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json")
		var from := ShirePlan.waymeet_men_from()
		_waymeet = story.director.add_band(get_parent(), band, from, hm, WAYMEET_MEN, false)
		story.director.make_hostile(WAYMEET_MEN)
		return
	for g in _waymeet:
		if is_instance_valid(g) and not (g as Foe).is_down() and not (g as Foe).fleeing:
			return
	st.apply([{"setFlag": "rising_held"},
		{"msg": "The last of them is down or running back towards Waymeet. Behind you, from the lanes of Bywater, a great shout goes up, and then the sound of a horn, long and clear: the battle in the lane is won." + Deserter.battle_line(st)}])


## The lane on the battle's morning: two farm carts dragged across it, and hobbits with the Tooks'
## bows behind the hedges either side. Built when wanted and out of sight; gone once it is over.
func _battle_lane(want: bool, hp: Vector2) -> void:
	var mid := ShirePlan.battle_lane(0.4)
	if want == (_lane != null) or (hp.distance_to(mid) < 60.0 and _seen(mid)):
		return
	if not want:
		_lane.queue_free()
		_lane = null
		return
	_lane = Node3D.new()
	_lane.name = "BattleLane"
	add_child(_lane)
	var wood := _planks(Color(0.55, 0.45, 0.33))
	for c: Array in ShirePlan.battle_carts():
		var p: Vector2 = c[0]
		var cart := Node3D.new()
		_lane.add_child(cart)
		cart.position = Vector3(p.x, hm.height(p.x, p.y), p.y)
		cart.rotation = Vector3(0, float(c[1]), 0.18)   # tipped a little on its side
		_part(cart, _boxm(Vector3(1.5, 0.12, 2.6)), wood, Vector3(0, 0.8, 0))
		for sd: float in [-1.0, 1.0]:
			_part(cart, _boxm(Vector3(0.07, 0.55, 2.6)), wood, Vector3(sd * 0.72, 1.1, 0))
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.6
			wheel.bottom_radius = 0.6
			wheel.height = 0.09
			wheel.radial_segments = 14
			_part(cart, wheel, wood, Vector3(sd * 0.82, 0.6, 0.3), Vector3(0, 0, PI * 0.5))
		_part(cart, _boxm(Vector3(1.6, 0.6, 0.08)), wood, Vector3(0, 1.1, 1.3))
		_part(cart, _boxm(Vector3(1.6, 0.6, 0.08)), wood, Vector3(0, 1.1, -1.3))
	var folk: Array = Townsfolk.read_list("res://assets/people/shirefolk.json")
	var spots := ShirePlan.battle_archers()
	for i in spots.size():
		if folk.is_empty():
			break
		var info: Dictionary = folk[i % folk.size()]
		var p: Vector2 = spots[i]
		var a := Person.new()
		a.model_path = info.model
		a.tints = Townsfolk.to_tints(info.tints)
		_lane.add_child(a)
		a.scale = Vector3.ONE * float(info.get("scale", 0.78))
		a.global_position = Vector3(p.x, hm.height(p.x, p.y), p.y)
		var to := ShirePlan.battle_lane(0.4) - p   # looking in at the lane
		a.global_rotation.y = atan2(to.x, to.y) + PI
		a.give_bow()


## Old Gamgee's chair, tools and seed potatoes by the cottage down the lane, from the NEW_ROW beat,
## to be carried back up to Number Three.
func _build_new_row() -> void:
	var wood := _planks(Color(0.6, 0.5, 0.38))
	var sack := StandardMaterial3D.new()
	sack.albedo_color = Color(0.66, 0.58, 0.44)
	sack.roughness = 1.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.3, 0.3, 0.3)
	iron.metallic = 0.6
	iron.roughness = 0.5
	var spots := ShirePlan.new_row_things(hm)
	var f := float(ShirePlan.gaffer_cottage(hm).facing)
	var labels := ["old Gamgee's chair", "old Gamgee's tools", "a sack of seed potatoes"]
	for i in 3:
		var p: Vector2 = spots[i]
		var y := hm.height(p.x, p.y)
		var thing := Node3D.new()
		add_child(thing)
		thing.position = Vector3(p.x, y, p.y)
		thing.rotation.y = f + 0.3 * (i - 1)
		match i:
			0:
				_part(thing, _boxm(Vector3(0.5, 0.06, 0.5)), wood, Vector3(0, 0.42, 0))
				_part(thing, _boxm(Vector3(0.5, 0.5, 0.05)), wood, Vector3(0, 0.7, -0.23))
				for x: float in [-0.21, 0.21]:
					for z: float in [-0.21, 0.21]:
						_part(thing, _boxm(Vector3(0.05, 0.42, 0.05)), wood, Vector3(x, 0.21, z))
			1:
				for k in 3:
					var tool := Node3D.new()
					thing.add_child(tool)
					tool.position = Vector3((k - 1) * 0.12, 0, 0)
					tool.rotation = Vector3(-0.25, 0, (k - 1) * 0.15)
					_part(tool, _boxm(Vector3(0.04, 1.15, 0.04)), wood, Vector3(0, 0.75, 0))
					_part(tool, _boxm(Vector3(0.2 if k != 1 else 0.14, 0.24 if k == 0 else 0.06, 0.02)), iron, Vector3(0, 0.12, 0))
			2:
				var cm := CapsuleMesh.new()
				cm.radius = 0.26
				cm.height = 0.8
				_part(thing, cm, sack, Vector3(0, 0.38, 0))
		thing.visible = false
		_new_row_things.append([thing, "newrow_%d" % (i + 1)])
		story.add_clue("newrow_%d" % (i + 1), labels[i], Vector3(p.x, y + 0.5, p.y), "pickup", "new_row", "carry")


## The hedges along the lane up into Bywater: leaf cards in clumps, one mesh.
func _build_lane_hedges() -> void:
	var hedge := SurfaceTool.new()
	hedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3020
	for p: Vector2 in ShirePlan.lane_hedges(hm):
		var y := hm.height(p.x, p.y)
		for k in 5:
			var c := Vector3(p.x + rng.randf_range(-0.5, 0.5), y + rng.randf_range(0.3, 1.4), p.y + rng.randf_range(-0.5, 0.5))
			var out := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.2, 0.5), rng.randf_range(-1.0, 1.0)).normalized()
			TreeFactory._card(hedge, rng, c, rng.randf_range(1.0, 1.5), out)
	var m := MeshKit.finish(hedge)
	if m.get_surface_count() == 0:
		return
	m.surface_set_material(0, TreeFactory.hedge_material())
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.name = "BywaterLaneHedges"
	add_child(mi)


## The stumps of the felled trees along the Bywater lane, from the homecoming; once Sam's young
## trees are planted, a sapling by each.
func _build_stumps() -> void:
	var bark := TreeFactory.cut_bark_material()
	var cut := StandardMaterial3D.new()
	cut.albedo_color = Color(0.78, 0.66, 0.48)
	cut.roughness = 1.0
	var leaf := TreeFactory.leaf_material(TreeFactory.Kind.OAK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1420
	var stumps := ShirePlan.lane_stumps()
	for i in stumps.size():
		var p: Vector2 = stumps[i]
		var y := hm.height(p.x, p.y)
		var stump := Node3D.new()
		add_child(stump)
		stump.position = Vector3(p.x, y, p.y)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32
		cm.bottom_radius = 0.42
		cm.height = 0.55
		cm.radial_segments = 10
		_part(stump, cm, bark, Vector3(0, 0.27, 0))
		var top := CylinderMesh.new()
		top.top_radius = 0.3
		top.bottom_radius = 0.3
		top.height = 0.02
		top.radial_segments = 10
		_part(stump, top, cut, Vector3(0, 0.555, 0))
		# The young tree beside it: a thin stem and a few leaf cards.
		var sapling := Node3D.new()
		add_child(sapling)
		sapling.position = Vector3(p.x + 0.7, hm.height(p.x + 0.7, p.y), p.y)
		var stem := CylinderMesh.new()
		stem.top_radius = 0.02
		stem.bottom_radius = 0.035
		stem.height = 1.6
		stem.radial_segments = 6
		_part(sapling, stem, bark, Vector3(0, 0.8, 0))
		var crown := SurfaceTool.new()
		crown.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 5:
			var c := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(1.2, 1.7), rng.randf_range(-0.2, 0.2))
			TreeFactory._card(crown, rng, c, rng.randf_range(0.5, 0.7), Vector3(rng.randf_range(-1, 1), 0.3, rng.randf_range(-1, 1)).normalized())
		var cmesh := MeshKit.finish(crown)
		cmesh.surface_set_material(0, leaf)
		var mi := MeshInstance3D.new()
		mi.mesh = cmesh
		sapling.add_child(mi)
		var key := "sapling_%d" % (i + 1)
		var u := Usable.new()
		u.verb = "Plant a young tree by"
		u.label = "the stump"
		u.reach = 2.5
		u.position.y = 0.6
		u.on_use = func(_by: Node3D) -> void:
			story.state.fire(QuestBook.TRIGGERS, "plant", key)
		stump.add_child(u)
		stump.visible = false
		sapling.visible = false
		_stumps.append([stump, sapling, key, u])

func _saplings(st: QuestState) -> void:
	var felled := Tale.beat(st) >= Tale.HOMECOMING
	var planting := st.check({"quest": "sams_saplings", "stage": "plant"})
	for e: Array in _stumps:
		var planted := st.flags.has(String(e[2])) or st.check({"quest": "sams_saplings", "done": true})
		(e[0] as Node3D).visible = felled
		(e[1] as Node3D).visible = planted
		(e[1] as Node3D).scale = Vector3.ONE * ShirePlan.sapling_scale(Tale.beat(st))
		var u: Usable = e[3]
		if is_instance_valid(u):
			u.process_mode = Node.PROCESS_MODE_INHERIT if planting and not planted else Node.PROCESS_MODE_DISABLED
			u.visible = planting and not planted


## The Party Tree: cut down by the Chief's Men (the hobbits find it lying lopped and dead in the
## field when they come home), from the summer Bagshot Row is emptied; cleared away by the spring,
## and a young mallorn growing in its place, silver-stemmed, from Sam's nut.
func _build_party_field() -> void:
	var p := ShirePlan.party_tree()
	var y := hm.height(p.x, p.y)
	var bark := TreeFactory.cut_bark_material()
	var cut := StandardMaterial3D.new()
	cut.albedo_color = Color(0.8, 0.68, 0.5)
	cut.roughness = 1.0
	var felled := Node3D.new()
	felled.name = "FelledPartyTree"
	add_child(felled)
	felled.position = Vector3(p.x, y, p.y)
	# The stump, sawn low, its pale cut face up.
	var stump := CylinderMesh.new()
	stump.top_radius = 1.05
	stump.bottom_radius = 1.35
	stump.height = 0.9
	stump.radial_segments = 16
	_part(felled, stump, bark, Vector3(0, 0.35, 0))
	var face := CylinderMesh.new()
	face.top_radius = 1.0
	face.bottom_radius = 1.0
	face.height = 0.03
	face.radial_segments = 16
	_part(felled, face, cut, Vector3(0, 0.81, 0))
	# The trunk lying where it fell, its limbs lopped off and lying by it.
	for t: Array in PARTY_TRUNK:
		var c := CylinderMesh.new()
		c.top_radius = float(t[1])
		c.bottom_radius = float(t[2])
		c.height = float(t[3])
		c.radial_segments = 12
		var at: Vector3 = t[0]
		_part(felled, c, bark, Vector3(at.x, at.y + float(t[2]) * 0.9, at.z), t[4])
		var end := CylinderMesh.new()
		end.top_radius = float(t[2]) - 0.03
		end.bottom_radius = float(t[2]) - 0.03
		end.height = 0.03
		end.radial_segments = 12
		var rot: Vector3 = t[4]
		var b := Basis.from_euler(rot)
		_part(felled, end, cut, Vector3(at.x, at.y + float(t[2]) * 0.9, at.z) - b.y * (float(t[3]) * 0.5 + 0.01), rot)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.8, 14.0)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, 0.9, 8.0)
	felled.add_child(body)
	felled.visible = false
	felled.process_mode = Node.PROCESS_MODE_DISABLED
	# The young mallorn: a slim silver-grey stem and a light crown of pale green-gold leaves.
	var young := Node3D.new()
	young.name = "YoungMallorn"
	add_child(young)
	young.position = Vector3(p.x, y, p.y)
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(0.66, 0.66, 0.62)
	silver.roughness = 0.6
	silver.metallic = 0.15
	var stem := CylinderMesh.new()
	stem.top_radius = 0.035
	stem.bottom_radius = 0.09
	stem.height = 2.6
	stem.radial_segments = 8
	_part(young, stem, silver, Vector3(0, 1.3, 0))
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://shaders/leaves.gdshader")
	leaf.set_shader_parameter("atlas", LeafAtlas.broad())
	leaf.set_shader_parameter("leaf_a", Color(0.42, 0.5, 0.18))
	leaf.set_shader_parameter("leaf_b", Color(0.7, 0.66, 0.28))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3020
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 18:
		var c := Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(1.2, 2.7), rng.randf_range(-0.55, 0.55))
		TreeFactory._card(crown, rng, c, rng.randf_range(0.75, 1.05), Vector3(rng.randf_range(-1, 1), 0.3, rng.randf_range(-1, 1)).normalized())
	# A few slim limbs out from the stem under the crown.
	for k in 4:
		var limb := CylinderMesh.new()
		limb.top_radius = 0.012
		limb.bottom_radius = 0.025
		limb.height = 0.8
		limb.radial_segments = 5
		var a := TAU * k / 4.0 + 0.4
		_part(young, limb, silver, Vector3(cos(a) * 0.28, 1.55 + k * 0.22, sin(a) * 0.28), Vector3(0.0, -a, -0.9))
	var cmesh := MeshKit.finish(crown)
	cmesh.surface_set_material(0, leaf)
	var mi := MeshInstance3D.new()
	mi.mesh = cmesh
	young.add_child(mi)
	# A ring of stones round it, as a planted and cherished thing.
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.6, 0.55)
	stone.roughness = 1.0
	for k in 10:
		var a := TAU * k / 10.0
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.2
		_part(young, sm, stone, Vector3(cos(a) * 0.75, 0.04, sin(a) * 0.75))
	young.visible = false
	_party_field = [felled, young]

## The fallen trunk's pieces, from the stump: [centre on the ground, top radius, bottom radius,
## length, rotation]. It fell south, down the field; two lopped limbs lie beside it.
const PARTY_TRUNK := [
	[Vector3(0.0, 0.0, 7.5), 0.6, 0.95, 13.0, Vector3(PI * 0.5, 0.0, 0.0)],
	[Vector3(2.4, 0.0, 6.0), 0.18, 0.32, 5.5, Vector3(PI * 0.5, 0.0, 0.9)],
	[Vector3(-2.2, 0.0, 10.5), 0.14, 0.26, 4.5, Vector3(PI * 0.5, 0.0, -0.7)],
]

func _party_tree(st: QuestState) -> void:
	if _party_field.is_empty():
		return
	var beat := Tale.beat(st)
	var standing := ShirePlan.party_tree_standing(beat)
	var lying := not standing and beat < Tale.NEW_ROW
	var felled: Node3D = _party_field[0]
	var state := 0 if standing else (1 if lying else 2)
	if state != _party_state:
		_party_state = state
		felled.visible = lying
		felled.process_mode = Node.PROCESS_MODE_INHERIT if lying else Node.PROCESS_MODE_DISABLED
		for n: Node in get_tree().get_nodes_in_group("party_tree"):
			if n is Node3D:
				(n as Node3D).visible = standing
			n.process_mode = Node.PROCESS_MODE_INHERIT if standing else Node.PROCESS_MODE_DISABLED
	(_party_field[1] as Node3D).visible = beat >= Tale.NEW_ROW


## Bagshot Row as the hobbits find it on coming home: the holes dug away into a sand and gravel
## pit, raw yellow banks where the doors were, spoil heaps, a barrow and planks in the cut.
func _build_quarry() -> void:
	var sand := StandardMaterial3D.new()
	var tp := "res://assets/textures/brown_mud_02/brown_mud_02"
	sand.albedo_texture = load(tp + "_diff.jpg")
	sand.albedo_color = Color(1.35, 1.15, 0.78)
	sand.normal_enabled = true
	sand.normal_texture = load(tp + "_nor.jpg")
	sand.roughness = 1.0
	sand.uv1_triplanar = true
	sand.uv1_world_triplanar = true
	sand.uv1_scale = Vector3.ONE * 0.4
	var wood := _planks(Color(0.6, 0.5, 0.38))
	_quarry = Node3D.new()
	_quarry.name = "BagshotRowQuarry"
	add_child(_quarry)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3019
	for h: Dictionary in ShirePlan.bagshot_row():
		var p: Vector2 = h.pos
		var sh := ShirePlan.hole_shape(h)
		var y := hm.height(p.x, p.y)
		var cut := Node3D.new()
		_quarry.add_child(cut)
		cut.position = Vector3(p.x, y, p.y)
		cut.rotation.y = float(h.facing)
		# The raw bank: a wedge of sand where the face and door were, sloping up into the hill.
		var wedge := PrismMesh.new()
		wedge.left_to_right = 0.0
		wedge.size = Vector3(ShirePlan.HOOD + 1.6, float(sh.ry) + 0.6, float(sh.rx) * 2.2)   # x: up the slope
		_part(cut, wedge, sand, Vector3(0, (float(sh.ry) + 0.6) * 0.5 - 0.3, -ShirePlan.HOOD * 0.5 + 0.2), Vector3(0, -PI * 0.5, 0))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(float(sh.rx) * 1.8, float(sh.ry), 1.0)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(0, float(sh.ry) * 0.5, -1.2)
		cut.add_child(body)
		# Spoil heaps in the yard.
		for k in 3:
			var heap := SphereMesh.new()
			heap.radius = rng.randf_range(0.9, 1.4)
			heap.height = heap.radius * 0.9
			heap.radial_segments = 12
			heap.rings = 6
			_part(cut, heap, sand, Vector3(rng.randf_range(-2.5, 2.5), 0.0, rng.randf_range(1.5, 4.0)))
	# A barrow and two planks laid over the cut, by the middle of the row.
	var row := ShirePlan.bagshot_row()
	var mid: Vector2 = ((row[1].pos as Vector2) + (row[2].pos as Vector2)) * 0.5 + Vector2(0, 4.0)
	var my := hm.height(mid.x, mid.y)
	var barrow := Node3D.new()
	_quarry.add_child(barrow)
	barrow.position = Vector3(mid.x, my, mid.y)
	barrow.rotation.y = 0.6
	_part(barrow, _boxm(Vector3(0.7, 0.35, 1.0)), wood, Vector3(0, 0.45, 0), Vector3(0.1, 0, 0))
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.22
	wheel.bottom_radius = 0.22
	wheel.height = 0.07
	_part(barrow, wheel, wood, Vector3(0, 0.22, 0.65), Vector3(0, 0, PI * 0.5))
	for sd: float in [-1.0, 1.0]:
		_part(barrow, _boxm(Vector3(0.05, 0.05, 1.1)), wood, Vector3(sd * 0.3, 0.4, -0.75), Vector3(-0.25, 0, 0))
	for k in 2:
		_part(_quarry, _boxm(Vector3(0.3, 0.05, 3.2)), wood, Vector3(mid.x + 2.0 + k * 0.4, my + 0.05, mid.y + 1.0), Vector3(0, 0.2, 0))
	_quarry.visible = false

func _bagshot_quarry(st: QuestState) -> void:
	if _quarry == null:
		return
	var torn := ShirePlan.row_quarried(Tale.beat(st), st.check({"quest": "bagshot_row", "stage": ["go", "carry"]}))
	var state := 1 if torn else 0
	if state == _quarry_state:
		return
	_quarry_state = state
	_quarry.visible = torn
	_quarry.process_mode = Node.PROCESS_MODE_INHERIT if torn else Node.PROCESS_MODE_DISABLED
	for n: Node in get_tree().get_nodes_in_group("bagshot_row"):
		if n is Node3D:
			(n as Node3D).visible = not torn
		elif n is GPUParticles3D:
			(n as GPUParticles3D).emitting = not torn
		n.process_mode = Node.PROCESS_MODE_DISABLED if torn else Node.PROCESS_MODE_INHERIT


## Bag End's garden spoiled: two huts of raw planks with tarred lean-to roofs, and a heap of
## rubbish and broken things by them (ShirePlan.bag_end_huts).
func _build_bag_end_huts() -> void:
	_huts = Node3D.new()
	_huts.name = "BagEndHuts"
	add_child(_huts)
	var raw := _planks(Color(0.8, 0.72, 0.6))
	var dark := _planks(Color(0.42, 0.33, 0.25))
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color(0.1, 0.09, 0.08)
	tar.roughness = 0.85
	for h: Dictionary in ShirePlan.bag_end_huts():
		var at: Vector2 = h.pos
		var size: Vector2 = h.size
		var y := hm.height(at.x, at.y)
		for c: Vector2 in TownPlan.corners(h):
			y = minf(y, hm.height(c.x, c.y))
		var hut := Node3D.new()
		_huts.add_child(hut)
		hut.position = Vector3(at.x, y, at.y)
		hut.rotation.y = float(h.facing)
		const WALL := 2.3
		_part(hut, _boxm(Vector3(size.x, WALL + 0.6, size.y)), raw, Vector3(0, (WALL - 0.6) * 0.5, 0))
		for i in 5:
			for sd: float in [-1.0, 1.0]:
				_part(hut, _boxm(Vector3(0.14, WALL, 0.07)), dark, Vector3(-size.x * 0.5 + 0.1 + i * (size.x - 0.2) / 4.0, WALL * 0.5, sd * (size.y * 0.5 + 0.035)))
		# A lean-to roof, high at the back, tarred.
		var slope := atan2(0.6, size.y)
		_part(hut, _boxm(Vector3(size.x + 0.5, 0.1, size.y + 0.7)), tar, Vector3(0, WALL + 0.3, 0), Vector3(slope, 0, 0))
		_part(hut, _boxm(Vector3(1.0, 1.9, 0.06)), dark, Vector3(0.6, 0.95, size.y * 0.5 + 0.07))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(size.x, WALL, size.y)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(0, WALL * 0.5, 0)
		hut.add_child(body)
	# The rubbish heap: broken boards, a smashed barrel, sacks.
	var rp := ShirePlan.bag_end() + ShirePlan.BAG_END_RUBBISH
	var ry := hm.height(rp.x, rp.y)
	var sack := StandardMaterial3D.new()
	sack.albedo_color = Color(0.5, 0.45, 0.36)
	sack.roughness = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1419
	for k in 9:
		var a := rng.randf() * TAU
		var r := rng.randf() * 1.2
		_part(_huts, _boxm(Vector3(rng.randf_range(0.8, 1.6), 0.04, 0.18)), dark, Vector3(rp.x + cos(a) * r, ry + 0.1 + k * 0.04, rp.y + sin(a) * r), Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
	for k in 3:
		var cm := CapsuleMesh.new()
		cm.radius = 0.25
		cm.height = 0.8
		_part(_huts, cm, sack, Vector3(rp.x + rng.randf_range(-1.0, 1.0), ry + 0.22, rp.y + rng.randf_range(-1.0, 1.0)), Vector3(PI * 0.5, rng.randf() * TAU, 0))
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.3
	barrel.bottom_radius = 0.3
	barrel.height = 0.8
	_part(_huts, barrel, dark, Vector3(rp.x + 1.2, ry + 0.3, rp.y - 0.6), Vector3(PI * 0.5, 0.7, 0))
	_huts.visible = false
	_huts.process_mode = Node.PROCESS_MODE_DISABLED


## The Chief's new houses at Bywater: one long terrace of raw red brick under a single slate roof,
## four doors straight onto the Road's verge, small windows, a chimney to each, and no gardens.
func _build_chief_row() -> void:
	var h := ShirePlan.chief_row(hm)
	if h.is_empty():
		return
	var at: Vector2 = h.pos
	var size: Vector2 = h.size
	var y := hm.height(at.x, at.y)
	for c: Vector2 in TownPlan.corners(h):
		y = minf(y, hm.height(c.x, c.y))
	_chief_row = Node3D.new()
	_chief_row.name = "ChiefRow"
	add_child(_chief_row)
	_chief_row.position = Vector3(at.x, y, at.y)
	_chief_row.rotation.y = float(h.facing)
	var brick := _stone(Color(0.85, 0.48, 0.38))
	var slate := StandardMaterial3D.new()
	slate.albedo_color = Color(0.24, 0.25, 0.28)
	slate.roughness = 0.8
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.07, 0.07)
	dark.roughness = 1.0
	var door := _planks(Color(0.4, 0.34, 0.28))
	const WALL := 4.8
	_part(_chief_row, _boxm(Vector3(size.x, WALL + 1.0, size.y)), brick, Vector3(0, (WALL - 1.0) * 0.5, 0))
	var rise := 1.8
	var half := size.y * 0.5 + 0.35
	var slab := sqrt(half * half + rise * rise)
	var pitch := atan2(rise, half)
	for sd: float in [-1.0, 1.0]:
		_part(_chief_row, _boxm(Vector3(size.x + 0.4, 0.14, slab)), slate, Vector3(0, WALL + rise * 0.5, sd * half * 0.5), Vector3(sd * pitch, 0, 0))
	var gable := PrismMesh.new()
	gable.size = Vector3(size.y, rise, size.x)
	_part(_chief_row, gable, brick, Vector3(0, WALL + rise * 0.5 - 0.05, 0), Vector3(0, PI * 0.5, 0))
	var units := int(h.units)
	var w := size.x / units
	for k in units:
		var cx := -size.x * 0.5 + w * (k + 0.5)
		_part(_chief_row, _boxm(Vector3(0.95, 2.0, 0.06)), door, Vector3(cx - w * 0.22, 1.0, size.y * 0.5 + 0.03))
		_framed(_chief_row, Vector2(0.7, 0.8), Vector3(cx + w * 0.2, 1.5, size.y * 0.5 + 0.03))
		_framed(_chief_row, Vector2(0.7, 0.7), Vector3(cx, 3.5, size.y * 0.5 + 0.03))
		_framed(_chief_row, Vector2(0.6, 0.7), Vector3(cx, 2.2, -size.y * 0.5 - 0.03))
		_part(_chief_row, _boxm(Vector3(0.7, 1.6, 0.7)), brick, Vector3(cx + w * 0.5 - 0.4 if k < units - 1 else cx, WALL + rise + 0.3, 0))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, WALL, size.y)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, WALL * 0.5, 0)
	_chief_row.add_child(body)
	_chief_row.visible = false
	_chief_row.process_mode = Node.PROCESS_MODE_DISABLED


## The Old Grange: a long barn of old grey stone under deep thatch, with great double doors in its
## side; and the rows of low tarred sheds the Chief's Men put up where it stood.
func _build_grange() -> void:
	var g := ShirePlan.old_grange(hm)
	if g.is_empty():
		return
	var at: Vector2 = g.pos
	var size: Vector2 = g.size
	var y := hm.height(at.x, at.y)
	for c: Vector2 in TownPlan.corners({"pos": at, "size": size + Vector2(4.0, 12.0), "facing": g.facing}):
		y = minf(y, hm.height(c.x, c.y))
	var stone := _stone(Color(0.9, 0.88, 0.82))
	var thatch := Roofing.thatch(Roofing.OLD, 0.35)
	var wood := _planks(Color(0.5, 0.4, 0.3))
	var grange := Node3D.new()
	grange.name = "OldGrange"
	add_child(grange)
	grange.position = Vector3(at.x, y, at.y)
	grange.rotation.y = float(g.facing)
	const WALL := 4.2
	_part(grange, _boxm(Vector3(size.x, WALL + 1.0, size.y)), stone, Vector3(0, (WALL - 1.0) * 0.5, 0))
	var rise := 4.0
	var half := size.y * 0.5 + 0.6
	var slab := sqrt(half * half + rise * rise)
	var pitch := atan2(rise, half)
	for sd: float in [-1.0, 1.0]:
		_part(grange, _boxm(Vector3(size.x + 0.8, 0.5, slab)), thatch, Vector3(0, WALL + rise * 0.5, sd * half * 0.5), Vector3(sd * pitch, 0, 0))
	var gable := PrismMesh.new()
	gable.size = Vector3(size.y, rise, size.x)
	_part(grange, gable, stone, Vector3(0, WALL + rise * 0.5 - 0.05, 0), Vector3(0, PI * 0.5, 0))
	for sd: float in [-1.0, 1.0]:   # the great doors, both long sides
		_part(grange, _boxm(Vector3(3.6, 3.4, 0.08)), wood, Vector3(0, 1.7, sd * (size.y * 0.5 + 0.04)))
	for x: float in [-size.x * 0.33, size.x * 0.33]:   # slit vents
		for sd: float in [-1.0, 1.0]:
			_part(grange, _boxm(Vector3(0.2, 1.1, 0.05)), _plain_dark(), Vector3(x, 2.6, sd * (size.y * 0.5 + 0.03)))
	_grange_solid(grange, Vector3(size.x, WALL, size.y))
	# The sheds: low, tarred, in rows where the grange stood.
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color(0.1, 0.09, 0.08)
	tar.roughness = 0.75
	var tarred := _planks(Color(0.14, 0.12, 0.1))
	var sheds := Node3D.new()
	sheds.name = "GrangeSheds"
	add_child(sheds)
	sheds.position = grange.position
	sheds.rotation.y = grange.rotation.y
	var ss := ShirePlan.GRANGE_SHED_SIZE
	for k in ShirePlan.GRANGE_SHEDS:
		var z := (k - (ShirePlan.GRANGE_SHEDS - 1) * 0.5) * (ss.y + 2.6)
		_part(sheds, _boxm(Vector3(ss.x, 3.0, ss.y)), tarred, Vector3(0, 0.9, z))
		_part(sheds, _boxm(Vector3(ss.x + 0.4, 0.12, ss.y + 0.6)), tar, Vector3(0, 2.45, z), Vector3(atan2(0.5, ss.y), 0, 0))
		for dx: float in [-ss.x * 0.3, ss.x * 0.1]:
			_part(sheds, _boxm(Vector3(1.0, 1.9, 0.06)), wood, Vector3(dx, 0.95, z + ss.y * 0.5 + 0.03))
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(ss.x, 2.4, ss.y)
		cs.shape = bs
		b.add_child(cs)
		b.position = Vector3(0, 1.2, z)
		sheds.add_child(b)
	grange.visible = false
	sheds.visible = false
	grange.process_mode = Node.PROCESS_MODE_DISABLED
	sheds.process_mode = Node.PROCESS_MODE_DISABLED
	_grange = [grange, sheds]

func _plain_dark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.06, 0.06)
	m.roughness = 1.0
	return m

func _grange_solid(parent: Node3D, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.position = Vector3(0, size.y * 0.5, 0)
	parent.add_child(b)


## The gate-house by the Brandywine Bridge: two storeys of new brick, a slate roof, narrow
## straight-sided windows, the door towards the Road. Under the gate's node, so it shows with it.
func _build_gate_house() -> Node3D:
	return _brick_house(_gate, ShirePlan.gate_house(), "GateHouse")

## A new house of the Chief's Men: two storeys of brick, a slate roof, narrow straight-sided
## windows, a plain door, one chimney; hidden until shown. `h` is {pos, size, facing}.
func _brick_house(parent: Node3D, h: Dictionary, name_: String) -> Node3D:
	var at: Vector2 = h.pos
	var size: Vector2 = h.size
	var y := hm.height(at.x, at.y)
	for c: Vector2 in TownPlan.corners(h):
		y = minf(y, hm.height(c.x, c.y))
	var house := Node3D.new()
	house.name = name_
	parent.add_child(house)
	house.global_position = Vector3(at.x, y, at.y)
	house.global_rotation.y = float(h.facing)
	var brick := _stone(Color(0.85, 0.5, 0.4))
	var slate := StandardMaterial3D.new()
	slate.albedo_color = Color(0.24, 0.25, 0.28)
	slate.roughness = 0.8
	var dark := _plain_dark()
	const WALL := 5.6
	_part(house, _boxm(Vector3(size.x, WALL + 0.8, size.y)), brick, Vector3(0, (WALL - 0.8) * 0.5, 0))
	var rise := 1.8
	var half := size.y * 0.5 + 0.3
	var slab := sqrt(half * half + rise * rise)
	var pitch := atan2(rise, half)
	for sd: float in [-1.0, 1.0]:
		_part(house, _boxm(Vector3(size.x + 0.3, 0.14, slab)), slate, Vector3(0, WALL + rise * 0.5, sd * half * 0.5), Vector3(sd * pitch, 0, 0))
	var gable := PrismMesh.new()
	gable.size = Vector3(size.y, rise, size.x)
	_part(house, gable, brick, Vector3(0, WALL + rise * 0.5 - 0.05, 0), Vector3(0, PI * 0.5, 0))
	_part(house, _boxm(Vector3(1.0, 2.0, 0.06)), _planks(Color(0.35, 0.28, 0.22)), Vector3(0, 1.0, size.y * 0.5 + 0.03))
	for x: float in [-size.x * 0.32, size.x * 0.32]:
		for yy: float in [1.6, 4.1]:
			for sd: float in [-1.0, 1.0]:
				_framed(house, Vector2(0.35, 1.1), Vector3(x, yy, sd * (size.y * 0.5 + 0.03)))
	_framed(house, Vector2(0.35, 1.1), Vector3(0, 4.1, size.y * 0.5 + 0.03))
	_part(house, _boxm(Vector3(0.8, 1.4, 0.8)), brick, Vector3(size.x * 0.5 - 0.6, WALL + rise + 0.2, 0))
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, WALL, size.y)
	cs.shape = bs
	b.add_child(cs)
	b.position = Vector3(0, WALL * 0.5, 0)
	house.add_child(b)
	house.visible = false
	house.process_mode = Node.PROCESS_MODE_DISABLED
	return house


## A window of the Chief's buildings in a wall face at `at` (its z on the face; the sign says which
## way the face looks): dark glass that lights at night like every window, in a plank frame, with a
## sill of stone under it. Mean, but a window, not a hole.
func _framed(parent: Node3D, size: Vector2, at: Vector3) -> void:
	var out := signf(at.z) if absf(at.z) > 0.001 else 1.0
	_part(parent, _boxm(Vector3(size.x, size.y, 0.05)), _glass(), at)
	var wood := _frame_wood()
	var fz := at.z + out * 0.04
	for sd: float in [-1.0, 1.0]:
		_part(parent, _boxm(Vector3(0.08, size.y + 0.16, 0.07)), wood, Vector3(at.x + sd * (size.x * 0.5 + 0.04), at.y, fz))
		_part(parent, _boxm(Vector3(size.x + 0.16, 0.08, 0.07)), wood, Vector3(at.x, at.y + sd * (size.y * 0.5 + 0.04), fz))
	_part(parent, _boxm(Vector3(size.x + 0.3, 0.08, 0.2)), _stone(Color(0.85, 0.82, 0.76)), Vector3(at.x, at.y - size.y * 0.5 - 0.1, at.z + out * 0.1))

var _glass_mat: StandardMaterial3D
var _frame_mat: StandardMaterial3D

## The windows' glass: the Shire's own window material (lit from dusk), so these light up too.
func _glass() -> StandardMaterial3D:
	if _glass_mat == null:
		var main := get_parent()
		var shire: Node = main.get("shire") if main and "shire" in main else null
		if shire is Shire and (shire as Shire).window_mat:
			_glass_mat = (shire as Shire).window_mat
		else:
			_glass_mat = StandardMaterial3D.new()
			_glass_mat.albedo_color = Color(0.06, 0.06, 0.07)
			_glass_mat.roughness = 0.2
	return _glass_mat

func _frame_wood() -> StandardMaterial3D:
	if _frame_mat == null:
		_frame_mat = _planks(Color(0.38, 0.3, 0.22))
	return _frame_mat


## Sam and Rose's wedding (Tale.WEDDING, 1 May 3020): the ale, the bread and the garland by Farmer
## Cotton's door, to be carried up to the Party Field; long trestle tables round the young mallorn,
## benches, food, lanterns on poles, and the garland round the tree's stem.
func _build_wedding() -> void:
	var wood := _planks(Color(0.62, 0.5, 0.36))
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.92, 0.9, 0.84)
	cloth.roughness = 0.95
	var bread := StandardMaterial3D.new()
	bread.albedo_color = Color(0.78, 0.56, 0.3)
	bread.roughness = 0.9
	var wicker := StandardMaterial3D.new()
	wicker.albedo_color = Color(0.6, 0.48, 0.3)
	wicker.roughness = 1.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.25, 0.25, 0.25)
	iron.metallic = 0.6
	iron.roughness = 0.5
	var flowers := _garland_material()
	# The things by the farm door.
	var spots := ShirePlan.wedding_things(hm)
	var f := float(ShirePlan.cotton_farm(hm).facing)
	var labels := ["a cask of ale", "a basket of loaves", "the wedding garland"]
	for i in 3:
		var p: Vector2 = spots[i]
		var y := hm.height(p.x, p.y)
		var thing := Node3D.new()
		add_child(thing)
		thing.position = Vector3(p.x, y, p.y)
		thing.rotation.y = f + 0.4 * (i - 1)
		match i:
			0:
				_cask(thing, wood, iron, Vector3(0, 0.3, 0), true)
			1:
				_basket(thing, wicker, bread, cloth, Vector3.ZERO)
			2:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.28
				ring.outer_radius = 0.4
				ring.rings = 16
				ring.ring_segments = 8
				_part(thing, ring, flowers, Vector3(0, 0.06, 0))
		thing.visible = false
		_wed_things.append([thing, "wed_%d" % (i + 1)])
		story.add_clue("wed_%d" % (i + 1), labels[i], Vector3(p.x, y + 0.4, p.y), "pickup", "the_wedding", "carry")
	# The feast in the Party Field.
	_wed_tables = Node3D.new()
	_wed_tables.name = "WeddingFeast"
	add_child(_wed_tables)
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	for t: Array in ShirePlan.wedding_tables():
		var p: Vector2 = t[0]
		var table := Node3D.new()
		_wed_tables.add_child(table)
		table.position = Vector3(p.x, hm.height(p.x, p.y), p.y)
		table.rotation.y = float(t[1])
		_part(table, _boxm(Vector3(4.2, 0.06, 0.9)), wood, Vector3(0, 0.72, 0))
		_part(table, _boxm(Vector3(4.3, 0.01, 1.0)), cloth, Vector3(0, 0.755, 0))
		for x: float in [-1.8, 1.8]:
			_part(table, _boxm(Vector3(0.08, 0.7, 0.75)), wood, Vector3(x, 0.35, 0))
		for z: float in [-0.85, 0.85]:
			_part(table, _boxm(Vector3(4.0, 0.05, 0.3)), wood, Vector3(0, 0.42, z))
			for x: float in [-1.6, 1.6]:
				_part(table, _boxm(Vector3(0.06, 0.4, 0.25)), wood, Vector3(x, 0.2, z))
		# Food along it: loaves, pies, a cheese, jugs.
		for k in 9:
			var x := -1.8 + k * 0.45 + rng.randf_range(-0.08, 0.08)
			var z := rng.randf_range(-0.25, 0.25)
			match k % 3:
				0:
					var loaf := SphereMesh.new()
					loaf.radius = 0.12
					loaf.height = 0.14
					_part(table, loaf, bread, Vector3(x, 0.82, z))
				1:
					var pie := CylinderMesh.new()
					pie.top_radius = 0.15
					pie.bottom_radius = 0.13
					pie.height = 0.07
					_part(table, pie, bread, Vector3(x, 0.8, z))
				2:
					var jug := CylinderMesh.new()
					jug.top_radius = 0.05
					jug.bottom_radius = 0.08
					jug.height = 0.2
					_part(table, jug, wicker, Vector3(x, 0.86, z))
	# The ale on its trestle by the tree, and lanterns on poles round the field.
	var tree := ShirePlan.party_tree()
	var ale := tree + Vector2(2.6, 1.0)
	var trestle := Node3D.new()
	_wed_tables.add_child(trestle)
	trestle.position = Vector3(ale.x, hm.height(ale.x, ale.y), ale.y)
	_part(trestle, _boxm(Vector3(0.9, 0.05, 0.6)), wood, Vector3(0, 0.55, 0))
	for x: float in [-0.38, 0.38]:
		_part(trestle, _boxm(Vector3(0.06, 0.55, 0.5)), wood, Vector3(x, 0.27, 0))
	_cask(trestle, wood, iron, Vector3(0, 0.85, 0), false)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.85, 0.55)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.7, 0.35)
	glass.emission_energy_multiplier = 1.5
	for k in 6:
		var a := PI * 0.15 + PI * 0.7 * k / 5.0
		var lp := tree + Vector2(cos(a), sin(a)) * 13.0
		var pole := Node3D.new()
		_wed_tables.add_child(pole)
		pole.position = Vector3(lp.x, hm.height(lp.x, lp.y), lp.y)
		_part(pole, _boxm(Vector3(0.07, 2.6, 0.07)), wood, Vector3(0, 1.3, 0))
		_part(pole, _boxm(Vector3(0.45, 0.04, 0.04)), wood, Vector3(0.2, 2.5, 0))
		_part(pole, _boxm(Vector3(0.16, 0.22, 0.16)), glass, Vector3(0.38, 2.35, 0))
	_wed_tables.visible = false
	_wed_tables.process_mode = Node.PROCESS_MODE_DISABLED
	# The garland round the young mallorn's stem.
	_wed_garland = Node3D.new()
	add_child(_wed_garland)
	_wed_garland.position = Vector3(tree.x, hm.height(tree.x, tree.y), tree.y)
	var g := TorusMesh.new()
	g.inner_radius = 0.14
	g.outer_radius = 0.24
	g.rings = 16
	g.ring_segments = 8
	_part(_wed_garland, g, flowers, Vector3(0, 1.0, 0), Vector3(0.12, 0, 0))
	_wed_garland.visible = false


## Flowers for a garland: a speckled mix of cowslip yellow, bluebell blue, blossom white and leaves.
func _garland_material() -> StandardMaterial3D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1420
	var cols := [Color(0.3, 0.45, 0.18), Color(0.3, 0.45, 0.18), Color(0.95, 0.82, 0.3), Color(0.45, 0.5, 0.85), Color(0.97, 0.93, 0.9), Color(0.95, 0.7, 0.75)]
	for y in 32:
		for x in 32:
			img.set_pixel(x, y, cols[rng.randi() % cols.size()])
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.9
	return m


## A small cask with iron hoops, on its side (or standing).
func _cask(parent: Node3D, wood: Material, iron: Material, at: Vector3, standing: bool) -> void:
	var rot := Vector3.ZERO if standing else Vector3(0, 0, PI * 0.5)
	var c := CylinderMesh.new()
	c.top_radius = 0.22
	c.bottom_radius = 0.22
	c.height = 0.55
	c.radial_segments = 14
	_part(parent, c, wood, at, rot)
	var b := Basis.from_euler(rot)
	for k: float in [-0.2, 0.0, 0.2]:
		var h := CylinderMesh.new()
		h.top_radius = 0.235 if k != 0.0 else 0.245
		h.bottom_radius = h.top_radius
		h.height = 0.03
		h.radial_segments = 14
		_part(parent, h, iron, at + b.y * k, rot)


## A basket of loaves under a cloth.
func _basket(parent: Node3D, wicker: Material, bread: Material, cloth: Material, at: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.3
	c.bottom_radius = 0.24
	c.height = 0.28
	c.radial_segments = 12
	_part(parent, c, wicker, at + Vector3(0, 0.14, 0))
	for k in 3:
		var loaf := SphereMesh.new()
		loaf.radius = 0.11
		loaf.height = 0.14
		_part(parent, loaf, bread, at + Vector3(-0.1 + k * 0.1, 0.3, 0.05 * (k - 1)))
	_part(parent, _boxm(Vector3(0.36, 0.01, 0.3)), cloth, at + Vector3(0.08, 0.36, 0), Vector3(0, 0.3, 0.2))


func _wedding_on(st: QuestState) -> bool:
	return Tale.beat(st) == Tale.WEDDING and not st.check({"quest": "the_wedding", "done": true})


func _wedding(st: QuestState, hp: Vector2) -> void:
	var tree := ShirePlan.party_tree()
	if hp.distance_to(tree) < ShirePlan.WEDDING_NEAR:
		st.flags["near_party_field"] = true
	else:
		st.flags.erase("near_party_field")
	var done := st.check({"quest": "the_wedding", "done": true})
	var carrying := st.check({"quest": "the_wedding", "stage": "carry"})
	for e: Array in _wed_things:
		(e[0] as Node3D).visible = carrying and not st.flags.has(String(e[1]))
	var carried := st.flags.has("wed_1") and st.flags.has("wed_2") and st.flags.has("wed_3")
	var up := ShirePlan.wedding_tables_up(Tale.beat(st), carried, done)
	var far := hp.distance_to(tree) > 60.0
	if _wed_tables and _wed_tables.visible != up and (far or not _seen(tree)):
		_wed_tables.visible = up
		_wed_tables.process_mode = Node.PROCESS_MODE_INHERIT if up else Node.PROCESS_MODE_DISABLED
	if _wed_garland:
		_wed_garland.visible = st.flags.has("wed_3") or done
	# The guests, on the day.
	var on := _wedding_on(st)
	if on and _wed_folk.is_empty() and (far or not _seen(tree)):
		var crowd: Array = Townsfolk.read_list("res://assets/people/shirefolk.json")
		var k := 0
		for e: Array in ShirePlan.wedding_folk():
			var id: String = e[0]
			var p: Vector2 = e[1]
			var at := Vector3(p.x, hm.height(p.x, p.y), p.y)
			var person: Person = null
			if id != "":
				person = story.place_shire_person(id, at, float(e[2]), id in ["sam_home", "rosie"])
			elif not crowd.is_empty():
				var info: Dictionary = crowd[k % crowd.size()]
				k += 1
				person = Person.new()
				person.model_path = info.model
				person.tints = Townsfolk.to_tints(info.tints)
				add_child(person)
				person.scale = Vector3.ONE * float(info.get("scale", 0.78))
				person.global_position = at
				person.global_rotation.y = float(e[2]) + PI
			if person:
				_wed_folk.append(person)
	elif not on and not _wed_folk.is_empty() and (far or not _seen(tree)):
		for n: Node in _wed_folk:
			if is_instance_valid(n):
				n.queue_free()
		_wed_folk.clear()
	# Rosie at her mother's door, from the asking until the day.
	var farm: Vector2 = ShirePlan.cotton_farm(hm).pos
	var want_rosie := Tale.beat(st) < Tale.WEDDING and st.check({"quest": "the_wedding", "stage": ["carry", "feast"]})
	var rs := ShirePlan.rosie_spot(hm)
	var farm_far := hp.distance_to(farm) > 40.0
	if want_rosie and _rosie == null and (farm_far or not _seen(rs)):
		var to := farm - rs
		_rosie = story.place_shire_person("rosie", Vector3(rs.x, hm.height(rs.x, rs.y), rs.y), atan2(-to.x, -to.y))
	elif not want_rosie and _rosie and (farm_far or not _seen(rs)):
		_rosie.queue_free()
		_rosie = null


## Three baskets of red apples under Farmer Cotton's trees, the year of plenty.
func _build_plenty() -> void:
	var wicker := StandardMaterial3D.new()
	wicker.albedo_color = Color(0.6, 0.48, 0.3)
	wicker.roughness = 1.0
	var apple := StandardMaterial3D.new()
	apple.albedo_color = Color(0.72, 0.14, 0.1)
	apple.roughness = 0.55
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.3, 0.42, 0.18)
	leaf.roughness = 0.9
	var spots := ShirePlan.plenty_baskets(hm)
	for i in 3:
		var p: Vector2 = spots[i]
		var y := hm.height(p.x, p.y)
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3(p.x, y, p.y)
		b.rotation.y = i * 1.3
		_basket(b, wicker, apple, leaf, Vector3.ZERO)
		for k in 5:
			var a := SphereMesh.new()
			a.radius = 0.06
			a.height = 0.11
			_part(b, a, apple, Vector3(cos(k * 1.3) * 0.15, 0.33 + (k % 2) * 0.05, sin(k * 1.3) * 0.15))
		b.visible = false
		_plenty.append([b, "plenty_%d" % (i + 1)])
		story.add_clue("plenty_%d" % (i + 1), "a basket of apples", Vector3(p.x, y + 0.4, p.y), "pickup", "year_of_plenty", "carry")
