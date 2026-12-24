## The villages of the Shire and Buckland (21 Dec 2026): hobbit-holes dug into banks and hillsides,
## with round doors and round windows, and long low cottages for those who live above ground.
## Hobbiton with Bag End at the top of the Hill and Bagshot Row below it, the mill on the Water and
## the Party Field; Bywater and its inn by the pool; Frogmorton and its inn on the Road; Michel
## Delving's holes in the White Downs with the Town Hole; Brandy Hall in Buck Hill above the
## Brandywine, with Bucklebury round it and the ferry below. Pure data, like core/village_plan.gd.
class_name ShirePlan
extends RefCounted

const VILLAGES := {
	"hobbiton": {"name": "Hobbiton", "centre": WorldLayout.HOBBITON, "radius": 60.0, "cottages": 6, "seed": 4101},
	"bywater": {"name": "Bywater", "centre": WorldLayout.BYWATER, "radius": 55.0, "cottages": 7, "seed": 4102},
	"frogmorton": {"name": "Frogmorton", "centre": WorldLayout.FROGMORTON, "radius": 45.0, "cottages": 5, "seed": 4103},
	"michel_delving": {"name": "Michel Delving", "centre": WorldLayout.MICHEL_DELVING, "radius": 70.0, "cottages": 6, "seed": 4104},
	"bucklebury": {"name": "Bucklebury", "centre": WorldLayout.BRANDY_HALL + Vector2(70.0, 110.0), "radius": 50.0, "cottages": 6, "seed": 4105},
	# Stock, on the west bank north of the ferry; Farmer Maggot's Bamfurlong in the Marish; the
	# house at Crickhollow in a quiet lane of Buckland; Tuckborough and the Great Smials, the
	# Tooks' great warren, in the Green Hill Country.
	"stock": {"name": "Stock", "centre": Vector2(-1690.0, 520.0), "radius": 40.0, "cottages": 5, "seed": 4106},
	"bamfurlong": {"name": "Bamfurlong", "centre": Vector2(-1800.0, 730.0), "radius": 28.0, "cottages": 3, "seed": 4107},
	"crickhollow": {"name": "Crickhollow", "centre": Vector2(-1445.0, 500.0), "radius": 12.0, "cottages": 1, "seed": 4108},
	"tuckborough": {"name": "Tuckborough", "centre": Vector2(-2560.0, 600.0), "radius": 55.0, "cottages": 5, "seed": 4109},
}

## The great warrens: wide faces, two rows of windows, several doors.
static func is_big(h: Dictionary) -> bool:
	return String(h.kind) in ["brandy_hall", "town_hole", "great_smials"]
const CLEAR := 1.7               # trees keep this many radii from a village's centre

## Bag End: dug into the Hill's south side near the top, looking south over the Water.
static func bag_end() -> Vector2:
	return WorldLayout.HOBBITON_HILL + Vector2(0.0, WorldLayout.HOBBITON_HILL_RADIUS * 0.42)

## Whether the Party Tree still stands at a beat of the tale: the Chief's Men cut it down the summer
## Bagshot Row is emptied (the hobbits find it lying dead when they come home); a young mallorn
## grows in its place from the spring of 3020.
static func party_tree_standing(beat: int) -> bool:
	return beat < Tale.ROW

## Bag End under the Chief's Men: huts of raw planks run up in the garden west of the door and a
## heap of rubbish by them, from the summer Bagshot Row is emptied until the spring of 3020.
const BAG_END_HUTS := [[Vector2(-16.0, 12.0), PI * 0.5], [Vector2(-23.0, 17.0), PI * 0.4]]
const BAG_END_HUT_SIZE := Vector2(4.5, 3.2)
const BAG_END_RUBBISH := Vector2(-11.0, 17.0)

static func bag_end_huts() -> Array:
	var out: Array = []
	for v: Array in BAG_END_HUTS:
		out.append({"pos": bag_end() + (v[0] as Vector2), "size": BAG_END_HUT_SIZE, "facing": float(v[1])})
	return out

static func bag_end_spoiled(beat: int) -> bool:
	return beat >= Tale.ROW and beat < Tale.NEW_ROW

## The Party Field beside Bag End, with the great tree in it.
static func party_tree() -> Vector2:
	return bag_end() + Vector2(-62.0, 30.0)

## Buck Hill: Brandy Hall's hill, just east of the Hall's front, which looks west to the river.
const BUCK_HILL_HEIGHT := 14.0
const BUCK_HILL_RADIUS := 70.0
static func buck_hill() -> Vector2:
	return WorldLayout.BRANDY_HALL + Vector2(34.0, 0.0)

## The Bucklebury Ferry: a raft on a rope across the Brandywine below the Hall.
static func ferry_z() -> float:
	return WorldLayout.BRANDY_HALL.y + 60.0

static func ferry_east() -> Vector2:
	var z := ferry_z()
	return Vector2(WorldLayout.brandywine_x(z) + WorldLayout.BRANDYWINE_WIDTH * 0.5 + 4.0, z)

static func ferry_west() -> Vector2:
	var z := ferry_z()
	return Vector2(WorldLayout.brandywine_x(z) - WorldLayout.BRANDYWINE_WIDTH * 0.5 - 4.0, z)

## The holes: [{pos, facing (yaw, 0 = door toward +z), width, door (colour), kind, doors, windows}].
## Each is dug into rising ground: its door looks down the slope, away from the bank behind it.
static func holes() -> Array:
	var out: Array = []
	# Bag End: the finest, a round green door with a brass knob in the middle.
	out.append({"pos": bag_end(), "facing": 0.0, "width": 9.0, "door": Color(0.2, 0.42, 0.22), "kind": "bag_end", "doors": 1, "windows": 4, "village": "hobbiton"})
	# Bagshot Row: humbler holes lower down the Hill's south side.
	for k in 4:
		var p := WorldLayout.HOBBITON_HILL + Vector2(-48.0 + k * 30.0, WorldLayout.HOBBITON_HILL_RADIUS * 0.68 + absf(k - 1.5) * 4.0)
		out.append({"pos": p, "facing": (k - 1.5) * 0.12, "width": 6.0, "door": [Color(0.6, 0.18, 0.14), Color(0.75, 0.6, 0.2), Color(0.2, 0.3, 0.5), Color(0.45, 0.3, 0.2)][k], "kind": "hole", "doors": 1, "windows": 2, "village": "hobbiton"})
	# Michel Delving: holes along the foot of the White Downs, and the Town Hole, the largest.
	var md := WorldLayout.MICHEL_DELVING
	out.append({"pos": md + Vector2(0.0, -70.0), "facing": 0.0, "width": 14.0, "door": Color(0.5, 0.36, 0.2), "kind": "town_hole", "doors": 2, "windows": 3, "village": "michel_delving"})
	var md_cols := [Color(0.25, 0.4, 0.25), Color(0.6, 0.2, 0.15), Color(0.7, 0.58, 0.25), Color(0.3, 0.35, 0.55), Color(0.5, 0.3, 0.2), Color(0.2, 0.45, 0.45)]
	for k in 6:
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := md + Vector2(side * (26.0 + (k / 2) * 22.0), -58.0 - (k / 2) * 6.0)
		out.append({"pos": p, "facing": -side * 0.15, "width": 6.5, "door": md_cols[k], "kind": "hole", "doors": 1, "windows": 2, "village": "michel_delving"})
	# Bywater and Frogmorton: a few holes in banks at the edge of each.
	for v: Array in [["bywater", Vector2(-40.0, 52.0), 2.6], ["bywater", Vector2(48.0, 46.0), -2.9], ["bywater", Vector2(-58.0, -10.0), 1.6],
			["frogmorton", Vector2(-40.0, 40.0), 2.8], ["frogmorton", Vector2(42.0, -34.0), -0.4]]:
		var c: Vector2 = VILLAGES[v[0]].centre
		out.append({"pos": c + (v[1] as Vector2), "facing": float(v[2]), "width": 6.0, "door": Color(0.55, 0.4, 0.22), "kind": "hole", "doors": 1, "windows": 2, "village": v[0]})
	# Brandy Hall: a great warren under Buck Hill, three front doors and many round windows in
	# two rows, looking west over the river.
	out.append({"pos": WorldLayout.BRANDY_HALL, "facing": -PI * 0.5, "width": 34.0, "door": Color(0.45, 0.3, 0.18), "kind": "brandy_hall", "doors": 3, "windows": 16, "village": "bucklebury"})
	# The Great Smials: dug into the hillside above Tuckborough, looking south.
	out.append({"pos": VILLAGES.tuckborough.centre + Vector2(0.0, -62.0), "facing": 0.0, "width": 30.0, "door": Color(0.3, 0.4, 0.22), "kind": "great_smials", "doors": 3, "windows": 12, "village": "tuckborough"})
	# Staddle, out in Bree-land: most of Bree-land's hobbits live here, in rows of holes round the
	# hill's side; and a few in the west bank of Combe's dale (VillagePlan.holes).
	var st_cols := [Color(0.35, 0.45, 0.25), Color(0.65, 0.5, 0.2), Color(0.55, 0.22, 0.16), Color(0.3, 0.38, 0.5), Color(0.25, 0.42, 0.4), Color(0.6, 0.42, 0.24), Color(0.78, 0.68, 0.4)]
	var k_ := 0
	for h: Dictionary in VillagePlan.holes():
		var great: bool = h.id == "5"      # the Underhills' smial: wider, with a row of windows
		out.append({"pos": h.pos, "facing": h.facing, "width": h.width, "door": st_cols[(k_ * 5) % st_cols.size()], "kind": "hole", "doors": 1, "windows": 4 if great else 2, "village": h.village, "cut": 5.0})
		k_ += 1
	# Bree: the hobbits of Bree itself live up the hill above the Big Folk's houses, in holes
	# looking west down the slope.
	var br_cols := [Color(0.6, 0.45, 0.2), Color(0.25, 0.4, 0.3), Color(0.5, 0.2, 0.18), Color(0.35, 0.35, 0.5), Color(0.55, 0.5, 0.25)]
	for k in BreeSketch.HOLES.size():
		var door: Vector2 = WorldLayout.BREE + BreeSketch.HOLES[k]
		var away := (door - WorldLayout.HILL_TOP).normalized()
		out.append({"pos": door - away * BREE_HOLE_BACK, "facing": atan2(away.x, away.y), "width": 6.0, "door": br_cols[k % br_cols.size()], "kind": "hole", "doors": 1, "windows": 2, "village": "bree"})
	return out

