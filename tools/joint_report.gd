## Lists every joint that bends past what anatomy allows, clip by clip (core/anatomy.gd).
## godot --headless --path . --script res://tools/joint_report.gd -- model.glb [model2.glb ...]
extends SceneTree

func _init() -> void:
	for path in OS.get_cmdline_user_args():
		var model := (load(path) as PackedScene).instantiate()
		var skel: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		var tables := Anatomy.tables_for(skel)
		var s := PoseSampler.new(skel)
		var bad := 0
		for name in ap.get_animation_list():
			var anim := ap.get_animation(name)
			var worst := {}
			var steps := maxi(4, int(anim.length * 60.0))
			for k in steps + 1:
				var t := anim.length * k / steps
				for r: Array in s.check(anim, t, tables[0], tables[1]):
					var key: String = r[0][1]
					var v = r[1]
					if not r[2]:
						bad += 1
						if not worst.has(key):
							worst[key] = [t, v]
					if r[1] is Vector2:
						var mm: Vector4 = worst.get("range " + key, Vector4(1e9, -1e9, 0, 0))
						worst["range " + key] = Vector4(minf(mm.x, v.x), maxf(mm.y, v.x), maxf(mm.z, v.y), 0)
			for key: String in worst:
				if key.begins_with("range "):
					print("%s %s: %s flex %.0f..%.0f, side up to %.0f" % [path.get_file(), name, key, worst[key].x, worst[key].y, worst[key].z])
					continue
				print("%s %s: %s first bad at %.2fs: %s   (flex range %s)" % [path.get_file(), name, key, worst[key][0], worst[key][1], worst.get("range " + key, "")])
		print("%s: %d bad joint readings" % [path, bad])
	quit()
