## How the player's own hero is made: what there is to choose and to adjust, and what may be chosen. Marcus,
## 25 Dec 2026: "a character creation in the start of the game, with sliders to adjust everything, face,
## body, hair". A hero is a plain dictionary that is kept in the save; world/hero_look.gd makes the person of
## it. Pure rules, no nodes.
class_name HeroShape
extends RefCounted

## Every slider: [page, its name in the save, what it says, its left end, its right end, MakeHuman's target for
## the left end, and for the right]. 0 is MakeHuman's average face, -1 and 1 the ends.
const SLIDERS := [
	["Body", "weight", "Weight", "Lean", "Heavy", "weight-", "weight+"],
	["Body", "muscle", "Strength", "Slight", "Strong", "muscle-", "muscle+"],
	["Body", "shoulders", "Shoulders", "Narrow", "Broad", "measure-shoulder-dist-decr", "measure-shoulder-dist-incr"],
	["Body", "vshape", "Back", "Straight", "Tapering", "torso-vshape-decr", "torso-vshape-incr"],
	["Body", "chest", "Chest", "Flat", "Deep", "torso-scale-depth-decr", "torso-scale-depth-incr"],
	["Body", "bust", "Bust", "Smaller", "Larger", "bust-", "bust+"],
	["Body", "belly", "Belly", "Flat", "Round", "stomach-pregnant-decr", "stomach-pregnant-incr"],
	["Body", "hips", "Hips", "Narrow", "Wide", "hip-scale-horiz-decr", "hip-scale-horiz-incr"],
	["Body", "seat", "Seat", "Flat", "Full", "buttocks-volume-decr", "buttocks-volume-incr"],
	["Body", "neck", "Neck", "Slender", "Thick", "neck-scale-horiz-decr", "neck-scale-horiz-incr"],

	["Skin", "age", "Age", "Young", "Old", "age-", "age+"],
	["Head", "fat", "Fullness", "Gaunt", "Full", "head-fat-decr", "head-fat-incr"],
	["Head", "wide", "Width", "Narrow", "Wide", "head-scale-horiz-decr", "head-scale-horiz-incr"],
	["Head", "tall", "Height", "Short", "Long", "head-scale-vert-decr", "head-scale-vert-incr"],
	["Head", "deep", "Depth", "Shallow", "Deep", "head-scale-depth-decr", "head-scale-depth-incr"],
	["Head", "back", "Back of the head", "Flat", "Round", "head-back-scale-depth-decr", "head-back-scale-depth-incr"],
	["Head", "forehead_tall", "Forehead", "Low", "High", "forehead-scale-vert-decr", "forehead-scale-vert-incr"],
	["Head", "forehead_out", "Forehead slope", "Sloping", "Upright", "forehead-trans-backward", "forehead-trans-forward"],
	["Head", "temples", "Temples", "Hollow", "Full", "forehead-temple-decr", "forehead-temple-incr"],
	["Head", "forehead_round", "Forehead curve", "Flat", "Rounded", "forehead-nubian-decr", "forehead-nubian-incr"],

	["Eyes", "eye_size", "Size", "Small", "Large", "eye-scale-decr", "eye-scale-incr"],
	["Eyes", "eye_apart", "Set", "Close", "Wide apart", "eye-trans-in", "eye-trans-out"],
	["Eyes", "eye_up", "Height", "Low", "High", "eye-trans-down", "eye-trans-up"],
	["Eyes", "eye_open", "Opening", "Narrow", "Open", "eye-height2-decr", "eye-height2-incr"],
	["Eyes", "eye_inner", "Inner corners", "Down", "Up", "eye-corner1-down", "eye-corner1-up"],
	["Eyes", "eye_outer", "Outer corners", "Down", "Up", "eye-corner2-down", "eye-corner2-up"],
	["Eyes", "eye_bags", "Under the eyes", "Smooth", "Tired", "eye-bag-decr", "eye-bag-incr"],
	["Eyes", "eye_fold", "Lids", "Heavy", "Light", "eye-eyefold-down", "eye-eyefold-up"],
	["Eyes", "eye_deep", "Depth", "Deep-set", "Forward", "eye-push1-in", "eye-push1-out"],
	["Eyes", "brow_angle", "Brows", "Down", "Raised", "eyebrows-angle-down", "eyebrows-angle-up"],
	["Eyes", "brow_up", "Brow height", "Low", "High", "eyebrows-trans-down", "eyebrows-trans-up"],
	["Eyes", "brow_out", "Brow ridge", "Smooth", "Strong", "eyebrows-trans-backward", "eyebrows-trans-forward"],

	["Nose", "nose_wide", "Width", "Narrow", "Wide", "nose-scale-horiz-decr", "nose-scale-horiz-incr"],
	["Nose", "nose_long", "Length", "Short", "Long", "nose-scale-vert-decr", "nose-scale-vert-incr"],
	["Nose", "nose_out", "How far out", "Small", "Large", "nose-scale-depth-decr", "nose-scale-depth-incr"],
	["Nose", "nose_hump", "Bridge", "Hollow", "Humped", "nose-hump-decr", "nose-hump-incr"],
	["Nose", "nose_curve", "Line", "Upturned", "Hooked", "nose-curve-concave", "nose-curve-convex"],
	["Nose", "nose_root", "Root", "Low", "High", "nose-greek-decr", "nose-greek-incr"],
	["Nose", "nose_tip", "Tip", "Fine", "Broad", "nose-point-width-decr", "nose-point-width-incr"],
	["Nose", "nose_tip_up", "Tip height", "Down", "Up", "nose-point-down", "nose-point-up"],
	["Nose", "nostrils", "Nostrils", "Narrow", "Wide", "nose-nostrils-width-decr", "nose-nostrils-width-incr"],
	["Nose", "nose_flare", "Wings", "Close", "Flaring", "nose-flaring-decr", "nose-flaring-incr"],
	["Nose", "nose_full", "Fullness", "Thin", "Fleshy", "nose-volume-decr", "nose-volume-incr"],
	["Nose", "nose_up", "Place", "Lower", "Higher", "nose-trans-down", "nose-trans-up"],

	["Mouth", "mouth_wide", "Width", "Small", "Wide", "mouth-scale-horiz-decr", "mouth-scale-horiz-incr"],
	["Mouth", "mouth_tall", "Lips", "Thin", "Full", "mouth-scale-vert-decr", "mouth-scale-vert-incr"],
	["Mouth", "lip_low", "Lower lip", "Thin", "Full", "mouth-lowerlip-volume-decr", "mouth-lowerlip-volume-incr"],
	["Mouth", "lip_up", "Upper lip", "Thin", "Full", "mouth-upperlip-volume-decr", "mouth-upperlip-volume-incr"],
	["Mouth", "mouth_corners", "Corners", "Down", "Up", "mouth-angles-down", "mouth-angles-up"],
	["Mouth", "mouth_out", "How far out", "Back", "Forward", "mouth-trans-backward", "mouth-trans-forward"],
	["Mouth", "mouth_bow", "Bow of the lip", "Soft", "Marked", "mouth-cupidsbow-decr", "mouth-cupidsbow-incr"],
	["Mouth", "philtrum", "Groove above it", "Faint", "Deep", "mouth-philtrum-volume-incr", "mouth-philtrum-volume-decr"],

	["Jaw", "chin_wide", "Chin width", "Pointed", "Broad", "chin-width-decr", "chin-width-incr"],
	["Jaw", "chin_tall", "Chin height", "Short", "Long", "chin-height-decr", "chin-height-incr"],
	["Jaw", "chin_out", "Chin", "Receding", "Strong", "chin-prominent-decr", "chin-prominent-incr"],
	["Jaw", "underbite", "Lower jaw", "Back", "Forward", "chin-prognathism-decr", "chin-prognathism-incr"],
	["Jaw", "jaw", "Jaw", "Soft", "Square", "chin-bones-decr", "chin-bones-incr"],
	["Jaw", "cleft", "Cleft", "None", "Deep", "chin-cleft-decr", "chin-cleft-incr"],
	["Jaw", "cheekbones", "Cheekbones", "Soft", "Strong", "cheek-bones-decr", "cheek-bones-incr"],
	["Jaw", "cheeks", "Cheeks", "Hollow", "Round", "cheek-volume-decr", "cheek-volume-incr"],
	["Jaw", "cheeks_in", "Beside the nose", "Hollow", "Full", "cheek-inner-decr", "cheek-inner-incr"],
	["Jaw", "cheeks_up", "Cheek height", "Low", "High", "cheek-trans-down", "cheek-trans-up"],

	["Ears", "ear_size", "Size", "Small", "Large", "ear-scale-decr", "ear-scale-incr"],
	["Ears", "ear_out", "Stand", "Close", "Out", "ear-wing-decr", "ear-wing-incr"],
	["Ears", "ear_lobe", "Lobes", "Small", "Large", "ear-lobe-decr", "ear-lobe-incr"],
	["Ears", "ear_up", "Place", "Low", "High", "ear-trans-down", "ear-trans-up"],
	["Ears", "ear_point", "Tips", "Round", "Pointed", "ear-shape-round", "ear-shape-pointed"],
	["Ears", "ear_turn", "Turn", "Back", "Forward", "ear-rot-backward", "ear-rot-forward"],
]
## How far beyond MakeHuman's own ends these go: under a tunic its heaviest looks hardly heavy.
const REACH := {"weight": 2.0, "muscle": 1.35}
const PAGES := ["Body", "Head", "Skin", "Eyes", "Nose", "Mouth", "Jaw", "Ears", "Hair", "Clothes"]
const HEADS := [["oval", "Oval"], ["round", "Round"], ["square", "Square"], ["rectangular", "Long"], ["triangular", "Broad jaw"], ["invertedtriangular", "Broad brow"], ["diamond", "Diamond"]]
const HEAD_WEIGHT := 0.52

