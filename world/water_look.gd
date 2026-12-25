## The look of every river, pool and sea: one shader (shaders/water.gdshader) with a body of its own
## for each kind of water. All water in the game is made here (a test holds that), so the settings and
## the weather reach all of it.
class_name WaterLook
extends RefCounted

enum Kind { RIVER, QUICK, POOL, MARSH, SEA }

## [colour when deep, loss of red, green and blue for each metre, flow in metres a second, steepness, ripples a metre, foam]
const BODY := {
	Kind.RIVER: [Color(0.27, 0.30, 0.22), Vector3(1.0, 0.74, 1.0), Vector2(0.05, 0.45), 0.30, 0.20, 0.35],
	Kind.QUICK: [Color(0.22, 0.29, 0.26), Vector3(0.55, 0.36, 0.43), Vector2(0.35, 1.15), 0.60, 0.28, 0.95],
	Kind.POOL: [Color(0.25, 0.30, 0.22), Vector3(1.1, 0.66, 0.95), Vector2(0.03, 0.05), 0.12, 0.24, 0.15],
	Kind.MARSH: [Color(0.23, 0.22, 0.13), Vector3(1.7, 1.75, 2.9), Vector2(0.01, 0.03), 0.09, 0.26, 0.0],
	Kind.SEA: [Color(0.13, 0.27, 0.33), Vector3(0.55, 0.20, 0.17), Vector2(0.55, 0.2), 0.62, 0.075, 1.0],
}

static var _mats := {}
static var _ripples: NoiseTexture2D
static var _froth: NoiseTexture2D

static func material(kind: int) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var b: Array = BODY[kind]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("ripples", _noise(true))
	m.set_shader_parameter("foam_noise", _noise(false))
	m.set_shader_parameter("deep", b[0])
	m.set_shader_parameter("swallow", b[1])
	m.set_shader_parameter("flow", b[2])
	m.set_shader_parameter("choppy", b[3])
	m.set_shader_parameter("ripple_size", b[4])
	m.set_shader_parameter("foam", b[5])
	m.set_shader_parameter("march", _march)
	m.set_shader_parameter("caustics", _caustics)
	_mats[kind] = m
	return m

static func _noise(slopes: bool) -> NoiseTexture2D:
	if slopes and _ripples or not slopes and _froth:
		return _ripples if slopes else _froth
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH if slopes else FastNoiseLite.TYPE_CELLULAR
	f.frequency = 0.016 if slopes else 0.04
	f.fractal_octaves = 4 if slopes else 3
	f.fractal_gain = 0.45
	t.noise = f
	if slopes:
		t.as_normal_map = true
		t.bump_strength = 7.0
		_ripples = t
	else:
		_froth = t
	return t

static var _march := 0
static var _caustics := 1.0

## From the graphics settings: steps of screen-space reflection (0: the sky alone), and caustics.
static func set_quality(march: int, caustics: bool) -> void:
	_march = march
	_caustics = 1.0 if caustics else 0.0
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("march", _march)
		m.set_shader_parameter("caustics", _caustics)

## From the sky: how much sun reaches the water (0 to 1), and how hard it rains.
static func set_weather(sun: float, rain: float) -> void:
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("sun", sun)
		m.set_shader_parameter("rain", rain)
