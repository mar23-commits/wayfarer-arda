## Steadier ways of standing and going than the captures gave. The captures were of one man, who leaned
## to his left as he ran and rolled from foot to foot, hips pinned and feet sliding, as he stood; on
## everyone in the game at once that looked drunk (Marcus, 25 Dec 2026). So:
## - standing is made in code: feet planted, back straight, arms hanging, a breath every four seconds and
##   the weight passed slowly from one leg to the other (`stand`);
## - every walk and run is made even: each step is the mean of itself and the mirror of the next, so no
##   one leans or limps, and the hips move from side to side just as far as keeps the foot on the ground
##   from sliding (`even`).
## tools/bake_moves.gd works them out for every model and writes world/data/moves/<model>.res, which
## Person puts in place of the captures.
class_name Steady
extends RefCounted

const GAITS := ["walk", "jog", "run", "sprint", "sneak"]
const FPS := 30.0
const SWAY_MOST := 0.035       # metres, for a grown body: the hips to either side
const STAND_SECS := 16.0
const DROP := 11.0             # degrees the shoulders are let down, standing and going

static func path_of(model_path: String) -> String:
	return "res://world/data/moves/%s.res" % model_path.get_file().get_basename()

## All of a model's steadier clips.
static func library(sk: Skeleton3D, clips: Dictionary) -> AnimationLibrary:
	var out := AnimationLibrary.new()
	if clips.has("idle"):
		out.add_animation("idle", stand(sk, clips.idle))
	for g: String in GAITS:
		if clips.has(g):
			out.add_animation(g, even(sk, clips[g]))
	return out

## Standing at ease.
static func stand(sk: Skeleton3D, old: Animation) -> Animation:
	var k := sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / WorkMoves.HIPS
	var ankle := sk.get_bone_global_rest(sk.find_bone("LeftFoot")).origin
	var wide := 0.105
	var arm := sk.get_bone_global_rest(sk.find_bone("LeftArm")).origin
	var elbow := sk.get_bone_global_rest(sk.find_bone("LeftForeArm")).origin
	var wrist := sk.get_bone_global_rest(sk.find_bone("LeftHand")).origin
	var long := (elbow - arm).length() + (wrist - elbow).length()
	# (where the let-down shoulder is)
	var collar := sk.get_bone_global_rest(sk.find_bone("LeftShoulder")).origin
	arm = collar + WorkMoves.shoulder_drop("Left", DROP) * (arm - collar)
	var hang := Vector3(arm.x + 0.045 * k, arm.y - long * 0.955, arm.z + 0.045 * k) / k
	var right := hang * Vector3(-1, 1, 1)
	var m := {"secs": STAND_SECS, "breath": 0.9, "drop": DROP, "keys": [
		[0.0, {"L": hang, "R": right, "bend": 0.5, "look": 0.0, "turn": 0.0, "elbow": 0.12,
			"FL": Vector3(wide, ankle.y / k, ankle.z / k + 0.02), "FR": Vector3(-wide, ankle.y / k, ankle.z / k - 0.02), "hips": Vector3(0.016, -0.014, 0.0)}],
		[0.2, {"turn": 5.0, "look": -1.0}],
		[0.42, {"turn": 3.0}],
		[0.55, {"hips": Vector3(-0.016, -0.014, 0.0), "turn": -3.0}],
		[0.72, {"hips": Vector3(-0.016, -0.014, 0.0), "turn": -6.0, "look": 1.0}],
		[0.86, {"hips": Vector3(-0.016, -0.014, 0.0), "turn": -2.0}],
		[1.0, {}]]}
	# (hips keep their side until told to change)
	return WorkMoves.build(m, sk, old, true)

static func _mirror(q: Quaternion) -> Quaternion:
	return Quaternion(q.x, -q.y, -q.z, q.w)

static func _other(n: String) -> String:
	if n.begins_with("Left"):
		return "Right" + n.substr(4)
	if n.begins_with("Right"):
		return "Left" + n.substr(5)
	if n in ["LThumb", "LHipJoint"]:
		return "R" + n.substr(1)
	if n in ["RThumb", "RHipJoint"]:
		return "L" + n.substr(1)
	return n

## How far each bone is turned from its rest, in the body's frame; and where the hips are.
static func _turns(sk: Skeleton3D, a: Animation, t: float, bones: Array) -> Array:
	var local := WorkMoves._base_pose(sk, a, fposmod(t, a.length))
	var out: Array = []
	for b: int in bones:
		out.append((WorkMoves._global(sk, local, b).basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()).get_rotation_quaternion())
	return [out, (local[bones[0]] as Transform3D).origin]

