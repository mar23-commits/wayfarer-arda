## Where a hero stands while being made: soft daylight on a plain ground, and a view that goes near the face or
## back to the whole of them. They stand and breathe as they do in the game.
class_name HeroStage
extends Node3D

const VIEWS := {      # [how high it looks, how far off]
	"Body": [0.9, 4.4], "Clothes": [0.9, 4.4], "Head": [1.63, 0.95], "Skin": [1.63, 0.85], "Eyes": [1.67, 0.74], "Nose": [1.65, 0.74], "Mouth": [1.62, 0.74],
	"Jaw": [1.61, 0.75], "Ears": [1.65, 0.75], "Hair": [1.58, 1.35]}
const FOV := 26.0

var hero: Person
var cam: Camera3D
var turn := 0.35               # which way the hero is turned, radians
var side := 0.0                # the view moved aside, for a page beside it (share of the picture)
var zoom := 1.0
var over := 0.0               # looked at from above
var _at := Vector2(0.93, 3.9)
var _to := Vector2(0.93, 3.9)
var _ground: MeshInstance3D

func _init() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.115, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.74)
	env.ambient_light_energy = 0.55
	# (something for mail and steel to mirror)
	var sky := Sky.new()
	var day := ProceduralSkyMaterial.new()
	day.sky_top_color = Color(0.5, 0.58, 0.7)
	day.sky_horizon_color = Color(0.86, 0.82, 0.76)
	day.ground_horizon_color = Color(0.5, 0.43, 0.36)
	day.ground_bottom_color = Color(0.2, 0.16, 0.13)
	day.energy_multiplier = 0.5
	sky.sky_material = day
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	we.environment = env
	add_child(we)
	for l: Array in [[Vector3(-32, 28, 0), 2.1, Color(1.0, 0.95, 0.86), true], [Vector3(-14, -62, 0), 0.5, Color(0.78, 0.86, 1.0), false], [Vector3(-20, 170, 0), 0.8, Color(1.0, 0.9, 0.76), false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		sun.shadow_enabled = l[3]
		sun.directional_shadow_max_distance = 9.0
		add_child(sun)
	_ground = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.1
	disc.bottom_radius = 1.16
	disc.height = 0.06
	disc.radial_segments = 72
	_ground.mesh = disc
	_ground.position.y = -0.03
	var m := StandardMaterial3D.new()
	m.albedo_texture = PersonLook._tex("res://assets/textures/oak_wood_planks/oak_wood_planks_diff.jpg")
	m.albedo_color = Color(0.5, 0.42, 0.33)
	m.roughness = 0.9
	m.uv1_scale = Vector3(3, 3, 3)
	m.uv1_triplanar = true
	_ground.material_override = m
	add_child(_ground)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.05
	add_child(cam)
	cam.current = true

## Changes the hero shown, or makes them if there is none, or if it is to be the other body.
func show_hero(d: Dictionary) -> void:
	if hero and hero.made and HeroLook.same_model(hero.look, d):
		hero.look = d
		hero.made.change(d)
		return
	if hero:
		remove_child(hero)
		hero.queue_free()
	hero = Person.new()
	hero.look = d
	add_child(hero)
	hero.rotation.y = PI + turn
	hero.animate(0.0, 0.0, false, true)

func look_at_part(page: String, at_once := false) -> void:
	var v: Array = VIEWS.get(page, VIEWS.Body)
	_to = Vector2(v[0], v[1])
	zoom = 1.0
	if at_once:
		_at = _to
		_aim()

func _aim() -> void:
	var size := HeroShape.tall(hero.look) if hero else 1.0
	if hero and hero.look.body == "woman":
		size *= 0.915
	var far := _at.y * zoom
	var high := _at.x * size
	if hero and _at.y < 2.0:      # (a hobbit's head sits a little higher on them, being larger)
		high *= 1.0 + 0.25 * (float(HeroShape.HEAD_SIZE.get(hero.look.get("people", "men"), 1.0)) - 1.0) * 0.4
	cam.position = Vector3(0.0, high + far * (0.04 + over), far)
	cam.look_at_from_position(cam.position, Vector3(0.0, high, 0.0))
	cam.h_offset = side * far * tan(deg_to_rad(FOV) * 0.5) * 2.0

func _process(dt: float) -> void:
	_at = _at.lerp(_to, 1.0 - exp(-dt * 5.0))
	if hero:
		hero.rotation.y = lerp_angle(hero.rotation.y, PI + turn, 1.0 - exp(-dt * 14.0))
		hero.animate(dt, 0.0, false, true)
		if hero.made:
			hero.made.tailor()
	_aim()