## Bree's holes stand along the path the plan draws above Upper Lane, this far back into the hill.
const BREE_HOLE_BACK := 5.5

## Where the land is dug for holes: the Shire, Buckland, Bree, Staddle's slope and Combe's west bank.
static func dug_land(p: Vector2) -> bool:
	return WorldLayout.shire(p) > 0.0 or WorldLayout.in_buckland(p) or WorldLayout.town_ellipse(p) < 1.0 \
		or VillagePlan.village_at(p) in ["staddle", "combe"]

## A hole's size, shared by the land (core/terrain_height.gd digs the bank and yard) and the
## drawing (world/shire.gd): half-widths rx (across) and rz (back), the face's height ry above the
## floor, the bank's height, and the yard before the door (its depth and half-width).
const HOOD := 4.0     # metres the turfed hood over a hole's face reaches back into its bank

static func hole_shape(h: Dictionary) -> Dictionary:
	var w := float(h.width)
	var big := ShirePlan.is_big(h)
	var ry := 6.6 if h.kind in ["brandy_hall", "great_smials"] else (3.9 if big else 3.0)
	return {"rx": w * 0.62, "rz": w * (0.55 if big else 0.95), "ry": ry, "bank": ry + 0.25,
		"yard": 9.0 if big else 5.0, "yard_half": w * 0.62 + 1.5}

const WINDOW_R := 0.5   # a round window with its frame

## Where a hole's front, doors and round windows go, in the face's own frame (x across, y up
## from the floor): {front_w, front_h, door_r, doors: [x], windows: [Vector2]}. A great warren's
## windows all sit on its stone front; a small hole's in the earth of its face, under the brow;
## none on a door's stone ring.
static func hole_layout(h: Dictionary) -> Dictionary:
	var sh := hole_shape(h)
	var rx: float = sh.rx
	var ry: float = sh.ry
	var big := is_big(h)
	var two_rows: bool = h.kind in ["brandy_hall", "great_smials"]
	var front_w := minf(float(h.width) * 0.86, rx * 1.5)
	var front_h := minf(2.7, ry - 0.3) if not big else (5.1 if two_rows else ry * 0.62)
	var door_r := 1.05 if h.kind == "bag_end" else 0.95
	var n_doors := int(h.doors)
	var doors: Array = []
	for k in n_doors:
		# A pair of doors out towards the ends, but every door's stone ring on the front.
		var spread := minf(front_w * (0.4 if n_doors == 2 else 0.32), front_w * 0.5 - (door_r + 0.5) - 0.3)
		doors.append(0.0 if n_doors == 1 else lerpf(-spread, spread, float(k) / (n_doors - 1)))
	var windows: Array = []
	var rows := 2 if two_rows else 1
	var per := int(ceil(float(int(h.windows)) / rows))
	var ring := door_r + (0.5 if big else 0.6)    # the stone ring round each door
	for row in rows:
		var y := 1.55 + row * 2.4
		if not big:   # small holes: out either side of the door's stone ring
			for k in per:
				var p := Vector2((-1.0 if k % 2 == 0 else 1.0) * (door_r + 1.25 + (k / 2) * 1.3), y)
				if absf(p.x) <= (rx - WINDOW_R) * sqrt(maxf(0.0, 1.0 - pow((y + WINDOW_R) / ry, 2.0))):
					windows.append(p)
			continue
		if y + WINDOW_R > front_h:
			continue
		# A great front: the stretches of wall between the doors' rings (on the door row), the
		# windows shared out over them by their length and spaced evenly along each.
		var half := minf(front_w * 0.5, (rx - WINDOW_R) * sqrt(maxf(0.0, 1.0 - pow((y + WINDOW_R) / ry, 2.0)))) - WINDOW_R - 0.3
		var cuts: Array = [[-half, half]]
		for dx: float in doors:
			var reach := sqrt(maxf(0.0, pow(ring + WINDOW_R + 0.15, 2.0) - pow(y - (door_r + 0.05), 2.0)))
			if reach <= 0.0:
				continue
			var next: Array = []
			for c: Array in cuts:
				if dx + reach <= float(c[0]) or dx - reach >= float(c[1]):
					next.append(c)
					continue
				if dx - reach > float(c[0]):
					next.append([c[0], dx - reach])
				if dx + reach < float(c[1]):
					next.append([dx + reach, c[1]])
			cuts = next
		var total := 0.0
		for c: Array in cuts:
			total += float(c[1]) - float(c[0])
		var left := per
		for ci in cuts.size():
			var c: Array = cuts[ci]
			var length := float(c[1]) - float(c[0])
			var n := left if ci == cuts.size() - 1 else mini(left, int(round(per * length / maxf(total, 0.01))))
			n = mini(n, int(length / (WINDOW_R * 2.0 + 0.6)) + 1)
			left -= n
			for k in n:
				var x := lerpf(float(c[0]), float(c[1]), 0.5) if n == 1 else lerpf(float(c[0]), float(c[1]), float(k) / (n - 1))
				windows.append(Vector2(x, y))
	return {"front_w": front_w, "front_h": front_h, "door_r": door_r, "doors": doors, "windows": windows}

