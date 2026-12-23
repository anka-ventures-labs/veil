#!/usr/bin/env python3
"""Props no scan covers, modelled from museum pieces and photographs.

    props/make/make.py [name ...]      then props/make/bake.gd

Each function names what it was drawn from. Sizes are metres.
"""
import json, sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import mesh
from kit import SLICE, Prop, between, srgb, tint, turn, unit

A = np.asarray
MAKE, INFO = {}, {}
PRINTS = json.loads((Path(__file__).parent / "prints.json").read_text()) if (Path(__file__).parent / "prints.json").exists() else {}


def prop(kind, source, solid="none", **more):
    def keep(f):
        MAKE[f.__name__] = f
        INFO[f.__name__] = dict(kind=kind, source=source, solid=solid, **more)
        return f
    return keep


# Finishes used over and over: (surface, finish, tint, spread of tone)
TIMBER = ("timber", 0, (1.5, 1.35, 1.2), .22)
OLD = ("timber", -.2, (1.15, 1.12, 1.1), .25)
PALE = ("timber", 0, (2.4, 2.1, 1.7), .15)
DARK = ("timber", .25, (.55, .38, .28), .15)
LACQUER = ("timber", .5, (.75, .17, .11), .08)
RED = ("timber", .35, (2.3, .27, .17), .1)
HUALI = ("timber", .5, (2.3, 1.25, .75), .10)      # polished rosewood
ZITAN = ("timber", .55, (1.0, .55, .42), .10)     # and a darker one
GILT = ("plaster", 2.72, (.95, .62, .24), .08)
IRON = ("plaster", 2.35, (.105, .095, .088), .15)
BRONZE = ("plaster", 4.55, (.30, .20, .10), .1)
STONE = ("stone", 0, (1.05, 1.02, .98), .06, 2.0)
ROPE = ("thatch", 0, (3.0, 2.6, 2.0), .1)
STRAW = ("thatch", 0, (3.4, 2.9, 1.9), .25)
BAMBOO = ("bamboo", .15, (1.25, 1.15, .85), .12)


def circle(n, r=1.0, start=0.0):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + start
    return np.stack([np.cos(a) * r, np.sin(a) * r], 1)


# -- lanterns ----------------------------------------------------------------

def paper(p, rings, bays, dye, sag, sub=4, crease=0.0):
    """Skin over ribs. rings: (radius, height, share up) from the bottom."""
    n = bays * sub
    rng = p.rng
    u = np.arange(n + 1) / sub
    ang = u / bays * 2 * np.pi
    slack = 1 + rng.random(bays) * .8
    fl = u - np.floor(u)
    pull = 1 - (2 * fl - 1) ** 2
    bay = np.minimum(np.floor(u), bays - 1).astype(int)
    v, uv, uv2 = [], [], []
    for r, y, t in rings:
        arch = np.sin(np.pi * np.clip(t, 0, 1)) ** .6
        rr = r * (1 - sag * pull * slack[bay] * arch) + crease * r * pull * np.sin(t * 40 + slack[bay] * 9) * .15
        v.append(np.stack([rr * np.cos(ang), np.full(n + 1, y), -rr * np.sin(ang)], 1))
        uv.append(np.stack([u, np.full(n + 1, t)], 1))
        uv2.append(np.stack([np.full(n + 1, 100.0), bay.astype(float)], 1))
    v, uv, uv2 = np.vstack(v), np.vstack(uv), np.vstack(uv2)
    k = n + 1
    i = np.arange(len(rings) * k).reshape(len(rings), k)
    a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel()
    f = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n_ = np.zeros_like(v)
    for j in range(3): np.add.at(n_, f[:, j], fn)
    seam = i[:, 0], i[:, -1]
    s = n_[seam[0]] + n_[seam[1]]
    n_[seam[0]] = n_[seam[1]] = s
    part = p.add(v, unit(n_), uv, f, (0, 0, dye, 0), group="lantern")
    part["uv"], part["s"], part["paper"] = uv, None, uv2
    return part


def tassel(p, top, length, thick, look, glow_at=None):
    """Cord, bead, knot and a skirt of silk threads."""
    x, y, z = top
    p.tube([(x, y, z), (x, y - length * .2, z)], thick * .16, look, 6, group="lantern")
    y -= length * .2
    p.lathe([(.001, y - thick * .9), (thick * .5, y - thick * .75), (thick * .62, y - thick * .4), (thick * .45, y - thick * .05), (.001, y)], GILT, 12, (x, 0, z), group="lantern")
    y -= thick * .85
    p.lathe([(thick * .7, y - thick * 1.2), (thick * .66, y - thick * .5), (thick * .4, y)], look, 14, (x, 0, z), group="lantern")
    n, skirt = 34, length * .8 - thick * 1.7
    y -= thick * .6
    for k in range(n):
        a = k / n * 2 * np.pi + p.rng.random() * .1
        r0, r1 = thick * (.45 + .2 * p.rng.random()), thick * (.6 + .5 * p.rng.random())
        d = A([np.cos(a), 0, np.sin(a)])
        l = skirt * (.9 + .12 * p.rng.random())
        o = A([x, y, z])
        tone = (look[0], look[1], look[2], .3)
        p.tube([o + d * r0, o + d * (r0 * .4 + r1 * .75) + [0, -l * .3, 0], o + d * r1 + [0, -l * .7, 0], o + d * r1 * (.92 + .16 * p.rng.random()) + [0, -l, 0]],
               [thick * .15, thick * .15, thick * .12, thick * .05], tone, 4, caps=False, group="lantern")


def lantern_out(p, wick_share, body_low, body_high, hook, girth, swing=1.0, out=0.0):
    """Writes the single surface with sway and glow weights. out: how far in
    front of the origin it hangs, when a post carries it; the post is then a
    second surface."""
    lo, hi = p.bounds()
    base = lo[1]
    for q in p.parts: q["v"] = q["v"] - [0, base, 0]
    body_low, body_high, hook = body_low - base, body_high - base, hook - base
    p.shade(far=girth * 1.5, floor=False)
    rows = [q for q in p.parts if q["group"] == "lantern"] if out else p.parts
    off = np.cumsum([0] + [len(q["v"]) for q in rows])
    v = np.vstack([q["v"] for q in rows])
    uv2 = np.vstack([q["paper"] if "paper" in q else np.tile([q["s"], q["finish"]], (len(q["v"]), 1)) for q in rows])
    late = np.clip((body_low - v[:, 1]) / max(body_low - v[:, 1].min(), 1e-3), 0, 1) ** 1.4
    glow = np.where(uv2[:, 0] > 50, 0, np.exp(-np.clip(body_low - v[:, 1], 0, None) / (girth * .22)) * .7 * (v[:, 1] < body_low + girth * .02))
    glow = np.maximum(glow, np.where((uv2[:, 0] < 50) & (v[:, 1] > body_high - girth * .02), np.exp(-np.abs(v[:, 1] - body_high) / (girth * .1)) * .22, 0))
    wick = body_low + (body_high - body_low) * wick_share
    mesh.write(p.name, "props", [dict(
        name="lantern", vertex=v, normal=np.vstack([q["n"] for q in rows]), uv=np.vstack([q["uv"] for q in rows]), uv2=uv2,
        color=np.vstack([np.c_[tint(q), np.maximum(q["sky"], .45 if "paper" in q else 0)] for q in rows]),
        custom0=np.c_[late, glow, np.zeros((len(v), 2))],
        index=np.vstack([q["f"][:, ::-1] + o for q, o in zip(rows, off)]).ravel())] + [q for q in p.surfaces() if out and q["name"] != "lantern"])
    INFO[p.name].update(wick=round(float(wick), 4), hook=round(float(hook), 4), girth=girth, swing=swing, light=[0, round(float(wick), 4), out])
    INFO[p.name].update(dict(out=out) if out else dict(hang=round(float(hook), 4)))
    print(f"{p.name:22s}", sum(len(q["f"]) for q in rows), "tris", (p.bounds()[1] - p.bounds()[0]).round(2))


def round_lantern(name, across, bays, tail, post=None):
    """Northern courtyard lantern: silk on split-bamboo ribs between turned
    collars. Proportions from the lanterns of the Qiao family compound, Qi
    county (photographs on Wikimedia Commons, looked at, not used): body 0.8
    as high as wide, collars 0.45 of the width, gilt fretted edge, one tassel."""
    p = Prop(name, seed=len(name) + bays)
    R, H = across / 2, across * .8
    dye = srgb(196, 24, 14)
    rings = []
    e = np.radians(62)
    for i in range(19):
        a = -e + 2 * e * i / 18
        # A full round flattened a little at the poles.
        rings.append((R * np.cos(a) ** .92, H / 2 * np.sin(a) / np.sin(e), i / 18))
    paper(p, rings, bays, dye, .022)
    rc = rings[0][0]
    t = across * .035
    wood = ("plaster", .6, srgb(62, 18, 12) * 1.6, .04)
    for s in (-1, 1):
        y = s * H / 2
        o = [(rc * .80, y - s * t * .2), (rc * 1.02, y - s * t * .2), (rc * 1.05, y + s * t * .3), (rc * 1.05, y + s * t * 1.1), (rc * .98, y + s * t * 1.5),
             (rc * .95, y + s * t * 2.2), (rc * .80, y + s * t * 2.2), (rc * .80, y - s * t * .2)]
        p.lathe(o if s > 0 else o[::-1], wood, 36, group="lantern")
        p.lathe([(rc * 1.056, y + s * t * .42 - t * .1), (rc * 1.062, y + s * t * .42), (rc * 1.056, y + s * t * .42 + t * .1)], GILT, 36, group="lantern")
        # Gilt fret standing round the collar, cut as a row of cloud heads.
        n = max(14, int(bays * .75))
        for k in range(n):
            a = 2 * np.pi * (k + .5) / n
            w = 2 * np.pi * rc / n
            pts = [(-w * .46, 0), (w * .46, 0), (w * .46, t * .7), (w * .3, t * 1.05), (w * .16, t * .95), (0, t * 1.5), (-w * .16, t * .95), (-w * .3, t * 1.05), (-w * .46, t * .7)]
            rot = turn((0, 1, 0), np.degrees(-a) + 90) @ (np.eye(3) if s > 0 else turn((0, 0, 1), 180))
            p.plate(pts, t * .12, GILT, (np.cos(a) * rc * 1.0, y + s * t * 1.45, np.sin(a) * rc * 1.0), rot, bevel=0)
            p.parts[-1]["group"] = "lantern"
    # Bottom board and candle cup, wire bail and ring.
    y = -H / 2 - t * 1.4
    p.lathe([(.001, y - t * .3), (rc * .8, y - t * .3), (rc * .8, y + t * .2), (.001, y + t * .2)], wood, 24, group="lantern")
    top = H / 2 + t * 2.2
    hook = top + across * .30
    for s in (-1, 1):
        p.tube([(s * rc * .82, top - t, 0), (s * rc * .8, top + across * .06, 0), (s * rc * .4, top + across * .16, 0), (0, top + across * .2, 0)], across * .006, IRON, 6, group="lantern")
    ring = [(np.cos(a) * across * .025, top + across * .222 + np.sin(a) * across * .025, 0) for a in np.linspace(0, 2 * np.pi, 13)[:-1]]
    p.tube(ring, across * .005, IRON, 5, closed=True, group="lantern")
    p.tube([(0, top + across * .245, 0), (0, hook, 0)], across * .006, ("cloth", 0, srgb(80, 20, 14), 0), 5, group="lantern")
    silk = ("cloth", .25, srgb(188, 30, 20), .12)
    tassel(p, (0, -H / 2 - t * 1.6, 0), across * tail, across * .05, silk)
    up = out = 0.0
    if post:
        at, out = post(p); up = at - hook
        for q in p.parts:
            if q["group"] == "lantern": q["v"] = q["v"] + [0, up, out]
    lantern_out(p, .30, up - H / 2, up + H / 2, up + hook, R, out=out)


LANTERN = "Modelled from photographs of courtyard lanterns, Shanxi"


@prop("lantern", LANTERN)
def lantern_small(): round_lantern("lantern_small", .30, 20, .85)


@prop("lantern", LANTERN)
def lantern_medium(): round_lantern("lantern_medium", .46, 24, .8)


@prop("lantern", LANTERN)
def lantern_large(): round_lantern("lantern_large", .74, 28, .7)


@prop("lantern", "Modelled from photographs of street lantern posts, Pingyao; the lantern is lantern_medium", "post", stem=.21)
def lantern_post():
    def post(p):
        slab = ("plaster", -.4, srgb(160, 156, 145), .05)
        red = ("timber", .25, (1.5, .30, .20), .08)
        # Foot: a rough block, a dressed one, wedges round the tenon.
        p.box((.46, .16, .46), (0, .08, 0), slab, bevel=.02)
        p.box((.36, .26, .36), (0, .27, 0), slab, bevel=.03)
        p.lathe([(.10, .40), (.125, .41), (.115, .45), (.09, .46)], IRON, 4, start=45, sharp=20)
        p.box((.12, 2.62, .12), (0, 1.68, 0), red, bevel=.014)
        for y in (.62, 2.30): p.box((.132, .035, .132), (0, y, 0), IRON, bevel=.004)
        # Cap boards against the rain, and a turned knob.
        p.box((.24, .03, .24), (0, 3.0, 0), DARK, bevel=.008); p.box((.17, .035, .17), (0, 3.03, 0), DARK, bevel=.012)
        p.lathe([(.03, 3.045), (.045, 3.07), (.05, 3.10), (.03, 3.135), (.012, 3.15), (.001, 3.155)], red, 16)
        # The arm: bent out of the post, its end curled like a cloud.
        out = .56; t = np.linspace(0, 1, 15)
        z = -.10 + t * (out + .16); y = 2.66 + .20 * np.sin(t * np.pi * .62) - .02 * t
        p.tube(np.stack([z * 0, y, z], 1), .034 - .010 * t, red, 10, flat=1.35)
        e = np.linspace(0, 1, 12); a = 1.9 - e * 4.6; r = .055 * (1 - .62 * e)
        c = A([0, y[-1] + .052, z[-1] - .012])
        p.tube(c + np.stack([e * 0, -np.sin(a) * r * 1.0, np.cos(a) * r], 1), .022 - .010 * e, red, 8)
        # A brace cut from a crooked branch.
        b = np.linspace(0, 1, 9)
        p.tube(np.stack([b * 0, 2.30 + .47 * np.sin(b * np.pi / 2), .05 + .33 * b ** 1.4], 1), .022, red, 8, flat=1.3)
        # Hook under the arm.
        i = int(np.argmin(abs(z - out))); h = y[i]
        p.lathe([(.040, -.012), (.043, 0), (.040, .012)], IRON, 14, (0, h, out), turn((1, 0, 0), 90))
        k = np.linspace(-.4, np.pi * 1.25, 11)
        ring = h - .105
        p.tube(np.vstack([[0, h - .03, out], [0, h - .065, out], np.stack([k * 0, ring + .026 * np.sin(np.pi / 2 + k), out + .026 * np.sin(k)], 1)]), .0055, IRON, 6)
        return ring - .022, out
    round_lantern("lantern_post", .46, 24, .8, post)


@prop("lantern", "Modelled from Qing export watercolours of night watchmen: ringed paper cylinder on a wooden foot")
def lantern_watch():
    """Oiled paper over bamboo hoops that folds flat, carried on a stick."""
    p = Prop("lantern_watch", 5)
    R, H, n = .095, .27, 13
    rings = []
    for i in range(n * 4 + 1):
        t = i / (n * 4)
        fold = abs((t * n) % 1 - .5) * 2
        body = np.sin(np.pi * np.clip(t, .0, 1)) ** .35 * .22 + .78
        rings.append((R * body * (.945 + .055 * fold), H * t, t))
    k = 28
    part = paper(p, rings, k, srgb(226, 196, 140), 0, 1)
    around = part["uv"][:, 0] / k
    part["uv"] = np.c_[part["uv"][:, 1] * n + .5, .12 + .6 * np.abs(((around * 3) % 1) * 2 - 1)]
    for y0, y1, r in ((-.022, .006, .083), (H - .004, H + .02, .078)):
        p.lathe([(r * .7, y0), (r, y0), (r * 1.04, (y0 + y1) / 2), (r, y1), (r * .7, y1), (r * .7, y0)], DARK, 24, group="lantern")
    p.lathe([(.001, -.02), (.06, -.02), (.06, -.012), (.001, -.012)], DARK, 16, group="lantern")
    for s in (-1, 1): p.tube([(s * .072, H + .01, 0), (s * .066, H + .06, 0), (s * .02, H + .115, 0), (0, H + .12, 0)], .0022, IRON, 5, group="lantern")
    p.tube([(0, H + .12, 0), (0, H + .16, 0)], .002, ROPE, 5, group="lantern")
    lantern_out(p, .28, 0, H, H + .16, R, 1.4)


