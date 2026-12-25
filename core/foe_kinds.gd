## The kinds of foe who fight on two legs (spec section 9: "every common foe has moves of its own by kind").
## Men are as they always were; orcs are small, quick and many, their fighters bear shields, their captains strike
## great blows; a troll is slow and very heavy, sweeps all before him, and turns to stone when the sun finds him.
## Pure rules, no nodes: world/foe.gd is the body.
class_name FoeKinds
extends RefCounted

## health, damage, armour; walk and run (m/s); strike: how near they come to strike; reach: how far the blow goes;
## great, guard, kick: how often they do each; rest: how long between blows, beside a Man's; size beside a Man's;
## girth: how much nearer than its middle one can hit it; sun: what daylight does ("", "weak", "stone");
## heart: the band runs once this share of it is down (1: they fight to the last); sweeps: hits all before it;
## steady: ordinary heavy blows do not make it reel; blade: world/weapon_factory.gd; models: assets/people.
const ALL := {
	"man": {"health": 70.0, "damage": 9.0, "armour": 0.0, "walk": 1.6, "run": 3.6, "strike": 1.55, "reach": 1.7, "great": 0.22, "guard": 0.35, "kick": 0.6, "rest": 1.0,
		"size": 1.0, "girth": 0.0, "sun": "", "heart": 1.0, "blade": "sword", "models": []},
	"orc": {"health": 52.0, "damage": 8.0, "armour": 0.05, "walk": 1.9, "run": 4.5, "strike": 1.3, "reach": 1.5, "great": 0.06, "guard": 0.12, "kick": 0.25, "rest": 0.7,
		"size": 0.86, "girth": 0.0, "sun": "weak", "heart": 0.6, "blade": "orc_short", "models": ["orc_0"]},
	"orc_fighter": {"health": 90.0, "damage": 11.0, "armour": 0.2, "walk": 1.7, "run": 4.0, "strike": 1.5, "reach": 1.7, "great": 0.25, "guard": 0.55, "kick": 0.4, "rest": 0.9,
		"size": 0.94, "girth": 0.0, "sun": "weak", "heart": 0.75, "blade": "orc_blade", "shield": true, "models": ["orc_1"]},
	"orc_captain": {"health": 175.0, "damage": 14.0, "armour": 0.3, "walk": 1.7, "run": 3.9, "strike": 1.7, "reach": 1.95, "great": 0.42, "guard": 0.4, "kick": 0.5, "rest": 0.85,
		"size": 1.05, "girth": 0.0, "sun": "weak", "heart": 1.0, "blade": "orc_great", "shield": true, "models": ["orc_2"], "chief": true},
	"troll": {"health": 430.0, "damage": 19.0, "armour": 0.15, "walk": 1.7, "run": 3.5, "strike": 3.0, "reach": 3.7, "great": 0.35, "guard": 0.0, "kick": 0.0, "rest": 1.3,
		"size": 2.0, "girth": 0.75, "sun": "stone", "heart": 1.0, "blade": "tree", "models": ["troll"], "sweeps": true, "steady": true,
		"timing": {Fighter.Blow.QUICK: [0.95, 0.25, 1.0], Fighter.Blow.POWER: [1.1, 0.25, 1.1], Fighter.Blow.GREAT: [1.7, 0.3, 1.5], Fighter.Blow.KICK: [0.9, 0.2, 0.9]}},
}

static func of(kind: String) -> Dictionary:
	return ALL.get(kind, ALL.man)

static func is_orc(kind: String) -> bool:
	return kind.begins_with("orc")

## Lays a kind on one who fights.
static func lay_on(f: Fighter, kind: String) -> void:
	var k := of(kind)
	f.health = k.health
	f.health_max = k.health
	f.weapon_damage = k.damage
	f.armour = k.armour
	f.reach = k.reach
	f.steady = k.get("steady", false)
	f.timing_table = k.get("timing", {})

## What the sun does to one of this kind: [harm, speed] beside what it is in the dark.
static func in_sun(kind: String, sun: bool) -> Array:
	return [0.75, 0.85] if sun and of(kind).sun == "weak" else [1.0, 1.0]

## Whether a band loses heart: enough of it is down, or its chief is.
static func breaks(kind: String, down: int, all: int, chief_down: bool) -> bool:
	var heart := float(of(kind).heart)
	if heart >= 1.0:
		return false
	return float(down) / maxf(all, 1.0) >= heart or chief_down and down * 3 >= all
