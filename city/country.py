#!/usr/bin/env python3
"""The country round Lingzhou: its shape, and where things stand in it.

    tools/godot.sh --headless --script res://nature/make/unbake.gd     the hills as numbers
    python city/country.py [--picture PATH]                            about two minutes
    tools/godot.sh --headless --script res://props/make/bake.gd        the hills, cut
    python city/plan.py                                                puts houses, woods and people on it

Writes art/country: height.bin (a height a metre, gzip of float32, rows from
the north), land, cover and dusk_a/b.webp for the shader, and hands the hills to bake.gd with this rectangle left out. plan.py reads SITES, ROADS
and PATHS from here, and heights through Height.

The mountain is drawn by hand as crests, then worn: water is let run over it
until it has cut its own gullies, loose ground slides to its angle of rest,
and what stays steep is broken into the treads and cliffs of Taihang
limestone (beds a dozen to twenty metres thick, as in nature/make/hills.py).
Paths look for their own way over the result, as feet did.

x east, z south, metres, the street at 0. Needs numpy, scipy, Pillow, numba,
embreex.
"""
import gzip
import heapq
import json
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/country"
# The walkable rectangle in blocks of 64 m, and the town's ground inside it.
X0, Z0, X1, Z1 = -448, -512, 640, 448
TOWN = (-190, -210, 190, 210)

# Crests of Cloud Mountain and the lower hills: x, z, height, and how many
# times its height a slope runs out.
CRESTS = [
    # The summit, west to the crag over the town, and south of it the thunder rock.
    [(418, -124, 121, 1.9), (385, -142, 106, 1.9), (345, -156, 94, 1.9), (310, -160, 84, 1.8), (286, -152, 88, 1.4), (263, -146, 94, 1.3)],
    [(418, -124, 121, 1.9), (400, -111, 108, 1.7)],
    # North-west, down to the spur behind the palace and the wood on its end.
    [(310, -160, 84, 1.8), (296, -206, 72, 1.8), (272, -252, 60, 1.8), (230, -302, 50, 1.9), (180, -342, 43, 2.0), (110, -368, 34, 2.2), (40, -374, 27, 2.3), (-30, -350, 25, 2.2), (-88, -318, 32, 2.0), (-132, -297, 40, 1.8), (-186, -304, 22, 2.2), (-232, -322, 7, 3.0)],
    [(418, -124, 121, 1.9), (450, -160, 106, 1.8), (480, -206, 82, 1.8), (504, -262, 54, 1.9), (522, -320, 28, 2.2), (532, -380, 7, 3.0)],
    [(436, -130, 112, 1.8), (478, -112, 90, 1.7), (522, -96, 63, 1.8), (562, -82, 38, 2.0), (604, -70, 13, 2.6)],
    [(522, -96, 63, 1.8), (504, -66, 52, 1.8), (496, -46, 43, 1.8)],
    [(418, -124, 121, 1.9), (412, -90, 93, 1.8), (405, -60, 66, 1.8), (398, -34, 45, 1.8), (390, -2, 25, 2.2)],
    [(385, -142, 106, 1.9), (352, -92, 70, 1.8), (318, -68, 46, 1.9), (282, -46, 22, 2.3)],
    # A loess knoll with a kiln in its side, and the hill of graves by the south road.
    [(262, 112, 45, 1.75), (277, 125, 41, 1.8), (297, 143, 32, 1.9), (319, 162, 20, 2.1), (340, 178, 8, 3.0)],
    [(54, 318, 48, 1.6), (76, 334, 40, 1.9), (100, 352, 25, 2.4)],
]
# Broad rises of loess under the mountain: x, z, height, half widths.
SWELLS = [(470, 52, 9.5, 95, 72), (345, 0, 3.0, 70, 60), (552, 150, 9.0, 80, 62), (-310, -385, 3.5, 85, 55), (300, 290, 3.0, 130, 60), (-60, 420, 3.0, 130, 60)]
# The foot of the west face: the mountain never stands over a line that rises
# from here by (metres in, height).
FOOT = [(236, 40), (212, -40), (206, -110), (205, -160), (212, -230), (170, -262), (60, -272), (-60, -246), (-140, -236), (-240, -250)]
FACE = [(0, 0), (12, 5), (22, 13), (27, 19), (31, 43), (36, 49), (40, 76), (45, 84), (49, 99), (74, 108), (130, 124), (300, 140)]
# And the same for the sunny side over the farm, which is gentler.
SUNNY = [(660, -40), (560, -14), (505, 14), (455, 6), (400, 14), (330, -8), (270, -16), (214, -24)]
SLOPE = [(0, 0), (15, 5), (35, 20), (57, 41), (90, 63), (130, 100), (200, 140), (400, 200)]

# Flat places: x, z, half width and half depth, yaw, height over the sea of
# streets (None: as the ground lies), and how steep its edges may be.
PADS = dict(
    farm=(431, 60, 16.5, 15.5, 0.0, None), farm_store=(462, 48, 6, 5, 0.0, None), farm_field=(452, 104, 19, 9, 0.08, None),
    hamlet=(330, 21, 13, 9, 0.0, None), shrine=(286, 1.5, 3, 3, 0.0, None),
    hermitage=(480, -152, 9.5, 9, 0.0, 64.0), graves=(490, 112, 8, 8, 0.0, None), old_graves=(86, 372, 11, 9, 0.0, None), kiln=(289, 82, 6, 5, 0.6, None),
    levy=(216, 0, 9, 8, 0.0, None),
    # The lip a rifle lies on: yaw is the way it looks, +z before turning.
    thunder_rock=(400, -111, 1.8, 1.5, -1.51, 105.5), eagle_ledge=(261, -146, 1.8, 1.5, -1.12, 91.0), farm_ledge=(495, -45, 1.8, 1.5, -.56, None),
    kiln_knoll=(260, 111, 1.8, 1.5, -1.95, None), west_wood=(-132, -296, 1.8, 1.5, .1, None), grave_hill=(52, 317, 1.8, 1.5, -2.8, None))
