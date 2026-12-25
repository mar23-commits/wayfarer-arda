## 25 December at dusk (core/company.gd): the Company comes down from the porch of the house of
## Elrond, crosses the narrow bridge and goes away south down the valley. The hero only watches.
class_name CompanySetsOut
extends Node3D

var hm: HeightMap
var hero: Node3D
var state: QuestState
var sky: SkyRig
var story_info: Dictionary
var hud: GameHud
var _walkers: Array = []        # [Node3D, metres behind the first, id]
var _way: Array = []
var _deck_y := 0.0
var _t := -1.0
var _said := {}
static var start_at := -1.0     # pictures only (--company=seconds)
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(heights: HeightMap, the_hero: Node3D, quests: QuestState, the_sky: SkyRig, info: Dictionary) -> void:
	hm = heights
	hero = the_hero
	state = quests
	sky = the_sky
	story_info = info
	var f := Rivendell.frame()
	var steps := f * Council.STEPS
	var front := f * Vector3(0.0, 0.0, 20.5)
	_way = Company.way(Vector2(steps.x, steps.z), Vector2(front.x, front.z))
	var e := Company.bridge_east()
	var w := Company.bridge_west()
	var half := Company.bridge_half()
	var rx := WorldLayout.loudwater_x(Company.bridge_z())
	# The deck as world/rivendell.gd lays it: level with the higher bank, its top 0.1 m above.
	_deck_y = maxf(hm.height(rx - half, e.y), hm.height(rx + half, w.y)) + 0.1

func _say(key: String, text: String, secs := 7.0) -> void:
	if _said.has(key) or hud == null:
		return
	_said[key] = true
	hud.say(text, secs)

func _make() -> void:
	for wk: Array in Company.WALKERS:
		var id: String = wk[0]
		if id == "bill":
			var bill := Pony.new()
			add_child(bill)
			bill.setup(hm, _way[0], 0.0, Color(0.55, 0.45, 0.38))
			bill.set_physics_process(false)
			_walkers.append([bill, float(wk[1]), id])
			continue
		if not story_info.has(id):
			continue
		var info: Dictionary = story_info[id]
		var p := Person.new()
		p.model_path = info.model
		p.tints = Townsfolk.to_tints(info.tints)
		add_child(p)
		p.scale = Vector3.ONE * float(info.get("scale", 1.0))
		_walkers.append([p, float(wk[1]), id])

func _free() -> void:
	for e: Array in _walkers:
		if is_instance_valid(e[0]):
			(e[0] as Node).queue_free()
	_walkers.clear()

func _ground(p: Vector2) -> float:
	var y := hm.height(p.x, p.y)
	if Company.on_bridge(p):
		y = maxf(y, _deck_y)
	return y

func _process(dt: float) -> void:
	if hero == null or sky == null:
		return
	var b := Tale.beat(state)
	if b == Tale.COMPANY and state.check({"quest": "the_company", "stage": "winter"}):
		state.apply([{"quest": "the_company", "stage": "watch"}])
		_say("day", "Midwinter is past. The scouts have come home, and word goes quietly round the house: a company sets out tonight, at dusk.", 8.0)
	var on := b == Tale.COMPANY and not state.check({"quest": "the_company", "done": true}) \
		and (sky.clock.hour >= Company.SETS_OUT or start_at >= 0.0)
	if not on:
		if not _walkers.is_empty():
			_free()
		return
	if _t < 0.0:
		_t = maxf(0.0, start_at)
		_make()
		_say("out", "They are coming down from the porch in the grey dusk: the wizard, the Ranger, the four hobbits, the tall Man from the South, the Elf of the woods, the young Dwarf, and a pony laden with packs. No one sings.", 9.0)
	_t += dt
	var lead := Company.lead_s(_t)
	for e: Array in _walkers:
		var node: Node3D = e[0]
		var s := maxf(0.0, lead - float(e[1]))
		var a := StoneTrolls.along_path(_way, s)
		var c := StoneTrolls.along_path(_way, s + 0.6)
		var moving := s > 0.0 and s < StoneTrolls.path_length(_way)
		node.global_position = Vector3(a.x, _ground(a), a.y)
		node.rotation.y = atan2(-(c - a).x, -(c - a).y)
		if node is Pony:
			(node as Pony).facing = node.rotation.y
			(node as Pony)._play("walk" if moving else "idle", 0.85)
		else:
			(node as Person).animate(dt, (Company.PACE if moving else 0.0) / node.scale.x, false, true)
		node.visible = lead >= float(e[1])
	if lead > 120.0:
		_say("bridge", "They cross the narrow bridge one by one, the pony last but one, and turn south along the far side of the river.", 7.0)
	if Company.gone(_t):
		state.apply([{"quest": "the_company", "complete": "gone"}])
		_free()
