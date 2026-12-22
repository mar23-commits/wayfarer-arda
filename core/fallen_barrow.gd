## The barrow with the fallen door-stone (Nob's tale, our own): the nearest of the barrows to the
## Road, at the north end of the Barrow-downs. Its door faces north, toward the Road; the stone
## that shut it lies fallen in front. Not the barrow the four hobbits were taken to (that one is
## left alone). Pure data, no nodes: world/fallen_barrow_door.gd builds the outside, and
## InsidePlan.barrow() is the passage and chamber within.
class_name FallenBarrow
extends RefCounted

## The mound (one of WorldLayout.BARROWS: a 16 m scale dome, 4.5 m high, made by TerrainHeight).
const MOUND := Vector2(-660.0, 960.0)
## The door: this far out from the mound's middle, at its foot.
const DOOR_OUT := 14.5
## House facing (fwd = (sin f, cos f)): PI faces north, toward the Road.
const FACING := PI
## The doorway: the gap between the two standing stones, and its height.
const GAP := 1.3
const GAP_HIGH := 1.75

## The barrow gold, taken, keeps its cold: while it is in your pack, at night your strength runs
## lower (health_max); laid back at the barrow, the cold lets go.
const COLD_HEALTH_MAX := 80.0
static func cold_night(hour: float) -> bool:
	return hour >= 20.0 or hour < 5.0

static func health_max(flags: Dictionary, hour: float) -> float:
	if flags.has("barrow_took") and not flags.has("barrow_given_back") and cold_night(hour):
		return COLD_HEALTH_MAX
	return 100.0

static func forward() -> Vector2:
	return Vector2(sin(FACING), cos(FACING))

## The middle of the doorway, on the ground (x, z).
static func door() -> Vector2:
	return MOUND + forward() * DOOR_OUT

## Where the fallen door-stone lies: just out in front, a little to one side.
static func fallen_stone() -> Vector2:
	var right := Vector2(cos(FACING), -sin(FACING))
	return door() + forward() * 1.9 + right * 0.5

## Where you come out: two paces in front of the doorway, clear of the fallen stone.
static func outside() -> Vector2:
	var right := Vector2(cos(FACING), -sin(FACING))
	return door() + forward() * 2.6 - right * 1.4

## The house dict the inside hangs under (InsidePlan.frame_under, Inside.outside_point).
static func house(hm: HeightMap) -> Dictionary:
	var o := outside()
	return {"pos": door(), "facing": FACING, "size": Vector2(GAP, 1.0), "kind": "barrow",
		"out": Vector3(o.x, hm.height(o.x, o.y), o.y)}

## Nobody goes in by night (the wights walk the downs in the dark).
static func open_at(hour: float) -> bool:
	return hour >= 7.0 and hour < 17.5

## A standing stone on the crown of every barrow on the downs (this one too): [{at, yaw, high}],
## seeded per barrow so each leans its own way and none changes between runs.
static func crown_stones() -> Array:
	var out: Array = []
	for i in WorldLayout.BARROWS.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 5501 + i * 31
		out.append({"at": WorldLayout.BARROWS[i] as Vector2, "yaw": rng.randf() * PI, "high": rng.randf_range(2.6, 3.6),
			"lean": Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06))})
	return out
