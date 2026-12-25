## The mesh of a bird with its wings spread, by kind: a body drawn out along its length, a tail, and
## two wings that shaders/bird.gdshader beats. One unit is half the wing span; it flies toward -Z.
class_name BirdMesh
extends RefCounted

## long: beak to tail; fat: the body's half width; chord: the wing's breadth at the shoulder; tip: its
## breadth near the end; fingers: whether the wing ends in spread feathers; neck: how much of the length
## is a thin neck held out in front; fork: how deep the tail is cut; colours: back, belly, head, wing, the
## wing's end, tail, beak.
const FORMS := {
	"rook": [0.98, 0.115, 0.38, 0.26, true, 0.0, 0.0, "15151a", "17171c", "121216", "17171d", "0f0f13", "131317", "4a4844"],
	"crow": [0.98, 0.12, 0.38, 0.27, true, 0.0, 0.0, "121216", "141418", "101014", "141419", "0e0e12", "101014", "1c1c1e"],
	"dove": [1.0, 0.14, 0.36, 0.17, false, 0.0, 0.0, "8d97a6", "9ba0ad", "6f7a8c", "a2abb8", "3c4048", "5b6370", "3a3532"],
	"starling": [1.05, 0.14, 0.36, 0.13, false, 0.0, 0.0, "231f22", "2a2529", "1d1a1e", "2e282a", "241f20", "221e20", "8a7a3c"],
	"swallow": [1.0, 0.1, 0.25, 0.08, false, 0.0, 0.62, "1a2236", "d9cfc0", "24263a", "181d2b", "12151f", "161b2a", "15151a"],
	"gull": [0.82, 0.105, 0.27, 0.12, false, 0.0, 0.0, "b4bac2", "f1f1ee", "f2f2ef", "b9bfc7", "25262a", "f3f3f1", "d8ab3a"],
	"buzzard": [0.8, 0.125, 0.42, 0.3, true, 0.0, 0.0, "4d3a29", "8c755a", "4a3728", "5d4733", "2f241b", "6d5843", "3b3630"],
	"eagle": [0.82, 0.11, 0.4, 0.31, true, 0.0, 0.0, "3a2a1c", "45321f", "7a5a34", "44311f", "281c13", "3b2b1d", "c09a3c"],
	"goose": [1.0, 0.13, 0.31, 0.16, true, 0.3, 0.0, "6f655a", "a89e90", "6b6054", "7a7065", "3f3a35", "e4e0d8", "c98246"],
	"swan": [1.25, 0.13, 0.31, 0.17, true, 0.42, 0.0, "f2f1ec", "f0efe9", "f3f2ed", "f4f3ee", "eeede7", "f2f1ec", "d9772c"],
	"owl": [0.74, 0.16, 0.42, 0.3, true, 0.0, 0.0, "7a6146", "c2ae8f", "8b7253", "86694a", "4f3e2c", "806649", "3a342c"],
	"duck": [1.18, 0.16, 0.29, 0.13, false, 0.18, 0.0, "77685a", "b9b2a8", "1f4a35", "7b7064", "4a443f", "d6d2ca", "c9b03c"],
	"robin": [1.2, 0.2, 0.46, 0.25, false, 0.0, 0.0, "6e5a3f", "d8c9b2", "b9612e", "6b5840", "574733", "66523a", "33302c"],
}
const SIDES := 8
const RINGS := 11
const SPANS := 12      # strips along a wing

static var _made := {}
static var _mat: ShaderMaterial