## A gait with its two steps alike.
static func even(sk: Skeleton3D, old: Animation) -> Animation:
	var bones: Array = [sk.find_bone("Hips")]
	var prefix := ""
	for i in old.get_track_count():
		var path := old.track_get_path(i)
		prefix = str(path).get_slice(":", 0)
		var b := sk.find_bone(String(path.get_concatenated_subnames()))
		if b >= 0 and not b in bones:
			bones.append(b)
	for side_: String in ["LeftShoulder", "RightShoulder"]:
		if not sk.find_bone(side_) in bones:
			bones.append(sk.find_bone(side_))
	for b: int in bones.duplicate():      # (a bone that was only keyed on one side)
		var o := sk.find_bone(_other(sk.get_bone_name(b)))
		if not o in bones:
			bones.append(o)
	bones.sort()
	var pair: Array = bones.map(func(b): return bones.find(sk.find_bone(_other(sk.get_bone_name(b)))))
	var n := maxi(8, int(round(old.length * FPS / 2.0)) * 2)
	var poses: Array = []      # local poses
	var side: Array = []       # the standing foot's place to the side of the hips, or NAN
	for f in n:
		var a := _turns(sk, old, old.length * f / n, bones)
		var b := _turns(sk, old, old.length * f / n + old.length * 0.5, bones)
		var local: Array = []
		for i in sk.get_bone_count():
			local.append(sk.get_bone_rest(i))
		var at: Vector3 = (a[1] + b[1]) * 0.5
		local[bones[0]] = Transform3D(Basis(), Vector3(0.0, at.y, at.z))
		for i in bones.size():
			var q: Quaternion = (a[0][i] as Quaternion).slerp(_mirror(b[0][pair[i]]), 0.5)
			var called := sk.get_bone_name(bones[i])
			if called.ends_with("Shoulder"):
				q = WorkMoves.shoulder_drop(called.trim_suffix("Shoulder"), DROP) * q
			WorkMoves._set_global(sk, local, bones[i], Basis(q) * sk.get_bone_global_rest(bones[i]).basis.orthonormalized())
		poses.append(local)
		var l := WorkMoves._global(sk, local, sk.find_bone("LeftFoot")).origin
		var r := WorkMoves._global(sk, local, sk.find_bone("RightFoot")).origin
		var low := l if l.y < r.y else r
		side.append(low.x if absf(l.y - r.y) > 0.015 else NAN)
	# The hips go from side to side by one slow wave, the one that best holds the standing foot still.
	var saa := 1e-6
	var sbb := 1e-6
	var sab := 0.0
	var sa := 0.0
	var sb := 0.0
	for f in n:
		var g := (f + 1) % n
		if is_nan(side[f]) or is_nan(side[g]) or signf(side[f]) != signf(side[g]) and absf(side[f] - side[g]) > 0.03:
			continue
		var u := TAU * (f + 0.5) / n
		var d: float = side[g] - side[f]
		var da := -sin(u) * TAU / n
		var db := cos(u) * TAU / n
		saa += da * da
		sbb += db * db
		sab += da * db
		sa -= da * d
		sb -= db * d
	var det := saa * sbb - sab * sab
	var wa := (sa * sbb - sb * sab) / det
	var wb := (sb * saa - sa * sab) / det
	var most := SWAY_MOST * sk.get_bone_global_rest(bones[0]).origin.y / 0.976
	var much := Vector2(wa, wb).limit_length(most)
	var out := Animation.new()
	out.length = old.length
	out.loop_mode = Animation.LOOP_LINEAR
	var at := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(at, NodePath("%s:Hips" % prefix))
	var tracks: Array = []
	for b: int in bones:
		tracks.append(out.add_track(Animation.TYPE_ROTATION_3D))
		out.track_set_path(tracks[-1], NodePath("%s:%s" % [prefix, sk.get_bone_name(b)]))
	for f in n + 1:
		var t := old.length * f / n
		var u := TAU * f / n
		var local: Array = poses[f % n]
		var o: Vector3 = (local[bones[0]] as Transform3D).origin
		out.position_track_insert_key(at, t, o + Vector3(much.x * cos(u) + much.y * sin(u), 0.0, 0.0))
		for i in bones.size():
			out.rotation_track_insert_key(tracks[i], t, (local[bones[i]] as Transform3D).basis.get_rotation_quaternion())
	return out

## How far the skirt's cloth lies outside its bones (SkirtRoom.measure).
static func cloth_of(model_path: String) -> Array:
	var file := path_of(model_path)
	return (load(file) as AnimationLibrary).get_meta("cloth", []) if ResourceLoader.exists(file) else []

## In place of the captures, for every person of a model (they share the clips).
static func put(p: AnimationPlayer, model_path: String) -> void:
	var file := path_of(model_path)
	if not ResourceLoader.exists(file):
		return
	var lib := load(file) as AnimationLibrary
	for clip in lib.get_animation_list():
		for l in p.get_animation_library_list():
			var have := p.get_animation_library(l)
			if have.has_animation(clip) and have.get_animation(clip) != lib.get_animation(clip):
				have.remove_animation(clip)
				have.add_animation(clip, lib.get_animation(clip))
