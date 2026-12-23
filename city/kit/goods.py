"""What is sold, stored and sat on: jars, sacks, cloth, baskets, shelves."""
import numpy as np

from kit import paper
from looks import *
from mesh import CLOTH, Look, spline, unit
from parts import bars, lattice, post, rail

BROWN_GLAZE, CELADON, BLACK_GLAZE, WHITE_GLAZE, BLUE_GLAZE = glaze(.20, .095, .045), glaze(.42, .52, .40), glaze(.045, .04, .038), glaze(.92, .92, .88), glaze(.10, .16, .34)
GRAINS = [Look(THATCH, (1, .78, .42)), Look(PLASTER, (.95, .88, .70)), Look(PLASTER, (.55, .20, .10)), Look(PLASTER, (.30, .36, .14)), Look(PLASTER, (.72, .50, .22)), Look(PLASTER, (.16, .11, .08))]
DYES = [(.09, .13, .24), (.42, .06, .045), (.20, .25, .15), (.55, .38, .14), (.70, .64, .52), (.30, .16, .10), (.12, .18, .17)]


def jar(k, x, y, z, r, h, look=BROWN_GLAZE, lid="red", n=14):
    if n < 9:                                         # on a shelf, read at two metres
        k.m.lathe((x, y, z), [(r * .64, 0), (r * .96, h * .42), (r * .98, h * .62), (r * .58, h * .90), (r * .60, h)], look, n=n, crease=80)
        c = dict(red=cloth(.45, .05, .035), wood=RAW).get(lid)
        k.m.lathe((x, y + h, z), [(r * .72, -h * .08), (r * .62, 0), (0, h * .05)] if c else [(r * .56, -.002), (0, 0)], c or Look(TILE, (.03, .03, .03)), n=n, crease=80)
        return
    p = [(r * .62, 0), (r * .70, h * .02), (r * .96, h * .42), (r, h * .60), (r * .90, h * .78), (r * .58, h * .90), (r * .54, h * .94), (r * .62, h * .97), (r * .60, h), (r * .48, h), (r * .46, h * .93)]
    k.m.lathe((x, y, z), p, look, n=n, crease=50)
    if lid == "red":                                  # cloth tied over the mouth
        c = cloth(.45, .05, .035)
        k.m.lathe((x, y + h, z), [(r * .74, -h * .10), (r * .66, -h * .05), (r * .64, .0), (r * .5, h * .045), (0, h * .055)], c, n=12, crease=70)
    elif lid == "wood": k.m.lathe((x, y + h, z), [(r * .70, 0), (r * .70, .02), (.03, .025), (.03, .05), (0, .055)], RAW, n=12, crease=40)
    else: k.m.lathe((x, y + h * .93, z), [(r * .5, 0), (0, .001)], Look(TILE, (.03, .03, .03)), n=10)


def bowls(k, x, y, z, r, n, look, n_=12):
    for i in range(n):
        q = i * r * .22
        k.m.lathe((x + k.rng.normal(0, r * .03), y + q, z + k.rng.normal(0, r * .03)), [(r * .42, 0), (r * .45, r * .10), (r * .85, r * .38), (r, r * .62), (r * .96, r * .62)][0 if n_ > 9 else 2:] + ([(r * .4, r * .16), (0, r * .14)] if i == n - 1 else []), look, n=n_, crease=50)


