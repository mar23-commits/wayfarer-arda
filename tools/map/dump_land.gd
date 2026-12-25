## The land as plain numbers for tools/map/paint_map.py, which paints the map page's picture from it:
## heights and woods every STEP metres, and the lines of rivers, roads and house fronts.
## godot --headless --path . --script res://tools/map/dump_land.gd -- <folder>
extends SceneTree

const STEP := 4.0

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var hm := HeightMap.new()
	hm.load_baked()
	var w := int(WorldLayout.EXTENT.x / STEP)
	var h := int(WorldLayout.EXTENT.y / STEP)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var k := int(STEP / HeightMap.SPACING)
	for j in h:
		for i in w:
			heights[j * w + i] = hm.at(i * k, j * k)
	FileAccess.open(out + "/height.raw", FileAccess.WRITE).store_buffer(heights.to_byte_array())
	var mask := Image.load_from_file(ProjectSettings.globalize_path(GroundMask.PATH))
	mask.resize(w, h, Image.INTERPOLATE_BILINEAR)
	mask.save_png(out + "/mask.png")
	var lines := {"size": [w, h], "step": STEP, "min": [WorldLayout.MIN.x, WorldLayout.MIN.y], "rivers": [], "roads": [], "paths": [], "houses": [], "holes": []}
	for x: Callable in [WorldLayout.river_x, WorldLayout.brandywine_x, WorldLayout.loudwater_x]:
		var pts: Array = []
		var z := WorldLayout.MIN.y
		while z <= WorldLayout.MAX.y:
			pts.append([x.call(z), z])
			z += 16.0
		lines.rivers.append([{0: WorldLayout.RIVER_WIDTH, 1: WorldLayout.BRANDYWINE_WIDTH, 2: WorldLayout.LOUDWATER_WIDTH}[lines.rivers.size()], pts])
	lines.rivers.append([WorldLayout.WATER_WIDTH, _pts(PackedVector2Array(WorldLayout.THE_WATER))])
	lines.roads.append(_pts(WorldLayout.road_path()))
	lines.paths.append(_pts(PackedVector2Array(WorldLayout.GREENWAY)))
	for s: Dictionary in WorldLayout.streets() + VillagePlan.ways() + FarmPlan.ways() + RivendellPlan.ways():
		lines.paths.append(_pts(s.pts))
	for b: Dictionary in TownPlan.buildings(hm):
		lines.houses.append(_pts(TownPlan.corners(b)))
	for id: String in _ids():
		for b: Dictionary in _houses(hm, id):
			lines.houses.append(_pts(TownPlan.corners(b)))
	for hole: Dictionary in ShirePlan.holes() + VillagePlan.holes():
		lines.holes.append([hole.pos.x, hole.pos.y])
	lines.marsh = [[WorldLayout.MIDGEWATER.x, WorldLayout.MIDGEWATER.y], [WorldLayout.MIDGEWATER_RADII.x, WorldLayout.MIDGEWATER_RADII.y]]
	FileAccess.open(out + "/lines.json", FileAccess.WRITE).store_string(JSON.stringify(lines))
	print("dumped ", w, "x", h, ", ", lines.houses.size(), " houses, ", lines.holes.size(), " holes")
	quit()

func _houses(hm: HeightMap, id: String) -> Array:
	if FarmPlan.has(id):
		return FarmPlan.place(id).houses
	return VillagePlan.houses(hm, id) if VillagePlan.VILLAGES.has(id) else ShirePlan.cottages(hm, id)

## Every town, village and farm.
func _ids() -> Array:
	var out: Array = VillagePlan.VILLAGES.keys() + ShirePlan.VILLAGES.keys()
	for f: Dictionary in FarmPlan.places():
		if not f.id in out:
			out.append(f.id)
	return out

func _pts(l: PackedVector2Array) -> Array:
	return Array(l).map(func(p: Vector2) -> Array: return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
