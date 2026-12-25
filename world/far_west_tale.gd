## Side quests on the far west's land (core/far_west_plan.gd). Dwarves on the Far Downs: Brokk and
## his companion by their broken cart beside the Road, the brigands' hollow up in the downs (a fire,
## a lean-to, the stolen ponies' tether and the packs), and the band, who come on when the hero is
## near and fight; once they are down or fled the packs can be carried back.
class_name FarWestTale
extends Node3D

var hm: HeightMap
var hero: Node3D
var story: Story
const BAND := "far_downs_band"
var _band: Array = []
var _packs: Node3D
var _camp_fire: Node3D
var _folk: Array = []
const WOLF_MODEL := "res://assets/creatures/wolf.glb"
var _waves: Array = []
var _wave_no := 0

func setup(heights: HeightMap, the_hero: Node3D, the_story: Story) -> void:
	hm = heights
	hero = the_hero
	story = the_story
	_build_cart()
	_build_camp()
	for e: Array in FarWestPlan.caravan_folk():
		var p: Vector2 = e[1]
		var to := FarWestPlan.caravan_road() - p
		var person := story.place_shire_person(String(e[0]), Vector3(p.x, hm.height(p.x, p.y), p.y), atan2(to.x, to.y), e[0] == "dwarf_carter")
		if person:
			_folk.append(person)
	var wp := FarWestPlan.warden()
	var tw: Vector2 = WorldLayout.ELF_TOWERS[1]
	var away := wp - tw
	var w := story.place_shire_person("tower_warden", Vector3(wp.x, hm.height(wp.x, wp.y), wp.y), atan2(away.x, away.y))
	if w:
		_folk.append(w)
	_build_fold()
	_build_beacon_cart()
	_build_slip()

# ---------------------------------------------------------------- the Stones of the Beacon, the Lad Who Went West

var _stone_cart: Node3D
var _stone_lying: Node3D
var _stone_up: Node3D
var _people := {}      # id -> Person, while they are out

## Hending's cart at the fallen beacon, half loaded with dressed stone, and the carved stone lying in
## the grass (stood up again if the hero talks him round).
func _build_beacon_cart() -> void:
	var wood := _mat(Color(0.45, 0.34, 0.23))
	var pale := _mat(Color(0.74, 0.73, 0.69))
	var c := FarWestPlan.stone_cart()
	_stone_cart = Node3D.new()
	_stone_cart.name = "StoneCart"
	add_child(_stone_cart)
	_stone_cart.position = Vector3(c.x, hm.height(c.x, c.y), c.y)
	_stone_cart.rotation.y = 0.9
	_part(_stone_cart, _boxm(Vector3(1.4, 0.1, 2.2)), wood, Vector3(0, 0.7, 0))
	for sd: float in [-1.0, 1.0]:
		_part(_stone_cart, _boxm(Vector3(0.06, 0.35, 2.2)), wood, Vector3(sd * 0.68, 0.92, 0))
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.55
		wheel.bottom_radius = 0.55
		wheel.height = 0.09
		wheel.radial_segments = 14
		_part(_stone_cart, wheel, wood, Vector3(sd * 0.78, 0.55, 0.1), Vector3(0, 0, PI * 0.5))
		_part(_stone_cart, _boxm(Vector3(0.07, 0.07, 2.0)), wood, Vector3(sd * 0.45, 0.6, 2.0), Vector3(0.22, 0, 0))   # shafts
	for k in 5:
		_part(_stone_cart, _boxm(Vector3(0.5, 0.32, 0.38)), pale, Vector3(-0.35 + (k % 2) * 0.7, 0.92 + (k / 2) * 0.1, -0.7 + (k / 2) * 0.6), Vector3(0, k * 0.3, 0))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 1.2, 2.3)
	cs.shape = bs
	cs.position = Vector3(0, 0.6, 0)
	body.add_child(cs)
	_stone_cart.add_child(body)
	var st := FarWestPlan.carved_stone()
	var y := hm.height(st.x, st.y)
	_stone_lying = Node3D.new()
	add_child(_stone_lying)
	_stone_lying.position = Vector3(st.x, y, st.y)
	_stone_lying.rotation.y = 0.4
	_part(_stone_lying, _boxm(Vector3(0.55, 0.4, 1.7)), pale, Vector3(0, 0.18, 0), Vector3(0.05, 0, 0.04))
	_part(_stone_lying, _boxm(Vector3(0.3, 0.02, 0.3)), _mat(Color(0.35, 0.34, 0.32)), Vector3(0, 0.39, -0.35))   # the star, cut deep
	_stone_up = Node3D.new()
	add_child(_stone_up)
	_stone_up.position = Vector3(st.x, y, st.y)
	_stone_up.rotation.y = 0.4
	_part(_stone_up, _boxm(Vector3(0.55, 1.7, 0.4)), pale, Vector3(0, 0.75, 0), Vector3(0.03, 0, 0))
	_part(_stone_up, _boxm(Vector3(0.3, 0.3, 0.02)), _mat(Color(0.35, 0.34, 0.32)), Vector3(0, 1.25, 0.21))
	story.add_clue("beacon_stone", "the carved stone", Vector3(st.x, y + 0.5, st.y), "pickup", "old_stones", "stone")

