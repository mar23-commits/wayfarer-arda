## Writes how the bones of the people lie at rest, standing and in four moments of a walk, for
## tools/people/cloak_drape.py: godot --headless --path . --script res://tools/people/dump_poses.gd -- out.json model.glb ...
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var all := {}
	for file: String in a.slice(1):
		var p := Person.new()
		p.model_path = "res://assets/people/" + file
		get_root().add_child(p)
		await process_frame
		var sk := p.skeleton()
		var poses := {"rest": _bones(sk, true)}
		for moment: Array in [["idle", 0.0], ["idle", 0.5], ["walk", 0.0], ["walk", 0.25], ["walk", 0.5], ["walk", 0.75]]:
			p._player.play(p._anim_key(moment[0]))
			p._player.seek(p._player.current_animation_length * float(moment[1]), true)
			poses["%s %s" % moment] = _bones(sk, false)
		all[file] = poses
		p.queue_free()
	var f := FileAccess.open(a[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(all))
	print("wrote ", all.size())
	quit()

func _bones(sk: Skeleton3D, rest: bool) -> Dictionary:
	var out := {}
	for i in sk.get_bone_count():
		var t := sk.get_bone_global_rest(i) if rest else sk.get_bone_global_pose(i)
		out[sk.get_bone_name(i)] = [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z]
	return out