def sack(k, x, y, z, r, h, look, open_=None):
    t = np.linspace(0, 2 * np.pi, 15)
    prof = [(.80, 0), (1.0, .10), (1.06, .35), (1.0, .65), (.88, .85), (.80, .95), (.93, 1.0), (.95, 1.04), (.80, 1.03)]
    ph = k.rng.uniform(0, 6, 3)
    a = k.rng.uniform(.8, 1.)
    P = np.array([[(x + r * q * np.sin(u) * (1 + .05 * np.sin(3 * u + ph[0] + v * 4) + .03 * np.sin(7 * u + ph[1])), y + h * v, z + r * a * q * np.cos(u) * (1 + .05 * np.sin(3 * u + ph[0] + v * 4) + .03 * np.sin(7 * u + ph[1]))) for u in t] for q, v in prof])
    uv = np.stack(np.broadcast_arrays(t[None] * r, np.array([q[1] for q in prof])[:, None] * h), -1)
    k.m.grid(P, look, uv, flip=True)
    g = open_ or look
    k.m.lathe((x, y + h * .93, z), [(r * .86, .0), (r * .6, h * .05), (r * .3, h * .11), (0, h * .13)], g, n=12, crease=80)


def lying_sack(k, x, y, z, L, r, look, yaw=0.):
    t = np.linspace(-1, 1, 9)
    with k.at(x, y, z, yaw):
        P = np.stack([t * L / 2, 0 * t + r * .62, 0 * t], 1)
        a = np.linspace(0, 2 * np.pi, 13)[:-1]
        prof = np.stack([np.cos(a) * r, np.sin(a) * r * .62 * np.where(np.sin(a) < 0, .95, 1.05)], 1)
        k.m.sweep(P, prof, look, smooth=True, scale=(1 - np.abs(t) ** 5 * .45), up=(0, 1, 0))


def basket(k, x, y, z, r, h, fill=None, heap=.35):
    k.m.lathe((x, y, z), [(r * .72, 0), (r * .92, h * .55), (r, h * .97), (r * 1.05, h * .97), (r * 1.05, h * 1.03), (r * .95, h * 1.03), (r * .90, h * .8)], SPLIT, n=14, crease=45)
    for f in (.3, .6): k.m.lathe((x, y, z), [(r * (.72 + .37 * f), h * f - .008), (r * (.75 + .37 * f), h * f), (r * (.72 + .37 * f), h * f + .008)], SPLIT, n=14, crease=80)
    if fill: k.m.lathe((x, y + h * .88, z), [(r * .95, 0), (r * .7, h * heap * .45), (r * .35, h * heap * .85), (0, h * heap)], fill, n=14, crease=80)


