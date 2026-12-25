## What a piece of cloth lies on: the trunk of the body, its limbs, a skirt beneath a cloak, a horse, a
## seat and the ground. `clear` puts a point outside all of them (core/cloth_sim.gd).
class_name ClothUnder
extends RefCounted

const REACH := 0.62

# Limbs: from `la` to `lb`, `ra` and `rb` thick with their sleeves.
var la: PackedVector3Array
var lb: PackedVector3Array
var ra: PackedFloat32Array
var rb: PackedFloat32Array
var reach: PackedFloat32Array       # how far each may push cloth on its wrong side
var _low: PackedFloat32Array
var _high: PackedFloat32Array
var _way: PackedVector3Array        # for each limb and column: which way it pushes
var _cols := 0
var _out: PackedVector3Array

# The trunk, as slices of the body at rest: [height, half as wide, back, front, middle], and how the hips and
# the chest have moved from their rest.
var slices: Array = []
var hips: Transform3D
var chest: Transform3D
var _hips_back: Transform3D
var _chest_back: Transform3D
var waist := Vector2.ZERO           # between these heights it bends
var all_round := true               # a skirt goes round the trunk, a cloak behind it
var part := 1.0                     # how much of the trunk's own thickness it must clear

var balls: Array = []               # [middle, how thick, end]: a horse, a sheathed sword
var floor_y := -INF
var seat := Vector3.ZERO            # height, how far back, how far forward (from the hips), if .y > 0
var seat_at := Vector3.ZERO
var ahead := Vector3.BACK

var over: ClothSim                  # the skirt a cloak lies over
var over_mid := Vector3.ZERO
var over_ways: PackedVector3Array:
	set(v):
		over_ways = v
		_over_from = atan2(v[0].x, v[0].z)
var _over_from := 0.0
const OVER := 0.028

func limb(a: Vector3, b: Vector3, r0: float, r1: float, far := REACH) -> void:
	la.append(a)
	lb.append(b)
	ra.append(r0)
	rb.append(r1)
	reach.append(far)

func start() -> void:
	_hips_back = hips.affine_inverse()
	_chest_back = chest.affine_inverse()

## Each limb pushes straight out from its own length: a hanging leg outward, a lifted thigh upward.
const UP := 0.35
static func way_off(a: Vector3, b: Vector3, out: Vector3, up: float) -> Vector3:
	var u := (b - a).normalized()
	var d := out + Vector3.UP * up
	d -= u * d.dot(u)
	return d.normalized() if d.length_squared() > 0.0001 else Vector3.UP

## `behind`: for each column, which way an arm pushes a cloak: back and in, so that it slips off behind it.
var behind: PackedVector3Array
var arms := 1000                    # the limbs from this one on are arms

func ways(out: PackedVector3Array) -> void:
	_out = out
	_cols = out.size()
	_way.resize(la.size() * _cols)
	_low.resize(la.size())
	_high.resize(la.size())
	for l in la.size():
		var r := maxf(ra[l], rb[l])
		_low[l] = minf(la[l].y, lb[l].y) - r
		_high[l] = maxf(la[l].y, lb[l].y) + r
		for c in _cols:
			_way[l * _cols + c] = way_off(la[l], lb[l], out[c], UP) if l < arms else behind[c]

## How far point p must go along `way` to be off this limb (0 when it is): out through its side, or past its
## end where it points that way.
static func off_limb(p: Vector3, a: Vector3, b: Vector3, r0: float, r1: float, way: Vector3, far: float) -> float:
	var u := b - a
	var long := maxf(u.length(), 0.001)
	u /= long
	var q := p - a
	var f := q.dot(u)
	var slip := way.dot(u)
	var side := q - u * f
	var go := way - u * slip
	var steep := go.length_squared()
	var s := -INF
	if steep > 0.01:
		var mid := -side.dot(go) / steep           # (where it passes closest to the limb's own line)
		var g := clampf((f + mid * slip) / long, 0.0, 1.0)
		var r := r0 + (r1 - r0) * g
		var h := r * r - (side + go * mid).length_squared()
		if h <= 0.0:
			return 0.0
		s = mid + sqrt(h / steep)
		g = f + s * slip
		if g >= 0.0 and g <= long:
			return s if s > 0.0 and s < far + r else 0.0
	# past an end: out of the ball it ends in, but what hangs before a knee is not lifted over it
	var end := b if slip > 0.0 or steep > 0.01 and f + s * slip > long else a
	var r := r1 if end == b else r0
	q = p - end
	if q.length_squared() >= r * r or end == b and absf(slip) < 0.05:      # (the shin takes over there)
		return 0.0
	var m := -q.dot(way)
	var h := r * r - (q + way * m).length_squared()
	if h <= 0.0:
		return 0.0
	s = m + sqrt(h)
	return maxf(s, 0.0)

