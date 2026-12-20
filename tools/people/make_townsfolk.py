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
    "darkgreen": (0.3, 0.38, 0.26),
}
HAIR = {   # multiplied over the hair picture
    "brown": (0.75, 0.6, 0.48), "darkbrown": (0.45, 0.36, 0.3), "chestnut": (0.72, 0.5, 0.36),
    "fair": (1.15, 1.0, 0.8), "grey": (1.2, 1.2, 1.2), "black": (0.3, 0.27, 0.25),
}
EYES = ["brown", "brownlight", "grey", "green", "blue", "bluegreen"]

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
        hair = rng.choice(["afro01", "short04", "short03"] if male else ["afro01", "bob02", "braid01"])
    else:
        hair = rng.choice(["short01", "short02", "short03", "short04"] if male else ["long01", "bob01", "braid01", "ponytail01", "bob02"])
    hair_tint = "grey" if old else rng.choice(["brown", "brown", "darkbrown", "chestnut"] if hobbit else ["brown", "brown", "darkbrown", "chestnut", "fair", "black"])
    spec = {
        "gender": gender, "age": age,
        "muscle": rng.uniform(0.4, 0.55) if hobbit else rng.uniform(0.45, 0.75),
        "weight": rng.uniform(0.65, 0.9) if hobbit else rng.uniform(0.4, 0.8),
        "height": 0.0 if hobbit else rng.uniform(0.3, 0.6),
        "proportions": rng.uniform(0.3, 0.6),
        "caucasian": 1.0, "african": 0.0, "asian": 0.0,
        "skin": skin, "hair": hair, "eyebrows": "eyebrow%03d" % rng.randint(1, 12),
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
                  "belt": (0.75, 0.68, 0.6), "hair": HAIR[hair_tint]},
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
}
story = {}
for name, p in STORY.items():
    spec, entry = person(name, p["gender"], p["age"], p["kind"])
    spec.update({"muscle": p["muscle"], "weight": p["weight"], "height": p["height"], "hair": p["hair"]})
    spec["clothes"]["hem"] = p["hem"]
    if "targets" in p:
        spec["targets"] = p["targets"]
    if "beard" in p:
        spec["beard"] = p["beard"]
        entry["tints"]["beard"] = (0.95, 0.94, 0.9)
    if p.get("hat"):
        spec["hat"] = True
        entry["tints"]["hat"] = p.get("hat_dye", DYES["grey"])
    shade = 0.7 if p.get("dark") else 1.0
    entry["tints"]["tunic"] = tuple(c * shade for c in DYES[p["tunic"]])
    entry["tints"]["breeches"] = tuple(c * shade for c in DYES[p["breeches"]])
    entry["tints"]["hair"] = HAIR[p["hair_tint"]]
    entry["kind"] = "story"
    dress(spec, entry, "story", name, **p.get("gear", {}))
    with open(os.path.join(SPECS, name + ".json"), "w") as f:
        json.dump(spec, f, indent=1)
    story[name] = entry
with open(os.path.join(ROOT, "assets", "people", "story.json"), "w") as f:
    json.dump(story, f, indent=1)
print("wrote", len(story), "story people")
