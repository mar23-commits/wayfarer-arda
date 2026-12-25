"""Writes the specs of the four children (specs/child_0..3.json), two of Men and two hobbits.

    python3 tools/people/make_children.py

Then each is built like any other person (make_person.py, see build_townsfolk.sh). A child's body and
face come from MakeHuman's own age setting (0.17 to 0.19: some eight to eleven years old). On top of
that each gets a face of their own by the same draw as the grown folk (make_townsfolk.face), with a
few kind touches: lively eyes, a small nose, round cheeks, a mouth that turns up.
"""
import json
import os
import random

HERE = os.path.dirname(os.path.abspath(__file__))
source = open(os.path.join(HERE, "make_townsfolk.py")).read()
grown = {"__file__": os.path.join(HERE, "make_townsfolk.py"), "__name__": "faces"}
exec(source[:source.index("def dress(")], grown)      # (only its rules for faces: the rest writes files)

KIND = {
    "mouth/mouth-angles-up": 0.42, "eyebrows/eyebrows-angle-up": 0.55, "eyebrows/eyebrows-trans-up": 0.35,
    "eyes/l-eye-scale-incr": 0.32, "eyes/r-eye-scale-incr": 0.33, "nose/nose-scale-vert-decr": 0.38,
    "cheek/l-cheek-volume-incr": 0.42, "cheek/r-cheek-volume-incr": 0.41,
}
OTHER_WAY = {
    "mouth/mouth-angles-down", "eyebrows/eyebrows-angle-down", "eyebrows/eyebrows-trans-down", "eyes/l-eye-scale-decr",
    "eyes/r-eye-scale-decr", "nose/nose-scale-vert-incr", "cheek/l-cheek-volume-decr", "cheek/r-cheek-volume-decr",
}
CHILDREN = [
    dict(gender=1.0, age=0.185, weight=0.5, skin="young_caucasian_male", hair="short03", eyebrows="eyebrow011", hair_len=0.95, eye_color="brownlight",
         complexion={"tint": [1.04, 1.0, 0.98], "ruddy": 0.9, "freckles": 0.6}, tunic="rough_linen", boots="brown_leather", hem="thigh"),
    dict(gender=0.0, age=0.17, weight=0.5, skin="young_caucasian_female", hair="braid01", eyebrows="eyebrow002", hair_len=0.8, eye_color="blue",
         complexion={"tint": [1.05, 1.02, 1.01], "ruddy": 0.8}, tunic="wool_boucle", boots="brown_leather", hem="knee"),
    dict(gender=1.0, age=0.17, weight=0.75, skin="young_caucasian_male", hair="afro01", eyebrows="eyebrow004", hair_len=0.8, eye_color="green",
         complexion={"tint": [1.03, 0.98, 0.95], "ruddy": 1.3, "freckles": 0.8}, tunic="rough_linen", boots="none", hem="thigh"),
    dict(gender=0.0, age=0.185, weight=0.7, skin="young_caucasian_female", hair="ponytail01", eyebrows="eyebrow011", hair_len=0.8, eye_color="grey",
         complexion={"tint": [1.02, 0.96, 0.94], "ruddy": 1.4, "freckles": 0.5}, tunic="rough_linen", boots="none", hem="knee"),
]

for n, c in enumerate(CHILDREN):
    c = dict(c)
    face = grown["face"](random.Random("face-child_%d" % n), sigma=grown["SIGMA"] * 0.85, near=grown["NEAR_WOMEN"])
    face = {k: v for k, v in face.items() if k.replace(".target.gz", "") not in OTHER_WAY and k.split("/")[0] not in ("torso", "neck")}
    face.update({k + ".target.gz": v for k, v in KIND.items()})
    if c["boots"] == "none":      # a hobbit
        face["ears/l-ear-shape-pointed.target.gz"] = face["ears/r-ear-shape-pointed.target.gz"] = 0.5
    clothes = {"tunic": c.pop("tunic"), "breeches": "wool_boucle", "boots": c.pop("boots"), "belt": "fabric_leather_02", "hem": c.pop("hem")}
    spec = {"muscle": 0.5, "height": 0.5, "proportions": 0.5, "caucasian": 1.0, "african": 0.0, "asian": 0.0,
            "texture_size": 512, "skin_size": 1024, **c, "seed": 511 + 11 * n, "clothes": clothes, "targets": face}
    json.dump(spec, open(os.path.join(HERE, "specs", "child_%d.json" % n), "w"), indent=1)
    print("child_%d: %d targets" % (n, len(face)))