static func of(kind: String) -> ArrayMesh:
	if _made.has(kind):
		return _made[kind]
	var f: Array = FORMS[kind]
	var c: Array = f.slice(7).map(func(h): return Color(h).srgb_to_linear().lerp(Color(h), 0.3))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long: float = f[0]
	var fat: float = f[1]
	var neck: float = f[5]
	var front := -long * (0.42 + neck * 0.45)
	# The body: beak at the front, the tail's root at the back.
	var rows: Array = []
	for i in RINGS:
		var u := float(i) / (RINGS - 1)
		var z := lerpf(front, long * 0.36, u)
		var w: float = fat * _girth(u, neck)
		var col: Color = c[6] if u < 0.06 else c[2] if u < 0.24 * (1.0 - neck) + neck * 0.16 else c[0]
		var under: Color = c[6] if u < 0.06 else c[2] if u < 0.2 * (1.0 - neck) + neck * 0.16 else c[1]
		var row: Array = []
		for k in SIDES:
			var a := TAU * k / SIDES
			row.append([Vector3(sin(a) * w, cos(a) * w * 0.88, z), under if cos(a) < 0.1 else col, Vector3(sin(a), cos(a), 0.0)])
		rows.append(row)
	for i in RINGS - 1:
		for k in SIDES:
			var q := [rows[i][k], rows[i][(k + 1) % SIDES], rows[i + 1][(k + 1) % SIDES], rows[i + 1][k]]
			for v: int in [0, 1, 2, 0, 2, 3]:
				_point(st, q[v][0], q[v][1], q[v][2], 0.0)
	# The tail: a fan, or a fork.
	var root := long * 0.3
	var end := long * 0.58
	var half := fat * (1.5 if f[6] > 0.0 else 1.7)
	for side: float in [-1.0, 1.0]:
		var pts := [Vector3(0, 0.01, root), Vector3(side * fat * 0.55, 0.01, root), Vector3(side * half, 0.0, end), Vector3(0, 0.0, end - (end - root) * f[6])]
		for v: int in ([0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]):
			_point(st, pts[v], c[5], Vector3.UP, 0.0)
	# The wings.
	for side: float in [-1.0, 1.0]:
		var last: Array = []
		for i in SPANS + 1:
			var u := lerpf(fat * 0.5, 1.0, float(i) / SPANS)
			var wide: float = lerpf(f[2], f[3], smoothstep(0.25, 0.85, u)) * (1.0 - smoothstep(0.86, 1.04, u) * (0.45 if f[4] else 0.8))
			var lead: float = -f[2] * 0.62 - sin(minf(u / 0.42, 1.0) * PI * 0.5) * 0.05 + smoothstep(0.42, 1.0, u) * (0.1 if f[4] else 0.24)
			var y := 0.03 - u * 0.01
			var col: Color = c[3].lerp(c[4], smoothstep(0.62, 0.86, u))
			var trail: Color = c[3].lerp(c[4], 0.35 + 0.65 * smoothstep(0.4, 0.75, u))
			last.append([Vector3(side * u, y, lead), Vector3(side * u, y + 0.012, lead + wide * 0.35), Vector3(side * u, y, lead + wide), col, trail, u])
		for i in SPANS:
			var a: Array = last[i]
			var b: Array = last[i + 1]
			for part in 2:
				var ca: Color = a[3] if part == 0 else a[4]
				var cb: Color = b[3] if part == 0 else b[4]
				var q := [[a[part], a[3], a[5]], [b[part], b[3], b[5]], [b[part + 1], cb, b[5]], [a[part + 1], ca, a[5]]]
				if part == 1 and f[4] and i >= SPANS - 4:      # spread feathers: a notch between each
					q[2][0] = (q[2][0] as Vector3).lerp(q[1][0], 0.38)
				for v: int in ([0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]):
					_point(st, q[v][0], q[v][1], Vector3.UP, q[v][2])
	var mesh := MeshKit.finish(st)
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/bird.gdshader")
	mesh.surface_set_material(0, _mat)
	# (the wings are moved in the shader: room for them up and down)
	mesh.custom_aabb = AABB(Vector3(-1.1, -1.0, -1.2), Vector3(2.2, 2.0, 2.4))
	_made[kind] = mesh
	return mesh

## The body's breadth along it, 0 at the beak to 1 at the tail: a head, (a neck,) a breast, and tapering.
static func _girth(u: float, neck: float) -> float:
	var head := 0.6 * exp(-pow((u - 0.15 * (1.0 - neck * 0.6)) / (0.085 * (1.0 - neck * 0.5)), 2.0))
	var thin := 0.3 * smoothstep(0.03, 0.12, u) * (1.0 - smoothstep(0.8, 1.0, u))
	var breast := sin(clampf((u - 0.12 - neck * 0.55) / (0.9 - neck * 0.55), 0.0, 1.0) * PI)
	return maxf(0.04, maxf(maxf(head, thin), pow(breast, 0.75)))

static func _point(st: SurfaceTool, p: Vector3, c: Color, n: Vector3, u: float) -> void:
	st.set_color(c)
	st.set_normal(n)
	st.set_uv(Vector2(u, 0.0))
	st.add_vertex(p)