## The cottages (same dicts as TownPlan.houses): long, low and thatched, smaller than Men's; each
## village's inn (the Green Dragon at Bywater, the Floating Log at Frogmorton) and Hobbiton's mill.
const CRICKHOLLOW_SIZE := Vector2(13.0, 7.5)
static func cottages(hm: HeightMap, id: String) -> Array:
	var v: Dictionary = VILLAGES[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(v.seed)
	var out: Array = []
	if id == "crickhollow":
		# The house at Crickhollow, as the book has it: old-fashioned, wide and low, a turf roof,
		# round windows and a big round door (built by world/shire.gd, not as a cottage).
		return [{"pos": v.centre, "size": CRICKHOLLOW_SIZE, "facing": 0.35, "storeys": 1, "roof": "turf", "kind": "crickhollow", "village": id}]
	if id == "bywater":
		out.append(_inn(WorldLayout.BYWATER + Vector2(10.0, 50.0), id, "The Green Dragon"))
	elif id == "frogmorton":
		out.append(_inn(_beside_road(WorldLayout.FROGMORTON, 16.0), id, "The Floating Log"))
	elif id == "hobbiton":
		var w := WorldLayout.water_closest(WorldLayout.HOBBITON)
		var mill_at := _water_bank(WorldLayout.HOBBITON, 9.0)
		out.append({"pos": mill_at, "size": Vector2(9.0, 7.0), "facing": _face_water(mill_at), "storeys": 2, "roof": "thatch", "kind": "mill", "village": id, "water": w})
	var holes_here := holes().filter(func(hh): return hh.village == id)
	var tries := 0
	while out.size() < int(v.cottages) + (1 if id in ["bywater", "frogmorton", "hobbiton"] else 0) and tries < 3000:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * float(v.radius)
		var p: Vector2 = v.centre + Vector2(cos(a), sin(a)) * r
		if WorldLayout.road_distance(p) < 12.0 or WorldLayout.water_closest(p).x < 14.0 or p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS + 10.0:
			continue
		if holes_here.any(func(hh): return p.distance_to(hh.pos) < float(hh.width) + 8.0):
			continue
		var size := Vector2(rng.randf_range(7.0, 9.5), rng.randf_range(4.6, 5.6))
		var to: Vector2 = v.centre - p
		var facing := atan2(to.x, to.y) + rng.randf_range(-0.5, 0.5)
		var h := {"pos": p, "size": size, "facing": facing, "storeys": 1, "roof": "thatch", "kind": "house", "village": id}
		if TownPlan._overlaps(h, out):
			continue
		if hm and TownPlan._slope_under(hm, h) > 3.5:
			continue
		out.append(h)
	return out

## A point `off` metres from the Road's middle, on the same side as `p`, level with p's nearest
## Road point: an inn stands beside the Road, never on it, however the Road bends.
static func _beside_road(p: Vector2, off: float) -> Vector2:
	var q: Vector2 = WorldLayout.road_closest(p)[1]
	var side := (p - q).normalized() if p.distance_to(q) > 0.5 else Vector2(0.0, -1.0)
	return q + side * off

static func _inn(p: Vector2, id: String, name_: String) -> Dictionary:
	var to_road: Vector2 = (WorldLayout.road_closest(p)[1] as Vector2) - p
	return {"pos": p, "size": Vector2(12.0, 8.0), "facing": atan2(to_road.x, to_road.y), "storeys": 2, "roof": "thatch", "kind": "inn_small", "village": id, "name": name_}

## A point on the Water's bank nearest `p`, `off` metres back from the stream's middle.
static func _water_bank(p: Vector2, off: float) -> Vector2:
	var best := INF
	var at := Vector2.ZERO
	var pts := WorldLayout.THE_WATER
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var q := a.lerp(b, t)
		if p.distance_to(q) < best:
			best = p.distance_to(q)
			at = q + (p - q).normalized() * off
	return at

static func _face_water(p: Vector2) -> float:
	var w := _water_bank(p, 0.0)
	var to := w - p
	return atan2(to.x, to.y)

const HOLE_CELL := 64.0
static var _hole_cells := {}      # Vector2i -> the holes near that square

## Whether p is on or just round a hobbit-hole's bank (no tree may grow out of a hole, wherever the
## hole is: a rule over every hole, not only those near a village's middle).
static func near_hole(p: Vector2) -> bool:
	if _hole_cells.is_empty():
		var made := {}
		for h: Dictionary in holes():
			var reach := Vector2.ONE * (float(h.width) + 10.0)
			var a := (((h.pos as Vector2) - reach) / HOLE_CELL).floor()
			var b := (((h.pos as Vector2) + reach) / HOLE_CELL).floor()
			for y in range(int(a.y), int(b.y) + 1):
				for x in range(int(a.x), int(b.x) + 1):
					if not made.has(Vector2i(x, y)):
						made[Vector2i(x, y)] = []
					made[Vector2i(x, y)].append(h)
		_hole_cells = made
	for h: Dictionary in _hole_cells.get(Vector2i((p / HOLE_CELL).floor()), []):
		if p.distance_to(h.pos) < float(h.width) + 10.0:
			return true
	return false

## Whether p is in or close round a Shire village (no trees there).
static func near_village(p: Vector2) -> bool:
	for v: Dictionary in VILLAGES.values():
		if p.distance_to(v.centre) < float(v.radius) * CLEAR:
			return true
	return p.distance_to(bag_end()) < 40.0 or p.distance_to(WorldLayout.BRANDY_HALL) < 50.0

## Where the Shire's hobbits are (assets/people/shirefolk.json, in order): which village, and whether
## they stroll between two doors or stand at one. Same entries as TownsfolkPlan.plan.
const FOLK := [["hobbiton", "walk"], ["hobbiton", "stand"], ["bywater", "stand"], ["bywater", "walk"],
	["michel_delving", "stand"], ["bucklebury", "walk"]]
const HOBBIT_STROLL := 0.9       # m/s

## A spot a step in front of each door in a village: [pos, facing (out from the door)]. Not Bag
## End's: it is shut up, sold to the Sackville-Bagginses, and nobody idles on its step.
static func door_spots(hm: HeightMap, id: String) -> Array:
	var out: Array = []
	for h: Dictionary in holes():
		if h.village == id and h.kind != "bag_end":
			var fwd := Vector2(sin(float(h.facing)), cos(float(h.facing)))
			out.append([(h.pos as Vector2) + fwd * 2.6, float(h.facing)])
	for c: Dictionary in cottages(hm, id):
		var fwd := Vector2(sin(float(c.facing)), cos(float(c.facing)))
		var spot: Vector2 = (c.pos as Vector2) + fwd * ((c.size as Vector2).y * 0.5 + 1.6)
		if c.kind == "inn_small":
			out.push_front([spot, float(c.facing)])
		else:
			out.append([spot, float(c.facing)])
	return out

## Whether a straight walk from a to b keeps clear of every building and the water in a village.
## Buildings are their true footprints (a cottage's walls, a hole's bank behind its face), with
## half a metre to spare, so a walk may start on a doorstep.
static func clear_walk(hm: HeightMap, id: String, a: Vector2, b: Vector2) -> bool:
	var n := maxi(2, int(a.distance_to(b) / 0.5))
	var boxes: Array = []    # [centre, facing, half across, near z, far z] in the building's frame
	for h: Dictionary in holes():
		if h.village == id:
			var w := float(h.width)
			var big := ShirePlan.is_big(h)
			boxes.append([h.pos, float(h.facing), w * 0.62 + 0.5, -w * (0.55 if big else 0.95) - 0.5, 0.5])
	for c: Dictionary in cottages(hm, id):
		var sz: Vector2 = c.size
		boxes.append([c.pos, float(c.facing), sz.x * 0.5 + 0.5, -sz.y * 0.5 - 0.5, sz.y * 0.5 + 0.5])
	for k in range(0, n + 1):
		var p := a.lerp(b, float(k) / n)
		if WorldLayout.water_closest(p).x < 6.0 or WorldLayout.brandywine_distance(p) < WorldLayout.BRANDYWINE_WIDTH * 0.5 + 2.0:
			return false
		if p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS + 2.0:
			return false
		for bx: Array in boxes:
			var d: Vector2 = p - (bx[0] as Vector2)
			var f := float(bx[1])
			var fwd := Vector2(sin(f), cos(f))
			var across := Vector2(fwd.y, -fwd.x)
			var lz := d.dot(fwd)
			if absf(d.dot(across)) < float(bx[2]) and lz > float(bx[3]) and lz < float(bx[4]):
				return false
	return true

## Where each of the Shire's hobbits is, as TownsfolkPlan.plan's entries (plus their village).
## Standers face out from their door, as Bree's do.
static func folk_plan(hm: HeightMap, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4190
	var out: Array = []
	var used := {}
	for i in count:
		var f: Array = FOLK[i % FOLK.size()]
		var id: String = f[0]
		var spots := door_spots(hm, id)
		if f[1] == "walk":
			var path := PackedVector2Array()
			var centre: Vector2 = VILLAGES[id].centre
			for tries in 300:
				var pa: Vector2 = spots[rng.randi() % spots.size()][0]
				var pb: Vector2 = spots[rng.randi() % spots.size()][0]
				var d := pa.distance_to(pb)
				if d < 18.0 or d > 110.0:
					continue
				if clear_walk(hm, id, pa, pb):
					path = PackedVector2Array([pa, pb])
					break
				# Or round by the village's middle, the open green every village has.
				if clear_walk(hm, id, pa, centre) and clear_walk(hm, id, centre, pb):
					path = PackedVector2Array([pa, centre, pb])
					break
			if path.size() >= 2:
				out.append({"person": i, "mode": "walk", "path": path, "phase": rng.randf(), "speed": HOBBIT_STROLL * rng.randf_range(0.9, 1.1), "village": id})
				continue
		var k := int(used.get(id, 0))
		used[id] = k + 1
		var s: Array = spots[k % spots.size()]
		out.append({"person": i, "mode": "stand", "pos": (s[0] as Vector2) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)),
			"facing": float(s[1]) + rng.randf_range(-0.5, 0.5), "village": id})
	return out

