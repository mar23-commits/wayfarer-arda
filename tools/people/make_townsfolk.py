"""Writes the specs for the townsfolk of Bree (Men and hobbits, as in the books) and the manifest
the game reads. Run with plain Python; then build each spec with make_person.py
(tools/people/build_townsfolk.sh does both).

Every person differs in body, face, age, skin, hair, eyes and clothes; colours are plain natural
dyes. The Men of Bree are brown-haired, broad and rather short; hobbits are about three and a half feet, two thirds of a
Man's height, barefoot, with curly brown hair.
"""
import json, os, random

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SPECS = os.path.join(ROOT, "tools", "people", "specs")
rng = random.Random(1419)   # fixed: the same people every build

DYES = {   # natural dyes on wool and linen
    "undyed": (0.86, 0.8, 0.68), "russet": (0.62, 0.36, 0.26), "ochre": (0.74, 0.6, 0.34),
    "green": (0.46, 0.52, 0.34), "woad": (0.4, 0.47, 0.58), "brown": (0.47, 0.37, 0.28),
    "grey": (0.58, 0.57, 0.53), "madder": (0.66, 0.3, 0.27), "yellow": (0.85, 0.74, 0.36),
    "darkgreen": (0.3, 0.38, 0.26), "white": (0.93, 0.92, 0.88),
}
HAIR = {   # multiplied over the hair picture
    "brown": (0.75, 0.6, 0.48), "darkbrown": (0.45, 0.36, 0.3), "chestnut": (0.72, 0.5, 0.36),
    "fair": (1.5, 1.5, 1.25), "grey": (1.2, 1.2, 1.2), "black": (0.3, 0.27, 0.25),
    "auburn": (0.85, 0.45, 0.3), "ginger": (1.05, 0.58, 0.32), "sandy": (1.3, 1.24, 1.0),
    "flaxen": (1.9, 2.05, 1.85), "saltpepper": (0.82, 0.8, 0.78), "white": (1.45, 1.42, 1.38),
    "darkgrey": (0.62, 0.6, 0.58), "mousy": (0.82, 0.72, 0.6), "goldbrown": (0.92, 0.7, 0.46),
    "grizzled": (0.58, 0.52, 0.48), "gold": (1.75, 1.85, 1.45),
    "raven": (0.22, 0.21, 0.23),
}
EYES = ["brownlight", "grey", "green", "blue", "bluegreen", "lightblue", "deepblue", "brownlight"]

# ---------------------------------------------------------------- faces and bodies
# Each person gets their own face from MakeHuman's face targets (CC0): one draw on each of these
# axes, pairs of opposite targets ("decr"/"incr" or two directions); left and right sides alike,
# with a touch of difference. SIGMA is how far faces stray from MakeHuman's average one.
# Sixty such draws at once made nearly everyone a caricature (tiny eyes in huge heads, lopsided
# mouths), so faces are then drawn in toward the middle by NEAR: plain people, still each their own;
# nearer still for women and for those the books call fair. Bodies and necks keep their full draw
# (they set the skeleton), and what the books say of a face (`set_`) is never drawn in.
SIGMA = 0.5
NEAR = 0.6
NEAR_WOMEN = 0.46
NEAR_FAIR = 0.38
FAIR_FOLK = {"glorfindel", "elf_1", "elf_2", "elf_3", "elrond", "legolas", "boromir", "frodo"}
FACE_AXES = [
    ("head/head-fat-decr", "head/head-fat-incr"),
    ("head/head-scale-horiz-decr", "head/head-scale-horiz-incr"),
    ("head/head-scale-vert-decr", "head/head-scale-vert-incr"),
    ("head/head-scale-depth-decr", "head/head-scale-depth-incr"),
    ("head/head-back-scale-depth-decr", "head/head-back-scale-depth-incr"),
    ("forehead/forehead-scale-vert-decr", "forehead/forehead-scale-vert-incr"),
    ("forehead/forehead-trans-backward", "forehead/forehead-trans-forward"),
    ("forehead/forehead-temple-decr", "forehead/forehead-temple-incr"),
    ("forehead/forehead-nubian-decr", "forehead/forehead-nubian-incr"),
    ("eyebrows/eyebrows-angle-down", "eyebrows/eyebrows-angle-up"),
    ("eyebrows/eyebrows-trans-down", "eyebrows/eyebrows-trans-up"),
    ("eyebrows/eyebrows-trans-backward", "eyebrows/eyebrows-trans-forward"),
    ("eyes/{s}-eye-scale-decr", "eyes/{s}-eye-scale-incr"),
    ("eyes/{s}-eye-trans-in", "eyes/{s}-eye-trans-out"),
    ("eyes/{s}-eye-trans-down", "eyes/{s}-eye-trans-up"),
    ("eyes/{s}-eye-height2-decr", "eyes/{s}-eye-height2-incr"),
    ("eyes/{s}-eye-corner1-down", "eyes/{s}-eye-corner1-up"),
    ("eyes/{s}-eye-corner2-down", "eyes/{s}-eye-corner2-up"),
    ("eyes/{s}-eye-bag-decr", "eyes/{s}-eye-bag-incr"),
    ("eyes/{s}-eye-eyefold-down", "eyes/{s}-eye-eyefold-up"),
    ("eyes/{s}-eye-push1-in", "eyes/{s}-eye-push1-out"),
    ("nose/nose-scale-horiz-decr", "nose/nose-scale-horiz-incr"),
    ("nose/nose-scale-vert-decr", "nose/nose-scale-vert-incr"),
    ("nose/nose-scale-depth-decr", "nose/nose-scale-depth-incr"),
    ("nose/nose-hump-decr", "nose/nose-hump-incr"),
    ("nose/nose-point-width-decr", "nose/nose-point-width-incr"),
    ("nose/nose-point-down", "nose/nose-point-up"),
    ("nose/nose-nostrils-width-decr", "nose/nose-nostrils-width-incr"),
    ("nose/nose-flaring-decr", "nose/nose-flaring-incr"),
    ("nose/nose-curve-concave", "nose/nose-curve-convex"),
    ("nose/nose-greek-decr", "nose/nose-greek-incr"),
    ("nose/nose-volume-decr", "nose/nose-volume-incr"),
    ("nose/nose-trans-down", "nose/nose-trans-up"),
    ("mouth/mouth-scale-horiz-decr", "mouth/mouth-scale-horiz-incr"),
    ("mouth/mouth-scale-vert-decr", "mouth/mouth-scale-vert-incr"),
    ("mouth/mouth-lowerlip-volume-decr", "mouth/mouth-lowerlip-volume-incr"),
    ("mouth/mouth-upperlip-volume-decr", "mouth/mouth-upperlip-volume-incr"),
    ("mouth/mouth-angles-down", "mouth/mouth-angles-up"),
    ("mouth/mouth-trans-backward", "mouth/mouth-trans-forward"),
    ("mouth/mouth-cupidsbow-decr", "mouth/mouth-cupidsbow-incr"),
    ("mouth/mouth-philtrum-volume-decr", "mouth/mouth-philtrum-volume-incr"),
    ("chin/chin-width-decr", "chin/chin-width-incr"),
    ("chin/chin-height-decr", "chin/chin-height-incr"),
    ("chin/chin-prominent-decr", "chin/chin-prominent-incr"),
    ("chin/chin-prognathism-decr", "chin/chin-prognathism-incr"),
    ("chin/chin-bones-decr", "chin/chin-bones-incr"),
    ("chin/chin-cleft-decr", "chin/chin-cleft-incr"),
    ("cheek/{s}-cheek-bones-decr", "cheek/{s}-cheek-bones-incr"),
    ("cheek/{s}-cheek-volume-decr", "cheek/{s}-cheek-volume-incr"),
    ("cheek/{s}-cheek-inner-decr", "cheek/{s}-cheek-inner-incr"),
    ("cheek/{s}-cheek-trans-down", "cheek/{s}-cheek-trans-up"),
    ("ears/{s}-ear-scale-decr", "ears/{s}-ear-scale-incr"),
    ("ears/{s}-ear-wing-decr", "ears/{s}-ear-wing-incr"),
    ("ears/{s}-ear-lobe-decr", "ears/{s}-ear-lobe-incr"),
    ("ears/{s}-ear-trans-down", "ears/{s}-ear-trans-up"),
    ("ears/{s}-ear-rot-backward", "ears/{s}-ear-rot-forward"),
    ("neck/neck-scale-horiz-decr", "neck/neck-scale-horiz-incr"),
    ("neck/measure-neck-height-decr", "neck/measure-neck-height-incr"),
]
HEAD_SHAPES = ["oval", "round", "square", "rectangular", "triangular", "invertedtriangular", "diamond"]
BODY_AXES = [
    ("torso/measure-shoulder-dist-decr", "torso/measure-shoulder-dist-incr"),
    ("torso/torso-vshape-decr", "torso/torso-vshape-incr"),
    ("torso/torso-scale-depth-decr", "torso/torso-scale-depth-incr"),
    ("hip/hip-scale-horiz-decr", "hip/hip-scale-horiz-incr"),
    ("stomach/stomach-pregnant-decr", "stomach/stomach-pregnant-incr"),
    ("legs/measure-upperleg-height-decr", "legs/measure-upperleg-height-incr"),
    ("arms/measure-upperarm-length-decr", "arms/measure-upperarm-length-incr"),
]