for name, x, z in (("a", 312, 6), ("b", 334, 4), ("c", 350, 14), ("d", 310, 34), ("e", 330, 40), ("f", 352, 36)): PADS["cottage_" + name] = (x, z, 6.0, 4.5, 0.0, None)

CAVE = (468.4, -147.6)          # its middle; it looks east over the platform

# Cart roads by their bends: half width, depth they have worn, points.
ROADS = dict(
    east_road=(2.3, .12, [(186, 0), (214, 0), (240, 3), (268, 9), (298, 13), (322, 20), (346, 25), (372, 38), (396, 62), (414, 82), (446, 88), (486, 96), (520, 100), (560, 96), (604, 98), (640, 100)]),
    south_road=(2.6, .15, [(0, 206), (0, 236), (-8, 262), (-24, 296), (-32, 340), (-30, 390), (-36, 448)]),
    moat_track=(1.5, .06, [(0, 218), (100, 218), (184, 218), (198, 204), (199, 100), (199, 0), (199, -100), (199, -200), (186, -219), (60, -221), (-60, -221), (-184, -219), (-199, -204), (-199, 0), (-199, 204), (-184, 218), (0, 218)]),
    farm_lane=(1.3, .1, [(437, 76), (436, 88)]),
    ferry_lane=(1.4, .1, [(187, 90), (199, 92)]),
    # Sunken lanes: carts and rain take a loess track down a hand a century.
    west_lane=(1.6, 1.3, [(-199, 40), (-240, 52), (-300, 58), (-360, 90), (-448, 104)]),
    storm_lane=(1.3, .1, [(486, 96), (505, 106), (518, 124), (540, 138), (566, 160)]),
)
# Footpaths that find their own way between these, a man and a load wide.
PATHS = dict(
    mountain=[(447, 75), (470, 20), (508, -26), (520, -86), (487, -147)],
    summit=[(476, -145), (424, -128), "thunder_rock"],
    crest=["thunder_rock", (352, -150), (306, -160), (284, -154), "eagle_ledge"],
    spur=[(306, -160), (296, -206), (230, -302), (110, -366), (-30, -350), "west_wood"],
    farm_watch=["off mountain", "farm_ledge"],
    kiln=[(298, 13), "kiln", (318, 122), (326, 160), (297, 143), "kiln_knoll"],
    graves=[(-12, 268), (40, 376), "old_graves", (116, 350), (112, 322), (84, 334), "grave_hill"],
    dead=[(503, 105), "graves"],
    wood=[(-150, -221), (-160, -262), "west_wood"],
)
# A loess gully, cut down with upright sides: floor height, half width, points.
GULLIES = [dict(name="storm_field", floor=(3.2, 7.4), wide=4.5, points=[(636, 206), (600, 188), (566, 160), (540, 138), (518, 126)]),
           dict(name="side", floor=(5.0, 8.4), wide=2.2, points=[(566, 160), (576, 132), (580, 112)])]


class Height:
    """The ground as the game has it: triangles over a grid of a metre."""
    def __init__(self, path=OUT / "height.bin"):
        self.h = np.frombuffer(gzip.decompress(Path(path).read_bytes()), np.float32).reshape(Z1 - Z0 + 1, X1 - X0 + 1)

    def __call__(self, x, z):
        if TOWN[0] < x < TOWN[2] and TOWN[1] < z < TOWN[3]: return 0.0
        i, j = min(max(x - X0, 0), X1 - X0 - 1e-6), min(max(z - Z0, 0), Z1 - Z0 - 1e-6)
        a, b = int(i), int(j); u, v = i - a, j - b; h = self.h
        # The diagonal runs from +x to +z, as Godot's height map has it.
        if u + v <= 1: return float(h[b, a] + (h[b, a + 1] - h[b, a]) * u + (h[b + 1, a] - h[b, a]) * v)
        return float(h[b + 1, a + 1] + (h[b + 1, a] - h[b + 1, a + 1]) * (1 - u) + (h[b, a + 1] - h[b + 1, a + 1]) * (1 - v))

    def slope(self, x, z, d=1.5):
        return math.hypot(self(x + d, z) - self(x - d, z), self(x, z + d) - self(x, z - d)) / (2 * d)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


