## The one way a hedge is made (a rule over the game: Bree's, the High Hay, the Shire's lanes and
## gardens): a solid body of leaves that nothing shows through, bulging and uneven along its line,
## with sprays of leaves standing out all over it. Loose leaf cards alone looked thin and gappy.
## Built in short lengths, so what is behind the camera costs nothing; the sprays go far off, where
## the body alone reads as a hedge.
class_name Hedge
extends RefCounted

const LENGTH := 40.0         # metres of hedge in one mesh
const SPRAYS_END := 170.0    # the sprays are drawn to about this far
const FOOT := 0.35           # the body starts this far under the ground
const SPRAYS := 1.3         # sprays to a square metre of hedge
# The cut across a hedge: x in half widths, y in heights, from the left foot over the top.
const CUT := [Vector2(-0.8, 0.0), Vector2(-1.0, 0.3), Vector2(-0.9, 0.68), Vector2(-0.45, 0.95),
		Vector2(0.45, 0.95), Vector2(0.9, 0.68), Vector2(1.0, 0.3), Vector2(0.8, 0.0)]

## Points in any order, sorted into lines: a point joins the line that ends within `gap` of it.
static func lines(points: Array, gap := 1.6) -> Array:
	var out: Array = []
	for p: Vector2 in points:
		var found := false
		for line: Array in out:
			if (line[-1] as Vector2).distance_to(p) <= gap:
				line.append(p)
				found = true
				break
		if not found:
			out.append([p])
	return out.filter(func(line: Array) -> bool: return line.size() > 1)

## Grows a hedge along `line` (points about a metre apart) under `parent`.
static func grow(parent: Node3D, hm: HeightMap, line: Array, height: float, width: float, seed_value: int, title := "Hedge") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.22
	var rings: Array = []
	var along := 0.0
	var runs := PackedFloat32Array()
	for i in line.size():
		var p: Vector2 = line[i]
		if i > 0:
			along += p.distance_to(line[i - 1])
		runs.append(along)
		var dir := ((line[mini(i + 1, line.size() - 1)] as Vector2) - (line[maxi(i - 1, 0)] as Vector2)).normalized()
		var side := Vector2(-dir.y, dir.x)
		var end := 0.62 if i == 0 or i == line.size() - 1 else 1.0   # the ends round off
		var ring := PackedVector3Array()
		for c: Vector2 in CUT:
			var q := p + side * c.x * width * 0.5 * end
			var y := hm.height(q.x, q.y) - FOOT
			if c.y > 0.0:
				y = hm.height(p.x, p.y) + c.y * height * lerpf(1.0, end, 0.4)
				var bulge := noise.get_noise_3d(q.x, c.y * height * 2.0, q.y)
				q += side * signf(c.x) * bulge * width * 0.36
				y += noise.get_noise_2d(p.x * 1.7 + 90.0, p.y * 1.7) * height * 0.24 * c.y
			ring.append(Vector3(q.x, y, q.y))
		rings.append(ring)
	var from := 0
	while from < line.size() - 1:
		var to := from + 1
		while to < line.size() - 1 and runs[to] - runs[from] < LENGTH:
			to += 1
		_length(parent, rings, runs, from, to, line.size() - 1, height, rng, title)
		from = to

static func _length(parent: Node3D, rings: Array, runs: PackedFloat32Array, from: int, to: int, last: int, height: float, rng: RandomNumberGenerator, title: String) -> void:
	var origin: Vector3 = rings[(from + to) / 2][0]
	var n := CUT.size()
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sprays := SurfaceTool.new()
	sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(from, to + 1):
		var ring: PackedVector3Array = rings[i]
		var before: PackedVector3Array = rings[maxi(i - 1, 0)]
		var after: PackedVector3Array = rings[mini(i + 1, last)]
		var round_ := 0.0
		for j in n:
			if j > 0:
				round_ += ring[j].distance_to(ring[j - 1])
			var up := ring[mini(j + 1, n - 1)] - ring[maxi(j - 1, 0)]
			body.set_normal(up.cross(after[j] - before[j]).normalized())
			body.set_uv(Vector2(runs[i], round_))
			body.set_color(Color(0.0, clampf(float(CUT[j].y), 0.0, 1.0), 0.0))   # how high up the hedge, for its shade
			body.add_vertex(ring[j] - origin)
	for i in to - from:
		for j in n - 1:
			var a := i * n + j
			for k: int in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				body.add_index(k)
			_sprays(sprays, rings[from + i], rings[from + i + 1], j, origin, height, rng)
	for e: Array in [[from, 0], [to, last]]:   # the hedge's own ends are closed
		if e[0] != e[1]:
			continue
		var base: int = (int(e[0]) - from) * n
		for j in range(1, n - 1):
			for k: int in ([base, base + j, base + j + 1] if e[0] == 0 else [base, base + j + 1, base + j]):
				body.add_index(k)
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(body)
	mi.mesh.surface_set_material(0, TreeFactory.hedge_body_material())
	mi.name = title
	mi.position = origin
	parent.add_child(mi, true)
	var si := MeshInstance3D.new()
	si.mesh = MeshKit.finish(sprays)
	if si.mesh.get_surface_count() == 0:
		si.free()
		return
	si.mesh.surface_set_material(0, TreeFactory.hedge_material())
	si.name = title + "Sprays"
	si.position = origin
	si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the body casts the shadow
	si.visibility_range_end = SPRAYS_END
	parent.add_child(si, true)

## Sprays standing out of one face of the body, looking the way the face does.
static func _sprays(st: SurfaceTool, r0: PackedVector3Array, r1: PackedVector3Array, j: int, origin: Vector3, height: float, rng: RandomNumberGenerator) -> void:
	var u := r1[j] - r0[j]
	var v := r0[j + 1] - r0[j]
	var out := v.cross(u)
	var want := out.length() * SPRAYS * (1.35 if float(CUT[j].y) > 0.6 else 1.0)   # thickest along the top
	out = out.normalized()
	for k in int(want) + (1 if rng.randf() < fposmod(want, 1.0) else 0):
		var size := rng.randf_range(0.65, 0.95) * clampf(height / 2.4, 0.7, 1.2)
		var c := r0[j] + u * rng.randf() + v * rng.randf() - out * 0.08   # its twig comes out of the body
		var lean := Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.1, 0.8), rng.randf_range(-0.9, 0.9))
		TreeFactory._spray(st, rng, c - origin, (out * 0.6 + lean).normalized(), size, (out + lean * 0.3).normalized())