const BODIES := {
	"man": {"model": "res://assets/people/hero.glb", "says": "Man"},
	"woman": {"model": "res://assets/people/heroine.glb", "says": "Woman"},
}
const HAIR := [["hair_cropped", "Cropped"], ["hair_short", "Short"], ["hair_swept", "Swept"], ["hair_thick", "Thick"], ["hair_curls", "Curls"],
	["hair_chin", "To the chin"], ["hair_bob", "To the neck"], ["hair_long", "Long"], ["hair_tail", "Tied back"], ["hair_braid", "Braid"], ["", "Bald"]]
const BEARDS := [["", "None"], ["beard_moustache", "Moustache"], ["beard_short", "Short"], ["beard_full", "Full"], ["beard_long", "Long"]]
const BROWS := 12

## Multiplied over the brown of the hair's own picture (as tools/people/make_townsfolk.py HAIR).
const HAIR_COLOURS := [["Black", [0.3, 0.27, 0.25]], ["Dark brown", [0.45, 0.36, 0.3]], ["Brown", [0.75, 0.6, 0.48]], ["Chestnut", [0.72, 0.5, 0.36]],
	["Auburn", [0.85, 0.45, 0.3]], ["Ginger", [1.05, 0.58, 0.32]], ["Gold-brown", [0.92, 0.7, 0.46]], ["Sandy", [1.3, 1.24, 1.0]], ["Fair", [1.5, 1.5, 1.25]],
	["Flaxen", [1.9, 2.05, 1.85]], ["Grizzled", [0.62, 0.6, 0.58]], ["Grey", [1.2, 1.2, 1.2]], ["White", [1.45, 1.42, 1.38]]]
