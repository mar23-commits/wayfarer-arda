## The last ship (Tale.FAREWELL and Tale.HAVENS, 21 and 29 September 3021): where folk stand at Bag
## End's gate as Frodo and Sam ride out, where the ride west brings the hero, and who stands where
## on the long quay at the Grey Havens. Pure data: testable headless.
class_name HavensPlan
extends RefCounted

const NEAR_BAG_END := 30.0
const NEAR_HAVENS := 260.0
const RIDE_DAYS := 8           # the ride from Hobbiton to the Havens, taken as a rest

## Frodo and Sam with their ponies at Bag End's gate, and where Merry comes up the Hill.
static func bag_end_gate() -> Vector2:
	return ShirePlan.bag_end() + Vector2(0.0, 9.0)

static func farewell_spots() -> Array:
	var g := bag_end_gate()
	return [["frodo_home", g + Vector2(-1.2, 0.0)], ["sam_home", g + Vector2(1.2, 0.3)], ["merry_home", g + Vector2(0.5, 6.0)]]

## The long quay's middle line, `out` metres out from the shore, `side` metres south of it.
static func on_quay(out: float, side := 0.0) -> Vector2:
	var z := WorldLayout.MITHLOND.y
	return Vector2(WorldLayout.coast_x(z) - out, z + side)

## Where the ride west ends: on the Road at the Havens' gate, looking down to the quays.
static func ride_end() -> Vector2:
	return WorldLayout.road_at(WorldLayout.road_along(WorldLayout.MITHLOND) + 70.0)

## [id, where, who talks] on the long quay by the white ship's gangway; all look at the ship.
static func quay_folk() -> Array:
	return [
		["frodo_home", on_quay(46.0, 2.4), true], ["bilbo", on_quay(43.5, 2.6), false], ["gandalf", on_quay(49.0, 2.2), false],
		["cirdan", on_quay(52.0, 3.0), false], ["elrond", on_quay(40.5, 1.6), false], ["galadriel", on_quay(38.5, 1.8), false],
		["sam_home", on_quay(46.5, 0.6), true], ["merry_home", on_quay(44.0, -0.6), true], ["pippin_home", on_quay(45.5, -1.5), false],
	]

## Those who go aboard when the ship sails.
const SAIL := ["frodo_home", "bilbo", "gandalf", "elrond", "galadriel"]
## How the ship goes: out west down the Gulf, a little north, over `SAIL_TIME` seconds of play.
const SAIL_TIME := 90.0
const SAIL_DISTANCE := 4200.0
static func ship_offset(t: float) -> Vector3:
	var k := clampf(t / SAIL_TIME, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k) * 0.35 + k * 0.65
	return Vector3(-SAIL_DISTANCE * e, 0.0, -SAIL_DISTANCE * 0.12 * e * e)
