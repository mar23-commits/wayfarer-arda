## Runs the story in the world (chapter 1): holds the QuestState, puts the story's people and
## things where they belong, opens their talk, turns world events into quest triggers, and tells
## the HUD what to show (messages, echoes, the quest you follow and where it lies).
class_name Story
extends Node3D

var state := QuestState.new(QuestBook.QUESTS)
var hm: HeightMap
var hero: Hero
var director: FightDirector
var hud: GameHud
var talk_page: TalkPage
var trade_page: TradePage
var sky: SkyRig
var _people := {}            # story id -> Person
var pony: Inside             # the Prancing Pony's common room
var barrow: Inside           # the barrow with the fallen door-stone (built by place_fallen_barrow)
var ferny_house: Dictionary
var _garden := Vector2.ZERO  # behind Ferny's house, where he meets the southerner after dark
var _in_garden := false
var _night_pair: Array = []  # Ferny and the southerner in the garden at night
var _ferny_day: Person
var stable: Dictionary       # Brannock's stable (Ponies off the Tether)
var ponies: Array = []       # the bay and the little grey
var _thieves_left := 0
var farm: Dictionary         # the farm at Archet's north edge (The Wolves at Archet)
var nat: Person
var _nat_bree := Vector3.ZERO
var _nat_farm := Vector3.ZERO
var _waves: Array = []       # the rush of wolves now at the farm
var _wave_no := 0
var _nat_bow: AllyArcher
## Nat can be bitten while he holds the farm with you. Brought down, he lies wounded until the
## wolves are gone and then gets up: he never dies in chapter 1 (flag "nat_wounded").
const NAT_HEALTH := 60.0
var nat_fighter: Fighter
var arrows: Arrows
var _search_clues: Array = []   # [Usable, quest, stage]: shown only while that quest is at that stage
const WOLF_MODEL := "res://assets/creatures/wolf.glb"
var _story_info: Dictionary   # story.json, for people made later (the hobbits leaving)
var _rider: Pony              # a black horse far down the Road at dusk
var _rider_left := 0.0
var _raided := false
var _arrived := false
var _ferny_friends: Array = []
var _leaving: Array = []      # [Node3D, offset along the way] while the hobbits leave Bree
var _leave_path := PackedVector2Array()
var _leave_t := -1.0
var _box: Node3D
var _band_gone := false
var _in_camp := false

const CAMP_RADIUS := 14.0

## Where quests point on the compass, by quest stage: a place id resolved by place_pos().
const TARGETS := {
	"chetwood_thieves": {"start": "wat", "camp_known": "camp", "found_camp": "camp", "have_box": "barliman"},
	"squint_eyed": {"watch": "ferny_garden", "overheard": "strider", "tell": "strider"},
	"strangers": {"harry": "harry", "strider": "strider", "watch": "west_gate", "letter": "barliman"},
	"raid": {"start": "ferny_friends", "back": "ostler"},
	"archet_wolves": {"go": "farm", "hold": "farm", "search": "farm", "talk": "nat"},
	"ponies": {"start": "stable", "clues": "brannock", "chase": "pony_camp", "lead": "stable", "returned": "brannock"},
	"grey_rider": {"pony": "gandalf"},
	"spies": {"follow": "spy", "inn": "spy"},
	"marsh_lamps": {"keeper": "fenn", "lamps": "lamp", "back": "fenn"},
	"weathertop_lights": {"lights": "weathertop", "climb": "weathertop", "search": "wt_sign"},
	"dell_night": {"morning": "dell", "search": "dell_sign"},
	"last_bridge": {"held": "bridge", "stone": "bridge_stone"},
	"three_trolls": {"trail": "troll_sign", "clearing": "troll_sign"},
	"the_ford": {"watch": "ford"},
	"rivendell": {"seek": "elf_1"},
	"many_meetings": {"gardens": "bilbo"},
	"the_council": {"wait": "rivendell_gardens"},
	"the_company": {"winter": "elf_1", "watch": "rivendell_gardens"},
	"word_west": {"go_west": "brandywine_bridge"},
	"fallen_door": {"seek": "fallen_barrow", "inside": "barrow_gold"},
	"gatherers": {"inn": "green_dragon", "hide": "stores", "dusk": "sister_door", "thain": "great_smials"},
	"lockholes": {"go": "lockholes", "door": "lockholes"},
	"bridge_gate": {"gate": "bridge_gate"},
	"word_buckland": {"maggot": "maggot", "watch": "maggot"},
	"buckland_answer": {"took": "great_smials"},
	"seed_corn": {"go": "seed_shed", "back": "green_dragon"},
	"the_rules": {"stopped": "shirriffs"},
	"old_mill": {"go": "mill_site", "back": "green_dragon"},
	"bagshot_row": {"go": "gaffer", "carry": "gaffer_things"},
	"cotton_harvest": {"go": "cotton", "carry": "harvest_sacks"},
	"bows_for_bywater": {"go": "great_smials", "carry": "cotton"},
	"the_rising": {"gather": "merry_home", "hold": "waymeet_road"},
	"new_row": {"go": "gaffer", "carry": "new_row_things"},
	"sams_saplings": {"plant": "lane_stumps"},
	"the_wedding": {"carry": "wedding_things", "feast": "party_field"},
	"year_of_plenty": {"carry": "plenty_baskets"},
	"the_last_ship": {"ride": "havens", "quay": "havens_quay"},
	"dwarf_caravan": {"track": "caravan_camp", "return": "caravan"},
	"tower_wolves": {"fold": "tower_fold", "back": "tower_warden"},
	"old_stones": {"beacon": "beacon_cart", "stone": "beacon_stone", "choose": "beacon_cart"},
	"sea_longing": {"find": "havens_slip", "back": "wellbank_door"},
	"ranger_cache": {"seek": "ranger_cache", "letter": "barliman"},
	"bree_fight": {"go": "west_gate", "hold": "west_gate", "after": "barliman"},
	"pony_home": {"coax": "stray_pony", "lead": "stable"},
	"lobelia": {"scene": "bag_end_gate"},
	"deserter": {"met": "green_dragon"},
	"robin_feather": {"board": "rules_board"},
	"apple_thief": {"caught": "cotton"},
	"woodcutters_supper": {"ask": "woodcutter"},
	"thain_bounds": {"post": "bounds_stone", "wait": "bounds_stone", "men": "bounds_men", "fight": "bounds_men"},
}
const GARDEN_RADIUS := 7.0

func setup(heights: HeightMap, the_hero: Hero, fights: FightDirector) -> void:
	hm = heights
	hero = the_hero
	director = fights
	var story: Dictionary = _read("res://assets/people/story.json")
	var inn := TownPlan.inn()
	# The Pony's common room, entered by its front door. Barliman, Wat, Nob and Strider are inside.
	pony = Inside.new()
	add_child(pony)
	pony.setup(InsidePlan.pony(), inn, hm)
	for id: String in pony.plan.people:
		var spot: Dictionary = pony.plan.people[id]
		_place_person(id, story, pony, pony.world_point(spot.at), pony.world_facing(float(spot.facing)))
	var door := TownPlan.door_point(inn)
	var fwd := Vector2(sin(inn.facing), cos(inn.facing))
	var enter := Usable.new()
	enter.verb = "Enter"
	enter.label = pony.plan.name
	enter.reach = 2.5
	add_child(enter)
	enter.global_position = Vector3(door.x + fwd.x * 0.2, TownPlan.floor_height(hm, inn) + 1.3, door.y + fwd.y * 0.2)
	enter.on_use = func(by: Node3D) -> void:
		if by is Hero and not director.any_fighting():
			pony.enter(by)
		elif hud:
			hud.say("Not with a fight on your heels.")
	_place_ferny(story)
	_place_ponies(story, inn)
	_place_archet(story, inn)
	_place_canon(story, inn)
	# Ulbert's band in the Chetwood clearing, around their fire, ready to talk first.
	var band: Array = Townsfolk.read_list("res://assets/people/brigands.json")
	if story.has("ulbert"):
		var u: Dictionary = story["ulbert"].duplicate()
		u["key"] = "ulbert"
		band.push_front(u)
	var made: Array = director.add_band(get_parent(), band, WorldLayout.brigand_camp(), hm, "ulbert", true)
	if not made.is_empty():
		var ulbert: Foe = made[0]
		var talk := Usable.new()
		talk.verb = "Talk to"
		talk.label = "Ulbert"
		talk.position.y = 1.5
		talk.reach = 4.0
		talk.on_use = func(by: Node3D) -> void:
			Usable.face_for_talk(ulbert, by)
			_talk("ulbert")
		ulbert.add_child(talk)
		_people["ulbert"] = ulbert
	director.ally_hit.connect(_on_ally_hit)
	director.foe_fell.connect(func(k: String):
		_event("kill", k)
		if k == "pony_thieves_man":
			_thieves_left -= 1
			if _thieves_left <= 0:
				_event("cleared", "pony_thieves"))
	_make_camp()
	_restore()

## A saved tale taken up again: what happened before is not told or done over. (Everything else about
## the land and its folk follows from the state by itself; test_a_saved_tale_goes_on checks it.)
func _restore() -> void:
	var b := Tale.beat(state)
	_arrived = b >= Tale.HOBBITS
	_raided = state.flags.has("inn_raided")
	if b >= Tale.LEFT:
		_leave_t = 0.0      # they have gone
	_thieves_left = director.foes.filter(func(f): return f is Foe and f.group == "pony_thieves" and not f.is_down()).size()
	if state.check({"quest": "ponies", "done": true}) or state.check({"quest": "ponies", "stage": "returned"}):
		_stand_home()
	elif state.check({"quest": "ponies", "stage": "lead"}):
		_take_leads(hero)
	if state.check({"quest": "archet_wolves", "stage": "search"}):
		_clue("farm_wolves", "the dead wolves", _ground(_wolf_field() * 0.4 + (farm.pos as Vector2) * 0.6) + Vector3(0, 0.3, 0), "pickup", "archet_wolves")
	if state.check({"quest": "spies", "done": false}):
		_send_spy()

