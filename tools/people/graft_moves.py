"""Takes the moves (animations) out of a person already built and puts them into a new build of the
same person: python3 tools/people/graft_moves.py old.glb new.glb

Fitting the motion capture to a body is by far the slowest part of make_person.py. When only hair,
clothes or materials change, the skeleton does not, so build with "animations": false and graft.
A new face moves the joint under the skull, so the neck and head may rest differently: their moves
are turned to the new rest, so that the flesh turns exactly as before. Refuses if any other bone the moves drive rests differently. The swinging bones (hair, skirt, cloak) are
left to the game's springs."""
import json, struct, sys

SWING = ("Hair", "Skirt", "Cloak")
NECK = ("Neck", "Neck1", "Head")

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

def times(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)

def back(q):
    return (-q[0], -q[1], -q[2], q[3])

def rests(j):
    """How each named node is turned at rest, seen from the whole body."""
    up = {c: i for i, n in enumerate(j["nodes"]) for c in n.get("children", [])}
    def whole(i):
        q = j["nodes"][i].get("rotation", (0, 0, 0, 1))
        return times(whole(up[i]), q) if i in up else q
    names = {n["name"]: i for i, n in enumerate(j["nodes"])}
    return ({k: whole(i) for k, i in names.items()},
            {k: j["nodes"][up[i]]["name"] for k, i in names.items() if i in up})

def is_swing(name):
    return name.startswith(SWING) and name[-1:].isdigit()

old, ob = read(sys.argv[1])
new, nb = read(sys.argv[2])
if new.get("animations"):
    sys.exit("the new build already has moves")
nb = bytearray(nb[:new["buffers"][0]["byteLength"]])
where = {n["name"]: i for i, n in enumerate(new["nodes"])}
rest = {"translation": [0, 0, 0], "rotation": [0, 0, 0, 1], "scale": [1, 1, 1]}
moved, seen, turn = {}, set(), {}
old_rest, parent = rests(old)
new_rest, _ = rests(new)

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

def turned(i, before, after):
    """A copy of a bone's turns (an accessor of the old file), set between two others."""
    moved.pop(i, None)
    a = new["accessors"][accessor(i)]
    if a["componentType"] != 5126 or a["type"] != "VEC4":
        sys.exit("the turns are not plain floats: build with animations")
    v = new["bufferViews"][a["bufferView"]]
    if v.get("byteStride", 16) != 16:
        sys.exit("the turns are interleaved: build with animations")
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    f = "<%df" % (4 * a["count"])
    vals = struct.unpack_from(f, nb, at)
    struct.pack_into(f, nb, at, *(c for k in range(0, len(vals), 4) for c in times(times(before, vals[k:k + 4]), after)))
    return moved.pop(i)     # another bone that shares these turns must get its own copy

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
                if node["name"] in NECK and (k == "rotation" or k == "translation" and gap < 0.1):
                    def change(name):
                        return times(back(old_rest[name]), new_rest[name])
                    up = parent[node["name"]]
                    turn[i] = (back(change(up)) if up in NECK else rest["rotation"], change(node["name"]))
                elif gap > 2e-3:
                    sys.exit("%s rests differently (%s %s, was %s): build with animations" % (node["name"], k, y, x))
        path = ch["target"]["path"]
        if i in turn and path == "translation":
            continue        # the joint's place comes from the new skeleton
        s = an["samplers"][ch["sampler"]]
        out["samplers"].append({"input": accessor(s["input"]), "output": turned(s["output"], *turn[i]) if i in turn and path == "rotation" else accessor(s["output"]), "interpolation": s.get("interpolation", "LINEAR")})
        out["channels"].append({"sampler": len(out["samplers"]) - 1, "target": {"node": i, "path": path}})
    new["animations"].append(out)
write(sys.argv[2], new, bytes(nb))
print("GRAFTED", len(new["animations"]), "moves on", len(seen), "bones")
