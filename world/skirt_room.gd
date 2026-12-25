## Keeps the legs inside the skirt. The springs (world/person.gd) let a skirt sway, but a leg striding
## out came between two of its chains and through the cloth. After the springs, each chain is turned
## outward just as far as the legs beneath it need.
class_name SkirtRoom
extends SkeletonModifier3D

const NEAR := 30.0        # metres from the eye: farther off nobody sees it
const WIDE := 0.24        # how far to either side of a leg the cloth is lifted by it (a grown body)
const DEEP := Vector2(0.12, 0.33)       # and how far off the leg's middle the bones of it hang, at the sides and
                                        # before and behind (there the cloth lies well inside them)
const MOST := 1.25        # radians outward

var chains: Array = []    # [[bones], outward, across]: in the skeleton's space, for a body at rest
var legs: Array = []      # [hip, knee, ankle]
var _k := 1.0

func set_up(sk: Skeleton3D) -> void:
	var pelvis := sk.get_bone_global_rest(sk.find_bone("Hips")).origin
	_k = pelvis.y / 0.976
	var middle := Vector3.ZERO
	for c: Array in Person.spring_chains(sk):
		if c[0] != "Skirt":
			continue
		var bones: Array = []
		for i in 3:
			var b := sk.find_bone(String(c[1]).left(-1) + str(i + 1))
			if b >= 0:
				bones.append(b)
		chains.append([bones])
		middle += sk.get_bone_global_rest(bones[0]).origin
	middle /= maxi(chains.size(), 1)
	for c: Array in chains:
		var out := (sk.get_bone_global_rest(c[0][0]).origin - middle) * Vector3(1, 0, 1)
		out = out.normalized()
		c.append(out)
		c.append(out.cross(Vector3.UP).normalized())
	# (Under a skirt to the ankle no one sees the breeches, so nothing of them can come through it.)
	var hem: float = sk.get_bone_global_rest(chains[0][0][-1]).origin.y - 0.2 * _k if chains.size() > 0 else 1.0
	if hem < 0.25 * _k:
		for n in sk.find_children("Breeches*", "MeshInstance3D", true, false):
			n.visible = false
	for s: String in ["Left", "Right"]:
		legs.append([sk.find_bone(s + "UpLeg"), sk.find_bone(s + "Leg"), sk.find_bone(s + "Foot")])
	# The cloth keeps the room it was cut with, and is given more only as a leg strides out under it: a
	# tunic at rest is not puffed up.
	var points := _along(func(b: int) -> Vector3: return sk.get_bone_global_rest(b).origin)
	for c: Array in chains:
		var deep: float = lerpf(DEEP.x, DEEP.y, absf((c[1] as Vector3).z)) * _k
		for b: int in c[0]:
			var at := sk.get_bone_global_rest(b)
			var out := atan2(at.basis.y.dot(c[1]), -at.basis.y.y)
			for p in points:
				var d := p - at.origin
				var side := absf(d.dot(c[2])) / (WIDE * _k)
				if side < 0.95 and d.y < -0.05 * _k:
					deep = minf(deep, (-d.y * tan(out) - d.dot(c[1])) / sqrt(1.0 - side * side))
		c.append(maxf(deep, 0.06 * _k))
		c.append(Array(points).map(func(p: Vector3): return p.dot(c[1])))

## The legs as rows of points from the hip down.
func _along(where: Callable) -> PackedVector3Array:
	var points: PackedVector3Array = []
	for l: Array in legs:
		var a: Vector3 = where.call(l[0])
		var b: Vector3 = where.call(l[1])
		var c: Vector3 = where.call(l[2])
		for f: float in [0.35, 0.6, 0.8, 1.0]:
			points.append(a.lerp(b, f))
		for f: float in [0.3, 0.6, 0.9]:
			points.append(b.lerp(c, f))
	return points

var seated := false      # (over a lap the skirt is laid by the pose itself: WorkMoves)

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or seated or chains.is_empty():
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and cam.global_position.distance_squared_to(sk.global_position) > NEAR * NEAR:
		return
	var hips := sk.get_bone_global_pose(sk.get_bone_parent(chains[0][0][0])).basis.orthonormalized() * sk.get_bone_global_rest(sk.get_bone_parent(chains[0][0][0])).basis.orthonormalized().inverse()
	var points := _along(func(b: int) -> Vector3: return sk.get_bone_global_pose(b).origin)
	for c: Array in chains:
		var out: Vector3 = hips * (c[1] as Vector3)
		var across: Vector3 = hips * (c[2] as Vector3)
		var bones: Array = c[0]
		var deep_out := lerpf(DEEP.x, DEEP.y, absf((c[1] as Vector3).z)) * _k
		var hips_at := sk.get_bone_global_pose(sk.get_bone_parent(chains[0][0][0])).origin - sk.get_bone_global_rest(sk.get_bone_parent(chains[0][0][0])).origin
		for i in bones.size():
			var at := sk.get_bone_global_pose(bones[i])
			var hang := at.basis.y.normalized()
			var now := atan2(hang.dot(out), -hang.y)
			var need := now
			for n in points.size():
				var p := points[n]
				var d := p - at.origin
				if d.y > -0.05 * _k:
					continue
				var deep := lerpf(c[3], maxf(c[3], deep_out), clampf(((p - hips_at).dot(out) - float(c[4][n])) / (0.09 * _k), 0.0, 1.0))
				var side := absf(d.dot(across)) / (WIDE * _k)
				if side < 1.0:
					var far := d.dot(out)
					if far > -deep:
						need = maxf(need, atan2(far + deep * sqrt(1.0 - side * side), -d.y))
			need = minf(need, MOST)
			if need > now + 0.002:
				at.basis = Basis(across, now - need) * at.basis
				if (at.basis.y.normalized()).dot(out) < hang.dot(out):      # (the other way round the axis)
					at.basis = Basis(across, 2.0 * (need - now)) * at.basis
				sk.set_bone_global_pose(bones[i], at)
