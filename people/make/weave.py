"""The cloth sheet: twenty materials, each a tile that repeats, and the
picture sheet of badges from museum photographs.
  python3 people/make/weave.py WORK ART

A tile keeps the normal in R and G, how open it lies to the light in B, and a
mask in A whose meaning depends on the material (pattern, metal, hole)."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance
from scipy.ndimage import gaussian_filter, map_coordinates

N = 512
Y, X = np.mgrid[0:N, 0:N] / N
rng = np.random.default_rng(11)
TAU = 2 * np.pi


def soft(a, *s):
    return gaussian_filter(a, s if len(s) > 1 else s[0], mode="wrap")


def noise(sx, sy=None, seed=None):
    r = (np.random.default_rng(seed) if seed is not None else rng).normal(size=(N, N))
    a = gaussian_filter(r, (sy or sx, sx), mode="wrap")
    return a / a.std()


def layers(sizes, seed=0):
    return sum(noise(s, seed=seed + i) * s for i, s in enumerate(sizes)) / sum(sizes)


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tile(height, metres, mask=None, depth=1.0, open_=None):
    """height in metres over a tile `metres` wide."""
    px = metres / N
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / (2 * px) * depth
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / (2 * px) * depth
    l = np.sqrt(1 + gx * gx + gy * gy)
    # The picture's rows run down, so v grows downward here as it does in UV.
    nx, ny = -gx / l, -gy / l
    if open_ is None:
        d = sum(height - soft(height, s) for s in (2, 6, 16))
        open_ = np.clip(0.80 + 0.22 * d / (d.std() + 1e-12), 0.15, 1)
    return np.dstack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, open_, np.ones((N, N)) if mask is None else np.clip(mask, 0, 1)])


def woven(n, metres, over=1, slub=0.25, seed=0, twill=0, fuzz=0.15):
    """Threads over and under, n each way."""
    u, v = X * n, Y * n
    wob = 0.10 * noise(26, seed=seed)
    u, v = u + wob, v + 0.10 * noise(26, seed=seed + 1)
    iu, iv = np.floor(u).astype(int) % n, np.floor(v).astype(int) % n
    r = np.random.default_rng(seed)
    fat_u, fat_v = 1 + slub * r.normal(size=n), 1 + slub * r.normal(size=n)
    a = np.sqrt(np.clip(1 - (2 * (u % 1) - 1) ** 2, 0, 1)) * fat_u[iu]
    b = np.sqrt(np.clip(1 - (2 * (v % 1) - 1) ** 2, 0, 1)) * fat_v[iv]
    if twill:
        up = ((iu + iv * (1 if twill > 0 else -1)) % abs(twill)) < abs(twill) // 2
    else:
        up = (iu // over + iv // over) % 2 == 0
    wave = 0.35 * np.where(up, np.sin(np.pi * (v % 1)), np.sin(np.pi * (u % 1)))
    h = np.where(up, a + wave, b + wave)
    h = np.maximum(h, 0.55 * np.where(up, b, a))
    h = h + fuzz * noise(0.8, seed=seed + 2) * 0.5
    return soft(h, 0.7) * metres / n * 0.5


def spiral(cx, cy, r, turns=1.4, sign=1, start=0.0, width=0.16):
    """Distance field of a cloud curl."""
    dx, dy = (X - cx + 0.5) % 1 - 0.5, (Y - cy + 0.5) % 1 - 0.5
    d = np.hypot(dx, dy) / r
    a = (np.arctan2(dy, dx) * sign + start) / TAU
    k = d * turns - a
    f = np.abs((k + 0.5) % 1 - 0.5) / turns
    return step(width - f, 0, 0.05) * step(1.0 - d, 0, 0.05)


def blob(cx, cy, rx, ry=None, a=0.0):
    dx, dy = (X - cx + 0.5) % 1 - 0.5, (Y - cy + 0.5) % 1 - 0.5
    c, s = np.cos(a), np.sin(a)
    return np.hypot((dx * c + dy * s) / rx, (-dx * s + dy * c) / (ry or rx))


def clouds():
    """Four-lobed cloud heads joined by ribbons, with lotus between."""
    m = np.zeros((N, N))
    for cx, cy, s in ((0.25, 0.25, 1), (0.75, 0.75, -1)):
        for dx, dy, r, g in ((-0.075, 0.0, 0.070, 1), (0.075, 0.0, 0.070, -1), (0.0, -0.075 * s, 0.075, 1), (0.0, 0.07 * s, 0.045, -1)):
            m = np.maximum(m, spiral(cx + dx, cy + dy, r, 1.5, g * s, 1.0 if g > 0 else 2.2, 0.17))
        for t in np.linspace(0, 1, 60):
            m = np.maximum(m, step(1.0 - blob(cx + s * (0.12 + 0.20 * t), cy + 0.05 * np.sin(t * TAU), 0.017 * (1.2 - t)), 0, 0.3))
            m = np.maximum(m, step(1.0 - blob(cx - s * (0.12 + 0.12 * t), cy - 0.04 * np.sin(t * TAU), 0.015 * (1.2 - t)), 0, 0.3))
    for cx, cy in ((0.75, 0.25), (0.25, 0.75)):
        for ring, (n, r, w, l) in enumerate(((11, 0.098, 0.024, 0.044), (8, 0.060, 0.021, 0.034), (5, 0.028, 0.015, 0.022))):
            for k in range(n):
                a = k * TAU / n + ring * 0.3
                b = blob(cx + np.cos(a) * r, cy + np.sin(a) * r, l, w, a)
                m = np.where(b < 1.12, step(1.0 - b, 0.0, 0.14) * (1 - 0.9 * step(0.62 - b, 0, 0.1) * step(b, 0.40, 0.5)), m)
        m = np.maximum(m, step(1 - blob(cx, cy, 0.016), 0, 0.2))
        for a in np.arange(4) * TAU / 4 + 0.78:
            for t in np.linspace(0, 1, 26):
                w = 0.020 * np.sin(np.pi * min(t * 0.85 + 0.15, 1))
                m = np.maximum(m, step(1 - blob(cx + np.cos(a + 0.5 * t) * (0.145 + 0.075 * t), cy + np.sin(a + 0.5 * t) * (0.145 + 0.075 * t), max(w, 0.003)), 0, 0.3))
    return m


def grain(seed=5):
    """Wood, along Y."""
    a = X * 9 + 0.9 * noise(40, 150, seed) * 0.5 + 0.15 * noise(8, 90, seed + 1)
    ring = 0.5 + 0.5 * np.sin(a * TAU)
    pores = step(noise(0.7, 9, seed + 2), 1.4, 2.6)
    return ring ** 2 * 0.6 + 0.2 * noise(1.2, 60, seed + 3) - 1.2 * pores, ring


def sheets():
    out = {}
    out["hemp"] = tile(woven(34, 0.045, slub=0.22, seed=1), 0.045, 0.5 + 0.17 * noise(1.5, 30, 3) + 0.17 * noise(30, 1.5, 4))
    out["cotton"] = tile(woven(52, 0.045, slub=0.12, seed=5, fuzz=0.25), 0.045, 0.5 + 0.13 * noise(1.2, 30, 7) + 0.13 * noise(30, 1.2, 8))
    satin = 0.00002 * (noise(0.8, 14, 9) + 0.5 * noise(14, 0.8, 10))
    out["silk"] = tile(satin + woven(120, 0.05, twill=5, slub=0.05, seed=11, fuzz=0.05) * 0.5, 0.05, 0.5 + 0.12 * noise(1.0, 60, 12))
    m = clouds()
    out["damask"] = tile(m * 0.00022 + soft(m, 2) * 0.0001 + 0.000014 * noise(0.8, 10, 13), 0.26, m)
    # Quilting: channels of wadding held by rows of stitches.
    c = np.abs(np.sin(X * 6 * np.pi)) ** 0.55
    st = (np.sin(Y * 36 * TAU / 2) > -0.2) * step(0.10 - np.abs((X * 6 + 0.5) % 1 - 0.5), 0, 0.05)
    pucker = 0.0011 * noise(9, 4, 14) * step(0.55 - np.abs((X * 6 + 0.5) % 1 - 0.5) * 2, 0, 0.5)
    out["quilt"] = tile(0.0065 * c + pucker * 0.7 + 0.0004 * noise(3, seed=15), 0.21, 1 - st, open_=np.clip(0.35 + 0.65 * c ** 0.8, 0, 1))
    # Brigandine: cloth over plates, held by rows of studs in threes.
    h, metal = np.zeros((N, N)), np.zeros((N, N))
    for j in range(4):
        for i in range(4):
            cx, cy = (i + 0.5 * (j % 2)) / 4 + 0.125, (j + 0.5) / 4
            for dx, dy in ((0, -0.030), (-0.030, 0.020), (0.030, 0.020)):
                b = blob(cx + dx, cy + dy, 0.0195)
                h = np.maximum(h, 0.0026 * np.sqrt(np.clip(1 - b * b, 0, 1)))
                metal = np.maximum(metal, step(1.03 - b, 0, 0.08))
    plate = np.minimum(np.abs((Y * 4 + 0.5) % 1 - 0.5) * 2, 1)
    h = h + 0.0011 * step(plate, 0.02, 0.35) + 0.0003 * noise(10, seed=16) * (1 - metal)
    out["rivet"] = tile(h, 0.20, metal)
    # Lamellar: overlapping lames with a rounded lower edge, laced in rows.
    rows, cols = 4, 8
    v = Y * rows
    j = np.floor(v).astype(int)
    u = X * cols + 0.5 * (j % 2)
    fu, fv = u % 1 - 0.5, v % 1
    bottom = 0.93 - 0.55 * np.clip(np.abs(fu) - 0.18, 0, 1) ** 2 * 4
    inside = step(bottom - fv, 0.0, 0.03) * step(0.465 - np.abs(fu), 0, 0.03)
    h = inside * (0.0016 + 0.0024 * fv + 0.0009 * np.cos(fu * np.pi)) + 0.00005 * noise(1.0, seed=17)
    lace = np.zeros((N, N))
    for du, dv in ((-0.20, 0.30), (0.20, 0.30), (0.0, 0.70)):
        b = np.hypot((fu - du) / 0.055, (fv - dv) / 0.13)
        lace = np.maximum(lace, step(1 - b, 0, 0.2))
    out["lamella"] = tile(h + lace * 0.0012, 0.24, inside * (1 - lace), open_=np.clip(0.25 + 0.75 * inside * (0.55 + 0.45 * fv), 0, 1))
    # Leather: cells of grain and wrinkles.
    p = np.random.default_rng(18).random((2600, 2))
    from scipy.spatial import cKDTree
    pp = np.concatenate([p + [i, k] for i in (-1, 0, 1) for k in (-1, 0, 1)])
    d, _ = cKDTree(pp).query(np.stack([X.ravel(), Y.ravel()], 1), 2)
    cell = soft((d[:, 1] - d[:, 0]).reshape(N, N) * 50, 0.8)
    out["leather"] = tile(0.00028 * np.clip(cell, 0, 0.6) + 0.0003 * noise(14, 30, 19) + 0.00006 * noise(1.5, seed=20), 0.14, 0.5 + 0.2 * noise(22, seed=21))
    felt = sum(noise(a, b, 22 + i) for i, (a, b) in enumerate(((0.6, 5), (5, 0.6), (2.5, 2.5))))
    out["felt"] = tile(0.00004 * felt + 0.00025 * noise(8, seed=26), 0.09, 0.5 + 0.18 * felt / felt.std())
    # Straw: bands plaited over two, under two.
    n = 16
    u, v = (X + Y) * n / 2 * 2, (X - Y) * n / 2 * 2
    iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
    up = ((iu + iv) % 4) < 2
    a = np.where(up, u % 1, v % 1)
    along = np.where(up, v, u)
    flat = np.sqrt(np.clip(1 - np.abs(2 * a - 1) ** 5, 0, 1))
    fib = 0.10 * np.sin(a * 5 * TAU) + 0.12 * noise(0.8, seed=27)
    tone = np.random.default_rng(28).normal(size=(64, 2))
    col = np.where(up, tone[iu % 16, 0], tone[iv % 16, 1])
    h = flat + 0.25 * np.sin(np.pi * ((along % 2) / 2)) + 0.25 * fib * flat
    out["straw"] = tile(soft(h, 0.6) * 0.0009, 0.16, 0.5 + 0.17 * col, open_=np.clip(0.2 + 0.8 * flat, 0, 1))
    g = np.minimum(np.abs(np.sin(X * 32 * np.pi)), np.abs(np.sin(Y * 32 * np.pi)))
    out["gauze"] = tile(0.0002 * (1 - g) + 0.00003 * noise(2, seed=29), 0.040, step(0.80 - g, 0, 0.2), open_=np.clip(1.1 - 0.5 * g, 0, 1))
    flow = 0.014 * noise(44, seed=30) + 0.003 * noise(14, seed=31)
    tuft = noise(1.1, 13, 32) + 0.8 * noise(3, 24, 33)
    tuft = map_coordinates(tuft, [(Y * N), (X + flow) * N], order=1, mode="wrap")
    out["fur"] = tile(0.0011 * soft(tuft, 0.6), 0.16, 0.5 + 0.22 * tuft, open_=np.clip(0.66 + 0.24 * tuft, 0.1, 1))
    w, ring = grain()
    out["wood"] = tile(0.00010 * soft(w, 0.6), 0.22, 0.35 + 0.35 * ring + 0.1 * w)
    scratch = step(np.abs(noise(0.6, 40, 40)), 2.4, 3.4) + step(np.abs(noise(40, 0.6, 41)), 2.6, 3.4)
    ham = noise(13, seed=42)
    out["iron"] = tile(0.00012 * ham - 0.00001 * scratch - 0.00006 * step(noise(2, seed=43), 1.6, 2.4), 0.16, np.clip(0.55 + 0.22 * layers((3, 9, 28), 44) - 0.3 * step(noise(2.2, seed=43), 1.5, 2.3), 0, 1))
    cord = woven(40, 0.030, slub=0.04, seed=45, fuzz=0.05)
    rip = step(0.06 - np.abs((X * 5 + 0.5) % 1 - 0.5), 0, 0.03) + step(0.06 - np.abs((Y * 5 + 0.5) % 1 - 0.5), 0, 0.03)
    out["nylon"] = tile(cord + 0.00003 * np.clip(rip, 0, 1), 0.030, 0.5 + 0.08 * noise(1.2, 20, 46))
    m2 = np.roll(m, 128, 0)
    out["gold"] = tile(0.0011 * soft(m2, 1.6) + 0.00006 * noise(5, seed=47), 0.11, 0.55 + 0.16 * layers((3, 9, 28), 48))
    hair = noise(0.75, 70, 49) + 0.8 * noise(2.2, 120, 50) + 0.7 * noise(6, 200, 51)
    hair /= hair.std()
    out["hair"] = tile(0.00022 * hair, 0.08, 0.5 + 0.21 * hair, open_=np.clip(0.70 + 0.22 * hair, 0.05, 1))
    pore = noise(1.2, seed=52) + 0.6 * noise(3, seed=53)
    out["skin"] = tile(0.00004 * pore, 0.05, 0.5 + 0.1 * pore)
    k = (X * 12) % 1
    pleat = np.where(k < 0.82, k / 0.82, (1 - k) / 0.18)
    out["pleat"] = tile(soft(pleat, 0.1, 2) * 0.0020 + woven(110, 0.24, slub=0.05, seed=54, fuzz=0) * 0.12, 0.24, 0.5 + 0.15 * noise(1.2, 90, 55), open_=np.clip(0.35 + 0.65 * soft(pleat, 0.1, 2.5), 0, 1))
    st = np.abs(np.sin(X * 90 * np.pi)) ** 0.7
    out["badge"] = tile(0.00012 * st + 0.00004 * noise(1.0, 3, 56), 0.10, 0.5 + 0.1 * noise(1.0, 4, 57))
    return out


ORDER = ["hemp", "cotton", "silk", "damask", "quilt", "rivet", "lamella", "leather", "felt", "straw", "gauze", "fur", "wood", "iron", "nylon", "gold", "hair", "skin", "pleat", "badge"]


def badges(work, art):
    """Four pictures, two by two: a lion and a beast in tapestry for
    officials, a dragon for the emperor, birds for a censor."""
    met = Path(work) / "met"
    out = Image.new("RGB", (1024, 1024))
    # name: file, crop as shares of the picture
    for k, (f, box) in enumerate((("lion", (0.012, 0.012, 0.985, 0.985)), ("b", (0.075, 0.035, 0.945, 0.955)), ("dragon", (0.335, 0.16, 0.695, 0.61)), ("peacock", (0.205, 0.195, 0.80, 0.79)))):
        i = Image.open(met / f"{f}.jpg").convert("RGB")
        i = i.crop([int(b * s) for b, s in zip(box, i.size * 2)]).resize((512, 512), Image.LANCZOS)
        a = np.asarray(i, float) / 255
        # Museum lighting falls off toward the edges; colours have faded.
        l = gaussian_filter(a.mean(-1), 120, mode="nearest")
        a = a / l[..., None] * np.median(l) * 0.92
        i = ImageEnhance.Color(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))).enhance(1.12)
        out.paste(i, (k % 2 * 512, k // 2 * 512))
    out.save(Path(art) / "cloth" / "badges.webp", quality=90, method=6)


if __name__ == "__main__":
    work, art = sys.argv[1], sys.argv[2]
    (Path(art) / "cloth").mkdir(parents=True, exist_ok=True)
    s = sheets()
    big = np.zeros((5 * N, 4 * N, 4))
    for k, n in enumerate(ORDER):
        big[k // 4 * N:(k // 4 + 1) * N, k % 4 * N:(k % 4 + 1) * N] = s[n]
    Image.fromarray((np.clip(big, 0, 1) * 255).round().astype(np.uint8), "RGBA").save(Path(art) / "cloth" / "weave.webp", quality=90, method=6, exact=True, alpha_quality=88)
    view = np.concatenate([np.concatenate([np.dstack([s[n][..., 2]] * 3), np.dstack([s[n][..., 3]] * 3), s[n][..., :3]], 0) for n in ORDER[:10]], 1)
    Image.fromarray((np.clip(view, 0, 1) * 255).astype(np.uint8)).resize((2000, 600), Image.LANCZOS).save(Path(work) / "weave1.png")
    view = np.concatenate([np.concatenate([np.dstack([s[n][..., 2]] * 3), np.dstack([s[n][..., 3]] * 3), s[n][..., :3]], 0) for n in ORDER[10:]], 1)
    Image.fromarray((np.clip(view, 0, 1) * 255).astype(np.uint8)).resize((2000, 600), Image.LANCZOS).save(Path(work) / "weave2.png")
    badges(work, art)