def face(r, set_=None, sigma=SIGMA, near=NEAR):
    """A face of its own: {target path: weight}. `set_` fixes axes by the name of either end
    (e.g. {"nose-hump-incr": 0.8}) and the head shape ("head": "round"), for people the books
    describe."""
    set_ = dict(set_ or {})
    out = {}
    def put(neg, pos, v, k):
        if abs(v) < 0.04:
            return
        path = pos if v > 0 else neg
        for side in (["l", "r"] if "{s}" in path else [None]):
            p = path.format(s=side) if side else path
            out[p + ".target.gz"] = round(k * min(1.0, abs(v) * (1.0 + (r.uniform(-0.08, 0.08) if side else 0.0))), 3)
    for neg, pos in FACE_AXES + BODY_AXES:
        v = max(-1.0, min(1.0, r.gauss(0.0, sigma * (0.6 if (neg, pos) in BODY_AXES else 1.0))))
        k = 1.0 if (neg, pos) in BODY_AXES or neg.startswith("neck/") else near
        for end, sign in ((pos, 1.0), (neg, -1.0)):
            key = end.split("/")[1].replace("{s}-", "")
            if key in set_:
                v = sign * set_.pop(key)
                k = 1.0
        put(neg, pos, v, k)
    shape = set_.pop("head", r.choice(HEAD_SHAPES))
    out["head/head-%s.target.gz" % shape] = round(r.uniform(0.45, 0.9), 3)
    assert not set_, "unknown face settings %s" % set_
    return out

# Complexions: an overall tint over the MakeHuman skin, and how the face colours.
COMPLEXIONS = {
    "fair":      dict(tint=(1.04, 1.02, 1.01), ruddy=0.6),
    "pale":      dict(tint=(1.06, 1.04, 1.05), ruddy=0.2),
    "ruddy":     dict(tint=(1.02, 0.96, 0.94), ruddy=1.6),
    "weathered": dict(tint=(0.9, 0.82, 0.74), ruddy=0.9),
    "tanned":    dict(tint=(0.86, 0.76, 0.66), ruddy=0.5),
    "olive":     dict(tint=(0.88, 0.82, 0.7), ruddy=0.3),
    "sallow":    dict(tint=(0.94, 0.9, 0.74), ruddy=0.0),
    "swarthy":   dict(tint=(0.72, 0.62, 0.52), ruddy=0.3),
    "freckled":  dict(tint=(1.04, 1.0, 0.98), ruddy=0.8, freckles=0.8),
}

def dress(spec, entry, role, name, **over):
    """Layers and gear by trade: a shirt under every tunic, a woven hem band, and by chance or by
    role an apron, a cloak (hood down or up), a pouch and a knife at the belt. Its own random
    numbers, so adding gear never changes anyone's body, face or colours."""
    g = random.Random("gear-" + name)
    c, t = spec["clothes"], entry["tints"]
    tunic = t["tunic"]
    t["shirt"] = DYES["undyed"]
    # The hem band: a darker shade of the tunic, or now and then a contrasting dye.
    t["trim"] = tuple(x * 0.62 for x in tunic) if g.random() < 0.6 else DYES[g.choice(["russet", "woad", "darkgreen", "brown", "madder"])]
    chance = {"man": (0.2, 0.25, 0.6, 0.35), "woman": (0.55, 0.15, 0.2, 0.0), "hobbit": (0.15, 0.0, 0.5, 0.15),
              "brigand": (0.0, 1.0, 0.5, 1.0), "story": (0.0, 0.0, 0.0, 0.0)}[role]
    if g.random() < chance[0]:
        c["apron"] = g.choice(["rough_linen", "rough_linen", "brown_leather"])
        t["apron"] = DYES["undyed"] if c["apron"] == "rough_linen" else (0.75, 0.62, 0.5)
    if g.random() < chance[1]:
        c["cloak"] = g.choice(["wool_boucle", "poly_wool_herringbone"])
        c["hood"] = "up" if role == "brigand" and g.random() < 0.5 else "down"
        dye = g.choice(["brown", "grey", "darkgreen", "russet"])
        t["cloak"] = tuple(x * (0.6 if role == "brigand" else 0.85) for x in DYES[dye])
    if g.random() < chance[2]:
        c["pouch"] = True
        t["pouch"] = (0.8, 0.7, 0.58)
    if g.random() < chance[3]:
        c["knife"] = True
        t["pouch"] = t.get("pouch", (0.8, 0.7, 0.58))
    for k, v in over.items():   # what the books say this person wears
        if k.startswith("tint_"):
            t[k[5:]] = v
        else:
            c[k] = v

