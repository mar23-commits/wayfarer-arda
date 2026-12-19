## A plain stand-in figure for the hero until the real CC0 characters arrive: a jointed body
## in cloak colours that swings its arms and legs with the stride and crouches when sneaking.
class_name StandInBody
extends Node3D

var _hips: Node3D
var _torso: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _phase := 0.0
var _crouch := 0.0

func _ready() -> void:
	var cloth := _mat(Color(0.2, 0.24, 0.18))
	var cloak := _mat(Color(0.16, 0.19, 0.14))
	var skin := _mat(Color(0.72, 0.56, 0.45))
	var leather := _mat(Color(0.25, 0.17, 0.1))
	_hips = Node3D.new()
	_hips.position.y = 0.95
	add_child(_hips)
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.11 * side, 0, 0)
		_hips.add_child(hip)
		_limb(hip, 0.08, 0.48, cloth, 0.0)
		var knee := Node3D.new()
		knee.position.y = -0.48
		hip.add_child(knee)
		_limb(knee, 0.065, 0.44, leather, 0.0)
		_legs.append(hip)
	_torso = Node3D.new()
	_hips.add_child(_torso)
	var chest := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.19
	cm.height = 0.7
	chest.mesh = cm
	chest.material_override = cloth
	chest.position.y = 0.32
	_torso.add_child(chest)
	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.46, 1.05, 0.06)
	back.mesh = bm
	back.material_override = cloak
	back.position = Vector3(0, 0.1, 0.18)
	_torso.add_child(back)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.11
	hm.height = 0.25
	head.mesh = hm
	head.material_override = skin
	head.position.y = 0.8
	_torso.add_child(head)
	var hood := MeshInstance3D.new()
	var hd := SphereMesh.new()
	hd.radius = 0.135
	hd.height = 0.27
	hd.is_hemisphere = true
	hood.mesh = hd
	hood.material_override = cloak
	hood.position = Vector3(0, 0.83, 0.02)
	_torso.add_child(hood)
	for side: float in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.25 * side, 0.6, 0)
		_torso.add_child(shoulder)
		_limb(shoulder, 0.055, 0.58, cloth, 0.0)
		_arms.append(shoulder)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

func _limb(parent: Node3D, r: float, length: float, mat: Material, _bend: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = length + r
	mi.mesh = cm
	mi.material_override = mat
	mi.position.y = -length * 0.5
	parent.add_child(mi)

## speed in m/s, sneaking 0..1 crouch, grounded false while in the air.
func animate(dt: float, speed: float, sneaking: bool, grounded: bool) -> void:
	_phase += dt * speed * 2.1
	_crouch = move_toward(_crouch, 1.0 if sneaking else 0.0, dt * 4.0)
	var swing := clampf(speed / 4.0, 0.0, 1.6) * 0.55
	if not grounded:
		swing = 0.0
	for i in range(2):
		var s := sin(_phase + PI * i)
		_legs[i].rotation.x = s * swing - _crouch * 0.7
		(_legs[i].get_child(1) as Node3D).rotation.x = maxf(0.0, -s) * swing * 1.2 + _crouch * 1.3
		_arms[i].rotation.x = -s * swing * 0.8 + (0.4 if not grounded else 0.0)
	_hips.position.y = 0.95 - _crouch * 0.32 + absf(cos(_phase)) * 0.03 * swing
	_torso.rotation.x = -_crouch * 0.45 - clampf(speed / 7.5, 0.0, 1.0) * 0.12
