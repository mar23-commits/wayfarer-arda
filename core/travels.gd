## The map's rules (spec section 4): the land shows on it only where the hero has been, and they can go
## back on foot to any place they have found. The way there takes the time it takes to walk. No nodes.
class_name Travels
extends RefCounted

const CELL := 128.0             # the map knows the land in squares this wide
const SIGHT := 420.0            # and the hero sees this far round them
const NX := int(WorldLayout.EXTENT.x / CELL)
const NZ := int(WorldLayout.EXTENT.y / CELL)
const PACE := 4.0               # metres a second, the hero's walk (core/hero_motion.gd)
const WINDING := 1.15           # no way runs quite straight
const NEAR := 60.0              # too near to travel to

## Marks the squares seen from p in `seen` (one byte a square). True when there was something new.
static func see(seen: PackedByteArray, p: Vector2) -> bool:
	var new := false
	var c := Vector2i(((p - WorldLayout.MIN) / CELL).floor())
	var r := ceili(SIGHT / CELL)
	for j in range(maxi(0, c.y - r), mini(NZ, c.y + r + 1)):
		for i in range(maxi(0, c.x - r), mini(NX, c.x + r + 1)):
			var mid := WorldLayout.MIN + (Vector2(i, j) + Vector2(0.5, 0.5)) * CELL
			if seen[j * NX + i] == 0 and mid.distance_to(p) < SIGHT:
				seen[j * NX + i] = 255
				new = true
	return new

static func nothing_seen() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(NX * NZ)
	return b

static func seen_at(seen: PackedByteArray, p: Vector2) -> bool:
	var c := Vector2i(((p - WorldLayout.MIN) / CELL).floor())
	return c.x >= 0 and c.y >= 0 and c.x < NX and c.y < NZ and seen[c.y * NX + c.x] > 0

## Hours of the world's clock between two places, on foot or in the saddle.
static func hours(a: Vector2, b: Vector2, riding := false) -> float:
	return a.distance_to(b) * WINDING / (Riding.CANTER if riding else PACE) * 24.0 / SkyClock.DAY_SECONDS

static func hours_words(h: float) -> String:
	if h < 0.75:
		return "less than an hour"
	var n := roundi(h)
	if n < 24:
		return "about an hour" if n == 1 else "about %d hours" % n
	var days := floori(n / 24.0)
	var left := n - days * 24
	return "%d day%s" % [days, "" if days == 1 else "s"] + ("" if left == 0 else " and %d hour%s" % [left, "" if left == 1 else "s"])

## Lets the hours of a walk go by, day by day as if they were lived.
static func pass_time(clock: SkyClock, h: float) -> void:
	var was := clock.running
	clock.running = true
	clock.advance(h * SkyClock.DAY_SECONDS / 24.0)
	clock.running = was

## Where the hero comes to after a fall: the nearest place with folk that they know, or {} if none.
static func shelter(p: Vector2, found: Dictionary) -> Dictionary:
	var best := {}
	var near := INF
	for pl: Dictionary in Places.all():
		if pl.kind in ["town", "inn", "gate"] and found.has(pl.id):
			var d := p.distance_to(found[pl.id])
			if d < near:
				near = d
				best = pl
	return best
