## 25 December: the Company sets out from Rivendell at dusk, as a guest of the house sees it from
## the terrace. Nine walkers and a laden pony come down from the porch, cross the narrow bridge
## and go away south down the valley's west side, into the dark. The hero only watches; nothing
## here lets the hero go with them. Pure rules: testable headless.
class_name Company
extends RefCounted

## Who walks, in order, and how far behind the first each one is (metres along the way). The
## wizard leads; the pony walks by the gardener, who leads it.
const WALKERS := [["gandalf", 0.0], ["strider", 2.2], ["frodo", 4.4], ["sam", 6.4], ["bill", 7.6],
	["merry", 9.6], ["pippin", 11.2], ["boromir", 13.4], ["legolas", 15.6], ["gimli", 17.8]]
const PACE := 1.25              # m/s: a steady walk, the start of a long road
const SETS_OUT := 15.25         # the hour they come out (dusk in late December: the sun sets near 15:45)
const OUT_OF_SIGHT := 420.0     # metres down the way: gone into the dusk

## The narrow bridge below the house (world/rivendell.gd), its two ends.
static func bridge_z() -> float:
	return WorldLayout.RIVENDELL_HOUSE.y + 30.0

static func bridge_half() -> float:
	return WorldLayout.LOUDWATER_WIDTH * 0.5 + 6.0

static func bridge_east() -> Vector2:
	return Vector2(WorldLayout.loudwater_x(bridge_z()) + bridge_half() - 1.0, bridge_z())

static func bridge_west() -> Vector2:
	return Vector2(WorldLayout.loudwater_x(bridge_z()) - bridge_half() + 1.0, bridge_z())

static func on_bridge(p: Vector2) -> bool:
	return absf(p.y - bridge_z()) < 1.2 and p.x > bridge_west().x - 1.5 and p.x < bridge_east().x + 1.5

## Their way: from the foot of the porch steps across the terrace, down to the bridge, over it,
## and south along the valley's west side toward the Ford. Points on the ground (x, z).
static func way(steps: Vector2, terrace_front: Vector2) -> Array:
	var pts: Array = [steps, terrace_front]
	var e := bridge_east()
	pts.append(terrace_front.lerp(e + Vector2(5.0, 0.0), 0.5))
	pts.append(e + Vector2(5.0, 0.0))
	pts.append(e)
	pts.append(bridge_west())
	pts.append(bridge_west() + Vector2(-6.0, 0.0))
	var z := bridge_z() + 30.0
	while z < bridge_z() + 600.0:
		pts.append(Vector2(WorldLayout.loudwater_x(z) - WorldLayout.LOUDWATER_WIDTH * 0.5 - 14.0, z))
		z += 40.0
	return pts

## How far along the way the first walker is t seconds after they come out.
static func lead_s(t: float) -> float:
	return maxf(0.0, t) * PACE

static func gone(t: float) -> bool:
	var last: float = WALKERS[WALKERS.size() - 1][1]
	return lead_s(t) - last > OUT_OF_SIGHT