# ---------------------------------------------------------------- the Gatherers (Tale.RUFFIANS)

## The Green Dragon at Bywater (its cottage dict).
static func green_dragon(hm: HeightMap) -> Dictionary:
	for c: Dictionary in cottages(hm, "bywater"):
		if c.get("name", "") == "The Green Dragon":
			return c
	return {}

## Where the landlord stands: on his step, a little to the side of the door, looking out.
## [pos, yaw of the way he faces (0 = +z)]
static func landlord_spot(hm: HeightMap) -> Array:
	var c := green_dragon(hm)
	var f := float(c.facing)
	var fwd := Vector2(sin(f), cos(f))
	var right := Vector2(cos(f), -sin(f))
	return [(c.pos as Vector2) + fwd * ((c.size as Vector2).y * 0.5 + 1.4) + right * 2.2, f]

## The landlord's sister's hole across the green: Bywater's hole nearest the inn.
static func sister_hole(hm: HeightMap) -> Dictionary:
	var inn: Vector2 = green_dragon(hm).pos
	var best := {}
	for h: Dictionary in holes():
		if h.village == "bywater" and (best.is_empty() or inn.distance_to(h.pos) < inn.distance_to(best.pos)):
			best = h
	return best

## A spot in front of a hole's door, `out` metres out and `side` metres to its right.
static func before_door(h: Dictionary, out: float, side := 0.0) -> Vector2:
	var f := float(h.facing)
	return (h.pos as Vector2) + Vector2(sin(f), cos(f)) * out + Vector2(cos(f), -sin(f)) * side

## The sister's stores, packed on her step: two sacks of meal and a side of bacon.
static func stores_spots(hm: HeightMap) -> Array:
	var h := sister_hole(hm)
	return [before_door(h, 1.6, -1.4), before_door(h, 1.6, 1.4), before_door(h, 2.4, -1.9)]

## The Great Smials, and the young Took on the step beside its middle door.
static func smials() -> Dictionary:
	for h: Dictionary in holes():
		if h.kind == "great_smials":
			return h
	return {}

static func took_spot() -> Vector2:
	return before_door(smials(), 2.6, 3.2)

# ---------------------------------------------------------------- the Thain's Bounds (Tale.BOUNDS)

## How far out from Tuckborough the bounds-stone stands, on the lane from Bywater.
const BOUNDS_OUT := 240.0
## Half the length of the hedge either side of the gap, and half the gap.
const BOUNDS_HEDGE_HALF := 26.0
const BOUNDS_GAP_HALF := 1.8

## The bounds-stone in the gap of the hedge across the Bywater lane.
static func bounds_stone() -> Vector2:
	var t: Vector2 = VILLAGES.tuckborough.centre
	return t + (WorldLayout.BYWATER - t).normalized() * BOUNDS_OUT

## Unit way down the lane, out of Tookland toward Bywater.
static func bounds_out() -> Vector2:
	return (WorldLayout.BYWATER - VILLAGES.tuckborough.centre).normalized()

## The way the watch faces (yaw, 0 = +z): down the lane.
static func bounds_facing() -> float:
	var o := bounds_out()
	return atan2(o.x, o.y)

## A point by the stone: `out` metres down the lane (negative: back into Tookland), `side` to the right.
static func by_stone(out: float, side := 0.0) -> Vector2:
	var o := bounds_out()
	return bounds_stone() + o * out + Vector2(o.y, -o.x) * side

## Where the young Took keeps watch: just behind the hedge, a little to the left of the gap.
static func took_post() -> Vector2:
	return by_stone(-1.6, -4.0)

## Where the Chief's Men come from (down the lane) and where they halt, short of the stone.
static func men_from() -> Vector2:
	return by_stone(95.0)

static func men_halt() -> Vector2:
	return by_stone(13.0)

## Whether p is on the bounds lane or by the hedge (kept clear of trees and bushes): the gap,
## the watch's ground behind it, and the lane down which the Men come.
static func on_bounds_lane(p: Vector2) -> bool:
	var a := by_stone(-8.0)
	var b := men_from() + bounds_out() * 8.0
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	if p.distance_to(a + ab * t) < 6.0:
		return true
	# The hedge's own line, and a little either side of it.
	var o := bounds_out()
	var rel := p - bounds_stone()
	return absf(rel.dot(o)) < 4.0 and absf(rel.dot(Vector2(o.y, -o.x))) < BOUNDS_HEDGE_HALF + 2.0
## The journey west from Rivendell, when the hero lets it pass: about a month on the Road in
## winter, ending on the Road a little east of the Brandywine Bridge.
const JOURNEY_DAYS := 28
static func journey_end() -> Vector2:
	var b := WorldLayout.brandywine_bridge()
	var along := WorldLayout.road_along(b)
	return WorldLayout.road_at(along + 60.0)

# ---------------------------------------------------------------- the Lockholes (Tale.LOCKHOLES)

## The Lockholes: the last hole east in Michel Delving's row under the White Downs (old
## store-tunnels; a grating over the door).
static func lockholes() -> Dictionary:
	var md := WorldLayout.MICHEL_DELVING
	var best := {}
	for h: Dictionary in holes():
		if h.village == "michel_delving" and h.kind == "hole" and (best.is_empty() or (h.pos as Vector2).x > (best.pos as Vector2).x):
			best = h
	return best

## Where the guard sits: beside the door, out in the yard, looking down the row (away from the
## door's side the hero comes along).
static func lock_guard_spot() -> Vector2:
	return before_door(lockholes(), 3.2, -2.6)

# ---------------------------------------------------------------- the Bridge gate (after the Lockholes)

## The Chief's Men's gate at the west end of the Brandywine Bridge: [centre on the Road, unit way
## along the Road out of the Shire (east, over the bridge)].
static func bridge_gate() -> Array:
	var c := WorldLayout.brandywine_bridge()
	var rx := WorldLayout.brandywine_x(c.y)
	var west: Vector2 = WorldLayout.road_closest(Vector2(rx - WorldLayout.BRANDYWINE_BRIDGE_HALF, c.y))[1]
	var east: Vector2 = WorldLayout.road_closest(Vector2(rx + WorldLayout.BRANDYWINE_BRIDGE_HALF, c.y))[1]
	var along := (east - west).normalized()
	return [west - along * 6.0, along]

## Where the gatekeepers stand: on the Shire side of the bar, either side of the Road.
static func gate_men() -> Array:
	var g := bridge_gate()
	var at: Vector2 = g[0]
	var along: Vector2 = g[1]
	var side := Vector2(along.y, -along.x)
	return [at - along * 2.5 + side * 2.2, at - along * 2.5 - side * 2.4]

## The gatekeepers' hut: beside the Road on the Shire side, off the carriageway.
static func gate_hut() -> Vector2:
	var g := bridge_gate()
	var along: Vector2 = g[1]
	return (g[0] as Vector2) - along * 6.0 + Vector2(along.y, -along.x) * (WorldLayout.ROAD_WIDTH * 0.5 + 4.5)

## The Chief's gate-house, as the hobbits find it coming home: a new two-storey house of brick with
## narrow straight-sided windows, standing where the gatekeepers' hut stood, further back from the
## Road. Up from the harvest of 3019 (the hut before), gone in the spring of 3020.
const GATE_HOUSE_SIZE := Vector2(6.5, 5.0)    # along the Road, across it
static func gate_house() -> Dictionary:
	var g := bridge_gate()
	var along: Vector2 = g[1]
	var side := Vector2(along.y, -along.x)
	var p := gate_hut() + side * 2.5 - along * 2.0
	return {"pos": p, "size": GATE_HOUSE_SIZE, "facing": atan2(-side.x, -side.y)}

static func gate_house_up(beat: int) -> bool:
	return beat >= Tale.HARVEST and beat < Tale.NEW_ROW

# ---------------------------------------------------------------- Word to Buckland (Tale.MARISH)

