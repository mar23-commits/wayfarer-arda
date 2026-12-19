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
		"test_gates_lie_on_the_road",
		"test_town_plan",
		"test_nothing_grows_on_the_road_or_in_town",
		"test_chetwood_has_trees",
		"test_sun_and_clock",
		"test_start_on_the_road",
		"test_world_has_natural_edges",
		"test_performance_budgets",
		"test_hero_moves_relative_to_camera",
		"test_sprint_forward_only",
		"test_turning_takes_the_short_way",
		"test_hero_walks_on_the_land",
	]
	for t in tests:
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
	check(hm.data.size() == HeightMap.RES * HeightMap.RES, "baked height map is complete (re-run tools/bake_world.gd)")
	for k in range(40):
		var i := (k * 9973) % HeightMap.RES
		var j := (k * 7919) % HeightMap.RES
		var w := HeightMap.grid_to_world(i, j)
		check(absf(hm.at(i, j) - th.height(w.x, w.y)) < 0.01, "bake is current at %s (re-run tools/bake_world.gd)" % w)

func test_road_is_gentle() -> void:
	var hm := heights()
	var pts := WorldLayout.road_samples(4.0)
	var worst := 0.0
	for k in range(pts.size() - 1):
		var a := pts[k]
		var b := pts[k + 1]
		if maxf(absf(a.x), absf(a.y)) > WorldLayout.HALF - WorldLayout.EDGE_RISE:
			continue   # the Road leaves the test land over the rim
		var grade := absf(hm.height(b.x, b.y) - hm.height(a.x, a.y)) / a.distance_to(b)
		worst = maxf(worst, grade)
	check(worst < 0.14, "the Road never climbs steeper than 14%% (worst %.0f%%)" % (worst * 100.0))
	# Across the Road the surface is level enough to walk and ride.
	for s in [Vector2(-700, 60), Vector2(800, 260), WorldLayout.west_gate()]:
		check(hm.normal(s.x, s.y).y > 0.97, "the Road is level across at %s" % s)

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
		check(WorldLayout.road_distance(inns[0].pos) < 20.0, "the inn stands on the Road")
	for h in houses:
		for c in TownPlan.corners(h):
			check(WorldLayout.is_inside_town(c), "house corner %s is inside the dike" % c)
			check(WorldLayout.road_distance(c) > WorldLayout.ROAD_WIDTH * 0.5, "house corner %s is off the Road" % c)
	for i in range(houses.size()):
		for j in range(i + 1, houses.size()):
			var a: Dictionary = houses[i]
			var b: Dictionary = houses[j]
			var min_gap := ((a.size as Vector2).length() + (b.size as Vector2).length()) * 0.5 - 3.0
			check((a.pos as Vector2).distance_to(b.pos) >= min_gap - 0.01, "houses %d and %d do not overlap" % [i, j])

func test_nothing_grows_on_the_road_or_in_town() -> void:
	var hm := heights()
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	var n := Scatter.cell_count()
	for cz in range(n):
		for cx in range(n):
			for pl in Scatter.cell(hm, mask, Vector2i(cx, cz)):
				var p := Vector2(pl.pos.x, pl.pos.z)
				if WorldLayout.road_distance(p) < WorldLayout.ROAD_WIDTH * 0.5 + 3.0 or WorldLayout.is_inside_town(p):
					check(false, "item %d at %s is on the Road or in town" % [pl.kind, p])
					return
	check(true, "")

func test_chetwood_has_trees() -> void:
	var hm := heights()
	var mask: Image = (load(GroundMask.PATH) as Texture2D).get_image()
	var c := WorldLayout.CHETWOOD_CENTRE
	var cell := Vector2i(int((c.x + WorldLayout.HALF) / Scatter.CELL), int((c.y + WorldLayout.HALF) / Scatter.CELL))
	var trees := Scatter.cell(hm, mask, cell).filter(func(pl): return Scatter.is_tree(pl.kind))
	check(trees.size() > 300, "the Chetwood is a real wood (%d trees in its heart)" % trees.size())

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
	var hm := heights()
	var mid := hm.height(0, 0)
	for p in [Vector2(-2000, 0), Vector2(2000, 0), Vector2(0, -2000), Vector2(0, 2000)]:
		check(hm.height(p.x, p.y) > mid + 120.0, "the land rises into fells at the rim near %s" % p)

## Marcus saw 6 fps on the first build (19 Dec). Guard the costs that caused it.
func test_performance_budgets() -> void:
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	var vp := SubViewport.new()
	check(Quality.load_level() >= 0, "quality level loads")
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
		if maxf(absf(pts[k].x), absf(pts[k].y)) > WorldLayout.HALF - WorldLayout.EDGE_RISE:
			continue   # the Road leaves the test land over the rim
		max_step = maxf(max_step, absf(hm.height(pts[k + 1].x, pts[k + 1].y) - hm.height(pts[k].x, pts[k].y)))
	check(max_step < 0.5, "no step on the Road higher than half a metre (%.2f)" % max_step)
