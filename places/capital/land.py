#!/usr/bin/env python3
"""The land round Yunjing: river flats, fields, two hills, and what stands
beyond them to the edge of sight.

    python places/capital/land.py [--picture PATH]     some twenty seconds
    python places/capital/plan.py                      the city on it
    tools/godot.sh --headless --import

Writes art/capital: height.bin (a height a metre), land, cover and dusk_a/b.webp
for world/country.gdshader, horizon.bin/json for world/horizon.gd, ways.json.
The city and its harbour stand on flat ground of their own at 0 (GROUND in
here, cut by CUTS): see world/ground.gd. The river goes on past it to both
sides in this land. x east, z south, metres. Needs numpy, scipy, Pillow.
"""
import gzip
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/capital"
_s = importlib.util.spec_from_file_location("border_land", ROOT / "places/border/land.py"); _b = importlib.util.module_from_spec(_s); _s.loader.exec_module(_b)
fractal, smooth, trace = _b.fractal, _b.smooth, _b.trace

X0, Z0, X1, Z1 = -384, -448, 384, 576                  # blocks of 64 m
GROUND = (-288, -372, 288, 392)                         # flat, the city's own
RIVER = (300., 380.); BED = -2.6
# [x0, z0, x1, z1, run of the bank], as world/ground.gd has them.
CUTS = [[GROUND[0], 300, GROUND[2], 380, 0.0],            # the river
        [94, -120, 106, 300, 0.0],                         # the canal from it to the palace
        [-204, 100, 94, 112, 0.0],                         # its arm through the poor wards
        [-144, -132, 144, -120, 0.0], [-144, -344, -132, -132, 0.0], [132, -344, 144, -132, 0.0], [-144, -356, 144, -344, 0.0],   # the palace's moat
        [-132, -235.2, -88, -232.8, 0.0], [-88, -237, -82, -231, 0.0]]                                            # the kitchens' drain, under the palace's wall, and where it is open
# Flat places: x, z, half width, half depth, turn, height or None, ease.
PADS = dict(east_stop=(312, 24, 17, 12, 0, 0., 26), west_stop=(-312, 24, 17, 12, 0, 0., 26), ferry_south=(0, 402, 16, 8, 0, 0., 20), hamlet=(-74, 440, 24, 17, 0, .6, 16),
            graves=(-326, -166, 15, 12, 0, 2.2, 14), river_shrine=(196, 416, 8, 8, 0, 1.0, 10), reed_hill=(92, 482, 3.4, 2.6, math.pi, None, 9), west_hill=(-336, -268, 3.6, 2.8, .95, None, 10), kiln=(330, -196, 13, 11, 0, 1.4, 12))
PERCHES = ("reed_hill", "west_hill")
HILLS = [(92, 494, 27, 58), (124, 520, 22, 62), (52, 526, 17, 52), (-348, -282, 30, 60), (-366, -230, 20, 56), (346, -300, 13, 60), (-250, 540, 10, 70)]
ROADS = dict(east_road=(4.6, .05, [(286, 8), (330, 9), (384, 14)]), west_road=(4.6, .05, [(-286, 8), (-332, 6), (-384, 2)]), south_road=(3.6, .05, [(0, 391), (-2, 430), (-26, 480), (-30, 576)]),
             ring_east=(2.4, .03, [(300, 10), (310, -60), (308, -190), (304, -368), (200, -392), (0, -390), (-190, -392), (-304, -368), (-306, -180), (-308, -60), (-300, 8)]),
             bank_road=(2.4, .03, [(-384, 402), (-200, 404), (0, 408), (190, 402), (384, 398)]))
PATHS = dict(reed_hill=[(4, 420), (44, 434), (120, 452), (136, 482), (112, 497), "reed_hill"], west_hill=[(-306, -150), (-322, -196), (-368, -218), (-374, -262), (-352, -282), "west_hill"], hamlet=[(-10, 442), (-50, 442)], graves=[(-306, -170), (-318, -168)])


class Height:
    """The ground's height anywhere, as world/country.gd has it."""
    def __init__(self): self.h = np.frombuffer(gzip.decompress((OUT / "height.bin").read_bytes()), "<f4").reshape(Z1 - Z0 + 1, X1 - X0 + 1)

    def __call__(self, x, z):
        if GROUND[0] < x < GROUND[2] and GROUND[1] < z < GROUND[3]: return 0.0
        u, v = min(max(x - X0, 0), X1 - X0 - 1e-3), min(max(z - Z0, 0), Z1 - Z0 - 1e-3); i, j = int(u), int(v); u -= i; v -= j; a, b, c, d = self.h[j, i], self.h[j, i + 1], self.h[j + 1, i], self.h[j + 1, i + 1]
        return float(a + (b - a) * u + (c - a) * v if u + v <= 1 else d + (c - d) * (1 - u) + (b - d) * (1 - v))

    def slope(self, x, z, d=1.5): return math.hypot(self(x + d, z) - self(x - d, z), self(x, z + d) - self(x, z - d)) / (2 * d)