# -- carts and carrying ---------------------------------------------------------

def wheel(p, centre, radius, spokes, wide=.05, look=OLD, axis=(1, 0, 0)):
    """Spoked wheel with an iron tyre and stud nails."""
    r = between((0, 0, 0), axis)
    c = A(centre, float)
    rim = radius * .13
    p.lathe([(radius - rim, -wide / 2), (radius - .008, -wide / 2), (radius - .008, wide / 2), (radius - rim, wide / 2), (radius - rim, -wide / 2)], look, 40, c, r)
    p.lathe([(radius - .009, -wide * .42), (radius, -wide * .42), (radius, wide * .42), (radius - .009, wide * .42)], IRON, 40, c, r)
    hub = radius * .17
    p.lathe([(.02, -wide * 1.7), (hub * .62, -wide * 1.7), (hub * .7, -wide * .9), (hub, -wide * .6), (hub, wide * .6), (hub * .7, wide * .9), (hub * .62, wide * 1.7), (.02, wide * 1.7)], look, 20, c, r)
    for s in (-1, 1): p.lathe([(hub * .64, s * wide * 1.45 - .006), (hub * .74, s * wide * 1.45 - .006), (hub * .74, s * wide * 1.45 + .006), (hub * .64, s * wide * 1.45 + .006)], IRON, 20, c, r)
    for k in range(spokes):
        a = 2 * np.pi * k / spokes
        d = r @ A([np.cos(a), 0, np.sin(a)])
        p.beam(c + d * hub * .9, c + d * (radius - rim * .8), wide * .62, wide * .42, look, .004, up=axis)
        d2 = r @ A([np.cos(a + np.pi / spokes), 0, np.sin(a + np.pi / spokes)])
        p.lathe([(.001, 0), (.009, .001), (.006, .005), (.001, .007)], IRON, 6, c + d2 * radius * .999, between((0, 0, 0), d2))


@prop("cart", "Modelled from the wheelbarrow and hand carts of R. P. Hommel, China at Work, 1937 (looked at, not used)", "box")
def cart_hand():
    p = Prop("cart_hand", 2)
    w, l, h = .86, 1.55, .56
    for s in (-1, 1):
        p.beam((s * (w / 2 - .04), h, -l / 2 - .06), (s * (w / 2 - .04), h, l / 2 + 1.0), .062, .075, OLD, .008)
        p.lathe([(.0, 0), (.034, 0), (.036, .02), (.036, .12), (.03, .14), (0, .14)], OLD, 10, (s * (w / 2 - .04), h, l / 2 + .9), between((0, 0, 0), (0, 0, 1)))
        wheel(p, (s * (w / 2 + .1), .46, 0), .46, 14)
    for z in np.linspace(-l / 2, l / 2, 5): p.box((w, .05, .06), (0, h - .055, z), OLD, bevel=.006)
    p.box((w + .36, .07, .07), (0, .46, 0), OLD, bevel=.008)
    for s in (-1, 1): p.box((.07, .1, .1), (s * (w / 2 - .06), h - .09, 0), OLD, bevel=.008)
    x = -w / 2 + .01
    while x < w / 2 - .04:
        b = min(.10 + .05 * p.rng.random(), w / 2 - x)
        p.box((b - .006, .022, l + .04 * p.rng.random()), (x + b / 2, h + .048 + .004 * p.rng.random(), .01 * p.rng.normal()), ("planks", 0, (1.5, 1.4, 1.3), .2), turn((0, 1, 0), p.rng.normal() * .3), .004)
        x += b
    for s in (-1, 1):
        for z in np.linspace(-l / 2 + .08, l / 2 - .08, 4): p.beam((s * (w / 2 - .03), h + .03, z), (s * (w / 2 + .01), h + .33, z), .035, .035, OLD, .005)
        p.beam((s * (w / 2 + .012), h + .31, -l / 2), (s * (w / 2 + .012), h + .31, l / 2), .045, .04, OLD, .006)
        p.beam((s * (w / 2 - .0), h + .18, -l / 2), (s * (w / 2 - .0), h + .18, l / 2), .03, .028, OLD, .005)
    p.beam((w / 2 - .1, 0, l / 2 + .3), (w / 2 - .1, h, l / 2 + .3), .045, .045, OLD, .006)
    p.beam((-w / 2 + .1, 0, l / 2 + .3), (-w / 2 + .1, h, l / 2 + .3), .045, .045, OLD, .006)
    p.write()


def straw(p, count, where, length=(.12, .38), wide=.004, look=STRAW, bend=.25):
    """Loose stalks. where(rng) gives a point and the way it lies."""
    for _ in range(count):
        o, d = where(p.rng)
        l = p.rng.uniform(*length)
        d = unit(d)
        side = unit(np.cross(d, p.rng.normal(size=3)))
        m = o + d * l * .5 + side * l * bend * p.rng.uniform(-.4, .4)
        e = o + d * l
        a, b = np.cross(d, side) * wide * p.rng.uniform(.5, 1.2), 0
        v = A([o - a, o + a, m - a, m + a, e])
        n = np.tile(side, (5, 1))
        uv = A([[0, 0], [wide, 0], [0, l / 2], [wide, l / 2], [wide / 2, l]])
        f = A([(0, 1, 3), (0, 3, 2), (2, 3, 4)])
        p.add(np.vstack([v, v]), np.vstack([n, -n]), np.vstack([uv, uv]), np.vstack([f, f[:, ::-1] + 5]), look)


def heap(p, size, at, look, rough=.05, n=36, m=14, square=.55):
    """A mound: rounded box in plan, dome in height, lumpy."""
    phase = p.rng.random((6, 3)) * 7
    def lump(x, z): return sum(np.sin(x * (7 + 4 * k) + ph[0]) * np.cos(z * (6 + 5 * k) + ph[1]) / (k + 1.5) for k, ph in enumerate(phase))
    a = np.linspace(0, 2 * np.pi, n + 1)
    c, s = np.cos(a), np.sin(a)
    r = (np.abs(c) ** (2 / square) + np.abs(s) ** (2 / square)) ** (-square / 2)
    g = []
    for j in range(m + 1):
        t = j / m
        k = np.cos(t * np.pi / 2) ** .55
        x, z = r * c * k * size[0] / 2, r * s * k * size[2] / 2
        y = np.sin(t * np.pi / 2) ** .9 * size[1]
        bump = lump(x, z) * rough
        g.append(np.stack([x * (1 + bump), y * np.ones_like(x) + bump * size[1] * .7 * np.sin(t * np.pi), z * (1 + bump)], 1))
    g = A(g)
    g[:, -1] = g[:, 0]
    p.sheet(g[:, ::-1] + A(at), look, both=False)


@prop("cart", "Modelled from period photographs of Shanxi farm carts (Sidney Gamble, 1917-1932; looked at, not used)", "box", hides=True)
def cart_hay():
    p = Prop("cart_hay", 3)
    w, l, h = 1.15, 2.3, .72
    for s in (-1, 1):
        p.beam((s * (w / 2 - .06), h, -l / 2 - .1), (s * (w / 2 - .06), h - .1, l / 2 + 1.35), .085, .1, OLD, .012)
        wheel(p, (s * (w / 2 + .13), .62, -.1), .62, 16, .07)
    for z in np.linspace(-l / 2, l / 2, 7): p.box((w, .06, .08), (0, h - .02, z), OLD, bevel=.008)
    p.box((w + .5, .1, .1), (0, .62, -.1), OLD, bevel=.012)
    x = -w / 2
    while x < w / 2 - .05:
        b = min(.13 + .06 * p.rng.random(), w / 2 - x)
        p.box((b - .008, .028, l), (x + b / 2, h + .07, 0), ("planks", 0, (1.4, 1.35, 1.3), .2), bevel=.005)
        x += b
    for s in (-1, 1):
        for z in np.linspace(-l / 2 + .06, l / 2 - .06, 6): p.beam((s * (w / 2 - .02), h, z), (s * (w / 2 + .13), h + .62, z), .045, .045, OLD, .006)
        for t in (.45, .95): p.beam((s * (w / 2 - .02 + .15 * t), h + .62 * t, -l / 2 - .05), (s * (w / 2 - .02 + .15 * t), h + .62 * t, l / 2 + .05), .04, .04, OLD, .006)
    for z in (-l / 2, l / 2):
        for t in (.5, .95): p.beam((-w / 2 - .02, h + .6 * t, z), (w / 2 + .02, h + .6 * t, z), .04, .04, OLD, .006)
    heap(p, (w + .2, .85, l + .16), (0, h + .08, 0), STRAW, .07, 44, 16)
    def loose(rng):
        a, t = rng.random() * 2 * np.pi, rng.random() ** .8
        k = np.cos(t * np.pi / 2) ** .55
        c, s = np.cos(a), np.sin(a)
        r = (abs(c) ** 3.6 + abs(s) ** 3.6) ** (-1 / 3.6)
        o = A([r * c * k * (w + .16) / 2, h + .06 + np.sin(t * np.pi / 2) ** .9 * .83, r * s * k * (l + .1) / 2])
        return o, A([c * .6 + rng.normal() * .9, rng.normal() * .5 - .25 + .5 * t, s * .6 + rng.normal() * .9])
    straw(p, 1500, loose, (.12, .42), .005)
    def spill(rng): return A([rng.uniform(-.7, .7), h + .05, rng.uniform(-1.2, 1.2)]), A([rng.normal(), -.4, rng.normal()])
    straw(p, 120, spill)
    p.write(far=.5)


@prop("carry", "Modelled from the ladders in the Along the River scroll and still in use", "none")
def ladder():
    """Two peeled poles with rungs mortised through, 3.6 m."""
    p = Prop("ladder", 4)
    L = 3.6
    for s in (-1, 1):
        y = np.linspace(0, L, 14)
        p.tube(np.stack([s * (.24 - .02 * y / L) + np.sin(y * 1.3 + s) * .008, y, np.sin(y * .9) * .01], 1), .034 - .008 * y / L, TIMBER, 10)
    for y in np.arange(.3, L - .1, .33): p.tube([(-.285, y + p.rng.normal() * .006, 0), (0, y, .003), (.285, y + p.rng.normal() * .006, 0)], .017, TIMBER, 8)
    p.write()


@prop("carry", "Modelled from sorghum brooms in northern markets")
def broom():
    p = Prop("broom", 6)
    p.tube([(0, .42, 0), (.01, .9, 0), (0, 1.5, .01)], [.014, .013, .012], BAMBOO, 8)
    for y in (.36, .41, .46): p.tube([(np.cos(a) * .03, y, np.sin(a) * .024) for a in np.linspace(0, 2 * np.pi, 11)[:-1]], .004, ROPE, 5, closed=True)
    def where(rng):
        x = rng.normal() * .4
        return A([rng.normal() * .012, .47, rng.normal() * .008]), A([x, -1.35, rng.normal() * .12])
    straw(p, 260, where, (.42, .5), .005, ("thatch", 0, (2.6, 1.9, 1.1), .3), .12)
    p.write()


@prop("carry", "Modelled from water carriers' yokes, Hommel 1937")
def yoke():
    """Shoulder pole with two buckets on ropes, standing as it hangs."""
    p = Prop("yoke", 7)
    x = np.linspace(-.85, .85, 17)
    y = 1.28 + .06 * (1 - (x / .85) ** 2)
    p.tube(np.stack([x, y, x * 0], 1), .024 * (1 - .35 * np.abs(x / .85) ** 3), BAMBOO, 8, flat=.6)
    for s in (-1, 1):
        o = s * .82
        for a in (0, np.pi): p.tube([(o, 1.28, 0), (o + np.cos(a) * .13, .36, 0)], .006, ROPE, 5)
        bucket(p, (o, 0, 0), .165, .30)
    p.write()


def bucket(p, at, r, h, staves=14, look=TIMBER):
    x, _, z = at
    for k in range(staves):
        a0 = 2 * np.pi * k / staves
        half = np.pi / staves * .985
        pts = []
        for rr0, rr1 in ((r * .88, r), (r * .88 - .016, r - .016)):
            pts.append([(np.cos(a0 + e) * q, y, np.sin(a0 + e) * q) for e, (q, y) in ((-half, (rr0, 0)), (half, (rr0, 0)), (half, (rr1, h)), (-half, (rr1, h)))])
        o, i = A(pts[0]), A(pts[1])
        v = np.vstack([o, i])
        f = A([(0, 2, 1), (0, 3, 2), (4, 5, 6), (4, 6, 7), (3, 7, 6), (3, 6, 2), (0, 1, 5), (0, 5, 4)])
        run = np.r_[-1, 1, 1, -1] * r * half
        uv = np.c_[np.r_[run, run], np.r_[0, 0, h, h, 0, 0, h, h]]
        p.solid(v + A(at), f, look, 30, uv=uv)
    for y, t in ((h * .16, .016), (h * .72, .016)):
        q = r * (.88 + .12 * y / h)
        p.lathe([(q, y - t / 2), (q + .004, y - t / 2), (q + .005, y + t / 2), (q + .001, y + t / 2)], IRON, 28, at)
    p.lathe([(.001, .02), (r * .87, .02)][::-1], look, 20, at)


# -- goods --------------------------------------------------------------------------

def sack_mesh(p, size, at, rot, look, tied=True, seed=0):
    """Grain sack: a pillow of cloth, folds running in to a tied neck."""
    rng = np.random.default_rng(seed)
    n, m = 40, 26
    a = np.linspace(0, 2 * np.pi, n + 1)
    ph = rng.random(8) * 7
    g = []
    for j in range(m + 1):
        t = j / m
        body = np.sin(np.pi * np.clip(t * .93 + .035, 0, 1)) ** .42
        neck = 1.0
        if tied:
            neck = np.where(t > .8, np.interp(t, [.8, .9, .93, 1], [1, .42, .30, .62]), 1)
        sq = .62 if t < .8 else 1
        c, s = np.cos(a), np.sin(a)
        r = (np.abs(c) ** (2 / sq) + np.abs(s) ** (2 / sq)) ** (-sq / 2)
        fold = 0
        for k in range(4): fold = fold + np.sin(a * (5 + 3 * k) + ph[k] + t * (3 + k)) / (2 + k)
        amp = .012 + .055 * np.exp(-((t - .86) / .1) ** 2) * tied + .03 * np.exp(-(t / .1) ** 2)
        dent = .03 * np.sin(a * 2 + ph[5] + t * 5) + .025 * np.sin(t * 13 + ph[6]) * np.sin(a + ph[7])
        rr = r * body * neck * (1 + fold * amp * 1.4 + dent)
        y = t * (1 if not tied else 1.0)
        slump = .06 * np.sin(np.pi * t)
        g.append(np.stack([rr * c * size[0] / 2 + slump * size[0] * .4, np.full(n + 1, y * size[1]) + fold * amp * .12, rr * s * size[2] / 2], 1))
    g = A(g)
    g[:, -1] = g[:, 0]
    q = p.sheet((g @ A(rot).T)[:, ::-1] + A(at), look, both=False, uv=np.stack(np.meshgrid(a[::-1] * size[0] * .55, np.linspace(0, size[1], m + 1)), 2))
    if tied:
        c = g[int(.92 * m)].mean(0)
        r = np.linalg.norm(g[int(.92 * m)] - c, axis=1).mean() * 1.06
        for dy in (-.006, .006): p.tube([A(rot) @ (c + [np.cos(t) * r, dy, np.sin(t) * r]) + A(at) for t in np.linspace(0, 2 * np.pi, 13)[:-1]], .006, ROPE, 5, closed=True)