## Where Farmer Maggot stands: out from his door at Bamfurlong. [pos, yaw of the way he faces]
static func maggot_spot(hm: HeightMap) -> Array:
	var farm := cottages(hm, "bamfurlong")
	if farm.is_empty():
		return [VILLAGES.bamfurlong.centre, 0.0]
	var h: Dictionary = farm[0]
	var fwd := Vector2(sin(float(h.facing)), cos(float(h.facing)))
	var spot: Vector2 = (h.pos as Vector2) + fwd * ((h.size as Vector2).y * 0.5 + 3.0)
	return [spot, atan2(fwd.x, fwd.y)]

## The Men watching Maggot's farm: a camp out on the lane towards Stock.
## Out past the farm's buildings, the first open spot found turning from the Stock road, at least
## 12 m from any cottage, so the farm's walls never hide them.
static func watchers_camp(hm: HeightMap) -> Vector2:
	var m: Vector2 = maggot_spot(hm)[0]
	var toward := (VILLAGES.stock.centre - VILLAGES.bamfurlong.centre).angle()
	var farm := cottages(hm, "bamfurlong")
	for k in 24:
		var a := toward + (k / 2) * 0.26 * (1.0 if k % 2 == 0 else -1.0)
		var p := m + Vector2(cos(a), sin(a)) * 44.0
		var ok := true
		for c: Dictionary in farm:
			if p.distance_to(c.pos) < 12.0 + (c.size as Vector2).length() * 0.5:
				ok = false
		if ok:
			return p
	return m + Vector2(cos(toward), sin(toward)) * 44.0

# ---------------------------------------------------------------- Seed for the Sowing (Tale.SOWING)

const SHED_SIZE := Vector2(9.0, 5.0)     # long side along its front, depth

## The Chief's Men's shed at Bywater, where the gathered seed corn is kept: a long plank shed on
## the bank by the pool, inside the village's tree-free ground, clear of every cottage, hole, the
## Road and the Water, and on level ground. {pos, facing (its door faces this way), size}.
static var _shed_cache := {}
static func seed_shed(hm: HeightMap) -> Dictionary:
	if _shed_cache.is_empty() and hm:
		_shed_cache = _find_seed_shed(hm)
	return _shed_cache if hm else _find_seed_shed(hm)

static func _find_seed_shed(hm: HeightMap) -> Dictionary:
	var pool := WorldLayout.BYWATER_POOL
	var inn: Vector2 = green_dragon(hm).pos
	var farm := cottages(hm, "bywater")
	var holes_here := holes().filter(func(hh): return hh.village == "bywater")
	var toward := (WorldLayout.BYWATER - pool).angle()
	for ring in 4:
		var dist := WorldLayout.BYWATER_POOL_RADIUS + 12.0 + ring * 6.0
		for k in 24:
			var a := toward + (k / 2) * 0.22 * (1.0 if k % 2 == 0 else -1.0)
			var p := pool + Vector2(cos(a), sin(a)) * dist
			var to_pool := pool - p
			var h := {"pos": p, "size": SHED_SIZE, "facing": atan2(-to_pool.x, -to_pool.y)}
			if p.distance_to(WorldLayout.BYWATER) > float(VILLAGES.bywater.radius) * CLEAR - 10.0:
				continue
			if p.distance_to(inn) < 70.0:
				continue
			if WorldLayout.road_distance(p) < 16.0 or WorldLayout.water_closest(p).x < 18.0:
				continue
			if farm.any(func(c): return p.distance_to(c.pos) < 10.0 + (c.size as Vector2).length() * 0.5 + SHED_SIZE.length() * 0.5):
				continue
			if holes_here.any(func(hh): return p.distance_to(hh.pos) < float(hh.width) + 14.0):
				continue
			if hm and TownPlan._slope_under(hm, h) > 1.2:
				continue
			return h
	var p0 := pool + Vector2(cos(toward), sin(toward)) * (WorldLayout.BYWATER_POOL_RADIUS + 12.0)
	return {"pos": p0, "size": SHED_SIZE, "facing": toward}

## A spot in front of the shed's door, `out` metres out and `side` metres to its right.
static func before_shed(s: Dictionary, out: float, side := 0.0) -> Vector2:
	var f := float(s.facing)
	return (s.pos as Vector2) + Vector2(sin(f), cos(f)) * ((s.size as Vector2).y * 0.5 + out) + Vector2(cos(f), -sin(f)) * side

## Where the shed's guard sits: on a bucket beside the door.
static func shed_guard_spot(s: Dictionary) -> Vector2:
	return before_shed(s, 1.6, 3.2)

# ---------------------------------------------------------------- The Shirriffs and the Rules (Tale.RULES)

## The Floating Log at Frogmorton (its cottage dict).
static func floating_log(hm: HeightMap) -> Dictionary:
	for c: Dictionary in cottages(hm, "frogmorton"):
		if c.get("name", "") == "The Floating Log":
			return c
	return {}

## Where the Shirriffs stop the Road: on the Road level with the Floating Log, a little west of it
## (the side a hero coming from Bywater reaches first). [centre on the Road, unit way along the Road
## eastward].
static func shirriff_post(hm: HeightMap) -> Array:
	var inn: Vector2 = floating_log(hm).pos
	var s := WorldLayout.road_along(inn)
	var at := WorldLayout.road_at(s - 12.0)
	var along := (WorldLayout.road_at(s - 10.0) - WorldLayout.road_at(s - 14.0)).normalized()
	if along.x < 0.0:     # the Road's own direction may run either way; keep "along" pointing east
		along = -along
	return [at, along]

## The three Shirriffs across the Road: the leader in the middle, one either side.
static func shirriff_spots(hm: HeightMap) -> Array:
	var post := shirriff_post(hm)
	var at: Vector2 = post[0]
	var along: Vector2 = post[1]
	var side := Vector2(along.y, -along.x)
	return [at, at + side * 1.6 + along * 0.6, at - side * 1.7 + along * 0.4]

## The notice board of the Chief's Rules: on a post before the Floating Log, beside its door.
static func rules_board(hm: HeightMap) -> Array:
	var c := floating_log(hm)
	var f := float(c.facing)
	var fwd := Vector2(sin(f), cos(f))
	var right := Vector2(cos(f), -sin(f))
	return [(c.pos as Vector2) + fwd * ((c.size as Vector2).y * 0.5 + 2.2) - right * 3.4, f]

## The Shirriff-house at Frogmorton, where the hobbits are lodged on their way home: as ugly as the
## gate-house at the Bridge, two storeys of brick beside the Road at the village's west end. Up from
## the harvest of 3019 until the spring of 3020 (`gate_house_up`). Clear of the cottages, the inn,
## the Shirriffs' post and their notice board.
static func shirriff_house(hm: HeightMap) -> Dictionary:
	var a0 := WorldLayout.road_along(WorldLayout.FROGMORTON)
	var houses := cottages(hm, "frogmorton")
	var keep: Array = [rules_board(hm)[0]]
	keep.append_array(shirriff_spots(hm))
	for d: float in [-70.0, -85.0, -100.0, -115.0, -130.0, 70.0, 90.0]:
		for sd: float in [1.0, -1.0]:
			var r := WorldLayout.road_at(a0 + d)
			var n := (WorldLayout.road_at(a0 + d + 2.0) - r).normalized()
			var side := Vector2(n.y, -n.x) * sd
			var p := r + side * (WorldLayout.road_half_width(r) + 5.0 + GATE_HOUSE_SIZE.y * 0.5)
			var h := {"pos": p, "size": GATE_HOUSE_SIZE, "facing": atan2(-side.x, -side.y)}
			var reach := GATE_HOUSE_SIZE.length() * 0.5
			if houses.any(func(c): return p.distance_to(c.pos) < reach + (c.size as Vector2).length() * 0.5 + 5.0):
				continue
			if keep.any(func(k): return p.distance_to(k) < reach + 6.0):
				continue
			if holes().any(func(hh): return p.distance_to(hh.pos) < reach + float(hh.width) + 10.0):
				continue
			if WorldLayout.water_closest(p).x < reach + 8.0:
				continue
			if hm and TownPlan._slope_under(hm, h) > 2.5:
				continue
			return h
	return {}

const MILL_SITE_SIZE := Vector2(12.0, 9.0)   # the new mill's footings: along the Water, depth
static var _mill_site_cache := {}

