#!/usr/bin/env python3
"""The dry country round Last Well: its shape, what covers it, and what stands
on the horizon.

    python places/border/land.py [--picture PATH]     about a minute
    python places/border/plan.py                      puts the town on it

Writes art/border: height.bin (a height a metre, gzip of float32, rows from the
north), land, cover and dusk_a/b.webp for world/dryland.gdshader, ways.json, and
horizon.bin with horizon.json for world/horizon.gd. plan.py reads PADS, ROADS
and PATHS from here, and heights through Height. The names and the way of
working are those of city/country.py.

The country is the west end of the Hexi corridor, drawn together to what one
can ride across in some minutes: a gravel plain, red beds worn into a mesa and
yardangs, a river that runs in spring and is dry in December, sand that the
north-west wind has driven up, and the Qilian range in the south with its
snow. Real distances are tens of kilometres; the forms and their sizes are not
shrunk, only brought nearer.
  Barchans near Dunhuang are 5 to 20 m high for the most part, slip faces near
    32 degrees, backs 10 to 15 (textbook figures, Bagnold 1941; not looked up).
  Yardangs in the Yadan park, Dunhuang: 10 to 20 m high, long with the wind
    (same).
  Jiayuguan lies at 1,700 m, the Qilian behind it rise over 5,000.

x east, z south, metres, the streets of the town at 0. Needs numpy, scipy, Pillow.
"""
import gzip
import json
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/border"
X0, Z0, X1, Z1 = -512, -448, 576, 448
WIND = (math.cos(math.radians(35)), math.sin(math.radians(35)))      # to the south-east

# Level ground: x, z, half width, half depth, yaw, height (None: as it lies), how far it eases out.
PADS = dict(
    town=(-9, 4, 184, 114, 0., 0., 34), camp=(-78, 176, 74, 44, 0., 0., 26), toll=(172, 0, 14, 14, 0., 0., 14),
    graves=(268, 132, 13, 10, .1, None, 8), roadside=(206, -16, 5, 4, 0., None, 6), arrive=(372, 12, 14, 12, 0., None, 14),
    west_beacon=(-238, -34, 9, 9, 0., None, 8), north_beacon=(-212, -262, 9, 9, .2, None, 8), south_beacon=(-262, 208, 9, 9, -.2, None, 8), far_beacon=(-246, 398, 9, 9, 0., None, 8),
    old_fort=(-398, -40, 19, 19, .08, None, 10), hermit=(330, -128, 9, 8, .6, None, 7), wolf_well=(-352, 176, 8, 8, 0., None, 8), herders=(96, 262, 16, 12, .2, None, 9),
    # Ledges to lie on: yaw is the way one looks, +z before turning.
    red_bluff=(-58, -213, 2.2, 1.7, .05, 31., 3), broken_tower=(291, -84, 5.2, 5.2, -1.3, 23., 3), camel_back=(-34, 296, 2.0, 1.6, 2.95, 19., 3), dune_top=(-300, 82, 2.6, 2.0, 1.25, None, 4))
PERCHES = ("red_bluff", "broken_tower", "camel_back", "dune_top")

# Red beds: outline as a chain of (x, z, radius, height). Upright under the cap, scree below.
MESAS = [
    [(-104, -262, 26, 30), (-60, -240, 27, 32), (-16, -252, 24, 31), (30, -276, 22, 27)],                                  # Red Bluff
    [(-18, -330, 20, 22), (24, -346, 16, 17)], [(-170, -330, 16, 17), (-196, -350, 12, 12)],
    [(292, -86, 10, 23), (306, -110, 12, 21)],                                                                             # under the broken tower
]
# Yardangs: x, z, half length, half width, height. All point down the wind.
YARDANGS = [(-34, 300, 30, 9, 19), (22, 336, 26, 8, 14), (-92, 344, 24, 8, 13), (88, 372, 28, 8, 15), (-30, 392, 22, 7, 11), (352, -150, 26, 8, 17), (398, -96, 24, 8, 14), (420, -178, 30, 9, 18), (352, -236, 24, 8, 13),
            (470, -120, 26, 8, 13), (486, -238, 28, 9, 16), (300, -196, 18, 6, 10), (438, 214, 26, 8, 12), (492, 264, 24, 8, 14), (398, 286, 22, 7, 10), (470, 338, 28, 9, 15)]