## The shipwrights' slip on the shore south of the quays: a keel on its stocks, bow to the sea, with
## the long pale ribs standing up from it; planks stacked by, a trestle, shavings in the shingle.
func _build_slip() -> void:
	var timber := _mat(Color(0.82, 0.76, 0.64))
	var dark := _mat(Color(0.4, 0.33, 0.26))
	var c := FarWestPlan.slip()
	var slip := Node3D.new()
	slip.name = "Slip"
	add_child(slip)
	slip.position = Vector3(c.x, hm.height(c.x, c.y), c.y)
	var len := 11.0
	for k in 5:   # the stocks
		var x := -len * 0.5 + 1.0 + k * (len - 2.0) / 4.0
		_part(slip, _boxm(Vector3(0.5, 0.6 + k * 0.08, 1.8)), dark, Vector3(x, 0.3 + k * 0.04, 0))
	_part(slip, _boxm(Vector3(len, 0.3, 0.3)), timber, Vector3(0, 0.85, 0), Vector3(0, 0, 0.04))   # the keel
	_part(slip, _boxm(Vector3(0.25, 2.6, 0.25)), timber, Vector3(-len * 0.5 - 0.4, 1.9, 0), Vector3(0, 0, 0.35))   # stem, raked
	_part(slip, _boxm(Vector3(0.25, 2.0, 0.25)), timber, Vector3(len * 0.5 + 0.1, 1.7, 0), Vector3(0, 0, -0.15))   # sternpost
	for k in 9:   # ribs, widest amidships
		var u := (k + 1.0) / 10.0
		var x := -len * 0.5 + u * len
		var half := 0.4 + 1.5 * sin(u * PI)
		for sd: float in [-1.0, 1.0]:
			_part(slip, _boxm(Vector3(0.12, 0.12, half)), timber, Vector3(x, 1.0, sd * half * 0.5), Vector3(sd * -0.35, 0, 0))
			_part(slip, _boxm(Vector3(0.12, 1.6, 0.12)), timber, Vector3(x, 1.9, sd * half * 0.95), Vector3(sd * 0.22, 0, 0))
	for k in 6:   # planks stacked by
		_part(slip, _boxm(Vector3(6.0, 0.06, 0.32)), timber, Vector3(1.0, 0.05 + k * 0.07, 3.6 + (k % 2) * 0.05))
	for sd: float in [-1.0, 1.0]:   # a trestle
		_part(slip, _boxm(Vector3(0.08, 0.9, 0.08)), dark, Vector3(-2.5 + sd * 0.7, 0.45, -3.2))
	_part(slip, _boxm(Vector3(2.0, 0.1, 0.4)), dark, Vector3(-2.5, 0.92, -3.2))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(len, 2.0, 2.6)
	cs.shape = bs
	cs.position = Vector3(0, 1.0, 0)
	body.add_child(cs)
	slip.add_child(body)