const EYES := [["brownlight", "Brown", [0.38, 0.24, 0.13]], ["green", "Green", [0.36, 0.45, 0.27]], ["bluegreen", "Sea-green", [0.3, 0.47, 0.47]], ["grey", "Grey", [0.5, 0.53, 0.55]],
	["lightblue", "Light blue", [0.5, 0.66, 0.78]], ["blue", "Blue", [0.27, 0.43, 0.65]], ["deepblue", "Deep blue", [0.16, 0.27, 0.5]]]
## Over the skin's own picture, from pale to dark.
const TONES := [Color(1.1, 1.08, 1.08), Color(1.0, 1.0, 1.0), Color(0.92, 0.87, 0.8), Color(0.78, 0.7, 0.61), Color(0.55, 0.48, 0.42), Color(0.35, 0.31, 0.28)]
## The skins there are (each made for one of the people of the game, on the same body), from young to old.
const SKINS := {
	"man": [["hero", "Weathered"], ["nat", "Young"], ["elf_1", "Smooth"], ["southerner", "Sun-browned"], ["boromir", "Grown"], ["strider", "Lined"], ["harry", "Worn"], ["fenn", "Old"], ["gandalf", "Very old"]],
	"woman": [["heroine", "Weathered"], ["townsfolk_05", "Young"], ["elf_2", "Smooth"], ["townsfolk_07", "Grown"], ["townsfolk_06", "Lined"], ["townsfolk_04", "Old"]],
}
const CLOTHES := [["tunic", "Tunic"], ["breeches", "Breeches"], ["cloak", "Cloak"], ["trim", "Edges"], ["shirt", "Shirt"], ["boots", "Boots"]]
## Plain natural dyes on wool and linen.
const DYES := [["Undyed", [0.86, 0.8, 0.68]], ["Bleached", [0.93, 0.92, 0.88]], ["Yellow", [0.85, 0.74, 0.36]], ["Ochre", [0.74, 0.6, 0.34]], ["Russet", [0.62, 0.36, 0.26]],
	["Madder", [0.66, 0.3, 0.27]], ["Dark red", [0.42, 0.17, 0.16]], ["Olive", [0.5, 0.5, 0.33]], ["Green", [0.36, 0.45, 0.3]], ["Dark green", [0.22, 0.3, 0.2]],
	["Woad", [0.4, 0.47, 0.58]], ["Dark blue", [0.2, 0.26, 0.38]], ["Grey", [0.58, 0.57, 0.53]], ["Grey-brown", [0.36, 0.34, 0.27]], ["Brown", [0.47, 0.37, 0.28]], ["Dark brown", [0.28, 0.21, 0.16]], ["Black", [0.14, 0.13, 0.13]]]
