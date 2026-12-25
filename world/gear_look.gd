## Puts what is worn (core/gear.gd) on a person's body: the blade and the bow, a shield, a helm that is made to
## the head and hair it sits on, the stuff the tunic is of, and bracers over the sleeves. The same for the hero
## and for anyone else who wears such things.
class_name GearLook
extends RefCounted

## What the tunic is made of under each kind of body armour.
const STUFFS := {
	"quilted": {"stuff": "quilted_linen", "metal": 0.0, "colour": Color(0.78, 0.72, 0.6), "size": 1.0, "bumps": 1.0},
	"leather": {"stuff": "brown_leather", "metal": 0.0, "colour": Color(0.62, 0.5, 0.42), "size": 1.0, "bumps": 1.0},
	"mail": {"stuff": "mail_rings", "metal": 0.85, "colour": Color(0.8, 0.79, 0.78), "size": 2.0, "bumps": 1.0},
	"mail_fine": {"stuff": "mail_rings", "metal": 0.95, "colour": Color(1.15, 1.17, 1.22), "size": 3.0, "bumps": 1.0},
}
const BOWS := {"yew": [1.0, Color(0.55, 0.36, 0.2)], "short": [0.78, Color(0.42, 0.26, 0.15)], "long": [1.08, Color(0.36, 0.2, 0.12)]}

static func dress(p: Person, worn: Dictionary, _people := "men") -> void:
	if p.skeleton() == null:
		return
	var now := worn.duplicate()
	if p.get_meta("gear", {"": ""}) == now:
		return
	p.set_meta("gear", now)
	p.change_blade(String(Gear.piece(worn, "blade").get("shape", "sword")))
	var b: Array = BOWS[Gear.piece(worn, "bow").get("shape", "yew")]
	p.change_bow(b[0], b[1])
	var s: String = Gear.piece(worn, "shield").get("shape", "")
	p.give_shield(null if s == "" else WeaponFactory.shield(s == "iron"))
	helm(p, String(Gear.piece(worn, "head").get("shape", "")))
	bracers(p, String(Gear.piece(worn, "hands").get("shape", "")))
	stuff(p, STUFFS.get(Gear.piece(worn, "body").get("shape", ""), {}))

## The tunic, its sleeves and its skirt of this stuff ({}: of cloth again).
static func stuff(p: Person, a: Dictionary) -> void:
	if a.is_empty():
		p.tints.erase("armour")
	else:
		p.tints["armour"] = a
	for m: MeshInstance3D in p.skeleton().find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.mesh.get_surface_count() == 0:
			continue
		var raw := m.mesh.surface_get_material(0) as BaseMaterial3D
		if raw and PersonLook.kind_of(raw.resource_name) == "cloth" and PersonLook.garment_of(raw.resource_name) == "tunic":
			var made := PersonLook.fix(raw, p.tints)
			m.set_surface_override_material(0, made)
			if p.outfit:
				p.outfit.made_of("tunic", made)

# ------------------------------------------------------------------ helms

static func _on(p: Person, bone: String, name: String) -> BoneAttachment3D:
	var sk := p.skeleton()
	if sk.has_node(name):
		var old := sk.get_node(name)
		sk.remove_child(old)
		old.free()
	var at := BoneAttachment3D.new()
	at.name = name
	at.bone_name = bone
	sk.add_child(at)
	return at

static func _off(p: Person, name: String) -> void:
	if p.skeleton().has_node(name):
		var old := p.skeleton().get_node(name)
		p.skeleton().remove_child(old)
		old.free()

## The head and the hair on it above the brow, in the head bone's own space: [middle, half widths], for a helm to go over.
static func crown(p: Person) -> Array:
	var sk := p.skeleton()
	var i := sk.find_bone("Head")
	var inv := sk.get_bone_global_rest(i).affine_inverse()
	var up := sk.get_bone_global_rest(i).origin.y + BROW
	var out := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for m: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null or m.mesh.get_surface_count() == 0 or m.mesh.surface_get_material(0) == null:
			continue
		var kind := PersonLook.kind_of(m.mesh.surface_get_material(0).resource_name)
		if not kind in ["skin", "hair"]:
			continue
		var pts: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for k in range(0, pts.size(), 3):
			if pts[k].y > up:
				var q: Vector3 = inv * pts[k]
				out[0].append(q.x)
				out[1].append(q.y)
				out[2].append(q.z)
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	for a in 3:
		if out[a].is_empty():
			return [Vector3(0, 0.12, 0.02), Vector3(0.09, 0.1, 0.11)]
		out[a].sort()
		lo[a] = out[a][int(out[a].size() * 0.015)]      # (a stray lock does not make the helm larger)
		hi[a] = out[a][int(out[a].size() * 0.985)]
	return [(lo + hi) * 0.5, (hi - lo) * 0.5]
const BROW := 0.085            # metres over the head's joint: a helm's rim sits here

