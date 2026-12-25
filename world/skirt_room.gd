## Keeps the legs inside the skirt. The springs (world/person.gd) let a skirt sway, but a leg striding
## out came between two of its chains and through the cloth. After the springs, each bone of a chain is
## turned outward just as far as the legs beneath it need, and those below it still hang straight down,
## so the cloth falls from a lifted knee and does not stand out from it.
class_name SkirtRoom
extends SkeletonModifier3D

const NEAR := 30.0        # metres from the eye: farther off nobody sees it
const WIDE := 0.2         # how far to either side of a leg the cloth is lifted by it (a grown body)
const LEG := [[0.35, 0.105], [0.6, 0.095], [0.8, 0.085], [1.0, 0.08]]      # down the thigh: share, how thick with its breeches
const CALF := [[0.3, 0.075], [0.6, 0.07], [0.9, 0.07], [1.02, 0.085]]
const MOST := 1.1         # radians outward

var chains: Array = []    # [[bones], outward, across, [how far outside each bone the cloth lies]]: a body at rest
var legs: Array = []      # [hip, knee, ankle]
var _k := 1.0

## Outward and across for each skirt chain, as the body rests: [[bones], outward, across]
static func laid_out(sk: Skeleton3D) -> Array:
	var out: Array = []
	var middle := Vector3.ZERO
	for c: Array in Person.spring_chains(sk):
		if c[0] != "Skirt":
			continue
		var bones: Array = []
		for i in 3:
			var b := sk.find_bone(String(c[1]).left(-1) + str(i + 1))
			if b >= 0:
				bones.append(b)
		out.append([bones])
		middle += sk.get_bone_global_rest(bones[0]).origin
	middle /= maxi(out.size(), 1)
	for c: Array in out:
		var away := ((sk.get_bone_global_rest(c[0][0]).origin - middle) * Vector3(1, 0, 1)).normalized()
		c.append(away)
		c.append(away.cross(Vector3.UP).normalized())
	return out

## How far outside each bone the skirt's cloth lies, chain by chain (tools/bake_moves.gd keeps it with
## the model's moves, as it takes reading the whole mesh).
static func measure(model: Node, sk: Skeleton3D) -> Array:
	var points := PackedVector3Array()
	for m: MeshInstance3D in model.find_children("TunicSkirt*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			points.append_array(m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	var out: Array = []
	for c: Array in laid_out(sk):
		var row: Array = []
		var from := sk.get_bone_global_rest(c[0][0]).origin
		var centre := Vector3(from.x, 0.0, from.z) - (c[1] as Vector3) * Vector2(from.x, from.z).length()
		for i in c[0].size():
			var at := sk.get_bone_global_rest(c[0][i])
			var next: Vector3 = sk.get_bone_global_rest(c[0][i + 1]).origin if i + 1 < c[0].size() else at.origin + at.basis.y.normalized() * (at.origin.distance_to(sk.get_bone_global_rest(c[0][i - 1]).origin))
			var sum := 0.0
			var n := 0
			for p in points:
				if p.y > at.origin.y or p.y < next.y:
					continue
				var flat := Vector3(p.x, 0.0, p.z) - Vector3(centre.x, 0.0, centre.z)
				if flat.normalized().dot(c[1]) < 0.965:
					continue
				var line := at.origin.lerp(next, (at.origin.y - p.y) / maxf(at.origin.y - next.y, 0.001))
				sum += (p - line).dot(c[1])
				n += 1
			row.append(sum / n if n > 0 else (row[-1] if row.size() > 0 else 0.0))
		out.append(row)
	return out

func set_up(sk: Skeleton3D, cloth: Array) -> void:
	_k = sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 0.976
	chains = laid_out(sk)
	for i in chains.size():
		chains[i].append(cloth[i] if i < cloth.size() else [0.0, 0.0, 0.0])
	# (Under a skirt to the ankle no one sees the breeches, so nothing of them can come through it.)
	var hem: float = sk.get_bone_global_rest(chains[0][0][-1]).origin.y - 0.2 * _k if chains.size() > 0 else 1.0
	if hem < 0.25 * _k:
		for n in sk.find_children("Breeches*", "MeshInstance3D", true, false):
			n.visible = false
	for s: String in ["Left", "Right"]:
		legs.append([sk.find_bone(s + "UpLeg"), sk.find_bone(s + "Leg"), sk.find_bone(s + "Foot")])

## The legs as rows of points from the hip down: [where, how thick].
func _along(sk: Skeleton3D) -> Array:
	var points: Array = []
	for l: Array in legs:
		var a := sk.get_bone_global_pose(l[0]).origin
		var b := sk.get_bone_global_pose(l[1]).origin
		var c := sk.get_bone_global_pose(l[2]).origin
		for f: Array in LEG:
			points.append([a.lerp(b, f[0]), float(f[1]) * _k])
		for f: Array in CALF:
			points.append([b.lerp(c, f[0]), float(f[1]) * _k])
	return points

var seated := false      # (over a lap the skirt is laid by the pose itself: WorkMoves)

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or seated or chains.is_empty():
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and cam.global_position.distance_squared_to(sk.global_position) > NEAR * NEAR:
		return
	var pelvis := sk.get_bone_parent(chains[0][0][0])
	var hips := sk.get_bone_global_pose(pelvis).basis.orthonormalized() * sk.get_bone_global_rest(pelvis).basis.orthonormalized().inverse()
	var points := _along(sk)
	for c: Array in chains:
		var out: Vector3 = hips * (c[1] as Vector3)
		var across: Vector3 = hips * (c[2] as Vector3)
		var bones: Array = c[0]
		# How the springs would have each bone hang, before those above it are turned.
		var hangs: Array = bones.map(func(b: int) -> float:
			var y := sk.get_bone_global_pose(b).basis.y.normalized()
			return atan2(y.dot(out), -y.y))
		var turned := false
		for i in bones.size():
			var at := sk.get_bone_global_pose(bones[i])
			var need: float = hangs[i]
			for q: Array in points:
				var d: Vector3 = q[0] - at.origin
				if d.y > -0.1 * _k:
					continue
				var side := absf(d.dot(across)) / (WIDE * _k)
				if side < 1.0:
					var room: float = float(q[1]) * sqrt(1.0 - side * side) - float(c[3][i])
					need = maxf(need, atan2(d.dot(out) + room, -d.y))
			need = minf(need, MOST)
			if turned or need > float(hangs[i]) + 0.002:
				turned = true
				var y := at.basis.y.normalized()
				at.basis = Basis(across, need - atan2(y.dot(out), -y.y)) * at.basis
				sk.set_bone_global_pose(bones[i], at)
