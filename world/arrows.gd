## Arrows in flight (rules in core/archery.gd): each flies in an arc under gravity, turns to
## face where it is going, and stops in the first thing it meets: a foe (and stays in it), the
## ground, a wall or a tree (and stays there a while).
class_name Arrows
extends Node3D

const STUCK_FOR := 30.0
const SUBSTEPS := 4

var hm: HeightMap
var director: FightDirector
var sky: SkyRig      # rain and mist spoil the aim, whoever looses
var _flying: Array = []      # [node, pos, vel, age, damage, unaware_ok]
var _stuck: Array = []       # [node, time left]

## Looses an arrow from `from` with velocity `vel`. `whose`: the hero, when it is theirs (they learn by it). `sneak` is true when the hero was sneaking.
func loose(from: Vector3, vel: Vector3, damage: float, sneak: bool, whose: Hero = null) -> void:
	if sky:
		vel = Archery.astray(vel, Archery.stray(sky.rain, sky.mist), randf(), sqrt(randf()))
	var a := WeaponFactory.arrow()
	add_child(a)
	a.global_position = from
	a.look_at(from + vel, Vector3.UP)
	Sounds.play("bow_loose", from)
	_flying.append([a, from, vel, 0.0, damage, sneak, whose])

func _physics_process(dt: float) -> void:
	var space := get_world_3d().direct_space_state
	var keep: Array = []
	for f: Array in _flying:
		var node: Node3D = f[0]
		var done := false
		var h := dt / SUBSTEPS
		for i in SUBSTEPS:
			var r := Archery.fly(f[1], f[2], h)
			var a: Vector3 = f[1]
			var b: Vector3 = r[0]
			# A foe in the way?
			if director:
				for foe in director.foes + director.game:
					if not is_instance_valid(foe) or not foe.visible or foe.is_down():
						continue
					var beast: bool = foe is Wolf
					var size: Vector2 = Vector2(0.95, 0.32) * foe.scale.x if beast else foe.body_size() if foe is Foe else Vector2(1.8, 0.28)
					if foe.has_method("body_size"):
						size = foe.body_size()
					if Archery.hits_body(a, b, foe.global_position, size.x, size.y):
						var unseen: bool = f[5] and not foe.alerted
						var hero: Hero = f[6]
						var res: Dictionary = foe.fighter.receive_missile(float(f[4]) * (hero.prowess.unseen_shot() if hero and unseen else 1.0), unseen)
						foe.react(res)
						if hero:
							director._taught(foe, res, "bow", unseen)
							hero.arrow_back()
						_stick(node, b, f[2], foe)
						done = true
						break
			if done:
				break
			# The ground?
			var g := hm.height(b.x, b.z) if hm else -INF
			if b.y <= g:
				_stick(node, Vector3(b.x, g + 0.02, b.z), f[2], null)
				done = true
				break
			# A wall, a tree, a rock?
			var q := PhysicsRayQueryParameters3D.create(a, b)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and not (hit.collider is Hero):
				_stick(node, hit.position, f[2], null)
				done = true
				break
			f[1] = b
			f[2] = r[1]
		if done:
			continue
		f[3] += dt
		if f[3] > Archery.LIFE:
			node.queue_free()
			continue
		node.global_position = f[1]
		var v: Vector3 = f[2]
		if v.length() > 0.1:
			node.look_at(node.global_position + v, Vector3.UP if absf(v.normalized().y) < 0.99 else Vector3.FORWARD)
		keep.append(f)
	_flying = keep
	var still: Array = []
	for s: Array in _stuck:
		s[1] -= dt
		if s[1] <= 0.0 or not is_instance_valid(s[0]):
			if is_instance_valid(s[0]):
				(s[0] as Node).queue_free()
			continue
		still.append(s)
	_stuck = still

func _stick(node: Node3D, at: Vector3, vel: Vector3, into: Node3D) -> void:
	# Sunk a little way in, pointing the way it flew.
	var dir := vel.normalized()
	node.global_position = at + dir * 0.12
	node.look_at(node.global_position + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	Sounds.play("arrow_earth" if into or hm and at.y < hm.height(at.x, at.z) + 0.1 else "arrow_wood", at)
	if into:
		var xf := node.global_transform
		node.get_parent().remove_child(node)
		into.add_child(node)
		node.global_transform = xf
	else:
		# An arrow in the ground can be picked up again with E.
		var u := Usable.new()
		u.verb = "Pick up"
		u.label = "arrow"
		u.reach = 3.5
		u.top_level = true
		node.add_child(u)
		u.global_position = at + Vector3.UP * 0.15
		u.on_use = func(by: Node) -> void:
			if "quiver" in by:
				Sounds.play("take", at)
				by.quiver = mini(Gear.QUIVER_HOLDS, int(by.quiver) + 1)
			node.queue_free()
	_stuck.append([node, STUCK_FOR])

func flying_count() -> int:
	return _flying.size()