# Barchans: x, z, half width between the horns, height.
DUNES = [(-300, 78, 62, 15), (-372, 126, 74, 18), (-430, 58, 66, 15), (-346, 246, 70, 16), (-440, 200, 80, 20), (-412, 318, 76, 18), (-330, 366, 60, 13), (-482, 400, 80, 20), (-476, -60, 60, 13), (-466, -190, 70, 15), (-398, -262, 58, 12), (-352, -368, 66, 14),
         (-486, -330, 76, 18), (-288, -130, 38, 7), (-300, 300, 40, 8), (-270, 150, 34, 5)]
RIVER = dict(points=[(306, -448), (268, -350), (246, -262), (222, -170), (234, -92), (222, -20), (228, 40), (212, 120), (228, 206), (206, 300), (222, 380), (212, 448)], wide=13., deep=3.1)

# Ways: half width, how deep worn, points.
ROADS = dict(
    caravan_road=(7., .06, [(576, 34), (500, 30), (440, 16), (372, 12), (300, 8), (252, 3), (226, 1), (198, 0), (164, 0)]),
    south_loop=(6., .05, [(196, 3), (190, 40), (178, 96), (150, 128), (90, 134), (-20, 133), (-120, 128), (-186, 112), (-214, 96), (-246, 104), (-300, 130), (-352, 164), (-420, 158), (-512, 176)]),
    west_road=(4., .05, [(-171, 28), (-176, 60), (-196, 84), (-214, 96)]),
    old_road=(2.6, .04, [(-208, 20), (-250, -4), (-320, -22), (-374, -36), (-440, -10), (-512, -20)]),
    north_track=(2.6, .05, [(186, -4), (186, -60), (178, -126), (120, -160), (40, -178), (-60, -170), (-150, -168), (-200, -124), (-208, -60), (-208, 20), (-214, 96)]),
    camp_lane=(3., .04, [(-78, 131), (-78, 150)]), camp_ring=(1.6, .03, [(-78, 145), (-148, 146), (-148, 207), (-78, 208), (-8, 207), (-8, 146), (-78, 145)]), graves_lane=(1.6, .04, [(262, 6), (270, 60), (266, 124)]), south_track=(2., .05, [(60, 114), (62, 133), (70, 190), (90, 246)]),
    beacon_track=(1.5, .04, [(-208, -50), (-222, -44), (-231, -40)]), herders_west=(1.6, .04, [(84, 252), (30, 246), (-40, 232), (-90, 226)]))
PATHS = dict(
    bluff=[(60, -176), (72, -226), (58, -262), (28, -262), (-16, -246), "red_bluff"],
    tower=[(276, 6), (286, -30), (318, -62), (324, -96), (306, -108), "broken_tower"],
    camel=[(70, 208), (52, 262), (34, 306), (4, 312), "camel_back"],
    north=[(-150, -168), (-190, -214), (-206, -252)], south=[(-240, 110), (-256, 160), (-260, 198)], far=[(-262, 220), (-252, 300), (-246, 388)], hermit=[(318, -62), (338, -96), (334, -118)])
FLAT = ("town", "camp", "toll")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


class Height:
    """The ground as the game has it: triangles over a grid of a metre."""
    def __init__(self, path=OUT / "height.bin"):
        self.h = np.frombuffer(gzip.decompress(Path(path).read_bytes()), np.float32).reshape(Z1 - Z0 + 1, X1 - X0 + 1)

    def __call__(self, x, z):
        i, j = min(max(x - X0, 0), X1 - X0 - 1e-6), min(max(z - Z0, 0), Z1 - Z0 - 1e-6)
        a, b = int(i), int(j); u, v = i - a, j - b; h = self.h
        if u + v <= 1: return float(h[b, a] + (h[b, a + 1] - h[b, a]) * u + (h[b + 1, a] - h[b, a]) * v)
        return float(h[b + 1, a + 1] + (h[b + 1, a] - h[b + 1, a + 1]) * (1 - u) + (h[b, a + 1] - h[b + 1, a + 1]) * (1 - v))

    def slope(self, x, z, d=1.5):
        return math.hypot(self(x + d, z) - self(x - d, z), self(x, z + d) - self(x, z - d)) / (2 * d)


_T = np.random.default_rng(12).uniform(-1, 1, (256, 256)).astype(np.float32)