HEMP = ("cloth", -.3, srgb(168, 142, 104), .1)


@prop("goods", "Modelled from grain sacks in Gamble's Peking market photographs", "box")
def sack():
    p = Prop("sack", 8)
    sack_mesh(p, (.5, .82, .4), (0, 0, 0), np.eye(3), HEMP, True, 2)
    p.write()


@prop("goods", "As sack", "box")
def sacks():
    p = Prop("sacks", 9)
    for i, (at, tilt, yaw) in enumerate((((-.42, .19, -.1), 90, 8), ((.02, .2, .02), 88, -6), ((.44, .19, -.04), 91, 4), ((-.2, .47, 0), 90, -12), ((.24, .48, .03), 87, 10))):
        r = turn((0, 1, 0), yaw) @ turn((1, 0, 0), tilt)
        sack_mesh(p, (.46, .84, .38), A(at) - r @ A([0, .4, 0]), r, (HEMP[0], HEMP[1], HEMP[2], .2), True, 20 + i)
    sack_mesh(p, (.46, .8, .4), (.62, 0, .62), turn((0, 0, 1), -7) @ turn((1, 0, 0), -10), HEMP, True, 31)
    p.write()


def pot(p, profile, look, at=(0, 0, 0), n=40, drip=None, seed=1, wobble=.004):
    p.lathe(profile, look, n, at, wobble=wobble)
    if drip:
        # Glaze stops short of the foot in runs.
        t = p.parts[-1]
        y = t["v"][:, 1] - at[1]
        a = np.arctan2(t["v"][:, 2] - at[2], t["v"][:, 0] - at[0])
        rng = np.random.default_rng(seed)
        edge = drip[0] + drip[1] * sum(np.sin(a * k + rng.random() * 6) / k for k in (3, 5, 9, 14))
        bare = np.clip((edge - y) / .02 + .5, 0, 1)[:, None]
        t["tint"] = t["tint"] * (1 - bare) + srgb(150, 118, 84) * .55 * bare


GLAZE = ("plaster", 6.85, (.075, .032, .016), .1)
GLAZE_BLACK = ("plaster", 6.88, (.018, .014, .012), .08)
GLAZE_GREEN = ("plaster", 6.85, (.085, .125, .062), .06)
CLAY = ("plaster", -.2, srgb(150, 118, 84), .1)


def vat_profile(r, h, wall=.02, belly=.62, mouth=.86, foot=.55, lip=.03):
    t = np.linspace(0, 1, 15)
    out = [(foot * r + (r - foot * r) * np.sin(np.clip(x / belly, 0, 1) * np.pi / 2) if x < belly else r - (r - mouth * r) * ((x - belly) / (1 - belly)) ** 2.2, x * (h - lip)) for x in t]
    top = h - lip
    o = [(.001, 0)] + out + [(mouth * r + lip * .7, top + lip * .25), (mouth * r + lip * .8, h - lip * .3), (mouth * r + lip * .4, h), (mouth * r - wall * .4, h - lip * .2)]
    return o + [(max(x - wall, .001), y + (wall if i == 0 else 0)) for i, (x, y) in reversed(list(enumerate(out)))] + [(.001, wall)]


@prop("goods", "Modelled from brown-glazed Shanxi storage vats (gang)", "cylinder")
def vat():
    p = Prop("vat", 10)
    pot(p, vat_profile(.44, .84), GLAZE, n=48, drip=(.10, .035))
    p.write()


@prop("goods", "As vat, with a plank lid", "cylinder")
def vat_lidded():
    p = Prop("vat_lidded", 11)
    pot(p, vat_profile(.44, .84), GLAZE_BLACK, n=48, drip=(.12, .04), seed=4)
    x = -.41
    while x < .4:
        b = min(.13, .41 - x)
        c = x + b / 2
        l = 2 * np.sqrt(max(.42 ** 2 - c ** 2, .01))
        p.box((b - .004, .022, l), (c, .853, 0), TIMBER, bevel=.004)
        x += b
    for z in (-.16, .16): p.box((.62, .03, .045), (0, .878, z), TIMBER, bevel=.005)
    p.write()


@prop("goods", "As vat: a yard's water jar, full", "cylinder")
def vat_water():
    p = Prop("vat_water", 12)
    pot(p, vat_profile(.52, .78, belly=.7, mouth=.93), GLAZE_GREEN, n=48, drip=(.08, .03), seed=7)
    p.lathe([(.47, .665), (.001, .665)], ("plaster", 1.0, (.02, .025, .022), 0), 32)
    p.write()


def wine_jar(p, at, k=1.0, cap=True, look=GLAZE_BLACK, seed=1):
    r, h = .15 * k, .36 * k
    o = [(.001, 0), (.10 * k, 0), (.105 * k, .01 * k), (.132 * k, .1 * k), (r, .2 * k), (.146 * k, .26 * k), (.11 * k, .315 * k), (.066 * k, .335 * k), (.06 * k, .35 * k), (.07 * k, h), (.055 * k, h), (.05 * k, .33 * k), (.001, .32 * k)]
    t = [o[0]]
    for a, b in zip(o[:-1], o[1:]): t += [tuple(A(a) + (A(b) - A(a)) * s) for s in ((.5, 1) if np.hypot(b[0] - a[0], b[1] - a[1]) > .04 * k else (1,))]
    pot(p, t, look, at, 28, (.08 * k, .02 * k), seed)
    if cap:
        cloth = ("cloth", 0, srgb(150, 34, 26), .15)
        a = np.linspace(0, 2 * np.pi, 41)
        g = []
        for j, (rr, y, w) in enumerate(((.001, .378, 0), (.05, .378, .0), (.072, .37, .01), (.074, .35, .05), (.073, .338, .06), (.088, .325, .12), (.102, .312, .2))):
            q = rr * k * (1 + w * np.sin(a * 9 + seed))
            g.append(np.stack([np.cos(a) * q, np.full(41, y * k) - w * .02 * np.sin(a * 5), np.sin(a) * q], 1))
        p.sheet(A(g) + A(at), cloth, .002)
        p.tube([A(at) + [np.cos(t) * .078 * k, .342 * k, np.sin(t) * .078 * k] for t in np.linspace(0, 2 * np.pi, 15)[:-1]], .004 * k, ROPE, 5, closed=True)


@prop("goods", "Modelled from sealed wine jars with cloth stoppers", "cylinder")
def wine_jar_one():
    p = Prop("wine_jar_one", 13); wine_jar(p, (0, 0, 0)); p.write()


@prop("goods", "As wine_jar_one", "box")
def wine_jars():
    p = Prop("wine_jars", 14)
    k = 0
    for x in (-.32, 0, .32):
        for z in (-.16, .16):
            wine_jar(p, (x + p.rng.normal() * .008, 0, z + p.rng.normal() * .008), .96 + .08 * p.rng.random(), look=GLAZE_BLACK if k % 3 else GLAZE, seed=k); k += 1
    p.write()


SILKS = [srgb(128, 28, 30), srgb(38, 62, 92), srgb(178, 132, 48), srgb(60, 92, 74), srgb(196, 180, 150), srgb(92, 48, 84), srgb(168, 92, 60)]


def bolt(p, at, rot, r, l, tint, tail=.25):
    look = ("cloth", .42, tint, .05)
    n = 30
    a = np.linspace(0, 2 * np.pi, n + 1)
    # The outer turn lifts away into a short loose end.
    v = np.stack([np.cos(a) * (r + .004 * a / 6.28), np.sin(a) * (r + .004 * a / 6.28)], 1)
    tail_pts = [(r + .004, 0), (r + .008, -.03), (r + .02 * tail * 4, -r * .8), (r + .05 * tail * 4, -r * 1.02)]
    line = np.vstack([v, A(tail_pts)[1:]]) if tail else v
    g = A([[(x, z, y) for x, y in line] for z in (-l / 2, -l / 6, l / 6, l / 2)])
    uv = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    UV = np.stack(np.meshgrid(uv, [-l / 2, -l / 6, l / 6, l / 2]), 2) * 3.0
    p.sheet((g @ A(rot).T)[::-1] + A(at), look, uv=UV[::-1])
    for s in (-1, 1):
        prof, q, k = [], r, 0
        while q > .016:
            prof += [(q, s * (l / 2 - .001)), (q - .0028, s * (l / 2 - .0035))]; q -= .0055
        prof.append((.014, s * (l / 2 - .004)))
        prof = prof[:1] + prof[1:]
        p.lathe(prof if s < 0 else prof, (look[0], .1, tint * .8, .1), 24, at, A(rot), sharp=80)
        if s > 0:
            q = p.parts[-1]; 
        p.lathe([(.001, s * (l / 2 + .006)), (.013, s * (l / 2 + .006)), (.014, s * (l / 2 - .006))][::-1 if s > 0 else 1], PALE, 10, at, A(rot))
    # lathe faces outward only for rising profiles: point the ends the right way
    for q in p.parts[-4:]:
        y = (q["v"] - A(at)) @ A(rot)
        way = np.sign(y[:, 1].mean())
        d = A(rot) @ A([0, way, 0])
        g_ = np.cross(q["v"][q["f"][:, 1]] - q["v"][q["f"][:, 0]], q["v"][q["f"][:, 2]] - q["v"][q["f"][:, 0]]) @ d
        q["f"][g_ < 0] = q["f"][g_ < 0][:, ::-1]
        flip = q["n"] @ d < -.2
        q["n"][flip] *= -1


@prop("goods", "Modelled from silk shops in Qing export albums", "box")
def silk():
    p = Prop("silk", 15)
    lie = between((0, 0, 0), (1, 0, 0))
    r, k = .062, 0
    for row, y in ((4, r), (3, r + .107), (2, r + .214)):
        for i in range(row):
            bolt(p, (p.rng.normal() * .012, y, (i - (row - 1) / 2) * r * 2.02), lie @ turn((0, 1, 0), p.rng.random() * 360 if False else -100), r, .72, SILKS[k % 7], .12 if row != 2 else .25); k += 1
    p.write()


@prop("goods", "As silk")
def silk_bolt():
    p = Prop("silk_bolt", 16)
    bolt(p, (0, .065, 0), between((0, 0, 0), (1, 0, 0)) @ turn((0, 1, 0), -100), .065, .75, SILKS[0], .4)
    p.write()


@prop("goods", "Modelled from bamboo steamers in use", "cylinder")
def steamers():
    p = Prop("steamers", 17)
    r, y = .21, 0
    for k in range(4):
        h = .085
        x, z = p.rng.normal(size=2) * .005
        p.lathe([(r - .008, y), (r, y), (r, y + h), (r - .008, y + h), (r - .008, y)], BAMBOO, 40, (x, 0, z))
        for dy in (.012, h - .014): p.lathe([(r, y + dy - .009), (r + .006, y + dy - .008), (r + .006, y + dy + .008), (r, y + dy + .009)], (BAMBOO[0], .2, (1.0, .85, .6), .15), 40, (x, 0, z))
        for a in (0, 2.1, 4.2): p.box((.03, .045, .004), (x + np.cos(a) * (r + .007), y + h / 2, z + np.sin(a) * (r + .007)), ROPE, turn((0, 1, 0), 90 - np.degrees(a)), .001)
        y += h
    dome = [(r + .004, y), (r + .006, y + .02)] + [((r + .002) * np.cos(t), y + .02 + .062 * np.sin(t)) for t in np.linspace(.12, np.pi / 2 - .02, 9)]
    p.lathe(dome, BAMBOO, 40)
    for k in range(30):
        a = k / 30 * 2 * np.pi
        for tw in (-.9, .9): p.tube([((r + .003) * np.cos(t) * np.cos(a + tw * t), y + .022 + .062 * np.sin(t), (r + .003) * np.cos(t) * np.sin(a + tw * t)) for t in np.linspace(.1, 1.45, 6)], .0022, BAMBOO, 3, caps=False)
    p.tube([(-.03, y + .08, 0), (-.022, y + .105, 0), (.022, y + .105, 0), (.03, y + .08, 0)], .006, BAMBOO, 6)
    p.write()


PORCELAIN = ("plaster", 6.93, (.60, .62, .59), .02)
YIXING = ("plaster", 6.45, (.16, .055, .03), .05)


def cup(p, at, k=1.0, look=PORCELAIN, tea=True):
    p.lathe([(.001, .004), (.016, .004), (.017, 0), (.02, 0), (.02, .006), (.03, .014), (.037, .034), (.040, .05), (.038, .05), (.035, .034), (.027, .016), (.001, .012)] if k == 1 else
            [(x * k, y * k) for x, y in ((.001, .004), (.016, .004), (.017, 0), (.02, 0), (.02, .006), (.03, .014), (.037, .034), (.040, .05), (.038, .05), (.035, .034), (.027, .016), (.001, .012))], look, 24, at)
    if tea: p.lathe([(.036 * k, .04 * k), (.001, .04 * k)], ("plaster", 1, srgb(104, 62, 18) * .5, 0), 20, at)


@prop("table", "Modelled from Yixing teapots in the Met (looked at) and plain white cups")
def tea_set():
    p = Prop("tea_set", 18)
    tray = ("plaster", .8, srgb(74, 20, 14), .03)
    p.box((.42, .012, .27), (0, .012, 0), tray, bevel=.004)
    for s in (-1, 1):
        p.box((.42, .022, .010), (0, .024, s * .132), tray, bevel=.003)
        p.box((.010, .022, .27), (s * .206, .024, 0), tray, bevel=.003)
    o = A([-.08, .018, -.01])
    p.lathe([(.001, .003), (.036, 0), (.04, .004), (.058, .02), (.068, .045), (.062, .07), (.04, .084), (.036, .086)], YIXING, 36, o)
    p.lathe([(.039, .084), (.040, .089), (.03, .096), (.012, .1), (.008, .104), (.012, .112), (.008, .12), (.001, .122)], YIXING, 28, o)
    p.tube([o + q for q in ((.055, .038, 0), (.085, .046, 0), (.1, .07, 0), (.112, .09, 0))], [.014, .011, .008, .0065], YIXING, 12)
    p.tube([o + q for q in ((-.056, .068, 0), (-.085, .078, 0), (-.104, .062, 0), (-.098, .038, 0), (-.062, .028, 0))], [.007, .007, .0075, .007, .006], YIXING, 8)
    for x, z in ((.07, -.07), (.15, -.06), (.08, .07), (.16, .05)): cup(p, (x, .018, z))
    p.write()


@prop("table", "Plain market ware")
def bowls():
    p = Prop("bowls", 19)
    b = [(.001, .008), (.03, .008), (.032, 0), (.036, 0), (.036, .01), (.058, .026), (.076, .058), (.078, .062), (.075, .062), (.055, .03), (.034, .016), (.001, .014)]
    for i in range(6): p.lathe([(x, y + i * .017) for x, y in b], ("plaster", .9, srgb(196, 198, 190) if i % 3 else srgb(150, 168, 170), .05), 32, (p.rng.normal() * .002, 0, p.rng.normal() * .002))
    for x, z in ((.19, .02), (.14, .15)): p.lathe(b, ("plaster", .9, srgb(190, 194, 188), .05), 32, (x, 0, z))
    p.write()


# -- paper and pictures -----------------------------------------------------------------

def ink(p, name, grid, loose=0.0, both=True, part=(0, 0, 1, 1)):
    """A sheet from the atlas on a (rows down, columns, 3) grid."""
    x0, y0, x1, y1, _ = PRINTS[name]
    g = A(grid, float)
    R, C = g.shape[:2]
    u = np.linspace(part[0], part[2], C) * (x1 - x0) + x0
    v = np.linspace(part[1], part[3], R) * (y1 - y0) + y0
    n = unit(np.cross(np.gradient(g, axis=0), np.gradient(g, axis=1)))
    i = np.arange(R * C).reshape(R, C)
    a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel()
    f = np.concatenate([np.stack([a, d, c], 1), np.stack([a, c, b], 1)])
    hang = np.linspace(0, 1, R)[:, None] * np.ones(C)
    metres = np.stack([np.linalg.norm(g - g[:, :1], axis=2), np.linalg.norm(g - g[:1], axis=2)], 2)
    p.parts.append(dict(v=g.reshape(-1, 3), n=n.reshape(-1, 3), uv=np.stack(np.meshgrid(u, v), 2).reshape(-1, 2), f=f, s=0, finish=0,
                        tint=np.c_[hang.ravel() * loose, np.zeros((R * C, 2))], group="print", metres=metres.reshape(-1, 2)))


