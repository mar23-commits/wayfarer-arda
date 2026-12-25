## Travellers on the East Road (core/road_folk.gd): every so often, while the hero walks the Road in
## the wilds, a party comes along it towards them from out of sight, walks by (stopping to talk if
## spoken to) and goes on until it is far behind.
class_name RoadTravellers
extends Node3D

var hm: HeightMap
var story: Story
var _walked := 0.0         # seconds on the Road since the last party came
var _count := 0
var _party: Array = []     # [Person]
var _lead := 0.0           # the leader's distance along the Road
var _dir := 1.0
var _speed := 1.1
const TURN_RATE := 6.0
const STOP_NEAR := 3.2     # they stop while the hero stands this close
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(heights: HeightMap, the_story: Story) -> void:
	hm = heights
	story = the_story

func _process(dt: float) -> void:
	if story == null or story.hero == null or not story.hero.is_inside_tree():
		return
	var h3 := story.hero.global_position
	var hp := Vector2(h3.x, h3.z)
	if _party.is_empty():
		if RoadFolk.on_their_road(hp):
			_walked += dt
		if _walked >= RoadFolk.EVERY:
			_try_meet(hp)
		return
	var near := false
	for p: Person in _party:
		if is_instance_valid(p) and Vector2(p.position.x, p.position.z).distance_to(hp) < STOP_NEAR:
			near = true
	var talking := story.talk_page != null and story.talk_page.is_open()
	var speed := 0.0 if near or (talking and absf(WorldLayout.road_along(hp) - _lead) < 8.0) else _speed
	_lead += _dir * speed * dt
	for k in _party.size():
		var p: Person = _party[k]
		if not is_instance_valid(p):
			continue
		var at: Array = RoadFolk.place(_lead, _dir, k)
		var pos: Vector2 = at[0]
		var way: Vector2 = at[1]
		p.position = Vector3(pos.x, hm.height(pos.x, pos.y), pos.y)
		var want := atan2(-way.x, -way.y)   # as the townsfolk turn to their way
		if speed == 0.0 and near:
			var to := hp - pos
			want = atan2(-to.x, -to.y)
		p.rotation.y = HeroMotion.turn_toward(p.rotation.y, want, TURN_RATE, dt)
		p.animate(dt, speed / p.scale.x, false, true)
	# Gone once far behind (or the Road left their stretch).
	var lp: Vector2 = RoadFolk.place(_lead, _dir, 0)[0]
	if lp.distance_to(hp) > RoadFolk.GONE_AT or not RoadFolk.on_their_road(lp):
		if lp.distance_to(hp) > 120.0 and not _seen(lp):
			for p: Person in _party:
				if is_instance_valid(p):
					p.queue_free()
			_party.clear()

## A party comes into the world along the Road ahead of or behind the hero, out of sight, walking
## towards them; if both ways are in view or off their road, it waits for a better moment.
func _try_meet(hp: Vector2) -> void:
	var s := WorldLayout.road_along(hp)
	for side: float in ([1.0, -1.0] if _count % 2 == 0 else [-1.0, 1.0]):
		var lead := s + side * RoadFolk.MEET_AT
		var at: Vector2 = WorldLayout.road_at(lead)
		if not RoadFolk.on_their_road(at) or _seen(at):
			continue
		var k := RoadFolk.kind(_count)
		_count += 1
		_walked = 0.0
		_lead = lead
		_dir = -side
		_speed = float(k[2])
		var ids: Array = [k[0]] + (k[1] as Array)
		for i in ids.size():
			var pl: Array = RoadFolk.place(_lead, _dir, i)
			var pos: Vector2 = pl[0]
			var way: Vector2 = pl[1]
			var p := story.place_shire_person(String(ids[i]), Vector3(pos.x, hm.height(pos.x, pos.y), pos.y), atan2(way.x, way.y), i == 0)
			if p:
				_party.append(p)
		return

func _seen(p: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return false
	return cam.is_position_in_frustum(Vector3(p.x, hm.height(p.x, p.y) + 1.0, p.y))