static func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

## Puts a story person at a world point, facing `facing` (house convention), under `parent`.
func _place_person(id: String, story: Dictionary, parent: Node3D, at: Vector3, facing: float, talk := true) -> Person:
	if not story.has(id):
		return null
	var info: Dictionary = story[id]
	var p := Person.new()
	p.model_path = info.model
	p.tints = Townsfolk.to_tints(info.tints)
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # (moved every frame, not every tick)
	parent.add_child(p)
	p.scale = Vector3.ONE * float(info.get("scale", 1.0))
	p.global_position = at
	p.global_rotation.y = facing + PI
	if not talk:
		return p
	var u := Usable.new()
	u.verb = "Talk to"
	u.label = String(QuestBook.DIALOGUES[id].speaker)
	u.position.y = 1.45
	u.on_use = func(by: Node3D) -> void:
		Usable.face_for_talk(p, by)
		_talk(id)
	p.add_child(u)
	_people[id] = p
	return p

## Bill Ferny's house: number 5 of the plan, the last house before the South-gate. By day he leans in
## his doorway; after dark he is down at the bottom of his garden with the squint-eyed southerner,
## talking low.
func _place_ferny(story: Dictionary) -> void:
	for h: Dictionary in TownPlan.houses(hm):
		if h.get("id", "") == "5":
			ferny_house = h
	if ferny_house.is_empty():
		return
	var h := ferny_house
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var right := Vector2(cos(h.facing), -sin(h.facing))
	var door := TownPlan.door_point(h) + fwd * 1.4
	_ferny_day = _place_person("ferny", story, self, _ground(door), h.facing)
	_garden = h.pos - fwd * (float(h.size.y) * 0.5 + 3.0)
	var a := _garden + right * 0.6
	var b := _garden - right * 0.6
	var f2 := _place_person("ferny", story, self, _ground(a), atan2(b.x - a.x, b.y - a.y), false)
	var s2 := _place_person("southerner", story, self, _ground(b), atan2(a.x - b.x, a.y - b.y), false)
	_people["southerner"] = s2
	_night_pair = [f2, s2]
	# A thick hedge across the bottom of the garden: cover to crouch behind and listen.
	var hedge: Array = []
	for i in 10:
		hedge.append(_garden - fwd * 2.2 + right * (i - 4.5))
	Hedge.grow(self, hm, hedge, 1.6, 1.2, 1418, "GardenHedge")

## Ponies off the Tether: a notice by the Pony's door, Brannock and his stable between the Pony
## and the South-gate with three clues round it, and the thieves' camp in the Chetwood with the
## bay and the little grey tied short.
func _place_ponies(story: Dictionary, inn: Dictionary) -> void:
	var fwd := Vector2(sin(inn.facing), cos(inn.facing))
	var right := Vector2(cos(inn.facing), -sin(inn.facing))
	var np := TownPlan.door_point(inn) + fwd * 1.5 - right * 2.4      # (the lamp stands on the other side)
	var post := _prop(Vector3(0.14, 2.0, 0.14), "dark", _ground(np) + Vector3(0, 1.0, 0))
	var board := InnSign.board("notices", Vector2(0.8, 0.8), post.material_override)
	add_child(board)
	board.global_rotation.y = float(inn.facing)
	post.global_rotation.y = float(inn.facing)
	board.global_position = _ground(np + fwd * 0.1) + Vector3(0, 1.5, 0)
	var read := Usable.new()
	read.verb = "Read"
	read.label = "the notice"
	read.reach = 2.5
	board.add_child(read)
	read.on_use = func(_by): _talk("pony_notice")
	# Brannock's stable: a shed open to the lane, on a free plot towards the South-gate.
	stable = TownPlan.brannock_stable(hm)
	if stable.is_empty():
		return
	var sf := Vector2(sin(stable.facing), cos(stable.facing))
	var sr := Vector2(cos(stable.facing), -sin(stable.facing))
	var base := _ground(stable.pos)
	var shed := Node3D.new()
	add_child(shed)
	shed.global_position = base
	shed.global_rotation.y = float(stable.facing)
	for wall: Array in [[Vector3(0, 1.2, -1.9), Vector3(6.0, 2.4, 0.2)], [Vector3(-2.9, 1.2, 0), Vector3(0.2, 2.4, 4.0)], [Vector3(2.9, 1.2, 0), Vector3(0.2, 2.4, 4.0)], [Vector3(0, 0.6, 0.2), Vector3(0.12, 1.2, 3.4)]]:
		var w := _prop(wall[1], "wood", Vector3.ZERO, shed, true)
		w.position = wall[0]
	var roof := _prop(Vector3(6.6, 0.12, 4.8), "thatch", Vector3.ZERO, shed, true)
	roof.position = Vector3(0, 2.6, 0.1)
	roof.rotation.x = deg_to_rad(-12.0)
	var straw := _prop(Vector3(5.6, 0.06, 3.6), "straw", Vector3.ZERO, shed)
	straw.position = Vector3(0, 0.03, 0)
	# Brannock in front of his stable, with a cut halter.
	var bp: Vector2 = stable.pos + sf * 3.2 + sr * 1.5
	_place_person("brannock", story, self, _ground(bp), float(stable.facing))
	# The three clues.
	_clue("clue_coin", "something in the straw", base + Vector3(0, 0.05, 0) + _v3(sr * -1.4 + sf * -0.6), "pickup", "ponies", "start")
	_clue("clue_hood", "the stable latch", base + Vector3(0, 1.0, 0) + _v3(sr * 2.8 + sf * 2.0), "pickup", "ponies", "start")
	var to_gate := (WorldLayout.south_gate() - (stable.pos as Vector2)).normalized()
	var oats: Vector2 = stable.pos + to_gate * 14.0
	_clue("clue_oats", "oats spilled on the ground", _ground(oats) + Vector3(0, 0.05, 0), "pickup", "ponies", "start")
	# The thieves and the ponies in the Chetwood.
	var camp := WorldLayout.camp("pony_thieves")
	var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(0, 3)
	var made: Array = director.add_band(get_parent(), band, camp, hm, "pony_thieves", false)
	_thieves_left = made.size()
	var fire := Fire.new()
	fire.radius = 0.4
	fire.burn = 1.0e9
	fire.dps = 0.0
	add_child(fire)
	fire.global_position = _ground(camp)
	for i in 2:
		var pony := Pony.new()
		add_child(pony)
		var pp := camp + Vector2(5.0, -1.5 + i * 2.6)
		pony.setup(hm, pp, -PI * 0.5, Color(1, 1, 1) if i == 1 else Color(0.62, 0.42, 0.3))
		ponies.append(pony)
		var lead := Usable.new()
		lead.verb = "Lead"
		lead.label = "the little grey" if i == 1 else "the bay"
		lead.position.y = 1.1
		lead.reach = 3.0
		pony.add_child(lead)
		lead.on_use = func(by: Node3D) -> void: _lead_ponies(by)

## The Wolves at Archet: Nat by the Pony's door in Bree; the farm at Archet's north edge with a
## well and a barn. Wolves come over the fields from the north in two rushes once you get there.
func _place_archet(story: Dictionary, inn: Dictionary) -> void:
	var fwd := Vector2(sin(inn.facing), cos(inn.facing))
	var right := Vector2(cos(inn.facing), -sin(inn.facing))
	_nat_bree = _ground(TownPlan.door_point(inn) + fwd * 2.2 - right * 3.2)
	nat = _place_person("nat", story, self, _nat_bree, float(inn.facing))
	if nat:
		nat.give_bow()
	farm = VillagePlan.farm(hm)
	if farm.is_empty():
		return
	var ff := Vector2(sin(farm.facing), cos(farm.facing))
	var fr := Vector2(cos(farm.facing), -sin(farm.facing))
	var yard: Vector2 = farm.pos + ff * (float(farm.size.y) * 0.5 + 5.0)
	_nat_farm = _ground(yard + fr * 2.0)
	# The well: a ring of stones with a little roof.
	var well_at := yard - fr * 5.0
	var well := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75
	cyl.bottom_radius = 0.8
	cyl.height = 0.9
	well.mesh = cyl
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load("res://assets/textures/stacked_stone_wall/stacked_stone_wall_diff.jpg")
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.7
	well.material_override = stone
	add_child(well)
	well.global_position = _ground(well_at) + Vector3(0, 0.45, 0)
	_clue("farm_hoofprints", "hoofprints by the well", _ground(well_at + ff * 1.6) + Vector3(0, 0.05, 0), "pickup", "archet_wolves")
	# The barn: a big open shed beside the house, the dog inside.
	var barn_at: Vector2 = farm.pos + fr * (float(farm.size.x) * 0.5 + 5.5)
	var barn := Node3D.new()
	add_child(barn)
	barn.global_position = _ground(barn_at)
	barn.global_rotation.y = float(farm.facing)
	for wall: Array in [[Vector3(0, 1.6, -2.4), Vector3(7.0, 3.2, 0.2)], [Vector3(-3.4, 1.6, 0), Vector3(0.2, 3.2, 4.8)], [Vector3(3.4, 1.6, 0), Vector3(0.2, 3.2, 4.8)]]:
		var w := _prop(wall[1], "wood", Vector3.ZERO, barn, true)
		w.position = wall[0]
	var roof := _prop(Vector3(7.6, 0.14, 5.6), "thatch", Vector3.ZERO, barn, true)
	roof.position = Vector3(0, 3.4, 0.1)
	roof.rotation.x = deg_to_rad(-10.0)
	var straw := _prop(Vector3(6.6, 0.06, 4.4), "straw", Vector3.ZERO, barn)
	straw.position = Vector3(0, 0.03, 0)
	_clue("farm_dog", "the dog in the barn", _ground(barn_at) + Vector3(0, 0.4, 0), "pickup", "archet_wolves")

