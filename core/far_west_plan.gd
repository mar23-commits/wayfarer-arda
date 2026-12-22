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
	return p.distance_to(camp()) < CAMP_CLEAR or p.distance_to(caravan()) < 10.0 or p.distance_to(FOLD) < FOLD_RADIUS + 6.0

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
