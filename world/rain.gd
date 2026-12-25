## Rain about the eye: streaks falling in a box that goes along with the camera, stopped by roofs,
## trees and the ground, and small splashes where they land. As many as the sky says (SkyRig.rain).
class_name Rain
extends Node3D

const WIDE := 13.0
const HIGH := 14.0
const DROPS := 4200
const SPEED := 13.0

var sky: SkyRig
var _drops: GPUParticles3D
var _splashes: GPUParticles3D
var _roofs: GPUParticlesCollisionHeightField3D
var _look: ShaderMaterial
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(the_sky: SkyRig) -> void:
	sky = the_sky
	_drops = GPUParticles3D.new()
	_drops.amount = DROPS
	_drops.lifetime = HIGH / SPEED * 1.5
	_drops.preprocess = 1.0
	_drops.local_coords = false
	_drops.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	_drops.visibility_aabb = AABB(Vector3(-WIDE, -HIGH * 1.6, -WIDE), Vector3(WIDE, HIGH, WIDE) * 2.0)
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(WIDE, 1.5, WIDE)
	pm.direction = Vector3(0.12, -1.0, 0.05)
	pm.spread = 1.5
	pm.initial_velocity_min = SPEED * 0.9
	pm.initial_velocity_max = SPEED * 1.1
	pm.gravity = Vector3.ZERO
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_drops.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.011, 0.6)
	_look = ShaderMaterial.new()
	_look.shader = load("res://shaders/rain.gdshader")
	quad.material = _look
	_drops.draw_pass_1 = quad
	_drops.position.y = HIGH * 0.75
	_drops.emitting = false
	add_child(_drops)
	_roofs = GPUParticlesCollisionHeightField3D.new()
	_roofs.size = Vector3(WIDE * 2.0 + 6.0, 60.0, WIDE * 2.0 + 6.0)
	_roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	_roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_roofs.top_level = true
	add_child(_roofs)
	visible = false

func _process(_dt: float) -> void:
	if sky == null:
		return
	var falls := sky.rain > 0.02 and not sky.indoors
	visible = falls or (_drops.emitting and not sky.indoors)
	_drops.emitting = falls
	_roofs.visible = falls
	if not falls:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	global_position = cam.global_position - cam.global_transform.basis.z * 4.0 * Vector3(1, 0, 1)
	_drops.amount_ratio = clampf(sky.rain, 0.12, 1.0)
	_look.set_shader_parameter("light", sky.env.fog_light_color * lerpf(0.6, 1.5, sky.daylight))
	# The roofs overhead are looked at again only every few steps.
	var step := Vector3(snappedf(cam.global_position.x, 4.0), snappedf(cam.global_position.y, 8.0), snappedf(cam.global_position.z, 4.0))
	if _roofs.global_position != step:
		_roofs.global_position = step
