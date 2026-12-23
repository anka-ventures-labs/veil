"""The card atlas: twigs, needles, leaves and winter weeds, modelled in
shoots.py and photographed straight on.

art/nature/sprigs_albedo.webp  colour, coverage
art/nature/sprigs_relief.webp  normal xy, light let through, sky seen

Sizes and habits after Flora of China (eFloras): needle and leaf lengths,
shoot colours, how buds and twigs are set.
"""
import json, sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "props/make")]
import mesh, rays, scans
from bark import coded
from shoots import A, Bunch, frame, path, rotate, unit

OUT = mesh.ROOT / "art/nature"
SIDE, CELL = 4096, 512
CELLS = {}      # name -> (column, row, columns, rows, metres wide, metres high, maker)


def cell(name, col, row, cols, rows, wide):
    def keep(fn):
        CELLS[name] = (col, row, cols, rows, wide, wide * rows / cols, fn)
        return fn
    return keep


# -- conifers -----------------------------------------------------------------

PINE = (.046, .072, .026)
def tuft(b, tip, along, count, length, reach=.10, colour=PINE):
    """Needles in pairs round the last part of a shoot, combed forward."""
    rng = b.rng
    s = rng.random(count) ** .8
    at = tip - along * (s * reach)[:, None]
    p, q = frame(along)
    a = rng.uniform(0, 2 * np.pi, count)
    out = p * np.cos(a)[:, None] + q * np.sin(a)[:, None]
    open_ = np.radians(16 + 44 * s + rng.normal(0, 8, count))
    d = unit(along * np.cos(open_)[:, None] + out * np.sin(open_)[:, None])
    d2 = unit(d + rng.normal(0, .07, (count, 3)))
    L = length * rng.uniform(.8, 1.08, count)
    tone = 1 + .25 * (rng.random() - .5)
    b.needles(np.r_[at, at], np.r_[d, d2], np.r_[L, L * rng.uniform(.95, 1.03, count)], .0015, A(colour) * tone, .12)
    old = int(count * .05)
    b.needles(at[:old], d[:old], L[:old], .0014, (.17, .10, .035), .3)
    b.stem([tip - along * reach * 1.3, tip + along * .008], [.0042, .003], (.13, .075, .04), 6)
    b.stem([tip, tip + along * .016], [.0035, .001], (.16, .085, .045), 6)


def pine(seed, shoots, lean):
    b = Bunch(seed); rng = b.rng
    main = path(rng, (0, 0, 0), (0, 1, 0), .33, 8, .05)
    b.stem(main, np.linspace(.0065, .004, len(main)), (.115, .07, .042), 7)
    tuft(b, main[-1], unit(main[-1] - main[-2]), 150, .135)
    for k in range(shoots):
        t = .30 + .55 * (k + .5) / shoots
        i = int(t * 8)
        a = k * 2.4 + rng.uniform(-.4, .4)
        d = unit(A([np.cos(a), .75 + .4 * t, np.sin(a) * lean]))
        side = path(rng, main[i], d, rng.uniform(.13, .20), 5, .06, (0, .25, 0))
        b.stem(side, np.linspace(.0045, .0032, len(side)), (.12, .072, .042), 6)
        tuft(b, side[-1], unit(side[-1] - side[-2]), 110, .125)
    return b


@cell("pine_a", 0, 0, 2, 2, .52)
def _(): return pine(3, 6, .8)
@cell("pine_b", 2, 0, 2, 2, .52)
def _(): return pine(8, 5, 1.0)


@cell("pine_top", 4, 0, 2, 2, .52)
def _():
    # The same shoot from above: a star of tufts. Centre of the cell.
    b = Bunch(21); rng = b.rng
    c = A([0, .26, 0])
    tuft(b, c + [0, 0, .05], A([0, 0, 1.]), 150, .13)
    for k in range(6):
        a = k * 1.05 + rng.uniform(-.25, .25)
        d = unit(A([np.cos(a), np.sin(a), .55]))
        q = c + d * rng.uniform(.07, .12) - [0, 0, .03]
        b.stem([c - [0, 0, .06], q], [.005, .004], (.12, .072, .042), 6)
        tuft(b, q, d, 105, .12)
    return b