def person(name, gender, age, kind):
    old = age > 0.8
    mid = 0.62 < age <= 0.8
    stage = "old" if old else "middleage" if mid else "young"
    skin = f"{stage}_caucasian_{'male' if gender > 0.5 else 'female'}"
    male = gender > 0.5
    hobbit = kind == "hobbit"
    if hobbit:
        hair = rng.choice(["afro01", "afro01", "short04", "short03"] if male else ["afro01", "bob02", "braid01", "ponytail01"])
    else:
        hair = rng.choice(["short01", "short02", "short03", "short04", "long01", "afro01"] if male else ["long01", "bob01", "braid01", "ponytail01", "bob02"])
    if old:
        hair_tint = rng.choice(["grey", "white", "saltpepper", "darkgrey"])
    elif mid:
        hair_tint = rng.choice(["saltpepper", "brown", "darkbrown", "mousy", "auburn", "sandy", "black"])
    else:
        hair_tint = rng.choice(["brown", "darkbrown", "chestnut", "goldbrown", "sandy", "auburn"] if hobbit else
                               ["brown", "darkbrown", "chestnut", "fair", "black", "auburn", "ginger", "sandy", "flaxen", "mousy"])
    spec = {
        "gender": gender, "age": age,
        "muscle": rng.uniform(0.4, 0.55) if hobbit else rng.uniform(0.45, 0.75),
        "weight": rng.uniform(0.65, 0.9) if hobbit else rng.uniform(0.4, 0.8),
        "height": 0.0 if hobbit else rng.uniform(0.3, 0.6),
        "proportions": rng.uniform(0.3, 0.6),
        "caucasian": 1.0, "african": 0.0, "asian": 0.0,
        "skin": skin, "hair": hair, "eyebrows": "eyebrow%03d" % rng.randint(1, 12),
        "targets": face(random.Random("face-" + name), near=NEAR if male else NEAR_WOMEN),
        "complexion": dict(COMPLEXIONS[rng.choice(["fair", "ruddy", "weathered", "freckled", "tanned", "pale", "olive", "ruddy", "weathered"]
                                                  if not hobbit else ["fair", "ruddy", "freckled", "ruddy", "tanned"])]),
        "hair_len": round(rng.uniform(0.7, 1.0) if hair in ("long01", "bob01", "bob02", "ponytail01", "braid01") else rng.uniform(0.7, 1.5), 2),
        "seed": rng.randint(1, 9999),
        "eye_color": rng.choice(EYES),
        "texture_size": 1024,
        "clothes": {
            "tunic": rng.choice(["rough_linen", "wool_boucle", "poly_wool_herringbone"]),
            "breeches": rng.choice(["poly_wool_herringbone", "wool_boucle"]),
            "boots": "none" if hobbit else "brown_leather",
            "belt": "fabric_leather_02",
            "hem": ("knee" if hobbit else rng.choice(["thigh", "knee"])) if male else "ankle",
        },
    }
    if male and not hobbit:   # Men of Bree: a beard, a moustache, stubble or a clean chin
        facial = rng.choice(["full", "short", "short", "moustache", "stubble", "stubble", "clean"])
        if facial in ("full", "short"):
            spec["beard"] = round(rng.uniform(0.08, 0.2) if facial == "full" else rng.uniform(0.0, 0.04), 3)
        elif facial == "moustache":
            spec["moustache"] = True
            spec["moustache_droop"] = round(rng.uniform(0.01, 0.05), 3)
        if facial != "clean":
            spec["complexion"]["stubble"] = round(rng.uniform(0.35, 0.8), 2)
        if old or (mid and rng.random() < 0.35):
            spec["bald"] = rng.choice(["crown", "receding"]) if rng.random() < 0.6 else None
            if not spec["bald"]:
                del spec["bald"]
    if hobbit:   # hobbits' ears are a little pointed (as the books say), and they have no beards
        spec["targets"]["ears/l-ear-shape-pointed.target.gz"] = 0.5
        spec["targets"]["ears/r-ear-shape-pointed.target.gz"] = 0.5
    if hobbit:
        tunic = rng.choice(["yellow", "green", "madder", "ochre", "woad"])
    else:
        tunic = rng.choice(["undyed", "russet", "ochre", "green", "woad", "brown", "grey", "madder", "darkgreen"])
    breeches = rng.choice(["brown", "grey", "undyed", "darkgreen", "brown"])
    if not male and not hobbit:   # under a long dress: a shift of the same cloth
        breeches = tunic
        spec["clothes"]["breeches"] = spec["clothes"]["tunic"]
    entry = {
        "name": name, "kind": kind, "female": not male, "model": f"res://assets/people/{name}.glb",
        "scale": 0.78 if hobbit else 1.0,   # MakeHuman's shortest adult is about 1.3 m; hobbits end up near 1.05 m
        "tints": {"tunic": DYES[tunic], "breeches": DYES[breeches], "boots": (0.9, 0.85, 0.8),
                  "belt": (0.75, 0.68, 0.6), "hair": HAIR[hair_tint], "beard": tuple(c * 0.85 for c in HAIR[hair_tint])},
    }
    return spec, entry

people = []
plan = [("man", 1.0)] * 4 + [("woman", 0.0)] * 4 + [("hobbit", 1.0)] * 2 + [("hobbit", 0.0)] * 2
for i, (kind, g) in enumerate(plan):
    age = rng.choice([0.52, 0.58, 0.66, 0.72, 0.78, 0.86, 0.92])
    gender = g if kind != "woman" else 0.0
    spec, entry = person("townsfolk_%02d" % i, gender, age, "hobbit" if kind == "hobbit" else "man")
    dress(spec, entry, kind, entry["name"])
    with open(os.path.join(SPECS, entry["name"] + ".json"), "w") as f:
        json.dump(spec, f, indent=1)
    people.append(entry)
with open(os.path.join(ROOT, "assets", "people", "townsfolk.json"), "w") as f:
    json.dump(people, f, indent=1)
print("wrote", len(people), "townsfolk specs")

# Brigands who lie in wait by the Road: hard, weathered Men in drab, dirty clothes.
brigands = []
for i in range(4):
    age = rng.choice([0.55, 0.62, 0.7, 0.76])
    spec, entry = person("brigand_%02d" % i, 1.0, age, "man")
    spec["muscle"] = rng.uniform(0.6, 0.85)
    spec["clothes"]["hem"] = "thigh"
    spec["clothes"]["tunic"] = rng.choice(["wool_boucle", "poly_wool_herringbone", "rough_linen"])
    entry["kind"] = "brigand"
    entry["tints"]["tunic"] = DYES[rng.choice(["brown", "grey", "darkgreen"])]
    entry["tints"]["tunic"] = tuple(c * 0.7 for c in entry["tints"]["tunic"])
    entry["tints"]["breeches"] = tuple(c * 0.7 for c in DYES[rng.choice(["brown", "grey"])])
    dress(spec, entry, "brigand", entry["name"])
    with open(os.path.join(SPECS, entry["name"] + ".json"), "w") as f:
        json.dump(spec, f, indent=1)
    brigands.append(entry)
with open(os.path.join(ROOT, "assets", "people", "brigands.json"), "w") as f:
    json.dump(brigands, f, indent=1)
print("wrote", len(brigands), "brigand specs")