def noise(x, z, seed=0):
    i, j = np.floor(x).astype(int), np.floor(z).astype(int); f, g = x - i, z - j; f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    T = lambda a, b: _T[(b + seed * 37) % 256, (a + seed * 71) % 256]
    return (T(i, j) * (1 - f) + T(i + 1, j) * f) * (1 - g) + (T(i, j + 1) * (1 - f) + T(i + 1, j + 1) * f) * g


def fractal(x, z, wave, seed, octaves=4):
    out, much = 0, 1.
    for k in range(octaves): out = out + much * noise((x + 37 * k) / wave, (z - 91 * k) / wave, seed + k); wave, much = wave / 2.03, much * .5
    return out


def trace(points, step=.5, soft=8.):
    from scipy import ndimage
    p = np.array([q[:2] for q in points], float); L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    t = np.linspace(0, L[-1], int(L[-1] / step) + 1); q = np.stack([np.interp(t, L, p[:, 0]), np.interp(t, L, p[:, 1])], 1)
    s = ndimage.gaussian_filter1d(q, soft / step, axis=0, mode="nearest"); w = np.clip(np.minimum(t, t[-1] - t) / (2 * soft), 0, 1)[:, None]
    return q * (1 - w) + s * w


def make(picture=None):
    from scipy import ndimage
    from scipy.spatial import cKDTree
    x, z = np.meshgrid(np.arange(X0, X1 + 1, dtype=np.float32), np.arange(Z0, Z1 + 1, dtype=np.float32))
    P = np.stack([x.ravel(), z.ravel()], 1)
    outer = np.minimum.reduce([x - X0, X1 - x, z - Z0, Z1 - z])
    along, across = x * WIND[0] + z * WIND[1], -x * WIND[1] + z * WIND[0]

    # The plain: a fan that falls from the mountains in the south to the north, with old flood channels in it.
    H = z * .006 * smooth(130, 420, z) * 1.5 + fractal(x, z, 210, 1, 3) * 1.1 + fractal(x, z, 34, 5, 3) * .16
    sand = np.zeros_like(H); rock = np.zeros_like(H)

    # Dunes: a back of 11 degrees up the wind, a slip face of 32 down it, horns trailing.
    warp = fractal(x, z, 60, 11, 3) * 5
    dunes = np.zeros_like(H)
    for cx, cz, w, h in DUNES:
        a, b = (x - cx) * WIND[0] + (z - cz) * WIND[1] + warp, -(x - cx) * WIND[1] + (z - cz) * WIND[0]
        s = np.clip(1 - (np.abs(b) / w) ** 2.2, 0, 1); crest = 1.05 * w * (b / w) ** 2 * .9            # the horns run ahead
        top = h * s ** .8; d = a - crest
        back = top * (1 - smooth(0, 1, np.clip(-d / (top * 4.6 + 1e-3), 0, 1))); slip = top - np.maximum(d, 0) * math.tan(math.radians(32))
        dunes = np.maximum(dunes, np.where(d < 0, back, np.maximum(slip, 0)))
    sea = smooth(-200, -330, x + fractal(x, z, 120, 15, 3) * 40)                                           # low swells between them
    dunes = np.maximum(dunes, sea * (1.6 + 1.5 * np.sin(along / 16. + fractal(x, z, 90, 17, 3) * 2.2)) * .8)
    dunes = ndimage.gaussian_filter(dunes, 1.1)
    H += dunes; sand = smooth(.12, .9, dunes)

    # Yardangs and mesas of red mudstone.
    wob = fractal(x, z, 14, 21, 4) * 2.4
    def beds(top, seed): return .55 * np.sin(top * 1.9 + seed) + .3 * np.sin(top * 4.7 + seed * 2)
    for i, (cx, cz, l, w, h) in enumerate(YARDANGS):
        a, b = (x - cx) * WIND[0] + (z - cz) * WIND[1], -(x - cx) * WIND[1] + (z - cz) * WIND[0]
        blunt = np.where(a < 0, 1., 1 - .55 * np.clip(a / l, 0, 1))                                        # its head to the wind, its tail thin
        q = np.hypot(np.clip(np.abs(a) - l * .55, 0, None) / (l * .45), b / (w * blunt)); d = (1 - q) * w + wob * .55
        body = h * smooth(-1.5, 1, d * 1.) * np.clip(.62 + .38 * smooth(0, w * .7, d), 0, 1) + np.clip(d + 5, 0, 6) * .45 * (d > -5)
        body *= 1 - .28 * smooth(.1, 1, a / l); use = (body > 0) & (q < 2.2); body = np.where(use, body, 0)
        rock = np.maximum(rock, smooth(1.2, 3, body)); H = np.maximum(H, np.where(body > .05, H + body * smooth(0, .3, body), H)) if False else H + body
    for chain in MESAS:
        d = np.full_like(H, -99); top = np.zeros_like(H)
        for (ax, az, ar, ah), (bx, bz, br, bh) in zip(chain[:-1], chain[1:]):
            dx, dz = bx - ax, bz - az; t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
            e = ar + (br - ar) * t - np.hypot(x - ax - dx * t, z - az - dz * t); top = np.where(e > d, ah + (bh - ah) * t, top); d = np.maximum(d, e)
        d = d + wob * 1.3 + 3.2 * fractal(x, z, 26, 27, 3)
        # A cap that stands upright, a step, another cliff, and scree to the plain.
        prof = np.interp(d, [-19, -8, -3.2, -2.2, -.6, .8, 3., 30], [0, .22, .40, .62, .66, .95, 1., 1.02])
        body = top * prof; H = H + body + beds(body, 1.) * smooth(.3, .5, prof) * (1 - smooth(.9, 1, prof)) * .6; rock = np.maximum(rock, smooth(.18, .4, prof))
    H += (np.abs(fractal(x, z, 9, 31, 3)) - .3) * .5 * rock

    # The river: a bed of gravel between banks that stand where the bend cuts.
    r = trace(RIVER["points"], 1., 26); d, i = cKDTree(r).query(P, distance_upper_bound=60); d = np.minimum(d, 60).reshape(x.shape); i = np.minimum(i, len(r) - 1).reshape(x.shape)
    half = RIVER["wide"] * (1 + .22 * np.sin(i * .021) + .12 * np.sin(i * .055)) + fractal(x, z, 18, 35, 3) * 1.6
    cut = -RIVER["deep"] + np.maximum(d - half, 0) * 1.05 + .35 * np.sin(np.minimum(d, 14) * .5 + i * .02) * .4 + fractal(x, z, 7, 39, 2) * .10
    river = smooth(3, -1, d - half); H = np.where(d < 60, np.minimum(H, np.maximum(cut, -RIVER["deep"] - .5)), H)
    # The far edges lie quiet, for the horizon to join.
    H = H * smooth(0, 46, outer) + (z * .006 * smooth(130, 420, z) * 1.5) * (1 - smooth(0, 46, outer))

    levels = {}
    def rect(name):
        px, pz, a, b, yaw = PADS[name][:5]; c, s = math.cos(yaw), math.sin(yaw); u, v = (x - px) * c - (z - pz) * s, (x - px) * s + (z - pz) * c
        return np.hypot(np.maximum(np.abs(u) - a, 0), np.maximum(np.abs(v) - b, 0))
    def pad(name, H, ease=None):
        d = rect(name); y, far = PADS[name][5], ease or PADS[name][6]
        if name not in levels: levels[name] = float(np.median(H[d < .7])) if y is None else y
        w = 1 - smooth(0, far, d); return H * (1 - w) + levels[name] * w
    for name in PADS: H = pad(name, H)

    ways = {}
    def lay(H, p, y, half, worn, ease):
        d, i = cKDTree(p).query(P, distance_upper_bound=half + ease + 1); d = np.minimum(d, 99).reshape(x.shape); i = np.minimum(i, len(p) - 1).reshape(x.shape)
        w = 1 - smooth(half, half + ease, d); return H * (1 - w) + (y[i] - worn) * w
    def profile(p, most, soft):
        y = ndimage.map_coordinates(H, [p[:, 1] - Z0, p[:, 0] - X0], order=1, mode="nearest"); a, b = y[0], y[-1]; y = ndimage.gaussian_filter1d(y, soft * 2, mode="nearest")
        t = np.arange(len(y)) * .5; k = np.exp(-t / 5); y = y + (a - y[0]) * k + (b - y[-1]) * k[::-1]; lo, hi, m = y.copy(), y.copy(), most * .5
        for i in range(1, len(y)): lo[i] = max(lo[i], lo[i - 1] - m); hi[i] = min(hi[i], hi[i - 1] + m)
        for i in range(len(y) - 2, -1, -1): lo[i] = max(lo[i], lo[i + 1] - m); hi[i] = min(hi[i], hi[i + 1] + m)
        y = (lo + hi) / 2
        for q in PADS:                                                                                  # level where it crosses level ground
            if q in PERCHES: continue
            px, pz, a, b, yaw = PADS[q][:5]; c, s = math.cos(yaw), math.sin(yaw); u, v = (p[:, 0] - px) * c - (p[:, 1] - pz) * s, (p[:, 0] - px) * s + (p[:, 1] - pz) * c
            w = smooth(0, 9, np.hypot(np.maximum(np.abs(u) - a, 0), np.maximum(np.abs(v) - b, 0))); y = levels[q] * (1 - w) + y * w
        return y
    for name, (half, worn, points) in ROADS.items():
        p = trace(points, .5, 14 if half > 3 else 7); y = profile(p, .12, 9); ways[name] = dict(half=half, points=p, y=y - worn); H = lay(H, p, y, half, worn, 9 if half > 3 else 5)
    for name, points in PATHS.items():
        p = trace([PADS[q][:2] if isinstance(q, str) else q for q in points], .5, 5); y = profile(p, .33, 5)
        if isinstance(points[-1], str): q = PADS[points[-1]]; t = np.maximum(np.arange(len(y))[::-1] * .5 - max(q[2], q[3]) - 1.5, 0); y = np.clip(y, levels[points[-1]] - .33 * t, levels[points[-1]] + .33 * t)
        ways[name] = dict(half=1.25, points=p, y=y); H = lay(H, p, y, 2.0, 0, 4.5)
        print(f"path {name}: {len(p) * .5:.0f} m, {y[0]:.1f} to {y[-1]:.1f}, steepest {np.degrees(np.arctan(np.abs(np.gradient(y, .5)).max())):.0f} degrees")
    for name in PADS: H = pad(name, H, 1.6 if name not in FLAT else 6)
    town = rect("town"); H = np.where(town < 1, 0., H); H = np.where(rect("camp") < 1, 0., H)
    H = np.round(H * 256) / 256
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "height.bin").write_bytes(gzip.compress(H.astype("<f4").tobytes(), 9, mtime=0))
    (OUT / "ways.json").write_text(json.dumps({n: dict(half=w["half"], points=[[round(float(a), 1), round(float(q), 2), round(float(b), 1)] for (a, b), q in list(zip(w["points"], w["y"]))[::4]]) for n, w in ways.items()}, separators=(",", ":")) + "\n")
    print("heights", H.min(), H.max(), "height.bin", (OUT / "height.bin").stat().st_size // 1024, "kB", {k: round(v, 1) for k, v in levels.items()})
    maps(H, x, z, ways, sand, rock, river, rect, P)
    horizon(H)
    if picture: shade(H, picture, ways)


def maps(H, x, z, ways, sand, rock, river, rect, P):
    """land: normal x and z, sky seen, rock. cover: sand, clay, trodden, stones of the river."""
    from PIL import Image
    from scipy import ndimage
    from scipy.spatial import cKDTree
    gz, gx = np.gradient(H); n = 1 / np.sqrt(1 + gx * gx + gz * gz); steep = np.hypot(gx, gz)
    def skyline(G, dx, dz, steps, cell):
        top = np.zeros_like(G); pad = int(max(steps)) + 2; Q = np.pad(G, pad, mode="edge")
        for d in steps:
            i, j = dz * d, dx * d; a, b = int(np.floor(i)), int(np.floor(j)); u, v = i - a, j - b
            cut = lambda p, q: Q[pad + p:pad + p + G.shape[0], pad + q:pad + q + G.shape[1]]
            top = np.maximum(top, ((cut(a, b) * (1 - v) + cut(a, b + 1) * v) * (1 - u) + (cut(a + 1, b) * (1 - v) + cut(a + 1, b + 1) * v) * u - G - .4) / (d * cell))
        return np.arctan(top)
    half = ndimage.gaussian_filter(H, .8)[::2, ::2]
    up = lambda a: ndimage.zoom(a, (H.shape[0] / a.shape[0], H.shape[1] / a.shape[1]), order=1, grid_mode=False, mode="nearest")
    sky = up(np.mean([np.cos(skyline(half, math.sin(a), math.cos(a), [1.5, 3, 5, 8, 13, 21, 34], 2)) ** 2 for a in np.arange(12) / 12 * 2 * np.pi], 0))
    dusk = np.stack([skyline(half, math.sin(math.radians(b)), -math.cos(math.radians(b)), [1, 2, 3, 4.5, 6.5, 9, 13, 18, 25, 35, 50, 70, 100], 2) for b in (116, 125, 136, 152, 208, 224, 234, 243)], -1)
    wobble = fractal(x, z, 27, 91, 3)
    worn = np.zeros_like(H)
    for w in ways.values():
        d, _ = cKDTree(w["points"]).query(P, distance_upper_bound=16); d = np.minimum(d, 99).reshape(H.shape)
        worn = np.maximum(worn, (1 - smooth(w["half"] * .75, w["half"] * 1.35 + .6, d + wobble * .5)) * (.95 if w["half"] > 1.3 else .7))
    for name, much, ease in (("town", 1, 9), ("camp", .95, 12), ("toll", 1, 8), ("graves", .4, 4), ("old_fort", .5, 6), ("herders", .8, 6), ("arrive", .8, 8), ("hermit", .6, 4), ("wolf_well", .8, 5), ("west_beacon", .7, 5), ("north_beacon", .6, 5), ("south_beacon", .6, 5), ("far_beacon", .5, 5)):
        worn = np.maximum(worn, much * (1 - smooth(-1, ease, rect(name) + wobble * 2.5)))
    # Sand drifts against whatever stands: tongues down the wind over the plain, and the lee of the fort.
    drawn = fractal((x * WIND[0] + z * WIND[1]) / 7 + wobble * 1.5, (-x * WIND[1] + z * WIND[0]) + wobble * 5, 15, 61, 4)
    tongues = smooth(.15, 1.0, drawn + .2 * wobble) * .7 * (1 - rock)
    sand = np.clip(np.maximum(sand, tongues * (1 - worn * .8)), 0, 1) * (1 - river * .8) * (1 - rock * smooth(.5, .9, steep))
    bent = fractal(x, z, 70, 71, 3) * 46, fractal(x, z, 70, 77, 3) * 46
    clay = smooth(-.05, .75, fractal(x + bent[0], z + bent[1], 130, 67, 4)) * (1 - sand)
    byte = lambda *c: (np.clip(np.stack(c, -1), 0, 1) * 255 + .5).astype(np.uint8)
    def save(a, name): Image.fromarray(a).save(OUT / name, lossless=False, quality=93, alpha_quality=93, method=5, exact=True)
    save(byte(-gx * n * .5 + .5, -gz * n * .5 + .5, sky, np.clip(rock * smooth(.12, .4, steep + rock * .1), 0, 1)), "land.webp"); save(byte(sand, clay, worn, river), "cover.webp")
    save(byte(*np.moveaxis(np.sqrt(np.clip(dusk[..., :4], 0, 1.2) / 1.2), -1, 0)), "dusk_a.webp"); save(byte(*np.moveaxis(np.sqrt(np.clip(dusk[..., 4:], 0, 1.2) / 1.2), -1, 0)), "dusk_b.webp")
    text = (ROOT / "art/country/land.webp.import").read_text()
    for name in ("land", "cover", "dusk_a", "dusk_b"):
        # The same settings as the first country's pictures; the engine fills in its own numbers.
        params = text[text.index("[params]"):]
        (OUT / f"{name}.webp.import").write_text(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://art/border/{name}.webp"\n\n' + params)
    print("pictures", [(OUT / f"{q}.webp").stat().st_size // 1024 for q in ("land", "cover", "dusk_a", "dusk_b")], "kB")


def horizon(H, bearings=360, rings=34, far=26000.):
    """Rings from the edge of the land to where the air ends it. North: gravel and black hills. South: the range."""
    a = np.radians(np.arange(bearings)); sx, sz = np.sin(a), -np.cos(a)
    cx, cz = 0., 0.
    edge = np.minimum(np.where(sx > 0, (X1 - cx) / np.maximum(sx, 1e-9), (X0 - cx) / np.minimum(sx, -1e-9)), np.where(sz > 0, (Z1 - cz) / np.maximum(sz, 1e-9), (Z0 - cz) / np.minimum(sz, -1e-9)))
    k = np.arange(rings) / (rings - 1); inner = edge - 5.
    R = inner[None] * (1 - 0) * np.exp(k[:, None] * np.log(far / inner)[None])
    R[0] = inner; R[1] = edge + 14
    x, z = R * sx, R * sz
    from scipy import ndimage
    def ground(x, z):
        r = np.hypot(x, z); th = np.degrees(np.arctan2(x, -z)) % 360
        base = z * .006 * 1.5 * (z > 0) + fractal(x, z, 900, 1, 3) * 5 * smooth(700, 2500, r) - 2 * smooth(600, 1500, r)
        # The great range from the south-east round to the south-west, highest behind the town's south.
        line = 9500 + 1700 * np.sin(np.radians(th * 3.1)) ; depth = z - .16 * x - line * .82
        ridge = 1 - np.abs(fractal(x, z, 5200, 3, 5)) * 1.15
        high = 1950 * smooth(0, 6500, depth) * np.clip(ridge, .15, 1) ** 1.25 + 420 * smooth(-1800, 500, depth) * np.clip(1 - np.abs(fractal(x, z, 1900, 7, 4)) * 1.3, 0, 1)
        gate = smooth(262, 246, th) * smooth(96, 112, th); high = high * gate
        # Black hills in the north, low and broken; sand in the west.
        low = 260 * smooth(-3600, -6400, z + fractal(x, z, 2500, 13, 3) * 900) * np.clip(1 - np.abs(fractal(x, z, 1500, 17, 4)) * 1.4, 0, 1) ** 1.3
        near = 46 * np.clip(fractal(x, z, 700, 23, 4) - .35, 0, 1) * smooth(900, 1700, r) * smooth(-300, 900, x)
        sand = 14 * np.clip(np.sin((x * WIND[0] + z * WIND[1]) / 130 + fractal(x, z, 800, 29, 3) * 3), 0, 1) * smooth(-500, -900, x) * smooth(9000, 5000, r)
        return base + high + low + near + sand
    y = ground(x, z)
    j = lambda x, z: ndimage.map_coordinates(H, [np.clip(z - Z0, 0, Z1 - Z0), np.clip(x - X0, 0, X1 - X0)], order=1)
    y[0] = j(x[0], z[0]) - 1.2; edge_y = j(edge * sx, edge * sz); y[1] = edge_y - .15
    for q in range(2, 8): w = smooth(1, 8, q); y[q] = edge_y * (1 - w) + y[q] * w
    p = np.stack([x, y, z], -1)
    du = np.roll(p, -1, 1) - np.roll(p, 1, 1); dv = np.gradient(p, axis=0); n = np.cross(du, dv); n /= np.linalg.norm(n, axis=-1, keepdims=True); n = np.where(n[..., 1:2] < 0, -n, n)
    (OUT / "horizon.bin").write_bytes(gzip.compress(np.concatenate([p, n], -1).astype("<f4").tobytes(), 9, mtime=0))
    line = np.degrees(np.arctan2(np.maximum(y[2:] - 2, 0), R[2:]).max(0))
    (OUT / "horizon.json").write_text(json.dumps(dict(bearings=bearings, rings=rings, skyline=[round(float(v), 2) for v in line]), separators=(",", ":")) + "\n")
    print("skyline, degrees: N %.1f E %.1f S %.1f W %.1f, south-west %.1f" % tuple(line[[0, 90, 180, 270, 240]]))


def shade(H, path, ways):
    from PIL import Image, ImageDraw
    gz, gx = np.gradient(H); n = np.stack([-gx, np.ones_like(H), -gz], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    s = np.array([-.6, .55, -.58]); s /= np.linalg.norm(s); l = np.clip(n @ s, 0, 1); steep = np.degrees(np.arctan(np.hypot(gx, gz)))
    c = np.stack([.62 + H / 160, .54 + H / 180, .40 + H / 220], -1) * (.25 + .9 * l[..., None]); c[steep > 42] = c[steep > 42] * [1.15, .75, .65]
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for n_, w in ways.items(): d.line([(a - X0, b - Z0) for a, b in w["points"]], fill="#ffe070" if n_ in ROADS else "#ff5040", width=2 if n_ in ROADS else 1)
    for n_, p in PADS.items(): d.text((p[0] - X0 + 5, p[1] - Z0 - 5), n_, fill="white"); d.rectangle([p[0] - p[2] - X0, p[1] - p[3] - Z0, p[0] + p[2] - X0, p[1] + p[3] - Z0], outline="#40a0ff")
    im.save(path)


if __name__ == "__main__": make(sys.argv[sys.argv.index("--picture") + 1] if "--picture" in sys.argv else None)
