## Keeps a cloak outside what is worn under it. Its springs (world/person.gd) keep it off the bare legs,
## but the skirt of a tunic, lifted by a thigh in a lunge or a long stride (world/skirt_room.gd), came out
## through its back (seen in a fight, 25 Dec 2026). After both, the lower part of each fold is turned out
## just as far as the skirt and the legs before it need, and what is below still hangs.
class_name CloakRoom
extends SkeletonModifier3D

const NEAR := 30.0
const WIDE := 0.24         # how far to either side of a fold the cloth between it and the next must clear
const CLEAR := 0.045        # the tunic's cloth, and a finger's breadth
const SOFT := 0.3          # what lies just below a joint turns it no more than this far off: no kinks in the hem
const MOST := 0.9
## A rider's cloak lies over the horse behind the saddle: [bone, where (in the horse as modelled), how thick].
const HORSE := [["spine_03", Vector3(0.0, 1.19, -0.25), 0.25], ["spine2", Vector3(0.0, 1.21, -0.42), 0.27], ["hips", Vector3(0.0, 1.21, -0.6), 0.3],
	["hips", Vector3(0.12, 1.22, -0.55), 0.25], ["hips", Vector3(-0.12, 1.22, -0.55), 0.25], ["hips", Vector3(0.12, 1.2, -0.4), 0.23], ["hips", Vector3(-0.12, 1.2, -0.4), 0.23],
	["tail1", Vector3(0.0, 1.5, -0.75), 0.07]]
const OVER_HORSE := 0.045
const LEVEL := 1.85        # it may lie out flat there, or up over a croup that rises, no further: thrown up, its hem stood like a board

var folds: Array = []      # [[bones], outward, across], as the body rests
var under: Array = []      # [[bones], outward, [how far outside each bone its cloth lies]]: the skirt's chains
var legs: Array = []
var arms: Array = []
var _turn := 1.0           # which side of the row of folds is out
var pelvis := -1
var wearer: Person
var _k := 1.0

func set_up(sk: Skeleton3D, skirt: SkirtRoom) -> void:
	pelvis = sk.find_bone("Hips")
	_k = sk.get_bone_global_rest(pelvis).origin.y / 0.976
	var middle := sk.get_bone_global_rest(pelvis).origin
	for c: Array in Person.spring_chains(sk):
		if c[0] != "Cloak":
			continue
		var bones: Array = []
		for i in 3:
			var b := sk.find_bone(String(c[1]).left(-1) + str(i + 1))
			if b >= 0:
				bones.append(b)
		var away := ((sk.get_bone_global_rest(bones[-1]).origin - middle) * Vector3(1, 0, 1)).normalized()
		if away.z > 0.5:      # (the front edges hang open)
			continue
		folds.append([bones, away, away.cross(Vector3.UP).normalized()])
	folds.sort_custom(func(p, q): return atan2(p[1].x, -p[1].z) < atan2(q[1].x, -q[1].z))      # side by side, round the back
	if folds.size() > 1:
		_turn = signf(Vector3.UP.cross(folds[1][1] - folds[0][1]).dot(folds[0][1] + folds[1][1]))
	for s: String in ["Left", "Right"]:
		arms.append([sk.find_bone(s + "Arm"), sk.find_bone(s + "ForeArm"), sk.find_bone(s + "Hand")])
	if skirt:
		for c: Array in skirt.chains:
			under.append([c[0], c[1], c[3]])
		legs = skirt.legs
	else:
		for s: String in ["Left", "Right"]:
			legs.append([sk.find_bone(s + "UpLeg"), sk.find_bone(s + "Leg"), sk.find_bone(s + "Foot")])

## Everything it must hang outside of: [where, how thick].
func beneath(sk: Skeleton3D, hips: Basis) -> Array:
	var points: Array = []
	for u: Array in under:
		var out: Vector3 = hips * (u[1] as Vector3)
		var bones: Array = u[0]
		for i in bones.size():
			var at := sk.get_bone_global_pose(bones[i])
			points.append([at.origin + out * float(u[2][i]), CLEAR * _k])
			var next: Vector3 = sk.get_bone_global_pose(bones[i + 1]).origin if i + 1 < bones.size() else at.origin + at.basis.y.normalized() * 0.16 * _k
			points.append([(at.origin + next) * 0.5 + out * float(u[2][i]), CLEAR * _k])
			if i + 1 == bones.size():
				points.append([next + out * float(u[2][i]), CLEAR * _k])
	for l: Array in legs:
		var knee := sk.get_bone_global_pose(l[1]).origin
		var foot := sk.get_bone_global_pose(l[2]).origin
		for f: float in [0.0, 0.35, 0.7, 1.0]:
			points.append([knee.lerp(foot, f), 0.095 * _k])
	for a: Array in arms:      # elbows drawn back, running or striking
		var elbow := sk.get_bone_global_pose(a[1]).origin
		points.append([elbow, 0.075 * _k])
		points.append([elbow.lerp(sk.get_bone_global_pose(a[0]).origin, 0.35), 0.075 * _k])
		points.append([elbow.lerp(sk.get_bone_global_pose(a[2]).origin, 0.3), 0.06 * _k])
	return points

