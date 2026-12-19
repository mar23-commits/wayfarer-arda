## A simple walker for exploring the stage-1 landscape: WASD, mouse look, Shift to sprint,
## Space to jump, mouse wheel from first person out to over-the-shoulder. F flies freely.
## (Stage 2 replaces this with the full hero controller from the spec.)
class_name Walker
extends CharacterBody3D

const WALK := 4.2
const SPRINT := 8.5
const FLY := 40.0
const JUMP := 4.6
const SENS := 0.0022

var yaw := 0.0
var pitch := 0.0
var zoom := 0.0          # 0 first person, up to 6 m behind
var flying := false
var cam: Camera3D
var _pivot: Node3D
var _arm: SpringArm3D
var _body: MeshInstance3D

func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_body = MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.3
	cm.height = 1.75
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.26, 0.2)
	mat.roughness = 0.9
	cm.material = mat
	_body.mesh = cm
	_body.position.y = 0.88
	add_child(_body)
	_pivot = Node3D.new()
	_pivot.position = Vector3(0, 1.65, 0)
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.spring_length = 0.0
	_arm.margin = 0.2
	var probe := SphereShape3D.new()
	probe.radius = 0.2
	_arm.shape = probe
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.08
	cam.far = 6000.0
	_arm.add_child(cam)
	cam.current = true
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(48.0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and e.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(0.0, zoom - 0.6)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(6.0, zoom + 0.6)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * SENS
		pitch = clampf(pitch - e.relative.y * SENS, -1.45, 1.35)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_F:
				flying = not flying
				velocity = Vector3.ZERO

func _physics_process(dt: float) -> void:
	rotation.y = yaw
	_pivot.rotation.x = pitch
	_arm.spring_length = zoom
	_arm.position = Vector3(0.45 * minf(zoom, 1.0), 0.1 * minf(zoom, 1.0), 0)
	_body.visible = zoom > 0.4
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if flying:
		var basis_f := Basis.from_euler(Vector3(pitch, yaw, 0))
		var v := basis_f * Vector3(input.x, 0, input.y)
		if Input.is_action_pressed("jump"):
			v.y += 1.0
		var speed := FLY * (4.0 if Input.is_action_pressed("sprint") else 1.0)
		global_position += v * speed * dt
		velocity = Vector3.ZERO
		return
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y))
	var speed := SPRINT if Input.is_action_pressed("sprint") and input.y < 0.0 else WALK
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
	else:
		velocity.y -= 9.8 * dt
	move_and_slide()
