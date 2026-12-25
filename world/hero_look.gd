## Makes a Person of the hero the player has made (core/hero_shape.gd): the face and the body are moved, point
## by point, as MakeHuman moves them (assets/people/looks, from tools/people/make_morphs.py), the hair, beard
## and brows chosen are set on the head, and the colours laid on. The points are moved once, when something is
## changed, so a hero of one's own costs no more to draw than any other person.
class_name HeroLook
extends RefCounted

const FOLDER := "res://assets/people/looks"
const PIECES := "res://assets/people/pieces"
const LEAST := 0.0005
const BODY_PARTS := ["Tunic", "Belt", "ShirtCollar", "ShirtCuffs", "Breeches", "Boots", "Robe", "Pouch", "Sheath", "KnifeHilt", "TunicSkirt", "TunicSkirtTrim", "Apron", "Cloak"]
const CLOAK_PARTS := ["Cloak", "Clasp"]

static var _files := {}

var person: Person
var look: Dictionary
var cut: Dictionary                # the form of the clothes on this body (world/outfit_form.gd)
var _of: Dictionary                # what the file knows of this body
var _parts := {}                   # name -> {node, arrays, at, nor, format, material}
var _ends := {}                    # how far along each target the points are now
var _head_at: PackedVector3Array
var _shown := {}                   # slot -> [piece, nodes]
var _task := -1
var _measured := {}
var _stale := false                # the body has changed since the clothes were cut

static func _file(name: String) -> Dictionary:
	if not _files.has(name):
		var path := FOLDER.path_join(name + ".res")
		_files[name] = load(path).get_meta("look") if ResourceLoader.exists(path) else {}
	return _files[name]

## How far along each target the modelled face is.
static func now(body: String) -> Dictionary:
	return _file(body).get("now", {})

static func model_of(d: Dictionary) -> String:
	return HeroShape.BODIES[d.get("body", "man")].model

## On a person whose model has just been set up, before their clothes are.
func _init(who: Person, d: Dictionary) -> void:
	person = who
	_of = _file(d.body)
	_head_at = (_of.head.at as PackedVector3Array).duplicate()
	if Skills.people(d.get("people", "men")).get("bare_feet", false):
		_go_bare(d.body)
	for m: MeshInstance3D in who.skeleton().find_children("*", "MeshInstance3D", true, false):
		var stuff := m.mesh.surface_get_material(0)
		if _of.parts.has(String(m.name)):
			var arr := m.mesh.surface_get_arrays(0)
			_parts[String(m.name)] = {"node": m, "arrays": arr, "at": arr[Mesh.ARRAY_VERTEX], "nor": arr[Mesh.ARRAY_NORMAL],
				"wide": m.mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS, "stuff": stuff}
		elif PersonLook.kind_of(stuff.resource_name) == "hair" or stuff.resource_name.to_lower().contains("eyebrow"):
			m.visible = false      # (their own; the chosen ones are set on instead)
	change(d, false)
	cut = _cut_now()
	_stale = false

## The skin and the breeches of one who wears no boots, in place of the model's own.
func _go_bare(body: String) -> void:
	var theirs := (load(PIECES.path_join("bare_%s.glb" % body)) as PackedScene).instantiate()
	var points: Dictionary = _file("bare_" + body).parts
	_of = _of.duplicate()
	_of.parts = _of.parts.duplicate()
	for m: MeshInstance3D in theirs.find_children("*", "MeshInstance3D", true, false):
		var on: MeshInstance3D = person.skeleton().get_node(String(m.name))
		var stuff := on.get_surface_override_material(0)
		var named := on.mesh.surface_get_material(0)
		on.mesh = m.mesh.duplicate()
		on.mesh.surface_set_material(0, named)
		on.skin = m.skin
		on.set_surface_override_material(0, stuff)
		_of.parts[String(m.name)] = points[String(m.name)]
	theirs.free()
	person.skeleton().get_node("Boots").visible = false
	_of.parts.erase("Boots")

