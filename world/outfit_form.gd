## The cut of a person's clothes and the shape of the body under them, measured from their model once
## (tools/bake_moves.gd keeps it beside their moves): how thick each limb is in its sleeve, the trunk in
## slices, the net a skirt is made of, and a cloak cut to the shoulders. world/outfit.gd makes cloth of it.
class_name OutfitForm
extends RefCounted

const SKIRT_COLS := 16
const CLOAK_COLS := 17
const CLOAK_HELD := 3          # rows that lie on the shoulders: neck, collar bone, and the line it falls from
const CLOAK_FREE := 9
const HOOD_ROWS := 7
const ROUND := 150.0           # degrees to either side that it goes round the neck
const LEGS := 6                # (the first of them)
const LIMBS := [["LeftUpLeg", "LeftLeg"], ["LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg"], ["RightLeg", "RightFoot"],
	["LeftFoot", "LeftToeBase"], ["RightFoot", "RightToeBase"],
	["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"], ["LeftHand", "LeftHandFinger1"], ["RightHand", "RightHandFinger1"]]
const SLICE := 0.045
const FLARE := 0.3             # how much wider a cloak is cut for each metre down

static func of(model_path: String) -> Dictionary:
	var file := Steady.path_of(model_path)
	return (load(file) as AnimationLibrary).get_meta("outfit", {}) if ResourceLoader.exists(file) else {}

## Every point of the parts named: [where, its bones, their weights, the triangles]
## (`shapes`: a hero of the player's own is measured by these instead: name -> [points, arrays, skin].)
static func _parts(model: Node, names: Array, shapes := {}) -> Dictionary:
	var out := {"at": PackedVector3Array(), "who": [], "tris": PackedInt32Array()}
	if not shapes.is_empty():
		for n: String in names:
			if shapes.has(n):
				_take(out, shapes[n][1], shapes[n][0], shapes[n][2], null)
		return out
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not names.has(String(m.name)):
			continue
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			_take(out, arr, arr[Mesh.ARRAY_VERTEX], m.skin, m.get_node(m.skeleton) as Skeleton3D)
	return out

static func _take(out: Dictionary, arr: Array, v: PackedVector3Array, skin: Skin, sk: Skeleton3D) -> void:
	var base: int = out.at.size()
	var b: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := b.size() / v.size()
	var names := PackedStringArray()
	for k in skin.get_bind_count():
		var n: String = skin.get_bind_name(k)
		names.append(n if n != "" or sk == null else sk.get_bone_name(skin.get_bind_bone(k)))
	out.at.append_array(v)
	for i in v.size():
		var row := {}
		for k in per:
			if w[i * per + k] > 0.01:
				var n := names[b[i * per + k]]
				row[n] = float(row.get(n, 0.0)) + w[i * per + k]
		out.who.append(row)
	for i: int in arr[Mesh.ARRAY_INDEX]:
		out.tris.append(base + i)

static func _main(row: Dictionary) -> String:
	var best := ""
	for n: String in row:
		if best == "" or row[n] > row[best]:
			best = n
	return best

## The farthest place a ray from inside comes out of the cloth.
static func _out(p: Dictionary, from: Vector3, way: Vector3) -> Vector3:
	var best := Vector3.INF
	var far := -1.0
	var at: PackedVector3Array = p.at
	var t: PackedInt32Array = p.tris
	for i in range(0, t.size(), 3):
		var a := at[t[i]]
		var b := at[t[i + 1]]
		var c := at[t[i + 2]]
		var mid := (a + b + c) / 3.0 - from
		if mid.dot(way) < 0.0 or mid.cross(way).length_squared() > 0.0025:
			continue
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, way, a, b, c)
		if hit != null and from.distance_squared_to(hit) > far:
			far = from.distance_squared_to(hit)
			best = hit
	return best