def scales(b, start, along, length, depth, colour):
    """Juniper: cords of scale leaves that fork and fork again."""
    rng = b.rng
    p = path(rng, start, along, length, 5, .10, (0, .3, 0))
    tone = A(colour) * (1 + rng.normal(0, .14))
    r = .0011 + .00035 * depth
    if depth >= 2: tone = A([.10, .062, .034])
    b.stem(p, np.linspace(r, r * .75, len(p)) * (1 + .12 * np.cos(np.arange(len(p)) * np.pi)), tone, 5, .16)
    if depth <= 0: return
    n = 7 if depth > 1 else 6
    for k in range(n):
        i = 1 + int(k / n * (len(p) - 1.01))
        ax, bx = frame(unit(p[i] - p[i - 1]))
        a = k * 2.4 + rng.uniform(-.5, .5)
        d = unit(unit(p[i] - p[i - 1]) * 1.15 + (ax * np.cos(a) + bx * np.sin(a) * .7))
        scales(b, p[i], d, length * rng.uniform(.42, .60), depth - 1, colour)


def juniper(seed):
    b = Bunch(seed)
    scales(b, (0, 0, 0), (0, 1, 0), .185, 4, (.072, .092, .044))
    return b


@cell("juniper_a", 6, 0, 1, 1, .36)
def _(): return juniper(5)
@cell("juniper_b", 7, 0, 1, 1, .36)
def _(): return juniper(16)


# -- bare twigs ---------------------------------------------------------------

def twig(b, start, along, length, depth, look, plane=A([0, 0, 1.]), radius=None):
    """look: colour, tip colour, nodes a metre, angle, zigzag, wander, pull,
    flat (two ranks in a plane, or all round), shorter by, bud, thick."""
    rng = b.rng
    n = max(3, int(look["nodes"] * length))
    p = path(rng, start, along, length, n, look["wander"], look["pull"], look["zigzag"], plane)
    r0 = radius or length * look["thick"] + .0009
    r = np.linspace(r0, .0009, len(p))
    t = np.linspace(0, 1, len(p) - 1)[:, None]
    c = A(look["colour"]) * (1 - t) + A(look["tip"]) * t
    b.stem(p, r, np.repeat(c, 10, 0), 5)
    for i in range(1, len(p) - 1):
        heading = unit(p[i + 1] - p[i])
        rank = 1 if i % 2 else -1
        if look["flat"]:
            out = unit(np.cross(plane, heading)) * rank + plane * rng.normal(0, .28)
        else:
            ax, bx = frame(heading); a = i * 2.4 + rng.uniform(-.3, .3); out = ax * np.cos(a) + bx * np.sin(a)
        out = unit(out)
        if look["bud"]: b.stem([p[i], p[i] + unit(heading + out) * look["bud"]], [look["bud"] * .35, .0004], A(look["tip"]) * .7, 4)
        if depth > 0 and rng.random() < look.get("fill", .85):
            ang = np.radians(look["angle"] * rng.uniform(.75, 1.2))
            L = length * look["shorter"] * (1 - .55 * i / len(p)) * rng.uniform(.6, 1.15)
            if L > .02: twig(b, p[i], heading * np.cos(ang) + out * np.sin(ang), L, depth - 1, look, plane, min(r[i] * .8, L * look["thick"] + .0009))
    return p


ELM = dict(colour=(.085, .062, .047), tip=(.115, .072, .05), nodes=26, angle=52, zigzag=.10, wander=.05, pull=(0, 0, 0), flat=True, shorter=.62, bud=.003, thick=.0062)
SCHOLAR = dict(colour=(.072, .064, .048), tip=(.082, .080, .048), nodes=21, angle=55, zigzag=.22, wander=.08, pull=(0, .1, 0), flat=False, shorter=.66, bud=.0, thick=.0062)
PERSIMMON = dict(colour=(.075, .062, .052), tip=(.10, .072, .055), nodes=20, angle=58, zigzag=.20, wander=.10, pull=(0, .3, 0), flat=False, shorter=.66, bud=.005, thick=.0078)
PLUM = dict(colour=(.07, .05, .04), tip=(.10, .098, .045), nodes=22, angle=42, zigzag=.08, wander=.05, pull=(0, .6, 0), flat=False, shorter=.74, bud=.0045, thick=.0062, fill=.72)
GINKGO = dict(colour=(.105, .09, .072), tip=(.13, .108, .08), nodes=22, angle=52, zigzag=.05, wander=.05, pull=(0, .3, 0), flat=False, shorter=.62, bud=.012, thick=.0080, fill=.5)