## The canon days: Harry at the West-gate, the ostler in the Pony's yard; the hobbits wait inside
## (placed with the room's people) for the 29th; Ferny's friends come to the Chetwood road after
## the raid.
func _place_canon(story: Dictionary, inn: Dictionary) -> void:
	_story_info = story
	var g := WorldLayout.west_gate()
	var along: Vector2 = (WorldLayout.ROAD[WorldLayout.WEST_GATE_INDEX + 1] - g).normalized()
	var north := Vector2(along.y, -along.x)
	var hp := g + along * 6.0 + north * 4.5
	_place_person("harry", story, self, _ground(hp), atan2(-along.x, -along.y))
	var fwd := Vector2(sin(inn.facing), cos(inn.facing))
	var right := Vector2(cos(inn.facing), -sin(inn.facing))
	_place_person("ostler", story, self, _ground(TownPlan.door_point(inn) + fwd * 2.0 + right * 5.0), float(inn.facing))
	# The way the hobbits leave: from the Pony's door down the Road, out of the South-gate, east.
	var door := TownPlan.door_point(inn) + fwd * 3.0
	_inn_door = door
	_leave_path.append(door)
	var from := WorldLayout.road_along(door)
	var to := WorldLayout.road_along(WorldLayout.south_gate()) + 600.0
	for i in range(1, int((to - from) / 15.0)):
		_leave_path.append(WorldLayout.road_at(from + i * 15.0))

var _inn_door := Vector2.INF
var marsh: Midgewater

## Cobb Fenn on the step of his hut at the Midgewater's edge.
## Weathertop's signs for the morning of 4 October: shown only while the hero searches the crown.
func place_weathertop_signs() -> void:
	var labels := {"wt_scorch": "blackened stones", "wt_stone": "a flat stone with marks on it", "wt_prints": "prints in the dell"}
	for k: String in Weathertop.SIGNS:
		var at := Weathertop.sign_at(k)
		_clue(k, labels[k], _ground(at) + Vector3(0, 0.3, 0), "pickup", "weathertop_lights", "search")

## The Elves of the house: one on the porch who greets the hero, two on the terrace.
func place_rivendell_folk() -> void:
	var f := Rivendell.frame()
	var spots := {"elf_1": [Vector3(-2.0, 0.3, 9.5), true], "elf_2": [Vector3(6.0, 0.1, 15.0), false], "elf_3": [Vector3(9.0, 0.1, 17.0), false]}
	for id: String in spots:
		var at: Vector3 = f * (spots[id][0] as Vector3)
		var out: Vector3 = f.basis * Vector3(0, 0, 1)
		_place_person(id, _story_info, self, at, atan2(-out.x, -out.z) + PI, spots[id][1])

## The Ranger's trail north from the Road, and what is to be seen in the trolls' clearing.
func place_troll_signs() -> void:
	var labels := {"trail_turn": "trodden grass", "trail_prints": "prints on the slope", "troll_stoop": "a stooping troll of stone",
		"troll_nest": "something behind its ear", "troll_fire": "ashes of a small fire"}
	for k: String in StoneTrolls.SIGNS:
		var stage := "trail" if k.begins_with("trail") else "clearing"
		var lift := 2.2 if k == "troll_nest" else 0.3
		_clue(k, labels[k], _ground(StoneTrolls.sign_at(k)) + Vector3(0, lift, 0), "pickup", "three_trolls", stage)

## The dell's signs for the morning of 7 October.
func place_dell_signs() -> void:
	var labels := {"dell_brands": "half-burnt brands", "dell_prints": "prints leading east", "dell_withered": "withered grass on the lip"}
	for k: String in Weathertop.DELL_SIGNS:
		_clue(k, labels[k], _ground(Weathertop.dell_sign_at(k)) + Vector3(0, 0.3, 0), "pickup", "dell_night", "search")

func place_fenn() -> void:
	if marsh == null:
		return
	var at := marsh.keeper_spot()
	var to_way := Marsh.hut_faces() - Vector2(at.x, at.z)
	_place_person("fenn", _story_info, self, at, atan2(-to_way.x, -to_way.y) + PI)

## Farmer Maggot at his gate at Bamfurlong, in the Marish.
func place_maggot() -> void:
	var ms := ShirePlan.maggot_spot(hm)
	var spot: Vector2 = ms[0]
	# Facing out from his door, as one standing at his gate looks out at the lane.
	_place_person("maggot", _story_info, self, Vector3(spot.x, hm.height(spot.x, spot.y), spot.y), float(ms[1]))

## The barrow with the fallen door-stone (core/fallen_barrow.gd): its doorway on the downs, and the
## passage and chamber inside, entered by day only. Inside: the bier and the gold on it.
func place_fallen_barrow() -> void:
	var door := FallenBarrowDoor.new()
	add_child(door)
	door.setup(hm)
	barrow = Inside.new()
	add_child(barrow)
	barrow.setup(InsidePlan.barrow(), FallenBarrow.house(hm), hm)
	barrow.sky = sky
	barrow.outdoors = pony.outdoors
	var d := FallenBarrow.door()
	var fwd := FallenBarrow.forward()
	var enter := Usable.new()
	enter.verb = "Go into"
	enter.label = "the barrow"
	enter.reach = 2.8
	add_child(enter)
	enter.global_position = Vector3(d.x + fwd.x * 0.3, hm.height(d.x, d.y) + 1.1, d.y + fwd.y * 0.3)
	enter.on_use = func(by: Node3D) -> void:
		if not (by is Hero):
			return
		if director.any_fighting():
			if hud:
				hud.say("Not with a fight on your heels.")
			return
		if sky and not FallenBarrow.open_at(sky.clock.hour):
			if hud:
				hud.say("Cold air breathes out of the dark between the stones. Not at this hour. Not for anything.")
			return
		barrow.enter(by)
	barrow.went_in.connect(func() -> void: _event("enter", "fallen_barrow"))
	# Inside: the bier, and the gold on it (the gold opens a choice; once taken, it is gone).
	var plan: Dictionary = barrow.plan
	_clue("barrow_bier", "the stone bier", barrow.world_point(Vector2(0.0, -3.3), 1.1), "pickup")
	var gold := Usable.new()
	gold.verb = "Look at"
	gold.label = "gold on the bier"
	gold.reach = 2.2
	add_child(gold)
	gold.global_position = barrow.world_point(plan.gold, 0.85)
	gold.on_use = func(_by) -> void:
		if not state.flags.has("barrow_gold_done"):
			_talk("barrow_gold")
	_fallen_gold = gold

var _fallen_gold: Usable
var _cold_said := false
var _barrow_back: Usable
var _cache_clue := false

## The barrow gold's cold (core/fallen_barrow.gd): lower strength at night while you carry it,
## and the fallen door-stone, where you can lay it back.
func _barrow_cold() -> void:
	if hero == null or sky == null:
		return
	var cap := FallenBarrow.health_max(state.flags, sky.clock.hour)
	if hero.ceiling != cap / 100.0:
		var now := hero.fighter.health
		hero.ceiling = cap / 100.0
		hero.fighter.health = minf(now, hero.fighter.health_max)
		if cap < 100.0 and not _cold_said:
			_cold_said = true
			state.apply([{"msg": "Night comes down, and with it the cold of the barrow gold in your pack, creeping into your arms."}])
	if _barrow_back == null and state.flags.has("barrow_took") and not state.flags.has("barrow_given_back"):
		var d := FallenBarrow.outside()
		_barrow_back = Usable.new()
		_barrow_back.verb = "Look at"
		_barrow_back.label = "the fallen door-stone"
		_barrow_back.reach = 3.0
		add_child(_barrow_back)
		_barrow_back.global_position = Vector3(d.x, hm.height(d.x, d.y) + 0.8, d.y)
		_barrow_back.on_use = func(_by) -> void:
			_talk("barrow_back")
	elif _barrow_back != null and state.flags.has("barrow_given_back"):
		_barrow_back.queue_free()
		_barrow_back = null
	if not _cache_clue and state.check({"quest": "ranger_cache", "stage": "seek"}):
		_cache_clue = true
		var c := WildPlaces.ranger_cache()
		_clue("ranger_cache", "a cairn of newer stones", Vector3(c.x, hm.height(c.x, c.y) + 0.4, c.y), "pickup", "ranger_cache", "seek")
var _thrown_out := false

## Once the gold is decided: no more looking at it; if taken, it is gone from the bier and you find
## yourself out between the stones (once the talk page has shut).
func _barrow_after_gold() -> void:
	if barrow == null or not state.flags.has("barrow_gold_done"):
		return
	if is_instance_valid(_fallen_gold):
		_fallen_gold.queue_free()
	if not state.flags.has("barrow_took"):
		return
	var g := barrow.get_node_or_null("Gold")
	if g:
		g.visible = false
	if barrow.is_in and not _thrown_out and talk_page and not talk_page.is_open():
		_thrown_out = true
		barrow.leave(hero)

## For world/shire_tale.gd: a story person in the Shire, a clue, and a talk.
func place_shire_person(id: String, at: Vector3, facing: float, talk := true) -> Person:
	return _place_person(id, _story_info, self, at, facing, talk)

func add_clue(key: String, label: String, at: Vector3, on: String, quest: String, stage: String) -> void:
	_clue(key, label, at, on, quest, stage)

