"""Makes assets/sounds/*.ogg: python make_sounds.py <kenney impact sounds folder> <kenney rpg audio folder> <out folder>

Steps, blows, doors and coins come from Kenney's "Impact Sounds" and "RPG Audio" (CC0). Wind, water, fire,
rain, birds, wolves, the bowstring and the blade's rush through the air are made here from noise and tones.
Needs numpy and ffmpeg."""
import glob, os, subprocess, sys
import numpy as np

RATE = 44100
rng = np.random.default_rng(1418)

def noise(secs, band, slope=0.0, soft=0.35):
    """Noise that joins on to itself: `band` in Hz, `slope` in dB an octave."""
    n = round(secs * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    f[0] = 1.0
    lo, hi = band
    amp = 1 / (1 + (lo / f) ** (2 / soft)) / (1 + (f / hi) ** (2 / soft)) * (f / 1000.0) ** (slope / 6.02)
    amp[0] = 0
    x = np.fft.irfft(amp * np.exp(1j * rng.uniform(0, 2 * np.pi, f.size)), n)
    return x / np.sqrt(np.mean(x * x))

def sway(secs, slowest, fastest, low=0.0):
    """A slow swell between `low` and 1 that joins on to itself."""
    n = round(secs * RATE)
    t = np.arange(n) / RATE
    x = np.zeros(n)
    for k in range(max(1, int(secs * slowest)), int(secs * fastest) + 1):
        x += np.cos(2 * np.pi * k * t / secs + rng.uniform(0, 6.283)) / np.sqrt(k)
    x = (x - x.min()) / (x.max() - x.min())
    return low + (1 - low) * x

def add(x, at, y):
    """Lays y into x at a time in seconds, going round the end."""
    i = (np.arange(y.size) + int(at * RATE)) % x.size
    np.add.at(x, i, y)

def glide(freqs, secs, vib=0.0, vib_hz=6.0):
    """The phase of a tone gliding through `freqs`."""
    n = round(secs * RATE)
    f = np.interp(np.linspace(0, len(freqs) - 1, n), range(len(freqs)), freqs)
    f = f * (1 + vib * np.sin(2 * np.pi * vib_hz * np.arange(n) / RATE))
    return 2 * np.pi * np.cumsum(f) / RATE

def swell(n, rise=0.2, fall=0.4):
    t = np.linspace(0, 1, n)
    return np.clip(t / rise, 0, 1) ** 1.5 * np.clip((1 - t) / fall, 0, 1) ** 1.5

def save(name, x, loud, folder, quality=4):
    """`loud`: the level of its loudest tenth of a second, in dB."""
    x = np.asarray(x, float)
    w = int(0.1 * RATE)
    p = np.convolve(np.pad(x * x, (0, w)), np.ones(w) / w, "valid")
    x = x * 10 ** (loud / 20) / np.sqrt(p.max() + 1e-12)
    top = np.abs(x).max()
    if top > 0.95:
        x = np.tanh(x / 0.95 * 1.0) * 0.95 if top < 2.5 else np.tanh(x * 2.2 / top) * 0.95
    raw = (x * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1",
        "-c:a", "libvorbis", "-q:a", str(quality), os.path.join(folder, name + ".ogg")], input=raw, check=True)

def read(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "<i2") / 32768.0
    on = np.nonzero(np.abs(x) > 0.004)[0]
    return x[max(0, on[0] - 60): on[-1] + 200]