static func helm(p: Person, shape: String) -> void:
	if shape == "":
		_off(p, "Helm")
		return
	var c := crown(p)
	var at := _on(p, "Head", "Helm")
	var mid: Vector3 = c[0]
	var half: Vector3 = c[1] + Vector3(0.012, 0.014, 0.012)
	var sk := p.skeleton()
	var rim := float(mid.y - (c[1] as Vector3).y) - 0.004
	var top := float(mid.y + half.y)
	# The bone's own axes: which way is up and forward in them.
	var turn := sk.get_bone_global_rest(sk.find_bone("Head")).basis.orthonormalized().inverse()
	var fwd: Vector3 = turn * Vector3(0, 0, 1)
	var root := Node3D.new()
	at.add_child(root)
	root.position = Vector3(mid.x, rim, mid.z)
	var face := -1.0 if fwd.z < 0.0 else 1.0      # MakeHuman faces +Z
	var high := top - rim
	var iron := WeaponFactory._mat(Color(0.4, 0.4, 0.41), 0.95, 0.4)
	match shape:
		"cap":
			var linen := WeaponFactory._mat(Color(0.72, 0.65, 0.52), 0.0, 0.95)
			linen.albedo_texture = PersonLook.fabric("quilted_linen", "diff")
			linen.normal_enabled = true
			linen.normal_texture = PersonLook.fabric("quilted_linen", "nor")
			linen.uv1_scale = Vector3(1.6, 0.8, 1)
			_dome(root, half, high, -0.045, face, linen, 2.0, 0.5)
		"iron_cap":
			_dome(root, half, high, -0.012, face, iron, 2.0, 0.0)
			_band(root, half, 0.004, 0.028, WeaponFactory._mat(Color(0.3, 0.29, 0.28), 0.95, 0.5))
			_nose_bar(root, half, face, WeaponFactory._mat(Color(0.3, 0.29, 0.28), 0.95, 0.5))
		"dwarf_helm":
			_dome(root, half, high * 1.04, -0.03, face, iron, 2.3, 0.35)
			var brass := WeaponFactory._mat(Color(0.65, 0.48, 0.2), 1.0, 0.36)
			_band(root, half, 0.006, 0.034, brass)
			_nose_bar(root, half, face, brass)
			for a: float in [0.0, PI * 0.5]:
				_ridge(root, half, high * 1.04, a, brass)