# The people of the story (chapter 1), each made to the books' and the old game's description.
# Written after the others so their random picks do not change anyone else.
STORY = {
    # The landlord of the Pony: short, fat, bald and red-faced, in an apron.
    "barliman": dict(gender=1.0, age=0.9, kind="man", muscle=0.4, weight=1.0, height=0.25, hair="short02", hair_tint="grey",
                     tunic="undyed", breeches="brown", hem="knee",
                     # a landlord's belly and a broad waist, beyond what the weight slider gives
                     targets={"stomach/stomach-pregnant-incr.target.gz": 0.4,
                              "torso/measure-waist-circ-incr.target.gz": 0.8,
                              "torso/torso-scale-horiz-incr.target.gz": 0.25,
                              "neck/neck-scale-horiz-incr.target.gz": 0.4},
                    gear=dict(apron="rough_linen", tint_apron=(0.9, 0.88, 0.82), pouch=True)),
    # Wat Thistlewool, a carter from Archet, a bandage round his head.
    "wat": dict(gender=1.0, age=0.62, kind="man", muscle=0.65, weight=0.65, height=0.45, hair="short04", hair_tint="chestnut",
                tunic="russet", breeches="brown", hem="thigh",
               gear=dict(pouch=True, knife=True)),
    # Ulbert: a big, scarred southerner who leads the ruffians in the Chetwood.
    "ulbert": dict(gender=1.0, age=0.66, kind="man", muscle=0.9, weight=0.7, height=0.62, hair="short01", hair_tint="black",
                   tunic="brown", breeches="grey", hem="thigh", dark=True,
                  gear=dict(knife=True, pouch=True, cloak="wool_boucle", hood="down", tint_cloak=(0.3, 0.26, 0.22))),
    # Nob, the Pony's hobbit servant: quick, curly-haired, always running about.
    "nob": dict(gender=1.0, age=0.52, kind="hobbit", muscle=0.45, weight=0.7, height=0.0, hair="afro01", hair_tint="brown",
                tunic="yellow", breeches="brown", hem="knee",
               gear=dict(apron="rough_linen", tint_apron=(0.88, 0.85, 0.78))),
    # Strider: a tall, lean, weathered Ranger in stained dark green and brown, dark shaggy hair.
    "strider": dict(gender=1.0, age=0.8, kind="man", muscle=0.75, weight=0.45, height=0.58, hair="short04", hair_tint="darkbrown",
                    tunic="darkgreen", breeches="brown", hem="knee", dark=True,
                   gear=dict(cloak="wool_boucle", hood="up", cloak_len="ankle", tint_cloak=(0.3, 0.33, 0.25), knife=True, pouch=True)),
    # Bill Ferny: a swarthy, sneering Man of Bree with a house by the South-gate.
    "ferny": dict(gender=1.0, age=0.66, kind="man", muscle=0.55, weight=0.6, height=0.4, hair="short02", hair_tint="black",
                  tunic="brown", breeches="grey", hem="thigh", dark=True,
                 gear=dict(knife=True)),
    # The squint-eyed southerner: sallow, slant-eyed, in a grey travel coat.
    "southerner": dict(gender=1.0, age=0.6, kind="man", muscle=0.5, weight=0.45, height=0.45, hair="short01", hair_tint="black",
                       tunic="grey", breeches="grey", hem="knee", dark=True,
                      gear=dict(cloak="poly_wool_herringbone", hood="down", tint_cloak=(0.45, 0.45, 0.42), pouch=True)),
    # Brannock, who buys and sells ponies: broad, weathered, straw in his hair.
    "brannock": dict(gender=1.0, age=0.72, kind="man", muscle=0.7, weight=0.75, height=0.35, hair="short02", hair_tint="chestnut",
                     tunic="ochre", breeches="brown", hem="thigh",
                    gear=dict(pouch=True, knife=True)),
    # Nat Rushlight: a lanky young hunter of Bree with a bow, eager and nervous.
    "nat": dict(gender=1.0, age=0.5, kind="man", muscle=0.5, weight=0.35, height=0.52, hair="short03", hair_tint="brown",
                tunic="green", breeches="brown", hem="thigh",
               gear=dict(cloak="wool_boucle", hood="down", tint_cloak=(0.36, 0.42, 0.28), pouch=True, knife=True)),
    # Harry Goatleaf, the gatekeeper at the West-gate: middle-aged, wary, in a drab coat.
    "harry": dict(gender=1.0, age=0.74, kind="man", muscle=0.5, weight=0.6, height=0.32, hair="short01", hair_tint="brown",
                  tunic="grey", breeches="brown", hem="knee",
                 gear=dict(cloak="poly_wool_herringbone", hood="down", tint_cloak=(0.46, 0.44, 0.38))),
    # Bob, the ostler of the Pony: a stable hand in a leather-brown apron.
    "ostler": dict(gender=1.0, age=0.6, kind="man", muscle=0.65, weight=0.55, height=0.4, hair="short04", hair_tint="darkbrown",
                   tunic="brown", breeches="grey", hem="thigh",
                  gear=dict(apron="brown_leather", tint_apron=(0.72, 0.58, 0.46))),
    # Four hobbits out of the Shire, travel-stained: the one who calls himself Mr Underhill, his
    # gardener, and two young cousins.
    "frodo": dict(gender=1.0, age=0.56, kind="hobbit", muscle=0.42, weight=0.62, height=0.0, hair="afro01", hair_tint="darkbrown",
                  tunic="woad", breeches="brown", hem="knee",
                 gear=dict(cloak="wool_boucle", hood="down", tint_cloak=(0.4, 0.42, 0.34), pouch=True)),
    "sam": dict(gender=1.0, age=0.54, kind="hobbit", muscle=0.55, weight=0.8, height=0.0, hair="short04", hair_tint="brown",
                tunic="ochre", breeches="brown", hem="knee",
               gear=dict(cloak="wool_boucle", hood="down", tint_cloak=(0.44, 0.38, 0.3), pouch=True)),
    "merry": dict(gender=1.0, age=0.52, kind="hobbit", muscle=0.48, weight=0.7, height=0.0, hair="afro01", hair_tint="chestnut",
                  tunic="green", breeches="brown", hem="knee",
                 gear=dict(cloak="wool_boucle", hood="down", tint_cloak=(0.36, 0.4, 0.32))),
    "pippin": dict(gender=1.0, age=0.5, kind="hobbit", muscle=0.42, weight=0.68, height=0.0, hair="short03", hair_tint="brown",
                   tunic="madder", breeches="brown", hem="knee",
                  gear=dict(cloak="wool_boucle", hood="down", tint_cloak=(0.42, 0.36, 0.3))),
    # Chapter 2. The grey wanderer: an old man, tall and a little bent, in a long grey cloak and a
    # tall pointed blue hat, with a long white beard and bushy brows (as the books tell it).
    "gandalf": dict(gender=1.0, age=1.0, kind="man", muscle=0.45, weight=0.4, height=0.72, hair="long01", hair_tint="grey",
                    tunic="grey", breeches="grey", hem="ankle", beard=0.3, hat=True, hat_dye=(0.38, 0.44, 0.58),
                   gear=dict(cloak="wool_boucle", hood="down", cloak_len="ankle", tint_cloak=(0.55, 0.55, 0.53))),
    # Not in the books: Cobb Fenn, an old fowler of Bree-land who lives at the Midgewater's edge and
    # keeps lamps on posts along an old plank way through the marsh, for anyone lost in it.
    "fenn": dict(gender=1.0, age=0.92, kind="man", muscle=0.5, weight=0.35, height=0.4, hair="short01", hair_tint="grey",
                 tunic="brown", breeches="brown", hem="knee",
                 gear=dict(cloak="wool_boucle", hood="down", tint_cloak=(0.42, 0.4, 0.31), pouch=True, knife=True)),
    # A Black Rider on foot, as they came up Weathertop: tall, in black, hooded to the ground. The
    # game shows no face under the hood (world/wraith.gd).
    "wraith": dict(gender=1.0, age=0.7, kind="man", muscle=0.5, weight=0.4, height=0.66, hair="short01", hair_tint="black",
                   tunic="brown", breeches="grey", hem="ankle",
                   gear=dict(cloak="wool_boucle", hood="up", cloak_len="ankle", tint_cloak=(0.03, 0.03, 0.035),
                             tint_tunic=(0.04, 0.04, 0.045), tint_breeches=(0.04, 0.04, 0.045), tint_trim=(0.03, 0.03, 0.03),
                             tint_shirt=(0.05, 0.05, 0.05), tint_belt=(0.05, 0.05, 0.05), tint_boots=(0.05, 0.05, 0.05))),
    # The rider of the Elves who comes to the Last Bridge on 11 October: tall and straight, his hair
    # of shining gold, his face fair and young; all in white and pale grey on a white horse.
    "glorfindel": dict(gender=1.0, age=0.5, kind="man", muscle=0.65, weight=0.35, height=0.62, hair="long01", hair_tint="gold",
                       tunic="white", breeches="grey", hem="knee",
                       gear=dict(cloak="wool_boucle", hood="down", cloak_len="knee", tint_cloak=(0.86, 0.87, 0.86),
                                 tint_trim=(0.85, 0.75, 0.45), tint_belt=(0.75, 0.68, 0.5), tint_boots=(0.62, 0.6, 0.56))),
    # A troll of the Trollshaws, for the three turned to stone in their clearing (the game sets them
    # three times a man's size and all of stone): huge-limbed, heavy-bellied, coarse-faced, in rags.
    "troll": dict(gender=1.0, age=0.75, kind="man", muscle=1.0, weight=1.0, height=0.5, hair="short02", hair_tint="darkgrey",
                  tunic="brown", breeches="brown", hem="thigh",
                  gear=dict(tint_belt=(0.3, 0.25, 0.2))),
    # Elves of the house of Elrond (our own people, unnamed): tall, fair of face, long-haired,
    # in grey, white and soft green.
    "elf_1": dict(gender=1.0, age=0.5, kind="man", muscle=0.55, weight=0.35, height=0.6, hair="long01", hair_tint="black",
                  tunic="grey", breeches="grey", hem="knee",
                  gear=dict(tint_trim=(0.75, 0.75, 0.78), tint_belt=(0.55, 0.55, 0.58), tint_boots=(0.5, 0.48, 0.45))),
    "elf_2": dict(gender=0.0, age=0.5, kind="woman", muscle=0.4, weight=0.3, height=0.6, hair="long01", hair_tint="darkbrown",
                  tunic="white", breeches="white", hem="ankle",
                  gear=dict(tint_trim=(0.7, 0.78, 0.68))),
    "elf_3": dict(gender=1.0, age=0.5, kind="man", muscle=0.6, weight=0.35, height=0.62, hair="long01", hair_tint="flaxen",
                  tunic="green", breeches="grey", hem="knee",
                  gear=dict(cloak="wool_boucle", hood="down", cloak_len="knee", tint_cloak=(0.55, 0.6, 0.52))),
    # The days at Rivendell before the Council (our own words for what the books tell).
    # Bilbo: a little old hobbit now, thin and lined, his hair gone white.
    "bilbo": dict(gender=1.0, age=1.0, kind="hobbit", muscle=0.3, weight=0.45, height=0.0, hair="short03", hair_tint="white",
                  tunic="madder", breeches="brown", hem="knee",
                  gear=dict(pouch=True, tint_trim=(0.8, 0.7, 0.45))),
    # Elrond: tall, his face ageless, neither old nor young, dark hair, grey eyes, in grey robes.
    "elrond": dict(gender=1.0, age=0.6, kind="man", muscle=0.55, weight=0.4, height=0.66, hair="long01", hair_tint="black",
                   tunic="grey", breeches="grey", hem="ankle",
                   gear=dict(cloak="wool_boucle", hood="down", cloak_len="ankle", tint_cloak=(0.5, 0.52, 0.56),
                             tint_trim=(0.82, 0.82, 0.86), tint_belt=(0.75, 0.75, 0.78))),
    # Boromir: a tall Man from the South, fair and noble of face, dark-haired and grey-eyed,
    # proud and stern, richly dressed, a great horn at his side.
    "boromir": dict(gender=1.0, age=0.66, kind="man", muscle=0.85, weight=0.55, height=0.62, hair="short04", hair_tint="darkbrown",
                    tunic="madder", breeches="grey", hem="knee",
                    gear=dict(cloak="wool_boucle", hood="down", cloak_len="knee", tint_cloak=(0.22, 0.24, 0.28),
                              tint_trim=(0.82, 0.8, 0.78), tint_belt=(0.5, 0.36, 0.24), knife=True)),
    # Gloin: an old Dwarf, short and broad, his long forked beard white as his white garments,
    # a belt of silver.
    "gloin": dict(gender=1.0, age=0.95, kind="man", muscle=0.9, weight=0.85, height=0.0, hair="short02", hair_tint="white",
                  tunic="white", breeches="grey", hem="knee", beard=0.32,
                  gear=dict(tunic="poly_wool_herringbone", tint_belt=(0.78, 0.78, 0.8), tint_trim=(0.8, 0.8, 0.82), tint_boots=(0.4, 0.32, 0.26))),
    # Gimli, his son: a younger Dwarf, short, broad and strong, dark-bearded.
    "gimli": dict(gender=1.0, age=0.7, kind="man", muscle=1.0, weight=0.8, height=0.0, hair="short04", hair_tint="darkbrown",
                  tunic="brown", breeches="grey", hem="knee",
                  gear=dict(cloak="wool_boucle", hood="down", cloak_len="knee", tint_cloak=(0.38, 0.3, 0.24), tint_belt=(0.55, 0.45, 0.3))),
    # Legolas: an Elf of the North, from the woods, in green and brown.
    "legolas": dict(gender=1.0, age=0.5, kind="man", muscle=0.6, weight=0.3, height=0.6, hair="long01", hair_tint="darkbrown",
                    tunic="green", breeches="brown", hem="knee",
                    gear=dict(cloak="wool_boucle", hood="down", cloak_len="knee", tint_cloak=(0.42, 0.36, 0.26),
                              tint_boots=(0.4, 0.32, 0.24))),
    # Farmer Maggot of Bamfurlong in the Marish: a broad, thick-set hobbit with a round red face,
    # in a farmer's working clothes.
    "maggot": dict(gender=1.0, age=0.82, kind="hobbit", muscle=0.6, weight=0.95, height=0.0, hair="short02", hair_tint="saltpepper",
                   tunic="brown", breeches="undyed", hem="knee",
                   gear=dict(apron="brown_leather", tint_apron=(0.6, 0.48, 0.36), pouch=True)),
    # The landlord of the Green Dragon at Bywater (our own, unnamed in the books): stout, balding,
    # in a green apron.
    "dragon_landlord": dict(gender=1.0, age=0.74, kind="hobbit", muscle=0.45, weight=1.0, height=0.0, hair="short01", hair_tint="sandy",
                            tunic="ochre", breeches="brown", hem="knee",
                            gear=dict(apron="rough_linen", tint_apron=(0.36, 0.5, 0.3))),
    # A young Took on the step of the Great Smials (our own): lean and quick, auburn-haired, a
    # bright waistcoat-yellow tunic and a dark green cloak.
    "took": dict(gender=1.0, age=0.5, kind="hobbit", muscle=0.55, weight=0.6, height=0.0, hair="short03", hair_tint="auburn",
                 tunic="yellow", breeches="darkgreen", hem="knee",
                 gear=dict(cloak="wool_boucle", hood="down", cloak_len="knee", tint_cloak=(0.25, 0.36, 0.24), knife=True)),
}
# How each story person looks, from the books where the books say (Marcus, 20 Dec 2026: canon
# people should look as they are described), in our own words; the rest are our own people.
# face: settings of the face axes (see face()); complexion: a COMPLEXIONS name or its own dict.
LOOKS = {
    # Short and fat, with a bald head and a red face.
    "barliman": dict(face={"head": "round", "head-fat-incr": 0.9, "cheek-volume-incr": 0.8, "chin-width-incr": 0.6,
                           "neck-scale-horiz-incr": 0.7, "nose-volume-incr": 0.5, "nose-point-width-incr": 0.5,
                           "eye-scale-decr": 0.2, "mouth-scale-horiz-incr": 0.3, "measure-neck-height-decr": 0.6},
                     complexion=dict(tint=(1.03, 0.93, 0.9), ruddy=2.2), bald="crown", hair_tint="grey", facial="clean",
                     more={"neck/neck-double-incr.target.gz": 0.8}),
    # Tall and lean; shaggy dark hair flecked with grey; a pale, stern, weather-worn face; keen grey eyes.
    "strider": dict(face={"head": "rectangular", "head-fat-decr": 0.6, "cheek-bones-incr": 0.7, "cheek-volume-decr": 0.6,
                          "chin-prominent-incr": 0.5, "chin-height-incr": 0.3, "nose-scale-vert-incr": 0.5, "nose-hump-incr": 0.35,
                          "eyebrows-trans-down": 0.45, "eyebrows-angle-down": 0.3, "eye-height2-decr": 0.35, "eye-push1-in": 0.4,
                          "mouth-angles-down": 0.25, "mouth-upperlip-volume-decr": 0.3},
                    complexion=dict(tint=(1.0, 0.95, 0.9), ruddy=0.25, stubble=0.3), hair="long01", hair_len=0.75,
                    hair_tint="grizzled", eye_color="grey", facial="clean"),
    # Old and tall, a long white beard, bushy brows standing out, deep-set eyes, a long nose.
    "gandalf": dict(face={"head": "oval", "head-fat-decr": 0.5, "nose-scale-vert-incr": 0.6, "nose-point-down": 0.4,
                          "nose-hump-incr": 0.4, "eye-push1-in": 0.6, "eyebrows-trans-forward": 0.6, "eyebrows-angle-down": 0.25,
                          "cheek-volume-decr": 0.5, "eye-bag-incr": 0.6},
                    complexion="weathered", hair_tint="white", eye_color="grey", eyebrows="eyebrow010", facial="full", beard=0.3),
    # Taller than some hobbits and fairer than most, with a cleft chin and a bright eye.
    "frodo": dict(face={"head": "oval", "chin-cleft-incr": 0.9, "eye-scale-incr": 0.4, "eye-height2-incr": 0.3,
                        "head-fat-decr": 0.2, "nose-scale-horiz-decr": 0.3, "cheek-bones-incr": 0.3},
                  complexion="fair", hair_tint="darkbrown", eye_color="bluegreen", scale=0.8),
    # Stout, brown curly hair, a broad round face browned by the garden.
    "sam": dict(face={"head": "round", "head-fat-incr": 0.6, "cheek-volume-incr": 0.6, "nose-volume-incr": 0.5,
                      "nose-point-width-incr": 0.5, "mouth-scale-horiz-incr": 0.4, "eye-scale-decr": 0.2, "chin-width-incr": 0.4},
                complexion="tanned", hair="afro01", hair_tint="brown", eye_color="brownlight"),
    "merry": dict(face={"head": "square", "chin-width-incr": 0.5, "nose-hump-incr": 0.3, "eyebrows-trans-down": 0.2,
                        "mouth-angles-up": 0.4, "cheek-bones-incr": 0.4},
                  complexion="ruddy", hair_tint="goldbrown", eye_color="green"),
    # The youngest: slighter, a boyish face.
    "pippin": dict(face={"head": "invertedtriangular", "head-fat-decr": 0.3, "eye-scale-incr": 0.5, "nose-scale-vert-decr": 0.4,
                         "nose-point-up": 0.5, "chin-height-decr": 0.4, "mouth-angles-up": 0.5, "eyebrows-trans-up": 0.3},
                   complexion="freckled", hair="afro01", hair_tint="sandy", eye_color="blue", weight=0.55),
    # Swarthy and sneering.
    "ferny": dict(face={"head": "triangular", "mouth-angles-down": 0.7, "eyebrows-angle-down": 0.5, "eye-height2-decr": 0.5,
                        "nose-hump-incr": 0.6, "nose-scale-vert-incr": 0.4, "cheek-volume-decr": 0.5, "chin-prominent-incr": 0.4,
                        "mouth-upperlip-volume-decr": 0.5},
                  complexion="swarthy", facial="stubble", hair_tint="black"),
    # Squint-eyed, sallow and ill-favoured.
    "southerner": dict(face={"head": "diamond", "eye-height2-decr": 0.9, "eye-corner1-up": 0.6, "eye-corner2-up": 0.5,
                             "eye-scale-decr": 0.4, "eye-trans-in": 0.4, "cheek-bones-incr": 0.8, "cheek-volume-decr": 0.7,
                             "chin-prominent-decr": 0.5, "nose-scale-horiz-incr": 0.5, "nose-flaring-incr": 0.6,
                             "mouth-scale-horiz-incr": 0.4, "ear-wing-incr": 0.7},
                       complexion="sallow", facial="moustache", hair_tint="black"),
    # Our own people (the old game's and ours): each made unlike the rest.
    "wat": dict(face={"head": "square", "nose-scale-horiz-incr": 0.4, "chin-width-incr": 0.5}, complexion="weathered",
                facial="full", beard=0.08),
    "ulbert": dict(face={"head": "square", "head-fat-incr": 0.3, "chin-prognathism-incr": 0.6, "nose-greek-decr": 0.6,
                         "nose-scale-horiz-incr": 0.6, "eyebrows-trans-down": 0.6, "forehead-nubian-incr": 0.5},
                   complexion="olive", facial="short", bald="receding"),
    "nob": dict(face={"head": "round", "eye-scale-incr": 0.4, "nose-point-up": 0.5, "mouth-scale-horiz-incr": 0.3},
                complexion="ruddy", hair_curl=True, hair_len=1.3, hair_tint="mousy"),
    "brannock": dict(face={"head": "rectangular", "nose-hump-incr": 0.5, "ear-wing-incr": 0.6, "chin-height-incr": 0.4},
                     complexion="weathered", facial="full", beard=0.12, hair_tint="auburn"),
    "nat": dict(face={"head": "oval", "head-fat-decr": 0.5, "ear-wing-incr": 0.5, "eye-scale-incr": 0.3, "nose-scale-vert-incr": 0.4,
                      "chin-height-incr": 0.3},
                complexion="freckled", facial="clean", hair_tint="ginger"),
    "harry": dict(face={"head": "invertedtriangular", "eyebrows-angle-up": 0.5, "eye-scale-decr": 0.3, "mouth-angles-down": 0.4,
                        "nose-point-down": 0.5, "nose-scale-vert-incr": 0.5},
                  complexion="pale", facial="moustache", hair_tint="mousy"),
    # Bob, the Pony's ostler, is a hobbit in the books.
    "ostler": dict(face={"head": "square", "nose-volume-incr": 0.5, "cheek-volume-incr": 0.4, "eyebrows-trans-down": 0.3},
                   complexion="ruddy", hair="afro01", hair_tint="chestnut", kind="hobbit"),
    # An Elf: ageless and fair, with keen bright eyes, no beard, ears a little leaf-shaped.
    "glorfindel": dict(face={"head": "oval", "head-fat-decr": 0.6, "cheek-bones-incr": 0.6, "chin-prominent-incr": 0.3,
                             "nose-scale-horiz-decr": 0.4, "eye-scale-incr": 0.3, "eyebrows-angle-up": 0.2},
                       more={"ears/l-ear-shape-pointed.target.gz": 0.3, "ears/r-ear-shape-pointed.target.gz": 0.3},
                       complexion=dict(tint=(1.04, 1.0, 0.97)), hair_len=1.0, eye_color="lightblue", facial="clean"),
    # A troll's face: a great lump of a nose, a heavy jutting brow, small deep eyes, a wide mouth,
    # big ears, a thick neck (our own drawing of what the books say: huge, coarse and ugly).
    "troll": dict(face={"head": "square", "head-fat-incr": 1.0, "nose-scale-horiz-incr": 1.0, "nose-scale-vert-incr": 0.9,
                        "nose-volume-incr": 1.0, "nose-point-width-incr": 1.0, "nose-hump-incr": 0.6, "eyebrows-trans-forward": 1.0,
                        "eyebrows-angle-down": 0.8, "eye-scale-decr": 0.9, "eye-push1-in": 1.0, "mouth-scale-horiz-incr": 1.0,
                        "mouth-lowerlip-volume-incr": 0.9, "mouth-angles-down": 0.7, "chin-width-incr": 1.0, "chin-prominent-incr": 0.8,
                        "ear-scale-incr": 1.0, "ear-wing-incr": 0.8, "neck-scale-horiz-incr": 1.0, "cheek-volume-incr": 0.6,
                        "forehead-scale-vert-decr": 0.9, "forehead-trans-forward": 0.8},
                  complexion=dict(tint=(0.72, 0.7, 0.62), ruddy=0.2), facial="clean", bald="crown", eye_color="brownlight"),
    # Elves: fair and ageless, keen-eyed, no beards, ears a little leaf-shaped.
    "elf_1": dict(face={"head": "oval", "head-fat-decr": 0.6, "cheek-bones-incr": 0.5, "nose-scale-horiz-decr": 0.4, "eyebrows-angle-up": 0.3},
                  more={"ears/l-ear-shape-pointed.target.gz": 0.3, "ears/r-ear-shape-pointed.target.gz": 0.3},
                  complexion=dict(tint=(1.02, 0.99, 0.96)), eye_color="grey", facial="clean"),
    "elf_2": dict(face={"head": "oval", "head-fat-decr": 0.5, "cheek-bones-incr": 0.4, "eye-scale-incr": 0.3, "nose-scale-horiz-decr": 0.5},
                  more={"ears/l-ear-shape-pointed.target.gz": 0.3, "ears/r-ear-shape-pointed.target.gz": 0.3},
                  complexion=dict(tint=(1.04, 1.0, 0.97)), eye_color="grey", facial="clean"),
    "elf_3": dict(face={"head": "rectangular", "head-fat-decr": 0.5, "chin-prominent-incr": 0.4, "cheek-bones-incr": 0.6},
                  more={"ears/l-ear-shape-pointed.target.gz": 0.3, "ears/r-ear-shape-pointed.target.gz": 0.3},
                  complexion=dict(tint=(1.0, 0.97, 0.93)), eye_color="lightblue", facial="clean"),
    # No face is seen under the hood; nothing grows there.
    "wraith": dict(facial="clean"),
    # A very old hobbit: a thin, lined face, deep-set eyes, white hair.
    "bilbo": dict(face={"head": "oval", "head-fat-decr": 0.5, "cheek-volume-decr": 0.7, "eye-bag-incr": 0.8, "eye-push1-in": 0.4,
                        "nose-scale-vert-incr": 0.4, "nose-point-down": 0.4, "mouth-angles-up": 0.3, "chin-prominent-incr": 0.3},
                  complexion=dict(tint=(1.0, 0.95, 0.9), ruddy=0.7), hair_tint="white", eye_color="brownlight"),
    # Ageless, neither old nor young; a calm, strong face, dark hair, grey eyes.
    "elrond": dict(face={"head": "rectangular", "head-fat-decr": 0.5, "cheek-bones-incr": 0.6, "chin-height-incr": 0.3,
                         "nose-scale-vert-incr": 0.3, "eyebrows-trans-down": 0.2, "mouth-angles-down": 0.1},
                   more={"ears/l-ear-shape-pointed.target.gz": 0.3, "ears/r-ear-shape-pointed.target.gz": 0.3},
                   complexion=dict(tint=(1.0, 0.97, 0.94)), eye_color="grey", facial="clean", hair_len=1.1, hair_tint="raven"),
    # Fair and noble of face, proud and stern; grey-eyed.
    "boromir": dict(face={"head": "square", "chin-width-incr": 0.6, "chin-prominent-incr": 0.5, "cheek-bones-incr": 0.5,
                          "nose-scale-vert-incr": 0.4, "nose-greek-incr": 0.5, "eyebrows-trans-down": 0.3, "mouth-angles-down": 0.3,
                          "neck-scale-horiz-incr": 0.5},
                    complexion=dict(tint=(1.0, 0.94, 0.88), ruddy=0.6), eye_color="grey", facial="clean"),
    # An old Dwarf: broad face, a big nose, heavy brows, a long white beard.
    "gloin": dict(face={"head": "square", "head-fat-incr": 0.4, "nose-volume-incr": 0.8, "nose-scale-horiz-incr": 0.6,
                        "nose-point-width-incr": 0.6, "eyebrows-trans-forward": 0.6, "eyebrows-angle-down": 0.3, "eye-bag-incr": 0.6,
                        "cheek-volume-incr": 0.4, "neck-scale-horiz-incr": 0.8},
                  complexion="ruddy", facial="full", beard=0.32, hair_tint="white", eye_color="brownlight", scale=0.8),
    # A younger Dwarf: broad and strong-jawed, a heavy brow, a thick dark beard.
    "gimli": dict(face={"head": "rectangular", "head-fat-incr": 0.2, "nose-volume-incr": 0.6, "nose-hump-incr": 0.5,
                        "eyebrows-trans-forward": 0.5, "eyebrows-trans-down": 0.4, "chin-width-incr": 0.6, "neck-scale-horiz-incr": 0.9},
                  complexion="weathered", facial="full", beard=0.22, eye_color="deepblue", scale=0.8),
    # An Elf of the woods: young and keen, a narrow face, bright eyes.
    "legolas": dict(face={"head": "invertedtriangular", "head-fat-decr": 0.6, "cheek-bones-incr": 0.5, "eye-scale-incr": 0.3,
                          "nose-scale-horiz-decr": 0.5, "chin-height-decr": 0.2, "mouth-angles-up": 0.2},
                    more={"ears/l-ear-shape-pointed.target.gz": 0.35, "ears/r-ear-shape-pointed.target.gz": 0.35},
                    complexion=dict(tint=(1.0, 0.96, 0.92)), eye_color="green", facial="clean"),
    # Broad and thick-set; a round red face, weathered by the fields.
    "maggot": dict(face={"head": "round", "head-fat-incr": 0.8, "cheek-volume-incr": 0.7, "chin-width-incr": 0.6,
                         "nose-volume-incr": 0.6, "nose-point-width-incr": 0.4, "eyebrows-trans-down": 0.3, "neck-scale-horiz-incr": 0.8},
                   complexion=dict(tint=(1.04, 0.92, 0.86), ruddy=1.8), eye_color="brownlight", facial="clean"),
    # Stout and jolly, a broad face going bald on top.
    "dragon_landlord": dict(face={"head": "square", "head-fat-incr": 0.7, "cheek-volume-incr": 0.8, "nose-point-width-incr": 0.6,
                                  "mouth-scale-horiz-incr": 0.5, "eyebrows-angle-up": 0.4, "chin-height-decr": 0.4},
                            complexion="ruddy", bald="receding", eye_color="blue", facial="clean"),
    # Young and lean, a narrow freckled face, quick bright eyes.
    "took": dict(face={"head": "invertedtriangular", "head-fat-decr": 0.5, "cheek-bones-incr": 0.4, "eye-scale-incr": 0.3,
                       "nose-scale-horiz-decr": 0.4, "nose-point-up": 0.4, "chin-prominent-incr": 0.3, "mouth-angles-up": 0.3},
                 complexion="freckled", eye_color="green", facial="clean"),
    "fenn": dict(face={"head": "triangular", "head-fat-decr": 0.7, "cheek-volume-decr": 0.8, "nose-scale-vert-incr": 0.6,
                       "nose-point-down": 0.6, "eye-bag-incr": 0.8, "ear-scale-incr": 0.6},
                 complexion=dict(tint=(0.9, 0.84, 0.76), ruddy=1.0, stubble=0.7), facial="stubble", hair_tint="white", hair_len=1.4),
}