func talk_to(id: String) -> void:
	_talk(id)

var _spy: Spy
var _spy_lost_said := false

## 1 October: the grey rider has gone east; Ferny's southerner slips out of the South-gate.
func _start_spies() -> void:
	var asked := state.flags.has("gandalf_asked")
	var why := "You promised the old man you would see where he goes." if asked else "Nob, sweeping the Pony's step, says the old man in grey rode off east before light, and that Ferny's squint-eyed lodger is packing to leave by the South-gate."
	state.apply([{"msg": why}, {"quest": "spies", "stage": "follow"}])
	_send_spy()

func _send_spy() -> void:
	var info: Dictionary = _story_info.get("southerner", {})
	if info.is_empty():
		return
	var p := _place_person("southerner", _story_info, self, _ground(WorldLayout.south_gate()), 0.0, false)
	_spy = Spy.new()
	add_child(_spy)
	_spy.setup(hm, hero, p)
	p.reparent(_spy)
	_spy.noticed.connect(func(on_road: bool) -> void:
		if on_road:
			state.apply([{"quest": "spies", "complete": "fled"}, {"msg": "The southerner looks back, and sees you. He stands frozen for a breath, then he is off the Road and running south through the heather."}])
		else:
			_talk("spy"))
	_spy.reached_inn.connect(func() -> void:
		if not state.check({"quest": "spies", "stage": "inn"}):
			state.apply([{"quest": "spies", "stage": "inn"}])
		var u := Usable.new()
		u.verb = "Talk to"
		u.label = "The squint-eyed southerner"
		u.position.y = 1.45
		u.on_use = func(by: Node3D) -> void:
			Usable.face_for_talk(p, by)
			_talk("spy")
		p.add_child(u)
		_spy.talk = u)
	_spy.left_sign.connect(func(at: Vector2) -> void:
		var r := Usable.new()
		r.verb = "Read"
		r.label = "The letter under the chalk hand"
		add_child(r)
		r.global_position = Vector3(at.x, hm.height(at.x, at.y) + 0.5, at.y)
		r.on_use = func(_by: Node3D) -> void:
			state.apply([{"quest": "spies", "complete": "sign"}, {"msg": QuestBook.LETTER_TEXT}, {"msg": "You fold it again and put it back under the stone, just as it was."}])
			r.queue_free()
		state.apply([{"msg": "The southerner chalks something on the old hearthstone, tucks a paper under a loose stone, and walks off south without a backward look."}]))
	if state.check({"quest": "spies", "stage": "inn"}):      # (a saved tale taken up again)
		_spy.sit_at_inn()

func _watch_spy() -> void:
	if _spy == null or not is_instance_valid(_spy):
		return
	if state.flags.has("spy_gone") and _spy.mode in [Spy.INN, Spy.WRITE]:
		_spy.run_off(state.check({"quest": "spies", "outcome": "fled"}))
	if _spy.mode == Spy.WALK and _spy.is_lost() and not _spy_lost_said:
		_spy_lost_said = true
		if hud:
			hud.say("You have lost sight of him. He was keeping to the Road, east.", 5.0)
var args_tale := -1

## The main tale: moves on only when the hero has done what leads to the next beat, and holds the
## calendar at the next beat's day until then (core/tale.gd).
func _tale() -> void:
	var near_inn := hero != null and _inn_door != Vector2.INF and Vector2(hero.global_position.x, hero.global_position.z).distance_to(_inn_door) < 60.0
	if args_tale >= 0 and Tale.beat(state) < args_tale:   # --tale=n for screenshots
		state.flags["tale"] = args_tale
		sky.clock.day_of_year = maxi(sky.clock.day_of_year, Tale.DAY[args_tale])
		if args_tale > Tale.HOBBITS:
			state.flags["inn_raided"] = true
	var was := Tale.beat(state)
	var b := Tale.next(state, sky.clock.hour, near_inn)
	if b != was:
		sky.clock.day_of_year = Tale.begin(state, b, sky.clock.day_of_year)
		if b == Tale.RAID:
			state.flags["raid_at"] = state.time
		elif b == Tale.GREY_RIDER:
			state.apply([{"msg": "A great grey horse stands steaming in the Pony's yard, and Bob the ostler is rubbing it down with his own hands."}, {"quest": "grey_rider", "stage": "pony"}])
		elif b == Tale.EAST:
			_start_spies()
		elif b == Tale.MARSH:
			state.apply([{"msg": "The ground goes soft underfoot, and the midges find you: a thin whining cloud that gets into your eyes and down your collar. Somewhere ahead, smoke rises from a hut on stilts."},
				{"quest": "marsh_lamps", "stage": "keeper"}])
		elif b == Tale.LIGHTS:
			state.apply([{"msg": "Far off to the east, on the top of Weathertop, a white light flares, and is gone; then another, and another. No sound comes across the dark land."},
				{"quest": "weathertop_lights", "stage": "lights"}])
		elif b == Tale.DELL_NIGHT:
			state.apply([{"msg": "Dusk. Below Weathertop's north-west side a thin thread of smoke goes up from the dell, and a little fire winks there. Someone has made camp."},
				{"quest": "dell_night", "stage": "fire"}])
		elif b == Tale.DELL_MORNING:
			state.apply([{"msg": "Grey morning. No smoke rises from the dell now."}, {"quest": "dell_night", "stage": "morning"}])
		elif b == Tale.RUFFIANS:
			state.apply([{"msg": "The Shire lies bare and grey under the winter sky. The few hobbits about look at you sidelong and hurry indoors, and nobody wishes you good morning."},
				{"quest": "word_west", "complete": "come"}, {"quest": "gatherers", "stage": "inn"}])
		elif b == Tale.BOUNDS:
			state.apply([{"msg": "Dusk comes down cold and still over the bounds. The young Took is crouched behind the hedge with his bow across his knees. \"Nobody's come up from Bywater all day,\" he says softly. \"That's what worries me.\""},
				{"quest": "thain_bounds", "stage": "wait"}])
		elif b == Tale.LOCKHOLES:
			state.apply([{"msg": "Michel Delving is quiet under the White Downs, too quiet for a market town. Doors are shut, and at the end of the row of holes one of the Chief's Men sits on a stool by an iron grating."},
				{"quest": "lockholes", "stage": "door"}])
		elif b == Tale.MARISH:
			state.apply([{"msg": "Spring is coming in the Marish: the fields are wet and green, and the rooks are building. Out on the lane from Stock a thin smoke goes up where two of the Chief's Men sit by a fire, watching Farmer Maggot's gate."},
				{"quest": "word_buckland", "stage": "watch"}])
		elif b == Tale.RULES:
			state.apply([{"msg": "April in the Eastfarthing, and the hedges are coming green. Ahead, by the Floating Log, three hobbits with feathers in their caps step out into the middle of the Road and stand there, waiting for you."},
				{"quest": "the_rules", "stage": "stopped"}])
		elif b == Tale.ROW:
			state.apply([{"msg": "High summer under the Hill, and the beans are in flower. Along the front of Bagshot Row the Men have driven stakes with rags tied to them, and a big Man with a spade leans on a handcart in the lane. Every round door is shut but one; on the step of Number Three an old hobbit stands with his arms folded."}])
		elif b == Tale.NEW_ROW:
			state.apply([{"msg": "April again, in the new year, and the Shire is green. Where the Men dug the bank away under the Hill, Bagshot Row has been dug out fresh: new round doors, new-turned gardens, white steps. On the step of Number Three an old hobbit in his best waistcoat stands looking at his door."}])
		elif b == Tale.FAREWELL:
			state.apply([{"msg": "September has come round again, a year on, and the evening is golden and still over the Hill. At Bag End's gate two ponies stand saddled and packed, and Frodo and Sam are beside them."}])
		elif b == Tale.HAVENS:
			state.apply([{"msg": "The twenty-ninth of September. The Havens lie quiet in the evening, grey stone and grey water, and at the long quay a white ship waits with her sail furled. On the quay a little company is gathered: Elves, tall and grave, and among them, very small beside them, hobbits."}])
		elif b == Tale.PLENTY:
			state.apply([{"msg": "September again, warm and golden. The young trees along the Bywater lane stand taller than the hedges, as if years had gone by, not months; the barley lies heavy in the fields, and in Farmer Cotton's yard the apple branches are propped up on poles for the weight of fruit."}])
		elif b == Tale.WEDDING:
			state.apply([{"msg": "The first of May, and the whole Shire seems to be walking up the lane to the Party Field in its best clothes. A fiddle is going somewhere. Under the young silver tree, in a new yellow waistcoat, Sam Gamgee stands very straight, and Rose Cotton beside him with flowers in her hair."}])
		elif b == Tale.HOMECOMING:
			state.apply([{"msg": "Dusk on the first of November, cold and wet. Four riders come up the lane into Bywater on ponies: two hobbits in cloaks, and two in mail and helms, taller than any hobbit ought to be. One of the tall ones lifts a horn and blows, and the call rolls out over the fields; and all along the lane doors are flung open and lights come out."},
				{"quest": "the_rising", "stage": "gather"}])
		elif b == Tale.BYWATER:
			state.apply([{"msg": "The third of November, grey and still. Somewhere behind you in the lanes of Bywater the carts are being dragged across. Along the Road from Waymeet, far off, a crowd of Men is coming, with cudgels and knives, not hurrying, sure of themselves."}])
		elif b == Tale.ARMS:
			state.apply([{"msg": "October, and the leaves are turning along the Water. In the top lane at Bywater a thick-set Man with a cudgel stands square in the way, stopping every cart and basket that comes up it, and turning them out on the ground."}])
		elif b == Tale.HARVEST:
			state.apply([{"msg": "Late August, and the fields above Bywater are stubble and stooks. At the top of the lane a Man with a cart and a notched stick leans on a farm wall, and at the gate a broad, brown-faced hobbit with straw in his hair is watching him."}])
		elif b == Tale.MILL:
			state.apply([{"msg": "Late April at Hobbiton, and the chestnuts are in leaf. Beside the old mill the ground has been dug out and footings laid, and a raw frame of new timber stands up over them, twice the old mill's height. Behind it lies a heap of broken stone, and by a stack of timber stands a young hobbit with meal-dust in his hair, watching the lane."}])
		elif b == Tale.SOWING:
			state.apply([{"msg": "Late March, and the Water runs high and brown past Bywater. The fields along it lie bare. By the pool stands the Men's shed, raw new planks under a tarred roof, and a big Man sits on a bucket by its barred door."}])
		elif b == Tale.BRIDGE_HELD:
			state.apply([{"msg": "Far ahead the Road comes down to the Hoarwell and the Last Bridge. On the bridge, black against the grey water, three riders sit their horses, not moving."},
				{"quest": "last_bridge", "stage": "held"}])
		elif b == Tale.FORD:
			state.apply([{"msg": "A sound of hooves behind you on the Road, coming fast: a white horse at full gallop, a small figure clinging to its back, and far behind it, black shapes riding."},
				{"quest": "the_ford", "stage": "watch"}])
		elif b == Tale.PARTY_CROSSES:
			state.apply([{"msg": "Far down the Road to the west, small figures are coming toward the bridge: a tall man leading a pony, and four little ones."},
				{"quest": "three_trolls", "stage": "watch"}])
		elif b == Tale.WHITE_RIDER:
			state.apply([{"msg": "Away east, beyond the river, something white and bright is coming down the Road, very fast."}])
		elif b == Tale.SUMMIT:
			state.apply([{"msg": "Morning. Weathertop stands grey and quiet against the sky. Whatever was fought there in the night is over."},
				{"quest": "weathertop_lights", "stage": "climb"}])
	sky.clock.day_cap = Tale.day_cap(Tale.beat(state))

