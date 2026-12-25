## Runs the fights: foes think and move, blows that land are worked out by the rules in
## core/fighter.gd, and turns are shared so no more than two foes press the hero at once
## (and only one wolf of a pack springs at a time).
class_name FightDirector
extends Node

var hero: Hero
var hm: HeightMap
var foes: Array = []
var turns := FightTurns.new()
var pack: Array = []            # wolves
var wolf_turns := FightTurns.new()
var time := 0.0
var _next_id := 1000            # (each foe a name of its own among the turns, however many have come and gone)
var sky: SkyRig
var _heart_t := 0.0

func _init() -> void:
	wolf_turns.max_pressing = 1   # one wolf springs at a time

## A pack of wolves at their den. Each wolf gets a coat tint of its own.
func add_pack(parent: Node, model: String, count: int, centre: Vector2, heights: HeightMap) -> void:
	hm = heights
	var coats := [Color(1, 1, 1), Color(0.8, 0.78, 0.76), Color(1.08, 1.0, 0.9), Color(0.65, 0.63, 0.62), Color(1.12, 1.1, 1.06)]
	for i in count:
		var w := Wolf.new()
		var a := TAU * i / count
		var p := centre + Vector2(cos(a), sin(a)) * 3.0
		parent.add_child(w)
		w.setup(model, heights, Vector3(p.x, heights.height(p.x, p.y), p.y), 100 + i, i, coats[i % coats.size()])
		w.facing = a
		pack.append(w)
		foes.append(w)

## A rush of wolves already on the hunt (a hold: The Wolves at Archet). `leader_scale` > 1 makes
## the first of them a great warg: bigger, darker and harder to bring down. Returns the wolves.
func add_wave(parent: Node, model: String, count: int, centre: Vector2, heights: HeightMap, leader_scale := 1.0) -> Array:
	hm = heights
	var made: Array = []
	for i in count:
		var w := Wolf.new()
		var a := TAU * i / count
		var p := centre + Vector2(cos(a), sin(a)) * 2.5
		parent.add_child(w)
		var big := i == 0 and leader_scale > 1.0
		w.setup(model, heights, Vector3(p.x, heights.height(p.x, p.y), p.y), 200 + pack.size(), pack.size(), Color(0.45, 0.43, 0.42) if big else Color(0.85, 0.82, 0.8))
		if big:
			w.scale = Vector3.ONE * leader_scale
			w.fighter.health_max *= 2.0
			w.fighter.health = w.fighter.health_max
		w.alerted = true
		w.awareness = Awareness.SEEN
		pack.append(w)
		foes.append(w)
		made.append(w)
	for w: Wolf in made:
		w.kin = made
	return made

## A band of men, each a Foe. Returns the foes made. `group` names the band for the story.
func add_band(parent: Node, model_list: Array, centre: Vector2, heights: HeightMap, group := "", parley := false) -> Array:
	hm = heights
	var made: Array = []
	for i in model_list.size():
		var info: Dictionary = model_list[i]
		var f := Foe.new()
		var a := TAU * i / model_list.size()
		var p := centre + Vector2(cos(a), sin(a)) * 2.5
		parent.add_child(f)
		f.setup(info.model, Townsfolk.to_tints(info.tints), heights, Vector3(p.x, heights.height(p.x, p.y), p.y), _next_id, info.get("foe", "man"))
		_next_id += 1
		f.facing = a + PI
		f.group = group
		f.nth = i
		f.parley = parley
		f.quest_key = String(info.get("key", "%s_man" % group))
		foes.append(f)
		made.append(f)
		var was: Array = fallen.get(group, {}).get(str(i), [])
		if not was.is_empty():      # down or fled before the game was saved: so it stays
			f.lie_down(Vector3(was[0], heights.height(was[0], was[1]), was[1]), was[2], was[3])
		f.fell.connect(func(k: String):
			_note(f, false)
			foe_fell.emit(k))
	return made