def print_write(p, **k):
    """As Prop.write, with the print surface's second UV in metres."""
    p.settle(k.pop("centre", True))
    p.shade(far=k.pop("far", .6), floor=k.pop("floor", True))
    out = p.surfaces()
    for s in out:
        if s["name"] == "print":
            s["uv2"] = np.vstack([q["metres"] for q in p.parts if q["group"] == "print"])
    mesh.write(p.name, "props", out, **k)
    print(f"{p.name:22s}", sum(len(q["f"]) for q in p.parts), "tris", (p.bounds()[1] - p.bounds()[0]).round(2))


def flat(w, h, y, z=0.0, rows=8, cols=4, curl=.0, x=0.0):
    u, v = np.meshgrid(np.linspace(-.5, .5, cols), np.linspace(0, 1, rows))
    return np.stack([x + u * w, y + h * (1 - v), z + curl * np.cos(u * np.pi) * w * .1 + curl * .02 * np.sin(v * 7)], 2)


def scroll(name, picture, high, mount):
    p = Prop(name, seed=len(name))
    wide = high * PRINTS[picture][4]
    above, below, side = high * .24, high * .15, .045
    H = high + above + below
    W = wide + side * 2
    cloth = ("cloth", .3, mount, .03)
    g = flat(W, H, .03, 0, 14, 3, .25)
    p.sheet(g[::-1], cloth, uv=np.stack(np.meshgrid(np.linspace(0, W, 3), np.linspace(0, H, 14)), 2) * 2.5, thick=.002)
    for y in (.03 + below - .012, .03 + below + high + .012):
        strip = flat(W, .024, y - .012, .0035, 2, 3, .25)
        p.sheet(strip[::-1], ("cloth", .4, mount * .45, .02), both=False)
    ink(p, picture, flat(wide, high, .03 + below, .004, 14, 3, .25), 0)
    p.tube([(-W / 2 - .03, .03, 0), (0, .03, 0), (W / 2 + .03, .03, 0)], .014, ("cloth", .3, mount * .8, 0), 12)
    for s in (-1, 1): p.lathe([(.001, -.02), (.016, -.02), (.019, -.01), (.014, .012), (.012, .03)], DARK, 14, (s * (W / 2 + .035), .03, 0), between((0, 0, 0), (-s, 0, 0)))
    p.box((W + .01, .012, .012), (0, .03 + H, 0), DARK, bevel=.003)
    for s in (-1, 1): p.tube([(s * W * .22, .035 + H, 0), (0, .10 + H, 0)], .0015, ("cloth", 0, mount * .5, 0), 4)
    p.lathe([(.001, 0), (.004, .002), (.004, .012), (.001, .014)], IRON, 6, (0, .098 + H, -.004))
    INFO[name].update(picture=picture)
    print_write(p, floor=False, far=.2)


for _n, _pic, _h, _m, _who in (("scroll_landscape", "landscape", .92, srgb(150, 152, 138), "Zhang Yu, Spring Clouds at the Pine Studio, 1366, Met 41185"),
                               ("scroll_old_tree", "old_tree", 1.25, srgb(142, 122, 92), "Wu Zhen, Bamboo, Old Tree, and Rock, 1338, Met 39547"),
                               ("scroll_bamboo", "bamboo", 1.45, srgb(170, 168, 142), "Xia Chang, Windblown Bamboo, about 1460, Met 44590"),
                               ("scroll_peonies", "peonies", 1.4, srgb(86, 74, 58), "Unidentified, Birds and Flowers, Met 40424"),
                               ("scroll_plum", "plum", 1.07, srgb(74, 88, 82), "Ni Jing, Wintry Plum, 14th century, Met 41191"),
                               ("scroll_cranes", "cranes", 1.35, srgb(132, 104, 78), "Shen Quan, Cranes, Peach Tree, and China Rose, Met 36105")):
    def _f(n=_n, a=_pic, h=_h, m=_m): scroll(n, a, h, m)
    _f.__name__ = _n
    prop("picture", _who + ", CC0")(_f)


@prop("furniture", "Unidentified, Retreats in the Spring Hills, 12th century, Met 40056, CC0, in a folding screen after Ming pieces", "box")
def screen_hills():
    p = Prop("screen_hills", 21)
    w, h, t = .56, 1.75, .032
    wood = ZITAN
    x, z = 0.0, 0.0
    for k in range(4):
        yaw = 24 if k % 2 else -24
        r = turn((0, 1, 0), yaw)
        o = A([x, 0, z]) + r @ A([w / 2, 0, 0])
        q = lambda v: r @ A(v, float) + o
        for s in (-1, 1): p.box((.036, h, t), q((s * (w / 2 - .018), h / 2, 0)), wood, r, .004)
        for y in (.10, .50, .56, 1.60, h - .02): p.box((w - .07, .036, t), q((0, y, 0)), wood, r, .004)
        p.box((w - .07, .36, .012), q((0, .30, 0)), wood, r, .002)
        for a, b in (((-.16, .2), (.16, .2)), ((-.16, .4), (.16, .4)), ((-.16, .2), (-.16, .4)), ((.16, .2), (.16, .4))):
            for s in (-1, 1): p.beam(q((*a, s * .008)), q((*b, s * .008)), .012, .008, wood, .002, up=r @ A([0, 0, 1.0]))
        p.box((w - .07, .10, .010), q((0, 1.675, 0)), wood, r, .002)
        g = flat(w - .07, 1.0, .58, .003, 6, 3)
        ink(p, f"hills_{k}", g @ r.T + o)
        g = flat(w - .07, 1.0, .58, -.003, 6, 3) * [-1, 1, 1]
        ink(p, f"hills_{3 - k}", g @ r.T + o)
        if k < 3:
            e = q((w / 2, 0, 0))
            for y in (.4, 1.4): p.box((.012, .06, .006), (e[0], y, e[2] + (.018 if k % 2 else -.018)), GILT, bevel=.001)
        x, _, z = o + r @ A([w / 2, 0, 0])
    print_write(p)


@prop("furniture", "Modelled from a Ming recessed-leg table, Met 1984; tools after scholars' desks in woodcuts", "box")
def desk():
    p = Prop("desk", 22)
    wood = HUALI
    w, d, h = 1.55, .72, .82
    p.box((w, .036, d), (0, h - .018, 0), wood, bevel=.006)
    for s in (-1, 1): p.box((.05, .05, d + .01), (s * (w / 2 + .012), h - .02, 0), wood, bevel=.008)
    for sx in (-1, 1):
        for sz in (-1, 1): p.beam((sx * (w / 2 - .22), 0, sz * (d / 2 - .06)), (sx * (w / 2 - .25), h - .036, sz * (d / 2 - .075)), .05, .044, wood, .01)
        for y in (.22, .30): p.beam((sx * (w / 2 - .228), y, -d / 2 + .06), (sx * (w / 2 - .228), y, d / 2 - .06), .03, .026, wood, .006)
        for sz in (-1, 1): p.plate([(0, 0), (.16, 0), (.15, -.03), (.06, -.045), (.03, -.10), (0, -.12)], .018, wood, (sx * (w / 2 - .25), h - .036, sz * (d / 2 - .075)), np.eye(3) if sx < 0 else turn((0, 1, 0), 180), .003)
    for sz in (-1, 1): p.box((w - .5, .055, .018), (0, h - .064, sz * (d / 2 - .075)), wood, bevel=.004)
    # Letter being written, ledgers, brush rest, brushes, inkstone, water pot, scroll jar.
    r = turn((0, 1, 0), 7)
    lie = lambda ww, hh, at, yaw, y: (np.stack(np.meshgrid(np.linspace(-ww / 2, ww / 2, 5), np.linspace(-hh / 2, hh / 2, 4)), 2)[..., [0, 0, 1]] * [1, 0, 1]) @ turn((0, 1, 0), yaw).T + A([at[0], y, at[1]])
    p.box((.62, .003, .36), (.02, h + .002, .13), ("cloth", 0, srgb(58, 62, 58), 0), bevel=.001)
    g = lie(.5, .3175, (.02, .12), 3, h + .0055); g[:, 0, 1] += .006; g[0, :, 1] += .004
    ink(p, "letter_bold", g)
    for k, (x, z, yaw) in enumerate(((-.55, -.06, 4), (-.552, -.055, -6), (-.548, -.06, 9))):
        y = h + .012 + k * .024
        p.box((.2, .021, .27), (x, y, z), ("cloth", .2, srgb(52, 66, 88) if k != 1 else srgb(96, 72, 44), .1), turn((0, 1, 0), yaw), .002)
        p.box((.194, .015, .266), (x + .004, y, z + .003), ("plaster", -.2, srgb(214, 200, 168), 0), turn((0, 1, 0), yaw), .001)
    ink(p, "ledger_0", lie(.195, .26, (-.30, -.02), 90 - 82, h + .0035))
    ink(p, "ledger_1", lie(.195, .26, (-.498, .245), 12, h + .003))
    s = A([.42, h, .02])
    ink_stone = ("rock", .35, srgb(48, 48, 52) * .9, 0)
    p.plate([(q[0] * .062, q[1] * .10) for q in np.sign(circle(28)) * np.abs(circle(28)) ** .55], .024, ink_stone, s + [0, .012, 0], turn((1, 0, 0), 90), .004)
    p.lathe([(.048, .0245), (.044, .0215), (.001, .0212)][::-1], ("rock", .9, (.03, .03, .035), 0), 24, s + [0, .002, .015])
    p.box((.018, .014, .07), s + [.09, .012, 0], ("rock", .5, (.04, .04, .045), 0), turn((0, 1, 0), 14), .003)
    rest = A([.40, h, -.18])
    p.plate([(-.07, 0), (.07, 0), (.066, .018), (.05, .03), (.036, .02), (.018, .044), (0, .024), (-.022, .038), (-.04, .02), (-.054, .028), (-.066, .016)], .018, ("rock", .3, srgb(120, 124, 116), 0), rest, None, .003)
    for k, x in enumerate((-.03, .008, .043)):
        a, b = rest + A([x, .027 + .004 * k, .09]), rest + A([x + .004, .03, -.12])
        d_ = unit(a - b)
        p.tube([b, a], .0042, BAMBOO if k != 1 else DARK, 8)
        p.tube([a, a + d_ * .012, a + d_ * .028, a + d_ * .04], [.0052, .0066, .0045, .0006], ("cloth", 0, srgb(46, 40, 34) if k else srgb(170, 150, 120), 0), 8)
    p.lathe([(.001, 0), (.022, 0), (.034, .012), (.036, .026), (.024, .04), (.02, .04), (.028, .026), (.001, .01)], GLAZE_GREEN, 24, (.56, h, .06))
    j = A([.62, h, -.2])
    p.lathe([(.001, 0), (.075, 0), (.08, .01), (.078, .2), (.082, .21), (.074, .21), (.07, .012), (.001, .012)], ("plaster", .95, srgb(206, 212, 208), 0), 32, j)
    for k in range(6):
        a = k * 1.1
        b0, b1 = j + A([np.cos(a) * .03, .02, np.sin(a) * .03]), j + A([np.cos(a) * (.045 + .02 * (k % 2)), .33 + .05 * p.rng.random(), np.sin(a) * .05])
        p.tube([b0, b1], .014, ("plaster", -.1, srgb(212, 198, 164), .1), 10)
        p.tube([b1 - (b1 - b0) * .02, b1 + (b1 - b0) * .05], .005, DARK, 6)
    p.lathe([(.001, 0), (.03, 0), (.034, .006), (.012, .02), (.01, .075), (.03, .085), (.034, .1), (.03, .1), (.024, .092), (.001, .09)], BRONZE, 20, (-.66, h, -.22))
    p.tube([(-.66, h + .09, -.22), (-.66, h + .17, -.22)], .009, ("plaster", .5, srgb(200, 170, 120), 0), 8)
    INFO["desk"]["light"] = [-.66, round(h + .19, 3), -.22]
    print_write(p)


@prop("table", "Loose sheets and rolls; calligraphy by Huang Tingjian, about 1095, Met 39918, CC0")
def papers():
    p = Prop("papers", 23)
    lie = lambda ww, hh, at, yaw, y: (np.stack(np.meshgrid(np.linspace(-ww / 2, ww / 2, 7), np.linspace(-hh / 2, hh / 2, 5)), 2)[..., [0, 0, 1]] * [1, 0, 1]) @ turn((0, 1, 0), yaw).T + A([at[0], y, at[1]])
    for k, (n, w, hh, at, yaw) in enumerate((("letter_wild", .46, .235, (0, 0), 8), ("ledger_1", .19, .255, (.17, .06), -14), ("bill", .15, .215, (-.17, .07), 24))):
        g = lie(w, hh, at, yaw, .002 + k * .0012)
        g[:, -1, 1] += .012; g[-1, :, 1] += .006 * (k + 1)
        ink(p, n, g)
    for k, (x, z, yaw) in enumerate(((.02, -.16, 6), (.07, -.2, -3), (.04, -.178, 2))): p.tube([A([x, .016 + (.024 if k == 2 else 0), z]) + turn((0, 1, 0), yaw) @ A([s * .16, 0, 0]) for s in (-1, 0, 1)], .015, ("plaster", -.1, srgb(214, 200, 166), .1), 12)
    print_write(p)


def cloth_sign(name, tint):
    """Shop cloth on a bracket: hangs from its rod 0.62 m out from the wall."""
    p = Prop("sign_" + name, seed=len(name))
    w, h = .5, .95
    g = flat(w, h, .02, 0, 12, 5, .5)
    ink(p, "sign_" + name, g, .8)
    g2 = flat(w, h, .02, -.003, 12, 5, .5)[:, ::-1]
    ink(p, "sign_" + name, g2, -.8)
    p.tube([(-w / 2 - .05, h + .03, 0), (w / 2 + .05, h + .03, 0)], .013, DARK, 10)
    for s in np.linspace(-.42, .42, 5): p.tube([(s * w + np.cos(a) * .001, h + .03 + np.cos(a) * .017, np.sin(a) * .017) for a in np.linspace(0, 2 * np.pi, 9)[:-1]], .004, ROPE, 4, closed=True)
    p.beam((-w / 2 - .32, h + .10, 0), (w / 2 + .04, h + .10, 0), .035, .035, DARK, .005)
    p.beam((-w / 2 - .30, h - .25, 0), (-w / 2 + .05, h + .09, 0), .028, .028, DARK, .004)
    for s in (-.4, .4): p.tube([(s * w, h + .04, 0), (s * w, h + .09, 0)], .005, ROPE, 5)
    print_write(p, centre=False, floor=False)
    INFO[p.name].update(note="wall is at -x")


for _n in ("tea", "wine", "pawn", "medicine", "rice", "cloth"):
    def _f(n=_n): cloth_sign(n, None)
    _f.__name__ = "sign_" + _n
    prop("sign", "Shop cloths after the street scenes in Along the River; characters set in LXGW WenKai TC (OFL)")(_f)