func _seen(p: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and cam.is_position_in_frustum(Vector3(p.x, hm.height(p.x, p.y) + 1.0, p.y))

## Puts a person out at `at` facing `look` while `want`, and takes them in when not: never while
## the hero is close and looking. A person who must move is taken in and put out again.
func _keep_person(id: String, want: bool, at: Vector2, look: Vector2, hp: Vector2) -> void:
	var p: Person = _people.get(id)
	var away := hp.distance_to(at) > 60.0 or not _seen(at)
	if p and is_instance_valid(p):
		var moved := Vector2(p.global_position.x, p.global_position.z).distance_to(at) > 3.0
		if (not want or moved) and (hp.distance_to(Vector2(p.global_position.x, p.global_position.z)) > 60.0 or not _seen(Vector2(p.global_position.x, p.global_position.z))):
			p.queue_free()
			_people.erase(id)
		return
	if want and away and hp.distance_to(at) < 400.0:
		var to := look - at
		_people[id] = story.place_shire_person(id, Vector3(at.x, hm.height(at.x, at.y), at.y), atan2(to.x, to.y))

func _beacon_and_sea(st: QuestState, hp: Vector2) -> void:
	var hour := story.sky.clock.hour if story.sky else 12.0
	var day := hour >= FarWestPlan.SHEPHERD_HOURS.x and hour < FarWestPlan.SHEPHERD_HOURS.y
	var stones_done := st.check({"quest": "old_stones", "done": true})
	var taken := st.check({"quest": "old_stones", "outcome": "taken"})
	_stone_cart.visible = not stones_done
	_stone_lying.visible = not stones_done
	_stone_up.visible = stones_done and not taken
	var beacon := FarWestPlan.carved_stone()
	_keep_person("westmarch_shepherd", day, FarWestPlan.shepherd_home() if stones_done else FarWestPlan.shepherd_at_beacon(),
		FarWestPlan.FARM + Vector2(0, 30) if stones_done else beacon, hp)
	_keep_person("goodwife_furrow", hour >= 6.0 and hour < 21.0, FarWestPlan.goodwife(), FarWestPlan.goodwife() + Vector2(0.5, 4.0), hp)
	# The Havens and Michel Delving.
	var beat := Tale.beat(st)
	var open := FarWestPlan.sea_longing_open(beat)
	var wb := FarWestPlan.wellbank()
	var door: Vector2 = FarWestPlan.wellbank_hole().pos
	_keep_person("mistress_wellbank", hour >= 7.0 and hour < 20.5, wb, wb + (wb - door), hp)
	_keep_person("havens_shipwright", hour >= 6.5 and hour < 20.0, FarWestPlan.shipwright(), FarWestPlan.slip(), hp)
	var home := st.flags.has("tolly_home")
	var at_slip := open and not home and (not st.check({"quest": "sea_longing", "done": true}) or st.flags.has("tolly_stays"))
	if home:
		var th := FarWestPlan.tolly_home()
		_keep_person("tolly", hour >= 7.0 and hour < 20.5, th, th + (th - door), hp)
	else:
		_keep_person("tolly", at_slip and hour >= 6.5 and hour < 20.0, FarWestPlan.tolly_at_slip(), FarWestPlan.slip(), hp)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m

func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = at
	mi.rotation = rot
	return mi

func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

## The Dwarves' cart by the Road, tipped on a smashed wheel, its bed empty.
func _build_cart() -> void:
	var wood := _mat(Color(0.45, 0.33, 0.22))
	var iron := _mat(Color(0.22, 0.22, 0.24))
	var c := FarWestPlan.caravan()
	var cart := Node3D.new()
	cart.name = "DwarfCart"
	add_child(cart)
	cart.position = Vector3(c.x, hm.height(c.x, c.y), c.y)
	cart.rotation = Vector3(0, 0.3, -0.16)
	_part(cart, _boxm(Vector3(1.6, 0.12, 2.8)), wood, Vector3(0, 0.75, 0))
	for sd: float in [-1.0, 1.0]:
		_part(cart, _boxm(Vector3(0.07, 0.5, 2.8)), wood, Vector3(sd * 0.77, 1.05, 0))
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.62
	wheel.bottom_radius = 0.62
	wheel.height = 0.1
	wheel.radial_segments = 14
	_part(cart, wheel, wood, Vector3(0.88, 0.62, 0.4), Vector3(0, 0, PI * 0.5))
	# The smashed wheel lies on the grass, its rim in two pieces.
	_part(cart, _boxm(Vector3(0.1, 0.08, 1.2)), iron, Vector3(-1.6, 0.05, 0.6), Vector3(0, 0.6, 0))
	_part(cart, _boxm(Vector3(0.1, 0.08, 0.9)), wood, Vector3(-1.9, 0.05, -0.2), Vector3(0, -0.4, 0))
	_part(cart, _boxm(Vector3(0.08, 0.06, 2.4)), wood, Vector3(0, 0.55, 2.4), Vector3(0.25, 0, 0))   # the shaft
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.7, 1.2, 2.9)
	cs.shape = bs
	cs.position = Vector3(0, 0.7, 0)
	body.add_child(cs)
	cart.add_child(body)