## A band of any kinds of foe (core/foe_kinds.gd, and "warg"), not yet aware of anyone. `bodies`: kind -> its look.
func add_kinds(parent: Node, kinds: Array, centre: Vector2, heights: HeightMap, group: String, bodies: Dictionary, wolf_model: String) -> Array:
	var walkers: Array = kinds.filter(func(k: String) -> bool: return k != "warg").map(func(k: String) -> Dictionary: return bodies[k])
	var made := add_band(parent, walkers, centre, heights, group)
	var wargs: Array = []
	for i in kinds.count("warg"):
		var key := "warg_%d" % i
		if fallen.get(group, {}).has(key):
			continue
		var w := Wolf.new()
		parent.add_child(w)
		var a := TAU * (i + 0.5) / kinds.size()
		var p := centre + Vector2(cos(a), sin(a)) * 5.0
		w.setup(wolf_model, heights, Vector3(p.x, heights.height(p.x, p.y), p.y), _next_id, i, Color(0.36, 0.33, 0.31))
		_next_id += 1
		w.make_warg()
		w.facing = a
		pack.append(w)
		foes.append(w)
		wargs.append(w)
		w.fell.connect(func() -> void:
			var band: Dictionary = fallen.get(group, {})
			band[key] = [w.position.x, w.position.z, w.facing, false]
			fallen[group] = band)
	for w: Wolf in wargs:
		w.kin = wargs
	return made + wargs

## Out of the world, and out of the fight.
func take_off(f: Node3D) -> void:
	foes.erase(f)
	pack.erase(f)
	(wolf_turns if f is Wolf else turns).release(f.id)
	for a: Dictionary in allies:
		(a.turns as FightTurns).release(f.id)
	f.queue_free()

signal foe_fell(key: String)

## Those of the story's bands who are down or fled, kept in the save: band -> {which: [x, z, facing, fled]}.
var fallen := {}

func _note(f: Foe, fled: bool) -> void:
	if f.group == "":
		return
	var band: Dictionary = fallen.get(f.group, {})
	band[str(f.nth)] = [f.position.x, f.position.z, f.facing, fled]
	fallen[f.group] = band

## The story turns a band against the hero.
func make_hostile(group: String) -> void:
	for f in foes:
		if f is Foe and f.group == group:
			f.parley = false
			f.alerted = true
			f.awareness = Awareness.SEEN
			f.person.set_drawn(true)

## A band leaves (spared or paid off): they go, and are gone.
func send_away(group: String) -> void:
	for f in foes.duplicate():
		if f is Foe and f.group == group and not f.is_down():
			_note(f, true)
			foes.erase(f)
			turns.release(f.id)
			f.queue_free()

## A band breaks: those still standing run from the hero and are gone once far off.
func rout(group: String) -> void:
	for f in foes:
		if f is Foe and f.group == group and not f.is_down():
			f.fleeing = true
			turns.release(f.id)

## Whether any of a band has seen the hero (for "seen taking the strongbox").
func band_sees_hero(group: String) -> bool:
	for f in foes:
		if f is Foe and f.group == group and not f.is_down() and f.awareness >= Awareness.SEEN:
			return true
	return false

const FIGHT_WITHIN := 70.0      # a foe further off than this is no fight, however angry

## True while any foe near the hero has noticed them and is not down (the HUD shows the bars then).
func any_fighting() -> bool:
	for f in foes:
		if f.alerted and not f.is_down() and f.visible and (hero == null or _far(f) < FIGHT_WITHIN):
			return true
	return false

## What a blow or an arrow that told has taught the hero.
func _taught(f: Node3D, r: Dictionary, skill: String, unseen: bool, heavy := false) -> void:
	if not r.hit:
		return
	hero.learn(skill, Skills.LEARN.arrow_hit if skill == "bow" else Skills.LEARN.heavy_hit if heavy else Skills.LEARN.hit)
	if unseen:
		hero.learn("stealth", Skills.LEARN.unseen_blow)
	if f.is_down():
		hero.learn(skill, Skills.LEARN.felled)

## Whether anyone who has not seen the hero is near enough to learn stealth by.
func unaware_near(p: Vector3) -> bool:
	for f in foes + game:
		if is_instance_valid(f) and f.visible and not f.is_down() and not f.alerted and f.global_position.distance_to(p) < 25.0:
			return true
	return false

## Foes harden with the hero (spec section 7): once, when they first take notice.
func _harden(f: Node3D) -> void:
	if f.has_meta("hardened"):
		return
	f.set_meta("hardened", true)
	var k := Skills.foe_health(hero.state.skills)
	f.fighter.health_max *= k
	f.fighter.health *= k
	f.fighter.weapon_damage *= Skills.foe_harm(hero.state.skills)