@prop("sign", "Modelled from Qing military flags in photographs")
def banner():
    p = Prop("banner", 25)
    H = 4.2
    y = np.linspace(0, H, 12)
    p.tube(np.stack([np.sin(y * .7) * .006, y, y * 0], 1), .024 - .008 * y / H, TIMBER, 10)
    p.lathe([(.001, 0), (.016, .0), (.024, .03), (.012, .06), (.02, .08), (.03, .13), (.02, .22), (.001, .32)], BRONZE, 12, (0, H - .02, 0))
    tassel_look = ("cloth", .1, srgb(140, 30, 24), .2)
    def hair(rng):
        a = rng.random() * 6.28
        return A([np.cos(a) * .02, H + .04, np.sin(a) * .02]), A([np.cos(a) * .35, -1, np.sin(a) * .35])
    straw(p, 60, hair, (.16, .22), .007, tassel_look, .1)
    n, m = 30, 22
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m))
    w, h = 1.15, 1.7 * (1 - .22 * u)
    x = .025 + u * w * .95
    yy = H - .22 - v * h - .12 * u * u * (1 + v)
    zz = u * (.12 * np.sin(u * 7 + v * 2.2) + .05 * np.sin(u * 15 + v * 5 + 1))
    g = np.stack([x, yy, zz], 2)
    p.sheet(g[::-1], ("cloth", .1, srgb(128, 34, 28), .03), .003)
    border = ("cloth", .1, srgb(176, 142, 74), .03)
    e = 3
    for q in (g[:e], g[-e:], g[:, -e:]):
        for s in (-1, 1): p.sheet(q[::-1] + [0, 0, s * .0035], border, both=True)
    p.write(settle=True, floor=False)


# -- the watch and the temple ---------------------------------------------------------------

STEEL = ("plaster", 2.72, (.33, .33, .325), .06)
SHAFT = ("timber", .35, (1.3, .2, .13), .1)


def pole_arm(p, foot, top, kind):
    a, b = A(foot, float), A(top, float)
    p.tube([a, (a + b) / 2, b], .0145, SHAFT, 10)
    r = between(a, b)
    p.lathe([(.001, -.02), (.012, 0), (.0165, .02), (.0165, .09), (.015, .1)], IRON, 10, a, r)
    q = lambda x, y, z=0: b + r @ A([x, y, z])
    p.lathe([(.0165, -.12), (.019, -.1), (.017, -.02), (.021, 0), (.014, .03), (.001, .035)], IRON, 12, b, r)
    def tuft(rng):
        t = rng.random() * 6.28
        return q(np.cos(t) * .015, -.08, np.sin(t) * .015), r @ A([np.cos(t) * .45, -1, np.sin(t) * .45])
    straw(p, 46, tuft, (.1, .15), .006, ("cloth", 0, srgb(132, 26, 20), .25), .1)
    if kind == "spear":
        o = [(0, .02), (.012, .04), (.03, .10), (.026, .16), (.010, .28), (0, .33)]
        blade(p, o + [(-x, y) for x, y in o[-2:0:-1]], .012, b, r)
    elif kind == "glaive":  # guandao: broad curved blade with a spur
        o = [(-.018, .02), (.02, .02), (.05, .10), (.082, .22), (.085, .34), (.055, .45), (.0, .52), (.02, .42), (.012, .32), (-.03, .29), (-.012, .25), (-.018, .14)]
        blade(p, o, .012, b, r)
    else:  # ji: spear with a crescent
        o = [(0, .02), (.011, .04), (.026, .12), (.022, .18), (.009, .29), (0, .34)]
        blade(p, o + [(-x, y) for x, y in o[-2:0:-1]], .012, b, r)
        t = np.linspace(-1.15, 1.15, 12)
        moon = [(.05 + .085 * np.cos(x), .08 + .10 * np.sin(x)) for x in t] + [(.015 + .085 * np.cos(x), .08 + .088 * np.sin(x)) for x in t[::-1] * .93]
        blade(p, moon, .008, b, r)
        for y in (.05, .11): p.beam(q(.0, y), q(.075, y), .008, .008, IRON, .002, up=r @ A([0, 0, 1.0]))


def blade(p, outline, thick, at, rot):
    """Ground edges: thick along the middle, nothing at the rim."""
    from shapely.geometry import Polygon
    o = A(outline, float)
    if Polygon(o).exterior.is_ccw is False: o = o[::-1]
    inner = Polygon(o).buffer(-.35 * min(np.ptp(o[:, 0]), np.ptp(o[:, 1])) * .5)
    import mapbox_earcut as earcut
    if inner.is_empty or inner.geom_type != "Polygon":
        return p.plate(o, thick * .5, STEEL, at, rot, .0015)
    c = A(inner.exterior.simplify(.002).coords)[:-1]
    if inner.exterior.is_ccw is False: c = c[::-1]
    for z in (1, -1):
        v = np.vstack([np.c_[o, np.zeros(len(o))], np.c_[c, np.full(len(c), thick / 2 * z)]])
        ring = earcut.triangulate_float64(np.vstack([o, c[::-1]]), np.array([len(o), len(o) + len(c)], np.uint32)).reshape(-1, 3).astype(int)
        ring = np.where(ring >= len(o), len(o) + len(c) - 1 - (ring - len(o)), ring)
        cap = earcut.triangulate_float64(c, np.array([len(c)], np.uint32)).reshape(-1, 3).astype(int) + len(o)
        f = np.vstack([ring, cap])
        g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])[:, 2] * z
        f[g < 0] = f[g < 0][:, ::-1]
        p.solid(v, f, STEEL, 12, at, rot, uv=v[:, :2] * 1.0)


@prop("watch", "Modelled from Qing arms in the Met (36.25.1777 and others; looked at)", "box")
def weapon_rack():
    p = Prop("weapon_rack", 26)
    wood = ("timber", .3, (1.5, .22, .14), .1)
    w = 1.7
    for s in (-1, 1):
        p.beam((s * w / 2, 0, 0), (s * w / 2, 1.32, 0), .07, .07, wood, .01)
        p.box((.09, .07, .62), (s * w / 2, .035, 0), wood, bevel=.012)
        for z in (-1, 1): p.beam((s * w / 2, .06, z * .24), (s * w / 2, .36, z * .02), .04, .04, wood, .006)
        p.lathe([(.04, 0), (.05, .02), (.036, .035), (.046, .06), (.03, .1), (.001, .11)], GILT, 14, (s * w / 2, 1.32, 0))
    p.box((w + .2, .07, .05), (0, 1.24, 0), wood, bevel=.01)
    p.box((w, .09, .14), (0, .2, 0), wood, bevel=.01)
    for k, x in enumerate(np.linspace(-.66, .66, 7)):
        p.box((.012, .07, .06), (x - .032, 1.24, .05), wood, bevel=.003); p.box((.012, .07, .06), (x + .032, 1.24, .05), wood, bevel=.003)
        if k == 4: continue  # one is out
        l = 1.95 + .1 * p.rng.random()
        pole_arm(p, (x + p.rng.normal() * .008, .25, .035), (x + p.rng.normal() * .015, .25 + l, .055), ("spear", "glaive", "spear", "ji", "", "glaive", "spear")[k])
    p.write()


@prop("watch", "Modelled from watch-tower drums (Drum Tower, Xi'an; photographs looked at)", "box")
def drum():
    p = Prop("drum", 27)
    R, L, y = .56, .78, 1.12
    ax = between((0, 0, 0), (0, 0, 1))
    c = A([0, y, 0])
    body = ("plaster", .6, srgb(118, 26, 18) * 1.5, .03)
    t = np.linspace(-1, 1, 15)
    p.lathe([(R * (1 + .13 * (1 - x * x)), x * L / 2) for x in t], body, 48, c, ax)
    hide = ("cloth", -.1, srgb(198, 172, 126), 0)
    for s in (-1, 1):
        o = [(R * 1.03, s * (L / 2 - .075)), (R * 1.022, s * (L / 2 - .02)), (R * 1.0, s * (L / 2 + .004)), (R * .96, s * (L / 2 + .010)), (R * .5, s * (L / 2 + .011)), (.001, s * (L / 2 + .011))]
        tones = [srgb(150, 118, 78), srgb(170, 138, 94), srgb(180, 150, 106), srgb(196, 168, 122), srgb(188, 160, 116), srgb(128, 98, 66)]
        p.lathe(o if s > 0 else o[::-1], hide, 48, c, ax, tones=tones if s > 0 else tones[::-1], sharp=80)
        for ring, r in ((.030, 1.029), (.058, 1.034)):
            for k in range(52):
                a = 2 * np.pi * (k + .5 * (ring > .04)) / 52
                d = ax @ A([np.cos(a), 0, np.sin(a)])
                p.lathe([(.011, 0), (.0095, .005), (.001, .009)], GILT, 7, c + d * R * r + ax @ A([0, s * (L / 2 - ring), 0]), between((0, 0, 0), d))
    for a in (.35, np.pi - .35):
        d = ax @ A([np.cos(a), 0, -np.sin(a)])
        o = c + d * R * 1.13
        p.tube([o + d * .02 + ax @ A([0, np.cos(t_) * .05, 0]) + unit(np.cross(d, [0, 0, 1])) * np.sin(t_) * .05 - [0, .05, 0] for t_ in np.linspace(0, 2 * np.pi, 13)[:-1]], .007, IRON, 6, closed=True)
    wood = ("timber", .35, (.8, .2, .13), .1)
    for z in (-.25, .25):
        for s in (-1, 1):
            p.beam((s * .62, 0, z * 1.35), (s * .47, y - .24, z), .075, .07, wood, .012)
            p.box((.13, .1, .1), (s * .62, .05, z * 1.35), wood, bevel=.02)
        g = [(np.cos(a) * (R * 1.09), y + np.sin(a) * (R * 1.09), z) for a in np.linspace(np.pi * 1.18, np.pi * 1.82, 12)]
        p.tube(g, .038, wood, 8)
        p.box((1.08, .06, .055), (0, .34, z * 1.24), wood, bevel=.01)
    for s in (-1, 1):
        p.box((.05, .055, .62), (s * .57, .30, 0), wood, bevel=.01); p.box((.05, .05, .5), (s * .5, .74, 0), wood, bevel=.01)
    for s in (-1, 1): 
        p.tube([(s * .06 - .03, .36 + .02, -.36), (s * .06 + .02, .38, .3)], .014, PALE, 8)
        p.lathe([(.001, -.04), (.026, -.03), (.034, 0), (.026, .03), (.001, .04)], ("cloth", 0, srgb(150, 40, 30), 0), 12, (s * .06 + .022, .385, .33), between((0, 0, 0), (0, 0, 1)))
    p.write()


@prop("temple", "Modelled from Ming temple bells (Great Bell Temple, Beijing; photographs looked at)", "box")
def bell():
    """Bronze bell with bosses and cloud-scalloped mouth in a timber frame."""
    p = Prop("bell", 28)
    look = BRONZE
    H, R, y0 = 1.25, .5, .62
    n, m = 72, 22
    a = np.linspace(0, 2 * np.pi, n + 1)
    def shape(t): return R * (.62 + .10 * t ** .7 + .28 * (1 - t) ** 0 * 0 + .28 * (1 - np.cos((1 - t) * 1.25)) * 1.0) if t < .93 else R * (.62 + .10 * .93 ** .7) * np.cos(np.clip((t - .93) / .07, 0, 1) * 1.25)
    lobes = np.abs(np.cos(a * 4)) ** .7 * .055
    for inner in (0, 1):
        g = []
        for j in range(m + 1):
            t = j / m
            r = shape(t) - inner * .045
            band = 0 if inner else .010 * sum(np.exp(-((t - b) / .008) ** 2) for b in (.10, .13, .40, .43, .72, .75, .92))
            seam = 0 if inner else .008 * (np.abs(np.cos(a * 2)) > .992) * (.13 < t < .72)
            y = y0 + t * (H - inner * .05) + (1 - lobes / .055) * .055 * np.exp(-t * 14)
            g.append(np.stack([np.cos(a) * (r + band + seam), y, np.sin(a) * (r + band + seam)], 1))
        g = A(g); g[:, -1] = g[:, 0]
        p.sheet(g[:, ::-1] if not inner else g, look, both=False)
        if not inner: outer = g
        else:
            rim = np.stack([g[0], outer[0]])
            p.sheet(rim, look, both=True)
    for q in range(4):
        for i in range(3):
            for j in range(3):
                t = .49 + .085 * j
                b = q * np.pi / 2 + np.pi / 4 + (i - 1) * .24
                d = A([np.cos(b), 0, np.sin(b)])
                p.lathe([(.034, 0), (.03, .012), (.018, .022), (.014, .034), (.001, .042)], look, 12, d * (shape(t) - .004) + [0, y0 + t * H, 0], between((0, 0, 0), d))
    for b in (0, np.pi):
        d = A([np.cos(b), 0, np.sin(b)])
        p.lathe([(.075, 0), (.07, .012), (.05, .014), (.045, .008), (.001, .010)], look, 24, d * (shape(.2) - .002) + [0, y0 + .2 * H, 0], between((0, 0, 0), d))
    top = y0 + H
    for s in (-1, 1): p.tube([(s * .13, top - .04, 0), (s * .15, top + .06, .02 * s), (s * .11, top + .14, .01), (s * .04, top + .18, 0), (0, top + .17, 0)], [.036, .034, .03, .034, .03], look, 10)
    for s in (-1, 1): p.tube([(s * .15, top + .06, 0), (s * .19, top + .09, .03), (s * .2, top + .13, 0)], [.022, .014, .003], look, 7)
    wood = ("timber", .2, (1.3, .26, .17), .1)
    W, T = 1.75, top + .42
    for s in (-1, 1):
        p.lathe([(.10, .16), (.095, T * .6), (.085, T)], wood, 20, (s * W / 2, 0, 0))
        p.lathe([(.16, 0), (.17, .03), (.165, .10), (.12, .15), (.10, .18)], STONE, 24, (s * W / 2, 0, 0))
        for z in (-1, 1): p.beam((s * W / 2, .10, z * .52), (s * W / 2, 1.1, z * .05), .08, .07, wood, .012)
        p.box((.13, .1, 1.25), (s * W / 2, .05, 0), wood, bevel=.02)
    p.box((W + .55, .16, .13), (0, T - .10, 0), wood, bevel=.02)
    p.box((W + .3, .09, .09), (0, T - .32 + .06, 0), wood, bevel=.012)
    p.tube([(np.cos(a_) * .02 , top + .155 + (T - top - .13) * .5 + np.sin(a_) * (T - top - .13) * .5, np.sin(a_ * .0) + np.cos(a_) * .09) for a_ in np.linspace(0, 2 * np.pi, 17)[:-1]], .016, IRON, 8, closed=True)
    log = lambda x: (x, y0 + .24 * H, .95)
    p.tube([(-.05, y0 + .25 * H, .62), (0, y0 + .25 * H, 1.0), (0, y0 + .25 * H, 1.55)], .055, TIMBER, 14)
    for z in (.78, 1.4): p.tube([(0, y0 + .25 * H + .05, z), (0, T - .16, z * .16 + .02)], .008, ROPE, 5)
    p.write(target=15000)


@prop("temple", "Modelled from Ming bronze tripod burners in the Met (looked at)", "cylinder", smokes=True)
def incense_burner():
    p = Prop("incense_burner", 29)
    b = BRONZE
    p.lathe([(.001, .30), (.12, .30), (.24, .34), (.30, .44), (.315, .54), (.29, .62), (.255, .655), (.25, .70), (.30, .74), (.315, .765), (.31, .78), (.275, .78), (.262, .76), (.23, .70), (.235, .66), (.001, .655)], b, 48)
    for y, r in ((.655, .262), (.50, .318), (.47, .314)): p.lathe([(r - .006, y - .008), (r, y), (r - .006, y + .008)], b, 48)
    for k in range(3):
        a = np.pi / 2 + k * 2 * np.pi / 3
        d = A([np.cos(a), 0, np.sin(a)])
        p.tube([d * .22 + [0, .36, 0], d * .27 + [0, .26, 0], d * .25 + [0, .13, 0], d * .29 + [0, .03, 0], d * .31 + [0, .0, 0]], [.075, .06, .035, .04, .05], b, 14)
        p.tube([d * .30 + [0, .30, 0], d * .33 + [0, .26, 0], d * .325 + [0, .22, 0]], [.03, .025, .008], b, 8)
    for s in (-1, 1): p.tube([(s * .29, .70, .07), (s * .36, .78, .075), (s * .375, .92, .07), (s * .372, .96, 0), (s * .375, .92, -.07), (s * .36, .78, -.075), (s * .29, .70, -.07)], .021, b, 8, flat=.7)
    for k in range(26):
        a = k / 26 * 2 * np.pi
        d = A([np.cos(a), 0, np.sin(a)])
        p.box((.026, .05, .012), d * .309 + [0, .555, 0], b, turn((0, 1, 0), 90 - np.degrees(a)), .005)
    ash = np.linspace(0, 2 * np.pi, 25)
    g = A([[(np.cos(t) * r, .725 + .018 * np.cos(r * 9) + .006 * np.sin(t * 3 + r * 40), np.sin(t) * r) for t in ash] for r in np.linspace(.002, .245, 7)])
    p.sheet(g, ("plaster", -.3, srgb(150, 144, 134), 0), both=False)
    for k in range(11):
        o = A([p.rng.normal() * .06, .73, p.rng.normal() * .06])
        l = p.rng.uniform(.10, .27)
        t = o + A([p.rng.normal() * .015, l, p.rng.normal() * .015])
        p.tube([o, t], .0024, ("timber", 0, srgb(112, 62, 40) * 5, .2), 4)
        p.tube([t, t + (t - o) * .03 / l], .0027, ("plaster", 0, srgb(190, 184, 176), 0), 4)
    q = heat(p, [o + A([0, l + .004, 0])], .003) if False else None
    p.write()


