## Travellers on the East Road, so it is not empty between Bree and the Last Bridge (and on to the
## Brandywine): dwarves of the Blue Mountains walking west, a Bree-land peddler with his pack, a
## Ranger going about his business. They come along the Road towards the hero, out of sight, now
## and then, pass by and go on. Pure rules, no nodes: testable headless.
class_name RoadFolk
extends RefCounted

## [talk id (the one who talks), the others walking with them, metres a second].
const KINDS := [
	["road_dwarf", ["road_dwarf_2"], 1.15],
	["road_peddler", [], 1.05],
	["road_ranger", [], 1.4],
]
const EVERY := 140.0          # seconds of walking the Road between one meeting and the next
const MEET_AT := 190.0        # metres along the Road from the hero where they come into the world
const GONE_AT := 240.0        # and where they leave it
const STEP_BACK := 1.9        # each companion walks this far behind the last
const SIDE := 1.1             # and a little to one side

## True where travellers may walk: on the Road in the wilds, from the Brandywine Bridge to the
## Last Bridge, but not in Bree town (Bree has its own folk) nor on a bridge's deck.
static func on_their_road(p: Vector2) -> bool:
	if WorldLayout.road_distance(p) > 40.0:
		return false
	if WorldLayout.town_ellipse(p) < 1.5:
		return false
	if p.x < WorldLayout.brandywine_x(p.y) + WorldLayout.BRANDYWINE_WIDTH * 0.5 + 60.0:
		return false
	if p.x > WorldLayout.river_x(p.y) - WorldLayout.RIVER_WIDTH * 0.5 - 60.0:
		return false
	return true

## Where a member walks: `lead` is the leader's distance along the Road, `dir` +1 east / -1 west;
## member k walks k steps behind and to the side. Returns [position, unit way of walking].
static func place(lead: float, dir: float, k: int) -> Array:
	var s := lead - dir * STEP_BACK * k
	var a := WorldLayout.road_at(s)
	var b := WorldLayout.road_at(s + dir * 2.0)
	var way := (b - a).normalized()
	var right := Vector2(-way.y, way.x)
	return [a + right * (SIDE * 0.5 + (SIDE if k % 2 == 1 else 0.0)), way]

## Which kind comes next: they take turns.
static func kind(n: int) -> Array:
	return KINDS[n % KINDS.size()]