## One who is down can be searched, once (core/spoils.gd). It is kept in the tale who has been.
func _spoils(f: Node3D) -> void:
	if f.has_meta("spoils") or not f.visible:
		return
	f.set_meta("spoils", true)
	var wolf := f is Wolf
	var kind: String = "warg" if wolf and f.warg else "wolf" if wolf else f.kind
	var who := "%s_%d" % [f.group, f.nth] if not wolf and f.group != "" else ""
	if who != "" and hero.state.flags.has("searched_" + who):
		return
	var u := Usable.new()
	u.verb = "Skin" if wolf else "Search"
	u.label = "the " + kind if wolf else "the fallen"
	u.reach = 2.6
	f.add_child(u)
	u.top_level = true
	u.global_position = f.global_position + Vector3.UP * 0.35
	u.on_use = func(by: Node) -> void:
		var got := Spoils.of(kind, who if who != "" else str(f.get_instance_id()))
		var all: Array = [{"gold": int(got.gold)}] if int(got.gold) > 0 else []
		for id: String in got.items:
			for i in int(got.items[id]):
				all.append({"give": id})
		if who != "":
			all.append({"setFlag": "searched_" + who})
		all.append({"msg": "You take %s." % Spoils.words(got)})
		by.state.apply(all)
		if wolf:
			by.learn("wildcraft", Skills.LEARN.dressed * 0.5)
		u.queue_free()

func _far(f: Node3D) -> float:
	return Vector2(f.position.x - hero.position.x, f.position.z - hero.position.z).length()

## Allies who fight beside the hero (Nat at the Archet farm): wolves may go for them instead.
## Each is {node: Node3D, fighter: Fighter}. ally_hit(node, fell) tells the story.
signal ally_hit(node: Node3D, fell: bool)
## Game to hunt (world/herds.gd): not foes (no compass marks, no fight bars), but blades and
## arrows reach them, and a boar's charge reaches you.
var game: Array = []
var allies: Array = []

func add_ally(node: Node3D, f: Fighter) -> void:
	remove_ally(node)
	allies.append({"node": node, "fighter": f, "turns": FightTurns.new()})

func remove_ally(node: Node3D) -> void:
	allies = allies.filter(func(a): return a.node != node)
	for f in foes:
		f.set_meta("prey", Prey.HERO)

func _ally_pos(a: Dictionary) -> Vector2:
	var n: Node3D = a.node
	return Vector2(n.global_position.x, n.global_position.z)

## Whom each foe goes for this frame: the hero, or a friend standing nearer.
func _choose_prey() -> void:
	var view: Array = []
	for a in allies:
		view.append([_ally_pos(a), a.fighter.act != Fighter.Act.DOWN and (a.node as Node3D).visible])
	var taken: Array = []
	taken.resize(allies.size())
	taken.fill(0)
	for f in foes:
		var c: int = f.get_meta("prey", Prey.HERO)
		if not f.is_down() and c >= 0 and c < taken.size():
			taken[c] += 1
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	for f in foes:
		if f.is_down():
			continue
		var cur: int = f.get_meta("prey", Prey.HERO)
		if cur >= taken.size():
			cur = Prey.HERO
		if cur >= 0:
			taken[cur] -= 1     # the others on my prey, not counting me
		var angry: bool = f.alerted and not (f is Foe and (f.parley or f.fleeing))
		var p := Prey.pick(f.ground_pos(), hp, view, cur, taken, Prey.MAX_ON_ALLY if f is Wolf else Prey.MEN_ON_ALLY) if angry else Prey.HERO
		if p != cur and f is Foe:
			(turns if cur < 0 else allies[cur].turns as FightTurns).release(f.id)
		f.set_meta("prey", p)
		if p >= 0:
			taken[p] += 1

## Whom a foe goes for now: the friend's entry, or {} for the hero.
func _prey_of(f: Node3D) -> Dictionary:
	var p: int = f.get_meta("prey", Prey.HERO)
	return allies[p] if p >= 0 and p < allies.size() else {}

static func _girth(f: Node3D) -> float:
	return float(f.k.girth) if f is Foe else 0.0