## Hobbiton's old mill by the Water (one of the village's cottages, kind "mill").
static func old_mill(hm: HeightMap) -> Dictionary:
	for c: Dictionary in cottages(hm, "hobbiton"):
		if c.kind == "mill":
			return c
	return {}

## The new mill at a beat of the tale: 0 not begun, 1 going up (from Tale.MILL, April 3019),
## 2 built and smoking (from the harvest, Tale.HARVEST: the hobbits come home to it), 3 knocked
## down again (from the spring of 3020, Tale.NEW_ROW).
static func mill_stage(beat: int) -> int:
	if beat >= Tale.NEW_ROW:
		return 3
	if beat >= Tale.HARVEST:
		return 2
	return 1 if beat >= Tale.MILL else 0

## The Chief's new mill (Tale.MILL): its footings by the Water a little up or down stream of the
## old mill, as far from the stream as the old one, on level ground clear of the village's houses
## and holes and off the lanes. {pos, size, facing (towards the Water)}
static func mill_site(hm: HeightMap) -> Dictionary:
	if not _mill_site_cache.is_empty() and hm:
		return _mill_site_cache
	var mill := old_mill(hm)
	var p0: Vector2 = mill.pos
	var to_w := (_water_bank(p0, 0.0) - p0).normalized()
	var along := Vector2(to_w.y, -to_w.x)
	var houses := cottages(hm, "hobbiton")
	var holes_here := holes().filter(func(hh): return hh.village == "hobbiton")
	var out := {}
	for d: float in [18.0, 21.0, 24.0, 27.0, 30.0, 34.0, 38.0]:
		for sd: float in [1.0, -1.0]:
			var p := _water_bank(p0 + along * d * sd, 10.5)
			var h := {"pos": p, "size": MILL_SITE_SIZE, "facing": _face_water(p)}
			if TownPlan._overlaps(h, houses):
				continue
			if holes_here.any(func(hh): return p.distance_to(hh.pos) < float(hh.width) + 12.0):
				continue
			if WorldLayout.road_distance(p) < 14.0:
				continue
			if hm and TownPlan._slope_under(hm, h) > 2.5:
				continue
			out = h
			break
		if not out.is_empty():
			break
	if out.is_empty():
		var p := _water_bank(p0 + along * 20.0, 10.5)
		out = {"pos": p, "size": MILL_SITE_SIZE, "facing": _face_water(p)}
	if hm:
		_mill_site_cache = out
	return out

## A spot by the site, `out` metres back from its landward side (away from the Water) and `side`
## metres to its right.
static func by_mill_site(s: Dictionary, out: float, side := 0.0) -> Vector2:
	var f := float(s.facing)
	var fwd := Vector2(sin(f), cos(f))
	return (s.pos as Vector2) - fwd * ((s.size as Vector2).y * 0.5 + out) + Vector2(cos(f), -sin(f)) * side

## The rubble-heap of the old mill's outbuildings, behind the site, and the date-stone on it.
static func mill_rubble(s: Dictionary) -> Vector2:
	return by_mill_site(s, 4.0, -3.5)

## Where Ted Sandyman stands, by a stack of new timber beside the rubble.
static func ted_spot(s: Dictionary) -> Vector2:
	return by_mill_site(s, 4.5, 0.5)

## Bagshot Row: the four humbler holes under Bag End on the Hill's south side.
static func bagshot_row() -> Array:
	return holes().filter(func(h): return in_bagshot_row(h))

static func in_bagshot_row(h: Dictionary) -> bool:
	return h.village == "hobbiton" and h.kind == "hole"

## Whether Bagshot Row lies dug away into a sand and gravel quarry, as the hobbits find it when
## they come home: from the homecoming until it is dug out fresh in the spring of 3020 (but not
## while old Gamgee's things are still on his step to be carried off).
static func row_quarried(beat: int, things_waiting := false) -> bool:
	return beat >= Tale.HOMECOMING and beat < Tale.NEW_ROW and not things_waiting

## Number Three, Bagshot Row: the old Gaffer's hole.
static func gaffer_hole() -> Dictionary:
	return bagshot_row()[2]

## Where the Gaffer stands, on his step beside the door.
static func gaffer_spot() -> Vector2:
	return before_door(gaffer_hole(), 1.8, -1.2)

## His things set out on the step to go: his chair, his tools and a sack of seed potatoes.
static func gaffer_things() -> Array:
	var h := gaffer_hole()
	return [before_door(h, 2.4, 0.9), before_door(h, 2.6, 1.9), before_door(h, 2.2, 2.8)]

## Where the Men's foreman stands with the Chief's paper: down the slope in front of the Row,
## between the second and third holes, by a handcart.
static func row_foreman_spot() -> Vector2:
	var r := bagshot_row()
	return (before_door(r[1], 10.0) + before_door(r[2], 10.0)) * 0.5

## Stakes with rags on them along the front of the Row, where the Men mean to dig.
static func row_stakes() -> Array:
	var out: Array = []
	for h: Dictionary in bagshot_row():
		for s: float in [-3.5, 0.0, 3.5]:
			out.append(before_door(h, 6.0, s))
	return out

## Farmer Cotton's farm: the Bywater house farthest from the Green Dragon, at the top of the lane.
static func cotton_farm(hm: HeightMap) -> Dictionary:
	var inn: Vector2 = green_dragon(hm).pos
	var best := {}
	for c: Dictionary in cottages(hm, "bywater"):
		if c.get("name", "") != "" or c.kind != "house":
			continue
		if best.is_empty() or inn.distance_to(c.pos) > inn.distance_to(best.pos):
			best = c
	return best

## A spot before a house's door, `out` metres out from its front wall and `side` metres to its right.
static func before_house(h: Dictionary, out: float, side := 0.0) -> Vector2:
	var f := float(h.facing)
	return (h.pos as Vector2) + Vector2(sin(f), cos(f)) * ((h.size as Vector2).y * 0.5 + out) + Vector2(cos(f), -sin(f)) * side

## Where Farmer Cotton stands, at his gate.
static func cotton_spot(hm: HeightMap) -> Vector2:
	return before_house(cotton_farm(hm), 3.2, 1.2)

## The three sacks of barley by his door, not yet counted.
static func harvest_sacks(hm: HeightMap) -> Array:
	var h := cotton_farm(hm)
	return [before_house(h, 0.9, -1.4), before_house(h, 0.9, -2.2), before_house(h, 1.5, -1.8)]

## Where the Gatherer leans on the wall with his cart, out in the lane before the farm.
static func gatherer_spot(hm: HeightMap) -> Vector2:
	return before_house(cotton_farm(hm), 8.0, 3.5)

## Stooks of barley in the field beside the farm: two rows of four, on whichever side of the house
## is farther from Bywater's pool (never down on its shore), past the Gatherer's cart.
static func harvest_stooks(hm: HeightMap) -> Array:
	var h := cotton_farm(hm)
	var right := before_house(h, 0.0, 10.0)
	var left := before_house(h, 0.0, -10.0)
	var sd := 1.0 if right.distance_to(WorldLayout.BYWATER_POOL) > left.distance_to(WorldLayout.BYWATER_POOL) else -1.0
	var out: Array = []
	for row in 2:
		for k in 4:
			out.append(before_house(h, -3.0 + row * 3.2, sd * ((h.size as Vector2).x * 0.5 + 6.5 + k * 2.8)))
	return out

## Where the four stand at Farmer Cotton's once they are home: Merry and Pippin among the farmers
## before the door, Sam at the lane's edge, Frodo on the wall. [id, spot] each.
static func homecoming_spots(hm: HeightMap) -> Array:
	var h := cotton_farm(hm)
	return [["merry_home", before_house(h, 5.0, -0.8)], ["pippin_home", before_house(h, 5.6, -3.4)],
		["sam_home", before_house(h, 4.2, 3.6)], ["frodo_home", before_house(h, 6.4, 1.8)]]

## Where the hero holds the Road for the battle: on the Road west of where the Bywater lane
## leaves it, towards Waymeet.
const WAYMEET_HOLD := 90.0      # metres west along the Road from the point nearest Bywater
const WAYMEET_FROM := 330.0     # ... and where the Men come from (far off, so they come into sight walking)
static func waymeet_hold() -> Vector2:
	return WorldLayout.road_at(WorldLayout.road_along(WorldLayout.BYWATER) - WAYMEET_HOLD)