## What each people looks like when nothing has been chosen yet: over the plain hero, and what they never have.
const KIN := {
	"hobbits": {"shape": {"weight": 0.25, "belly": 0.12, "muscle": -0.25, "cheeks": 0.45, "fat": 0.4, "age": -0.1, "ear_point": 0.5, "nose_long": -0.2, "chin_tall": -0.3},
		"head": "round", "hair": "hair_curls", "cloak": false, "no_beard": true, "clothes": {"tunic": [0.74, 0.6, 0.34], "breeches": [0.36, 0.45, 0.3]}},
	"dwarves": {"shape": {"weight": 0.3, "muscle": 0.55, "shoulders": 0.9, "chest": 0.55, "neck": 0.8, "hips": 0.5, "nose_wide": 0.4, "nose_out": 0.35, "brow_out": 0.6, "cheekbones": 0.4, "age": 0.25},
		"head": "square", "hair": "hair_long", "beard": "beard_long", "cloak": true, "clothes": {"tunic": [0.42, 0.17, 0.16], "cloak": [0.2, 0.26, 0.38]}},
	"elves": {"shape": {"weight": -0.35, "muscle": -0.1, "age": -0.3, "ear_point": 0.55, "cheekbones": 0.4, "wide": -0.25, "eye_outer": 0.3, "nose_wide": -0.3, "jaw": -0.2},
		"head": "oval", "hair": "hair_long", "skin": {"man": "elf_1", "woman": "elf_2"}, "cloak": true, "no_beard": true, "clothes": {"tunic": [0.58, 0.57, 0.53], "cloak": [0.36, 0.45, 0.3]}},
}
## Beside a Man's, the head and the feet of the small peoples (their bodies are drawn smaller as a whole).
const HEAD_SIZE := {"hobbits": 1.2, "dwarves": 1.16}
const FOOT_SIZE := {"hobbits": 1.25, "dwarves": 1.12}
const TALL := [0.93, 1.07]        # how short and tall a hero may be, beside the one modelled

