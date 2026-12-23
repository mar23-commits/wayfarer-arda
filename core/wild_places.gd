## Small places in the wilds between the Brandywine and Rivendell, so the long empty miles have
## something in them: ruins of the old North-kingdom on hilltops (towers, a keep, steadings
## nobody has farmed for an age), and the few folk who live out there now (a woodcutter, a
## shepherd), with lesser things scattered between (cairns, broken field walls, roofless huts,
## old hunters' lean-tos, worn milestones by the Road). Pure rules, no nodes: testable headless.
##
## Every site keeps clear of the Road, the rivers, the towns and villages, the marsh, the Old
## Forest and the Barrow-downs (another part of the game), the story's own places, and each other.
class_name WildPlaces
extends RefCounted

## Named places, on the compass once found: [id, name, kind (Places kind), site kind, pos, facing].
## Chosen by a search of the baked land (hilltops for towers, level ground for houses); test-checked.
const NAMED := [
	["north_tower", "the old watch-tower", "ruin", "tower", Vector2(3233.0, -617.0), 0.4],
	["lone_tower", "the broken tower", "ruin", "tower", Vector2(4720.0, -450.0), 2.1],
	["trollshaw_keep", "the ruined keep", "ruin", "keep", Vector2(6065.0, 375.0), 3.6],
	["lone_steading", "the fallen steading", "ruin", "steading", Vector2(3845.0, 315.0), 1.2],
	["bree_steading", "the empty farm", "ruin", "steading", Vector2(-930.0, -405.0), 5.0],
	["woodcutter", "the woodcutter's hut", "camp", "shack", Vector2(560.0, -1010.0), 2.6],
	["shepherd", "the shepherd's hut", "camp", "fold", Vector2(1465.0, 1465.0), 0.9],
	["old_bridge", "the old bridge", "ruin", "old_bridge", Vector2(5334.6, 600.0), 0.0],
	# The far west, beyond the Shire's last farms: a beacon of the old kingdom on the Far Downs'
	# crest, and a steading south of the Road that nobody has farmed since the plague years.
	["far_beacon", "the fallen beacon", "ruin", "tower", Vector2(-6580.0, -680.0), 0.8],
	["downs_steading", "the lonely steading", "ruin", "steading", Vector2(-7160.0, 640.0), 2.4],
	# The Furrows' farm, on the Tower Hills' lower slope below their fold (core/far_west_plan.gd).
	["furrow_farm", "the Furrows' farm", "camp", "farm", FarWestPlan.FARM, 0.0],
]
## Sites that stand in or over water, by their nature (not held to `is_wild`, which keeps the
## rest away from rivers): the broken piers of an older bridge over the Hoarwell, south of the
## Last Bridge, its stream centred on the site.
const IN_WATER := ["old_bridge"]

## The kinds of lesser site, with how much room each needs (radius, metres).
const MINOR_ROOM := {"cairn": 4.0, "wall": 14.0, "hut_ruin": 7.0, "lean_to": 6.0}
const MILESTONE_EVERY := 900.0     # metres along the Road
const MILESTONE_OFF := 6.0         # off the Road's edge
const ROOM := {"tower": 16.0, "keep": 24.0, "steading": 18.0, "shack": 14.0, "fold": 18.0, "old_bridge": 26.0, "farm": 20.0}
const SPACING := 160.0             # lesser sites keep this far from any other site
const GRID := 256.0                # one try at a lesser site per cell of this size

