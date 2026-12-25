"""Skin detail for a MakeHuman person (used by make_person.py inside Blender).

MakeHuman skins are a colour picture only, so up close a face looks like smooth plastic. This adds
two maps on the body's own UV layout, made from the body's real shape:

  - a normal map: pores everywhere (deeper on the nose and cheeks), fine lines on the lips, and the
    lines of age where faces really fold (forehead, frown, crow's feet, under the eyes, the folds
    from nose to mouth, the mouth corners, the neck). Their depth follows the person's age.
  - a roughness map: oilier and shinier on the forehead and nose, wet lips, drier cheeks.

How: Cycles bakes the surface position and normal of every texel into float pictures; numpy makes a
height field from them in real metres (so a pore is the same size on every body); Cycles then bakes
that height into a tangent-space normal map through a Bump node, so the tangents match the export.
"""
import bpy
import numpy as np
from mathutils import Vector

POSITION, NORMAL = "skin_pos", "skin_n"


def _float_image(name, size):
    if name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[name])
    im = bpy.data.images.new(name, size, size, alpha=True, float_buffer=True)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.zeros(size * size * 4, dtype=np.float32))
    return im


def _bake(body, mat, image, kind, emit_socket=None):
    """Bakes into `image` through a temporary image node (and an emission of `emit_socket`)."""
    nt = mat.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output)
    old_surface = out.inputs["Surface"].links[0].from_socket if out.inputs["Surface"].links else None
    tmp = []
    if emit_socket is not None:
        em = nt.nodes.new("ShaderNodeEmission")
        tmp.append(em)
        nt.links.new(emit_socket, em.inputs["Color"])
        nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    node = nt.nodes.new("ShaderNodeTexImage")
    tmp.append(node)
    node.image = image
    for n in nt.nodes:
        n.select = False
    node.select = True
    nt.nodes.active = node
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 1
    sc.render.bake.margin = 6
    sc.render.bake.use_selected_to_active = False
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    if kind == "NORMAL":
        bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT")
    else:
        bpy.ops.object.bake(type="EMIT")
    for n in tmp:
        nt.nodes.remove(n)
    if emit_socket is not None and old_surface is not None:
        nt.links.new(old_surface, out.inputs["Surface"])


def _pixels(image):
    s = image.size[0]
    a = np.empty(s * s * 4, dtype=np.float32)
    image.pixels.foreach_get(a)
    return a.reshape(s, s, 4)


# ---------------------------------------------------------------- noise (in metres, the same on every body)
def _hash(ix, iy, iz, seed):
    h = (ix.astype(np.int64) * 73856093) ^ (iy.astype(np.int64) * 19349663) ^ (iz.astype(np.int64) * 83492791) ^ (seed * 2654435761)
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float32) / float(0xFFFFFF)


def voronoi_f1(p, cell, seed=1):
    """Distance from each point to the nearest of a random scatter of points, about `cell` apart."""
    q = p / cell
    i = np.floor(q).astype(np.int64)
    best = np.full(len(p), 9.0, dtype=np.float32)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                cx, cy, cz = i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz
                fx = cx + _hash(cx, cy, cz, seed)
                fy = cy + _hash(cx, cy, cz, seed + 7)
                fz = cz + _hash(cx, cy, cz, seed + 13)
                d = np.sqrt((q[:, 0] - fx) ** 2 + (q[:, 1] - fy) ** 2 + (q[:, 2] - fz) ** 2)
                np.minimum(best, d, out=best)
    return best * cell


def value_noise(p, cell, seed=3):
    q = p / cell
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(p), dtype=np.float32)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out += w * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out * 2 - 1


def _ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def _window(x, a, b, soft):
    return _ss(a - soft, a + soft, x) * (1 - _ss(b - soft, b + soft, x))