## Whether the other can be made of this one without a new model.
static func same_model(a: Dictionary, b: Dictionary) -> bool:
	return a.get("body", "man") == b.get("body", "man") and Skills.people(a.get("people", "men")).get("bare_feet", false) == Skills.people(b.get("people", "men")).get("bare_feet", false)

## Everything as `d` has it. Only what has changed is worked on.
func change(d: Dictionary, dress := true) -> void:
	var was := look
	look = d.duplicate(true)
	var moved := _move(HeroShape.ends(d, _of.now))
	if was.is_empty() or was.hair != d.hair:
		_set_on("hair", d.hair)
		if dress:
			person.dress()
	if was.is_empty() or was.beard != d.beard:
		_set_on("beard", d.beard)
	if was.is_empty() or was.brow != d.brow:
		_set_on("brow", "brow_%02d" % int(d.brow))
	if moved.head:
		for slot: String in _shown:
			_fit(slot)
	_colour(was)
	person.scale = Vector3.ONE * HeroShape.tall(d)
	if not was.is_empty() and was.get("people", "men") != d.get("people", "men"):
		person.look = d
		person._kin()
	if not was.is_empty() and was.wears_cloak != d.wears_cloak and dress:
		person.dress()
	_stale = _stale or moved.body

# ------------------------------------------------------------------ the shape

## Moves every point by as much as the sliders have gone since. {body, head}: whether those moved.
func _move(to: Dictionary) -> Dictionary:
	var by := {}
	for e: String in to:
		var d: float = to[e] - float(_ends.get(e, 0.0))
		if absf(d) > LEAST:
			by[e] = d
			_ends[e] = to[e]
	var out := {"body": false, "head": false}
	if by.is_empty():
		return out
	for n: String in _parts:
		var ends: Dictionary = _of.parts[n]
		var part: Dictionary = _parts[n]
		var at: PackedVector3Array = part.at
		var nor: PackedVector3Array = part.nor
		var some := false
		for e: String in by:
			if not ends.has(e):
				continue
			some = true
			var w: float = by[e]
			var idx: PackedInt32Array = ends[e][0]
			var p: PackedVector3Array = ends[e][1]
			var q: PackedVector3Array = ends[e][2]
			for i in idx.size():
				var v := idx[i]
				at[v] += p[i] * w
				nor[v] += q[i] * w
		if not some:
			continue
		part.at = at
		part.nor = nor
		out.body = out.body or n in BODY_PARTS and n != "Cloak" and n != "ShirtCollar"
		_lay(part)
	for e: String in by:
		if _of.head.ends.has(e):
			out.head = true
			var idx: PackedInt32Array = _of.head.ends[e][0]
			var p: PackedVector3Array = _of.head.ends[e][1]
			for i in idx.size():
				_head_at[idx[i]] += p[i] * float(by[e])
	# The shoulders and the hips go with the body, and the arms and legs with them.
	var sk := person.skeleton()
	var shift := {}
	for e: String in _ends:
		if absf(_ends[e]) > LEAST and _of.bones.has(e):
			for b: String in _of.bones[e]:
				shift[b] = (shift.get(b, Vector3.ZERO) as Vector3) + (_of.bones[e][b] as Vector3) * float(_ends[e])
	for b: String in shift:
		var i := sk.find_bone(b)
		var up := sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.orthonormalized().inverse()
		sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin + up * (shift[b] as Vector3))
	return out

func _lay(part: Dictionary) -> void:
	var node: MeshInstance3D = part.node
	var skin := node.get_surface_override_material(0)
	var arr: Array = part.arrays
	arr[Mesh.ARRAY_VERTEX] = part.at
	arr[Mesh.ARRAY_NORMAL] = part.nor
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, part.wide)
	m.surface_set_material(0, part.stuff)
	node.mesh = m
	node.set_surface_override_material(0, skin)

# ------------------------------------------------------------------ hair, beards and brows

