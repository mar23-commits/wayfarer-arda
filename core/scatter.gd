## Where trees, bushes and stones stand. Deterministic per cell, no nodes.
## Each placement is {kind, variant, pos: Vector3, rot: float, scale: float}.
class_name Scatter
extends RefCounted

const CELL := 256.0

enum Item { OAK, ASH, PINE, SHRUB, BOULDER, MOSSY_ROCKS, STUMP, DEAD_TRUNK }

## Cells along x and z.
static func cell_count() -> Vector2i:
	return Vector2i(int(WorldLayout.EXTENT.x / CELL), int(WorldLayout.EXTENT.y / CELL))

static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(int(floor((p.x - WorldLayout.MIN.x) / CELL)), int(floor((p.y - WorldLayout.MIN.y) / CELL)))

static func _mask_at(mask: Image, p: Vector2) -> Color:
	var px := GroundMask.world_to_px(p)
	var i := clampi(int(px.x), 0, GroundMask.RES_X - 1)
	var j := clampi(int(px.y), 0, GroundMask.RES_Z - 1)
	return mask.get_pixel(i, j)

## True where nothing may grow or lie: the Road and its verges, inside the town and its dike,
## villages, camps, and the Midgewater keeper's yard and plank way.
static func is_kept_clear(p: Vector2) -> bool:
	if p.distance_to(Marsh.hut()) < 14.0 or Marsh.way_distance(p) < Marsh.FIRM + 1.0:
		return true
	if WorldLayout.road_distance(p) < WorldLayout.ROAD_WIDTH * 0.5 + 4.0:
		return true
	if WorldLayout.town_ellipse(p) < 1.12:
		return true
	if VillagePlan.near_village(p) or ShirePlan.near_village(p) or ShirePlan.near_hole(p) or ShirePlan.on_bounds_lane(p):
		return true
	if p.distance_to(WorldLayout.TROLL_CLEARING) < WorldLayout.TROLL_CLEARING_RADIUS:
		return true
	if OldForest.is_clear(p):
		return true
	if WorldLayout.sea_depth(p) > -12.0 or p.distance_to(WorldLayout.MITHLOND) < WorldLayout.MITHLOND_FLAT + 40.0:
		return true
	if p.x < -5600.0 and FarWestPlan.is_kept_clear(p):
		return true
	for t: Vector2 in WorldLayout.ELF_TOWERS:
		if p.distance_to(t) < 14.0:
			return true
	if WildPlaces.on_site(p):   # ruins, huts and cairns in the wilds stand on their own ground
		return true
	if p.x > WorldLayout.RIVENDELL_HOUSE.x - 250.0 and (RivendellPlan.is_grounds(p) or RivendellPlan.path_distance(p) < 3.5):
		return true
	for c: Vector2 in WorldLayout.CAMPS.values():
		if p.distance_to(c) < WorldLayout.CAMP_CLEARING:
			return true
	return false

static func cell(hm: HeightMap, mask: Image, c: Vector2i) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(c.x * 7919, c.y * 104729))
	var ox := c.x * CELL + WorldLayout.MIN.x
	var oz := c.y * CELL + WorldLayout.MIN.y
	var step := 7.0
	var n := int(CELL / step)
	for j in range(n):
		for i in range(n):
			var p := Vector2(ox + (i + rng.randf()) * step, oz + (j + rng.randf()) * step)
			var roll := rng.randf()
			var pick := rng.randf()
			var rot := rng.randf() * TAU
			var scl := rng.randf_range(0.8, 1.25)
			var variant := rng.randi() % 3
			# Most rolls come to nothing whatever the land is like: they are dropped before the slow
			# questions, or the whole land takes minutes to plant instead of seconds.
			var wood := _mask_at(mask, p).b
			if roll >= maxf(0.10, wood * 0.87):
				continue
			var steep := hm.normal(p.x, p.y).y < 0.86          # about 30 degrees
			var y := hm.height(p.x, p.y)
			var item := -1
			if steep and wood > 0.15 and p.x > WorldLayout.RIVENDELL_HIGH.x - 700.0 and WorldLayout.rivendell_gorge(p) > 0.3 and hm.normal(p.x, p.y).y > 0.55:
				# Rivendell's sides are wooded, steep as they are: pines above, broad trees lower down.
				if roll < wood * 0.5:
					item = Item.PINE if pick < smoothstep(WorldLayout.LOUDWATER_LEVEL + 15.0, WorldLayout.LOUDWATER_LEVEL + 50.0, y) else Item.ASH if pick < 0.75 else Item.OAK
			elif steep:
				if roll < 0.10:
					item = Item.BOULDER if pick < 0.5 else Item.MOSSY_ROCKS
			elif roll < wood * 0.62:
				if pick < 0.42:
					item = Item.OAK
				elif pick < 0.7:
					item = Item.ASH
				elif pick < 0.94:
					item = Item.PINE
				elif pick < 0.97:
					item = Item.STUMP
				else:
					item = Item.DEAD_TRUNK
			elif roll < wood * 0.62 + wood * 0.25:
				item = Item.SHRUB if pick >= 0.6 else -1   # ferns and litter: world/grass_field.gd
			elif roll < 0.0015:
				# A lone tree in the fields.
				item = Item.OAK if pick < 0.7 else Item.ASH
			elif roll < 0.014 and wood > 0.05:
				item = Item.SHRUB
			elif roll < 0.017:
				item = Item.BOULDER
			if is_tree(item):   # its variant is its age: one drawn shape for each kind and age
				variant = age_at(wood, fposmod(rot * 57.3 + scl * 13.7, 1.0))
			if item >= 0 and not is_kept_clear(p):
				out.append({"kind": item, "variant": variant, "pos": Vector3(p.x, y, p.y), "rot": rot, "scale": scl})
	return out

## A tree's age (TreeFactory.Age: 0 sapling, 1 young, 2 grown, 3 old), by how deep in the wood it
## stands: young growth at the wood's edge, old trees in its heart. In the open fields the lone
## trees are grown or old. `luck` runs from 0 to 1.
const AGES_DEEP := [0.2, 0.5, 0.86]    # the share up to and with saplings, young, grown trees
const AGES_EDGE := [0.3, 0.72, 0.95]
const AGES_FIELD := [0.05, 0.25, 0.7]
static func age_at(wood: float, luck: float) -> int:
	var shares: Array = AGES_FIELD if wood < 0.05 else (AGES_EDGE if wood < 0.5 else AGES_DEEP)
	for age in 3:
		if luck < float(shares[age]):
			return age
	return 3

static func is_tree(kind: int) -> bool:
	return kind == Item.OAK or kind == Item.ASH or kind == Item.PINE

## How wide the solid part of a placement is at the ground (a trunk, a rock), for collisions; 0 for
## things you walk through (shrubs, saplings). Trunks match TreeFactory.HABIT (radius x 1.25).
const TRUNKS := {
	Item.OAK: [0.0, 0.14, 0.62, 1.06],
	Item.ASH: [0.0, 0.13, 0.38, 0.56],
	Item.PINE: [0.0, 0.13, 0.34, 0.5],
}
static func solid_radius(kind: int, scale: float, age := 2) -> float:
	if TRUNKS.has(kind):
		return float(TRUNKS[kind][age]) * scale
	match kind:
		Item.BOULDER:
			return 0.7 * scale
		Item.MOSSY_ROCKS:
			return 0.6 * scale
		Item.STUMP:
			return 0.3 * scale
	return 0.0