func clear(p: Vector3, c: int) -> Vector3:
	if not slices.is_empty():
		p = off_trunk(p, _out[c])
	if over:
		p = _off_skirt(p, _out[c])
	for l in la.size():
		if p.y < _low[l] or p.y > _high[l]:
			continue
		var way := _way[l * _cols + c]
		var go := off_limb(p, la[l], lb[l], ra[l], rb[l], way, reach[l])
		if go > 0.0:
			p += way * go
		elif l < arms and way.y > 0.5:      # (round the knee, where thigh and shin meet)
			var d := p - lb[l]
			var long := d.length()
			if long < rb[l] and long > 0.001:
				p += d * (rb[l] / long - 1.0)
	for b: Array in balls:
		var a: Vector3 = b[0]
		var u: Vector3 = b[2] - a
		if not all_round:      # (a cloak lies over a horse's back, wherever it was before)
			p.y += off_limb(p, a, b[2], b[1], b[1], Vector3.UP, 0.6)
			continue
		var d := p - a - u * clampf((p - a).dot(u) / maxf(u.length_squared(), 0.0001), 0.0, 1.0)
		var r: float = b[1]
		var long := d.length()
		if long < r:
			p += (d / long if long > 0.001 else Vector3.UP) * (r - long)
	if seat.y > 0.0 and p.y < seat.x and _out[c].dot(ahead) < -0.3:
		var on := (p - seat_at).dot(ahead)
		if on > -seat.y and on < seat.z and p.y > seat.x - 0.12:
			p.y = seat.x
	if p.y < floor_y:
		p.y = floor_y
	return p

## Outside the trunk: behind it for a cloak, away from its middle for a skirt.
func off_trunk(p: Vector3, _o: Vector3) -> Vector3:
	var h := _hips_back * p
	var f := clampf((h.y - waist.x) / (waist.y - waist.x), 0.0, 1.0)
	var q := h if f <= 0.0 else h.lerp(_chest_back * p, f)
	var n := slices.size()
	var s0: PackedFloat32Array = slices[0]
	if q.y < s0[0] or q.y > slices[n - 1][0]:
		return p
	var i := mini(int((q.y - s0[0]) / (float(slices[1][0]) - s0[0])), n - 2)
	var a: PackedFloat32Array = slices[i]
	var b: PackedFloat32Array = slices[i + 1]
	var g := (q.y - a[0]) / (b[0] - a[0])
	var wide := lerpf(a[1], b[1], g) * part
	var mid := lerpf(a[4], b[4], g)
	var x := q.x / wide
	if absf(x) >= 1.0:
		return p
	var back := lerpf(a[2], b[2], g) * part
	if all_round:
		var z := q.z - mid
		var deep := back if z < 0.0 else lerpf(a[3], b[3], g) * part
		var e := x * x + z * z / (deep * deep)
		if e >= 1.0:
			return p
		e = 1.0 / sqrt(maxf(e, 0.01))
		q.x *= e
		q.z = mid + z * e
	else:
		var z := mid - back * sqrt(1.0 - x * x)
		if q.z <= z:
			return p
		q.z = z
	return hips * q if f <= 0.0 else (hips * q).lerp(chest * q, f)

## A cloak lies over the skirt: no nearer to its middle than the skirt is, that way and at that height.
func _off_skirt(p: Vector3, out: Vector3) -> Vector3:
	var d := p - over_mid
	var flat := Vector3(d.x, 0.0, d.z)
	var far := flat.length()
	if far < 0.001:
		return p
	flat /= far
	var c := over.cols
	# (the way it lies from the skirt's middle, counted in the skirt's columns)
	var turn := fposmod(atan2(flat.x, flat.z) - _over_from, TAU) / TAU * c
	var k0 := int(turn) % c
	var k1 := (k0 + 1) % c
	var pts := over.at
	var last := (over.rows - 1) * c
	if p.y > pts[k0].y and p.y > pts[k1].y or p.y < minf(pts[last + k0].y, pts[last + k1].y) - 0.05:
		return p
	var need := 0.0
	for k: int in [k0, k1]:
		var i := k
		while i < last and pts[i + c].y > p.y:
			i += c
		var a := pts[i]
		if i < last:
			var b := pts[i + c]
			a = a.lerp(b, clampf((a.y - p.y) / maxf(a.y - b.y, 0.001), 0.0, 1.0))
		need = maxf(need, (a.x - over_mid.x) * flat.x + (a.z - over_mid.z) * flat.z)
	need += OVER
	if far < need:
		var way := (flat + out).normalized()
		p += way * minf((need - far) / maxf(way.dot(flat), 0.4), 0.4)
	return p
