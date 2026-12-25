## An undershot mill-wheel (Hobbiton's mill, Combe's mill): two rims, spokes and paddles, its axle out
## of the mill's wall, the lowest paddles in the stream, turning slowly with the current.
class_name MillWheel
extends RefCounted

const RADIUS := 2.3

## `at`: the wheel's middle; `dir`: out from the mill's wall, across the stream; `hub_y`: the axle's
## height; `from_wall`: metres from the wall to the wheel; `over_water`: the axle's height over the
## stream; `forward`: whether the stream runs along the wheel's own +x.
static func build(parent: Node3D, at: Vector2, dir: Vector2, hub_y: float, from_wall: float, over_water: float, forward: bool, wood: Material) -> void:
	var side := Vector2(dir.y, -dir.x)
	# Local frame (right-handed): Z along the axle (out from the wall), X along the stream.
	var frame := Node3D.new()
	frame.transform = Transform3D(Basis(Vector3(side.x, 0, side.y), Vector3.UP, Vector3(dir.x, 0, dir.y)), Vector3(at.x, hub_y, at.y))
	parent.add_child(frame)
	# The axle, from the wall through the hub.
	var axle_len := from_wall + 0.6
	var axle := CylinderMesh.new()
	axle.top_radius = 0.16
	axle.bottom_radius = 0.16
	axle.height = axle_len
	_part(frame, axle, wood, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -axle_len * 0.5 + 0.6)))
	# A bearing block on the wall and a post holding the axle's outer end.
	var block := BoxMesh.new()
	block.size = Vector3(0.6, 0.6, 0.4)
	_part(frame, block, wood, Transform3D(Basis(), Vector3(0, 0, -from_wall + 0.2)))
	var post := BoxMesh.new()
	post.size = Vector3(0.3, over_water + 1.4, 0.3)
	_part(frame, post, wood, Transform3D(Basis(), Vector3(0, -post.size.y * 0.5 + 0.15, 0.75)))
	# The turning wheel.
	var r := RADIUS
	var spin := Node3D.new()
	frame.add_child(spin)
	var hub := CylinderMesh.new()
	hub.top_radius = 0.38
	hub.bottom_radius = 0.38
	hub.height = 0.95
	_part(spin, hub, wood, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	for z: float in [-0.4, 0.4]:
		var rim := TorusMesh.new()
		rim.inner_radius = r - 0.16
		rim.outer_radius = r
		rim.rings = 32
		rim.ring_segments = 6
		_part(spin, rim, wood, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, z)))
		for k in 8:   # spokes, one set to each rim
			var spoke := BoxMesh.new()
			spoke.size = Vector3(0.12, r - 0.3, 0.1)
			_part(spin, spoke, wood, Transform3D(Basis(Vector3.BACK, TAU * k / 8.0), Vector3(0, 0, z)).translated_local(Vector3(0, (r - 0.3) * 0.5 + 0.2, 0)))
	for k in 16:   # paddles between the rims, standing out past them
		var paddle := BoxMesh.new()
		paddle.size = Vector3(0.07, 0.55, 0.95)
		_part(spin, paddle, wood, Transform3D(Basis(Vector3.BACK, TAU * (k + 0.5) / 16.0), Vector3.ZERO).translated_local(Vector3(0, r - 0.05, 0)))
	# The current pushes the low paddles downstream; the wheel turns once in about fourteen seconds.
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:z", TAU * (1.0 if forward else -1.0), 14.0).from(0.0)

static func _part(parent: Node3D, mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.visibility_range_end = 350.0
	parent.add_child(mi)