## The brigands' hollow: a fire ring, a lean-to of poles and hides, a tether line, and the packs.
func _build_camp() -> void:
	var c := FarWestPlan.camp()
	var y := hm.height(c.x, c.y)
	var camp := Node3D.new()
	camp.name = "FarDownsCamp"
	add_child(camp)
	camp.position = Vector3(c.x, y, c.y)
	var stone := _mat(Color(0.5, 0.49, 0.46))
	var ash := _mat(Color(0.12, 0.11, 0.1))
	var pole := _mat(Color(0.42, 0.33, 0.24))
	var hide := _mat(Color(0.45, 0.36, 0.26))
	for k in 9:
		var a := TAU * k / 9.0
		var sm := SphereMesh.new()
		sm.radius = 0.18
		sm.height = 0.24
		_part(camp, sm, stone, Vector3(cos(a) * 0.8, 0.06, sin(a) * 0.8))
	var bed := CylinderMesh.new()
	bed.top_radius = 0.6
	bed.bottom_radius = 0.6
	bed.height = 0.03
	_part(camp, bed, ash, Vector3(0, 0.02, 0))
	_camp_fire = Node3D.new()
	camp.add_child(_camp_fire)
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.55, 0.2)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.45, 0.12)
	flame.emission_energy_multiplier = 3.0
	var fl := CylinderMesh.new()
	fl.top_radius = 0.02
	fl.bottom_radius = 0.3
	fl.height = 0.6
	_part(_camp_fire, fl, flame, Vector3(0, 0.3, 0))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 1.6
	light.omni_range = 9.0
	light.position = Vector3(0, 0.8, 0)
	_camp_fire.add_child(light)
	# The lean-to.
	var lt := Node3D.new()
	camp.add_child(lt)
	lt.position = Vector3(-4.5, 0, -2.0)
	lt.rotation.y = 0.5
	for x: float in [-1.4, 1.4]:
		_part(lt, _boxm(Vector3(0.09, 2.0, 0.09)), pole, Vector3(x, 1.0, 0))
	_part(lt, _boxm(Vector3(3.2, 0.08, 0.08)), pole, Vector3(0, 2.0, 0))
	_part(lt, _boxm(Vector3(3.0, 0.03, 2.4)), hide, Vector3(0, 1.0, -0.95), Vector3(-0.95, 0, 0))
	# The tether line between two stakes, where the ponies were.
	for z: float in [-3.0, 3.0]:
		_part(camp, _boxm(Vector3(0.08, 1.1, 0.08)), pole, Vector3(5.5, 0.55, z))
	_part(camp, _boxm(Vector3(0.02, 0.02, 6.0)), pole, Vector3(5.5, 1.0, 0))
	# The packs under a tarpaulin.
	var pk := FarWestPlan.packs()
	_packs = Node3D.new()
	add_child(_packs)
	_packs.position = Vector3(pk.x, hm.height(pk.x, pk.y), pk.y)
	var canvas := _mat(Color(0.5, 0.46, 0.36))
	for k in 3:
		var cm := CapsuleMesh.new()
		cm.radius = 0.25
		cm.height = 0.8
		_part(_packs, cm, canvas, Vector3((k - 1) * 0.5, 0.28, 0), Vector3(0, 0, PI * 0.5))
	_part(_packs, _boxm(Vector3(1.8, 0.02, 1.2)), hide, Vector3(0, 0.55, 0), Vector3(0.1, 0, 0.05))
	_packs.visible = false
	story.add_clue("caravan_packs", "the Dwarves' packs", Vector3(pk.x, hm.height(pk.x, pk.y) + 0.4, pk.y), "pickup", "dwarf_caravan", "return")