func _set_on(slot: String, piece: String) -> void:
	var sk := person.skeleton()
	if _shown.has(slot):
		for n: Dictionary in _shown[slot][1]:
			person.lose(n.node)
		_shown.erase(slot)
	if slot == "hair":
		sk.set_meta("hair", [])
	if piece == "" or not ResourceLoader.exists(PIECES.path_join(piece + ".glb")):
		return
	var model := (load(PIECES.path_join(piece + ".glb")) as PackedScene).instantiate()
	var theirs: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var nodes: Array = []
	for m: MeshInstance3D in theirs.find_children("*", "MeshInstance3D", true, false):
		var arr := m.mesh.surface_get_arrays(0)
		var on := MeshInstance3D.new()
		on.name = "%s_%s" % [slot, m.name]
		nodes.append({"node": on, "arrays": arr, "at": arr[Mesh.ARRAY_VERTEX], "wide": m.mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS,
			"stuff": m.mesh.surface_get_material(0), "skin": m.skin, "grows": _file("pieces").pieces[piece].get(String(m.name), []), "bones": theirs})
	# The locks of long hair hang on bones of their own.
	var locks: Array = []
	for c: Array in Person.hair_chains(theirs):
		var row: Array = []
		for b: int in c:
			var n := theirs.get_bone_name(b)
			var i := sk.find_bone(n)
			if i < 0:
				i = sk.add_bone(n)
			sk.set_bone_parent(i, sk.find_bone(theirs.get_bone_name(theirs.get_bone_parent(b))))
			row.append(i)
		locks.append(row)
	if slot == "hair":
		sk.set_meta("hair", locks)
	for n: Dictionary in nodes:
		n.rests = []
		for k in (n.skin as Skin).get_bind_count():
			var b: String = n.skin.get_bind_name(k)
			if b == "":
				b = theirs.get_bone_name(n.skin.get_bind_bone(k))
			n.rests.append([b, theirs.get_bone_global_rest(theirs.find_bone(b))])
	for n: Dictionary in nodes:
		n.erase("bones")
	_shown[slot] = [piece, nodes]
	model.free()
	_fit(slot, true)

## Sets a head of hair (or a beard, or brows) where the head now is.
func _fit(slot: String, new := false) -> void:
	var sk := person.skeleton()
	var from: PackedVector3Array = _file("pieces").head
	var off := PackedVector3Array()
	off.resize(from.size())
	var all := Vector3.ZERO
	for i in from.size():
		off[i] = _head_at[i] - from[i]
		all += off[i]
	all /= from.size()
	var locks := sk.get_meta("hair", []) as Array
	for n: Dictionary in _shown[slot][1]:
		var at: PackedVector3Array = (n.at as PackedVector3Array).duplicate()
		if not n.grows.is_empty():
			var on: PackedInt32Array = n.grows[0]
			var w: PackedFloat32Array = n.grows[1]
			for i in at.size():
				var k := i * 3
				at[i] += off[on[k]] * w[k] + off[on[k + 1]] * w[k + 1] + off[on[k + 2]] * w[k + 2]
		n.arrays[Mesh.ARRAY_VERTEX] = at
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, n.arrays, [], {}, n.wide)
		m.surface_set_material(0, n.stuff)
		var node: MeshInstance3D = n.node
		node.mesh = m
		if not new:
			continue
		var skin := Skin.new()
		for r: Array in n.rests:
			var i := sk.find_bone(r[0])
			if locks.any(func(row: Array) -> bool: return row.has(i)):      # (each lock's own bone, moved with the head)
				var rest: Transform3D = r[1]
				rest.origin += all
				var up := sk.get_bone_parent(i)
				sk.set_bone_rest(i, sk.get_bone_global_rest(up).affine_inverse() * rest)
				sk.reset_bone_pose(i)
			skin.add_named_bind(r[0], sk.get_bone_global_rest(i).affine_inverse())
		node.skin = skin
		sk.add_child(node)
		node.skeleton = NodePath("..")
		node.set_surface_override_material(0, PersonLook.fix(n.stuff, HeroShape.tints(look)))
		person.share(node)

# ------------------------------------------------------------------ colours

