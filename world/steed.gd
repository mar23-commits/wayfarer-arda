## The hero's own horse, bought from Brannock (core/riding.gd): it stands where it is left, is mounted
## with E, comes when it is whistled for (V), and carries the hero. While ridden, world/hero.gd moves it.
class_name Steed
extends Pony

const COAT := Color(0.62, 0.42, 0.28)     # a bright bay

var ridden := false
var coming := false
var hero: Hero
var mount: Usable
var reins: Reins
var _step := 0.0

static func make(parent: Node, heights: HeightMap, by: Hero, at: Vector2, face: float) -> Steed:
	var s := Steed.new()
	s.size = Riding.SIZE
	s.hero = by
	parent.add_child(s)
	s.setup(heights, at, face, COAT)
	Saddle.put_on(s)
	s.reins = Reins.on(s)
	s.mount = Usable.new()
	s.mount.verb = "Mount"
	s.mount.label = "your horse"
	s.mount.reach = Riding.REACH
	s.mount.cone = Riding.CONE
	s.mount.position.y = 1.3
	s.mount.on_use = func(_by: Node3D) -> void: by.get_on(s)
	s.add_child(s.mount)
	return s

func ground() -> Vector2:
	return Vector2(global_position.x, global_position.z)

## Whistled for. From far off it is found a little way behind the hero, and walks up.
func come() -> void:
	var here := Vector2(hero.global_position.x, hero.global_position.z)
	if ground().distance_to(here) > Riding.HEARS:
		var behind := here + Vector2(sin(hero.yaw), cos(hero.yaw)) * 28.0
		global_position = Vector3(behind.x, hm.height(behind.x, behind.y), behind.y)
		reset_physics_interpolation()
	coming = true

func _physics_process(dt: float) -> void:
	if ridden:
		return
	var want := 0.0
	# It comes up beside the hero, where they see it.
	var ahead := Vector2(-sin(hero.yaw), -cos(hero.yaw))
	var to := Vector2(hero.global_position.x, hero.global_position.z) + ahead * Riding.WAITS.y + Vector2(ahead.y, -ahead.x) * Riding.WAITS.x - ground()
	if coming:
		if to.length() < Riding.NEAR:
			coming = false
		else:
			want = Riding.CANTER if to.length() > 9.0 else Riding.WALK
			facing = Riding.turn(facing, atan2(-to.x, -to.y), speed, dt)
	speed = Riding.gather(speed, want, dt)
	var f := forward() * speed * dt
	go(Vector3(global_position.x + f.x, hm.height(global_position.x + f.x, global_position.z + f.y), global_position.z + f.y), dt)

## Sets it down at p, facing as it does, leaning with the slope, with the move and the hoofbeats of its speed.
func go(p: Vector3, dt: float) -> void:
	global_position = p
	var f := forward() * 0.9 * size
	var slope := atan2(hm.height(p.x + f.x, p.z + f.y) - hm.height(p.x - f.x, p.z - f.y), 1.8 * size) if absf(p.y - hm.height(p.x, p.z)) < 0.6 else 0.0
	rotation = Vector3(lerp_angle(rotation.x, clampf(slope, -0.5, 0.5), 1.0 - exp(-dt * 8.0)), facing, 0.0)
	var g := Riding.gait(speed, size)
	_play(g[0], g[1])
	_step += absf(speed) * dt
	var stride := 0.85 if absf(speed) < 3.4 else 1.25
	if _step > stride:
		_step = 0.0
		Sounds.play("hoof", p)
