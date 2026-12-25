## Renders things of world/work_things.gd in a row, to check their looks:
## godot --path . --script res://tools/things_shot.gd -- out.png privy,sty,coop [yaw]
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.72)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 20)
	floor_.mesh = plane
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.25, 0.3, 0.17)
	floor_.material_override = green
	root.add_child(floor_)
	var x := 0.0
	for kind: String in a[1].split(","):
		var n := MeshInstance3D.new()
		n.mesh = Crops.mesh(kind) if Crops.APART.has(kind) else WorkThings.mesh(kind)
		n.rotation.y = deg_to_rad(float(a[2]) if a.size() > 2 else 25.0)
		var w := maxf(n.mesh.get_aabb().size.x, n.mesh.get_aabb().size.z) + 0.3
		n.position.x = x + w * 0.5
		x += w
		root.add_child(n)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	await process_frame
	cam.position = Vector3(x * 0.5, (1.0 if x > 5.0 else 0.5) + x * 0.3, x * (1.25 if x > 5.0 else 0.8))
	cam.look_at(Vector3(x * 0.5, 0.5 if x > 5.0 else 0.15, 0))
	for i in 4:
		await process_frame
	get_root().get_texture().get_image().save_png(a[1 - 1])
	print("saved ", a[0])
	quit()