## The horse under a rider: [middle, how thick], in the rider's own skeleton.
func horse_under(sk: Skeleton3D) -> Array:
	var out: Array = []
	if wearer == null or not is_instance_valid(wearer.astride) or not sk.is_inside_tree():
		return out
	var hs: Skeleton3D = wearer.astride._model.find_children("*", "Skeleton3D", true, false)[0]
	var to := sk.global_transform.affine_inverse() * hs.global_transform
	var k := to.basis.get_scale().x
	for h: Array in HORSE:
		var b := hs.find_bone(h[0])
		if b >= 0:
			out.append([to * (hs.get_bone_global_pose(b) * (hs.get_bone_global_rest(b).affine_inverse() * (h[1] as Vector3))), (float(h[2]) + OVER_HORSE) * k])
	return out

## How far out a length of cloth hung from `from` must swing to lie over the ball at `ball`.
static func over(from: Vector3, long: float, ball: Array, out: Vector3, across: Vector3) -> float:
	var d: Vector3 = ball[0] - from
	var side := d.dot(across)
	var r := float(ball[1])
	if absf(side) >= r:
		return -INF
	r = sqrt(r * r - side * side)
	var flat := Vector2(d.dot(out), -d.y)
	var far := flat.length()
	if far > r and sqrt(far * far - r * r) > long and far - r > long * 0.98:
		return -INF
	return atan2(flat.x, flat.y) + asin(minf(r / maxf(far, 0.01), 1.0))

## Where fold `line` (its joints and its end) is at height y, going straight between them.
static func _on(line: Array, y: float) -> Vector3:
	for i in line.size() - 1:
		if y >= line[i + 1].y or i == line.size() - 2:
			return line[i].lerp(line[i + 1], clampf((line[i].y - y) / maxf(line[i].y - line[i + 1].y, 0.01), 0.0, 1.0))
	return line[-1]

## Between two folds the cloth goes straight across, so what stands out there is not before either of
## them. Each is given its share: a point for it to clear, straight out from the cloth.
func _between(lines: Array, points: Array) -> Array:
	var own: Array = lines.map(func(_l): return [])
	for f in lines.size() - 1:
		for q: Array in points:
			var at: Vector3 = q[0]
			var a := _on(lines[f], at.y)
			var b := _on(lines[f + 1], at.y)
			var span := (b - a) * Vector3(1, 0, 1)
			if at.y > (lines[f][0] as Vector3).y or span.length() < 0.02:
				continue
			var t := (at - a).dot(span) / span.length_squared()
			if t < 0.0 or t > 1.0:
				continue
			var n := Vector3.UP.cross(span).normalized() * _turn
			var past := (at - a).dot(n) + float(q[1])
			if past > 0.0 and past < 0.45 * _k:
				own[f].append([a + n * past, 0.0])
				own[f + 1].append([b + n * past, 0.0])
	return own

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or folds.is_empty():
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and cam.global_position.distance_squared_to(sk.global_position) > NEAR * NEAR:
		return
	settle(sk)

func settle(sk: Skeleton3D) -> void:
	var hips := sk.get_bone_global_pose(pelvis).basis.orthonormalized() * sk.get_bone_global_rest(pelvis).basis.orthonormalized().inverse()
	var points := beneath(sk, hips)
	var horse := horse_under(sk)
	var lines: Array = folds.map(func(c: Array) -> Array:
		var line: Array = c[0].map(func(b: int) -> Vector3: return sk.get_bone_global_pose(b).origin)
		line.append(line[-1] + sk.get_bone_global_pose(c[0][-1]).basis.y.normalized() * 0.34 * _k)
		return line)
	var own := _between(lines, points)
	for f in folds.size():
		var c: Array = folds[f]
		var out := ((hips * (c[1] as Vector3)) * Vector3(1, 0, 1)).normalized()
		var across := out.cross(Vector3.UP).normalized()
		var bones: Array = c[0]
		var hangs: Array = bones.map(func(b: int) -> float:
			var y := sk.get_bone_global_pose(b).basis.y.normalized()
			return atan2(y.dot(out), -y.y))
		var turned := false
		for i in bones.size():
			var at := sk.get_bone_global_pose(bones[i])
			var need: float = hangs[i]
			for q: Array in points + own[f]:
				var d: Vector3 = q[0] - at.origin
				if d.y > -0.06 * _k or i == 0 and d.y < -0.36 * _k:      # (the first joint only for the arms)
					continue
				var side := absf(d.dot(across)) / (WIDE * _k)
				if side < 1.0:
					need = maxf(need, atan2(d.dot(out) + float(q[1]) * sqrt(1.0 - side * side), maxf(-d.y, (SOFT if i > 0 else 0.1) * _k)))
			need = minf(need, MOST)
			if not horse.is_empty():
				var long: float = at.origin.distance_to(sk.get_bone_global_pose(bones[i + 1]).origin) if i + 1 < bones.size() else 0.34 * _k
				for h: Array in horse:
					need = maxf(need, minf(over(at.origin, long, h, out, across), LEVEL))
			if turned or need > float(hangs[i]) + 0.002:
				turned = true
				var y := at.basis.y.normalized()
				at.basis = Basis(across, need - atan2(y.dot(out), -y.y)) * at.basis
				sk.set_bone_global_pose(bones[i], at)