## The shepherds' fold: a ring of dry-stone wall on the hillside, a gap on its south side.
func _build_fold() -> void:
	var stone := _mat(Color(0.56, 0.55, 0.5))
	var c := FarWestPlan.fold()
	var fold := Node3D.new()
	fold.name = "TowerHillsFold"
	add_child(fold)
	var n := 28
	for k in n:
		var a := TAU * k / n
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.3:   # the gap, facing south down the hill
			continue
		var p := c + Vector2(cos(a), sin(a)) * FarWestPlan.FOLD_RADIUS
		var y := hm.height(p.x, p.y)
		var mi := _part(fold, _boxm(Vector3(1.7, 0.95, 0.6)), stone, Vector3(p.x, y + 0.4, p.y), Vector3(0, -a + PI * 0.5, 0))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.7, 0.95, 0.6)
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)

## Wolves under the Towers: at dusk, with the hero at the fold, two rushes come down from the north.
func _tower_wolves(st: QuestState, hp: Vector2) -> void:
	if not st.check({"quest": "tower_wolves", "stage": "fold"}):
		return
	var hour := story.sky.clock.hour if story.sky else 12.0
	if _waves.is_empty():
		if _wave_no >= 2:
			return
		if hp.distance_to(FarWestPlan.fold()) > FarWestPlan.FOLD_NEAR or not FarWestPlan.at_dusk(hour):
			return
		_waves = story.director.add_wave(get_parent(), WOLF_MODEL, 3, FarWestPlan.wolves_from(_wave_no), hm, 1.35 if _wave_no == 1 else 1.0)
		_wave_no += 1
		if _wave_no == 1:
			st.apply([{"msg": "Out of the dusk on the hill above, grey shapes come loping down towards the fold, low and quick."}])
	elif _waves.all(func(w): return not is_instance_valid(w) or w.is_beaten()):
		_waves = []
		if _wave_no >= 2:
			st.apply([{"quest": "tower_wolves", "stage": "back"}, {"msg": "The second rush breaks on the wall and is gone. Nothing more comes down the hill; far off on the crest the white towers stand pale in the dark."}])

func _process(_dt: float) -> void:
	if hero == null or story == null or story.state == null:
		return
	var st: QuestState = story.state
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	_tower_wolves(st, hp)
	_beacon_and_sea(st, hp)
	var done := st.check({"quest": "dwarf_caravan", "done": true})
	var cleared := st.flags.has("caravan_band_gone")
	_packs.visible = not st.flags.has("caravan_packs") and not done
	_camp_fire.visible = not cleared
	# The band: in the hollow until dealt with; they come on when the hero is near.
	if not cleared and _band.is_empty() and hp.distance_to(FarWestPlan.camp()) < 220.0:
		var list: Array = Townsfolk.read_list("res://assets/people/brigands.json")
		_band = story.director.add_band(self, list, FarWestPlan.camp(), hm, BAND, false)
	if cleared and st.check({"quest": "dwarf_caravan", "stage": "track"}):
		st.apply([{"quest": "dwarf_caravan", "stage": "return"}])
	if _band.is_empty() or cleared:
		return
	if hp.distance_to(FarWestPlan.camp()) < FarWestPlan.CAMP_ALERT:
		story.director.make_hostile(BAND)
	for g in _band:
		if is_instance_valid(g) and not (g as Foe).is_down() and not (g as Foe).fleeing:
			return
	var msg := "The hollow is quiet. Under a tarpaulin at its edge lie the Dwarves' packs."
	if st.check({"quest": "dwarf_caravan", "stage": "track"}):
		st.apply([{"setFlag": "caravan_band_gone"}, {"quest": "dwarf_caravan", "stage": "return"}, {"msg": msg}])
	else:
		st.apply([{"setFlag": "caravan_band_gone"}, {"msg": msg}])
