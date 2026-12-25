## A small fire set by the Kindling art (spec section 9: fire from fire-arts; beasts flee fire;
## never in towns). Flames, smoke and a flickering light; it burns for a while, hurts what stands
## in it, and wolves keep away. (Spreading through dry grass and heath comes with the land's
## dryness map in a later stage.)
class_name Fire
extends Node3D

var radius := 1.6
var burn := 12.0
var dps := 8.0
var director: FightDirector
var _left := 0.0
var _light: OmniLight3D
var _flames: GPUParticles3D
var _smoke: GPUParticles3D
var _t := 0.0

const SCARE := 7.0          # wolves keep this far from a fire
## Cooking (core/quarry.gd): every fire and hearth offers E to cook; world/herds.gd sets this.
static var cook_at: Callable
var cookable := true

func _ready() -> void:
	_left = burn
	if cookable:
		var u := Usable.new()
		u.verb = "Cook at"
		u.label = "the fire"
		u.position.y = 0.4
		u.on_use = func(by: Node):
			if Fire.cook_at.is_valid():
				Fire.cook_at.call(by)
		add_child(u)
	_flames = _particles(Color(1.0, 0.55, 0.15), 70, 0.8, 1.4, 0.45, true)
	add_child(_flames)
	_smoke = _particles(Color(0.25, 0.24, 0.23, 0.5), 30, 3.0, 0.7, 0.6, false)
	_smoke.position.y = 0.8
	add_child(_smoke)
	Sounds.hum(self, "fire", 22.0)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.6, 0.25)
	_light.light_energy = 3.0
	_light.omni_range = 9.0
	_light.position.y = 0.8
	_light.shadow_enabled = true
	# Its shadows are drawn six ways round: only while one is near enough to see them.
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 90.0
	_light.distance_fade_length = 20.0
	_light.distance_fade_shadow = 22.0
	add_child(_light)

func _particles(color: Color, amount: int, life: float, rise: float, size: float, glow: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.5
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = rise * 0.6
	pm.initial_velocity_max = rise
	pm.gravity = Vector3(0, 0.4 if glow else 0.2, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var ramp := Gradient.new()
	if glow:   # a flame cools from yellow at its root to deep red as it rises, then fades
		ramp.set_color(0, Color(0.9, 0.6, 0.2, 0.7))
		ramp.set_color(1, Color(0.5, 0.08, 0.02, 0.0))
		ramp.add_point(0.45, Color(0.75, 0.25, 0.05, 0.5))
	else:
		ramp.set_color(0, color)
		ramp.set_color(1, Color(color, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size * (1.6 if glow else 1.0))
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _soft_spot()   # round and soft, not square cards
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = m
	p.draw_pass_1 = quad
	return p

static var _spot: GradientTexture2D
static func _soft_spot() -> GradientTexture2D:
	if _spot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_spot = GradientTexture2D.new()
		_spot.gradient = g
		_spot.fill = GradientTexture2D.FILL_RADIAL
		_spot.fill_from = Vector2(0.5, 0.5)
		_spot.fill_to = Vector2(0.5, 0.0)
		_spot.width = 64
		_spot.height = 64
	return _spot

func _physics_process(dt: float) -> void:
	_t += dt
	_left -= dt
	var k := clampf(_left / 2.0, 0.0, 1.0)       # dies down over the last two seconds
	_light.light_energy = (2.6 + 0.8 * sin(_t * 17.0) * sin(_t * 5.3)) * k
	_flames.emitting = _left > 0.5
	if director:
		for f in director.foes:
			if f.is_down() or not f.visible:
				continue
			var d := Vector2(f.global_position.x - global_position.x, f.global_position.z - global_position.z).length()
			if d < radius:
				f.fighter.health = maxf(0.0, f.fighter.health - dps * dt)
				if f.fighter.health <= 0.0:
					f.fighter.act = Fighter.Act.DOWN
				f.alerted = true
			if f is Wolf and d < SCARE:
				f.scare(global_position, 1.0)
	if _left < -3.0:
		queue_free()

static func allowed_at(p: Vector3) -> bool:
	return not WorldLayout.is_inside_town(Vector2(p.x, p.z))
