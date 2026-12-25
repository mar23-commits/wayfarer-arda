"""Heads of hair, beards and brows to choose from when a hero is made (world/hero_look.gd): each is built on
the hero's own head by make_person.py and exported alone, as assets/people/pieces/<name>.glb. The game moves
it onto whatever head it is worn on (tools/people/make_morphs.py knows which part of a head it grows from).

Writes the specs into a folder; build each with make_person.py:
python3 tools/people/make_pieces.py /tmp/pieces
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
HAIR = ["Human." + n for n in ("short", "long", "bob", "ponytail", "braid", "afro")] + ["HairCards"]
PIECES = {
    "hair_cropped": dict(hair="short01", hair_len=0.8),
    "hair_short": dict(hair="short02"),
    "hair_swept": dict(hair="short03"),
    "hair_thick": dict(hair="short04", hair_len=1.2),
    "hair_curls": dict(hair="afro01", hair_len=1.1),
    "hair_bob": dict(hair="bob01"),
    "hair_chin": dict(hair="bob02"),
    "hair_long": dict(hair="long01", hair_len=0.95),
    "hair_tail": dict(hair="ponytail01", hair_len=0.9),
    "hair_braid": dict(hair="braid01", hair_len=0.85),
    "beard_moustache": dict(moustache=True),
    "beard_short": dict(beard=0.02),
    "beard_full": dict(beard=0.09),
    "beard_long": dict(beard=0.2),
}
for n in range(1, 13):
    PIECES["brow_%02d" % n] = dict(eyebrows="eyebrow%03d" % n)

if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    hero = json.load(open(os.path.join(HERE, "specs", "hero.json")))
    for name, own in PIECES.items():
        spec = dict(hero, animations=False, skin_detail=False, smooth=False)
        if not name.startswith("hair"):
            spec["hair"] = "none"
        spec.update(own)
        spec["clothes"] = {k: v for k, v in hero["clothes"].items() if k not in ("cloak", "hood", "pouch", "knife")}
        spec["only"] = HAIR if name.startswith("hair") else ["Beard", "Moustache"] if name.startswith("beard") else ["Human.eyebrow", "eyebrow"]
        json.dump(spec, open(os.path.join(sys.argv[1], name + ".json"), "w"), indent=1)
        print(name)