# ---- from Kenney's packs: our name -> (their files, loudness in dB) --------------------------------
IMPACT = {
    "step_grass": ("footstep_grass_*", -27), "step_hard": ("footstep_concrete_*", -27), "step_wood": ("footstep_wood_*", -25),
    "step_bare": ("footstep_carpet_*", -29), "step_leaves": ("footstep_snow_*", -28),
    "hit_body": ("impact_punch_heavy_*", -15), "hit_soft": ("impact_soft_heavy_*", -17), "kick": ("impact_punch_medium_*", -16),
    "parry": ("impact_metal_medium_*", -15), "clash": ("impact_plate_heavy_*", -14), "arrow_wood": ("impact_wood_light_*", -18),
    "arrow_earth": ("impact_soft_medium_*", -20), "anvil": ("impact_metal_light_*", -17), "hammer": ("impact_plank_medium_*", -19),
    "land": ("impact_soft_medium_*", -20), "log": ("impact_wood_medium_*", -18),
}
RPG = {
    "draw": ("draw_knife_*", -19), "sheathe": ("belt_handle_*", -21), "door_open": ("door_open_*", -18), "door_close": ("door_close_*", -17),
    "coins": ("handle_coins*", -19), "page": ("book_flip_*", -21), "take": ("handle_small_leather*", -21), "bow_draw": ("creak_*", -30),
    "chop": ("chop*", -17), "cloth": ("cloth_?.ogg", -28), "latch": ("metal_latch*", -20),
}

def packs(impact, rpg, out):
    for folder, table in ((impact, IMPACT), (rpg, RPG)):
        for name, (files, loud) in table.items():
            found = sorted(glob.glob(os.path.join(glob.escape(folder), files if files.endswith("ogg") else files + ".ogg")))
            assert found, name
            for i, f in enumerate(found):
                save("%s_%d" % (name, i), read(f), loud, out)

# ---- made here ------------------------------------------------------------------------------------
def wind(out):
    s = 24.0
    x = noise(s, (90, 260)) * sway(s, 0.05, 0.4, 0.35) * 0.9
    x += noise(s, (260, 620)) * sway(s, 0.05, 0.6, 0.1) ** 1.5 * 0.55
    x += noise(s, (900, 3200), -4) * sway(s, 0.05, 0.9, 0.05) ** 2 * 0.30       # (the leaves)
    save("wind", x, -20, out, 3)

def rain(out):
    s = 14.0
    x = noise(s, (900, 9000), -2) * sway(s, 0.07, 0.5, 0.75)
    x += noise(s, (200, 700)) * 0.25
    for _ in range(1500):
        n = int(rng.uniform(0.004, 0.014) * RATE)
        add(x, rng.uniform(0, s), np.sin(glide([rng.uniform(1800, 5200)] * 2, n / RATE))[:n] * np.exp(-np.linspace(0, 6, n)) * rng.uniform(0.6, 3.0))
    save("rain", x, -19, out, 3)

def stream(out):
    s = 12.0
    x = noise(s, (350, 2600), -3) * sway(s, 0.1, 2.0, 0.7) * 0.7
    for _ in range(1500):      # bubbles: each a short tone that rises as it bursts
        d = rng.uniform(0.02, 0.09)
        f = rng.uniform(350, 1500)
        y = np.sin(glide([f, f * rng.uniform(1.1, 1.7)], d))
        add(x, rng.uniform(0, s), y * np.exp(-np.linspace(0, 5, y.size)) * np.clip(np.linspace(0, 20, y.size), 0, 1) * rng.uniform(0.3, 1.8))
    save("stream", x, -20, out, 3)

def fire(out):
    s = 10.0
    x = noise(s, (60, 240)) * sway(s, 0.3, 5.0, 0.4) * 0.5 + noise(s, (500, 2500), -4) * sway(s, 0.3, 7.0, 0.1) * 0.12
    for _ in range(150):
        n = int(rng.uniform(0.002, 0.012) * RATE)
        add(x, rng.uniform(0, s), noise(max(n, 64) / RATE, (900, rng.uniform(3000, 9000)))[:n] * np.exp(-np.linspace(0, 6, n)) * rng.exponential(1.6))
    save("fire", x, -22, out, 3)

def crickets(out):
    s = 9.0
    x = np.zeros(int(s * RATE))
    for who in range(5):
        f = rng.uniform(3900, 4900)
        every = s / round(s / rng.uniform(0.55, 0.95))
        loud = rng.uniform(0.25, 1.0)
        for k in range(round(s / every)):
            for p in range(3):
                n = int(0.022 * RATE)
                add(x, k * every + p * 0.042 + who * 0.13, np.sin(2 * np.pi * f * np.arange(n) / RATE) * np.hanning(n) * loud)
    save("crickets", x, -33, out, 3)