## Daylight, bands that lose heart, and trolls caught by the dawn (core/foe_kinds.gd).
func _hearts_and_sun() -> void:
	var sun: bool = sky != null and not sky.indoors and sky.is_day()
	var bands := {}
	for f in foes.duplicate():
		if not f is Foe or f.kind == "man":
			continue
		f.in_sun = sun and f.hm == hm
		if f.in_sun and f.k.sun == "stone" and not f.is_down():
			turns.release(f.id)
			foes.erase(f)
			f.turn_to_stone()
			foe_fell.emit(f.quest_key)
			continue
		if f.group != "":
			if not bands.has(f.group):
				bands[f.group] = []
			bands[f.group].append(f)
	for g: String in bands:
		var down: int = bands[g].filter(func(f: Foe) -> bool: return f.is_down()).size()
		var chief: bool = bands[g].any(func(f: Foe) -> bool: return f.k.get("chief", false) and f.is_down())
		for f: Foe in bands[g]:
			if down > 0 and f.alerted and not f.is_down() and not f.fleeing and FoeKinds.breaks(f.kind, down, bands[g].size(), chief):
				f.fleeing = true
				turns.release(f.id)

## A blow that reaches a friend.
func _on_friend(al: Dictionary, f: Node3D, blow: int) -> void:
	var r: Dictionary = (al.fighter as Fighter).receive(blow, f.fighter.weapon_damage * (float(FoeKinds.in_sun(f.kind, f.in_sun)[0]) if f is Foe else 1.0))
	if r.attacker_staggers:
		f.stagger()
	if al.node.has_method("on_blow"):
		al.node.on_blow(r)
	if r.hit:
		ally_hit.emit(al.node, (al.fighter as Fighter).act == Fighter.Act.DOWN)

## The blade of a friend who fights hand to hand (world/follower.gd).
func _friends_blade(al: Dictionary) -> void:
	if not al.node.has_method("forward") or not (al.fighter as Fighter).strike_ready():
		return
	var f: Fighter = al.fighter
	Sounds.play("swing", al.node.global_position + Vector3.UP * 1.3)
	for foe in foes:
		if foe.is_down() or not foe.visible or foe is Foe and foe.parley or not Fighter.in_arc(_ally_pos(al), al.node.forward(), foe.ground_pos(), f.reach, 55.0, _girth(foe)):
			continue
		var r: Dictionary = foe.fighter.receive(f.blow, f.weapon_damage)
		foe.react(r)
		if r.attacker_staggers:
			al.node.on_blow({"hit": false, "attacker_staggers": false, "staggered": true})
		return      # (one at a time)

