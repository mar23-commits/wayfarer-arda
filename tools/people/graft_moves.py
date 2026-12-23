"""Takes the moves (animations) out of a person already built and puts them into a new build of the
same person: python3 tools/people/graft_moves.py old.glb new.glb

Fitting the motion capture to a body is by far the slowest part of make_person.py. When only hair,
clothes or materials change, the skeleton does not, so build with "animations": false and graft.
Refuses if any bone the moves drive rests differently. The swinging bones (hair, skirt, cloak) are
left to the game's springs."""
import json, struct, sys

SWING = ("Hair", "Skirt", "Cloak")

def read(p):
    b = open(p, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[20 + n + 8:]

def write(p, j, blob):
    blob += b"\0" * (-len(blob) % 4)
    j["buffers"][0]["byteLength"] = len(blob)
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(p, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(t) + 8 + len(blob)))
        f.write(struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(blob), b"BIN\0") + blob)

def is_swing(name):
    return name.startswith(SWING) and name[-1:].isdigit()

old, ob = read(sys.argv[1])
new, nb = read(sys.argv[2])
if new.get("animations"):
    sys.exit("the new build already has moves")
nb = bytearray(nb[:new["buffers"][0]["byteLength"]])
where = {n["name"]: i for i, n in enumerate(new["nodes"])}
rest = {"translation": [0, 0, 0], "rotation": [0, 0, 0, 1], "scale": [1, 1, 1]}
moved, seen = {}, set()

def accessor(i):
    """Copies one accessor of the old file, with its data, into the new one."""
    if i not in moved:
        a = dict(old["accessors"][i])
        v = dict(old["bufferViews"][a["bufferView"]])
        nb.extend(b"\0" * (-len(nb) % 4))
        at = v.get("byteOffset", 0)
        v["byteOffset"] = len(nb)
        nb.extend(ob[at:at + v["byteLength"]])
        new["bufferViews"].append(v)
        a["bufferView"] = len(new["bufferViews"]) - 1
        new["accessors"].append(a)
        moved[i] = len(new["accessors"]) - 1
    return moved[i]

new["animations"] = []
for an in old["animations"]:
    out = {"name": an["name"], "channels": [], "samplers": []}
    for ch in an["channels"]:
        node = old["nodes"][ch["target"]["node"]]
        if is_swing(node["name"]):
            continue
        if node["name"] not in where:
            sys.exit("no bone %s in the new build" % node["name"])
        i = where[node["name"]]
        if i not in seen:
            seen.add(i)
            for k, d in rest.items():
                x, y = node.get(k, d), new["nodes"][i].get(k, d)
                gap = max(abs(p - q) for p, q in zip(x, y))
                if k == "rotation":
                    gap = min(gap, max(abs(p + q) for p, q in zip(x, y)))
                if gap > 2e-3:
                    sys.exit("%s rests differently (%s %s, was %s): build with animations" % (node["name"], k, y, x))
        s = an["samplers"][ch["sampler"]]
        out["samplers"].append({"input": accessor(s["input"]), "output": accessor(s["output"]), "interpolation": s.get("interpolation", "LINEAR")})
        out["channels"].append({"sampler": len(out["samplers"]) - 1, "target": {"node": i, "path": ch["target"]["path"]}})
    new["animations"].append(out)
write(sys.argv[2], new, bytes(nb))
print("GRAFTED", len(new["animations"]), "moves on", len(seen), "bones")