def song(notes):
    """notes: [(secs of silence, [Hz ...], secs, loudness, overtone)]"""
    parts = []
    for gap, freqs, secs, loud, over in notes:
        p = glide(freqs, secs)
        y = (np.sin(p) + over * np.sin(2 * p) + over * 0.4 * np.sin(3 * p)) * swell(p.size, 0.18, 0.35) * loud
        parts += [np.zeros(int(gap * RATE)), y]
    return np.concatenate(parts + [np.zeros(2000)])

def distant(x):
    """A little echo from the trees."""
    y = np.concatenate([x, np.zeros(int(0.5 * RATE))])
    out = y.copy()
    for d, a in ((0.061, 0.16), (0.093, 0.12), (0.147, 0.09), (0.221, 0.06), (0.33, 0.03)):
        k = int(d * RATE)
        out[k:] += y[:-k] * a
    return out

def birds(out):
    for i in range(4):      # the robin: thin, silvery, no phrase like the last (it sings into winter)
        notes = []
        for _ in range(rng.integers(3, 6)):
            f = rng.uniform(2800, 5600)
            if rng.random() < 0.45:
                for k in range(rng.integers(4, 9)):
                    notes.append((0.012, [f, f * 1.12, f * 0.95], 0.035, 0.55, 0.05))
            else:
                notes.append((rng.uniform(0.02, 0.09), list(f * rng.uniform(0.82, 1.2, 4)), rng.uniform(0.12, 0.34), rng.uniform(0.5, 1.0), 0.05))
        save("robin_%d" % i, distant(song(notes)), -27, out)
    for i in range(3):      # the blackbird: slow, round and low, with a scratch at the end (spring and summer)
        notes = [(rng.uniform(0.03, 0.08), list(rng.uniform(1500, 2600, 4)), rng.uniform(0.16, 0.36), 1.0, 0.12) for _ in range(rng.integers(4, 7))]
        notes += [(0.01, list(rng.uniform(4200, 6800, 3)), 0.04, 0.3, 0.0) for _ in range(5)]
        save("blackbird_%d" % i, distant(song(notes)), -25, out)
    for i in range(2):      # the wood-pigeon: five soft notes
        f = 470 + 25 * i
        one = [(0.0, [f, f * 1.04], 0.24, 0.6, 0.25), (0.09, [f * 1.06, f * 1.1, f], 0.62, 1.0, 0.25), (0.08, [f, f * 1.02], 0.42, 0.8, 0.25), (0.26, [f, f], 0.2, 0.6, 0.25), (0.08, [f, f * 0.97], 0.3, 0.6, 0.25)]
        x = song(one + [(0.42,) + one[0][1:]] + one[1:])
        save("pigeon_%d" % i, distant(x + noise(x.size / RATE, (300, 900))[:x.size] * np.abs(x) * 0.12), -27, out)
    for i in range(3):      # the tawny owl: a long note, a wait, then the shaking one
        f = 760 + 35 * i
        a = np.sin(glide([f * 0.96, f, f * 0.98], 0.75)) * swell(int(0.75 * RATE), 0.2, 0.5)
        b = np.sin(glide([f, f], 0.14)) * swell(int(0.14 * RATE), 0.3, 0.6) * 0.45
        p = glide([f * 0.98, f * 1.02, f * 0.94], 1.3, 0.008, 13.0)
        c = np.sin(p) * swell(p.size, 0.25, 0.55) * (0.72 + 0.28 * np.sin(2 * np.pi * 13 * np.arange(p.size) / RATE))
        save("owl_%d" % i, distant(np.concatenate([a, np.zeros(int((1.6 + 0.4 * i) * RATE)), b, np.zeros(int(0.2 * RATE)), c])), -27, out)
    for i in range(3):      # crows: two or three hoarse calls
        calls = []
        for _ in range(rng.integers(2, 4)):
            p = glide([430, 560, 520, 400], rng.uniform(0.24, 0.34))
            buzz = sum(np.sin(p * h + h) / h ** 0.5 * np.exp(-((h * 500 - 1500) / 1100.0) ** 2) for h in range(1, 14))
            buzz *= 0.6 + 0.4 * np.sin(p * 0.27) + 0.5 * noise(0.5, (30, 300))[:p.size]
            calls += [buzz * swell(p.size, 0.12, 0.35), np.zeros(int(rng.uniform(0.18, 0.34) * RATE))]
        save("crow_%d" % i, distant(np.concatenate(calls)), -27, out)