## The bones a point on the body goes with: those of the nearest points of the clothes there. What hangs
## from the shoulders does not follow the arms, and a skirt's band does not follow the thighs.
static func _goes_with(p: Dictionary, at: Vector3) -> Dictionary:
	var near: Array = []
	for i in p.at.size():
		var d: float = p.at[i].distance_squared_to(at)
		if near.size() < 12 or d < near[-1][0]:
			near.append([d, i])
			near.sort_custom(func(a, b): return a[0] < b[0])
			near.resize(mini(near.size(), 12))
	var sum := {}
	var all := 0.0
	for q: Array in near:
		for n: String in p.who[q[1]]:
			var to := n
			if n.begins_with("LeftArm") or n.begins_with("LeftFore"):
				to = "LeftShoulder"
			elif n.begins_with("RightArm") or n.begins_with("RightFore"):
				to = "RightShoulder"
			elif n.begins_with("Skirt") or n.contains("UpLeg") or n.contains("HipJoint"):
				to = "Hips"
			elif n.begins_with("Cloak") or n.begins_with("Hair"):
				to = "Spine1"
			sum[to] = float(sum.get(to, 0.0)) + float(p.who[q[1]][n])
			all += float(p.who[q[1]][n])
	var out := {}
	for n: String in sum:
		if sum[n] / all > 0.03:
			out[n] = sum[n] / all
	return out

static func measure(model: Node, sk: Skeleton3D, shapes := {}) -> Dictionary:
	var rest := func(b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(b)).origin
	var k: float = rest.call("Hips").y / 0.976
	var out := {"k": k}
	var body := _parts(model, ["Tunic", "Belt", "ShirtCollar", "ShirtCuffs", "Breeches", "Boots", "Robe"], shapes)
	var gear := _parts(model, ["Pouch", "Sheath", "KnifeHilt"], shapes)
	out["limbs"] = _limbs(body, rest, k)
	out["trunk"] = _trunk(body, {}, rest, k)
	out["trunk_gear"] = _trunk(body, gear, rest, k)
	var skirt := _parts(model, ["TunicSkirt"], shapes)
	if skirt.at.size() > 0:
		out["skirt"] = _skirt(model, skirt, rest, k, shapes)
	var cloak := _parts(model, ["Cloak"], shapes)
	if cloak.at.size() > 0:
		var low := INF
		for p: Vector3 in cloak.at:
			low = minf(low, p.y)
		out["cloak"] = _cloak(_parts(model, ["Tunic", "ShirtCollar"], shapes), rest, k, low)
	return out

static func _limbs(body: Dictionary, rest: Callable, k: float) -> Array:
	var out: Array = []
	for l: Array in LIMBS:
		var a: Vector3 = rest.call(l[0])
		var b: Vector3 = rest.call(l[1])
		var u := b - a
		var ends: Array = [[], []]
		for i in body.at.size():
			if _main(body.who[i]) != l[0]:
				continue
			var f: float = (body.at[i] - a).dot(u) / u.length_squared()
			if f > 0.12 and f < 1.0:
				ends[0 if f < 0.55 else 1].append((body.at[i] - a - u * f).length())
		var thick: Array = [0.05 * k, 0.05 * k]
		if l[0].contains("Foot"):
			thick = [0.06 * k, 0.045 * k]
		elif l[0].contains("Hand"):
			thick = [0.045 * k, 0.035 * k]
		else:
			for e in 2:
				if ends[e].size() > 8:
					ends[e].sort()
					thick[e] = ends[e][int(ends[e].size() * (0.985 if l[0].contains("Leg") else 0.93))]
		out.append([l[0], l[1], thick[0], thick[1]])
	return out

const TRUNK := ["Hips", "LHipJoint", "RHipJoint", "LowerBack", "Spine", "Spine1", "LeftShoulder", "RightShoulder", "Neck"]
static func _trunk(body: Dictionary, gear: Dictionary, rest: Callable, k: float) -> Array:
	var from: float = rest.call("Hips").y - 0.14 * k
	var to: float = rest.call("LeftArm").y + 0.02 * k
	var n := int((to - from) / (SLICE * k)) + 1
	var rows: Array = []
	for i in n:
		rows.append([])
	var arm: float = rest.call("LeftArm").x
	for p: Dictionary in [body, gear]:
		if p.is_empty():
			continue
		for i in p.at.size():
			var q: Vector3 = p.at[i]
			if p == body and (not _main(p.who[i]) in TRUNK and not _main(p.who[i]).contains("UpLeg") and not _main(p.who[i]).begins_with("Skirt") or absf(q.x) > arm):
				continue
			var y := (q.y - from) / (SLICE * k)
			for r in [int(floor(y)), int(floor(y)) + 1]:
				if r >= 0 and r < n:
					rows[r].append(q)
	var out: Array = []
	for r in n:
		var x := 0.02
		var z0 := INF
		var z1 := -INF
		for q: Vector3 in rows[r]:
			x = maxf(x, absf(q.x))
			z0 = minf(z0, q.z)
			z1 = maxf(z1, q.z)
		if rows[r].is_empty():
			var last: PackedFloat32Array = out[-1].duplicate() if out.size() > 0 else PackedFloat32Array([0, 0.1 * k, 0.1 * k, 0.1 * k, 0.0])
			last[0] = from + r * SLICE * k
			out.append(last)
			continue
		var mid := (z0 + z1) * 0.5
		var deep := (z1 - z0) * 0.5
		var more := 1.0
		for q: Vector3 in rows[r]:      # (an oval round them all)
			more = maxf(more, sqrt(pow(q.x / x, 2.0) + pow((q.z - mid) / deep, 2.0)))
		out.append(PackedFloat32Array([from + r * SLICE * k, x * more, deep * more, deep * more, mid]))
	return out

