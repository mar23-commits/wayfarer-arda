## The villages of Bree-land besides Bree (chapter 1): Archet on the edge of the Chetwood north of
## the hill, and Staddle on the hill's south-eastern slope above the Road. Small, unwalled, thatched
## and low; the land around them kept clear of trees. Pure data, like core/town_plan.gd.
class_name VillagePlan
extends RefCounted

const VILLAGES := {
	"archet": {"name": "Archet", "centre": Vector2(470.0, -830.0), "radius": 60.0, "houses": 9, "seed": 3019},
	"staddle": {"name": "Staddle", "centre": Vector2(990.0, 215.0), "radius": 55.0, "houses": 8, "seed": 3020},
	# Combe: in its deep valley east of Bree-hill (WorldLayout.COMBE shapes the valley).
	"combe": {"name": "Combe", "centre": WorldLayout.COMBE + Vector2(0.0, 30.0), "radius": 42.0, "houses": 7, "seed": 3021},
}
const CLEAR := 1.6        # trees keep this many radii from a village's centre

## The houses of a village (same dicts as TownPlan.houses). One at Archet is the farm the wolves
## come to: the house furthest north, toward the wild ("kind": "farm").
static func houses(hm: HeightMap, id: String) -> Array:
	var v: Dictionary = VILLAGES[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(v.seed)
	var out: Array = []
	var tries := 0
	while out.size() < int(v.houses) and tries < 3000:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * float(v.radius)
		var p: Vector2 = v.centre + Vector2(cos(a), sin(a)) * r
		if WorldLayout.road_distance(p) < 14.0 or WorldLayout.street_distance(p) < 7.0:
			continue
		var size := Vector2(rng.randf_range(7.0, 10.5), rng.randf_range(5.0, 6.8))
		# Face the village's middle, a little askew, as cottages round a green.
		var to: Vector2 = v.centre - p
		var facing := atan2(to.x, to.y) + rng.randf_range(-0.4, 0.4) if r > 8.0 else rng.randf() * TAU
		var h := {"pos": p, "size": size, "facing": facing, "storeys": 1, "roof": "thatch", "kind": "house", "village": id}
		if TownPlan._overlaps(h, out):
			continue
		if ShirePlan.holes().any(func(hh): return hh.village == id and p.distance_to(hh.pos) < float(hh.width) + 10.0):
			continue   # clear of a hole's bank and yard (Staddle's holes)
		if hm and (TownPlan._slope_under(hm, h) > 4.0 or TownPlan.door_steps(hm, h).size() > 2):
			continue
		out.append(h)
	if id == "archet" and not out.is_empty():
		var north := 0
		for i in out.size():
			if (out[i].pos as Vector2).y < (out[north].pos as Vector2).y:
				north = i
		out[north]["kind"] = "farm"
	return out

static func farm(hm: HeightMap) -> Dictionary:
	for h: Dictionary in houses(hm, "archet"):
		if h.kind == "farm":
			return h
	return {}

## Whether p is in or close round a village (no trees there).
static func near_village(p: Vector2) -> bool:
	for v: Dictionary in VILLAGES.values():
		if p.distance_to(v.centre) < float(v.radius) * CLEAR:
			return true
	return false