story = {}
for name, p in STORY.items():
    look = LOOKS.get(name, {})
    if look.get("kind"):
        p = dict(p, kind=look["kind"], height=0.0, hem="knee")
    spec, entry = person(name, p["gender"], p["age"], p["kind"])
    spec.update({"muscle": p["muscle"], "weight": look.get("weight", p["weight"]), "height": p["height"], "hair": look.get("hair", p["hair"])})
    spec["clothes"]["hem"] = p["hem"]
    if p["kind"] == "hobbit":
        spec["clothes"]["boots"] = "none"
    spec["targets"] = face(random.Random("face-" + name), look.get("face"), near=NEAR_FAIR if name in FAIR_FOLK else NEAR)
    if p["kind"] == "hobbit":
        spec["targets"]["ears/l-ear-shape-pointed.target.gz"] = 0.5
        spec["targets"]["ears/r-ear-shape-pointed.target.gz"] = 0.5
    spec["targets"].update(p.get("targets", {}))
    spec["targets"].update(look.get("more", {}))
    c = look.get("complexion")
    if c is not None:
        keep = spec["complexion"].get("stubble")
        spec["complexion"] = dict(COMPLEXIONS[c]) if isinstance(c, str) else dict(c)
        if keep and "stubble" not in spec["complexion"] and look.get("facial") not in ("clean",):
            spec["complexion"]["stubble"] = keep
    facial = look.get("facial")
    if facial and facial != "keep":
        for k in ("beard", "moustache", "moustache_droop"):
            spec.pop(k, None)
        if facial in ("full", "short"):
            spec["beard"] = look.get("beard", 0.12 if facial == "full" else 0.02)
        elif facial == "moustache":
            spec["moustache"] = True
            spec["moustache_droop"] = 0.035
        if facial == "clean":
            spec["complexion"].pop("stubble", None)
        elif "stubble" not in spec["complexion"]:
            spec["complexion"]["stubble"] = 0.55
    if p["kind"] == "hobbit":
        for k in ("beard", "moustache", "moustache_droop"):
            spec.pop(k, None)
        spec["complexion"].pop("stubble", None)
    spec.pop("bald", None)
    if look.get("bald"):
        spec["bald"] = look["bald"]
    for k in ("eye_color", "eyebrows", "hair_len", "hair_curl"):
        if k in look:
            spec[k] = look[k]
    if "scale" in look:
        entry["scale"] = look["scale"]
    if "beard" in p:
        spec["beard"] = p["beard"]
        entry["tints"]["beard"] = (0.95, 0.94, 0.9)
    hair_tint = look.get("hair_tint", p["hair_tint"])
    if p.get("hat"):
        spec["hat"] = True
        entry["tints"]["hat"] = p.get("hat_dye", DYES["grey"])
    shade = 0.7 if p.get("dark") else 1.0
    entry["tints"]["tunic"] = tuple(c * shade for c in DYES[p["tunic"]])
    entry["tints"]["breeches"] = tuple(c * shade for c in DYES[p["breeches"]])
    entry["tints"]["hair"] = HAIR[hair_tint]
    if "beard" not in p:
        entry["tints"]["beard"] = tuple(c * 0.85 for c in HAIR[hair_tint])
    entry["kind"] = "story"
    dress(spec, entry, "story", name, **p.get("gear", {}))
    with open(os.path.join(SPECS, name + ".json"), "w") as f:
        json.dump(spec, f, indent=1)
    story[name] = entry