def bare(seed, look, length=.62, depth=3):
    b = Bunch(seed)
    twig(b, (0, 0, 0), (0, 1, 0), length, depth, look)
    return b


@cell("elm_a", 0, 2, 1, 1, .72)
def _(): return bare(2, ELM)
@cell("elm_b", 1, 2, 1, 1, .72)
def _(): return bare(9, ELM)
@cell("scholar_a", 2, 2, 1, 1, .72)
def _(): return bare(4, SCHOLAR)


@cell("scholar_b", 3, 2, 1, 1, .72)
def _():
    # Sophora keeps its pods, strings of beads, into the winter.
    b = Bunch(12); twig(b, (0, 0, 0), (0, 1, 0), .6, 2, SCHOLAR); rng = b.rng
    for k in range(26):
        tip = b.v[int(rng.integers(3, len(b.v)))][-1]
        if tip[1] < .15: continue
        q = path(rng, tip, (rng.normal(0, .3), -1, rng.normal(0, .3)), rng.uniform(.03, .075), 9, .10)
        b.stem(q, .0021 + .0021 * (np.arange(len(q)) % 2), (.085, .075, .036), 6, .15)
    return b


@cell("persimmon_a", 4, 2, 1, 1, .72)
def _(): return bare(6, PERSIMMON)
@cell("plum_a", 5, 2, 1, 1, .72)
def _(): return bare(7, PLUM)
@cell("ginkgo_bare", 6, 2, 1, 1, .72)
def _(): return bare(15, GINKGO)


# -- leaves -------------------------------------------------------------------

GOLD, LIME = (.52, .33, .035), (.30, .30, .04)


def ginkgo(seed, clusters, green=.18):
    b = Bunch(seed); rng = b.rng
    p = path(rng, (0, 0, 0), (0, 1, 0), .44, 12, .05)
    b.stem(p, np.linspace(.0055, .0025, len(p)), (.105, .09, .072), 6)
    seats = [(p[i], unit(p[i] - p[i - 1])) for i in range(2, len(p))]
    for s in range(3):
        i = 2 + s * 3
        a = s * 2.2 + 1
        q = path(rng, p[i], (np.cos(a), .7, np.sin(a) * .7), .20, 6, .06)
        b.stem(q, np.linspace(.0035, .002, len(q)), (.105, .09, .072), 5)
        seats += [(q[j], unit(q[j] - q[j - 1])) for j in range(2, len(q))]
    order = rng.permutation(len(seats))[:clusters]
    for at, d in [seats[i] for i in order]:
        ax, bx = frame(d); at = A(at)
        a0 = rng.uniform(0, 6.3)
        spur = at + (ax * np.cos(a0) + bx * np.sin(a0)) * .012
        b.stem([at, spur], .003, (.11, .09, .07), 5)
        for k in range(rng.integers(2, 6)):
            a = a0 + rng.normal(0, 1.1)
            out = unit(ax * np.cos(a) + bx * np.sin(a) + d * .5 + A([0, -.45, .15]))
            c = A(GOLD) if rng.random() > green else A(GOLD) * .45 + A(LIME) * .55
            b.fan(spur, out, unit(rng.normal(size=3) * .55 + A([0, .35, 1])), rng.uniform(.030, .045), c, (.36, .19, .03))
    return b


@cell("ginkgo_a", 6, 3, 1, 1, .55)
def _(): return ginkgo(3, 21)
@cell("ginkgo_b", 7, 3, 1, 1, .55)
def _(): return ginkgo(11, 14)


LANCE = [.012, .05, .064, .062, .054, .043, .029, .015, .002]