static func _skirt(model: Node, cloth: Dictionary, rest: Callable, k: float, shapes := {}) -> Dictionary:
	var top := -INF
	var hem := INF
	for p: Vector3 in cloth.at:
		top = maxf(top, p.y)
		hem = minf(hem, p.y)
	top -= 0.015 * k
	hem += 0.015 * k
	var rows := clampi(int((top - hem) / (0.115 * k)) + 2, 5, 9)
	var mid: Vector3 = rest.call("Hips")
	var pts := PackedVector3Array()
	for r in rows:
		var y := lerpf(top, hem, r / float(rows - 1))
		var ring: Array = []
		for c in SKIRT_COLS:
			var a := TAU * c / SKIRT_COLS
			var way := Vector3(sin(a), 0.0, cos(a))
			var hit := _out(cloth, Vector3(mid.x, y, mid.z), way)
			ring.append(Vector2(hit.x - mid.x, hit.z - mid.z).length() if hit != Vector3.INF else -1.0)
		for c in SKIRT_COLS:
			if ring[c] < 0.0:
				var a: float = ring[(c + 1) % SKIRT_COLS]
				var b: float = ring[c - 1]
				ring[c] = maxf(maxf(a, b), Vector2(pts[(r - 1) * SKIRT_COLS + c].x - mid.x, pts[(r - 1) * SKIRT_COLS + c].z - mid.z).length() if r > 0 else 0.12 * k)
		for c in SKIRT_COLS:
			var a := TAU * c / SKIRT_COLS
			var even: float = ring[c] if r == 0 else (ring[c - 1] + 2.0 * ring[c] + ring[(c + 1) % SKIRT_COLS]) / 4.0
			pts.append(Vector3(mid.x + sin(a) * even, y, mid.z + cos(a) * even))
	var out := {"cols": SKIRT_COLS, "rows": rows, "at": pts, "mid": mid}
	var tie: Array = []
	for c in SKIRT_COLS:
		tie.append(_goes_with(cloth, pts[c]))
	out["tie"] = tie
	var trim := _parts(model, ["TunicSkirtTrim"], shapes)
	if trim.at.size() > 0:
		out["trim"] = clampf(0.055 * k / (top - hem), 0.02, 0.2)
	var apron := _parts(model, ["Apron"], shapes)
	if apron.at.size() > 0:
		var wide := 0.0
		var low := INF
		for p: Vector3 in apron.at:
			wide = maxf(wide, absf(atan2(p.x - mid.x, p.z - mid.z)))
			low = minf(low, p.y)
		out["apron"] = [minf(wide, 1.15) / TAU, clampf((top - low) / (top - hem), 0.2, 0.97)]
	return out