static func waymeet_men_from() -> Vector2:
	return WorldLayout.road_at(WorldLayout.road_along(WorldLayout.BYWATER) - WAYMEET_FROM)

## The lane from the Road up into Bywater, where the hobbits take the Men on the battle's morning:
## a point `t` of the way from the Road (0) to the village's middle (1), and `side` metres to its right.
static func battle_lane(t: float, side := 0.0) -> Vector2:
	var r := WorldLayout.road_at(WorldLayout.road_along(WorldLayout.BYWATER))
	var up := (WorldLayout.BYWATER - r).normalized()
	return r.lerp(WorldLayout.BYWATER, t) + Vector2(up.y, -up.x) * side

## The two carts dragged across the lane: [spot, yaw across the lane].
static func battle_carts() -> Array:
	var r := WorldLayout.road_at(WorldLayout.road_along(WorldLayout.BYWATER))
	var up := WorldLayout.BYWATER - r
	var across := atan2(up.y, -up.x)
	return [[battle_lane(0.22), across], [battle_lane(0.58), across + 0.15]]

## The hobbit archers behind the hedges either side of the lane, between the carts.
static func battle_archers() -> Array:
	var out: Array = []
	for k in 3:
		for sd: float in [-1.0, 1.0]:
			out.append(battle_lane(0.3 + k * 0.08, sd * (7.0 + k * 0.6)))
	return out

## The Chief's new houses at Bywater: a mean row of brick houses joined in one terrace beside the
## Road near the lane, no gardens, put up through the bad year and pulled down in the spring of 3020.
## {pos, size, facing (front towards the Road), units}. Clear of the lane and its battle, the
## houses, holes and water.
const CHIEF_ROW_SIZE := Vector2(24.0, 6.5)
static func chief_row(hm: HeightMap) -> Dictionary:
	var a0 := WorldLayout.road_along(WorldLayout.BYWATER)
	var houses: Array = []
	for id: String in VILLAGES:
		if (VILLAGES[id].centre as Vector2).distance_to(WorldLayout.BYWATER) < 600.0:
			houses.append_array(cottages(hm, id))
	var things: Array = [waymeet_hold()]
	for c: Array in battle_carts():
		things.append(c[0])
	things.append_array(battle_archers())
	things.append_array(lane_stumps())
	for d: float in [70.0, 95.0, 120.0, 145.0, 170.0, -150.0, -175.0, -200.0]:
		var r := WorldLayout.road_at(a0 + d)
		var side := (WorldLayout.BYWATER - r)
		var n := (r - WorldLayout.road_at(a0 + d + 2.0)).normalized()
		var up := Vector2(-n.y, n.x)
		if up.dot(side) < 0.0:
			up = -up
		var p := r + up * (WorldLayout.road_half_width(r) + 6.0 + CHIEF_ROW_SIZE.y * 0.5)
		var h := {"pos": p, "size": CHIEF_ROW_SIZE, "facing": atan2(-up.x, -up.y), "units": 4}
		if TownPlan._overlaps(h, houses):
			continue
		var reach := CHIEF_ROW_SIZE.length() * 0.5
		if houses.any(func(c): return p.distance_to(c.pos) < reach + (c.size as Vector2).length() * 0.5 + 6.0):
			continue
		if holes().any(func(hh): return p.distance_to(hh.pos) < reach + float(hh.width) + 12.0):
			continue
		if things.any(func(t): return p.distance_to(t) < reach + 10.0):
			continue
		if WorldLayout.water_closest(p).x < reach + 8.0 or p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS + reach + 8.0:
			continue
		if p.distance_to(battle_lane(0.0)) < reach + 15.0:
			continue
		if hm and TownPlan._slope_under(hm, h) > 2.5:
			continue
		return h
	return {}

static func chief_row_standing(beat: int) -> bool:
	return beat >= Tale.HARVEST and beat < Tale.NEW_ROW

## The Old Grange, on the way from Bywater up to Hobbiton: a great old stone barn, pulled down by
## the Chief's Men from the summer Bagshot Row is emptied and its place taken by rows of tarred
## sheds, cleared away in the spring of 3020. {pos, size (the grange's), facing}.
const GRANGE_SIZE := Vector2(17.0, 8.5)
const GRANGE_SHEDS := 3              # rows of sheds where it stood
const GRANGE_SHED_SIZE := Vector2(15.0, 3.6)
static func old_grange(hm: HeightMap) -> Dictionary:
	var a := WorldLayout.BYWATER
	var b := WorldLayout.HOBBITON
	var dir := (b - a).normalized()
	var side := Vector2(dir.y, -dir.x)
	var houses: Array = cottages(hm, "bywater") + cottages(hm, "hobbiton")
	var site := mill_site(hm)
	for t: float in [0.55, 0.45, 0.65, 0.35, 0.75]:
		for off: float in [30.0, -30.0, 45.0, -45.0]:
			var p := a.lerp(b, t) + side * off
			var h := {"pos": p, "size": GRANGE_SIZE + Vector2(4.0, 12.0), "facing": atan2(dir.x, dir.y)}
			var reach := (h.size as Vector2).length() * 0.5
			if houses.any(func(c): return p.distance_to(c.pos) < reach + (c.size as Vector2).length() * 0.5 + 6.0):
				continue
			if holes().any(func(hh): return p.distance_to(hh.pos) < reach + float(hh.width) + 12.0):
				continue
			if not site.is_empty() and p.distance_to(site.pos) < reach + 20.0:
				continue
			if WorldLayout.road_distance(p) < reach + 10.0 or WorldLayout.water_closest(p).x < reach + 10.0:
				continue
			if p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS + reach + 10.0:
				continue
			if p.distance_to(party_tree()) < reach + 25.0 or p.distance_to(bag_end()) < 80.0:
				continue
			if hm and TownPlan._slope_under(hm, h) > 2.5:
				continue
			return {"pos": p, "size": GRANGE_SIZE, "facing": atan2(dir.x, dir.y)}
	return {}

## What stands at the Old Grange at a beat: 0 the grange, 1 rows of tarred sheds, 2 nothing.
static func grange_stage(beat: int) -> int:
	if beat >= Tale.NEW_ROW:
		return 2
	return 1 if beat >= Tale.ROW else 0

## The cottage down the lane from Bagshot Row where old Gamgee spent the bad year: the Hobbiton
## house nearest Number Three.
static func gaffer_cottage(hm: HeightMap) -> Dictionary:
	var gh: Vector2 = gaffer_hole().pos
	var best := {}
	for c: Dictionary in cottages(hm, "hobbiton"):
		if c.kind == "house" and (best.is_empty() or gh.distance_to(c.pos) < gh.distance_to(best.pos)):
			best = c
	return best

## His chair, tools and seed potatoes, set out by that cottage's door to go home.
static func new_row_things(hm: HeightMap) -> Array:
	var c := gaffer_cottage(hm)
	return [before_house(c, 1.2, -1.0), before_house(c, 1.4, -2.0), before_house(c, 1.0, -2.9)]

## Hedges along both sides of the lane from the Road up into Bywater (the battle's lane), every
## 0.6 m, stopping short of the Road, any house and the water. Points on the ground.
const LANE_HEDGE_SIDE := 4.5    # metres from the lane's middle
static func lane_hedges(hm: HeightMap) -> Array:
	var houses: Array = cottages(hm, "bywater")
	var r := WorldLayout.road_at(WorldLayout.road_along(WorldLayout.BYWATER))
	var n := int(r.distance_to(WorldLayout.BYWATER) * 0.75 / 0.6)
	var out: Array = []
	for i in n:
		var t := float(i) * 0.6 / r.distance_to(WorldLayout.BYWATER)
		for sd: float in [-1.0, 1.0]:
			var p := battle_lane(t, sd * LANE_HEDGE_SIDE)
			if WorldLayout.road_distance(p) < WorldLayout.road_half_width(p) + 3.0:
				continue
			if WorldLayout.water_closest(p).x < WorldLayout.WATER_WIDTH + 2.0 or p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS + 3.0:
				continue
			if houses.any(func(h): return p.distance_to(h.pos) < (h.size as Vector2).length() * 0.5 + 2.5):
				continue
			out.append(p)
	return out

## The stumps of the trees the Men felled along the Bywater lane, outside the hedges, where Sam's
## saplings go in the spring. Clear of the battle's archers.
static func lane_stumps() -> Array:
	var out: Array = []
	for e: Array in [[0.12, 1.0], [0.2, -1.0], [0.56, 1.0], [0.64, -1.0], [0.72, 1.0]]:
		out.append(battle_lane(float(e[0]), float(e[1]) * (LANE_HEDGE_SIDE + 2.0)))
	return out