def plain(x, z):
    """What every ring of the land shares: a river plain that rises slowly to the north."""
    return np.maximum(.55 + fractal(x, z, 190, 31, 3) * 1.0 + .5 * smooth(-280, -560, z) + 1.2 * smooth(430, 700, z), .12)


def river(x, z):
    """How far a point lies past the river's banks, below 0 in it."""
    mid = (RIVER[0] + RIVER[1]) / 2 + (np.abs(x) > 420) * (np.abs(x) - 420) * .16 * np.sign(x) + 34 * np.sin(np.abs(x) / 900) * smooth(420, 1200, np.abs(x))
    return np.abs(z - mid) - (RIVER[1] - RIVER[0]) / 2 - 8 * smooth(500, 2000, np.abs(x))


def make(picture=None):
    from scipy import ndimage
    from scipy.spatial import cKDTree
    x, z = np.meshgrid(np.arange(X0, X1 + 1, dtype=np.float32), np.arange(Z0, Z1 + 1, dtype=np.float32)); P = np.stack([x.ravel(), z.ravel()], 1)
    H = plain(x, z)
    wob = fractal(x, z, 60, 5, 3)
    for a, b, h, r in HILLS: d = np.hypot(x - a, z - b) * (1 + wob * .16); H = np.maximum(H, H + h * np.clip(1 - d / r, 0, 1) ** 1.25) if False else H + h * np.clip(1 - d / r, 0, 1) ** 1.35
    H += fractal(x, z, 17, 51, 3) * .35 * smooth(3, 10, H)
    outer = np.minimum.reduce([x - X0, X1 - x, z - Z0, Z1 - z]); H = H * smooth(0, 40, outer) + plain(x, z) * (1 - smooth(0, 40, outer))
    town = np.hypot(np.maximum(np.maximum(GROUND[0] - x, x - GROUND[2]), 0), np.maximum(np.maximum(GROUND[1] - z, z - GROUND[3]), 0))
    H = H * smooth(0, 26, town)
    levels = {}
    def rect(n):
        a, b, u, v, t = PADS[n][:5]; c, s = math.cos(t), math.sin(t); p, q = (x - a) * c - (z - b) * s, (x - a) * s + (z - b) * c; return np.hypot(np.maximum(np.abs(p) - u, 0), np.maximum(np.abs(q) - v, 0))
    def pad(n, H, ease=None):
        d = rect(n)
        if n not in levels: levels[n] = float(np.median(H[d < .7])) if PADS[n][5] is None else PADS[n][5]
        w = 1 - smooth(0, ease or PADS[n][6], d); return H * (1 - w) + levels[n] * w
    for n in PADS: H = pad(n, H)
    ways = {}
    def way(name, half, worn, points, most, ease):
        nonlocal H
        p = trace([PADS[q][:2] if isinstance(q, str) else q for q in points], .5, 10 if half > 3 else 5)
        y = ndimage.map_coordinates(H, [p[:, 1] - Z0, p[:, 0] - X0], order=1, mode="nearest"); a, b = y[0], y[-1]; y = ndimage.gaussian_filter1d(y, 12, mode="nearest"); t = np.arange(len(y)) * .5; k = np.exp(-t / 5); y = y + (a - y[0]) * k + (b - y[-1]) * k[::-1]
        lo, hi, m = y.copy(), y.copy(), most * .5
        for i in range(1, len(y)): lo[i] = max(lo[i], lo[i - 1] - m); hi[i] = min(hi[i], hi[i - 1] + m)
        for i in range(len(y) - 2, -1, -1): lo[i] = max(lo[i], lo[i + 1] - m); hi[i] = min(hi[i], hi[i + 1] + m)
        y = (lo + hi) / 2
        if isinstance(points[-1], str): q = PADS[points[-1]]; f = np.maximum(t[::-1] - max(q[2], q[3]) - 1.5, 0); y = np.clip(y, levels[points[-1]] - most * f, levels[points[-1]] + most * f)
        d, i = cKDTree(p).query(P, distance_upper_bound=half + ease + 1); d = np.minimum(d, 99).reshape(x.shape); i = np.minimum(i, len(p) - 1).reshape(x.shape); w = 1 - smooth(half, half + ease, d); H = H * (1 - w) + (y[i] - worn) * w
        ways[name] = dict(half=half, points=p, y=y - worn); print(f"{name}: {len(p) * .5:.0f} m, {y.min():.1f} to {y.max():.1f}, steepest {np.degrees(np.arctan(np.abs(np.gradient(y, .5)).max())):.0f} degrees")
    for n, (half, worn, points) in ROADS.items(): way(n, half, worn, points, .10, 8 if half > 3 else 5)
    for n, points in PATHS.items(): way(n, 1.4, 0, points, .33, 4.5)
    for n in PADS: H = pad(n, H, 1.8 if n in PERCHES else 6)
    # The river past the city's own ground, with banks of earth where nobody has built any.
    d = river(x, z) + fractal(x, z, 22, 71, 3) * 1.6 * smooth(GROUND[2] + 1, GROUND[2] + 14, np.abs(x)); bed = BED + .25 * np.sin(x * .05); H = np.where(d < 9, np.minimum(H, np.where(d < 0, np.maximum(bed, BED), BED + d * .55 + .0)), H)
    H = np.where((town < 1) & (np.abs(z - 340) > 41), 0., H); H = np.round(H * 256) / 256
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "height.bin").write_bytes(gzip.compress(H.astype("<f4").tobytes(), 9, mtime=0))
    (OUT / "ways.json").write_text(json.dumps({n: dict(half=w["half"], points=[[round(float(a), 1), round(float(q), 2), round(float(b), 1)] for (a, b), q in list(zip(w["points"], w["y"]))[::4]]) for n, w in ways.items()}, separators=(",", ":")) + "\n")
    print("heights", H.min(), H.max(), {k: round(v, 1) for k, v in levels.items()})
    maps(H, x, z, ways, rect, P, town, d); horizon(H)
    if picture: _b.X0, _b.Z0, _b.PADS, _b.ROADS = X0, Z0, {n: p[:5] for n, p in PADS.items()}, ROADS; _b.shade(H, picture, ways)


