## Works out a skeleton's bone poses at a moment of a clip straight from the animation tracks,
## without a scene tree, so tests can check every pose of every move.
class_name PoseSampler
extends RefCounted

var skel: Skeleton3D
var tracks := {}     # anim name -> {bone index: [rotation track, position track]}

func _init(s: Skeleton3D) -> void:
	skel = s

func _tracks_for(anim: Animation) -> Dictionary:
	var out := {}
	for i in anim.get_track_count():
		var path := anim.track_get_path(i)
		var bone := skel.find_bone(String(path.get_concatenated_subnames()))
		if bone < 0:
			continue
		if not out.has(bone):
			out[bone] = [-1, -1]
		match anim.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				out[bone][0] = i
			Animation.TYPE_POSITION_3D:
				out[bone][1] = i
	return out

## Global (skeleton-space) transform of every bone at time t of `anim`.
func globals(anim: Animation, t: float) -> Array:
	if not tracks.has(anim):
		tracks[anim] = _tracks_for(anim)
	var tr: Dictionary = tracks[anim]
	var n := skel.get_bone_count()
	var g: Array = []
	g.resize(n)
	for b in n:   # parents come before children in a glTF skeleton
		var local := skel.get_bone_rest(b)
		if tr.has(b):
			var rt: int = tr[b][0]
			var pt: int = tr[b][1]
			var basis := local.basis
			var origin := local.origin
			if rt >= 0:
				basis = Basis(anim.rotation_track_interpolate(rt, t)).scaled(local.basis.get_scale())
			if pt >= 0:
				origin = anim.position_track_interpolate(pt, t)
			local = Transform3D(basis, origin)
		var p := skel.get_bone_parent(b)
		g[b] = local if p < 0 else (g[p] as Transform3D) * local
	return g

func rest_globals() -> Array:
	var g: Array = []
	g.resize(skel.get_bone_count())
	for b in skel.get_bone_count():
		var p := skel.get_bone_parent(b)
		g[b] = skel.get_bone_rest(b) if p < 0 else (g[p] as Transform3D) * skel.get_bone_rest(b)
	return g

## Readings of every joint in the lists at time t: an array of [joint, value, ok].
## The body's forward is the model's +Z (both MakeHuman and the wolf face +Z after export).
func check(anim: Animation, t: float, hinges: Array, balls: Array) -> Array:
	var rest := rest_globals()
	var now := globals(anim, t)
	var out: Array = []
	for j: Array in hinges:
		var u := skel.find_bone(j[0])
		var l := skel.find_bone(j[1])
		var e := skel.find_bone(j[2])
		if u < 0 or l < 0 or e < 0:
			continue
		var ri: Basis = (rest[u] as Transform3D).basis.orthonormalized().inverse()
		var ni: Basis = (now[u] as Transform3D).basis.orthonormalized().inverse()
		var d0: Vector3 = ri * ((rest[e] as Transform3D).origin - (rest[l] as Transform3D).origin)
		var d: Vector3 = ni * ((now[e] as Transform3D).origin - (now[l] as Transform3D).origin)
		var ud: Vector3 = ri * ((rest[l] as Transform3D).origin - (rest[u] as Transform3D).origin)
		var fwd: Vector3 = ri * Vector3(0, 0, 1)
		var r := Anatomy.hinge(d0.normalized(), d.normalized(), ud.normalized(), fwd, j[3])
		out.append([j, r, Anatomy.hinge_ok(r, j)])
	for j: Array in balls:
		var p := skel.find_bone(j[0])
		var b := skel.find_bone(j[1])
		if p < 0 or b < 0:
			continue
		var ri: Basis = (rest[p] as Transform3D).basis.orthonormalized().inverse()
		var ni: Basis = (now[p] as Transform3D).basis.orthonormalized().inverse()
		var d0: Vector3
		var d: Vector3
		var e := skel.find_bone(j[2]) if j[2] != "" else -1
		if e >= 0:
			d0 = ri * ((rest[e] as Transform3D).origin - (rest[b] as Transform3D).origin)
			d = ni * ((now[e] as Transform3D).origin - (now[b] as Transform3D).origin)
		else:
			d0 = ri * ((rest[b] as Transform3D).basis.y)
			d = ni * ((now[b] as Transform3D).basis.y)
		var a := Anatomy.turn(d0, d)
		out.append([j, a, a <= float(j[3])])
	return out
