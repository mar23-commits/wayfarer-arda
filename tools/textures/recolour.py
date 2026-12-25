"""Gives two of the CC0 pictures from Poly Haven the colours our world needs, for every wall and
beam that uses them: the stone wall is ruddy as brick (we want weathered grey-buff stone), and the
planks are orange (we want old oak). Light and dark stay as they are; only the hue is drawn in.

Run once on the originals: python3 tools/textures/recolour.py assets/textures
(needs numpy and pillow; a picture that already has its colour is left alone)."""
import os, sys
import numpy as np
from PIL import Image

# name: (mean colour wanted, linear light; how much of the picture's own change of hue is kept)
WANTED = {
    "stacked_stone_wall": ((0.190, 0.168, 0.135), 0.35),
    "oak_wood_planks": ((0.275, 0.212, 0.142), 0.5),
}
for name, (want, keep) in WANTED.items():
    path = os.path.join(sys.argv[1], name, name + "_diff.jpg")
    a = (np.asarray(Image.open(path).convert("RGB")).astype(np.float32) / 255) ** 2.2
    mean = a.mean((0, 1))
    want = np.array(want, dtype=np.float32)
    if abs(mean - want).max() < 0.012:
        print(name, "already done")
        continue
    grey = (a @ np.array([0.3, 0.59, 0.11], dtype=np.float32))
    grey = (grey / grey.mean())[..., None]
    out = want * (grey * (1 - keep) + a / mean * keep)
    Image.fromarray((np.clip(out, 0, 1) ** (1 / 2.2) * 255).round().astype(np.uint8)).save(path, quality=93)
    print(name, mean.round(3), "to", out.mean((0, 1)).round(3))