def maps(H, x, z, ways, rect, P, town, off):
    """land: normal x and z, sky seen, rock. cover: wood, ploughland, trodden, scree."""
    from PIL import Image
    from scipy import ndimage
    from scipy.spatial import cKDTree
    gz, gx = np.gradient(H); n = 1 / np.sqrt(1 + gx * gx + gz * gz); steep = np.hypot(gx, gz)
    def skyline(G, dx, dz, steps, cell):
        top = np.zeros_like(G); pad = int(max(steps)) + 2; Q = np.pad(G, pad, mode="edge")
        for d in steps:
            i, j = int(round(dz * d)), int(round(dx * d)); top = np.maximum(top, (Q[pad + i:pad + i + G.shape[0], pad + j:pad + j + G.shape[1]] - G - .4) / (max(math.hypot(i, j), 1) * cell))
        return np.arctan(top)
    half = ndimage.gaussian_filter(H, .8)[::2, ::2]; up = lambda a: ndimage.zoom(a, (H.shape[0] / a.shape[0], H.shape[1] / a.shape[1]), order=1, mode="nearest")
    sky = up(np.mean([np.cos(skyline(half, math.sin(a), math.cos(a), [2, 4, 8, 14, 24], 2)) ** 2 for a in np.arange(12) / 12 * 2 * np.pi], 0))
    dusk = np.stack([skyline(half, math.sin(math.radians(b)), -math.cos(math.radians(b)), [2, 4, 7, 12, 20, 35, 60], 2) for b in (116, 125, 136, 152, 208, 224, 234, 243)], -1)
    wobble = fractal(x, z, 27, 91, 3); worn = np.zeros_like(H)
    for w in ways.values(): d, _ = cKDTree(w["points"]).query(P, distance_upper_bound=16); d = np.minimum(d, 99).reshape(H.shape); worn = np.maximum(worn, (1 - smooth(w["half"] * .75, w["half"] * 1.35 + .6, d + wobble * .5)) * (.95 if w["half"] > 1.5 else .75))
    for n_, much in (("east_stop", 1), ("west_stop", 1), ("ferry_south", .9), ("hamlet", .8), ("graves", .35), ("river_shrine", .7), ("reed_hill", .5), ("west_hill", .5), ("kiln", .9)): worn = np.maximum(worn, much * (1 - smooth(-1, 6, rect(n_) + wobble * 2)))
    shore = 1 - smooth(5, 13, off + wobble * 3); hill = smooth(4, 9, H)
    wood = np.clip(hill * smooth(-.25, .35, fractal(x, z, 48, 13, 3) + .2), 0, 1) * (1 - worn); field = smooth(7, 15, town + wobble * 4) * (1 - smooth(1.6, 3.2, H)) * (1 - shore) * (1 - smooth(.07, .16, steep)) * (1 - worn)
    byte = lambda *c: (np.clip(np.stack(c, -1), 0, 1) * 255 + .5).astype(np.uint8)
    def save(a, name): Image.fromarray(a).save(OUT / name, lossless=False, quality=93, alpha_quality=93, method=5, exact=True)
    save(byte(-gx * n * .5 + .5, -gz * n * .5 + .5, sky, 0 * H), "land.webp"); save(byte(wood, field, worn, shore * .75), "cover.webp")
    save(byte(*np.moveaxis(np.sqrt(np.clip(dusk[..., :4], 0, 1.2) / 1.2), -1, 0)), "dusk_a.webp"); save(byte(*np.moveaxis(np.sqrt(np.clip(dusk[..., 4:], 0, 1.2) / 1.2), -1, 0)), "dusk_b.webp")
    text = (ROOT / "art/country/land.webp.import").read_text(); params = text[text.index("[params]"):]
    for q in ("land", "cover", "dusk_a", "dusk_b"):
        f = OUT / f"{q}.webp.import"
        if not f.exists(): f.write_text(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://art/capital/{q}.webp"\n\n' + params)


def horizon(H, bearings=360, rings=34, far=24000.):
    """River plain all round, low hills in the south, blue ranges far off in the west and north."""
    from scipy import ndimage
    a = np.radians(np.arange(bearings)); sx, sz = np.sin(a), -np.cos(a)
    edge = np.minimum(np.where(sx > 0, X1 / np.maximum(sx, 1e-9), X0 / np.minimum(sx, -1e-9)), np.where(sz > 0, Z1 / np.maximum(sz, 1e-9), Z0 / np.minimum(sz, -1e-9)))
    k = np.arange(rings) / (rings - 1); inner = edge - 5.; R = inner[None] * np.exp(k[:, None] * np.log(far / inner)[None]); R[0] = inner; R[1] = edge + 14; x, z = R * sx, R * sz
    r, th = np.hypot(x, z), np.degrees(np.arctan2(x, -z)) % 360
    y = plain(x, z) + fractal(x, z, 900, 1, 3) * 4 * smooth(700, 2500, r)
    y += 330 * smooth(5200, 11000, r + fractal(x, z, 3000, 3, 3) * 1500) * np.clip(1 - np.abs(fractal(x, z, 2600, 5, 4)) * 1.2, .1, 1) * np.clip(smooth(230, 262, th) + smooth(70, 40, th) * 1., 0, 1)
    y += 120 * smooth(2200, 4200, r) * np.clip(1 - np.abs(fractal(x, z, 1500, 7, 4)) * 1.4, 0, 1) * smooth(120, 150, th) * smooth(250, 215, th)
    d = river(x, z); y = np.where(d < 40, np.minimum(y, BED - .6 + np.maximum(d, 0) * .16), y)
    at = lambda x, z: ndimage.map_coordinates(H, [np.clip(z - Z0, 0, Z1 - Z0), np.clip(x - X0, 0, X1 - X0)], order=1)
    y[0] = at(x[0], z[0]) - 1.2; e = at(edge * sx, edge * sz); y[1] = e - .15
    for q in range(2, 7): w = smooth(1, 7, q); y[q] = np.where(d[q] < 40, y[q], e * (1 - w) + y[q] * w)
    p = np.stack([x, y, z], -1); n = np.cross(np.roll(p, -1, 1) - np.roll(p, 1, 1), np.gradient(p, axis=0)); n /= np.linalg.norm(n, axis=-1, keepdims=True); n = np.where(n[..., 1:2] < 0, -n, n)
    (OUT / "horizon.bin").write_bytes(gzip.compress(np.concatenate([p, n], -1).astype("<f4").tobytes(), 9, mtime=0))
    line = np.degrees(np.arctan2(np.maximum(y[2:] - 2, 0), R[2:]).max(0)); (OUT / "horizon.json").write_text(json.dumps(dict(shader="res://world/horizon_green.gdshader", bearings=bearings, rings=rings, skyline=[round(float(v), 2) for v in line]), separators=(",", ":")) + "\n")
    print("skyline, degrees: N %.1f E %.1f S %.1f W %.1f" % tuple(line[[0, 90, 180, 270]]))


if __name__ == "__main__": make(sys.argv[sys.argv.index("--picture") + 1] if "--picture" in sys.argv else None)