# ------------------------------------------------------------------- shape
def make(picture=None):
    import numba
    from scipy import ndimage
    from scipy.spatial import cKDTree
    from PIL import Image
    sys.path[:0] = [str(ROOT / "nature/make"), str(ROOT / "props/make")]
    import hills
    import mesh

    V, F = read_hills()
    edge = border(V, F)

    def fractal(x, z, wave, seed, octaves=4):
        out, much = 0, 1.0
        for k in range(octaves):
            out = out + much * hills.noise((x + 37 * k) / wave, (z - 91 * k) / wave, seed + k); wave, much = wave / 2.03, much * .5
        return out

    # ---- by hand, at two metres
    c = 2
    gx, gz = np.meshgrid(np.arange(X0, X1 + 1, c, dtype=np.float32), np.arange(Z0, Z1 + 1, c, dtype=np.float32))
    wx, wz = gx + fractal(gx, gz, 95, 3) * 9, gz + fractal(gx, gz, 95, 9) * 9
    def risen(crests):
        env = np.zeros_like(gx)
        for crest in crests:
            for (ax, az, ah, ak), (bx, bz, bh, bk) in zip(crest[:-1], crest[1:]):
                dx, dz = bx - ax, bz - az; t = np.clip(((wx - ax) * dx + (wz - az) * dz) / (dx * dx + dz * dz), 0, 1)
                d = np.hypot(wx - ax - dx * t, wz - az - dz * t); h = ah + (bh - ah) * t; k = ak + (bk - ak) * t
                env = np.maximum(env, h * np.clip(1 - np.maximum(d - 4, 0) / (h * k), 0, 1) ** 1.45)
        # Crests meet in saddles and hollows, not in creases.
        return ndimage.gaussian_filter(env, 3.0)
    env = risen(CRESTS[:8])
    d, side = beside(gx, gz, FOOT)
    inside = np.where(side > 0, d, -d) + fractal(gx, gz, 40, 21, 3) * 4
    face = np.interp(inside, *zip(*FACE))
    env = np.minimum(env, np.where(inside < 0, 0, face))
    d, side = beside(gx, gz, SUNNY); inside = np.where(side > 0, d, -d) + fractal(gx, gz, 60, 23, 3) * 7
    env = np.minimum(env, np.where((inside < 0) & (gx > 200), 0, np.interp(inside, *zip(*SLOPE))))
    env = np.maximum(env, risen(CRESTS[8:]))
    base = np.zeros_like(env)
    for x, z, h, a, b in SWELLS: base += h * np.exp(-((wx - x) / a) ** 2 - ((wz - z) / b) ** 2)
    base += fractal(gx, gz, 170, 31, 3) * .55 + .5
    outer = np.minimum.reduce([gx - X0, X1 - gx, gz - Z0, Z1 - gz])
    town = np.hypot(np.maximum(np.maximum(TOWN[0] - gx, gx - TOWN[2]), 0), np.maximum(np.maximum(TOWN[1] - gz, gz - TOWN[3]), 0))
    keep = smooth(4, 34, town) * smooth(0, 80, outer)
    h = (np.maximum(env, 0) + base) * keep

    # ---- worn
    h = rain(h.astype(np.float64), c, numba).astype(np.float32)
    # It rises slowly from the moat, but for the foot of the crag.
    gentle = smooth(-70, -24, gz)
    h = h * (smooth(2, 20, town) * (1 - gentle) + smooth(6, 66, town) * gentle) * smooth(0, 60, outer)

    # ---- at one metre, with its beds of rock
    x, z = np.meshgrid(np.arange(X0, X1 + 1, dtype=np.float32), np.arange(Z0, Z1 + 1, dtype=np.float32))
    H = ndimage.zoom(h, ((x.shape[0]) / h.shape[0], x.shape[1] / h.shape[1]), order=3, grid_mode=False, mode="nearest").astype(np.float32)
    big = ndimage.gaussian_filter(H, 5); gz_, gx_ = np.gradient(big); steep = np.hypot(gx_, gz_)
    limestone = smooth(9, 26, big) * (1 - near(x, z, 262, 112, 60, 100)) * (1 - near(x, z, 60, 330, 70, 110))
    ledge = 15.0; wander = fractal(x, z, 120, 41, 3) * 6 + (x * .035 - z * .02)
    t = (H + wander) / ledge; f = t - np.floor(t)
    H = H + (smooth(.34, .66, f) - f) * ledge * .78 * smooth(.42, .85, steep) * limestone
    small = 3.1; t = (H + wander * .5 + fractal(x, z, 19, 47, 3) * 1.1) / small; f = t - np.floor(t)
    H = H + (smooth(.30, .70, f) - f) * small * .55 * smooth(.6, 1.1, steep) * limestone
    H = H + (fractal(x, z, 9, 51, 3) * .42 + np.abs(fractal(x, z, 23, 57, 2)) * -1.1) * smooth(.45, .95, steep) * limestone
    H = H + fractal(x, z, 26, 61, 3) * .22 * smooth(.08, .3, steep)
    # Terraces: a level tread and a bank of raw loess, wherever a plough can go.
    rise = 1.9; farmed = smooth(.05, .10, steep) * (1 - smooth(.42, .55, steep)) * (1 - smooth(.25, .6, limestone))
    bent = big + fractal(x, z, 140, 71, 2) * .8
    t = bent / rise; f = t - np.floor(t)
    H = H + (smooth(.72, 1.0, f) - f) * rise * .92 * farmed

    out1 = np.minimum.reduce([x - X0, X1 - x, z - Z0, Z1 - z])
    H *= smooth(0, 40, out1)
    # Meet the hills at the outer edge.
    H += edge(x, z) * (1 - smooth(0, 220, out1))
    town1 = np.hypot(np.maximum(np.maximum(TOWN[0] - x, x - TOWN[2]), 0), np.maximum(np.maximum(TOWN[1] - z, z - TOWN[3]), 0))
    H *= smooth(0, 16, town1)

    # ---- gullies, flat places, roads
    for g in GULLIES:
        p = trace(g["points"], 1.0); n = len(p); w = cKDTree(p)
        d, i = w.query(np.stack([x.ravel(), z.ravel()], 1), distance_upper_bound=40); d, i = d.reshape(x.shape), np.minimum(i, n - 1).reshape(x.shape)
        floor = g["floor"][0] + (g["floor"][1] - g["floor"][0]) * i / n + fractal(x, z, 14, 81, 2) * .2
        wide = g["wide"] * (1 - .55 * i / n) + fractal(x, z, 17, 83, 2) * 1.2
        cut = floor + np.maximum(d - wide, 0) * 2.6 + np.clip(d / 6, 0, 1) ** 2 * .3
        H = np.where(d < 40, np.minimum(H, cut), H)

    levels = {}
    def pad(name, H, reach=45):
        px, pz, a, b, yaw, y = PADS[name]
        c_, s_ = math.cos(yaw), math.sin(yaw); u, v = (x - px) * c_ - (z - pz) * s_, (x - px) * s_ + (z - pz) * c_
        d = np.hypot(np.maximum(np.abs(u) - a, 0), np.maximum(np.abs(v) - b, 0))
        if name not in levels: levels[name] = float(np.median(H[d < .7])) if y is None else y
        y = levels[name]
        up, down = (.6, 1.9) if name in PERCHES else (1.9, 1.3) if name == "hermitage" else (.7, .7)
        rough = 1 + fractal(x, z, 19, 87, 2) * .22 * smooth(0, 4, d) if name in PERCHES or name == "hermitage" else 1
        return np.where(d < reach, np.clip(H, y - down * d * rough, y + up * d * rough), H)
    for name in PADS: H = pad(name, H)

    ways = {}
    def rest(p, y, m):
        """A way lies level across a flat place, and climbs to it no steeper than elsewhere."""
        for q, (px, pz, a, b, yaw, _) in PADS.items():
            c_, s_ = math.cos(yaw), math.sin(yaw); u, v = (p[:, 0] - px) * c_ - (p[:, 1] - pz) * s_, (p[:, 0] - px) * s_ + (p[:, 1] - pz) * c_
            w = smooth(0, 5, np.hypot(np.maximum(np.abs(u) - a, 0), np.maximum(np.abs(v) - b, 0))); y = levels[q] * (1 - w) + y * w
            if (w < .01).any(): away = m * np.abs(np.arange(len(p))[:, None] - np.nonzero(w < .01)[0][None]).min(1); y = np.clip(y, levels[q] - away, levels[q] + away)
        return y
    def tread(H, p, y, half, up=1.25, down=1.1, worn=0.0):
        w = cKDTree(p); d, i = w.query(np.stack([x.ravel(), z.ravel()], 1), distance_upper_bound=30)
        d, i = d.reshape(x.shape), np.minimum(i, len(p) - 1).reshape(x.shape); q = ndimage.gaussian_filter1d(y, 2)[i]; half = np.broadcast_to(half, len(p))[i]
        e = np.maximum(d - half, 0)
        return np.where(d < 30, np.clip(H, q - worn - down * e, q - worn + up * e), H)
    for name, (half, worn, points) in ROADS.items():
        p = trace(points, .5, 6); y = profile(sample(H, p), .5, .10, 9)
        if name in ("moat_track", "ferry_lane"): y = np.minimum(y, .6) * 0 + np.clip(y, -.1, .5)
        y = rest(p, y, .06) if name in ("east_road", "farm_lane") else y
        ways[name] = dict(half=half, points=p, y=y - worn); H = tread(H, p, y, half, worn=worn, up=3.0 if worn > .4 else 1.0, down=.6)
    for name, points in PATHS.items():
        if str(points[0]).startswith("off "):        # leaves another path where that comes nearest
            q = ways[points[0][4:]]["points"]; g = PADS[points[1]]; points = [tuple(q[np.argmin(np.hypot(q[:, 0] - g[0], q[:, 1] - g[1]))])] + points[1:]
        points = [PADS[q][:2] if isinstance(q, str) else q for q in points]
        p = climb(H, points, numba); y = profile(sample(H, p), .5, .36, 7)
        # A landing where it turns back on itself.
        a = np.arctan2(*np.gradient(ndimage.gaussian_filter1d(p, 2, axis=0), axis=0).T); a = np.unwrap(a); k = 8
        bend = np.zeros(len(p)); bend[k:-k] = np.abs(a[2 * k:] - a[:-2 * k]); turn = ndimage.gaussian_filter1d(ndimage.maximum_filter1d(smooth(1.2, 2.2, bend), 15), 2)
        y = ndimage.gaussian_filter1d(y * (1 - turn) + ndimage.uniform_filter1d(y, 19, mode="nearest") * turn, 2, mode="nearest")
        y = rest(p, y, .19)
        ways[name] = dict(half=.95 + .9 * turn, points=p, y=y); H = tread(H, p, y, ways[name]["half"] + .5)
        L = len(p) * .5; print(f"path {name}: {L:.0f} m, {y[0]:.1f} to {y[-1]:.1f}, steepest {np.degrees(np.arctan(np.abs(np.gradient(y, .5)).max())):.0f} degrees")
    # Each way was cut through the one before. All together, only as wide as
    # they are, and the flat places over that.
    p, q, r = (np.concatenate([np.broadcast_to(w[k], len(w["y"])) if k == "half" else w[k] for w in ways.values()]) for k in ("points", "y", "half"))
    band = np.zeros(x.shape, bool); band[np.clip(np.round(p[:, 1]).astype(int) - Z0, 0, x.shape[0] - 1), np.clip(np.round(p[:, 0]).astype(int) - X0, 0, x.shape[1] - 1)] = True
    band = ndimage.binary_dilation(band, iterations=8); d, i = cKDTree(p).query(np.stack([x[band], z[band]], 1), k=28)
    # In the crook of a bend the ground is what lies between both legs.
    w = np.exp(-((d - d[:, :1]) / 1.1) ** 2); lift = (q[i] * w).sum(1) / w.sum(1); e = np.maximum(d[:, 0] - r[i[:, 0]] - .5, 0); H = H.copy()
    H[band] = np.where(d[:, 0] < 6, np.clip(H[band], lift - 1.0 * e, lift + 1.2 * e), H[band])
    for name in PADS: H = pad(name, H, 1.2)

    # The half-cave behind the hermitage is a shell of its own (city/kit/farm.py):
    # a floor inside it, and the hill laid against its sides and back.
    cx, cz = CAVE; dx = np.maximum(np.maximum(cx - 3.0 - x, x - cx - 3.0), 0); d = np.hypot(dx, np.maximum(np.abs(z - cz) - 3.0, 0)); y = levels["hermitage"]
    H = np.where(d <= .01, y - .06, H); H = np.where((d > .01) & (d < 9) & (x < cx + 1.6), np.maximum(H, y + np.minimum(d * 3.6, 4.4)), H)

    # The two borders, last and exactly.
    H *= smooth(0, 3, town1); H = np.where(town1 <= 0, 0, H)
    k = out1 < 1; H[k] = edge(x, z)[k]
    H = np.round(H * 256) / 256
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "height.bin").write_bytes(gzip.compress(H.astype("<f4").tobytes(), 9, mtime=0))
    (OUT / "ways.json").write_text(json.dumps({n: dict(half=float(np.min(w["half"])), points=[[round(float(a), 1), round(float(q), 2), round(float(b), 1)] for (a, b), q in list(zip(w["points"], w["y"]))[::4]]) for n, w in ways.items()}, separators=(",", ":")) + "\n")
    print("heights", H.min(), H.max(), "height.bin", (OUT / "height.bin").stat().st_size // 1024, "kB", {k: round(v, 1) for k, v in levels.items()})
    maps(H, x, z, ways, fractal, limestone, town1, out1)
    cut_hills(V, F, mesh, hills)
    if picture: shade(H, picture, ways)


PERCHES = ("thunder_rock", "eagle_ledge", "farm_ledge", "kiln_knoll", "west_wood", "grave_hill")


def near(x, z, a, b, r0, r1): return 1 - smooth(r0, r1, np.hypot(x - a, z - b))


def trace(points, step, round_=0):
    """Even points along a line, its corners rounded."""
    from scipy import ndimage
    p = np.array([q[:2] for q in points], float); L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    t = np.linspace(0, L[-1], int(L[-1] / step) + 1); q = np.stack([np.interp(t, L, p[:, 0]), np.interp(t, L, p[:, 1])], 1)
    if round_:
        a, b = q[0].copy(), q[-1].copy(); q = ndimage.gaussian_filter1d(q, round_ / step, axis=0, mode="nearest")
        w = np.clip(np.minimum(t, t[-1] - t) / (2 * round_), 0, 1)[:, None]; o = np.stack([np.interp(t, L, p[:, 0]), np.interp(t, L, p[:, 1])], 1); q = o * (1 - w) + q * w
    return q


def beside(x, z, line):
    """Metres to a line, and on which side: over 0 to the left of its run."""
    best, side = np.full(x.shape, 1e9, np.float32), np.zeros(x.shape, np.float32)
    for (ax, az), (bx, bz) in zip(line[:-1], line[1:]):
        dx, dz = bx - ax, bz - az; t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        d = np.hypot(x - ax - dx * t, z - az - dz * t); s = (x - ax) * -dz + (z - az) * dx
        side = np.where(d < best, s, side); best = np.minimum(best, d)
    return best, side


def sample(H, p):
    from scipy import ndimage
    return ndimage.map_coordinates(H, [p[:, 1] - Z0, p[:, 0] - X0], order=1, mode="nearest")


def profile(y, step, most, soft):
    """Heights along a way, eased, and nowhere steeper than `most`."""
    from scipy import ndimage
    a, b = y[0], y[-1]; y = ndimage.gaussian_filter1d(y, soft / step, mode="nearest"); t = np.arange(len(y)) * step
    w = np.exp(-t / 6); y = y + (a - y[0]) * w + (b - y[-1]) * w[::-1]
    lo = np.array(y); hi = np.array(y); m = most * step
    for i in range(1, len(y)): lo[i] = max(lo[i], lo[i - 1] - m); hi[i] = min(hi[i], hi[i - 1] + m)
    for i in range(len(y) - 2, -1, -1): lo[i] = max(lo[i], lo[i + 1] - m); hi[i] = min(hi[i], hi[i + 1] + m)
    return (lo + hi) / 2


def climb(H, points, numba):
    """A path between points as feet would make it: over ground of four metres
    a step, where going steeper than one in six costs more than going round."""
    from scipy import ndimage
    q = 3; G = ndimage.gaussian_filter(H, 2.0)[::q, ::q].astype(np.float64)
    out = []
    for a, b in zip(points[:-1], points[1:]):
        s = (round((a[1] - Z0) / q), round((a[0] - X0) / q)); e = (round((b[1] - Z0) / q), round((b[0] - X0) / q))
        way = _seek(G, s, e, float(q)); p = np.stack([way[:, 1] * q + X0, way[:, 0] * q + Z0], 1).astype(float)
        p[0], p[-1] = a[:2], b[:2]; out.append(p if not out else p[1:])
    p = np.concatenate(out)
    # Out to a bend and back over the same ground: cut across.
    keep, i = [0], 0
    while i < len(p) - 1:
        near_ = [j for j in range(i + 2, min(i + 26, len(p))) if np.hypot(*(p[j] - p[i])) < 1.6 * q]
        i = near_[-1] if near_ else i + 1; keep.append(i)
    p = p[keep]; L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    t = np.linspace(0, L[-1], int(L[-1] / .5) + 1); r = np.stack([np.interp(t, L, p[:, k]) for k in (0, 1)], 1)
    s = ndimage.gaussian_filter1d(r, 5, axis=0, mode="nearest"); w = np.clip(np.minimum(t, t[-1] - t) / 5, 0, 1)[:, None]
    p = r * (1 - w) + s * w; L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))]); t = np.linspace(0, L[-1], int(L[-1] / .5) + 1)
    return np.stack([np.interp(t, L, p[:, k]) for k in (0, 1)], 1)