def heap(k, x, y, z, r, n, size, look, squash=1.):
    """Round goods piled in a cone: persimmons, onions, buns."""
    left, layer = n, 0
    while left > 0 and layer < 4:
        R = r - layer * size * .85
        if R <= size * .5: k.m.ball((x, y + size * (.9 + layer * 1.45), z), size, look, 8, 5, squash); break
        c = min(left, max(1, int(2 * np.pi * R / (size * 2.05))))
        for i in range(c):
            a = 2 * np.pi * (i + k.rng.uniform(-.1, .1)) / c + layer
            k.m.ball((x + R * np.sin(a), y + size * (.9 + layer * 1.45), z + R * np.cos(a)), size * k.rng.uniform(.9, 1.08), look, 8, 5, squash, tint=np.full(3, k.rng.uniform(.75, 1.)))
        left -= c
        if layer == 0 and R > size * 3:
            for i in range(max(1, c // 2)):
                a = k.rng.uniform(0, 6.28); q = R * .5
                k.m.ball((x + q * np.sin(a), y + size * .9, z + q * np.cos(a)), size, look, 7, 4, squash)
        layer += 1


def bolt(k, x, y, z, L, r, dye, yaw=0.):
    """A roll of cloth with its loose end showing."""
    with k.at(x, y, z, yaw):
        a = np.linspace(0, 2 * np.pi, 15)
        for d in (1,):
            P = np.stack([np.stack([np.full(15, s * L / 2), r + np.sin(a) * r * .86, np.cos(a) * r], 1) for s in (-1, 1)])
            n = np.stack([0 * a, np.sin(a), np.cos(a)], 1)
            k.m.grid(P, cloth(*dye), np.stack(np.broadcast_arrays(np.array([0, L])[:, None], a[None] * r), -1), n=np.broadcast_to(n, P.shape))
        t = np.linspace(0, 5 * np.pi, 22); rr = np.linspace(r * .97, r * .2, 22)
        for s in (-1, 1):
            c = np.stack([np.full(22, s * L / 2), r + np.sin(t) * rr * .86, np.cos(t) * rr], 1)
            q = np.stack([np.full(22, s * L / 2), r + np.sin(t) * (rr - r * .10) * .86, np.cos(t) * (rr - r * .10)], 1)
            k.m.grid(np.stack([c, q], 1), cloth(*[min(1, v * .8) for v in dye]), np.stack([c, q], 1)[..., 1:], n=np.array([float(s), 0, 0]))


def folded(k, x, y, z, w, d, n, dyes, yaw=0., plain=False):
    with k.at(x, y, z, yaw):
        q = 0.
        for i in range(n):
            h = k.rng.uniform(.045, .07); e = k.rng.uniform(-.012, .012, 2)
            k.m.box((-w / 2 + e[0], q, -d / 2 + e[1]), (w / 2 + e[0], q + h - .003, d / 2 + e[1]), cloth(*dyes[i % len(dyes)]), bevel=.018, ease=not plain, seg=1, skip="yz" if plain else "", axis=0)
            q += h


def parcel(k, x, y, z, s, look=Look(PLASTER, (.78, .62, .38), 0, .1)):
    k.m.box((x - s / 2, y, z - s / 2), (x + s / 2, y + s * .7, z + s / 2), look, bevel=.012 if s > .2 else 0, skip="yz", ease=False, seg=1)
    for a in (0, 1):
        lo, hi = [x - s / 2 - .003, y, z - s / 2 - .003], [x + s / 2 + .003, y + s * .7 + .003, z + s / 2 + .003]
        lo[2 * a], hi[2 * a] = (x if a == 0 else z) - .006, (x if a == 0 else z) + .006
        k.m.box(lo, hi, cloth(.4, .06, .04), skip="yz" + ("xX" if a else ""), seg=1)


def books(k, x, y, z, n, yaw=0.):
    with k.at(x, y, z, yaw):
        q = 0.
        for i in range(n):
            h = k.rng.uniform(.03, .06); e = k.rng.uniform(-.015, .015, 2)
            blue = cloth(.10, .14, .22) if k.rng.random() < .7 else cloth(.5, .4, .24)
            k.m.box((-.075 + e[0], q, -.12 + e[1]), (.075 + e[0], q + h, .12 + e[1]), blue, skip="yz" if i == n - 1 else "yzY", seg=1)
            k.m.panel((-.070 + e[0], q + .004, .1206 + e[1]), (.140, 0, 0), (0, h - .008, 0), Look(PLASTER, (.9, .82, .62)))
            q += h + .001


def pot(k, x, y, z, r, look=BROWN_GLAZE, n=12):
    """Teapot: body, spout, handle, lid."""
    k.m.lathe((x, y, z), [(r * .6, 0), (r * .95, r * .4), (r, r * .75), (r * .7, r * 1.15), (r * .4, r * 1.2), (r * .42, r * 1.28), (r * .12, r * 1.34), (r * .14, r * 1.45), (0, r * 1.5)][::1 if n > 9 else 2], look, n=n, crease=60)
    o = np.array([x, y, z]); c = [(np.cos(a), np.sin(a)) for a in np.linspace(0, 2 * np.pi, 7)[:-1]]
    k.m.sweep(o + np.array([(r * .85, r * .5, 0), (r * 1.3, r * .7, 0), (r * 1.5, r * 1.15, 0)]), np.array(c) * r * .13, look, smooth=True, up=(0, 0, 1), scale=[1.3, 1, .8])
    k.m.sweep(o + np.array([(-r * .8, r * 1.0, 0), (-r * 1.4, r * 1.0, 0), (-r * 1.5, r * .6, 0), (-r * .9, r * .4, 0)]), np.array(c) * r * .09, look, smooth=True, up=(0, 0, 1))


def table(k, x, y, z, w, d, h=.80, look=BROWN, yaw=0., solid=True):
    m = k.m
    with k.at(x, y, z, yaw):
        m.box((-w / 2, h - .045, -d / 2), (w / 2, h, d / 2), look, bevel=.008, seg=max(1, int(w / .6)))
        for sx in (-1, 1):
            for sz in (-1, 1): post(k, sx * (w / 2 - .09), 0, h - .045, sz * (d / 2 - .08), .062, look)
        for sz in (-1, 1): m.box((-w / 2 + .1, h - .13, sz * (d / 2 - .08) - .012), (w / 2 - .1, h - .045, sz * (d / 2 - .08) + .012), look, skip="xXY", seg=1)
        for sx in (-1, 1):
            m.box((sx * (w / 2 - .09) - .012, h - .13, -d / 2 + .08), (sx * (w / 2 - .09) + .012, h - .045, d / 2 - .08), look, skip="zZY", seg=1)
            m.box((sx * (w / 2 - .09) - .016, .14, -d / 2 + .08), (sx * (w / 2 - .09) + .016, .18, d / 2 - .08), look, skip="zZ", seg=1)
        if solid: k.solid((-w / 2, 0, -d / 2), (w / 2, h, d / 2))


def bench(k, x, y, z, L=1.05, look=BROWN, yaw=0.):
    with k.at(x, y, z, yaw):
        k.m.box((-L / 2, .43, -.075), (L / 2, .47, .075), look, bevel=.006, seg=2)
        for sx in (-1, 1):
            for sz in (-1, 1): k.m.beam((sx * (L / 2 - .10), 0, sz * .12), (sx * (L / 2 - .16), .43, sz * .045), .04, .035, look, up=(1, 0, 0), seg=1, caps=(0, 0))
            k.m.box((sx * (L / 2 - .13) - .01, .20, -.085), (sx * (L / 2 - .13) + .01, .23, .085), look, skip="zZ", seg=1)
        k.mark("seat", 0, 0, 0)


def stool(k, x, y, z, look=BROWN, r=.17):
    k.m.lathe((x, y, z), [(r * .9, 0), (r * 1.0, .02), (r * 1.18, .22), (r * 1.0, .42), (r * .95, .45), (0, .45)], look, n=12, crease=50)
    k.mark("seat", x, y, z)


def shelves(k, x, y, z, w, h, d=.34, rows=4, look=DARK, fill="mixed", yaw=0.):
    """Shelving with stock on it, open to the front, back against the wall."""
    m, rng = k.m, k.rng
    with k.at(x, y, z, yaw):
        cols = max(1, int(round(w / 1.15)))
        xs = np.linspace(-w / 2, w / 2, cols + 1)
        for q in xs:
            m.box((q - .022, 0, 0), (q + .022, h, d), look, bevel=.004, skip="yz", ease=False)
        m.panel((-w / 2, 0, .008), (w, 0, 0), (0, h, 0), BOARDS.tinted(.55))
        ys = np.concatenate([[.10], np.linspace(.62, h - .02, rows)])
        for q in ys: m.box((-w / 2, q - .022, 0), (w / 2, q, d + .008), look, bevel=.004, skip="xXz", ease=False)
        for i in range(cols):
            a, b = xs[i] + .05, xs[i + 1] - .05
            for j, (lo, hi) in enumerate(zip(ys[:-1], ys[1:])):
                kind = fill if fill != "mixed" else rng.choice(["jars", "bowls", "cloth", "parcels", "pots"])
                room = hi - lo - .06
                q = a + .02
                while q < b - .06:
                    if kind == "jars":
                        r = min(rng.uniform(.085, .14), room * .42, (b - q) / 2)
                        jar(k, q + r, lo, d * .52, r, min(room * .88, r * rng.uniform(1.9, 2.6)), [BROWN_GLAZE, BLACK_GLAZE, CELADON, BLUE_GLAZE][rng.integers(4)], ["red", "wood", None][rng.integers(3)], n=8); q += 2 * r + rng.uniform(.03, .10)
                    elif kind == "bowls": r = min(.085, (b - q) / 2); bowls(k, q + r, lo, d * .5, r, int(rng.integers(3, 8)), [WHITE_GLAZE, CELADON, BLUE_GLAZE][rng.integers(3)], n_=8); q += 2 * r + .035
                    elif kind == "cloth":
                        s = min(.36, b - q)
                        if s < .2: break
                        folded(k, q + s / 2, lo, d * .5, s, d * .8, max(1, int(room / .075)), [DYES[v] for v in rng.permutation(len(DYES))], plain=True); q += s + .03
                    elif kind == "parcels":
                        s = min(.16, b - q, room)
                        parcel(k, q + s / 2, lo, d * .5, s)
                        if room > s * 1.5 and rng.random() < .6: parcel(k, q + s / 2, lo + s * .7, d * .5, s * .95)
                        q += s + .02
                    elif kind == "books": books(k, q + .08, lo, d * .45, int(rng.integers(2, 5)), rng.normal(0, .05)); q += .19
                    else: r = .075; pot(k, q + r * 1.5, lo, d * .5, r, [BROWN_GLAZE, CELADON, BLACK_GLAZE][rng.integers(3)], n=8); q += r * 3.3
        k.solid((-w / 2, 0, 0), (w / 2, h, d))


def counter(k, x0, x1, y, z, h=.98, d=.62, look=DARK, top=BROWN, yaw=0.):
    """Shop counter with panelled front, front face at z + d/2."""
    m = k.m; w = x1 - x0
    m.box((x0 - .04, y + h - .06, z - d / 2 - .04), (x1 + .04, y + h, z + d / 2 + .05), top, bevel=.012, seg=max(2, int(w / .6)))
    m.box((x0, y, z - d / 2), (x1, y + .09, z + d / 2), look, bevel=.008, skip="y")
    n = max(1, int(round(w / .75))); e = np.linspace(x0, x1, n + 1)
    for q in e: post(k, min(max(q, x0 + .03), x1 - .03), y + .08, y + h - .05, z + d / 2 - .035, .06, look)
    for a, b in zip(e[:-1], e[1:]):
        m.panel((a + .03, y + .09, z + d / 2 - .045), (b - a - .06, 0, 0), (0, h - .15, 0), look)
        m.box((a + .10, y + .18, z + d / 2 - .046), (b - .10, y + h - .16, z + d / 2 - .028), look, bevel=.012, skip="z")
    for q in (x0, x1):
        m.box((q - .012, y + .08, z - d / 2 + .02), (q + .012, y + h - .05, z + d / 2 - .06), look, skip="yYzZ")
    m.panel((x1, y + .08, z - d / 2 + .02), (-w, 0, 0), (0, h - .14, 0), look)
    k.solid((x0 - .04, y, z - d / 2), (x1 + .04, y + h, z + d / 2 + .04))


def abacus(k, x, y, z, yaw=0.):
    with k.at(x, y, z, yaw):
        for a, b in (((-.17, 0, -.075), (.17, .02, -.063)), ((-.17, 0, .063), (.17, .02, .075)), ((-.17, 0, -.063), (-.158, .02, .063)), ((.158, 0, -.063), (.17, .02, .063)), ((-.158, 0, -.028), (.158, .018, -.020))):
            k.m.box(a, b, BROWN, seg=1)
        for i in range(11):
            q = -.145 + i * .029
            for v, L in ((-.052, .020), (.0, .044)): k.m.box((q - .009, .006, v), (q + .009, .016, v + L), BLACK, skip="y", seg=1)


def crate(k, x, y, z, w, h, d, yaw=0., fill=None):
    with k.at(x, y, z, yaw):
        for i in range(3):
            q = h * (i + .5) / 3
            for s in (-1, 1):
                k.m.box((-w / 2, q - h / 6 + .006, s * d / 2 - .009), (w / 2, q + h / 6 - .006, s * d / 2 + .009), RAW, bevel=.003, ease=False, seg=1)
                k.m.box((s * w / 2 - .009, q - h / 6 + .006, -d / 2), (s * w / 2 + .009, q + h / 6 - .006, d / 2), RAW, bevel=.003, ease=False, seg=1)
        for sx in (-1, 1):
            for sz in (-1, 1): post(k, sx * (w / 2 + .012), 0, h, sz * (d / 2 + .012), .03, RAW)
        k.m.panel((-w / 2, h * (.86 if fill else .4), d / 2), (w, 0, 0), (0, 0, -d), fill or BOARDS)


def barrel(k, x, y, z, r, h, look=BROWN):
    k.m.lathe((x, y, z), [(r * .82, 0), (r * .98, h * .35), (r, h * .5), (r * .98, h * .65), (r * .82, h), (r * .74, h), (r * .74, h * .94), (0, h * .94)], BOARDS, n=16, crease=30)
    for f in (.12, .34, .66, .88):
        q = r * np.interp(f, [0, .35, .5, .65, 1], [.82, .98, 1, .98, .82])
        k.m.lathe((x, y, z), [(q + .001, h * f - .014), (q + .008, h * f - .012), (q + .008, h * f + .012), (q + .001, h * f + .014)], IRON, n=16)


def awning(k, x0, x1, z0, z1, y0, y1, col, sag=.10, valance=.16, stripes=None, n=(17, 11)):
    """Cloth stretched on poles, bellied between them, edge scalloped and hanging. y0 at z0 (back)."""
    i, j = np.meshgrid(np.linspace(0, 1, n[0]), np.linspace(0, 1, n[1]), indexing="ij")
    bays = 2
    ph = k.rng.uniform(0, 6)
    y = y0 + (y1 - y0) * j - sag * np.abs(np.sin(i * np.pi * bays)) * np.sin(j * np.pi) - .012 * np.sin(i * 23 + ph) * np.sin(j * 9)
    P = np.stack([x0 + (x1 - x0) * i, y, z0 + (z1 - z0) * j], -1)
    uv = np.stack([P[..., 0], P[..., 2]], -1)
    t = np.ones(P.shape)
    band = np.arange(n[0] - 1) // 2 % 2 == 0           # woven stripes: cells of either colour, a sharp edge between
    sets = [(np.ones(n[0] - 1, bool), 1.)] if stripes is None else [(band, 1.), (~band, np.asarray(stripes))]
    fade = (1 - .25 * np.sin(i * 7 + ph) ** 2 * j)[..., None]
    for f in (False, True):
        for mine, dye in sets: k.m.grid(P - (0, .004 * f, 0), cloth(*col), uv, flip=f, tint=t * dye * fade * (1 if not f else .8), keep=np.broadcast_to(mine[:, None], (n[0] - 1, n[1] - 1)))
    for e in (-1,):
        a = P[:, e]
        s = np.linspace(0, 1, 5)
        V = np.stack([a + np.stack([0 * a[:, 0], -valance * q * (1 + .12 * np.sin(np.arange(len(a)) * 1.9 + ph)), .02 * q + .015 * q * np.sin(np.arange(len(a)) * 1.3 + ph)], 1) for q in s], 1)
        for f in (False, True):
            for mine, dye in sets: k.m.grid(V, cloth(*col), np.stack([V[..., 0], V[..., 1]], -1), flip=f, tint=dye * np.ones(V.shape), keep=np.broadcast_to(mine[:, None], (n[0] - 1, 4)))