## A traveller's cloak: fastened at the throat, laid over both shoulders and thrown back from them, so that
## it falls behind the arms and leaves them free.
static func _cloak(cloth: Dictionary, rest: Callable, k: float, hem: float) -> Dictionary:
	var neck: Vector3 = rest.call("Neck")
	var arm: Vector3 = rest.call("LeftArm")
	var spine: Vector3 = rest.call("Spine1")
	var off := 0.014 * k
	var grid: Array = [[], [], []]
	# Round the neck it is an even ring, just outside the shirt's collar.
	var wide := 0.0
	for i in 12:
		var a := TAU * i / 12.0
		var hit := _out(cloth, neck, Vector3(sin(a), 0.0, cos(a)))
		wide = maxf(wide, minf(neck.distance_to(hit) if hit != Vector3.INF else 0.0, 0.088 * k))
	wide = maxf(wide, 0.07 * k) + 0.006 * k
	var heart := Vector3(0.0, neck.y - 0.06 * k, neck.z)
	# How steeply up (degrees) from inside the neck the cloth is met: behind, over the shoulder, before.
	var lie := func(a: float, slopes: Vector3, over: float) -> Vector3:
		var t := absf(a) / deg_to_rad(90.0)
		var up := deg_to_rad(lerpf(slopes.x, slopes.y, smoothstep(0.0, 1.0, t)) if t < 1.0 else lerpf(slopes.y, slopes.z, smoothstep(1.0, 1.7, t)))
		var way := Vector3(sin(a) * cos(up), sin(up), -cos(a) * cos(up))
		var hit := _out(cloth, heart, way)
		return (hit if hit != Vector3.INF else heart + way * 0.13 * k) + way * over * k
	for c in CLOAK_COLS:
		var u := c / float(CLOAK_COLS - 1) * 2.0 - 1.0
		var s := signf(u)
		var t := absf(u)
		var a := u * deg_to_rad(ROUND)
		grid[0].append(Vector3(sin(a) * wide * 0.96, neck.y - 0.012 * k, neck.z - cos(a) * wide * 1.04))
		grid[1].append(lie.call(a, Vector3(5.0, 32.0, 18.0), 0.014))
		var inner := Vector3(0.0, arm.y - 0.05 * k, spine.z).lerp(Vector3(arm.x * 0.88 * s, arm.y - 0.01 * k, arm.z), smoothstep(0.0, 1.0, t))
		var over := Vector3(0.0, 0.1, -1.0).lerp(Vector3(0.25 * s, 1.0, -0.3), pow(t, 1.6)).normalized()
		var hit := _out(cloth, inner, over)
		grid[2].append((hit if hit != Vector3.INF else inner + over * 0.09 * k) + over * off * (1.0 + t))
	for r in [1, 2]:
		for turn in 2:      # (even, as cloth laid there is)
			var was: Array = grid[r].duplicate()
			for c in range(1, CLOAK_COLS - 1):
				grid[r][c] = (was[c - 1] + was[c] * 2.0 + was[c + 1]) / 4.0
	# The hood, lying folded: a soft roll round the neck that falls over behind.
	var hood := PackedVector3Array()
	for r in HOOD_ROWS:
		for c in CLOAK_COLS:
			var a := (c / float(CLOAK_COLS - 1) * 2.0 - 1.0) * deg_to_rad(ROUND + 14.0)
			var back := 0.5 + 0.5 * cos(a)
			if r < 4:
				var far: float = wide * lerpf([1.0, 1.0, 1.1, 1.22][r], [1.0, 1.0, 1.26, 1.7][r], clampf(back * 1.6, 0.0, 1.0)) * lerpf(1.07, 1.08, back)
				var up: float = lerpf([-0.02, 0.012, 0.022, 0.0][r], [-0.01, 0.042, 0.062, 0.036][r], back)
				hood.append(Vector3(sin(a) * far, neck.y + up * k, neck.z - cos(a) * far))
			else:
				hood.append(lie.call(a, [Vector3(8.0, 36.0, 26.0), Vector3(-22.0, 27.0, 12.0), Vector3(-42.0, 21.0, 4.0)][r - 4], [0.05, 0.05, 0.016][r - 4] * lerpf(0.55, 1.0, back)))
	var pts := PackedVector3Array()
	for r in 3:
		for c in CLOAK_COLS:
			pts.append(grid[r][c])
	var long: float = (grid[2][CLOAK_COLS / 2] as Vector3).y - hem
	for r in CLOAK_FREE:
		var down := long * (r + 1) / CLOAK_FREE
		for c in CLOAK_COLS:
			var p: Vector3 = grid[2][c]
			var u := c / float(CLOAK_COLS - 1) * 2.0 - 1.0
			var flat := Vector3(sin(u * 1.35), 0.0, -cos(u * 1.35))
			pts.append(p + flat * down * FLARE + Vector3.DOWN * down * lerpf(1.0, 0.96, absf(u)))
	var tie: Array = []
	for i in CLOAK_HELD * CLOAK_COLS:
		tie.append(_goes_with(cloth, pts[i]))
	var hood_tie: Array = []
	for p in hood:
		hood_tie.append(_goes_with(cloth, p))
	return {"hood": hood, "hood_tie": hood_tie, "cols": CLOAK_COLS, "rows": CLOAK_HELD + CLOAK_FREE, "at": pts, "tie": tie, "long": long}
