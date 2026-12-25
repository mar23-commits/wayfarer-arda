## Headless tests. Run: godot --headless --path . --script res://tests/run_tests.gd
## Every kind of fault Marcus reports gets a test here so it can never come back.
extends SceneTree

var _failed := 0
var _passed := 0
var _current := ""

func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s] %s" % [_current, what])

func _init() -> void:
	var tests := [
		"test_terrain_is_deterministic",
		"test_baked_heights_match_the_rules",
		"test_road_is_gentle",
		"test_road_is_an_old_cart_road",
		"test_gates_lie_on_the_road",
		"test_town_plan",
		"test_bree_is_a_town_not_houses_in_a_field",
		"test_bree_houses_stand_on_level_ground",
		"test_bree_is_light_to_draw",
		"test_far_off_things_cost_nothing",
		"test_nothing_grows_on_the_road_or_in_town",
		"test_chetwood_has_trees",
		"test_sun_and_clock",
		"test_start_on_the_road",
		"test_world_has_natural_edges",
		"test_performance_budgets",
		"test_beards_are_dark_beneath",
		"test_hero_moves_relative_to_camera",
		"test_sprint_forward_only",
		"test_turning_takes_the_short_way",
		"test_hero_walks_on_the_land",
		"test_gait_picks_the_right_clip",
		"test_gait_keeps_feet_in_pace",
		"test_people_models_are_complete",
		"test_first_person_sees_from_the_eyes",
		"test_hud_lines_never_run_off_the_screen",
		"test_grey_hair_is_grey",
		"test_townsfolk_of_bree",
		"test_work_moves",
		"test_everyone_stands_and_goes_steadily", "test_loads_and_talk_look_natural", "test_limbs_never_cut_through_clothes", "test_hair_sways_and_bodies_are_soft", "test_making_a_hero", "test_plots_are_filled_and_paths_lead_home", "test_far_people_are_cheap", "test_no_box_as_wide_as_the_land", "test_the_sounds", "test_every_home_can_be_entered", "test_the_weather", "test_pictures_are_ready_for_the_card", "test_a_day_in_every_town", "test_the_game_is_saved", "test_the_fallen_stay_down", "test_the_map_and_the_way_back", "test_a_horse_of_ones_own", "test_deep_water_is_swum", "test_hints_come_when_they_help", "test_fighting_from_the_saddle", "test_people_make_room",
		"test_yards_and_lamps",
		"test_the_children_play",
		"test_the_birds_of_the_land",
		"test_birds_fly_up_and_settle",
		"test_the_small_beasts",
		"test_farms_between_the_towns",
		"test_animals_of_the_towns",
		"test_the_day_is_lived", "test_the_fallen_lie_on_the_ground", "test_streets_are_walked_at_once",
		"test_folk_go_home_at_night",
		"test_the_fallen_door_stone",
		"test_the_bonfire_glade",
		"test_fight_blows_and_timing",
		"test_fight_blocking",
		"test_fight_rolls_and_breath",
		"test_foes_take_turns",
		"test_brigands_wait_by_the_road",
		"test_wolves_hunt_as_a_pack",
		"test_wolves_den_in_the_wild",
		"test_joints_bend_anatomically",
		"test_sneaking_and_being_seen",
		"test_bow_and_arrows",
		"test_arts_on_hotkeys",
		"test_e_to_use",
		"test_talk_rules",
		"test_compass_band",
		"test_places_and_calendar",
		"test_every_door_reaches_the_ground",
		"test_trees_and_rocks_are_solid",
		"test_brigands_kick_a_guard_open",
		"test_dialogue_rules",
		"test_trouble_on_the_archet_road",
		"test_the_squint_eyed_man",
		"test_ponies_off_the_tether",
		"test_the_wolves_at_archet",
		"test_the_tale_waits_for_the_hero",
		"test_the_grey_rider",
		"test_spies_on_the_road",
		"test_strangers_on_the_road",
		"test_the_night_of_the_raid",
		"test_the_pony_inside",
		"test_villages_of_bree_land",
		"test_buckland_from_the_plan",
		"test_rivendell_from_the_plan",
		"test_people_textures_are_gpu_compressed",
		"test_wolves_can_go_for_nat",
		"test_hunting_and_the_hearth",
		"test_the_midgewater",
		"test_lights_on_weathertop",
		"test_the_dell_under_weathertop",
		"test_the_last_bridge",
		"test_the_stone_trolls",
		"test_the_ford_of_bruinen",
		"test_rivendell",
		"test_the_council_of_elrond",
		"test_the_company_sets_out",
		"test_the_shire_and_the_west",
		"test_the_road_is_never_indexed_by_number",
		"test_the_shire_villages",
		"test_the_shire_hobbits",
		"test_every_script_loads",
		"test_textures_keep_to_their_budget",
		"test_the_gatherers",
		"test_the_thains_bounds",
		"test_the_lockholes",
		"test_the_bridge_gate",
		"test_word_to_buckland",
		"test_seed_for_the_sowing",
		"test_the_shirriffs_and_the_rules",
		"test_the_old_mills_stone",
		"test_bagshot_row",
		"test_cotton_harvest",
		"test_bows_for_bywater",
		"test_quest_lines_fit",
		"test_hedges_never_bare",
		"test_hedges_are_solid",
		"test_woods_are_light_to_draw",
		"test_the_woodland_floor",
		"test_no_leaf_floats_beside_its_tree",
		"test_nothing_glares",
		"test_crickhollow_as_the_book_has_it",
		"test_staddle_has_hobbit_holes",
		"test_village_lanes_and_combes_brook",
		"test_bree_has_hobbit_holes",
		"test_the_party_tree_felled",
		"test_the_new_mill_through_the_tale",
		"test_bagshot_row_quarried",
		"test_bag_end_huts",
		"test_the_chief_row_at_bywater",
		"test_the_old_grange",
		"test_the_gate_house",
		"test_the_shirriff_house",
		"test_the_shire_rises",
		"test_number_three",
		"test_sams_saplings",
		"test_the_wedding",
		"test_the_year_of_plenty",
		"test_the_far_west",
		"test_the_last_ship",
		"test_the_ending_feast",
		"test_dwarves_on_the_far_downs",
		"test_wolves_under_the_towers",
		"test_the_far_west_is_lived_in",
		"test_the_build_ships_in_two_packs",
		"test_the_stones_of_the_beacon",
		"test_the_lad_who_went_west",
		"test_old_choices_come_back",
		"test_the_fight_at_bree",
		"test_a_pony_comes_home",
		"test_lobelias_umbrella",
		"test_the_man_who_wants_out",
		"test_robin_smallburrows_feather",
		"test_apples_in_the_night",
		"test_not_true_only_on_flags",
		"test_the_wilds_have_places",
		"test_built_meshes_are_finished",
		"test_the_folk_of_the_wilds",
		"test_travellers_on_the_road",
		"test_houses_are_built_for_their_folk",
		"test_the_seasons_turn",
		"test_hole_windows_sit_in_their_faces",
		"test_crouching_lowers_the_eyes",
		"test_everyone_looks_different",
		"test_faces_are_believable",
		"test_grass_belongs_to_its_ground",
		"test_shaders_never_flash_white",
		"test_houses_are_of_stone_and_oak",
		"test_canon_people_look_as_described",
		"test_gear_is_sound",
		"test_skills_grow_by_use",
		"test_a_hero_of_every_people_and_calling",
		"test_what_is_worn_is_what_one_is_worth",
		"test_old_saves_know_their_hero",
		"test_traders_deal_fairly",
		"test_friends_walk_along", "test_friends_talk_and_have_errands", "test_friends_in_a_fight", "test_orcs_wargs_and_trolls", "test_under_the_keep", "test_talks_ask_openly",
		"test_no_talk_mistakes_the_hero",
		"test_the_fallen_can_be_searched",
		"test_the_pages_open",
		"test_every_people_has_a_body",
	]
	# Every test in this file is in the list above: one left out never runs (as nearly happened
	# to test_the_shire_hobbits).
	_current = "every_test_is_run"
	for m: Dictionary in get_script().get_script_method_list():
		var n := String(m.name)
		if n.begins_with("test_"):
			check(n in tests, "%s is in the list of tests" % n)
	var only := OS.get_environment("ONLY")   # ONLY=test_a,test_b runs just those
	var part := OS.get_environment("PART").split("/", false)   # PART=2/4 runs the second of four parts, to run side by side
	for t in tests:
		if only != "" and not t in only.split(","):
			continue
		if part.size() == 2 and tests.find(t) % int(part[1]) != int(part[0]) - 1:
			continue
		_current = t
		call(t)
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

var _hm: HeightMap
func heights() -> HeightMap:
	if _hm == null:
		_hm = HeightMap.new()
		_hm.load_baked()
	return _hm

func test_terrain_is_deterministic() -> void:
	var a := TerrainHeight.new()
	var b := TerrainHeight.new()
	for p in [Vector2(0, 0), Vector2(-900, 300), Vector2(1500, -1200)]:
		check(is_equal_approx(a.height(p.x, p.y), b.height(p.x, p.y)), "same seed gives same height at %s" % p)

func test_baked_heights_match_the_rules() -> void:
	var th := TerrainHeight.new()
	var hm := heights()
	check(hm.data.size() == HeightMap.RES_X * HeightMap.RES_Z, "baked height map is complete (re-run tools/bake_world.gd)")
	for k in range(40):
		var i := (k * 9973) % HeightMap.RES_X
		var j := (k * 7919) % HeightMap.RES_Z
		var w := HeightMap.grid_to_world(i, j)
		check(absf(hm.at(i, j) - th.height(w.x, w.y)) < 0.01, "bake is current at %s (re-run tools/bake_world.gd)" % w)

func test_road_is_gentle() -> void:
	var hm := heights()
	var pts := WorldLayout.road_samples(4.0)
	var worst := 0.0
	for k in range(pts.size() - 1):
		var a := pts[k]
		var b := pts[k + 1]
		if WorldLayout.rim_distance(a) < WorldLayout.EDGE_RISE:
			continue   # the Road leaves the test land over the rim
		if WorldLayout.on_bridge(a) or WorldLayout.on_bridge(b):
			continue   # on the Last Bridge the Road is the deck, not the ground
		var grade := absf(hm.height(b.x, b.y) - hm.height(a.x, a.y)) / a.distance_to(b)
		worst = maxf(worst, grade)
	check(worst < 0.14, "the Road never climbs steeper than 14%% (worst %.0f%%)" % (worst * 100.0))
	# The Last Bridge: both ends meet the Road at about the same height, well above the water.
	var rx := WorldLayout.river_x(WorldLayout.LAST_BRIDGE.y)
	var ends: Array[float] = []
	for sx in [-1.0, 1.0]:
		var e := Vector2(rx + sx * WorldLayout.BRIDGE_HALF_SPAN, WorldLayout.LAST_BRIDGE.y)
		e = WorldLayout.road_closest(e)[1]
		ends.append(hm.height(e.x, e.y))
	check(absf(ends[0] - ends[1]) < 1.5, "the Last Bridge's ends are level (%.1f, %.1f)" % [ends[0], ends[1]])
	check(minf(ends[0], ends[1]) > WorldLayout.RIVER_LEVEL + 3.0, "the Last Bridge stands well above the water")
	# Across the Road the surface is level enough to walk and ride.
	for s in [Vector2(-700, 60), Vector2(800, 260), WorldLayout.west_gate()]:
		check(hm.normal(s.x, s.y).y > 0.97, "the Road is level across at %s" % s)

## A medieval road (Marcus, 20 Dec 2026): it winds, its width and wear change as it goes, and
## out east it is a grass-grown cart track with ruts, not a straight surveyed highway.
func test_road_is_an_old_cart_road() -> void:
	var path := WorldLayout.road_samples(10.0)
	var windows := 0
	var bendy := 0
	var k := 0
	while k + 40 < path.size():
		var a := path[k]
		var b := path[k + 40]
		if WorldLayout.meander_amount(a.lerp(b, 0.5)) > 0.9:
			windows += 1
			var worst := 0.0
			for q in range(k, k + 41):
				var ab := b - a
				var t := clampf((path[q] - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				worst = maxf(worst, path[q].distance_to(a + ab * t))
			if worst > 6.0:
				bendy += 1
		k += 20
	check(windows > 10 and bendy >= windows * 0.8, "out in the country the Road is never straight for 400 m (%d of %d stretches bend)" % [bendy, windows])
	var ws: Array[float] = []
	for x in [-1500.0, 700.0, 1500.0, 2600.0, 4200.0]:
		ws.append(WorldLayout.road_half_width(WorldLayout.road_closest(Vector2(x, 100))[1]) * 2.0)
	check(ws.max() - ws.min() > 1.2, "the Road's width changes along it (%s)" % str(ws))
	check(WorldLayout.road_wear(Vector2(0, 200)) > 0.9 and WorldLayout.road_wear(Vector2(4200, 120)) < 0.65, "worn bare by Bree, grass-grown out east")
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	var c: Vector2 = WorldLayout.road_closest(Vector2(4200, 120))[1]
	var px := GroundMask.world_to_px(c)
	check(absf(mask.get_pixelv(Vector2i(px)).a - 0.5) < 0.1, "the mask knows where across the Road a point lies (for the ruts)")

func test_gates_lie_on_the_road() -> void:
	for g in [WorldLayout.west_gate(), WorldLayout.south_gate()]:
		check(absf(WorldLayout.town_ellipse(g) - 1.0) < 0.08, "gate %s stands on the dike" % g)
		check(WorldLayout.road_distance(g) < 0.5, "gate %s is on the Road" % g)
	check(WorldLayout.west_gate().x < WorldLayout.TOWN_CENTRE.x, "the West-gate is on the west side")
	check(WorldLayout.south_gate().y > WorldLayout.TOWN_CENTRE.y, "the South-gate is on the south side")

func test_town_plan() -> void:
	var houses := TownPlan.houses(heights())
	check(houses.size() >= 80, "Bree has about a hundred houses (has %d)" % houses.size())
	var inns := houses.filter(func(h): return h.kind == "inn")
	check(inns.size() == 1, "one inn")
	if inns.size() == 1:
		check(WorldLayout.road_distance(TownPlan.door_point(inns[0])) < 28.0, "the inn fronts the Road across its forecourt")
	for h in houses:
		for c in TownPlan.corners(h):
			check(WorldLayout.is_inside_town(c), "house corner %s is inside the dike" % c)
			check(WorldLayout.road_distance(c) > WorldLayout.ROAD_WIDTH * 0.5, "house corner %s is off the Road" % c)
	var all := TownPlan.buildings(heights())
	for i in all.size():
		check(all[i].kind == "wing" or not TownPlan.touches(all[i], all.slice(0, i), 0.0), "%s at %s touches no other building" % [all[i].kind, all[i].pos])

## Bree is a town, laid out as Marcus's plan has it (docs/town_plans, core/bree_sketch.gd): houses in
## rows along streets, each door toward its street, sheds and walls behind them, nothing dropped at
## random in the grass, and as big across as the plan says.
func test_bree_is_a_town_not_houses_in_a_field() -> void:
	var hm := heights()
	var houses := TownPlan.houses(hm)
	check(houses.size() >= 110 and houses.size() <= 140, "about a hundred houses, as the book says (%d)" % houses.size())
	var lone := 0
	var farms := 0     # the plan's two farmhouses, out in the garths
	for h: Dictionary in houses:
		var door := TownPlan.door_point(h)
		var way := minf(WorldLayout.street_distance(door, 60.0), WorldLayout.road_distance(door) - WorldLayout.ROAD_WIDTH * 0.5)
		farms += int(way > 36.0)
		var fwd := Vector2(sin(h.facing), cos(h.facing))
		var on := door + fwd * 4.0
		check(minf(WorldLayout.street_distance(on, 60.0), WorldLayout.road_distance(on) - WorldLayout.ROAD_WIDTH * 0.5) < way + 0.5, "the door at %s looks to its street" % door)
		var near := houses.filter(func(o): return o != h and o.pos.distance_to(h.pos) < 45.0).size()
		lone += int(near == 0)
	check(farms <= 2, "houses stand on their streets (%d do not)" % farms)
	check(lone <= 4, "houses have neighbours (%d stand alone)" % lone)
	# Numbered places stand where the plan puts them.
	for b: Array in BreeSketch.BUILDINGS:
		if b[0] == "inn":
			check(TownPlan.inn().pos.distance_to(WorldLayout.BREE + b[2]) < (1.0 if b[1] == "1" else 60.0), "the Pony stands where the plan has it")
	var size := Rect2(WorldLayout.dike_line()[0], Vector2.ZERO)
	for p: Vector2 in WorldLayout.dike_line():
		size = size.expand(p)
	check(size.size.x > 750.0 and size.size.y > 800.0, "the dike is as wide as the plan's (%s)" % size.size)
	# The ground inside the dike is used: no place in it is far from a house, a tree, a wall or a rick.
	var things: Array = houses.map(func(h): return h.pos) + TownPlan.works(hm).map(func(h): return h.pos) \
		+ TownPlan.trees(hm).map(func(t): return t.pos) + TownPlan.fences(hm).map(func(f): return f[0]) + TownPlan.ricks(hm).map(func(r): return r.pos)
	var bare := 0
	for j in range(-10, 11):
		for i in range(-10, 11):
			var p := WorldLayout.TOWN_CENTRE + Vector2(i, j) * 40.0
			if WorldLayout.town_ellipse(p) < 0.9 and not things.any(func(q): return q.distance_squared_to(p) < 1600.0):
				bare += 1
	check(bare <= 6, "no wide bare grass inside the hedge (%d spots)" % bare)
	# Walls and fences leave the ways, doors and buildings free.
	for f: Array in TownPlan.fences(hm):
		var m: Vector2 = (f[0] + f[1]) * 0.5
		check(WorldLayout.road_distance(m) > WorldLayout.ROAD_WIDTH * 0.5 and WorldLayout.street_distance(m, 4.0) >= 0.4, "the wall at %s is off the street" % m)
	for h: Dictionary in houses:
		var step := TownPlan.door_point(h) + Vector2(sin(h.facing), cos(h.facing)) * 1.2
		check(not TownPlan.fences(hm).any(func(f): return Geometry2D.get_closest_point_to_segment(step, f[0], f[1]).distance_to(step) < 0.7), "no wall across the door at %s" % h.pos)

## Every house and shed in Bree stands on ground level enough that no side is up in the air on a high
## foundation, and the Pony's door, arch and yard are on a level with the Road.
func test_bree_houses_stand_on_level_ground() -> void:
	var hm := heights()
	for h: Dictionary in TownPlan.houses(hm):
		var lo := INF
		var hi := -INF
		for c: Vector2 in TownPlan.corners(h):
			lo = minf(lo, hm.height(c.x, c.y))
			hi = maxf(hi, hm.height(c.x, c.y))
		check(hi - lo < 2.6, "the ground under the house at %s falls %.1f m" % [h.pos, hi - lo])
	var inn := TownPlan.inn()
	var fwd := Vector2(sin(inn.facing), cos(inn.facing))
	var right := Vector2(cos(inn.facing), -sin(inn.facing))
	var road: Vector2 = WorldLayout.road_closest(inn.pos)[1]
	for at: Vector2 in [Vector2(0, 9), Vector2(-15, 9), Vector2(15, 9), Vector2(4, 0), Vector2(0, -18)]:
		var p: Vector2 = inn.pos + right * at.x + fwd * at.y
		check(absf(hm.height(p.x, p.y) - hm.height(road.x, road.y)) < 1.2, "the Pony's ground at %s is level with the Road" % at)

## Fires a kilometre away drew their light's shadows six times over (24 of 35 million triangles by
## the Pony), and people far off were drawn whole: a lamp's shadows and a person stop at a distance.
func test_far_off_things_cost_nothing() -> void:
	for f: String in DirAccess.get_files_at("res://world/"):
		if f.ends_with(".gd") and f != "sky_rig.gd":
			var src := FileAccess.get_file_as_string("res://world/" + f)
			if src.contains("shadow_enabled = true"):
				check(src.contains("distance_fade_shadow"), "%s: its lamp's shadows are drawn only near by" % f)
	var p := Person.new()
	p.model_path = "res://assets/people/townsfolk_00.glb"
	get_root().add_child(p)
	if not p.is_node_ready():
		p._ready()
	var parts := p.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.visibility_range_end > 0.0)
	check(parts.size() >= 3, "a person is not drawn far off (%d parts)" % parts.size())
	p.free()

## Bree must stay light to draw: it is built a quarter at a time, each quarter with a plain mesh for
## far off, and never both at once.
func test_bree_is_light_to_draw() -> void:
	var bree := Bree.new()
	bree.hm = heights()
	bree._make_materials()
	var near := 0
	var far := 0
	var parts := 0
	for q: Dictionary in bree._quarters(TownPlan.houses(heights()), TownPlan.works(heights()), TownPlan.fences(heights()), TownPlan.ricks(heights()), TownPlan.beds(heights())):
		bree._build(q.houses, q.salt, q)
	for c in bree.get_children():
		if not c is MeshInstance3D:
			continue
		var mi := c as MeshInstance3D
		var tris := 0
		for i in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(i)
			tris += ((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arr[Mesh.ARRAY_INDEX] else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		if mi.visibility_range_begin > 0.0:
			far += tris
			parts += 1
			check(tris < 6000, "a quarter far off is plain (%d triangles)" % tris)
		else:
			near += tris
			check(mi.visibility_range_end > 0.0 and mi.visibility_range_end < 300.0, "%s stops being drawn far off" % mi.name)
	check(parts >= 20, "Bree is built in quarters (%d)" % parts)
	check(far < 60000, "the whole town far off is %d triangles" % far)
	check(near < 900000, "the whole town close up would be %d triangles" % near)
	bree.free()

func test_nothing_grows_on_the_road_or_in_town() -> void:
	var hm := heights()
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	var planted := {}
	for t: Dictionary in TownPlan.trees(hm):
		planted[t.pos] = true
	var n := Scatter.cell_count()
	for cz in range(n.y):
		for cx in range(n.x):
			for pl in Scatter.cell(hm, mask, Vector2i(cx, cz)):
				var p := Vector2(pl.pos.x, pl.pos.z)
				if WorldLayout.road_distance(p) < WorldLayout.ROAD_WIDTH * 0.5 + 3.0:
					check(false, "item %d at %s is on the Road" % [pl.kind, p])
					return
				if WorldLayout.is_inside_town(p):
					check(false, "item %d at %s grows wild in town" % [pl.kind, p])
					return
	# Bree's own planted trees stand clear of its streets and buildings.
	var solid := TownPlan.buildings(hm)
	check(planted.size() > 500, "orchards and garden trees (%d)" % planted.size())
	for p: Vector2 in planted:
		check(WorldLayout.street_distance(p, 8.0) > 1.5, "the tree at %s is off the street" % p)
		check(not solid.any(func(h): return h.pos.distance_squared_to(p) < 1600.0 and TownPlan._near_box(h, p) < 2.0), "and off the houses")

func test_chetwood_has_trees() -> void:
	var hm := heights()
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	var c := WorldLayout.CHETWOOD_CENTRE
	var cell := Scatter.cell_of(c)
	var trees := Scatter.cell(hm, mask, cell).filter(func(pl): return Scatter.is_tree(pl.kind))
	check(trees.size() > 300, "the Chetwood is a real wood (%d trees in its heart)" % trees.size())
	# Weathertop stands up bare out of the land, a flat crown and no wood on its sides.
	var w := WorldLayout.WEATHERTOP
	var top := hm.height(w.x, w.y)
	var around := hm.height(w.x + 600, w.y + 150)
	check(top - around > 90.0, "Weathertop stands high over the land (%.0f m)" % (top - around))
	check(hm.normal(w.x, w.y).y > 0.97, "Weathertop has a flat crown")
	var bare := Scatter.cell(hm, mask, Scatter.cell_of(w)).filter(func(pl): return Scatter.is_tree(pl.kind) and Vector2(pl.pos.x, pl.pos.z).distance_to(w) < WorldLayout.WEATHERTOP_RADIUS)
	check(bare.size() <= 2, "Weathertop's sides are bare (%d trees)" % bare.size())

func test_sun_and_clock() -> void:
	var c := SkyClock.new()
	c.hour = 12.0
	check(c.sun_direction().y > 0.5, "the sun is high at noon")
	check(c.sun_direction().z > 0.0, "the noon sun stands in the south")
	c.hour = 0.0
	check(c.sun_direction().y < 0.0, "the sun is down at midnight")
	c.hour = 7.0
	check(c.sun_direction().x > 0.0, "the sun rises in the east")
	c.hour = 17.0
	check(c.sun_direction().x < 0.0, "the sun sets in the west")
	c.hour = 0.0
	c.advance(SkyClock.DAY_SECONDS * 0.5)
	check(absf(c.hour - 12.0) < 0.01, "half a day passes in %d real seconds" % int(SkyClock.DAY_SECONDS * 0.5))

func test_start_on_the_road() -> void:
	var s := WorldLayout.start_position()
	check(WorldLayout.road_distance(s) < WorldLayout.ROAD_WIDTH * 0.5, "the hero starts on the Road")
	check(not WorldLayout.is_inside_town(s), "the hero starts outside Bree, to see it from the Road")

func test_world_has_natural_edges() -> void:
	# The country round about as the books have it, and no mountains: the Misty Mountains are far
	# away east. Downs south-west and south-east, heath north, the Trollshaws' hills past the bridge.
	var th := TerrainHeight.new()
	var worst := -INF
	for k in 400:
		var t := k / 400.0
		for p in [Vector2(lerpf(WorldLayout.MIN.x, WorldLayout.MAX.x, t), WorldLayout.MIN.y), Vector2(lerpf(WorldLayout.MIN.x, WorldLayout.MAX.x, t), WorldLayout.MAX.y),
				Vector2(WorldLayout.MIN.x, lerpf(WorldLayout.MIN.y, WorldLayout.MAX.y, t)), Vector2(WorldLayout.MAX.x, lerpf(WorldLayout.MIN.y, WorldLayout.MAX.y, t))]:
			worst = maxf(worst, th.height(p.x, p.y))
	check(worst < 220.0, "no mountains at the land's edges (highest %.0f m)" % worst)
	var lone := th.smooth_height(4400.0, -600.0)
	check(th.smooth_height(WorldLayout.BARROWS[1].x, WorldLayout.BARROWS[1].y) > lone + 25.0, "the Barrow-downs rise south-west of Bree")
	var sd := 0.0
	for q in [Vector2(800, 1800), Vector2(1300, 1700), Vector2(1300, 1900), Vector2(1800, 1900), Vector2(2200, 1800)]:
		sd += th.smooth_height(q.x, q.y) / 5.0
	check(sd > lone + 25.0, "the South Downs rise south-east of Bree (%.0f m over the Lone-lands)" % (sd - lone))
	check(th.smooth_height(5950.0, -700.0) > lone + 50.0, "the Trollshaws are hilly beyond the Last Bridge")
	check(WorldLayout.forest_density(Vector2(5950.0, -700.0), 0.6) > 0.5, "and wooded")
	check(WorldLayout.forest_density(WorldLayout.BARROWS[1], 0.6) < 0.1, "the Barrow-downs are bare grass")
	check(th.height(WorldLayout.COMBE.x, WorldLayout.COMBE.y) < th.height(WorldLayout.COMBE.x + 160.0, WorldLayout.COMBE.y) - 8.0, "Combe lies in a deep valley")
	check(WorldLayout.greenway_distance(WorldLayout.west_gate()) < 260.0, "the Greenway crosses the Road by Bree's West-gate")
	# The land runs on past the edges (the horizon mesh uses the same rules), and nothing past the
	# walls is reachable.
	check(absf(th.height(WorldLayout.MAX.x + 500.0, 0.0) - th.height(WorldLayout.MAX.x - 10.0, 0.0)) < 120.0, "the land carries on past the edge")
	var crown := Horizon.new()._crown_mesh()
	check(crown.get_mesh_arrays()[Mesh.ARRAY_INDEX].size() / 3 < 120, "trees past the edge are cheap crowns, not full models")
	check(Horizon.REACH > 4000.0 and int(WorldLayout.EXTENT.x) % int(Horizon.STEP) == 0 and int(WorldLayout.EXTENT.y) % int(Horizon.STEP) == 0, "the horizon meets the land's edge point for point")

## Marcus saw 6 fps on the first build (19 Dec). Guard the costs that caused it.
## The solid shape under a beard is the shade between its hairs: darker than the strands over it,
## whatever the beard's colour (a grey one once shone white through its strands).
func test_beards_are_dark_beneath() -> void:
	for c: Color in [Color(1.02, 1.02, 1.02), Color(1.5, 1.5, 1.5), Color(0.61, 0.42, 0.31), Color(0.2, 0.18, 0.16)]:
		var strands := Color(0.5, 0.5, 0.5) if c.r > 0.7 else Color(c.r * PersonLook.STRAND.r, c.g * PersonLook.STRAND.g, c.b * PersonLook.STRAND.b)
		check(PersonLook.under_beard(c).get_luminance() < strands.get_luminance(), "under a beard of tint %s it is darker" % c)

func test_performance_budgets() -> void:
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	var vp := SubViewport.new()
	check(Quality.load_level() >= 0, "quality level loads")
	# The land grows chapter by chapter, so only the coarsest terrain level is kept everywhere; the
	# finer ones stream round the camera and their streaming reaches past where each is shown.
	check(TerrainWorld.STREAMED.size() == TerrainWorld.LODS.size() - 1, "every finer terrain level is streamed")
	for li in range(TerrainWorld.STREAMED.size()):
		var st: Dictionary = TerrainWorld.STREAMED[li]
		check(st.build > TerrainWorld.LODS[li].end and st.free > st.build, "terrain level %d streams in before it shows" % li)
	# A chunk whose finer level is not built yet shows the next built one from the camera out.
	var tw := TerrainWorld.new()
	tw.heights = heights()
	var c := Vector2i(3, 3)
	for li in [2, 0]:
		tw._near[li][c] = tw._add_chunk_instance(c, li, tw._build_arrays(c, TerrainWorld.LODS[li].step))
		tw._cover(c)
	check(tw._near[0][c].visibility_range_begin == 0.0, "the finest land shows from the camera")
	check(tw._near[0][c].visibility_range_end_margin == 0.0 and tw._near[2][c].visibility_range_begin_margin == 0.0, "terrain levels hand over with no margin, so no square of land can drop out")
	check(tw._near[2][c].visibility_range_begin == TerrainWorld.LODS[0].end, "with the middle level missing, the coarse land takes over where the finest ends")
	tw._near[0][c].free()
	tw._near[0].erase(c)
	tw._cover(c)
	check(tw._near[2][c].visibility_range_begin == 0.0, "with no finer level built, the coarse land shows from the camera (no holes)")
	tw.free()
	# The same rule for everything drawn in levels: no visibility margins anywhere in world/.
	for f in DirAccess.get_files_at("res://world"):
		if f.ends_with(".gd"):
			var src := FileAccess.get_file_as_string("res://world/" + f)
			var rx := RegEx.create_from_string("visibility_range_(begin|end)_margin\\s*=\\s*([0-9.]+)")
			for m in rx.search_all(src):
				check(float(m.get_string(2)) == 0.0, "%s hands over levels with no margin" % f)
	var coarse := (TerrainWorld.CHUNK / HeightMap.SPACING / TerrainWorld.LODS[-1].step + 1)
	check(TerrainWorld.CHUNKS_X * TerrainWorld.CHUNKS_Z * coarse * coarse < 3000000, "the coarse land stays under 3 million vertices")
	Quality.apply(1, env, sun, vp)
	check(not env.sdfgi_enabled, "Medium (the default) has no SDFGI")
	check(vp.scaling_3d_scale < 1.0, "Medium renders below screen size and upscales")
	Quality.apply(0, env, sun, vp)
	check(not env.volumetric_fog_enabled, "Low has no volumetric fog")
	var leaf := FileAccess.get_file_as_string("res://shaders/leaves.gdshader")
	check(leaf.find("for (") < 0, "the leaf shader draws no leaves per pixel (it reads the atlas)")
	var grass := FileAccess.get_file_as_string("res://world/grass_field.gd")
	var rx := RegEx.create_from_string("_add_field\\(htex, mask, wind, ([0-9.]+), ([0-9.]+), ([0-9]+)")
	var total := 0
	for m in rx.search_all(grass):
		var size := float(m.get_string(1))
		var spacing := float(m.get_string(2))
		var blades := int(m.get_string(3))
		total += int(pow(size / spacing, 2)) * blades
	check(total > 0 and total < 400000, "grass blades within budget (%d)" % total)
	# Grass stays below a Man's knee, and its blades stay cheap (pieces per blade).
	check(maxf(GrassField.NEAR_HEIGHT, GrassField.FAR_HEIGHT) * GrassField.TALLEST < 0.45, "no grass blade reaches the knee")
	for field: Array in [[5, 3], [7, 2]]:
		var clump := GrassField.clump_mesh(field[0], field[1])
		var arr := clump.surface_get_arrays(0)
		var tallest := 0.0
		for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
			tallest = maxf(tallest, v.y)
		check(tallest <= GrassField.BLADE_MAX + 0.001, "no blade is taller than the clump's limit")
		check((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() == field[0] * (field[1] * 2 - 1) * 3, "a blade of %d pieces ends in one point" % field[1])
	sun.free()
	vp.free()

func test_hero_moves_relative_to_camera() -> void:
	# Camera looking north (yaw 0): W goes north (-Z), D goes east (+X).
	check(HeroMotion.move_direction(Vector2(0, -1), 0.0).is_equal_approx(Vector3(0, 0, -1)), "W walks where the camera looks")
	check(HeroMotion.move_direction(Vector2(1, 0), 0.0).is_equal_approx(Vector3(1, 0, 0)), "D walks to the camera's right")
	# Camera turned to face east (yaw -90 degrees): W goes east.
	check(HeroMotion.move_direction(Vector2(0, -1), -PI / 2).is_equal_approx(Vector3(1, 0, 0)), "W follows the camera when it turns")
	check(HeroMotion.move_direction(Vector2(1, -1), 0.0).length() <= 1.0001, "diagonals are not faster")
	check(HeroMotion.move_direction(Vector2.ZERO, 1.0) == Vector3.ZERO, "no keys, no movement")

func test_sprint_forward_only() -> void:
	check(HeroMotion.speed(Vector2(0, -1), true, false) == HeroMotion.SPRINT, "Shift sprints forward")
	check(HeroMotion.speed(Vector2(0.7, -0.7), true, false) == HeroMotion.SPRINT, "Shift sprints forward at an angle")
	check(HeroMotion.speed(Vector2(0, 1), true, false) < HeroMotion.SPRINT, "no sprinting backwards")
	check(HeroMotion.speed(Vector2(1, 0), true, false) < HeroMotion.SPRINT, "no sprinting sideways")
	check(HeroMotion.speed(Vector2(0, -1), true, true) == HeroMotion.SNEAK, "sneaking is slow even with Shift")
	check(HeroMotion.JUMP_SPEED * HeroMotion.JUMP_SPEED / (2.0 * HeroMotion.GRAVITY) > 0.9, "a jump clears about a metre (fences, rocks, streams)")

func test_turning_takes_the_short_way() -> void:
	var a := HeroMotion.turn_toward(3.0, -3.0, 10.0, 0.01)
	check(a > 3.0, "turning from 3.0 to -3.0 rad goes the short way round")
	check(is_equal_approx(HeroMotion.turn_toward(0.0, 0.05, 10.0, 0.1), 0.05), "small turns finish")

## The hero can walk the land: stand on the ground at the start, then walk along the Road.
func test_hero_walks_on_the_land() -> void:
	var hm := heights()
	var s := WorldLayout.start_position()
	var y := hm.height(s.x, s.y)
	check(absf(y - TerrainHeight.new().height(s.x, s.y)) < 0.05, "ground at the start matches the rules")
	var pts := WorldLayout.road_samples(2.0)
	var max_step := 0.0
	for k in range(pts.size() - 1):
		if WorldLayout.rim_distance(pts[k]) < WorldLayout.EDGE_RISE:
			continue   # the Road leaves the test land over the rim
		if WorldLayout.on_bridge(pts[k]) or WorldLayout.on_bridge(pts[k + 1]):
			continue   # the deck carries you over the stream
		max_step = maxf(max_step, absf(hm.height(pts[k + 1].x, pts[k + 1].y) - hm.height(pts[k].x, pts[k].y)))
	check(max_step < 0.5, "no step on the Road higher than half a metre (%.2f)" % max_step)

const SPEEDS := {"idle": 0.02, "walk": 1.2, "jog": 2.7, "run": 4.0, "sprint": 6.8, "sneak": 0.88, "jump": 1.1}

func test_gait_picks_the_right_clip() -> void:
	check(Gait.pick(0.0, false, 0.0, "idle", SPEEDS) == "idle", "standing still is idle")
	check(Gait.pick(1.2, false, 0.0, "idle", SPEEDS) == "walk", "1.2 m/s walks")
	check(Gait.pick(2.7, false, 0.0, "walk", SPEEDS) == "jog", "2.7 m/s jogs")
	check(Gait.pick(HeroMotion.WALK, false, 0.0, "jog", SPEEDS) == "run", "the hero's normal pace runs")
	check(Gait.pick(HeroMotion.SPRINT, false, 0.0, "run", SPEEDS) == "sprint", "sprinting plays the sprint")
	check(Gait.pick(HeroMotion.SNEAK, true, 0.0, "idle", SPEEDS) == "sneak", "sneaking moves crouched")
	check(Gait.pick(0.0, true, 0.0, "sneak", SPEEDS) == "sneak_still", "sneaking still stays crouched")
	check(Gait.pick(4.0, false, 0.5, "run", SPEEDS) == "jump", "in the air shows the jump")
	check(Gait.pick(4.0, false, 0.05, "run", SPEEDS) == "run", "a small bump is not a jump")
	# No flicker at a boundary: just past it, the clip already playing keeps playing.
	var b := Gait.boundary(1.2, 2.7)
	check(Gait.pick(b + 0.05, false, 0.0, "walk", SPEEDS) == "walk", "walk holds just above the boundary")
	check(Gait.pick(b - 0.05, false, 0.0, "jog", SPEEDS) == "jog", "jog holds just below the boundary")
	check(Gait.pick(0.3, false, 0.0, "idle", SPEEDS) == "idle", "idle holds at a shuffle")
	check(Gait.pick(0.3, false, 0.0, "walk", SPEEDS) == "walk", "walk holds while slowing")

func test_gait_keeps_feet_in_pace() -> void:
	# Every speed the hero can move at plays its clip within the allowed rate (no skating feet).
	for spd: float in [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, HeroMotion.RUN_BACK, HeroMotion.WALK, HeroMotion.SPRINT]:
		var c := Gait.pick(spd, false, 0.0, "idle" if spd < 1.0 else "walk", SPEEDS)
		var r := Gait.rate(c, spd, SPEEDS)
		check(r >= Gait.MIN_RATE and r <= Gait.MAX_RATE, "%s at %.1f m/s plays at %.2f" % [c, spd, r])
		if c != "idle":
			check(absf(r * float(SPEEDS[c]) - spd) < 0.05, "%s at %.1f m/s: feet keep pace" % [c, spd])
	var sr := Gait.rate("sneak", HeroMotion.SNEAK, SPEEDS)
	check(absf(sr * float(SPEEDS["sneak"]) - HeroMotion.SNEAK) < 0.05, "sneaking feet keep pace")

## Every person model: all clips present and timed, and every material has a rule.
func test_people_models_are_complete() -> void:
	var dir := DirAccess.open("res://assets/people")
	check(dir != null, "assets/people exists")
	if dir == null:
		return
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".glb"):
			continue
		n += 1
		var path := "res://assets/people/" + f
		var speeds := Person.read_speeds(path)
		for clip in ["idle", "walk", "jog", "run", "sprint", "sneak", "jump"]:
			check(speeds.has(clip), "%s: speed known for %s" % [f, clip])
		var model := (load(path) as PackedScene).instantiate()
		var aps := model.find_children("*", "AnimationPlayer", true, false)
		check(aps.size() == 1, "%s has an animation player" % f)
		if aps.size() == 1:
			var ap: AnimationPlayer = aps[0]
			for clip in ["idle", "walk", "jog", "run", "sprint", "sneak", "sneak_still", "jump", "guard", "attack_quick", "attack_power", "block", "hit", "dodge", "stagger", "fall", "bow_hold", "bow_draw", "bow_aim", "kick"]:
				check(ap.has_animation(clip), "%s has the %s clip" % [f, clip])
				if ap.has_animation(clip):
					check(ap.get_animation(clip).length > 0.4, "%s: %s clip is long enough" % [f, clip])
		var skel := model.find_children("*", "Skeleton3D", true, false)
		check(skel.size() == 1 and (skel[0] as Skeleton3D).find_bone("Hips") >= 0, "%s has the capture skeleton" % f)
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				check(m != null and PersonLook.kind_of(m.resource_name) != "", "%s: material %s has a look rule" % [f, m.resource_name if m else "none"])
				# Every person's skin has its detail: pores, lines and shine baked on its own body
				# (skin_detail.py), a second UV set for the pore tile, and it is smoothed.
				if m != null and PersonLook.kind_of(m.resource_name) == "skin":
					var bm := m as BaseMaterial3D
					check(bm.normal_enabled and bm.normal_texture != null, "%s: skin has its normal map" % f)
					check(bm.roughness_texture != null, "%s: skin has its roughness map" % f)
					check(mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV2, "%s: skin has the pore UV set" % f)
					check(mi.mesh.surface_get_array_len(s) > 30000, "%s: skin is smoothed (%d points)" % [f, mi.mesh.surface_get_array_len(s)])
					var look := PersonLook.fix(bm, {})
					check(look.detail_enabled and look.detail_normal != null and look.detail_uv_layer == BaseMaterial3D.DETAIL_UV_2, "%s: skin gets the pore detail" % f)
				if m != null and PersonLook.kind_of(m.resource_name) == "eyes":
					check(m.resource_name.contains("high-poly"), "%s: eyes are the detailed ones" % f)
		# Pass 2 and 3 for everyone: the shirt shows under the tunic, the belt has its buckle, hair
		# is made of strand cards, every picture is found (shared, not carried), and a cloak, where
		# the person wears one, is moving cloth.
		var mesh_names := {}
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mesh_names[String(mi.name).get_slice(".", 0).get_slice("_", 0)] = true
			for si in mi.mesh.get_surface_count():
				var mm := mi.mesh.surface_get_material(si) as BaseMaterial3D
				if mm == null:
					continue
				var kind := PersonLook.kind_of(mm.resource_name)
				var look := PersonLook.fix(mm, {})
				if kind in ["hair", "lashes", "eyes", "teeth"] or (kind == "cloth" and not mm.resource_name.ends_with("~plain")):
					check(look.albedo_texture != null, "%s: %s finds its picture" % [f, mm.resource_name])
		for part in ["ShirtCollar", "ShirtCuffs", "TunicBinding", "Buckle", "HairCards"]:
			if part == "HairCards" and f.begins_with("orc_") and (_specs()[f.get_basename()] as Dictionary).get("hair", "") in ["", "none"]:
				continue      # (a bald orc)
			check(mesh_names.has(part), "%s has its %s" % [f, part])
		# Strands are lit like the head they lie on: their normals point away from it, not each its own way.
		for mi: MeshInstance3D in model.find_children("HairCards*", "MeshInstance3D", true, false):
			var ha := mi.mesh.surface_get_arrays(0)
			var hv: PackedVector3Array = ha[Mesh.ARRAY_VERTEX]
			var hn: PackedVector3Array = ha[Mesh.ARRAY_NORMAL]
			var mid := mi.mesh.get_aabb().get_center()
			var outward := 0
			for i in hv.size():
				if hn[i].dot(Vector3(hv[i].x - mid.x, 0.0, hv[i].z - mid.z)) > -0.01:
					outward += 1
			check(outward > hv.size() * 0.8, "%s: hair is lit from outside (%d of %d)" % [f, outward, hv.size()])
		var spec_path := "res://tools/people/specs/%s.json" % f.get_basename()
		var spec = JSON.parse_string(FileAccess.get_file_as_string(spec_path)) if FileAccess.file_exists(spec_path) else {}
		if spec is Dictionary and spec.get("clothes", {}).has("cloak"):
			check(mesh_names.has("Cloak"), "%s wears the cloak in its spec" % f)
			if skel.size() == 1:
				check(OutfitForm.of("res://assets/people/" + f).has("cloak"), "%s: the cloak is moving cloth" % f)
		# Hands and fingers are whole (they were once cut away with the parts under the clothes).
		if skel.size() == 1:
			var sk: Skeleton3D = skel[0]
			for hand in ["LeftHand", "RightHand"]:
				var hp := sk.get_bone_global_rest(sk.find_bone(hand)).origin
				var near := 0
				for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
					for si in mi.mesh.get_surface_count():
						var m := mi.mesh.surface_get_material(si)
						if m == null or PersonLook.kind_of(m.resource_name) != "skin":
							continue
						for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
							if v.distance_to(hp) < 0.2:
								near += 1
				check(near > 1200, "%s: %s has its fingers (%d skin points)" % [f, hand, near])
		# Skirts are moving cloth, and hair that hangs down is locks of bones.
		if skel.size() == 1:
			check(OutfitForm.of("res://assets/people/" + f).has("skirt") == (skel[0] as Skeleton3D).has_node("TunicSkirt"), "%s: the skirt is moving cloth (tools/bake_moves.gd)" % f)
			for c: Array in Person.hair_chains(skel[0]):
				check(c.size() >= 2 and c[1] > c[0], "%s: a lock of hair runs down to its end" % f)
		# Standing height of a grown person (MakeHuman metres).
		var hi := -INF
		var hat := 0.0
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.name.to_lower().contains("hat"):
				hat = mi.get_aabb().size.y
				continue   # a tall hat is not the person
			hi = maxf(hi, mi.get_aabb().end.y)
		check(hi > 1.2 and hi < 2.1, "%s stands %.2f m tall" % [f, hi])
		check(hat < 0.6, "%s's hat is a hat, not a tower (%.2f m)" % [f, hat])
		model.free()
	check(n >= 1, "at least the hero exists")

## A long message (a quest note, a farewell) must wrap in the middle of the view, never run off
## the edges: every text line of the HUD wraps and keeps clear of the sides.
func test_hud_lines_never_run_off_the_screen() -> void:
	var hud := GameHud.new()
	get_root().add_child(hud)
	if not hud.is_node_ready():
		hud._ready()
	var n := 0
	for c in hud.get_children():
		if c is Label:
			n += 1
			check(c.autowrap_mode != TextServer.AUTOWRAP_OFF, "HUD line %d wraps" % n)
	check(n >= 4, "the HUD has its text lines (%d)" % n)
	for l: Label in [hud._line, hud._quest, hud._found, hud._prompt]:
		check(l.anchor_left >= 0.1 and l.anchor_right <= 0.9, "HUD line keeps clear of the sides")
	hud.free()

## Old people's hair is grey: a grey tint over the brown hair picture must give grey strands,
## not brown ones (Barliman looked brown-haired).
func test_grey_hair_is_grey() -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.45, 0.3, 0.2, 1.0))
	var m := StandardMaterial3D.new()
	m.resource_name = "short02"
	m.albedo_texture = ImageTexture.create_from_image(img)
	var out := PersonLook.fix(m, {"hair": Color(1.2, 1.2, 1.2)})
	var px := out.albedo_texture.get_image().get_pixel(1, 1)
	check(px.s < 0.08, "grey hair has no colour left (saturation %.2f)" % px.s)
	check(px.v > 0.45, "grey hair is lighter than the brown picture (%.2f)" % px.v)
	var brown := PersonLook.fix(m, {"hair": Color(0.75, 0.6, 0.48)})
	check(brown.albedo_texture == m.albedo_texture, "other hair colours keep the picture and tint it")

## First person looks out of the hero's own eyes: at head height, in front of the head joint,
## facing the way the body faces, with the head hidden (so the body below can be seen).
func test_first_person_sees_from_the_eyes() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)
	var p := Person.new()
	holder.add_child(p)
	if not p.is_node_ready():
		p._ready()   # the test tree does not run _ready during _init
	var eye := p.eye_point_local()
	check(eye.y > 1.45 and eye.y < 1.85, "eyes at head height (%.2f m)" % eye.y)
	check(eye.z < -0.03 and eye.z > -0.3, "eyes are in front of the head joint, facing forward (z %.2f)" % eye.z)
	check(absf(eye.x) < 0.05, "eyes on the body's centre line")
	p.first_person = true
	check(p._hider != null and p._hider.active, "first person hides the head")
	p.first_person = false
	check(not p._hider.active, "third person shows the head")
	holder.free()

## Out by day, home by night, in the Shire's crowd (Bree-land's: test_a_day_in_every_town): nobody about at 3 in the
## morning, nearly everyone at noon, a few night owls (never walkers) still out at 22.30, and the
## crowd node really hides those at home.
func test_folk_go_home_at_night() -> void:
	var hm := heights()
	var shire_list := Townsfolk.read_list("res://assets/people/shirefolk.json")
	var crowds := {
		"the Shire": TownsfolkPlan.with_hours(ShirePlan.folk_plan(hm, shire_list.size())),
	}
	var owls := 0
	for where: String in crowds:
		var plan: Array = crowds[where]
		var noon := 0
		for e: Dictionary in plan:
			check(e.has("out"), "%s: everyone has hours" % where)
			check(not TownsfolkPlan.is_out(e, 3.0), "%s: nobody about at 3 in the morning" % where)
			check(not TownsfolkPlan.is_out(e, 5.5), "%s: nobody about before dawn" % where)
			noon += int(TownsfolkPlan.is_out(e, 12.0))
			if TownsfolkPlan.is_out(e, 22.5):
				owls += 1
				check(e.mode == "stand", "%s: only those who stand about stay out late" % where)
		check(noon == plan.size(), "%s: everyone is about at noon" % where)
		var again := TownsfolkPlan.with_hours(ShirePlan.folk_plan(hm, shire_list.size()))
		check(again.map(func(e): return e.out) == plan.map(func(e): return e.out), "%s: the hours are the same every run" % where)
	check(owls >= 1, "a night owl or two (%d)" % owls)
	# The crowd node: at 2 in the morning, everyone is hidden; at noon, the near ones show.
	var hero := Node3D.new()
	get_root().add_child(hero)
	var plan_: Array = crowds["the Shire"]
	var near: Vector2 = plan_[0].pos if plan_[0].mode == "stand" else plan_[0].path[0]
	hero.position = Vector3(near.x, 0.0, near.y)
	var t := Townsfolk.new()
	get_root().add_child(t)
	t.setup(hm, hero, "res://assets/people/shirefolk.json", plan_)
	t.hour = 2.0
	t._physics_process(0.016)
	check(t.people.all(func(p): return not p.visible), "at 2 in the morning the lanes are empty")
	t._settle_all = true
	t.hour = 12.0
	t._physics_process(0.016)
	check(t.people.any(func(p): return p.visible), "at noon the townsfolk are back")
	t.free()
	hero.free()

## The townsfolk: Men and hobbits, all different.
func test_townsfolk_of_bree() -> void:
	var list := Townsfolk.read_manifest()
	check(list.size() >= 12, "at least 12 townsfolk (%d)" % list.size())
	var hobbits := 0
	var models := {}
	for e: Dictionary in list:
		check(ResourceLoader.exists(e.model), "%s exists (run tools/people/build_townsfolk.sh)" % e.model)
		models[e.model] = true
		if e.kind == "hobbit":
			hobbits += 1
			check(float(e.scale) > 0.6 and float(e.scale) < 0.85, "hobbits are scaled down to hobbit height")
		for k in ["tunic", "breeches", "hair"]:
			check(e.tints.has(k), "%s has a %s colour" % [e.name, k])
	check(models.size() == list.size(), "every townsperson is a different person")
	check(hobbits >= 2 and hobbits < list.size() / 2, "some hobbits among the Men of Bree")
	# Long hair swings: every long-haired townsperson has locks of bones.
	for e: Dictionary in list:
		var spec := JSON.parse_string(FileAccess.get_file_as_string("res://tools/people/specs/%s.json" % e.name)) as Dictionary
		if spec and spec.hair in ["long01", "ponytail01", "braid01"]:
			var m := (load(e.model) as PackedScene).instantiate()
			var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
			var hair := Person.hair_chains(sk)
			check(hair.size() >= 1, "%s: long hair (%s) swings" % [e.name, spec.hair])
			m.free()
	list = TownsfolkPlan.crowd(list, 60)
	check(list.size() == 60, "a town's crowd (%d)" % list.size())
	for i in list.size():
		for j in i:
			check(list[i].model != list[j].model or list[i].tints != list[j].tints, "no two look the same (%d and %d)" % [i, j])
	for sort: Array in [["man", false], ["man", true], ["hobbit", false], ["hobbit", true]]:
		var names := {}
		for i in 40:
			names[TalkBook.name_of(i, sort[0], sort[1])] = true
		check(names.size() >= 38, "%s: 40 people, %d names" % [sort, names.size()])

## The moves of daily work (WorkMoves), on a Man, a woman and hobbits: every joint bends as a joint
## can, feet stay on the ground, hands reach what they work at, and a tool lies in the hand.
func test_work_moves() -> void:
	for m: String in ["townsfolk_00", "townsfolk_05", "townsfolk_08", "shirefolk_01"]:
		var path := "res://assets/people/%s.glb" % m
		var model := (load(path) as PackedScene).instantiate()
		var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		Steady.put(ap, path)      # (as they move in the game)
		var tables := Anatomy.tables_for(sk)
		var s := PoseSampler.new(sk)
		var k := sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / WorkMoves.HIPS
		for move: String in WorkMoves.MOVES.keys() + WorkMoves.MOVES.keys().filter(WorkMoves.is_walk).map(func(w): return w + WorkMoves.STILL):
			var base := ap.get_animation("walk" if WorkMoves.is_walk(move) else "idle")
			var a := WorkMoves.make(move, path, sk, base)
			var bad := []
			for i in 13:
				for r: Array in s.check(a, a.length * i / 12.0, tables[0], tables[1]):
					if not r[2] and bad.size() < 3:
						bad.append("%s at %.2f: %s" % [r[0][1], a.length * i / 12.0, r[1]])
			check(bad.is_empty(), "%s %s: joints bend anatomically %s" % [m, move, bad])
			if WorkMoves.is_walk(move):
				continue
			for i in 5:
				var t := a.length * i / 5.0
				var local := WorkMoves.pose_at(WorkMoves.move_of(move), sk, base, t, a.length)
				var v := WorkMoves._values(WorkMoves.move_of(move), t / a.length)
				for side: String in ["L", "R"]:
					var foot := WorkMoves._global(sk, local, sk.find_bone(WorkMoves.LEGS[side][2])).origin
					check(WorkMoves.MOVES.get(move, {}).get("afloat", false) or foot.y > -0.02 and foot.y < 0.17, "%s %s: feet on the ground (%.2f)" % [m, move, foot.y])
					if v.has(side):
						var hand := WorkMoves._global(sk, local, sk.find_bone(WorkMoves.HANDS[side][2])).origin
						check(hand.distance_to((v[side] as Vector3) * k) < 0.17, "%s %s: the %s hand gets where it works (%.2f off)" % [m, move, side, hand.distance_to((v[side] as Vector3) * k)])
		model.free()
	for move: String in WorkThings.HELD:
		check(WorkMoves.has(move), "%s is a move" % move)
		for h: Array in WorkThings.HELD[move]:
			check(WorkThings.mesh(h[0]) != null, "%s is made" % h[0])

## Marcus, 25 Dec: the hero swayed from side to side as they stood, and leaned as they ran. Everyone now
## stands with feet planted and back straight, and goes with even steps (world/steady.gd).
func test_everyone_stands_and_goes_steadily() -> void:
	for file: String in DirAccess.get_files_at("res://assets/people"):
		if not file.ends_with(".glb"):
			continue
		check(ResourceLoader.exists(Steady.path_of(file)), "%s has its steady moves (tools/bake_moves.gd)" % file)
		if not ResourceLoader.exists(Steady.path_of(file)):
			continue
		var model := (load("res://assets/people/" + file) as PackedScene).instantiate()
		var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		var lib := load(Steady.path_of(file)) as AnimationLibrary
		for clip: String in lib.get_animation_list():
			var a := lib.get_animation(clip)
			var roll := 0.0
			var most_x := 0.0
			var turned := 0.0
			var feet := {}
			var slid := 0.0
			const N := 24
			for f in N:
				var local := WorkMoves._base_pose(sk, a, a.length * f / N)
				for b: String in ["Hips", "Head"]:
					var i := sk.find_bone(b)
					var x := WorkMoves._global(sk, local, i)
					var e := (x.basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()).get_euler()
					roll += rad_to_deg(e.z) / N / 2.0
					most_x = maxf(most_x, absf(x.origin.x))
					if b == "Head":
						turned = maxf(turned, absf(rad_to_deg(e.y)))
				for s: String in ["Left", "Right"]:
					var at := WorkMoves._global(sk, local, sk.find_bone(s + "Foot")).origin
					slid = maxf(slid, at.distance_to(feet.get(s, at)))
					feet[s] = at if not feet.has(s) else feet[s]
			check(absf(roll) < 0.6, "%s %s: no lean to one side (%.1f degrees)" % [file, clip, roll])
			check(most_x < (0.035 if clip == "idle" else 0.075), "%s %s: does not sway (%.3f m)" % [file, clip, most_x])
			if clip == "idle":
				check(slid < 0.012, "%s: the feet stay where they stand (%.3f m)" % [file, slid])
				check(turned < 12.0, "%s: the head is held still (%.0f degrees)" % [file, turned])
		model.free()

## A carrier who stops keeps hold of the load; the held sack is a brown bag over the shoulder; whoever is
## spoken to turns round over a moment and goes on moving while the world stands still.
func test_loads_and_talk_look_natural() -> void:
	for move: String in WorkMoves.MOVES:
		if WorkMoves.is_walk(move):
			check(WorkMoves.move_of(move + WorkMoves.STILL).keys == WorkMoves.MOVES[move].keys, "%s: held the same standing" % move)
	var sack := WorkThings.mesh("sack").get_aabb()
	check(sack.size.x < 0.5 and sack.size.y < 0.75 and sack.size.z < 0.8, "a sack one body can carry %s" % sack.size)
	var p := Person.new()
	p.model_path = "res://assets/people/hero.glb"
	get_root().add_child(p)
	if p.skeleton() == null:
		p._ready()
	var by := Node3D.new()
	get_root().add_child(by)
	by.position = Vector3(0, 0, 5)
	Usable.face_for_talk(p, by)
	check(Usable.speaking.get_ref() == p, "the one spoken to is known")
	var page := TalkPage.new()
	get_root().add_child(page)
	page.visible = true
	page._process(0.016)
	check(p.process_mode == Node.PROCESS_MODE_ALWAYS and p.work == "talk", "they go on moving in a talk")
	page._let_go()
	check(p.process_mode == Node.PROCESS_MODE_INHERIT and p.work == "", "and are let go after it")
	Usable.speaking = null
	page.free()
	p.free()
	by.free()

## Marcus, 25 Dec: "arms and legs cut through the cloak". No limb is ever inside anyone's skirt or cloak,
## whatever they do, a cloak stays on the shoulders and behind, and nothing flies about: everyone's own
## clothes, walked, run, struck in, sat in and set down somewhere else.
func test_limbs_never_cut_through_clothes() -> void:
	Outfit.threads = false
	var files := Array(DirAccess.get_files_at("res://assets/people")).filter(func(f): return f.ends_with(".glb"))
	for ends: Array in [["man", 1.0], ["man", -1.0], ["woman", 1.0], ["woman", -1.0]]:      # (and the heaviest and leanest hero there can be)
		var d := Creator.plain(ends[0])
		for k: String in ["weight", "muscle", "belly", "hips", "shoulders", "bust"]:
			d.shape[k] = ends[1]
		files.append(d)
	for one: Variant in files:
		var f: String = one if one is String else "a hero of one's own, %s %.0f" % [one.body, one.shape.weight]
		var p := Person.new()
		if one is String:
			p.model_path = "res://assets/people/" + f
		else:
			p.look = one
		get_root().add_child(p)
		if not p.is_node_ready():
			p._ready()
		var sk := p.skeleton()
		check((p.outfit != null) == Outfit.wears(sk), "%s: loose clothes are cloth" % f)
		if p.outfit == null:
			p.free()
			continue
		for part: String in Outfit.PARTS:
			check(not sk.has_node(part) or not (sk.get_node(part) as Node3D).visible, "%s: the stiff %s is not drawn" % [f, part])
		var worst := 0.0
		var high := -INF
		var long := 0.0
		var o := p.outfit
		for move: Array in [["idle", 0.0], ["walk", 1.6], ["run", 5.0], ["attack_power", 1.0]]:
			var key := p._anim_key(move[0])
			if key == "":
				continue
			var a := p._player.get_animation(key)
			var at := 0.0
			for i in 26:
				at += 1.0 / 30.0
				_put_pose(sk, a, fmod(at, a.length))
				sk.force_update_all_bone_transforms()
				o._base = Transform3D(Basis(Vector3.UP, i * 0.03), Vector3(0, 0, float(move[1]) * at))
				o.step(sk, 1.0 / 30.0)
				if i % 3 > 0:
					continue
				worst = maxf(worst, _deepest(o))
				if o.cloak:
					var head: Vector3 = o._given.base * sk.get_bone_global_pose(sk.find_bone("Head")).origin
					for q: Vector3 in o.cloak.at:
						high = maxf(high, q.y - head.y)
				if o.skirt:
					for c in o.skirt.cols:
						var d := 0.0
						for r in o.skirt.rows - 1:
							d += o.skirt.at[r * o.skirt.cols + c].distance_to(o.skirt.at[(r + 1) * o.skirt.cols + c]) / o.skirt.down[r * o.skirt.cols + c] / (o.skirt.rows - 1)
						long = maxf(long, d)
		check(worst < 0.004, "%s: no limb inside the clothes (%.3f m)" % [f, worst])
		check(high < 0.12, "%s: the cloak never over the head (%.2f)" % [f, high])
		check(long < (1.35 if one is String else 1.4), "%s: a skirt is not drawn out (%.2f)" % [f, long])
		p.free()
	Outfit.threads = true

## How far the deepest point of these clothes is inside a limb with its sleeve.
func _deepest(o: Outfit) -> float:
	var g := o._given
	var deep := 0.0
	for l: Array in o.form.limbs:
		var a: Vector3 = g.ends[o._bones.find(l[0])]
		var b: Vector3 = g.ends[o._bones.find(l[1])]
		var arm: bool = not l[0].contains("Leg") and not l[0].contains("Foot")
		if l[0].ends_with("Arm") and not l[0].ends_with("ForeArm"):
			a = a.lerp(b, 0.3)
		for cloth: ClothSim in ([o.cloak] if arm else [o.skirt, o.cloak]):
			if cloth == null:
				continue
			for i in range(cloth.held * cloth.cols, cloth.at.size()):
				var q := cloth.at[i]
				var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				if t <= 0.0:      # (above the hip joint it lies on the hips, not on a limb)
					continue
				var give := 0.03 * smoothstep(0.85, 1.0, t)      # (the knee's own roundness, where the shin takes over)
				deep = maxf(deep, lerpf(l[2], l[3], t) * float(g.k) - give - q.distance_to(a.lerp(b, t)))
	return deep

## Alike but for the last digits of a number written out and read in again.
func _alike(a: Variant, b: Variant) -> bool:
	if a is Dictionary:
		return a.size() == b.size() and a.keys().all(func(k: Variant) -> bool: return b.has(k) and _alike(a[k], b[k]))
	if a is Array:
		return a.size() == b.size() and range(a.size()).all(func(i: int) -> bool: return _alike(a[i], b[i]))
	return is_equal_approx(a, b) if a is float or a is int else a == b

## Marcus, 25 Dec: "a character creation in the start of the game, with sliders to adjust everything".
## Every slider does something on both bodies, the hero as first shown is the one modelled, nothing from a
## spoilt save can break a hero, and what is chosen is there. Only grown men and women's skins are offered.
func test_making_a_hero() -> void:
	check(HeroShape.SLIDERS.size() > 60, "sliders for everything (%d)" % HeroShape.SLIDERS.size())
	var ids := {}
	for s: Array in HeroShape.SLIDERS:
		check(HeroShape.PAGES.has(s[0]) and not ids.has(s[1]), "%s stands on a page, once" % s[1])
		ids[s[1]] = true
	for body: String in HeroShape.BODIES:
		var of := HeroLook._file(body)
		for s: Array in HeroShape.sliders("", body) + HeroShape.SLIDERS.filter(func(x): return x[1] != "bust" or body == "woman"):
			for e: String in [s[5], s[6]]:
				check(of.head.ends.has(e) or of.parts.values().any(func(p: Dictionary) -> bool: return p.has(e)) or e == "age-", "%s: %s moves something" % [body, e])
		for e: String in HeroShape.ends(Creator.plain(body), HeroLook.now(body)):
			var w: float = HeroShape.ends(Creator.plain(body), HeroLook.now(body))[e]
			check(absf(w) < 0.03, "%s begins as modelled (%s %.2f)" % [body, e, w])
		for s: Array in HeroShape.SKINS[body]:
			check(not String(s[0]).begins_with("child") and HeroLook.skin_files(s[0]).all(func(f): return ResourceLoader.exists(f)), "the skin of %s is there" % s[0])
			check((HeroLook.skin_files(s[0])[0] as String).contains("_male_" if body == "man" else "_female_"), "%s is a %s's skin" % [s[0], body])
	for list: Array in [HeroShape.HAIR, HeroShape.BEARDS, range(1, HeroShape.BROWS + 1).map(func(n): return ["brow_%02d" % n])]:
		for o: Array in list:
			check(o[0] == "" or HeroLook._file("pieces").pieces.has(o[0]) and ResourceLoader.exists("res://assets/people/pieces/%s.glb" % o[0]), "%s is there" % o[0])
	for e: Array in HeroShape.EYES:
		check(PersonLook.shared(e[0] + "_eye") != null, "%s eyes" % e[1])
	# What a spoilt or strange save says is put right; a whole one comes back as it was.
	for bad: Dictionary in [{}, {"body": "troll"}, {"shape": 3}, {"shape": {"weight": 99.0}, "tone": -4, "hair": "wig", "clothes": {"tunic": "red"}}, {"body": "woman", "beard": "beard_long", "hair_colour": [1]}]:
		var d := HeroShape.sound(bad)
		check(HeroShape.BODIES.has(d.body) and absf(d.shape.weight) <= 1.0 and d.tone >= 0.0 and d.clothes.tunic.size() == 3 and d.hair_colour.size() == 3 and (d.body == "man" or d.beard == ""), "a hero can always be made of %s" % bad)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 40:
		var d := HeroShape.by_chance(["man", "woman"][i % 2], rng)
		var back := HeroShape.sound(JSON.parse_string(JSON.stringify(d)))
		check(_alike(back, HeroShape.sound(d)), "a hero is the same out of the save")
	# On the person themselves: points move and come back, hair goes with the head, the old hair is gone.
	for body: String in HeroShape.BODIES:
		var p := Person.new()
		p.look = Creator.plain(body)
		get_root().add_child(p)
		if not p.is_node_ready():
			p._ready()
		var skin := p.skeleton().find_children("Human_export", "MeshInstance3D", true, false)
		check(skin.size() == 1, "one body")
		var before: PackedVector3Array = skin[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var d := Creator.plain(body)
		d.shape.nose_long = 1.0
		d.shape.fat = 1.0
		d.hair = "hair_long"
		p.made.change(d)
		var after: PackedVector3Array = skin[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var most := 0.0
		for i in before.size():
			most = maxf(most, before[i].distance_to(after[i]))
		check(most > 0.004 and most < 0.05, "%s: a longer nose and a fuller face (%.3f m)" % [body, most])
		check(Person.hair_chains(p.skeleton()).size() >= 3 and p.sway != null and p.sway.locks.size() >= 3, "%s: long hair is loose" % body)
		var shown := p.skeleton().find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.visible and m.mesh.get_surface_count() > 0 and m.mesh.surface_get_material(0) and String(m.mesh.surface_get_material(0).resource_name).begins_with("hair_cards"))
		check(shown.size() == 1, "%s: one head of hair at a time (%d)" % [body, shown.size()])
		p.made.change(Creator.plain(body))
		after = skin[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		most = 0.0
		for i in before.size():
			most = maxf(most, before[i].distance_to(after[i]))
		check(most < 0.0005, "%s: and back as it was (%.4f)" % [body, most])
		d = Creator.plain(body)
		d.wears_cloak = false
		p.made.change(d)
		check(p.outfit.cloak == null and not p.outfit.form.has("cloak"), "%s: without a cloak" % body)
		p.free()
	check(FileAccess.get_file_as_string("res://world/save_keeper.gd").contains("\"look\": look"), "the hero is kept in the save")

## Long hair swings and never goes through the back; a grown woman's breast is soft, by a finger's breadth,
## and nobody else's is anything but part of the chest: no man's and above all no child's.
func test_hair_sways_and_bodies_are_soft() -> void:
	var soft := 0
	for f: String in DirAccess.get_files_at("res://assets/people"):
		if not f.ends_with(".glb"):
			continue
		var m := (load("res://assets/people/" + f) as PackedScene).instantiate()
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var spec_file := "res://tools/people/specs/%s.json" % f.get_basename()
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(spec_file)) if FileAccess.file_exists(spec_file) else {}
		var woman: bool = float(spec.get("gender", 1.0)) < 0.5 and float(spec.get("age", 0.0)) >= 0.45 and not f.begins_with("child")
		check((sk.find_bone("BustL") >= 0) == woman and (sk.find_bone("BustR") >= 0) == woman, "%s: soft or not" % f)
		soft += int(woman)
		m.free()
	check(soft >= 10 and Sway.MOST <= 0.02, "the grown women, and only a little")
	var p := Person.new()
	p.model_path = "res://assets/people/elf_2.glb"
	get_root().add_child(p)
	if not p.is_node_ready():
		p._ready()
	var s := p.sway
	check(s != null and s.locks.size() >= 3, "an Elf's long hair is loose")
	var a := p._player.get_animation(p._anim_key("run"))
	var least := INF
	var most := -INF
	for i in 120:
		_put_pose(p.skeleton(), a, fmod(i / 60.0, a.length))
		p.skeleton().force_update_all_bone_transforms()
		var turn := smoothstep(60.0, 100.0, i) * 2.0
		s.step(p.skeleton(), Transform3D(Basis(Vector3.UP, turn), Vector3(0, 0, i * 5.0 / 60.0)), 1.0 / 60.0)
		for l: Array in s.locks:
			var tip: Vector3 = l[2][l[2].size() - 1]
			var back: float = (tip - l[2][0]).dot(Basis(Vector3.UP, turn) * Vector3.BACK)
			least = minf(least, back)
			most = maxf(most, back)
		for b: Array in s.bust:
			check(b[1].length() <= Sway.MOST * 1.001, "never far")
	check(most - least > 0.04 and most - least < 0.7, "her hair swings (%.2f m)" % (most - least))
	p.free()
	# Long loose hair and a cloak: the cloak has no hood to come through, and blown back it stays under the hair.
	Outfit.threads = false
	for body: String in HeroShape.BODIES:
		for hair: String in ["hair_long", "hair_braid", "hair_tail"]:
			var d := Creator.plain(body)
			d.hair = hair
			p = Person.new()
			p.look = d
			get_root().add_child(p)
			if not p.is_node_ready():
				p._ready()
			check(p.outfit._skins.hood.is_empty() == (hair == "hair_long"), "%s, %s: a hood or not" % [body, hair])
			if hair != "hair_long":
				p.free()
				continue
			a = p._player.get_animation(p._anim_key("run"))
			var under := -INF
			for i in 90:
				_put_pose(p.skeleton(), a, fmod(i / 30.0, a.length))
				p.skeleton().force_update_all_bone_transforms()
				var base := Transform3D(Basis(Vector3.UP, smoothstep(40.0, 60.0, i) * 2.0), Vector3(0, 0, i * 5.0 / 30.0))
				p.outfit._base = base
				p.outfit.step(p.skeleton(), 1.0 / 30.0)
				p.sway.step(p.skeleton(), base, 1.0 / 30.0)
				for l: Array in p.sway.locks:
					for at: Vector3 in l[2].slice(1):
						var mine: Vector3 = base.basis.inverse() * at
						for q: Vector3 in p.outfit.cloak_drawn:
							if Vector2(q.x - mine.x, q.y - mine.y).length() < 0.05:
								under = maxf(under, mine.z - q.z)
			check(under < 0.0, "%s: the cloak never comes through long hair (%.3f m)" % [body, under])
			p.free()
	Outfit.threads = true

## Marcus, 25 Dec: small paths to every house and farm, and the plots behind the houses filled with what
## they would have.
## A crowd is drawn cheaply: across a street a person is a handful of parts, near to all of them.
func test_far_people_are_cheap() -> void:
	for f in DirAccess.get_files_at("res://assets/people"):
		if not f.ends_with(".glb"):
			continue
		var path := "res://assets/people/" + f
		var model := (load(path) as PackedScene).instantiate()
		var near := 0
		var far := 0
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var size := m.mesh.get_aabb().size
			var kind := Person.part_kind(m.mesh.surface_get_material(0).resource_name, maxf(size.x, maxf(size.y, size.z)))
			near += 1
			far += 1 if kind == "" else 0
			if m.name.begins_with("Mesh") or m.name.begins_with("Cloak"):
				check(kind == "", "%s: %s is seen from afar" % [path.get_file(), m.name])
		check(far >= 4 and far <= 14 and far < near * 0.65, "%s: %d of %d parts far off" % [path.get_file(), far, near])
		model.free()

## Marcus chose sounds for fighting and movement: every kind has its recordings, steps answer to the
## ground, and each blow is heard once.
func test_the_sounds() -> void:
	for kind: String in Hearing.KINDS:
		for i in int(Hearing.KINDS[kind][0]):
			check(ResourceLoader.exists(Hearing.file(kind, i)), "%s %d is there" % [kind, i])
		check(not ResourceLoader.exists(Hearing.file(kind, int(Hearing.KINDS[kind][0]))), "every %s is used" % kind)
	for kind: String in Hearing.LOOPS:
		check(Sounds.loop(kind).get_length() > 5.0, "%s goes on" % kind)
	check(Hearing.ground(Color(0, 0, 0), 0.0, false, false) == "step_grass", "grass")
	check(Hearing.ground(Color(0.9, 0, 0), 0.0, false, false) == "step_hard", "the Road is hard")
	check(Hearing.ground(Color(0, 0, 0), 0.0, true, false) == "step_hard", "a trodden path is hard")
	check(Hearing.ground(Color(0, 0, 0.9), 0.0, false, false) == "step_leaves", "leaves in the wood")
	check(Hearing.ground(Color(0.9, 0, 0), 0.2, true, false) == "step_water", "water over all")
	check(Hearing.step("step_wood", true) == "step_bare" and Hearing.step("step_grass", true) == "step_grass", "a hobbit's bare feet are soft on boards")
	check(Hearing.step_loudness(1.0, true) < Hearing.step_loudness(1.4, false) and Hearing.step_loudness(1.4, false) < Hearing.step_loudness(6.0, false), "a creeping foot is quiet, a running one loud")
	check(PathMap.on_path(PlotPlan.of("bree").paths[0].pts[0]) and not PathMap.on_path(Vector2(-3000, 900)), "paths are found underfoot")
	for hour in 24:
		for month in range(1, 13):
			for c: Array in Hearing.callers(hour, month, 0.5, false):
				check(Hearing.KINDS.has(c[0]) and (c[0] == "owl") == (hour < 5.0 or hour > 20.5), "%s at %d" % [c[0], hour])
	for move: String in Hearing.WORK_BLOWS:
		var n := 0
		for i in 30:
			n += int(Hearing.struck(move, i / 30.0, (i + 1) / 30.0))
		check(n == 1 and WorkMoves.MOVES.has(move), "%s is heard once a stroke (%d)" % [move, n])
	check(Hearing.blow({"timed": true, "blocked": true}) == "clash" and Hearing.blow({"hit": true}) == "hit_body" and Hearing.blow({}) == "", "blows")
	for bus: String in Sounds.BUSES:
		Sounds.make_buses()
		check(AudioServer.get_bus_index(bus) >= 0, "bus " + bus)

## Nothing drawn claims to fill the whole land: the sun's shadow maps take in all that the seen boxes
## cover, so one box as wide as the map cost Bree 700 draws.
func test_no_box_as_wide_as_the_land() -> void:
	var hm := heights()
	var birds := Birds.new()
	get_root().add_child(birds)
	birds.set_process(false)
	birds.setup(hm, null, null)
	for i in 40:
		birds.step(0.2, Vector2(100.0, 60.0), 11.0, 5)
	var seen := 0
	for mi: Node in birds.get_children():
		if mi is MultiMeshInstance3D and mi.visible:
			seen += 1
			var box: Vector3 = mi.custom_aabb.size
			check(maxf(box.x, box.z) > 1.0 and maxf(box.x, box.z) < 1500.0, "%s fills %s" % [mi.name, box])
	check(seen > 0, "birds are up")
	birds.free()
	for f in ["world/grass_field.gd", "world/birds.gd"]:
		check(not FileAccess.get_file_as_string("res://" + f).contains("20000"), f)

func test_plots_are_filled_and_paths_lead_home() -> void:
	var hm := heights()
	for id: String in DayPlan.places():
		var o := PlotPlan.of(id)
		var t := DayPlan.town(id, hm)
		if id == "rivendell":
			continue
		# Every door has its path, unless it stands on the lane itself.
		var ends: Array = []
		for p: Dictionary in o.paths:
			for q: Vector2 in p.pts:
				ends.append(q)
		var lost: Array = []
		for h: Dictionary in t.homes:
			var at := DayPlan._off(h.door, h.facing, 0.0, 0.7)
			if not ends.any(func(q): return q.distance_squared_to(at) < 6.0) and not t.ways.any(func(w): return float(WorldLayout.line_closest(w.pts, at)[0]) < float(w.half) + 1.5):
				lost.append(h.door)
		check(lost.size() <= t.homes.size() * 0.04, "%s: a path to every door (%d of %d without) %s" % [id, lost.size(), t.homes.size(), lost.slice(0, 3)])
		var walled := 0
		var steps := 0
		for p: Dictionary in o.paths:
			for q: Vector2 in p.pts.slice(1, -1):
				steps += 1
				if t.blocks.any(func(b): return b.pos.distance_squared_to(q) < 900.0 and TownPlan._near_box(b, q) <= 0.0):
					walled += 1
		check(walled <= 1 + steps * 0.002, "%s: no path runs through a wall (%d of %d)" % [id, walled, steps])
		# Every plot has something in it, and most have a good deal.
		var plots := PlotPlan.plots_of(id, hm)
		var bare := 0
		for p: Dictionary in plots:
			var in_it := func(q: Vector2) -> bool: return TownPlan._near_box(p, q) <= 0.0
			var n: int = o.things.filter(func(k): return in_it.call(k.pos)).size() + (t.beds + t.trees).filter(func(k): return in_it.call(k.pos)).size() + o.beasts.filter(func(k): return in_it.call(k.pos)).size()
			bare += 1 if n < (4 if p.size.x * p.size.y > 260.0 else 2) else 0
		check(bare <= plots.size() * 0.04 + 1, "%s: the plots are lived in (%d of %d bare)" % [id, bare, plots.size()])
		for b: Dictionary in o.beds:
			check(Crops.APART.has(b.crop) or b.crop == "bare", "%s grows" % b.crop)
	for kind: String in PlotPlan.SIZES:
		check(kind in WorkThings.STANDING, "a %s has a shape" % kind)
	# What is painted is where the paths are.
	var tiles := PathMap.paint([{"pts": PackedVector2Array([Vector2(3.0, 5.0), Vector2(90.0, 5.0)]), "half": 0.4}])
	check(tiles.size() >= 2, "a path over two squares is painted in both")
	var index := (load(PathMap.INDEX) as Texture2D).get_image()
	var at_home: Vector2 = PlotPlan.of("bree").paths[0].pts[0]
	check(index.get_pixelv(Vector2i(((at_home - WorldLayout.MIN) / PathMap.TILE).floor())).r > 0.0, "Bree's paths are painted")

## Marcus, 24 Dec: towns must not seem empty, and their folk have days of their own and are seen
## doing different things. In every town: enough people, up by morning, at many different kinds of
## work, home at night, none through a wall or on top of another.
func test_a_day_in_every_town() -> void:
	var hm := heights()
	var least := {"bree": 75, "archet": 25, "staddle": 28, "combe": 24, "hobbiton": 50, "bywater": 32, "michel_delving": 60, "bucklebury": 45, "rivendell": 18}
	for id: String in DayPlan.TOWNS:
		var days := DayPlan.load_days(id)
		check(not days.is_empty(), "%s has its days baked (tools/bake_days.gd)" % id)
		if days.is_empty():
			continue
		var folk: Array = days.folk
		check(folk.size() >= int(least.get(id, 20)), "%s: people enough (%d)" % [id, folk.size()])
		var t := DayPlan.town(id, hm)
		var planned := 0
		for trade: String in t.trades:
			planned += int(t.trades[trade])
		check(folk.size() >= planned * 0.85, "%s: hardly anyone is without a way to their work (%d of %d)" % [id, folk.size(), planned])
		if t.trades.has("passer"):      # (Marcus, 25 Dec: the streets are walked, not only the yards)
			var street: PackedVector2Array = DayPlan.main_street(t).pts
			var passing: Array = folk.filter(func(f): return f.trade == "passer")
			check(passing.size() >= int(t.trades.passer) - 1, "%s: people pass along the main street (%d)" % [id, passing.size()])
			for f: Dictionary in passing:
				var walked := 0.0
				var on := 0.0
				for q: Dictionary in f.slots[DayPlan.slot_at(f, 11.0)].stops:
					for k in range(1, q.way.size()):
						var step: float = q.way[k].distance_to(q.way[k - 1])
						walked += step
						if float(WorldLayout.line_closest(street, (q.way[k] + q.way[k - 1]) * 0.5)[0]) < 8.0:
							on += step
				check(walked > 60.0 and on > walked * 0.5, "%s: a passer walks the main street (%d of %d m)" % [id, int(on), int(walked)])
		var in_way: Array = days.things.filter(func(q): return t.ways.any(func(w): return float(WorldLayout.line_closest(w.pts, q.pos)[0]) < float(w.half) - 0.4))
		check(in_way.is_empty(), "%s: nothing is left standing in a street %s" % [id, in_way.map(func(q): return [q.kind, q.pos])])
		if not t.inn.is_empty():
			check(days.things.any(func(q): return q.kind == "table" and q.pos.distance_to(t.inn.door) < 24.0), "%s: a table before the inn" % id)
		var solid: Array = t.blocks
		var at_ten := {}
		var night := 0
		var noon := 0
		for f: Dictionary in folk:
			for i in range(1, f.slots.size()):
				check(f.slots[i].from > f.slots[i - 1].from, "%s: the day goes forward" % id)
			var home := false
			var spots: Array = []
			for s: Dictionary in f.slots:
				check(s.enter.all(func(w): return not w.is_empty()), "%s: the %s can get to each part of the day" % [id, f.trade])
				for q: Dictionary in s.stops:
					check(q.do == "inside" or q.do == "" and f.trade == "child" or WorkMoves.has(q.do), "%s is a known move" % q.do)
					check(q.by == "" or WorkMoves.is_walk(q.by), "%s is a way to walk" % q.by)
					check(not q.way.is_empty(), "%s: the %s's walks are laid" % [id, f.trade])
					if q.do == "inside":
						home = home or t.homes.any(func(h): return h.door.distance_to(q.pos) < 1.0)
					else:
						spots.append(q.pos)
						for p: Vector2 in q.way:
							if p != q.pos:
								spots.append(p)
			check(home, "%s: the %s has a home in the town as it stands (else bake the days again)" % [id, f.trade])
			var inside_walls := 0
			for p: Vector2 in spots:
				for b: Dictionary in solid:
					if b.pos.distance_squared_to(p) < 900.0 and TownPlan._near_box(b, p) < 0.05 and not f.slots.any(func(s): return s.stops.any(func(q): return q.do == "inside" and q.pos.distance_to(p) < 0.1)):
						inside_walls += 1
			check(inside_walls == 0, "%s: the %s walks through no wall (%d points)" % [id, f.trade, inside_walls])
			night += int(DayPlan.is_out(f.slots[DayPlan.slot_at(f, 3.0)]))
			noon += int(DayPlan.is_out(f.slots[DayPlan.slot_at(f, 12.7)]))
			for q: Dictionary in f.slots[DayPlan.slot_at(f, 10.0)].stops:
				at_ten[q.do] = true
		check(night <= 2, "%s sleeps at three in the morning (%d about)" % [id, night])
		check(noon > folk.size() * 0.55, "%s is out at noon (%d of %d)" % [id, noon, folk.size()])
		check(at_ten.size() >= 9, "%s: many kinds of work at ten (%s)" % [id, at_ten.keys()])
		for hour: float in [10.0, 12.8, 19.0]:      # no two in one place
			var at: Array = []
			var twice := []
			for f: Dictionary in folk:
				var stops: Array = f.slots[DayPlan.slot_at(f, hour)].stops
				if stops.size() == 1 and stops[0].do != "inside" or stops[-1].pos == stops[0].pos and stops.size() > 1:
					for q: Array in at:
						if q[0].distance_to(stops[0].pos) < 0.45:
							twice.append("%s %s and %s %s" % [f.trade, stops[0].do, q[1], q[2]])
					at.append([stops[0].pos, f.trade, stops[0].do])
			check(twice.is_empty(), "%s at %.1f: no two people in one place %s" % [id, hour, twice])

## The farms, barns and huts between the towns and the hamlets without a plan (core/farm_plan.gd):
## off the roads and out of the water, touching nothing, on level ground, joined to a road by a track.
func test_farms_between_the_towns() -> void:
	var hm := heights()
	var others := TownPlan.buildings(hm)
	for id: String in VillagePlan.VILLAGES:
		others += VillagePlan.houses(hm, id) + VillagePlan.works(id)
	var before: Array = []
	var roads: Array = [WorldLayout.road_path()] + VillagePlan.ways().map(func(w): return w.pts)
	check(FarmPlan.places().filter(func(p): return p.kind == "farm").size() >= 10, "ten farms and more")
	for id: String in ["stock", "frogmorton", "tuckborough"]:      # (these come from the Road: seen to below)
		roads += FarmPlan.place(id).ways.filter(func(w): return w.kind == "lane").map(func(w): return w.pts)
	for id: String in ["stock", "tuckborough"]:
		check(FarmPlan.place(id).ways.any(func(w): return WorldLayout.road_distance(w.pts[0]) < 6.0), "%s's lane comes from the Road" % id)
	check(FarmPlan.LONE.all(func(l): return l[1] in ["farm", "hay_barn", "shepherd", "charcoal", "inn", "lodge"]), "only such places stand alone as Marcus's plans allow")
	for p: Dictionary in FarmPlan.places():
		var id: String = p.id
		var all: Array = p.houses + p.works
		for i in all.size():
			var h: Dictionary = all[i]
			var what := "%s: the %s at %s" % [id, h.kind, h.pos]
			for c: Vector2 in TownPlan.corners(h):
				check(WorldLayout.road_distance(c) > WorldLayout.ROAD_WIDTH * 0.5 + 0.5, "%s is off the Road (%.1f)" % [what, WorldLayout.road_distance(c)])
				check(VillagePlan.way_distance(c, 6.0) > 0.2, "%s is off the lanes" % what)
				for w: Dictionary in p.ways:
					check(float(WorldLayout.line_closest(w.pts, c)[0]) > float(w.half), "%s is off its own track" % what)
				check(WorldLayout.water_closest(c).x > 4.0, "%s is out of the water" % what)
			check(not TownPlan.touches(h, all.slice(0, i) + before + others.filter(func(o): return o.pos.distance_squared_to(h.pos) < 2500.0), 0.0), "%s touches no other" % what)
			check(TownPlan._slope_under(hm, h) <= 1.0, "%s stands level (%.1f)" % [what, TownPlan._slope_under(hm, h)])
			check(Scatter.is_kept_clear(h.pos), "%s: no wild tree grows in it" % what)
		before += all
		# From a road to the yard on foot.
		var joined: Array = []
		var left: Array = p.ways.duplicate()
		for turn in 6:
			for w: Dictionary in left.duplicate():
				if (roads + joined).any(func(r): return minf(WorldLayout.line_closest(r, w.pts[0])[0], WorldLayout.line_closest(r, w.pts[-1])[0]) < 6.0):
					joined.append(w.pts)
					left.erase(w)
		check(left.is_empty(), "%s: every track leads to a road (%d do not)" % [id, left.size()])
		for h: Dictionary in p.houses:
			var step := TownPlan.door_point(h) + Vector2(sin(h.facing), cos(h.facing)) * 1.2
			check(not p.fences.any(func(f): return Geometry2D.get_closest_point_to_segment(step, f[0], f[1]).distance_to(step) < 0.7), "%s: no wall across the door at %s" % [id, h.pos])
		for f: Array in p.fences:
			for q: Vector2 in [f[0], f[1], (f[0] + f[1]) * 0.5]:
				check(WorldLayout.road_distance(q) > WorldLayout.ROAD_WIDTH * 0.5, "%s: the wall at %s is off the Road" % [id, q])
				check(not all.any(func(h): return TownPlan._near_box(h, q) < 0.2), "%s: the wall at %s runs through no building" % [id, q])
		for s: Array in FarmPlan.story_spots(id):
			check(not p.works.any(func(h): return TownPlan._near_box(h, s[0]) < float(s[1])) and not p.trees.any(func(t): return t.pos.distance_to(s[0]) < float(s[1])), "%s: the tale's ground at %s is open" % [id, s[0]])
	# Buckland's gate: the Hay runs from its corner to the river, and only the lane goes through.
	check(absf(FarmPlan.HAY_NORTH_X.y - WorldLayout.high_hay_x(WorldLayout.BUCKLAND_Z.x)) < 3.0, "the Hay's two sides meet")
	check(WorldLayout.brandywine_distance(Vector2(FarmPlan.HAY_NORTH_X.x, FarmPlan.HAY_NORTH_Z)) < WorldLayout.BRANDYWINE_WIDTH * 0.5 + 1.0, "it ends in the river")
	for b: Dictionary in FarmPlan.hay_boxes():
		for w: Dictionary in VillagePlan.ways() + FarmPlan.ways():
			for i in w.pts.size() - 1:
				for k in 4:
					check(TownPlan._near_box(b, (w.pts[i] as Vector2).lerp(w.pts[i + 1], k / 4.0)) > float(w.half) - 0.6, "no way runs into the Hay at %s" % w.pts[i])
		for h: Dictionary in others + before:
			check(TownPlan._near_box(b, h.pos) > 6.0, "no building stands in the Hay")
	check(VillagePlan.way_distance(FarmPlan.HAY_NORTH_GATE, 8.0) <= 0.0, "the lane goes through the gate")
	check(FarmPlan.bridge_inn_up(0), "the Bridge Inn stands when the tale opens")

## Hens, dogs and cats by the houses, sheep and cows in the pastures: on free ground, not in a wall or
## a way, and not so many that they weigh.
func test_animals_of_the_towns() -> void:
	var hm := heights()
	var kinds_all := {}
	for id: String in DayPlan.places():
		var days := DayPlan.load_days(id)
		var beasts: Array = days.get("animals", [])
		var t := DayPlan.town(id, hm)
		if id == "rivendell":
			check(beasts.is_empty(), "no farm beasts in the hidden valley")
			continue
		var kinds := {}
		var wrong: Array = []
		for a: Dictionary in beasts:
			kinds[a.kind] = int(kinds.get(a.kind, 0)) + 1
			check(FarmAnimal.KINDS.has(a.kind), "%s is a beast we have" % a.kind)
			if t.blocks.any(func(b): return b.pos.distance_squared_to(a.pos) < 900.0 and TownPlan._near_box(b, a.pos) < 0.3):
				wrong.append(a)
			elif t.ways.any(func(w): return float(WorldLayout.line_closest(w.pts, a.pos)[0]) < float(w.half) - 0.4):      # (the ground is known to the metre)
				wrong.append(a)
			var crowd := beasts.filter(func(o): return o.pos.distance_squared_to(a.pos) < 2500.0).size()
			check(crowd <= 36, "%s: not too many beasts in one place (%d)" % [id, crowd])
		check(wrong.is_empty(), "%s: no beast in a wall or on a street %s" % [id, wrong])
		kinds_all.merge(kinds)
		if not t.pastures.is_empty():
			check(kinds.has("sheep") or kinds.has("cow"), "%s: beasts in the pasture" % id)
		if t.homes.size() > 8:
			check(kinds.has("hen") and kinds.has("dog"), "%s has hens and a dog (%s)" % [id, kinds])
	for kind: String in ["hen", "dog", "cat", "sheep", "cow", "pig", "goat", "donkey", "duck", "crow", "robin", "hedgehog"]:
		check(kinds_all.has(kind), "there is a %s somewhere (%s)" % [kind, kinds_all.keys()])
	var budget := {"hen": 3500, "cat": 8000, "dog": 9500, "sheep": 6000, "cow": 7000, "pig": 4500, "goat": 6500, "donkey": 6500, "duck": 3000, "swan": 3500, "crow": 3000, "robin": 2000, "hedgehog": 3000}
	for kind: String in FarmAnimal.KINDS:
		var one := FarmAnimal.new()
		get_root().add_child(one)
		one.setup(kind, 5)
		var n := 0
		for m: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				n += m.mesh.surface_get_array_index_len(s) / 3
		check(n > 500 and n <= int(budget[kind]), "a %s is light to draw (%d triangles)" % [kind, n])
		one.free()

## What stands about by the houses: things we have a shape for, out of doorways and beds, and lamps by
## the inn and along the streets that burn from dusk until near midnight.
func test_yards_and_lamps() -> void:
	var hm := heights()
	for id: String in DayPlan.places():
		var things: Array = DayPlan.load_days(id).get("things", [])
		var yard: Array = things.filter(func(q): return q.kind in WorkThings.HOUSEHOLD)
		if id == "rivendell":
			check(yard.is_empty(), "no farm gear in the hidden valley")
			continue
		var t := DayPlan.town(id, hm)
		check(things.all(func(q): return q.kind in WorkThings.STANDING), "%s: all that is set out has a shape" % id)
		if id.begins_with("hut_") or id == "hay_gate":      # (a hut on a slope has no room for much)
			continue
		check(yard.size() >= t.homes.size() * 0.8, "%s: the yards are lived in (%d things, %d homes)" % [id, yard.size(), t.homes.size()])
		var in_door: Array = yard.filter(func(q): return t.homes.any(func(h): return DayPlan._off(h.door, h.facing, 0.0, 0.8).distance_to(q.pos) < 0.8))
		check(in_door.is_empty(), "%s: no doorway is blocked %s" % [id, in_door])
		var in_wall: Array = yard.filter(func(q): return t.blocks.any(func(b): return b.pos.distance_squared_to(q.pos) < 900.0 and TownPlan._near_box(b, q.pos) < 0.1))
		check(in_wall.is_empty(), "%s: nothing stands in a wall %s" % [id, in_wall])
		check(yard.any(func(q): return q.kind == "lamp_post") or t.homes.is_empty(), "%s has a lamp" % id)
	for kind: String in WorkThings.HOUSEHOLD:
		var m := WorkThings.mesh(kind)
		check(m.get_faces().size() / 3 < 12500, "a %s is light to draw (%d)" % [kind, m.get_faces().size() / 3])
		check(m.get_aabb().position.y > (-0.3 if kind in ["hay", "compost"] else -0.05), "a %s stands on the ground" % kind)
	check(WorkThings.lamps_lit(19.0) and WorkThings.lamps_lit(6.0) and not WorkThings.lamps_lit(12.0) and not WorkThings.lamps_lit(2.0), "the lamps burn at dusk and dawn")

## The children: some in every town, never one alone, home before dark, on free ground, and they speak
## as children. No child is ever a foe or can be fought.
func test_the_children_play() -> void:
	for id: String in ["bree", "archet", "staddle", "combe", "hobbiton", "bywater", "michel_delving", "bucklebury"]:
		var kids: Array = DayPlan.load_days(id).folk.filter(func(f): return f.trade == "child")
		check(kids.size() >= 2 and kids.size() <= 14, "%s has its children (%d)" % [id, kids.size()])
		for k: Dictionary in kids:
			for hour: float in [2.0, 7.0, 18.2, 21.0]:
				check(not DayPlan.is_out(k.slots[DayPlan.slot_at(k, hour)]), "%s: no child is out at %.1f" % [id, hour])
			check(String(k.who.model).contains("child_"), "a child has a child's body")
			var at: Vector2 = k.slots[DayPlan.slot_at(k, 10.0)].stops[0].pos
			check(kids.any(func(o): return o != k and o.slots[DayPlan.slot_at(o, 10.0)].stops[0].pos.distance_to(at) < DayPlan.PLAY_ROOM * 2.5), "%s: no child plays alone" % id)
	for i in 9:
		var talk := TalkBook.for_person(i, "shire" if i % 2 == 0 else "man", i % 3 == 0, "child")
		check(not talk.topics.has("trade") and not talk.topics.has("work") and talk.start.all(func(q): return talk.topics.has(q)), "a child talks of a child's things")
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(TownLife.CHILDREN))
	check(list.size() == 4 and list.all(func(c): return float(c.tall) * float(c.scale) < 1.4), "four children, none as tall as the grown")

## The birds in the sky: each in its place, hours and season; never under the ground, never faster than
## a bird, and a flock never on one spot.
func test_the_birds_of_the_land() -> void:
	var hm := heights()
	var ground := func(p: Vector2) -> float: return hm.height(p.x, p.y)
	check(not BirdLife.flies("swallow", 12.0, 12) and BirdLife.flies("swallow", 12.0, 6), "the swallows are gone in winter")
	check(BirdLife.flies("goose", 12.0, 10) and not BirdLife.flies("goose", 12.0, 6), "the geese come in autumn")
	check(BirdLife.flies("owl", 23.0, 10) and not BirdLife.flies("owl", 12.0, 10), "owls fly by night")
	for hour: float in [0.0, 3.0]:
		check(BirdLife.over(WorldLayout.BREE, hour, 10).keys().all(func(k): return k == "owl"), "at night there are only owls")
	check(BirdLife.over(WorldLayout.BREE, 11.0, 10).size() >= 4, "many kinds over Bree by day")
	check(not BirdLife.over(WorldLayout.BREE, 11.0, 10).has("eagle"), "no eagle over the town")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for kind: String in BirdLife.KINDS:
		for place: Vector2 in [WorldLayout.BREE, WorldLayout.HOBBITON, WorldLayout.BYWATER, Vector2(2600, 0)]:
			var f := BirdLife.make_flight(kind, place, rng, ground, place)
			if f.mode == "away":
				f = BirdLife.put_up(kind, Vector3(place.x, ground.call(place), place.y), 3, place + Vector2(3, 0), rng)
			var low := INF
			var fast := 0.0
			for i in mini(f.n, 6):
				var was := BirdLife.place(f, i, 0.0)
				for k in 80:
					var t := (k + 1) * minf(float(f.life), 60.0) / 80.0
					var p := BirdLife.place(f, i, t)
					low = minf(low, p.y - ground.call(Vector2(p.x, p.z)))
					fast = maxf(fast, BirdLife.place(f, i, t + 0.1).distance_to(p) / 0.1)
					was = p
			check(low > (1.0 if f.mode != "away" else -6.0), "the %s keeps above the land (%.1f m)" % [kind, low])
			check(fast < 34.0, "the %s flies no faster than a bird (%.0f m/s)" % [kind, fast])
	for kind: String in BirdLife.KINDS:
		var m := BirdMesh.of(kind)
		check(m.get_faces().size() / 3 < 400, "a flying %s is light to draw (%d)" % [kind, m.get_faces().size() / 3])

## In the world: the sky fills round the hero, birds on the ground fly up when he comes near, ducks sit
## on the water, and all is cleared away behind him.
func test_birds_fly_up_and_settle() -> void:
	var birds := Birds.new()
	get_root().add_child(birds)
	birds.set_process(false)
	birds.setup(heights(), null, null)
	var kinds := {}
	var water := 0
	for z in 220:
		for x in 220:
			var s := BirdLife.settled_in(Vector2i(x * 2, z))
			if s.is_empty():
				continue
			kinds[s.kind] = int(kinds.get(s.kind, 0)) + 1
			var swims: bool = s.kind in ["duck", "swan"]
			water += int(swims)
			check(BirdLife.is_water(s.pos) == swims, "the %s at %s is in its element" % [s.kind, s.pos])
	check(kinds.size() == 4, "crows, robins, ducks and swans (%s)" % kinds)
	# Walk up to a crow in the open.
	var c := Vector2i.ZERO
	for i in 400:
		c = Vector2i(((WorldLayout.BREE - WorldLayout.MIN) / BirdLife.GRID).floor()) + Vector2i(12 + i % 20, 14 + i / 20)
		var s := BirdLife.settled_in(c)
		if not s.is_empty() and s.kind == "crow":
			break
	var at: Vector2 = BirdLife.settled_in(c).pos
	birds.step(0.1, at + Vector2(40, 0), 11.0, 10)
	check(birds.flights.size() >= 2, "there are birds in the sky (%d)" % birds.flights.size())
	check(birds.settled.has(c), "the crows are on the ground")
	birds.step(0.1, at + Vector2(4, 0), 11.0, 10)
	check(not birds.settled.has(c) and birds.flights.any(func(f): return f.mode == "away" and f.kind == "crow"), "they fly up when you come")
	for k in 60:
		birds.step(0.5, at + Vector2(4, 0), 11.0, 10)
	check(not birds.settled.has(c), "and do not come straight back")
	check(birds.settled.size() < 26 and birds.flights.size() < 14, "never too many at once")
	birds.step(0.1, at + Vector2(3000, 0), 23.0, 10)
	check(not birds.settled.values().any(func(s): return s.pos.distance_to(at) < 200.0), "those left behind are cleared")
	check(birds.flights.all(func(f): return f.kind == "owl"), "at night only the owl is about")
	birds.free()

## The smaller beasts of the wilds: each in its own country and at its own hours, never in a town, on the
## road or in the water; what is hunted gives something, and what it gives has a name and cooks.
func test_the_small_beasts() -> void:
	var kinds := {}
	var bad: Array = []
	var n := Vector2i(((WorldLayout.MAX - WorldLayout.MIN) / Quarry.SMALL_GRID).floor())
	var all := 0
	for z in range(0, n.y):
		for x in range(z % 3, n.x, 3):
			var h := Quarry.small_in(Vector2i(x, z))
			all += 1
			if h.is_empty():
				continue
			kinds[h.kind] = int(kinds.get(h.kind, 0)) + 1
			if WorldLayout.is_inside_town(h.pos) or VillagePlan.near_village(h.pos) or Quarry.is_wet(h.pos) or WorldLayout.road_distance(h.pos) < 10.0:
				bad.append(h)
			if h.kind in ["squirrel", "badger"]:
				check(WorldLayout.forest_density(h.pos, 0.5) > 0.3, "the %s lives in the woods" % h.kind)
			elif h.kind == "otter":
				check(Quarry.is_wet(h.pos, 26.0) or WorldLayout.marsh(h.pos) > 0.2, "the otter lives by the water")
	check(bad.is_empty(), "none in a town, on the road or in the water %s" % [bad.slice(0, 5)])
	var small: Array = Quarry.KINDS.keys().filter(func(k): return Quarry.KINDS[k].has("look"))
	for kind: String in small:
		check(int(kinds.get(kind, 0)) >= 3, "there are %ss in the land (%d)" % [kind, kinds.get(kind, 0)])
		var one := CreatureModel.new()
		get_root().add_child(one)
		var rng := RandomNumberGenerator.new()
		one.setup(kind, rng)
		var tris := 0
		for m: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				tris += m.mesh.surface_get_array_index_len(s) / 3
		check(tris > 500 and tris <= 7500, "a %s is light to draw (%d)" % [kind, tris])
		check(one.can_walk(), "a %s can walk" % kind)
		one.free()
	check(kinds.values().reduce(func(a, b): return a + b, 0) < all * 0.75, "the wilds are not a farmyard")
	check(Quarry.is_out("badger", 23.0) and not Quarry.is_out("badger", 12.0) and Quarry.is_out("hare", 7.0), "each has its hours")
	for kind: String in Quarry.KINDS:
		for item: String in Quarry.KINDS[kind].gives:
			check(Quarry.ITEM_NAMES.has(item), "%s has a name" % item)
	check(not Quarry.is_hunted("hedgehog") and not Quarry.is_hunted("squirrel") and Quarry.is_hunted("hare"), "no one hunts hedgehogs")
	var bag := {"coney": 2, "goat_meat": 1}
	check(Quarry.cook(bag) == {"stewed_coney": 2, "roast_goat": 1}, "coneys and goat cook at a hearth")

## The same day lived through (TownLife): nobody jumps from place to place, everyone keeps to the
## plan, a body is made only for those near, and a night slept away puts all where they should be.
func test_the_day_is_lived() -> void:
	var hero := Node3D.new()
	get_root().add_child(hero)
	hero.position = Vector3(0, 0, 9000)
	var life := TownLife.new()
	get_root().add_child(life)
	life.set_physics_process(false)
	life.setup(heights(), hero, ["archet"])
	var was: Array = []
	var jumps := 0
	var dt := 0.1
	life.hour = 5.0
	var seen := {}
	while life.hour < 23.6:
		life.step(dt)
		for i in life.folk.size():
			var one: Dictionary = life.folk[i]
			if was.size() == life.folk.size() and was[i].distance_to(one.pos) > life._pace(one) * dt * TownLife.FAR_TICKS + 1.2:
				jumps += 1
			seen[one.slots[one.slot].stops[one.stop].do] = true
		was = life.folk.map(func(o): return o.pos)
		life.hour += dt / 75.0
	check(jumps == 0, "nobody jumps (%d)" % jumps)
	check(seen.size() >= 10, "many things are done in a day (%s)" % [seen.keys()])
	check(life.folk.all(func(o): return o.body == null), "no one far from the hero has a body")
	check(life.out_now().size() <= 3, "nearly all are in bed by half past eleven (%d out)" % life.out_now().size())
	life.hour = 10.0
	var one: Dictionary = life.folk[0]
	hero.position = Vector3(one.pos.x, 0.0, one.pos.y)
	life.step(dt)
	check(life.out_now().size() > life.folk.size() / 2, "slept till ten: the village is at work")
	var near := life.folk.filter(func(o): return o.body != null)
	check(near.size() >= 5, "those near the hero are there in the flesh (%d)" % near.size())
	for o: Dictionary in near:
		check(o.body.position.distance_to(Vector3(o.pos.x, o.body.position.y, o.pos.y)) < 0.1, "standing where the plan has them")
	life.free()
	hero.free()

## Come to a town by day, by loading a game, by the map or after a sleep, and its streets are walked
## from the first moment: it does not begin with everyone standing at their work.
func test_streets_are_walked_at_once() -> void:
	var far := Node3D.new()
	root.add_child(far)
	far.position = Vector3(0, 0, 9000)
	var life := TownLife.new()
	root.add_child(life)
	life.set_physics_process(false)
	life.setup(heights(), far, ["bree", "michel_delving"])
	for id: String in ["bree", "michel_delving"]:
		var street: PackedVector2Array = DayPlan.main_street(DayPlan.town(id, heights())).pts
		for h: float in [9.5, 11.0, 14.5, 15.8]:
			life.hour = 3.0
			life.step(0.05)
			life.hour = h
			life.step(0.05)
			var folk: Array = life.folk.filter(func(o): return o.town == id)
			var going := folk.filter(func(o): return not o.way.is_empty())
			var there := going.filter(func(o): return float(WorldLayout.line_closest(street, o.pos)[0]) < 8.0)
			print("  %s at %.1f: %d of %d walk, %d on the main street" % [id, h, going.size(), folk.size(), there.size()])
			check(going.size() >= folk.size() * 0.15, "%s at %.1f: people are on their way (%d of %d)" % [id, h, going.size(), folk.size()])
			check(there.size() >= (9 if id == "bree" else 4), "%s at %.1f: the main street is walked (%d)" % [id, h, there.size()])
	life.free()
	far.free()

func _run(f: Fighter, secs: float) -> void:
	var k := 0.0
	while k < secs:
		f.update(0.01)
		k += 0.01

func test_fight_blows_and_timing() -> void:
	var foe := Fighter.new()
	check(foe.start_blow(Fighter.Blow.QUICK), "a foe can strike")
	_run(foe, 0.4)
	check(foe.act == Fighter.Act.WINDUP, "a foe's ordinary blow winds up for about half a second (visible, blockable)")
	_run(foe, 0.15)
	check(foe.act == Fighter.Act.STRIKE and foe.strike_ready(), "then strikes")
	check(not foe.strike_ready(), "one hit per blow")
	var great := Fighter.new()
	great.start_blow(Fighter.Blow.GREAT)
	_run(great, 0.9)
	check(great.glinting(), "a great blow glints during its long wind-up")
	check(Fighter.FOE_TIMING[Fighter.Blow.GREAT][0] >= 1.0, "great blows have a long, obvious wind-up")
	var hero := Fighter.new()
	hero.is_hero = true
	check(hero.timing(Fighter.Blow.QUICK)[0] < 0.3, "the hero's quick blow comes quickly")
	# Blows land where the blade goes: in front, within reach.
	check(Fighter.in_arc(Vector2.ZERO, Vector2(0, -1), Vector2(0.3, -1.2), 1.7), "a foe in front is hit")
	check(not Fighter.in_arc(Vector2.ZERO, Vector2(0, -1), Vector2(0, 1.2), 1.7), "a foe behind is not")
	check(not Fighter.in_arc(Vector2.ZERO, Vector2(0, -1), Vector2(0, -2.5), 1.7), "a foe out of reach is not")
	var target := Fighter.new()
	var r := target.receive(Fighter.Blow.QUICK, 10.0, true)
	check(is_equal_approx(r.damage, 10.0 * Fighter.SNEAK_MULT), "sneak attacks hit harder")
	var t2 := Fighter.new()
	t2.health = 5.0
	t2.receive(Fighter.Blow.POWER, 10.0)
	check(t2.act == Fighter.Act.DOWN, "a fighter falls at no health")

func test_fight_blocking() -> void:
	# A well-timed block staggers the foe.
	var hero := Fighter.new()
	hero.is_hero = true
	hero.start_block()
	_run(hero, 0.1)
	var r := hero.receive(Fighter.Blow.QUICK, 10.0)
	check(r.timed and r.attacker_staggers and not r.hit, "a timed block staggers the foe and takes no harm")
	# A guard held long blocks most of the blow and costs Breath.
	var h2 := Fighter.new()
	h2.start_block()
	_run(h2, 1.0)
	var b0 := h2.breath
	var r2 := h2.receive(Fighter.Blow.QUICK, 10.0)
	check(r2.blocked and not r2.timed and r2.damage < 2.0, "a held block stops most of a quick blow")
	check(h2.breath < b0, "blocking costs Breath")
	# Blocking a great blow costs a lot and breaks the guard.
	var h3 := Fighter.new()
	h3.start_block()
	_run(h3, 1.0)
	var r3 := h3.receive(Fighter.Blow.GREAT, 10.0)
	check(r3.guard_broken and h3.act == Fighter.Act.STAGGER, "a great blow breaks a guard: dodge it instead")
	check(r3.damage > 10.0, "and still does real harm")
	check(h3.breath < 60.0, "blocking a great blow costs a lot of Breath")
	# A well-armoured veteran still takes real harm (no blow does nothing unblocked).
	var h4 := Fighter.new()
	check(h4.receive(Fighter.Blow.QUICK, 10.0).damage >= 10.0, "an unblocked blow always harms")

func test_fight_rolls_and_breath() -> void:
	var hero := Fighter.new()
	hero.is_hero = true
	check(hero.start_roll(), "a roll starts")
	check(hero.breath == Fighter.BREATH_MAX - Fighter.ROLL_COST, "rolling costs Breath")
	_run(hero, 0.2)
	check(not hero.receive(Fighter.Blow.GREAT, 20.0).hit, "blows miss during the roll")
	_run(hero, 0.6)
	check(hero.act == Fighter.Act.IDLE, "the roll ends")
	var tired := Fighter.new()
	tired.breath = 10.0
	check(not tired.start_blow(Fighter.Blow.POWER), "no power attack without the Breath for it")
	check(not tired.start_roll(), "no roll without the Breath for it")
	check(tired.start_blow(Fighter.Blow.QUICK), "quick blows need no Breath")
	_run(tired, 3.0)
	check(tired.breath > 10.0, "Breath comes back after a rest")

func test_foes_take_turns() -> void:
	var turns := FightTurns.new()
	check(turns.request(1) and turns.request(2), "two foes may press")
	check(not turns.request(3), "a third waits its turn")
	check(turns.pressing_count() <= FightTurns.MAX_PRESSING, "never more than two at once")
	turns.release(1)
	check(turns.request(3), "a freed turn goes to a waiting foe")
	turns.update(FightTurns.TURN_LENGTH + 0.5)
	check(turns.request(4), "a foe that pressed long gives way")
	check(turns.pressing_count() <= FightTurns.MAX_PRESSING, "still never more than two")

func test_brigands_wait_by_the_road() -> void:  # now: every camp lies in the Chetwood
	var hm := heights()
	for id: String in WorldLayout.CAMPS:
		var camp := WorldLayout.camp(id)
		check(not WorldLayout.is_inside_town(camp), "%s camp is outside Bree" % id)
		check(WorldLayout.forest_density(camp, 0.5) > 0.0, "%s camp is in the Chetwood" % id)
		check(WorldLayout.road_distance(camp) > 60.0, "%s camp is away from the Road" % id)
		var d := camp.distance_to(WorldLayout.TOWN_CENTRE)
		check(d > 600.0 and d < 1500.0, "%s camp is about a kilometre from Bree (%.0f m)" % [id, d])
		check(Scatter.is_kept_clear(camp) and Scatter.is_kept_clear(camp + Vector2(10, 0)), "%s camp is a clearing with no trees in it" % id)
		var lo := INF
		var hi := -INF
		for k in 8:
			var q := camp + Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0)) * 10.0
			lo = minf(lo, hm.height(q.x, q.y))
			hi = maxf(hi, hm.height(q.x, q.y))
		check(hi - lo < 4.0, "%s clearing is fairly level (%.1f m)" % [id, hi - lo])
		for other: String in WorldLayout.CAMPS:
			if other != id:
				check(camp.distance_to(WorldLayout.camp(other)) > 200.0, "%s and %s camps lie apart" % [id, other])
	var list := Townsfolk.read_list("res://assets/people/brigands.json")
	check(list.size() >= 3, "a band of at least three")
	for e: Dictionary in list:
		check(ResourceLoader.exists(e.model), "%s exists" % e.model)
	# Fighting slows the hero: no sprinting through a blow, no moving while staggered.
	check(HeroMotion.fight_speed_factor(Fighter.Act.STRIKE) < 0.5, "a blow slows the hero")
	check(HeroMotion.fight_speed_factor(Fighter.Act.STAGGER) == 0.0, "a staggered hero cannot move")
	check(HeroMotion.fight_speed_factor(Fighter.Act.IDLE) == 1.0, "free movement otherwise")
	check(HeroMotion.DODGE_SPEED * Fighter.ROLL_TIME > 2.0, "a dodge carries the hero clear of a blow (over 2 m)")

func test_wolves_hunt_as_a_pack() -> void:
	var w := WolfPack.make_fighter()
	var hero := Fighter.new()
	hero.is_hero = true
	# The crouch is the tell: long enough to see and react to, shorter than a great blow.
	var tell: float = w.timing(Fighter.Blow.QUICK)[0]
	check(tell >= 0.4 and tell < Fighter.FOE_TIMING[Fighter.Blow.GREAT][0], "a wolf's crouch can be read")
	check(WolfPack.LUNGE_FROM - WolfPack.LEAP_SPEED * w.timing(Fighter.Blow.QUICK)[1] <= WolfPack.LUNGE_REACH, "a spring from crouch range reaches the prey")
	# A timed block beats the lunge; a roll avoids it.
	hero.start_block()
	var r := hero.receive(Fighter.Blow.QUICK, w.weapon_damage)
	check(r.timed and r.attacker_staggers, "a timed block knocks the wolf back")
	hero.end_block()
	hero.start_roll()
	hero.update(0.2)
	check(not hero.receive(Fighter.Blow.QUICK, w.weapon_damage).hit, "a roll avoids the bite")
	# Only one wolf springs at a time.
	var turns := FightTurns.new()
	turns.max_pressing = 1
	check(turns.request(1) and not turns.request(2), "one wolf lunges at a time")
	# The pack spreads around its prey at the ring distance.
	var prey := Vector2(10, 5)
	var a := WolfPack.ring_point(prey, 0, 4, 3.0)
	var b := WolfPack.ring_point(prey, 2, 4, 3.0)
	check(absf(a.distance_to(prey) - WolfPack.RING) < 0.01, "on the ring")
	check(a.distance_to(b) > WolfPack.RING * 1.9, "opposite wolves stand across the prey")
	check(WolfPack.ring_point(prey, 0, 4, 4.0).distance_to(a) > 0.5, "the ring turns: wolves keep walking round")
	# Two good hero blows send a wolf running; the pack breaks when half of it is beaten.
	w.receive(Fighter.Blow.QUICK, 14.0)
	w.receive(Fighter.Blow.QUICK, 14.0)
	check(WolfPack.should_flee(w), "a hurt wolf gives up")
	check(WolfPack.pack_breaks([w, WolfPack.make_fighter()]), "half the pack beaten: the rest run")
	check(not WolfPack.pack_breaks([w, WolfPack.make_fighter(), WolfPack.make_fighter()]), "the rest fight on otherwise")
	check(WolfPack.RUN_SPEED < HeroMotion.SPRINT and WolfPack.RUN_SPEED > HeroMotion.WALK, "a sprinting hero can outrun wolves, a walking one cannot")

func test_wolves_den_in_the_wild() -> void:
	var den := WorldLayout.wolf_den()
	var start := WorldLayout.start_position()
	check(not WorldLayout.is_inside_town(den), "wolves den outside Bree")
	check(den.distance_to(start) > WolfPack.NOTICE * 4.0, "the pack does not see the hero at the start")
	check(den.distance_to(start) < 400.0, "but it is near enough to find")
	check(den.distance_to(WorldLayout.brigand_camp()) > 150.0, "wolves and brigands keep apart")
	check(WorldLayout.road_distance(den) > WolfPack.NOTICE, "the pack lies off the Road: keep to it and pass")
	check(ResourceLoader.exists("res://assets/creatures/wolf.glb"), "the wolf model exists")
	var speeds := Person.read_speeds("res://assets/creatures/wolf.glb")
	for clip in ["idle", "walk", "stalk", "trot", "gallop", "crouch", "lunge", "hurt", "fall"]:
		check(speeds.has(clip), "the wolf has a %s move" % clip)
	for clip: String in WolfPack.GAIT_SPEEDS:
		check(is_equal_approx(float(speeds[clip]), WolfPack.GAIT_SPEEDS[clip]), "%s speed matches the rules" % clip)
	# The right move for each speed, played so the feet do not slide.
	check(WolfPack.gait_for(0.0, false)[0] == "idle", "standing still: idle")
	check(WolfPack.gait_for(1.0, true)[0] == "stalk", "circling: stalks low")
	check(WolfPack.gait_for(3.0, false)[0] == "trot", "trots at a jog")
	check(WolfPack.gait_for(WolfPack.RUN_SPEED, false)[0] == "gallop", "gallops when running")
	for v in [0.5, 1.3, 2.5, 3.2, 4.5, 6.5]:
		var g := WolfPack.gait_for(v, false)
		var foot_speed := float(WolfPack.GAIT_SPEEDS[g[0]]) * float(g[1])
		check(absf(foot_speed - v) < 0.6 or g[1] == 0.5 or g[1] == 1.6, "feet keep pace with the ground at %.1f m/s" % v)

## Marcus (19 Dec): joints bent in weird directions. Every move of every model is sampled and
## every elbow, knee, wrist, ankle and neck (and a wolf's elbows, wrists, stifles and hocks) must
## bend only the way a real joint can (core/anatomy.gd).
func test_joints_bend_anatomically() -> void:
	var models: Array = ["res://assets/creatures/wolf.glb", "res://assets/creatures/pony.glb", "res://assets/creatures/deer.glb", "res://assets/creatures/boar.glb"]
	for f in DirAccess.get_files_at("res://assets/people"):
		if f.ends_with(".glb"):
			models.append("res://assets/people/" + f)
	for path: String in models:
		var model := (load(path) as PackedScene).instantiate()
		var skel: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		Steady.put(ap, path)      # (as they move in the game)
		var tables := Anatomy.tables_for(skel)
		var hinges: Array = tables[0]
		var balls: Array = tables[1]
		var s := PoseSampler.new(skel)
		var bad := []
		for name in ap.get_animation_list():
			var anim := ap.get_animation(name)
			var steps := maxi(4, int(anim.length * 10.0))
			for k in steps + 1:
				for r: Array in s.check(anim, anim.length * k / steps, hinges, balls):
					if not r[2] and bad.size() < 3:
						bad.append("%s %s at %.2fs: %s" % [name, r[0][1], anim.length * k / steps, r[1]])
		check(bad.is_empty(), "%s joints bend anatomically %s" % [path.get_file(), bad])
		model.free()
	# The rules themselves: a knee bent back is fine, bent forward is not; a sideways bend is not.
	var fwd := Vector3(0, 0, 1)
	var down := Vector3(0, -1, 0)
	var knee: Array = Anatomy.HUMAN_HINGES[2]
	check(Anatomy.hinge_ok(Anatomy.hinge(down, Vector3(0, -0.7, -0.7).normalized(), down, fwd, knee[3]), knee), "a knee bends back")
	check(not Anatomy.hinge_ok(Anatomy.hinge(down, Vector3(0, -0.7, 0.7).normalized(), down, fwd, knee[3]), knee), "a knee never bends forward")
	check(not Anatomy.hinge_ok(Anatomy.hinge(down, Vector3(0.7, -0.7, 0).normalized(), down, fwd, knee[3]), knee), "a knee never bends sideways")
	var elbow: Array = Anatomy.HUMAN_HINGES[0]
	check(Anatomy.hinge_ok(Anatomy.hinge(down, Vector3(0, -0.5, 0.86).normalized(), down, fwd, elbow[3]), elbow), "an elbow bends forward")
	check(not Anatomy.hinge_ok(Anatomy.hinge(down, Vector3(0, -0.5, -0.86).normalized(), down, fwd, elbow[3]), elbow), "an elbow never bends back")
	var carpus: Array = Anatomy.HORSE_HINGES[8]
	check(Anatomy.hinge_ok(Anatomy.hinge(down, Vector3(0, -0.7, -0.7).normalized(), down, fwd, carpus[3]), carpus), "a horse's knee folds back")
	check(not Anatomy.hinge_ok(Anatomy.hinge(down, Vector3(0, -0.94, 0.34).normalized(), down, fwd, carpus[3]), carpus), "a horse's knee never bows forward")

func test_sneaking_and_being_seen() -> void:
	var fwd := Vector2(0, -1)
	# Walking up in front of a man: seen within a few seconds at 10 m.
	var a := 0.0
	var t := 0.0
	while a < Awareness.SEEN and t < 30.0:
		a = Awareness.step(a, 0.1, Vector2(0, -10), fwd, false)
		t += 0.1
	check(t < 4.0, "walking upright in front of a foe at 10 m, you are seen soon (%.1fs)" % t)
	# Sneaking at the same distance is out of sight; sneaking behind at 6 m takes long.
	check(Awareness.step(0.0, 1.0, Vector2(0, -10), fwd, true) == 0.0, "sneaking at 10 m: unseen")
	a = 0.0
	t = 0.0
	while a < Awareness.SEEN and t < 60.0:
		a = Awareness.step(a, 0.1, Vector2(0, 6), fwd, true)
		t += 0.1
	check(t > 8.0, "sneaking up behind a foe gives time for a sneak attack (%.1fs)" % t)
	check(Awareness.step(0.0, 0.1, Vector2(0, 1.5), fwd, true) == Awareness.SEEN, "right beside a foe you are noticed")
	# Wolves scent you all round and further.
	check(Awareness.step(0.0, 1.0, Vector2(0, 20), fwd, false, true) > 0.0, "a wolf scents you behind it at 20 m")
	# Out of sight, awareness fades.
	check(Awareness.step(0.5, 1.0, Vector2(0, -40), fwd, false) < 0.5, "out of sight, a foe forgets")
	check(Awareness.eye_open([0.2, 0.7, 0.1]) == 0.7, "the eye shows the most watchful foe")

func test_bow_and_arrows() -> void:
	# A sheathed sword hangs with its point behind the leg, never out before it (seen in play, 25 Dec).
	var point: Vector3 = Person.hip_xform().basis * Vector3.UP
	check(point.y < -0.9 and point.z < -0.1 and point.z > -0.45, "the sheathed sword points down and a little behind %s" % point)
	check(not Archery.can_loose(0.1), "a tap does not loose an arrow")
	check(Archery.draw_amount(Archery.FULL_DRAW) == 1.0 and Archery.draw_amount(Archery.FULL_DRAW * 0.5) > 0.5, "drawing eases in to full")
	check(Archery.damage(1.0) > Archery.damage(0.5) * 2.0, "a full draw hits much harder")
	# Arrows arc under gravity: shot level, they come down; aimed higher, they go further.
	var level := Archery.range_on_flat(Vector3(0, 1.5, 0), Vector3(0, 0, -Archery.speed(1.0)))
	var up15 := Archery.range_on_flat(Vector3(0, 1.5, 0), Vector3(0, sin(deg_to_rad(15)), -cos(deg_to_rad(15))) * Archery.speed(1.0))
	check(level[0] > 15.0 and level[0] < 60.0, "a level shot drops to the ground within some tens of metres (%.0f m)" % level[0])
	check(up15[0] > level[0] * 2.5, "aiming higher reaches much further (%.0f m)" % up15[0])
	check(up15[1] > 1.0, "a long shot takes time to arrive (%.1f s)" % up15[1])
	var up45 := Archery.range_on_flat(Vector3(0, 1.5, 0), Vector3(0, 0.7071, -0.7071) * Archery.speed(1.0))
	check(up45[0] > 150.0 and up45[0] < 330.0, "a longbow's best shot carries a couple of hundred metres (%.0f m)" % up45[0])
	# A flight segment through a standing man hits; one over his head misses.
	check(Archery.hits_body(Vector3(-1, 1.2, 0), Vector3(1, 1.2, 0), Vector3.ZERO, 1.8, 0.3), "an arrow through the chest hits")
	check(not Archery.hits_body(Vector3(-1, 2.3, 0), Vector3(1, 2.3, 0), Vector3.ZERO, 1.8, 0.3), "an arrow over the head misses")

func test_arts_on_hotkeys() -> void:
	var a := Arts.new()
	check(Arts.KEYS.size() == 12 and a.slots.size() == 12, "twelve hotkeys: 1-0, - and =")
	check(Arts.slot_for_key("=") == 11 and Arts.slot_for_key("1") == 0, "keys map to slots in order")
	for id: String in a.slots:
		check(id == "" or Arts.ARTS.has(id), "slot holds a known art: %s" % id)
	for id: String in Arts.ARTS:
		var d: Dictionary = Arts.ARTS[id]
		check(d.cost > 0.0 and d.cost <= Arts.SPIRIT_MAX * 0.5, "%s costs Spirit, but not all of it" % id)
		check(d.cooldown >= 5.0, "%s has a cooldown" % id)
		check(d.kind in ["heal", "fire", "scare", "hush", "ward", "command"], "%s does something the game knows" % id)
	var id := a.use(0)
	check(id == "heal_song" and a.spirit < Arts.SPIRIT_MAX, "using an art pays its Spirit")
	check(a.use(0) == "" and a.blocked(0) == "cooling", "it cannot be used again while it cools")
	a.update(float(Arts.ARTS["heal_song"].cooldown) + 0.1)
	check(a.blocked(0) == "", "after the cooldown it can")
	a.spirit = 5.0
	check(a.blocked(1) == "spirit" and a.use(1) == "", "not enough Spirit: nothing happens")
	check(a.blocked(6) == "empty", "an empty slot does nothing")
	check(Awareness.step(0.0, 1.0, Vector2(0, -8), Vector2(0, -1), false, false, 0.4) < Awareness.step(0.0, 1.0, Vector2(0, -8), Vector2(0, -1), false), "a hush makes you harder to notice")

func test_e_to_use() -> void:
	var eye := Vector3(0, 1.7, 0)
	var look := Vector3(0, 0, -1)
	var c := [
		{"pos": Vector3(0.3, 1.6, -2.0), "verb": "Talk to", "name": "Hal"},
		{"pos": Vector3(0, 1.0, -5.0), "verb": "Open", "name": "the door"},
		{"pos": Vector3(0, 1.6, 2.0), "verb": "Talk to", "name": "Wenna"},
	]
	check(UsePick.pick(eye, look, c) == 0, "E means the person in front, within reach")
	check(UsePick.pick(eye, -look, c) == 2, "turning round, E means the one behind you now")
	check(UsePick.pick(eye, Vector3(1, 0, 0), c) == -1, "nothing in view, nothing to use")
	check(UsePick.pick(eye, Vector3(0, -1, 0), [{"pos": Vector3(0.9, 1.0, -0.5), "verb": "Talk to"}]) == 0,
		"someone right beside you can be talked to without walking into them")
	check(UsePick.pick(eye, look, [{"pos": Vector3(0, 1.0, -5.0), "verb": "Pick up", "reach": 6.0}]) == 0, "a thing may reach further")
	check(UsePick.prompt(c[0]) == "E  Talk to Hal", "the prompt says what E will do")

func test_talk_rules() -> void:
	var book: Array = TalkBook.TALKS + TalkBook.SHIRE_TALKS + TalkBook.ELF_TALKS
	check(book.size() >= 3, "the townsfolk have different things to say")
	for d: Dictionary in book:
		var topics: Dictionary = d.topics
		for id: String in topics:
			var t: Dictionary = topics[id]
			check(String(t.get("say", "")) != "", "every question gets an answer: %s" % id)
			for n in t.get("then", []) + t.get("rules_out", []) + t.get("needs", []):
				check(topics.has(n), "%s points at a real question: %s" % [id, n])
		# An automatic player asks everything it can, then says goodbye: nothing offered twice,
		# asked ones greyed and last, goodbye always last and only once.
		var talk := Talk.new(d)
		var steps := 0
		while not talk.heard_all() and steps < 50:
			var ch := talk.choices()
			var ids: Array = ch.map(func(x): return x.id)
			var unique := {}
			for i in ids:
				unique[i] = true
			check(unique.size() == ids.size(), "nothing offered twice")
			check(ids[-1] == Talk.GOODBYE and ids.count(Talk.GOODBYE) == 1, "one goodbye, always last")
			var seen_old := false
			for x in ch:
				if x.asked:
					seen_old = true
					check(String(x.text).ends_with("(asked)"), "asked questions are marked")
				elif x.id != Talk.GOODBYE:
					check(not seen_old, "new questions come before asked ones")
			var pick: Dictionary = ch.filter(func(x): return not x.asked and x.id != Talk.GOODBYE)[0]
			check(talk.choose(pick.id) != "", "an answer comes")
			steps += 1
		check(talk.heard_all(), "every thread can be heard out")
		talk.choose(Talk.GOODBYE)
		check(talk.ended, "goodbye ends the talk")
	# A choice rules out its alternatives.
	var t3 := Talk.new(book[2])
	t3.opened["staying"] = true
	t3.choose("passing")
	check(not t3.choices().any(func(x): return x.id == "staying"), "choosing rules out the other answer")
	check(TalkBook.for_person(0, "man").who != "" and TalkBook.for_person(5, "hobbit").who != "", "townsfolk have names")
	check(TalkBook.for_person(1, "man", true).who in TalkBook.NAMES["man_f"], "a woman gets a woman's name")
	check(TalkBook.for_person(1, "hobbit", false).who in TalkBook.NAMES["hobbit"], "a hobbit gets a hobbit's name")
	for kind in ["man", "hobbit", "elf"]:
		for i in 12:
			check(kind in TalkBook.for_person(i, kind).get("kinds", []), "a %s gets a talk meant for their kind" % kind)

func test_compass_band() -> void:
	# The HUD keeps its share of the view whatever the screen: the hotkey bar and the compass fit.
	for v: Vector2 in [Vector2(960, 540), Vector2(1280, 720), Vector2(1280, 1024), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3440, 1440), Vector2(3840, 2160)]:
		var room := v / HudLook.scale_for(v)
		check(room.x > 1690.0 and room.y > 1079.0, "at %dx%d the HUD has the room it is drawn for (%s)" % [v.x, v.y, room])
	check(HudLook.scale_for(Vector2(1920, 1080)) == 1.0 and HudLook.scale_for(Vector2(3840, 2160)) == 2.0, "drawn for 1080 lines, twice that at 4K")
	check(is_equal_approx(Compass.facing(0.0), 0.0), "yaw 0 faces north")
	check(is_equal_approx(Compass.bearing(Vector2(1, 0)), 90.0), "east is 90")
	check(is_equal_approx(Compass.bearing(Vector2(0, 1)), 180.0), "south (+Z) is 180")
	var fwd := Vector2(-sin(0.7), -cos(0.7))
	check(absf(Compass.place(Compass.facing(0.7), Compass.bearing(fwd))) < 0.001, "what you face is in the middle of the band")
	check(Compass.place(0.0, 45.0) > 0.0 and Compass.place(0.0, 315.0) < 0.0, "east of you is to the right, west to the left")
	check(is_nan(Compass.place(0.0, 170.0)), "things behind you are off the band")
	var l := Compass.letters(0.0)
	check(l.any(func(x): return x[0] == "N" and absf(x[1]) < 0.01), "N sits in the middle facing north")
	check(Compass.foe_shade(60.0, true) == 0.0 and Compass.foe_shade(20.0, false) > 0.0 and Compass.foe_shade(20.0, true) > Compass.foe_shade(20.0, false),
		"foes show only when close, brighter once they have seen you")

func test_places_and_calendar() -> void:
	var found := {}
	var start := WorldLayout.start_position()
	for id in Places.newly_found(start, found):
		found[id] = true
	check(not found.has("wolf_den"), "the wolves' den is not found from the start")
	check(Places.newly_found(WorldLayout.wolf_den() + Vector2(10, 0), found).has("wolf_den"), "walking up to the den finds it")
	check(Places.newly_found(WorldLayout.TOWN_CENTRE, {"bree": true}).has("bree") == false, "a place is found only once")
	for pl: Dictionary in Places.all():
		check(pl.kind in Places.KINDS, "%s has a marker kind" % pl.id)
	var band_src := FileAccess.get_file_as_string("res://world/compass_band.gd")
	for kind: String in Places.KINDS:
		check(band_src.contains('"%s"' % kind), "the compass band draws a %s marker" % kind)
	check(Places.date(272) == [29, "September"], "day 272 is 29 September")
	check(Places.date(1) == [1, "January"] and Places.date(365) == [31, "December"], "the calendar's ends")
	# The tale runs on into 3019: the calendar counts past the year's end and reads it right.
	check(Places.date(366) == [1, "January"] and Places.date(365 + 40) == [9, "February"], "the new year reads right")
	check(Places.season(366 + 20) == "winter", "and January is winter")
	var clk := SkyClock.new()
	clk.day_of_year = 365
	clk.day_cap = 400
	clk.hour = 23.9
	clk.advance(SkyClock.DAY_SECONDS * 0.01)
	check(clk.day_of_year == 366, "the clock runs on past 31 December, never back to day 0")
	check(Places.season(272) == "autumn" and Places.season(100) == "spring" and Places.season(10) == "winter", "seasons")

func test_every_door_reaches_the_ground() -> void:
	var hm := heights()
	var worst := 0.0
	for h: Dictionary in TownPlan.houses(hm):
		var floor_y := TownPlan.floor_height(hm, h)
		var fwd := Vector2(sin(h.facing), cos(h.facing))
		var door := TownPlan.door_point(h)
		var steps := TownPlan.door_steps(hm, h)
		var last_top := floor_y
		for st: Array in steps:
			var t: float = floor_y + st[0].y + st[1].y * 0.5
			check(last_top - t <= TownPlan.STEP_RISE + 0.001, "no step rises more than a stair")
			last_top = t
		var out_by := TownPlan.STEP_TREAD * (steps.size() + 0.5)
		var ground := hm.height(door.x + fwd.x * out_by, door.y + fwd.y * out_by)
		worst = maxf(worst, last_top - ground)
	check(worst <= TownPlan.STEP_RISE * 0.6 + 0.05, "every door reaches the ground in front of it (worst gap %.2f m)" % worst)

func test_trees_and_rocks_are_solid() -> void:
	for k in [Scatter.Item.OAK, Scatter.Item.ASH, Scatter.Item.PINE, Scatter.Item.BOULDER]:
		check(Scatter.solid_radius(k, 1.0) > 0.25, "trunks and rocks block the way: %d" % k)
	for k in [Scatter.Item.SHRUB]:
		check(Scatter.solid_radius(k, 1.0) == 0.0, "shrubs can be walked through: %d" % k)
	check(Scatter.solid_radius(Scatter.Item.OAK, 1.2) > Scatter.solid_radius(Scatter.Item.OAK, 1.0), "a bigger tree is wider")

func test_brigands_kick_a_guard_open() -> void:
	var hero := Fighter.new()
	hero.is_hero = true
	hero.start_block()
	var r := hero.receive(Fighter.Blow.KICK, 12.0)
	check(r.guard_broken and hero.act == Fighter.Act.STAGGER, "a kick breaks the guard and staggers you, timed or not")
	check(r.damage > 0.0 and r.damage < 12.0, "a kick hurts, but less than a blade")
	var rolling := Fighter.new()
	rolling.is_hero = true
	rolling.breath = Fighter.BREATH_MAX
	rolling.start_roll()
	rolling.update(0.2)
	check(not rolling.receive(Fighter.Blow.KICK, 12.0).hit, "rolling away beats a kick")
	var f := Fighter.new()
	check(f.reach_for(Fighter.Blow.KICK) < f.reach_for(Fighter.Blow.QUICK), "a leg reaches less far than a sword")
	check(Fighter.FOE_TIMING.has(Fighter.Blow.KICK), "the kick has a wind-up you can see")

## Says the line containing `part` in a dialogue; fails the test if it is not offered.
func _say(d: Dialogue, part: String) -> void:
	for o: Dictionary in d.options():
		if String(o.text).contains(part):
			d.choose(int(o.index))
			return
	check(false, "%s offers \"%s\" (has: %s)" % [d.speaker(), part, d.options().map(func(x): return x.text)])

func _talk(st: QuestState, who: String, lines: Array) -> Dialogue:
	var d := Dialogue.new(QuestBook.DIALOGUES[who], st)
	for l in lines:
		_say(d, l)
	return d

## The Grey Rider (chapter 2): he comes to the Pony the night the hobbits leave, once the hero is
## there; what the hero tells him gives the three endings, and telling all can bring his request.
func test_the_grey_rider() -> void:
	var outcomes := {}
	for path: Array in [["told_all", ["left this morning", "black riders", "follow him"]], ["held_back", ["don't know", "Good night"]],
			["held_back", ["left this morning", "all I know", "Good night"]], ["missed", ["leave you to your supper"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.LEFT
		check(Tale.next(st, 22.0, false) == Tale.LEFT, "no grey rider while the hero is away from the Pony")
		check(Tale.next(st, 12.0, true) == Tale.LEFT, "nor by day")
		check(Tale.next(st, 22.0, true) == Tale.GREY_RIDER, "at night at the Pony, he is by the fire")
		Tale.begin(st, Tale.GREY_RIDER, Tale.DAY[Tale.LEFT])
		st.apply([{"quest": "grey_rider", "stage": "pony"}])
		check(Tale.next(st, 7.0, true) == Tale.GREY_RIDER, "the night does not end the tale until the hero has met him")
		_talk(st, "gandalf", path[1])
		check(st.check({"quest": "grey_rider", "done": true}), "%s ends The Grey Rider" % path[0])
		check(st.quests["grey_rider"].outcome == path[0], "the ending is %s" % path[0])
		check(st.echoes.size() == 1, "%s has an echo" % path[0])
		check(st.flags.has("gandalf_asked") == (path[0] == "told_all"), "only telling all brings his request")
		check(Tale.next(st, 23.0, true) == Tale.GREY_RIDER and Tale.next(st, 7.0, false) == Tale.EAST, "the morning after, the tale goes east")
		outcomes[path[0]] = true
	check(outcomes.size() == 3, "all three endings reached")

## Spies on the Road (chapter 2): the southerner's way from the South-gate to the Forsaken Inn,
## how he notices a follower, and the three endings.
func test_spies_on_the_road() -> void:
	var route := Spy.route()
	check(route[0].distance_to(WorldLayout.south_gate()) < 8.0, "he sets off from the South-gate")
	check(route[route.size() - 1].distance_to(WorldLayout.FORSAKEN_INN) < 5.0, "and ends at the Forsaken Inn")
	var off := 0.0
	for k in route.size() - 2:
		off = maxf(off, WorldLayout.road_distance(route[k]))
	check(off < 1.0, "he keeps to the Road")
	var at := Vector2(1000, 0)
	var fwd := Vector2(1, 0)
	check(SpyWatch.notices(at, fwd, at + Vector2(-6, 0), false, false), "he hears someone close behind")
	check(not SpyWatch.notices(at, fwd, at + Vector2(-6, 0), true, false), "but not someone keeping low")
	check(not SpyWatch.notices(at, fwd, at + Vector2(-30, 0), false, false), "walking on, he does not see behind him")
	check(SpyWatch.notices(at, fwd, at + Vector2(-30, 0), false, true), "looking back, he sees you on the Road")
	check(not SpyWatch.notices(at, fwd, at + Vector2(-30, 0), true, true), "unless you keep low and well back")
	check(not SpyWatch.notices(at, fwd, at + Vector2(0, 30), false, true), "he looks back down the Road, not off to the side")
	var looks := 0
	for i in 600:
		looks += 1 if SpyWatch.looking_back(i * 0.1) else 0
	check(looks > 20 and looks < 200, "he looks back now and then (%d tenths of a minute)" % looks)
	var outcomes := {}
	for ending: String in ["letter", "fled"]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.apply([{"quest": "spies", "stage": "follow"}, {"quest": "spies", "stage": "inn"}])
		_talk(st, "spy", ["Give me the letter", "Pick it up"] if ending == "letter" else ["Run."])
		check(st.check({"quest": "spies", "done": true}) and st.quests["spies"].outcome == ending, "%s ends Spies on the Road" % ending)
		check(st.flags.has("spy_gone"), "he leaves either way")
		check((ending == "letter") == st.items.has("spy_letter"), "only the letter ending gives the letter")
		outcomes[ending] = true
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.apply([{"quest": "spies", "stage": "follow"}, {"quest": "spies", "complete": "sign"}])
	check(st2.echoes.size() == 1, "the sign ending has an echo")
	check(not QuestBook.LETTER_TEXT.contains("Baggins"), "Ferny's letter keeps to the name the hobbit used in Bree")

## The Squint-eyed Man (chapter 1): Nob's tip, overhearing at night only when keeping low,
## and all four endings, each with its echo.
func test_the_squint_eyed_man() -> void:
	var S := QuestBook.S
	var outcomes := {}
	var tells := {"told_strider": "strider", "told_barliman": "barliman"}
	for ending: String in ["told_strider", "told_barliman", "confronted", "silent"]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.time = 272.5   # noon, 29 September
		_talk(st, "barliman", ["Farewell"])      # meet him first, so he greets you "again" later
		_talk(st, "nob", ["Ferny and the southerner", "Where do Ferny"])
		check(st.check({"quest": S, "stage": "watch"}), "Nob tells you where they meet")
		st.fire(QuestBook.TRIGGERS, "enter", "ferny_garden")
		check(st.check({"quest": S, "stage": "watch"}) and st.talks.is_empty(), "nothing to hear by day")
		st.time = 272.0 + 22.0 / 24.0
		st.sneaking = false
		st.messages.clear()
		st.fire(QuestBook.TRIGGERS, "enter", "ferny_garden")
		check(st.talks.is_empty() and st.messages.size() == 1, "loud steps: they fall silent, and you are told to keep low")
		st.sneaking = true
		st.fire(QuestBook.TRIGGERS, "enter", "ferny_garden")
		check(st.check({"quest": S, "stage": "overheard"}) and st.talks == ["overhear"], "keeping low at night, you overhear them")
		var o := Dialogue.new(QuestBook.DIALOGUES["overhear"], st)
		check(o.said().contains("Baggins"), "you hear who the Riders want")
		match ending:
			"confronted":
				_say(o, "confront")
			"silent":
				_say(o, "forget")
			_:
				_say(o, "Slip away quietly")
				check(st.check({"quest": S, "stage": "tell"}), "you slip away to tell someone")
				if ending == "told_strider":
					_talk(st, "strider", ["Farewell"])
					_talk(st, "strider", ["overheard Ferny", "I will"])
				else:
					_talk(st, "barliman", ["overheard Ferny"])
		check(st.check({"quest": S, "done": true}), "%s ends the quest" % ending)
		outcomes[st.quests[S].outcome] = true
		check(st.echoes.size() == 1, "%s has an echo" % ending)
	check(outcomes.size() == 4, "all four endings reached (%s)" % [outcomes.keys()])
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.apply([{"quest": S, "complete": "confronted"}])
	check(Dialogue.new(QuestBook.DIALOGUES["ferny"], st2).said().contains("not forgotten"), "Ferny remembers being confronted")

## Ponies off the Tether: the notice, Brannock, three clues in any order, the thieves, leading
## the ponies home, and all three endings with their echoes.
func test_ponies_off_the_tether() -> void:
	var P := QuestBook.P
	var outcomes := {}
	for ending: String in ["home", "rangers", "cloak"]:
		var st := QuestState.new(QuestBook.QUESTS)
		_talk(st, "pony_notice", [])
		check(st.check({"flag": "read_pony_notice"}), "the notice is read")
		_talk(st, "brannock", ["read your notice", "I will find them"])
		check(st.check({"quest": P, "stage": "start"}), "Brannock starts the search")
		var order := ["clue_hood", "clue_oats", "clue_coin"] if ending == "home" else ["clue_coin", "clue_hood", "clue_oats"]
		for i in order.size():
			check(st.check({"quest": P, "stage": "start"}), "still searching before clue %d" % (i + 1))
			st.fire(QuestBook.TRIGGERS, "pickup", order[i])
		check(st.check({"quest": P, "stage": "clues"}), "three clues point to the Chetwood")
		check(st.check({"hasItem": "southern_coin"}), "the southern coin is kept")
		_talk(st, "brannock", ["Wait, and see" if ending == "cloak" else "Now, while"])
		check(st.check({"quest": P, "stage": "chase"}), "off after the ponies")
		st.fire(QuestBook.TRIGGERS, "cleared", "pony_thieves")
		st.fire(QuestBook.TRIGGERS, "enter", "brannock_stable")
		check(st.check({"quest": P, "stage": "chase"}), "no ponies, no homecoming")
		st.fire(QuestBook.TRIGGERS, "lead", "ponies")
		check(st.check({"quest": P, "stage": "lead"}), "leading the ponies")
		st.fire(QuestBook.TRIGGERS, "enter", "brannock_stable")
		check(st.check({"quest": P, "stage": "returned"}), "the ponies are home")
		var b := Dialogue.new(QuestBook.DIALOGUES["brannock"], st)
		var has_cloak: bool = b.options().any(func(o): return String(o.text).contains("dark cloak"))
		check(has_cloak == (ending == "cloak"), "only those who waited can ask about the man in the dark cloak")
		_say(b, {"home": "Keep them close", "rangers": "Lend them", "cloak": "dark cloak"}[ending])
		check(st.check({"quest": P, "done": true}), "%s ends the quest" % ending)
		outcomes[st.quests[P].outcome] = true
		check(st.echoes.size() == 1, "%s has an echo" % ending)
	check(outcomes.size() == 3, "all three endings reached (%s)" % [outcomes.keys()])
	# Brannock's stable stands on a free plot in Bree, touching no house and off the Road.
	var hm := heights()
	var houses := TownPlan.houses(hm)
	var st2 := TownPlan.brannock_stable(hm)
	check(not st2.is_empty(), "there is room for Brannock's stable")
	check(not TownPlan._overlaps(st2, houses) and TownPlan._fits_inside(st2), "the stable touches no house and stays inside the dike, off the Road")
	check(WorldLayout.is_inside_town(st2.pos), "the stable is in Bree")
	check(ResourceLoader.exists(Pony.MODEL), "the pony model exists")
	# A pony's coat takes its colour whether set before or after it enters the world (the bay was grey).
	var pony := Pony.new()
	get_root().add_child(pony)
	if not pony.is_node_ready():
		pony._ready()
	pony.setup(hm, Vector2(0, 0), 0.0, Color(0.62, 0.42, 0.3))
	var mi: MeshInstance3D = pony.find_children("*", "MeshInstance3D", true, false)[0]
	check((mi.get_active_material(0) as BaseMaterial3D).albedo_color.is_equal_approx(Color(0.62, 0.42, 0.3)), "the bay is bay")
	pony.free()

## Buckland as the books and Marcus's plan have it: Brandy Hall's three doors and about a hundred
## windows look west over the river from a hill that stands above the valley; Bucklebury lies behind
## it, all of it between the Brandywine and the Hay; the road, the ferry and the gate are joined up.
func test_buckland_from_the_plan() -> void:
	for mesh: ArrayMesh in [Shire.face_mesh(50.0, 10.5), Shire.hood_mesh(50.0, 10.5), Shire.face_mesh(3.0, 3.0), Shire.hood_mesh(3.0, 3.0)]:
		var arr := mesh.surface_get_arrays(0)
		var at: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var lit: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var order = arr[Mesh.ARRAY_INDEX]
		if order == null:
			order = range(at.size())
		var inside_out := 0
		for k in range(0, order.size(), 3):
			var out := (at[order[k + 2]] - at[order[k]]).cross(at[order[k + 1]] - at[order[k]])
			if out.length() > 0.0001 and out.dot(lit[order[k]]) < 0.0:
				inside_out += 1
		check(inside_out == 0, "a hole's turf is lit from outside (%d triangles are not)" % inside_out)
	var hm := heights()
	var hall: Dictionary = ShirePlan.holes().filter(func(h): return h.kind == "brandy_hall")[0]
	check(ShirePlan.hole_layout(hall).windows.size() in range(95, 110) and hall.doors == 3, "about a hundred windows and three great doors")
	var top := ShirePlan.buck_hill()
	check(hm.height(top.x, top.y) > hm.height(hall.pos.x - 60.0, hall.pos.y) + 12.0, "Buck Hill stands above its gardens")
	for h: Dictionary in VillagePlan.houses(hm, "bucklebury") + VillagePlan.holes().filter(func(o): return o.village == "bucklebury"):
		check(WorldLayout.in_buckland(h.pos) and WorldLayout.high_hay_x(h.pos.y) - h.pos.x > 12.0, "every house lies between the river and the Hay")
		check(h.pos.x > hall.pos.x - 15.0 and absf(h.pos.y - hall.pos.y) + maxf(0.0, h.pos.x - hall.pos.x) > 75.0, "Bucklebury lies round behind the Hall")
	for p: Vector2 in [ShirePlan.ferry_east(), OldForest.gate(), ShirePlan.VILLAGES.crickhollow.centre]:
		check(VillagePlan.way_distance(p) < 12.0, "a lane leads to the ferry, the gate in the Hay and Crickhollow (%.0f m)" % VillagePlan.way_distance(p))
	check(VillagePlan.ways().any(func(w): return w.village == "bucklebury" and w.id == "R4" and (WorldLayout.road_distance(w.pts[0]) < 6.0 or WorldLayout.road_distance(w.pts[-1]) < 6.0)), "Buckland's road leaves the East Road")

## Staddle, Combe and Archet, laid out from the plans: outside Bree, off the Road, their houses in
## rows facing the lanes, apart and reached by their doors, no trees in them, a farm at Archet's
## north edge for the wolves to come to, and all on the compass.
func test_villages_of_bree_land() -> void:
	var hm := heights()
	var fewest := {"archet": 45, "staddle": 10, "combe": 32, "hobbiton": 60, "bywater": 22, "michel_delving": 90, "bucklebury": 30}    # (the plans' 80, 5 and 60, drawn together)
	for id: String in VillagePlan.VILLAGES:
		var v: Dictionary = VillagePlan.VILLAGES[id]
		check(not WorldLayout.is_inside_town(v.centre) and WorldLayout.town_ellipse(v.centre) > 1.5, "%s lies outside Bree" % id)
		var hs := VillagePlan.houses(hm, id)
		check(hs.size() >= int(fewest[id]), "%s has its houses (%d)" % [id, hs.size()])
		var all := hs + VillagePlan.works(id)
		var stone := 0
		for i in all.size():
			var h: Dictionary = all[i]
			check(WorldLayout.road_distance(h.pos) > 10.0, "%s building %d is off the Road" % [id, i])
			check(TownPlan._slope_under(hm, h) <= 4.0, "%s building %d stands on gentle ground" % [id, i])
			check(not TownPlan.touches(h, all.slice(0, i), 0.0), "%s building %d touches no other" % [id, i])
			check(VillagePlan._off_ways(h), "%s building %d is off the lanes" % [id, i])
			check(Scatter.is_kept_clear(h.pos), "no tree grows in %s building %d" % [id, i])
			check(VillagePlan.wet_distance(id, h.pos) > float(h.size.y) * 0.5, "%s building %d is out of the water" % [id, i])
			if i < hs.size():
				check(TownPlan.door_steps(hm, h).size() <= 3, "%s house %d's door reaches the ground" % [id, i])
				stone += 1 if h.walls == "stone" else 0
		check(id == "combe" or stone == (1 if id == "hobbiton" else 0), "stone houses stand in Combe, not in %s (but for the mill)" % id)
		for f: Array in VillagePlan.fences(id):
			var m: Vector2 = (f[0] + f[1]) * 0.5
			check(VillagePlan.way_distance(m, 4.0) > 0.0, "no wall of %s crosses a lane" % id)
		for t: Dictionary in VillagePlan.trees(id):
			check(all.all(func(h): return TownPlan._near_box(h, t.pos) > 1.5), "no planted tree of %s grows in a house" % id)
		for c: Vector2 in WorldLayout.CAMPS.values():
			check(c.distance_to(v.centre) > 250.0, "%s is not beside a ruffians' camp" % id)
		check(Places.all().any(func(pl): return pl.id == id), "%s is on the compass" % id)
	var farm := VillagePlan.farm(hm)
	check(not farm.is_empty(), "Archet has a farm")
	var ground := VillagePlan.farm_ground(VillagePlan.houses(hm, "archet"))
	for h: Dictionary in VillagePlan.houses(hm, "archet") + VillagePlan.works("archet"):
		if h.kind != "farm":
			check(not TownPlan.touches(h, [ground], 0.0), "nothing stands in the farm's yard")
			if h.has("walls") and h.kind == "house":
				check((farm.pos as Vector2).y <= (h.pos as Vector2).y, "the farm is Archet's northernmost house")

## The lanes between the villages, the Road and the Greenway join, and a cart can climb them; in
## Combe the bridge spans the brook, whose water lies in its bed from the spring to the mere.
func test_village_lanes_and_combes_brook() -> void:
	var hm := heights()
	for w: Dictionary in VillagePlan.ways():
		var steep := 0.0
		for i in w.pts.size() - 1:
			var a: Vector2 = w.pts[i]
			var b: Vector2 = w.pts[i + 1]
			for k in int(a.distance_to(b) / 8.0):
				var p := a.lerp(b, k * 8.0 / a.distance_to(b))
				var q := p + (b - a).normalized() * 8.0
				if VillagePlan.wet_distance(w.village, p) > 14.0:
					steep = maxf(steep, absf(hm.height(q.x, q.y) - hm.height(p.x, p.y)) / 8.0)
		check(steep < (0.45 if w.kind == "path" else 0.36), "%s's %s %s can be climbed (steepest %.2f)" % [w.village, w.kind, w.id, steep])
	var line := VillagePlan.brook()
	var last := INF
	for p: Vector2 in line:
		var level := TerrainHeight.brook_level(p)
		check(level <= last, "the brook runs downhill")
		check(hm.height(p.x, p.y) < level - 0.2, "its bed at %s is under the water" % p)
		last = level
		for side: float in [-1.0, 1.0]:
			var bank := p + Vector2(side * 9.0, 0.0)
			if VillagePlan.water_distance(bank) > 5.0:
				check(hm.height(bank.x, bank.y) > level + 0.2, "and its bank at %s over it" % bank)
	var b := VillagePlan.bridge()
	check(not b.is_empty(), "Combe's lane crosses the brook on a bridge")
	for s: float in [-1.0, 1.0]:
		var e: Vector2 = b[0] + (b[1] as Vector2) * s * VillageWater.DECK_HALF
		check(hm.height(e.x, e.y) > TerrainHeight.brook_level(e) + 0.3, "both ends of the bridge stand on dry ground")
		check(VillagePlan.way_distance(e, 5.0) < 0.5, "and on the lane")
	for id: String in VillagePlan.VILLAGES:
		for f: Dictionary in DayPlan.load_days(id).get("folk", []):
			var kind: String = f.who.get("kind", "")
			check(kind != "hobbit" or id != "archet", "no hobbits live in Archet")
			check(kind == "hobbit" or id != "staddle", "Staddle's people are hobbits")
			check((kind == "shire") == (id in VillagePlan.SHIRE or FarmPlan.is_hobbits(id)), "and the Shire's are the Shire's own")
			for s: Dictionary in f.slots:
				for q: Dictionary in s.stops:
					for p: Vector2 in q.way:
						check(id != "combe" or VillagePlan.water_distance(p) > 0.3 or p.distance_to(b[0]) < 6.0, "nobody walks in the brook")

## The Wolves at Archet: Nat's ask, arriving at the farm, two rushes held, three things seen in
## any order, Nat's talk, and both endings with echoes.
func test_the_wolves_at_archet() -> void:
	var W := QuestBook.W
	var outcomes := {}
	for ending: String in ["road", "watch"]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.fire(QuestBook.TRIGGERS, "enter", "archet_farm")
		check(st.check({"quest": W, "notStarted": true}), "no wolves before Nat asks")
		_talk(st, "nat", ["Who is Will", "Let us go"] if ending == "road" else ["Let us go"])
		check(st.check({"quest": W, "stage": "go"}), "off to Archet with Nat")
		check(Dialogue.new(QuestBook.DIALOGUES["nat"], st).said().contains("Not now"), "Nat is busy while it goes on")
		st.fire(QuestBook.TRIGGERS, "enter", "archet_farm")
		check(st.check({"quest": W, "stage": "hold"}), "the wolves come when you reach the farm")
		st.fire(QuestBook.TRIGGERS, "cleared", "wolves_wave_2")
		check(st.check({"quest": W, "stage": "hold"}) or st.check({"quest": W, "stage": "search"}), "a cleared rush moves the hold on")
		var st2 := QuestState.new(QuestBook.QUESTS)
		st2.apply([{"quest": W, "stage": "hold"}])
		st2.fire(QuestBook.TRIGGERS, "cleared", "wolves_wave_1")
		check(st2.check({"quest": W, "stage": "hold"}) and st2.flags.has("wolves_wave_1"), "after the first rush comes the second")
		st2.fire(QuestBook.TRIGGERS, "cleared", "wolves_wave_2")
		check(st2.check({"quest": W, "stage": "search"}), "after the second rush, the farm is searched")
		for k: String in (["farm_dog", "farm_wolves", "farm_hoofprints"] if ending == "road" else ["farm_hoofprints", "farm_dog", "farm_wolves"]):
			check(st2.check({"quest": W, "stage": "search"}), "still searching")
			st2.fire(QuestBook.TRIGGERS, "pickup", k)
		check(st2.check({"quest": W, "stage": "talk"}), "three things seen: talk to Nat")
		var n := _talk(st2, "nat", ["The road"])
		_say(n, "Come with me" if ending == "road" else "Keep watching")
		check(st2.check({"quest": W, "done": true}), "%s ends the quest" % ending)
		outcomes[st2.quests[W].outcome] = true
		check(st2.echoes.size() == 1, "%s has an echo" % ending)
	check(outcomes.size() == 2, "both endings reached")

## The main tale waits for the hero (Marcus, 20 Dec 2026): the hours turn, but no canon moment
## comes on a date by itself, and the calendar never runs past the next beat until the hero leads
## to it. The beats keep the books' days and order.
func test_the_tale_waits_for_the_hero() -> void:
	var days := [[25, "September"], [28, "September"], [29, "September"], [30, "September"], [30, "September"], [30, "September"], [1, "October"], [2, "October"], [3, "October"], [4, "October"], [6, "October"], [7, "October"], [8, "October"], [11, "October"], [13, "October"], [20, "October"], [24, "October"], [25, "October"], [25, "December"], [24, "January"], [2, "February"], [17, "February"], [3, "March"], [20, "March"], [6, "April"], [24, "April"], [20, "June"], [24, "August"], [12, "October"], [1, "November"], [3, "November"], [6, "April"], [1, "May"], [22, "September"], [21, "September"], [29, "September"]]
	check(days.size() == Tale.DAY.size(), "every beat has its canon day")
	check(Tale.NAMES.size() == Tale.DAY.size() and Tale.NAMES.size() == Tale.HAVENS + 1, "every beat has a name and a day (new beats add both)")
	for i in Tale.DAY.size():
		check(Places.date(Tale.DAY[i]) == days[i], "%s falls on %s" % [Tale.NAMES[i], str(days[i])])
	check(SkyClock.new().day_of_year == int(CanonDays.START), "the clock starts on the hero's first day")
	check(QuestState.new().time == CanonDays.START, "the quests start on the hero's first day")
	# A month of idling: the hours turn, the calendar holds short of the riders' news.
	var st := QuestState.new(QuestBook.QUESTS)
	var clock := SkyClock.new()
	for k in 30 * 24:
		clock.day_cap = Tale.day_cap(Tale.beat(st))
		clock.advance(SkyClock.DAY_SECONDS / 24.0)
		if k % 97 == 0:
			check(Tale.next(st, clock.hour, true) == Tale.START, "idling never moves the tale")
	check(clock.day_of_year < Tale.DAY[Tale.STRANGERS], "the calendar never reaches the 28th on its own (%d)" % clock.day_of_year)
	check(clock.days_lived >= CanonDays.start_day() + 29, "but the days are lived (echoes, herds)")
	# Taking up Barliman's worry begins the next beat and turns the calendar to the 28th.
	_talk(st, "barliman", ["troubling", "find out"])
	check(Tale.next(st, 10.0, false) == Tale.STRANGERS, "Barliman's worry moves the tale on")
	check(Tale.begin(st, Tale.STRANGERS, clock.day_of_year) == Tale.DAY[Tale.STRANGERS], "the calendar turns to the 28th")
	check(Tale.next(st, 19.5, false) == Tale.STRANGERS, "the hobbits wait until the hero has dealt with the riders")
	st.quests["strangers"] = {"stage": "", "done": true, "outcome": "quiet"}
	check(Tale.next(st, 12.0, false) == Tale.STRANGERS, "they come at dusk, not at noon")
	check(Tale.next(st, 19.5, false) == Tale.HOBBITS, "at the next dusk four hobbits come in at the West-gate")
	Tale.begin(st, Tale.HOBBITS, Tale.DAY[Tale.STRANGERS])
	check(Tale.next(st, 3.0, false) == Tale.HOBBITS, "no raid until the hero has met the hobbits or Strider")
	st.flags["met_hobbits"] = true
	check(Tale.next(st, 3.0, false) == Tale.RAID, "then the raid comes in the small hours")
	Tale.begin(st, Tale.RAID, Tale.DAY[Tale.HOBBITS])
	st.flags["inn_raided"] = true
	check(Tale.next(st, 9.0, false) == Tale.RAID, "the hobbits do not leave while the hero is away")
	check(Tale.next(st, 9.0, true) == Tale.LEFT, "they set off when the hero comes by the Pony in the morning")
	for b in Tale.DAY.size():
		check(Tale.day_cap(b) >= Tale.DAY[b], "the calendar may stand on beat %d's own day" % b)
		if b + 1 < Tale.DAY.size() and Tale.DAY[b + 1] > Tale.DAY[b]:
			check(Tale.day_cap(b) < Tale.DAY[b + 1], "beat %d's day never comes round on its own" % (b + 1))
	# The rule everywhere: no quest, line or trigger hangs on a calendar date ("before"/"after").
	for path in ["res://core/quest_book.gd", "res://core/talk_book.gd"]:
		var src := FileAccess.get_file_as_string(path)
		check(not src.contains("{\"before\":") and not src.contains("{\"after\":"), "%s waits on the tale, not on dates" % path)

## Strangers on the Road: whenever the hero asks, until the hobbits come; Harry, Strider, the
## watch at dusk, Barliman's letter, and the three endings with echoes.
func test_strangers_on_the_road() -> void:
	var R := QuestBook.R
	var outcomes := {}
	for ending: String in ["pocket", "strider", "quiet"]:
		var st := QuestState.new(QuestBook.QUESTS)
		_talk(st, "barliman", ["Farewell"])
		_talk(st, "barliman", ["troubling", "find out"])
		check(st.check({"quest": R, "stage": "harry"}), "Barliman sends you to Harry")
		_talk(st, "harry", ["gate shut"])
		check(st.check({"quest": R, "stage": "strider"}), "Harry tells of the riders")
		_talk(st, "strider", ["Farewell"])
		_talk(st, "strider", ["two black riders", "keep watch"])
		check(st.check({"quest": R, "stage": "watch"}), "Strider says there will be more")
		st.time = floorf(st.time) + 12.0 / 24.0
		st.fire(QuestBook.TRIGGERS, "enter", "west_gate")
		check(st.check({"quest": R, "stage": "watch"}), "nothing to see at noon")
		st.time = floorf(st.time) + 19.5 / 24.0
		st.fire(QuestBook.TRIGGERS, "enter", "west_gate")
		check(st.check({"quest": R, "stage": "letter"}), "at dusk something black moves on the Road")
		_talk(st, "barliman", ["remembered", {"pocket": "own pocket", "strider": "Tell Strider", "quiet": "Say nothing"}[ending]])
		check(st.check({"quest": R, "done": true}), "%s ends the quest" % ending)
		outcomes[st.quests[R].outcome] = true
		check(st.echoes.size() == 1, "%s has an echo" % ending)
	check(outcomes.size() == 3, "all three endings reached")
	var late := QuestState.new(QuestBook.QUESTS)
	late.flags["tale"] = Tale.HOBBITS
	_talk(late, "barliman", ["Farewell"])
	check(not Dialogue.new(QuestBook.DIALOGUES["barliman"], late).options().any(func(o): return String(o.text).contains("troubling")), "once the hobbits are here, the time for that has passed")

## The Night of the Raid: the ostler only asks once the inn is raided; Ferny's friends caught; the
## halter brought back; the three endings with echoes. The hobbits each have something to say.
func test_the_night_of_the_raid() -> void:
	var RAID := QuestBook.RAID
	var outcomes := {}
	for ending: String in ["ponies", "follow", "ferny"]:
		var st := QuestState.new(QuestBook.QUESTS)
		check(Dialogue.new(QuestBook.DIALOGUES["ostler"], st).said().contains("penny a night"), "before the raid the ostler talks of stabling")
		st.flags["inn_raided"] = true
		_talk(st, "ostler", ["I will help"])
		check(st.check({"quest": RAID, "stage": "start"}), "off after Ferny's friends")
		st.fire(QuestBook.TRIGGERS, "cleared", "ferny_friends")
		check(st.check({"quest": RAID, "stage": "back"}) and st.check({"hasItem": "halter"}), "they run, leaving a halter")
		var o := _talk(st, "ostler", [])
		check(o.said().contains("Ranger"), "the ostler shows you the hobbits leaving with Strider")
		_say(o, {"ponies": "round up", "follow": "follow the hobbits", "ferny": "Bill Ferny"}[ending])
		check(st.check({"quest": RAID, "done": true}), "%s ends the quest" % ending)
		outcomes[st.quests[RAID].outcome] = true
		check(st.echoes.size() == 1, "%s has an echo" % ending)
	check(outcomes.size() == 3, "all three endings reached")
	for h: String in ["frodo", "sam", "merry", "pippin"]:
		check(QuestBook.DIALOGUES.has(h), "%s has something to say" % h)

## The Pony's common room: everything inside the walls, nothing overlapping, the door clear, and
## every person standing free and reachable from the door.
## Every inside (the Pony, the barrow) keeps to the same rules: everything inside the walls, nothing
## overlapping, a free place to arrive, the door in the front wall, everyone reachable and talkable.
func test_the_pony_inside() -> void:
	for plan: Dictionary in [InsidePlan.pony(), InsidePlan.barrow()]:
		_check_inside(plan)
	check(InsidePlan.DEPTH < -200.0, "insides lie far below the land")

func _check_inside(plan: Dictionary) -> void:
	var half := Vector2(plan.size.x, plan.size.z) * 0.5
	var things: Array = plan.things
	for i in things.size():
		var a: Dictionary = things[i]
		var ah := Vector2(a.size.x, a.size.z) * 0.5
		check(absf(a.at.x) + ah.x <= half.x + 0.01 and absf(a.at.y) + ah.y <= half.y + 0.01, "%s %d is inside the walls" % [a.kind, i])
		for j in range(i + 1, things.size()):
			var b: Dictionary = things[j]
			var bh := Vector2(b.size.x, b.size.z) * 0.5
			var overlap: bool = absf(a.at.x - b.at.x) < ah.x + bh.x - 0.01 and absf(a.at.y - b.at.y) < ah.y + bh.y - 0.01
			check(not overlap, "%s %d and %s %d do not overlap" % [a.kind, i, b.kind, j])
	check(not InsidePlan.blocked(plan, plan.arrive), "you arrive standing free inside the door")
	check(absf(plan.door.y - half.y) < 0.01, "the door is in the front wall")
	for who: String in plan.people:
		var p: Dictionary = plan.people[who]
		check(not InsidePlan.blocked(plan, p.at), "%s stands free" % who)
		check(InsidePlan.reachable(plan, plan.arrive, p.at), "%s can be reached from the door" % who)
		check(QuestBook.DIALOGUES.has(who), "%s has a talk" % who)
	for key in ["gold", "cold"]:
		if plan.has(key):
			check(InsidePlan.reachable(plan, plan.arrive, (plan[key] as Vector2) + Vector2(0.0, 1.6)), "%s: the %s can be reached from the door" % [plan.name, key])

## The Bonfire Glade: inside the Old Forest, a short walk from the gate in the Hay; no tree grows in
## it or on the path to it; its burnt places lie inside it; it is on the compass. And every barrow
## has a standing stone on its crown.
func test_the_bonfire_glade() -> void:
	var g := OldForest.glade()
	check(WorldLayout.old_forest(g) > 0.9, "the glade is in the Old Forest")
	var gate := OldForest.gate()
	check(g.x > gate.x and g.distance_to(gate) < 160.0, "east of the Hay, a short walk in from its gate")
	var pts := OldForest.path()
	check(pts[0].distance_to(gate) < 6.0 and pts[pts.size() - 1].distance_to(g) < 1.0, "the path runs from the gate to the glade")
	for i in 40:
		check(Scatter.is_kept_clear(OldForest.glade() + Vector2(cos(i), sin(i)) * (OldForest.GLADE_RADIUS - 1.0)), "nothing grows in the glade")
	for q in pts:
		check(Scatter.is_kept_clear(q), "nothing grows on the path")
	check(not Scatter.is_kept_clear(g + Vector2(0.0, OldForest.GLADE_RADIUS + 25.0)), "the forest closes round the glade")
	for b: Array in OldForest.burns():
		check((b[0] as Vector2).distance_to(g) + float(b[1]) < OldForest.GLADE_RADIUS, "the burnt ground lies inside the glade")
	check(Places.all().any(func(p): return p.id == "bonfire_glade"), "the glade is on the compass")
	var stones := FallenBarrow.crown_stones()
	check(stones.size() == WorldLayout.BARROWS.size(), "a standing stone on every barrow")
	check(stones == FallenBarrow.crown_stones(), "the same every run")
	var built := BonfireGlade.new()
	built.setup(heights())
	check(built.find_children("*", "StaticBody3D", true, false).size() >= 8, "logs and stumps are solid")
	built.free()

## The barrow with the fallen door-stone: its door at the foot of its mound facing the Road, the
## fallen stone in front but not in the way, by day only; inside, the gold is a choice (take it and
## something wakes; leave it and it lets you go), and Nob's tale or the barrow itself starts it.
func test_the_fallen_door_stone() -> void:
	var hm := heights()
	check(WorldLayout.BARROWS.has(FallenBarrow.MOUND), "the barrow is one of the barrows on the downs")
	check(WorldLayout.downs(FallenBarrow.MOUND, WorldLayout.BARROW_DOWNS, WorldLayout.BARROW_DOWNS_RADII) > 0.2, "on the downs")
	var nearest := INF
	for b: Vector2 in WorldLayout.BARROWS:
		nearest = minf(nearest, WorldLayout.road_distance(b))
	check(is_equal_approx(WorldLayout.road_distance(FallenBarrow.MOUND), nearest), "the nearest barrow to the Road, as Nob says")
	var d := FallenBarrow.door()
	var inward := hm.height(FallenBarrow.MOUND.x, FallenBarrow.MOUND.y) - hm.height(d.x, d.y)
	check(inward > 1.5, "the mound rises behind the door (%.1f m)" % inward)
	var to_road := WorldLayout.road_distance(d + FallenBarrow.forward() * 20.0) < WorldLayout.road_distance(d)
	check(to_road, "the door faces toward the Road")
	var out := FallenBarrow.outside()
	check(out.distance_to(FallenBarrow.fallen_stone()) > 1.3, "you come out clear of the fallen stone")
	check(out.distance_to(d) > 1.5 and out.distance_to(FallenBarrow.MOUND) > FallenBarrow.DOOR_OUT, "and out in front of the door")
	var house := FallenBarrow.house(hm)
	check(absf((house.out as Vector3).y - hm.height(out.x, out.y)) < 0.01, "on the ground")
	check(FallenBarrow.open_at(12.0) and not FallenBarrow.open_at(22.0) and not FallenBarrow.open_at(3.0), "by day only")
	# The story: from Nob, or from walking in; the gold either way.
	for path in [["Take the gold", "took"], ["Leave it", "left"]]:
		var st := QuestState.new(QuestBook.QUESTS)
		_talk(st, "nob", ["old mounds", "I might go"])
		check(st.check({"quest": "fallen_door", "stage": "seek"}) and st.check({"hasItem": "apple"}), "Nob's tale starts the search (and an apple)")
		st.fire(QuestBook.TRIGGERS, "enter", "fallen_barrow")
		check(st.check({"quest": "fallen_door", "stage": "inside"}), "inside the barrow")
		_talk(st, "barrow_gold", [path[0]])
		check(st.check({"quest": "fallen_door", "outcome": path[1]}), "the gold: %s" % path[1])
		check(st.flags.has("barrow_gold_done") and st.flags.has("barrow_took") == (path[1] == "took") and (st.gold > 0) == (path[1] == "took"), "the choice is kept")
	var walk_in := QuestState.new(QuestBook.QUESTS)
	walk_in.fire(QuestBook.TRIGGERS, "enter", "fallen_barrow")
	check(walk_in.check({"quest": "fallen_door", "stage": "inside"}), "walking in without Nob's tale starts it too")
	walk_in.apply([{"quest": "fallen_door", "complete": "left"}])
	walk_in.fire(QuestBook.TRIGGERS, "enter", "fallen_barrow")
	check(walk_in.check({"quest": "fallen_door", "outcome": "left"}), "going in again changes nothing")
	# Built: the inside has its gold on the bier; the outside has its stones.
	var ins := Inside.new()
	ins.setup(InsidePlan.barrow(), house, hm)
	check(ins.get_node_or_null("Gold") != null, "gold on the bier")
	check(ins.find_children("*", "OmniLight3D", true, false).size() == 1, "one cold glimmer, no lamps")
	ins.free()
	var door := FallenBarrowDoor.new()
	door.setup(hm)
	check(door.find_children("*", "StaticBody3D", true, false).size() >= 6, "the stones are solid")
	door.free()

func test_dialogue_rules() -> void:
	for who: String in QuestBook.DIALOGUES:
		var dd: Dictionary = QuestBook.DIALOGUES[who]
		for nid: String in dd.nodes:
			var n: Dictionary = dd.nodes[nid]
			check(String(n.get("text", "")) != "", "%s.%s says something" % [who, nid])
			var byes := 0
			for o: Dictionary in n.get("options", []):
				if o.has("next"):
					check(dd.nodes.has(o.next), "%s.%s: \"%s\" leads to an answer" % [who, nid, o.text])
				if Dialogue.is_goodbye(o) and not o.has("cond"):
					byes += 1
			check(byes <= 1, "%s.%s has one way to say goodbye" % [who, nid])
		for e: Dictionary in dd.entries:
			check(dd.nodes.has(e.node), "%s starts at a real node" % who)
	# Asked questions are greyed and listed after new ones; goodbye last.
	var st := QuestState.new(QuestBook.QUESTS)
	var d := _talk(st, "barliman", ["What news", "Tell me about the Rangers", "Bree itself"])
	var opts := d.options()
	check(String(opts[-1].text) == "Farewell.", "goodbye is last")
	check(opts.any(func(o): return o.asked), "a heard-out question is marked")
	var seen_old := false
	for o: Dictionary in opts:
		if o.asked:
			seen_old = true
			check(String(o.text).ends_with("(asked)"), "asked questions say so")
		elif o.text != "Farewell.":
			check(not seen_old, "new questions come before asked ones")

func test_trouble_on_the_archet_road() -> void:
	var outcomes := {}
	# 1. Fight: kill Ulbert, take the box.
	var st := QuestState.new(QuestBook.QUESTS)
	_talk(st, "barliman", ["worried", "I will get it back"])
	check(st.check({"quest": QuestBook.Q, "stage": "start"}), "Barliman starts the quest")
	_talk(st, "wat", ["I'll find them"])
	check(st.check({"quest": QuestBook.Q, "stage": "camp_known"}), "Wat tells you where the camp is")
	st.fire(QuestBook.TRIGGERS, "enter", "ulbert_camp")
	check(st.check({"quest": QuestBook.Q, "stage": "found_camp"}), "finding the camp moves the quest on")
	st.fire(QuestBook.TRIGGERS, "kill", "ulbert")
	st.fire(QuestBook.TRIGGERS, "pickup", "strongbox")
	_talk(st, "barliman", ["Ulbert, is dead"])
	outcomes[st.quests[QuestBook.Q].outcome] = true
	check(st.gold == 25 and not st.check({"hasItem": "strongbox"}), "paid, and the box handed over")
	check(st.echoes.size() == 1, "the ending's echo waits for its day")
	st.time += 3.5
	check(st.due_echoes().size() == 1 and st.echoes.is_empty(), "the echo comes days later")
	check(Dialogue.new(QuestBook.DIALOGUES["wat"], st).said().contains("hero"), "Wat thanks you afterwards")
	# 2. Sneak: take the box unseen.
	st = QuestState.new(QuestBook.QUESTS)
	_talk(st, "barliman", ["worried", "I will get it back"])
	st.fire(QuestBook.TRIGGERS, "pickup", "strongbox")
	_talk(st, "barliman", ["slipped in"])
	outcomes[st.quests[QuestBook.Q].outcome] = true
	# 3. Seen stealing and ran for it.
	st = QuestState.new(QuestBook.QUESTS)
	_talk(st, "barliman", ["worried", "worth to you", "Then I will"])
	st.fire(QuestBook.TRIGGERS, "pickup", "strongbox")
	st.fire(QuestBook.TRIGGERS, "seen", "strongbox_thief")
	var b := Dialogue.new(QuestBook.DIALOGUES["barliman"], st)
	check(not b.options().any(func(o): return String(o.text).contains("slipped in")), "you cannot claim you were unseen when you were seen")
	_say(b, "outran them")
	outcomes[st.quests[QuestBook.Q].outcome] = true
	# 4. Face him down after cutting down one of his men.
	st = QuestState.new(QuestBook.QUESTS)
	_talk(st, "barliman", ["worried", "I will get it back"])
	var u := _talk(st, "ulbert", ["I want Wat"])
	check(not u.options().any(func(o): return String(o.text).contains("what I did")), "no facing him down before you have shown your blade")
	st.fire(QuestBook.TRIGGERS, "kill", "ulbert_man")
	u = _talk(st, "ulbert", ["I want Wat", "what I did", "letter"])
	check(st.check({"hasItem": "ulbert_letter"}), "you can make him give up his letter")
	_talk(st, "barliman", ["persuaded them"])
	outcomes[st.quests[QuestBook.Q].outcome] = true
	# 5. Buy the box.
	st = QuestState.new(QuestBook.QUESTS)
	st.gold = 20
	_talk(st, "barliman", ["worried", "I will get it back"])
	_talk(st, "ulbert", ["I want Wat", "fifteen pennies"])
	check(st.gold == 5 and st.check({"hasItem": "strongbox"}), "fifteen pennies buy the box")
	# 6. Sell out.
	st = QuestState.new(QuestBook.QUESTS)
	_talk(st, "barliman", ["worried", "I will get it back"])
	_talk(st, "ulbert", ["Who are you working for", "About that carter", "forget I ever found you", "Agreed"])
	outcomes[st.quests[QuestBook.Q].outcome] = true
	check(st.gold == 10, "Ulbert pays you to keep quiet")
	for o: String in QuestBook.QUESTS[QuestBook.Q].outcomes:
		check(outcomes.has(o), "every ending can be reached: %s" % o)
		check(QuestBook.QUESTS[QuestBook.Q].echoes.has(o), "every ending has an echo: %s" % o)
	check(st.journal().size() == 1 and st.journal()[0].done, "the journal lists the quest as done")


# The Windows build has to fit the shared folder (about 500 MB per file). People
# textures saved lossless doubled it, so every texture under assets/people must be
# imported GPU-compressed (VRAM), and every normal map as a normal map.
func test_people_textures_are_gpu_compressed() -> void:
	var dir := "res://assets/people/"
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".import") or f.ends_with(".glb.import"):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(dir + f) != OK or cfg.get_value("remap", "importer", "") != "texture":
			continue
		n += 1
		check(int(cfg.get_value("params", "compress/mode", 0)) == 2, "%s is VRAM compressed" % f)
		# Models carry only the skin made for their own body; every other picture is shared.
		if f.ends_with(".png.import") or f.ends_with(".jpg.import"):
			check(f.contains("_skin_") or f.contains("skinned") or f == "skin_pores_nor.png.import", "%s is a skin picture (others are shared)" % f)
		# Skin maps stay small (the build must fit in one download): pores and furrows come from
		# the shared tile. The skin normal maps the person maker writes are all but flat (under one
		# step in 255 of tilt, measured 23 Dec 2026), so 256 pixels lose nothing; 512 for roughness.
		if f.contains("_skin_rough"):
			check(int(cfg.get_value("params", "process/size_limit", 0)) == 512, "%s is at most 512 pixels" % f)
		elif f.contains("_skin_nor"):
			check(int(cfg.get_value("params", "process/size_limit", 0)) == 256, "%s is at most 256 pixels" % f)
		elif f.contains("_skin_"):
			check(int(cfg.get_value("params", "process/size_limit", 0)) == 1024, "%s is at most 1024 pixels" % f)
		if f.contains("_nor."):
			check(int(cfg.get_value("params", "compress/normal_map", 0)) == 1, "%s imports as a normal map" % f)
	check(n > 100, "found the people textures (%d)" % n)


## Nat fights beside you at the Archet farm and the wolves may go for him: the nearest one standing,
## no wolf flitting between the two, one wolf on him at a time, and never a fallen man.
func test_wolves_can_go_for_nat() -> void:
	var hero := Vector2(0, 0)
	var nat := Vector2(10, 0)
	check(Prey.pick(Vector2(9, 1), hero, [[nat, true]], Prey.HERO, [0]) == 0, "a wolf beside Nat goes for Nat")
	check(Prey.pick(Vector2(1, 1), hero, [[nat, true]], Prey.HERO, [0]) == Prey.HERO, "a wolf beside the hero stays on the hero")
	check(Prey.pick(Vector2(9, 1), hero, [[nat, false]], Prey.HERO, [0]) == Prey.HERO, "a fallen Nat is left alone")
	check(Prey.pick(Vector2(9, 1), hero, [[nat, false]], 0, [0]) == Prey.HERO, "a wolf on Nat turns to the hero once he falls")
	check(Prey.pick(Vector2(9, 1), hero, [[nat, true]], Prey.HERO, [1]) == Prey.HERO, "only one wolf at a time on Nat")
	check(Prey.pick(Vector2(4, 0), hero, [[nat, true]], Prey.HERO, [0]) == Prey.HERO, "a wolf keeps to the hero unless Nat is clearly nearer")
	check(Prey.pick(Vector2(6, 0), hero, [[nat, true]], 0, [0]) == 0, "and keeps to Nat the same way")
	check(Prey.pick(Vector2(-3, 0), hero, [[nat, true]], 0, [0]) == Prey.HERO, "but turns when the hero is much nearer")
	# Bitten until he falls; a fighter at no health is down, and then takes no more.
	var f := Fighter.new()
	f.health = 60.0
	f.health_max = 60.0
	var bites := 0
	while f.act != Fighter.Act.DOWN and bites < 50:
		f.receive(Fighter.Blow.QUICK, 9.0)
		f.update(2.0)
		bites += 1
	check(f.act == Fighter.Act.DOWN and bites >= 3, "Nat takes a few bites before he falls (%d)" % bites)
	check(not f.receive(Fighter.Blow.QUICK, 9.0).hit, "a fallen Nat is not bitten again")
	# The whole fight (wolves running in, one going for Nat, the bites) needs a running scene
	# tree: godot --headless --path . --script res://tools/ally_fight_check.gd


## Blades of grass take the colour of the ground they stand on (they looked like dark weeds on a lime
## green lawn, 23 Dec 2026), and all the grass together stays as cheap to draw as Marcus asked.
func test_grass_belongs_to_its_ground() -> void:
	var blades := FileAccess.get_file_as_string("res://shaders/grass.gdshader")
	var ground := FileAccess.get_file_as_string("res://shaders/terrain.gdshader")
	for src: String in [blades, ground]:
		check(src.contains('#include "res://shaders/meadow.gdshaderinc"') and src.contains("meadow_tone("), "blades and ground share one meadow colour")
	for reading: String in ["p * 0.0021", "p * 0.013 + vec2(0.37, 0.71)"]:
		check(blades.contains(reading) and ground.contains(reading), "read at the same spots of the same noise (%s)" % reading)
	# Blades and leaves are cards seen from both sides: the side turned over must not go dark.
	for src: String in [blades, FileAccess.get_file_as_string("res://shaders/leaves.gdshader")]:
		check(src.contains("if (!FRONT_FACING) {\n\t\tNORMAL = -NORMAL;"), "both sides of a card are lit alike")
	# The shared mean colour is the ground picture's own mean under its tint.
	var img := (load("res://assets/textures/leafy_grass/leafy_grass_diff.jpg") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var mean := Vector3.ZERO
	var step := maxi(1, img.get_width() / 64)
	var count := 0
	for y in range(0, img.get_height(), step):
		for x in range(0, img.get_width(), step):
			var c := img.get_pixel(x, y).srgb_to_linear()
			mean += Vector3(c.r, c.g, c.b)
			count += 1
	mean /= count
	var t := _shader_vec3(ground, "grass_tint")
	var tint := Color(t.x, t.y, t.z).srgb_to_linear()
	var meadow := _shader_vec3(FileAccess.get_file_as_string("res://shaders/meadow.gdshaderinc"), "MEADOW")
	var seen := Vector3(mean.x * tint.r, mean.y * tint.g, mean.z * tint.b)
	check(seen.distance_to(meadow) < 0.03, "the blades' ground colour is the ground's (%s, %s)" % [seen, meadow])
	# Cheap: fewer triangles in all than the 1.7 million of the build Marcus tried, flowers included.
	var hm := Image.create(4, 4, false, Image.FORMAT_L8)
	var field := GrassField.new()
	field.setup(heights(), ImageTexture.create_from_image(hm), ImageTexture.create_from_image(hm))
	var tris := 0
	var ferns := field._ferns.multimesh
	check(ferns.instance_count * ferns.mesh.surface_get_array_index_len(0) / 3 < 270000, "the ferns are light to draw")
	for f in field._fields:
		if f == field._ferns:   # drawn only when a wood is near
			continue
		tris += f.multimesh.instance_count * f.multimesh.mesh.surface_get_array_index_len(0) / 3 if f.multimesh.mesh.surface_get_array_index_len(0) > 0 else f.multimesh.instance_count * f.multimesh.mesh.surface_get_array_len(0) / 3
	check(tris > 500000 and tris < 1700000, "all the grass and flowers are %d triangles" % tris)
	field.set_blooms(false)
	check(float(field._mats[2].get_shader_parameter("bloom")) == 0.0 and field._mats[2].get_shader_parameter("flowers"), "no wild flowers out of season")
	field.free()

## pow() of a number below 0 is no number at all, and the glow spreads one such dot into a white
## orb. So whatever goes into pow() in a shader is first held at 0 or above.
func test_shaders_never_flash_white() -> void:
	var pows := RegEx.create_from_string("pow\\(\\s*(max\\(|abs\\(|clamp\\(|\\w+)")
	var seen := 0
	for file in DirAccess.get_files_at("res://shaders"):
		if not (file.ends_with(".gdshader") or file.ends_with(".gdshaderinc")):
			continue
		var src := FileAccess.get_file_as_string("res://shaders/" + file)
		for m in pows.search_all(src):
			seen += 1
			var base := m.get_string(1)
			var held := base.ends_with("(") or src.contains("float %s = clamp(" % base) or src.contains("float %s = max(" % base)
			check(held, "%s: pow(%s...) can never be given a number below 0" % [file, base])
	check(seen >= 5, "the shaders' powers were found")


func _shader_vec3(src: String, name: String) -> Vector3:
	var rx := RegEx.create_from_string("vec3 " + name + "[^=]*= vec3\\(([0-9.]+), ([0-9.]+), ([0-9.]+)\\)")
	var m := rx.search(src)
	return Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3))) if m else Vector3.ZERO


## Bree's houses (Marcus asked for better graphics, 23 Dec 2026): weathered grey stone and old oak
## instead of brick red and orange, dark slates instead of white, and all of it cheap to draw. What
## stands in the yards never blocks a door.
func test_houses_are_of_stone_and_oak() -> void:
	for n: String in ["stacked_stone_wall", "oak_wood_planks"]:
		var img := (load("res://assets/textures/%s/%s_diff.jpg" % [n, n]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(8, 8, Image.INTERPOLATE_TRILINEAR if img.has_mipmaps() else Image.INTERPOLATE_BILINEAR)
		var sum := Color(0, 0, 0)
		for y in 8:
			for x in 8:
				sum += img.get_pixel(x, y)
		check(sum.r < sum.b * 1.5, "%s is not red or orange (%.2f to %.2f)" % [n, sum.r / 64, sum.b / 64])
	var bree := Bree.new()
	bree.hm = heights()
	bree._make_materials()
	check((bree._mats["slate"] as StandardMaterial3D).albedo_color.get_luminance() < 0.6, "slate roofs are dark")
	for k: String in ["stone", "plaster", "thatch", "straw", "slate", "yard"]:
		check((bree._mats[k] as StandardMaterial3D).vertex_color_use_as_albedo, "%s shows each house's own shade" % k)
	var houses := TownPlan.houses(heights())
	bree._build(houses)
	var tris := 0
	for c in bree.get_children():
		if c is MeshInstance3D:
			for i in (c as MeshInstance3D).mesh.get_surface_count():
				var arr := (c as MeshInstance3D).mesh.surface_get_arrays(i)
				tris += ((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arr[Mesh.ARRAY_INDEX] else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	check(tris > 50000 and tris < 520000, "all of Bree's houses are %d triangles" % tris)
	var hearths := bree.get_children().filter(func(c: Node) -> bool: return c is GPUParticles3D).size()
	check(hearths > houses.size() * 0.4 and hearths < houses.size(), "most houses have a fire lit: %d of %d chimneys smoke" % [hearths, houses.size()])
	check(bree._greens.size() == 2 and bree._yard_bodies.size() == 1, "greenery and yard things stand apart")
	bree.set_quality(0)
	check(bree._greens.all(func(g: GeometryInstance3D) -> bool: return not g.visible), "Low leaves them out")
	check(bree._yard_bodies[0].process_mode == Node.PROCESS_MODE_DISABLED, "and nothing unseen stands in the way")
	bree.set_quality(2)
	check(bree._greens.all(func(g: GeometryInstance3D) -> bool: return g.visible and g.visibility_range_end > 0.0), "the rest show them from near by")
	var solids := bree._yard_bodies[0].get_children()
	check(solids.size() > 30, "barrels, crates and firewood by the houses (%d)" % solids.size())
	for h: Dictionary in houses:
		var door := TownPlan.door_point(h)
		for b: CollisionShape3D in solids:
			var p := Vector2(b.position.x, b.position.z)
			if p.distance_to(door) < 2.0:
				check(false, "something stands in the way of a door at %s" % door)
	for b: CollisionShape3D in solids:
		check(WorldLayout.road_distance(Vector2(b.position.x, b.position.z)) > WorldLayout.ROAD_WIDTH * 0.5, "nothing left on the Road")
	bree.free()


## Hunting and the hearth (Marcus chose it after chapter 1): deer on the open land and boar in the
## Chetwood, never in Bree, the villages, by the Road or at the camps; they scent you later when
## you sneak; only a boar turns on you; dressing, cooking and eating.
func test_hunting_and_the_hearth() -> void:
	var hs := Quarry.herds()
	check(hs == Quarry.herds(), "the herds are the same every game")
	var kinds := {}
	for h: Dictionary in hs:
		var p: Vector2 = h.pos
		kinds[h.kind] = int(kinds.get(h.kind, 0)) + 1
		check(WorldLayout.town_ellipse(p) > 1.8 and not VillagePlan.near_village(p), "%s is away from Bree and the villages" % h.id)
		check(WorldLayout.road_distance(p) >= 60.0, "%s is off the Road" % h.id)
		for c: Vector2 in WorldLayout.CAMPS.values():
			check(p.distance_to(c) >= 120.0, "%s is away from the camps" % h.id)
		if h.kind == "boar":
			check(p.distance_to(WorldLayout.CHETWOOD_CENTRE) < WorldLayout.CHETWOOD_RADIUS, "%s roots in the Chetwood" % h.id)
	check(int(kinds.get("deer", 0)) >= 6 and int(kinds.get("boar", 0)) >= 3, "deer and boar both live in Bree-land %s" % kinds)
	check(Quarry.kind_at(WorldLayout.TOWN_CENTRE) == "", "no game in Bree")
	# Noticing: from 20 m a walking hunter is scented, a sneaking one is not.
	var a := 0.0
	var b := 0.0
	for i in 60:
		a = Quarry.notice("deer", a, 0.1, Vector2(20, 0), false)
		b = Quarry.notice("deer", b, 0.1, Vector2(20, 0), true)
	check(a >= Awareness.SEEN and b == 0.0, "sneaking keeps you unscented at 20 m (%.2f / %.2f)" % [a, b])
	check(not Quarry.turns_on_you("deer", true, 1.0), "a deer never turns on you")
	check(Quarry.turns_on_you("boar", true, 20.0) and Quarry.turns_on_you("boar", false, 2.0), "a hurt or cornered boar charges")
	check(not Quarry.turns_on_you("boar", false, 15.0), "an unhurt boar with room runs")
	var away := Quarry.flee_dir(Vector2(600, -500), Vector2(590, -500))
	check(away.x > 0.5, "a beast runs away from you")
	var into_town := Quarry.flee_dir(WorldLayout.TOWN_CENTRE + Vector2(0, -WorldLayout.TOWN_RADII.y * 1.85), WorldLayout.TOWN_CENTRE + Vector2(0, -WorldLayout.TOWN_RADII.y * 1.85 - 10.0))
	check(absf(into_town.x) > 0.3, "a beast fleeing toward Bree veers aside (%s)" % into_town)
	# Dressing, cooking, eating.
	var bag := {}
	for k: String in Quarry.gives("deer"):
		bag[k] = int(bag.get(k, 0)) + int(Quarry.gives("deer")[k])
	for k: String in Quarry.gives("boar"):
		bag[k] = int(bag.get(k, 0)) + int(Quarry.gives("boar")[k])
	check(bag.venison == 2 and bag.deer_hide == 1 and bag.boar_meat == 2, "a deer and a boar give meat and hides")
	var made := Quarry.cook(bag)
	check(made == {"roast_venison": 2, "roast_boar": 2} and not bag.has("venison") and bag.deer_hide == 1, "a hearth cooks the meat and leaves the hides")
	check(Quarry.cook(bag).is_empty(), "nothing raw left to cook")
	check(Quarry.best_meal(bag) == "roast_boar", "the most filling meal is eaten first")
	var meal := Quarry.eat(bag, "roast_boar")
	check(float(meal.heal) > 0.0 and float(meal.fed) > 0.0 and bag.roast_boar == 1, "a meal heals and feeds, and is gone")
	check(Quarry.list_words({"venison": 2, "deer_hide": 1}) == "two haunches of venison and a deer hide", "the bag reads well")
	var f := Fighter.new()
	f.breath = 0.0
	f.update(0.9)
	f.update(1.0)
	var plain := f.breath
	var g := Fighter.new()
	g.breath = 0.0
	g.breath_regen = Quarry.FED_BREATH
	g.update(0.9)
	g.update(1.0)
	check(g.breath > plain * 1.4, "fed, breath comes back faster (%.0f vs %.0f)" % [g.breath, plain])
	# Every fire and hearth offers cooking.
	var fire := Fire.new()
	fire._ready()
	var found := false
	for c in fire.get_children():
		if c is Usable and c.verb == "Cook at":
			found = true
	check(found, "a fire offers E to cook")
	fire.free()

## The Midgewater (chapter 2, 2 October): the plank way runs through the marsh on ground that holds,
## the lamps stand beside it, the midges cost breath off the lamps' smoke, the mud slows you, and
## Cobb Fenn's lamps quest runs through to both endings. Coming into the marsh moves the tale on.
func test_the_midgewater() -> void:
	var th := TerrainHeight.new()
	var level := th.marsh_level()
	var w := Marsh.way()
	check(w.size() >= 6, "the plank way has bends")
	var wet := 0
	for i in w.size() - 1:
		for k in 8:
			var p := w[i].lerp(w[i + 1], k / 8.0)
			wet += 1 if Marsh.in_marsh(p) else 0
			check(Marsh.on_way(p) and Marsh.speed_factor(p) == 1.0, "on the planks you walk at full speed")
	check(wet > (w.size() - 1) * 4, "most of the way runs through the marsh (%d)" % wet)
	var turns := 0
	for i in range(1, w.size() - 1):
		turns += 1 if absf((w[i] - w[i - 1]).angle_to(w[i + 1] - w[i])) > 0.2 else 0
	check(turns >= 4, "the way winds between pools, not ruler-straight")
	var hut_h := th.height(Marsh.hut().x, Marsh.hut().y) - level
	check(hut_h > -0.3 and hut_h < 1.5, "the hut stands on stilts at the water's edge (%.2f m above it)" % hut_h)
	check(Marsh.way_distance(Marsh.hut()) < 25.0 and Marsh.hut().distance_to(Marsh.hut_faces()) < 25.0, "close by the planks, its door looking out at them")
	check(Scatter.is_kept_clear(Marsh.hut()) and Scatter.is_kept_clear(Marsh.hut() + Vector2(8, -8)), "no tree grows in Cobb Fenn's yard")
	for i in w.size():
		check(Scatter.is_kept_clear(w[i]), "no tree grows on the plank way")
	for i in Marsh.lamp_count():
		var l := Marsh.lamp(i)
		check(Marsh.way_distance(l) > Marsh.WAY_HALF and Marsh.way_distance(l) < Marsh.FIRM + 1.0, "lamp %d stands beside the planks" % i)
		check(Marsh.in_marsh(l), "lamp %d is out in the marsh" % i)
	# The deep marsh off the way: slow, and the midges cost breath unless a lamp burns near.
	var deep := Vector2.ZERO
	var best := 0.0
	for x in range(-400, 480, 16):
		for z in range(-100, 400, 16):
			var p := WorldLayout.MIDGEWATER + Vector2(x, z)
			if not Marsh.on_way(p) and WorldLayout.marsh(p) > best:
				best = WorldLayout.marsh(p)
				deep = p
	check(Marsh.speed_factor(deep) < 0.8 and Marsh.speed_factor(deep) >= Marsh.WADE, "the deep mud drags at you (%.2f)" % Marsh.speed_factor(deep))
	check(Marsh.speed_factor(WorldLayout.MIDGEWATER + Vector2(0, -900)) == 1.0, "out of the marsh, the ground is firm")
	check(Marsh.breath_factor(deep, [false, false, false], false) == Marsh.BITTEN, "the midges bite in the marsh")
	check(Marsh.breath_factor(deep, [false, false, false], true) == 1.0, "a fire's smoke keeps them off")
	check(Marsh.breath_factor(Marsh.lamp(1), [false, true, false], false) == 1.0, "so does a lit lamp's")
	check(Marsh.breath_factor(Marsh.lamp(1), [true, false, true], false) == Marsh.BITTEN, "but not a lamp far off")
	check(Marsh.breath_factor(WorldLayout.MIDGEWATER + Vector2(0, -900), [], false) == 1.0, "no midges out of the marsh")
	var f := Fighter.new()
	check("breath_env" in f, "the fighter's breath answers to where he stands")
	# The tale: coming into the marsh after the grey rider's morning is the 2nd of October.
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.EAST
	check(Tale.next(st, 10.0, false) == Tale.EAST, "the tale waits on the Road")
	st.flags["in_marsh"] = true
	check(Tale.next(st, 10.0, false) == Tale.MARSH, "in the Midgewater it moves on")
	check(Places.date(Tale.DAY[Tale.MARSH]) == [2, "October"], "on the 2nd of October")
	# Cobb Fenn and his lamps: both endings, the tallow given and taken back.
	var outcomes := {}
	for ending: String in ["lit", "left"]:
		var q := QuestState.new(QuestBook.QUESTS)
		q.apply([{"quest": "marsh_lamps", "stage": "keeper"}])
		if ending == "left":
			_talk(q, "fenn", ["no time"])
		else:
			_talk(q, "fenn", ["I'll light them"])
			check(q.items.has("lamp_tallow") and q.check({"quest": "marsh_lamps", "stage": "lamps"}), "he gives you the tallow")
			var d := Dialogue.new(QuestBook.DIALOGUES["fenn"], q)
			check(d.options().size() == 1, "until the lamps burn he only reminds you")
			var lit := []
			for i in Marsh.lamp_count():
				check(Marsh.next_unlit(Marsh.lit_from(q.flags)) == i, "the lamps are lit in order along the way")
				q.apply([{"setFlag": "lamp_%d" % i}])
			check(Marsh.next_unlit(Marsh.lit_from(q.flags)) == -1, "all three burn")
			q.apply([{"quest": "marsh_lamps", "stage": "back"}])
			_talk(q, "fenn", ["Thank you"])
			check(not q.items.has("lamp_tallow"), "the tallow is used up")
		check(q.check({"quest": "marsh_lamps", "done": true}) and q.quests["marsh_lamps"].outcome == ending, "%s ends the lamps quest" % ending)
		outcomes[ending] = true
	check(outcomes.size() == 2, "both endings reached")
	check(QuestBook.QUESTS["marsh_lamps"].echoes.size() == 2, "both endings have an echo")

## Weathertop (chapter 2, 3 and 4 October): flashes over the crown on the night of the 3rd, seen
## only from far off to the west (the hero never joins that fight); the next morning the hero can
## climb and read the signs, and leaves the marked stone where it lies.
func test_lights_on_weathertop() -> void:
	var c := Weathertop.crown()
	check(Weathertop.in_view(WorldLayout.MIDGEWATER + Vector2(400, 50)), "the hill is in view from the east side of the Midgewater")
	check(not Weathertop.in_view(c + Vector2(-200, 0)), "not from its own slopes: the hero sees the fight only from far off")
	check(not Weathertop.in_view(c + Vector2(900, 0)), "nor from past it")
	check(not Weathertop.in_view(WorldLayout.west_gate()), "nor from Bree")
	check(Weathertop.on_crown(c) and not Weathertop.on_crown(c + Vector2(80, 0)), "the crown is the ring at the top")
	var lit := 0
	var dark_runs := 0
	var last := -1.0
	for k in 1200:
		var f := Weathertop.flash(k * 0.05)
		check(f >= 0.0 and f <= 1.0, "a flash is between dark and full")
		lit += 1 if f > 0.05 else 0
		if f == 0.0 and last > 0.0:
			dark_runs += 1
		last = f
	check(lit > 60 and lit < 700, "the flashes come and go (%d of 1200)" % lit)
	check(dark_runs > 10, "in bursts, with dark between")
	check(Weathertop.flash(12.34) == Weathertop.flash(12.34), "the same at the same moment")
	for k: String in Weathertop.SIGNS:
		var p := Weathertop.sign_at(k)
		check(p.distance_to(c) < WorldLayout.WEATHERTOP_SUMMIT or p.distance_to(WorldLayout.WEATHERTOP_DELL) < 20.0, "%s lies on the crown or in the dell" % k)
	# The tale: the marsh, then a night with the hill in view is the 3rd; the next morning the 4th.
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.MARSH
	st.flags["weathertop_in_view"] = true
	check(Tale.next(st, 14.0, false) == Tale.MARSH, "by day nothing is seen")
	check(Tale.next(st, 22.0, false) == Tale.LIGHTS, "at night the flashes come")
	st.flags.erase("weathertop_in_view")
	check(Tale.next(st, 22.0, false) == Tale.MARSH, "but only with the hill in view")
	st.flags["tale"] = Tale.LIGHTS
	check(Tale.next(st, 2.0, false) == Tale.LIGHTS, "the night goes on")
	check(Tale.next(st, 7.0, false) == Tale.SUMMIT, "the next morning it is over")
	check(Places.date(Tale.DAY[Tale.LIGHTS]) == [3, "October"] and Places.date(Tale.DAY[Tale.SUMMIT]) == [4, "October"], "the 3rd and the 4th of October")
	# The quest: lights, climb, search, and all three signs in any order.
	for order: Array in [["wt_scorch", "wt_stone", "wt_prints"], ["wt_prints", "wt_stone", "wt_scorch"], ["wt_stone", "wt_prints", "wt_scorch"]]:
		var q := QuestState.new(QuestBook.QUESTS)
		q.apply([{"quest": "weathertop_lights", "stage": "lights"}])
		q.fire(QuestBook.TRIGGERS, "enter", "weathertop_crown")
		check(q.check({"quest": "weathertop_lights", "stage": "lights"}), "climbing in the night of the flashes finds nothing yet")
		q.apply([{"quest": "weathertop_lights", "stage": "climb"}])
		q.fire(QuestBook.TRIGGERS, "enter", "weathertop_crown")
		check(q.check({"quest": "weathertop_lights", "stage": "search"}), "on the crown the search begins")
		for i in order.size():
			check(Weathertop.next_sign(q.flags) != "", "a sign is still to find")
			q.fire(QuestBook.TRIGGERS, "pickup", order[i])
			check(q.check({"quest": "weathertop_lights", "done": true}) == (i == order.size() - 1), "done after all three signs, not before")
		check(Weathertop.next_sign(q.flags) == "", "all signs found")
		check(q.quests["weathertop_lights"].outcome == "read_signs", "the signs are read")
		check(not q.items.has("wt_stone"), "the marked stone is left where it lies")
	check(QuestBook.QUESTS["weathertop_lights"].echoes.has("read_signs"), "an echo follows")

## Crouching lowers the eyes (Marcus, 20 Dec 2026: in first person the view did not come down).
## A crouch, still or moving, must actually bring the body down; a held clip that never blends in
## left the hero standing. Rule: no gait plays at rate 0, and the crouch brings the eyes down.
func test_crouching_lowers_the_eyes() -> void:
	for c: String in ["idle", "sneak_still", "sneak", "walk"]:
		check(Gait.rate(c, 0.0, SPEEDS) > 0.0 and Gait.rate(c, 0.0, {"sneak_still": 0.0, "sneak": 0.9}) > 0.0, "%s never plays at rate 0 (a stopped player stops its blend too)" % c)
	check(Gait.clip_of("sneak_still", {"sneak_still": 0.0}) == "sneak_still", "a model's own crouch is used")
	check(Gait.clip_of("sneak_still", {}) == "sneak", "else the sneak clip, held nearly still")
	# On the real hero model: the crouch's hips come well down from the idle's (the eyes ride on them).
	var model := (load("res://assets/people/hero.glb") as PackedScene).instantiate()
	var ap := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var hips := {}
	for clip: String in ["idle", "sneak_still", "sneak"]:
		var key := ""
		for lib in ap.get_animation_library_list():
			var k := "%s/%s" % [lib, clip] if lib != "" else clip
			if ap.has_animation(k):
				key = k
		check(key != "", "the hero has a %s clip" % clip)
		if key == "":
			continue
		var an := ap.get_animation(key)
		var lowest := INF
		for tr in an.get_track_count():
			if an.track_get_type(tr) == Animation.TYPE_POSITION_3D and String(an.track_get_path(tr)).ends_with(":Hips"):
				for k in 8:
					lowest = minf(lowest, an.position_track_interpolate(tr, an.length * k / 8.0).y)
		hips[clip] = lowest
	if hips.size() == 3:
		var drop: float = hips.idle - hips.sneak_still
		check(drop > 0.0, "crouching still brings the hips (and the eyes) down (%.2f in the model's units)" % drop)
		check(hips.sneak_still < hips.sneak, "lower still than creeping")
	model.free()

func _specs() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("res://tools/people/specs"):
		if f.ends_with(".json") and not f.begins_with("bare_"):      # (the hero's own body again, without boots)
			out[f.get_basename()] = JSON.parse_string(FileAccess.get_file_as_string("res://tools/people/specs/" + f))
	return out

func _looks() -> Dictionary:
	var out := {}
	for j in ["townsfolk", "brigands", "shirefolk", "children"]:
		for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/%s.json" % j)):
			out[e.name] = e
	var st: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for k: String in st:
		out[k] = st[k]
	return out

## Everyone looks different (Marcus, 20 Dec 2026: "each person should look completely different").
## Every face has its own shape on many axes, far from every other face; and no two people share
## more than four of hair style, hair colour, facial hair, complexion, eye colour and baldness.
func test_everyone_looks_different() -> void:
	var specs := _specs()
	var looks := _looks()
	var names := specs.keys()
	names.sort()
	for n: String in names:
		if n == "heroine":      # (a plain face to begin from: the player gives her one of her own)
			continue
		check((specs[n].get("targets", {}) as Dictionary).size() >= 50, "%s has a face of their own" % n)
	var feat := func(n: String) -> Array:
		var sp: Dictionary = specs[n]
		var c: Dictionary = sp.get("complexion", {})
		var facial := "beard" if sp.get("beard", 0.0) else "moustache" if sp.get("moustache", false) else "stubble" if c.get("stubble", 0.0) else "clean"
		var hair = looks[n].tints.hair if looks.has(n) else []
		return [sp.hair, str(hair), facial, str(c.get("tint", [])), sp.get("eye_color", ""), sp.get("bald", "")]
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: Dictionary = specs[names[i]].get("targets", {})
			var b: Dictionary = specs[names[j]].get("targets", {})
			var d := 0.0
			for k: String in a:
				d += absf(float(a[k]) - float(b.get(k, 0.0)))
			for k: String in b:
				if not a.has(k):
					d += absf(float(b[k]))
			var breed: bool = names[i].begins_with("orc_") and names[j].begins_with("orc_")      # (orcs are one ugly breed: a man must differ more from a man)
			check(d > (5.0 if breed else 12.0), "%s and %s have different faces (%.1f)" % [names[i], names[j], d])
			var fa: Array = feat.call(names[i])
			var fb: Array = feat.call(names[j])
			var same := 0
			for k in fa.size():
				same += 1 if fa[k] == fb[k] else 0
			check(same <= (5 if breed else 4), "%s and %s differ at a glance (%d alike)" % [names[i], names[j], same])

## Faces are plain and believable, never a heap of extremes: drawn wide on sixty axes at once, nearly
## everyone came out a caricature (23 Dec 2026). Each keeps a modest measure of every feature; only
## what the books say of a face may be strong. A troll may look like a troll.
func test_faces_are_believable() -> void:
	var specs := _specs()
	var fair := ["glorfindel", "elf_1", "elf_2", "elf_3", "elrond", "legolas", "boromir", "frodo"]
	for n: String in specs:
		if n.begins_with("orc_") or n in ["troll", "heroine"]:      # (no Man's face is asked of orcs and trolls; she is nearly the plain shape itself: too few features to measure)
			continue
		var sum := 0.0
		var count := 0
		var strong := 0
		for k: String in specs[n].get("targets", {}):
			if k.get_slice("/", 0) in ["eyes", "nose", "mouth", "chin", "cheek", "forehead", "eyebrows"]:
				var w := float(specs[n].targets[k])
				sum += w
				count += 1
				strong += 1 if w > 0.61 else 0
		check(count > 30 and sum / count < 0.38, "%s has no caricature of a face (%.2f)" % [n, sum / maxi(count, 1)])
		check(strong <= 8, "%s has few strong features (%d)" % [n, strong])
		if n in fair or float(specs[n].get("gender", 1.0)) < 0.5:
			check(sum / count < 0.26, "%s has a fair face (%.2f)" % [n, sum / maxi(count, 1)])


## The people of the books look as the books describe them (Marcus, 20 Dec 2026).
func test_canon_people_look_as_described() -> void:
	var sp := _specs()
	var lk := _looks()
	var t := func(n: String, target: String) -> float:
		return float((sp[n].targets as Dictionary).get(target + ".target.gz", 0.0))
	check(sp.barliman.get("bald", "") == "crown" and sp.barliman.weight >= 0.9 and sp.barliman.height < 0.4, "Barliman: short, fat and bald")
	check(float(sp.barliman.complexion.ruddy) > 1.5, "with a red face")
	check(sp.strider.height > 0.5 and sp.strider.weight < 0.5 and sp.strider.eye_color == "grey", "Strider: tall, lean, grey-eyed")
	check(sp.strider.hair == "long01" and lk.strider.tints.hair[0] < 0.7, "with shaggy dark hair (flecked with grey)")
	check(sp.gandalf.age >= 1.0 and float(sp.gandalf.beard) >= 0.25 and lk.gandalf.tints.beard[0] > 0.9 and sp.gandalf.get("hat", false), "Gandalf: old, a long white beard, a tall hat")
	check(t.call("frodo", "chin/chin-cleft-incr") > 0.5, "Frodo has a cleft chin")
	check(lk.frodo.scale > lk.sam.scale, "and is taller than some")
	check(t.call("southerner", "eyes/l-eye-height2-decr") > 0.6 and sp.southerner.complexion.tint[2] < 0.8, "the southerner is squint-eyed and sallow")
	check(sp.ferny.complexion.tint[0] < 0.8, "Bill Ferny is swarthy")
	check(lk.ostler.scale < 0.9 and sp.ostler.clothes.boots == "none", "Bob the ostler is a hobbit")
	for n: String in ["frodo", "sam", "merry", "pippin", "nob", "ostler"]:
		check(not sp[n].has("beard") and not sp[n].has("moustache") and not sp[n].complexion.has("stubble"), "%s, a hobbit, has no beard" % n)
		check(t.call(n, "ears/l-ear-shape-pointed") > 0.3, "%s's ears are a little pointed" % n)
	# Rivendell: Bilbo very old and white-haired; Elrond ageless and dark-haired, grey-eyed; Boromir
	# tall and dark-haired, grey-eyed; Gloin old, his long beard white; the Dwarves short and broad;
	# the Elves beardless.
	check(sp.bilbo.age >= 1.0 and lk.bilbo.tints.hair[0] > 1.3 and lk.bilbo.scale < 0.9, "Bilbo: a very old hobbit, white-haired")
	check(lk.elrond.tints.hair[0] < 0.5 and sp.elrond.eye_color == "grey" and sp.elrond.height > 0.6, "Elrond: tall, dark hair, grey eyes")
	check(lk.boromir.tints.hair[0] < 0.5 and sp.boromir.eye_color == "grey" and sp.boromir.height > 0.55, "Boromir: tall, dark-haired, grey-eyed")
	check(float(sp.gloin.beard) >= 0.25 and lk.gloin.tints.beard[0] > 0.9 and lk.gloin.tints.tunic[0] > 0.85, "Gloin: a long white beard, white garments")
	for n: String in ["gloin", "gimli"]:
		check(lk[n].scale < 0.85 and sp[n].muscle >= 0.9 and sp[n].has("beard"), "%s, a Dwarf, is short, broad and bearded" % n)
	for n: String in ["elrond", "legolas", "glorfindel", "elf_1", "elf_2", "elf_3"]:
		check(not sp[n].has("beard") and not sp[n].complexion.has("stubble"), "%s, an Elf, has no beard" % n)

## The dell under Weathertop (chapter 2, 6 and 7 October): the camp's fire at dusk, five black shapes
## up the slopes to its lip, fire, and away; the hero is held back by dread, never in that fight.
## Next morning the camp is empty and its signs can be read; two endings.
func test_the_dell_under_weathertop() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.SUMMIT
	st.flags["near_weathertop"] = true
	check(Tale.next(st, 19.0, false) == Tale.SUMMIT, "not before the hill's signs are read")
	st.apply([{"quest": "weathertop_lights", "stage": "search"}, {"quest": "weathertop_lights", "complete": "read_signs"}])
	check(Tale.next(st, 12.0, false) == Tale.SUMMIT, "nor by day")
	check(Tale.next(st, 19.0, false) == Tale.DELL_NIGHT, "at dusk near the hill: the camp in the dell")
	st.flags.erase("near_weathertop")
	check(Tale.next(st, 19.0, false) == Tale.SUMMIT, "but only near the hill")
	st.flags["tale"] = Tale.DELL_NIGHT
	check(Tale.next(st, 23.0, false) == Tale.DELL_NIGHT and Tale.next(st, 8.0, false) == Tale.DELL_MORNING, "the night, then the morning")
	check(Places.date(Tale.DAY[Tale.DELL_NIGHT]) == [6, "October"] and Places.date(Tale.DAY[Tale.DELL_MORNING]) == [7, "October"], "the 6th and the 7th")
	# The shapes: far out at first, up to the lip, a moment in, then gone far away.
	var lip_t := Weathertop.APPROACH + Weathertop.STAND * 0.5
	var end_t := Weathertop.APPROACH + Weathertop.STAND + Weathertop.FLARE + Weathertop.FLEE
	for i in Weathertop.WRAITHS:
		check(Weathertop.wraith_at(i, 0.0).distance_to(Weathertop.dell()) > 150.0, "shape %d is first seen far out" % i)
		check(absf(Weathertop.wraith_at(i, lip_t).distance_to(Weathertop.dell()) - Weathertop.LIP) < 0.5, "shape %d stands on the lip" % i)
		check(Weathertop.wraith_at(i, end_t).distance_to(Weathertop.dell()) > 250.0, "shape %d is gone far away" % i)
		var prev := Weathertop.wraith_at(i, 0.0)
		var fastest := 0.0
		for k in range(1, int(end_t * 4.0)):
			var q := Weathertop.wraith_at(i, k * 0.25)
			fastest = maxf(fastest, q.distance_to(prev) / 0.25)
			prev = q
		check(fastest < 9.0, "shape %d never jumps (%.1f m/s at most)" % [i, fastest])
		for j in range(i + 1, Weathertop.WRAITHS):
			check(Weathertop.wraith_at(i, lip_t).distance_to(Weathertop.wraith_at(j, lip_t)) > 2.0, "shapes %d and %d do not stand in each other" % [i, j])
	for ph: String in ["approach", "stand", "flare", "flee"]:
		check(Weathertop.night_phase({"approach": 10.0, "stand": lip_t, "flare": Weathertop.APPROACH + Weathertop.STAND + 1.0, "flee": end_t - 1.0}[ph]) == ph, "the night goes through %s" % ph)
	check(Weathertop.night_phase(end_t + 1.0) == "gone", "and they are gone")
	# Dread: none far off or when they are gone; holds the hero fast near the dell.
	var near := Weathertop.dell() + Vector2(-100, 0)
	check(Weathertop.dread(near, lip_t) == 1.0, "near the dell the dread holds the hero fast")
	check(Weathertop.dread(Weathertop.dell() + Vector2(-400, 0), lip_t) == 0.0, "far off there is none")
	check(Weathertop.dread(near, end_t + 1.0) == 0.0 and Weathertop.dread(near, -1.0) == 0.0, "nor before they come or after they go")
	var mid := Weathertop.dread(Weathertop.dell() + Vector2(-230, 0), lip_t)
	check(mid > 0.2 and mid < 0.8, "it grows as the hero comes nearer (%.2f)" % mid)
	var hero_src := FileAccess.get_file_as_string("res://world/hero.gd")
	check(hero_src.contains("(1.0 - 0.88 * dread)"), "the dread slows the hero's own legs")
	# The morning: both endings, the signs in any order.
	for felt: bool in [false, true]:
		var q := QuestState.new(QuestBook.QUESTS)
		q.apply([{"quest": "dell_night", "stage": "fire"}])
		if felt:
			q.flags["felt_dread"] = true
		q.fire(QuestBook.TRIGGERS, "enter", "weathertop_dell")
		check(q.check({"quest": "dell_night", "stage": "fire"}), "the dell is not searched while the camp is there")
		q.apply([{"quest": "dell_night", "stage": "morning"}])
		q.fire(QuestBook.TRIGGERS, "enter", "weathertop_dell")
		check(q.check({"quest": "dell_night", "stage": "search"}), "in the morning the search begins")
		for k: String in ["dell_withered", "dell_brands", "dell_prints"]:
			check(Weathertop.dell_sign_at(k).distance_to(Weathertop.dell()) < 25.0, "%s is in the dell" % k)
			check(not q.check({"quest": "dell_night", "done": true}), "not done before every sign")
			q.fire(QuestBook.TRIGGERS, "pickup", k)
		check(q.check({"quest": "dell_night", "done": true}) and q.quests["dell_night"].outcome == ("dread" if felt else "watched"), "the ending follows the dread (%s)" % felt)

## The Last Bridge (8 to 11 October): three black riders hold it and a dread keeps the hero back;
## the white rider of the Elves comes from the east, they fly west before him, he lays the stone
## and rides after them. The hero only watches, then looks at the stone and leaves it.
func test_the_last_bridge() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.DELL_MORNING
	st.flags["bridge_in_view"] = true
	check(Tale.next(st, 10.0, false) == Tale.DELL_MORNING, "not before the empty camp is read")
	st.apply([{"quest": "dell_night", "stage": "search"}, {"quest": "dell_night", "complete": "watched"}])
	check(Tale.next(st, 10.0, false) == Tale.BRIDGE_HELD, "then, in sight of the bridge: the riders hold it")
	st.flags.erase("bridge_in_view")
	check(Tale.next(st, 10.0, false) == Tale.DELL_MORNING, "but only in sight of it")
	st.flags["tale"] = Tale.BRIDGE_HELD
	st.flags["bridge_in_view"] = true
	check(Tale.next(st, 10.0, false) == Tale.BRIDGE_HELD, "not the same day: a night must pass")
	st.flags["bridge_waited"] = true
	check(Tale.next(st, 20.0, false) == Tale.BRIDGE_HELD, "nor at night")
	check(Tale.next(st, 10.0, false) == Tale.WHITE_RIDER, "the next day, watching: the white rider")
	st.flags.erase("bridge_in_view")
	check(Tale.next(st, 10.0, false) == Tale.BRIDGE_HELD, "only while the hero watches")
	check(Places.date(Tale.DAY[Tale.BRIDGE_HELD]) == [8, "October"] and Places.date(Tale.DAY[Tale.WHITE_RIDER]) == [11, "October"], "the 8th and the 11th")
	# The bridge itself: on the Road, over the river.
	var c := LastBridge.centre()
	check(WorldLayout.on_bridge(c), "the bridge's middle is on the deck")
	check(WorldLayout.river_distance(LastBridge.stone_at()) < 6.0 and WorldLayout.on_bridge(LastBridge.stone_at()), "the stone lies on the deck over the stream")
	for i in LastBridge.RIDERS:
		check(LastBridge.rider_post(i).distance_to(c) < 15.0, "rider %d keeps the bridge" % i)
		for j in range(i + 1, LastBridge.RIDERS):
			check(LastBridge.rider_post(i).distance_to(LastBridge.rider_post(j)) > 2.0, "riders %d and %d do not stand in each other" % [i, j])
	check(LastBridge.in_view(c + Vector2(-800, 0)) and not LastBridge.in_view(c + Vector2(-1500, 0)), "seen from the Road west of it, not from far off")
	# Dread while they hold it: fast near, none far.
	check(LastBridge.dread(c + Vector2(-60, 0), true) == 1.0, "near the bridge the dread holds the hero fast")
	check(LastBridge.dread(c + Vector2(-400, 0), true) == 0.0, "far off there is none")
	check(LastBridge.dread(c + Vector2(-60, 0), false) == 0.0, "nor once they are gone")
	# The 11th: he comes from the east; they fly west and off the Road; he halts, then follows.
	var end_t := LastBridge.GALLOP + LastBridge.HALT + LastBridge.BACK
	check(LastBridge.white_rider_at(0.0).x > c.x + 300.0, "the white rider is first seen far down the Road to the east")
	check(LastBridge.white_rider_at(LastBridge.GALLOP + 1.0).distance_to(c) < 3.0, "he halts on the bridge")
	check(LastBridge.white_rider_at(end_t).x < c.x - 150.0, "then rides away west after them (canon: he pursued them westward)")
	for ph: String in ["gallop", "halt", "pursue"]:
		check(LastBridge.phase({"gallop": 5.0, "halt": LastBridge.GALLOP + 1.0, "pursue": end_t - 1.0}[ph]) == ph, "the 11th goes through %s" % ph)
	check(LastBridge.phase(end_t + 1.0) == "gone" and LastBridge.phase(-1.0) == "waiting", "before and after")
	for i in LastBridge.RIDERS:
		check(LastBridge.rider_at(i, 0.0) == LastBridge.rider_post(i), "rider %d holds the bridge until he comes" % i)
		var gone := LastBridge.rider_at(i, LastBridge.GALLOP * 0.7 + LastBridge.ROUT)
		check(gone.x < c.x - 150.0 and gone.distance_to(c) > 250.0, "rider %d flies west, far away" % i)
		check(LastBridge.rider_at(i, LastBridge.GALLOP * 0.7).distance_to(LastBridge.white_rider_at(LastBridge.GALLOP * 0.7)) > 30.0, "rider %d is gone before he reaches them" % i)
	for path: String in ["white", "black0", "black1", "black2"]:
		var prev := LastBridge.white_rider_at(0.0) if path == "white" else LastBridge.rider_at(int(path.right(1)), 0.0)
		var fastest := 0.0
		for k in range(1, int(end_t * 4.0)):
			var q := LastBridge.white_rider_at(k * 0.25) if path == "white" else LastBridge.rider_at(int(path.right(1)), k * 0.25)
			fastest = maxf(fastest, q.distance_to(prev) / 0.25)
			prev = q
		check(fastest < 32.0, "%s never jumps: no faster than a galloping horse (%.1f m/s at most)" % [path, fastest])
	# The stone: only once he has laid it, looked at and left.
	var q := QuestState.new(QuestBook.QUESTS)
	q.apply([{"quest": "last_bridge", "stage": "held"}])
	q.fire(QuestBook.TRIGGERS, "pickup", "bridge_stone")
	check(not q.check({"quest": "last_bridge", "done": true}), "no stone before he lays it")
	q.apply([{"quest": "last_bridge", "stage": "stone"}])
	q.fire(QuestBook.TRIGGERS, "pickup", "bridge_stone")
	check(q.check({"quest": "last_bridge", "done": true}) and q.quests["last_bridge"].outcome == "token", "looked at, and left lying")
	check(q.items.is_empty(), "the hero does not take it: it is for the Ranger")
	var src := FileAccess.get_file_as_string("res://world/last_bridge_riders.gd")
	check(src.contains("dread_from[\"last_bridge\"]") and FileAccess.get_file_as_string("res://world/weathertop_night.gd").contains("dread_from[\"weathertop\"]"), "each dread is its own: neither clears the other")
	# No grass grows in the river: the grass shader follows the same line as WorldLayout.river_x.
	var grass := FileAccess.get_file_as_string("res://shaders/grass.gdshader")
	var layout := FileAccess.get_file_as_string("res://core/world_layout.gd")
	check(grass.contains("sin(p.y / 310.0) * 38.0 + sin(p.y / 97.0) * 9.0") and layout.contains("sin(z / 310.0) * 38.0 + sin(z / 97.0) * 9.0"), "no grass in the river (the shader keeps the river's line)")
	# The arches stay under the deck, with open waterways (none rise through the Road).
	var east := FileAccess.get_file_as_string("res://world/stone_bridge.gd")
	check(east.contains("var crown := deck_y - 1.0") and not east.contains("CylinderMesh"), "the bridge's arches are vaults under the deck")
	check(FileAccess.get_file_as_string("res://world/east_land.gd").contains("StoneBridge.build(") and FileAccess.get_file_as_string("res://world/west_land.gd").contains("StoneBridge.build("), "every road bridge is built the same way")
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	check(story.has("glorfindel") and story.has("wraith"), "the white rider and the black riders have their people")
	if story.has("glorfindel"):
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/people/specs/glorfindel.json"))
		var hair: Array = story.glorfindel.tints.hair
		# The tint lies over brown strands: judge the colour you see, bright and yellow, not orange.
		var seen := Color(hair[0] * PersonLook.STRAND.r, hair[1] * PersonLook.STRAND.g, hair[2] * PersonLook.STRAND.b)
		check(seen.r > 0.6 and seen.r > seen.b * 1.5 and seen.g > seen.r * 0.7, "his hair is of shining gold")
		check(not spec.has("beard") and not spec.has("moustache"), "an Elf: no beard")

## The 13th and the Trollshaws: the party crosses the bridge and the Ranger takes up the stone;
## they leave the Road north; the hero follows days behind to the three trolls of stone.
func test_the_stone_trolls() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.WHITE_RIDER
	st.flags["bridge_in_view"] = true
	st.flags["stone_night"] = true
	check(Tale.next(st, 10.0, false) == Tale.WHITE_RIDER, "not before the hero has seen the stone")
	st.apply([{"quest": "last_bridge", "stage": "stone"}, {"quest": "last_bridge", "complete": "token"}])
	check(Tale.next(st, 10.0, false) == Tale.PARTY_CROSSES, "then, the next day in sight of the bridge: the party")
	check(Tale.next(st, 20.0, false) == Tale.WHITE_RIDER, "by day only")
	st.flags.erase("stone_night")
	check(Tale.next(st, 10.0, false) == Tale.WHITE_RIDER, "a night must pass first")
	check(Places.date(Tale.DAY[Tale.PARTY_CROSSES]) == [13, "October"], "the 13th")
	# The party's way: from the west down the Road, over the bridge, off north to the hills.
	var pts := StoneTrolls.party_path()
	var c := LastBridge.centre()
	check((pts[0] as Vector2).x < c.x - 300.0, "they come from the west")
	check(WorldLayout.road_distance(pts[0]) < 2.0 and WorldLayout.road_distance(StoneTrolls.turn_off()) < 2.0, "along the Road to the turn-off")
	check((pts[pts.size() - 1] as Vector2).y < StoneTrolls.turn_off().y - 300.0, "and away north into the hills")
	var reach := StoneTrolls.bridge_s(pts) / StoneTrolls.PACE
	check(is_equal_approx(StoneTrolls.leader_s(pts, reach + 1.0), StoneTrolls.bridge_s(pts)) and StoneTrolls.stooping(pts, reach + 1.0), "the Ranger halts on the bridge and stoops")
	check(StoneTrolls.along_path(pts, StoneTrolls.bridge_s(pts)).distance_to(LastBridge.stone_at()) < 1.5, "right by the stone")
	check(not StoneTrolls.stone_taken(pts, reach - 1.0) and StoneTrolls.stone_taken(pts, reach + StoneTrolls.STOOP), "he takes it up (the hero never does)")
	check(not StoneTrolls.party_gone(pts, reach) and StoneTrolls.party_gone(pts, 2000.0), "then they go on out of sight")
	var prev := StoneTrolls.along_path(pts, 0.0)
	var fastest := 0.0
	for k in range(1, 4000):
		var q := StoneTrolls.along_path(pts, StoneTrolls.leader_s(pts, k * 0.25))
		fastest = maxf(fastest, q.distance_to(prev) / 0.25)
		prev = q
	check(fastest < 2.0, "they walk, never jump (%.2f m/s at most)" % fastest)
	# The clearing: in the Trollshaws, off the Road, clear of trees, level.
	var tc := StoneTrolls.centre()
	check(WorldLayout.trollshaws(tc) > 0.9 and WorldLayout.road_distance(tc) > 400.0, "the clearing is up in the hills, well off the Road")
	check(WorldLayout.forest_density(tc, 0.9) == 0.0 and Scatter.is_kept_clear(tc), "no trees in the clearing")
	check(WorldLayout.forest_density(tc + Vector2(80, 40), 0.9) > 0.3, "woods round about")
	var th := TerrainHeight.new()
	var lo := INF
	var hi := -INF
	for i in StoneTrolls.TROLLS.size():
		var y := th.height(StoneTrolls.troll_at(i).x, StoneTrolls.troll_at(i).y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
		check(StoneTrolls.troll_at(i).distance_to(tc) < WorldLayout.TROLL_CLEARING_RADIUS * 0.6, "troll %d stands in the clearing" % i)
	check(hi - lo < 1.5, "the clearing's floor is near level (%.2f m)" % (hi - lo))
	var poses := StoneTrolls.TROLLS.map(func(t: Dictionary) -> String: return t.pose)
	check(poses.count("stoop") == 1 and poses.count("stand") == 2, "one stooping, two standing (as the books have it)")
	check(StoneTrolls.SIZE * 1.8 > 3.5, "trolls stand far taller than a man")
	# The quest: the trail, then the clearing; the signs in any order.
	var q := QuestState.new(QuestBook.QUESTS)
	q.apply([{"quest": "three_trolls", "stage": "watch"}])
	q.fire(QuestBook.TRIGGERS, "enter", "trail_start")
	check(q.check({"quest": "three_trolls", "stage": "trail"}), "after they go, their trail")
	q.fire(QuestBook.TRIGGERS, "enter", "troll_clearing")
	check(q.check({"quest": "three_trolls", "stage": "clearing"}), "up to the clearing")
	for k: String in ["troll_fire", "troll_nest", "troll_stoop"]:
		check(not q.check({"quest": "three_trolls", "done": true}), "not done before every sign")
		q.fire(QuestBook.TRIGGERS, "pickup", k)
	check(q.check({"quest": "three_trolls", "done": true}) and q.quests["three_trolls"].outcome == "stone", "the three trolls seen")
	check(ResourceLoader.exists("res://assets/people/troll.glb"), "the troll model is built")
	var tw := FileAccess.get_file_as_string("res://world/trollshaws.gd")
	check(tw.contains("material_override = stone") and tw.contains("ap.pause()"), "the trolls are stone, and never move")

## The Ford of Bruinen (20 October): the Loudwater and its Ford; the white horse crosses, the nine
## riders halt and ride in, the flood takes them. The hero watches from afar.
func test_the_ford_of_bruinen() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.PARTY_CROSSES
	st.flags["near_ford"] = true
	check(Tale.next(st, 15.0, false) == Tale.PARTY_CROSSES, "not before the trolls are found")
	st.apply([{"quest": "three_trolls", "stage": "clearing"}, {"quest": "three_trolls", "complete": "stone"}])
	check(Tale.next(st, 15.0, false) == Tale.FORD, "then near the Ford in the afternoon: the flight")
	check(Tale.next(st, 9.0, false) == Tale.PARTY_CROSSES, "not in the morning")
	st.flags.erase("near_ford")
	check(Tale.next(st, 15.0, false) == Tale.PARTY_CROSSES, "only near the Ford")
	check(Places.date(Tale.DAY[Tale.FORD]) == [20, "October"], "the 20th")
	# The river and the Ford.
	var f := WorldLayout.ford()
	check(WorldLayout.road_distance(f) < 1.0 and WorldLayout.loudwater_distance(f) < 2.0, "the Ford is where the Road meets the Loudwater")
	check(f.x > WorldLayout.TROLL_CLEARING.x and f.x < WorldLayout.MAX.x - 200.0, "east of the Trollshaws, inside the land")
	check(WorldLayout.loudwater_x(-1000.0) > WorldLayout.loudwater_x(1000.0), "the river comes from the north-east and runs south-west")
	var hm := heights()
	var at_ford := hm.height(f.x, f.y)
	check(at_ford < WorldLayout.LOUDWATER_LEVEL and at_ford > WorldLayout.LOUDWATER_LEVEL - 1.0, "the Ford is shallow: wading depth (%.2f m)" % (WorldLayout.LOUDWATER_LEVEL - at_ford))
	var up := f + Vector2(WorldLayout.loudwater_x(f.y - 200.0) - f.x, -200.0)
	check(hm.height(up.x, up.y) < WorldLayout.LOUDWATER_LEVEL - 1.5, "away from the Ford the river is deep")
	check(WorldLayout.forest_density(f + Vector2(3, 0), 0.9) == 0.0, "no trees in the river")
	check(FileAccess.get_file_as_string("res://shaders/grass.gdshader").contains("sin(p.y / 230.0) * 22.0 + sin(p.y / 71.0) * 5.0") and FileAccess.get_file_as_string("res://core/world_layout.gd").contains("sin(z / 230.0) * 22.0 + sin(z / 71.0) * 5.0"), "no grass in the Loudwater either")
	# The flight.
	check(FordFlight.white_at(0.0).x < f.x - 300.0 and FordFlight.white_at(200.0).x > f.x + 10.0, "the white horse comes from the west and stands on the far bank")
	var hit := FordFlight.flood_hits()
	check(hit > FordFlight.riders_halt() + FordFlight.HALT, "the flood comes after they ride in")
	for i in FordFlight.RIDERS:
		var halt := FordFlight.rider_at(i, FordFlight.riders_halt() + 1.0)
		check(halt.x < f.x - 5.0, "rider %d halts on the west bank" % i)
		check(FordFlight.rider_at(i, hit - 0.5).distance_to(f) < 30.0, "rider %d is in the water when the flood comes" % i)
		check(FordFlight.rider_at(i, hit + FordFlight.SWEEP).distance_to(f) > 80.0 and FordFlight.swept(i, hit + FordFlight.SWEEP), "rider %d is swept away" % i)
		for j in range(i + 1, FordFlight.RIDERS):
			check(FordFlight.rider_spot(i).distance_to(FordFlight.rider_spot(j)) > 2.0, "riders %d and %d keep apart" % [i, j])
	check(FordFlight.wave_at(hit).distance_to(f) < 3.0, "the flood's front reaches the Ford when it takes them")
	check(FordFlight.wave_at(FordFlight.wave_starts()).distance_to(f) > 500.0, "it comes down from far upstream")
	check(FordFlight.dread(f + Vector2(-60, 0), FordFlight.riders_halt() + 1.0) > 0.5 and FordFlight.dread(f + Vector2(-60, 0), hit + 1.0) == 0.0, "a dread near the riders, gone with them")
	var q := QuestState.new(QuestBook.QUESTS)
	q.apply([{"quest": "the_ford", "stage": "watch"}, {"quest": "the_ford", "complete": "flood"}])
	check(q.check({"quest": "the_ford", "done": true}), "the quest ends with the flood")
	check(FileAccess.get_file_as_string("res://world/ford_flight.gd").contains("dread_from[\"ford\"]"), "its own dread")

## Rivendell: a deep hidden valley of the Loudwater in high moors north-east of the Ford, the house
## on a level shelf above the east bank, reached up the valley's floor; the hero a guest.
## The days at Rivendell before the Council: the little one wakes (24 October) and the Council
## meets (25 October). The hero is a guest, never at the Council: kept to the gardens.
func test_the_council_of_elrond() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.FORD
	st.flags["in_rivendell"] = true
	st.flags["rivendell_night"] = true
	check(Tale.next(st, 9.0, false) == Tale.FORD, "not before the hero is a guest of the house")
	st.apply([{"quest": "rivendell", "stage": "seek"}, {"quest": "rivendell", "complete": "guest"}])
	check(Tale.next(st, 9.0, false) == Tale.WAKING, "the morning after a night in the valley: he has woken")
	check(Tale.next(st, 15.0, false) == Tale.FORD, "in the morning only")
	st.flags.erase("rivendell_night")
	check(Tale.next(st, 9.0, false) == Tale.FORD, "only after a night there")
	st.flags["rivendell_night"] = true
	st.flags.erase("in_rivendell")
	check(Tale.next(st, 9.0, false) == Tale.FORD, "only in the valley")
	st.flags["in_rivendell"] = true
	st.flags["tale"] = Tale.WAKING
	st.flags["feast_night"] = true
	check(Tale.next(st, 7.0, false) == Tale.WAKING, "not before the hero has met the old hobbit")
	var d := Dialogue.new(QuestBook.DIALOGUES["bilbo"], st)
	var steps := 0
	while not st.check({"quest": "many_meetings", "done": true}) and steps < 6:
		var opts: Array = d.options()
		check(not opts.is_empty(), "the old hobbit always has something to say")
		if opts.is_empty():
			break
		d.choose(int(opts[0].index))
		steps += 1
	check(st.check({"quest": "many_meetings", "done": true}), "talking with the old hobbit ends Many Meetings")
	check(Tale.next(st, 7.0, false) == Tale.COUNCIL, "the morning after the feast: the Council")
	check(Places.date(Tale.DAY[Tale.WAKING]) == [24, "October"] and Places.date(Tale.DAY[Tale.COUNCIL]) == [25, "October"], "the 24th and the 25th")
	# The ring on the porch: everyone on the porch, apart, inside the kept ground.
	for i in Council.SEATED.size():
		var a := Council.seat(i)
		check(absf(a.x) < 11.5 and a.z > 6.3 and a.z < 10.3, "%s sits on the porch" % Council.SEATED[i])
		check(Vector2(a.x - Council.RING_CENTRE.x, a.z - Council.RING_CENTRE.z).length() < Council.KEEP_OUT - 1.0, "%s sits within the kept ground" % Council.SEATED[i])
		for j in range(i + 1, Council.SEATED.size()):
			check(a.distance_to(Council.seat(j)) > 1.1, "%s and %s have room" % [Council.SEATED[i], Council.SEATED[j]])
	check(Council.seat(0).z < Council.RING_CENTRE.z - 1.0 and absf(Council.seat(0).x) < 0.1, "Elrond at the middle of the back")
	check(not "sam" in Council.SEATED and not "hero" in Council.SEATED, "neither Sam (who was not bidden) nor the hero sits at it")
	# The hero is put back to the edge of the kept ground, and nowhere else.
	var near := Council.keep_out(Vector3(1.0, 0.1, 12.0))
	check(absf(Vector2(near.x, near.z - Council.RING_CENTRE.z).length() - Council.KEEP_OUT) < 0.01, "too near: put back to the edge")
	check(Council.keep_out(Vector3(0.0, 0.1, 20.0)) == Vector3(0.0, 0.1, 20.0), "the front of the terrace is the gardens: left alone")
	check(Council.sitting(9.0) and not Council.sitting(14.0), "it sits through the morning, and is over by the afternoon")
	for id: String in Council.ABOUT:
		var at: Vector3 = Council.ABOUT[id][0]
		check(at.z > 12.0 and at.z < 21.0 and absf(at.x) < 19.5, "%s is about the terrace" % id)
	st.flags["tale"] = Tale.COUNCIL
	st.apply([{"quest": "the_council", "stage": "wait"}])
	var e := Dialogue.new(QuestBook.DIALOGUES["elf_1"], st)
	check(e.said().contains("bidden"), "the Elf at the steps does not let the hero up")
	st.apply([{"quest": "the_council", "complete": "over"}])
	check(st.check({"quest": "the_council", "done": true}), "the Council is over")
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for id: String in ["bilbo", "elrond", "boromir", "gloin", "gimli", "legolas"]:
		check(story.has(id) and ResourceLoader.exists("res://assets/people/%s.glb" % id), "%s is built" % id)
	check(QuestBook.DIALOGUES.has("bilbo"), "the old hobbit can be talked to")

## 25 December: the Company sets out from Rivendell at dusk; the hero chose to stay the winter
## and only watches them go, down from the porch, over the narrow bridge and away south.
func test_the_company_sets_out() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.COUNCIL
	st.flags["in_rivendell"] = true
	st.apply([{"quest": "the_council", "stage": "wait"}, {"quest": "the_council", "complete": "over"}, {"quest": "the_company", "stage": "winter"}])
	check(Tale.next(st, 9.0, false) == Tale.COUNCIL, "the winter passes only when the hero chooses to stay")
	var d := Dialogue.new(QuestBook.DIALOGUES["elf_1"], st)
	check(d.said().contains("stay"), "the Elf offers the winter's rest")
	var stay := -1
	for o: Dictionary in d.options():
		if String(o.text).contains("stay the winter"):
			stay = int(o.index)
	check(stay >= 0, "the hero can choose to stay the winter")
	d.choose(stay)
	check(st.flags.has("winter_rest"), "and does")
	check(Dialogue.new(QuestBook.DIALOGUES["elf_1"], st).node_id != "winter", "the Elf does not offer it twice")
	check(Tale.next(st, 9.0, false) == Tale.COMPANY, "a morning in the valley: the day the Company sets out")
	check(Tale.next(st, 20.0, false) == Tale.COUNCIL and Tale.next(st, 14.5, false) == Tale.COUNCIL, "it begins in the day, before dusk")
	check(Company.SETS_OUT > 14.0 and Company.SETS_OUT < 16.0, "they set out at dusk")
	check(Places.date(Tale.DAY[Tale.COMPANY]) == [25, "December"], "the 25th of December")
	check(Places.season(Tale.DAY[Tale.COMPANY]) == "winter", "in winter")
	# The way: walkable, over the bridge, away south out of sight.
	var hm := heights()
	var h := WorldLayout.RIVENDELL_HOUSE
	var way := Company.way(h + Vector2(-12.6, 0.0), h + Vector2(-20.5, 0.0))
	var crossed := false
	var worst := 0.0
	for k in range(1, 400):
		var s0 := (k - 1) * 1.5
		var s1 := k * 1.5
		var a := StoneTrolls.along_path(way, s0)
		var b := StoneTrolls.along_path(way, s1)
		if Company.on_bridge(a) or Company.on_bridge(b):
			crossed = true
			continue
		if a.distance_to(b) < 0.5:
			continue
		var ya := hm.height(a.x, a.y)
		var yb := hm.height(b.x, b.y)
		check(ya > WorldLayout.LOUDWATER_LEVEL - 0.2, "the way keeps out of the river (%.0f, %.0f)" % [a.x, a.y])
		worst = maxf(worst, absf(yb - ya) / a.distance_to(b))
	check(crossed, "the way crosses the narrow bridge")
	check(worst < 0.75, "no step on the way steeper than a walker can take (%.0f%%)" % (worst * 100.0))
	var end: Vector2 = way[way.size() - 1]
	check(end.distance_to(h) > Company.OUT_OF_SIGHT * 0.9 and end.y > h.y, "the way goes away south")
	check(StoneTrolls.path_length(way) > Company.OUT_OF_SIGHT + 20.0, "long enough to go out of sight")
	check(not Company.gone(10.0) and Company.gone((Company.OUT_OF_SIGHT + 30.0) / Company.PACE), "they go out of sight in their time")
	var ids := []
	for w: Array in Company.WALKERS:
		ids.append(w[0])
	for id: String in ["gandalf", "strider", "frodo", "sam", "merry", "pippin", "boromir", "legolas", "gimli", "bill"]:
		check(id in ids, "%s goes with the Company" % id)
	check(ids.size() == 10 and not "hero" in ids, "nine walkers and the pony; never the hero")
	st.flags["tale"] = Tale.COMPANY
	st.apply([{"quest": "the_company", "stage": "watch"}, {"quest": "the_company", "complete": "gone"}])
	check(st.check({"quest": "the_company", "outcome": "gone"}), "the hero sees them go")

## The Shire and the west (21 Dec 2026), placed as the books place them, at the scale of the east
## (about 32 m to the books' mile): the Brandywine west of Bree, the Bridge on the Road, Buckland
## on the east bank behind the High Hay, the Old Forest east of the Hay and west of the
## Barrow-downs, Hobbiton north of the Water and west of Bywater, Michel Delving further west.
func test_the_shire_and_the_west() -> void:
	var hm := heights()
	var th := TerrainHeight.new()
	var bree := WorldLayout.TOWN_CENTRE
	var bridge := WorldLayout.brandywine_bridge()
	check(bridge.x < bree.x - 1300.0 and bridge.x > bree.x - 2100.0, "the Brandywine Bridge lies about 50 miles west of Bree (%.0f m)" % (bree.x - bridge.x))
	check(WorldLayout.road_distance(bridge) < 1.0, "on the Road")
	check(WorldLayout.brandywine_distance(bridge) < 2.0, "over the river")
	var hob := WorldLayout.HOBBITON
	var miles := (bree - hob).length() / 32.0
	check(miles > 85.0 and miles < 130.0, "Hobbiton is about a hundred miles west of Bree (%.0f)" % miles)
	check(hob.x < WorldLayout.BYWATER.x and hob.y < WorldLayout.BYWATER.y, "Hobbiton lies north-west of Bywater")
	var wc := WorldLayout.water_closest(hob)
	check(wc.x < 160.0, "Hobbiton is by the Water")
	check(WorldLayout.HOBBITON_HILL.y < hob.y, "the Hill stands north of the village")
	check(th.height(WorldLayout.HOBBITON_HILL.x, WorldLayout.HOBBITON_HILL.y) > th.height(hob.x, hob.y) + 15.0, "the Hill rises over Hobbiton")
	check(WorldLayout.MICHEL_DELVING.x < hob.x - 800.0, "Michel Delving lies well west, on the White Downs")
	check(WorldLayout.downs(WorldLayout.MICHEL_DELVING, WorldLayout.WHITE_DOWNS, WorldLayout.WHITE_DOWNS_RADII) < 0.5, "under the Downs, not on their top")
	check(WorldLayout.FROGMORTON.x > WorldLayout.BYWATER.x and WorldLayout.FROGMORTON.x < bridge.x, "Frogmorton between Bywater and the Bridge")
	for place: Vector2 in [hob, WorldLayout.BYWATER, WorldLayout.FROGMORTON, WorldLayout.MICHEL_DELVING]:
		check(WorldLayout.shire(place) > 0.99, "%s is in the Shire" % place)
		check(WorldLayout.forest_density(place, 0.9) == 0.0, "no wood over the village at %s" % place)
		check(WorldLayout.rim_distance(place) > WorldLayout.EDGE_RISE, "inside the land, well clear of its rim")
	check(WorldLayout.shire(bree) == 0.0 and WorldLayout.shire(WorldLayout.BRANDY_HALL) == 0.0, "Bree and Buckland are outside the Shire")
	# Buckland: east bank, south of the Road, behind the High Hay; the Old Forest beyond; then the downs.
	check(WorldLayout.in_buckland(WorldLayout.BRANDY_HALL), "Brandy Hall is in Buckland")
	check(WorldLayout.BRANDY_HALL.x > WorldLayout.brandywine_x(WorldLayout.BRANDY_HALL.y) and WorldLayout.BRANDY_HALL.y > bridge.y + 300.0, "on the east bank, south of the Bridge")
	check(WorldLayout.OLD_FOREST.x > WorldLayout.high_hay_x(WorldLayout.OLD_FOREST.y), "the Old Forest lies east of the Hay")
	check(WorldLayout.OLD_FOREST.x < WorldLayout.BARROW_DOWNS.x and WorldLayout.BARROW_DOWNS.x < bree.x, "the Barrow-downs lie between the Forest and Bree")
	check(WorldLayout.BARROW_DOWNS.y > WorldLayout.road_closest(WorldLayout.BARROW_DOWNS)[1].y, "south of the Road")
	check(WorldLayout.forest_density(WorldLayout.OLD_FOREST, 0.2) > 0.8, "the Old Forest is thick")
	check(not WorldLayout.in_buckland(Vector2(WorldLayout.high_hay_x(600.0) + 5.0, 600.0)), "Buckland ends at the Hay")
	for b: Vector2 in WorldLayout.BARROWS:
		check(WorldLayout.downs(b, WorldLayout.BARROW_DOWNS, WorldLayout.BARROW_DOWNS_RADII) > 0.9, "barrow at %s stands on the downs" % b)
	# The water: the river's banks over its surface, the Water falling all the way, its pool level.
	var prev := INF
	var total := WorldLayout.water_length()
	for k in 41:
		var s := total * k / 40.0
		var lvl := th.water_level(s)
		check(lvl <= prev + 0.001, "the Water never runs uphill (%.0f m)" % s)
		prev = lvl
		var q := TerrainHeight._water_point(s)
		if k < 38:
			check(th.smooth_height(q.x, q.y) > lvl + 1.5, "the Water runs below the land round about (%.0f m)" % s)
	check(absf(th.water_level(total) - (WorldLayout.BRANDYWINE_LEVEL + 0.4)) < 0.2, "and meets the Brandywine at its level")
	check(hm.height(WorldLayout.BYWATER_POOL.x, WorldLayout.BYWATER_POOL.y) < th.pool_level() - 1.0, "Bywater's pool holds water")
	for z in [-1500.0, -600.0, 400.0, 900.0, 1500.0]:
		var rx := WorldLayout.brandywine_x(z)
		check(hm.height(rx, z) < WorldLayout.BRANDYWINE_LEVEL - 1.0, "the Brandywine's bed is under water at z %.0f" % z)
		for side in [-1.0, 1.0]:
			var bank := hm.height(rx + side * (WorldLayout.BRANDYWINE_WIDTH * 0.5 + 25.0), z)
			check(bank > WorldLayout.BRANDYWINE_LEVEL + 0.5, "its banks stand over the water at z %.0f (%.1f)" % [z, bank])
	check(Places.all().any(func(pl): return pl.id == "hobbiton") and Places.all().any(func(pl): return pl.id == "brandywine_bridge"), "the new places are on the compass")

## The Shire's villages (core/shire_plan.gd): hobbit-holes dug into banks with their doors clear,
## Bag End at the top of the Hill looking south, cottages and inns off the Road and out of the water,
## the mill by the Water, and the Bucklebury Ferry from bank to bank.
func test_the_shire_villages() -> void:
	var hm := heights()
	var holes := ShirePlan.holes()
	var bag: Dictionary = holes.filter(func(h): return h.kind == "bag_end")[0]
	check(bag.pos.y > WorldLayout.HOBBITON_HILL.y and bag.pos.distance_to(WorldLayout.HOBBITON_HILL) < WorldLayout.HOBBITON_HILL_RADIUS * 0.6, "Bag End is high on the Hill's south side")
	check(absf(float(bag.facing)) < 0.1, "its door looks south, over the Water")
	for h: Dictionary in holes:
		if h.kind == "bag_end":
			continue
		if h.village == "hobbiton":
			check(hm.height(h.pos.x, h.pos.y) < hm.height(bag.pos.x, bag.pos.y), "Bag End is the highest hole on the Hill")
	check(holes.any(func(h): return h.kind == "brandy_hall") and holes.any(func(h): return h.kind == "town_hole"), "Brandy Hall and the Town Hole")
	var all_spots: Array = []
	for h: Dictionary in holes:
		var p: Vector2 = h.pos
		var fwd := Vector2(sin(float(h.facing)), cos(float(h.facing)))
		var floor_y := hm.height(p.x, p.y)
		check(hm.height(p.x + fwd.x * 2.5, p.y + fwd.y * 2.5) < floor_y + 0.7, "the ground does not bury the door at %s" % p)
		# Dug in: a level yard before the door, and the bank rising behind its face.
		var sh := ShirePlan.hole_shape(h)
		for lz in [0.5, 2.0, 4.0]:
			check(absf(hm.height(p.x + fwd.x * lz, p.y + fwd.y * lz) - floor_y) < 0.25, "a level yard before the door at %s" % p)
		var back := p - fwd * (ShirePlan.HOOD + 1.0)
		check(hm.height(back.x, back.y) > floor_y + float(sh.ry) - 0.6, "the bank rises behind the face at %s, up to its hood" % p)
		check(WorldLayout.road_distance(p) > float(h.width) * 0.6 + 4.0, "the hole at %s is off the Road" % p)
		check(WorldLayout.water_closest(p).x > 10.0 and WorldLayout.brandywine_distance(p) > WorldLayout.BRANDYWINE_WIDTH * 0.5 + 8.0, "and out of the water")
		check(Scatter.is_kept_clear(p), "no tree grows on the hole at %s" % p)
		all_spots.append([p, float(h.width) * 0.6])
	for id: String in ShirePlan.VILLAGES:
		var cs := ShirePlan.cottages(hm, id)
		check(cs.size() >= int(ShirePlan.VILLAGES[id].cottages), "%s has its cottages" % id)
		for c: Dictionary in cs:
			check(WorldLayout.road_distance(c.pos) > 6.0, "a cottage in %s is off the Road" % id)
			if c.kind != "mill":
				check(WorldLayout.water_closest(c.pos).x > 10.0, "and out of the Water")
			all_spots.append([c.pos, (c.size as Vector2).length() * 0.5])
	for i in all_spots.size():
		for j in range(i + 1, all_spots.size()):
			var a: Array = all_spots[i]
			var b: Array = all_spots[j]
			check((a[0] as Vector2).distance_to(b[0]) > (float(a[1]) + float(b[1])) * 0.7, "no two buildings in one spot (%s, %s)" % [a[0], b[0]])
	check(ShirePlan.cottages(hm, "bywater").any(func(c): return c.get("name", "") == "The Green Dragon"), "the Green Dragon at Bywater")
	check(ShirePlan.cottages(hm, "frogmorton").any(func(c): return c.get("name", "") == "The Floating Log"), "the Floating Log at Frogmorton")
	var mill: Array = ShirePlan.cottages(hm, "hobbiton").filter(func(c): return c.kind == "mill")
	check(mill.size() == 1 and WorldLayout.water_closest(mill[0].pos).x < 14.0, "Hobbiton's mill stands by the Water")
	var e := ShirePlan.ferry_east()
	var w := ShirePlan.ferry_west()
	check(e.x > WorldLayout.brandywine_x(e.y) and w.x < WorldLayout.brandywine_x(w.y), "the ferry's stages are on both banks")
	check(hm.height(e.x, e.y) > WorldLayout.BRANDYWINE_LEVEL and hm.height(w.x, w.y) > WorldLayout.BRANDYWINE_LEVEL, "both out of the water")
	check(WorldLayout.in_buckland(Vector2(e.x + 5.0, e.y)), "the east stage is in Buckland, below the Hall")

## The hobbits who live in the Shire: six, each their own, in the villages, strolling between doors
## without walking through a wall or the water, or standing at a door.
func test_the_shire_hobbits() -> void:
	var hm := heights()
	var list := Townsfolk.read_list("res://assets/people/shirefolk.json")
	check(list.size() == 6, "six hobbits live in the Shire")
	for e: Dictionary in list:
		check(e.kind == "shire" and float(e.scale) < 0.85, "%s is a hobbit of the Shire" % e.name)
		check(FileAccess.file_exists(String(e.model)), "%s has a model" % e.name)
	var plan := ShirePlan.folk_plan(hm, list.size())
	check(plan.size() == list.size(), "everyone has a place")
	var villages := {}
	for e: Dictionary in plan:
		villages[e.village] = true
		if e.mode == "walk":
			var path: PackedVector2Array = e.path
			for k in range(1, path.size()):
				check(ShirePlan.clear_walk(hm, e.village, path[k - 1], path[k]), "%d walks clear of walls and water" % e.person)
			check(TownsfolkPlan.path_length(path) > 15.0, "and walks somewhere")
		else:
			var p: Vector2 = e.pos
			check((ShirePlan.VILLAGES[e.village].centre as Vector2).distance_to(p) < 160.0, "%d stands in their village" % e.person)
			check(WorldLayout.water_closest(p).x > 5.0, "and not in the water")
			check(p.distance_to(ShirePlan.bag_end()) > 6.0, "nobody idles on Bag End's step")
	check(villages.size() >= 3, "they live in several villages")     # (the plans' towns have DayPlan's folk)
	check(plan.filter(func(e): return e.mode == "walk").size() == 3, "three of them walk about (a clear way was found)")
	for i in list.size():
		var t := TalkBook.for_person(i, "shire", bool(list[i].female))
		check(String(t.hello) != "" and TalkBook.SHIRE_TALKS.any(func(x): return x.hello == t.hello), "%d talks like Shire-folk" % i)
	var who := {}
	for i in list.size():
		who[TalkBook.for_person(i, "shire", bool(list[i].female)).who] = true
	check(who.size() == list.size(), "each has their own name")

## Every script in the game parses and loads: a script the tests never touch (like the drawing in
## world/) must not be able to hide a parse error until the game is run.
func test_every_script_loads() -> void:
	for dir: String in ["res://core", "res://world", "res://tools"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var sc := load(dir + "/" + f) as GDScript
				check(sc != null and sc.can_instantiate(), "%s/%s loads" % [dir, f])

## The game data must fit in a 500 MB zip (21 Dec 2026). Only the ground keeps 2048 normal maps
## (it is seen close everywhere); walls, roofs, wood and bark use 1024, teeth 512.
func test_textures_keep_to_their_budget() -> void:
	var ground := ["leafy_grass", "forest_leaves_03", "forrest_ground_01", "rocky_terrain_02", "brown_mud_02", "muddy_tracks"]
	for d: String in DirAccess.get_directories_at("res://assets/textures"):
		var imp := "res://assets/textures/%s/%s_nor.jpg.import" % [d, d]
		if not FileAccess.file_exists(imp) or d in ground:
			continue
		var cf := ConfigFile.new()
		cf.load(imp)
		var lim := int(cf.get_value("params", "process/size_limit", 0))
		check(lim > 0 and lim <= 1024, "%s's normal map is at most 1024" % d)
	var cf := ConfigFile.new()
	cf.load("res://assets/people/shared/teeth.png.import")
	check(int(cf.get_value("params", "process/size_limit", 0)) == 512, "teeth at 512")
## January 3019 (Tale.RUFFIANS): word comes after the Company has gone; over the Brandywine the
## Chief's Men are gathering; the hero hides a hobbit's stores, sends the gatherers off empty and
## carries word to the Tooks, and never ends the Men's hold on the Shire.
func test_the_gatherers() -> void:
	var hm := heights()
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.COMPANY
	check(Tale.next(st, 10.0, false) == Tale.COMPANY, "nothing while the Company has not gone")
	st.apply([{"quest": "the_company", "stage": "watch"}, {"quest": "the_company", "complete": "gone"}])
	check(Tale.next(st, 10.0, false) == Tale.COMPANY, "nor until the hero comes into the Shire")
	st.flags["in_shire"] = true
	check(Tale.next(st, 20.0, false) == Tale.COMPANY, "by day, not at night")
	check(Tale.next(st, 10.0, false) == Tale.RUFFIANS, "then the Chief's Men")
	check(Tale.begin(st, Tale.RUFFIANS, Tale.DAY[Tale.COMPANY]) == Tale.DAY[Tale.RUFFIANS], "the calendar turns to late January")
	check(Places.date(Tale.DAY[Tale.RUFFIANS]) == [24, "January"] and Places.season(Tale.DAY[Tale.RUFFIANS]) == "winter", "24 January, winter")
	check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id == "idle", "the landlord only chats until there is news")
	st.apply([{"quest": "word_west", "stage": "go_west"}, {"quest": "word_west", "complete": "come"}, {"quest": "gatherers", "stage": "inn"}])
	_talk(st, "dragon_landlord", ["What do they take", "carry them"])
	check(st.check({"quest": "gatherers", "stage": "hide"}), "the hero takes on the stores")
	st.fire(QuestBook.TRIGGERS, "pickup", "stores_1")
	st.fire(QuestBook.TRIGGERS, "pickup", "stores_3")
	check(st.check({"quest": "gatherers", "stage": "hide"}), "not done with one left on the step")
	st.fire(QuestBook.TRIGGERS, "pickup", "stores_2")
	check(st.check({"quest": "gatherers", "stage": "dusk"}), "all three in the cellar: wait for dusk")
	_talk(st, "gatherers", ["Who sent you", "Go back to your Chief", "I'll go"])
	check(st.flags.has("gatherers_gone") and st.check({"quest": "gatherers", "stage": "thain"}), "they go off empty; word to the Thain")
	check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "word", "the Took hears the word")
	_talk(st, "took", ["Green Dragon", "carry it"])
	check(st.check({"quest": "gatherers", "outcome": "warned"}), "the Tooks are warned")
	check(Tale.next(st, 10.0, false) == Tale.RUFFIANS, "and the Men still hold the Shire: nothing ends here")
	# The journey west can pass as a rest: the Elf offers it once word has come.
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.apply([{"quest": "word_west", "stage": "go_west"}])
	check(Dialogue.new(QuestBook.DIALOGUES["elf_1"], st2).node_id == "west", "the Elf offers the journey west")
	_talk(st2, "elf_1", ["set out now"])
	check(st2.flags.has("journey_west"), "and the hero takes it")
	check(Dialogue.new(QuestBook.DIALOGUES["elf_1"], st2).node_id != "west", "not offered twice")
	var je := ShirePlan.journey_end()
	var bb := WorldLayout.brandywine_bridge()
	check(WorldLayout.road_distance(je) < 1.0 and je.x > bb.x + 40.0 and je.distance_to(bb) < 90.0, "the journey ends on the Road just east of the Brandywine Bridge")
	check(hm.height(je.x, je.y) > WorldLayout.BRANDYWINE_LEVEL + 0.5, "on dry land")
	for s_: float in [0.0, 500.0, 3000.0]:
		check(WorldLayout.road_along(WorldLayout.road_at(s_)) - s_ < 1.0, "road_at is road_along's inverse (%.0f)" % s_)
	# Canon: the gatherers say Lotho is the Chief; nobody in the tale names Sharkey yet (he comes in the autumn).
	for id: String in ["dragon_landlord", "gatherers", "took"]:
		check(not JSON.stringify(QuestBook.DIALOGUES[id]).contains("Sharkey"), "no Sharkey in January (%s)" % id)
	# Places: everyone stands in the open, the stores on the step by the door.
	var ls: Vector2 = ShirePlan.landlord_spot(hm)[0]
	check(ShirePlan.clear_walk(hm, "bywater", ls, ls), "the landlord stands outside his inn")
	check(ls.distance_to(ShirePlan.green_dragon(hm).pos) < 12.0, "on its step")
	var sister := ShirePlan.sister_hole(hm)
	check(sister.village == "bywater", "his sister lives in Bywater")
	for p: Vector2 in ShirePlan.stores_spots(hm):
		check(ShirePlan.clear_walk(hm, "bywater", p, p) and p.distance_to(sister.pos) < 4.0, "the stores are on her step")
		check(absf(hm.height(p.x, p.y) - hm.height(sister.pos.x, sister.pos.y)) < 0.4, "on the level yard")
	var tp := ShirePlan.took_spot()
	check(ShirePlan.clear_walk(hm, "tuckborough", tp, tp), "the Took sits on the Smials' step, outside")
	check(absf(hm.height(tp.x, tp.y) - hm.height(ShirePlan.smials().pos.x, ShirePlan.smials().pos.y)) < 0.4, "in its yard")
	for id: String in ["dragon_landlord", "took", "ferny", "southerner"]:
		check(_looks().has(id), "%s is made" % id)

## 2 February 3019 (Tale.BOUNDS): the young Took asks the hero to stand a night at the bounds of
## Tookland; four of the Chief's Men come up the Bywater lane; turned back by words, or fought until
## they run. Tookland holds (as in the books); nothing ends the Men's hold on the rest of the Shire.
func test_the_thains_bounds() -> void:
	var hm := heights()
	var outcomes := {}
	for path: Array in [["turned", ["bow behind every hedge", "Watch them go"], false], ["turned", ["no share", "bow behind every hedge", "Watch them go"], false],
			["held", ["come and take it", "Draw"], false], ["held", ["no share", "come and take it", "Draw"], false], ["held", [], true]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.RUFFIANS
		st.apply([{"quest": "gatherers", "stage": "thain"}, {"quest": "gatherers", "complete": "warned"}])
		check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "after", "the Took knows the hero now")
		_talk(st, "took", ["Where is it", "stand with you", "be there"])
		check(st.check({"quest": "thain_bounds", "stage": "post"}), "the hero will stand the watch")
		check(Tale.next(st, 17.0, false) == Tale.RUFFIANS, "nothing while the hero is away from the bounds")
		st.flags["near_bounds"] = true
		check(Tale.next(st, 11.0, false) == Tale.RUFFIANS, "nor by day")
		check(Tale.next(st, 16.5, false) == Tale.BOUNDS, "at dusk at the stone, the night of the watch")
		check(Tale.begin(st, Tale.BOUNDS, Tale.DAY[Tale.RUFFIANS]) == Tale.DAY[Tale.BOUNDS], "the calendar turns on")
		st.apply([{"quest": "thain_bounds", "stage": "wait"}])
		check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "bounds_wait", "the Took keeps watch beside the hero")
		st.apply([{"quest": "thain_bounds", "stage": "men"}])
		var echoes_before := st.echoes.size()
		if path[2]:
			st.fire(QuestBook.TRIGGERS, "struck", "bounds_men")
			check(st.check({"quest": "thain_bounds", "stage": "fight"}), "striking one while they talk starts the fight")
		else:
			_talk(st, "bounds_leader", path[1])
		if path[0] == "held":
			check(st.check({"quest": "thain_bounds", "stage": "fight"}) and st.flags.has("bounds_hostile"), "they come on with blades out")
			st.fire(QuestBook.TRIGGERS, "cleared", "bounds_men")
		check(st.check({"quest": "thain_bounds", "outcome": path[0]}), "the watch ends %s" % path[0])
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path[0])
		check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "bounds_after", "the Took thanks the hero")
		check(Tale.next(st, 20.0, true) == Tale.BOUNDS, "and the Men still hold the rest of the Shire: nothing ends here")
		outcomes[path[0]] = true
	check(outcomes.size() == 2, "both endings reached")
	check(Places.date(Tale.DAY[Tale.BOUNDS]) == [2, "February"] and Places.season(Tale.DAY[Tale.BOUNDS]) == "winter", "2 February, winter")
	for id: String in ["took", "bounds_leader"]:
		check(not JSON.stringify(QuestBook.DIALOGUES[id]).contains("Sharkey"), "no Sharkey in February (%s)" % id)
	check(not JSON.stringify(QuestBook.DIALOGUES).contains("later stage of the game"), "no line says the tale stops here")
	for stage: String in QuestBook.QUESTS["thain_bounds"].stages:
		check(Story.TARGETS["thain_bounds"].has(stage), "the compass has somewhere to point for %s" % stage)
	# Places: the stone where the lane from Bywater meets the foot of the Green Hill Country, in the Shire.
	var stone := ShirePlan.bounds_stone()
	var tuck: Vector2 = ShirePlan.VILLAGES.tuckborough.centre
	check(stone.distance_to(tuck) > 150.0 and stone.distance_to(tuck) < 400.0, "a few furlongs out of Tuckborough")
	check(stone.x < WorldLayout.brandywine_x(stone.y) - 500.0, "in the Shire")
	check(ShirePlan.took_post().distance_to(tuck) < stone.distance_to(tuck), "the Took keeps watch on the Tookland side")
	check(ShirePlan.men_halt().distance_to(tuck) > stone.distance_to(tuck) + 8.0, "the Men halt on their own side, short of it")
	check(not ShirePlan.near_village(stone) and not ShirePlan.near_hole(stone), "out in the fields")
	for p: Vector2 in [stone, ShirePlan.took_post(), ShirePlan.men_halt(), ShirePlan.men_from(), ShirePlan.by_stone(0.0, 20.0)]:
		check(Scatter.is_kept_clear(p), "no tree on the lane or the hedge's line at %s" % p)
	# The lane up from Bywater is walkable to the stone.
	var worst := 0.0
	var from := ShirePlan.men_from()
	for i in 60:
		var a := from.lerp(stone, i / 60.0)
		var b := from.lerp(stone, (i + 1) / 60.0)
		worst = maxf(worst, absf(hm.height(b.x, b.y) - hm.height(a.x, a.y)) / a.distance_to(b))
	check(worst < 0.35, "the lane rises gently (steepest %.2f)" % worst)
## The land follows the year: green in late September, turning in October, bare broad trees from
## December to April, straw in the winter grass, flowers only from April to October.
func test_the_seasons_turn() -> void:
	var sept := Tale.DAY[Tale.START]
	check(Season.leaves_left(sept) == 1.0 and Season.leaves_turned(sept) < 0.2, "late September: green, the first leaves turning")
	check(Season.leaves_turned(CanonDays.SEPT + 50) > 0.5, "20 October: most leaves turned")
	check(Season.leaves_left(Tale.DAY[Tale.COMPANY]) == 0.0, "25 December: the broad trees are bare")
	check(Season.leaves_left(Tale.DAY[Tale.RUFFIANS]) == 0.0, "and still in January 3019")
	check(Season.leaves_left(365 + 160) == 1.0 and Season.leaves_turned(365 + 160) == 0.0, "June 3019: full and green again")
	check(Season.grass_dryness(Tale.DAY[Tale.RUFFIANS]) > Season.grass_dryness(sept), "more straw in winter")
	check(not Season.blooms(Tale.DAY[Tale.RUFFIANS]) and Season.blooms(365 + 160) and Season.blooms(sept), "flowers in their season")
	var prev := 2.0
	for d in range(sept, Tale.DAY[Tale.COMPANY]):
		var l := Season.leaves_left(d)
		check(l <= prev, "leaves only fall in autumn (day %d)" % d)
		prev = l
	var src := FileAccess.get_file_as_string("res://shaders/leaves.gdshader")
	check(src.contains("uniform float leaf_left") and src.contains("discard"), "the leaf shader drops leaves")
	check(FileAccess.get_file_as_string("res://world/main.gd").contains("SeasonRig.new()"), "the game shows the season")

## Every hole's windows sit where they can be: on a great warren's stone front, inside a small
## hole's face below its brow, never on a door or its stone ring, never on each other. (The Great
## Smials' top row once stood out above its front.)
func test_hole_windows_sit_in_their_faces() -> void:
	for h: Dictionary in ShirePlan.holes():
		var lay := ShirePlan.hole_layout(h)
		var sh := ShirePlan.hole_shape(h)
		var wins: Array = lay.windows
		check(wins.size() == int(h.windows), "%s gets every window it is planned with (%d of %d)" % [h.kind, wins.size(), int(h.windows)])
		check((lay.doors as Array).size() == int(h.doors), "%s has its doors" % h.kind)
		if ShirePlan.is_big(h):
			for dx: float in lay.doors:
				check(absf(dx) + float(lay.door_r) + 0.5 <= float(lay.front_w) * 0.5, "%s: each door's stone ring on the front" % h.kind)
		for w0: Vector2 in wins:   # the fronts are symmetric: so are their windows
			check(wins.any(func(o: Vector2): return o.distance_to(Vector2(-w0.x, w0.y)) < 0.05), "%s: windows mirror about the middle" % h.kind)
		for i in wins.size():
			var w: Vector2 = wins[i]
			var r := ShirePlan.WINDOW_R
			if ShirePlan.is_big(h):
				check(absf(w.x) + r <= float(lay.front_w) * 0.5 and w.y + r <= float(lay.front_h), "%s: a window on the stone front" % h.kind)
			var e := pow((absf(w.x) + r) / float(sh.rx), 2.0) + pow((w.y + r) / float(sh.ry), 2.0)
			check(e <= 1.01, "%s: a window inside the face (%.2f)" % [h.kind, e])
			for dx: float in lay.doors:
				check(w.distance_to(Vector2(dx, float(lay.door_r) + 0.05)) > float(lay.door_r) + 0.5 + r, "%s: no window on a door" % h.kind)
			for j in range(i + 1, wins.size()):
				check(w.distance_to(wins[j]) > r * 2.0, "%s: windows apart" % h.kind)

## 17 February 3019 (Tale.LOCKHOLES): the Mayor in the Lockholes at Michel Delving; the Green
## Dragon's basket through the grating, past the guard (unseen, bought or fought). He will not come
## out: nothing here ends the Men's hold (the four hobbits free him in November).
func test_the_lockholes() -> void:
	var outcomes := {}
	for path: Array in [["sneaked", "lock_unseen", []], ["bribed", "", ["Pay 5", "Go to the grating"]], ["fought", "lock_guard_down", ["Stand aside", "Draw"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.BOUNDS
		st.gold = 12
		st.apply([{"quest": "thain_bounds", "stage": "men"}, {"quest": "thain_bounds", "complete": "turned"}])
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id == "mayor", "the landlord has news of the Mayor")
		_talk(st, "dragon_landlord", ["anything I can do", "Give me the basket"])
		check(st.check({"quest": "lockholes", "stage": "go"}) and st.items.has("mayor_basket"), "the hero takes the basket")
		check(Tale.next(st, 12.0, false) == Tale.BOUNDS, "nothing until the hero comes to Michel Delving")
		st.flags["near_lockholes"] = true
		check(Tale.next(st, 12.0, false) == Tale.LOCKHOLES, "then the Lockholes")
		check(Tale.begin(st, Tale.LOCKHOLES, Tale.DAY[Tale.BOUNDS]) == Tale.DAY[Tale.LOCKHOLES], "the calendar turns on")
		st.apply([{"quest": "lockholes", "stage": "door"}])
		check(Dialogue.new(QuestBook.DIALOGUES["mayor"], st).node_id == "watched", "with the guard awake and watching, the Mayor sends the hero back")
		if path[1] != "":
			st.flags[path[1]] = true
		if path[0] == "fought":
			_talk(st, "lock_guard", path[2])
			check(st.flags.has("lock_hostile"), "drawing on the guard starts the fight")
			st.fire(QuestBook.TRIGGERS, "kill", "lock_guard_man")
			check(st.flags.has("lock_guard_down"), "the guard is down")
		elif path[0] == "bribed":
			_talk(st, "lock_guard", path[2])
			check(st.flags.has("lock_bribed") and st.gold == 7, "five pennies, and he looks away")
		var echoes_before := st.echoes.size()
		_talk(st, "mayor", ["Go"])
		check(st.check({"quest": "lockholes", "outcome": path[0]}), "the basket goes through: %s" % path[0])
		check(not st.items.has("mayor_basket"), "the basket is given")
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path[0])
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id == "mayor_after", "the landlord hears of it")
		outcomes[path[0]] = true
	check(outcomes.size() == 3, "all three endings reached")
	var poor := QuestState.new(QuestBook.QUESTS)
	var d := Dialogue.new(QuestBook.DIALOGUES["lock_guard"], poor)
	check(not d.options().any(func(o): return String(o.text).contains("Pay 5")), "no bribe without the money")
	check(Places.date(Tale.DAY[Tale.LOCKHOLES]) == [17, "February"], "17 February")
	for id: String in ["mayor", "lock_guard", "dragon_landlord"]:
		check(not JSON.stringify(QuestBook.DIALOGUES[id]).contains("Sharkey"), "no Sharkey in February (%s)" % id)
	for stage: String in QuestBook.QUESTS["lockholes"].stages:
		check(Story.TARGETS["lockholes"].has(stage), "the compass has somewhere to point for %s" % stage)
	# Places: the last hole in Michel Delving's row; the guard out in its yard, clear of the door.
	var hm := heights()
	var h := ShirePlan.lockholes()
	check(h.village == "michel_delving" and h.kind == "hole", "the Lockholes are one of Michel Delving's holes")
	var g := ShirePlan.lock_guard_spot()
	check(ShirePlan.clear_walk(hm, "michel_delving", g, g), "the guard stands in the open")
	var at_grating := ShirePlan.before_door(h, 1.2)
	check(g.distance_to(at_grating) > Awareness.CLOSE + 0.5, "the grating can be reached without walking into him")
	check(absf(hm.height(g.x, g.y) - hm.height(h.pos.x, h.pos.y)) < 0.6, "on the level yard")

## After the Lockholes the Chief's Men gate the Brandywine Bridge: pay the toll, or fight (one
## down and the other runs). The gate stands on the Road at the bridge's Shire end.
func test_the_bridge_gate() -> void:
	for path: Array in [["paid", ["To Bree", "Pay 2"]], ["paid", ["Who gave", "To Bree", "Pay 2"]], ["forced", ["Open the gate", "Draw"]], ["forced", ["To Bree", "Open the gate", "Draw"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.gold = 3
		st.apply([{"quest": "bridge_gate", "stage": "gate"}])
		_talk(st, "gate_keeper", path[1])
		if path[0] == "forced":
			check(st.flags.has("gate_hostile") and not st.flags.has("gate_open"), "they fight for their gate")
			st.fire(QuestBook.TRIGGERS, "cleared", "gate_men")
		else:
			check(st.gold == 1, "two pennies' toll")
		check(st.flags.has("gate_open") and st.check({"quest": "bridge_gate", "outcome": path[0]}), "through the gate: %s" % path[0])
		check(st.echoes.size() == 1, "%s has an echo" % path[0])
		check(Dialogue.new(QuestBook.DIALOGUES["gate_keeper"], st).node_id == "open", "the gate stays open")
	var raft := QuestState.new(QuestBook.QUESTS)
	raft.fire(QuestBook.TRIGGERS, "ferry", "bucklebury")
	check(raft.check({"quest": "bridge_gate", "notStarted": true}), "the ferry is only a ferry before the gate")
	raft.apply([{"quest": "bridge_gate", "stage": "gate"}])
	check(JSON.stringify(QuestBook.DIALOGUES["gate_keeper"].nodes.toll).contains("Bucklebury"), "the keepers let slip the ferry")
	raft.fire(QuestBook.TRIGGERS, "ferry", "bucklebury")
	check(raft.check({"quest": "bridge_gate", "outcome": "ferried"}) and raft.echoes.size() == 1, "round by the Bucklebury Ferry")
	var poor := QuestState.new(QuestBook.QUESTS)
	poor.apply([{"quest": "bridge_gate", "stage": "gate"}])
	var d := _talk(poor, "gate_keeper", ["To Bree"])
	check(not d.options().any(func(o): return String(o.text).contains("Pay 2")), "no toll paid without the money")
	var struck := QuestState.new(QuestBook.QUESTS)
	struck.fire(QuestBook.TRIGGERS, "struck", "gate_men")
	check(struck.flags.has("gate_hostile"), "striking a keeper starts the fight")
	for stage: String in QuestBook.QUESTS["bridge_gate"].stages:
		check(Story.TARGETS["bridge_gate"].has(stage), "the compass has somewhere to point for %s" % stage)
	var g := ShirePlan.bridge_gate()
	var at: Vector2 = g[0]
	check(WorldLayout.road_distance(at) < 1.0, "the gate stands on the Road")
	check(at.x < WorldLayout.brandywine_x(at.y) - WorldLayout.BRANDYWINE_WIDTH * 0.5, "on the Shire side of the river")
	check(at.distance_to(WorldLayout.brandywine_bridge()) < WorldLayout.BRANDYWINE_BRIDGE_HALF + 12.0, "at the bridge's end")
	check(WorldLayout.road_distance(ShirePlan.gate_hut()) > WorldLayout.ROAD_WIDTH * 0.5 + 1.0, "the hut stands off the Road")
	var hm := heights()
	for p: Vector2 in ShirePlan.gate_men():
		check(absf(hm.height(p.x, p.y) - hm.height(at.x, at.y)) < 1.0, "the keepers stand by the bar, not down the bank")

## Early March 3019 (Tale.MARISH): the Thain's letter to Buckland by Farmer Maggot, past two Men
## watching his farm: unseen, seen (a tale of mushrooms), or fought. Buckland holds, as in the books.
func test_word_to_buckland() -> void:
	var outcomes := {}
	for path: Array in [["unseen", []], ["seen", ["Mushrooms", "Go on up"]], ["fought", ["Where I please", "Draw"]], ["dogs", []]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.LOCKHOLES
		st.apply([{"quest": "thain_bounds", "stage": "men"}, {"quest": "thain_bounds", "complete": "turned"}])
		check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "bounds_after", "no letter before the Lockholes")
		st.apply([{"quest": "lockholes", "stage": "door"}, {"quest": "lockholes", "complete": "sneaked"}])
		_talk(st, "took", ["take it"])
		check(st.check({"quest": "word_buckland", "stage": "maggot"}) and st.items.has("thain_letter"), "the hero carries the Thain's letter")
		check(Tale.next(st, 12.0, false) == Tale.LOCKHOLES, "nothing until the hero comes to Bamfurlong")
		st.flags["near_bamfurlong"] = true
		check(Tale.next(st, 12.0, false) == Tale.MARISH, "then spring in the Marish")
		check(Tale.begin(st, Tale.MARISH, Tale.DAY[Tale.LOCKHOLES]) == Tale.DAY[Tale.MARISH], "the calendar turns on")
		st.apply([{"quest": "word_buckland", "stage": "watch"}])
		if path[0] == "seen":
			st.flags["watch_saw"] = true    # they saw the hero coming up the lane, and called out
			_talk(st, "watcher", path[1])
		elif path[0] == "fought":
			_talk(st, "watcher", path[1])
			check(st.flags.has("watch_hostile"), "they fight")
			st.fire(QuestBook.TRIGGERS, "cleared", "watchers")
			check(st.flags.has("watch_down"), "one down, the other runs")
		elif path[0] == "dogs":
			st.fire(QuestBook.TRIGGERS, "pickup", "maggot_dogs")
			check(st.flags.has("watch_dogs"), "the dogs go down the lane")
		var echoes_before := st.echoes.size()
		_talk(st, "maggot", ["Thank you"])
		check(st.check({"quest": "word_buckland", "outcome": path[0]}), "the letter goes over the river: %s" % path[0])
		check(not st.items.has("thain_letter"), "the letter is given")
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path[0])
		outcomes[path[0]] = true
		# Buckland's answer comes back by Maggot; carried to the Took, it ends the errand.
		check(Dialogue.new(QuestBook.DIALOGUES["maggot"], st).node_id == "answer", "an answer has come back")
		_talk(st, "maggot", ["carry it"])
		check(st.check({"quest": "buckland_answer", "stage": "took"}) and st.items.has("buckland_reply"), "the hero carries the answer")
		var gold := st.gold
		_talk(st, "took", ["Thank you"])
		check(st.check({"quest": "buckland_answer", "outcome": "carried"}) and st.gold == gold + 10 and not st.items.has("buckland_reply"), "the Thain's thanks")
		check(Dialogue.new(QuestBook.DIALOGUES["maggot"], st).node_id == "letter_after", "Maggot remembers it")
		check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "answer_after", "and the Took")
	check(outcomes.size() == 4, "all four endings reached")
	check(Story.TARGETS["buckland_answer"].has("took"), "the compass points the answer home")
	var struck := QuestState.new(QuestBook.QUESTS)
	struck.fire(QuestBook.TRIGGERS, "struck", "watchers")
	check(struck.flags.has("watch_hostile") and struck.flags.has("watch_saw"), "striking a watcher starts the fight")
	var plain := QuestState.new(QuestBook.QUESTS)
	check(Dialogue.new(QuestBook.DIALOGUES["maggot"], plain).node_id == "first", "Maggot's first talk is as before")
	for stage: String in QuestBook.QUESTS["word_buckland"].stages:
		check(Story.TARGETS["word_buckland"].has(stage), "the compass has somewhere to point for %s" % stage)
	for id: String in ["maggot", "watcher", "took"]:
		check(not JSON.stringify(QuestBook.DIALOGUES[id]).contains("Sharkey"), "no Sharkey in March (%s)" % id)
	var hm := heights()
	var m: Vector2 = ShirePlan.maggot_spot(hm)[0]
	var camp := ShirePlan.watchers_camp(hm)
	check(camp.distance_to(m) > 30.0 and camp.distance_to(m) < 60.0, "the Men camp down the lane, in sight of the gate")
	check(not ShirePlan.near_hole(camp), "not on a hole")
	for c: Dictionary in ShirePlan.cottages(hm, "bamfurlong"):
		check(camp.distance_to(c.pos) > 12.0, "the camp is out in the open, clear of the farm's buildings")

## The Road's points are named by their place in the list (West-gate and so on), never by a bare
## number, so adding points to the Road (as the west did) moves nothing in Bree.
func test_the_road_is_never_indexed_by_number() -> void:
	var re := RegEx.create_from_string("ROAD\\[[0-9]")
	for dir: String in ["res://core", "res://world"]:
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var src := FileAccess.get_file_as_string(dir + "/" + f)
			check(re.search(src) == null, "%s indexes the Road by a bare number" % f)
	check(WorldLayout.ROAD[WorldLayout.WEST_GATE_INDEX].distance_to(Vector2(-210.0, 32.0)) < 0.1, "the West-gate is where it was")
	check(WorldLayout.ROAD[WorldLayout.SOUTH_GATE_INDEX].distance_to(Vector2(343.0, 396.0)) < 0.6, "the South-gate is where the plan has it")

func test_rivendell() -> void:
	var hm := heights()
	var h := WorldLayout.RIVENDELL_HOUSE
	var rx := WorldLayout.loudwater_x(h.y)
	check(h.x > rx, "the house stands on the east bank")
	check(h.distance_to(WorldLayout.ford()) > 450.0 and h.y < WorldLayout.ford().y - 400.0, "up the river, north of the Ford, out of sight of the Road")
	check(WorldLayout.rim_distance(h) > 80.0, "inside the land")
	var floor_y := hm.height(h.x, h.y)
	check(absf(floor_y - WorldLayout.RIVENDELL_FLOOR) < 0.6, "the shelf is level, a little above the water (%.1f m)" % floor_y)
	var lo := INF
	for k in 9:
		var a := TAU * k / 9.0
		var q := h + Vector2(cos(a), sin(a)) * WorldLayout.RIVENDELL_SHELF * 0.7
		lo = minf(lo, hm.height(q.x, q.y))
	check(floor_y - lo < 0.8, "the whole shelf is level")
	var moor := hm.height(rx - 180.0, h.y)
	check(moor > floor_y + 50.0, "high moors above the valley (%.0f m over the floor)" % (moor - floor_y))
	check(hm.height(rx, h.y) < WorldLayout.LOUDWATER_LEVEL, "the river runs below the house")
	# The way up the valley's floor from the Ford: no step steeper than a person can walk.
	var worst := 0.0
	var prev := Vector2.ZERO
	var prev_h := 0.0
	for k in 60:
		var z := lerpf(WorldLayout.ford().y - 60.0, h.y + 25.0, k / 59.0)
		var p := Vector2(WorldLayout.loudwater_x(z) + 20.0, z)
		var y := hm.height(p.x, p.y)
		if k > 0:
			worst = maxf(worst, absf(y - prev_h) / p.distance_to(prev))
		prev = p
		prev_h = y
	check(worst < 0.5, "the valley's floor can be walked up from the Ford (steepest %.0f%%)" % (worst * 100.0))
	check(WorldLayout.forest_density(h, 0.9) == 0.0 and Scatter.is_kept_clear(h), "no trees on the shelf")
	check(QuestBook.DIALOGUES.has("elf_1"), "an Elf of the house greets the hero")
	# No grass grows through the paving: every corner of the terraces is inside a paved spot.
	var paved := false
	for v: Vector3 in WorldLayout.paved_spots():
		if Vector2(v.x, v.y).distance_to(h) < 0.1 and v.z > Vector2(20.2, 21.5).length():
			paved = true
	check(paved, "the house and its terraces are paved: no grass there")
	check(WorldLayout.paved_spots().size() <= 4, "the grass shader holds every paved spot")
	var q := QuestState.new(QuestBook.QUESTS)
	q.apply([{"quest": "rivendell", "stage": "seek"}, {"quest": "rivendell", "complete": "guest"}])
	check(q.check({"quest": "rivendell", "done": true}), "the hero is a guest")
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for id: String in ["elf_1", "elf_2", "elf_3"]:
		check(story.has(id) and ResourceLoader.exists("res://assets/people/%s.glb" % id), "%s is built" % id)

## Rivendell from Marcus's plan: the house's parts and outbuildings stand on the level shelf, clear of
## each other and the river; the path comes down the western side in turns a person can walk, from the
## high moor to the bridge; the walks are level; and only Elves live there.
func test_rivendell_from_the_plan() -> void:
	var hm := heights()
	for spot: Vector2 in RivendellPlan.FALLS:      # no stream hangs in the air, between its points either
		var course := RivendellPlan.fall(hm, spot)
		var high := 0.0
		for k in course.size() - 1:
			var m := (course[k] + course[k + 1]) * 0.5
			high = maxf(high, m.y - maxf(hm.height(m.x, m.z), WorldLayout.LOUDWATER_LEVEL))
		check(high < 1.0, "a stream keeps to the ground (%.1f m over it)" % high)
		check(course[0].y - course[-1].y > 10.0, "and falls (%.0f m)" % (course[0].y - course[-1].y))
	for b: Dictionary in RivendellPlan.beds():     # beds keep inside the lawn's wall
		check(RivendellPlan.local(b.pos).y + b.size.y * 0.5 < 24.0, "a bed lies on the lawn, not through its wall")
	for b: Dictionary in RivendellPlan.blocks():
		for c: Vector2 in TownPlan.corners(b):
			check(absf(hm.height(c.x, c.y) - WorldLayout.RIVENDELL_FLOOR) < 1.0, "the %s stands on the shelf (%.1f)" % [b.kind, hm.height(c.x, c.y) - WorldLayout.RIVENDELL_FLOOR])
			check(WorldLayout.loudwater_distance(c) > WorldLayout.LOUDWATER_WIDTH * 0.5 + 8.0, "the %s is clear of the river" % b.kind)
	var pts := RivendellPlan.path()
	var worst := 0.0
	for i in pts.size() - 1:
		var n := int(pts[i].distance_to(pts[i + 1]) / 3.0)
		for k in n:
			var a := pts[i].lerp(pts[i + 1], float(k) / n)
			var b := pts[i].lerp(pts[i + 1], float(k + 1) / n)
			if not Company.on_bridge(a):      # (there one walks on the deck, over the bank)
				worst = maxf(worst, absf(hm.height(a.x, a.y) - hm.height(b.x, b.y)) / a.distance_to(b))
	check(worst < 0.5, "the path can be walked (steepest %.0f%%)" % (worst * 100.0))
	check(hm.height(pts[-1].x, pts[-1].y) > WorldLayout.RIVENDELL_FLOOR + 50.0 and pts[0].distance_to(Company.bridge_west()) < 1.0, "from the high moor to the bridge")
	for f: Dictionary in DayPlan.load_days("rivendell").folk:
		check(f.who.kind == "elf", "the folk of the house are Elves")

## After Buckland's answer, Bywater's seed corn out of the Men's shed by the pool: lifted while the
## guard sleeps, bought, or fought for. The shed stands clear of the village and on level ground.
func test_seed_for_the_sowing() -> void:
	var outcomes := {}
	for path: Array in [["unseen", []], ["bribed", ["Pay 5", "Lift the bar"]], ["fought", ["Stand aside", "Draw"]], ["drawn", ["draw him off", "be there"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.MARISH
		st.gold = 12
		st.apply([{"quest": "lockholes", "stage": "go"}, {"quest": "lockholes", "complete": "bribed"},
			{"quest": "buckland_answer", "stage": "took"}, {"quest": "buckland_answer", "complete": "carried"}])
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id == "seed", "the landlord has the fields on his mind")
		_talk(st, "dragon_landlord", ["get it back", "bring it"])
		check(st.check({"quest": "seed_corn", "stage": "go"}), "the hero goes for the seed")
		check(Tale.next(st, 12.0, false) == Tale.MARISH, "nothing until the hero comes to the shed")
		st.flags["near_seed_shed"] = true
		check(Tale.next(st, 12.0, false) == Tale.SOWING, "then the sowing")
		check(Tale.begin(st, Tale.SOWING, Tale.DAY[Tale.MARISH]) == Tale.DAY[Tale.SOWING], "the calendar turns on")
		if path[0] == "fought":
			_talk(st, "shed_guard", path[1])
			check(st.flags.has("seed_hostile"), "drawing on the guard starts the fight")
			st.fire(QuestBook.TRIGGERS, "kill", "shed_guard_man")
			check(st.flags.has("seed_guard_down"), "the guard is down")
		elif path[0] == "bribed":
			_talk(st, "shed_guard", path[1])
			check(st.flags.has("seed_bribed") and st.gold == 7, "five pennies, and he goes to look at the pool")
		elif path[0] == "drawn":
			check(not ShirePlan.lads_start(st.flags, 12.0, 10.0, false), "the lads wait to be asked")
			_talk(st, "dragon_landlord", path[1])
			check(st.flags.has("seed_lads"), "the landlord sends up the hill for the Cotton lads")
			check(not ShirePlan.lads_start(st.flags, 23.0, 10.0, false), "not by night")
			check(not ShirePlan.lads_start(st.flags, 12.0, 60.0, false), "not with the hero far off")
			check(not ShirePlan.lads_start(st.flags, 12.0, 10.0, true), "not once the guard has seen the hero")
			check(ShirePlan.lads_start(st.flags, 12.0, 10.0, false), "by day, near the shed, unseen: the fight starts")
			st.apply([{"setFlag": "seed_drawn_off"}])
			check(Dialogue.new(QuestBook.DIALOGUES["shed_guard"], st).node_id == "busy", "the guard has his hands full")
		st.apply([{"give": "seed_corn"}, {"quest": "seed_corn", "stage": "back"}])
		var echoes_before := st.echoes.size()
		_talk(st, "dragon_landlord", ["Good sowing"])
		check(st.check({"quest": "seed_corn", "outcome": path[0]}), "the seed comes home: %s" % path[0])
		check(not st.items.has("seed_corn"), "the seed is given")
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path[0])
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id == "seed_after", "the fields go green")
		outcomes[path[0]] = true
	check(outcomes.size() == 4, "all four endings reached")
	var lads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	check(lads.has("cotton_lad") and lads.has("cotton_lad_2"), "the Cotton lads can be drawn")
	var poor := QuestState.new(QuestBook.QUESTS)
	check(not Dialogue.new(QuestBook.DIALOGUES["shed_guard"], poor).options().any(func(o): return String(o.text).contains("Pay 5")), "no bribe without the money")
	check(Places.date(Tale.DAY[Tale.SOWING]) == [20, "March"], "20 March")
	for id: String in ["shed_guard", "dragon_landlord"]:
		check(not JSON.stringify(QuestBook.DIALOGUES[id]).contains("Sharkey"), "no Sharkey in March (%s)" % id)
	for stage: String in QuestBook.QUESTS["seed_corn"].stages:
		check(Story.TARGETS["seed_corn"].has(stage), "the compass has somewhere to point for %s" % stage)
	# Places: by the pool, inside the village's tree-free ground, clear of cottages, holes, Road and
	# Water, on level ground, and far enough from the inn that taking the errand is not arriving.
	var hm := heights()
	var sh := ShirePlan.seed_shed(hm)
	var p: Vector2 = sh.pos
	check(p.distance_to(WorldLayout.BYWATER) < float(ShirePlan.VILLAGES.bywater.radius) * ShirePlan.CLEAR - 9.0, "no trees grow through the shed")
	check(p.distance_to(WorldLayout.BYWATER_POOL) > WorldLayout.BYWATER_POOL_RADIUS + 8.0, "out of the pool")
	check(WorldLayout.road_distance(p) > 15.0 and WorldLayout.water_closest(p).x > 17.0, "off the Road and out of the Water")
	check(TownPlan._slope_under(hm, sh) <= 1.2, "on level ground")
	for c: Dictionary in ShirePlan.cottages(hm, "bywater"):
		check(p.distance_to(c.pos) > 10.0 + (c.size as Vector2).length() * 0.5 + ShirePlan.SHED_SIZE.length() * 0.5 - 0.01, "clear of %s" % c.get("name", "a cottage"))
	for h: Dictionary in ShirePlan.holes():
		check(p.distance_to(h.pos) > float(h.width) + 13.9 or h.village != "bywater", "clear of Bywater's holes")
	check(p.distance_to(ShirePlan.green_dragon(hm).pos) > 50.0 + 1.0, "out of sight of the inn's step (the beat waits until the hero comes)")
	var g := ShirePlan.shed_guard_spot(sh)
	var at_door := ShirePlan.before_shed(sh, 0.2)
	check(g.distance_to(at_door) > Awareness.CLOSE + 0.5, "the door can be reached without walking into him")

## April 3019: the Shirriffs stop the hero at Frogmorton for breaking the Chief's Rules. Talked
## round, fined, or walked past; never a fight (they are hobbits). Their post is on the Road by the
## Floating Log, west of it, and the notice board stands clear of the inn and the Road.
func test_the_shirriffs_and_the_rules() -> void:
	var outcomes := {}
	for path: Array in [["talked", ["believe", "Thank you"]], ["fined", ["fine", "Pay 3"]], ["walked", ["Walk on", "Go on"]], ["walked", ["fine", "not pay", "Go on"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.SOWING
		st.gold = 5
		check(Tale.next(st, 12.0, false) == Tale.SOWING, "nothing before the seed corn is home")
		st.apply([{"quest": "seed_corn", "stage": "go"}, {"quest": "seed_corn", "complete": "unseen"}])
		check(Tale.next(st, 12.0, false) == Tale.SOWING, "nor until the hero comes to Frogmorton")
		st.flags["near_frogmorton"] = true
		check(Tale.next(st, 22.0, false) == Tale.SOWING, "nor by night")
		check(Tale.next(st, 12.0, false) == Tale.RULES, "then the Shirriffs")
		check(Tale.begin(st, Tale.RULES, Tale.DAY[Tale.SOWING]) == Tale.DAY[Tale.RULES], "the calendar turns on")
		st.apply([{"quest": "the_rules", "stage": "stopped"}])
		var echoes_before := st.echoes.size()
		_talk(st, "shirriff", path[1])
		check(st.check({"quest": "the_rules", "outcome": path[0]}), "past the Shirriffs: %s" % path[0])
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path[0])
		if path[0] == "fined":
			check(st.gold == 2, "three pennies' fine")
		check(not JSON.stringify(st.flags).contains("hostile"), "no fight with Shirriffs")
		check(Dialogue.new(QuestBook.DIALOGUES["shirriff"], st).node_id == "after", "they touch their caps after")
		outcomes[path[0]] = true
	check(outcomes.size() == 3, "all three endings reached")
	var poor := QuestState.new(QuestBook.QUESTS)
	poor.apply([{"quest": "the_rules", "stage": "stopped"}])
	var d := _talk(poor, "shirriff", ["fine"])
	check(not d.options().any(func(o): return String(o.text).contains("Pay 3")), "no fine paid without the money")
	check(Places.date(Tale.DAY[Tale.RULES]) == [6, "April"], "6 April")
	check(not JSON.stringify(QuestBook.DIALOGUES["shirriff"]).contains("Sharkey"), "no Sharkey in April")
	for stage: String in QuestBook.QUESTS["the_rules"].stages:
		check(Story.TARGETS["the_rules"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := heights()
	var inn := ShirePlan.floating_log(hm)
	check(not inn.is_empty(), "Frogmorton has the Floating Log")
	var post: Array = ShirePlan.shirriff_post(hm)
	check(WorldLayout.road_distance(post[0]) < 1.0, "the Shirriffs stand on the Road")
	check((post[0] as Vector2).x < (inn.pos as Vector2).x, "west of the inn, where a hero from Bywater comes first")
	for sp: Vector2 in ShirePlan.shirriff_spots(hm):
		for c: Dictionary in ShirePlan.cottages(hm, "frogmorton"):
			check(sp.distance_to(c.pos) > (c.size as Vector2).length() * 0.5 + 0.5, "no Shirriff stands in a house")
	var bd: Vector2 = ShirePlan.rules_board(hm)[0]
	check(WorldLayout.road_distance(bd) > WorldLayout.ROAD_WIDTH * 0.5, "the board is off the Road")
	check(bd.distance_to(inn.pos) > (inn.size as Vector2).y * 0.5 + 1.0, "and out from the inn's wall")

## 24 April 3019 (Tale.MILL): the old mill's date-stone, after the Rules. The landlord asks; the
## beat begins when the hero comes to the new mill by day; three ways to get the stone (Ted reads
## the names, Ted sells it, or it is taken by night), each with its echo; no fight; the site stands
## clear of Hobbiton's houses, holes and lanes, by the Water, beside the old mill.
func test_the_old_mills_stone() -> void:
	var outcomes := {}
	for path: Array in [["named", ["stone", "Read it", "Take the stone"]], ["bought", ["stone", "Pay 2", "Take the stone"]], ["unseen", []]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.RULES
		st.gold = 5
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id != "mill", "no mill before the Rules are settled")
		st.apply([{"quest": "the_rules", "stage": "stopped"}, {"quest": "the_rules", "complete": "talked"}])
		check(Tale.next(st, 12.0, false) == Tale.RULES, "nothing until the landlord asks")
		_talk(st, "dragon_landlord", ["nothing to be done", "fetch it"])
		check(st.check({"quest": "old_mill", "stage": "go"}), "the landlord asks for the stone")
		check(Tale.next(st, 12.0, false) == Tale.RULES, "nor until the hero comes to the mill")
		st.flags["near_mill"] = true
		check(Tale.next(st, 22.0, false) == Tale.RULES, "nor by night")
		check(Tale.next(st, 12.0, false) == Tale.MILL, "then the new mill")
		check(Tale.begin(st, Tale.MILL, Tale.DAY[Tale.RULES]) == Tale.DAY[Tale.MILL], "the calendar turns on")
		if path[0] == "unseen":
			st.apply([{"give": "date_stone"}, {"quest": "old_mill", "stage": "back"}])   # by night, from the heap
		else:
			check(Dialogue.new(QuestBook.DIALOGUES["ted"], st).node_id == "first", "Ted stops the hero")
			_talk(st, "ted", path[1])
		check(st.check({"quest": "old_mill", "stage": "back"}) and st.items.has("date_stone"), "the hero has the stone: %s" % path[0])
		var echoes_before := st.echoes.size()
		var gold_before := st.gold
		_talk(st, "dragon_landlord", ["everybody can see"])
		check(st.check({"quest": "old_mill", "outcome": path[0]}), "the stone home: %s" % path[0])
		check(not st.items.has("date_stone"), "the landlord keeps the stone")
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path[0])
		if path[0] == "bought":
			check(gold_before == 3 and st.gold == 7, "two pennies to Ted, four back from the landlord")
		check(not JSON.stringify(st.flags).contains("hostile"), "no fight at the mill")
		check(Dialogue.new(QuestBook.DIALOGUES["ted"], st).node_id == "after", "Ted says nothing after")
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id in ["mill_after", "row"], "the stone over the cellar door (or the next ask)")
		check(QuestBook.DIALOGUES["dragon_landlord"].nodes.row.text.contains("old stone over the cellar door"), "and he taps it as he asks")
		outcomes[path[0]] = true
	check(outcomes.size() == 3, "all three endings reached")
	var poor := QuestState.new(QuestBook.QUESTS)
	poor.apply([{"quest": "old_mill", "stage": "go"}])
	var d := _talk(poor, "ted", ["stone"])
	check(not d.options().any(func(o): return String(o.text).contains("Pay 2")), "no buying without the money")
	check(Places.date(Tale.DAY[Tale.MILL]) == [24, "April"], "24 April")
	check(not JSON.stringify(QuestBook.DIALOGUES["ted"]).contains("Sharkey"), "no Sharkey in April")
	for stage: String in QuestBook.QUESTS["old_mill"].stages:
		check(Story.TARGETS["old_mill"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := heights()
	var mill := ShirePlan.old_mill(hm)
	check(not mill.is_empty(), "Hobbiton has its old mill")
	var site := ShirePlan.mill_site(hm)
	var sp: Vector2 = site.pos
	check(sp.distance_to(mill.pos) < 45.0, "the new mill goes up beside the old one")
	var wc := WorldLayout.water_closest(sp)
	check(wc.x > WorldLayout.WATER_WIDTH * 0.5 + (site.size as Vector2).y * 0.5, "its footings are out of the stream")
	check(wc.x < 16.0, "and on its bank")
	check(WorldLayout.road_distance(sp) > 12.0, "off the lanes")
	for c: Dictionary in ShirePlan.cottages(hm, "hobbiton"):
		check(sp.distance_to(c.pos) > ((c.size as Vector2).length() + (site.size as Vector2).length()) * 0.5, "the site is clear of %s" % c.kind)
	for hh: Dictionary in ShirePlan.holes().filter(func(x): return x.village == "hobbiton"):
		check(sp.distance_to(hh.pos) > float(hh.width) + 8.0, "and of the holes")
	for p: Vector2 in [ShirePlan.mill_rubble(site), ShirePlan.ted_spot(site)]:
		check(WorldLayout.water_closest(p).x > WorldLayout.WATER_WIDTH * 0.5 + 1.0, "the rubble and Ted are on dry land")
		check(p.distance_to(sp) > (site.size as Vector2).y * 0.5, "and outside the footings")

## 20 June 3019 (Tale.ROW): Bagshot Row to be dug away; old Gamgee at Number Three. After the
## mill, the landlord asks; the beat begins when the hero comes to the Row by day; three endings
## (his things carried and he goes, the foreman paid, the foreman fought), each with its echo.
func test_bagshot_row() -> void:
	var outcomes := {}
	for path: String in ["moved", "bought", "fought", "stood"]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.MILL
		st.gold = 6
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id != "row", "no Bagshot Row before the mill's stone")
		st.apply([{"quest": "old_mill", "stage": "go"}, {"quest": "old_mill", "complete": "unseen"}])
		check(Tale.next(st, 12.0, false) == Tale.MILL, "nothing until the landlord asks")
		_talk(st, "dragon_landlord", ["What can I do", "I'll go"])
		check(st.check({"quest": "bagshot_row", "stage": "go"}), "the landlord asks")
		check(Tale.next(st, 12.0, false) == Tale.MILL, "nor until the hero comes to the Row")
		st.flags["near_bagshot"] = true
		check(Tale.next(st, 22.0, false) == Tale.MILL, "nor by night")
		check(Tale.next(st, 12.0, false) == Tale.ROW, "then Bagshot Row")
		check(Tale.begin(st, Tale.ROW, Tale.DAY[Tale.MILL]) == Tale.DAY[Tale.ROW], "the calendar turns on")
		check(Dialogue.new(QuestBook.DIALOGUES["gaffer"], st).node_id == "first", "old Gamgee on his step")
		var echoes_before := st.echoes.size()
		match path:
			"moved":
				_talk(st, "gaffer", ["empty cottage", "carry them"])
				check(st.check({"quest": "bagshot_row", "stage": "carry"}), "he will go if his things go")
				for i in 3:
					check(Dialogue.new(QuestBook.DIALOGUES["gaffer"], st).node_id == "carry_wait", "not until all three are carried")
					st.fire(QuestBook.TRIGGERS, "pickup", "row_%d" % (i + 1))
				_talk(st, "gaffer", ["Walk down the lane"])
			"bought":
				_talk(st, "row_foreman", ["Pay 5", "Go back"])
				check(st.gold == 1 and st.flags.has("row_bought"), "five pennies to the foreman")
				_talk(st, "gaffer", ["Till the autumn"])
			"stood":
				_talk(st, "gaffer", ["neighbours", "ask them"])
				check(st.flags.has("row_asking"), "he names his neighbours")
				for i in 3:
					check(Dialogue.new(QuestBook.DIALOGUES["row_foreman"], st).node_id == "first", "not until all three come out")
					st.fire(QuestBook.TRIGGERS, "pickup", "row_ask_%d" % (i + 1))
				check(st.flags.has("row_neighbours"), "the Hill comes out")
				_talk(st, "row_foreman", ["Let him go"])
				check(st.flags.has("row_stood"), "he goes, for a week")
				_talk(st, "gaffer", ["I will"])
			"fought":
				_talk(st, "row_foreman", ["Leave the old hobbit", "Draw"])
				check(st.flags.has("row_hostile"), "the foreman draws")
				st.fire(QuestBook.TRIGGERS, "kill", "row_foreman_man")
				_talk(st, "gaffer", ["Walk down the lane"])
		check(st.check({"quest": "bagshot_row", "outcome": path}), "Bagshot Row: %s" % path)
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path)
		check(Dialogue.new(QuestBook.DIALOGUES["gaffer"], st).node_id == "after", "he nods to you after")
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id in ["row_after", "harvest"], "the landlord has heard")
		outcomes[path] = true
	check(outcomes.size() == 4, "all four endings reached")
	var doors := ShirePlan.row_neighbour_doors(heights())
	check(doors.size() == 3, "three neighbours' doors on the Hill")
	for dp: Vector2 in doors:
		check(dp.distance_to(ShirePlan.gaffer_spot()) < 150.0, "near Number Three")
	var late := QuestState.new(QuestBook.QUESTS)
	late.apply([{"quest": "bagshot_row", "stage": "go"}, {"quest": "bagshot_row", "complete": "moved"}])
	late.fire(QuestBook.TRIGGERS, "pickup", "row_ask_1")
	check(not late.flags.has("row_ask_1"), "no knocking once it is settled")
	var poor := QuestState.new(QuestBook.QUESTS)
	var d := _talk(poor, "row_foreman", [])
	check(not d.options().any(func(o): return String(o.text).contains("Pay 5")), "no buying without the money")
	check(Places.date(Tale.DAY[Tale.ROW]) == [20, "June"], "20 June, before Midsummer")
	for stage: String in QuestBook.QUESTS["bagshot_row"].stages:
		check(Story.TARGETS["bagshot_row"].has(stage), "the compass has somewhere to point for %s" % stage)
	var row := ShirePlan.bagshot_row()
	check(row.size() == 3, "three holes in Bagshot Row, as on the plan")
	var gh := ShirePlan.gaffer_hole()
	for p: Vector2 in ShirePlan.gaffer_things() + [ShirePlan.gaffer_spot(), ShirePlan.row_foreman_spot()]:
		for h: Dictionary in row:
			check(p.distance_to(h.pos) > 1.0, "nothing stands inside a hole's door")
		check(WorldLayout.water_closest(p).x > WorldLayout.WATER_WIDTH, "on dry ground, out of the Water")
	check(ShirePlan.row_foreman_spot().distance_to(gh.pos) < 20.0, "the foreman stands in sight of Number Three")
	check(not JSON.stringify(QuestBook.DIALOGUES["gaffer"]).contains("Sharkey"), "no Sharkey in June")

## The Gatherers' Share (Tale.HARVEST, 24 August 3019): after Bagshot Row the landlord sends the
## hero to Farmer Cotton's, whose three uncounted sacks of barley can be hidden in the root-cellar,
## the Gatherer paid to count short, or fought. All three endings, and the places on dry ground.
func test_cotton_harvest() -> void:
	var outcomes := {}
	for path: String in ["hidden", "bribed", "fought", "rosie"]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.ROW
		st.gold = 6
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id != "harvest", "no harvest before Bagshot Row")
		st.apply([{"quest": "bagshot_row", "stage": "go"}, {"quest": "bagshot_row", "complete": "moved"}])
		check(Tale.next(st, 12.0, false) == Tale.ROW, "nothing until the landlord asks")
		_talk(st, "dragon_landlord", ["What does he want", "I'll go"])
		check(st.check({"quest": "cotton_harvest", "stage": "go"}), "the landlord asks")
		check(Tale.next(st, 12.0, false) == Tale.ROW, "nor until the hero comes to the farm")
		st.flags["near_cotton"] = true
		check(Tale.next(st, 22.0, false) == Tale.ROW, "nor by night")
		check(Tale.next(st, 12.0, false) == Tale.HARVEST, "then the harvest")
		check(Tale.begin(st, Tale.HARVEST, Tale.DAY[Tale.ROW]) == Tale.DAY[Tale.HARVEST], "the calendar turns on")
		check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "first", "Farmer Cotton at his gate")
		var echoes_before := st.echoes.size()
		match path:
			"hidden":
				_talk(st, "cotton", ["before he looked", "carry them"])
				check(st.check({"quest": "cotton_harvest", "stage": "carry"}), "three sacks to hide")
				for i in 3:
					check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "carry_wait", "not until all three are hidden")
					st.fire(QuestBook.TRIGGERS, "pickup", "harvest_%d" % (i + 1))
				_talk(st, "cotton", ["Thank you"])
			"bribed":
				_talk(st, "gatherer", ["Pay 5", "Go back"])
				check(st.gold == 1 and st.flags.has("harvest_bribed"), "five pennies to the Gatherer")
				_talk(st, "cotton", ["Eat well"])
			"rosie":
				check(Dialogue.new(QuestBook.DIALOGUES["rosie"], st).node_id == "harvest", "Rosie on the step")
				check(ShirePlan.harvest_caught(st.flags, true), "a watching Gatherer would catch a sack going by")
				_talk(st, "rosie", ["Keep him talking"])
				check(not ShirePlan.harvest_caught(st.flags, true), "not while Rosie has him")
				check(Dialogue.new(QuestBook.DIALOGUES["gatherer"], st).node_id == "rosie", "he has ears only for Rosie")
				_talk(st, "cotton", ["before he looked", "carry them"])
				for i in 3:
					st.fire(QuestBook.TRIGGERS, "pickup", "harvest_%d" % (i + 1))
				_talk(st, "cotton", ["Gladly"])
			"fought":
				_talk(st, "gatherer", ["Leave the farm", "Draw"])
				check(st.flags.has("harvest_hostile"), "the Gatherer draws")
				st.fire(QuestBook.TRIGGERS, "kill", "gatherer_man")
				_talk(st, "cotton", ["sorry"])
		check(st.check({"quest": "cotton_harvest", "outcome": path}), "the Gatherers' share: %s" % path)
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path)
		check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "after", "a place at his table after")
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id in ["harvest_after", "arms"], "the landlord has heard")
		outcomes[path] = true
	check(outcomes.size() == 4, "all four endings reached")
	var caught := QuestState.new(QuestBook.QUESTS)
	caught.gold = 6
	check(not ShirePlan.harvest_caught(caught.flags, false), "an unseen sack is not caught")
	caught.apply([{"setFlag": "harvest_caught"}])
	var cd := Dialogue.new(QuestBook.DIALOGUES["gatherer"], caught)
	check(cd.node_id == "caught" and cd.options().size() == 3 and cd.options().any(func(o): return o.locked), "caught: pay, talk him down if you can, or fight")
	_talk(caught, "gatherer", ["Pay 5", "Go back"])
	check(caught.flags.has("harvest_bribed"), "paid, he counts short after all")
	var poor := QuestState.new(QuestBook.QUESTS)
	var d := _talk(poor, "gatherer", [])
	check(not d.options().any(func(o): return String(o.text).contains("Pay 5")), "no bribing without the money")
	check(Places.date(Tale.DAY[Tale.HARVEST]) == [24, "August"], "24 August, harvest")
	for stage: String in QuestBook.QUESTS["cotton_harvest"].stages:
		check(Story.TARGETS["cotton_harvest"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := HeightMap.new()
	hm.load_baked()
	var farm := ShirePlan.cotton_farm(hm)
	check(not farm.is_empty() and farm.kind == "house" and farm.village == "bywater", "Farmer Cotton's is a Bywater house")
	var inn: Vector2 = ShirePlan.green_dragon(hm).pos
	check((farm.pos as Vector2).distance_to(inn) > 30.0, "at the top of the lane, away from the inn")
	var others: Array = ShirePlan.cottages(hm, "bywater").filter(func(c): return c.pos != farm.pos)
	var spots: Array = ShirePlan.harvest_sacks(hm) + ShirePlan.harvest_stooks(hm) + [ShirePlan.cotton_spot(hm), ShirePlan.gatherer_spot(hm)]
	for p: Vector2 in spots:
		check(WorldLayout.water_closest(p).x > WorldLayout.WATER_WIDTH and p.distance_to(WorldLayout.BYWATER_POOL) > WorldLayout.BYWATER_POOL_RADIUS, "on dry ground, out of the Water")
		check(not others.any(func(c): return _inside_house(p, c, 1.0)), "nothing of the farm's inside another house")
		check(not _inside_house(p, farm, 0.3), "nor inside the farmhouse")
		check(ShirePlan.holes().all(func(h): return p.distance_to(h.pos) > float(h.width)), "nor in a hole's bank")
	check(ShirePlan.gatherer_spot(hm).distance_to(farm.pos) < 20.0, "the Gatherer stands in sight of the farm")
	for p: Vector2 in ShirePlan.harvest_stooks(hm):
		check(p.distance_to(WorldLayout.BYWATER_POOL) > WorldLayout.BYWATER_POOL_RADIUS + 6.0, "the stooks stand in the field, not on the pool's shore")
		check(WorldLayout.road_distance(p) > WorldLayout.road_half_width(p) + 1.0, "nor on the Road")
	check(not JSON.stringify(QuestBook.DIALOGUES["cotton"]).contains("Sharkey"), "no Sharkey in August")

## Bows for Bywater (Tale.ARMS, 12 October 3019): after the harvest the landlord sends the hero to
## the young Took for a bundle of old bows, to be hidden at Farmer Cotton's. A Man searches the
## lane by day: come back by night, pay him, or fight him.
func test_bows_for_bywater() -> void:
	var outcomes := {}
	for path: String in ["unseen", "bribed", "fought", "wain"]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.HARVEST
		st.gold = 6
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id != "arms", "no bows before the harvest")
		st.apply([{"quest": "cotton_harvest", "stage": "go"}, {"quest": "cotton_harvest", "complete": "hidden"}])
		_talk(st, "dragon_landlord", ["Comes to what", "fetch them"])
		check(st.check({"quest": "bows_for_bywater", "stage": "go"}), "the landlord asks")
		check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "bows", "the young Took has the bows")
		_talk(st, "took", ["Not yet"])
		check(st.check({"quest": "bows_for_bywater", "stage": "carry"}) and st.items.has("bundle_of_bows"), "a bundle to carry")
		st.flags["near_cotton"] = true
		check(Tale.next(st, 22.0, false) == Tale.HARVEST, "not by night")
		st.time = floor(st.time) + 22.0 / 24.0
		check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "arms_wait", "no hiding them before the Men are in the lane")
		check(Tale.next(st, 12.0, false) == Tale.ARMS, "then October, by day")
		check(Tale.begin(st, Tale.ARMS, Tale.DAY[Tale.HARVEST]) == Tale.DAY[Tale.ARMS], "the calendar turns on")
		st.time = floor(st.time) + 12.0 / 24.0
		check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "arms_wait", "not with him watching")
		var echoes_before := st.echoes.size()
		match path:
			"unseen":
				st.time = floor(st.time) + 23.0 / 24.0
				_talk(st, "cotton", ["Soon"])
			"bribed":
				_talk(st, "searcher", ["Pay 5", "Go on"])
				check(st.gold == 1 and st.flags.has("arms_bribed"), "five pennies to the Man in the lane")
				_talk(st, "cotton", ["Soon"])
			"wain":
				check(Dialogue.new(QuestBook.DIALOGUES["jolly"], st).node_id == "wain", "Jolly at the wain")
				_talk(st, "jolly", ["Put the bundle in the wain"])
				check(st.flags.has("arms_wain"), "the bows go up under the hay")
				_talk(st, "cotton", ["Soon"])
			"fought":
				_talk(st, "searcher", ["No.", "Draw"])
				check(st.flags.has("arms_hostile"), "he draws")
				st.fire(QuestBook.TRIGGERS, "kill", "searcher_man")
				_talk(st, "cotton", ["Not yet"])
		check(st.check({"quest": "bows_for_bywater", "outcome": path}), "bows for Bywater: %s" % path)
		check(not st.items.has("bundle_of_bows") or int(st.items.bundle_of_bows) == 0, "the bows are left in the cellar")
		check(st.echoes.size() == echoes_before + 1, "%s has an echo" % path)
		check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "arms_after", "rabbits, after")
		check(Dialogue.new(QuestBook.DIALOGUES["took"], st).node_id == "bows_after", "the Took winks")
		check(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st).node_id.begins_with("arms_after"), "the landlord says nothing, carefully")
		check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "arms_after", "and Farmer Cotton talks of rabbits")
		outcomes[path] = true
	check(outcomes.size() == 4, "all four endings reached")
	var w: Array = ShirePlan.hay_wain()
	for sp: Vector2 in ShirePlan.lane_stumps():
		check(sp.distance_to(w[0]) > 3.0, "the wain stands clear of the lane's stumps")
	check(absf(ShirePlan.battle_lane(0.4).distance_to(w[0]) - 2.2) < 0.01, "on the lane, inside its hedges")
	var ppl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	check(ppl.has("jolly"), "Jolly can be drawn")
	var poor := QuestState.new(QuestBook.QUESTS)
	var d := _talk(poor, "searcher", [])
	check(not d.options().any(func(o): return String(o.text).contains("Pay 5")), "no bribing without the money")
	check(Places.date(Tale.DAY[Tale.ARMS]) == [12, "October"], "12 October")
	for stage: String in QuestBook.QUESTS["bows_for_bywater"].stages:
		check(Story.TARGETS["bows_for_bywater"].has(stage), "the compass has somewhere to point for %s" % stage)

## The Shire rises (Tale.HOMECOMING, 1 November, and Tale.BYWATER, 3 November 3019): the four come
## home to Bywater; Merry asks the hero to hold the Road west of the village while the hobbits fight
## in the lane (the Scouring belongs to the hobbits). The hero never fights in the lane.
func test_the_shire_rises() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.ARMS
	st.flags["near_cotton"] = true
	check(Tale.next(st, 18.0, false) == Tale.ARMS, "not before the bows are hidden")
	st.apply([{"quest": "bows_for_bywater", "stage": "go"}, {"quest": "bows_for_bywater", "complete": "unseen"}])
	check(Tale.next(st, 11.0, false) == Tale.ARMS, "not in the morning")
	check(Tale.next(st, 18.0, false) == Tale.HOMECOMING, "the four ride in at dusk")
	check(Tale.begin(st, Tale.HOMECOMING, Tale.DAY[Tale.ARMS]) == Tale.DAY[Tale.HOMECOMING], "on the first of November")
	st.apply([{"quest": "the_rising", "stage": "gather"}])
	for id: String in ["pippin_home", "sam_home", "frodo_home"]:
		check(Dialogue.new(QuestBook.DIALOGUES[id], st).node_id == "first", "%s is home" % id)
	_talk(st, "merry_home", ["What can I do", "Nothing gets by"])
	check(st.check({"quest": "the_rising", "stage": "hold"}), "Merry asks the hero to hold the Road")
	check(Tale.next(st, 12.0, false) == Tale.HOMECOMING, "not until the hero is on the Road")
	st.flags["near_waymeet_road"] = true
	check(Tale.next(st, 20.0, false) == Tale.HOMECOMING, "nor by night")
	check(Tale.next(st, 9.0, false) == Tale.BYWATER, "the morning of the battle")
	check(Tale.begin(st, Tale.BYWATER, Tale.DAY[Tale.HOMECOMING]) == Tale.DAY[Tale.BYWATER], "on the third of November")
	check(Dialogue.new(QuestBook.DIALOGUES["merry_home"], st).node_id == "hold_wait", "nothing to tell till the Road is held")
	st.flags["rising_held"] = true
	var echoes_before := st.echoes.size()
	_talk(st, "merry_home", ["Shire's work"])
	check(st.check({"quest": "the_rising", "outcome": "held"}), "the Road held, the battle won")
	check(st.echoes.size() == echoes_before + 1, "an echo")
	for id: String in ["merry_home", "pippin_home", "frodo_home"]:
		check(Dialogue.new(QuestBook.DIALOGUES[id], st).node_id == "after", "%s after the battle" % id)
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id == "row", "Sam, after the battle, thinks of his old dad")
	check(Places.date(Tale.DAY[Tale.HOMECOMING]) == [1, "November"] and Places.date(Tale.DAY[Tale.BYWATER]) == [3, "November"], "the books' days")
	for stage: String in QuestBook.QUESTS["the_rising"].stages:
		check(Story.TARGETS["the_rising"].has(stage), "the compass has somewhere to point for %s" % stage)
	# The Road held is out on the Road, away from the lane and the houses, and the Men come along it.
	var hm := HeightMap.new()
	hm.load_baked()
	var hold := ShirePlan.waymeet_hold()
	var from := ShirePlan.waymeet_men_from()
	check(WorldLayout.road_distance(hold) < 1.0 and WorldLayout.road_distance(from) < 1.0, "on the Road")
	check(WorldLayout.road_along(from) < WorldLayout.road_along(hold), "the Men come from the west, from Waymeet")
	check(from.distance_to(hold) > 100.0, "far enough to see them coming")
	for id: String in ["bywater", "hobbiton"]:
		for c: Dictionary in ShirePlan.cottages(hm, id):
			check((c.pos as Vector2).distance_to(hold) > 40.0, "the Road held is out of the village (%s)" % id)
	check(WorldLayout.water_closest(hold).x > WorldLayout.WATER_WIDTH, "and out of the Water")
	var farm := ShirePlan.cotton_farm(hm)
	for e: Array in ShirePlan.homecoming_spots(hm):
		var p: Vector2 = e[1]
		check(not _inside_house(p, farm, 0.3), "%s stands outside the farmhouse" % e[0])
		check(not ShirePlan.harvest_sacks(hm).any(func(s): return p.distance_to(s) < 1.0), "%s is clear of the sacks" % e[0])
	# The lane on the battle's morning: carts across it, archers either side, none in a house or
	# the Water, all between the Road and the village.
	var houses: Array = ShirePlan.cottages(hm, "bywater")
	var lane_spots: Array = ShirePlan.battle_archers()
	for c: Array in ShirePlan.battle_carts():
		lane_spots.append(c[0])
	for p: Vector2 in lane_spots:
		check(not houses.any(func(h): return _inside_house(p, h, 1.5)), "the lane's carts and archers stand outside the houses")
		check(WorldLayout.water_closest(p).x > WorldLayout.WATER_WIDTH and p.distance_to(WorldLayout.BYWATER_POOL) > WorldLayout.BYWATER_POOL_RADIUS + 2.0, "and out of the water")
		check(WorldLayout.road_distance(p) > WorldLayout.road_half_width(p), "and off the Road")
	# Hedges either side of the lane, long enough to read as a lane, clear of houses, water, Road.
	var hedges := ShirePlan.lane_hedges(hm)
	check(hedges.size() > 150, "the lane is hedged (%d clumps)" % hedges.size())
	for p: Vector2 in hedges:
		if houses.any(func(h): return _inside_house(p, h, 1.0)) or WorldLayout.road_distance(p) < WorldLayout.road_half_width(p) + 1.0:
			check(false, "a lane hedge stands in a house or on the Road at %s" % str(p))
			break
	for p: Vector2 in ShirePlan.battle_archers():
		check(hedges.all(func(h): return p.distance_to(h) > 1.0), "the archers stand behind the hedge, not in it")
	# The Scouring belongs to the hobbits: no hero line claims the lane.
	check(not JSON.stringify(QuestBook.QUESTS["the_rising"]).contains("I fought in the lane"), "the hero holds the Road, not the lane")

## Number Three (Tale.NEW_ROW, 6 April 3020): after the battle Sam asks the hero to help his old
## dad home; in the spring the Row is dug out fresh, and the hero carries old Gamgee's things back up
## the lane, as they were carried down.
func test_number_three() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.BYWATER
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id != "row", "nothing before the battle is over")
	st.apply([{"quest": "the_rising", "stage": "gather"}, {"quest": "the_rising", "complete": "held"}])
	st.flags["rising_held"] = true
	_talk(st, "sam_home", ["glad to"])
	check(st.check({"quest": "new_row", "stage": "go"}), "Sam asks")
	check(Dialogue.new(QuestBook.DIALOGUES["gaffer"], st).node_id != "home_first", "the Row is not dug yet in November")
	st.flags["near_bagshot"] = true
	check(Tale.next(st, 21.0, false) == Tale.BYWATER, "not by night")
	check(Tale.next(st, 11.0, false) == Tale.NEW_ROW, "the spring")
	check(Tale.begin(st, Tale.NEW_ROW, Tale.DAY[Tale.BYWATER]) == Tale.DAY[Tale.NEW_ROW], "the calendar turns into the new year")
	check(Places.date(Tale.DAY[Tale.NEW_ROW]) == [6, "April"], "6 April")
	_talk(st, "gaffer", ["fetch them"])
	check(st.check({"quest": "new_row", "stage": "carry"}), "his things are down the lane")
	for i in 3:
		check(Dialogue.new(QuestBook.DIALOGUES["gaffer"], st).node_id == "home_wait", "not until all three are home")
		st.fire(QuestBook.TRIGGERS, "pickup", "newrow_%d" % (i + 1))
	var echoes_before := st.echoes.size()
	_talk(st, "gaffer", ["Welcome home"])
	check(st.check({"quest": "new_row", "outcome": "home"}), "old Gamgee is home")
	check(st.echoes.size() == echoes_before + 1, "an echo")
	check(Dialogue.new(QuestBook.DIALOGUES["gaffer"], st).node_id == "home_after", "best on the Hill")
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id in ["row_after", "trees"], "Sam has heard")
	for stage: String in QuestBook.QUESTS["new_row"].stages:
		check(Story.TARGETS["new_row"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := HeightMap.new()
	hm.load_baked()
	var cot := ShirePlan.gaffer_cottage(hm)
	check(not cot.is_empty() and cot.kind == "house", "a cottage down the lane")
	var houses: Array = ShirePlan.cottages(hm, "hobbiton")
	for p: Vector2 in ShirePlan.new_row_things(hm):
		check(not houses.any(func(h): return _inside_house(p, h, 0.2)), "his things stand outside the houses")
		check(WorldLayout.water_closest(p).x > WorldLayout.WATER_WIDTH, "and out of the Water")
		check(ShirePlan.holes().all(func(h): return p.distance_to(h.pos) > float(h.width)), "and out of the holes' banks")

## Rule: `"not": true` only negates a flag; anything else is negated by wrapping it, as
## {"not": {...}}. Every condition in the book is checked.
func test_not_true_only_on_flags() -> void:
	var bad: Array = []
	var walk := func(v: Variant, path: String, me: Callable) -> void:
		if v is Dictionary:
			if (v as Dictionary).get("not") is bool and not (v as Dictionary).has("flag"):
				bad.append(path)
			for k in v:
				me.call(v[k], path + "/" + str(k), me)
		elif v is Array:
			for i in (v as Array).size():
				me.call(v[i], path + "/" + str(i), me)
	walk.call(QuestBook.DIALOGUES, "dialogues", walk)
	walk.call(QuestBook.TRIGGERS, "triggers", walk)
	check(bad.is_empty(), "\"not\": true is used only with a flag %s" % str(bad))

## The Fight at Bree (autumn 3019): word at the Green Dragon (Barliman's letter for a friend of
## Bree), the West-gate held at dusk; what the hero did with Ferny and Ulbert in 3018 comes back.
func test_the_fight_at_bree() -> void:
	var outcomes := {}
	for path: Array in [["held", []], ["ulbert_away", ["ulbert_spared"]], ["ulbert_came", ["ulbert_bribed"]], ["held", ["ulbert_spared", "ulbert_dead"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.flags["tale"] = Tale.HARVEST
		for f: String in path[1]:
			st.flags[f] = true
		st.apply([{"quest": "cotton_harvest", "stage": "go"}, {"quest": "cotton_harvest", "complete": "hidden"}])
		var d := Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], st)
		check(d.options().any(func(o: Dictionary) -> bool: return String(o.text).contains("news from Bree")), "the landlord has news from Bree")
		_talk(st, "dragon_landlord", ["news from Bree", "I'll go"])
		check(st.check({"quest": "bree_fight", "stage": "go"}), "the hero goes back to Bree")
		st.apply([{"quest": "bree_fight", "stage": "hold"}, {"quest": "bree_fight", "stage": "after"}, {"setFlag": "met_barliman"}])
		check(BreeFight.outcome(st.flags) == path[0], "Ulbert's part: %s" % path[0])
		_talk(st, "barliman", ["southerners are gone", "Drink with him"])
		check(st.check({"quest": "bree_fight", "outcome": path[0]}), "the fight at Bree: %s" % path[0])
		check(st.echoes.size() >= 1, "%s has an echo" % path[0])
		outcomes[path[0]] = true
	check(outcomes.size() == 3, "all three endings reached")
	var friend := QuestState.new(QuestBook.QUESTS)
	friend.flags["tale"] = Tale.HARVEST
	friend.flags["bree_friend"] = true
	friend.apply([{"quest": "cotton_harvest", "stage": "go"}, {"quest": "cotton_harvest", "complete": "hidden"}])
	_talk(friend, "dragon_landlord", ["news from Bree", "Take the letter", "I'll go"])
	check(friend.check({"quest": "bree_fight", "stage": "go"}), "Barliman writes to his friend")
	var late := QuestState.new(QuestBook.QUESTS)
	late.flags["tale"] = Tale.HOMECOMING
	late.apply([{"quest": "cotton_harvest", "stage": "go"}, {"quest": "cotton_harvest", "complete": "hidden"}])
	check(not JSON.stringify(Dialogue.new(QuestBook.DIALOGUES["dragon_landlord"], late).options()).contains("news from Bree"), "not once the four are home")
	check(BreeFight.band_size({}) == 4 and BreeFight.band_size({"ulbert_spared": true}) == 2 and BreeFight.band_size({"ulbert_bribed": true}) == 6, "how many come")
	check(BreeFight.ambushed({"ferny_enemy": true}) and not BreeFight.ambushed({}), "Ferny remembers who faced him")
	check(BreeFight.dusk(19.0) and not BreeFight.dusk(12.0), "they come at dusk")
	for stage: String in QuestBook.QUESTS["bree_fight"].stages:
		check(Story.TARGETS["bree_fight"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := heights()
	for dist: float in [BreeFight.COME_FROM, BreeFight.AMBUSH_AT]:
		var p := BreeFight.west_of_gate(dist)
		check(WorldLayout.road_distance(p) < 2.0 and p.distance_to(BreeFight.gate()) > dist * 0.8, "on the Road west of the gate (%d m)" % int(dist))
		check(hm.height(p.x, p.y) > WorldLayout.RIVER_LEVEL, "on dry ground")
	check(not JSON.stringify(QuestBook.DIALOGUES["barliman"]).contains("Mat Heathertoes, and Rowlie"), "the dead named in our own words")

## A Pony Comes Home (spring 3019): the stray at the Chetwood's edge, shy of a running hero, taken
## with an apple, led to Brannock's stable, where Barliman knows him.
func test_a_pony_comes_home() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["met_barliman"] = true
	st.flags["tale"] = Tale.BOUNDS
	check(not JSON.stringify(Dialogue.new(QuestBook.DIALOGUES["barliman"], st).options()).contains("stray pony"), "not before he has come back")
	st.flags["tale"] = Tale.SOWING
	_talk(st, "barliman", ["stray pony", "come to me"])
	check(st.check({"quest": "pony_home", "stage": "coax"}) and st.check({"hasItem": "apple"}), "an apple from Nob")
	st.apply([{"take": "apple"}])
	st.fire(QuestBook.TRIGGERS, "use", "stray_pony")
	check(st.check({"quest": "pony_home", "stage": "coax"}), "no apple, no pony")
	st.apply([{"give": "apple"}])
	st.fire(QuestBook.TRIGGERS, "use", "stray_pony")
	check(st.check({"quest": "pony_home", "stage": "lead"}) and not st.check({"hasItem": "apple"}), "he takes the apple and follows")
	check(not JSON.stringify(Dialogue.new(QuestBook.DIALOGUES["barliman"], st).options()).contains("brought in the stray"), "not until he is in the stable")
	st.flags["stray_stabled"] = true
	_talk(st, "barliman", ["brought in the stray", "come back"])
	check(st.check({"quest": "pony_home", "outcome": "home"}) and st.echoes.size() == 1, "Barliman keeps him for whoever owns him")
	check(PonyHome.shies(10.0, 4.0) and not PonyHome.shies(10.0, 1.4) and not PonyHome.shies(20.0, 6.0), "he shies from a runner close by")
	var hm := heights()
	var g := PonyHome.grazing(hm)
	check(WorldLayout.town_ellipse(g) > 1.5 and WorldLayout.road_distance(g) > 60.0, "out of town, off the Road")
	check(hm.normal(g.x, g.y).y > 0.96, "on level grass")
	check(g.distance_to(WorldLayout.TOWN_CENTRE) < 1500.0, "near Bree")
	var to := PonyHome.shy_to(g + Vector2(40.0, 0.0), g + Vector2(30.0, 0.0), g)
	check(to.distance_to(g) <= PonyHome.ROAM + 0.01, "he keeps near his grazing")
	check(PonyHome.open(Tale.LOCKHOLES) and not PonyHome.open(Tale.HOMECOMING) and not PonyHome.open(Tale.COMPANY), "only while the four are away")
	for stage: String in QuestBook.QUESTS["pony_home"].stages:
		check(Story.TARGETS["pony_home"].has(stage), "the compass has somewhere to point for %s" % stage)

## Lobelia's Umbrella (summer 3019): two of the Chief's Men taking old Lobelia from Bag End's gate;
## calm them, stand in their way, or keep out of it. Whatever happens she goes to the Lockholes (as
## in the book), and comes out after the battle.
func test_lobelias_umbrella() -> void:
	var outcomes := {}
	for path: Array in [["calmed", ["old woman", "Watch her go"]], ["watched", ["Keep out of it", "Let them go"]], ["stood", ["Draw"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.apply([{"quest": "lobelia", "stage": "scene"}])
		_talk(st, "lobelia", path[1])
		if path[0] == "stood":
			check(st.flags.has("lobelia_hostile") and not st.check({"quest": "lobelia", "done": true}), "a fight")
			st.apply([{"quest": "lobelia", "complete": "stood"}])
		check(st.check({"quest": "lobelia", "outcome": path[0]}), "Lobelia: %s" % path[0])
		var echo: Dictionary = st.echoes[0]
		check(String(echo.text).contains("Lockholes") and String(echo.text).contains("Bag End"), "she comes out after the battle, and gives Bag End back")
		check(float(echo.at) - st.time >= Tale.DAY[Tale.BYWATER] - Tale.DAY[Tale.MILL], "not before the battle")
		outcomes[path[0]] = true
	check(outcomes.size() == 3, "all three endings reached")
	check(ShirePlan.lobelia_time(Tale.MILL, 12.0) and ShirePlan.lobelia_time(Tale.ROW, 12.0), "between the mill and the harvest")
	check(not ShirePlan.lobelia_time(Tale.MILL, 22.0) and not ShirePlan.lobelia_time(Tale.HARVEST, 12.0) and not ShirePlan.lobelia_time(Tale.SOWING, 12.0), "by day, and only then")
	for stage: String in QuestBook.QUESTS["lobelia"].stages:
		check(Story.TARGETS["lobelia"].has(stage), "the compass has somewhere to point for %s" % stage)
	var ppl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	check(ppl.has("lobelia"), "Lobelia can be drawn")

## The Man Who Wants Out (spring 3019): a young Man of the Chief's behind the Green Dragon; what
## the hero does with him shows at the Battle of Bywater.
func test_the_man_who_wants_out() -> void:
	var outcomes := {}
	for path: Array in [["south", ["Pay 5", "Let him go"]], ["tooks", ["to the Tooks", "Go back"]], ["eyes", ["Keep your ears open", "(Go)"]], ["stayed", ["chose your side", "(Go)"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.gold = 6
		st.apply([{"quest": "deserter", "stage": "met"}])
		_talk(st, "deserter", path[1])
		check(st.check({"quest": "deserter", "outcome": path[0]}), "the young Man: %s" % path[0])
		outcomes[path[0]] = true
		var line := Deserter.battle_line(st)
		check((line != "") == (path[0] != "south"), "the battle remembers him: %s" % path[0])
	check(outcomes.size() == 4, "all four endings reached")
	var poor := QuestState.new(QuestBook.QUESTS)
	check(not Dialogue.new(QuestBook.DIALOGUES["deserter"], poor).options().any(func(o): return String(o.text).contains("Pay 5")), "nothing to give without money")
	check(not JSON.stringify(QuestBook.DIALOGUES["deserter"]).contains("Sharkey"), "no Sharkey before the autumn")
	check(Deserter.about(Tale.SOWING, 20.0) and not Deserter.about(Tale.SOWING, 12.0) and not Deserter.about(Tale.HARVEST, 20.0), "at dusk, sowing to harvest")
	var hm := heights()
	var sp := Deserter.spot(hm)
	var inn: Dictionary = ShirePlan.green_dragon(hm)
	check(sp.distance_to(inn.pos) < 20.0 and sp.distance_to(inn.pos) > (inn.size as Vector2).y * 0.5, "behind the inn, outside its walls")
	for stage: String in QuestBook.QUESTS["deserter"].stages:
		check(Story.TARGETS["deserter"].has(stage), "the compass has somewhere to point for %s" % stage)

## Robin Smallburrow's Feather (April 3019): asked by the youngest Shirriff after talking the Rules
## through; the Rules board at the Floating Log, torn down or written on, by night.
func test_robin_smallburrows_feather() -> void:
	for path: Array in [["torn", "Pull the board"], ["written", "Write one more Rule"]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.apply([{"quest": "the_rules", "stage": "stopped"}])
		_talk(st, "shirriff", ["believe", "Thank you", "see to it"])
		check(st.check({"quest": "the_rules", "outcome": "talked"}), "the Rules talked through")
		check(st.check({"quest": "robin_feather", "stage": "board"}), "Robin asks")
		_talk(st, "rules_board", [path[1]])
		check(st.check({"quest": "robin_feather", "outcome": path[0]}) and st.echoes.size() >= 1, "the board: %s" % path[0])
		check(st.flags.has("rules_board_down") == (path[0] == "torn"), "only torn down takes it off its post")
	var fined := QuestState.new(QuestBook.QUESTS)
	fined.gold = 5
	fined.apply([{"quest": "the_rules", "stage": "stopped"}])
	_talk(fined, "shirriff", ["fine", "Pay 3"])
	check(fined.check({"quest": "robin_feather", "notStarted": true}), "Robin only speaks to one who asked the question")
	for stage: String in QuestBook.QUESTS["robin_feather"].stages:
		check(Story.TARGETS["robin_feather"].has(stage), "the compass has somewhere to point for %s" % stage)

## Apples in the Night (the year of plenty): a starving Man left over from the Chief's in Farmer
## Cotton's orchard; the young Man the hero would not help, if it was so.
func test_apples_in_the_night() -> void:
	for path: Array in [["shirriffs", ["Shirriffs", "Hand him over"]], ["sack", ["sack", "Watch him go"]]]:
		var st := QuestState.new(QuestBook.QUESTS)
		st.apply([{"quest": "apple_thief", "stage": "caught"}])
		check(Dialogue.new(QuestBook.DIALOGUES["apple_thief"], st).node_id == "first", "a stranger")
		_talk(st, "apple_thief", path[1])
		check(st.check({"quest": "apple_thief", "outcome": path[0]}), "the apple thief: %s" % path[0])
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.apply([{"quest": "deserter", "stage": "met"}, {"quest": "deserter", "complete": "stayed"}, {"quest": "apple_thief", "stage": "caught"}])
	check(Dialogue.new(QuestBook.DIALOGUES["apple_thief"], st2).node_id == "known", "the young Man from behind the Green Dragon")
	check(ShirePlan.apple_thief_time(Tale.PLENTY, 23.0) and not ShirePlan.apple_thief_time(Tale.PLENTY, 12.0) and not ShirePlan.apple_thief_time(Tale.WEDDING, 23.0), "by night in the year of plenty")
	var hm := heights()
	var sp := ShirePlan.apple_thief_spot(hm)
	for b: Vector2 in ShirePlan.plenty_baskets(hm):
		check(sp.distance_to(b) > 1.5, "clear of the apple baskets")
	var ppl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	check(ppl.has("apple_thief") and ppl.has("deserter"), "they can be drawn")

## Old choices come back (quest review, 22 Dec 2026): the barrow gold stays cold until it is laid
## back; telling Strider about Ferny, or Hob's talk of the towers, leads to the Ranger's Cache.
func test_old_choices_come_back() -> void:
	# The barrow gold: lower strength at night while you carry it, gone once laid back.
	var st := QuestState.new(QuestBook.QUESTS)
	check(FallenBarrow.health_max(st.flags, 23.0) == 100.0, "no cold without the gold")
	st.apply([{"quest": "fallen_door", "stage": "seek"}, {"setFlag": "barrow_gold_done"}, {"setFlag": "barrow_took"}, {"gold": 15}, {"quest": "fallen_door", "complete": "took"}])
	check(FallenBarrow.health_max(st.flags, 23.0) < 100.0 and FallenBarrow.health_max(st.flags, 2.0) < 100.0, "the gold is cold at night")
	check(FallenBarrow.health_max(st.flags, 12.0) == 100.0, "not by day")
	_talk(st, "barrow_back", ["Lay the gold back"])
	check(st.flags.has("barrow_given_back") and st.gold == 0, "laid back, all of it")
	check(st.check({"quest": "fallen_door", "outcome": "given_back"}), "the journal says so")
	check(st.echoes.all(func(e: Dictionary) -> bool: return e.outcome != "took"), "the cold echo no longer comes")
	check(FallenBarrow.health_max(st.flags, 23.0) == 100.0, "and the cold lets go")
	var poor := QuestState.new(QuestBook.QUESTS)
	poor.apply([{"setFlag": "barrow_took"}, {"quest": "fallen_door", "stage": "seek"}, {"quest": "fallen_door", "complete": "took"}])
	var d := _talk(poor, "barrow_back", [])
	check(not d.options().any(func(o: Dictionary) -> bool: return String(o.text).begins_with("Lay")), "spent gold cannot be laid back")
	# The Ranger's Cache, by Hob's word.
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.apply([{"quest": "woodcutters_supper", "stage": "ask"}, {"quest": "woodcutters_supper", "complete": "brought"}])
	_talk(st2, "woodcutter", ["Did you ever look", "go and look"])
	check(st2.check({"quest": "ranger_cache", "stage": "seek"}), "Hob tells of the new cairn")
	st2.fire(QuestBook.TRIGGERS, "pickup", "ranger_cache")
	check(st2.check({"quest": "ranger_cache", "stage": "letter"}) and st2.check({"hasItem": "ranger_letter"}), "the pack and the letter")
	st2.apply([{"setFlag": "met_barliman"}])
	_talk(st2, "barliman", ["Ranger's letter", "keep the knife"])
	check(st2.check({"quest": "ranger_cache", "outcome": "kept"}) and st2.check({"hasItem": "ranger_knife"}), "kept the knife")
	# ...or by the Ranger's token, for telling Strider.
	var st3 := QuestState.new(QuestBook.QUESTS)
	st3.apply([{"setFlag": "met_barliman"}, {"setFlag": "strider_trust"}])
	var early := _talk(st3, "barliman", [])
	check(not early.options().any(func(o: Dictionary) -> bool: return String(o.text).contains("left here for me")), "not before the winter")
	st3.flags["tale"] = Tale.COMPANY
	_talk(st3, "barliman", ["left here for me", "know the hill"])
	check(st3.check({"quest": "ranger_cache", "stage": "seek"}), "the Ranger's token")
	st3.fire(QuestBook.TRIGGERS, "pickup", "ranger_cache")
	_talk(st3, "barliman", ["Ranger's letter", "That's all of it"])
	check(st3.check({"quest": "ranger_cache", "outcome": "returned"}) and not st3.check({"hasItem": "ranger_letter"}), "all of it to Barliman")
	for stage: String in QuestBook.QUESTS["ranger_cache"].stages:
		check(Story.TARGETS["ranger_cache"].has(stage), "the compass has somewhere to point for %s" % stage)
	# The cache stands inside the tower's ring, clear of the tower itself, on ground you can walk.
	var site := WildPlaces.named(WildPlaces.RANGER_CACHE_SITE)
	var c := WildPlaces.ranger_cache()
	var r := c.distance_to(site.pos)
	check(r > 6.0 and r < 11.0, "between the tower and its ring wall (%.1f m)" % r)
	var hm := heights()
	check(absf(hm.height(c.x, c.y) - hm.height(site.pos.x, site.pos.y)) < 3.0, "on the tower's hilltop")

## Wolves under the Towers (far west side quest): the Elf warden at the tall tower's door; the
## shepherds' fold on the east slope held at dusk; a silver leaf-pin, or the view west from the top.
func test_wolves_under_the_towers() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	_talk(st, "tower_warden", ["hold the fold"])
	check(st.check({"quest": "tower_wolves", "stage": "fold"}), "the warden asks")
	check(Dialogue.new(QuestBook.DIALOGUES["tower_warden"], st).node_id == "wait", "not until the night is held")
	check(FarWestPlan.at_dusk(19.0) and FarWestPlan.at_dusk(2.0) and not FarWestPlan.at_dusk(12.0), "they come at dusk")
	st.apply([{"quest": "tower_wolves", "stage": "back"}])
	_talk(st, "tower_warden", ["view west", "Thank him"])
	check(st.check({"quest": "tower_wolves", "outcome": "looked"}), "the view from the tall tower")
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.apply([{"quest": "tower_wolves", "stage": "fold"}, {"quest": "tower_wolves", "stage": "back"}])
	_talk(st2, "tower_warden", ["Nothing", "Take the pin"])
	check(st2.check({"quest": "tower_wolves", "outcome": "pin"}) and st2.check({"hasItem": "leaf_pin"}), "or a leaf of silver")
	for stage: String in QuestBook.QUESTS["tower_wolves"].stages:
		check(Story.TARGETS["tower_wolves"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := heights()
	var f := FarWestPlan.fold()
	check(hm.normal(f.x, f.y).y > 0.9, "the fold stands on fairly level ground")
	check(WorldLayout.road_distance(f) > 150.0, "away from the Road")
	check(WorldLayout.downs(f, WorldLayout.TOWER_HILLS, WorldLayout.TOWER_HILLS_RADII) > 0.0, "on the Tower Hills' slope")
	check(f.distance_to(WorldLayout.ELF_TOWERS[1]) < 500.0, "below the towers")
	for w in 2:
		check(hm.height(FarWestPlan.wolves_from(w).x, FarWestPlan.wolves_from(w).y) > WorldLayout.SEA_LEVEL + 5.0, "the wolves come over dry land")
	var wp := FarWestPlan.warden()
	check(wp.distance_to(WorldLayout.ELF_TOWERS[1]) > 3.8, "the warden stands outside the tower")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	check(info.has("tower_warden"), "the warden can be drawn")

## The far west is not empty (23 Dec 2026): ruins, cairns, walls and huts by the wilds' rule on the
## Far Downs and the Tower Hills, a fallen beacon, a lonely steading and the Furrows' farm, all on
## dry land, clear of the Road, the Havens and the far west's story places.
func test_the_far_west_is_lived_in() -> void:
	var far := WildPlaces.sites().filter(func(s): return WildPlaces.in_far_west(s.pos))
	var minor := far.filter(func(s): return String(s.name) == "")
	check(minor.size() >= 25, "lesser sites about the far west (%d)" % minor.size())
	for k: String in ["cairn", "wall", "hut_ruin"]:
		check(minor.any(func(s): return s.kind == k), "a %s in the far west" % k)
	for id: String in ["far_beacon", "downs_steading", "furrow_farm"]:
		check(not WildPlaces.named(id).is_empty() and WildPlaces.in_far_west(WildPlaces.named(id).pos), "%s stands in the far west" % id)
	var hm := heights()
	for s: Dictionary in far:
		var p: Vector2 = s.pos
		check(hm.height(p.x, p.y) > WorldLayout.SEA_LEVEL + 3.0 and WorldLayout.sea_depth(p) < -100.0, "%s stands on dry land, off the shore" % s.id)
		check(p.distance_to(WorldLayout.MITHLOND) > 500.0 and p.distance_to(FarWestPlan.camp()) > 100.0, "%s keeps off the Havens and the brigands' hollow" % s.id)
	check(WildPlaces.named("furrow_farm").pos == FarWestPlan.FARM, "the farm is where its folk stand")
	check(Scatter.is_kept_clear(FarWestPlan.FARM + Vector2(8, 4)) and Scatter.is_kept_clear(FarWestPlan.slip()), "no trees in the farmyard or on the slip")
	check(Places.all().any(func(pl): return pl.id == "furrow_farm"), "the farm goes on the compass once found")

## The Windows build ships in two packs so each download stays under the shared folder's 500 MB
## limit (23 Dec 2026): the main pack has everything but the people, the people pack only the
## people. Every folder of the game is in exactly one of them, and the boot scene loads the people.
func test_the_build_ships_in_two_packs() -> void:
	var cf := ConfigFile.new()
	check(cf.load("res://export_presets.cfg") == OK, "the export presets load")
	var main_ex := String(cf.get_value("preset.0", "exclude_filter", ""))
	var people_ex := String(cf.get_value("preset.1", "exclude_filter", ""))
	check(String(cf.get_value("preset.1", "name", "")) == "Windows People", "a preset for the people pack")
	check(main_ex.contains("assets/people/*"), "the main pack leaves the people out")
	check(not people_ex.contains("assets/people"), "the people pack keeps them")
	for d: String in DirAccess.get_directories_at("res://"):
		if d.begins_with(".") or d in ["build", "assets", "docs", "tests", "tools"]:
			continue
		check(people_ex.contains(d + "/*"), "the people pack leaves out %s/" % d)
	for d: String in DirAccess.get_directories_at("res://assets"):
		if d != "people":
			check(people_ex.contains("assets/%s/*" % d), "the people pack leaves out assets/%s/" % d)
	check(String(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/boot.tscn", "the game starts at the boot scene")
	check(FileAccess.get_file_as_string("res://world/boot.gd").contains("load_resource_pack"), "which loads the people pack")
	check(String(cf.get_value("preset.1", "export_path", "")).ends_with(Boot.PEOPLE_PACK), "by the name the people pack is exported under")

## The Stones of the Beacon: Hending Furrow carts the fallen beacon's stones away for a byre; the
## carved one is a watchman's marker. Four ways: let him, pay for quarry stone, call in the fold you
## held, or tell him who the Rangers are (only if you know them).
func test_the_stones_of_the_beacon() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	_talk(st, "goodwife_furrow", ["look for him"])
	check(st.check({"quest": "old_stones", "stage": "beacon"}), "his wife sends you up to the beacon")
	_talk(st, "westmarch_shepherd", ["look at that stone"])
	check(st.check({"quest": "old_stones", "stage": "stone"}), "he shows you the carved stone")
	check(Dialogue.new(QuestBook.DIALOGUES["westmarch_shepherd"], st).node_id == "wait", "not until you have looked at it")
	st.fire(QuestBook.TRIGGERS, "pickup", "beacon_stone")
	check(st.check({"quest": "old_stones", "stage": "choose"}), "the stone read")
	var d := Dialogue.new(QuestBook.DIALOGUES["westmarch_shepherd"], st)
	var texts: Array = d.options().map(func(o): return String(o.text))
	check(not texts.any(func(t): return t.contains("ten pennies")), "no quarry stone without the money")
	check(not texts.any(func(t): return t.contains("held your fold")), "no favour for a fold you never held")
	check(not texts.any(func(t): return t.contains("Rangers")), "no word of the Rangers from a stranger to them")
	_say(d, "Take it")
	_say(d, "Good day")
	check(st.check({"quest": "old_stones", "outcome": "taken"}), "let him take it")
	var cases := [["bought", [{"gold": 12}], ["ten pennies", "Thank you"]],
		["spared", [{"quest": "tower_wolves", "complete": "pin"}], ["held your fold", "Thank you"]],
		["rangers", [{"setFlag": "strider_trust"}], ["Rangers", "Help him"]],
		["rangers", [{"quest": "ranger_cache", "complete": "returned"}], ["Rangers", "Help him"]]]
	for c: Array in cases:
		var s2 := QuestState.new(QuestBook.QUESTS)
		s2.apply(c[1])
		s2.apply([{"quest": "old_stones", "stage": "stone"}, {"quest": "old_stones", "stage": "choose"}])
		_talk(s2, "westmarch_shepherd", c[2])
		check(s2.check({"quest": "old_stones", "outcome": c[0]}), "the stone stays: %s" % c[0])
		if c[0] == "bought":
			check(s2.gold == 2, "ten pennies paid")
	for o: String in QuestBook.QUESTS["old_stones"].outcomes:
		check(QuestBook.QUESTS["old_stones"].echoes.has(o), "the beacon is heard of again: %s" % o)
	for stage: String in QuestBook.QUESTS["old_stones"].stages:
		check(Story.TARGETS["old_stones"].has(stage), "the compass has somewhere to point for %s" % stage)
		check(Story._task("old_stones", stage) != "", "a task line for %s" % stage)
	var hm := heights()
	var site := WildPlaces.named(FarWestPlan.BEACON_SITE)
	for p: Vector2 in [FarWestPlan.stone_cart(), FarWestPlan.shepherd_at_beacon(), FarWestPlan.carved_stone()]:
		check(p.distance_to(site.pos) > 13.5 and p.distance_to(site.pos) < float(site.room), "outside the ring wall, on the beacon's own ground")
		check(hm.normal(p.x, p.y).y > 0.9, "on fairly level ground")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for id: String in ["westmarch_shepherd", "goodwife_furrow"]:
		check(info.has(id), "%s can be drawn" % id)
	check(FarWestPlan.goodwife().distance_to(FarWestPlan.FARM) < 12.0 and FarWestPlan.shepherd_home().distance_to(FarWestPlan.FARM) < 12.0, "the Furrows stand in their garden")

## The Lad Who Went West: Tolly Wellbank followed the Elves to the Havens; talk him home to his
## mother in Michel Delving, or ask the shipwright to let him work a season at the slip.
func test_the_lad_who_went_west() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	_talk(st, "mistress_wellbank", ["go west and look"])
	check(st.check({"quest": "sea_longing", "stage": "find"}), "his mother asks")
	check(Dialogue.new(QuestBook.DIALOGUES["mistress_wellbank"], st).node_id == "wait", "she waits for word")
	_talk(st, "tolly", ["Come home", "tell her"])
	check(st.check({"quest": "sea_longing", "stage": "back"}) and st.flags.has("tolly_home"), "he sets off home")
	_talk(st, "mistress_wellbank", ["six pennies"])
	check(st.check({"quest": "sea_longing", "outcome": "home"}) and st.gold == 6, "home to his mother")
	var s2 := QuestState.new(QuestBook.QUESTS)
	s2.apply([{"quest": "sea_longing", "stage": "find"}])
	check(Dialogue.new(QuestBook.DIALOGUES["havens_shipwright"], s2).node_id == "first", "the shipwright says nothing of the lad until asked")
	_talk(s2, "tolly", ["Why the sea", "ask the shipwright", "Wait here"])
	_talk(s2, "havens_shipwright", ["Thank you"])
	check(s2.flags.has("tolly_stays") and s2.check({"quest": "sea_longing", "stage": "back"}), "a season at the slip")
	check(Dialogue.new(QuestBook.DIALOGUES["tolly"], s2).node_id == "stays_after", "planing boards")
	_talk(s2, "mistress_wellbank", ["Stay for tea"])
	check(s2.check({"quest": "sea_longing", "outcome": "stays"}), "his mother is told")
	# Found before his mother asks: he goes home all the same.
	var s3 := QuestState.new(QuestBook.QUESTS)
	_talk(s3, "tolly", ["anyone know", "go home", "tell her"])
	check(s3.check({"quest": "sea_longing", "stage": "back"}), "met first at the Havens")
	check(Dialogue.new(QuestBook.DIALOGUES["mistress_wellbank"], s3).node_id == "told_home", "and his mother sees him come")
	var s4 := QuestState.new(QuestBook.QUESTS)
	s4.flags["tale"] = Tale.FAREWELL
	check(Dialogue.new(QuestBook.DIALOGUES["mistress_wellbank"], s4).node_id == "calm", "no lad goes missing in the year of the last ship")
	check(FarWestPlan.sea_longing_open(Tale.START) and not FarWestPlan.sea_longing_open(Tale.FAREWELL), "he is gone west until then")
	for stage: String in QuestBook.QUESTS["sea_longing"].stages:
		check(Story.TARGETS["sea_longing"].has(stage), "the compass has somewhere to point for %s" % stage)
		check(Story._task("sea_longing", stage) != "", "a task line for %s" % stage)
	var hm := heights()
	var sl := FarWestPlan.slip()
	check(WorldLayout.sea_depth(sl) < -4.0 and WorldLayout.sea_depth(sl) > -20.0, "the slip stands on the shore, just above the water")
	check(hm.height(sl.x, sl.y) > WorldLayout.SEA_LEVEL + 0.5, "on dry shingle")
	check(absf(sl.y - WorldLayout.MITHLOND.y) > 90.0, "south of the quays and the sea wall")
	for p: Vector2 in [FarWestPlan.shipwright(), FarWestPlan.tolly_at_slip()]:
		check(hm.height(p.x, p.y) > WorldLayout.SEA_LEVEL + 0.3, "the folk at the slip stand dry")
	var h := FarWestPlan.wellbank_hole()
	check(h.village == "michel_delving", "she lives in Michel Delving")
	check(FarWestPlan.wellbank().distance_to(FarWestPlan.tolly_home()) > 1.5, "mother and son stand side by side")
	check(h.pos != ShirePlan.lockholes().pos, "not in the Lockholes")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for id: String in ["mistress_wellbank", "tolly", "havens_shipwright"]:
		check(info.has(id) and QuestBook.DIALOGUES.has(id), "%s can be drawn and talks" % id)

## Dwarves on the Far Downs (far west side quest): Brokk by his broken cart on the Road; the
## brigands' hollow up in the downs; the packs carried back; silver taken or a ring instead.
func test_dwarves_on_the_far_downs() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	_talk(st, "dwarf_carter", ["find them"])
	check(st.check({"quest": "dwarf_caravan", "stage": "track"}), "Brokk asks")
	st.apply([{"setFlag": "caravan_band_gone"}, {"quest": "dwarf_caravan", "stage": "return"}])
	check(Dialogue.new(QuestBook.DIALOGUES["dwarf_carter"], st).node_id == "wait", "not until the packs are carried back")
	st.fire(QuestBook.TRIGGERS, "pickup", "caravan_packs")
	var gold := st.gold
	_talk(st, "dwarf_carter", ["Take the silver"])
	check(st.check({"quest": "dwarf_caravan", "outcome": "paid"}) and st.gold == gold + 25, "paid in silver")
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.apply([{"quest": "dwarf_caravan", "stage": "track"}, {"quest": "dwarf_caravan", "stage": "return"}, {"setFlag": "caravan_packs"}])
	_talk(st2, "dwarf_carter", ["Keep it", "Take the ring"])
	check(st2.check({"quest": "dwarf_caravan", "outcome": "token"}) and st2.check({"hasItem": "iron_ring"}), "or a ring of the Blue Mountains")
	for stage: String in QuestBook.QUESTS["dwarf_caravan"].stages:
		check(Story.TARGETS["dwarf_caravan"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := heights()
	var c := FarWestPlan.caravan()
	check(WorldLayout.road_distance(c) > WorldLayout.road_half_width(c) + 1.0 and WorldLayout.road_distance(c) < 14.0, "the cart stands just off the Road")
	var camp := FarWestPlan.camp()
	check(WorldLayout.road_distance(camp) > 300.0, "the hollow is well up in the downs, away from the Road")
	check(hm.normal(camp.x, camp.y).y > 0.94, "on fairly level ground")
	check(hm.height(camp.x, camp.y) > WorldLayout.SEA_LEVEL + 5.0 and camp.x < WorldLayout.brandywine_x(camp.y) - 1000.0, "in the far west, on dry land")
	check(Scatter.is_kept_clear(camp) and Scatter.is_kept_clear(c), "no trees in the camp or on the cart")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for e: Array in FarWestPlan.caravan_folk():
		check(info.has(String(e[0])), "%s can be drawn" % e[0])

## The far west (22 Dec 2026): the Road runs on past Michel Delving over the Far Downs and through
## the Tower Hills to the Grey Havens on the Gulf; the sea fills the land's western edge, an unseen
## wall stands in the shallows, the Elf-towers stand on the crest, the Havens on a level shelf.
func test_the_far_west() -> void:
	var th := TerrainHeight.new()
	check(WorldLayout.MIN.x <= -10000.0, "the land reaches west to the sea")
	var end: Vector2 = WorldLayout.ROAD[0]
	check(end.distance_to(WorldLayout.MITHLOND) < 80.0, "the Road ends at the Havens")
	check(WorldLayout.road_distance(HavensPlan.ride_end()) < 2.0 and HavensPlan.ride_end().distance_to(WorldLayout.MITHLOND) < HavensPlan.NEAR_HAVENS, "the ride ends on the Road by the Havens")
	check(WorldLayout.west_gate().distance_to(WorldLayout.TOWN_CENTRE) < 450.0 and WorldLayout.south_gate().distance_to(WorldLayout.TOWN_CENTRE) < 450.0, "Bree's gates keep their places on the longer Road")
	for z in range(-1800, 1900, 300):
		var cx := WorldLayout.coast_x(z)
		check(th.height(cx - 200.0, z) < WorldLayout.SEA_LEVEL - 1.0, "the sea lies west of the shore (z %d)" % z)
		check(th.height(cx + 150.0, z) > WorldLayout.SEA_LEVEL + 0.5, "and the land east of it")
		check(th.height(cx - FarWest.WALL_OUT, z) > WorldLayout.SEA_LEVEL - 1.6, "the water is no deeper than wading at the unseen wall (z %d)" % z)
	var lone := th.smooth_height(-5600.0, -900.0)
	check(th.smooth_height(WorldLayout.FAR_DOWNS.x, WorldLayout.FAR_DOWNS.y) > lone + 15.0, "the Far Downs rise past the Shire")
	for t: Vector2 in WorldLayout.ELF_TOWERS:
		check(th.height(t.x, t.y) > th.height(t.x + 600.0, t.y) + 40.0, "the towers stand high on the Tower Hills")
		check(WorldLayout.road_distance(t) > 60.0, "away from the Road")
	for out: float in [10.0, 46.0, 75.0]:
		var q := HavensPlan.on_quay(out)
		check(q.x > WorldLayout.coast_x(q.y) - 100.0, "the long quay ends inside the unseen wall")
	var shelf := WorldLayout.MITHLOND + Vector2(80.0, 0.0)
	check(absf(th.height(shelf.x, shelf.y) - FarWest.SHELF_Y) < 1.5, "the Havens stand on a level shelf above the water")
	var berth := Vector2(WorldLayout.coast_x(WorldLayout.MITHLOND.y) - 44.0, WorldLayout.MITHLOND.y + 8.0)
	check(th.height(berth.x, berth.y) < WorldLayout.SEA_LEVEL - 3.0, "deep water at the ship's berth")
	check(Scatter.is_kept_clear(Vector2(WorldLayout.coast_x(500.0) - 20.0, 500.0)), "no trees in the sea")
	check(Places.all().any(func(p): return p.id == "grey_havens"), "the Havens are on the compass")

## The last ship (Tale.FAREWELL, Tale.HAVENS): Frodo and Sam ride out of Bag End a year after the
## harvest; Merry brings Gandalf's word; the hero rides west (or walks) and says farewell on the
## quay; the ship sails; Sam asks the hero home to the feast. No Tolkien words, no canon deed taken.
func test_the_last_ship() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.PLENTY
	st.flags["near_bag_end"] = true
	check(Tale.next(st, 18.0, false) == Tale.PLENTY, "not before the harvest is in")
	st.apply([{"quest": "year_of_plenty", "stage": "carry"}, {"quest": "year_of_plenty", "complete": "stored"}])
	check(Tale.next(st, 10.0, false) == Tale.PLENTY, "not in the morning")
	check(Tale.next(st, 18.0, false) == Tale.FAREWELL, "the evening they ride out")
	check(Tale.begin(st, Tale.FAREWELL, Tale.DAY[Tale.PLENTY]) == Tale.DAY[Tale.FAREWELL], "a year on")
	check(Places.date(Tale.DAY[Tale.FAREWELL]) == [21, "September"] and Places.date(Tale.DAY[Tale.HAVENS]) == [29, "September"], "21 and 29 September")
	check(Dialogue.new(QuestBook.DIALOGUES["frodo_home"], st).node_id == "setting_out", "Frodo at the gate")
	_talk(st, "merry_home", ["ride with you"])
	check(st.check({"quest": "the_last_ship", "stage": "ride"}), "Merry brings Gandalf's word")
	_talk(st, "merry_home", ["ride now"])
	check(st.flags.has("havens_ride"), "the ride west")
	st.flags["near_havens"] = true
	check(Tale.next(st, 23.0, false) == Tale.FAREWELL, "not in the night")
	check(Tale.next(st, 17.0, false) == Tale.HAVENS, "the evening of the twenty-ninth")
	st.flags["tale"] = Tale.HAVENS
	st.apply([{"quest": "the_last_ship", "stage": "quay"}])
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id == "havens", "Sam by Frodo")
	_talk(st, "frodo_home", ["Go in peace", "Watch them go"])
	check(st.check({"quest": "the_last_ship", "outcome": "farewell"}) and st.flags.has("ship_sailed"), "farewell, and the ship sails")
	_talk(st, "sam_home", ["ride home"])
	check(st.flags.has("ending_feast"), "Sam asks the hero home to the feast")
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.flags["tale"] = Tale.HAVENS
	st2.apply([{"quest": "the_last_ship", "stage": "ride"}, {"quest": "the_last_ship", "stage": "quay"}])
	_talk(st2, "frodo_home", ["take his hand", "Watch them go"])
	check(st2.check({"quest": "the_last_ship", "outcome": "silent"}), "or a hand taken, without words")
	for stage: String in QuestBook.QUESTS["the_last_ship"].stages:
		check(Story.TARGETS["the_last_ship"].has(stage), "the compass has somewhere to point for %s" % stage)
	check(HavensPlan.ship_offset(HavensPlan.SAIL_TIME).x < -4000.0 and HavensPlan.ship_offset(0.0) == Vector3.ZERO, "the ship goes out of sight into the West")
	var on_quay := 0
	for e: Array in HavensPlan.quay_folk():
		var p: Vector2 = e[1]
		var d := WorldLayout.coast_x(p.y) - p.x
		check(d > 5.0 and d < 80.0 and absf(p.y - WorldLayout.MITHLOND.y) < float(FarWest.QUAYS[1][2]) * 0.5, "%s stands on the long quay" % e[0])
		on_quay += 1
		check(QuestBook.DIALOGUES.has(String(e[0])) or not bool(e[2]), "%s has words if spoken to" % e[0])
	check(on_quay >= 8, "the company on the quay")
	check(FileAccess.get_file_as_string("res://world/havens_tale.gd").contains("FarWest.QUAY_TOP)"), "they stand on the quay's stones, not on the sea-bed under it")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for e: Array in HavensPlan.quay_folk() + HavensPlan.farewell_spots():
		check(info.has(String(e[0])), "%s can be drawn" % e[0])

## The feast at the end (spec section 5): every finished quest's ending read back, then "What
## became of them" from the hero's choices.
func test_the_ending_feast() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.apply([{"quest": "the_wedding", "stage": "carry"}, {"quest": "the_wedding", "complete": "gift"},
		{"quest": "new_row", "stage": "go"}, {"quest": "new_row", "complete": "home"},
		{"quest": "the_last_ship", "stage": "ride"}, {"quest": "the_last_ship", "complete": "farewell"},
		{"quest": "year_of_plenty", "stage": "carry"}])
	var r := Ending.readings(st)
	check(r.size() == 3, "every finished quest is read back, and only those (%d)" % r.size())
	check(r.any(func(x): return String(x[1]).contains("kettle") or String(x[1]).contains("purse")), "with how it ended")
	var w := Ending.what_became(st)
	check(w.any(func(x): return String(x).contains("copper kettle")), "the gift is remembered")
	check(w.any(func(x): return String(x).contains("Number Three")), "the Gaffer at Number Three")
	check(w.any(func(x): return String(x).contains("over the Sea")), "Frodo over the Sea")
	check(not w.any(func(x): return String(x).contains("Archet")), "nothing the hero never did")
	var page := FeastPage.page_text(st)
	check(page.contains("What became of them") and page.contains(String(r[0][0])), "the feast page reads it all")

## The year of plenty (Tale.PLENTY, 22 September 3020): after the wedding, at Farmer Cotton's by
## day; three baskets of apples into his store; Sam's young trees grown past the hedges.
func test_the_year_of_plenty() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.WEDDING
	st.flags["near_cotton"] = true
	check(Tale.next(st, 11.0, false) == Tale.WEDDING, "not before the wedding is over")
	st.apply([{"quest": "the_wedding", "stage": "carry"}, {"quest": "the_wedding", "complete": "toast"}])
	check(Tale.next(st, 22.0, false) == Tale.WEDDING, "not by night")
	check(Tale.next(st, 11.0, false) == Tale.PLENTY, "the harvest")
	check(Tale.begin(st, Tale.PLENTY, Tale.DAY[Tale.WEDDING]) == Tale.DAY[Tale.PLENTY], "the calendar turns to September")
	_talk(st, "cotton", ["carry them in"])
	check(st.check({"quest": "year_of_plenty", "stage": "carry"}), "Farmer Cotton asks")
	for i in 3:
		check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "plenty_wait", "not until all three are in")
		st.fire(QuestBook.TRIGGERS, "pickup", "plenty_%d" % (i + 1))
	_talk(st, "cotton", ["good year"])
	check(st.check({"quest": "year_of_plenty", "outcome": "stored"}), "the apples are in")
	check(Dialogue.new(QuestBook.DIALOGUES["cotton"], st).node_id == "plenty_after", "the young ones will talk of it")
	check(ShirePlan.sapling_scale(Tale.NEW_ROW) == 1.0 and ShirePlan.sapling_scale(Tale.PLENTY) > 2.0, "the young trees grow past the hedges")
	check(Story.TARGETS["year_of_plenty"].has("carry"), "the compass points to the baskets")
	var hm := HeightMap.new()
	hm.load_baked()
	var houses: Array = ShirePlan.cottages(hm, "bywater")
	var others: Array = ShirePlan.harvest_sacks(hm) + ShirePlan.wedding_things(hm) + [ShirePlan.cotton_spot(hm), ShirePlan.rosie_spot(hm)]
	for p: Vector2 in ShirePlan.plenty_baskets(hm):
		check(not houses.any(func(h): return _inside_house(p, h, 0.2)), "the baskets stand outside the houses")
		check(others.all(func(o): return p.distance_to(o) > 0.6), "and clear of the other things at the door")

## Sam and Rose's wedding (Tale.WEDDING, 1 May 3020): after the saplings Sam asks the hero to
## carry the wedding things up from Farmer Cotton's; on the first of May the Party Field is full,
## and the hero gives a gift or a toast. The tables and guests stand clear of holes, houses and water.
func test_the_wedding() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.NEW_ROW
	st.apply([{"quest": "the_rising", "stage": "gather"}, {"quest": "the_rising", "complete": "held"},
		{"quest": "new_row", "stage": "go"}, {"quest": "new_row", "complete": "home"}])
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id != "wedding", "not before the saplings")
	st.apply([{"quest": "sams_saplings", "stage": "plant"}, {"quest": "sams_saplings", "complete": "planted"}])
	_talk(st, "sam_home", ["honoured"])
	check(st.check({"quest": "the_wedding", "stage": "carry"}), "Sam asks")
	for i in 3:
		check(Dialogue.new(QuestBook.DIALOGUES["rosie"], st).node_id == "carry", "not until all three are up")
		st.fire(QuestBook.TRIGGERS, "pickup", "wed_%d" % (i + 1))
	check(ShirePlan.wedding_tables_up(Tale.NEW_ROW, true, false), "the tables stand once the things are carried up")
	_talk(st, "rosie", ["won't"])
	check(st.check({"quest": "the_wedding", "stage": "feast"}), "the day is set")
	st.flags["near_party_field"] = true
	check(Tale.next(st, 9.0, false) == Tale.NEW_ROW, "not in the morning")
	check(Tale.next(st, 14.0, false) == Tale.WEDDING, "the afternoon of the first of May")
	check(Tale.begin(st, Tale.WEDDING, Tale.DAY[Tale.NEW_ROW] + 3) == Tale.DAY[Tale.WEDDING], "the calendar turns to the day")
	check(Places.date(Tale.DAY[Tale.WEDDING]) == [1, "May"], "1 May")
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id == "wed", "Sam under the tree")
	st.gold = 12
	var echoes_before := st.echoes.size()
	_talk(st, "sam_home", ["purse", "happy"])
	check(st.check({"quest": "the_wedding", "outcome": "gift"}), "a gift for the new household")
	check(st.gold == 2, "ten pennies")
	check(st.echoes.size() == echoes_before + 1, "an echo")
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id == "wed_after", "Bag End")
	check(not ShirePlan.wedding_tables_up(Tale.WEDDING, true, true), "the tables go once it is over")
	var st2 := QuestState.new(QuestBook.QUESTS)
	st2.flags["tale"] = Tale.WEDDING
	st2.apply([{"quest": "the_wedding", "stage": "carry"}, {"quest": "the_wedding", "stage": "feast"}])
	st2.gold = 0
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st2).node_id == "wed", "the wedding")
	_talk(st2, "sam_home", ["Raise", "Drink"])
	check(st2.check({"quest": "the_wedding", "outcome": "toast"}), "a toast, with no money")
	for stage: String in QuestBook.QUESTS["the_wedding"].stages:
		check(Story.TARGETS["the_wedding"].has(stage), "the compass has somewhere to point for %s" % stage)
	var hm := HeightMap.new()
	hm.load_baked()
	var houses: Array = ShirePlan.cottages(hm, "hobbiton")
	var spots: Array = ShirePlan.wedding_tables().map(func(t): return t[0])
	spots.append_array(ShirePlan.wedding_folk().map(func(e): return e[1]))
	for p: Vector2 in spots:
		check(not houses.any(func(h): return _inside_house(p, h, 1.0)), "the feast stands outside the houses (%s)" % str(p))
		check(WorldLayout.water_closest(p).x > WorldLayout.WATER_WIDTH, "and out of the Water")
		check(ShirePlan.holes().all(func(h): return p.distance_to(h.pos) > float(h.width) + 1.0), "and off the holes' banks")
		check(WorldLayout.road_distance(p) > WorldLayout.road_half_width(p), "and off the Road")
	var ys: Array = ShirePlan.wedding_tables().map(func(t): return hm.height(t[0].x, t[0].y))
	check(ys.max() - ys.min() < 2.5, "the field is fairly level under the tables")
	var bywater: Array = ShirePlan.cottages(hm, "bywater")
	for p: Vector2 in ShirePlan.wedding_things(hm) + [ShirePlan.rosie_spot(hm)]:
		check(not bywater.any(func(h): return _inside_house(p, h, 0.2)), "the wedding things and Rosie stand outside the houses")

## Sam's Saplings (after Number Three, spring 3020): five young trees planted by the stumps along
## the Bywater lane, then Sam comes after with his box.
func test_sams_saplings() -> void:
	var st := QuestState.new(QuestBook.QUESTS)
	st.flags["tale"] = Tale.NEW_ROW
	st.apply([{"quest": "the_rising", "stage": "gather"}, {"quest": "the_rising", "complete": "held"},
		{"quest": "new_row", "stage": "go"}, {"quest": "new_row", "complete": "home"}])
	_talk(st, "sam_home", ["plant them"])
	check(st.check({"quest": "sams_saplings", "stage": "plant"}), "Sam asks")
	for i in 5:
		check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id == "trees_wait", "not until all five are in")
		st.fire(QuestBook.TRIGGERS, "plant", "sapling_%d" % (i + 1))
	_talk(st, "sam_home", ["come back"])
	check(st.check({"quest": "sams_saplings", "outcome": "planted"}), "the lane is planted")
	check(Dialogue.new(QuestBook.DIALOGUES["sam_home"], st).node_id in ["trees_after", "wedding"], "a foot since they went in (or the wedding next)")
	check(Story.TARGETS["sams_saplings"].has("plant"), "the compass points to the stumps")
	var hm := HeightMap.new()
	hm.load_baked()
	var houses: Array = ShirePlan.cottages(hm, "bywater")
	var hedges := ShirePlan.lane_hedges(hm)
	for p: Vector2 in ShirePlan.lane_stumps():
		check(not houses.any(func(h): return _inside_house(p, h, 1.5)), "the stumps stand outside the houses")
		check(WorldLayout.road_distance(p) > WorldLayout.road_half_width(p) + 1.0, "and off the Road")
		check(hedges.all(func(h): return p.distance_to(h) > 1.2), "and outside the hedge, not in it")
		check(ShirePlan.battle_archers().all(func(a): return p.distance_to(a) > 1.5), "and clear of the battle's archers")

## A Shire hedge is never bare (Bywater's lane hedges vanished in April): every hedge of leaf cards
## (the Bree hedge, the High Hay, the bounds, the Bywater lane) uses TreeFactory.hedge_material,
## which keeps at least Season.HEDGE_LEAST of its leaves all year.
func test_hedges_never_bare() -> void:
	for d in range(1, 366):
		if Season.hedge_leaves(d) < Season.HEDGE_LEAST:
			check(false, "a hedge goes bare on day %d" % d)
			break
	check(Season.hedge_leaves(20) >= Season.HEDGE_LEAST and Season.leaves_left(20) == 0.0, "in January the oaks are bare and the hedges are not")
	for f in DirAccess.get_files_at("res://world"):
		if not f.ends_with(".gd") or f in ["tree_factory.gd", "season_rig.gd"]:   # where the materials are made and set
			continue
		var src := FileAccess.get_file_as_string("res://world/" + f)
		for block: String in src.split("\nfunc "):
			if block.to_lower().contains("hedge") and block.contains("leaf_material("):
				check(false, "%s builds a hedge with tree leaves: use TreeFactory.hedge_material (%s)" % [f, block.get_slice("(", 0)])

## What people wear and what the trees bear never glares pale.
func test_nothing_glares() -> void:
	for f: String in ["leaves", "hedge"]:   # sky glare on leaves turned away made pale grey patches on trees
		check(FileAccess.get_file_as_string("res://shaders/%s.gdshader" % f).contains("SPECULAR = 0.0;"), "no pale glare on %s" % f)
	check(not FileAccess.get_file_as_string("res://world/person.gd").contains("SHADING_MODE_UNSHADED"), "nothing on a person shines of itself")
	check(FileAccess.get_file_as_string("res://shaders/terrain.gdshader").contains("mix(0.03, 0.1,"), "dry turf and earth do not go white towards the sun")

## No leaf floats beside its tree (Marcus saw them near Bree): in the leaf pictures every leaf hangs
## on the twig, every twig starts at the middle of the lower edge, and that edge is held on a limb
## of the tree. Trees come in four ages, none dearer to draw than the one size there was before.
## Deep in the Chetwood the trees once came to 47 million triangles. A tree is now whole only close
## by; and however it is drawn, no tree is ever missing or drawn twice.
func test_woods_are_light_to_draw() -> void:
	var c := Scatter.cell_of(WorldLayout.CHETWOOD_CENTRE)
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	var flora := Flora.new()
	flora.make_models()
	flora._build_cell(heights(), mask, c)
	var wanted := {}
	for pl: Dictionary in Scatter.cell(heights(), mask, c):
		if Scatter.is_tree(pl.kind) and pl.variant != TreeFactory.Age.SAPLING:
			wanted[[pl.kind, pl.variant]] = wanted.get([pl.kind, pl.variant], 0) + 1
	var trees := 0
	for n: int in wanted.values():
		trees += n
	check(trees > 300, "a wood of %d trees" % trees)
	var eye := WorldLayout.MIN + (Vector2(c) + Vector2(0.5, 0.5)) * Scatter.CELL
	check(Flora.cell_distance(eye, c) == 0.0 and is_equal_approx(Flora.cell_distance(eye + Vector2(Scatter.CELL, 0), c), Scatter.CELL * 0.5), "distance to a cell")
	flora.update_tiles(eye)
	var tiles: Node3D = flora._tiles[c].root
	var whole: Node3D = flora._whole[c]
	check(tiles.visible and not whole.visible, "the cell one stands in is drawn in tiles")
	check((flora._tiles[c].left as Array).is_empty(), "and all of them at once after a leap")
	for part: Array in [[tiles, [10.0, 94.0, 96.0, 400.0]], [whole, [120.0, 519.0, 521.0, 1200.0]]]:
		for d: float in part[1]:
			var seen := 0
			var shade := 0
			for mmi: MultiMeshInstance3D in (part[0] as Node3D).get_children():
				if mmi.visibility_range_end == Flora.SAPLING_END or d < mmi.visibility_range_begin or d >= mmi.visibility_range_end:
					continue
				if mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					shade += mmi.multimesh.instance_count
				else:
					seen += mmi.multimesh.instance_count
			check(seen == trees, "at %d m every tree is drawn once (%d of %d)" % [d, seen, trees])
			check(shade == (trees if d < Flora.TREE_MID else 0), "and casts one shadow, but not from very far (%d)" % shade)
	check(Flora.triangles(TreeFactory.build(TreeFactory.Kind.OAK, 3018, 2)) == Flora.triangles(TreeFactory.build(TreeFactory.Kind.OAK, 3018, 1)), "a tree asked for in more detail than there is comes whole (the Party Tree)")
	for key: Array in flora._tree_far:
		var near := Flora.triangles(flora._tree_near[key])
		var far := Flora.triangles(flora._tree_far[key])
		var faint := Flora.triangles(flora._tree_faint[key])
		check(far < near * 0.5 and faint < far * 0.55, "each way of drawing a tree is much lighter than the last (%d, %d, %d)" % [near, far, faint])
	# Walking off: whole again. A walk toward it: tiles are ready before they are needed.
	flora.update_tiles(eye + Vector2(Scatter.CELL * 0.5 + Flora.TILES_FROM + 5.0, 0))
	check(whole.visible and not tiles.visible, "farther off the cell is drawn whole")
	flora.update_tiles(eye + Vector2(3000, 0))
	check(not flora._tiles.has(c) and whole.visible, "and its tiles are given back")
	for k in 16:
		flora.update_tiles(eye + Vector2(Scatter.CELL * 0.5 + Flora.TILES_READY - 5.0 - k * 5.0, 0))
	check(whole.visible and (flora._tiles[c].left as Array).is_empty(), "its tiles are made while one is still coming")
	flora.free()

## The woods' floor: ferns in the woods, and nothing lying there that is too heavy to draw by the
## hundred (the logs had 100,000 triangles each).
func test_the_woodland_floor() -> void:
	for n: String in ["boulder_01", "rock_moss_set_01", "rock_moss_set_02", "tree_stump_01", "dead_tree_trunk"]:
		var light := Flora.model_mesh(n)
		check(Flora.triangles(light) < 3000, "%s is light to draw (%d triangles)" % [n, Flora.triangles(light)])
		var whole := Flora.scanned_mesh(n).get_aabb()
		check(light.get_aabb().size.distance_to(whole.size) < whole.size.length() * 0.05, "%s keeps its size" % n)
		for i in light.get_surface_count():
			check(light.surface_get_material(i) != null, "%s keeps its picture" % n)
	for list: Array in Flora.PROP_MODELS.values():
		for n: String in list:
			check(ResourceLoader.exists(Flora.light_path(n)), "%s has a thinned model (tools/bake_light_models.gd)" % n)
	for k in 3:
		var bush := TreeFactory.bush(41 + k)
		check(Flora.triangles(bush) < 1500 and bush.get_aabb().size.y < 2.6 and bush.get_aabb().position.y > -0.1, "a bush is light and low (%d triangles, %.1f m)" % [Flora.triangles(bush), bush.get_aabb().size.y])
		var shape := TreeFactory.grow_bush(41 + k)
		for sp: Array in shape.sprays:
			var near := INF
			for limb: Array in shape.limbs:
				for i in (limb[0] as Array).size() - 1:
					near = minf(near, (sp[0] as Vector3).distance_to(Geometry3D.get_closest_point_to_segment(sp[0], limb[0][i], limb[0][i + 1])))
			check(near < 0.02, "a bush's leaves grow on its stems")
	var fern := GrassField.fern_mesh().surface_get_arrays(0)
	var top := 0.0
	for v: Vector3 in fern[Mesh.ARRAY_VERTEX]:
		top = maxf(top, v.y)
	check(is_equal_approx(top, 1.0) and GrassField.FERN_HEIGHT * 1.3 < 0.7, "a fern reaches a Man's knee, no higher")
	check((fern[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 <= 80, "and is light to draw")
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	check(GrassField.wood_near(mask, WorldLayout.CHETWOOD_CENTRE) and not GrassField.wood_near(mask, WorldLayout.BYWATER_POOL), "ferns are drawn in the woods, not out in the fields")
	check(GrassField._fern_shader().code.contains("#define FERNS\n") and FileAccess.get_file_as_string("res://shaders/grass.gdshader").contains("#ifdef FERNS"), "the ferns share the grass's shader")

func test_no_leaf_floats_beside_its_tree() -> void:
	for tex: ImageTexture in [LeafAtlas.broad(), LeafAtlas.needles()]:
		var img := tex.get_image()
		var half := LeafAtlas.SIZE / 2
		for q in 4:
			var ox := (q % 2) * half
			var oy := (q / 2) * half
			var seen := PackedByteArray()
			seen.resize(half * half)
			var all := 0
			for y in half:
				for x in half:
					if img.get_pixel(ox + x, oy + y).a > 0.5:
						seen[y * half + x] = 1
						all += 1
			var stack := PackedInt32Array()
			for x in range(int(half * 0.46), int(half * 0.54)):
				if seen[(half - 2) * half + x] == 1:
					stack.append((half - 2) * half + x)
			var held := 0
			while not stack.is_empty():
				var i := stack[-1]
				stack.remove_at(stack.size() - 1)
				if seen[i] != 1:
					continue
				seen[i] = 2
				held += 1
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var x: int = i % half + dx
						var y: int = i / half + dy
						if x >= 0 and y >= 0 and x < half and y < half and seen[y * half + x] == 1:
							stack.append(y * half + x)
			check(all > half * half * 0.12 and held > all * 0.995, "spray %d: all its leaves hang on the twig (%d of %d dots)" % [q, held, all])
	for kind: int in TreeFactory.Kind.values():
		var tall := 0.0
		for age: int in TreeFactory.Age.values():
			var who := "kind %d age %d" % [kind, age]
			var tree := TreeFactory.grow(kind, 100 * kind + age, age)
			var worst := 0.0
			for sp: Array in tree.sprays:
				var near := INF
				for limb: Array in tree.limbs:
					var pts: Array = limb[0]
					for i in pts.size() - 1:
						near = minf(near, (sp[0] as Vector3).distance_to(Geometry3D.get_closest_point_to_segment(sp[0], pts[i], pts[i + 1])))
				worst = maxf(worst, near)
			check(worst < 0.01, "%s: every spray is held on a limb (%.3f m off)" % [who, worst])
			var trunk: Array = tree.limbs[0][0]
			for limb: Array in tree.limbs.slice(1):
				var near := INF
				for other: Array in tree.limbs:
					if int(other[3]) == int(limb[3]) - 1:
						for i in (other[0] as Array).size() - 1:
							near = minf(near, (limb[0][0] as Vector3).distance_to(Geometry3D.get_closest_point_to_segment(limb[0][0], other[0][i], other[0][i + 1])))
				if near > 0.01:
					check(false, "%s: a limb hangs loose" % who)
					break
			if age >= TreeFactory.Age.GROWN:
				var lowest := INF
				var leaves := TreeFactory.build(kind, 100 * kind + age, 1, age).surface_get_arrays(1)
				for v: Vector3 in leaves[Mesh.ARRAY_VERTEX]:
					lowest = minf(lowest, v.y)
				check(lowest * 0.8 > 2.0, "%s: one can walk under it (lowest leaf %.1f m)" % [who, lowest])
			check((trunk[-1] as Vector3).y > tall, "%s is taller than the younger ones" % who)
			tall = (trunk[-1] as Vector3).y
			for detail in 2:
				var m := TreeFactory.build(kind, 100 * kind + age, detail, age)
				var tris := 0
				for s in m.get_surface_count():
					var arr := m.surface_get_arrays(s)
					var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var idx = arr[Mesh.ARRAY_INDEX]
					var order: PackedInt32Array = idx if idx else PackedInt32Array(range(v.size()))
					tris += order.size() / 3
					if s == 0:
						var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
						var wrong := 0
						for i in range(0, order.size(), 3):
							var a := order[i]
							if (v[order[i + 2]] - v[a]).cross(v[order[i + 1]] - v[a]).dot(n[a] + n[order[i + 1]] + n[order[i + 2]]) < -1e-9:
								wrong += 1
						check(wrong < order.size() / 3 * 0.02, "%s: the bark shows its outside (%d wrong)" % [who, wrong])
				check(tris < (9000 if detail == 1 else 1600), "%s detail %d is cheap (%d triangles)" % [who, detail, tris])
	# Every age is about in a wood, and a sapling can be walked through.
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	var ages := [0, 0, 0, 0]
	for pl in Scatter.cell(heights(), mask, Scatter.cell_of(WorldLayout.CHETWOOD_CENTRE)):
		if Scatter.is_tree(pl.kind):
			ages[pl.variant] += 1
	check(ages.all(func(n: int) -> bool: return n > 25), "the Chetwood has trees of every age %s" % [ages])
	check(Scatter.solid_radius(Scatter.Item.OAK, 1.0, 0) == 0.0 and Scatter.solid_radius(Scatter.Item.OAK, 1.0, 3) > Scatter.solid_radius(Scatter.Item.OAK, 1.0, 1), "an old trunk is wider than a young one")
	for item: int in [Scatter.Item.OAK, Scatter.Item.ASH, Scatter.Item.PINE]:
		for age in [1, 2, 3]:
			check(absf(float(Scatter.TRUNKS[item][age]) - float(TreeFactory.HABIT[item][age][2]) * 1.25) < 0.08, "the solid trunk is as wide as the drawn one (%d, %d)" % [item, age])

## A hedge is a thick, solid thing (Bree's was loose leaf cards one could see through, and they blew
## off sideways on high ground): every hedge is grown by world/hedge.gd, a closed body with sprays
## on it, unbroken from end to end but at its gates, in short lengths, standing on its ground.
func test_hedges_are_solid() -> void:
	var hm := heights()
	for f in DirAccess.get_files_at("res://world"):
		if not f.ends_with(".gd") or f in ["hedge.gd", "tree_factory.gd"]:
			continue
		for block: String in FileAccess.get_file_as_string("res://world/" + f).split("\nfunc "):
			var by_hand := block.get_slice("(", 0).to_lower().contains("hedge") and (block.contains("_card(") or block.contains("BoxMesh.new()"))
			check(not by_hand, "%s: %s grows its hedge with Hedge.grow" % [f, block.get_slice("(", 0)])
	check((TreeFactory.hedge_material().get_shader_parameter("hedge") as float) == 1.0, "a hedge stirs alike on high ground and low")
	check(not FileAccess.get_file_as_string("res://shaders/hedge.gdshader").contains("ALPHA"), "nothing shows through a hedge's body")
	var bree := Bree.new()
	bree.hm = hm
	bree._make_materials()
	bree._hedge_and_gates()
	var tris := 0
	var tops: Array = []
	for mi in bree.get_children():
		if not mi is MeshInstance3D or not String(mi.name).contains("BreeHedge"):
			continue
		var m := (mi as MeshInstance3D).mesh
		check(MeshKit.is_finished(m), "%s is finished" % mi.name)
		check(m.get_aabb().size.length() < Hedge.LENGTH * 1.5, "%s is one short length" % mi.name)
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		tris += (idx.size() if idx else v.size()) / 3
		if not String(mi.name).contains("Sprays"):
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var wrong := 0
			for i in range(0, idx.size(), 3):
				var a: int = idx[i]
				if (v[idx[i + 2]] - v[a]).cross(v[idx[i + 1]] - v[a]).dot(n[a] + n[idx[i + 1]] + n[idx[i + 2]]) < 0.0:
					wrong += 1
			check(wrong < idx.size() / 3 * 0.02, "%s faces outward (%d wrong)" % [mi.name, wrong])
			for p in v:
				var w: Vector3 = p + (mi as MeshInstance3D).position
				var up := w.y - hm.height(w.x, w.z)
				if up > 1.6:
					tops.append(Vector2(w.x, w.z))
	check(tris > 20000 and tris < 85000, "Bree's whole hedge is %d triangles" % tris)
	var open := 0
	for p: Vector2 in WorldLayout.hedge_line():
		if not WorldLayout.is_gate_gap(p, 9.0) and not tops.any(func(q: Vector2) -> bool: return q.distance_to(p) < 2.6):
			open += 1
	check(open == 0, "no gap in it but the gates (%d)" % open)
	bree.free()
	for line: Array in Hedge.lines(ShirePlan.lane_hedges(hm)):
		for p: Vector2 in line:
			check(ShirePlan.battle_archers().all(func(q: Vector2) -> bool: return q.distance_to(p) > 1.0), "no archer stands inside a lane hedge")

## Crickhollow as the book describes it: old-fashioned, wide and low, a turf roof, round windows and
## a big round door; built by world/shire.gd, never as an ordinary cottage.
## Staddle is Bree-land's hobbit village: holes in the slope above its cottages, dug into the land
## (a level yard and a bank behind, which the Shire's hole rules check for every hole), each door
## looking down over the village, and no cottage on a hole's bank.
func test_staddle_has_hobbit_holes() -> void:
	var hm := heights()
	var fewest := {"staddle": 45, "combe": 5}     # (the plans' 82 and 9, drawn together)
	for id: String in fewest:
		var st := ShirePlan.holes().filter(func(h): return h.village == id)
		check(st.size() >= int(fewest[id]), "%s has its rows of holes (%d)" % [id, st.size()])
		for h: Dictionary in st:
			var p: Vector2 = h.pos
			var fwd := Vector2(sin(float(h.facing)), cos(float(h.facing)))
			check(ShirePlan.dug_land(p), "the land is dug for the hole at %s" % p)
			var up := p - fwd * 14.0
			var down := p + fwd * 14.0
			check(hm.height(up.x, up.y) > hm.height(down.x, down.y) + 1.5, "the hole at %s runs into the slope, its door looking down it" % p)
			check(VillagePlan.way_distance(p + fwd * 7.6, 6.0) < 1.0, "a path runs by its door")
			for house: Dictionary in VillagePlan.houses(hm, id) + VillagePlan.works(id):
				check(TownPlan._near_box(house, p) > float(h.width) * 0.62, "no building on the hole at %s" % p)

## Bree's own hobbits live in holes up the hill above the Big Folk's houses (the town's plan always
## said so): inside the dike, higher than the town's middle, doors looking west down the slope, and
## no house on a hole's bank.
func test_bree_has_hobbit_holes() -> void:
	var hm := heights()
	var c := WorldLayout.TOWN_CENTRE
	var br := ShirePlan.holes().filter(func(h): return h.village == "bree")
	check(br.size() >= 3, "Bree has its holes (%d)" % br.size())
	for h: Dictionary in br:
		var p: Vector2 = h.pos
		check(WorldLayout.town_ellipse(p) < 0.9 and ShirePlan.dug_land(p), "the hole at %s is inside the dike, dug in" % p)
		check(hm.height(p.x, p.y) > hm.height(c.x, c.y) + 4.0, "and up the hill")
		check(sin(float(h.facing)) < -0.5, "its door looks west down the slope")
		for house: Dictionary in TownPlan.houses(hm):
			check(p.distance_to(house.pos) > float(h.width) + 10.0, "no house on the bank of the hole at %s" % p)

## The Party Tree stands until the Chief's Men cut it down (from the summer Bagshot Row is
## emptied), lies felled when the hobbits come home, and is gone by the spring of 3020, a young
## mallorn in its place. The fallen trunk lies on open ground, off the Road and out of the holes.
func test_the_party_tree_felled() -> void:
	check(ShirePlan.party_tree_standing(Tale.MILL), "the Party Tree stands in the spring of 3019")
	check(not ShirePlan.party_tree_standing(Tale.ROW), "felled by Midsummer")
	check(not ShirePlan.party_tree_standing(Tale.HOMECOMING), "and lying felled when the hobbits come home")
	var src := FileAccess.get_file_as_string("res://world/shire_tale.gd")
	check(src.contains("beat >= Tale.NEW_ROW") and src.contains("YoungMallorn"), "a young mallorn grows where it stood from the spring of 3020")
	check(FileAccess.get_file_as_string("res://world/shire.gd").contains("add_to_group(\"party_tree\")"), "the standing tree can be hidden")
	# Every felled trunk and stump wears real bark (TreeFactory.cut_bark_material), not a flat brown.
	for f: String in DirAccess.get_files_at("res://world/"):
		if f.ends_with(".gd"):
			var code := FileAccess.get_file_as_string("res://world/" + f)
			check(not code.contains("var bark := StandardMaterial3D.new()"), "%s: bark is TreeFactory's, not a flat colour" % f)
	var p := ShirePlan.party_tree()
	for t: Array in ShireTale.PARTY_TRUNK:
		var at: Vector3 = t[0]
		var b := Basis.from_euler(t[4])
		for e: float in [-0.5, 0.5]:
			var q: Vector3 = at + b.y * float(t[3]) * e
			var g := p + Vector2(q.x, q.z)
			check(WorldLayout.road_distance(g) > 6.0, "the fallen trunk lies off the Road")
			check(ShirePlan.holes().all(func(h): return g.distance_to(h.pos) > float(h.width) + 4.0), "and clear of the holes")

## Ted Sandyman's new mill, as the book has it: going up in the spring of 3019, standing finished
## (brick, a tall chimney, dark smoke, foul water into the Water) by the time the hobbits come home,
## and knocked down again in the spring of 3020.
func test_the_new_mill_through_the_tale() -> void:
	check(ShirePlan.mill_stage(Tale.SOWING) == 0, "no new mill before the spring of 3019")
	check(ShirePlan.mill_stage(Tale.MILL) == 1 and ShirePlan.mill_stage(Tale.ROW) == 1, "going up through the summer")
	check(ShirePlan.mill_stage(Tale.HOMECOMING) == 2 and ShirePlan.mill_stage(Tale.BYWATER) == 2, "finished and smoking when the hobbits come home")
	check(ShirePlan.mill_stage(Tale.NEW_ROW) == 3, "knocked down in the spring of 3020")
	var src := FileAccess.get_file_as_string("res://world/shire_tale.gd")
	check(src.contains("func _build_new_mill") and src.contains("ShirePlan.mill_stage("), "the site shows each stage")
	check(src.contains("Bree.add_smoke(built"), "the finished mill's chimney smokes")
	check(src.contains("_build_foul_water()") and src.contains("get_meta(\"foul\")"), "the Water runs foul below it while it stands")
	var L := WorldLayout.water_length()
	for at: float in [0.0, L * 0.3, L * 0.7, L]:
		var wp := WorldLayout.water_point(at)
		check(WorldLayout.water_closest(wp).x < 0.05 and absf(WorldLayout.water_closest(wp).y - at) < 0.5, "water_point(%.0f) lies on the Water's line, that far along" % at)
	# Every window of the Chief's buildings is framed, silled and lit at night (ShireTale._framed),
	# never a bare dark box.
	check(not src.contains(", 0.05)), dark,") and src.contains("func _framed("), "the Chief's buildings' windows are real windows")

## Bagshot Row as the hobbits find it coming home: dug away into a sand and gravel pit, its holes
## gone, until it is dug out fresh in the spring of 3020; never while old Gamgee's things still wait
## on his step to be carried off.
func test_bagshot_row_quarried() -> void:
	check(not ShirePlan.row_quarried(Tale.ROW), "the Row stands while it is being emptied")
	check(ShirePlan.row_quarried(Tale.HOMECOMING) and ShirePlan.row_quarried(Tale.BYWATER), "a quarry when the hobbits come home")
	check(not ShirePlan.row_quarried(Tale.NEW_ROW), "dug out fresh in the spring of 3020")
	check(not ShirePlan.row_quarried(Tale.HOMECOMING, true), "not while the Gaffer's things wait on his step")
	check(ShirePlan.bagshot_row().size() == 3 and ShirePlan.bagshot_row().has(ShirePlan.gaffer_hole()), "the Row's three holes, Number Three among them")
	check(FileAccess.get_file_as_string("res://world/shire.gd").contains("add_to_group(\"bagshot_row\")"), "the Row's holes can be hidden")
	var src := FileAccess.get_file_as_string("res://world/shire_tale.gd")
	check(src.contains("func _build_quarry") and src.contains("ShirePlan.row_quarried("), "the quarry shows in their place")

## Bag End under the Chief's Men: huts in its garden and a rubbish heap, from the summer of 3019 to
## the spring of 3020, on level ground and clear of every hole's bank and yard.
func test_bag_end_huts() -> void:
	var hm := heights()
	check(not ShirePlan.bag_end_spoiled(Tale.MILL) and ShirePlan.bag_end_spoiled(Tale.HOMECOMING) and not ShirePlan.bag_end_spoiled(Tale.NEW_ROW), "the huts stand from the summer of 3019 until the spring")
	var spots: Array = []
	for h: Dictionary in ShirePlan.bag_end_huts():
		check(TownPlan._slope_under(hm, h) < 1.5, "the hut at %s stands on level ground" % h.pos)
		spots.append([h.pos, (h.size as Vector2).length() * 0.5])
	spots.append([ShirePlan.bag_end() + ShirePlan.BAG_END_RUBBISH, 1.6])
	for sp: Array in spots:
		var p: Vector2 = sp[0]
		for hole: Dictionary in ShirePlan.holes():
			var sh := ShirePlan.hole_shape(hole)
			check(p.distance_to(hole.pos) > float(sp[1]) + maxf(float(sh.yard), float(sh.rx)) + 2.0, "%s is clear of the %s's bank and yard" % [p, hole.kind])
	check(TownPlan._overlaps(ShirePlan.bag_end_huts()[0], [ShirePlan.bag_end_huts()[1]]) == false, "the huts stand apart")

## The Chief's ugly new houses at Bywater: a brick terrace by the Road, standing from the harvest of
## 3019 until the spring of 3020; off the Road, clear of the lane's battle, the houses and the water.
func test_the_chief_row_at_bywater() -> void:
	var hm := heights()
	var h := ShirePlan.chief_row(hm)
	check(not h.is_empty(), "there is room for the Chief's houses at Bywater")
	if h.is_empty():
		return
	var p: Vector2 = h.pos
	check(p.distance_to(WorldLayout.BYWATER) < 300.0, "near Bywater")
	check(WorldLayout.road_distance(p) > WorldLayout.road_half_width(p) + (h.size as Vector2).y * 0.5 + 2.0, "off the Road")
	check(WorldLayout.road_distance(p) < 25.0, "but beside it")
	for c: Dictionary in ShirePlan.cottages(hm, "bywater"):
		check(not TownPlan._overlaps(h, [c]), "clear of %s" % c.kind)
	check(p.distance_to(ShirePlan.waymeet_hold()) > 30.0, "clear of where the hero holds the Road")
	check(not ShirePlan.chief_row_standing(Tale.ROW) and ShirePlan.chief_row_standing(Tale.HOMECOMING) and not ShirePlan.chief_row_standing(Tale.NEW_ROW), "up from the harvest, down in the spring of 3020")
	check(TownPlan._slope_under(hm, h) <= 2.5, "on level enough ground")

## The Old Grange on the way up from Bywater: a great barn until the Chief's Men pull it down (from
## the summer of 3019) and put up rows of tarred sheds; all cleared in the spring of 3020. It stands
## clear of the houses, holes, mill, water and Road, on level ground.
func test_the_old_grange() -> void:
	var hm := heights()
	var g := ShirePlan.old_grange(hm)
	check(not g.is_empty(), "there is room for the Old Grange")
	if g.is_empty():
		return
	var p: Vector2 = g.pos
	check(p.distance_to(ShirePlan.old_mill(hm).pos) < 80.0, "by the mill at Hobbiton")
	check(ShirePlan.grange_stage(Tale.MILL) == 0 and ShirePlan.grange_stage(Tale.HOMECOMING) == 1 and ShirePlan.grange_stage(Tale.NEW_ROW) == 2, "the grange, then sheds, then cleared")
	var big := {"pos": p, "size": ShirePlan.GRANGE_SIZE + Vector2(4.0, 12.0), "facing": g.facing}
	for id: String in ["bywater", "hobbiton"]:
		for c: Dictionary in ShirePlan.cottages(hm, id):
			check(not TownPlan._overlaps(big, [c]), "clear of %s in %s" % [c.kind, id])
	check(TownPlan._slope_under(hm, big) <= 2.5, "on level enough ground")
	var shed_span := ShirePlan.GRANGE_SHEDS * (ShirePlan.GRANGE_SHED_SIZE.y + 2.6)
	check(shed_span <= ShirePlan.GRANGE_SIZE.y + 12.0 and ShirePlan.GRANGE_SHED_SIZE.x <= ShirePlan.GRANGE_SIZE.x + 4.0, "the sheds stand within the grange's cleared ground")

## The gate-house at the Brandywine Bridge as the hobbits find it: two storeys of brick in place of
## the first hut, from the harvest of 3019 until the spring of 3020; off the Road, out of the river,
## clear of where the gatekeepers stand and of the bar.
func test_the_gate_house() -> void:
	var h := ShirePlan.gate_house()
	var p: Vector2 = h.pos
	var reach := (h.size as Vector2).length() * 0.5
	check(WorldLayout.road_distance(p) > WorldLayout.ROAD_WIDTH * 0.5 + reach * 0.6, "the gate-house stands off the Road")
	check(WorldLayout.brandywine_distance(p) > WorldLayout.BRANDYWINE_WIDTH * 0.5 + reach + 2.0, "and out of the river")
	for m in ShirePlan.gate_men():
		var mp: Vector2 = m[0] if m is Array else m
		check(mp.distance_to(p) > reach + 0.8, "clear of a gatekeeper's spot")
	check((ShirePlan.bridge_gate()[0] as Vector2).distance_to(p) > reach + 2.0, "clear of the bar")
	check(not ShirePlan.gate_house_up(Tale.ROW) and ShirePlan.gate_house_up(Tale.HOMECOMING) and not ShirePlan.gate_house_up(Tale.NEW_ROW), "up from the harvest, gone in the spring")

## The Shirriff-house at Frogmorton, as ugly as the Bridge's gate-house: beside the Road near the
## village, off it, clear of the cottages, the Shirriffs' post and board, on level ground.
func test_the_shirriff_house() -> void:
	var hm := heights()
	var h := ShirePlan.shirriff_house(hm)
	check(not h.is_empty(), "there is room for the Shirriff-house")
	if h.is_empty():
		return
	var p: Vector2 = h.pos
	check(p.distance_to(WorldLayout.FROGMORTON) < 200.0, "at Frogmorton")
	check(WorldLayout.road_distance(p) > WorldLayout.road_half_width(p) + (h.size as Vector2).y * 0.5 + 1.0 and WorldLayout.road_distance(p) < 20.0, "beside the Road, off it")
	for c: Dictionary in ShirePlan.cottages(hm, "frogmorton"):
		check(not TownPlan._overlaps(h, [c]), "clear of %s" % c.kind)
	check(p.distance_to(ShirePlan.rules_board(hm)[0]) > 8.0, "clear of the notice board")
	check(TownPlan._slope_under(hm, h) <= 2.5, "on level enough ground")

func test_crickhollow_as_the_book_has_it() -> void:
	var list := ShirePlan.cottages(null, "crickhollow")
	check(list.size() == 1 and list[0].kind == "crickhollow", "one house at Crickhollow, of its own kind")
	var sz: Vector2 = list[0].size
	check(sz.x > sz.y * 1.5 and list[0].storeys == 1 and list[0].roof == "turf", "wide, low, turf-roofed")
	var src := FileAccess.get_file_as_string("res://world/shire.gd")
	check(src.contains("func _build_crickhollow") and src.contains("window_mat") and src.contains("door_r"), "built with round door and round windows")
	check(FileAccess.get_file_as_string("res://world/bree.gd").contains("\"crickhollow\":\n\t\t\tcontinue") or FileAccess.get_file_as_string("res://world/bree.gd").contains("h.kind == \"crickhollow\""), "and never also built as a cottage")

## The quest line on the HUD ("title · task · distance") fits on one line at 1280 wide: a long
## task wrapped onto the "New place found" line below it (Bows for Bywater). A rule for every stage.
func test_quest_lines_fit() -> void:
	for id: String in QuestBook.QUESTS:
		var q: Dictionary = QuestBook.QUESTS[id]
		for stage: String in q.get("stages", {}):
			var n := String(q.title).length() + Story._task(id, stage).length()
			check(n <= 80, "the quest line for %s:%s fits (%d letters)" % [id, stage, n])

## Whether a point is within a house's walls (its footprint, turned by its facing), plus a margin.
func _inside_house(p: Vector2, h: Dictionary, margin: float) -> bool:
	var f := float(h.facing)
	var dv: Vector2 = p - (h.pos as Vector2)
	var along := dv.dot(Vector2(cos(f), -sin(f)))
	var out := dv.dot(Vector2(sin(f), cos(f)))
	var sz: Vector2 = h.size
	return absf(along) < sz.x * 0.5 + margin and absf(out) < sz.y * 0.5 + margin

## The wilds between the Brandywine and Rivendell are not empty: named ruins and huts (found and
## put on the compass), and lesser sites scattered by a rule. Every site stands on wild ground,
## clear of the Road, rivers, towns, villages, the marsh, the Old Forest, the Barrow-downs and the
## story's places; sites keep apart; trees keep off them; the named ones stand on buildable ground.
func test_the_wilds_have_places() -> void:
	var all: Array = WildPlaces.sites()
	var hm := heights()
	var counts := {}
	for st: Dictionary in all:
		counts[st.kind] = int(counts.get(st.kind, 0)) + 1
	check(int(counts.get("tower", 0)) >= 2 and int(counts.get("keep", 0)) >= 1 and int(counts.get("steading", 0)) >= 2, "towers, a keep and steadings")
	check(int(counts.get("shack", 0)) >= 1 and int(counts.get("fold", 0)) >= 1, "a woodcutter and a shepherd live out there")
	for k: String in ["cairn", "wall", "hut_ruin", "lean_to"]:
		check(int(counts.get(k, 0)) >= 15, "enough %s about the wilds (%d)" % [k, int(counts.get(k, 0))])
	check(int(counts.get("milestone", 0)) >= 4, "milestones along the Road")
	var ids := {}
	var skipped := 0
	var minor := 0
	for st: Dictionary in all:
		var p: Vector2 = st.pos
		check(not ids.has(st.id), "each site once: %s" % st.id)
		ids[st.id] = true
		check(WildPlaces.on_site(p) and Scatter.is_kept_clear(p), "no tree grows on %s" % st.id)
		check(((p - WorldLayout.OLD_FOREST) / WorldLayout.OLD_FOREST_RADII).length() > 1.2 and ((p - WorldLayout.BARROW_DOWNS) / WorldLayout.BARROW_DOWNS_RADII).length() > 1.1, "%s keeps out of the Old Forest and the downs" % st.id)
		check(p.x > WorldLayout.brandywine_x(p.y) or WildPlaces.in_far_west(p), "%s is east of the Brandywine or in the far west" % st.id)
		if st.kind == "milestone":
			var rd := WorldLayout.road_distance(p)
			check(rd > WorldLayout.road_half_width(p) + 2.0 and rd < 16.0, "%s stands beside the Road, off it" % st.id)
			continue
		if st.kind in WildPlaces.IN_WATER:
			# The old bridge stands in the Hoarwell, its stream centred on it, well off the Road
			# and the Last Bridge.
			check(WorldLayout.river_distance(p) < 2.0, "%s stands in the Hoarwell" % st.id)
			check(WorldLayout.road_distance(p) > 200.0, "%s is out of sight of the Last Bridge" % st.id)
			check(not WildPlaces.is_wild(p, 4.0), "%s is the one site let into the water" % st.id)
			continue
		check(WildPlaces.is_wild(p, float(st.room)), "%s is on wild ground" % st.id)
		check(not all.any(func(o): return o.id != st.id and o.kind != "milestone" and p.distance_to(o.pos) <= float(st.room) + float(o.room)), "%s keeps apart from the other sites" % st.id)
		var limit := Wilds.STEEP * (2.0 if st.kind in ["tower", "keep", "cairn"] else 1.0)
		var too_steep := Wilds.rise(hm, p, float(st.room) * 0.6) > limit
		if String(st.name) != "":
			check(not too_steep, "%s stands on buildable ground" % st.name)
		else:
			minor += 1
			if too_steep:
				skipped += 1
	check(skipped * 4 < minor, "most lesser sites are built (%d of %d too steep)" % [skipped, minor])
	var places: Array = Places.all()
	for n: Array in WildPlaces.NAMED:
		check(places.any(func(pl): return pl.id == n[0]), "%s is on the compass once found" % n[1])
	for st: Dictionary in all:
		var f: Array = WildPlaces.find(st.id, st.kind)
		check(int(f[0]) >= 0 and int(f[0]) <= 6, "a modest find at %s" % st.id)
		if st.kind in ["tower", "keep", "steading"]:
			check(String(f[1]) != "", "searching %s finds something to say" % st.id)

## Every mesh the game builds goes through MeshKit.finish, so it has normals, UVs and tangents:
## normal-mapped stone on a mesh without tangents drew as stripes (the wilds' stone looked like
## planks). A rule over world/: no SurfaceTool is committed any other way.
func test_built_meshes_are_finished() -> void:
	# Bare triangles: no normals, no UVs.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)]:
		st.add_vertex(v)
	var m := MeshKit.finish(st)
	check(MeshKit.is_finished(m), "bare triangles come out with normals and tangents")
	check(m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] != null, "and UVs")
	# Boxes merged into one mesh, as the wilds build their ruins.
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var bm := BoxMesh.new()
		st2.append_from(bm, 0, Transform3D(Basis(Vector3.UP, k * 0.7), Vector3(k * 2.0, 0, 0)))
	var m2 := MeshKit.finish(st2)
	check(MeshKit.is_finished(m2), "merged boxes keep normals and tangents")
	var nrm: PackedVector3Array = m2.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	check(nrm.size() > 0 and absf(nrm[0].length() - 1.0) < 0.01, "real normals, not zero")
	check(not MeshKit.is_finished(ArrayMesh.new()) or ArrayMesh.new().get_surface_count() == 0, "an empty mesh has nothing to check")
	var empty := SurfaceTool.new()
	empty.begin(Mesh.PRIMITIVE_TRIANGLES)
	check(MeshKit.finish(empty).get_surface_count() == 0, "an empty build gives an empty mesh, no engine error")
	var rx := RegEx.create_from_string("\\b[a-z_]+\\.commit\\(")
	for f in DirAccess.get_files_at("res://world"):
		if f.ends_with(".gd") and f != "mesh_kit.gd":
			var src := FileAccess.get_file_as_string("res://world/" + f)
			check(rx.search(src) == null, "%s finishes its meshes with MeshKit" % f)
	# The same for thatch: one rule (world/roofing.gd), warm and never shining, wherever it is used.
	for tint: Color in [Roofing.OLD, Roofing.NEW, Roofing.REED]:
		check(Roofing.is_good_thatch(Roofing.thatch(tint)), "thatch %s is warm and never shines" % str(tint))
	for f in DirAccess.get_files_at("res://world"):
		if f.ends_with(".gd") and f != "roofing.gd":
			check(not FileAccess.get_file_as_string("res://world/" + f).contains("thatch_roof_angled"), "%s takes its thatch from Roofing" % f)

## The woodcutter and the shepherd in the wilds: each has a person and talk; the woodcutter
## trades five pennies for a haunch of venison (a quest), the shepherd buys hides as often as you
## bring them; both stand outside their huts' walls.
func test_the_folk_of_the_wilds() -> void:
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for f: Array in WildPlaces.FOLK:
		check(story.has(f[0]) and QuestBook.DIALOGUES.has(f[0]), "%s has a person and talk" % f[0])
		var site := WildPlaces.named(String(f[1]))
		check(not site.is_empty(), "%s has a home" % f[0])
		var at := WildPlaces.to_world(site, f[2])
		check(at.distance_to(site.pos) < float(site.room), "%s stands on their own ground" % f[0])
		check((f[2] as Vector2).length() > 2.6, "%s stands outside the hut's walls" % f[0])
		check(float(f[3]) < 8.0 and float(f[4]) > 19.0, "%s is out through the day" % f[0])
	var st := QuestState.new(QuestBook.QUESTS)
	_talk(st, "woodcutter", ["could use something", "see what I can do"])
	check(st.check({"quest": "woodcutters_supper", "stage": "ask"}), "the woodcutter wants venison")
	check(Dialogue.new(QuestBook.DIALOGUES["woodcutter"], st).node_id == "wait", "not without it")
	st.items["venison"] = 2
	_talk(st, "woodcutter", ["Enjoy your supper"])
	check(st.check({"quest": "woodcutters_supper", "outcome": "brought"}) and st.gold == 5 and int(st.items.get("venison", 0)) == 1, "one haunch for five pennies")
	check(Story.TARGETS["woodcutters_supper"].has("ask"), "the compass points to the woodcutter")
	var sh := QuestState.new(QuestBook.QUESTS)
	sh.items["deer_hide"] = 2
	sh.items["boar_hide"] = 1
	_talk(sh, "shepherd", ["buy hides", "what I have"])
	check(sh.trades == ["tam"], "the shepherd looks at what you have")
	for id: String in ["deer_hide", "deer_hide", "boar_hide"]:
		check(Traders.sell(sh, "tam", id) == "", "he buys a %s" % id)
	check(sh.gold == 10 and sh.items.is_empty(), "the shepherd buys every hide (3 + 3 + 4)")
	check(Dialogue.new(QuestBook.DIALOGUES["shepherd"], sh).node_id == "again", "he knows you the second time")

## Travellers on the East Road: each kind has its people and the leader talks; they walk on the
## Road (not in Bree, the Shire or over the river), companions a step behind; the peddler sells.
func test_travellers_on_the_road() -> void:
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	for k: Array in RoadFolk.KINDS:
		check(story.has(k[0]) and QuestBook.DIALOGUES.has(k[0]), "%s has a person and talk" % k[0])
		for c: String in k[1]:
			check(story.has(c), "%s walks with them" % c)
		check(float(k[2]) > 0.8 and float(k[2]) < 1.6, "%s walk at a walking pace" % k[0])
	check(not RoadFolk.on_their_road(WorldLayout.TOWN_CENTRE), "not in Bree town")
	check(not RoadFolk.on_their_road(WorldLayout.FROGMORTON), "not in the Shire")
	check(not RoadFolk.on_their_road(WorldLayout.LAST_BRIDGE + Vector2(300, 0)), "not over the Hoarwell")
	var mid := WorldLayout.road_at(WorldLayout.road_along(WorldLayout.FORSAKEN_INN) + 400.0)
	check(RoadFolk.on_their_road(mid), "on the Road in the Lone-lands")
	var s := WorldLayout.road_along(mid)
	for dir: float in [1.0, -1.0]:
		var lead: Vector2 = RoadFolk.place(s, dir, 0)[0]
		var back: Vector2 = RoadFolk.place(s, dir, 1)[0]
		check(WorldLayout.road_distance(lead) < WorldLayout.ROAD_WIDTH * 0.5 + 0.5 and WorldLayout.road_distance(back) < WorldLayout.ROAD_WIDTH * 0.5 + 0.5, "they walk on the Road")
		var way: Vector2 = RoadFolk.place(s, dir, 0)[1]
		check((lead - back).dot(way) > 1.0, "the companion walks behind")
	check(RoadFolk.MEET_AT < RoadFolk.GONE_AT, "they leave further off than they come")
	var st := QuestState.new(QuestBook.QUESTS)
	st.gold = 4
	_talk(st, "road_peddler", ["venison"])
	check(st.gold == 1 and int(st.items.get("roast_venison", 0)) == 1, "the peddler sells cold venison for three pennies")
	check(FileAccess.get_file_as_string("res://world/main.gd").contains("wilds.set_night("), "the huts' windows light at night")

## Every house in Bree, Bree-land and the Shire: hobbits' cottages (the Shire, Buckland, Staddle)
## are lower than Men's (Bree, Archet, Combe); no window sits over the door or crowds a corner, and
## every front has at least one window.
func test_houses_are_built_for_their_folk() -> void:
	var hm := heights()
	var all: Array = TownPlan.houses(hm)
	for id: String in VillagePlan.VILLAGES:
		all += VillagePlan.houses(hm, id)
	for id: String in ShirePlan.VILLAGES:
		all += ShirePlan.cottages(hm, id)
	for h: Dictionary in all:
		var v := String(h.get("village", "bree"))
		var hob := v in ShirePlan.VILLAGES or v == "staddle"
		check(TownPlan.hobbit_built(h) == hob, "%s is built for %s" % [v, "hobbits" if hob else "Men"])
		check(TownPlan.door_height(h) >= (1.7 if hob else 2.0), "a door tall enough for %s" % v)
		var any := 0
		for s_ in int(h.storeys):
			for x: float in TownPlan.window_xs(h, s_):
				any += 1
				check(absf(x) <= float(h.size.x) * 0.5 - 0.75, "no window crowds a corner (%s)" % v)
				if s_ == 0:
					check(absf(x - float(h.size.x) * TownPlan.DOOR_X) >= 1.2, "no window over the door (%s)" % v)
		check(any > 0, "every front has a window (%s)" % v)


## Every house and hobbit-hole of the towns, villages and farms has a room behind its door: always
## the same one, furnished with nothing standing in anything else, with a way from the door to the
## hearth and to everyone standing about; and its own folk are in it when they are at home.
func test_every_home_can_be_entered() -> void:
	var seen := 0
	for id: String in DayPlan.places():
		var days := DayPlan.load_days(id)
		if id == "rivendell":
			continue
		check(not days.get("homes", []).is_empty(), "%s: has doors to knock at" % id)
		var lived := {}
		for h: Dictionary in days.get("homes", []):
			for i: int in h.folk:
				lived[i] = true
			var plan := HomePlan.plan(h)
			var bad := _home_faults(plan)
			seen += 1
			if not bad.is_empty() or seen % 40 == 0:
				check(bad.is_empty(), "%s: the home at %s is well laid out %s" % [id, h.door, bad])
		check(lived.size() == days.folk.size(), "%s: each of its folk has a home that opens (%d of %d)" % [id, lived.size(), days.folk.size()])
	# The inns: a keeper one can get to, room for a company, and each has its own name.
	var inns := {}
	for id: String in DayPlan.places():
		for h: Dictionary in DayPlan.load_days(id).get("homes", []):
			if h.has("inn"):
				inns[h.inn] = true
				var room := HomePlan.plan(h)
				check(room.seats.size() >= 9 and InsidePlan.reachable(room, room.arrive, room.keeper.at, 0.27), "%s: seats for a company, and a way behind the bar" % h.inn)
	for name_: String in inns.keys() + ["The Prancing Pony"]:
		check(ResourceLoader.exists(InnSign.path_for(name_)), "%s has its painted sign" % name_)
	check(inns.size() == 6 and inns.has("The Green Dragon"), "the inns open their doors %s" % [inns.keys()])
	check(HomePlan.inn_barred(3.0) and not HomePlan.inn_barred(22.5), "an inn keeps late hours")
	check(HomePlan.inns_shut(Tale.HOMECOMING) and not HomePlan.inns_shut(Tale.START) and not HomePlan.inns_shut(Tale.NEW_ROW), "the Chief's Men shut the inns, until the Shire is put right")
	var h: Dictionary = DayPlan.load_days("bree").homes[3]
	check(str(HomePlan.plan(h)) == str(HomePlan.plan(h)), "a home is the same each time")
	check(HomePlan.barred(23.0) and HomePlan.barred(4.0) and not HomePlan.barred(8.0) and not HomePlan.barred(20.0), "the doors are barred by night only")
	# One built, with its folk in it in the evening.
	var hm := HeightMap.new()
	hm.load_baked()
	var life := TownLife.new()
	root.add_child(life)
	life.setup(hm, null, ["archet"])
	life.hour = 21.5
	for one: Dictionary in life.folk:
		life._settle(one)
	var homes := Homes.new()
	root.add_child(homes)
	homes.hm = hm
	homes.life = life
	homes.sky = SkyRig.new()
	root.add_child(homes.sky)
	var full: Array = life.homes.filter(func(q): return q.folk.size() > 1 and homes.at_home(q.merged({"life": life})).size() > 1)
	check(not full.is_empty(), "families are at home in the evening")
	if not full.is_empty():
		var one: Dictionary = full[0].merged({"life": life})
		homes.build(one)
		check(homes.folk.size() == homes.at_home(one).size() and homes.folk.size() > 1, "those at home are in the room")
		for p: Person in homes.folk:
			check(absf(p.position.x) < homes.room.plan.size.x * 0.5 and absf(p.position.z) < homes.room.plan.size.z * 0.5, "within its walls")
		check(homes.room.position.y < -500.0, "the room is its own place, away from the land")
	homes.sky.queue_free()
	homes.queue_free()
	life.queue_free()

func _home_faults(plan: Dictionary) -> Array:
	var bad: Array = []
	var half := Vector2(plan.size.x, plan.size.z) * 0.5
	if InsidePlan.blocked(plan, plan.arrive, 0.3):
		bad.append("the door is blocked")
	for i in plan.things.size():
		var a: Dictionary = plan.things[i]
		var ra := Rect2(a.at - Vector2(a.size.x, a.size.z) * 0.5, Vector2(a.size.x, a.size.z)).grow(-0.03)
		if ra.position.x < -half.x - 0.02 or ra.end.x > half.x + 0.02 or ra.position.y < -half.y - 0.02 or ra.end.y > half.y + 0.02:
			bad.append("%s in the wall" % a.kind)
		for j in i:
			var b: Dictionary = plan.things[j]
			if ra.intersects(Rect2(b.at - Vector2(b.size.x, b.size.z) * 0.5, Vector2(b.size.x, b.size.z)).grow(-0.03)):
				bad.append("%s in %s" % [a.kind, b.kind])
	for s: Dictionary in plan.seats:
		if not s.has("seat") and not InsidePlan.reachable(plan, plan.arrive, s.at, 0.27):
			bad.append("no way to the %s" % s.do)
	return bad


## The weather follows the book on the tale's days, and the season on all others; nothing in it
## jumps; the ground stays wet a while; and those with no work go in from the rain.
func test_the_weather() -> void:
	check(Weather.kind_at(268, 0, 14.0) == "rain" and Weather.kind_at(268, 0, 9.0) == "fair", "25 September: a fine morning, rain after noon")
	check(Weather.kind_at(269, 0, 6.0) == "mist", "26 September: the hobbits set out in the mist")
	check(Weather.kind_at(270, 0, 12.0) == "rain", "27 September: a day of rain in the house by the Withywindle")
	check(Weather.spells(279, 0).all(func(q): return q[2] != "rain"), "6 October: no rain on Weathertop")
	var kinds := {}
	for day in range(300, 700):
		for q: Array in Weather.spells(day, 1):
			if not Weather.KINDS.has(q[2]) or float(q[0]) < 0.0 or float(q[0]) >= float(q[1]) or float(q[1]) > 24.0:
				check(false, "day %d: a spell of weather has its hours %s" % [day, q])
			kinds[q[2]] = float(kinds.get(q[2], 0.0)) + float(q[1]) - float(q[0])
	var hours := 400.0 * 24.0
	var rainy: float = (kinds.get("rain", 0.0) + kinds.get("shower", 0.0) + kinds.get("downpour", 0.0)) / hours
	check(rainy > 0.02 and rainy < 0.12, "it rains now and then, not always (%.3f of the hours)" % rainy)
	check(kinds.size() == Weather.KINDS.size() - 1, "every kind of weather comes round %s" % [kinds.keys()])
	check(str(Weather.spells(500, 2)) == str(Weather.spells(500, 2)) and str(Weather.spells(500, 2)) != str(Weather.spells(500, 3)), "a day is always the same, and a day waited out is another")
	var most := 0.0
	var last := Weather.at(268, 0, 0.0)
	for i in range(1, 960):
		var now := Weather.at(268, 0, i * 0.025)
		for part: String in now:
			most = maxf(most, absf(float(now[part]) - float(last[part])))
		last = now
	check(most < 0.25, "one weather runs into the next (%.2f)" % most)
	# Thunder (Marcus, 25 Dec): in the hot half of the year now and then, seldom in winter, never on a
	# day the tale tells of, and seen before it is heard.
	var storms := {}
	for day in range(1, 366):
		for held in range(1, 9):
			if Weather.spells(day, held).any(func(q): return q[2] == "storm"):
				var m := BirdLife.month_of(day)
				storms[m] = int(storms.get(m, 0)) + 1
	check(int(storms.get(7, 0)) > 15 and int(storms.get(9, 0)) > 12 and int(storms.get(1, 0)) < int(storms.get(7, 0)) / 3, "thunder comes with the heat %s" % [storms])
	check(Weather.CANON.values().all(func(d): return d.all(func(q): return q[2] != "storm")), "no thunder the book does not tell of")
	check(Weather.flash(0.0) == 0.0 and Weather.flash(0.04) > 0.6 and Weather.flash(0.8) == 0.0, "a flash is up in a moment and gone in less than one")
	var turns := 0
	for i in range(1, 80):
		turns += 1 if Weather.flash(i * 0.01) > Weather.flash((i - 1) * 0.01) and (i == 1 or Weather.flash((i - 1) * 0.01) <= Weather.flash(maxf(i - 2, 0) * 0.01)) else 0
	check(turns <= 2 and Weather.between(1.0, 0.0) >= 5.0, "never more than two flickers to a stroke, and seconds between strokes: hard on nobody's eyes (%d)" % turns)
	for i in 20:
		var off := Weather.stroke_off(i / 20.0)
		check(off >= 250.0 and off < 4300.0, "strokes fall about the land, none on the hero")
	var dice := RandomNumberGenerator.new()
	var bolt := Thunder.bolt(850.0, 1200.0, dice)
	var box := bolt.get_aabb()
	check(box.size.y > 800.0 and box.position.y > -20.0 and box.size.x < 900.0, "a bolt reaches from the cloud to the ground")
	check(Weather.at(200, 3, 12.0).has("storm"), "the sky knows of the storm")
	var over := SkyRig.new()
	over._ready()
	over.forced = "storm"
	over._weather(0.0)
	over.clock.hour = 12.0
	over.update_now()
	check(over.storm == 1.0 and over.sun.light_specular < 0.05 and over.sun.light_energy < 0.2, "under a storm no sun glints on the water")
	over.free()
	check(Weather.wetness(268, 0, 16.5) > 0.5 and Weather.wetness(268, 0, 11.0) == 0.0 and Weather.wetness(268, 0, 20.0) == 0.0, "the ground is wet for a while after the rain, and dries")
	check(Archery.stray(0.0, 0.0) == 0.0 and Archery.stray(1.0, 0.0) > 1.0 and Archery.stray(0.0, 1.0) > 0.5, "rain and mist spoil the aim, fair weather does not")
	var straight := Vector3(3, 1, -40)
	for i in 8:
		var bent := Archery.astray(straight, 1.5, i / 8.0, 1.0)
		check(absf(rad_to_deg(straight.angle_to(bent)) - 1.5) < 0.05 and absf(bent.length() - straight.length()) < 0.01, "an arrow strays to any side, as fast as before")
	check(Weather.drives_in("sit_pipe", 0.7) and not Weather.drives_in("hammer", 0.7) and not Weather.drives_in("sit", 0.1), "the idle go in from the rain, the smith works on")
	# The sky shows it, and the calendar that waits has new weather each day.
	var sky := SkyRig.new()
	root.add_child(sky)
	if sky.env == null:
		sky._ready()
	sky.clock.hour = 14.0
	sky._weather(0.0)
	sky.update_now()
	check(sky.rain > 0.5 and sky.sun.light_energy < 0.4, "rain, and no sun through it")
	sky.clock.day_cap = sky.clock.day_of_year
	sky.clock.hour = 23.99
	sky.clock.advance(5.0)
	check(sky.clock.held == 1 and sky.clock.day_of_year == 268, "the calendar waits, the days go by")
	# No hour is pitch black underfoot, and none after sunset is as light as day.
	sky.forced = "fair" if Weather.KINDS.has("fair") else ""
	for h in 48:
		sky.clock.hour = h * 0.5
		sky._weather(0.0)
		sky.update_now()
		var e := sky.env
		var fill := e.ambient_light_color.get_luminance() * (1.0 - e.ambient_light_sky_contribution) * e.ambient_light_energy
		check(fill > 0.045 and fill < 0.3, "at %.1f one sees the way (%.3f)" % [h * 0.5, fill])
	sky.queue_free()
	# In from the rain, seen by no one.
	var life := TownLife.new()
	life.hm = heights()
	var one := {"trade": "old", "way": PackedVector2Array(), "slot": 0, "stop": 0, "slots": [{"inn": false, "stops": [{"do": "sit_talk"}]}]}
	life.rain = 0.8
	life._shelter(one, false)
	check(not life._indoors(one), "no one vanishes before one's eyes")
	life._shelter(one, true)
	check(life._indoors(one), "the old man goes in from the rain")
	life.rain = 0.0
	life._shelter(one, true)
	check(not life._indoors(one), "and comes out after it")
	life.free()


## Every picture on the things and the ground is packed for the graphics card and has its smaller
## copies, so it neither glitters far off nor fills the card's memory.
func test_pictures_are_ready_for_the_card() -> void:
	var seen := 0
	var todo := ["res://assets/models", "res://assets/textures"]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			todo.append(d.path_join(sub))
		for f: String in DirAccess.get_files_at(d):
			if not f.ends_with(".jpg.import") and not f.ends_with(".png.import"):
				continue
			var t := FileAccess.get_file_as_string(d.path_join(f))
			seen += 1
			if not t.contains("compress/mode=2") or not t.contains("mipmaps/generate=true"):
				check(false, "%s is packed, with smaller copies" % d.path_join(f))
	check(seen > 60, "%d pictures looked at" % seen)


## A journey can be saved and taken up again: the tale, the day and the hour come back as they were.
func test_the_game_is_saved() -> void:
	var folder := "user://test_saves"
	for f in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + "/" + f)
	var s := QuestState.new(QuestBook.QUESTS)
	s.time = 275.25
	s.apply([{"quest": "ponies", "stage": "lead"}, {"quest": "chetwood_thieves", "stage": "start"}, {"quest": "chetwood_thieves", "complete": "returned_fought"},
		{"give": "ulbert_letter"}, {"gold": 25}, {"setFlag": "ulbert_dead"}])
	s.flags["tale"] = Tale.HOBBITS
	s.flags["raid_at"] = 273.4
	var c := SkyClock.new()
	c.hour = 19.75
	c.day_of_year = 272
	c.held = 2
	c.days_lived = 275
	c.day_cap = 272
	var bree := WorldLayout.TOWN_CENTRE
	var d := {"story": SaveGame.story_data(s), "clock": SaveGame.clock_data(c), "hero": {"at": [bree.x, 10.0, bree.y]}, "fallen": {"ulbert": {"0": [1.5, 2.0, 0.25, false]}}}
	var j := SaveGame.new_journey(folder)
	check(j == "journey_1", "the first journey")
	check(SaveGame.write(d, j, "auto", folder), "a save is written")
	var back := SaveGame.read(j, "auto", folder)
	var t := QuestState.new(QuestBook.QUESTS)
	SaveGame.put_story(t, back.story)
	Gear.outfit_out(s.items, s.worn)      # (nobody goes without a blade and a bow)
	check(t.quests == s.quests and t.items == s.items and t.gold == 25 and t.echoes == s.echoes, "quests, bag, purse and what is to come")
	check(t.flags == s.flags and t.time == s.time and Tale.beat(t) == Tale.HOBBITS and t.flags.tale is int, "and how far the tale has come")
	check(t.messages.is_empty(), "and nothing is told over again")
	check(t.journal() == s.journal(), "the journal reads the same")
	var k := SkyClock.new()
	SaveGame.put_clock(k, back.clock)
	check(is_equal_approx(k.hour, 19.75) and k.day_of_year == 272 and k.held == 2 and k.days_lived == 275 and k.day_cap == 272, "the day and the hour")
	check(SaveGame.line(back) == "29 September 3018, evening. Bree.", "a save is known by its day and place: " + SaveGame.line(back))
	check(SaveGame.year(365) == 3018 and SaveGame.year(366) == 3019, "the years turn")
	# A second journey does not write over the first, and the newest stands first.
	check(SaveGame.new_journey(folder) == "journey_2", "a new tale has saves of its own")
	SaveGame.write(d, "journey_2", "hand", folder)
	var list := SaveGame.all(folder)
	check(list.size() == 2 and list[0].journey == "journey_2" and list[1].journey == "journey_1", "both can be taken up")
	# A spoilt save falls back on the one before it; what is no save is passed over.
	SaveGame.write(d, j, "auto", folder)
	var f := FileAccess.open(SaveGame.path_of(j, "auto", folder), FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"sto")
	f.close()
	check(not SaveGame.read(j, "auto", folder).is_empty(), "a spoilt save falls back on the one before")
	check(SaveGame.up_to_date({"version": SaveGame.VERSION + 1}).is_empty() and SaveGame.up_to_date({}).is_empty(), "what is no save is not loaded")
	for x in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + "/" + x)
	DirAccess.remove_absolute(folder)

## A band's fallen lie where they fell when a saved tale is taken up again, and those who fled stay gone.
func test_the_fallen_stay_down() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var fd := FightDirector.new()
	root.add_child(fd)
	fd.fallen = {"ulbert": {"0": [12.0, 14.0, 0.5, false], "2": [30.0, 40.0, 0.0, true]}}
	var list: Array = Townsfolk.read_list("res://assets/people/brigands.json").slice(0, 3)
	var made: Array = fd.add_band(root, list, Vector2(10, 10), heights(), "ulbert", true)
	check(made[0].is_down() and made[0].visible and Vector2(made[0].position.x, made[0].position.z) == Vector2(12, 14), "the fallen man lies where he fell")
	check(not made[1].is_down() and made[1].visible, "the one still standing stands")
	check(made[2].is_down() and not made[2].visible, "the one who fled is gone")
	var told := []
	fd.foe_fell.connect(func(key: String): told.append(key))
	var turns := FightTurns.new()
	var hero := Node3D.new()
	root.add_child(hero)
	made[0].think(0.1, hero, Fighter.new(), false, turns, [])
	check(told.is_empty(), "and his fall is not told again")
	made[1].fighter.act = Fighter.Act.DOWN
	made[1].think(0.1, hero, Fighter.new(), false, turns, [])
	check(told.size() == 1 and fd.fallen.ulbert.has("1"), "a new fall is told, and remembered")
	root.queue_free()

## A move's pose at a time, laid straight on the bones (no player runs in the tests).
func _put_pose(skel: Skeleton3D, a: Animation, at: float) -> void:
	for t in a.get_track_count():
		var bone := skel.find_bone(a.track_get_path(t).get_concatenated_subnames())
		if bone >= 0 and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			skel.set_bone_pose_rotation(bone, a.rotation_track_interpolate(t, minf(at, a.length)))
		elif bone >= 0 and a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			skel.set_bone_pose_position(bone, a.position_track_interpolate(t, minf(at, a.length)))

## Whoever falls lies on the ground: no part of the trunk or the head in it, and none left hanging,
## on the flat and on a slope alike, and stands as before when they are up.
func test_the_fallen_lie_on_the_ground() -> void:
	for slope: float in [0.0, 0.35]:
		var world := Node3D.new()
		get_root().add_child(world)
		for who: String in ["hero", "brigand_00", "nat"]:
			var p := Person.new()
			p.model_path = "res://assets/people/%s.glb" % who
			world.add_child(p)
			if not p.is_node_ready():
				p._ready()
			p.rotation.y = 0.8
			p.animate(0.05, 0.0, false, true)
			var rest: Transform3D = p._lying._model.transform
			p.play_action("fall", 1.0, 0.0, true)
			p._lying.step(0.001, true, p)
			p._lying._slope = Vector3(sin(slope), cos(slope), 0.0)
			var deepest := 0.0
			for i in 50:
				_put_pose(p._skel, p._player.get_animation(p._anim_key("fall")), i * 0.05)
				p.animate(0.05, 0.0, false, true)
				for b: Array in p._lying._bones:
					var at: Vector3 = p._lying.at(b[0])
					var over: float = at.dot(Basis(Quaternion().slerp(Quaternion(Vector3.UP, p._lying._slope), smoothstep(0.0, 1.0, p._lying._down))).y)
					deepest = minf(deepest, over - float(b[1]))
			check(deepest > -0.01, "%s never sinks into the ground in falling (%.2f)" % [who, deepest])
			check(p._lying._lift > 0.1 and p._lying._lift < 0.6 and p._lying.lowest() + p._lying._lift < 0.02, "%s lies on it, not over it (%.2f)" % [who, p._lying._lift])
			p.play_action("idle", 1.0, 0.0)
			for i in 12:
				p.animate(0.05, 0.0, false, true)
			check(p._lying._model.transform.is_equal_approx(rest), "%s stands as before when up again" % who)
		world.free()

## The map shows the land where the hero has been, and takes them back on foot to places they have found.
func test_the_map_and_the_way_back() -> void:
	var seen := Travels.nothing_seen()
	var bree := WorldLayout.TOWN_CENTRE
	check(not Travels.seen_at(seen, bree), "nothing is known at first")
	check(Travels.see(seen, bree) and Travels.seen_at(seen, bree) and Travels.seen_at(seen, bree + Vector2(300, 0)), "the land round the hero is")
	check(not Travels.seen_at(seen, bree + Vector2(900, 0)) and not Travels.see(seen, bree), "but not what lies beyond")
	for p: Vector2 in [WorldLayout.MIN, WorldLayout.MAX, WorldLayout.MAX + Vector2(50, 50)]:
		Travels.see(seen, p)
	check(seen.size() == Travels.NX * Travels.NZ and Travels.NX == 144 and Travels.NZ == 32, "as many squares as shaders/map_sheet.gdshader reads")
	check(is_equal_approx(Travels.PACE, HeroMotion.WALK), "the walk is the hero's own")
	var h := Travels.hours(bree, WorldLayout.BYWATER)
	check(h > 8.0 and h < 14.0, "Bree to Bywater is a long day's walk: %.1f hours" % h)
	check(Travels.hours_words(0.4) == "less than an hour" and Travels.hours_words(10.6) == "about 11 hours" and Travels.hours_words(27.2) == "1 day and 3 hours", "said in words")
	var c := SkyClock.new()
	c.hour = 20.0
	c.day_of_year = 270
	c.day_cap = 270
	c.days_lived = 270
	c.running = false
	Travels.pass_time(c, 10.0)
	check(is_equal_approx(c.hour, 6.0) and c.days_lived == 271 and c.day_of_year == 270 and not c.running, "the hours go by; the tale waits")
	check(Travels.shelter(bree, {}).is_empty(), "nowhere known, nowhere to be carried")
	var found := {"bywater": WorldLayout.BYWATER, "west_gate": WorldLayout.west_gate(), "wolf_den": bree}
	check(Travels.shelter(bree + Vector2(900, 0), found).id == "west_gate", "after a fall: the nearest place with folk, never the wolves' den")

## The hero's horse: bought from Brannock, gathers speed, turns wide at a gallop, and minds steep and deep.
func test_a_horse_of_ones_own() -> void:
	check(Riding.wanted(1.0, false, false) == Riding.CANTER and Riding.wanted(1.0, true, false) == Riding.GALLOP and Riding.wanted(1.0, false, true) == Riding.WALK, "urged on or held in")
	var v := 0.0
	var t := 0.0
	while v < Riding.GALLOP and t < 20.0:
		v = Riding.gather(v, Riding.GALLOP, 0.05)
		t += 0.05
	check(t > 1.5 and t < 4.0, "it takes a few lengths to gallop: %.1f s" % t)
	check(absf(Riding.turn(0.0, PI * 0.9, 0.0, 0.1)) > absf(Riding.turn(0.0, PI * 0.9, Riding.GALLOP, 0.1)) * 2.0, "and turns wide when it runs")
	check(is_equal_approx(Riding.turn(3.1, -3.1, 1.0, 1.0), 3.1 + wrapf(-6.2, -PI, PI)), "the short way round")
	check(Riding.goes(10.0, 10.8, 2.2, -INF) and not Riding.goes(10.0, 13.0, 2.2, -INF), "up a bank, not a crag")
	check(Riding.goes(10.0, 9.6, 2.2, 10.0) and not Riding.goes(9.4, 8.6, 2.2, 10.0) and Riding.goes(8.6, 9.0, 2.2, 10.0), "through a ford, never into the deep, and out of it always")
	check(Riding.CANTER > HeroMotion.WALK and Riding.GALLOP > HeroMotion.SPRINT, "faster than on foot")
	var s := QuestState.new(QuestBook.QUESTS)
	var d := Dialogue.new(QuestBook.DIALOGUES["brannock"], s)
	check(QuestBook.DIALOGUES.brannock.nodes.horse.options[0].cond.minGold == Riding.PRICE, "his price stands")
	s.gold = Riding.PRICE
	s.apply(QuestBook.DIALOGUES.brannock.nodes.horse.options[0].effects)
	check(s.gold == 0 and s.flags.has("own_horse"), "paid for, and the hero's")
	check(d != null, "Brannock will talk of it")
	check(ClothUnder.off_limb(Vector3(0, 1.1, 0), Vector3(0, 1.1, 0.4), Vector3(0, 1.1, -0.4), 0.27, 0.27, Vector3.UP, 0.6) > 0.26, "a rider's cloak lies out over the horse's back")
	check(ClothUnder.off_limb(Vector3(0.5, 1.1, 0), Vector3(0, 1.1, 0.4), Vector3(0, 1.1, -0.4), 0.27, 0.27, Vector3.UP, 0.6) == 0.0, "and hangs where there is none")
	var horse := Pony.new()
	var rider := Person.new()
	horse._ready()
	var hs: Skeleton3D = horse._model.find_children("*", "Skeleton3D", true, false)[0]
	for part: Array in Outfit.HORSE:
		check(hs.find_bone(part[0]) >= 0, "the horse has its %s" % part[0])
	var tail := hs.find_children("*", "TailCarriage", true, false)
	check(tail.size() == 1, "its tail is carried low")
	if tail.size() == 1:
		tail[0]._dock = hs.find_bone("tail_01")
		tail[0]._hang = hs.find_bone("tail2")
		var next := hs.find_bone("tail1")
		var dock := hs.find_bone("tail_01")
		var at_next := func() -> float: return (hs.get_bone_global_rest(hs.get_bone_parent(dock)) * hs.get_bone_pose(dock) * hs.get_bone_rest(next)).origin.y
		var high: float = at_next.call()
		tail[0].settle(hs)
		check(at_next.call() < high - 0.04, "the dock let down (%.2f from %.2f)" % [at_next.call(), high])
	var reins := Reins.new()
	reins.horse = horse
	reins.rider = rider
	check(rider.astride == horse, "in the saddle")
	reins.rider = null
	check(rider.astride == null, "and out of it")
	for n: Node in [reins, rider, horse]:
		n.free()
	for i in 12:      # whistled for, wherever it stops, E mounts it: the view need not be turned to it first
		var off := Riding.WAITS + Vector2.from_angle(TAU * i / 12.0) * Riding.NEAR
		check(UsePick.pick(Vector3(0, 1.6, 0), Vector3(0, -0.2, -1).normalized(), [{"pos": Vector3(off.x, 1.3, -off.y), "verb": "Mount", "reach": Riding.REACH, "cone": Riding.CONE}]) == 0, "E mounts it where it stops")
	for clip: String in ["idle", "walk", "canter", "run"]:
		var seen := false
		for k in 120:
			seen = seen or Riding.gait(k * 0.1, Riding.SIZE)[0] == clip
		check(seen, "it goes at a %s" % clip)

## A new player is told a key when it would help, one at a time, and not again once it is known.
func test_hints_come_when_they_help() -> void:
	var h := Hints.new()
	check(h.step(0.25, {"free": true}).begins_with("W, A, S"), "first how to walk")
	check(h.step(0.25, {"free": true, "did_walk": true}) == "", "walking, it goes")
	check(h.step(0.25, {"free": true, "walked": true, "errand": true}) == "", "a rest between two")
	check(h.step(Hints.REST, {"free": true, "walked": true, "errand": true}).begins_with("J "), "then the journal")
	check(h.step(0.25, {"fighting": true, "sheathed": true}).begins_with("R "), "a fight does not wait for it")
	check(h.step(0.25, {"fighting": true, "drawn": true, "did_draw": true}) == "" , "sword out")
	var kept := Hints.new()
	kept.from_data(JSON.parse_string(JSON.stringify(h.to_data())))
	check(kept.learnt.has("walk") and kept.learnt.has("draw"), "what is learnt is kept")
	for i in 400:
		kept.step(1.0, {"free": true, "hurt": true, "food": true})
	check(kept.times.eat == Hints.TIMES and kept.step(1.0, {"free": true, "hurt": true, "food": true}) == "", "and nobody is nagged")
	var given := {}
	for part: Array in Hints.KEYS:
		for k: Array in part[1]:
			check(not given.has(k[0]), "%s does one thing" % k[0])
			given[k[0]] = true
	for one: Array in Hints.ALL:
		check(one[1].length() < 110, "%s: a line, not a page" % one[0])

## From the saddle one strikes to either side, harder at a gallop, and a horse at speed knocks men down.
func test_fighting_from_the_saddle() -> void:
	var on := Vector2(0, -1)
	check(Riding.strikes(Vector2.ZERO, on, Vector2(1.8, -0.4)) and Riding.strikes(Vector2.ZERO, on, Vector2(-1.8, 0.6)), "to the right hand and the left")
	check(not Riding.strikes(Vector2.ZERO, on, Vector2(0.1, 1.9)) and not Riding.strikes(Vector2.ZERO, on, Vector2(0, -3.0)), "not over the tail, nor out of reach")
	check(Riding.weight(0.0) == 1.0 and Riding.weight(Riding.GALLOP) > 1.8, "a blow at the gallop is heavier")
	check(Riding.tramples(Vector2.ZERO, on, Vector2(0.3, -1.4), Riding.GALLOP) and not Riding.tramples(Vector2.ZERO, on, Vector2(0.3, -1.4), Riding.WALK) and not Riding.tramples(Vector2.ZERO, on, Vector2(1.7, 0.0), Riding.GALLOP), "ridden down at speed, in its way")
	var foe := Fighter.new()
	var r := foe.receive(Fighter.Blow.POWER, Riding.TRAMPLES / Fighter.DAMAGE[Fighter.Blow.POWER])
	check(is_equal_approx(r.damage, Riding.TRAMPLES) and foe.act == Fighter.Act.STAGGER, "and off his feet")
	# The legs keep their seat through a blow.
	var horse := Pony.new()
	var rider := Person.new()
	var sk := Skeleton3D.new()
	for part: String in SeatedLegs.PARTS:
		sk.add_bone(part)
	sk.add_bone("RightArm")
	rider.astride = horse
	var legs := SeatedLegs.new()
	legs.rider = rider
	var knee := sk.find_bone("LeftLeg")
	var bent := Quaternion(Vector3.RIGHT, 1.1)
	sk.set_bone_pose_rotation(knee, bent)
	legs.settle(sk)
	rider.action = "attack_quick"
	sk.set_bone_pose_rotation(knee, Quaternion())
	sk.set_bone_pose_rotation(sk.find_bone("RightArm"), Quaternion(Vector3.UP, 0.7))
	legs.settle(sk)
	check(sk.get_bone_pose_rotation(knee).is_equal_approx(bent), "the knee stays bent round the horse")
	check(sk.get_bone_pose_rotation(sk.find_bone("RightArm")).is_equal_approx(Quaternion(Vector3.UP, 0.7)), "while the arm strikes")
	for n: Node in [legs, sk, rider, horse]:
		n.free()

## Nobody is walked or ridden through: they step aside, and one who sits is gone round.
func test_people_make_room() -> void:
	for mounted: bool in [false, true]:
		var room := Crowd.HORSE_ROOM if mounted else Crowd.ROOM
		for x: float in [-0.4, 0.0, 0.3]:
			var at := Vector2(x, -4.0)
			var off := Crowd.aside(at, Vector2.ZERO, Vector2(0, -4.0), mounted)
			check(absf((at + off).x) >= room - 0.01, "out of the way of what comes (%s, %.1f)" % [mounted, x])
			check(x == 0.0 or signf(off.x) == signf(x), "to the nearer side")
	check(Crowd.aside(Vector2(0, -4), Vector2.ZERO, Vector2.ZERO, true) == Vector2.ZERO, "no one leaps from a horse that stands")
	check(Crowd.aside(Vector2(0, 3), Vector2.ZERO, Vector2(0, -4), true) == Vector2.ZERO, "nor from one going away")
	check(Crowd.aside(Vector2(0, -30), Vector2.ZERO, Vector2(0, -6), true) == Vector2.ZERO, "nor far down the street")
	var h := Vector2(0, 0)
	for i in 100:      # straight at one who sits a little to the left
		h = Crowd.clear_of(h + Vector2(0, -0.05), [Vector2(-0.1, -2.5)], false)
		check(h.distance_to(Vector2(-0.1, -2.5)) >= Crowd.TOUCH - 0.001, "never into them")
	check(h.y < -3.5, "and past them (%.2f)" % h.y)

## Deep water (Marcus, 25 Dec: "add swimming"): the hero swims it and can always get out on both banks;
## foes and wolves turn back at the edge; the great rivers can be crossed on one breath, and to swim on
## with none left is to drown, but to lie still never is.
func test_deep_water_is_swum() -> void:
	var hm := heights()
	var land := func(p: Vector2) -> float: return hm.height(p.x, p.y)
	var crossed := 0
	for z: float in [-900.0, 640.0]:
		for x: Callable in [WorldLayout.brandywine_x, WorldLayout.river_x]:
			var at := Vector2(x.call(z) - 60.0, z)
			var most := 0.0
			for i in 400:
				at += Waters.wade(at, Vector2(0.3, 0.0), hm)
				most = maxf(most, Waters.depth(at, land.call(at)))
			check(most <= Waters.WADE + 0.01, "no foe goes in over the chest (%.2f m)" % most)
			crossed += 1 if at.x > x.call(z) + 20.0 else 0
	check(crossed == 0, "no foe crosses the great rivers but by bridge")
	var mid := Vector2(WorldLayout.brandywine_x(640.0), 640.0)
	check(Waters.depth(mid, land.call(mid)) > Waters.FLOATS, "the Brandywine is over one's head")
	var out := mid
	for i in 400:
		out += Waters.wade(out, Vector2(0.3, 0.0), hm)
	check(out.x > mid.x + 20.0, "and a foe who is in it can get out")
	check(Waters.level_at(WorldLayout.TOWN_CENTRE) == -INF, "no water in Bree's streets")
	var ford := WorldLayout.ford()
	check(Waters.depth(ford, land.call(ford)) < Waters.WADE, "the Ford can be waded: %.2f m" % Waters.depth(ford, land.call(ford)))
	var dry := Waters.ashore(mid, hm)
	check(Waters.depth(dry, land.call(dry)) == 0.0 and dry.distance_to(mid) < 40.0 and Waters.ashore(WorldLayout.TOWN_CENTRE, hm) == WorldLayout.TOWN_CENTRE, "whoever wakes or arrives in a river's place does so on its bank")
	# In and out: over one's head one floats, and one's feet find the bottom again, with no flicker between.
	check(not Waters.floats(false, 1.4, 1.4) and Waters.floats(false, 1.5, 1.4) and Waters.floats(true, 1.4, 1.35) and not Waters.floats(true, 1.3, 1.3), "afloat over the neck, afoot at the chest")
	check(not Waters.floats(false, 3.0, -2.0), "nobody on a bridge or a boat is afloat")
	# A bank to walk out on, within sixty metres either way, all along each river and on both its sides.
	for river: Array in [[WorldLayout.brandywine_x, WorldLayout.BRANDYWINE_WIDTH, "the Brandywine"], [WorldLayout.river_x, WorldLayout.RIVER_WIDTH, "the Hoarwell"], [WorldLayout.loudwater_x, WorldLayout.LOUDWATER_WIDTH, "the Loudwater"]]:
		var walls: Array = []
		var deep := 0
		var z := WorldLayout.MIN.y + 150.0
		while z < WorldLayout.MAX.y - 150.0:
			var m := Vector2(river[0].call(z), z)
			if Waters.depth(m, land.call(m)) > Waters.FLOATS:
				deep += 1
				for side: float in [-1.0, 1.0]:
					var way := false
					for off: float in [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0]:
						way = way or _bank_climbs(Vector2(river[0].call(z + off), z + off), side, float(river[1]), hm)
					if not way:
						walls.append([int(z), side])
			z += 40.0
		check(walls.is_empty(), "%s: out on either bank everywhere (%d deep places) %s" % [river[2], deep, walls.slice(0, 8)])
	# The cost of it.
	for w: Array in [[WorldLayout.BRANDYWINE_WIDTH, "the Brandywine"], [WorldLayout.RIVER_WIDTH, "the Hoarwell"]]:
		check(float(w[0]) / Waters.SWIM * Waters.TIRES < Fighter.BREATH_MAX * 0.8, "%s is crossed on one breath" % w[1])
	check(Waters.toll(Waters.SWIM_HARD, 50.0).breath < Waters.toll(Waters.SWIM, 50.0).breath and Waters.toll(0.0, 0.0).breath > 0.0, "to swim hard tires, to lie still rests")
	check(float(Waters.toll(1.0, 0.0).health) > 0.0 and float(Waters.toll(0.0, 0.0).health) == 0.0 and float(Waters.toll(1.0, 10.0).health) == 0.0, "one drowns only by swimming on with no breath")
	check(Waters.pace(Vector2.ZERO, true) == 0.0 and Waters.pace(Vector2(0, -1), true) > Waters.pace(Vector2(0, -1), false) and Waters.pace(Vector2(0, 1), true) < Waters.SWIM, "hard only forward")
	# The other way past the Chief's gate.
	var st := QuestState.new(QuestBook.QUESTS)
	st.apply([{"quest": "bridge_gate", "stage": "gate"}])
	st.fire(QuestBook.TRIGGERS, "swam", "brandywine")
	check(st.check({"quest": "bridge_gate", "outcome": "swam"}) and st.echoes.size() == 1, "past the Bridge gate by swimming")

## Whether one can walk out of a river on this side here: no step of the bank steeper than a hero climbs.
func _bank_climbs(mid: Vector2, side: float, wide: float, hm: HeightMap) -> bool:
	var was := hm.height(mid.x, mid.y)
	var top := Waters.level_at(mid)
	for i in int(wide * 1.2):
		var x := mid.x + side * (i + 1) * 0.5
		var y := hm.height(x, mid.y)
		if y > top - Waters.STANDS and (y - was) / 0.5 > tan(deg_to_rad(44.0)):
			return false
		if y > top + 0.3:
			return true
		was = y
	return false


## Every piece of gear and every thing one can carry has all that the bag, the shop and the body need of it.
func test_gear_is_sound() -> void:
	for id: String in Gear.ALL:
		var g: Dictionary = Gear.ALL[id]
		check(g.slot in Gear.SLOTS and Gear.SLOT_NAMES.has(g.slot), "%s is worn somewhere" % id)
		check(int(g.price) > 0 and float(g.weight) >= 0.0 and String(g.says) != "", "%s has a worth and a word" % id)
		check(Gear.does(id) != "", "%s says what it does" % id)
		if g.slot in ["blade", "bow", "shield", "head", "body", "hands"]:
			check(String(g.shape) != "", "%s looks like something" % id)
		if g.slot == "body":
			check(GearLook.STUFFS.has(g.shape), "%s is of a stuff there is" % id)
	# Whatever any quest, calling, trader, hunt or spoil gives is a thing the bag knows.
	var all := {}
	_gather(QuestBook.DIALOGUES, "give", all)
	_gather(QuestBook.TRIGGERS, "give", all)
	for c: String in Skills.CALLINGS:
		for id: String in Skills.CALLINGS[c].gear:
			all[id] = c
	for shop: String in Traders.SHOPS:
		for id: String in Traders.SHOPS[shop].stock + Traders.SHOPS[shop].under:
			all[id] = shop
			check(Gear.price(id) > 0, "%s: %s has a price" % [shop, id])
	for k: String in Quarry.KINDS:
		for id: String in Quarry.KINDS[k].gives:
			all[id] = k
	for m: String in Quarry.MEALS:
		all[m] = "a meal"
	for m: Array in Spoils.MEN:
		all[m[0]] = "spoils"
	for id: String in all:
		check(Gear.is_gear(id) or Gear.GOODS.has(id), "the bag knows %s (from %s)" % [id, all[id]])
	check(all.size() > 40, "%d things looked at" % all.size())
	# Armour helps, each piece less than the one before, and never too much.
	check(Gear.armour_share(0.0) == 0.0 and Gear.armour_share(20.0) < Gear.armour_share(40.0) and Gear.armour_share(9999.0) == Gear.ARMOUR_MOST, "armour turns more, but not all")
	var items := {}
	var worn := {}
	Gear.outfit_out(items, worn)
	check(worn.has("blade") and worn.has("bow") and not Gear.take_off("blade", worn), "nobody goes without a blade")
	check(not Gear.put_on("mail_shirt", items, worn), "what one does not own cannot be worn")
	items["mail_shirt"] = 1
	check(Gear.put_on("mail_shirt", items, worn) and Gear.is_heavy(worn), "mail is heavy")
	items.erase("mail_shirt")
	Gear.settle(items, worn)
	check(not worn.has("body"), "what is gone is not worn")

func _gather(d: Variant, key: String, into: Dictionary) -> void:
	if d is Dictionary:
		for k in d:
			if str(k) == key and d[k] is String:
				into[d[k]] = "the tale"
			else:
				_gather(d[k], key, into)
	elif d is Array:
		for x in d:
			_gather(x, key, into)

## Skills are trained by use, a calling's faster, and every rung says what it brings.
func test_skills_grow_by_use() -> void:
	for id: String in Skills.ORDER:
		check(Skills.ALL[id].rungs.size() == Skills.RUNGS.size() and Skills.ALL[id].by != "", "%s has its rungs" % id)
	check(Skills.ORDER.size() == Skills.ALL.size(), "every skill is on the page")
	var a := Skills.begin()
	var b := Skills.begin("men", "warrior")
	check(b.blades > a.blades, "a warrior begins with a better blade")
	var w := {"blades": 20.0}
	var o := {"blades": 20.0}
	Skills.train(w, "blades", 100.0, "warrior")
	Skills.train(o, "blades", 100.0, "hunter")
	check(w.blades > o.blades and o.blades > 20.0, "a calling's skills train faster")
	var s := {"bow": 24.0}
	var got: Array = []
	var deeds := 0
	while got.is_empty() and deeds < 100:
		got = Skills.train(s, "bow", Skills.LEARN.arrow_hit)
		deeds += 1
	check(got == [25] and Skills.has(s, "bow", 1) and not Skills.has(s, "bow", 2), "the first rung is told once, after %d hits" % deeds)
	var high := {"bow": 99.9}
	Skills.train(high, "bow", 99999.0)
	check(high.bow == Skills.MOST, "and it ends at a hundred")
	check(Skills.foe_health(Skills.begin()) < 1.1, "foes are as they were for one who sets out")
	var st := QuestState.new(QuestBook.QUESTS)
	st.skills = Skills.begin()
	st.skills.lore = 24.9
	st.learn("lore", 60.0)
	check(st.lessons == [["lore", 25]], "a rung reached is told")
	var arts := Arts.new()
	arts.learn(st.skills)
	check("staunch" in arts.slots and not "command" in arts.slots, "and its art comes to the hand")

## A new tale can begin as anyone: with what their calling owns, on them.
func test_a_hero_of_every_people_and_calling() -> void:
	for p: String in Skills.PEOPLES:
		for c: String in Skills.CALLINGS:
			var s := QuestState.new(QuestBook.QUESTS)
			s.set_out(p, c)
			check(s.people == p and s.calling == c and s.worn.has("blade") and s.worn.has("bow"), "a %s of the %s sets out armed" % [c, p])
			for id: String in Skills.CALLINGS[c].gear:
				check(int(s.items.get(id, 0)) > 0, "a %s carries %s" % [c, id])
			var w := Prowess.new(s.people, s.calling, s.skills, s.worn)
			check(w.health_max() >= 80.0 and w.weapon_damage() > 8.0 and w.reach() > 0.9 and w.quiet() > 0.2, "a %s of the %s can hold their own" % [c, p])
			for id: String in s.skills:
				check(s.skills[id] < Skills.RUNGS[1], "a %s of the %s has everything to learn (%s)" % [c, p, id])

## What is worn, known and born with is felt in the fight, by one sum for all.
func test_what_is_worn_is_what_one_is_worth() -> void:
	var plain := Prowess.new("men", "wanderer", Skills.begin(), {"blade": "arming_sword", "bow": "plain_bow"})
	var clad := Prowess.new("men", "wanderer", Skills.begin(), {"blade": "broad_sword", "bow": "war_bow", "shield": "round_shield", "body": "mail_shirt", "head": "iron_cap"})
	check(clad.weapon_damage() > plain.weapon_damage() and clad.pace() < plain.pace(), "a broad sword hits harder and slower")
	check(clad.armour_share() > 0.25 and plain.armour_share() == 0.0, "mail turns a good share of a blow")
	check(clad.guard_cost() < plain.guard_cost() and clad.burdened() and clad.quiet() > plain.quiet(), "a shield eases a guard; mail is heard")
	check(not Prowess.new("dwarves", "smith", Skills.begin("dwarves"), {"body": "mail_shirt"}).burdened(), "mail does not weigh on a Dwarf")
	check(Prowess.new("hobbits").quiet() < plain.quiet() and Prowess.new("hobbits").size() < 0.7, "a hobbit is small and quiet")
	var a := Fighter.new()
	var b := Fighter.new()
	plain.lay_on(a)
	clad.lay_on(b)
	a.receive(Fighter.Blow.QUICK, 20.0)
	b.receive(Fighter.Blow.QUICK, 20.0)
	check(a.health < b.health and b.health < b.health_max, "the same blow hurts one in mail less, but it hurts")
	var master := {}
	for id: String in Skills.ORDER:
		master[id] = 100.0
	var m := Prowess.new("men", "warrior", master, clad.worn)
	check(m.weapon_damage() > clad.weapon_damage() * 1.2 and m.breath_max() > clad.breath_max() and m.armour_share() <= Gear.ARMOUR_MOST and m.quiet() < clad.quiet(), "a master is better at all of it, within bounds")

## A save from before there were skills and gear is taken up as a Man who has wandered, with all they had.
func test_old_saves_know_their_hero() -> void:
	var old := {"version": 1, "clock": {}, "hero": {}, "story": {"quests": {}, "flags": {}, "items": {"venison": 2, "ranger_knife": 1}, "gold": 31, "time": 270.0, "echoes": [], "talks": []}}
	var now := SaveGame.up_to_date(old)
	check(int(now.version) == SaveGame.VERSION, "an old save is brought up to date")
	var s := QuestState.new(QuestBook.QUESTS)
	SaveGame.put_story(s, now.story)
	check(s.gold == 31 and int(s.items.venison) == 2 and s.people == "men", "with all that was in the bag")
	check(s.worn.has("blade") and s.worn.has("bow") and s.skills.size() == Skills.ORDER.size(), "and a blade, a bow and skills")
	s.set_out("dwarves", "smith")
	s.skills.guard = 41.5
	s.items["dwarf_mail"] = 1
	Gear.put_on("dwarf_mail", s.items, s.worn)
	var t := QuestState.new(QuestBook.QUESTS)
	SaveGame.put_story(t, JSON.parse_string(JSON.stringify(SaveGame.story_data(s))))
	check(t.people == "dwarves" and t.calling == "smith" and is_equal_approx(t.skills.guard, 41.5) and t.worn == s.worn and t.items == s.items, "people, calling, skills and gear come back")

## Buying and selling: never a way to make money out of nothing, and talking well pays.
func test_traders_deal_fairly() -> void:
	var new := Skills.begin()
	var master := new.duplicate()
	master.speech = 100.0
	master.wildcraft = 100.0
	for shop: String in Traders.SHOPS:
		check(Traders.stock(shop, master).size() > Traders.stock(shop, new).size(), "%s keeps something under the board" % shop)
		for k: String in Traders.SHOPS[shop].buys:
			check(k in ["gear", "trade", "food", "use"], "%s buys %s" % [shop, k])
	for id: String in Gear.ALL.keys() + Gear.GOODS.keys():
		if Gear.price(id) <= 0:
			continue
		for s: Dictionary in [new, master]:
			check(Traders.given(id, s) < Traders.asked(id, s), "%s is not bought dearer than it is sold" % id)
		check(Traders.asked(id, master) <= Traders.asked(id, new) and Traders.given(id, master) >= Traders.given(id, new), "%s: Speech does no harm" % id)
	var st := QuestState.new(QuestBook.QUESTS)
	st.set_out("men", "wanderer")
	st.gold = 20
	check(Traders.buy(st, "bree_smith", "iron_cap") == "" and st.gold < 20 and int(st.items.iron_cap) == 1, "an iron cap is bought")
	check(Traders.buy(st, "bree_smith", "broad_sword") != "" and Traders.buy(st, "bree_smith", "elf_blade") != "", "not without pennies, nor what is not there")
	st.items.erase("cudgel")
	st.worn.blade = "arming_sword"
	check(Traders.sell(st, "bree_smith", "arming_sword") != "", "nobody sells their last blade")
	st.items["strongbox"] = 1
	check(Traders.sell(st, "bree_market", "strongbox") != "", "nor what belongs to a tale")
	check(TalkBook.for_person(0, "man", false, "smith", "bree").shop == "bree_smith" and TalkBook.for_person(0, "man", false, "washer", "bree").shop == "", "a smith sells, a washer does not")
	var t := Talk.new(TalkBook.for_person(0, "man", false, "seller", "archet"))
	check(t.choices()[-1].id == Talk.GOODBYE and t.choices()[-2].id == Talk.TRADE, "the wares come just before goodbye")
	t.choose(Talk.TRADE)
	check(t.trades and t.ended, "and end the talk")
	# Every trade in the quest book is with a shop there is.
	var shops := {}
	_gather(QuestBook.DIALOGUES, "trade", shops)
	for shop: String in shops:
		check(Traders.SHOPS.has(shop), "there is a shop %s" % shop)
	check(shops.size() >= 5, "%d of the tale's people trade" % shops.size())

## What a talk asks of a skill is shown, and cannot be taken with less.
## Those who walk with the hero (core/fellows.gd, core/fellows_book.gd, world/follower.gd).
func test_friends_walk_along() -> void:
	var s := QuestState.new(QuestBook.QUESTS)
	check(Fellows.with_hero(s).is_empty() and Fellows.boons(s).is_empty(), "one sets out alone")
	for id: String in Fellows.ORDER:
		var d: Dictionary = Fellows.ALL[id]
		check(QuestBook.QUESTS.has(d.quest), "%s has an errand of their own" % id)
		check(Fellows.BOONS.has(d.boon), "%s's company is worth something" % id)
		check(QuestBook.DIALOGUES.has(FellowsBook.talk_of(id)), "%s can be talked to" % id)
		for slot: String in d.worn:
			check(Gear.is_gear(d.worn[slot]) and Gear.ALL[d.worn[slot]].slot == slot, "%s wears what there is" % id)
		check(d.worn.has("blade") and d.worn.has("bow"), "%s has a blade and a bow" % id)
	check(Fellows.ORDER.size() == Fellows.ALL.size(), "each has a place in the line")
	s.apply([{"fellow": "hannar", "do": "join"}, {"fellow": "sorrel", "do": "join"}, {"fellow": "nat", "do": "join"}])
	check(Fellows.with_hero(s) == ["sorrel", "hannar"], "two walk along, and no more: %s" % [Fellows.with_hero(s)])
	check(s.check({"fellow": "nat", "is": "home"}), "the third waits at home until there is room")
	check(not s.check({"room": true}), "there is no room")
	var p := Prowess.new(s.people, s.calling, s.skills, s.worn)
	var alone := [p.guard_cost(), p.quiet()]
	p.friends = Fellows.boons(s)
	check(p.guard_cost() < alone[0] and p.quiet() < alone[1], "their company helps")
	s.apply([{"fellow": "hannar", "do": "bond"}])
	var before := p.guard_cost()
	p.friends = Fellows.boons(s)
	check(p.guard_cost() < before, "and more once their errand is done")
	s.apply([{"fellow": "sorrel", "do": "leave"}, {"fellow": "nat", "do": "join"}])
	check(Fellows.with_hero(s) == ["nat", "hannar"], "one goes home and another comes")
	# Gear passes from hand to hand, and none is made or lost.
	s.set_out("men", "warrior")
	s.items["mail_shirt"] = 1
	var count := func() -> int:
		var n := 0
		for id: String in s.items:
			n += int(s.items[id]) if Gear.is_gear(id) else 0
		for id: String in s.fellows:
			n += s.fellows[id].worn.size()
		return n
	var had: int = count.call()
	check(Fellows.give(s, "hannar", "mail_shirt") and s.fellows.hannar.worn.body == "mail_shirt" and int(s.items.get("leather_coat", 0)) >= 1, "Hannar puts the mail on and gives his coat back")
	check(not Fellows.give(s, "hannar", s.worn.blade) or int(s.items.get(s.worn.blade, 0)) > 0, "nobody is given what the hero is wearing")
	check(not Fellows.take_back(s, "hannar", "blade"), "a friend is not left without a blade")
	check(Fellows.take_back(s, "hannar", "body") and int(s.items.mail_shirt) == 1, "and gives a coat back when asked")
	check(count.call() == had, "no piece is made or lost: %d, %d" % [had, count.call()])
	# In the save.
	var back := QuestState.new(QuestBook.QUESTS)
	SaveGame.put_story(back, JSON.parse_string(JSON.stringify(SaveGame.story_data(s))))
	check(Fellows.with_hero(back) == Fellows.with_hero(s) and back.fellows.hannar.worn == s.fellows.hannar.worn and int(back.fellows.hannar.bond) == 1, "they are there when the tale is taken up again")
	SaveGame.put_story(back, {"fellows": {"somebody": {"with": true}, "nat": {"with": true, "worn": {"blade": "no_such"}}}})
	check(not back.fellows.has("somebody") and back.fellows.nat.worn.blade == "long_knife", "a spoilt save is put right")
	var old := QuestState.new(QuestBook.QUESTS)
	SaveGame.put_story(old, {"quests": {"archet_wolves": {"stage": "talk", "done": true, "outcome": "road"}}})
	check(Fellows.check(old, "nat", "home"), "Nat, who took the road in an older save, can be found")

func test_friends_talk_and_have_errands() -> void:
	var hm := HeightMap.new()
	hm.load_baked()
	for q: String in FellowsBook.QUESTS:
		var d: Dictionary = FellowsBook.QUESTS[q]
		for stage: String in d.stages:
			var t: Array = QuestBook.TASKS[q].get(stage, [])
			check(t.size() == 2 and t[0] != "", "%s, %s: the compass has a word for it" % [q, stage])
			if t.size() == 2 and t[1] not in ["", "verse"]:
				check(FellowsBook.spot(t[1], hm) != Vector2.INF, "%s, %s: there is such a place as %s" % [q, stage, t[1]])
		for o: String in d.outcomes:
			check(d.echoes.has(o), "%s, %s: it is heard of later" % [q, o])
	for id: String in Fellows.ORDER:
		var at := FellowsBook.spot(Fellows.ALL[id].home, hm)
		check(at != Vector2.INF and Waters.depth(at, hm.height(at.x, at.y)) <= 0.0, "%s lives on dry land" % id)
	for c: Array in FellowsBook.CLUES:
		check(FellowsBook.spot(c[4], hm) != Vector2.INF, "%s lies somewhere" % c[0])
		check(QuestBook.TRIGGERS.any(func(t: Dictionary) -> bool: return t.key == c[0]), "%s leads on" % c[0])
	# Every errand can be begun, played to each of its ends, and ends with a friend.
	var play := func(who: String, says: Array, s: QuestState) -> void:
		var d := Dialogue.new(QuestBook.DIALOGUES[who], s)
		for line: String in says:
			var found := false
			for o: Dictionary in d.options():
				if not o.get("locked", false) and String(o.text).contains(line):
					d.choose(o.index)
					found = true
					break
			check(found, "%s: one can say \"%s\" (at %s: %s)" % [who, line, d.node_id, d.options().map(func(o): return o.text)])
	var fire := func(s: QuestState, on: String, keys: Array) -> void:
		for k: String in keys:
			s.fire(QuestBook.TRIGGERS, on, k)
	for o: String in FellowsBook.QUESTS.missing_things.outcomes:
		var s := QuestState.new(QuestBook.QUESTS)
		play.call("sorrel", ["Who do you think", "I will look about"], s)
		fire.call(s, "pickup", ["things_hedge"])
		s.gold = 9
		play.call("farm_buyer", ["Pay 8"], s)
		check(s.gold == 1 and s.flags.has("farm_buyers_left"), "the buyers are bought out")
		fire.call(s, "pickup", ["things_heap"])
		play.call("sorrel", ["Tell Staddle" if o == "truth" else "Set the things"], s)
		check(s.quests.missing_things.outcome == o, "Things Gone Missing ends: %s" % o)
		play.call("sorrel", ["Then walk with me"], s)
		check(Fellows.check(s, "sorrel", "with") and Fellows.check(s, "sorrel", "bonded"), "and Sorrel comes along")
		play.call("sorrel", ["Wait for me here"], s)
		check(Fellows.check(s, "sorrel", "waiting"), "she waits when asked")
		play.call("sorrel", ["Come along", ], s)
		play.call("sorrel", ["Go home for now"], s)
		check(Dialogue.new(QuestBook.DIALOGUES.sorrel, s).node_id == "home", "and goes home, and is to be found there")
	for o: String in FellowsBook.QUESTS.brothers_hammer.outcomes:
		var s := QuestState.new(QuestBook.QUESTS)
		play.call("hannar", ["What happened to your knee", "What needs doing", "I will look"], s)
		fire.call(s, "pickup", ["hammer_post"])
		play.call("hannar", ["Then walk with me"], s)
		if o == "sent":
			s.skills.speech = 50.0
			play.call("tower_man", ["Dwarf's hammer", "their father's"], s)
		else:
			fire.call(s, "struck", ["tower_men"])
			fire.call(s, "cleared", ["tower_men"])
		check(int(s.items.get("brother_hammer", 0)) == 1, "the hammer is won")
		play.call("hannar", ["Send it after him" if o == "sent" else "Keep it until"], s)
		check(s.quests.brothers_hammer.outcome == o and not s.items.has("brother_hammer") and Fellows.check(s, "hannar", "bonded"), "My Brother's Hammer ends: %s" % o)
	var w := QuestState.new(QuestBook.QUESTS)
	play.call("saerwen", ["You look tired", "What are you watching", "I will stand the watch"], w)
	fire.call(w, "enter", ["steading_night"])
	fire.call(w, "cleared", ["steading_wolves"])
	play.call("saerwen", ["It suits you"], w)
	play.call("saerwen", ["Then walk with me"], w)
	check(Fellows.check(w, "saerwen", "with"), "Saerwen comes along")
	for o: String in FellowsBook.QUESTS.old_verses.outcomes:
		var s := QuestState.new(QuestBook.QUESTS)
		s.skills.lore = 25.0
		play.call("thavrel", ["I like them well", "Then let us find it"], s)
		var order := ["verse_1", "verse_2", "verse_3"]
		order.shuffle()
		check(FellowsBook.next_verse(s.flags, Vector2.ZERO, hm) != Vector2.INF, "there is a verse to look for")
		fire.call(s, "pickup", order)
		check(s.quests.old_verses.stage == "choose", "all three verses, in any order")
		play.call("thavrel", [{"written": "Write it down", "mended": "stand here a while", "left": "Leave it"}[o]], s)
		check(s.quests.old_verses.outcome == o, "Verses on Old Stones ends: %s" % o)
	for o: String in FellowsBook.QUESTS.grey_cloak.outcomes:
		var s := QuestState.new(QuestBook.QUESTS)
		s.apply([{"quest": "archet_wolves", "stage": "talk"}])
		play.call("nat", ["The road", "Come with me"], s)
		check(Fellows.check(s, "nat", "with"), "Nat takes the road")
		s.apply([{"fellow": "saerwen", "do": "bond"}])
		play.call("nat_road", ["grey cloak", "Let us look"], s)
		fire.call(s, "pickup", ["cloak_ridge", "cloak_tower"])
		play.call("nat_road", [{"mark": "Cut your mark", "own": "hunter of its own", "told": "Her name is"}[o]], s)
		check(s.quests.grey_cloak.outcome == o and Fellows.check(s, "nat", "bonded"), "The Grey Cloak ends: %s" % o)
	var all := FellowsBook.what_became(w)
	check(all.size() == 1 and String(all[0]).contains("Saerwen"), "the end of the tale tells of those one knew")

func test_under_the_keep() -> void:
	var g := DeepFloor.new(Vector2(6065, 375))
	var at := func(p: Vector2) -> Vector2: return p + g.middle
	# One can walk from the stair to every wheel, writing, fire and find, but not past the gate until the cistern is dry.
	var walks := func(a: Vector2, b: Vector2) -> bool:
		var p: Vector2 = at.call(a)
		var to: Vector2 = at.call(b)
		for i in 900:
			if p.distance_to(to) < 1.3:
				return true
			var n := g.way(p, to)
			var step := g.within(p, (n - p).limit_length(0.5))
			if step.length() < 0.001:
				return false
			p += step
		return false
	for w: Dictionary in DeepPlan.WHEELS:
		check(walks.call(DeepPlan.ARRIVE, w.at + Vector2(-signf(w.at.x), 0)), "one can walk to %s" % w.label)
	check(walks.call(DeepPlan.ARRIVE, DeepPlan.WRITING + Vector2(-1, 0)), "and to the writing that tells the order")
	check(not walks.call(DeepPlan.ARRIVE, DeepPlan.SHAFT), "but not to the hall while the gate is down")
	check(not g.stands(at.call(Vector2(0, -52))), "nor on the water")
	var y0 := g.height(6065, 375 - 1.6)
	g.drained = true
	check(walks.call(DeepPlan.ARRIVE, DeepPlan.SHAFT) and walks.call(DeepPlan.ARRIVE, DeepPlan.BACK_STAIR), "with the cistern dry the way is open to the bottom, and out behind")
	for f: Array in DeepPlan.FINDS:
		check(walks.call(DeepPlan.ARRIVE, f[2]), "one can come to %s" % f[1])
		for e: Dictionary in f[3]:
			check(e.has("gold") or Gear.ALL.has(e.give) or Gear.GOODS.has(e.give), "what lies there has a name")
	for h: Array in DeepPlan.HOLDERS:
		check(FoeKinds.ALL.has(h[0]) and g.stands(at.call(h[1]), 0.4), "%s stands on the floor in the %s" % [h[0], h[2]])
		check(DeepPlan.area_at(h[1]) == h[2], "and in the room they hold")
	check(g.height(6065, 375 - 86.0) < y0 - 9.0, "it goes down")
	check(not g.sees(at.call(Vector2(0, -20)), at.call(Vector2(-20, -24))) and g.sees(at.call(Vector2(0, -13)), at.call(Vector2(0, -22))), "nobody sees through a wall")
	check(g.within(at.call(Vector2(-8.5, -14)), Vector2(-0.5, 0.0)) == Vector2.ZERO, "nor walks through one")
	# Steps are ramps no steeper than a stair, and rooms meet at one height.
	for i in DeepPlan.AREAS.size():
		var a: Array = DeepPlan.AREAS[i]
		check(absf(float(a[5]) - float(a[6])) / (float(a[4]) - float(a[2])) < 0.55, "%s is no steeper than a stair" % a[0])
	# The wheels.
	var done: Array = []
	for w: String in DeepPlan.ORDER:
		done = DeepPlan.turn(done, w)
	check(done == DeepPlan.ORDER, "snow, rain, river")
	check(DeepPlan.turn(["snow"], "river") == [] and DeepPlan.turn(["snow", "rain"], "snow") == ["snow"], "a wrong wheel lets them all run back")
	for w: String in DeepPlan.ORDER:
		check(DeepPlan.RHYME.to_lower().find(w) >= 0, "the writing names %s" % w)
	check(DeepPlan.RHYME.to_lower().find("snow") < DeepPlan.RHYME.to_lower().find("rain ") and DeepPlan.RHYME.to_lower().find("rain ") < DeepPlan.RHYME.to_lower().find("river"), "in their order")
	check(DeepPlan.sun_in_hall(true, true, DeepPlan.SHAFT) and not DeepPlan.sun_in_hall(true, false, DeepPlan.SHAFT) and not DeepPlan.sun_in_hall(false, true, DeepPlan.SHAFT), "the sun comes in by day, with the shutter open")
	# The tale, down both ways.
	for sunned: bool in [true, false]:
		var st := QuestState.new(QuestBook.QUESTS)
		for e: Array in [["enter", "deep_stair"], ["enter", "deep_cistern"], ["drained", "deep_cistern"], ["sunned" if sunned else "fell", "deep_troll"], ["pickup", "deep_sword"]]:
			st.fire(QuestBook.TRIGGERS, e[0], e[1])
		check(st.check({"quest": DeepBook.ID, "outcome": "sunned" if sunned else "slain"}), "the tale is told: %s" % ("sunned" if sunned else "slain"))

func test_orcs_wargs_and_trolls() -> void:
	# Each kind has moves of its own, a body and a blade.
	var bodies := NightTale.bodies()
	for kind: String in FoeKinds.ALL:
		var k := FoeKinds.of(kind)
		var f := Fighter.new()
		FoeKinds.lay_on(f, kind)
		check(f.health == f.health_max and f.weapon_damage > 0.0, "%s is fit to fight" % kind)
		check(float(k.strike) < float(k.reach), "%s comes near enough to hit" % kind)
		check(k.has("walk") and float(k.run) < 7.0, "%s can be outrun by a sprinting hero" % kind)
		check(kind == "man" or bodies.has(kind) and ResourceLoader.exists(bodies[kind].model), "%s has a body" % kind)
		var blade := WeaponFactory.blade(k.blade)
		check(blade != null and float(blade.get_meta("tip", 0.0)) > 0.3, "%s has a blade with a point" % kind)
		blade.free()
	var troll := Fighter.new()
	FoeKinds.lay_on(troll, "troll")
	check(not troll.receive(Fighter.Blow.POWER, 20.0).get("staggers", false) and troll.act != Fighter.Act.STAGGER, "a troll does not reel from a heavy blow")
	troll.receive(Fighter.Blow.GREAT, 20.0)
	check(troll.act == Fighter.Act.STAGGER, "but a great blow makes him")
	check(float(troll.timing_table[Fighter.Blow.QUICK][0]) > 0.8, "his sweeps can be seen coming")
	# The sun: orcs are weaker in it, a Man is not, and a troll is stone.
	check(FoeKinds.in_sun("orc", true)[0] < 1.0 and FoeKinds.in_sun("orc", false)[0] == 1.0 and FoeKinds.in_sun("man", true)[0] == 1.0, "orcs weaken in the sun")
	check(FoeKinds.of("troll").sun == "stone", "and trolls turn to stone")
	# Bands lose heart: the small ones first, sooner when their chief is down, and Men of the tale never by this rule.
	check(FoeKinds.breaks("orc", 2, 3, false) and not FoeKinds.breaks("orc", 1, 3, false), "orcs run when most are down")
	check(FoeKinds.breaks("orc", 2, 5, true) and not FoeKinds.breaks("man", 2, 3, true), "and sooner without their captain")
	# The haunts: in the empty lands, off the Road, apart, dark hours only, the same on the same night.
	var ids := {}
	for h: Dictionary in NightBands.HAUNTS:
		check(not ids.has(h.id), "%s is one of a kind" % h.id)
		ids[h.id] = true
		check(WildPlaces.is_wild(h.pos, 25.0) and WorldLayout.road_distance(h.pos) > 120.0, "%s is in the wilds, off the Road" % h.id)
		check(float(h.pos.x) > 3600.0 and h.pos.distance_to(StoneTrolls.centre()) > 200.0, "%s is in the east, and not at the stone trolls" % h.id)
		for kind: String in h.kinds:
			check(kind == "warg" or FoeKinds.ALL.has(kind), "%s: %s is a kind" % [h.id, kind])
		var nights := 0
		for n in 200:
			nights += 1 if NightBands.abroad(h, n) else 0
		check(absf(nights / 200.0 - int(h.out) / 10.0) < 0.15, "%s is out on about its share of nights (%d in 200)" % [h.id, nights])
		for n in range(50, 50 + NightBands.QUIET_NIGHTS):
			check(not NightBands.abroad(h, n, 50), "%s stays quiet once cleared" % h.id)
	check(NightBands.is_dark(23.0) and NightBands.is_dark(3.0) and not NightBands.is_dark(12.0), "only by night")
	check(NightBands.night_of(280.9) == NightBands.night_of(281.1) and NightBands.night_of(281.1) != NightBands.night_of(281.9), "one night is one night, past midnight too")
	# What they leave.
	for kind: String in ["warg", "orc", "orc_captain", "troll"]:
		for i in 12:
			var got := Spoils.of(kind, "x%d" % i)
			check(got == Spoils.of(kind, "x%d" % i), "the same foe leaves the same")
			for id: String in got.items:
				check(Gear.GOODS.has(id) or Gear.ALL.has(id), "%s leaves %s, which has a name" % [kind, id])

func test_friends_in_a_fight() -> void:
	# Whom they go for.
	var foes := [[Vector2(5, 0), true, 0], [Vector2(6, 0), true, 0], [Vector2(3, 0), false, 0]]
	check(Fellows.choose(Vector2.ZERO, Vector2.ZERO, foes) == 0, "the nearest one standing")
	foes[0][2] = 1
	check(Fellows.choose(Vector2.ZERO, Vector2.ZERO, foes) == 1, "rather one whom no other friend has")
	check(Fellows.choose(Vector2.ZERO, Vector2.ZERO, foes, 0) == 0, "but the one they were sent at first")
	check(Fellows.choose(Vector2.ZERO, Vector2(90, 0), foes) == -1, "and nobody far from the hero")
	check(Fellows.pace_to(1.0, 2.0, 5.0) == 0.0 and Fellows.pace_to(6.0, 2.0, 5.0) > 5.0, "they stand when near, and run to catch up")
	for id: String in Fellows.ORDER:
		var f := Fighter.new()
		Fellows.lay_on(f, id, Fellows.ALL[id].worn, Skills.begin())
		var weak := f.weapon_damage
		check(f.health == f.health_max and f.reach >= 1.1, "%s is fit to fight" % id)
		var master := {}
		for sk: String in Skills.ORDER:
			master[sk] = 100.0
		Fellows.lay_on(f, id, Fellows.ALL[id].worn, master)
		check(f.weapon_damage > weak and f.health_max > float(Fellows.ALL[id].health), "%s grows with the hero" % id)
	# A step into someone is not taken; a step away always is.
	check(Crowd.halt(Vector2(1.5, 0), Vector2(-0.6, 0), Vector2.ZERO, 1.0) == Vector2.ZERO, "nobody walks into anybody")
	check(Crowd.halt(Vector2(0.7, 0), Vector2(0.1, 0), Vector2.ZERO, 1.0) != Vector2.ZERO, "one who stands too close can step away")
	# A rush of wolves loses heart by its own losses, and is over when the last has run off.
	var one := Wolf.new()
	var two := Wolf.new()
	one.fighter.act = Fighter.Act.DOWN
	check(one.is_beaten() and not two.is_beaten(), "a fallen wolf is beaten")
	two.ran_off = true
	check(two.is_beaten() and not two.is_down(), "and so is one that has run off")
	one.free()
	two.free()
	# Foes share themselves out between the hero and the friends.
	var all := [[Vector2(2, 0), true]]
	check(Prey.pick(Vector2(3, 0), Vector2(30, 0), all, Prey.HERO, [0], Prey.MEN_ON_ALLY) == 0, "a foe goes for the one who is near")
	check(Prey.pick(Vector2(3, 0), Vector2(30, 0), all, Prey.HERO, [2], Prey.MEN_ON_ALLY) == Prey.HERO, "but no more than two at a friend")

func test_talks_ask_openly() -> void:
	var asked := 0
	for id: String in QuestBook.DIALOGUES:
		for n: String in QuestBook.DIALOGUES[id].nodes:
			for o: Dictionary in QuestBook.DIALOGUES[id].nodes[n].get("options", []):
				if o.has("asks"):
					asked += 1
					check(Skills.ALL.has(o.asks[0]) and int(o.asks[1]) in Skills.RUNGS, "%s asks a skill there is" % id)
	check(asked >= 7, "%d talks ask a skill" % asked)
	var s := QuestState.new(QuestBook.QUESTS)
	s.skills = Skills.begin()
	s.apply([{"quest": "bridge_gate", "stage": "gate"}])
	var d := Dialogue.new(QuestBook.DIALOGUES["gate_keeper"], s)
	var at: Dictionary = d.options().filter(func(o): return o.text.begins_with("(Speech 25)"))[0]
	check(at.locked, "one who cannot talk sees what it would take")
	d.choose(at.index)
	check(d.node_id == "first", "and cannot take it")
	s.skills.speech = 25.0
	check(not d.options().filter(func(o): return o.text.begins_with("(Speech 25)"))[0].locked, "at 25 it is open")
	d.choose(at.index)
	_say(d, "Go through")
	check(s.check({"quest": "bridge_gate", "outcome": "talked"}) and s.flags.has("gate_open"), "and the gate opens")

## A hobbit, a Dwarf or an Elf is not greeted as a tall Man in boots.
func test_no_talk_mistakes_the_hero() -> void:
	var rx := RegEx.create_from_string("(?i)your (boots|beard)|you'?re a tall|big folk like you")
	var all := {}
	_gather(QuestBook.DIALOGUES, "text", all)
	for t: String in all:
		check(rx.search(t) == null, "says nothing of what the hero may not have: %s" % t.left(60))
	for kind: String in ["man", "hobbit", "shire", "elf"]:
		for p: String in Skills.PEOPLES:
			for i in 6:
				var d := TalkBook.to_hero(TalkBook.for_person(i, kind), p, i)
				if p != "men":
					check(not "boots" in d.hello and not "tall one" in d.hello and not "big folk" in d.hello, "a %s greets one of the %s as such" % [kind, p])
	var s := QuestState.new(QuestBook.QUESTS)
	s.people = "dwarves"
	for id: String in QuestBook.DIALOGUES:
		for n: String in QuestBook.DIALOGUES[id].nodes:
			var d := Dialogue.new(QuestBook.DIALOGUES[id], s)
			d.node_id = n
			check(not "{" in d.said(), "%s, %s: nothing left unfilled" % [id, n])

func test_the_fallen_can_be_searched() -> void:
	var some := {}
	for i in 60:
		var a := Spoils.of("man", "band_%d" % i)
		check(a == Spoils.of("man", "band_%d" % i) and int(a.gold) >= 1 and a.items.size() <= 2, "spoils are the same however often one looks")
		for id: String in a.items:
			some[id] = true
		check(Spoils.words(a) != "nothing" and not "  " in Spoils.words(a), "and told in words: %s" % Spoils.words(a))
	check(some.size() >= 5, "%d kinds of things found" % some.size())
	check(Spoils.of("wolf", "x").items.has("wolf_pelt") and Traders.given("wolf_pelt", Skills.begin()) > 0, "a wolf's pelt is worth something")

## The bag, the skills and the board open, show everything, and what is clicked is done.
func test_the_pages_open() -> void:
	var s := QuestState.new(QuestBook.QUESTS)
	s.set_out("hobbits", "minstrel")
	s.items["mail_shirt"] = 1
	s.items["strongbox"] = 1
	s.items["pasty"] = 2
	var bag := BagPage.new()
	var known := SkillsPage.new()
	var board := TradePage.new()
	for p: OpenPage in [bag, known, board]:
		p.state = s
		get_root().add_child(p)
		if not p.is_node_ready():
			p._ready()
	bag.open()
	check(bag.is_open(), "the bag opens")
	var rows := bag._things.get_children().filter(func(c): return c is Button)
	check(rows.size() == s.items.size(), "everything carried is in it (%d of %d)" % [rows.size(), s.items.size()])
	bag.use_it("mail_shirt")
	check(s.worn.get("body", "") == "mail_shirt", "a click puts it on")
	check(BagPage.compare(s, "mail_shirt") == "", "nothing changes by putting on what is on")
	bag.use_it("mail_shirt")
	check(not s.worn.has("body") and "armour +" in BagPage.compare(s, "mail_shirt"), "and takes it off")
	bag.use_it("arming_sword")
	bag.use_it("arming_sword")
	check(s.worn.has("blade"), "but not the last blade")
	bag.close()
	check(not bag.is_open() and not paused, "and shuts, and time goes on")
	known.open()
	for id: String in Skills.ORDER:
		known._show_one(id)
	known.close()
	s.gold = 30
	board.trade("bree_market")
	board._buy("pasty")
	check(int(s.items.pasty) == 3 and s.gold < 30, "bought off the board")
	board._sell("pasty")
	check(int(s.items.pasty) == 2, "and sold again")
	board.close()
	for p: OpenPage in [bag, known, board]:
		get_root().remove_child(p)
		p.free()

## Hobbits, Dwarves and Elves: their build, the hobbits' bare feet, and no boots drawn into them.
func test_every_people_has_a_body() -> void:
	for people: String in Skills.PEOPLES:
		for body: String in HeroShape.BODIES:
			var p := Person.new()
			p.look = Creator.plain(body, people)
			get_root().add_child(p)
			if not p.is_node_ready():
				p._ready()
			var feet: bool = Skills.people(people).get("bare_feet", false)
			check(p.skeleton().get_node("Boots").visible != feet, "%s, %s: boots, or none" % [people, body])
			check(is_equal_approx(p.scale.y, HeroShape.tall(p.look)), "%s, %s: as tall as they are" % [people, body])
			var skin: MeshInstance3D = p.skeleton().get_node("Human_export")
			var low := INF
			for v: Vector3 in skin.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				low = minf(low, v.y)
			check((low < 0.05) == feet, "%s, %s: skin down to the ground only when barefoot (%.2f)" % [people, body, low])
			GearLook.dress(p, {"blade": "dwarf_axe", "bow": "war_bow", "shield": "dwarf_shield", "head": "dwarf_helm", "body": "dwarf_mail", "hands": "iron_bracers"})
			check(p.skeleton().has_node("Helm") and p.skeleton().has_node("LeftBracer"), "%s, %s: a helm and bracers are on" % [people, body])
			get_root().remove_child(p)
			p.free()
