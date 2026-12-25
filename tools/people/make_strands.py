"""Makes assets/people/shared/strands.png: the picture on every hair card (make_person.py, "hair
cards"). Four columns, each a lock of about seventy strands, close together at the root and gathered to a wisp at the tip, running up the picture from the root
(bottom) to the tip (top): thin, a little wavy, each its own shade, some ending early, so a lock
thins and lightens toward its end. Colour is a natural mid-brown, the same as MakeHuman's hair
pictures, so every hair tint in the game works on it unchanged. Our own work (CC0).
Run: python3 tools/people/make_strands.py"""
import os
import numpy as np
from PIL import Image

W, H, COLS = 1024, 1024, 4
BASE = np.array([0.42, 0.31, 0.22])   # about the mean of MakeHuman's brown hair pictures
rng = np.random.default_rng(11)
rgb = np.zeros((H, W, 3))
alpha = np.zeros((H, W))
yy = np.arange(H)[:, None].astype(float)
t = 1.0 - yy / (H - 1)       # 0 at the root (bottom row), 1 at the tip (top row)
cw = W // COLS
for col in range(COLS):
    wisp = rng.uniform(0.38, 0.62)      # where this lock's tip gathers
    for s in range(72):
        off = np.clip(rng.normal(0.5, 0.17), 0.09, 0.91)
        length = rng.uniform(0.35, 1.0) if s > 14 else rng.uniform(0.85, 1.0)
        width = rng.uniform(0.7, 1.9)
        shade = rng.uniform(0.62, 1.35)
        x0 = col * cw + (off + (wisp - off) * 0.55 * t ** 1.6) * cw
        wave = rng.uniform(2, 9) * np.sin(t * rng.uniform(4, 11) + rng.uniform(0, 6.28)) + rng.uniform(-8, 8) * t
        cx = x0 + wave                                    # (H, 1)
        xs = np.arange(W)[None, :].astype(float)
        d = np.abs(xs - cx)
        cover = np.clip(width + 0.6 - d, 0.0, 1.0)        # anti-aliased line
        fade = np.clip((length - t) / 0.3, 0.0, 1.0)     # thins out toward its own end
        a = cover * fade * rng.uniform(0.75, 1.0)
        col_rgb = BASE * shade * (0.68 + 0.42 * t)          # darker at the root, sun-lit toward the tip
        rgb = rgb * (1 - a[..., None]) + col_rgb[:, None, :] * a[..., None]   # premultiplied
        alpha = a + alpha * (1 - a)
# Where nothing covers, keep the hair colour (no dark fringe when the edge is filtered).
rgb = np.where(alpha[..., None] > 0.02, rgb / np.maximum(alpha[..., None], 0.02), BASE)
rgb = np.clip(rgb, 0, 1)
img = np.concatenate([rgb, alpha[..., None]], axis=2)
out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "people", "shared", "strands.png")
os.makedirs(os.path.dirname(out), exist_ok=True)
Image.fromarray((img * 255).round().astype(np.uint8), "RGBA").save(out)
print("wrote", os.path.normpath(out), "cover", float((alpha > 0.5).mean()))
