## The last ship (core/havens_plan.gd): Frodo and Sam at Bag End's gate as they ride out
## (Tale.FAREWELL), Merry come with Gandalf's word, the ride west taken as a rest, the folk on the
## long quay at the Grey Havens (Tale.HAVENS), the white ship sailing into the West, and the ride
## home to the feast (world/feast_page.gd).
class_name HavensTale
extends Node3D

var hm: HeightMap
var hero: Node3D
var story: Story
var far_west: FarWest
var feast: FeastPage
var _gate: Dictionary = {}     # id -> Person at Bag End's gate
var _quay: Dictionary = {}     # id -> Person on the long quay
var _sail_t := -1.0
var _feast_done := false
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(heights: HeightMap, the_hero: Node3D, the_story: Story, the_far_west: FarWest) -> void:
	hm = heights
	hero = the_hero
	story = the_story
	far_west = the_far_west

func _hp() -> Vector2:
	return Vector2(hero.global_position.x, hero.global_position.z)

func _seen(p: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var at := Vector3(p.x, hm.height(p.x, p.y) + 1.0, p.y)
	return not cam.is_position_behind(at) and cam.global_position.distance_to(at) < 120.0

func _place(id: String, p: Vector2, look: Vector2, talk: bool, floor_y := -INF) -> Person:
	var to := look - p
	return story.place_shire_person(id, Vector3(p.x, maxf(hm.height(p.x, p.y), floor_y), p.y), atan2(to.x, to.y), talk)

func _process(dt: float) -> void:
	if hero == null or story == null or story.state == null:
		return
	var st: QuestState = story.state
	var hp := _hp()
	var beat := Tale.beat(st)
	_flag(st, "near_bag_end", hp.distance_to(HavensPlan.bag_end_gate()) < HavensPlan.NEAR_BAG_END)
	_flag(st, "near_havens", hp.distance_to(WorldLayout.MITHLOND) < HavensPlan.NEAR_HAVENS)
	# Frodo and Sam at the gate, and Merry come up the Hill, on the evening they ride out.
	var gate_on := beat == Tale.FAREWELL and not st.check({"quest": "the_last_ship", "stage": ["ride", "quay"]})
	var g := HavensPlan.bag_end_gate()
	if gate_on and _gate.is_empty() and (hp.distance_to(g) > 40.0 or not _seen(g)):
		for e: Array in HavensPlan.farewell_spots():
			var id: String = e[0]
			_gate[id] = _place(id, e[1], g + Vector2(0, 20.0) if id != "merry_home" else g, true)
	elif not gate_on and not _gate.is_empty() and (hp.distance_to(g) > 40.0 or not _seen(g)):
		for n: Node in _gate.values():
			if is_instance_valid(n):
				n.queue_free()
		_gate.clear()
	# The ride west, taken as a rest: some days on, at the Havens' gate in the late afternoon.
	if st.flags.has("havens_ride") and not st.flags.has("havens_ridden"):
		st.flags["havens_ridden"] = true
		_move_hero(HavensPlan.ride_end(), WorldLayout.MITHLOND, 16.5, HavensPlan.RIDE_DAYS)
		st.apply([{"msg": "Days on the Road west with Merry and Pippin, past Michel Delving and over the Far Downs, and up through the Tower Hills under the white towers. On the evening of the twenty-ninth the Road comes down to the sea, and there are the Grey Havens, and a white ship at the quay."}])
	if beat == Tale.HAVENS and st.check({"quest": "the_last_ship", "stage": "ride"}):
		st.apply([{"quest": "the_last_ship", "stage": "quay"}])
	# The folk on the long quay.
	var quay_on := beat == Tale.HAVENS
	var q := HavensPlan.on_quay(46.0)
	var q_far := hp.distance_to(q) > 60.0
	if quay_on and _quay.is_empty() and (q_far or not _seen(q)):
		var ship_at := Vector2(far_west.ship_berth.origin.x, far_west.ship_berth.origin.z) if far_west else q + Vector2(0, 8)
		for e: Array in HavensPlan.quay_folk():
			var id: String = e[0]
			if st.flags.has("ship_sailed") and id in HavensPlan.SAIL:
				continue
			var p: Person = _place(id, e[1], ship_at, bool(e[2]), FarWest.QUAY_TOP)   # on the quay's stones, not the sea-bed
			if p:
				_quay[id] = p
	# The ship sails: those going aboard go up the gangway, and she draws out into the West.
	if st.flags.has("ship_sailed") and far_west and far_west.ship:
		if _sail_t < 0.0:
			_sail_t = 0.0
			for id: String in HavensPlan.SAIL:
				if _quay.has(id) and is_instance_valid(_quay[id]):
					(_quay[id] as Node).queue_free()
				_quay.erase(id)
			st.apply([{"msg": "They go up the gangway one by one, and the Elves cast off the ropes. A sail is hoisted, grey as the evening; the wind comes from the land, and the white ship slips out down the long grey firth, smaller and smaller, until there is only a light on the water, and then none."}])
		if _sail_t < HavensPlan.SAIL_TIME:
			_sail_t += dt
		far_west.ship.transform = Transform3D(far_west.ship_berth.basis, far_west.ship_berth.origin + HavensPlan.ship_offset(_sail_t))
		far_west.ship.visible = _sail_t < HavensPlan.SAIL_TIME
	# The ride home, and the feast.
	if st.flags.has("ending_feast") and not st.flags.has("feast_held") and not _feast_done:
		_feast_done = true
		st.flags["feast_held"] = true
		_move_hero(HavensPlan.bag_end_gate() + Vector2(0, 14.0), HavensPlan.bag_end_gate(), 19.0, HavensPlan.RIDE_DAYS)
		for n: Node in _quay.values():
			if is_instance_valid(n):
				n.queue_free()
		_quay.clear()
		if feast:
			feast.open_feast(st)

func _flag(st: QuestState, key: String, on: bool) -> void:
	if on:
		st.flags[key] = true
	else:
		st.flags.erase(key)

func _move_hero(at: Vector2, look: Vector2, hour: float, days: int) -> void:
	hero.global_position = Vector3(at.x, hm.height(at.x, at.y) + 0.3, at.y)
	if hero is Hero:
		var to := look - at
		(hero as Hero).yaw = atan2(-to.x, -to.y)
		(hero as Hero).body_yaw = (hero as Hero).yaw
	if story.sky:
		story.sky.clock.hour = hour
		story.sky.clock.days_lived += days
