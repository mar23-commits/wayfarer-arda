"""Paints the inns' hanging signs: flat, bold pictures as a village painter would do them, on oak
boards that have hung out in the weather. All drawn here; the pony is traced from the game's own
pony model (a side view with a clear background, given as the first argument).
usage: python paint_signs.py pony_side.png oak_planks.jpg out_dir"""
import math, random, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

W, H, S = 512, 640, 2          # the picture, and how much larger it is painted
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
GOLD, CREAM, INK = (201, 160, 72), (232, 218, 184), (38, 30, 24)


def taper(d, pts, widths, fill, n=40):
    """A brush stroke through `pts` (Catmull-Rom), as wide as `widths` along it."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    segs = len(pts) - 1
    for i in range(segs):
        for k in range(n):
            t = k / n
            a, b, c, e = p[i], p[i + 1], p[i + 2], p[i + 3]
            q = [0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - e[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + e[j]) * t ** 3) for j in (0, 1)]
            u = (i + t) / segs * (len(widths) - 1)
            w = widths[int(u)] + (widths[min(int(u) + 1, len(widths) - 1)] - widths[int(u)]) * (u % 1)
            out.append((q[0], q[1], w))
    for x, y, w in out:
        d.ellipse((x - w, y - w, x + w, y + w), fill=fill)
    return out


def outlined(layer, colour=INK, width=5):
    """The layer with a dark line painted round it."""
    a = layer.getchannel("A")
    fat = a.filter(ImageFilter.MaxFilter(width * 2 + 1))
    base = Image.new("RGBA", layer.size, colour + (0,))
    base.putalpha(fat)
    base.alpha_composite(layer)
    return base


def layer():
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def board(field, name):
    name_colour, shade = (CREAM, INK) if sum(field) < 420 else ((92, 34, 26), (240, 230, 204))
    im = Image.new("RGBA", (W * S, H * S), GOLD + (255,))
    d = ImageDraw.Draw(im)
    m = 16 * S
    d.rectangle((m, m, W * S - m, H * S - m), fill=INK)
    m += 4 * S
    d.rectangle((m, m, W * S - m, H * S - m), fill=field)
    lines = name.upper().split("|")
    size = 58 * S
    while True:
        f = ImageFont.truetype(FONT, size)
        if max(d.textlength(t, font=f) for t in lines) < (W - 76) * S:
            break
        size -= 2
    y = H * S - m - 14 * S - len(lines) * size * 1.12
    for t in lines:
        x = (W * S - d.textlength(t, font=f)) / 2
        d.text((x + 2 * S, y + 2 * S), t, font=f, fill=shade)
        d.text((x, y), t, font=f, fill=name_colour)
        y += size * 1.12
    return im


def weather(im, oak, seed):
    """Grain through the paint, small chips down to the wood, and a little grime."""
    rng = random.Random(seed)
    im = im.convert("RGB").resize((W, H), Image.LANCZOS)
    wood = Image.open(oak).convert("RGB").resize((W * 2, W * 2)).crop((0, 0, W, H))
    grain = ImageOps.autocontrast(ImageOps.grayscale(wood))
    im = ImageChops.multiply(im, Image.merge("RGB", [grain.point(lambda v: 205 + v * 50 // 255)] * 3))
    noise = Image.new("L", (W // 4, H // 4))
    noise.putdata([rng.randrange(256) for _ in range(noise.width * noise.height)])
    noise = noise.resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.0))
    cracks = ImageChops.add(noise, grain.point(lambda v: (255 - v) // 5)).point(lambda v: 255 if v > 236 else 0)
    im.paste(ImageChops.multiply(wood, Image.new("RGB", wood.size, (190, 178, 160))), (0, 0), cracks.filter(ImageFilter.GaussianBlur(0.6)))
    grime = Image.new("L", (6, 8))
    grime.putdata([rng.randrange(200, 256) for _ in range(48)])
    return ImageChops.multiply(im, Image.merge("RGB", [grime.resize((W, H), Image.BICUBIC)] * 3))


def pony(src):
    im = Image.open(src).convert("RGBA").rotate(-24, Image.BICUBIC, expand=True)
    im = im.crop(im.getchannel("A").getbbox())
    k = min((W - 84) * S / (im.width * 1.0), 452 * S / im.height)
    im = im.resize((int(im.width * 1.0 * k), int(im.height * k)), Image.LANCZOS)
    a = im.getchannel("A").point(lambda v: 255 if v > 110 else 0).filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 127 else 0)
    g = ImageOps.autocontrast(ImageOps.grayscale(im.convert("RGB"))).filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.GaussianBlur(3))
    lut = lambda v, c: c[0] if v < 45 else c[1] if v < 118 else c[2] if v < 178 else c[3]
    rgb = [g.point(lambda v, c=c: lut(v, c)) for c in ((52, 152, 214, 243), (46, 148, 208, 238), (44, 146, 196, 224))]
    flat = Image.merge("RGBA", rgb + [a])
    out, _ = layer()
    out.alpha_composite(flat, ((W * S - flat.width) // 2, 36 * S))
    return outlined(out, width=7)


def dragon():
    im, d = layer()
    s = S
    G, D, L = (62, 128, 62, 255), (38, 88, 46, 255), (150, 176, 92, 255)
    P = lambda *q: [(x * s, y * s) for x, y in q]
    w = lambda *q: [x * s for x in q]
    # The far wing, the body from tail to neck, the near wing.
    for shift, col in ((-46, D), (0, G)):
        if shift == 0:
            taper(d, P((400, 420), (442, 372), (396, 330), (316, 352), (238, 362), (178, 316), (176, 236), (190, 172), (166, 128)), w(3, 9, 16, 27, 40, 41, 27, 20, 17), G)
            for i in range(9):          # scales of the belly
                t = [(300, 386), (276, 393), (250, 394), (226, 388), (204, 376), (184, 358), (166, 334), (153, 306), (147, 276)][i]
                d.ellipse((t[0] * s - 13 * s, t[1] * s - 8 * s, t[0] * s + 13 * s, t[1] * s + 8 * s), fill=L)
        ox = shift
        root = (232 + ox, 312)
        tips = [(300 + ox, 92), (372 + ox, 128), (420 + ox, 196), (424 + ox, 268)]
        poly = [root, (218 + ox, 190), tips[0]]
        for a, b in zip(tips, tips[1:]):
            mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            poly += [(mx + (root[0] - mx) * 0.24, my + (root[1] - my) * 0.24), b]
        d.polygon(P(*poly), fill=col if shift else (86, 150, 74, 255))
        if shift == 0:
            for t in tips:
                taper(d, P((218, 190), ((218 + t[0]) / 2 + 6, (190 + t[1]) / 2 - 8), t), w(5, 4, 2), D)
            taper(d, P(root, (218, 250), (218, 190)), w(12, 9, 6), D)
    # Legs with claws, the foreleg raised.
    taper(d, P((286, 372), (316, 416), (282, 446), (296, 474)), w(27, 20, 11, 9), G)
    taper(d, P((222, 372), (212, 420), (188, 446), (194, 474)), w(22, 17, 10, 9), D)
    taper(d, P((158, 286), (112, 306), (96, 276), (76, 268)), w(18, 13, 9, 7), G)
    for x, y, dx, dy in ((296, 474, -1, 0.1), (194, 474, -1, 0.1), (76, 268, -1, -0.5)):
        for k in (-0.55, 0.0, 0.55):
            taper(d, P((x, y), (x + dx * 16 + k * 6, y + dy * 16 + k * 14)), w(6, 1), G)
    # The head: jaws open, a horn, an eye, a tongue of flame.
    d.polygon(P((190, 96), (150, 92), (100, 116), (72, 122), (78, 134), (112, 138), (148, 146), (192, 140)), fill=G)
    d.polygon(P((184, 128), (150, 146), (112, 162), (88, 164), (96, 174), (140, 172), (186, 160)), fill=G)
    taper(d, P((178, 98), (206, 78), (236, 76)), w(8, 5, 1), L)
    taper(d, P((186, 112), (214, 104), (238, 108)), w(8, 5, 1), D)
    d.ellipse([v * s for v in (140, 104, 154, 116)], fill=(236, 196, 70, 255))
    d.ellipse([v * s for v in (145, 106, 151, 115)], fill=INK + (255,))
    for x in (92, 106, 120, 134):
        d.polygon(P((x, 137), (x + 7, 139), (x + 2, 149)), fill=(240, 234, 214, 255))
    taper(d, P((108, 152), (74, 150), (56, 160), (40, 148)), w(6, 8, 6, 1), (204, 72, 40, 255))
    taper(d, P((86, 152), (62, 164), (44, 176)), w(4, 5, 1), (226, 142, 48, 255))
    for i, (x, y) in enumerate(((203, 150), (214, 178), (212, 206), (204, 234), (330, 318), (358, 312), (384, 312), (408, 326))):
        q = -1 if i > 3 else 0
        d.polygon(P((x - 9, y + 6), (x + 9, y + 8), (x + (14 if not q else 4), y - 14)), fill=D)
    d.polygon(P((388, 436), (430, 408), (424, 442), (440, 466), (408, 452)), fill=D)
    return outlined(im)


def leaf(im, x, y, size, turn, col):
    n = int(size * 2.4)
    t = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    pts = []
    for k in range(60):          # five-lobed, as ivy
        a = k / 60 * math.tau
        r = size * (0.62 + 0.38 * abs(math.cos(2.5 * a)) ** 0.7) * (1.12 if abs(math.sin(a / 2)) < 0.25 else 1.0)
        pts.append((n / 2 + r * math.sin(a), n / 2 - r * math.cos(a)))
    d.polygon(pts, fill=INK + (255,))
    d.polygon([(n / 2 + (p[0] - n / 2) * 0.88, n / 2 + (p[1] - n / 2) * 0.88) for p in pts], fill=col + (255,))
    for a in (-1.25, -0.6, 0, 0.6, 1.25):
        d.line((n / 2, n / 2 + size * 0.5, n / 2 + size * 0.7 * math.sin(a), n / 2 - size * 0.7 * math.cos(a)), fill=(196, 206, 140, 255), width=max(2, int(size * 0.05)))
    t = t.rotate(turn, Image.BICUBIC)
    im.alpha_composite(t, (int(x - n / 2), int(y - n / 2)))


def ivy():
    im, d = layer()
    rng = random.Random(7)
    taper(d, [(256 * S, 474 * S), (248 * S, 400 * S), (262 * S, 330 * S)], [15 * S, 10 * S, 7 * S], (96, 66, 42, 255))
    spots = []
    for i in range(130):
        r, a = math.sqrt(rng.random()), rng.random() * math.tau
        spots.append((256 + 168 * r * math.cos(a), 236 + 178 * r * math.sin(a)))
    spots.sort(key=lambda p: -abs(p[0] - 256) - abs(p[1] - 236))
    for x, y in spots:
        c = rng.choice(((48, 104, 54), (62, 124, 60), (84, 140, 66), (40, 90, 50)))
        leaf(im, x * S, y * S, rng.uniform(27, 37) * S, rng.uniform(-60, 60) + (256 - x) * 0.4, c)
    return im


def water(d, top, rows, cols):
    for i in range(rows):
        y = top + i * 30
        pts = [(x * S, (y + 8 * math.sin(x / 21.0 + i * 1.7)) * S) for x in range(20, W - 19, 4)]
        d.polygon(pts + [((W - 20) * S, (top + rows * 30) * S), (20 * S, (top + rows * 30) * S)], fill=cols[i % len(cols)] + (255,))
        d.line(pts, fill=(222, 232, 226, 255), width=4 * S)


BLUES = ((74, 118, 148), (62, 102, 134), (52, 88, 120))


def log():
    im, d = layer()
    r = im.resize((1, 1))
    lg, ld = layer()
    ld.rounded_rectangle((70 * S, 236 * S, 424 * S, 338 * S), 40 * S, fill=(122, 82, 50, 255))
    for i in range(9):
        y = 250 + i * 10
        taper(ld, [((88 + i * 7 % 40) * S, y * S), (240 * S, (y + 5 * math.sin(i)) * S), ((330 + i * 13 % 50) * S, y * S)], [1.2 * S, 2.6 * S, 1 * S], (84, 54, 34, 255))
    ld.ellipse((372 * S, 234 * S, 458 * S, 340 * S), fill=(214, 172, 116, 255))
    for k in range(1, 5):
        ld.ellipse(((372 + k * 9) * S, (234 + k * 11) * S, (458 - k * 9) * S, (340 - k * 11) * S), outline=(146, 100, 60, 255), width=3 * S)
    taper(ld, [(180 * S, 240 * S), (168 * S, 196 * S), (138 * S, 170 * S)], [13 * S, 9 * S, 5 * S], (122, 82, 50, 255))
    lg = outlined(lg)
    for x, y, t in ((134, 160, 40), (118, 182, 80), (156, 152, -10)):
        leaf(lg, x * S, y * S, 21 * S, t, (84, 140, 66))
    im.alpha_composite(lg.rotate(5, Image.BICUBIC, center=(256 * S, 290 * S)))
    w_, wd = layer()
    water(wd, 316, 5, BLUES)
    im.alpha_composite(w_)
    return im


def basket():
    im, d = layer()
    rng = random.Random(3)
    ap, ad = layer()
    for x, y, r, c in ((186, 214, 44, 0), (330, 212, 44, 1), (258, 186, 48, 0), (222, 244, 44, 1), (296, 246, 44, 0), (148, 250, 38, 1), (364, 252, 38, 0)):
        col = ((176, 48, 38, 255), (190, 150, 58, 255))[c]
        ad.ellipse([v * S for v in (x - r - 5, y - r - 5, x + r + 5, y + r + 5)], fill=INK + (255,))
        ad.ellipse([v * S for v in (x - r, y - r, x + r, y + r)], fill=col)
        ad.ellipse([v * S for v in (x - r * 0.55, y - r * 0.62, x - r * 0.1, y - r * 0.2)], fill=(236, 206, 160, 255))
        taper(ad, [(x * S, (y - r + 8) * S), ((x + 6) * S, (y - r - 12) * S)], [4 * S, 3 * S], (70, 48, 30, 255))
    b, bd = layer()
    bd.polygon([(v[0] * S, v[1] * S) for v in ((104, 262), (408, 262), (366, 452), (146, 452))], fill=(176, 130, 74, 255))
    for i in range(6):
        for k in range(11):
            y0 = 266 + i * 31
            half = 152 - (y0 - 262) * 0.22
            x0 = 256 - half + k * half * 2 / 11
            if (i + k) % 2:
                bd.rounded_rectangle([v * S for v in (x0, y0, x0 + half * 2 / 11, y0 + 28)], 8 * S, fill=(208, 166, 104, 255), outline=(110, 74, 40, 255), width=2 * S)
    taper(bd, [(96 * S, 262 * S), (256 * S, 272 * S), (416 * S, 262 * S)], [12 * S, 13 * S, 12 * S], (150, 104, 58, 255))
    im.alpha_composite(ap)
    im.alpha_composite(outlined(b))
    taper(d, [(110 * S, 258 * S), (128 * S, 110 * S), (256 * S, 58 * S), (384 * S, 110 * S), (402 * S, 258 * S)], [9 * S, 9 * S, 9 * S], (150, 104, 58, 255))
    return im


def bridge():
    im, d = layer()
    br, bd = layer()
    top = lambda x: 236 - 62 * math.cos((x - 256) / 236 * math.pi / 2)
    bd.polygon([(x * S, top(x) * S) for x in range(20, 493, 4)] + [(492 * S, 420 * S), (20 * S, 420 * S)], fill=(168, 160, 144, 255))
    rng = random.Random(5)
    for row in range(8):
        for k in range(13):
            x = 20 + k * 40 + (20 if row % 2 else 0)
            y = 200 + row * 25
            if y > top(min(max(x, 20), 492)) + 14:
                v = rng.randrange(-14, 14)
                bd.rounded_rectangle([q * S for q in (x, y, x + 37, y + 22)], 5 * S, fill=(168 + v, 160 + v, 144 + v, 255), outline=(104, 98, 88, 255), width=2 * S)
    for x, r in ((112, 48), (256, 62), (400, 48)):
        bd.pieslice([v * S for v in (x - r - 9, 350 - r - 9, x + r + 9, 350 + r + 9)], 180, 360, fill=(120, 112, 98, 255))
        bd.rectangle([v * S for v in (x - r - 9, 349, x + r + 9, 420)], fill=(120, 112, 98, 255))
        bd.pieslice([v * S for v in (x - r, 350 - r, x + r, 350 + r)], 180, 360, fill=(34, 44, 52, 255))
        bd.rectangle([v * S for v in (x - r, 349, x + r, 420)], fill=(34, 44, 52, 255))
    im.alpha_composite(outlined(br))
    w_, wd = layer()
    water(wd, 384, 3, BLUES)
    im.alpha_composite(w_)
    return im


def mug():
    im, d = layer()
    m, md = layer()
    md.arc([v * S for v in (316, 218, 446, 380)], -100, 100, fill=(120, 78, 44, 255), width=30 * S)
    md.polygon([(v[0] * S, v[1] * S) for v in ((136, 180), (362, 180), (378, 446), (120, 446))], fill=(158, 108, 62, 255))
    for k in range(1, 7):
        x0, x1 = 136 + k * 32.3, 120 + k * 36.9
        md.line((x0 * S, 180 * S, x1 * S, 446 * S), fill=(96, 62, 36, 255), width=4 * S)
    for y in (222, 398):
        md.rectangle([v * S for v in (126, y, 372, y + 26)], fill=(78, 78, 82, 255))
        md.line((126 * S, (y + 6) * S, 372 * S, (y + 6) * S), fill=(150, 150, 152, 255), width=3 * S)
    f, fd = layer()
    for x, y, r in ((150, 176, 32), (190, 156, 38), (238, 146, 42), (290, 152, 40), (336, 172, 34), (166, 204, 22), (222, 196, 30), (300, 198, 28)):
        fd.ellipse([v * S for v in (x - r, y - r, x + r, y + r)], fill=(244, 236, 214, 255))
    im.alpha_composite(outlined(m))
    im.alpha_composite(outlined(f))
    return im


def notices(out, oak):
    """What is pinned on the Pony's board: three sheets, one of them large, written close."""
    n = 512
    im = Image.open(oak).convert("RGB").resize((n, n)).point(lambda v: v * 3 // 4).convert("RGBA")
    rng = random.Random(11)
    for x, y, w, h, turn in ((22, 40, 250, 340, 2.5), (290, 24, 196, 220, -3), (276, 268, 210, 200, 4)):
        s = Image.new("RGBA", (w, h), rng.choice(((226, 210, 170), (214, 196, 152), (234, 222, 188))) + (255,))
        d = ImageDraw.Draw(s)
        d.line((w * 0.2, 26, w * 0.8, 24), fill=(70, 44, 28), width=6)
        yy = 52
        while yy < h - 34:
            xx = 18
            end = w - 18 - rng.random() * 40
            while xx < end:          # words as a quill leaves them, too far off to read
                ww = rng.uniform(12, 38)
                pts = [(xx + k * 3, yy + rng.uniform(-3.2, 3.2)) for k in range(int(ww / 3))]
                if len(pts) > 1:
                    d.line(pts, fill=(66, 46, 34), width=2)
                xx += ww + 7
            yy += 17
        d.ellipse((w / 2 - 5, 5, w / 2 + 5, 15), fill=(60, 58, 56))
        s = s.rotate(turn, Image.BICUBIC, expand=True)
        sh = Image.new("RGBA", s.size, (0, 0, 0, 0))
        sh.putalpha(s.getchannel("A").point(lambda v: v // 2))
        im.alpha_composite(sh, (x + 5, y + 6))
        im.alpha_composite(s, (x, y))
    im.convert("RGB").save(out + "/notices.jpg", quality=90)


def over_the_door(out, oak):
    """The Pony's name in white letters over its door."""
    w, h = 1024, 160
    im = Image.open(oak).convert("RGB").resize((w, w)).crop((0, 100, w, 100 + h)).point(lambda v: v * 2 // 5)
    d = ImageDraw.Draw(im)
    for text, size, y in (("THE PRANCING PONY", 72, 14), ("by Barliman Butterbur", 42, 98)):
        f = ImageFont.truetype(FONT if size > 50 else FONT.replace("-Bold", ""), size)
        d.text(((w - d.textlength(text, font=f)) / 2, y), text, font=f, fill=(228, 222, 206))
    im.save(out + "/pony_door.jpg", quality=90)


def main():
    src, oak, out = sys.argv[1:4]
    todo = {
        "the_prancing_pony": (board((38, 66, 60), "The Prancing|Pony"), pony(src)),
        "the_green_dragon": (board((222, 198, 140), "The Green|Dragon"), dragon()),
        "the_ivy_bush": (board((226, 212, 172), "The Ivy Bush"), ivy()),
        "the_floating_log": (board((188, 204, 206), "The Floating|Log"), log()),
        "the_market_inn": (board((74, 92, 62), "The Market|Inn"), basket()),
        "the_bridge_inn": (board((196, 208, 206), "The Bridge|Inn"), bridge()),
        "the_alehouse": (board((112, 44, 36), "Ale"), mug()),
    }
    for i, (name, (b, picture)) in enumerate(todo.items()):
        frame = Image.new("L", picture.size, 0)      # nothing painted over the frame
        ImageDraw.Draw(frame).rectangle((20 * S, 20 * S, (W - 20) * S, (H - 20) * S), fill=255)
        picture.putalpha(ImageChops.multiply(picture.getchannel("A"), frame))
        b.alpha_composite(picture)
        # The name lies over whatever of the picture hangs down.
        weather(b, oak, i + 1).save("%s/%s.jpg" % (out, name), quality=92)
    notices(out, oak)
    over_the_door(out, oak)


main()