static func slider(id: String) -> Array:
	for s: Array in SLIDERS:
		if s[1] == id:
			return s
	return []

static func sliders(page: String, body: String) -> Array:
	return SLIDERS.filter(func(s: Array) -> bool: return s[0] == page and (s[1] != "bust" or body == "woman"))

## The hero as modelled. `now`: how far the modelled face is along each target (the looks file has it).
static func plain(body: String, now := {}) -> Dictionary:
	var shape := {}
	for s: Array in SLIDERS:
		shape[s[1]] = float(now.get(s[6], 0.0)) - float(now.get(s[5], 0.0))
	return {"body": body, "people": "men", "calling": "wanderer", "shape": shape, "head": "oval", "tall": 0.5, "skin": SKINS[body][0][0], "tone": 0.2, "eyes": "bluegreen" if body == "man" else "green",
		"hair": "hair_short" if body == "man" else "hair_braid", "hair_colour": [0.75, 0.6, 0.48], "beard": "", "brow": 1 if body == "man" else 4, "wears_cloak": true,
		"clothes": {"tunic": [0.5, 0.5, 0.33], "breeches": [0.55, 0.47, 0.38], "cloak": [0.36, 0.34, 0.27], "trim": [0.42, 0.33, 0.24], "shirt": [0.86, 0.82, 0.72], "boots": [0.9, 0.85, 0.8]}}

## A hero from a save or from anywhere: what cannot be is put right, what is missing is as modelled.
static func sound(d: Dictionary, now := {}) -> Dictionary:
	var body: String = str(d.get("body", "man"))
	if not BODIES.has(body):
		body = "man"
	var out := plain(body, now)
	if Skills.PEOPLES.has(str(d.get("people", "men"))):
		out.people = str(d.get("people", "men"))
	if Skills.CALLINGS.has(str(d.get("calling", ""))):
		out.calling = str(d.calling)
	var shape: Dictionary = d.get("shape", {}) if d.get("shape") is Dictionary else {}
	for id: String in out.shape:
		if shape.has(id):
			out.shape[id] = clampf(float(shape[id]), -1.0, 1.0)
	for k: String in ["tall", "tone"]:
		out[k] = clampf(float(d.get(k, out[k])), 0.0, 1.0)
	out.wears_cloak = bool(d.get("wears_cloak", true))
	out.brow = clampi(int(d.get("brow", out.brow)), 1, BROWS)
	for pick: Array in [["head", HEADS], ["hair", HAIR], ["beard", BEARDS], ["eyes", EYES], ["skin", SKINS[body]]]:
		var want := str(d.get(pick[0], out[pick[0]]))
		if (pick[1] as Array).any(func(o: Array) -> bool: return o[0] == want):
			out[pick[0]] = want
	if body == "woman" or KIN.get(out.people, {}).get("no_beard", false):
		out.beard = ""
	out.hair_colour = _colour(d.get("hair_colour"), out.hair_colour, 2.2)
	var worn: Dictionary = d.get("clothes", {}) if d.get("clothes") is Dictionary else {}
	for k: String in out.clothes:
		out.clothes[k] = _colour(worn.get(k), out.clothes[k], 1.0)
	return out

static func _colour(c: Variant, otherwise: Array, most: float) -> Array:
	if not c is Array or c.size() != 3:
		return otherwise
	return [clampf(float(c[0]), 0.0, most), clampf(float(c[1]), 0.0, most), clampf(float(c[2]), 0.0, most)]