## True where a site of radius r may stand: the wilds east of the Brandywine and west of the
## Loudwater's valley, clear of everything that is already somewhere.
static func is_wild(p: Vector2, r: float) -> bool:
	if in_far_west(p):
		return _far_wild(p, r)
	if p.x < WorldLayout.brandywine_x(p.y) + WorldLayout.BRANDYWINE_WIDTH * 0.5 + 80.0 + r:
		return false
	if p.x > WorldLayout.loudwater_x(p.y) - WorldLayout.LOUDWATER_VALLEY - r:
		return false
	var m := 40.0
	if p.x < WorldLayout.MIN.x + m or p.y < WorldLayout.MIN.y + m or p.x > WorldLayout.MAX.x - m or p.y > WorldLayout.MAX.y - m:
		return false
	if WorldLayout.road_distance(p) < 30.0 + r:
		return false
	if WorldLayout.greenway_distance(p) < 20.0 + r:
		return false
	if WorldLayout.river_distance(p) < WorldLayout.RIVER_WIDTH * 0.5 + 40.0 + r:
		return false
	if WorldLayout.town_ellipse(p) < 1.6:
		return false
	if WorldLayout.in_buckland(p) or p.x < WorldLayout.high_hay_x(p.y) + 60.0 and p.y > WorldLayout.BUCKLAND_Z.x - 60.0 and p.y < WorldLayout.BUCKLAND_Z.y + 60.0:
		return false
	if VillagePlan.near_village(p) or WorldLayout.marsh(p) > 0.0 or ((p - WorldLayout.MIDGEWATER) / WorldLayout.MIDGEWATER_RADII).length() < 1.15:
		return false
	# The Old Forest and the Barrow-downs are another part of the game's work: kept out of.
	if ((p - WorldLayout.OLD_FOREST) / WorldLayout.OLD_FOREST_RADII).length() < 1.25:
		return false
	if ((p - WorldLayout.BARROW_DOWNS) / WorldLayout.BARROW_DOWNS_RADII).length() < 1.2:
		return false
	# The story's places.
	var keep_off := [[WorldLayout.WEATHERTOP, WorldLayout.WEATHERTOP_RADIUS + 60.0], [WorldLayout.WEATHERTOP_DELL, 120.0],
		[WorldLayout.FORSAKEN_INN, 140.0], [WorldLayout.TROLL_CLEARING, 200.0], [WorldLayout.wolf_den(), 160.0],
		[WorldLayout.LAST_BRIDGE, 220.0], [WorldLayout.ford(), 300.0], [Marsh.hut(), 120.0]]
	for c: Vector2 in WorldLayout.CAMPS.values():
		keep_off.append([c, WorldLayout.CAMP_CLEARING + 100.0])
	for k: Array in keep_off:
		if p.distance_to(k[0]) < float(k[1]) + r:
			return false
	return true

## The far west (the Far Downs, the Tower Hills and the land down to the Gulf) is wild too, west of
## the Shire's last farms: the same kinds of site, by the same rule, kept off the Road, the shore,
## the Havens, the Elf-towers and the far west's own story places.
const FAR_WEST_X := -5700.0
static func in_far_west(p: Vector2) -> bool:
	return p.x < FAR_WEST_X

static func _far_wild(p: Vector2, r: float) -> bool:
	var m := 40.0
	if p.x < WorldLayout.MIN.x + m or p.y < WorldLayout.MIN.y + m or p.y > WorldLayout.MAX.y - m:
		return false
	if WorldLayout.sea_depth(p) > -150.0 - r:
		return false
	if WorldLayout.road_distance(p) < 30.0 + r:
		return false
	if p.distance_to(WorldLayout.MITHLOND) < 520.0 + r:
		return false
	for t: Vector2 in WorldLayout.ELF_TOWERS:
		if p.distance_to(t) < 80.0 + r:
			return false
	var keep_off := [[FarWestPlan.camp(), 120.0], [FarWestPlan.caravan(), 60.0], [FarWestPlan.FOLD, 60.0],
		[FarWestPlan.slip(), 60.0]]
	for k: Array in keep_off:
		if p.distance_to(k[0]) < float(k[1]) + r:
			return false
	return true

