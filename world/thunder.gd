## A thunderstorm while the sky has one (SkyRig.storm): strokes of lightning near and far, the land and
## the cloud lit for a moment, and the thunder after it, as long after as it is far off.
class_name Thunder
extends Node3D

const SEEN := 2600.0          # metres: a stroke further off is drawn no further than this
const TOP := 900.0            # metres up, that the bolt comes out of the cloud
const LIGHT := 1.15           # of the flash upon the land (the sun at noon is 2.2)
const INDOORS := -13.0

var sky: SkyRig
var hero: Node3D
var hm: HeightMap
var _light: DirectionalLight3D
var _bolt: MeshInstance3D
var _t := INF                 # seconds since the stroke
var _far := 0.0
var _wait := 4.0
var _coming: Array = []       # [seconds until heard, metres off, which way]
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(the_sky: SkyRig, the_hero: Node3D, heights: HeightMap) -> void:
	sky = the_sky
	hero = the_hero
	hm = heights
	_light = DirectionalLight3D.new()
	_light.light_color = Color(0.78, 0.85, 1.0)
	_light.shadow_enabled = false
	_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_light.visible = false
	add_child(_light)
	_bolt = MeshInstance3D.new()
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	_bolt.material_override = m
	add_child(_bolt)

func _process(dt: float) -> void:
	if sky == null or hero == null:
		return
	if sky.storm > 0.25:
		_wait -= dt
		if _wait <= 0.0:
			_wait = Weather.between(sky.storm, _rng.randf())
			strike(Weather.stroke_off(_rng.randf()), _rng.randf() * TAU)
	_t += dt
	var f := Weather.flash(_t) * lerpf(1.0, 0.35, clampf(_far / 4200.0, 0.0, 1.0))
	var out := f > 0.0 and not sky.indoors
	_light.visible = out
	_light.light_energy = LIGHT * f * lerpf(1.0, 0.55, sky.daylight)
	_bolt.visible = out and _t < 0.42
	if _bolt.visible:
		(_bolt.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, clampf(f * 1.6, 0.0, 1.0))
	sky.sky_mat.set_shader_parameter("flash", f * lerpf(0.55, 1.0, 1.0 - sky.daylight) if out else 0.0)
	for c: Array in _coming.duplicate():
		c[0] -= dt
		if c[0] <= 0.0:
			_coming.erase(c)
			_sound(c[1], c[2])

## Lightning `far` metres off, `way` round from the north; its thunder follows.
func strike(far: float, way: float) -> void:
	_t = 0.0
	_far = far
	_coming.append([far / Weather.SOUND, far, way])
	var to := Vector3(sin(way), 0.0, -cos(way))
	var from := Vector3(hero.global_position.x, 0.0, hero.global_position.z)
	var near := minf(far, SEEN)
	var foot := from + to * near
	foot.y = hm.height(foot.x, foot.z) if hm else 0.0
	_light.look_at_from_position(Vector3.UP * 0.7 + to, Vector3.ZERO)
	sky.sky_mat.set_shader_parameter("flash_dir", (to + Vector3.UP * 0.35).normalized())
	_bolt.mesh = bolt(TOP - foot.y * 0.5, near, _rng)
	_bolt.global_position = foot
	_bolt.rotation = Vector3(0.0, -way, 0.0)      # (its flat side to the eye)

func _sound(far: float, way: float) -> void:
	var eye := get_viewport().get_camera_3d() if is_inside_tree() else null
	if eye == null:
		return
	var close := far < 800.0
	Sounds.play("thunder_near" if close else "thunder_far", eye.global_position + Vector3(sin(way), 0.3, -cos(way)) * 12.0,
		(lerpf(4.0, -1.0, far / 800.0) if close else lerpf(2.0, -9.0, clampf((far - 800.0) / 3400.0, 0.0, 1.0))) + (INDOORS if sky.indoors else 0.0), "Land")

## The stroke itself: a jagged thread down from the cloud with a few branches, `high` metres of it, made
## to be seen from `off` metres away. Its foot is at the middle of it, x across.
static func bolt(high: float, off: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := maxf(0.5, off * 0.0022)
	var pts := _jag(Vector2(rng.randf_range(-0.22, 0.22) * high, high), Vector2.ZERO, 6, 0.13, rng)
	_thread(st, pts, wide, 1.0)
	for k in rng.randi_range(2, 5):
		var i := rng.randi_range(pts.size() / 6, pts.size() * 3 / 4)
		var from := pts[i]
		var to := from + Vector2(rng.randf_range(-0.3, 0.3) * high, -rng.randf_range(0.12, 0.34) * high)
		to.y = maxf(to.y, high * 0.06)
		_thread(st, _jag(from, to, 5, 0.16, rng), wide * 0.5, 0.5)
	return MeshKit.finish(st)

static func _jag(a: Vector2, b: Vector2, times: int, rough: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array([a, b])
	for t in times:
		var more := PackedVector2Array()
		for i in pts.size() - 1:
			var d := pts[i + 1] - pts[i]
			more.append(pts[i])
			more.append(pts[i] + d * rng.randf_range(0.38, 0.62) + d.orthogonal() * rng.randf_range(-rough, rough))
		more.append(pts[-1])
		pts = more
	return pts

static func _thread(st: SurfaceTool, pts: PackedVector2Array, wide: float, bright: float) -> void:
	for i in pts.size() - 1:
		var side := (pts[i + 1] - pts[i]).normalized().orthogonal()
		for part: Array in [[3.2, 0.16], [1.0, 1.0]]:      # the glow of the air about it, and the thread
			var a: float = wide * float(part[0]) * (1.0 - 0.45 * float(i) / pts.size())
			var c := Color(0.8, 0.87, 1.0, bright * float(part[1]))
			var q := [pts[i] - side * a, pts[i] + side * a, pts[i + 1] + side * a, pts[i + 1] - side * a]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(c)
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(k % 2, i))
				st.add_vertex(Vector3(q[k].x, q[k].y, 0.0))