## How far along each of MakeHuman's targets this hero is, beside the one modelled.
static func ends(d: Dictionary, now := {}) -> Dictionary:
	var out := {}
	for s: Array in SLIDERS:
		var v: float = float(d.shape[s[1]]) * float(REACH.get(s[1], 1.0))
		out[s[5]] = maxf(0.0, -v) - float(now.get(s[5], 0.0))
		out[s[6]] = maxf(0.0, v) - float(now.get(s[6], 0.0))
	for h: Array in HEADS:
		out["head-" + h[0]] = (HEAD_WEIGHT if h[0] == d.head else 0.0) - float(now.get("head-" + h[0], 0.0))
	return out

## The plain hero of a people: the same person, as one of them.
static func plain_kin(body: String, people: String, now := {}) -> Dictionary:
	var d := plain(body, now)
	d.people = people
	var k: Dictionary = KIN.get(people, {})
	for id: String in k.get("shape", {}):
		d.shape[id] = k.shape[id]
	d.head = k.get("head", d.head)
	d.hair = k.get("hair", d.hair)
	d.beard = k.get("beard", "") if body == "man" else ""
	d.skin = k.get("skin", {}).get(body, d.skin)
	d.wears_cloak = k.get("cloak", true)
	for c: String in k.get("clothes", {}):
		d.clothes[c] = k.clothes[c]
	return d

static func tone(t: float) -> Color:
	var at := clampf(t, 0.0, 1.0) * (TONES.size() - 1)
	var i := mini(int(at), TONES.size() - 2)
	return TONES[i].lerp(TONES[i + 1], at - i)

static func tall(d: Dictionary) -> float:
	return lerpf(TALL[0], TALL[1], float(d.get("tall", 0.5))) * float(Skills.people(d.get("people", "men")).size)

static func tints(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d.clothes:
		out[k] = _rgb(d.clothes[k])
	out["hair"] = _rgb(d.hair_colour)
	out["beard"] = out.hair
	out["belt"] = Color(0.75, 0.68, 0.6)
	out["pouch"] = Color(0.8, 0.72, 0.62)
	return out

static func _rgb(c: Array) -> Color:
	return Color(c[0], c[1], c[2])

## A face of chance: plain people, each their own (as make_townsfolk.py draws them), never a caricature.
static func by_chance(body: String, rng: RandomNumberGenerator, keep := {}) -> Dictionary:
	var kin: String = keep.get("people", "men")
	var d := plain_kin(body, kin)
	d.calling = keep.get("calling", d.calling)
	for s: Array in SLIDERS:
		d.shape[s[1]] = clampf(rng.randfn(0.0, 0.3 if s[0] == "Body" else 0.26 if body == "man" else 0.18), -0.7, 0.7)
	d.shape.belly = minf(d.shape.belly, 0.2)
	d.shape.age = maxf(0.0, rng.randfn(-0.1, 0.3))
	d.head = HEADS[rng.randi() % HEADS.size()][0]
	d.tall = clampf(rng.randfn(0.5, 0.2), 0.0, 1.0)
	d.skin = SKINS[body][rng.randi() % (SKINS[body].size() - 1)][0]
	d.tone = clampf(rng.randfn(0.25, 0.14), 0.0, 1.0)
	d.eyes = EYES[rng.randi() % EYES.size()][0]
	d.hair = HAIR[rng.randi() % 5 if body == "man" and rng.randf() < 0.75 else 7 + rng.randi() % 3 if body == "man" else 5 + rng.randi() % 5][0]
	d.hair_colour = HAIR_COLOURS[rng.randi() % 10][1]
	d.brow = 1 + rng.randi() % BROWS
	if body == "man" and rng.randf() < 0.45:
		d.beard = BEARDS[1 + rng.randi() % 4][0]
	if KIN.has(kin):      # (one of that people all the same)
		var k: Dictionary = KIN[kin]
		for id: String in k.shape:
			d.shape[id] = clampf(float(k.shape[id]) + d.shape[id] * 0.5, -1.0, 1.0)
		if k.get("no_beard", false):
			d.beard = ""
		elif kin == "dwarves" and body == "man":
			d.beard = BEARDS[3 + rng.randi() % 2][0]
	d.clothes = keep.get("clothes", d.clothes)
	d.wears_cloak = keep.get("wears_cloak", true)
	return d