with open(os.path.join(ROOT, "assets", "people", "story.json"), "w") as f:
    json.dump(story, f, indent=1)
print("wrote", len(story), "story people")

# The hobbits who live in the Shire (21 Dec 2026): six, each made to differ from all the others
# (hair, colour, cut, dress), in the bright colours hobbits like. Written after the story people
# so nobody made before changes.
SHIRE_HAIR_M = ["afro01", "short04", "short03"]
SHIRE_HAIR_F = ["braid01", "ponytail01", "bob02"]
SHIRE_TINTS = ["goldbrown", "auburn", "darkbrown", "sandy", "chestnut", "grey"]
SHIRE_TUNICS = ["green", "yellow", "madder", "woad", "ochre", "darkgreen"]
shirefolk = []
rng = random.Random("shirefolk")   # their own numbers: adding story people never changes them
for i in range(6):
    male = i % 2 == 0
    age = [0.55, 0.6, 0.72, 0.52, 0.86, 0.66][i]
    spec, entry = person("shirefolk_%02d" % i, 1.0 if male else 0.0, age, "hobbit")
    spec["hair"] = (SHIRE_HAIR_M if male else SHIRE_HAIR_F)[i // 2]
    tint = SHIRE_TINTS[i]
    entry["tints"]["hair"] = HAIR[tint]
    entry["tints"]["beard"] = tuple(c * 0.85 for c in HAIR[tint])
    entry["tints"]["tunic"] = DYES[SHIRE_TUNICS[i]]
    spec["weight"] = [0.9, 0.7, 0.8, 0.65, 0.95, 0.75][i]   # some stout, some slight
    spec["clothes"]["hem"] = "knee" if male else "ankle"
    entry["kind"] = "shire"
    dress(spec, entry, "hobbit", entry["name"])
    with open(os.path.join(SPECS, entry["name"] + ".json"), "w") as f:
        json.dump(spec, f, indent=1)
    shirefolk.append(entry)
with open(os.path.join(ROOT, "assets", "people", "shirefolk.json"), "w") as f:
    json.dump(shirefolk, f, indent=1)
print("wrote", len(shirefolk), "shirefolk specs")

# No two people alike at a glance: besides the face, no two share more than four of hair style,
# hair colour, facial hair, complexion, eye colour and baldness. Where two townsfolk or brigands
# do, the later one gets other eyes and another complexion (its own random numbers, so nobody
# else changes). Story people keep the looks the books give them.
def features(spec, entry):
    c = spec.get("complexion", {})
    facial = "beard" if spec.get("beard") else "moustache" if spec.get("moustache") else "stubble" if c.get("stubble") else "clean"
    return [spec["hair"], tuple(entry["tints"]["hair"]), facial, tuple(c.get("tint", ())), spec.get("eye_color"), spec.get("bald")]

def make_distinct():
    everyone = []
    for e in list(story.values()) + people + brigands + shirefolk:
        everyone.append((e, json.load(open(os.path.join(SPECS, e["name"] + ".json")))))
    for i, (e, sp) in enumerate(everyone):
        if e["kind"] == "story":
            continue
        r = random.Random("distinct-" + e["name"])
        for _ in range(20):
            clash = [o["name"] for o, osp in everyone[:i] if sum(a == b for a, b in zip(features(sp, e), features(osp, o))) > 4]
            if not clash:
                break
            sp["eye_color"] = r.choice(EYES)
            stub = sp["complexion"].get("stubble")
            sp["complexion"] = dict(COMPLEXIONS[r.choice(list(COMPLEXIONS))])
            if stub:
                sp["complexion"]["stubble"] = stub
        with open(os.path.join(SPECS, e["name"] + ".json"), "w") as f:
            json.dump(sp, f, indent=1)

make_distinct()

# The hero: a face of their own too (a little nearer the middle than the townsfolk's), weathered
# from the road, a few days' stubble. The rest of hero.json is kept as written.
hero_path = os.path.join(SPECS, "hero.json")
hero = json.load(open(hero_path))
hero["targets"] = face(random.Random("face-hero"), {"head": "oval", "chin-prominent-incr": 0.35, "cheek-bones-incr": 0.35,
                                                    "nose-hump-incr": 0.2}, sigma=0.3, near=0.85)
hero["complexion"] = dict(COMPLEXIONS["weathered"], stubble=0.45)
with open(hero_path, "w") as f:
    json.dump(hero, f, indent=1)
print("hero face", len(hero["targets"]), "targets")