## Every site: [{id, kind, pos, facing, name ("" for lesser ones), room}]. Deterministic.
static var _cache: Array = []
static func sites() -> Array:
	if not _cache.is_empty():
		return _cache
	var out: Array = []
	for n: Array in NAMED:
		out.append({"id": n[0], "name": n[1], "kind": n[3], "pos": n[4], "facing": n[5], "room": ROOM[n[3]]})
	# Lesser sites: at most one per cell, where the cell's try lands on wild ground with room.
	var kinds := ["cairn", "cairn", "wall", "wall", "hut_ruin", "hut_ruin", "lean_to"]
	var cx := int(WorldLayout.EXTENT.x / GRID)
	var cz := int(WorldLayout.EXTENT.y / GRID)
	for gx in cx:
		for gz in cz:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector2i(gx * 3019 + 7, gz * 1418 + 3))
			if rng.randf() > 0.55:
				continue
			var p := WorldLayout.MIN + Vector2((gx + rng.randf_range(0.15, 0.85)) * GRID, (gz + rng.randf_range(0.15, 0.85)) * GRID)
			var kind: String = kinds[rng.randi() % kinds.size()]
			var room: float = MINOR_ROOM[kind]
			if not is_wild(p, room):
				continue
			if out.any(func(s): return p.distance_to(s.pos) < SPACING + float(s.room)):
				continue
			out.append({"id": "%s_%d_%d" % [kind, gx, gz], "kind": kind, "pos": p, "facing": rng.randf() * TAU, "name": "", "room": room})
	# Milestones beside the Road, east of Bree to the Last Bridge: the old kings' road was measured.
	var s := MILESTONE_EVERY * 0.5
	var bree_along := WorldLayout.road_along(WorldLayout.TOWN_CENTRE)
	var bridge_along := WorldLayout.road_along(WorldLayout.LAST_BRIDGE)
	var k := 0
	s = bree_along + 700.0
	while s < bridge_along - 300.0:
		var a := WorldLayout.road_at(s)
		var b := WorldLayout.road_at(s + 4.0)
		var along := (b - a).normalized()
		var side := Vector2(-along.y, along.x) * (1.0 if k % 2 == 0 else -1.0)
		var p := a + side * (WorldLayout.road_half_width(a) + MILESTONE_OFF)
		if WorldLayout.marsh(p) <= 0.0 and WorldLayout.river_distance(p) > 60.0 and p.distance_to(WorldLayout.FORSAKEN_INN) > 60.0:
			out.append({"id": "milestone_%d" % k, "kind": "milestone", "pos": p, "facing": atan2(-side.x, -side.y), "name": "", "room": 1.5})
		k += 1
		s += MILESTONE_EVERY
	_cache = out
	return out

## Sites by Scatter cell, so trees and stones keep off them cheaply.
static var _by_cell: Dictionary = {}
static func _index() -> Dictionary:
	if _by_cell.is_empty():
		for st: Dictionary in sites():
			var c := Scatter.cell_of(st.pos)
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var key := c + Vector2i(dx, dz)
					if not _by_cell.has(key):
						_by_cell[key] = []
					(_by_cell[key] as Array).append(st)
	return _by_cell

## True on a site's own ground (no tree grows there, nor boulder lies).
static func on_site(p: Vector2) -> bool:
	var list: Array = _index().get(Scatter.cell_of(p), [])
	for st: Dictionary in list:
		if p.distance_to(st.pos) < float(st.room):
			return true
	return false

## The named sites for the compass (core/places.gd).
static func places() -> Array:
	var out: Array = []
	for n: Array in NAMED:
		out.append({"id": n[0], "name": n[1], "kind": n[2], "pos": n[4], "found_within": 45.0})
	return out

## What searching a site finds, once: a few old coins, or nothing but a thought. [gold, words]
static func find(id: String, kind: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	match kind:
		"old_bridge":
			return [rng.randi_range(2, 4), "Between two fallen stones at the foot of the old pier, where the water has left them, a few coins green with age."]
		"tower", "keep":
			return [rng.randi_range(3, 6), "Under a fallen stone, where a hearth once was, a handful of old coins, worn smooth, stamped with a crown and a star."]
		"steading":
			return [rng.randi_range(1, 3), "In the ashes of the old hearth, a few coins somebody hid and never came back for."]
		"hut_ruin":
			if rng.randf() < 0.5:
				return [rng.randi_range(1, 2), "Wedged in a crack of the wall, a couple of coins in a rotten purse."]
			return [0, "Nettles, a broken pot and the bones of a bird. Nobody has lived here for a long time."]
	return [0, ""]

## A spot in a site's own frame (x right, z out of its front) in the world.
static func to_world(site: Dictionary, local: Vector2) -> Vector2:
	var f := float(site.facing)
	return (site.pos as Vector2) + Vector2(local.x * cos(f) + local.y * sin(f), -local.x * sin(f) + local.y * cos(f))

## The Ranger's Cache: a little cairn of newer stones inside the old watch-tower's ring, just out
## from its doorway, where a Ranger hid his pack before riding south (in the site's own frame).
const RANGER_CACHE_SITE := "north_tower"
const RANGER_CACHE := Vector2(1.6, 7.6)
static func ranger_cache() -> Vector2:
	return to_world(named(RANGER_CACHE_SITE), RANGER_CACHE)

static func named(id: String) -> Dictionary:
	for s: Dictionary in sites():
		if s.id == id:
			return s
	return {}

## The folk who live out here: [person id, site id, where they stand in the site's frame by day,
## the hours they are out]. The woodcutter at his chopping block; the shepherd by his fold.
const FOLK := [["woodcutter", "woodcutter", Vector2(1.6, 2.4), 6.5, 20.0], ["shepherd", "shepherd", Vector2(-1.8, 2.8), 5.5, 21.0]]