def lion_field(male, seed=1):
    import sculpt as S
    rng = np.random.default_rng(seed)
    c = A([0, .80, .02]); r = A([.215, .225, .20])
    # Curls of the mane: rows of snails over crown, cheeks and nape.
    curls = []
    k = 74
    for i in range(k):
        y = 1 - 2 * (i + .5) / k
        a = i * 2.399963
        d = A([np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)])
        q = c + d * r
        if d[2] > .42 and abs(d[0]) < .80 and -.72 < d[1] < .66: continue
        if d[1] < -.80: continue
        curls.append((q, d))
    for row, (yy, rr, nn) in enumerate(((.60, .205, 9), (.50, .215, 9))):
        for i in range(nn):
            a = np.pi + (i - (nn - 1) / 2) / nn * 4.6 + row * .25
            curls.append((A([np.sin(a) * rr, yy, np.cos(a) * rr * .9 + .0 - .05 * row]), A([np.sin(a), .1, np.cos(a)])))
    side = -1 if male else 1

    def f(p):
        x = p.copy(); x[:, 0] = np.abs(x[:, 0])
        d = S.ball(p, (0, .27, -.20), (.235, .26, .27))
        d = S.blend(d, S.limb(p, (0, .32, -.14), (0, .60, .06), .20, .19), .10)
        d = S.blend(d, S.ball(p, (0, .50, .12), (.20, .23, .16)), .08)
        d = S.blend(d, S.ball(x, (.20, .20, -.10), (.105, .185, .215)), .035)          # haunch
        d = S.blend(d, S.limb(x, (.235, .06, -.08), (.235, .045, .14), .06, .055), .03)
        d = S.blend(d, S.ball(x, (.235, .05, .17), (.075, .055, .085)), .03)
        for s in (-1, 1):
            up = s == side
            foot = A([s * .15, .245 if up else .06, .30 if up else .235])
            d = S.blend(d, S.limb(p, (s * .135, .52, .13), foot, .085, .062), .04)
            paw = foot + A([0, .0 if up else -.005, .045])
            d = S.blend(d, S.ball(p, paw, (.078, .055, .092)), .02)
            for t in (-1.5, -.5, .5, 1.5): d = S.blend(d, S.ball(p, paw + A([t * .034, -.012, .068 - abs(t) * .010]), (.021, .034, .032)), .008)
            if up and male:
                o = A([s * .16, .115, .335])
                q = p - o
                b = np.linalg.norm(q, axis=1) - .118
                lat = np.arctan2(q[:, 2], q[:, 0])
                b = b + .006 * np.maximum(0, np.abs(np.sin(lat * 3) * np.sin(q[:, 1] * 48)) - .3)
                d = np.minimum(d, b)
            if up and not male:   # cub on its back under the paw
                o = A([s * .17, .09, .33])
                d = np.minimum(d, S.blend(S.ball(p, o, (.07, .062, .11)), S.ball(p, o + [0, .055, .10], (.056, .05, .052)), .02))
                for e in (-1, 1):
                    d = np.minimum(d, S.ball(p, o + A([e * .045, .09, .085]), .018))
                    d = S.blend(d, S.limb(p, o + A([e * .05, .02, .04]), o + A([e * .06, .09, .02]), .022, .018), .012)
        # Breast band with bell and tassels.
        q = p - A([0, .585, .06])
        tilt = q[:, 1] + q[:, 2] * .55
        ring = np.sqrt((np.sqrt((q[:, 0] / 1.02) ** 2 + (q[:, 2] / .98) ** 2) - .205) ** 2 + tilt ** 2) - .018
        d = np.minimum(d, ring)
        d = np.minimum(d, S.carve(S.ball(p, (0, .455, .30), .048), S.ball(p, (0, .425, .345), (.034, .006, .05)), .004))
        for e in (-1, 1): d = np.minimum(d, S.limb(p, (e * .095, .49, .25), (e * .11, .40, .265), .013, .024))
        # Head: broad skull, square muzzle, open mouth, brows, bulging eyes.
        h = S.ball(p, (0, .815, .07), (.190, .185, .175))
        h = S.blend(h, S.ball(p, (0, .775, .20), (.150, .085, .105)), .04)
        h = S.blend(h, S.ball(x, (.072, .782, .262), (.066, .046, .052)), .018)        # cheeks of the muzzle
        h = S.blend(h, S.ball(p, (0, .828, .300), (.058, .034, .034)), .014)           # nose
        h = S.carve(h, S.ball(x, (.026, .818, .334), .011), .006)
        h = S.blend(h, S.limb(p, (0, .845, .265), (0, .905, .20), .034, .03), .02)
        h = S.carve(h, S.ball(p, (0, .722, .275), (.112, .026, .10)), .012)            # mouth
        h = np.minimum(h, S.blend(S.ball(p, (0, .690, .215), (.118, .036, .092)), S.ball(p, (0, .665, .20), (.07, .035, .07)), .02))
        for t in np.linspace(-.08, .08, 6): h = np.minimum(h, S.ball(p, (t, .737, .330 - t * t * 5.5), (.0125, .015, .010)))
        h = np.minimum(h, S.ball(x, (.088, .738, .285), (.013, .032, .013)))           # fangs
        h = S.carve(h, S.ball(x, (.078, .866, .232), (.046, .034, .03)), .012)         # sockets
        h = np.minimum(h, S.ball(x, (.078, .866, .216), .034))
        h = S.carve(h, S.ball(x, (.080, .866, .251), .009), .004)
        h = S.blend(h, S.limb(x, (.030, .900, .235), (.135, .915, .185), .020, .025), .010)
        ear = S.carve(S.ball(x, (.178, .905, .075), (.040, .055, .024)), S.ball(x, (.185, .905, .100), (.024, .036, .018)), .008)
        h = S.blend(h, ear, .012)
        for q_, n in curls:
            v = p - q_
            near = (v * v).sum(1) < .0095
            if not near.any(): continue
            w = v[near]
            b = np.linalg.norm(w - (w @ n)[:, None] * n * .25, axis=1) - .050
            e1 = unit(np.cross(n, [0, 1, 0.01])); e2 = np.cross(n, e1)
            u_, v_ = w @ e1, w @ e2
            rad = np.hypot(u_, v_)
            b = b + .0075 * np.sin(np.arctan2(v_, u_) + rad * 190) * np.clip(rad / .012, 0, 1)
            h[near] = np.minimum(h[near], b * .8)
        d = S.blend(d, h, .018)
        # Tail: flames laid up the back.
        for e, (yy, zz, rr) in enumerate(((.24, -.46, .075), (.36, -.45, .062), (.47, -.41, .05), (.56, -.36, .036))):
            d = S.blend(d, S.ball(p, (0, yy, zz), (rr * 1.25, rr * 1.1, rr * .7)), .02)
            d = np.minimum(d, S.ball(x, (rr * .95, yy + .02, zz + .01), (rr * .5, rr * .75, rr * .5)))
        d = np.maximum(d, .004 - p[:, 1])
        n_ = sum(np.sin(p @ A(w_) + i) for i, w_ in enumerate(((31, 47, 23), (-53, 19, 41), (17, -37, 61)))) / 3
        return d + .0022 * n_
    return f


def lion(name, male):
    import sculpt as S
    p = Prop(name, 30 + male)
    v, n, f = S.mesh(lion_field(male), (-.36, -.01, -.58), (.36, 1.08, .50), .0085)
    V, N, uv, F = S.sided(v, n, f)
    k = 1.12
    top = .66
    up = np.clip(N[:, 1], 0, 1)[:, None]
    grime = np.clip(.5 + .5 * np.sin(V[:, :1] * 9 + V[:, 1:2] * 7), 0, 1)
    tint = A([1.35, 1.32, 1.25]) * (1 - .18 * up * grime)
    q = p.add(V * k + [0, top, 0], N, uv * k, F, ("plaster", -.4, tint, 0))
    q["tint"] = np.clip(tint * A(srgb(196, 192, 180)) * .95, 0, 1)
    st = ("stone", 0, (.92, .9, .86), .03)
    for (w, h, d, y) in ((.92, .10, 1.22, .05), (.84, .05, 1.14, .125), (.74, .34, 1.04, .32), (.84, .05, 1.14, .515), (.90, .10, 1.20, .59), (.80, .03, 1.10, .650)):
        p.box((w, h, d), (0, y, -.03), st, bevel=.012)
    for s in (-1, 1):  # raised panels on the plinth
        p.box((.52, .20, .02), (0, .32, -.03 + s * .52), st, bevel=.006); p.box((.02, .20, .80), (s * .37, .32, -.03), st, bevel=.006)
    p.write(target=15000, far=.5)


@prop("temple", "Sculpted after Qing gate lions of Shanxi courtyards: the male with a ball", "box")
def lion_male(): lion("lion_male", True)


@prop("temple", "Sculpted after Qing gate lions of Shanxi courtyards: the female with her cub", "box")
def lion_female(): lion("lion_female", False)


@prop("lantern", "Modelled from the Tang stone lantern of Shideng Temple, Shanxi type, simplified", "cylinder")
def lantern_stone():
    p = Prop("lantern_stone", 33)
    st = ("stone", -.1, (1.2, 1.16, 1.08), .04, 2.0)
    def gon(rows, n=8, look=st, at=(0, 0, 0)):
        for (r0, y0), (r1, y1) in zip(rows[:-1], rows[1:]):
            for k in range(n):
                a, b = 2 * np.pi * (k - .5) / n, 2 * np.pi * (k + .5) / n
                v = A([[np.cos(a) * r0, y0, -np.sin(a) * r0], [np.cos(b) * r0, y0, -np.sin(b) * r0], [np.cos(b) * r1, y1, -np.sin(b) * r1], [np.cos(a) * r1, y1, -np.sin(a) * r1]]) + A(at)
                p.solid(v, [(0, 1, 2), (0, 2, 3)], look, 5)
    gon([(.40, 0), (.40, .14), (.34, .18), (.33, .26), (.24, .30), (.001, .30)])
    p.lathe([(.23, .30), (.25, .34), (.20, .40), (.125, .44), (.12, .62), (.14, .66), (.12, .70), (.115, .92), (.13, .98), (.22, 1.04), (.27, 1.10), (.26, 1.13)], st, 32)
    for k in range(10):
        a = 2 * np.pi * k / 10
        d = A([np.cos(a), 0, np.sin(a)])
        p.tube([d * .14 + [0, .985, 0], d * .235 + [0, 1.03, 0], d * .285 + [0, 1.10, 0]], [.035, .055, .02], st, 8, flat=.5)
    gon([(.001, 1.13), (.31, 1.13), (.31, 1.19), (.001, 1.19)][1:])
    for k in range(8):
        a = 2 * np.pi * (k - .5) / 8
        d = A([np.cos(a), 0, -np.sin(a)])
        p.beam(d * .245 + [0, 1.18, 0], d * .245 + [0, 1.56, 0], .06, .06, st, .008, up=d)
        m = 2 * np.pi * k / 8
        e = A([np.cos(m), 0, -np.sin(m)])
        r = turn((0, 1, 0), np.degrees(m) + 90)
        for y in (1.215, 1.53): p.box((.17, .07, .05), e * .228 + [0, y, 0], st, r, .006)
        if k % 2:
            p.box((.15, .28, .03), e * .222 + [0, 1.37, 0], st, r, .004)
        else:
            g = flat(.15, .27, 1.24, 0, 2, 2) @ r.T + e * .218
            q = p.sheet(g[::-1] if False else g, (0, 0, srgb(214, 178, 118), 0), both=False, group="lantern")
            q = p.parts[-1]
            q["paper"] = np.tile([100.0, k], (4, 1)); q["uv"] = A([[.2, .7], [.8, .7], [.2, .1], [.8, .1]]) * [1, 1]
            if q["n"][0] @ e < 0: q["n"] = -q["n"]; q["f"] = q["f"][:, ::-1]
    gon([(.27, 1.56), (.46, 1.60), (.47, 1.64), (.33, 1.74), (.20, 1.84), (.13, 1.90)])
    gon([(.001, 1.555), (.46, 1.60)][::-1] if False else [(.20, 1.56), (.46, 1.601)])
    p.lathe([(.13, 1.90), (.15, 1.93), (.10, 1.97), (.12, 2.02), (.09, 2.09), (.02, 2.16), (.001, 2.18)], st, 24)
    p.settle(); p.shade()
    out = []
    for s in p.surfaces():
        if s["name"] == "lantern":
            s["uv2"] = np.vstack([q["paper"] for q in p.parts if q["group"] == "lantern"])
            s["custom0"] = np.zeros((len(s["vertex"]), 4))
        out.append(s)
    INFO["lantern_stone"].update(wick=1.32, hook=2.2, girth=.2, swing=0.0, light=[0, 1.35, 0])
    mesh.write("lantern_stone", "props", out)
    print("lantern_stone", sum(len(q["f"]) for q in p.parts))


@prop("watch", "Modelled from photographs of straw archery butts, Qing and later", "none")
def target_butt():
    """Straw rope coiled on itself and stitched, on a three-legged easel."""
    p = Prop("target_butt", 40)
    R, w, lean = .64, .055, turn((1, 0, 0), -9)
    mid = A([0, 1.02, 0])
    turns = (R - .02) / w
    # Points evenly along the rope, five centimetres apart.
    a = np.sqrt(np.linspace(.6 ** 2, (turns * 2 * np.pi) ** 2, int(np.pi * R * R / w / .05)))
    r = a / (2 * np.pi) * w
    for z, sub in ((.075, 1), (-.045, 2)):
        path = np.stack([np.cos(a) * r, np.sin(a) * r, z + .006 * np.sin(a * 5.3) + .010 * (r / R) ** 3 * np.sin(a * 2)], 1)[::sub]
        p.tube(path @ lean.T + mid, .034, STRAW, 8 if sub == 1 else 5)
        q = p.parts[-1]
        # Whitewash on the middle, a red spot on that, both shot to rags.
        local = (q["v"] - mid) @ lean
        far = np.hypot(local[:, 0], local[:, 1]) + .018 * np.sin(local[:, 0] * 61) + .014 * np.sin(local[:, 1] * 83 + 1)
        ang = p.rng.random(len(far)) * .06
        if sub == 1:
            white, red = np.clip((.36 + ang - far) / .03, 0, 1)[:, None], np.clip((.13 + ang * .5 - far) / .02, 0, 1)[:, None]
            q["tint"] = q["tint"] * (1 - white) + A([4.6, 4.3, 3.7]) * white
            q["tint"] = q["tint"] * (1 - red) + A([3.6, .62, .40]) * red
    p.lathe([(R - .01, -.05), (R + .012, .0), (R - .01, .07)], STRAW, 44, mid, lean @ turn((1, 0, 0), 90))
    for k in range(16):      # stitches of twine across the coils
        t = 2 * np.pi * (k + .3) / 16
        d = A([np.cos(t), np.sin(t), 0])
        for f in (.42, .70, .97):
            p.tube([(d * R * (f - .05) + [0, 0, .100]) @ lean.T + mid, (d * R * f + [0, 0, .114]) @ lean.T + mid, (d * R * (f + .035) + [0, 0, .096]) @ lean.T + mid], .004, ROPE, 4)
    # Easel of peeled poles.
    top = A([0, 1.86, -.20])
    for s in (-1, 1):
        foot = A([s * .62, .0, .24])
        p.tube([foot, foot * .5 + top * .5 + [s * .012, 0, 0], top + [s * .05, .12, -.04]], [.034, .031, .026], OLD, 9)
    p.tube([(.05, 0, -.98), (.02, .95, -.62), top + [0, .10, .04]], [.034, .031, .026], OLD, 9)
    for y, z in ((.42, .115), (1.46, -.085)): p.tube([(-.60 + (y - .42) * .30, y, z - .02), (.60 - (y - .42) * .30, y + .015, z - .02)], .024, OLD, 8)
    for k in range(5): p.lathe([(.052, -.006), (.058, 0), (.052, .006)], ROPE, 10, top + [0, .02 + k * .012, 0], turn((1, 0, 0), 12))
    # Three arrows left in it.
    for x, y, tx, ty in ((-.10, .16, 3, -5), (.21, -.09, -4, 2), (.05, -.30, 2, 6)):
        o = A([x, y, .06]) @ lean.T + mid; d = lean @ turn((0, 1, 0), tx) @ turn((1, 0, 0), ty) @ A([0, 0, 1.])
        tip = o + d * .74
        p.tube([o, tip], .0045, PALE, 6)
        fr = between(o, tip)
        for j in range(3):
            e = fr @ turn((0, 1, 0), j * 120)
            f0 = lambda u, h: tip - d * (.03 + .16 * u) + e @ A([h, 0, 0])
            p.sheet(A([[f0(u, .004) for u in np.linspace(0, 1, 5)], [f0(u, .004 + .016 * np.sin(np.pi * min(1, .25 + u * .75)) ** .6) for u in np.linspace(0, 1, 5)]]), ("cloth", 0, srgb(150, 138, 118), .2), .0006)
    p.write()