func _canon(dt: float) -> void:
	var b := Tale.beat(state)
	# The hobbits are in the common room from their arrival until the raid; Strider leaves with them.
	for id in ["frodo", "sam", "merry", "pippin"]:
		if _people.has(id):
			(_people[id] as Node3D).visible = b == Tale.HOBBITS
	if _people.has("strider"):
		(_people["strider"] as Node3D).visible = b < Tale.RAID
	if _people.has("gandalf"):
		(_people["gandalf"] as Node3D).visible = b == Tale.GREY_RIDER
	_watch_spy()
	if b == Tale.HOBBITS and not _arrived:
		_arrived = true
		if hud:
			hud.say("Four hobbits have come in out of the dusk at the West-gate, and gone up to the Pony.", 6.0)
	# The morning after the raid: the ostler finds the stables empty.
	var hour := sky.clock.hour if sky else 12.0
	if b >= Tale.RAID and not _raided and (hour >= 7.0 or state.time - float(state.flags.get("raid_at", state.time)) > 0.3):
		_raided = true
		state.flags["inn_raided"] = true
		if hud:
			hud.say("Shouting in the Pony's yard: the stables were emptied in the night.", 6.0)
	# The watch at the West-gate.
	if hero:
		var gp := WorldLayout.west_gate()
		var near := Vector2(hero.global_position.x, hero.global_position.z).distance_to(gp) < 16.0
		if near and not _at_gate:
			var was := state.check({"quest": "strangers", "stage": "watch"})
			_event("enter", "west_gate")
			if was and state.check({"quest": "strangers", "stage": "letter"}):
				_show_rider()
		_at_gate = near
	if _rider:
		_rider_left -= dt
		if _rider_left <= 0.0:
			_rider.queue_free()
			_rider = null
	# Ferny's friends on the Chetwood road, once you have said you will catch them.
	if _ferny_friends.is_empty() and state.check({"quest": "raid", "stage": "start"}):
		var band: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(2, 4)
		_ferny_friends = director.add_band(get_parent(), band, _ferny_road(), hm, "ferny_friends", false)
	if not _ferny_friends.is_empty() and state.check({"quest": "raid", "stage": "start"}):
		if _ferny_friends.all(func(f): return f.is_down()):
			_event("cleared", "ferny_friends")
	_leave(dt)

var _at_gate := false

## Where Ferny's friends sit on a log: by the Road east of the South-gate, toward the Chetwood.
func _ferny_road() -> Vector2:
	var s := WorldLayout.road_along(WorldLayout.south_gate()) + 480.0
	var m := WorldLayout.road_at(s)
	var n := (WorldLayout.road_at(s + 4.0) - m).normalized()
	return m + Vector2(n.y, -n.x) * 16.0

## Far down the Road west of the gate: a black horse that stands, and is gone.
func _show_rider() -> void:
	var g := WorldLayout.west_gate()
	var w: Vector2 = WorldLayout.ROAD[WorldLayout.WEST_GATE_INDEX - 1]
	var at := g + (w - g).normalized() * 70.0
	_rider = Pony.new()
	_rider.size = 1.0
	add_child(_rider)
	_rider.setup(hm, at, atan2(-(g - at).x, -(g - at).y), Color(0.05, 0.05, 0.06))
	_rider_left = 7.0

## The morning after the raid: Strider leads the four hobbits and a thin pony down the Road.
func _leave(dt: float) -> void:
	if Tale.beat(state) < Tale.LEFT or _leave_t >= 0.0 and _leaving.is_empty():
		return
	if _leave_t < 0.0:
		_leave_t = 0.0
		var ids := ["strider", "frodo", "sam", "merry", "pippin"]
		for i in ids.size():
			var p := _place_person(ids[i], _story_info, self, _ground(_leave_path[0]), 0.0, false)
			if p:
				_leaving.append([p, -i * 2.2])
		var bill := Pony.new()
		bill.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(bill)
		bill.setup(hm, _leave_path[0], 0.0, Color(0.55, 0.45, 0.38))
		_leaving.append([bill, -ids.size() * 2.2 - 1.0])
	_leave_t += dt
	var total := 0.0
	for i in range(_leave_path.size() - 1):
		total += _leave_path[i].distance_to(_leave_path[i + 1])
	var keep: Array = []
	for e: Array in _leaving:
		var node: Node3D = e[0]
		var s: float = _leave_t * 1.3 + float(e[1])
		if s > total:
			node.queue_free()
			continue
		var at := _along(maxf(s, 0.0))
		var ahead := _along(maxf(s, 0.0) + 0.5)
		node.global_position = _ground(at)
		var d := ahead - at
		if node is Pony:
			(node as Pony).facing = atan2(-d.x, -d.y)
			node.rotation.y = (node as Pony).facing
			(node as Pony)._play("walk" if s > 0.0 else "idle", 0.9)
		else:
			node.rotation.y = atan2(-d.x, -d.y)
			(node as Person).animate(dt, (1.3 if s > 0.0 else 0.0) / node.scale.x, false, true)
		keep.append(e)
	_leaving = keep

func _along(s: float) -> Vector2:
	for i in range(_leave_path.size() - 1):
		var l := _leave_path[i].distance_to(_leave_path[i + 1])
		if s <= l:
			return _leave_path[i].lerp(_leave_path[i + 1], s / maxf(l, 0.01))
		s -= l
	return _leave_path[_leave_path.size() - 1]

## Where the wolves come from: the fields north of the farm.
func _wolf_field() -> Vector2:
	return (farm.pos as Vector2) + Vector2(0, -55.0)

func _archet(dt: float) -> void:
	if farm.is_empty() or nat == null:
		return
	var W := "archet_wolves"
	var q: Dictionary = state.quests.get(W, {})
	var at_farm: bool = not q.is_empty() and not q.done and q.stage in ["go", "hold", "search", "talk"]
	var want := _nat_farm if at_farm else _nat_bree
	if q.get("done", false) and (q.get("outcome", "") == "watch" or state.fellows.has("nat")):
		nat.visible = false      # (once he walks along, he is world/follower.gd's)
	if nat.global_position.distance_to(want) > 1.0 and not talk_page.is_open():
		nat.global_position = want
	if hero == null:
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	if q.get("stage", "") == "go" and hp.distance_to(farm.pos) < 45.0:
		_event("enter", "archet_farm")
	if q.get("stage", "") == "hold" and not q.done:
		if _waves.is_empty():
			_wave_no += 1
			if _wave_no == 1:
				_waves = director.add_wave(get_parent(), WOLF_MODEL, 3, _wolf_field(), hm)
			else:
				_waves = director.add_wave(get_parent(), WOLF_MODEL, 3, _wolf_field() + Vector2(25, 0), hm, 1.35)
			nat.set_bow_out(true)
			if nat_fighter == null:
				nat_fighter = Fighter.new()
				nat_fighter.health = NAT_HEALTH
				nat_fighter.health_max = NAT_HEALTH
			if nat_fighter.act != Fighter.Act.DOWN:
				director.add_ally(nat, nat_fighter)
		elif _waves.all(func(w): return w.is_beaten()):
			var first_dead: Node3D = _waves[0]
			_waves = []
			_event("cleared", "wolves_wave_%d" % _wave_no)
			_nat_rises()
			if _wave_no >= 2:
				director.remove_ally(nat)
				nat.set_bow_out(false)
				_clue("farm_wolves", "the dead wolves", first_dead.global_position + Vector3(0, 0.3, 0), "pickup", W)
				return
		_nat_archery(dt)