## A dome over the head: `power` 2 is an egg, more is squarer; `drop` is how far it comes down below the rim at
## the back and sides, `cheeks` how much of that at the sides.
static func _dome(root: Node3D, half: Vector3, high: float, drop: float, face: float, m: StandardMaterial3D, power: float, cheeks: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROUND := 40
	const UP := 14
	var at := func(i: int, r: int) -> Vector3:
		var a := TAU * i / ROUND
		var t := maxf(0.0, (r - 1.0) / (UP - 1.0))
		var w := pow(maxf(0.0, 1.0 - pow(t, power)), 1.0 / power)
		var y := high * t
		if r == 0:      # the edge below the rim: open over the face
			var back := smoothstep(0.35, -0.2, cos(a) * face)
			var side := smoothstep(0.5, 0.95, absf(sin(a))) * cheeks
			y = drop * maxf(back, side)
			w = 1.0
		return Vector3(sin(a) * half.x * w, y, cos(a) * half.z * w)
	for r in UP:
		for i in ROUND:
			var q := [at.call(i, r), at.call(i + 1, r), at.call(i + 1, r + 1), at.call(i, r + 1)]
			var uv := [Vector2(i, r), Vector2(i + 1, r), Vector2(i + 1, r + 1), Vector2(i, r + 1)]
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_smooth_group(0)
				st.set_uv((uv[k] as Vector2) / Vector2(ROUND * 0.25, UP))
				st.add_vertex(q[k])
	st.generate_normals()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	WeaponFactory._part(root, MeshKit.finish(st), m)

static func _strip(root: Node3D, a: Callable, n: int, m: StandardMaterial3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var p: Array = a.call(i)
		var q: Array = a.call(i + 1)
		for k in p.size() - 1:
			for v: Vector3 in [p[k], q[k + 1], q[k], p[k], p[k + 1], q[k + 1]]:
				st.add_vertex(v)
	st.generate_normals()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	WeaponFactory._part(root, MeshKit.finish(st), m)

static func _band(root: Node3D, half: Vector3, out: float, high: float, m: StandardMaterial3D) -> void:
	_strip(root, func(i: int) -> Array:
		var a := TAU * i / 48.0
		var d := Vector3(sin(a), 0, cos(a))
		var on := Vector3(d.x * half.x, 0, d.z * half.z)
		return [on + Vector3(0, -0.004, 0), on + d * out + Vector3(0, -0.004, 0), on + d * out + Vector3(0, high, 0), on + Vector3(0, high, 0)], 48, m)

static func _nose_bar(root: Node3D, half: Vector3, face: float, m: StandardMaterial3D) -> void:
	var bar := BoxMesh.new()
	bar.size = Vector3(0.017, 0.085, 0.005)
	WeaponFactory._part(root, bar, m, Vector3(0, -0.028, face * (half.z + 0.012)), Vector3(-0.08 * face, 0, 0))

## A raised rib from one side over the top to the other.
static func _ridge(root: Node3D, half: Vector3, high: float, turn: float, m: StandardMaterial3D) -> void:
	_strip(root, func(i: int) -> Array:
		var t := lerpf(-1.0, 1.0, i / 32.0)
		var up := pow(maxf(0.0, 1.0 - pow(absf(t), 2.3)), 1.0 / 2.3)
		var along := Vector3(sin(turn), 0, cos(turn))
		var across := Vector3(cos(turn), 0, -sin(turn)) * 0.011
		var on := Vector3(along.x * half.x * t, high * up, along.z * half.z * t) * 1.004
		var rise := (along * t + Vector3.UP * up).normalized() * 0.006
		return [on - across, on - across * 0.7 + rise, on + across * 0.7 + rise, on + across], 32, m)

# ------------------------------------------------------------------ bracers

## Leather, or leather with strips of iron, round each forearm over the sleeve. As wide as the sleeve is there.
static func bracers(p: Person, shape: String) -> void:
	for side: String in ["Left", "Right"]:
		_off(p, side + "Bracer")
		if shape == "":
			continue
		var sk := p.skeleton()
		var arm := sk.find_bone(side + "ForeArm")
		var long := sk.get_bone_rest(sk.find_bone(side + "Hand")).origin.length()
		var at := _on(p, side + "ForeArm", side + "Bracer")
		var fit := _sleeve(p, arm, long)
		var hide_ := WeaponFactory._mat(Color(0.5, 0.36, 0.26), 0.0, 0.7)
		hide_.albedo_texture = PersonLook.fabric("brown_leather", "diff")
		hide_.normal_enabled = true
		hide_.normal_texture = PersonLook.fabric("brown_leather", "nor")
		_strip(at, func(i: int) -> Array:
			var a := TAU * i / 24.0
			var row: Array = []
			for k in FIT + 1:
				var c: Array = fit[k]
				var d := Vector3(cos(a), 0, sin(a))
				row.append(Vector3(c[1].x, c[0], c[1].y) + d * (float(c[2]) + (0.004 if k > 0 and k < FIT else 0.001)))
			return row, 24, hide_)
		if shape == "iron":
			var iron := WeaponFactory._mat(Color(0.42, 0.41, 0.41), 0.95, 0.42)
			for n in 7:
				var a := TAU * n / 7.0
				_strip(at, func(i: int) -> Array:
					var c: Array = fit[1 + i]
					var mid := Vector3(c[1].x, c[0], c[1].y)
					var d := Vector3(cos(a), 0, sin(a))
					var w := Vector3(-sin(a), 0, cos(a)) * 0.009
					var out := d * (float(c[2]) + 0.009)
					return [mid + out - w - d * 0.004, mid + out - w * 0.8, mid + out + w * 0.8, mid + out + w - d * 0.004], FIT - 2, iron)

const FIT := 6
## Rings along the forearm: [how far along, middle, radius that clears nearly all of the sleeve there].
static func _sleeve(p: Person, arm: int, long: float) -> Array:
	var sk := p.skeleton()
	var inv := sk.get_bone_global_rest(arm).affine_inverse()
	var from := long * 0.48
	var to := long * 0.93
	var near: Array = []
	for k in FIT + 1:
		near.append(PackedVector3Array())
	for m: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null or m.mesh.get_surface_count() == 0 or m.mesh.surface_get_material(0) == null:
			continue
		var kind := PersonLook.kind_of(m.mesh.surface_get_material(0).resource_name)
		if not kind in ["skin", "cloth"] or PersonLook.garment_of(m.mesh.surface_get_material(0).resource_name) == "cloak":
			continue
		for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var q := inv * v
			if q.y > from - 0.03 and q.y < to + 0.03 and Vector2(q.x, q.z).length() < 0.11:
				near[clampi(roundi((q.y - from) / (to - from) * FIT), 0, FIT)].append(q)
	var out: Array = []
	for k in FIT + 1:
		var mid := Vector2.ZERO
		for q: Vector3 in near[k]:
			mid += Vector2(q.x, q.z)
		mid /= maxf(near[k].size(), 1.0)
		var far := PackedFloat32Array()
		for q: Vector3 in near[k]:
			far.append(Vector2(q.x, q.z).distance_to(mid))
		far.sort()
		out.append([lerpf(from, to, k / float(FIT)), mid, far[int(far.size() * 0.96)] + 0.003 if not far.is_empty() else 0.045])
	return out