def wolves(out):
    for i in range(2):
        s = 3.4 + i
        p = glide([290, 480, 520 + 40 * i, 515 + 40 * i, 500, 380, 300], s, 0.006, 5.5)
        y = (np.sin(p) + 0.45 * np.sin(2 * p) + 0.2 * np.sin(3 * p) + 0.07 * np.sin(4 * p)) * swell(p.size, 0.15, 0.4)
        save("howl_%d" % i, distant(y), -24, out)
    for i in range(3):
        s = rng.uniform(0.8, 1.2)
        p = glide([46, 58, 52, 40], s, 0.05, 3.0)
        pulse = np.exp(-((p % (2 * np.pi)) / 0.9))
        y = noise(s, (140, 900), -3)[:p.size] * pulse * swell(p.size, 0.2, 0.4)
        save("growl_%d" % i, y, -19, out)
    for i in range(3):      # a bark or a yelp, as it is hurt
        p = glide([600, 980 + 90 * i, 520], 0.24)
        y = sum(np.sin(p * h) / h for h in range(1, 6)) + noise(0.24, (700, 3000))[:p.size] * 0.5
        save("yelp_%d" % i, y * swell(p.size, 0.08, 0.6), -18, out)

def moves(out):
    for i in range(4):      # a blade through the air
        s = 0.24 + 0.05 * i
        n = int(s * RATE)
        t = np.linspace(0, 1, n)
        lo, hi = noise(s, (300, 900))[:n], noise(s, (900, 3600), -3)[:n]
        bell = np.exp(-((t - 0.5) / 0.2) ** 2)
        save("swing_%d" % i, lo * bell * 0.8 + hi * np.exp(-((t - 0.55) / 0.14) ** 2) * 0.7, -24, out)
    for i in range(3):      # the bowstring
        s = 0.35
        t = np.arange(int(s * RATE)) / RATE
        f = 128 + 9 * i
        y = sum(np.sin(2 * np.pi * f * h * t) * np.exp(-t * (13 + 7 * h)) / h for h in range(1, 7)) + noise(s, (500, 3500))[:t.size] * np.exp(-t * 55) * 0.8
        save("bow_loose_%d" % i, y, -18, out)
    for i in range(4):      # a foot in the water
        s = 0.5
        t = np.arange(int(s * RATE)) / RATE
        y = noise(s, (300, 3800), -3)[:t.size] * (np.exp(-t * 16) * np.clip(t * 90, 0, 1) + 0.35 * np.exp(-((t - 0.17) / 0.06) ** 2))
        for _ in range(9):
            d = rng.uniform(0.02, 0.06)
            f = rng.uniform(400, 1300)
            b = np.sin(glide([f, f * 1.5], d))
            at = int(rng.uniform(0.05, 0.4) * RATE)
            y[at:at + b.size] += b[: y.size - at] * np.exp(-np.linspace(0, 5, b.size))[: y.size - at] * 0.7
        save("step_water_%d" % i, y, -23, out)
    for i in range(4):      # a hoof on earth
        t = np.arange(int(0.16 * RATE)) / RATE
        y = np.sin(2 * np.pi * (95 + 8 * i) * t * (1 - t)) * np.exp(-t * 38) + noise(0.16, (250, 1500))[:t.size] * np.exp(-t * 70) * 0.4
        save("hoof_%d" % i, y, -21, out)