## Nat shoots at the nearest wolf of the rush (world/ally_archer.gd).
func _nat_archery(dt: float) -> void:
	if nat_fighter and nat_fighter.act == Fighter.Act.DOWN:
		return
	if _nat_bow == null:
		_nat_bow = AllyArcher.new(nat, arrows)
	_nat_bow.arrows = arrows
	_nat_bow.step(dt, _waves)

func _on_ally_hit(node: Node3D, fell: bool) -> void:
	if node != nat:
		return
	if fell:
		state.flags["nat_wounded"] = true
		if _nat_bow:
			_nat_bow.stop()
		nat.play_action("fall", 1.0, 0.1, true)
		hud.say("Nat goes down under a wolf, his bow in the grass.", 4.0)
		director.remove_ally(nat)
	else:
		nat.play_action("hit", 1.0)

## Once the rush is over, a fallen Nat gets back on his feet, bitten but alive.
func _nat_rises() -> void:
	if nat_fighter == null or nat_fighter.act != Fighter.Act.DOWN:
		return
	nat_fighter.act = Fighter.Act.IDLE
	nat_fighter.health = NAT_HEALTH * 0.4
	nat.play_action("idle", 1.0, 0.4)
	hud.say("Nat sits up, pale, his arm bloody. \"I'm all right. I'm all right.\"", 4.0)

func _v3(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y)

## Something to look at for a quest (a clue): E looks, the quest hears of it, and it is gone. With
## `quest`, it only shows while that quest is searching.
func _clue(key: String, label: String, at: Vector3, on := "pickup", quest := "", stage := "search") -> void:
	if state.flags.has("looked_" + key):      # (before the game was saved)
		return
	var u := Usable.new()
	u.verb = "Look at"
	u.label = label
	u.reach = 2.5
	add_child(u)
	u.global_position = at
	if quest != "":
		_search_clues.append([u, quest, stage])
	u.on_use = func(_by) -> void:
		state.flags["looked_" + key] = true
		_event(on, key)
		u.queue_free()

func _lead_ponies(by: Node3D) -> void:
	if ponies.is_empty() or (ponies[0] as Pony).state != Pony.State.TETHERED:
		return
	if not state.flags.has("pony_thieves_down"):
		if hud:
			hud.say("Not with Ferny's friends standing over them.")
		return
	if state.check({"quest": "ponies", "notStarted": true}):
		if hud:
			hud.say("Two ponies, a bay and a little grey, tied short. Someone in Bree must be missing them.")
		return
	_take_leads(by)
	_event("lead", "ponies")

func _take_leads(by: Node3D) -> void:
	if ponies.is_empty():
		return
	(ponies[0] as Pony).leader = by
	(ponies[1] as Pony).leader = ponies[0]
	for p: Pony in ponies:
		p.state = Pony.State.LED
		_no_lead(p)

func _no_lead(p: Pony) -> void:
	for u in p.find_children("*", "Usable", false, false):
		u.queue_free()

## Both ponies in their stalls in Brannock's stable.
func _stand_home() -> void:
	if ponies.is_empty() or stable.is_empty():
		return
	var sr := Vector2(cos(stable.facing), -sin(stable.facing))
	for i in ponies.size():
		var p: Pony = ponies[i]
		_no_lead(p)
		p.leader = null
		p.state = Pony.State.HOME
		p.setup(hm, stable.pos + sr * (-1.4 + i * 2.8), float(stable.facing) + PI, p.tint)

func _ponies_home() -> void:
	if ponies.is_empty() or stable.is_empty() or (ponies[0] as Pony).state != Pony.State.LED:
		return
	var p0: Vector3 = (ponies[0] as Pony).global_position
	if Vector2(p0.x, p0.z).distance_to(stable.pos) < 10.0:
		_event("enter", "brannock_stable")
		_stand_home()

var _prop_mats := {}
## A plain box prop (posts, boards, shed walls), solid if asked.
func _prop(size: Vector3, mat: String, at: Vector3, parent: Node3D = null, solid := false) -> MeshInstance3D:
	if not _prop_mats.has(mat):
		var m := StandardMaterial3D.new()
		m.roughness = 1.0
		match mat:
			"dark":
				m.albedo_color = Color(0.3, 0.22, 0.16)
			"notice":
				m.albedo_color = Color(0.86, 0.8, 0.64)
			"thatch":
				m = Roofing.thatch(Roofing.OLD, 0.4)
			"straw":
				m.albedo_color = Color(0.78, 0.66, 0.38)
			_:
				m.albedo_texture = load("res://assets/textures/oak_wood_planks/oak_wood_planks_diff.jpg")
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * 0.6
				m.albedo_color = Color(0.62, 0.55, 0.48)
		_prop_mats[mat] = m
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _prop_mats[mat]
	(parent if parent else self).add_child(mi)
	if parent == null:
		mi.global_position = at
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)
	return mi

func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, hm.height(p.x, p.y), p.y)

## The camp: a fire ring, a lean-to, and Wat's strongbox by it.
func _make_camp() -> void:
	var c := WorldLayout.brigand_camp()
	var base := Vector3(c.x, hm.height(c.x, c.y), c.y)
	var fire := Fire.new()
	fire.radius = 0.5
	fire.burn = 1.0e9          # a camp fire burns on
	fire.dps = 0.0
	add_child(fire)
	fire.global_position = base
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.26, 0.17)
	wood.roughness = 0.9
	# A lean-to of poles and hides.
	var lean := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.2, 0.08, 2.4)
	lean.mesh = bm
	var hide := StandardMaterial3D.new()
	hide.albedo_color = Color(0.42, 0.33, 0.24)
	hide.roughness = 1.0
	lean.material_override = hide
	add_child(lean)
	var lp := c + Vector2(6.0, 2.0)
	lean.global_position = Vector3(lp.x, hm.height(lp.x, lp.y) + 1.0, lp.y)
	lean.rotation = Vector3(deg_to_rad(38.0), 0.4, 0)
	# The strongbox, with Wat's mark burned into its lid.
	_box = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.55, 0.32, 0.36)
	(_box as MeshInstance3D).mesh = box
	(_box as MeshInstance3D).material_override = wood
	add_child(_box)
	var bp := c + Vector2(6.3, 3.0)
	_box.global_position = Vector3(bp.x, hm.height(bp.x, bp.y) + 0.16, bp.y)
	var take := Usable.new()
	take.verb = "Take"
	take.label = "Wat's strongbox"
	take.position.y = 0.1
	take.on_use = func(_by):
		var seen := director.band_sees_hero("ulbert") and not state.flags.has("ulbert_dead")
		_event("pickup", "strongbox")
		if seen:
			_event("seen", "strongbox_thief")
		_box.queue_free()
		_box = null
	_box.add_child(take)

func _talk(id: String) -> void:
	if id in ["frodo", "sam", "merry", "pippin", "strider"] and Tale.beat(state) == Tale.HOBBITS:
		state.flags["met_hobbits"] = true   # the night can bring the raid now (core/tale.gd)
	var d := Dialogue.new(QuestBook.DIALOGUES[id], state)
	if hud:
		hud.visible = false
	talk_page.open_dialogue(d)

## A world event for the quests ("enter", "pickup", "kill", "seen").
func _event(on: String, key: String) -> void:
	state.fire(QuestBook.TRIGGERS, on, key)

func _process(_dt: float) -> void:
	if sky:
		state.time = float(sky.clock.days_lived) + sky.clock.hour / 24.0
		_tale()
	if hero:
		var c := WorldLayout.brigand_camp()
		var inside := Vector2(hero.global_position.x, hero.global_position.z).distance_to(c) < CAMP_RADIUS + 10.0
		if inside and not _in_camp:
			_event("enter", "ulbert_camp")
		_in_camp = inside
	_ferny_by_night()
	_ponies_home()
	_barrow_after_gold()
	_barrow_cold()
	_archet(_dt)
	_canon(_dt)
	for c: Array in _search_clues:
		if is_instance_valid(c[0]):
			(c[0] as Node3D).visible = state.check({"quest": c[1], "stage": c[2]})
	# A trader's board, once the talk that led to it is over.
	if not state.trades.is_empty() and trade_page and talk_page and not talk_page.is_open():
		trade_page.trade(String(state.trades.pop_front()))
		return
	# Talks the story opens by itself (what you overhear).
	if not state.talks.is_empty() and talk_page and not talk_page.is_open():
		_talk(String(state.talks.pop_front()))
	# What the story decided about Ulbert's band.
	if state.flags.has("ulbert_hostile") and not _band_gone and _in_camp:
		director.make_hostile("ulbert")
	if not _band_gone and (state.flags.has("ulbert_spared") or state.flags.has("ulbert_bribed")) and not talk_page.is_open():
		_band_gone = true
		director.send_away("ulbert")
		if state.flags.has("ulbert_bribed") and _box:
			_box.queue_free()
			_box = null
	if _box and (state.check({"quest": "chetwood_thieves", "stage": "have_box"}) or state.check({"quest": "chetwood_thieves", "done": true})):
		_box.queue_free()      # bought, given up or carried off
		_box = null
	if hud:
		for m in state.messages:
			hud.say(m, 4.0)
		state.messages.clear()
		for l: Array in state.lessons:
			var sk: Dictionary = Skills.ALL[l[0]]
			hud.say("%s %d: %s" % [sk.name, l[1], sk.rungs[Skills.RUNGS.find(l[1])]], 7.0)
			hero.refresh()
		state.lessons.clear()
		for e: Dictionary in state.due_echoes():
			hud.say(String(e.text), 9.0)