func _colour(was: Dictionary) -> void:
	var tints := HeroShape.tints(look)
	var dyed: bool = was.is_empty() or was.clothes != look.clothes or was.hair_colour != look.hair_colour or was.hair != look.hair or was.beard != look.beard or was.brow != look.brow
	var sk := person.skeleton()
	for m: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		var stuff := m.mesh.surface_get_material(0) if m.mesh and m.mesh.get_surface_count() > 0 else null
		if stuff == null or stuff.resource_name == "" or m.get_surface_override_material_count() == 0:
			continue
		var kind := PersonLook.kind_of(stuff.resource_name)
		var on := m.get_surface_override_material(0) as BaseMaterial3D
		match kind:
			"skin":
				if was.is_empty() or was.skin != look.skin:
					var file := skin_files(look.skin)
					on.albedo_texture = load(file[0])
					on.normal_texture = load(file[1])
					on.roughness_texture = load(file[2])
				on.albedo_color = HeroShape.tone(look.tone)
			"eyes":
				on.albedo_texture = PersonLook.shared(look.eyes + "_eye")
			"hair", "lashes", "cloth":
				if dyed:
					m.set_surface_override_material(0, PersonLook.fix(stuff, tints))
		if String(m.name) in CLOAK_PARTS and String(m.name) != "Cloak":
			m.visible = look.wears_cloak
		if String(m.name) == "ShirtCollar":      # (a full beard lies over it)
			m.visible = look.beard in ["", "beard_moustache"]
	if person.tints.has("armour"):      # (what is worn over it stays: world/gear_look.gd)
		tints["armour"] = person.tints.armour
	person.tints = tints
	if person.outfit and dyed:
		person.outfit.dye(tints)
	if dyed:
		GearLook.stuff(person, tints.get("armour", {}))

static var _skins := {}
## The skin of one of the people of the game: [colour, bumps, shine].
static func skin_files(who: String) -> Array:
	if not _skins.has(who):
		var folder := "res://assets/people/"
		var age := ""
		for a: String in ["young", "middleage", "old"]:
			for s: String in ["male", "female"]:
				var f := folder + "%s_%s_lightskinned_%s_diffuse.png" % [who, a, s]
				if ResourceLoader.exists(f):
					age = f
		_skins[who] = [age, folder + who + "_skin_nor.jpg", folder + who + "_skin_rough.jpg"]
	return _skins[who]

# ------------------------------------------------------------------ the clothes on this body

## The form the clothes hang in: the one worked out for the model, or measured on this body if it is another.
func form() -> Dictionary:
	var out := cut.duplicate()
	if not look.wears_cloak:
		out.erase("cloak")
	return out

func _as_modelled() -> bool:
	for e: String in _of.bones:
		if absf(float(_ends.get(e, 0.0))) > 0.02:
			return false
	return true

func _cut_now() -> Dictionary:
	if _as_modelled():
		return OutfitForm.of(person.model_path)
	return OutfitForm.measure(person.skeleton(), _still(), _shapes())

## The skeleton at rest, for the measuring (which may go on beside the game).
func _still() -> Skeleton3D:
	var sk := person.skeleton()
	var out := Skeleton3D.new()
	for i in sk.get_bone_count():
		out.add_bone(sk.get_bone_name(i))
	for i in sk.get_bone_count():
		out.set_bone_parent(i, sk.get_bone_parent(i))
		out.set_bone_rest(i, sk.get_bone_rest(i))
	return out

func _shapes() -> Dictionary:
	var out := {}
	for n: String in BODY_PARTS:
		if _parts.has(n):
			out[n] = [_parts[n].at, _parts[n].arrays, _parts[n].node.skin]
	return out

## Called while the hero is being made: once the sliders rest, the clothes are cut anew beside the game.
func tailor() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		finish()
	if _stale:
		_stale = false
		if _as_modelled():
			cut = OutfitForm.of(person.model_path)
			person.dress()
			return
		var still := _still()
		var shapes := _shapes()
		_task = WorkerThreadPool.add_task(func() -> void:
			_measured = OutfitForm.measure(null, still, shapes)
			still.free())

func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		cut = _measured
		person.dress()