@prop("sign", "A strip of faded green cloth on a bamboo pole", "none")
def green_flag():
    p = Prop("green_flag", 41)
    H = 2.4
    y = np.linspace(0, H, 15); bow = .035 * (y / H) ** 2
    p.tube(np.stack([bow, y, y * 0], 1), .0135 - .005 * y / H, BAMBOO, 9)
    for k in range(1, 9):
        t = k / 9; p.lathe([(.0132 - .005 * t, -.005), (.0162 - .005 * t, 0), (.0132 - .005 * t, .005)], BAMBOO, 9, (.035 * t * t, H * t, 0))
    for y_ in (H - .05, H - .40, H - .78):
        for k in range(3): p.lathe([(.011, -.003), (.014, 0), (.011, .003)], ROPE, 8, (.035 * (y_ / H) ** 2, y_ + k * .006, 0))
    # The cloth lies flat here; props/flag.gdshader hangs it and blows it.
    # UV2: metres from the pole, metres under its top edge.
    n, m, L, D = 27, 19, .62, .78
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m))
    torn = 1 - .10 * np.abs(np.sin(v * 9 + 1)) - .06 * np.sin(v * 31)
    x = u * L * torn; d = v * D * (1 - .05 * u * np.sin(u * 12))
    g = np.stack([x + .042, H - .04 - d, x * 0], 2)
    p.sheet(g[::-1], ("cloth", 0, srgb(106, 116, 98), 0), both=False, group="flag")
    q = p.parts[-1]
    fade = np.clip(.75 + .5 * (x / L) + .15 * np.sin(d * 21 + x * 13), .6, 1.4)[::-1].reshape(-1, 1)
    q["tint"] = np.clip(q["tint"] * fade, 0, 1); q["cloth"] = np.stack([x, d], 2)[::-1].reshape(-1, 2)
    p.settle(centre=False); p.shade(floor=False)
    out = p.surfaces()
    for s in out:
        if s["name"] == "flag": s["custom0"] = np.c_[q["cloth"], np.zeros((len(q["v"]), 2))]
    mesh.write("green_flag", "props", out)
    print("green_flag", sum(len(q["f"]) for q in p.parts), "tris")


@prop("palace", "Modelled from the gilt bronze water vats of the Forbidden City (photographs looked at)", "cylinder")
def vat_bronze():
    """Seven parts in ten of the gold has been scraped or worn from it."""
    import sculpt as S
    p = Prop("vat_bronze", 42)
    gold = ("plaster", 2.46, (.50, .315, .135), 0)
    slab = ("plaster", -.4, srgb(168, 164, 152), 0)
    foot = .34                       # the plinth it stands on
    prof = [(.001, .0), (.40, .0), (.46, .012), (.50, .05), (.60, .17), (.70, .34), (.765, .52), (.79, .68), (.785, .80), (.765, .90), (.752, .945),
            (.758, .965), (.800, .975), (.812, .995), (.812, 1.03), (.800, 1.05), (.770, 1.055), (.745, 1.05), (.735, 1.03), (.725, .97), (.742, .86), (.742, .70), (.72, .60), (.001, .60)]
    fine = [prof[0]]
    for a, b in zip(prof[:-1], prof[1:]):
        k = max(1, int(np.hypot(b[0] - a[0], b[1] - a[1]) / .045)) if a[0] > .1 and b[0] > .1 else 1
        fine += [tuple(A(a) + (A(b) - A(a)) * (t + 1) / k) for t in range(k)]
    p.lathe([(r, y + foot + .05) for r, y in fine], gold, 128, sharp=40)
    # Down to brown bronze where hands and scrapers have been, in runs.
    q = p.parts[-1]; t = np.arctan2(q["v"][:, 2], q["v"][:, 0]); y = q["v"][:, 1]
    bare = .5 + .22 * np.sin(t * 5 + 1.3 * np.sin(y * 4)) + .09 * np.sin(t * 17 + 2 * np.sin(y * 3 + 1)) + .13 * np.sin(t * 41 + y * 2 + 3 * np.sin(t * 7)) + .20 * np.sin(y * 9 + 2 * np.sin(t * 3))
    bare = np.clip((bare - .30) / .42, 0, 1)[:, None] * np.clip((1.36 - y) / .1, .35, 1)[:, None]
    q["tint"] = q["tint"] * (1 - bare) + A([.165, .098, .050]) * bare
    for y, r in ((.925, .762), (.185, .612)): p.lathe([(r - .008, y + foot + .05 - .012), (r + .010, y + foot + .05), (r - .008, y + foot + .05 + .012)], gold, 72)
    p.lathe([(.735, foot + 1.0), (.001, foot + 1.0)], ("plaster", 1.0, (.02, .025, .024), 0), 40)
    # Three squat feet between bronze and stone.
    for k in range(3):
        a = 2 * np.pi * k / 3 + .5
        p.lathe([(.075, 0), (.085, .015), (.07, .05), (.06, .08)], gold, 14, (np.cos(a) * .36, foot, np.sin(a) * .36))
    # Beast mask with a ring in its mouth, cast as one with the wall.
    def mask(q):
        x = q.copy(); x[:, 0] = np.abs(x[:, 0])
        d = S.ball(q, (0, 0, 0), (.125, .135, .055))
        d = S.blend(d, S.ball(x, (.060, -.055, .040), (.052, .040, .036)), .02)          # cheeks
        d = S.blend(d, S.ball(q, (0, -.012, .062), (.030, .036, .036)), .014)            # nose
        d = S.blend(d, S.ball(x, (.020, -.024, .078), (.016, .012, .014)), .006)
        d = S.carve(d, S.ball(x, (.055, .035, .056), (.030, .022, .022)), .008)          # eyes
        d = np.minimum(d, S.ball(x, (.055, .034, .046), .020))
        d = S.blend(d, S.limb(x, (.020, .058, .058), (.095, .080, .034), .012, .018), .010)   # brows
        d = S.carve(d, S.ball(q, (0, -.082, .062), (.070, .016, .040)), .008)            # mouth
        d = np.minimum(d, S.ball(x, (.044, -.082, .066), (.008, .020, .009)))
        for e in (-1, 1):
            d = S.blend(d, S.limb(q, (e * .085, .10, .016), (e * .135, .160, .010), .024, .008), .014)     # ears
        for k in range(11):                                                              # curls of the mane
            t = np.radians(-30 + k * 24); c = A([np.cos(t) * .132, np.sin(t) * .140, .008])
            b = S.ball(q, c, (.032, .032, .024)); w = q - c
            d = S.blend(d, b + .004 * np.sin(np.arctan2(w[:, 1], w[:, 0]) + np.hypot(w[:, 0], w[:, 1]) * 220), .006)
        h = q - A([0, -.175, .074])                                                      # ring
        d = np.minimum(d, np.sqrt((np.hypot(h[:, 0], h[:, 1] * .96) - .092) ** 2 + (h[:, 2] + h[:, 1] * .12) ** 2) - .0125)
        return d
    v, n, f = S.mesh(mask, (-.19, -.31, -.05), (.19, .19, .11), .0062)
    V, N, uv, F = S.sided(v, n, f)
    for a in (0, np.pi):
        rot = turn((0, 1, 0), np.degrees(a)) @ turn((1, 0, 0), -3)
        p.add(V, N, uv, F, gold, A([np.sin(a) * .775, foot + .05 + .70, np.cos(a) * .775]), rot)
    # Drum plinth with a lotus edge, on a square slab.
    p.box((1.36, .12, 1.36), (0, .06, 0), slab, bevel=.018)
    p.lathe([(.60, .12), (.62, .14), (.60, .17), (.54, .19), (.54, .25), (.60, .27), (.625, .30), (.615, .335), (.60, .34), (.001, .34)], slab, 48)
    p.write(target=15000, far=.8)


@prop("rifle", "Modelled from the SAAMI drawing of the .300 Winchester Magnum", "none")
def case_300():
    p = Prop("case_300", 43)
    brass = ("plaster", 2.72, (.78, .56, .27), 0)
    mm = lambda rows: [(r / 2000, y / 1000) for r, y in rows]
    p.lathe(mm([(1, 0), (5.3, 0), (5.4, .25), (11.9, .25), (13.0, .3), (13.5, .9), (13.5, 1.3), (12.1, 1.8), (12.1, 3.0), (12.9, 3.6), (13.5, 5.0), (13.5, 5.6), (13.03, 6.0),
                (12.95, 12), (12.42, 55.8), (12.1, 56.6), (8.9, 59.9), (8.62, 60.4), (8.61, 66.4), (8.5, 66.5), (7.9, 66.5), (7.85, 60), (1, 58)]), brass, 24)
    p.lathe(mm([(1, .02), (2.0, .02), (2.2, .12), (5.2, .12)]), ("plaster", 2.6, (.60, .52, .40), 0), 14)
    # Heat has blued the neck; powder has blacked its mouth.
    q = p.parts[0]; y = q["v"][:, 1:2]
    q["tint"] = q["tint"] * (1 - .30 * np.clip((y - .050) / .008, 0, 1)) * A([1, 1, 1.0]) + A([.02, .015, .05]) * np.clip((y - .050) / .008, 0, 1)
    p.write(far=.02, lods=False)


# -- yards, water, street ---------------------------------------------------------------------