## Ferny at his door by day, in his garden with the southerner by night (until you confront them).
func _ferny_by_night() -> void:
	if _night_pair.is_empty():
		return
	var night := state.is_night()
	var gone := state.check({"quest": "squint_eyed", "outcome": "confronted"}) or Tale.beat(state) >= Tale.EAST
	if _ferny_day:
		# By the new year Ferny has gone off to the Shire with the Chief's Men (world/shire_tale.gd).
		_ferny_day.visible = not night and Tale.beat(state) < Tale.RUFFIANS
	for i in _night_pair.size():
		var p: Node3D = _night_pair[i]
		if p:
			p.visible = night and not gone
	if hero:
		var near := Vector2(hero.global_position.x, hero.global_position.z).distance_to(_garden) < GARDEN_RADIUS
		if near and not _in_garden:
			state.sneaking = hero.sneaking
			_event("enter", "ferny_garden")
		_in_garden = near

## The quest the compass follows: the first one under way. {title, task, pos} or {}.
func followed() -> Dictionary:
	for j: Dictionary in state.journal():
		if j.done:
			continue
		var q: Dictionary = state.quests[j.id]
		if FellowsBook.TASKS.has(j.id):
			var t: Array = FellowsBook.TASKS[j.id].get(q.stage, ["", ""])
			var hp := Vector2(hero.global_position.x, hero.global_position.z) if hero else Vector2.ZERO
			var to := FellowsBook.next_verse(state.flags, hp, hm) if t[1] == "verse" else Vector2.INF if t[1] == "" else FellowsBook.spot(t[1], hm)
			return {"title": j.title, "task": t[0], "pos": null if to == Vector2.INF else Vector3(to.x, 0, to.y)}
		var place: String = TARGETS.get(j.id, {}).get(q.stage, "")
		return {"title": j.title, "task": _task(j.id, q.stage), "pos": place_pos(place)}
	return {}

static func _task(id: String, stage: String) -> String:
	match [id, stage]:
		["old_stones", "beacon"]:
			return "Find Hending Furrow at the fallen beacon"
		["old_stones", "stone"]:
			return "Look at the carved stone in the grass"
		["old_stones", "choose"]:
			return "Speak with Hending Furrow about the stones"
		["sea_longing", "find"]:
			return "Look for Tolly Wellbank at the Grey Havens"
		["sea_longing", "back"]:
			return "Tell Mistress Wellbank in Michel Delving"
		["grey_rider", "pony"]:
			return "Speak with the grey rider by the Pony's fire"
		["spies", "follow"]:
			return "Follow the southerner east, unseen"
		["spies", "inn"]:
			return "Creep close at the Forsaken Inn"
		["marsh_lamps", "keeper"]:
			return "Find whoever lives in the hut at the marsh's edge"
		["marsh_lamps", "lamps"]:
			return "Light Cobb Fenn's lamps along the plank way"
		["marsh_lamps", "back"]:
			return "Go back to Cobb Fenn"
		["dell_night", "fire"]:
			return "Watch the camp in the dell from a distance"
		["dell_night", "morning"]:
			return "Go down to the dell under Weathertop"
		["dell_night", "search"]:
			return "Look round the empty camp in the dell"
		["rivendell", "seek"]:
			return "Go up the Loudwater to the hidden valley"
		["many_meetings", "gardens"]:
			return "Pass the time of day on the terrace"
		["the_council", "wait"]:
			return "Keep to the gardens until the Council is over"
		["the_company", "winter"]:
			return "Tell the Elf of the house if you will stay the winter"
		["the_company", "watch"]:
			return "Be on the terrace at dusk to see the company go"
		["word_west", "go_west"]:
			return "Go west over the Brandywine Bridge into the Shire"
		["gatherers", "inn"]:
			return "Ask at the Green Dragon in Bywater"
		["gatherers", "hide"]:
			return "Carry the stores from the step into the inn's cellar"
		["gatherers", "dusk"]:
			return "Be at her door at dusk, when the gatherers come"
		["the_rules", "stopped"]:
			return "Deal with the Shirriffs on the Road at Frogmorton"
		["woodcutters_supper", "ask"]:
			return "Bring Hob Thistlewood a haunch of venison"
		["sams_saplings", "plant"]:
			return "Plant the five young trees by the stumps on the Bywater lane"
		["new_row", "go"]:
			return "Help old Gamgee home to Number Three, Bagshot Row"
		["new_row", "carry"]:
			return "Carry old Gamgee's things back up the lane"
		["the_rising", "gather"]:
			return "Go to Farmer Cotton's, where Bywater is gathering"
		["the_rising", "hold"]:
			return "Hold the Road west of Bywater, towards Waymeet"
		["bows_for_bywater", "go"]:
			return "See the young Took at the Great Smials about the bows"
		["bows_for_bywater", "carry"]:
			return "Hide the bows in Farmer Cotton's root-cellar, unseen"
		["cotton_harvest", "go"]:
			return "Go up to Farmer Cotton's at the top of Bywater"
		["cotton_harvest", "carry"]:
			return "Hide the three sacks in the root-cellar, then tell Cotton"
		["bagshot_row", "go"]:
			return "See old Gamgee at Number Three, Bagshot Row, under the Hill"
		["bagshot_row", "carry"]:
			return "Carry old Gamgee's things down the lane, then tell him"
		["old_mill", "go"]:
			return "Fetch the old mill's date-stone from the rubble at Hobbiton"
		["old_mill", "back"]:
			return "Take the date-stone to the landlord of the Green Dragon"
		["seed_corn", "go"]:
			return "Get Bywater's seed corn out of the Men's shed by the pool"
		["seed_corn", "back"]:
			return "Take the seed corn to the landlord of the Green Dragon"
		["buckland_answer", "took"]:
			return "Carry Buckland's answer to the young Took at the Great Smials"
		["word_buckland", "maggot"]:
			return "Take the Thain's letter to Farmer Maggot at Bamfurlong"
		["word_buckland", "watch"]:
			return "Get the letter to Farmer Maggot past the Men watching his farm"
		["bridge_gate", "gate"]:
			return "Get past the Chief's gate on the Brandywine Bridge"
		["lockholes", "go"]:
			return "Take the basket to the Lockholes at Michel Delving"
		["lockholes", "door"]:
			return "Get the basket through the Lockholes' grating to the Mayor"
		["thain_bounds", "post"]:
			return "Be at the bounds-stone on the Bywater lane before dark"
		["thain_bounds", "wait"]:
			return "Keep watch with the young Took"
		["thain_bounds", "men"]:
			return "Face the Chief's Men at the bounds-stone"
		["thain_bounds", "fight"]:
			return "Drive the Chief's Men back down the lane"
		["gatherers", "thain"]:
			return "Carry word to the Great Smials in Tuckborough"
		["the_ford", "watch"]:
			return "Keep clear of the Road and watch the Ford"
		["three_trolls", "watch"]:
			return "Watch the Road to the bridge, unseen"
		["three_trolls", "trail"]:
			return "Follow the trail north into the Trollshaws, well behind them"
		["three_trolls", "clearing"]:
			return "Look round the clearing"
		["last_bridge", "held"]:
			return "Watch the black riders on the Last Bridge from afar"
		["last_bridge", "stone"]:
			return "See what the rider in white left on the bridge"
		["weathertop_lights", "lights"]:
			return "Watch the lights on Weathertop; go there by day"
		["weathertop_lights", "climb"]:
			return "Climb Weathertop"
		["fallen_door", "seek"]:
			return "Find the fallen door-stone, north on the downs (by day)"
		["fallen_door", "inside"]:
			return "Look round the barrow's chamber"
		["weathertop_lights", "search"]:
			return "Look round the crown of Weathertop, and the dell below"
		["chetwood_thieves", "start"]:
			return "Ask Wat Thistlewool at the Pony"
		["chetwood_thieves", "camp_known"]:
			return "Find the ruffians' camp in the Chetwood"
		["chetwood_thieves", "found_camp"]:
			return "Get Wat's strongbox back"
		["chetwood_thieves", "have_box"]:
			return "Bring the strongbox to Barliman"
		["strangers", "harry"]:
			return "Ask Harry Goatleaf at the West-gate about the black riders"
		["strangers", "strider"]:
			return "Tell Strider, in the corner of the Pony, what Harry saw"
		["strangers", "watch"]:
			return "Keep watch at the West-gate at dusk"
		["strangers", "letter"]:
			return "See whether Barliman has remembered what he forgot"
		["raid", "start"]:
			return "Catch Ferny's friends on the Chetwood road"
		["raid", "back"]:
			return "Take the halter back to the ostler of the Pony"
		["archet_wolves", "go"]:
			return "Meet Nat at the farm on the north edge of Archet"
		["archet_wolves", "hold"]:
			return "Hold the farm against the wolves"
		["archet_wolves", "search"]:
			return "Look round the farm now the wolves are gone"
		["archet_wolves", "talk"]:
			return "Talk to Nat"
		["ponies", "start"]:
			return "Search round Brannock's stable for where the ponies went"
		["ponies", "clues"]:
			return "Tell Brannock what you found"
		["ponies", "chase"]:
			return "Get the ponies back from Ferny's friends in the Chetwood"
		["ponies", "lead"]:
			return "Lead the ponies home to Brannock's stable"
		["ponies", "returned"]:
			return "Talk to Brannock"
		["squint_eyed", "watch"]:
			return "Listen behind Ferny's house after dark, keeping low"
		["squint_eyed", "overheard"], ["squint_eyed", "tell"]:
			return "Tell Strider, or Barliman, what you heard"
	return ""

