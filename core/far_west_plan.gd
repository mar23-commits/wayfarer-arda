## Side quests on the far west's land (core/world_layout.gd FAR_DOWNS, TOWER_HILLS, MITHLOND).
## Dwarves on the Far Downs: a Dwarf caravan for the Blue Mountains, robbed on the Road by a band of
## brigands, who have carried the packs up into the downs. Pure data: testable headless.
class_name FarWestPlan
extends RefCounted

const CARAVAN_SIDE := 9.0        # the broken cart stands this far north of the Road
const CAMP_FROM_ROAD := 430.0    # the brigands' hollow, up in the downs north of the Road
const CAMP_CLEAR := 22.0
const CAMP_ALERT := 26.0         # they see the hero and come on, this near the camp

## Where on the Road the caravan was robbed: the point nearest the Far Downs' middle.
static func caravan_road() -> Vector2:
	return WorldLayout.road_closest(WorldLayout.FAR_DOWNS)[1]

static func caravan() -> Vector2:
	return caravan_road() + Vector2(0.0, -CARAVAN_SIDE)

## The dwarves by their cart: [id, where].
static func caravan_folk() -> Array:
	var c := caravan()
	return [["dwarf_carter", c + Vector2(2.2, 1.0)], ["road_dwarf_2", c + Vector2(-2.4, 1.6)]]

static func camp() -> Vector2:
	return caravan_road() + Vector2(140.0, -CAMP_FROM_ROAD)

## The packs, under a tarpaulin at the camp's edge.
static func packs() -> Vector2:
	return camp() + Vector2(6.0, -5.0)

static func is_kept_clear(p: Vector2) -> bool:
	return p.distance_to(camp()) < CAMP_CLEAR or p.distance_to(caravan()) < 10.0 or p.distance_to(FOLD) < FOLD_RADIUS + 6.0 \
		or p.distance_to(FARM) < FARM_CLEAR or p.distance_to(slip()) < SLIP_CLEAR

## Wolves under the Towers: the Elf who keeps the towers stands at the middle tower's door; the
## Westmarch shepherds' fold lies on the hills' east slope below, and the wolves come down on it from
## the north at dusk, in two rushes.
static func warden() -> Vector2:
	var t: Vector2 = WorldLayout.ELF_TOWERS[1]
	return t + Vector2(1.2, 6.0)

const FOLD := Vector2(-7690.0, -470.0)
const FOLD_RADIUS := 7.0
const FOLD_NEAR := 30.0
static func fold() -> Vector2:
	return FOLD

static func wolves_from(wave: int) -> Vector2:
	return FOLD + Vector2(-20.0 + 40.0 * wave, -70.0)

static func at_dusk(hour: float) -> bool:
	return hour >= 18.0 or hour < 5.0

## The Furrows' farm: the Westmarch shepherds who keep the fold, in a stone cottage on a level shelf
## of the hills' lower slope, its front to the south and the Road. Byre, well and a walled garth.
const FARM := Vector2(-7410.0, -175.0)
const FARM_CLEAR := 22.0
## A spot in the farm's frame (x east, z south, out of its front) in the world.
static func at_farm(local: Vector2) -> Vector2:
	return FARM + local
static func goodwife() -> Vector2:
	return at_farm(Vector2(-3.0, 7.5))

## The Stones of the Beacon: Hending Furrow's cart at the fallen beacon on the Far Downs, where he
## prises out the old dressed stones for a new byre; the carved stone lies apart in the grass.
const BEACON_SITE := "far_beacon"
static func at_beacon(local: Vector2) -> Vector2:
	return WildPlaces.to_world(WildPlaces.named(BEACON_SITE), local)
static func stone_cart() -> Vector2:
	return at_beacon(Vector2(3.2, 15.2))
static func shepherd_at_beacon() -> Vector2:
	return at_beacon(Vector2(0.6, 14.0))
static func carved_stone() -> Vector2:
	return at_beacon(Vector2(-2.4, 14.6))
## After the stones are settled he is home, by his garden gate.
static func shepherd_home() -> Vector2:
	return at_farm(Vector2(2.6, 8.0))
const SHEPHERD_HOURS := Vector2(8.0, 18.5)   # out at the beacon with the cart by day

## The Lad Who Went West: the shipwrights' slip on the shore south of the Havens' quays, a hull on
## its stocks, its bow to the sea; the Shire lad on the shingle watching; his mother at her door at
## the west end of Michel Delving.
const SLIP_SOUTH := 108.0    # metres south of the long quay
const SLIP_IN := 9.0         # metres inland of the shore line
const SLIP_CLEAR := 18.0
static func slip() -> Vector2:
	var z := WorldLayout.MITHLOND.y + SLIP_SOUTH
	return Vector2(WorldLayout.coast_x(z) + SLIP_IN, z)
static func shipwright() -> Vector2:
	return slip() + Vector2(1.5, -3.4)
static func tolly_at_slip() -> Vector2:
	return slip() + Vector2(5.5, 4.0)
## The westmost hole of Michel Delving's row: Mistress Wellbank's.
static func wellbank_hole() -> Dictionary:
	var best := {}
	for h: Dictionary in ShirePlan.holes():
		if h.village == "michel_delving" and h.kind == "hole" and (best.is_empty() or (h.pos as Vector2).x < (best.pos as Vector2).x):
			best = h
	return best
static func wellbank() -> Vector2:
	return ShirePlan.before_door(wellbank_hole(), 2.4, -1.0)
static func tolly_home() -> Vector2:
	return ShirePlan.before_door(wellbank_hole(), 2.6, 1.2)
## He can be gone west from the start until the year of the last ship.
static func sea_longing_open(beat: int) -> bool:
	return beat < Tale.FAREWELL