def _seg_dist(x, z, a, b):
    ax, az = a
    bx, bz = b
    vx, vz = bx - ax, bz - az
    t = np.clip(((x - ax) * vx + (z - az) * vz) / (vx * vx + vz * vz), 0, 1)
    return np.hypot(x - (ax + t * vx), z - (az + t * vz))


# ---------------------------------------------------------------- the maps
def height_and_roughness(P, N, marks, age):
    """P, N: (n, 3) surface points and normals (Blender world: -Y is the front, Z up)."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    w = float(np.clip((age - 0.5) * 2.0, 0.0, 1.0))      # MakeHuman age 0.5 = 25 years, 1.0 = 90
    lines = 0.12 + 0.88 * w                              # even the young have faint lines where faces fold
    head = _ss(marks["neck_z"] - 0.01, marks["neck_z"] + 0.03, z)
    front = _ss(0.15, 0.6, -N[:, 1])
    face = head * front
    ex, ez, mz, nz = marks["eye_x"], marks["eye_z"], marks["mouth_z"], marks["nose_z"]

    h = np.zeros(len(P), dtype=np.float32)
    # Pores: small pits, deeper and closer on the nose and cheeks; a fine grain over all of it.
    f1 = voronoi_f1(P, 0.0011, 1)
    cheeks = face * _window(z, mz - 0.01, ez, 0.01)
    pore_depth = 0.000032 * (0.7 + 0.9 * cheeks + 0.3 * w)
    h -= pore_depth * np.exp(-(f1 / 0.00026) ** 2)
    h += 0.000010 * value_noise(P, 0.00045, 5)
    h += 0.000025 * w * value_noise(P, 0.0016, 9)          # older skin: a looser crinkle
    # Lip lines: fine upright creases across both lips.
    lips = face * np.exp(-((z - mz) / 0.0065) ** 2) * (1 - _ss(0.018, 0.026, np.abs(x)))
    h -= 0.00005 * lips * np.maximum(0, np.cos(x * 6.283 / 0.0024 + 2.0 * value_noise(P, 0.003, 11))) ** 4

    # Forehead lines: a few wavy bands across the brow.
    zf = z - ez
    wob = 0.0018 * value_noise(P * np.array([1.0, 0.0, 0.2], dtype=np.float32), 0.02, 21)
    band = np.maximum(0, np.cos((zf + wob) * 6.283 / 0.0105)) ** 6
    h -= 0.00035 * lines * face * band * _window(zf, 0.032, 0.075, 0.006) * (1 - _ss(0.04, 0.058, np.abs(x)))
    # Frown lines between the brows.
    h -= 0.0003 * lines * face * np.exp(-((np.abs(x) - 0.0055) / 0.0011) ** 2) * _window(zf, 0.008, 0.03, 0.004)
    for s in (-1.0, 1.0):
        sx = s * x
        # Crow's feet: a fan of lines from each outer eye corner.
        cx, cz = ex + 0.017, ez - 0.001
        dx, dz = sx - cx, z - cz
        d = np.hypot(dx, dz)
        ang = np.arctan2(dz, np.maximum(dx, 1e-5))
        fan = np.maximum(0, np.cos(ang * 9.0 + 0.6 * np.sin(d * 420.0))) ** 8
        h -= 0.0003 * lines * head * fan * _window(d, 0.004, 0.022, 0.003) * (dx > 0) * (np.abs(ang) < 1.0)
        # Under the eye: a soft arc and the hollow of the tear trough.
        r = np.hypot(sx - ex, (z - (ez + 0.002)) / 0.9)
        h -= 0.00035 * lines * face * np.exp(-((r - 0.0175) / 0.0016) ** 2) * (z < ez - 0.004)
        # The fold from the nose wing to the mouth corner, with the cheek full above it.
        dn = _seg_dist(sx, z, (0.017, nz - 0.01), (0.03, mz - 0.012))
        h -= 0.0006 * (0.35 + 0.65 * w) * face * np.exp(-(dn / 0.0024) ** 2)
        h += 0.0004 * w * face * np.exp(-((dn - 0.006) / 0.004) ** 2) * (sx > 0.017 + (z - nz) * -0.5)
        # Mouth corners, falling towards the chin.
        dm = _seg_dist(sx, z, (0.026, mz - 0.003), (0.03, mz - 0.032))
        h -= 0.00045 * w * face * np.exp(-(dm / 0.002) ** 2)
    # Neck: soft rings across the throat.
    neck = _window(z, marks["neck_z"] - 0.06, marks["chin_z"] - 0.015, 0.01) * front
    h -= 0.0003 * lines * neck * np.maximum(0, np.cos((z + 0.002 * value_noise(P, 0.03, 31)) * 6.283 / 0.022)) ** 6 * (1 - _ss(0.03, 0.05, np.abs(x)))

    # Roughness: shiny forehead and nose, wet lips, drier cheeks and body.
    rough = np.full(len(P), 0.56, dtype=np.float32)
    tzone = face * np.maximum(_window(zf, 0.015, 0.08, 0.01) * (1 - _ss(0.03, 0.05, np.abs(x))),
                              _window(z, nz - 0.012, ez + 0.005, 0.006) * (1 - _ss(0.01, 0.02, np.abs(x))))
    rough -= 0.16 * tzone
    rough = rough * (1 - lips) + 0.32 * lips
    rough += 0.05 * w + 0.05 * np.exp(-(f1 / 0.00026) ** 2)
    return h, np.clip(rough, 0.2, 0.9)


def _dilate(a, mask, rounds=6):
    """Spreads covered texels into their uncovered neighbours, so differences across an island's
    edge stay sane."""
    a = a.copy()
    m = mask.copy()
    for _ in range(rounds):
        acc = np.zeros_like(a)
        cnt = np.zeros(m.shape, dtype=np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            mm = np.roll(m, (dy, dx), (0, 1))
            acc += np.roll(a, (dy, dx), (0, 1)) * (mm[..., None] if a.ndim == 3 else mm)
            cnt += mm
        grow = (~m) & (cnt > 0)
        a[grow] = (acc[grow].T / cnt[grow]).T if a.ndim == 3 else acc[grow] / cnt[grow]
        m = m | grow
    return a


def _normal_map(pos, covered, h, size):
    """Tangent-space normal map (OpenGL: +X along U, +Y along V) from heights in metres.
    Each texel's slope is its height step over the real distance the texel spans on the body."""
    hh = np.zeros((size, size), dtype=np.float32)
    hh[covered] = h
    hh = _dilate(hh, covered)
    pp = _dilate(pos, covered)
    du_h = (np.roll(hh, -1, 1) - np.roll(hh, 1, 1)) * 0.5
    dv_h = (np.roll(hh, -1, 0) - np.roll(hh, 1, 0)) * 0.5
    du_p = np.linalg.norm((np.roll(pp, -1, 1) - np.roll(pp, 1, 1)) * 0.5, axis=2)
    dv_p = np.linalg.norm((np.roll(pp, -1, 0) - np.roll(pp, 1, 0)) * 0.5, axis=2)
    ok = covered & (du_p > 1e-6) & (dv_p > 1e-6) & (du_p < 0.01) & (dv_p < 0.01)
    gx = np.where(ok, du_h / np.maximum(du_p, 1e-6), 0.0)
    gy = np.where(ok, dv_h / np.maximum(dv_p, 1e-6), 0.0)
    n = np.stack([-gx, -gy, np.ones_like(gx)], axis=2)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    out = np.ones((size, size, 4), dtype=np.float32)
    out[:, :, :3] = n * 0.5 + 0.5
    print("SKIN normal tilt mean deg", float(np.degrees(np.arccos(n[covered][:, 2])).mean()))
    return out


