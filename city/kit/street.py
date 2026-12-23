"""What stands in streets and on water: bridges, quays, memorial arches, stalls,
shelters, the well, the stele.

Bridge: single segmental arch, ring of wedge stones, deck in a flat curve,
posts and slabs along it (LDK; Mao Yisheng on Chinese bridges). Paifang: posts
clamped between stones and propped, lintels with painted boards, a bracketed
roof over each bay (GZ; photo).
"""
import numpy as np

import goods
from kit import paper
from looks import *
from mesh import LEAVES, EARTH, STONE, Look, shape_of, unit
from palace import hip_roof
from parts import *
from roof import Style
from walls import BLOCK, noise, stones

TYPES = ["bridge_arch", "bridge_flat", "quay", "quay_steps", "arch_wood", "arch_stone", "stall_a", "stall_b", "stall_c", "shelter_1", "shelter_2", "well", "stele"]
WATER = -1.1
PALE = Look(PLASTER, (.50, .52, .54), 0, .10)
ASHLAR = Look(PLASTER, (.36, .385, .41), 0, .15)


def rough(k, x0, x1, z, y0, y1, rows, length=.95, deep=.4, look=BLOCK, holes=None):
    """Coursed blocks facing +Z, each cut and set a little differently."""
    ys = np.linspace(y0, y1, rows + 1)
    n = max(1, int(round((x1 - x0) / length)))
    for r in range(rows):
        e = np.linspace(x0, x1, n + 1)
        if r % 2: e = np.concatenate([[x0], (e[:-1] + e[1:]) / 2, [x1]])
        e[1:-1] += k.rng.uniform(-.10, .10, len(e) - 2)
        for a, b in zip(e[:-1], e[1:]):
            wet = np.interp(ys[r], [WATER - .2, WATER + .35], [.45, 1.])
            k.m.box((a + .004, ys[r] + .004, z - deep), (b - .004, ys[r + 1] - .003, z + k.rng.uniform(-.018, .012)), look, bevel=.020, skip="zxX", ease=False, seg=1, axis=0, tint=np.array([.97, 1.02, .98]) * wet if wet < 1 else None)


# ---------------------------------------------------------------- bridges
def bridge_arch(k):
    m = k.m
    W, L, rise, s, spring, crown = 7., 12., 2.2, 5.2, -1.3, 1.45
    deck = lambda z: rise * (.5 + .5 * np.cos(np.pi * np.clip(np.abs(z) / L, 0, 1)))
    R = (s * s + (crown - spring) ** 2) / (2 * (crown - spring)); cy = crown - R
    soffit = lambda z: cy + np.sqrt(np.maximum(R * R - z * z, 0))
    # Deck: paving, a worn middle strip of long slabs, kerbs under the rail.
    z = np.linspace(-L, L, 41)
    for x0, x1, look in ((-W + .5, -1.3, PAVING), (1.3, W - .5, PAVING)):
        x = np.linspace(x0, x1, 7); X, Z = np.meshgrid(x, z, indexing="ij"); m.grid(np.stack([X, deck(Z), Z], -1), look, np.stack([X, Z], -1), n=None, flip=True)
    for i in range(3):
        e = np.arange(-L, L + .1, 1.6) + (.8 if i % 2 else 0); e = np.unique(np.clip(np.append(e, [-L, L]), -L, L))
        for a, b in zip(e[:-1], e[1:]):
            m.beam((-.87 + .87 * i, deck(a) - .07, a + .003), (-.87 + .87 * i, deck(b) - .07, b - .003), .86, .16, ASHLAR, bevel=.012, skip="d", ease=False, seg=1)
    for sx in (-1, 1):
        e = np.linspace(-L, L, 19)
        for a, b in zip(e[:-1], e[1:]): m.beam((sx * (W - .25), deck(a) - .01, a + .003), (sx * (W - .25), deck(b) - .01, b - .003), .62, .22, ASHLAR, bevel=.018, skip="", ease=False, seg=1)
        with k.at(0, 0, 0, sx * np.pi / 2):            # spandrel: local x is -sx z, faces out
            F = W - .02
            for z0, z1, low in ((-s, s, None), (s, 6.6, -3.), (-6.6, -s, -3.), (6.6, L, -.3), (-L, -6.6, -.3)):
                q = np.linspace(z0, z1, max(3, int((z1 - z0) / .45))); t = np.linspace(0, 1, 8)
                lo = soffit(q) if low is None else np.full_like(q, low)
                Y = lo[:, None] + (deck(q) - .08 - lo)[:, None] * t; X = np.broadcast_to(q[:, None], Y.shape)
                m.grid(np.stack([X, Y, 0 * X + F], -1), GRANITE, np.stack([X, Y], -1), n=np.array([0, 0, 1.]),
                       tint=np.clip(.95 + .25 * noise(X + 5, Y, 9, 1.4, 5) - .5 * np.exp(-np.maximum(Y - WATER, 0) / .35), .3, 1.1)[..., None] * np.array([.98, 1., .97]))
            a = np.arcsin(s / R); v = np.linspace(-a, a, 20)     # nineteen wedge stones
            for p, q in zip(v[:-1], v[1:]):
                h = .52 + (.10 if abs(p + q) < .02 else 0)
                g = .003 / R
                poly = [(np.sin(u) * r_, cy + np.cos(u) * r_) for u, r_ in ((p + g, R), (q - g, R), (q - g, R + h), (p + g, R + h))][::-1]
                m.plate(np.array(poly)[::-1] if False else np.array(poly), .5, ASHLAR, o=(0, 0, F + .05 + (.05 if h > .55 else 0) + k.rng.uniform(-.006, .006)), back=False, crease=5)
            m.lathe((0, 0, 0), [(0, 0), (.001, 0)], ASHLAR, n=3) if False else None
    # Barrel, joints running along it.
    a = np.arcsin(s / R); v = np.linspace(-a, a, 25); x = np.linspace(-W + .05, W - .05, 15); V, X = np.meshgrid(v, x, indexing="ij")
    Y = cy + np.cos(V) * R
    m.grid(np.stack([X, Y, np.sin(V) * R], -1), GRANITE, np.stack([X, V * R], -1), n=np.stack([0 * V, -np.cos(V), -np.sin(V)], -1), tint=np.clip(1. - .55 * np.exp(-np.maximum(Y - WATER, 0) / .4), .3, 1)[..., None] * np.ones(3))
    # Railing.
    e = np.linspace(-11.3, 11.3, 16)
    for sx in (-1, 1):
        X = sx * (W - .28)
        for i, (p, q) in enumerate(zip(e[:-1], e[1:])):
            y0, y1 = float(deck(p)) + .10, float(deck(q)) + .10
            stone_rail(k, (X, p), (X, q), y0, PALE, .92, 2., (1, 1 if i == len(e) - 2 else 0), drop=y0 - y1, solid=False)
        for sg in (-1, 1):                             # drum stone at each foot
            poly = [(0, 0), (.95, 0), (.95, .14), (.80, .20), (.66, .42), (.42, .46), (.30, .72), (0, .80)]
            o = (X - .07 * 1, float(deck(11.4)) + .05, sg * 11.4)
            if sg > 0: m.plate(poly, .14, PALE, o=(X + .07, o[1], o[2]), x=(0, 0, 1), y=(0, 1, 0)) if False else m.plate([(-a_, b_) for a_, b_ in poly][::-1], .14, PALE, o=(X + .07, o[1], o[2]), x=(0, 0, -1))
            else: m.plate(poly, .14, PALE, o=(X + .07, o[1], o[2]), x=(0, 0, -1))
        g = np.linspace(-11.4, 11.4, 7)
        for p, q in zip(g[:-1], g[1:]):
            yy = [float(deck(p)), float(deck(q))]
            ring = lambda o: np.array([(X - .12, yy[0] + o, p), (X + .12, yy[0] + o, p), (X + .12, yy[1] + o, q), (X - .12, yy[1] + o, q)])
            k.hull(ring(-.1), ring(1.05))
    # Lanterns on iron crooks at the crown and feet.
    for sx in (-1, 1):
        for zz in (-7.5, 7.5):
            y = float(deck(zz)); X = sx * (W - .62)
            m.box((X - .13, y - .05, zz - .13), (X + .13, y + .22, zz + .13), ASHLAR, bevel=.02, skip="y"); m.tube((X, y + .2, zz), (X, y + 3.0, zz), .045, .035, DARK, n=8, seg=2)
            m.beam((X, y + 2.86, zz), (X - sx * .55, y + 2.92, zz), .05, .06, DARK, seg=1); lantern(k, X - sx * .48, y + 2.88, zz, .22, .46, drop=.14)
    g = np.linspace(-L, L, 13)
    for p, q in zip(g[:-1], g[1:]):
        d0, d1 = float(deck(p)), float(deck(q))
        l0, l1 = (min(d0 - .3, float(soffit(p))) if abs(p) <= 5 else -.5), (min(d1 - .3, float(soffit(q))) if abs(q) <= 5 else -.5)
        k.hull(np.array([(-W, l0, p), (W, l0, p), (W, l1, q), (-W, l1, q)]), np.array([(-W, d0, p), (W, d0, p), (W, d1, q), (-W, d1, q)]))
    for sg in (-1, 1): k.solid((-W, -3, sg * s), (W, 0, sg * 6.5))
    k.box((-W, crown, -s), (W, rise, s))