## Sam and Rose's wedding (Tale.WEDDING, 1 May 3020). The three wedding things set out by Farmer
## Cotton's door to be carried up to the Party Field, and where Rosie stands among her baskets.
static func wedding_things(hm: HeightMap) -> Array:
	var h := cotton_farm(hm)
	return [before_house(h, 1.0, 2.0), before_house(h, 1.2, 2.9), before_house(h, 1.6, 2.4)]

static func rosie_spot(hm: HeightMap) -> Vector2:
	return before_house(cotton_farm(hm), 2.4, 2.6)

## The wedding feast in the Party Field, round the young mallorn: long tables south of it
## ([offset from the tree, turn]), where the folk stand ([id or "", offset, facing offset]),
## and how near counts as at the field.
const WEDDING_TABLES := [[Vector2(-6.5, 8.0), 0.25], [Vector2(0.0, 10.0), 0.0], [Vector2(6.5, 8.0), -0.25]]
const WEDDING_FOLK := [
	["sam_home", Vector2(0.6, 2.4)], ["rosie", Vector2(-0.6, 2.4)],
	["gaffer", Vector2(3.0, 4.2)], ["cotton", Vector2(-3.2, 4.4)], ["frodo_home", Vector2(4.6, 5.8)],
	["merry_home", Vector2(-5.4, 5.2)], ["pippin_home", Vector2(-4.4, 6.0)],
	["", Vector2(-8.0, 6.2)], ["", Vector2(-5.0, 10.4)], ["", Vector2(-1.5, 12.0)], ["", Vector2(2.0, 12.2)],
	["", Vector2(5.4, 10.6)], ["", Vector2(8.4, 6.4)], ["", Vector2(-2.0, 7.4)], ["", Vector2(2.2, 7.6)],
]
const WEDDING_NEAR := 45.0

static func wedding_tables() -> Array:
	var t := party_tree()
	return WEDDING_TABLES.map(func(e): return [t + (e[0] as Vector2), float(e[1])])

## [id, where, facing towards]: each looks towards the bride and groom (the pair look south, out over the field).
static func wedding_folk() -> Array:
	var t := party_tree()
	var pair := t + Vector2(0.0, 2.4)
	var out := []
	for e: Array in WEDDING_FOLK:
		var p: Vector2 = t + (e[1] as Vector2)
		var look := Vector2(0, 1) if String(e[0]) in ["sam_home", "rosie"] else (pair - p)
		out.append([String(e[0]), p, atan2(look.x, look.y)])
	return out

## The tables stand from the day the wedding things are carried up until the wedding is over.
static func wedding_tables_up(beat: int, carried: bool, done: bool) -> bool:
	return (carried or beat >= Tale.WEDDING) and not done

## The year of plenty (Tale.PLENTY, 22 September 3020): three baskets of apples under Farmer
## Cotton's trees, to be carried into his store; and the young trees along the lane grown tall.
static func plenty_baskets(hm: HeightMap) -> Array:
	var h := cotton_farm(hm)
	return [before_house(h, 2.6, -1.0), before_house(h, 3.0, -2.1), before_house(h, 3.6, -1.4)]

## How tall Sam's young trees stand: just planted in the spring, grown past the hedges by the harvest.
static func sapling_scale(beat: int) -> float:
	return 3.0 if beat >= Tale.PLENTY else 1.0

## Seed for the Sowing, the Cotton lads' way: asked for at the Green Dragon, they start their fight
## by the pool by day (8 to 19), once the hero is near the shed (under 30 m) and unseen by its guard.
const LADS_NEAR := 30.0
static func lads_start(flags: Dictionary, hour: float, hero_to_shed: float, guard_alerted: bool) -> bool:
	return flags.has("seed_lads") and not flags.has("seed_drawn_off") and not flags.has("seed_bribed") \
		and hour >= 8.0 and hour < 19.0 and hero_to_shed < LADS_NEAR and not guard_alerted

## Where the lads roll in the reeds: the pool's edge, on the shed's side.
static func lads_spot(shed: Dictionary) -> Vector2:
	var pool := WorldLayout.BYWATER_POOL
	return pool + ((shed.pos as Vector2) - pool).normalized().rotated(0.5) * (WorldLayout.BYWATER_POOL_RADIUS + 2.0)

## The Gatherers' Share: a Gatherer who is watching (alerted) when a sack goes by catches the hero,
## unless Rosie is keeping him talking, or he has been paid; once caught, it is pay or fight.
static func harvest_caught(flags: Dictionary, gatherer_watching: bool) -> bool:
	return gatherer_watching and not flags.has("harvest_rosie") and not flags.has("harvest_bribed") and not flags.has("harvest_caught")

## Rosie on the farm's step (a little to the side of her father at the gate), until she goes to talk.
static func harvest_rosie_spot(hm: HeightMap, _talking: bool) -> Vector2:
	var h := cotton_farm(hm)
	var f := float(h.facing)
	return cotton_spot(hm) + Vector2(cos(f), -sin(f)) * 3.0

## Bows for Bywater, Jolly Cotton's way: his father's hay-wain loading at the bottom of the lane,
## below the Man who searches it, by day in the ARMS beat. [wain spot, yaw along the lane].
static func hay_wain() -> Array:
	var r := WorldLayout.road_at(WorldLayout.road_along(WorldLayout.BYWATER))
	var up := WorldLayout.BYWATER - r
	return [battle_lane(0.4, 2.2), atan2(up.x, up.y)]

static func jolly_spot() -> Vector2:
	var w: Array = hay_wain()
	return (w[0] as Vector2) + Vector2(cos(float(w[1])), -sin(float(w[1]))) * 1.6

## Bagshot Row, the neighbours' way: the three nearest doors on the Hill to Number Three (Daddy
## Twofoot, old Noakes, the Proudfoots), knocked on one by one; then they stand on the slope.
static func row_neighbour_doors(hm: HeightMap) -> Array:
	var g: Vector2 = gaffer_hole().pos
	var houses: Array = cottages(hm, "hobbiton").filter(func(c: Dictionary) -> bool: return c.kind == "house")
	houses.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return g.distance_to(a.pos) < g.distance_to(b.pos))
	var out: Array = []
	for k in mini(3, houses.size()):
		out.append(before_house(houses[k], 0.7))
	return out

## Where the neighbours stand, on the slope before the Row, facing down at the foreman.
static func row_neighbour_spots() -> Array:
	var r := bagshot_row()
	return [before_door(r[1], 5.5, 0.6), before_door(r[2], 5.0, -1.4), before_door(r[2], 5.8, 1.6)]

## Word to Buckland, the dogs' way: the gate of Maggot's dogs' yard, round behind his house from
## the lane (the side away from the watchers' camp), where they are shut in by day.
static func maggot_dogs_gate(hm: HeightMap) -> Vector2:
	var farm := cottages(hm, "bamfurlong")
	var m: Vector2 = maggot_spot(hm)[0]
	if farm.is_empty():
		return m
	var h: Dictionary = farm[0]
	var back := Vector2(sin(float(h.facing)), cos(float(h.facing))) * -1.0
	return (h.pos as Vector2) + back * ((h.size as Vector2).y * 0.5 + 4.0)

## Lobelia's Umbrella (from the MILL beat until the harvest, by day): at the gate of Bag End.
## [Lobelia, the two Men].
static func lobelia_spots() -> Array:
	var g := bag_end() + Vector2(0.0, 9.0)
	return [g + Vector2(0.0, 1.5), [g + Vector2(-1.3, 2.6), g + Vector2(1.2, 2.8)]]

static func lobelia_time(beat: int, hour: float) -> bool:
	return beat >= Tale.MILL and beat < Tale.HARVEST and hour >= 9.0 and hour < 18.0

## Apples in the Night (the year of plenty, by night): the thin Man at Farmer Cotton's trees, out
## beside the house on the orchard side, with the stooks' side kept clear.
static func apple_thief_spot(hm: HeightMap) -> Vector2:
	var h := cotton_farm(hm)
	return before_house(h, 4.5, -4.5)

static func apple_thief_time(beat: int, hour: float) -> bool:
	return beat >= Tale.PLENTY and beat < Tale.FAREWELL and (hour >= 21.0 or hour < 4.0)