TILE = 0.025   # metres the pore tile spans (tools/people/make_pores.py)


def _detail_uv(body, pos, covered, size):
    """A second UV set, the first scaled so the pore tile spans TILE metres on the face."""
    du = np.linalg.norm(np.roll(pos, -1, 1) - pos, axis=2)
    ok = covered & np.roll(covered, -1, 1) & (du < 0.01) & (du > 0)
    m_per_uv = float(np.median(du[ok])) * size
    k = m_per_uv / TILE
    me = body.data
    src = me.uv_layers[0]
    dst = me.uv_layers.new(name="detail")
    co = np.empty(len(src.data) * 2, dtype=np.float32)
    src.data.foreach_get("uv", co)
    dst.data.foreach_set("uv", co * k)
    me.uv_layers.active = me.uv_layers[0]
    me.uv_layers[0].active_render = True
    print("SKIN detail uv scale", round(k, 1))


def _shade(body, mat, size):
    """How enclosed each point of the skin is (1 open, 0 deep in a hollow), from the body's own
    shape: eye sockets, beside the nose, nostrils, between the lips, behind the ears."""
    nt = mat.node_tree
    im = _float_image("skin_ao", size)
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.only_local = True
    ao.samples = 16
    ao.inputs["Distance"].default_value = 0.022
    _bake(body, mat, im, "EMIT", ao.outputs["AO"])
    nt.nodes.remove(ao)
    a = _pixels(im)[:, :, 0].copy()
    bpy.data.images.remove(im)
    for _ in range(3):      # few samples: smooth the grain away
        a = (a + np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 5
    return a


def _colour(nt, bsdf, covered, P, N, marks, age, size, look=None, shade=None, h=None):
    """Life in the skin colour: flushed cheeks, nose and ears, darker under the eyes, a faint
    mottling, and age spots on the old. Multiplied into the MakeHuman colour picture."""
    links = bsdf.inputs["Base Color"].links
    if not links or links[0].from_node.type != "TEX_IMAGE":
        return
    im = links[0].from_node.image
    if im is None or im.size[0] != size or im.size[1] != size:
        print("SKIN colour skipped: picture size", tuple(im.size) if im else None)
        return
    px = _pixels(im).copy()
    x, z = P[:, 0], P[:, 2]
    w = float(np.clip((age - 0.5) * 2.0, 0.0, 1.0))
    head = _ss(marks["neck_z"] - 0.01, marks["neck_z"] + 0.03, z)
    front = _ss(0.15, 0.6, -N[:, 1])
    ex, ez, mz, nz = marks["eye_x"], marks["eye_z"], marks["mouth_z"], marks["nose_z"]
    flush = np.zeros(len(P), dtype=np.float32)
    for s in (-1.0, 1.0):
        flush += np.exp(-(((s * x - (ex + 0.008)) / 0.022) ** 2 + ((z - (nz - 0.004)) / 0.02) ** 2))
    flush += 0.8 * np.exp(-((x / 0.012) ** 2 + ((z - nz) / 0.012) ** 2))         # nose tip
    flush = flush * head * front + 0.6 * head * _ss(0.06, 0.075, np.abs(x)) * _window(z, ez - 0.04, ez + 0.01, 0.01)  # ears
    under = np.zeros(len(P), dtype=np.float32)
    for s in (-1.0, 1.0):
        under += np.exp(-(((s * x - ex) / 0.014) ** 2 + ((z - (ez - 0.013)) / 0.006) ** 2))
    under *= head * front
    mottle = value_noise(P, 0.02, 41) * 0.6 + value_noise(P, 0.006, 43) * 0.4
    tone = value_noise(P, 0.05, 47)
    mul = np.ones((len(P), 3), dtype=np.float32)
    mul *= (1.0 + 0.035 * mottle)[:, None]
    mul *= (1.0 + 0.02 * tone[:, None] * np.array([1.0, -0.2, -1.0], dtype=np.float32))
    mul *= 1.0 - np.clip(flush, 0, 1.2)[:, None] * np.array([-0.02, 0.07, 0.08], dtype=np.float32)
    mul *= 1.0 - np.clip(under, 0, 1)[:, None] * np.array([0.06, 0.09, 0.05], dtype=np.float32) * (0.6 + 0.6 * w)
    # Each person's own complexion (spec "complexion"): an overall tint (pale, ruddy, tanned,
    # sallow, weathered), how much the cheeks and nose flush, freckles, and the shadow of a shaved
    # or stubbled beard on the jaw and upper lip.
    look = look or {}
    if "tint" in look:
        mul *= np.array(look["tint"], dtype=np.float32)[None, :]
    if look.get("ruddy"):
        mul *= 1.0 - np.clip(flush, 0, 1.2)[:, None] * np.array([-0.03, 0.08, 0.09], dtype=np.float32) * float(look["ruddy"])
    if look.get("freckles"):
        fk = np.exp(-(voronoi_f1(P, 0.006, 61) / 0.0012) ** 2) * (value_noise(P, 0.01, 63) > -0.2)
        zone = head * front * np.exp(-((z - nz) / 0.035) ** 2) + 0.35 * _ss(marks["neck_z"] - 0.25, marks["neck_z"] - 0.05, z)
        mul *= 1.0 - (fk * np.clip(zone, 0, 1) * float(look["freckles"]))[:, None] * np.array([0.12, 0.2, 0.28], dtype=np.float32)
    if look.get("stubble"):
        jaw = head * _ss(marks["neck_z"] + 0.0, marks["neck_z"] + 0.03, z) * (1.0 - _ss(nz - 0.012, nz - 0.004, z))
        jaw *= _ss(0.0, 0.3, -N[:, 1] + 0.6)                          # the face and jaw, not the back of the neck
        lips = np.exp(-((x / 0.026) ** 2 + ((z - mz) / 0.009) ** 2))
        jaw *= np.clip(1.0 - 1.4 * lips, 0, 1)
        grain = 0.75 + 0.25 * value_noise(P, 0.0015, 67)
        mul *= 1.0 - (np.clip(jaw, 0, 1) * grain * float(look["stubble"]))[:, None] * np.array([0.32, 0.34, 0.33], dtype=np.float32)
    # Hollows are darker and redder than open skin, and lines hold a little shadow: without this a
    # face in soft light is one flat colour.
    if shade is not None:
        deep = np.clip((0.93 - shade) / 0.75, 0, 1) * head
        mul *= 1.0 - deep[:, None] * np.array([0.42, 0.56, 0.6], dtype=np.float32)
    if h is not None:
        line = np.clip(-(h + 0.00004) / 0.0004, 0, 1) * head
        mul *= 1.0 - line[:, None] * np.array([0.16, 0.24, 0.25], dtype=np.float32)
    # Lips: redder and a little darker than the skin round them, darkest where they meet.
    lip_shape = np.exp(-((x / 0.021) ** 4 + ((z - mz) / 0.0085) ** 4)) * head * front
    mul *= 1.0 - lip_shape[:, None] * np.array([0.1, 0.24, 0.2], dtype=np.float32) * (1.0 - 0.4 * w)
    # Shadow of the lids: the rim round each eye, stronger above.
    for s in (-1.0, 1.0):
        rr = np.hypot((s * x - ex) / 1.35, z - ez)
        rim = np.exp(-((rr - 0.0095) / 0.0035) ** 2) * head * front
        mul *= 1.0 - (rim * np.where(z > ez, 1.0, 0.55))[:, None] * np.array([0.2, 0.27, 0.26], dtype=np.float32)
    if w > 0.3:
        spots = np.exp(-(voronoi_f1(P, 0.018, 51) / 0.0025) ** 2) * (value_noise(P, 0.04, 53) > 0.1)
        mul *= 1.0 - (spots * (w - 0.3) / 0.7)[:, None] * np.array([0.12, 0.18, 0.26], dtype=np.float32)
    rgb = px[covered][:, :3] * mul
    px[covered, :3] = np.clip(rgb, 0, 1)
    im.pixels.foreach_set(px.ravel())
    im.pack()


def landmarks(body, eyes, teeth, z_neck):
    """Eye centres, nose, mouth and chin heights from the actual meshes (world space)."""
    mw = eyes.matrix_world
    ev = [mw @ v.co for v in eyes.data.vertices]
    left = [v for v in ev if v.x > 0]
    ex = sum(v.x for v in left) / len(left)
    ez = sum(v.z for v in ev) / len(ev)
    tw = teeth.matrix_world
    tv = [tw @ v.co for v in teeth.data.vertices]
    ty = min(v.y for v in tv)
    front_teeth = [v for v in tv if v.y < ty + 0.006]
    mz = sum(v.z for v in front_teeth) / len(front_teeth)
    bw = body.matrix_world
    centre = [bw @ v.co for v in body.data.vertices if abs(v.co.x) < 0.006 and mz < (bw @ v.co).z < ez]
    nose = min(centre, key=lambda v: v.y) if centre else Vector((0, 0, (ez + mz) / 2))
    return {"eye_x": ex, "eye_z": ez, "mouth_z": mz, "nose_z": nose.z, "chin_z": mz - 0.045, "neck_z": z_neck}


def add(body, eyes, teeth, z_neck, age, size=2048, look=None):
    """Bakes the skin normal and roughness maps for `body` and wires them into its skin material."""
    mat = body.active_material
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    marks = landmarks(body, eyes, teeth, z_neck)
    print("SKIN marks", {k: round(v, 3) for k, v in marks.items()})
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    pos_im, n_im = _float_image(POSITION, size), _float_image(NORMAL, size)
    _bake(body, mat, pos_im, "EMIT", geo.outputs["Position"])
    _bake(body, mat, n_im, "EMIT", geo.outputs["Normal"])
    nt.nodes.remove(geo)
    pp, nn = _pixels(pos_im), _pixels(n_im)
    covered = pp[:, :, 3] > 0.5
    P = pp[covered][:, :3]
    N = nn[covered][:, :3]
    h = np.zeros(len(P), dtype=np.float32)
    r = np.zeros(len(P), dtype=np.float32)
    for a in range(0, len(P), 400000):
        h[a:a + 400000], r[a:a + 400000] = height_and_roughness(P[a:a + 400000], N[a:a + 400000], marks, age)
    print("SKIN texels", len(P), "height range mm", float(h.min()) * 1000, float(h.max()) * 1000)

    nor = _normal_map(pp[:, :, :3], covered, h, size)
    rgh = np.full((size, size, 4), 0.56, dtype=np.float32)
    rgh[:, :, 3] = 1.0
    for c in range(3):
        rgh[covered, c] = r
    rough_im = bpy.data.images.new("skin_rough", size, size, alpha=False)
    rough_im.colorspace_settings.name = "Non-Color"
    rough_im.pixels.foreach_set(rgh.ravel())
    rough_im.pack()

    nor_im = bpy.data.images.new("skin_nor", size, size, alpha=False)
    nor_im.colorspace_settings.name = "Non-Color"
    nor_im.pixels.foreach_set(nor.ravel())
    nor_im.pack()
    for im in (pos_im, n_im):
        bpy.data.images.remove(im)

    _colour(nt, bsdf, covered, P, N, marks, age, size, look, _shade(body, mat, size)[covered], h)
    _detail_uv(body, pp[:, :, :3], covered & (pp[:, :, 2] > marks["neck_z"] + 0.03), size)

    nimg = nt.nodes.new("ShaderNodeTexImage")
    nimg.image = nor_im
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(nimg.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    rimg = nt.nodes.new("ShaderNodeTexImage")
    rimg.image = rough_im
    nt.links.new(rimg.outputs["Color"], bsdf.inputs["Roughness"])
    return nor_im, rough_im