def swimming(out):
    def bubbles(y, count, lo, hi, first, last, loud):
        for _ in range(count):
            d = rng.uniform(0.025, 0.09)
            f = rng.uniform(lo, hi)
            b = np.sin(glide([f, f * rng.uniform(1.2, 1.7)], d))
            at = int(rng.uniform(first, last) * RATE)
            y[at:at + b.size] += b[: y.size - at] * np.exp(-np.linspace(0, 5, b.size))[: y.size - at] * rng.uniform(0.2, 1.0) * loud
    for i in range(4):      # an arm's pull through the water
        s = 1.15
        t = np.arange(int(s * RATE)) / RATE
        y = noise(s, (180, 1500), -4)[:t.size] * np.exp(-((t - 0.34 - 0.03 * i) / 0.2) ** 2)
        y += noise(s, (900, 5200), -4)[:t.size] * np.exp(-((t - 0.52) / 0.13) ** 2) * 0.35
        bubbles(y, 26, 260, 1100, 0.25, 0.95, 0.55)
        save("stroke_%d" % i, y, -27, out)
    for i in range(2):      # someone falling into it
        s = 1.9
        t = np.arange(int(s * RATE)) / RATE
        y = noise(s, (90, 700), -3)[:t.size] * np.exp(-t * 7) * np.clip(t * 60, 0, 1) * 1.4
        y += noise(s, (700, 7000), -3)[:t.size] * (np.exp(-((t - 0.16) / 0.11) ** 2) + 0.4 * np.exp(-((t - 0.62) / 0.24) ** 2))
        bubbles(y, 60, 200, 1300, 0.2, 1.6, 0.6)
        save("splash_%d" % i, y, -17, out)

def thunder(out):
    def roll(s, peals, dark, first):
        """Many blows of one long stroke, each from further off, later, lower and softer."""
        t = np.arange(int(s * RATE)) / RATE
        y = np.zeros(t.size)
        for k in range(peals):
            at = first + (s * 0.62) * rng.uniform(0, 1) ** 1.4 if k else first
            far = at / s
            hi = dark * (1.0 - 0.75 * far) + 45
            long = rng.uniform(0.5, 1.5) * (0.6 + far)
            n = min(int(long * 3 * RATE), t.size - int(at * RATE))
            u = np.arange(n) / RATE
            swellup = np.clip(u / (0.02 + 0.25 * far), 0, 1)
            y[int(at * RATE):int(at * RATE) + n] += noise(long * 3 + 0.1, (28, hi), -3)[:n] * swellup * np.exp(-u / long * 1.7) * rng.uniform(0.35, 1.0) * (1.0 - 0.75 * far)
        return y * np.clip((s - t) / 1.6, 0, 1)
    for i in range(2):      # close by: a tearing crack, and the roll after it
        s = 9.0 + i
        y = roll(s, 13, 420, 0.1)
        t = np.arange(y.size) / RATE
        tear = np.zeros(y.size)
        for k in range(22):
            at = 0.02 + 0.42 * rng.uniform(0, 1) ** 1.5
            n = int(0.09 * RATE)
            j = int(at * RATE)
            tear[j:j + n] += noise(0.1, (300, 6000), -4)[:n] * np.exp(-np.arange(n) / RATE * 45) * rng.uniform(0.4, 1.4)
        save("thunder_near_%d" % i, y * 0.8 + tear * 1.5 * np.exp(-t * 1.5), -11, out, 3)
    for i in range(3):      # far off: only the roll
        save("thunder_far_%d" % i, roll(10.0 + i, 11, 150, 0.3), -17, out, 3)

if __name__ == "__main__":
    impact, rpg, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    if not "--made-only" in sys.argv:
        packs(impact, rpg, out)
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []      # (e.g. thunder,swimming)
    for make in (wind, rain, stream, fire, crickets, birds, wolves, moves, swimming, thunder):
        if not only or make.__name__ in only:
            make(out)
    print(len(glob.glob(os.path.join(glob.escape(out), "*.ogg"))), "sounds")