def bamboo(seed):
    b = Bunch(seed); rng = b.rng
    main = path(rng, (0, 0, 0), (0, 1, 0), .30, 6, .07)
    b.stem(main, np.linspace(.0024, .0012, len(main)), (.12, .13, .04), 5)
    ends = [(main, 1.)]
    for k in range(11):
        a = k * 2.5
        q = path(rng, main[1 + k % 6], (np.cos(a), .8, np.sin(a) * .8), rng.uniform(.10, .2), 5, .06, (0, -.2, 0))
        b.stem(q, np.linspace(.0014, .0009, len(q)), (.13, .14, .045), 4)
        ends.append((q, .9))
    for q, k in ends:
        n = rng.integers(6, 11)
        for i in range(n):
            j = max(1, len(q) - 1 - i // 2)
            d = unit(q[j] - q[j - 1])
            ax, _b = frame(d)
            out = unit(d * (.9 if i else 1.6) + ax * (1 if i % 2 else -1) * .8 + rng.normal(0, .25, 3) + A([0, -.35, 0]))
            old = rng.random()
            c = (.30, .24, .09) if old < .10 else (.085, .135, .030) if old < .7 else (.12, .16, .040)
            b.leaf(q[j], out, unit(rng.normal(size=3) * .7 + A([0, .5, 1])), rng.uniform(.085, .135) * k, LANCE, c, (.2, .22, .08), rng.uniform(.1, .5), .12, rng.normal(0, .4), .6)
    return b


@cell("bamboo_a", 0, 3, 1, 1, .46)
def _(): return bamboo(4)
@cell("bamboo_b", 1, 3, 1, 1, .46)
def _(): return bamboo(19)


NARROW = [.01, .045, .060, .060, .054, .046, .036, .022, .002]


def willow(seed, leaves):
    b = Bunch(seed); rng = b.rng
    for k in range(9):
        x = (k - 4) * .022
        L = rng.uniform(.85, 1.17)
        p = path(rng, (x * .3, 0, rng.normal(0, .02)), (x * 1.6, 1, rng.normal(0, .06)), L, 26, .035, (-x * 4, .5, 0))
        c0, c1 = A([.135, .095, .045]), A([.20, .15, .055])
        b.stem(p, np.linspace(.0021, .0009, len(p)), np.repeat(np.linspace(c0, c1, len(p) - 1), 10, 0), 5)
        for i in range(2, len(p) - 1):
            if rng.random() > leaves: continue
            d = unit(p[i + 1] - p[i])
            a = i * 2.4
            out = unit(d * .75 + A([np.cos(a), 0, np.sin(a)]) * .5 + A([0, .35, 0]))
            dry = rng.random()
            c = (.42, .30, .055) if dry < .6 else (.26, .25, .06) if dry < .8 else (.26, .15, .05)
            b.leaf(p[i], out, unit(rng.normal(size=3) + A([0, 0, .8])), rng.uniform(.06, .10), NARROW, c, (.5, .42, .15), rng.uniform(.1, .7), .15, rng.normal(0, .8), .7)
        for i in range(3, len(p) - 4, 3):
            if rng.random() < .35:
                q = path(rng, p[i], (rng.normal(0, .8), 1, rng.normal(0, .5)), rng.uniform(.08, .25), 6, .05, (0, .8, 0))
                b.stem(q, np.linspace(.0011, .0007, len(q)), c1, 4)
    return b


@cell("willow_a", 0, 4, 1, 2, .60)
def _(): return willow(2, .42)
@cell("willow_b", 1, 4, 1, 2, .60)
def _(): return willow(13, .07)


# -- low plants ---------------------------------------------------------------

BLADE = [.5, .5, .48, .44, .38, .30, .20, .10, .01]
DRY = [(.30, .22, .11), (.25, .175, .085), (.36, .28, .15), (.20, .14, .07)]
SOME = DRY + [(.12, .13, .045), (.10, .12, .04)]


def tussock(seed, count, height, colours, spread, wide, droop):
    b = Bunch(seed); rng = b.rng
    for k in range(count):
        a = rng.uniform(0, 2 * np.pi); r = spread * np.sqrt(rng.random())
        out = A([np.cos(a), 0, np.sin(a)])
        L = height * rng.uniform(.45, 1.1)
        d = unit(out * rng.uniform(.1, .75) + A([0, 1, 0]))
        c = colours[int(rng.integers(len(colours)))]
        w = A(BLADE) * wide / L * rng.uniform(.6, 1.2)
        b.leaf(out * r, d, unit(out + rng.normal(0, .4, 3)), L, w, c, None, rng.uniform(.2, 1) * droop, .25, rng.normal(0, .9), .55, .18)
    return b


@cell("grass_a", 2, 3, 1, 1, .42)
def _(): return tussock(3, 190, .36, DRY, .06, .0045, .9)
@cell("grass_b", 3, 3, 1, 1, .42)
def _(): return tussock(6, 130, .28, SOME, .09, .0042, .8)
@cell("grass_c", 4, 3, 1, 1, .30)
def _(): return tussock(14, 110, .16, SOME + [(.09, .115, .035)] * 2, .10, .0038, .9)


@cell("weed_a", 5, 3, 1, 1, .60)
def _():
    # Wormwood gone to seed: brown stalks with beaded side shoots.
    b = Bunch(8); rng = b.rng
    for k in range(4):
        p = path(rng, (rng.normal(0, .02), 0, 0), (rng.normal(0, .22), 1, rng.normal(0, .2)), rng.uniform(.36, .56), 16, .04)
        b.stem(p, np.linspace(.0024, .0008, len(p)), (.16, .10, .055), 5)
        for i in range(4, len(p)):
            for s in range(2):
                a = i * 2.4 + s * 3.1
                q = path(rng, p[i], (np.cos(a), .9, np.sin(a)), rng.uniform(.03, .13) * (1.2 - i / len(p)), 6, .08, (0, .5, 0))
                b.stem(q, .0007, (.17, .115, .06), 3)
                b.needles(np.repeat(q[1:], 3, 0), unit(rng.normal(size=(18, 3))), .006, .0035, (.24, .175, .095), 0, 1, .2, .4)
    return b


@cell("weed_b", 7, 2, 1, 1, .24)
def _():
    # A flat rosette in a paving joint, from above: dandelion, frost-bitten.
    b = Bunch(31); rng = b.rng; c = A([0, .12, 0])
    for k in range(21):
        a = k * 2.4; d = unit(A([np.cos(a), np.sin(a), rng.uniform(.05, .4)]))
        L = rng.uniform(.05, .105)
        w = A([.03, .05, .08, .07, .12, .10, .16, .13, .10, .01]) * rng.uniform(.9, 1.2)
        tone = [(.075, .115, .030), (.10, .125, .038), (.15, .11, .045), (.12, .07, .045)][int(rng.integers(4))]
        b.leaf(c + d * .004, d, A([0, 0, 1]) + rng.normal(0, .2, 3), L, w, tone, (.2, .2, .1), rng.uniform(.0, .4), .2, rng.normal(0, .3), .5)
    return b


@cell("reed", 2, 4, 1, 2, .95)
def _():
    b = Bunch(5); rng = b.rng
    for k in range(9):
        x = rng.normal(0, .12); L = rng.uniform(1.15, 1.78)
        p = path(rng, (x, 0, rng.normal(0, .1)), (rng.normal(0, .10), 1, rng.normal(0, .1)), L, 14, .02)
        b.stem(p, np.linspace(.0042, .0018, len(p)), (.30, .225, .12), 6)
        for i in range(3, 12):
            if rng.random() < .3: continue
            a = rng.uniform(0, 6.3); out = A([np.cos(a), 0, np.sin(a)])
            ll = rng.uniform(.22, .42)
            tone = [(.33, .25, .13), (.27, .19, .09), (.38, .30, .17)][int(rng.integers(3))]
            b.leaf(p[i], unit(out * .7 + A([0, .8, 0])), unit(out + rng.normal(0, .3, 3)), ll, A(BLADE) * .018 / ll, tone, None, rng.uniform(.7, 1.9), .2, rng.normal(0, 1.2), .55, .15)
        if k < 6:
            d = unit(p[-1] - p[-2]); lean = unit(A([rng.normal(), 0, rng.normal()]))
            for j in range(34):
                s = j / 34
                at = p[-1] + d * s * .20
                q = path(rng, at, unit(d + lean * .55 + rng.normal(0, .35, 3)), .10 * (1 - .65 * s), 5, .10, (0, -.4, 0))
                b.needles(np.repeat(q, 7, 0), unit(rng.normal(size=(len(q) * 7, 3)) + d), .010, .0012, (.34, .255, .165), .2, 1, .15, .6)
    return b


def creeper(seed, leaves):
    """Boston ivy in December: bare runners pressed to the wall."""
    b = Bunch(seed); rng = b.rng
    tips = [((np.clip(rng.normal(0, .15), -.3, .3), 0, .01), (rng.normal(0, .55), 1, 0), 1.05, 3) for _ in range(11)]
    while tips:
        at, d, L, depth = tips.pop()
        n = max(4, int(L * 22))
        p = path(rng, at, d, L, n, .13, (0, .25, 0), .10, A([0, 0, 1.]))
        # Each runner gives up at its own height, lower at the sides: a plant's outline, not the card's.
        out = (np.abs(p[:, 0]) > .475) | (p[:, 1] > rng.uniform(.62, .98) * (1 - 1.5 * p[:, 0] ** 2))
        if out.any():
            keep = np.argmax(out); p = p[:keep]
            if keep < 3: continue
        p[:, 2] = .004 + .003 * depth + .002 * np.sin(np.arange(len(p)))
        b.stem(p, np.linspace(.0010 + .0013 * depth, .0009, len(p)), (.098, .080, .066), 5)
        for i in range(2, len(p) - 1):
            if depth > 0 and rng.random() < .42:
                h = unit(p[i + 1] - p[i]); s = rng.choice([-1, 1]); g = np.radians(rng.uniform(35, 75))
                tips.append((p[i], (h[0] * np.cos(g) - h[1] * np.sin(g) * s, h[1] * np.cos(g) + h[0] * np.sin(g) * s, 0), L * rng.uniform(.25, .5), depth - 1))
            if rng.random() < leaves:
                a = rng.uniform(0, 6.3); d2 = unit(A([np.cos(a), np.sin(a) - .5, .35]))
                red = [(.24, .045, .02), (.30, .10, .03), (.17, .05, .03), (.20, .11, .05)][int(rng.integers(4))]
                b.leaf(p[i] + [0, 0, .01], d2, A([0, 0, 1]) + rng.normal(0, .35, 3), rng.uniform(.028, .055), [.04, .30, .42, .46, .40, .48, .30, .20, .02], red, (.3, .16, .08), rng.uniform(0, .6), .12, 0, .6)
    return b


@cell("creeper_a", 3, 4, 2, 2, 1.0)
def _(): return creeper(3, .006)
@cell("creeper_b", 5, 4, 2, 2, 1.0)
def _(): return creeper(17, .035)


# -- fallen leaves ------------------------------------------------------------

def dropped(b, at, kind, size, flat=.35, toward=None):
    rng = b.rng; a = rng.uniform(0, 6.3) if toward is None else toward + rng.normal(0, .15)
    d = unit(A([np.cos(a), np.sin(a), rng.normal(0, .12)])); face = unit(A([0, 0, 1.]) + rng.normal(0, flat, 3))
    if kind == "ginkgo":
        c = A(GOLD) * rng.uniform(.7, 1.05) if rng.random() < .85 else (.30, .17, .05)
        b.fan(at, d, face, size * .055, c, (.33, .17, .03))
    elif kind == "willow":
        tone = [(.38, .27, .06), (.27, .16, .06), (.22, .12, .05)][int(rng.integers(3))]
        b.leaf(at, d, face, size * .085, NARROW, tone, (.4, .3, .1), rng.uniform(.2, 1.2), .2, rng.normal(0, 1), .6)
    else:
        tone = [(.20, .115, .05), (.26, .16, .07), (.15, .085, .042), (.31, .22, .09)][int(rng.integers(4))]
        b.leaf(at, d, face, size * rng.uniform(.035, .06), [.03, .20, .27, .30, .29, .25, .19, .10, .01], tone, (.3, .2, .1), rng.uniform(.2, 1.1), .25, rng.normal(0, .5), .5)


@cell("leaves", 7, 4, 1, 1, .24)
def _():
    # Sixteen single leaves, four by four, for the ones that blow about.
    b = Bunch(9)
    for k in range(16):
        dropped(b, ((k % 4 - 1.5) * .06, k // 4 * .06 + .006, 0), ("ginkgo", "ginkgo", "willow", "elm")[k % 4], .62, .35, 1.57)
    return b


def carpet(seed, count, mix, wide):
    b = Bunch(seed); rng = b.rng
    kinds, share = zip(*mix)
    # Thick in the middle, thinning out: laid over one another they join.
    r = np.minimum(wide * rng.rayleigh(.185, count), .48 * wide * rng.random(count) ** .3)
    a = rng.uniform(0, 2 * np.pi, count)
    r *= .86 + .06 * np.sin(a * 3 + seed) + .08 * np.sin(a * 7 + 2 * seed)
    for k in range(count):
        dropped(b, (np.cos(a[k]) * r[k] - .02, wide / 2 + np.sin(a[k]) * r[k], k * .00006), kinds[int(rng.choice(len(kinds), p=share))], rng.uniform(.8, 1.1))
    return b


@cell("carpet_ginkgo", 0, 6, 2, 2, 1.5)
def _(): return carpet(1, 2300, [("ginkgo", .97), ("elm", .03)], 1.5)
@cell("carpet_brown", 2, 6, 2, 2, 1.5)
def _(): return carpet(2, 800, [("elm", .72), ("willow", .28)], 1.5)
@cell("carpet_thin", 4, 6, 2, 2, 1.8)
def _(): return carpet(5, 150, [("elm", .6), ("willow", .2), ("ginkgo", .2)], 1.8)


# -- the camera ---------------------------------------------------------------

def photograph(b, wide, high, w, h, over=5):
    """Per pixel: colour 3, coverage, normal 3, light through, sky."""
    v, f, c, through = b.arrays()
    scene = rays.Scene(v, f)
    n = unit(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]))
    n[n[:, 2] < 0] *= -1
    mid = v[f].mean(1)
    sky = scene.sky(mid + n * 2e-4, n, 32, .22, through=.35)
    out = np.zeros((h, w, 9), np.float32)
    band, front = 64, v[:, 2].max() + .1
    for y0 in range(0, h, band):
        rows = min(band, h - y0)
        yy, xx = np.mgrid[0:rows * over, 0:w * over].astype(np.float32)
        x = ((xx + .5) / (w * over) - .5) * wide
        y = high - (yy + .5 + y0 * over) / (h * over) * high
        o = np.stack([x, y, np.full_like(x, front)], -1).reshape(-1, 3)
        tri, _at = rays.look(scene, o, np.broadcast_to(np.array([0, 0, -1], np.float32), o.shape))
        ok = tri >= 0
        row = np.zeros((len(o), 9), np.float32)
        t = tri[ok]
        row[ok] = np.c_[c[t], np.ones(len(t)), n[t], through[t], sky[t]]
        out[y0:y0 + rows] = row.reshape(rows, over, w, over, 9).mean((1, 3))
    a = out[..., 3:4].copy()
    body = out / np.maximum(a, 1e-6)
    # Colour runs on past the edge, so small mips do not pick up black.
    near = ndimage.distance_transform_edt(a[..., 0] < .12, return_distances=False, return_indices=True)
    fill = body[near[0], near[1]]
    fill[..., 3] = a[..., 0]
    return fill


def main(names):
    OUT.mkdir(parents=True, exist_ok=True)
    keep = mesh.ROOT / "art/.src/sprigs.npz"
    old = dict(np.load(keep)) if keep.exists() else {}
    albedo = old.get("albedo", np.zeros((SIDE, SIDE, 4), np.uint8))
    relief = old.get("relief", np.full((SIDE, SIDE, 4), 128, np.uint8))
    table = {}
    for name, (col, row, cols, rows, wide, high, fn) in CELLS.items():
        table[name] = dict(uv=[col * CELL / SIDE, row * CELL / SIDE, cols * CELL / SIDE, rows * CELL / SIDE], size=[wide, round(high, 4)])
        if names and not any(name.startswith(n) for n in names): continue
        b = fn(); w, h = cols * CELL, rows * CELL
        q = photograph(b, wide, high, w, h)
        shade = .55 + .45 * np.clip(q[..., 8:9] * 1.5, 0, 1)
        rgb = np.clip(coded(np.clip(q[..., :3] * shade, 0, 1)) * 255 + .5, 0, 255)
        n = unit(q[..., 4:7])
        at = np.s_[row * CELL:row * CELL + h, col * CELL:col * CELL + w]
        albedo[at] = np.dstack([rgb, np.clip(q[..., 3] * 255 + .5, 0, 255)])
        relief[at] = np.clip(np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, q[..., 7], np.clip(q[..., 8] * 1.4, 0, 1)]) * 255 + .5, 0, 255)
        # Clear a rim so mips of neighbours do not meet.
        rim = albedo[at][..., 3]
        rim[:3] = 0; rim[-1:] = 0; rim[:, :3] = 0; rim[:, -3:] = 0
        print(f"{name:14s} {sum(len(x) for x in b.f):7d} triangles, cover {q[..., 3].mean():.3f}", flush=True)
    np.savez_compressed(keep, albedo=albedo, relief=relief)
    Image.fromarray(albedo, "RGBA").save(OUT / "sprigs_albedo.webp", quality=86, alpha_quality=92, method=4, exact=True)
    Image.fromarray(relief, "RGBA").save(OUT / "sprigs_relief.webp", quality=78, alpha_quality=60, method=4, exact=True)
    for k in ("albedo", "relief"): scans.importer(OUT / f"sprigs_{k}.webp")
    (OUT / "sprigs.json").write_text(json.dumps(table, indent=1) + "\n")


if __name__ == "__main__": main(sys.argv[1:])