try:
    import numba as _nb
    jit = _nb.njit(cache=False)
except ImportError:
    jit = lambda f: f                     # plan.py needs only Height


@jit
def _seek(G, s, e, cell):
    n, m = G.shape; far = np.full((n, m), 1e18); back = np.full((n, m), -1, np.int64)
    steps = [(a, b) for a in range(-3, 4) for b in range(-3, 4) if (a or b) and (abs(a) + abs(b) == 1 or abs(a) == 1 and abs(b) in (1, 2, 3) or abs(b) == 1 and abs(a) in (2, 3) or abs(a) == 2 and abs(b) == 3 or abs(a) == 3 and abs(b) == 2)]
    heap = [(0.0, s[0] * m + s[1])]; far[s[0], s[1]] = 0
    while heap:
        c, k = heapq.heappop(heap); i, j = k // m, k % m
        if c > far[i, j]: continue
        if i == e[0] and j == e[1]: break
        for a, b in steps:
            u, v = i + a, j + b
            if u < 0 or v < 0 or u >= n or v >= m: continue
            d = cell * (a * a + b * b) ** .5; g = abs(G[u, v] - G[i, j]) / d
            # Ground that falls away beside the way is worth a detour too.
            lean = 0.0
            if 0 < u < n - 1 and 0 < v < m - 1: lean = ((G[u + 1, v] - G[u - 1, v]) ** 2 + (G[u, v + 1] - G[u, v - 1]) ** 2) ** .5 / (2 * cell)
            w = c + d * (1 + (g / .17) ** 2 + (max(0.0, g - .30) * 14) ** 2 + (lean / .8) ** 3)
            if w < far[u, v]: far[u, v] = w; back[u, v] = k; heapq.heappush(heap, (w, u * m + v))
    out = [(e[0], e[1])]; k = back[e[0], e[1]]
    while k >= 0: out.append((k // m, k % m)); k = back[k // m, k % m]
    return np.array(out[::-1])


@jit
def _drops(h, n_drops, seed, hard):
    n, m = h.shape; np.random.seed(seed)
    for _ in range(n_drops):
        x, y = np.random.random() * (m - 3) + 1, np.random.random() * (n - 3) + 1
        i, j = int(y), int(x)
        if h[i, j] < 2.5: continue
        dx = dy = 0.0; v, water, load = 1.0, 1.0, 0.0
        for _ in range(110):
            i, j = int(y), int(x); u, w = x - j, y - i
            a, b, c, d = h[i, j], h[i, j + 1], h[i + 1, j], h[i + 1, j + 1]
            gx = (b - a) * (1 - w) + (d - c) * w; gy = (c - a) * (1 - u) + (d - b) * u
            at = a * (1 - u) * (1 - w) + b * u * (1 - w) + c * (1 - u) * w + d * u * w
            dx, dy = dx * .3 - gx * .7, dy * .3 - gy * .7; s = (dx * dx + dy * dy) ** .5
            if s < 1e-9: break
            dx /= s; dy /= s; x += dx; y += dy
            if x < 1 or y < 1 or x >= m - 2 or y >= n - 2: break
            k, l = int(y), int(x); p, q = x - l, y - k
            to = h[k, l] * (1 - p) * (1 - q) + h[k, l + 1] * p * (1 - q) + h[k + 1, l] * (1 - p) * q + h[k + 1, l + 1] * p * q
            fall = to - at; hold = max(-fall, .02) * v * water * 5.0
            if load > hold or fall > 0:
                drop = min(fall, load) if fall > 0 else (load - hold) * .25
                load -= drop
                h[i, j] += drop * (1 - u) * (1 - w); h[i, j + 1] += drop * u * (1 - w); h[i + 1, j] += drop * (1 - u) * w; h[i + 1, j + 1] += drop * u * w
            else:
                take = min((hold - load) * .28, -fall) * hard[i, j]
                load += take
                for e in range(-1, 3):
                    for f in range(-1, 3):
                        r = max(0.0, 1.9 - ((e - w) ** 2 + (f - u) ** 2) ** .5)
                        if 0 <= i + e < n and 0 <= j + f < m: h[i + e, j + f] -= take * r / 7.6
            v = (max(0.0, v * v - fall * 1.0)) ** .5; water *= .985
    return h


@jit
def _slide(h, cell, rest, rounds):
    n, m = h.shape
    for _ in range(rounds):
        for i in range(1, n - 1):
            for j in range(1, m - 1):
                for a, b in ((0, 1), (1, 0), (1, 1), (1, -1)):
                    d = cell * (a * a + b * b) ** .5; g = h[i, j] - h[i + a, j + b]; most = rest[i, j] * d
                    if g > most: k = (g - most) * .22; h[i, j] -= k; h[i + a, j + b] += k
                    elif -g > most: k = (-g - most) * .22; h[i, j] += k; h[i + a, j + b] -= k
    return h


def rain(h, cell, numba):
    from scipy import ndimage
    was = h.copy(); g = np.hypot(*np.gradient(h, cell))
    soft = np.clip(.35 + 1.2 * (1 - smooth(20, 60, h)), .35, 1.1)
    for k in range(3): h = _drops(h, 60000, 5 + k, soft); h = _slide(h, float(cell), 1.0 + 1.4 * smooth(.5, 1.1, g), 3)
    # The crests are hard: they give way by a sixth at the most.
    cut = was - h; most = 1.5 + .15 * was; h = was - np.where(cut > 0, most * np.tanh(cut / most), cut)
    print("rain took up to", round(float((was - h).max()), 1), "m and left up to", round(float((h - was).max()), 1), "m")
    return ndimage.gaussian_filter(h, .5)


# ------------------------------------------------------------------- the hills
def read_hills():
    f = open(ROOT / "art/.src/hills.bin", "rb"); V, F, n = [], [], 0
    for _ in range(int(np.fromfile(f, np.uint32, 1)[0])):
        a, b = np.fromfile(f, np.uint32, 2); V.append(np.fromfile(f, np.float32, a * 3).reshape(-1, 3)); F.append(np.fromfile(f, np.int32, b).reshape(-1, 3) + n); n += a
    return np.concatenate(V), np.concatenate(F)


def border(V, F):
    """The hills' own height on the edge of this rectangle, by the nearest side."""
    from embreex import rtcore_scene as rtcs
    from embreex.mesh_construction import TriangleMesh
    T = V[F].astype(np.float32); T = T[(np.abs(T[..., 0]).min(1) < 1500) & (np.abs(T[..., 2]).min(1) < 1500)]
    scene = rtcs.EmbreeScene(); TriangleMesh(scene, T); e = .02
    def line(x, z):
        o = np.stack([x, np.full(x.shape, 500.0), z], 1).astype(np.float32); d = np.tile(np.float32([0, -1, 0]), (len(o), 1))
        r = scene.run(o, d, dists=np.full(len(o), 2000, np.float32), output=True); assert (r["primID"] >= 0).all()
        return 500 - r["tfar"]
    xs, zs = np.arange(X0, X1 + 1, dtype=float), np.arange(Z0, Z1 + 1, dtype=float)
    xs_, zs_ = np.clip(xs, X0 + .01, X1 - .01), np.clip(zs, Z0 + .01, Z1 - .01)
    n, s = line(xs_, np.full(xs.shape, Z0 - e)), line(xs_, np.full(xs.shape, Z1 + e)); w, o = line(np.full(zs.shape, X0 - e), zs_), line(np.full(zs.shape, X1 + e), zs_)
    print("the hills at this edge", round(float(min(map(np.min, (n, s, w, o)))), 2), "to", round(float(max(map(np.max, (n, s, w, o)))), 2))
    def at(x, z):
        i, j = (x - X0).astype(int), (z - Z0).astype(int); d = np.stack([z - Z0, Z1 - z, x - X0, X1 - x]) + 1e-3; k = 1 / d ** 3
        return ((n[i] * k[0] + s[i] * k[1] + w[j] * k[2] + o[j] * k[3]) / k.sum(0)).astype(np.float32)
    return at


def cut_hills(V, F, mesh, hills):
    hills.TOWN = (X0, Z0, X1, Z1); V, F = hills.outside(V.astype(np.float32), F)
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])[:, 1]; F[n > 0] = F[n > 0][:, ::-1]; F = F[np.abs(n) > 1e-3]
    mid = V[F].mean(1); where = (np.degrees(np.arctan2(mid[:, 0], -mid[:, 2])) % 360 // 30).astype(int); surfaces = []
    for k in range(12):
        f = F[where == k]; use, f = np.unique(f, return_inverse=True); surfaces.append(dict(name=f"bearing_{k * 30}", vertex=V[use], index=f.ravel()))
    mesh.write("hills", "hills", surfaces, lods=False, compress=False, flat=True); print("hills left", len(F), "triangles")


# ------------------------------------------------------------------- pictures
def maps(H, x, z, ways, fractal, limestone, town, outer):
    """What the shader reads: land (normal x and z, sky seen, rock), cover
    (wood, ploughland, trodden, scree) and the skyline toward the winter sun."""
    from scipy import ndimage
    from scipy.spatial import cKDTree
    from PIL import Image
    gz, gx = np.gradient(H); n = 1 / np.sqrt(1 + gx * gx + gz * gz); steep = np.hypot(gx, gz)
    def skyline(G, dx, dz, steps, cell):
        top = np.zeros_like(G); pad = int(max(steps)) + 2; P = np.pad(G, pad, mode="edge")
        for d in steps:
            i, j = dz * d, dx * d; a, b = int(np.floor(i)), int(np.floor(j)); u, v = i - a, j - b
            cut = lambda p, q: P[pad + p:pad + p + G.shape[0], pad + q:pad + q + G.shape[1]]
            g = (cut(a, b) * (1 - v) + cut(a, b + 1) * v) * (1 - u) + (cut(a + 1, b) * (1 - v) + cut(a + 1, b + 1) * v) * u
            top = np.maximum(top, (g - G - .5) / (d * cell))
        return np.arctan(top)
    half = ndimage.gaussian_filter(H, 1.0)[::2, ::2]
    sky = np.mean([np.cos(skyline(half, math.sin(a), math.cos(a), [1.5, 3, 5, 8, 13, 21, 34, 55], 2)) ** 2 for a in np.arange(12) / 12 * 2 * np.pi], 0)
    fine = np.mean([np.cos(skyline(H, math.sin(a), math.cos(a), [1, 2, 3, 5], 1)) ** 2 for a in np.arange(8) / 8 * 2 * np.pi], 0)
    up = lambda a: ndimage.zoom(a, (H.shape[0] / a.shape[0], H.shape[1] / a.shape[1]), order=1, grid_mode=False, mode="nearest")
    sky = np.minimum(up(sky), fine * .5 + .5 * up(sky))
    dusk = np.stack([up_ for up_ in (skyline(half, math.sin(math.radians(b)), -math.cos(math.radians(b)), [1, 2, 3, 4.5, 6.5, 9, 13, 18, 25, 35, 50, 70, 100, 140, 200], 2) for b in (116, 125, 136, 152, 208, 224, 234, 243))], -1)

    wobble = fractal(x, z, 31, 91, 3)
    rock = smooth(.78, 1.12, steep + wobble * .12) * limestone
    worn = np.zeros_like(H); clear = np.full_like(H, 99)
    for name, w in ways.items():
        d, _ = cKDTree(w["points"]).query(np.stack([x.ravel(), z.ravel()], 1), distance_upper_bound=12); d = np.minimum(d, 99).reshape(H.shape); half = float(np.min(w["half"])); clear = np.minimum(clear, d - half)
        worn = np.maximum(worn, 1 - smooth(half * .75, half * 1.5 + .4, d + wobble * .35))
    kept = np.full_like(H, 99); trod = dict(farm=1, hamlet=.9, levy=.9, hermitage=.7, kiln=.9, farm_store=.8, shrine=.7, graves=.35, old_graves=.25)
    for name, (px, pz, a, b, yaw, _) in PADS.items():
        c, s = math.cos(yaw), math.sin(yaw); u, v = (x - px) * c - (z - pz) * s, (x - px) * s + (z - pz) * c
        d = np.hypot(np.maximum(np.abs(u) - a, 0), np.maximum(np.abs(v) - b, 0))
        if name != "farm_field": kept = np.minimum(kept, d - (7 if name.startswith(("cottage", "hamlet", "farm")) else 0))
        much = trod.get(name, .8 if name.startswith("cottage") else .5 if name in PERCHES else 0); worn = np.maximum(worn, much * (1 - smooth(-.5, 4, d + wobble * 1.5)))
    wide = ndimage.gaussian_filter(H, 7); hilly = ndimage.gaussian_filter(steep, 5)
    patch = fractal(x, z, 62, 95, 3)
    mountain = smooth(14, 26, wide + patch * 7) * smooth(.12, .3, hilly) + smooth(.32, .5, hilly) * smooth(6, 12, wide)
    wood = np.clip(mountain, 0, 1) * smooth(-.55, .25, patch + .25 * (1 - limestone) * -1 + .12)
    wood *= 1 - near(x, z, 262, 112, 40, 95) * .75
    wood *= smooth(.5, 3.5, clear) * smooth(1, 6, kept) * (1 - rock * .8)
    field = (1 - smooth(.16, .26, hilly)) * (1 - np.clip(wood * 1.6, 0, 1)) * smooth(1.0, 2.6, clear) * smooth(1, 5, kept) * smooth(9, 15, town)
    field = np.maximum(field, smooth(.05, .1, hilly) * (1 - smooth(.42, .55, hilly)) * (1 - limestone) * (1 - smooth(.3, .5, steep)) * smooth(1, 2.6, clear) * smooth(1, 5, kept) * smooth(9, 15, town) * (1 - np.clip(wood * 1.6, 0, 1)))
    # Scree lies under cliffs and in the beds of the gullies.
    under = ndimage.gaussian_filter(np.roll(rock, 0), 6); low = np.clip((ndimage.gaussian_filter(H, 5) - H) * .8, 0, 1)
    scree = np.clip(under * 1.6 * (1 - rock) + low * smooth(.2, .5, hilly) * limestone * .8, 0, 1) * smooth(.15, .4, steep + .2 * low)
    for g in GULLIES:
        d, _ = cKDTree(trace(g["points"], 1.0)).query(np.stack([x.ravel(), z.ravel()], 1), distance_upper_bound=12); d = np.minimum(d, 99).reshape(H.shape)
        field *= smooth(g["wide"] + 3, g["wide"] + 9, d); wood *= smooth(3, 7, d)
    byte = lambda *c: (np.clip(np.stack(c, -1), 0, 1) * 255 + .5).astype(np.uint8)
    def save(a, name): Image.fromarray(a).save(OUT / name, lossless=False, quality=93, alpha_quality=93, method=5, exact=True)
    save(byte(-gx * n * .5 + .5, -gz * n * .5 + .5, sky, rock), "land.webp"); save(byte(wood, field, worn, scree), "cover.webp")
    save(byte(*np.moveaxis(np.sqrt(dusk[..., :4] / 1.2), -1, 0)), "dusk_a.webp"); save(byte(*np.moveaxis(np.sqrt(dusk[..., 4:] / 1.2), -1, 0)), "dusk_b.webp")
    import hills
    for name in ("land", "cover", "dusk_a", "dusk_b"): hills.importer(OUT / f"{name}.webp")
    print("pictures", [(OUT / f"{n}.webp").stat().st_size // 1024 for n in ("land", "cover", "dusk_a", "dusk_b")], "kB")


def shade(H, path, ways):
    from PIL import Image, ImageDraw
    gz, gx = np.gradient(H); n = np.stack([-gx, np.ones_like(H), -gz], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    s = np.array([-.6, .55, -.58]); s /= np.linalg.norm(s); l = np.clip(n @ s, 0, 1)
    steep = np.degrees(np.arctan(np.hypot(gx, gz))); c = np.stack([.55 + H / 260, .55 + H / 300, .42 + H / 260], -1) * (.25 + .9 * l[..., None])
    c[steep > 48] = c[steep > 48] * [1.2, .75, .7]
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for n_, w in ways.items(): d.line([(a - X0, b - Z0) for a, b in w["points"]], fill="#ffe070" if n_ in ROADS else "#ff5040", width=2 if n_ in ROADS else 1)
    for n_, p in PADS.items(): d.ellipse([p[0] - X0 - 3, p[1] - Z0 - 3, p[0] - X0 + 3, p[1] - Z0 + 3], outline="#40a0ff"); d.text((p[0] - X0 + 5, p[1] - Z0 - 5), n_, fill="white")
    d.rectangle([TOWN[0] - X0, TOWN[1] - Z0, TOWN[2] - X0, TOWN[3] - Z0], outline="white"); im.save(path)


if __name__ == "__main__": make(sys.argv[sys.argv.index("--picture") + 1] if "--picture" in sys.argv else None)
