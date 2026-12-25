"""Brings MakeHuman's hair pictures to one colour: the strands' (make_strands.py), a little darker.

Some of them are near black, one is near white, so under the brown strand cards the same tint in the
game gave a hair cap of another colour. Each picture keeps its own locks (its light and dark, at
half strength) and its cut-out edges. Always starts from MakeHuman's originals.
Run: python3 tools/people/even_hair.py <MakeHuman system assets folder>"""
import glob, os, sys
import numpy as np
from PIL import Image

SHARED = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "people", "shared")

def mean(a):
    w = a[..., 3:]
    return (a[..., :3] * w).sum((0, 1)) / w.sum()

def load(p):
    return np.asarray(Image.open(p).convert("RGBA")).astype(np.float32) / 255

target = mean(load(os.path.join(SHARED, "strands.png"))) * 0.72
for dst in sorted(glob.glob(os.path.join(SHARED, "*_diffuse.png"))):
    name = os.path.basename(dst)
    src = glob.glob(os.path.join(sys.argv[1], "hair", "*", name))
    if not src:
        sys.exit("no original for " + name)
    a = load(src[0])
    lum = a[..., :3].mean(-1)
    w = a[..., 3]
    m = (lum * w).sum() / w.sum()
    sd = np.sqrt((((lum - m) ** 2) * w).sum() / w.sum())
    k = 1.0 + np.clip((lum - m) / max(sd, 1e-3), -2.0, 2.5) * 0.2      # every picture the same soft contrast
    a[..., :3] = np.clip(target * k[..., None], 0, 1)
    Image.fromarray((a * 255).round().astype(np.uint8), "RGBA").save(dst)
    print(name, mean(a).round(3))