func place_pos(place: String) -> Variant:
	if place == "west_gate":
		var wg := WorldLayout.west_gate()
		return Vector3(wg.x, 0, wg.y)
	if place == "ferny_friends":
		var fr := _ferny_road()
		return Vector3(fr.x, 0, fr.y)
	if place == "farm" and not farm.is_empty():
		return Vector3(farm.pos.x, 0, farm.pos.y)
	if place == "stable" and not stable.is_empty():
		return Vector3(stable.pos.x, 0, stable.pos.y)
	if place == "pony_camp":
		var pc := WorldLayout.camp("pony_thieves")
		return Vector3(pc.x, 0, pc.y)
	if place == "ferny_garden":
		return Vector3(_garden.x, 0, _garden.y)
	if place == "lamp":
		var i := Marsh.next_unlit(Marsh.lit_from(state.flags))
		if i >= 0:
			var lp := Marsh.lamp(i)
			return Vector3(lp.x, 0, lp.y)
	if place == "dell":
		var dl := Weathertop.dell()
		return Vector3(dl.x, 0, dl.y)
	if place == "dell_sign":
		var dk := Weathertop.next_dell_sign(state.flags)
		if dk != "":
			var dp := Weathertop.dell_sign_at(dk)
			return Vector3(dp.x, 0, dp.y)
	var shire_at: Variant = _shire_place(place)
	if shire_at != null:
		return shire_at
	if place == "rivendell_gardens":
		return Rivendell.frame() * Vector3(0.0, 0.0, 19.0)
	if place == "ford":
		var fd := WorldLayout.ford()
		return Vector3(fd.x, 0, fd.y)
	if place == "troll_sign":
		var tk := StoneTrolls.next_sign(state.flags)
		if tk != "":
			var tp := StoneTrolls.sign_at(tk)
			return Vector3(tp.x, 0, tp.y)
		var tc := StoneTrolls.centre()
		return Vector3(tc.x, 0, tc.y)
	if place == "bridge":
		var lb := LastBridge.centre()
		return Vector3(lb.x, 0, lb.y)
	if place == "bridge_stone":
		var bs := LastBridge.stone_at()
		return Vector3(bs.x, 0, bs.y)
	if place == "weathertop":
		var wt := Weathertop.crown()
		return Vector3(wt.x, 0, wt.y)
	if place == "wt_sign":
		var k := Weathertop.next_sign(state.flags)
		if k != "":
			var sp := Weathertop.sign_at(k)
			return Vector3(sp.x, 0, sp.y)
	if place == "spy" and _spy and is_instance_valid(_spy) and _spy.person:
		return _spy.person.global_position
	if place == "fallen_barrow":
		var fb := FallenBarrow.door()
		return Vector3(fb.x, 0, fb.y)
	if place == "barrow_gold" and barrow:
		return barrow.world_point(barrow.plan.gold)
	if place == "camp":
		var c := WorldLayout.brigand_camp()
		return Vector3(c.x, 0, c.y)
	if _people.has(place) and is_instance_valid(_people[place]):
		return (_people[place] as Node3D).global_position
	return null

## The places of the Shire's tale (core/shire_plan.gd), for the compass.
func _shire_place(place: String) -> Variant:
	match place:
		"brandywine_bridge":
			var bb := WorldLayout.brandywine_bridge()
			return Vector3(bb.x, 0, bb.y)
		"green_dragon":
			var gd: Vector2 = ShirePlan.landlord_spot(hm)[0]
			return Vector3(gd.x, 0, gd.y)
		"stores":
			for i in 3:
				if not state.flags.has("stores_%d" % (i + 1)):
					var sp: Vector2 = ShirePlan.stores_spots(hm)[i]
					return Vector3(sp.x, 0, sp.y)
		"sister_door":
			var sd := ShirePlan.before_door(ShirePlan.sister_hole(hm), 2.0)
			return Vector3(sd.x, 0, sd.y)
		"great_smials":
			var tk := ShirePlan.took_spot()
			return Vector3(tk.x, 0, tk.y)
		"bridge_gate":
			var bg: Vector2 = ShirePlan.bridge_gate()[0]
			return Vector3(bg.x, 0, bg.y)
		"lockholes":
			var lk := ShirePlan.before_door(ShirePlan.lockholes(), 2.0)
			return Vector3(lk.x, 0, lk.y)
		"shirriffs":
			var sr: Vector2 = ShirePlan.shirriff_post(hm)[0]
			return Vector3(sr.x, 0, sr.y)
		"woodcutter":
			var wc := WildPlaces.to_world(WildPlaces.named("woodcutter"), WildPlaces.FOLK[0][2])
			return Vector3(wc.x, 0, wc.y)
		"lane_stumps":
			var stumps := ShirePlan.lane_stumps()
			for i in stumps.size():
				if not state.flags.has("sapling_%d" % (i + 1)):
					return Vector3(stumps[i].x, 0, stumps[i].y)
			var sh: Vector2 = ShirePlan.homecoming_spots(hm)[2][1]
			return Vector3(sh.x, 0, sh.y)
		"rules_board":
			var rb: Vector2 = ShirePlan.rules_board(hm)[0]
			return Vector3(rb.x, 0, rb.y)
		"bag_end_gate":
			var bg: Vector2 = ShirePlan.lobelia_spots()[0]
			return Vector3(bg.x, 0, bg.y)
		"stray_pony":
			var sp := PonyHome.grazing(hm)
			return Vector3(sp.x, 0, sp.y)
		"ranger_cache":
			var rc := WildPlaces.ranger_cache()
			return Vector3(rc.x, 0, rc.y)
		"tower_fold":
			var tf := FarWestPlan.fold()
			return Vector3(tf.x, 0, tf.y)
		"tower_warden":
			var tw := FarWestPlan.warden()
			return Vector3(tw.x, 0, tw.y)
		"beacon_cart":
			var bc := FarWestPlan.shepherd_at_beacon()
			return Vector3(bc.x, 0, bc.y)
		"beacon_stone":
			var bs := FarWestPlan.carved_stone()
			return Vector3(bs.x, 0, bs.y)
		"havens_slip":
			var hs := FarWestPlan.tolly_at_slip()
			return Vector3(hs.x, 0, hs.y)
		"wellbank_door":
			var wb := FarWestPlan.wellbank()
			return Vector3(wb.x, 0, wb.y)
		"caravan_camp":
			var cc := FarWestPlan.camp()
			return Vector3(cc.x, 0, cc.y)
		"caravan":
			if not state.flags.has("caravan_packs"):
				var pk := FarWestPlan.packs()
				return Vector3(pk.x, 0, pk.y)
			var cv := FarWestPlan.caravan()
			return Vector3(cv.x, 0, cv.y)
		"havens":
			var hv := HavensPlan.ride_end()
			return Vector3(hv.x, 0, hv.y)
		"havens_quay":
			var hq := HavensPlan.on_quay(46.0, 2.4)
			return Vector3(hq.x, 0, hq.y)
		"plenty_baskets":
			for i in 3:
				if not state.flags.has("plenty_%d" % (i + 1)):
					var pb: Vector2 = ShirePlan.plenty_baskets(hm)[i]
					return Vector3(pb.x, 0, pb.y)
			var cq := ShirePlan.cotton_spot(hm)
			return Vector3(cq.x, 0, cq.y)
		"wedding_things":
			for i in 3:
				if not state.flags.has("wed_%d" % (i + 1)):
					var wp: Vector2 = ShirePlan.wedding_things(hm)[i]
					return Vector3(wp.x, 0, wp.y)
			var rq := ShirePlan.rosie_spot(hm)
			return Vector3(rq.x, 0, rq.y)
		"party_field":
			var pf := ShirePlan.party_tree() + Vector2(0.0, 4.0)
			return Vector3(pf.x, 0, pf.y)
		"new_row_things":
			for i in 3:
				if not state.flags.has("newrow_%d" % (i + 1)):
					var np: Vector2 = ShirePlan.new_row_things(hm)[i]
					return Vector3(np.x, 0, np.y)
			var gq := ShirePlan.gaffer_spot()
			return Vector3(gq.x, 0, gq.y)
		"merry_home":
			var mh: Vector2 = ShirePlan.homecoming_spots(hm)[0][1]
			return Vector3(mh.x, 0, mh.y)
		"waymeet_road":
			if state.flags.has("rising_held"):
				var mb: Vector2 = ShirePlan.homecoming_spots(hm)[0][1]
				return Vector3(mb.x, 0, mb.y)
			var wh := ShirePlan.waymeet_hold()
			return Vector3(wh.x, 0, wh.y)
		"cotton":
			var cs := ShirePlan.cotton_spot(hm)
			return Vector3(cs.x, 0, cs.y)
		"harvest_sacks":
			for i in 3:
				if not state.flags.has("harvest_%d" % (i + 1)):
					var sp: Vector2 = ShirePlan.harvest_sacks(hm)[i]
					return Vector3(sp.x, 0, sp.y)
			var cp := ShirePlan.cotton_spot(hm)
			return Vector3(cp.x, 0, cp.y)
		"gaffer":
			var gs := ShirePlan.gaffer_spot()
			return Vector3(gs.x, 0, gs.y)
		"gaffer_things":
			for i in 3:
				if not state.flags.has("row_%d" % (i + 1)):
					var tp: Vector2 = ShirePlan.gaffer_things()[i]
					return Vector3(tp.x, 0, tp.y)
			var gp := ShirePlan.gaffer_spot()
			return Vector3(gp.x, 0, gp.y)
		"mill_site":
			var ms := ShirePlan.mill_rubble(ShirePlan.mill_site(hm))
			return Vector3(ms.x, 0, ms.y)
		"seed_shed":
			var sd := ShirePlan.before_shed(ShirePlan.seed_shed(hm), 2.0)
			return Vector3(sd.x, 0, sd.y)
		"bounds_stone":
			var bs := ShirePlan.bounds_stone()
			return Vector3(bs.x, 0, bs.y)
		"bounds_men":
			var mh := ShirePlan.men_halt()
			return Vector3(mh.x, 0, mh.y)
	return null