def bridge_flat(k):
    """Timber bridge on two trestles, foot traffic and barrows (photo)."""
    m, rng = k.m, k.rng
    top = .50; W = 2.
    y = lambda z: np.interp(abs(z), [0, 5.4, 8.], [top, top, .03])
    old = RAW.tinted(.72, .68, .64)
    for x in (-1.55, -.52, .52, 1.55):
        m.tube((x, top - .24, -6.6), (x, top - .24, 6.6), .15, .15, old, n=10, seg=14)
    for z in (-2.3, 2.3):
        for x in (-1.6, 0, 1.6):
            m.tube((x * 1.16, -3., z), (x, top - .55, z), .15, .13, old.tinted(.8), n=10, seg=5)
            k.hull(*[np.array([(x * f + a * .12, yy, z + b * .12) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for f, yy in ((1.16, -3.), (1, top - .5))]) if x == 0 else None
        m.beam((-2.15, top - .50, z), (2.15, top - .50, z), .26, .26, old, bevel=.02)
        for s in (-1, 1): m.beam((s * 1.8, -1.5, z + s * .16), (-s * 1.6, top - .72, z + s * .16), .06, .15, old, bevel=.01, seg=3)
    n = 60; e = np.linspace(-8, 8, n + 1)
    for a, b in zip(e[:-1], e[1:]):
        o = rng.uniform(-.05, .05, 2); t = rng.uniform(-.006, .006)
        m.beam((-W + o[0], y((a + b) / 2) - .035 + t, (a + b) / 2), (W + o[1], y((a + b) / 2) - .035 - t, (a + b) / 2), b - a - .012, .075, Look(PLANKS, (.86, .80, .74), 0, .20), bevel=.008, ease=False, seg=3, up=unit([0, 1, (y(a) - y(b)) / (b - a) * 1.]))
    for s in (-1, 1):
        g = np.linspace(-7.4, 7.4, 9)
        for z in g:
            m.box((s * W - .06, y(z) - .30, z - .06), (s * W + .06, y(z) + 1.05, z + .06), old, bevel=.01); m.beam((s * W, y(z) + .55, z), (s * (W + .02), y(z) + .55, z), .01, .01, old) if False else None
        for h, r in ((.98, .045), (.52, .035)):
            for a, b in zip(g[:-1], g[1:]): m.tube((s * W, y(a) + h, a - .05), (s * W, y(b) + h, b + .05), r, r, old, n=8, seg=2)
        for a, b in ((-7.5, -5.4), (-5.4, 5.4), (5.4, 7.5)):
            k.hull(np.array([(s * W - .06, y(a) - .3, a), (s * W + .06, y(a) - .3, a), (s * W + .06, y(b) - .3, b), (s * W - .06, y(b) - .3, b)]), np.array([(s * W - .06, y(a) + 1., a), (s * W + .06, y(a) + 1., a), (s * W + .06, y(b) + 1., b), (s * W - .06, y(b) + 1., b)]))
        with k.at(0, 0, 0, 0 if s > 0 else np.pi):
            m.box((-2.3, -.4, 5.85), (2.3, top - .40, 6.7), BLOCK, bevel=.03, seg=3); m.box((-W, -.05, 7.7), (W, .06, 8.1), BLOCK, bevel=.02, seg=3)
    for a, b in ((-8, -5.4), (-5.4, 5.4), (5.4, 8)): k.hull(np.array([(-W, y(a) - .25, a), (W, y(a) - .25, a), (W, y(b) - .25, b), (-W, y(b) - .25, b)]), np.array([(-W, y(a), a), (W, y(a), a), (W, y(b), b), (-W, y(b), b)]))


# ------------------------------------------------------------------ quays
def bank(k, x0=-4., x1=4.):
    rough(k, x0, x1, .05, -2.75, -.20, 6, .95)
    n = 6; e = np.linspace(x0, x1, n + 1)
    e[1:-1] += k.rng.uniform(-.12, .12, n - 1)
    for a, b in zip(e[:-1], e[1:]): k.m.box((a + .004, -.22, -.72), (b - .004, .055 + k.rng.uniform(-.006, .006), .11), ASHLAR, bevel=.028, skip="yz", ease=False, seg=2, axis=0)
    k.m.box((x0, -.2, -.90), (x1, .045, -.71), DADO, skip="yzxX", axis=0, seg=4)


def bollard(k, x, z, y=.05):
    k.m.lathe((x, y, z), [(.15, -.1), (.15, .30), (.115, .34), (.115, .42), (.17, .47), (.175, .56), (.12, .62), (0, .64)], ASHLAR, n=12, crease=40)
    k.solid((x - .14, y - .1, z - .14), (x + .14, y + .6, z + .14))


def quay(k):
    """Stone bank, foot at -2.6 (LDK: bo an). Kerb stands 5 cm over the street, a mooring ring in the face."""
    bank(k); bollard(k, 2.6, -.36)
    k.m.box((-1.9, -.62, .02), (-1.56, -.34, .13), ASHLAR, bevel=.03, skip="z", seg=1)
    t = np.linspace(0, 2 * np.pi, 17); k.m.sweep(np.stack([-1.73 + .10 * np.sin(t), -.60 - .10 * np.cos(t), .15 + .02 * np.cos(t)], 1), [(np.cos(a) * .013, np.sin(a) * .013) for a in np.linspace(0, 6.283, 7)[:-1]], IRON, up=(0, 0, 1), smooth=True, caps=(0, 0))
    k.solid((-4, -3, -.9), (4, .055, .06))


def quay_steps(k):
    """Washing steps: two flights down along the bank to a landing just above the water."""
    m = k.m
    bank(k); n = 7; low = WATER + .14; x0, x1, z1 = 3.95, 1.25, 1.55
    rise = (.05 - low) / n; tr = (x0 - x1) / n
    for s in (-1, 1):
        for i in range(n):
            a = x0 - tr * (i + 1); y = .05 - rise * (i + 1)
            p, q = sorted((s * (a - .03), s * (a + tr)))
            m.box((p, y - rise - .05, .03), (q, y + k.rng.uniform(-.005, .004), z1), ASHLAR, bevel=.02, skip="yz", ease=False, axis=2, seg=1, tint=np.full(3, 1 - .35 * (i / n) ** 3))
            m.box((p, -2.75, .03), (q, y - rise - .02, z1 - .02), BLOCK, bevel=.02, skip="yz", axis=1, seg=2, tint=np.array([.6, .64, .6]))
        k.hull(np.array([(s * x0, -2.8, .03), (s * x1, -2.8, .03), (s * x1, -2.8, z1), (s * x0, -2.8, z1)]), np.array([(s * x0, .05, .03), (s * x1, low, .03), (s * x1, low, z1), (s * x0, .05, z1)]))
        bollard(k, s * 2.6, -.40)
        m.box((s * 3.96 - .02, -2.75, .03), (s * 3.96 + .02, .03, z1), BLOCK, bevel=.01, tint=np.array([.7, .72, .7]), axis=1, seg=4)
    for a, b in ((-x1, -.05), (.05, x1)): m.box((a - .05, low - .22, .03), (b + .05, low, z1 + .10), ASHLAR, bevel=.025, skip="yz", seg=2, tint=np.array([.62, .66, .62]))
    rough(k, -x1, x1, z1, -2.75, low - .2, 4, .85)
    k.solid((-x1, -2.8, .03), (x1, low, z1 + .1)); k.solid((-4, -3, -.9), (4, .055, .06))
    k.mark("wash", 0, low, .9)


# ----------------------------------------------------------------- arches
def arch_wood(k):
    """Three bays over the street: four posts in stone clamps, propped fore and aft."""
    m = k.m; xs = [-8.55, -3.75, 3.75, 8.55]; D = .44
    col, bm = OXBLOOD.tinted(.85), DARK; low, high = 5.35, 6.75
    for i, x in enumerate(xs):
        h = high if i in (1, 2) else low; h2 = h + 1.15
        m.tube((x, .1, 0), (x, h2, 0), D / 2, D / 2 * .92, col, n=16, seg=9)
        a = .40                                        # clamp stones, iron-bound
        for s in (-1, 1): m.box((x - a, -.05, .03 if s > 0 else -.52), (x + a, 1.45, .52 if s > 0 else -.03), ASHLAR, bevel=.035, skip="y", seg=3)
        for y in (.42, 1.12): m.box((x - a - .015, y, -.535), (x + a + .015, y + .07, .535), IRON, skip="", seg=1)
        m.lathe((x, 1.44, 0), [(.40, 0), (.42, .05), (.34, .14), (.25, .20), (.23, .20)], ASHLAR, n=16, crease=40)
        for s in (-1, 1):                              # props
            m.tube((x, .30, s * 1.38), (x, h * .80, s * .16), .105, .09, col, n=10, seg=5)
            m.box((x - .24, -.05, s * 1.40 - .22), (x + .24, .34, s * 1.40 + .22), ASHLAR, bevel=.03, skip="y")
            k.hull(*[np.array([(x + u * .1, y, z + v * .1) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for y, z in ((0, s * 1.38), (h * .8, s * .16))])
        k.solid((x - a, -.1, -.52), (x + a, 1.45, .52)); k.solid((x - D / 2, 1.4, -D / 2), (x + D / 2, h2, D / 2))
    st = dict(wood=bm, fly=GREENBLACK, rafter=bm, edge=OXBLOOD, dia=.075, gap=2.5, fine=False, length=.36, pan=.40, end=GREEN_END, ridge=GREEN_RIDGE, ridge_h=.30, ridge_w=.20)
    for i, (a, b) in enumerate(zip(xs[:-1], xs[1:])):
        h = high if i == 1 else low; e = D / 2; mid = (a + b) / 2; w = b - a - D
        for y0, y1, t in ((h - 1.05, h - .68, .26), (h - .10, h + .34, .30)):
            m.box((a + e * .6, y0, -t / 2), (b - e * .6, y1, t / 2), bm, bevel=.02, axis=0, skip="xX")
            for s in (1, -1): painted(k, mid - w / 2 + .12, mid + w / 2 - .12, y0 + .02, s * (t / 2 + .002), y1 - y0 - .04, s, i + (y0 > h - .5))
        n = 5 if i == 1 else 3; g = np.linspace(mid - w / 2, mid + w / 2, n + 1)
        for p, q in zip(g[:-1], g[1:]):                # boards between the lintels, framed
            m.box((p + .02, h - .68, -.035), (q - .02, h - .10, .035), OXBLOOD.tinted(.7), skip="xXyY", seg=1)
            post(k, p, h - .68, h - .10, 0, .10, bm)
            for s in (1, -1): m.box((p + .12, h - .60, s * .034), (q - .12, h - .18, s * .05), GREEN.tinted(.55), bevel=.012, skip="z" if s > 0 else "Z", seg=1)
        for s in (1, -1): spandrel(k, mid - w / 2, h - 1.05, 0, 1, 1.05, .46, GREENBLACK, .10, GOLD.tinted(.5)) if s > 0 else spandrel(k, mid + w / 2, h - 1.05, 0, -1, 1.05, .46, GREENBLACK, .10, GOLD.tinted(.5))
        yb = h + .34; m.box((a - .1, yb, -.22), (b + .1, yb + .10, .22), bm, bevel=.015, axis=0)
        g = np.linspace(mid - w / 2 - .05, mid + w / 2 + .05, (9 if i == 1 else 6))
        for x in g:
            for s in (0, np.pi): r_, o_ = bracket(k, x, yb + .10, 0, .072, col, GREEN.tinted(.62), s, 2, CREAM.tinted(.55), reach=1.)
        for s in (1, -1): m.box((a - .15, yb + .10 + r_, s * o_ - .06), (b + .15, yb + .24 + r_, s * o_ + .06), bm, bevel=.01, axis=0)
        m.panel((a, yb + .1, 0), (b - a, 0, 0), (0, r_ + .1, 0), RED_BEAM.tinted(.35)); m.panel((b, yb + .1, 0), (a - b, 0, 0), (0, r_ + .1, 0), RED_BEAM.tinted(.35))
        with k.at(mid, 0, 0):
            r = hip_roof(k, w / 2 + .05, o_, yb + .24 + r_, .62, (.62, .85), Style(**st), "hip", beasts=1)
        k.solid((a, h - 1.05, -.2), (b, yb + .3 + r_, .2)); k.box((a, h - 1.05, -.3), (b, yb + 1., .3))
    for s in (0, np.pi):
        with k.at(0, 0, 0, s): sign(k, 0, high - .36, .24, 2.5, .86, "太平" if s == 0 else "永安", INK, GOLD, tilt=.12)
    for x in (-1.9, 1.9): lantern(k, x, high - 1.05, 0, .25, .54, drop=.25)


def drum_stone(k, x, z, s, look=PALE):
    """Drum on a block holding the foot of a post."""
    m = k.m
    m.box((x - .19, -.05, z - .34), (x + .19, .42, z + .34), look, bevel=.03, skip="y")
    with m.at(m=np.array([[0, 1., 0, x - .13], [0, 0, 1, .78], [1, 0, 0, z], [0, 0, 0, 1.]])):
        m.lathe((0, 0, 0), [(0, 0), (.24, 0), (.27, .015), (.30, .03), (.35, .04), (.36, .13), (.35, .22), (.30, .23), (.27, .245), (.24, .26), (0, .26)], look, n=20, crease=30)
    k.solid((x - .19, -.1, z - .34), (x + .19, 1.12, z + .34))


def arch_stone(k):
    """Stone memorial arch, three bays, everything timber turned to stone (photo: Pingyao, Shexian)."""
    m = k.m; xs = [-4.65, -2.25, 2.25, 4.65]; D = .46; low, high = 4.0, 5.3
    S_ = PALE
    m.box((-5, -.1, -.95), (5, .12, .95), ASHLAR, bevel=.03, seg=8, skip="y") if False else None
    for i, x in enumerate(xs):
        top = (high if i in (1, 2) else low) + 1.2
        m.box((x - D / 2, .0, -D / 2), (x + D / 2, top, D / 2), S_, bevel=.035, skip="y", seg=8, axis=1)
        m.box((x - .36, -.05, -.98), (x + .36, .16, .98), ASHLAR, bevel=.03, skip="y", seg=2, axis=2)
        with k.at(0, .1, 0):
            for s in (-1, 1): drum_stone(k, x, s * .58, s, S_)
        k.solid((x - D / 2, 0, -D / 2), (x + D / 2, top, D / 2))
    stone_tile = Look(PLASTER, (.44, .46, .48), 0, .04)
    st = dict(tile=stone_tile, end=stone_tile, ridge=stone_tile, wood=S_, fly=S_, rafter=S_, board=S_, edge=S_, dia=.09, gap=2.8, fine=False, pitch=.26, barrel=.072, length=.8, pan=.8, spread=.06, ridge_h=.26, ridge_w=.20, age=.2)
    for i, (a, b) in enumerate(zip(xs[:-1], xs[1:])):
        h = high if i == 1 else low; mid = (a + b) / 2; w = b - a - D
        for y0, y1, t in ((h - 1.10, h - .70, .34), (h - .06, h + .34, .38)):
            m.box((mid - w / 2 - .02, y0, -t / 2), (mid + w / 2 + .02, y1, t / 2), S_, bevel=.025, skip="xX", axis=0, seg=4)
            for s in (0, np.pi):                       # carved field: a sunk band and flowers in relief
                with k.at(mid, 0, 0, s):
                    f = t / 2
                    for q in np.linspace(-w / 2 + .3, w / 2 - .3, max(3, int(w / .42))):
                        with m.at(m=np.array([[1, 0, 0, q], [0, 0, -1, (y0 + y1) / 2], [0, 1, 0, f], [0, 0, 0, 1.]])): m.lathe((0, 0, 0), [(.125, -.002), (.12, .02), (.09, .012), (.075, .030), (.05, .022), (.035, .040), (0, .042)], S_, n=10, crease=60)
        m.box((mid - w / 2, h - .70, -.08), (mid + w / 2, h - .06, .08), S_, skip="xXyY", seg=4)
        for s in (0, np.pi):
            with k.at(mid, 0, 0, s):
                c = 3; g = np.linspace(-w / 2, w / 2, c + 1)
                for p, q in zip(g[:-1], g[1:]):
                    for lo, hi in (((p + .03, h - .68), (q - .03, h - .62)), ((p + .03, h - .14), (q - .03, h - .08)), ((p + .03, h - .62), (p + .09, h - .14)), ((q - .09, h - .62), (q - .03, h - .14))): m.box((*lo, .07), (*hi, .13), S_, bevel=.012, skip="z", ease=False, seg=1)
                if i == 1:
                    for j, ch in enumerate("永昌" if s == 0 else "太和"):
                        with k.at(0, 0, 0):
                            import glyphs
                            for q in glyphs.outlines(ch): m.plate(q * .42, .02, Look(PLASTER, (.16, .17, .18)), o=(.42 - .84 * j, h - .38, .10), back=False)
                spandrel(k, -w / 2, h - 1.10, 0, 1, .62, .40, S_, .14); spandrel(k, w / 2, h - 1.10, 0, -1, .62, .40, S_, .14)
        yb = h + .34
        m.box((mid - w / 2 - .30, yb, -.30), (mid + w / 2 + .30, yb + .12, .30), S_, bevel=.02, axis=0)
        k.far = True
        for x in np.linspace(mid - w / 2 + .1, mid + w / 2 - .1, 6 if i == 1 else 3):
            for s in (0, np.pi): r_, o_ = bracket(k, x, yb + .12, 0, .085, S_, S_, s, 1, None)
        k.far = False
        m.box((mid - w / 2 - .25, yb + .12 + r_, -o_ - .08), (mid + w / 2 + .25, yb + .26 + r_, o_ + .08), S_, bevel=.015, axis=0)
        with k.at(mid, 0, 0): hip_roof(k, w / 2 + .20, o_, yb + .26 + r_, .46, (.62, .8), Style(**st), "hip", beasts=0)
        k.solid((a, h - 1.1, -.2), (b, yb + .3 + r_, .2)); k.box((a, h - 1.1, -.3), (b, yb + 1, .3))


# ----------------------------------------------------------------- stalls
def stall(k, col, stripes=None, y=(2.62, 2.12)):
    """Poles in stone feet, cloth stretched over, a trestle counter 4 m long."""
    m, rng = k.m, k.rng; old = RAW.tinted(.78, .72, .66)
    for x in (-1.88, 1.88):
        for z, h in ((-.85, y[0] + .06), (.95, y[1] + .06)):
            m.lathe((x, 0, z), [(.17, 0), (.18, .10), (.12, .17), (.05, .18)], ASHLAR, n=10, crease=40)
            m.tube((x, .05, z), (x + rng.uniform(-.02, .02), h, z), .035, .028, SPLIT, n=8, seg=5)
            for q in np.arange(.4, h, .38): m.lathe((x, q, z), [(.032, -.008), (.039, 0), (.032, .008)], SPLIT, n=8)
        m.tube((x, y[0] + .02, -.98), (x, y[1] + .0, 1.12), .026, .024, SPLIT, n=7, seg=3)
    for z, h in ((-.85, y[0] + .04), (.95, y[1] + .03)):
        m.tube((-2.05, h, z), (2.05, h, z), .028, .024, SPLIT, n=7, seg=6)
        for x in (-1.88, 1.88): m.lathe((x, h - .05, z), [(.045, 0), (.05, .03), (.05, .07), (.045, .10)], cloth(.5, .42, .3), n=8)
    goods.awning(k, -2., 2., -.95, 1.15, y[0] + .09, y[1] + .06, col, sag=.09, valance=.24, stripes=stripes, n=(25, 11))
    lantern(k, 1.55, y[1] + .02, 1.02, .15, .30, drop=.10)
    k.mark("stall", 0, 0, 1.7, np.pi); k.mark("trader", 0, 0, -.62)
    k.box((-2, y[1] - .1, -.95), (2, y[1] + .4, 1.1))


def trestle(k, x0, x1, z0, z1, h, look=BROWN, tilt=0., skirt_=None):
    m = k.m; n = 4; e = np.linspace(z0, z1, n + 1); old = look
    for a, b in zip(e[:-1], e[1:]):
        o = k.rng.uniform(-.02, .02, 2); m.beam((x0 + o[0], h - .02 - tilt * ((a + b) / 2 - z0), (a + b) / 2), (x1 + o[1], h - .02 - tilt * ((a + b) / 2 - z0), (a + b) / 2), b - a - .006, .04, old, bevel=.006, seg=5)
    for x in (x0 + .25, x1 - .25):
        for s in (-1, 1): m.beam((x, 0, (z0 + z1) / 2 + s * (z1 - z0) * .48), (x, h - .05, (z0 + z1) / 2 + s * (z1 - z0) * .22), .055, .055, old, up=(1, 0, 0), seg=2)
        m.box((x - .03, h * .36, z0 + .08), (x + .03, h * .36 + .06, z1 - .08), old, bevel=.005)
        m.box((x - .035, h - .11, z0 + .04), (x + .035, h - .045, z1 - .04), old, bevel=.005)
    m.box((x0 + .25, h * .37, (z0 + z1) / 2 - .02), (x1 - .25, h * .37 + .05, (z0 + z1) / 2 + .02), old, seg=2)
    if skirt_:
        i, j = np.meshgrid(np.linspace(0, 1, 31), np.linspace(0, 1, 4), indexing="ij")
        P = np.stack([x0 + (x1 - x0) * i, h - .03 - j * (h - .20), z1 + .02 + .022 * np.sin(i * 47) * (.3 + j)], -1); m.grid(P, cloth(*skirt_), np.stack([P[..., 0], P[..., 1]], -1), flip=True, tint=(1 - .2 * j)[..., None] * np.ones(3))
    k.solid((x0, 0, z0), (x1, h, z1))


def stall_a(k):
    """Fruit and vegetables."""
    g = goods; rng = k.rng
    stall(k, (.42, .36, .25))
    trestle(k, -1.75, 1.75, -.1, .82, .74)
    items = [(Look(PLASTER, (.85, .26, .035), .25), .038, .85, 26), (Look(PLASTER, (.62, .10, .05), .2), .030, .9, 34), (Look(PLASTER, (.42, .50, .16)), .062, .8, 12), (Look(PLASTER, (.80, .62, .24), .15), .040, .9, 24), (Look(PLASTER, (.70, .42, .20)), .034, .8, 30)]
    for i, (look, size, sq, n) in enumerate(items):
        x = -1.40 + i * .70
        k.m.lathe((x, .74, .46), [(.22, 0), (.27, .03), (.31, .10), (.32, .10), (.30, .04), (0, .03)], SPLIT, n=16, crease=40)
        g.heap(k, x, .77, .46, .24, n, size, look, sq)
    for x in (-1.3, -.55, .3, 1.15):
        look = [GRAINS_[q] for q in (0, 2, 3, 4)][int(rng.integers(4))]
        g.basket(k, x, .74, .07, .16, .12, look, .5)
    for x, z in ((-1.45, 1.12), (-.72, 1.18)):          # big baskets on the ground before the stall: cabbages, radishes
        g.basket(k, x, 0, z, .30, .34)
    for q in range(9): a = q * 2.4; k.m.ball((-1.45 + .16 * np.sin(a) * (q > 0), .36 + .07 * (q < 4), 1.12 + .16 * np.cos(a) * (q > 0)), .11, Look(LEAVES, (.75, .9, .5)) if False else Look(PLASTER, (.40, .52, .22), 0, .2), 9, 6, 1.1)
    for q in range(12): a = q * 1.9; k.m.lathe((-.72 + .17 * np.sin(a), .28 + .02 * (q % 3), 1.18 + .17 * np.cos(a)), [(0, 0), (.035, .06), (.042, .15), (.02, .19), (.03, .26), (0, .30)], Look(PLASTER, (.86, .80, .70), .1, .1) if q % 3 else Look(PLASTER, (.36, .50, .20)), n=7, crease=80)
    k.solid((-1.78, 0, .85), (-.42, .4, 1.45))
    g.crate(k, 1.35, 0, -.55, .55, .34, .4, .1, Look(PLASTER, (.85, .30, .05), .2)); g.sack(k, .62, 0, -.60, .2, .42, cloth(.62, .52, .36), GRAINS_[1])
    # A steelyard hangs from the pole.
    k.m.tube((-.35, 1.62, .98), (.35, 1.70, .98), .009, .006, DARK, n=6); k.m.tube((.0, 1.66, .98), (0, 2.1, .98), .004, .004, IRON, n=4, seg=1, caps=(0, 0))
    k.m.lathe((-.33, 1.24, .98), [(0, 0), (.09, .015), (.12, .05), (.115, .05), (0, .02)], BRASS, n=12, crease=50)
    for a in (0, 2.1, 4.2): k.m.tube((-.33 + .115 * np.sin(a), 1.29, .98 + .115 * np.cos(a)), (-.33, 1.62, .98), .003, .003, IRON, n=3, seg=1, caps=(0, 0))
    k.m.lathe((.22, 1.55, .98), [(0, 0), (.025, .01), (.03, .06), (.01, .08), (0, .13)], IRON, n=8)


GRAINS_ = goods.GRAINS


def stall_b(k):
    """Cloth."""
    g = goods; rng = k.rng
    stall(k, (.16, .22, .31), (2.6, 2.1, 1.55))
    trestle(k, -1.75, 1.75, -.15, .80, .78, skirt_=(.17, .045, .035))
    order = [DYES_[q] for q in (1, 0, 3, 2, 4, 5, 6, 0, 1)]
    for i in range(9): g.bolt(k, -1.45 + .36 * i, .78, .50 + rng.uniform(-.02, .02), .62, .072, order[i], np.pi / 2 + rng.normal(0, .03))
    for i in range(4): g.bolt(k, -1.27 + .36 * i, .90, .50, .60, .068, order[(i + 4) % 9], np.pi / 2 + rng.normal(0, .05))
    for i in range(5): g.folded(k, -1.35 + i * .66, .78, .03, .44, .26, int(rng.integers(3, 6)), [DYES_[q] for q in rng.permutation(7)])
    m = k.m                                            # lengths hung at the back
    for i, (x, w) in enumerate(((-1.45, .62), (-.72, .62), (.05, .66), (.80, .60), (1.46, .58))):
        a, b = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 9), indexing="ij"); h = rng.uniform(1.15, 1.6); ph = rng.uniform(0, 6)
        P = np.stack([x + (a - .5) * w * (1 - .06 * b), 2.60 - b * h, -.82 + .03 * np.sin(a * 13 + ph) * (.3 + b) + .02 * b], -1)
        for f in (True, False): m.grid(P, cloth(*order[(i * 2 + 1) % 9]), np.stack([a * w, b * h], -1), flip=f)
    m.box((.55, .78, .16), (1.35, .80, .20), BRASS.tinted(.6) if False else BROWN, seg=1)
    g.stool(k, .9, 0, -.6)


DYES_ = goods.DYES


def stall_c(k):
    """Hot food: a clay stove, steamers, bowls, a bench for whoever eats."""
    g = goods; m, rng = k.m, k.rng
    stall(k, (.50, .42, .29), (.40, .22, .16))
    trestle(k, -.55, 1.78, -.1, .74, .76)
    # Stove with a wide pan, fire in its mouth.
    clay = Look(RAMMED_, (.72, .52, .42), 0, .05)
    m.lathe((-1.22, 0, .22), [(.44, 0), (.46, .08), (.44, .60), (.47, .66), (.47, .74), (.36, .75), (.34, .68)], clay, n=20, crease=40)
    m.lathe((-1.22, .72, .22), [(0, -.12), (.20, -.09), (.34, .03), (.38, .06), (.385, .05)], IRON, n=20, crease=60)
    m.lathe((-1.22, .70, .22), [(0, .0), (.30, .0)], Look(PLASTER, (.52, .30, .12), .5), n=16)
    m.box((-1.40, .06, .60), (-1.04, .36, .70), Look(TILE, (.02, .018, .016)), seg=1); m.box((-1.44, .02, .58), (-1.0, .06, .78), clay, bevel=.01, seg=1)
    m.add(np.array([(-1.36, .08, .705), (-1.08, .08, .705), (-1.12, .24, .705), (-1.22, .30, .705), (-1.32, .22, .705)]), np.broadcast_to([0, 0, 1.], (5, 3)), np.zeros((5, 2)), [(0, 1, 2), (0, 2, 3), (0, 3, 4)], Look(PLASTER, (.80, .17, .02), .3))
    k.lamp(-1.22, .35, .95); k.solid((-1.66, 0, -.22), (-.78, .76, .68))
    # Steamers.
    for x, n, r in ((-.22, 4, .23), (.30, 3, .23), (.72, 2, .17)):
        for i in range(n):
            y = .76 + i * .115
            m.lathe((x + rng.uniform(-.01, .01), y, .30), [(r, 0), (r, .10), (r * 1.04, .10), (r * 1.04, .115), (r * .94, .115), (r * .94, .07), (0, .07)], SPLIT, n=18, crease=30)
        if n == 3: g.heap(k, x, .76 + n * .115 - .05, .30, .15, 9, .045, Look(PLASTER, (.95, .92, .84)), .75)
        else: m.lathe((x, .76 + n * .115, .30), [(r * 1.05, 0), (r * .98, .03), (r * .5, .06), (.03, .07), (.03, .10), (0, .10)], SPLIT, n=18, crease=40)
    for x, z, n, look in ((1.12, .15, 6, g.BLUE_GLAZE), (1.36, .22, 5, g.WHITE_GLAZE), (1.60, .12, 7, g.CELADON)): g.bowls(k, x, .76, z, .085, n, look)
    m.lathe((1.18, .76, .52), [(.05, 0), (.055, .13), (.05, .13), (.045, .02), (0, .02)], SPLIT, n=10)
    for i in range(9): m.beam((1.18 + rng.uniform(-.02, .02), .78, .52), (1.18 + rng.uniform(-.05, .05), 1.0, .52 + rng.uniform(-.05, .05)), .006, .006, BROWN, seg=1)
    g.jar(k, 1.52, .76, .52, .10, .20, g.BLACK_GLAZE, "wood")
    g.jar(k, -.2, 0, -.62, .24, .52, g.BROWN_GLAZE, "wood"); g.basket(k, .5, 0, -.62, .22, .26, Look(PLASTER, (.05, .045, .04)), .4)
    for i in range(9): a = rng.uniform(-.12, .12); m.tube((-1.75 + .05 * (i % 4), .05 + .08 * (i // 4), -.85 + a * .2), (-1.72 + .05 * (i % 4), .05 + .08 * (i // 4), -.38 + a * .2), .032, .028, RAW, n=6, seg=1)
    g.bench(k, .65, 0, 1.12, 1.5)


RAMMED_ = 12


# --------------------------------------------------------------- shelters
def shelter_1(k):
    """Lean-to of poles and boards, open to the front, a bed of straw inside."""
    m, rng = k.m, k.rng; old = RAW.tinted(.74, .69, .64); W, D = 2.25, 1.55
    H0, H1 = 2.35, 1.35                                # front, back
    for x in (-W, 0, W):
        lean = rng.uniform(-.04, .04, 2)
        for z, h in ((D, H0), (-D, H1)):
            m.tube((x, -.1, z), (x + lean[0], h + .06, z + lean[1]), .075, .06, old, n=9, seg=4, tint=np.array([1., .98, .96]))
            if z > 0 or x: k.solid((x - .06, -.1, z - .06), (x + .06, h, z + .06))
        m.tube((x, H0 + .12, D + .45), (x, H1 - .02, -D - .35), .055, .05, old, n=8, seg=4)
    for z, h in ((D, H0), (0, (H0 + H1) / 2), (-D, H1)): m.tube((-W - .3, h + .22 * 0 + .16, z), (W + .3, h + .16 + rng.uniform(-.03, .03), z), .045, .04, old, n=8, seg=5)
    e = np.linspace(-W - .35, W + .35, 23)
    f = lambda z: H1 + .20 + (H0 - H1) * (z + D) / (2 * D)
    for i, (a, b) in enumerate(zip(e[:-1], e[1:])):
        for z0, z1, o in ((D + .55, .0, .035), (.18, -D - .5, .0)):
            r = rng.uniform(-.07, .07, 2); q = .02 * (i % 2)
            if i in (6, 15) and z1 < -1: continue
            m.beam(((a + b) / 2, f(z0 + r[0]) + o + q, z0 + r[0]), ((a + b) / 2 + rng.uniform(-.01, .01), f(z1 + r[1]) + o + q, z1 + r[1]), b - a + .03, .020, Look(PLANKS, (.72, .68, .64), 0, .25), seg=3)
    for x, z in ((-1.7, .5), (.3, -.9), (1.5, .3), (-.4, .9), (1.0, -1.3)): m.ball((x, f(z) + .11, z), .13, RUBBLE, 8, 5, .6)
    # Wattle at the back and one side, daubed, the daub fallen here and there.
    def panel_(x0, x1, h0, h1):
        X, Y = np.meshgrid(np.linspace(x0, x1, 19), np.linspace(0, 1, 9), indexing="ij"); top = h0 + (h1 - h0) * (X - x0) / (x1 - x0)
        keep = noise(X[:-1, :-1] * 2, Y[:-1, :-1] * 3, 9, 1., 11) < .42
        P = np.stack([X, Y * top, .045 + .02 * np.sin(X * 5 + Y * 4)], -1); Q = P * [1, 1, -1]
        m.grid(P, MUD, P[..., :2], keep=keep); m.grid(Q, MUD, P[..., :2], keep=keep, flip=True)
        for x in np.arange(x0 + .1, x1, .26): h = np.interp(x, [x0, x1], [h0, h1]); m.tube((x, 0, 0), (x, h, 0), .020, .016, old, n=5, seg=1)
        for y in np.arange(.12, min(h0, h1), .11): t = np.linspace(x0, x1, 15); m.sweep(np.stack([t, 0 * t + y, .02 * np.cos((t - x0) / .26 * np.pi + (int(y / .11) % 2) * np.pi)], 1), [(-.009, -.012), (.009, -.012), (.009, .012), (-.009, .012)], old, caps=(0, 0))
        k.solid((x0, 0, -.05), (x1, min(h0, h1), .05))
    with k.at(0, 0, -D, 0): panel_(-W, W, H1 + .1, H1 + .1)
    with k.at(-W, 0, 0, np.pi / 2): panel_(-D, D, H0 + .1, H1 + .1)
    k.ramp(-W - .35, W + .35, -D - .5, D + .5, f(-D - .5), f(D + .5), thick=.10)
    # Straw to lie on, a jar, a crate, ashes of a fire.
    X, Z = np.meshgrid(np.linspace(-1, 1, 13), np.linspace(-1, 1, 9), indexing="ij"); r = np.clip(1 - np.maximum(np.abs(X), np.abs(Z)) ** 4, 0, 1)
    P = np.stack([-1.1 + X * .95, .02 + .20 * r + .03 * noise(X * 9, Z * 9, 40, 1., 2) * r, -.85 + Z * .52], -1); m.grid(P, STRAW, P[..., ::2] * 1.3)
    shape = shape_of(lambda q: q.beam((0, 0, 0), (0, 0, 1), 1, 1, STRAW, seg=1))
    M = []
    for _ in range(150):
        a = rng.uniform(0, 2 * np.pi); d = np.array([np.sin(a), rng.uniform(-.1, .25), np.cos(a)]); s_ = unit(np.cross(d, [0, 1, 0])); u_ = np.cross(s_, d)
        o = np.array([-1.1 + rng.uniform(-1.05, 1.05), rng.uniform(.02, .20), -.85 + rng.uniform(-.62, .62)]); M.append(np.stack([s_ * .006, u_ * .005, d * rng.uniform(.12, .3), o], -1))
    m.stamp(shape, np.array(M), STRAW)
    goods.jar(k, 1.75, 0, -1.1, .2, .42, goods.BROWN_GLAZE, "wood"); goods.crate(k, 1.1, 0, -1.15, .6, .4, .42, .15)
    for i in range(9): a = i * .7; m.ball((.9 + .30 * np.sin(a), .04, .55 + .30 * np.cos(a)), .075 + .02 * (i % 3), RUBBLE, 7, 5, .8)
    m.lathe((.9, .012, .55), [(.26, 0), (.1, .025), (0, .03)], Look(PLASTER, (.12, .115, .11)), n=12)
    for a in (.3, 1.5, 2.8): m.tube((.9 + .2 * np.sin(a), .05, .55 + .2 * np.cos(a)), (.9 - .1 * np.sin(a), .10, .55 - .1 * np.cos(a)), .022, .018, Look(TIMBER, (.10, .09, .085)), n=6, seg=1)
    k.mark("bed", -1.1, .15, -.85, np.pi / 2); k.mark("hideout", 0, 0, .3); k.mark("chest", 1.1, .4, -1.15); k.mark("fire", .9, 0, .55)
    k.room((-W, 0, -D), (W, H1, D))


def shelter_2(k):
    """Dugout: a timbered room under a mound of earth and turf, log front, plank door."""
    m, rng = k.m, k.rng; old = RAW.tinted(.70, .64, .58)
    A, Z0, Z1, H = 1.75, -2.2, 1.55, 2.15               # inside
    # Mound: a shell from the front wall round the back.
    n, c = 49, 11
    th = np.linspace(np.pi / 2 + .0, -np.pi * 3 / 2, n); v = np.linspace(0, 1, c); T, V = np.meshgrid(th, v, indexing="ij")
    R = 1 + 1.15 * (1 - V) ** 1.5
    sx, sz = np.cos(T), np.sin(T)
    q = np.maximum(np.abs(sx), np.abs(sz)) ** .35
    inner = np.where(V < 1, 1 - V ** 3 * 1., 0)
    X = (A + .55) * sx / q * np.where(V < .8, R, R * (1 - ((V - .8) / .2)) + 0) ; Zz = (2.35) * sz / q * np.where(V < .8, R, R * (1 - ((V - .8) / .2)))
    Y = np.interp(V, [0, .1, .45, .8, 1], [-.12, .25, 1.75, 2.72, 2.86]) + .10 * noise(X * 3 + 20, Zz * 3, 30, 1., 4) * (V > 0)
    Z = Zz - .35; front = Z1 + .28
    Z = np.minimum(Z, front - .02 * V)                  # cut off by the front wall
    P = np.stack([X, Y, Z], -1); cut = Z > front - .03; cut = ~(cut[:-1, :-1] & cut[1:, :-1] & cut[:-1, 1:] & cut[1:, 1:])
    g = np.clip(.5 + .8 * noise(X * 4 + 40, Z * 4, 50, 1., 8) + .3 * V, 0, 1)
    m.grid(P, SOIL, np.stack([X, Z + Y], -1), flip=False, keep=cut, tint=(np.array([.72, .70, .62]) * (1 - .35 * g[..., None]) + np.array([0, .06, 0]) * g[..., None]))
    shape = shape_of(lambda q: [q.panel((-.5, 0, 0), (1, 0, 0), (0, 1, .25), Look(THATCH)), q.panel((.5, 0, 0), (-1, 0, 0), (0, 1, .25), Look(THATCH))])
    shape = (shape[0], np.where(shape[1][:, 2:] > 0, 1, 1) * np.array([0, 1., 0]), *shape[2:])
    M = []; i = rng.integers(0, n, 1100); j = rng.integers(1, c, 1100)
    for a, b in zip(i, j):
        if P[a, b, 2] > front - .1 and Y[a, b] < 2.2: continue
        for _ in range(2):
            u = rng.uniform(0, 6.28); w = rng.uniform(.006, .013); h = rng.uniform(.08, .24); o = P[a, b] + [rng.uniform(-.15, .15), -.05, rng.uniform(-.15, .15)]
            M.append(np.stack([np.array([np.cos(u), 0, -np.sin(u)]) * w, [rng.uniform(-.1, .1), h, rng.uniform(-.1, .1)], np.array([np.sin(u), 0, np.cos(u)]) * h, o], -1))
    m.stamp(shape, np.array(M), Look(THATCH, (.72, .74, .46), 0, .2), np.exp(rng.normal(-.1, .25, (len(M), 1))) * np.ones(3))
    # Log front with a doorway 1.1 m wide.
    dw = .56; head = 2.0
    for i in range(12):
        y = .12 + i * .235; w = np.interp(y, [0, .25, 1.75, 2.72], [4.7, 4.5, 3.45, 2.6]); r = .118 + rng.uniform(-.008, .008)
        parts = ((-w, w),) if y > head + .1 else ((-w, -dw - .1), (dw + .1, w))
        for a, b in parts: m.tube((a + rng.uniform(-.08, .08), y, Z1 + .16), (b + rng.uniform(-.08, .08), y, Z1 + .16), r, r, old, n=10, seg=max(2, int((b - a) / .8)), caps=(1, 1))
    for s in (-1, 1):
        post(k, s * (dw + .08), 0, head + .1, Z1 + .15, .17, old, .34); m.tube((s * 2.1, -.1, Z1 + .42), (s * 2.0, 1.95, Z1 + .32), .09, .08, old, n=9)
        k.solid((s * (dw + .02), 0, Z1), (s * 3.4, 2.4, Z1 + .3))
    m.box((-dw - .25, head, Z1 - .02), (dw + .25, head + .20, Z1 + .34), old, bevel=.015); k.solid((-dw - .1, head + .02, Z1), (dw + .1, 2.6, Z1 + .3))
    k.door(0, .02, Z1 + .02, 1.1, head - .03, lambda k_, lw, h, s: plank_leaf(k_, lw, h, s, DOOR.tinted(.8), .05, ring=True), pair=False, ajar=.0)
    # Inside: log walls, props, beams, boards overhead, trodden floor.
    for s in (-1, 1):
        for i in range(9): y = .12 + i * .245; m.tube((s * (A + .06), y, Z0 - .1), (s * (A + .06), y, Z1 + .05), .124, .118, old, n=9, seg=5)
        for z in (Z0 + .3, -.4, Z1 - .35): m.tube((s * (A - .18), 0, z), (s * (A - .18), H - .16, z), .085, .08, old, n=9); k.solid((s * (A - .1), 0, z - .07), (s * (A - .24), H - .1, z + .07))
        k.solid((s * A, -.1, Z0 - .2), (s * (A + .7), H + .1, Z1 + .1))
    for i in range(9): y = .12 + i * .245; m.tube((-A - .1, y, Z0 - .06), (A + .1, y, Z0 - .06), .124, .118, old, n=9, seg=5)
    k.solid((-A - .6, -.1, Z0 - .7), (A + .6, H + .1, Z0))
    for z in (Z0 + .3, -.4, Z1 - .35): m.tube((-A - .1, H - .08, z), (A + .1, H - .08, z), .10, .10, old, n=10, seg=5)
    for a in np.arange(-A, A, .25): m.tube((a + .12, H + .13, Z0 - .1), (a + .12, H + .13, Z1 + .2), .125, .12, old, n=8, seg=5)
    k.solid((-A - .3, H, Z0 - .3), (A + .3, 2.75, Z1 + .1))
    k.hull(np.array([(-3.4, -.1, .9), (3.4, -.1, .9), (3.4, -.1, -3.6), (-3.4, -.1, -3.6)])[[0, 3, 2, 1]] * [0, 1, 0] + np.array([(A + .6, 0, Z1), (4.2, 0, Z1), (4.2, 0, -3.4), (A + .6, 0, -4.2)]), np.array([(A + .6, 2.5, Z1), (A + .7, 2.5, Z1), (A + .7, 2.5, -2.4), (A + .6, 2.5, -2.4)]))
    k.hull(np.array([(-A - .6, -.1, Z1), (-A - .6, -.1, -4.2), (-4.2, -.1, -3.4), (-4.2, -.1, Z1)]), np.array([(-A - .6, 2.5, Z1), (-A - .6, 2.5, -2.4), (-A - .7, 2.5, -2.4), (-A - .7, 2.5, Z1)]))
    k.hull(np.array([(-A - .6, -.1, Z0 - .6), (A + .6, -.1, Z0 - .6), (A + .6, -.1, -4.9), (-A - .6, -.1, -4.9)]), np.array([(-A - .6, 2.5, Z0 - .6), (A + .6, 2.5, Z0 - .6), (A + .6, 2.5, Z0 - .7), (-A - .6, 2.5, Z0 - .7)]))
    for o, u, w in (((-A - .10, 0, Z1 + .05), (0, 0, Z0 - Z1 - .1), (0, H + .3, 0)), ((A + .10, 0, Z0 - .05), (0, 0, Z1 - Z0 + .1), (0, H + .3, 0)), ((-A - .1, 0, Z0 - .10), (2 * A + .2, 0, 0), (0, H + .3, 0)), ((-A - .1, H + .18, Z0 - .1), (2 * A + .2, 0, 0), (0, 0, Z1 - Z0 + .3))): m.panel(o, u, w, SOIL.tinted(.7), cell=.6)
    m.panel((-A, .015, Z1 + .3), (2 * A, 0, 0), (0, 0, Z0 - Z1 - .3), SOIL, cell=.5)
    # A shelf cut in, a bunk, a lamp.
    m.box((-A + .02, .38, Z0 + .05), (-A + .85, .44, Z0 + 2.0), BOARDS, bevel=.008, seg=3)
    for z in (Z0 + .12, Z0 + 1.92): post(k, -A + .78, 0, .40, z, .08, old); post(k, -A + .1, 0, .40, z, .08, old)
    i_, j_ = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 1, 9), indexing="ij"); Q = np.stack([-A + .08 + i_ * .72, .50 + .03 * np.sin(j_ * 9) + 0 * i_ - .05 * (np.abs(i_ - .5) > .4), Z0 + .1 + j_ * 1.8], -1); m.grid(Q, cloth(.30, .26, .20), Q[..., ::2], flip=True)
    k.solid((-A, 0, Z0 + .05), (-A + .85, .48, Z0 + 2.0)); k.mark("bed", -A + .42, .5, Z0 + 1., 0)
    goods.crate(k, A - .5, 0, Z0 + .45, .6, .42, .45); goods.jar(k, A - .45, 0, Z0 + 1.15, .19, .42); m.box((A - .35, 1.1, Z0 + 1.6), (A + .0, 1.14, Z0 + 2.7), BOARDS, bevel=.005)
    goods.bowls(k, A - .18, 1.14, Z0 + 1.8, .07, 3, goods.CELADON); goods.jar(k, A - .18, 1.14, Z0 + 2.15, .08, .16, goods.BLACK_GLAZE, "wood", n=10)
    lantern(k, 0, H - .16, -.4, .10, .24, drop=.05)
    k.mark("chest", A - .5, .42, Z0 + .45, np.pi); k.mark("hideout", 0, 0, -.6)
    k.room((-A, 0, Z0), (A, H, Z1))


# ------------------------------------------------------------ small things
def well(k):
    """Stone kerb worn by ropes, a windlass on trestles, a slab floor (photo)."""
    m, rng = k.m, k.rng
    for i in range(3):
        for j in range(3):
            if i == j == 1: continue
            a, b = -1.05 + .70 * i, -1.05 + .70 * j; m.box((a + .004, -.05, b + .004), (a + .696, .10 + rng.uniform(-.006, .006), b + .696), ASHLAR, bevel=.022, skip="y", seg=1)
    m.lathe((0, 0, 0), [(.66, 0), (.665, .12), (.62, .16), (.60, .44), (.63, .50), (.63, .58), (.59, .62), (.46, .62), (.42, .58), (.41, .10)], ASHLAR.tinted(1.15), n=28, crease=30)
    m.lathe((0, .11, 0), [(.42, 0), (0, .001)], Look(TILE, (.012, .014, .016), .9), n=20)
    m.lathe((0, .14, 0), [(.408, .0), (.412, .42)][::-1], Look(ROCK_, (.10, .11, .10)), n=20)
    old = RAW.tinted(.78, .72, .66)
    for s in (-1, 1):                                  # trestle legs crossed, windlass across
        for q in (-1, 1): m.beam((s * .78, .08, q * .34), (s * .78, 1.42, -q * .07), .075, .085, old, up=(1, 0, 0), bevel=.01, seg=3)
        m.beam((s * .78, .52, -.25), (s * .78, .52, .25), .05, .06, old, bevel=.006)
        k.solid((s * .72, 0, -.32), (s * .84, 1.3, .32))
    m.tube((-.98, 1.26, 0), (1.06, 1.26, 0), .035, .035, old, n=8); m.tube((-.45, 1.26, 0), (.45, 1.26, 0), .10, .10, old, n=14, seg=2, caps=(1, 1))
    rope = cloth(.55, .44, .28)
    for i in range(11): m.lathe((0, 0, 0), [(0, 0), (.0001, 0)], rope, n=3) if False else None
    with m.at(m=np.array([[0, 1., 0, 0], [1, 0, 0, 1.26], [0, 0, 1, 0], [0, 0, 0, 1.]])):
        for i in range(12): m.lathe((0, -.16 + .027 * i, 0), [(.100, -.013), (.118, 0), (.100, .013)], rope, n=12, crease=80)
    m.tube((.02, 1.26, .112), (.02, .92, .05), .011, .011, rope, n=6, seg=1, caps=(0, 0))
    m.beam((1.04, 1.26, 0), (1.04, .98, .18), .035, .05, old, bevel=.005); m.tube((1.02, .98, .18), (1.24, .98, .18), .018, .018, old, n=8)
    def bucket(x, y, z, r=.15, h=.24):
        m.lathe((x, y, z), [(0, .02), (r * .84, .0), (r, h), (r * .92, h), (r * .78, .05), (0, .05)], BOARDS, n=14, crease=30)
        for f in (.2, .8): q = r * (.84 + .16 * f); m.lathe((x, y + h * f, z), [(q + .001, -.012), (q + .007, -.01), (q + .007, .01), (q + .001, .012)], IRON, n=14)
        t = np.linspace(-np.pi / 2, np.pi / 2, 9); m.sweep(np.stack([x + r * .95 * np.sin(t), y + h + .15 * np.cos(t), 0 * t + z], 1), [(-.008, -.005), (.008, -.005), (.008, .005), (-.008, .005)], IRON, up=(0, 0, 1), caps=(0, 0))
    bucket(.02, .66, .05, .13, .20) if False else bucket(.02, .52, .05, .13, .22); bucket(-.82, .10, .80)
    k.solid((-1.05, -.1, -1.05), (1.05, .10, 1.05)); k.prism([(np.sin(a) * .63, np.cos(a) * .63) for a in np.arange(8) * np.pi / 4 + np.pi / 8], .05, .62)
    k.mark("well", 0, .1, .85, np.pi)


ROCK_ = 19


def stele(k):
    """Memorial tablet on a turtle's back, dragons coiled in the crown (YZFS: ao zuo bei)."""
    m, rng = k.m, k.rng; S_ = Look(PLASTER, (.40, .42, .43), 0, .06)
    m.box((-.8, -.05, -.5), (.8, .16, .5), ASHLAR, bevel=.03, skip="y", seg=2)
    # Turtle: shell, head, feet, tail. It looks +Z.
    a, b = np.meshgrid(np.linspace(0, 2 * np.pi, 29), np.linspace(0, 1, 8), indexing="ij")
    r = np.sqrt(np.clip(1 - b ** 2.2, 0, 1)); seam = .012 * (np.abs(np.sin(a * 6)) < .25) + .014 * (np.abs(np.sin(b * 9)) < .25)
    P = np.stack([.62 * r * np.sin(a), .20 + (.36 - seam) * b, .46 * r * np.cos(a)], -1); m.grid(P, S_, np.stack([a * .5, b * .5], -1))
    m.lathe((0, .15, 0), [(.60, 0), (.62, .03), (.60, .07)], S_, n=26) if False else None
    m.sweep([(0, .26, .36), (0, .33, .50), (0, .42, .58), (0, .46, .70), (0, .43, .80)], np.stack([np.cos(np.linspace(0, 6.283, 11)[:-1]) * .12, np.sin(np.linspace(0, 6.283, 11)[:-1]) * .11], 1), S_, smooth=True, scale=[1.1, 1., 1.05, 1.1, .55], up=(0, 1, 0))
    for s in (-1, 1):
        m.ball((s * .10, .50, .69), .032, S_, 8, 5)
        for z in (.34, -.30): m.sweep([(s * .42, .24, z * .7), (s * .58, .22, z), (s * .66, .17, z * 1.15)], np.stack([np.cos(np.linspace(0, 6.283, 9)[:-1]) * .10, np.sin(np.linspace(0, 6.283, 9)[:-1]) * .07], 1), S_, smooth=True, scale=[1, 1, .7])
    # Slab, crown.
    y0, y1, w, t = .50, 2.35, .47, .15
    m.box((-w, y0, -t), (w, y1, t), S_, bevel=.02, skip="", seg=4, axis=1)
    c = np.linspace(0, np.pi, 17); crown = np.concatenate([[(w + .05, 0)], np.stack([np.cos(c) * (w + .05), .22 + np.sin(c) * .42], 1), [(-w - .05, 0)]])
    m.plate(crown, 2 * t + .08, S_, o=(0, y1, t + .04), crease=40)
    for z, f in ((t + .04, 1), (-t - .04, -1)):        # coiled bodies in relief
        for s in (-1, 1):
            q = np.linspace(0, 1, 15); path = np.stack([s * (.42 - .30 * q + .06 * np.sin(q * 14)), y1 + .08 + .50 * np.sin(q * 2.4), np.full(15, z)], 1)
            u = np.linspace(0, 6.283, 9)[:-1]; m.sweep(path, np.stack([np.cos(u) * .042, np.sin(u) * .042], 1), S_, up=(0, 0, 1), smooth=True, scale=1 - .55 * q)
        m.box((-.13, y1 + .06, z - .02), (.13, y1 + .40, z + .02), S_, bevel=.01)
    import glyphs
    ink = Look(PLASTER, (.13, .135, .14), 0, .02)
    for i, ch in enumerate("永昌"):
        for q in glyphs.outlines(ch): m.plate(q * .13, .001, ink, o=(0, y1 + .31 - .15 * i, t + .0615), back=False, rim=False)
    for s in (-1, 1): m.box((s * (w - .055) - .008, y0 + .12, t - .002), (s * (w - .055) + .008, y1 - .06, t + .006), S_, skip="z")
    pool = "天平安永和正大光明昌太公米玉書風"
    for col in range(5):
        for row in range(11):
            if col == 4 and row > 6 or rng.random() < .06: continue
            for q in glyphs.outlines(pool[int(rng.integers(len(pool)))]):
                m.plate(q[[0, 1, len(q) // 2 - 1, len(q) // 2, len(q) // 2 + 1, -1]] * .115, .001, ink, o=(.30 - .15 * col, y1 - .16 - .145 * row, t + .0012), back=False, rim=False)
    k.solid((-.8, -.1, -.5), (.8, .16, .5)); k.solid((-w, .1, -.3), (w, 3.0, .3)); k.solid((-.6, .1, -.44), (.6, .5, .6)); k.box((-w, 0, -.2), (w, 3., .2))
    k.mark("notice", 0, .0, 1.3, np.pi)