func _physics_process(dt: float) -> void:
	if hero == null:
		return
	turns.update(dt)
	wolf_turns.update(dt)
	time += dt
	_heart_t -= dt
	if _heart_t <= 0.0:
		_heart_t = 0.4
		_hearts_and_sun()
	var band: Array = foes.filter(func(f): return f is Foe)
	for a in allies:
		(a.fighter as Fighter).update(dt)
		(a.turns as FightTurns).update(dt)
	if not allies.is_empty():
		_choose_prey()
	for f in foes:
		if not f.is_inside_tree():
			continue
		if f.is_down():
			_spoils(f)
		elif f.alerted:
			_harden(f)
		var al := _prey_of(f)
		var at: Node3D = hero if al.is_empty() else al.node
		var whom: Fighter = hero.fighter if al.is_empty() else al.fighter
		var low: bool = hero.sneaking and al.is_empty()
		if f is Wolf:
			f.think(dt, at, whom, low, wolf_turns, pack, time)
		else:
			f.think(dt, at, whom, low, turns if al.is_empty() else al.turns, band)
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	for f in foes.duplicate():
		if f is Foe and f.fled_from(hp):
			_note(f, true)
			foes.erase(f)
			turns.release(f.id)
			f.queue_free()
	var quiet: float = hero.quiet(true) if hero.has_method("quiet") else 1.0
	for g in game:
		if is_instance_valid(g) and g.is_inside_tree():
			g.think(dt, hero, hero.sneaking, quiet)
			if g.gore_ready(hp):
				var gr: Dictionary = hero.fighter.receive(Fighter.Blow.QUICK, g.fighter.weapon_damage)
				if gr.attacker_staggers:
					g.fighter.stagger()
				hero.on_received(gr)
	# The hero's blade.
	if hero.fighter.strike_ready():
		Sounds.play("swing", hero.global_position + Vector3.UP * 1.3, 3.0 if hero.fighter.blow != Fighter.Blow.QUICK else 0.0)
		var fwd := Vector2(-sin(hero.body_yaw), -cos(hero.body_yaw))
		for f in foes:
			if f.is_down() or not f.visible:
				continue
			var mounted: bool = hero.riding
			if Riding.strikes(hp, fwd, f.ground_pos()) if mounted else Fighter.in_arc(hp, fwd, f.ground_pos(), hero.fighter.reach, 55.0, _girth(f)):
				var unseen: bool = not f.alerted and hero.sneaking
				var heavy: bool = hero.fighter.blow != Fighter.Blow.QUICK
				var harm := hero.fighter.weapon_damage * (Riding.weight(hero.steed.speed) if mounted else 1.0) * (hero.prowess.unseen_blow() if unseen else 1.0)
				if Skills.has(hero.state.skills, "blades", 4) and f.fighter.health >= f.fighter.health_max:
					harm *= 1.5
				var r: Dictionary = f.fighter.receive(hero.fighter.blow, harm, unseen)
				if r.attacker_staggers:
					hero.on_staggered()
				elif r.blocked and heavy and Skills.has(hero.state.skills, "blades", 3):
					f.stagger()
				f.react(r)
				_taught(f, r, "blades", unseen, heavy)
		for g in game:
			if is_instance_valid(g) and not g.is_down() and (Riding.strikes(hp, fwd, g.ground_pos()) if hero.riding else Fighter.in_arc(hp, fwd, g.ground_pos(), hero.fighter.reach + 0.3)):
				g.react(g.fighter.receive(hero.fighter.blow, hero.fighter.weapon_damage, not g.alerted and hero.sneaking))
	# The hero's horse, ridden at them.
	if hero.riding and hero.steed.speed >= Riding.TRAMPLE:
		var on := Vector2(-sin(hero.steed.facing), -cos(hero.steed.facing))
		for f in foes:
			if f.is_down() or not f.visible or not f.alerted or time - float(f.get_meta("ridden_down", -9.0)) < 2.0:
				continue
			if Riding.tramples(hp, on, f.ground_pos(), hero.steed.speed):
				f.set_meta("ridden_down", time)
				Sounds.play("hit_body", f.global_position + Vector3.UP)
				f.react(f.fighter.receive(Fighter.Blow.POWER, Riding.TRAMPLES / Fighter.DAMAGE[Fighter.Blow.POWER]))
	for al: Dictionary in allies:
		_friends_blade(al)
	# The foes' blades.
	for f in foes:
		var al := _prey_of(f)
		if f is Wolf:
			if not al.is_empty():
				if f.bite_ready(_ally_pos(al)):
					_on_friend(al, f, Fighter.Blow.QUICK)
			elif f.bite_ready(hp):
				var b: Dictionary = hero.fighter.receive(Fighter.Blow.QUICK, f.fighter.weapon_damage)
				if b.attacker_staggers:
					f.stagger()
				hero.on_received(b)
			continue
		if not f.fighter.strike_ready():
			continue
		Sounds.play("swing", f.global_position + Vector3.UP * 1.3)
		var long: float = f.fighter.reach_for(f.fighter.blow)
		var sweeps: bool = f.k.get("sweeps", false)      # (a troll does not choose whom he hits)
		for other: Dictionary in allies if sweeps else [] if al.is_empty() else [al]:
			if Fighter.in_arc(f.ground_pos(), f.forward(), _ally_pos(other), long, 75.0 if sweeps else 55.0):
				_on_friend(other, f, f.fighter.blow)
		if (al.is_empty() or sweeps) and Fighter.in_arc(f.ground_pos(), f.forward(), hp, long, 75.0 if sweeps else 55.0):
			var r: Dictionary = hero.fighter.receive(f.fighter.blow, f.fighter.weapon_damage * float(FoeKinds.in_sun(f.kind, f.in_sun)[0]))
			if r.attacker_staggers:
				f.stagger()
			hero.on_received(r)