@prop("boat", "Modelled from sampans in G. R. G. Worcester's surveys (looked at, not used)", "box", hides=True)
def sampan():
    p = Prop("sampan", 34)
    L, W = 6.2, 1.55
    n, m = 40, 15
    s = np.linspace(-1, 1, n)
    def section(x, inner=0.0):
        w = W / 2 * (1 - .52 * np.clip(-x, 0, 1) ** 2.6 - .34 * np.clip(x, 0, 1) ** 2.6) - inner
        keel = .10 + .50 * np.clip(-x, 0, 1) ** 2.6 + .44 * np.clip(x, 0, 1) ** 2.8 + inner * .8
        top = .56 + .34 * np.clip(-x, 0, 1) ** 2.2 + .30 * np.clip(x, 0, 1) ** 2.4
        t = np.linspace(-1, 1, m)
        f = np.sign(t) * np.minimum(np.abs(t) * 1.75, 1)
        h = np.clip((np.abs(t) - .5) / .5, 0, 1)
        flare = .80 + .20 * h
        return np.stack([f * w * flare, keel + (top - keel) * h ** 1.1, np.full(m, x * L / 2)], 1)
    hull = ("planks", -.1, (1.05, .95, .85), .0)
    g = A([section(x) for x in s])
    uv = np.stack([np.tile(np.cumsum(np.r_[0, np.linalg.norm(np.diff(g[n // 2], axis=0), axis=1)]), (n, 1)), np.tile(s[:, None] * L / 2, (1, m))], 2)
    p.sheet(g, hull, uv=uv, both=False)
    gi = A([section(x, .035) for x in s])
    p.sheet(gi[:, ::-1], hull, uv=uv[:, ::-1], both=False)
    for k in (0, m - 1):
        q = (g[:, k] + gi[:, k]) / 2
        p.tube(q + [0, .015, 0], .035, OLD, 8, flat=.7)
    for x in (-1, 1):  # square ends
        a = section(x)
        c = a.mean(0)
        i = np.arange(m - 1)
        v = np.vstack([a, c]); f = np.stack([i, i + 1, np.full(m - 1, m)], 1)
        p.solid(np.vstack([v, v]), np.vstack([f, f[:, ::-1] + m + 1]), hull, 5)
        p.box((abs(a[0, 0]) * 2 + .10, .05, .10), (0, a[0, 1] + .02, a[0, 2]), OLD, bevel=.01)
    for z in (-2.1, -1.05, .2, 1.3, 2.2):
        a = section(z / (L / 2), .03)
        w = abs(a[0, 0]) * 2
        p.box((w * .97, .05, .16), (0, a[0, 1] - .12, z), OLD, bevel=.008)
    x = -.55
    while x < .55:
        p.box((.135, .02, 2.1), (x + .07, .27, .75), ("planks", 0, (1.3, 1.2, 1.1), .2), bevel=.004); x += .14
    # Mat hood on bent bamboo.
    a = np.linspace(.0, np.pi, 17)
    arch = lambda z, r=0: np.stack([-np.cos(a) * (.72 + r), .60 + np.sin(a) ** .8 * (.82 + r), np.full(17, z)], 1)
    zs = np.linspace(-1.35, .25, 9)
    mat = A([arch(z) + np.sin(a * 11 + z * 9)[:, None] * [0, .005, 0] for z in zs])
    p.sheet(mat, ("bamboo", 0, (.95, .85, .62), 0), .02, uv=np.stack(np.meshgrid(np.linspace(0, 2.4, 17), zs), 2))
    for z in (-1.35, -.55, .25): p.tube(arch(z, .015), .016, BAMBOO, 6)
    for k in (3, 8, 13): p.tube(A([mat[j, k] + unit(A([mat[j, k][0], mat[j, k][1] - .6, 0])) * .02 for j in range(len(zs))]), .013, BAMBOO, 6)
    p.tube([(.62, .86, 2.6), (.40, 1.02, 1.3), (.25, 1.2, -.2 + .1)][:2] + [(.1, 1.12, .32)], .024, TIMBER, 8)
    p.tube([(-.62, .70, -2.9), (-.64, .74, 0), (-.60, .76, 2.9)], .021, BAMBOO, 8)
    p.box((.17, .02, .75), (.66, .82, 2.95), TIMBER, turn((1, 0, 0), 10), .006)
    for k in range(4): p.tube([(np.cos(t) * (.12 + .008 * k), .33 + .018 * k, 2.05 + np.sin(t) * (.10 + .006 * k)) for t in np.linspace(0, 2 * np.pi, 15)[:-1]], .011, ROPE, 6, closed=True)
    p.write(far=1.0, floor=False)
    INFO["sampan"].update(waterline=.24)


@prop("yard", "Split logs and faggots", "box")
def firewood():
    p = Prop("firewood", 35)
    y, row = 0, 0
    bark = ("timber", -.3, (.8, .72, .66), .3)
    cut = ("timber", 0, (3.2, 2.7, 2.0), .2)
    while y < 1.0:
        z = -.95
        top = 0
        while z < .95:
            r = p.rng.uniform(.045, .085)
            l = p.rng.uniform(.42, .5)
            c = A([p.rng.normal() * .02, y + r * .92 + p.rng.random() * .012, z + r])
            sides = p.rng.integers(3, 9)
            a0 = p.rng.random() * 6.28
            if sides < 6:  # split: a wedge
                q = [(0, 0)] + [(np.cos(t) * r * 1.35, np.sin(t) * r * 1.35) for t in np.linspace(0, np.pi * (.5 + .1 * sides), 6)]
                q = A(q) - A(q).mean(0)
            else: q = circle(10, r) * (1 + .05 * p.rng.normal(size=(10, 1)))
            rt = between((0, 0, 0), (1, 0, 0)) @ turn((0, 1, 0), np.degrees(a0))
            m = len(q)
            e = np.vstack([np.c_[q[:, 0], np.full(m, -l / 2), q[:, 1]], np.c_[q[:, 0], np.full(m, l / 2), q[:, 1]]])
            j = np.arange(m); k = (j + 1) % m
            side = np.vstack([np.stack([j, j + m, k + m], 1), np.stack([j, k + m, k], 1)])
            uv = np.c_[np.tile(np.cumsum(np.r_[0, np.linalg.norm(np.diff(q, axis=0), axis=1)]), 2), e[:, 1]]
            p.solid(e, side, bark if sides >= 6 else cut if p.rng.random() < .5 else TIMBER, 50, c, rt, uv=uv)
            for s in (0, 1):
                f = np.stack([np.zeros(m - 2, int), np.arange(1, m - 1), np.arange(2, m)], 1) + s * m
                if s: f = f[:, ::-1]
                p.solid(e, f, cut, 30, c, rt, uv=np.c_[e[:, 0], e[:, 2]] * .6)
            z += r * 1.92
            top = max(top, r * 1.75)
        y += .108
        row += 1
    for s in (-1, 1):
        for x in (-.15, .15): p.tube([(x, 0, s * 1.03), (x + .01, .7, s * 1.02), (x, 1.22, s * 1.05)], [.028, .024, .02], TIMBER, 8)
    p.write()


@prop("yard", "Washing on a line between bamboo poles", "none")
def clothes_line():
    p = Prop("clothes_line", 36)
    L = 4.4
    for s in (-1, 1):
        p.tube([(s * L / 2, 0, 0), (s * L / 2 + s * .02, 1.1, 0), (s * L / 2 - s * .02, 2.15, .01)], [.032, .029, .024], BAMBOO, 10)
        for t in (-1, 1): p.tube([(s * (L / 2 + .06), 0, t * .4), (s * L / 2, 1.0, t * .02)], .02, BAMBOO, 8)
    sag = lambda x: 1.98 - .16 * (1 - (2 * x / L) ** 2)
    xs = np.linspace(-L / 2, L / 2, 21)
    p.tube(np.stack([xs, sag(xs), xs * 0], 1), .011, BAMBOO, 6)
    def hang(x0, w, h, tint, fold=.05, taper=0.0, both=.0):
        n, m = 26, 16
        u, v = np.meshgrid(np.linspace(-.5, .5, n), np.linspace(0, 1, m))
        ph = p.rng.random(4) * 7
        x = x0 + u * w * (1 + taper * v)
        z = fold * v ** .6 * (np.sin(u * 21 + ph[0]) + .5 * np.sin(u * 37 + ph[1] + v * 2)) * .5 + .03 * np.sin(v * 3 + ph[2])
        y = sag(x) + .013 - v * h * (1 + .02 * np.sin(u * 9 + ph[3]))
        look = ("cloth", 0, tint, .03)
        g = np.stack([x, y, z + .013], 2)
        p.sheet(g[::-1], look, .003)
        g2 = np.stack([x, sag(x) + .013 - v * h * .82, z * .7 - .013 - .02 * v], 2)
        p.sheet(g2[::-1], look, .003)
        top = np.stack([g[0], g2[0]]); p.sheet(top, look, .002)
    hang(-1.55, .62, 1.0, srgb(70, 88, 118))
    hang(-.75, .5, .85, srgb(196, 184, 160), .035)
    hang(.05, .72, 1.12, srgb(112, 98, 82), .06, .1)
    hang(.88, .36, .5, srgb(150, 60, 48), .025)
    hang(1.55, .6, .95, srgb(54, 62, 78), .05)
    # A jacket: sleeves threaded on the pole.
    p.write(settle=True, far=.4)


@prop("street", "Official notice board: posts, boards and a little tiled roof", "box")
def notice_board():
    p = Prop("notice_board", 37)
    w, y0, h = 2.1, .85, 1.15
    red = ("timber", .2, (1.7, .27, .18), .1)
    for s in (-1, 1):
        p.lathe([(.075, .1), (.07, 1.4), (.065, 2.42)], red, 18, (s * w / 2, 0, 0))
        p.box((.3, .22, .3), (s * w / 2, .11, 0), STONE, bevel=.02)
        for z in (-1, 1): p.beam((s * w / 2, .2, z * .34), (s * w / 2, .95, z * .05), .055, .055, red, .008)
    for y in (y0 - .03, y0 + h + .03): p.box((w - .1, .07, .07), (0, y, 0), red, bevel=.008)
    x = -w / 2 + .06
    while x < w / 2 - .08:
        b = min(p.rng.uniform(.14, .22), w / 2 - .06 - x)
        p.box((b - .005, h, .025), (x + b / 2, y0 + h / 2, 0), OLD, bevel=.004); x += b
    p.box((w + .4, .08, .08), (0, 2.42, 0), red, bevel=.01)
    for s in (-1, 1):
        r = turn((1, 0, 0), s * 28)
        p.box((w + .62, .022, .5), (0, 2.52, s * .2), ("planks", 0, (.9, .85, .8), .1), r, .004)
        k = 0
        for x in np.arange(-w / 2 - .27, w / 2 + .29, .09):
            c = A([x, 2.52 + .025, s * .2]) + r @ A([0, .006, 0])
            d = r @ A([0, 0, 1.0])
            p.tube([c - d * .25, c, c + d * .26], .026, ("tile", 0, (.95, .97, 1.0), .15), 8, flat=.8)
            k += 1
    p.tube([(-w / 2 - .34, 2.67, 0), (0, 2.655, 0), (w / 2 + .34, 2.67, 0)], .055, ("tile", 0, (.9, .92, .95), 0), 12)
    def paste(n, at, ww, hh, yaw, z=.0155):
        g = flat(ww, hh, -hh / 2, 0, 6, 5) 
        g[..., 2] += .004 * np.sin(g[..., 0] * 40) + (.012 * np.clip((-g[..., 1] / hh - .35) * 4, 0, 1) * (g[..., 0] > 0))
        ink(p, n, g @ turn((0, 0, 1), yaw).T + A([*at, z]), .12)
    paste("notice", (-.55, 1.5), .5, .667, 1.5)
    paste("bill", (-.02, 1.38), .30, .43, -3)
    paste("notice", (.52, 1.52), .48, .64, -1, .0165)
    paste("ledger_1", (.20, 1.62), .2, .267, 4, .017)
    paste("bill", (.83, 1.25), .22, .315, 5, .017)
    print_write(p)


@prop("yard", "Iron kettle on a clay brazier, as in northern kitchens", "cylinder", lit=1.0, smokes=True, light=[0, .30, 0])
def brazier_kettle():
    p = Prop("brazier_kettle", 38)
    clay = ("rammed", -.1, (.95, .80, .66), .04)
    p.lathe([(.001, 0), (.15, 0), (.155, .02), (.14, .05), (.15, .12), (.19, .22), (.205, .28), (.205, .305), (.175, .305), (.155, .23), (.001, .205)], clay, 36, wobble=.006)
    for y, r in ((.045, .146), (.20, .186)): p.lathe([(r, y - .008), (r + .004, y - .008), (r + .004, y + .008), (r, y + .008)], IRON, 36)
    p.box((.09, .06, .03), (0, .10, .139), ("rock", 0, (.03, .03, .03), 0), turn((1, 0, 0), -10), .004)
    for k in range(3):
        a = k * 2.0944 + .5
        p.box((.04, .035, .03), (np.cos(a) * .185, .318, np.sin(a) * .185), clay, turn((0, 1, 0), -np.degrees(a)), .008)
    coals(p, (0, .235, 0), .15, 34, .03)
    o = A([0, .335, 0])
    k = IRON
    p.lathe([(.001, .0), (.085, 0), (.115, .018), (.128, .055), (.12, .10), (.085, .135), (.062, .145), (.06, .155)], k, 36, o)
    p.lathe([(.064, .150), (.066, .158), (.045, .170), (.012, .178), (.008, .186), (.014, .194), (.010, .204), (.001, .206)], k, 28, o)
    p.tube([o + q for q in ((.105, .06, 0), (.155, .085, 0), (.178, .13, 0), (.205, .155, 0))], [.024, .017, .0125, .011], k, 12)
    p.tube([o + [np.cos(t) * .10, .115 + np.sin(t) * .155, 0] for t in np.linspace(.22, np.pi - .22, 13)], .0055, k, 7)
    p.tube([o + [np.cos(t) * .10, .115 + np.sin(t) * .155, 0] for t in np.linspace(1.1, np.pi - 1.1, 7)], .011, BAMBOO, 8)
    p.write()


def coals(p, at, spread, count, size):
    """Lumps of charcoal for props/ember.gdshader. COLOR.r is heat."""
    for _ in range(count):
        a, d = p.rng.random() * 6.28, np.sqrt(p.rng.random()) * spread
        s = size * p.rng.uniform(.6, 1.15)
        v = p.rng.normal(size=(14, 3))
        v = unit(v) * p.rng.uniform(.75, 1.0, (14, 1)) * s
        from scipy.spatial import ConvexHull
        h = ConvexHull(v)
        f = h.simplices.copy()
        flip = np.einsum("ij,ij->i", np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), h.equations[:, :3]) < 0
        f[flip] = f[flip][:, ::-1]
        heat = np.clip(1.15 - d / spread * .75 + p.rng.normal() * .15, .05, 1)
        p.solid(v, f, (0, 0, (heat, 0, 0), 0), 20, A(at) + [np.cos(a) * d, (1 - (d / spread) ** 2) * size * .8 + p.rng.random() * size * .3, np.sin(a) * d], group="ember")


@prop("yard", "Iron fire basket on legs for guard posts", "cylinder", lit=1.0, smokes=True, light=[0, .95, 0])
def brazier_watch():
    p = Prop("brazier_watch", 39)
    for k in range(3):
        a = k * 2.0944
        d = A([np.cos(a), 0, np.sin(a)])
        p.tube([d * .30, d * .17 + [0, .42, 0], d * .20 + [0, .62, 0], d * .29 + [0, .92, 0]], .014, IRON, 8)
    for y, r in ((.42, .17), (.60, .205), (.76, .245), (.90, .29)): p.tube([(np.cos(t) * r, y, np.sin(t) * r) for t in np.linspace(0, 2 * np.pi, 25)[:-1]], .010, IRON, 6, closed=True)
    for k in range(15):
        a = k * 2 * np.pi / 15
        d = A([np.cos(a), 0, np.sin(a)])
        p.tube([d * .08 + [0, .47, 0], d * .195 + [0, .55, 0], d * .245 + [0, .74, 0], d * .30 + [0, .95, 0]], .0065, IRON, 5)
    p.lathe([(.09, .47), (.001, .465)][::1], IRON, 20)
    coals(p, (0, .60, 0), .17, 60, .05)
    coals(p, (0, .72, 0), .19, 70, .05)
    for _ in range(5):
        a = p.rng.random() * 6.28
        d = A([np.cos(a), 0, np.sin(a)])
        p.tube([d * -.12 + [0, .74, 0], d * .22 + [0, .92 + .1 * p.rng.random(), 0]], [.028, .024], ("timber", -.4, (.16, .13, .12), .3), 7)
    p.write()


@prop("street", "Market stall: trestle table under a patched awning on poles, after the Along the River scroll", "box")
def stall():
    p = Prop("stall", 40)
    w, d = 2.3, 1.0
    x = -d / 2
    while x < d / 2 - .02:
        b = min(p.rng.uniform(.16, .24), d / 2 - x)
        p.box((w + p.rng.normal() * .02, .035, b - .006), (p.rng.normal() * .01, .78, x + b / 2), ("planks", 0, (1.5, 1.4, 1.25), .2), bevel=.005); x += b
    for s in (-1, 1):
        for z in (-1, 1): p.beam((s * .85 + z * .04, 0, z * .42), (s * .85, .76, z * .30), .05, .05, OLD, .008)
        p.box((.05, .06, .8), (s * .85, .735, 0), OLD, bevel=.008); p.box((.04, .04, .7), (s * .85, .28, 0), OLD, bevel=.006)
    p.box((1.7, .05, .035), (0, .30, 0), OLD, bevel=.006)
    for s in (-1, 1):
        for z, h in ((-.62, 2.15), (.86, 2.5)):
            p.tube([(s * 1.28, 0, z), (s * 1.27, h / 2, z + .01), (s * 1.28, h, z)], [.03, .027, .023], BAMBOO, 10)
    for z, h in ((-.62, 2.11), (.86, 2.46)): p.tube([(-1.42, h, z), (0, h - .02, z), (1.42, h, z)], .02, BAMBOO, 8)
    for s in (-1, 0, 1): p.tube([(s * 1.24, 2.10, -.80), (s * 1.24, 2.51, 1.02)], .017, BAMBOO, 8)
    n, m = 34, 18
    u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(0, 1, m))
    X = u * 1.42
    Z = -.86 + v * 1.95
    Y = 2.10 + v * .43 + .03 - .05 * np.cos(u * np.pi * 2) ** 2 * np.sin(v * np.pi) - .018 * np.sin(u * 14 + v * 4) * np.sin(v * np.pi)
    g = np.stack([X, Y, Z], 2)
    cloth = ("cloth", -.2, srgb(122, 104, 78), .02)
    p.sheet(g, cloth, .004)
    drop = np.stack([np.stack([X[-1], Y[-1] - t * (.22 + .03 * np.sin(np.arange(n) * .9)), Z[-1] + .02 + .02 * t * np.sin(np.arange(n) * 1.3)], 1) for t in np.linspace(0, 1, 5)])
    p.sheet(drop[::-1], cloth, .003)
    for (cx, cz, a, b, t) in ((-.6, .3, .30, .22, srgb(92, 88, 82)), (.75, -.25, .26, .34, srgb(140, 112, 74))):
        q = (np.abs(X - cx) < a) & (np.abs(Z - cz) < b)
        r0, r1 = np.where(q.any(1))[0][[0, -1]]; c0, c1 = np.where(q.any(0))[0][[0, -1]]
        p.sheet(g[r0:r1 + 1, c0:c1 + 1] + [0, .006, 0], ("cloth", -.2, t, 0), .002)
    p.write(far=1.0)


@prop("street", "Hitching rail and stone trough", "box")
def trough():
    p = Prop("trough", 41)
    st = ("stone", -.1, (1.05, 1.0, .92), .05, 1.5)
    w, h, d, t = 1.6, .5, .58, .09
    p.box((w, .16, d), (0, .08, 0), st, bevel=.02)
    for s in (-1, 1):
        p.box((w, h - .1, t), (0, h / 2 + .05, s * (d / 2 - t / 2)), st, bevel=.02); p.box((t, h - .1, d - .02), (s * (w / 2 - t / 2), h / 2 + .05, 0), st, bevel=.02)
    p.box((w - .16, .01, d - .16), (0, h * .80, 0), ("plaster", 1.0, (.03, .034, .03), 0), bevel=.001)
    p.write()


def main():
    names = sys.argv[1:] or list(MAKE)
    for n in names: MAKE[n]()
    book = Path(__file__).parent / "modelled.json"
    old = json.loads(book.read_text()) if book.exists() else {}
    old.update({n: INFO[n] for n in names})
    book.write_text(json.dumps(dict(sorted(old.items())), indent=1) + "\n")


if __name__ == "__main__":
    main()
