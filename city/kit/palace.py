"""Halls under hipped roofs: temple, throne hall, side hall, palace gate, open
pavilion, and the timber hall that stands on a city gate.

Qing official proportions: bracket sets a third to half the column height in
all, sets spaced about eleven dou kou, columns six dou kou thick and sixty high
(Gongcheng Zuofa; Liang Sicheng). The eave is lower and the bracket bigger here
than the late rule has it, as in northern halls of Jin and Ming date.
"""
from dataclasses import replace

import numpy as np

import goods
from halls import inside_lantern
from houses import bay, transom
from kit import paper
from looks import *
from mesh import CLOTH, Look, spline, unit
from parts import *
from roof import Roof, Section, Style
from towers import bracket_row

TYPES = ["hall_temple", "hall_throne", "palace_side", "palace_gate", "bell_pavilion"]

RED_COL = VERMILION.tinted(.72, .72, .75)
YELLOW = dict(tile=YELLOW_TILE, end=YELLOW_END, ridge=YELLOW_RIDGE)


def four(k, A, B, draw):
    """draw(i, half, z) on each side: half along it, z out to it."""
    for i, yaw in enumerate((0, np.pi / 2, np.pi, -np.pi / 2)):
        with k.at(0, 0, 0, yaw): draw(i, *((A, B) if i % 2 == 0 else (B, A)))


def stations(cols, gap):
    """Bracket places: one on every column, evenly between them near gap apart."""
    out = []
    for a, b in zip(cols[:-1], cols[1:]):
        n = max(1, int(round((b - a) / gap)))
        out += [a + (b - a) * i / n for i in range(n)]
    return np.array(out + [cols[-1]])


def roof_drop(st): return .035 + .02 + st.dia * .95 + .02 + st.dia


def beams(k, cols, z, y, h, t, look, paint=0, face=True, nose=.35, inner=False):
    """Architrave round a building with painted fields between columns."""
    e = cols[-1]
    k.m.box((-e - nose, y - h, z - t / 2), (e + nose, y, z + t / 2), look, bevel=.02, axis=0, ease=True)
    if paint is None: return
    for i, (a, b) in enumerate(zip(cols[:-1], cols[1:])):
        painted(k, a + .28, b - .28, y - h + .015, z + t / 2 + .001, h - .03, 1, paint + i)
        if inner:
            with k.at(0, 0, 0): painted(k, a + .28, b - .28, y - h + .015, z - t / 2 - .001, h - .03, -1, paint + i + 1)


def hip_roof(k, A, B, yp, over, raises, st, kind="hip", cap=None, depth=None, beasts=3, solid=.14):
    """Roof whose eave purlin stands at A, B and yp. depth makes it a skirt."""
    n = len(raises)
    a, b = A + over, B + over
    run = (depth if depth else b) - over
    f = Section(over, [run / n] * n, raises, yp + roof_drop(st))
    r = Roof("skirt" if depth else kind, a, b, f, st, k.m, cap=cap, depth=depth)
    r.tiles(); r.eave(); r.hips(beasts=beasts)
    if depth:
        def top(i, h, z):
            ta, tb = h - depth, z - depth
            r.ridge(np.array([(x, float(f(depth)) - .02, tb + .07) for x in np.linspace(-ta - .1, ta + .1, max(3, int(ta * 1.6)))]), st.ridge_w * .9, st.ridge_h * .8)
        four(k, a, b, top)
        def sol(i, h, z):
            y = f(np.array([0, depth])) + .08
            q = [(-h, z), (h, z), (h - depth, z - depth), (-h + depth, z - depth)]
            k.hull(np.array([(x, yy - solid, zz) for (x, zz), yy in zip(q, y[[0, 0, 1, 1]])]), np.array([(x, yy, zz) for (x, zz), yy in zip(q, y[[0, 0, 1, 1]])]))
        four(k, a, b, sol)
        return r
    d = np.array([0, b * .5, b])
    y = f(d) + .08
    half = cap if kind == "hipgable" else a - b
    r.main_ridge(half - (.08 if kind == "hipgable" else -.12), ends="big")
    def sol(i, h, z):
        for j in range(2):
            d0, d1 = d[j], d[j + 1]
            h0, h1 = (h - d0, max(h - d1, .02)) if kind == "hip" or j == 0 else ((max(h - d0, cap * (i % 2 == 0)), cap) if i % 2 == 0 else (h - d0, h - d0))
            if kind == "hipgable" and j == 1 and i % 2: continue
            q = [(-h0, z - d0, y[j]), (h0, z - d0, y[j]), (h1, z - d1, y[j + 1]), (-h1, z - d1, y[j + 1])]
            k.hull(np.array([(x, yy - solid, zz) for x, zz, yy in q]), np.array([(x, yy, zz) for x, zz, yy in q]))
    four(k, a, b, sol)
    return r


def coffers(k, x0, x1, z0, z1, y, cell=.95, frame_look=GREEN, field=BLUE):
    """Ceiling of painted squares between crossing battens (GZ: jing kou tian hua)."""
    m = k.m
    nx, nz = max(1, int(round((x1 - x0) / cell))), max(1, int(round((z1 - z0) / cell)))
    gx, gz = np.linspace(x0, x1, nx + 1), np.linspace(z0, z1, nz + 1)
    for x in gx: m.box((x - .055, y, z0), (x + .055, y + .12, z1), frame_look, skip="zZY", seg=max(2, int((z1 - z0) / 2)))
    for z in gz: m.box((x0, y + .001, z - .055), (x1, y + .12, z + .055), frame_look, skip="xXY", seg=max(2, int((x1 - x0) / 2)))
    m.panel((x0, y + .10, z0), (x1 - x0, 0, 0), (0, 0, z1 - z0), field, cell=1.5)
    sx, sz = gx[1] - gx[0], gz[1] - gz[0]
    t = np.linspace(0, 2 * np.pi, 11)[:-1]
    C = np.array([(x, z) for x in (gx[:-1] + gx[1:]) / 2 for z in (gz[:-1] + gz[1:]) / 2])
    for r, look, dy in ((.40, GOLD, .003), (.375, frame_look, .005), (.20, VERMILION, .007), (.08, GOLD, .009)):
        shape = shape_of(lambda q: q.add(np.stack([np.cos(t) * r, 0 * t, np.sin(t) * r], 1), np.broadcast_to([0, -1., 0], (10, 3)), np.stack([np.cos(t), np.sin(t)], 1) * r, np.array([(0, i + 1, i) for i in range(1, 9)]), look))
        M = np.zeros((len(C), 3, 4)); M[:, 0, 0] = sx; M[:, 1, 1] = 1; M[:, 2, 2] = sz; M[:, 0, 3] = C[:, 0]; M[:, 1, 3] = y + .10 - dy; M[:, 2, 3] = C[:, 1]
        m.stamp(shape, M, look)


def sumeru(k, x0, x1, z0, z1, y0, h, look=MARBLE, skip="", drops=0, stair=0.):
    """Waisted stone base (LDK: xu mi zuo): foot, lower lotus, waist, upper lotus, lip."""
    m = k.m
    prof = [(0, 0), (0, .16), (.05, .18), (.13, .30), (.15, .33), (.15, .62), (.13, .65), (.05, .77), (0, .80), (0, 1.0)]
    A, B, cx, cz = (x1 - x0) / 2, (z1 - z0) / 2, (x0 + x1) / 2, (z0 + z1) / 2
    with k.at(cx, y0, cz):
        def side(i, hx, z):
            if "ZXzx"[i] in skip: return
            c = min(1., h) * .9
            n = max(1, int(np.ceil(hx * 2 / 1.6)))
            for (a0, b0), (a1, b1) in zip(prof[:-1], prof[1:]):
                s = np.linspace(-1, 1, n + 1)
                P = np.stack([np.stack([s * (hx - a * c), np.full(n + 1, b * h), np.full(n + 1, z - a * c)], 1) for a, b in ((a0, b0), (a1, b1))], 1)
                nn = unit(np.array([0, (a1 - a0) * c, (b1 - b0) * h]))
                if abs(b1 - b0) * h < 1e-6: nn = np.array([0, 1., 0])
                m.grid(P, look, np.stack([P[..., 0], P[..., 1] + P[..., 2]], -1), n=nn)
            wide = .42 if hx < 10 else .80
            pc = max(1, int(hx * 2 / wide)); big = 2 * hx / pc / .38   # lotus petals pressed into both slopes
            shape = shape_of(lambda q: q.plate([(-.16, 0), (.16, 0), (.17, .05), (.10, .11), (0, .135), (-.10, .11), (-.17, .05)], .02, look, back=False, rim=wide < .5))
            for up in (1, -1):
                M = []
                for j in range(pc):
                    x = -hx + (j + .5) * 2 * hx / pc
                    yy, dd = (.65 * h, .13) if up > 0 else (.30 * h, .13)
                    s = np.array([0, .12 * h * up, .08 * c]); s = s / .135
                    X = np.array([1., 0, 0]); N = unit(np.cross(X * up, s)) * (1 if up > 0 else 1)
                    if N[2] < 0: N = -N
                    M.append(np.stack([X * big, s, N, np.array([x, yy, z - dd * c + .012])], -1))
                m.stamp(shape, np.array(M), look)
        four(k, A, B, side)
        if drops:                                      # spouts under the balustrade posts
            def spout(i, hx, z):
                if "ZXzx"[i] in skip: return
                for x in np.linspace(-hx + .2, hx - .2, max(2, int(hx * 2 / drops) + 1)):
                    if i % 2 == 0 and abs(x) < stair: continue      # none under a stair
                    m.beam((x, h * .90, z - .1), (x, h * .92, z + .38), .17, .17, look, bevel=.03, seg=1, end=.72)
                    m.box((x - .085, h * .92 + .02, z + .20), (x + .085, h * .92 + .13, z + .32), look, skip="y", seg=1)
            four(k, A, B, spout)


def leaf_door(lat, look, trim, k0):
    def draw(k_, lw, h, s):
        with k0.at(0 if s > 0 else -lw, .11, -.035): leaf(k_, lw, h - .12, lat, look, both=True, trim=trim, thick=.07)
    return draw


def fill_leaves(k, a, b, y0, z, head, top, lat, look, trim, door=False, n=4, breast=0.):
    """A bay of tall leaves with lights over them, thresholds and jambs."""
    rail(k, a, b, y0, z, .11, .16, look); rail(k, a, b, y0 + head, z, .16, .16, look)
    for s, x in ((-1, a), (1, b)): post(k, x - s * .05, y0 + .1, y0 + head, z, .10, look, .14)
    if top - y0 - head > .5: transom(k, a, b, y0 + head + .16, top, z, look, 1, lat, 1.1)
    a, b = a + .10, b - .10
    lw = (b - a) / n
    mid = (n // 2 - 1, n // 2) if door else ()
    for i in range(n):
        if i in mid: continue
        with k.at(a + lw * i + .003, y0 + .11, z - .035): leaf(k, lw - .006, head - .12, lat, look, thick=.07, trim=trim)
    if door:
        k.door((a + b) / 2, y0, z, 2 * lw, head, leaf_door(lat, look, trim, k))
        for p, q in ((a - .1, a + lw * mid[0]), (a + lw * (mid[1] + 1), b + .1)): k.solid((p, y0, z - .08), (q, y0 + head, z + .08))
        k.solid((a - .1, y0 + head, z - .08), (b + .1, top, z + .08))
    else: k.solid((a - .1, y0, z - .08), (b + .1, top, z + .08))


def buddha(k, x, y, z, s):
    """Seated figure, gilt, on a lotus. Seen by lamplight behind an altar."""
    m = k.m; G = Look(PLASTER, (.80, .46, .12), .45, .03)
    def ell(c, r, look=G, n=13, mm=8, tilt=0., lean=0.):
        ct, st_ = np.cos(tilt), np.sin(tilt)
        M = np.eye(4); M[:3, :3] = np.array([[ct, -st_, 0], [st_, ct, 0], [0, 0, 1.]]) @ np.array([[1, 0, 0], [0, np.cos(lean), -np.sin(lean)], [0, np.sin(lean), np.cos(lean)]]) @ np.diag(r); M[:3, 3] = c
        with m.at(m=M): m.ball((0, 0, 0), 1., look, n, mm)
    with k.at(x, y, z), m.at(m=np.diag([s, s, s, 1.])):
        m.lathe((0, 0, 0), [(.62, 0), (.66, .05), (.50, .12), (.48, .20), (.60, .26), (.72, .34), (.70, .37), (0, .38)], G, n=24, crease=40)
        sh = shape_of(lambda q: q.ball((0, 0, 0), 1., G, 6, 4))
        for ring_, (rr, yy, a) in enumerate(((.66, .27, 1), (.60, .21, -1))):
            M = []
            for i in range(16):
                t = 2 * np.pi * (i + ring_ * .5) / 16; o = np.array([np.sin(t), 0, np.cos(t)])
                M.append(np.stack([np.array([np.cos(t), 0, -np.sin(t)]) * .13, unit(np.array([0, 1., 0]) + o * .8 * a) * .13, unit(o - np.array([0, .8 * a, 0])) * .045, o * rr + [0, yy, 0]], -1))
            m.stamp(sh, np.array(M), G)
        ell((0, .52, .06), (.62, .16, .42)); ell((-.40, .54, .20), (.24, .15, .24)); ell((.40, .54, .20), (.24, .15, .24))
        ell((0, .86, -.06), (.31, .42, .22)); ell((0, 1.08, -.05), (.40, .17, .20))
        for q in (-1, 1): ell((q * .40, .90, .0), (.10, .26, .12), tilt=q * .22); ell((q * .30, .67, .20), (.10, .10, .25), tilt=0)
        ell((0, .66, .36), (.18, .055, .11))
        ell((0, 1.27, -.02), (.10, .10, .10)); ell((0, 1.46, .0), (.165, .205, .175), n=16, mm=10); ell((0, 1.63, -.03), (.10, .08, .10), Look(PLASTER, (.05, .07, .12), .2)); ell((0, 1.55, -.03), (.172, .15, .172), Look(PLASTER, (.05, .07, .12), .2))
        for q in (-1, 1): ell((q * .168, 1.42, -.02), (.022, .10, .04))
        for i in range(5):                             # folds of the robe across the chest
            t = np.linspace(-1, 1, 12); rr = .30 + i * .012
            P = np.stack([t * .27, .72 + i * .085 + .10 * t ** 2 + .06 * t, .16 + .06 * np.sqrt(np.clip(1 - t ** 2, 0, 1)) - .10 * t ** 2 + .012 * i * 0], 1)
            m.sweep(P, [(np.cos(a) * .013, np.sin(a) * .013) for a in np.linspace(0, 2 * np.pi, 6)[:-1]], G, up=(0, 0, 1), smooth=True)
        t = np.linspace(0, 2 * np.pi, 33)[:-1]         # halo and aureole
        for (rx, ry, cy), look, dz in (((.42, .46, 1.46), G, -.24), ((.36, .40, 1.46), Look(PLASTER, (.12, .22, .16)), -.232), ((.30, .33, 1.46), G, -.224), ((.74, .98, 1.05), G, -.30), ((.66, .90, 1.05), Look(PLASTER, (.36, .06, .04)), -.292), ((.58, .80, 1.05), Look(PLASTER, (.08, .16, .13)), -.284)):
            tip = 1 + .16 * np.exp(-((t - np.pi / 2) / .22) ** 2)
            m.plate(np.stack([np.cos(t) * rx, np.sin(t) * ry * tip], 1), .008, look, o=(0, cy, dz))


# --------------------------------------------------------------------- temple
def hall_temple(k):
    """Five-bay hall under a hip-and-gable roof, painted, with an altar inside."""
    m, rng = k.m, k.rng
    k.open = True
    y0, H, D, u = 1.05, 4.3, .44, .10
    X, Z = [-9.3, -6.0, -2.25, 2.25, 6.0, 9.3], [-5.75, -2.6, 2.6, 5.75]
    A, B = X[-1], Z[-1]
    col, beam_ = RED_COL, OXBLOOD
    sumeru(k, -10.9, 10.9, -7.4, 7.4, 0, y0 - .14, SLAB)
    plinth(k, -11, 11, -7.5, 7.5, y0, kerbs="ZzXx", rim=.42) if False else None
    for i, yaw in enumerate((0, np.pi / 2, np.pi, -np.pi / 2)):
        with k.at(0, 0, 0, yaw): h, z = (11, 7.5) if i % 2 == 0 else (7.5, 11); kerb(k, -h, h - .42, z, y0, .42, .15)
    m.panel((-10.7, y0 - .006, 7.2), (21.4, 0, 0), (0, 0, -14.4), PAVING, cell=.9, uv0=(0, 0)); k.solid((-11, -.1, -7.5), (11, y0, 7.5))
    steps(k, 0, 7.5, y0, 4.4)
    with k.at(0, 0, 0, np.pi): steps(k, 0, 7.5, y0, 2.4)
    yt = y0 + H
    for x in X:
        for z in Z:
            if abs(x) == A or abs(z) == B or abs(x) != A:
                edge = abs(x) == A or abs(z) == B
                hid = (abs(x) == A and abs(z) != B) or (z == -B and abs(x) != A)
                column(k, x, y0, yt + (.0 if edge else .75), z, D, col, base=.26, n=16 if not hid else 8, solid=not hid)
    def frame_(i, h, z):
        c = X if i % 2 == 0 else Z
        beams(k, c, z, yt, .44, .26, beam_, i); beams(k, c, z, yt - .52, .26, .16, beam_, None, nose=0)
        for a, b in zip(c[:-1], c[1:]):
            if i == 0: spandrel(k, a + D / 2 - .03, yt - .44, z, 1, .95, .40, GREEN.tinted(.7), .10, GOLD.tinted(.7)); spandrel(k, b - D / 2 + .03, yt - .44, z, -1, .95, .40, GREEN.tinted(.7), .10, GOLD.tinted(.7))
        out[i] = bracket_row(k, h, z, yt + .14, u, 0, BLUE.tinted(.75), GREEN.tinted(.75), CREAM.tinted(.6), 2, xs=stations(c, 1.55), wall_look=RED_BEAM.tinted(.7), beam=.14)
        m.panel((h, yt + .14, z - .03), (-2 * h, 0, 0), (0, out[i][0], 0), RED_BEAM.tinted(.5))
    out = {}
    four(k, A, B, frame_)
    rise, o = out[0]
    yp = yt + .14 + rise
    st = Style(wood=OXBLOOD, fly=GREEN.tinted(.6), rafter=RED_BEAM.tinted(.6), edge=VERMILION.tinted(.6), fly_end=GREEN, rafter_end=BLUE, dia=.115, ridge_h=.58, ridge_w=.30, pitch=.29, barrel=.08, length=1.0, pan=1.2, round=8, end=GREEN_END, ridge=GREEN_RIDGE, beasts=4)
    over = 1.30
    cap = A + o + over - 2.55
    r = hip_roof(k, A + o, B + o, yp, over, (.52, .68, .92), st, "hipgable", cap, beasts=4)
    for s in (-1, 1): r.gable_end(s, RED_BEAM.tinted(.6), OXBLOOD); r.verge(s, tails=True)
    # Walls: brick foot, red plaster over; leaves in front.
    ins = Look(PLASTER, (.86, .74, .50), 0, .03)
    t = .60
    wall(k, (A, B - .3), (A, -B), y0, yt - .5, t, RED_WALL, ins, foot=(y0 + 1.0, .03, GREY_BRICK), cell=.8); wall(k, (-A, -B), (-A, B - .3), y0, yt - .5, t, RED_WALL, ins, foot=(y0 + 1.0, .03, GREY_BRICK), cell=.8)
    wall(k, (A, -B), (-A, -B), y0, yt - .5, t, RED_WALL, ins, holes=[(A - .8, A + .8, y0, y0 + 2.6)], foot=(y0 + 1.0, .03, GREY_BRICK), jamb=OXBLOOD, cell=.8)
    k.door(0, y0, -B - .12, 1.56, 2.55, lambda k_, lw, h, s: plank_leaf(k_, lw, h - .02, s, DOOR.tinted(.9, .28, .18), .07, studs=4, metal=BRASS), yaw=np.pi)
    for i, (a, b) in enumerate(zip(X[:-1], X[1:])):
        fill_leaves(k, a + D / 2, b - D / 2, y0, B, 2.95, yt - .78, "diamond" if i in (1, 2, 3) else "turtle", col, GOLD.tinted(.8), door=i in (1, 2, 3))
    # Inside: beams, coffered ceiling, altar.
    yc = yt + .55
    for x in X[1:-1]: m.box((x - .16, yc - .50, -B), (x + .16, yc - .04, B), beam_, bevel=.02, skip="zZ", axis=2)
    for z in Z[1:-1]: m.box((-A, yc - .50, z - .16), (A, yc - .04, z + .16), beam_, bevel=.02, skip="xX", axis=0)
    coffers(k, -A, A, -B, B, yc, .98)
    for z, s in ((2.6, 1), (2.6, -1)):
        for i, (a, b) in enumerate(zip(X[:-1], X[1:])): painted(k, a + .25, b - .25, yc - .48, z + s * .161, .42, s, i)
    ya = y0 + 1.05
    with k.at(0, 0, .40):                             # room to pass behind
        sumeru(k, -4.6, 4.6, -4.55, -1.75, y0, 1.05, Look(PLASTER, (.40, .42, .44), 0, .05)); m.panel((-4.6, ya, -1.75), (9.2, 0, 0), (0, 0, -2.8), SLAB); k.solid((-4.6, y0, -4.55), (4.6, ya, -1.75))
        for x, s in ((0, 1.55), (-3.0, 1.2), (3.0, 1.2)): buddha(k, x, ya, -3.25, s)
        m.panel((-4.7, y0, -4.62), (9.4, 0, 0), (0, 4.2, 0), Look(PLASTER, (.40, .10, .06), 0, .02)); m.panel((4.7, y0, -4.68), (-9.4, 0, 0), (0, 4.2, 0), Look(PLASTER, (.40, .10, .06), 0, .02)); k.solid((-4.7, y0, -4.72), (4.7, y0 + 4.2, -4.58))
    goods.table(k, 0, y0, -.78, 3.4, .72, 1.02, OXBLOOD); goods.table(k, 0, y0, .0, 1.5, .8, .82, OXBLOOD)
    for x in (-1.35, 1.35):
        m.lathe((x, y0 + 1.02, -.78), [(.09, 0), (.10, .02), (.03, .06), (.025, .20), (.07, .24), (.015, .26), (.022, .27), (.022, .46), (0, .47)], BRASS, n=10); k.lamps.append(k.spot((x, y0 + 1.60, -.63)))
    m.lathe((0, y0 + 1.02, -.75), [(.12, 0), (.10, .05), (.20, .12), (.22, .22), (.18, .28), (.22, .31), (.17, .31), (.15, .25), (0, .24)], BRASS, n=14)
    for x in np.linspace(-.05, .05, 3): m.tube((x, y0 + 1.25, -.75), (x * 1.4, y0 + 1.58, -.75), .004, .003, cloth(.4, .08, .05), n=4, seg=1)
    for x in (-.45, .45): goods.bowls(k, x, y0 + .82, .0, .09, 1, goods.WHITE_GLAZE); goods.heap(k, x, y0 + .87, .0, .05, 5, .034, Look(PLASTER, (.75, .30, .05), .2))
    dyes = ((.45, .08, .05), (.55, .38, .10), (.10, .18, .26), (.45, .08, .05))
    for i, x in enumerate((-1.7, 1.7, -4.4, 4.4)):      # long banners by the altar
        yy = np.linspace(yc - .55, y0 + 2.0, 9); w_ = np.linspace(-.17, .17, 3)
        P = np.stack([np.stack([x + w_, np.full(3, q), np.full(3, -.95) + .03 * np.sin(q * 3 + i)], 1) for q in yy])
        for f in (0, 1): m.grid(P, cloth(*dyes[i]), P[..., :2], flip=bool(f))
        for q in yy[1:-1:2]: m.box((x - .18, q - .03, -.965), (x + .18, q + .03, -.935), cloth(.60, .45, .16), seg=1)
    for x in (-3.2, 3.2): inside_lantern(k, x, yc - .05, 1.0, .26, .62, drop=1.1)
    for x in (-1.1, 0, 1.1): m.lathe((x, y0, .75), [(.27, 0), (.29, .04), (.28, .10), (.18, .13), (0, .135)], cloth(.45, .28, .08), n=14, crease=60); k.mark("pray", x, y0, 1.0, np.pi)
    sign(k, 0, yt + .62, B + o + .20, 3.0, 1.0, "太平寶殿", INK, GOLD, tilt=.24)
    for x in (-2.25, 2.25): lantern(k, x, yt - .1, B + .75, .24, .56, "palace", drop=.45)
    k.room((-A, y0, -B + .3), (A, yc, B)); k.box((-A - .3, y0, -B - .3), (A + .3, yt - .5, -B + .3)); k.box((-A - .3, y0, -B), (-A + .3, yt - .5, B - .3)); k.box((A - .3, y0, -B), (A + .3, yt - .5, B - .3)); k.box((-10.9, 0, -7.4), (10.9, y0, 7.4))
    for s in (-1, 1): k.mark("post", s * 4.0, y0, B + 1.0, 0); k.mark("seat", s * 7.4, y0, 2.0, -s * np.pi / 2)
    k.mark("chest", 8.4, y0, -4.8, -np.pi / 2); k.mark("incense", 0, y0, -.45)


# --------------------------------------------------------------------- palace
def hall_throne(k):
    """Nine bays under two yellow eaves on three tiers of white stone. Column grid
    and tiers cut to the plan's 56 by 40 m (after the Hall of Supreme Harmony,
    whose terrace is 8.1 m and stairs lie at 28 degrees; here 4.5 m)."""
    m = k.m
    k.open = True
    k.far = True
    TA = [28.0, 25.4, 22.8]; TB = [17.4, 14.8, 12.2]; th = 1.5
    y0 = 4.5
    run = 20.0 - TB[2]
    WS = 5.3                                           # half width of the stair
    # Tiers: base, paving, balustrades broken at the stairs.
    for i in range(3):
        a, b, y = TA[i], TB[i], th * i
        sumeru(k, -a, a, -b, b, y, th - .12, MARBLE, drops=3.6, stair=WS + .25)
        for j, yaw in enumerate((0, np.pi / 2, np.pi, -np.pi / 2)):
            with k.at(0, 0, 0, yaw):
                h, z = (a, b) if j % 2 == 0 else (b, a)
                kerb(k, -h, h - .5, z + .03, y + th, .5, .13, MARBLE, 4.)
                if j % 2 == 0:
                    for s in (-1, 1):
                        p, q = sorted((s * (WS + .1), s * (h - .15))); stone_rail(k, (p, z - .16), (q, z - .16), y + th, MARBLE, step=2.7, ends=(1, 1), plain=True)
                else: stone_rail(k, (-h + .15, z - .16), (h - .15, z - .16), y + th, MARBLE, step=2.7, ends=(0, 0), plain=True)
        ia, ib = (TA[i + 1], TB[i + 1]) if i < 2 else (0, 0)
        if i < 2:
            for s in (-1, 1):
                m.panel((-a + .4, y + th - .006, (b - .4) if s > 0 else -ib + .2), (2 * a - .8, 0, 0), (0, 0, -(b - .4 - ib + .2)), PAVING, cell=1.4, uv0=(0, 0))
                m.panel((s * (ia - .2) if s > 0 else -a + .4, y + th - .006, ib - .2), (a - .4 - ia + .2, 0, 0), (0, 0, -2 * ib + .4), PAVING, cell=1.4, uv0=(0, 0))
        else: m.panel((-a + .4, y + th - .006, b - .4), (2 * a - .8, 0, 0), (0, 0, -2 * b + .8), PAVING, cell=1.4, uv0=(0, 0))
        k.solid((-a, y - (.1 if i == 0 else 0), -b), (a, y + th, b))
    # One long stair on each face; the middle a carved slab.
    n = 27; rise, tread = y0 / n, run / n
    for yaw in (0, np.pi):
        with k.at(0, 0, 0, yaw):
            for s in (-1, 1):
                for i in range(n):
                    yy = y0 - rise * i; z = TB[2] + tread * i
                    if i == 0: yy -= .010                  # butts under the lip of the edge stone
                    m.box((s * 1.45, yy - rise - .02, z - .03), (s * 5.0, yy, z + tread), MARBLE, bevel=.012, skip="yxX", ease=False, seg=3, axis=0)
            top, foot = np.array([0, y0, TB[2]]), np.array([0, 0, 20.0])
            d = foot - top; L = np.linalg.norm(d); t = d / L; nrm = np.array([0, -t[2], t[1]]); nrm = nrm if nrm[1] > 0 else -nrm
            nu, nv = 22, 72
            U, V = np.meshgrid(np.linspace(-1.3, 1.3, nu), np.linspace(0, 1, nv), indexing="ij")
            wv = V * L                                 # clouds and hills in low relief
            rel = .035 * np.sin(U * 6 + np.sin(wv * 2.2) * 1.8) * np.cos(wv * 3.1 + U * 2) + .02 * np.sin(U * 13 + wv * 5) * np.sin(wv * 9)
            edge = np.clip(np.minimum(1.3 - np.abs(U), np.minimum(wv, L - wv)) / .16, 0, 1)
            P = top + V[..., None] * d + U[..., None] * [1, 0, 0] + ((rel * edge) + .03 * (edge < .5))[..., None] * nrm
            m.grid(P, MARBLE.tinted(.9), np.stack([U, wv], -1), flip=True)
            for x in (-1.38, 1.38, -5.15, 5.15): m.beam(top + [x, .03, 0], foot + [x, .03, 0], .17 if abs(x) < 2 else .32, .22, MARBLE, bevel=.02, seg=8)
            for x in (-5.15, 5.15):
                m.plate([(0, 0), (run, 0), (0, y0 - .02)], .32, MARBLE, o=(x - .16 if x < 0 else x + .16, 0, TB[2]), x=(0, 0, 1)) if x < 0 else m.plate([(0, 0), (0, y0 - .02), (-run, 0)], .32, MARBLE, o=(x + .16, 0, TB[2]), x=(0, 0, -1))
                stone_rail(k, (x, TB[2] + .1), (x, 19.75), y0 + .10, MARBLE, step=2.1, drop=y0 - .12, plain=True)
            k.ramp(-5.3, 5.3, 20.0 + tread * .6, TB[2], 0, y0, under=-.1)
    # The hall.
    X = [-19.6, -16.1, -12.1, -7.9, -3.4, 3.4, 7.9, 12.1, 16.1, 19.6]
    ZI = [-6.6, -2.4, 2.4, 6.6]; ZO = 9.3
    H1, H2, D = 5.6, 10.0, .62
    col = RED_COL; beam_ = RED_BEAM.tinted(.8)
    Zo = [-ZO, *ZI, ZO]; Xi = X[1:-1]
    y1 = y0 + .16
    m.block((-21.0, y0, -10.7), (21.0, y1, 10.7), MARBLE, skip="y", cell=2.); k.solid((-21.0, y0 - .05, -10.7), (21.0, y1, 10.7))
    m.panel((-16.4, y1 + .004, 6.8), (32.8, 0, 0), (0, 0, -13.6), Look(COURT, (.42, .40, .37), .30), cell=1.4, uv0=(0, 0))
    k.ramp(-21, 21, 10.95, 10.7, y0, y1, under=y0 - .05); k.ramp(-21, 21, -10.95, -10.7, y0, y1, under=y0 - .05)
    yt = y1 + H1
    outer = [(x, s * ZO) for x in X for s in (-1, 1)] + [(s * X[-1], z) for z in ZI for s in (-1, 1)]
    for x, z in outer: column(k, x, y1, yt, z, D, col, base=.30, n=14)
    y2 = y1 + H2
    for x in Xi:
        for z in ZI:
            edge = abs(z) == ZI[-1] or abs(x) == Xi[-1]
            gold = abs(x) == 3.4 and abs(z) == 2.4
            column(k, x, y1, y2, z, D * 1.12, col if not gold else Look(PLASTER, (.78, .42, .09), .5), base=.30, n=14, wear=False)
    res = {}
    def lower(i, h, z):
        c = X if i % 2 == 0 else Zo
        beams(k, c, z, yt, .56, .32, beam_, i, nose=.45); beams(k, c, z, yt - .74, .34, .18, beam_, i + 1, nose=0)
        for a, b in zip(c[:-1], c[1:]): spandrel(k, a + .28, yt - .56, z, 1, .95, .42, GREEN, .10, GOLD); spandrel(k, b - .28, yt - .56, z, -1, .95, .42, GREEN, .10, GOLD)
        res["a"] = bracket_row(k, h, z, yt + .15, .10, 0, BLUE.tinted(.85), GREEN.tinted(.85), CREAM.tinted(.7), 2, xs=stations(c, 1.8), wall_look=RED_BEAM, beam=.15)
    four(k, X[-1], ZO, lower)
    rise, o = res["a"]
    st = Style(wood=beam_, fly=GREEN.tinted(.7), rafter=GREEN.tinted(.55), edge=VERMILION, fly_end=GREEN, rafter_end=BLUE, dia=.16, gap=2.9, ridge_h=.55, ridge_w=.34, pitch=.38, barrel=.104, length=2.1, pan=2.4, fine=False, board=RED_BEAM.tinted(.7), spread=.10, **YELLOW)
    depth = ZO + o + 1.55 - (ZI[-1] + .30)
    hip_roof(k, X[-1] + o, ZO + o, yt + .15 + rise, 1.55, (.56,), st, depth=depth, beasts=4)
    def upper(i, h, z):
        c = Xi if i % 2 == 0 else ZI
        beams(k, c, z, y2, .60, .36, beam_, i, nose=.45); beams(k, c, z, y2 - .80, .40, .20, beam_, i + 1, nose=0)
        m.panel((-h, y1 + H1 + 1.2, z + .02), (2 * h, 0, 0), (0, y2 - y1 - H1 - 2.2, 0), RED_BEAM)
        res["b"] = bracket_row(k, h, z, y2 + .15, .115, 0, BLUE.tinted(.85), GREEN.tinted(.85), CREAM.tinted(.7), 2, xs=stations(c, 2.0), wall_look=RED_BEAM, beam=.15)
    four(k, Xi[-1], ZI[-1], upper)
    rise, o = res["b"]
    st2 = replace(st, ridge_h=.95, ridge_w=.48)
    A, B = Xi[-1] + o, ZI[-1] + o
    r = hip_roof(k, A, B, y2 + .15 + rise, 1.75, (.55, .72, 1.0), st2, "hip", beasts=5)
    # Inner ring closed: leaves front, wall and doors behind, red walls at the ends.
    ins = Look(PLASTER, (.80, .62, .34), 0, .03)
    e, zi = Xi[-1], ZI[-1]
    top = yt - .2
    for s in (1, -1): wall(k, (s * e, s * zi), (s * e, -s * zi), y1, y2 - .6, .7, RED_WALL, ins, foot=(y1 + 1.1, .04, GREY_BRICK), cell=1.2)
    wall(k, (e, -zi), (-e, -zi), y1, y2 - .6, .7, RED_WALL, ins, holes=[(e - 1.5, e + 1.5, y1, y1 + 3.6)], foot=(y1 + 1.1, .04, GREY_BRICK), jamb=RED_BEAM, cell=1.2)
    k.door(0, y1, -zi - .15, 2.94, 3.55, lambda k_, lw, h, s: plank_leaf(k_, lw, h - .02, s, Look(TIMBER, (.75, .13, .06), .2), .10, studs=6, metal=BRASS), yaw=np.pi)
    k.box((-e - .3, y1, -zi - .3), (e + .3, y2 - .6, -zi + .3))
    for s in (-1, 1): k.box((s * e - .3, y1, -zi), (s * e + .3, y2 - .6, zi))
    for i, (a, b) in enumerate(zip(Xi[:-1], Xi[1:])):
        fill_leaves(k, a + .33, b - .33, y1, zi, 3.9, yt + .2, "diamond", RED_COL, GOLD, door=i in (1, 3, 5), n=6 if b - a > 5 else 4)
    k.solid((-e, yt, zi - .2), (e, y2, zi + .2))
    # Ceiling with a gilt well over the throne; painted beams.
    yc = y2 + .35
    coffers(k, -e, e, -zi, zi, yc, 1.2)
    for x in Xi[1:-1]: m.box((x - .22, yc - .7, -zi), (x + .22, yc - .05, zi), beam_, bevel=.02, skip="zZ", axis=2)
    for z in ZI[1:-1]:
        m.box((-e, yc - .75, z - .22), (e, yc - .05, z + .22), beam_, bevel=.02, skip="xX", axis=0)
        for s in (-1, 1):
            for i, (a, b) in enumerate(zip(Xi[:-1], Xi[1:])): painted(k, a + .36, b - .36, yc - .72, z + s * .221, .62, s, i)
    for i, (r_, yy, look) in enumerate(((2.2, 0, GOLD), (1.95, .30, GREEN), (1.65, .55, GOLD), (1.3, .8, BLUE), (.95, 1.0, GOLD))):
        m.lathe((0, yc - .06 - .10 + 0 * yy, 0), [(r_, 0), (r_ + .12, 0), (r_ + .12, .12)][:2] if False else [(r_ - .22, .02 * i), (r_, .02 * i)], look, n=8 if i % 2 == 0 else 24)
    with m.at(0, yc - .20, 0): m.ball((0, 0, 0), .22, BRASS, 12, 8)
    # Dais, screen and throne.
    zd = -1.6
    for i in range(3):
        g = i * .42
        m.box((-3.3 + g, y1 + .28 * i, -3.6), (3.3 - g, y1 + .28 * (i + 1), zd + 1.9 - g), Look(TIMBER, (.62, .10, .05), .3), bevel=.02, skip="y", axis=0); m.box((-3.32 + g, y1 + .28 * i + .20, zd + 1.88 - g), (3.32 - g, y1 + .28 * i + .24, zd + 1.915 - g), GOLD)
    k.solid((-3.3, y1, -3.6), (3.3, y1 + .84, zd + 1.0)); k.ramp(-2.4, 2.4, zd + 2.35, zd + 1.0, y1, y1 + .84, under=y1 - .05)
    yd = y1 + .84
    for i in range(5):
        x = (i - 2) * 1.0; h = 3.2 - .28 * abs(i - 2); z = -3.2 + .10 * abs(i - 2)
        m.box((x - .48, yd, z - .05), (x + .48, yd + h, z + .05), GOLD, bevel=.02); m.box((x - .38, yd + .5, z + .04), (x + .38, yd + h - .3, z + .06), Look(PLASTER, (.40, .07, .03), .2))
        t = np.linspace(0, 2 * np.pi, 17)[:-1]
        m.plate(np.stack([np.cos(t) * .28, np.sin(t) * .34], 1), .01, GOLD, o=(x, yd + h * .56, z + .072), back=False); m.lathe((x, yd + h, z), [(.10, 0), (.16, .08), (.08, .16), (.12, .24), (0, .34)], GOLD, n=10)
    k.solid((-2.5, yd, -3.3), (2.5, yd + 3, -3.05))
    m.box((-.75, yd + .06, -2.75), (.75, yd + .50, -1.95), GOLD, bevel=.03); m.box((-.68, yd + .50, -2.7), (.68, yd + .60, -1.98), cloth(.75, .48, .08), bevel=.04, ease=True)
    m.plate(np.array(spline([(-.8, 0), (.8, 0), (.86, .5), (.62, .72), (.55, .95), (.25, 1.0), (0, 1.22), (-.25, 1.0), (-.55, .95), (-.62, .72), (-.86, .5)], 3)), .08, GOLD, o=(0, yd + .5, -2.66))
    for s in (-1, 1): m.box((s * .75 - .05, yd + .5, -2.7), (s * .75 + .05, yd + .95, -2.0), GOLD, bevel=.03, ease=True)
    k.solid((-.8, yd, -2.8), (.8, yd + .6, -1.95)); k.mark("throne", 0, yd + .6, -2.3, 0); k.mark("seat", 0, yd, -1.7, 0)
    for s in (-1, 1):                                  # tall incense burners and candle stands
        m.lathe((s * 2.1, yd, -1.75), [(.20, 0), (.22, .05), (.08, .12), (.06, .7), (.10, .75), (.24, .86), (.26, 1.0), (.20, 1.1), (.10, 1.25), (.13, 1.30), (0, 1.42)], BRASS, n=14); k.lamps.append(k.spot((s * 2.1, yd + 1.7, -1.6)))
    sign(k, 0, y2 - 1.4, -2.4 + .30, 4.6, 1.3, "正大光明", INK, GOLD, tilt=.12)
    sign(k, 0, y2 + .15 + rise * .55, zi + o + .30, 1.5, 2.3, "天和殿", Look(PLASTER, (.03, .09, .28), .2), GOLD, tilt=.22, upright=True)
    for x in (-10.0, -5.6, 5.6, 10.0): inside_lantern(k, x, yc - .1, 0, .38, .9, drop=3.0)
    for x in (-3.4, 3.4, -12.1, 12.1): lantern(k, x, yt - .1, ZO + .85, .30, .72, "palace", drop=.7)
    k.room((-e, y1, -zi + .3), (e, yc, zi))
    k.box((-22.8, 0, -12.2), (22.8, y0, 12.2)); k.box((-28, 0, -17.4), (28, 1.5, 17.4)); k.box((-e, y1 + H1 + 1.2, -zi), (e, y2, zi))
    for s in (-1, 1):
        for x in (5.65, 14.0): k.mark("post", s * x, y1, 10.0, 0)
        k.mark("post", s * 4.8, y1, .6, -s * np.pi / 2)


def palace_side(k):
    """Side hall of the court: seven bays, one eave, yellow tiles, shut."""
    m = k.m
    y0, H, D, u = .95, 4.1, .40, .085
    X = [-10.6, -7.7, -4.7, -1.75, 1.75, 4.7, 7.7, 10.6]; Z = [-3.7, 3.7]
    A, B = X[-1], Z[-1]
    sumeru(k, -11.9, 11.9, -4.95, 4.95, 0, y0 - .13, MARBLE)
    def ker(i, h, z): kerb(k, -h, h - .42, z, y0, .42, .14, MARBLE, 1.8)
    four(k, 12, 5, ker)
    m.panel((-11.7, y0 - .006, 4.7), (23.4, 0, 0), (0, 0, -9.4), PAVING, cell=1.2, uv0=(0, 0)); k.solid((-12, -.1, -5), (12, y0, 5))
    steps(k, 0, 5, y0, 4.0, look=MARBLE)
    yt = y0 + H
    for x in X: column(k, x, y0, yt, B, D, RED_COL)
    for x in (-A, A): column(k, x, y0, yt, -B, D, RED_COL, n=10, solid=False)
    res = {}
    def fr(i, h, z):
        c = X if i % 2 == 0 else Z
        beams(k, c, z, yt, .40, .24, RED_BEAM.tinted(.7), i if i % 2 == 0 else None)
        res[0] = bracket_row(k, h, z, yt + .12, u, 0, BLUE.tinted(.8), GREEN.tinted(.8), CREAM.tinted(.65), 1, xs=stations(c, 1.2), wall_look=RED_BEAM.tinted(.8), beam=.12)
    four(k, A, B, fr)
    rise, o = res[0]
    st = Style(wood=RED_BEAM.tinted(.6), fly=GREEN.tinted(.65), rafter=GREEN.tinted(.5), edge=VERMILION.tinted(.8), fly_end=GREEN, rafter_end=BLUE, dia=.11, ridge_h=.50, ridge_w=.28, pitch=.29, barrel=.08, length=.75, pan=.85, round=8, spread=.10, board=RED_BEAM.tinted(.7), **YELLOW)
    r = hip_roof(k, A + o, B + o, yt + .12 + rise, 1.15, (.54, .80), st, "hipgable", A + o + 1.15 - 1.9, beasts=3)
    for s in (-1, 1): r.gable_end(s, RED_BEAM.tinted(.8), RED_BEAM); r.verge(s, tails=True)
    for a, b in (((A, B), (A, -B)), ((A, -B), (-A, -B)), ((-A, -B), (-A, B))): wall(k, a, b, y0, yt - .4, .5, RED_WALL, RED_WALL, foot=(y0 + .95, .03, GREY_BRICK), cell=.9)
    for i, (a, b) in enumerate(zip(X[:-1], X[1:])):
        a, b = a + D / 2, b - D / 2
        if i in (2, 3, 4): fill_leaves(k, a, b, y0, B, 2.75, yt - .4, "diamond", RED_COL, GOLD.tinted(.85), door=False)
        else:
            m.block((a, y0, B - .2), (b, y0 + .95, B + .16), GREY_BRICK, skip="yxX", cell=.6); m.box((a, y0 + .95, B - .22), (b, y0 + 1.04, B + .20), MARBLE, bevel=.012, skip="xX")
            with k.at(0, 1.04, 0):
                for j in range(4):
                    with k.at(a + (b - a) * j / 4 + .003, y0, B - .035): leaf(k, (b - a) / 4 - .006, 1.7, "diamond", RED_COL, skirt=0, thick=.07)
            rail(k, a, b, y0 + 2.75, B, .14, .16, RED_COL); transom(k, a, b, y0 + 2.89, yt - .4, B, RED_COL, 1, "diamond", 1.1)
            k.solid((a, y0, B - .2), (b, yt, B + .2))
    m.panel((A, yt - .42, -B), (-2 * A, 0, 0), (0, 0, 2 * B), BOARDS)
    k.solid((-A, y0 + 2.7, B - .3), (A, yt, B + .1)); k.box((-A, 0, -B), (A, yt - .3, B)); k.solid((-A + .2, y0, B - .9), (A - .2, yt, B - .3))
    sign(k, 0, yt + .42, B + o + .12, 1.8, .66, "永和", Look(PLASTER, (.03, .09, .28), .2), GOLD, tilt=.22)
    for x in (-1.75, 1.75): lantern(k, x, yt - .1, B + .62, .22, .52, "palace", drop=.4)
    k.lamp(0, y0 + 2.2, 1.5); k.mark("post", 3.2, y0, B + .7); k.mark("post", -3.2, y0, B + .7)


def gate_leaf(col, studs=7, metal=BRASS, thick=.13, boards=4):
    def draw(k_, lw, h, s):
        plank_leaf(k_, lw, h - .03, s, col, thick, studs=studs, ring=False, metal=metal, boards=boards)
        c = np.array([s * (lw - .30), 1.35, thick])
        with k_.m.at(m=np.array([[1, 0, 0, c[0]], [0, 0, -1, c[1]], [0, 1, 0, c[2]], [0, 0, 0, 1.]])): k_.m.lathe((0, 0, 0), [(.15, 0), (.15, .02), (.11, .05), (.08, .10), (0, .13)], metal, n=14)
    return draw


def palace_gate(k):
    """Red gate block with three arched ways through and a five-bay hall on top."""
    m = k.m
    W, B, h = 13.0, 5.4, 7.0
    ways = [(-7.6, 3.4, 4.0), (0, 4.6, 4.9), (7.6, 3.4, 4.0)]
    # White stone foot, red wall, both leaning a little.
    holes = [(x + W - w / 2, x + W + w / 2, -.05, hh, "arch") for x, w, hh in ways]
    arch = Look(PLASTER, (.92, .91, .88), 0, .04)
    wall(k, (-W + .15, 0), (W - .15, 0), -.05, h, 2 * B, RED_WALL, RED_WALL, holes=[(a - .15, b - .15, *q) for a, b, *q in holes], ends=(1, 1), jamb=Look(BRICK, (.75, .72, .68)), arch_look=arch, cell=1.1)
    def foot(yaw):
        with k.at(0, 0, 0, yaw):
            edges = [-W] + [v for x, w, _ in ways for v in (x - w / 2, x + w / 2)] + [W]
            for a, b in zip(edges[::2], edges[1::2]):
                sumeru(k, a - (0.05 if a > -W else 0), b + (.05 if b < W else 0), B - .7, B + .22, 0, 1.15, MARBLE, skip="z")
                k.solid((a, 0, B - .3), (b, 1.15, B + .22))
    foot(0); foot(np.pi)
    for a in [x + s * w / 2 for x, w, _ in ways for s in (-1, 1)]:       # square stones close the base beside each way
        s = 1 if any(abs(a - x - w / 2) < .01 for x, w, _ in ways) else -1
        for z in (-1, 1): m.box((a - s * .02, 0, z * (B - .75)), (a + s * .30, 1.17, z * (B + .245)), MARBLE, bevel=.015, skip="y", ease=False, seg=2)
    for s in (-1, 1):
        with k.at(0, 0, 0, s * np.pi / 2): sumeru(k, -B, B, W - .9, W + .02, 0, 1.15, MARBLE, skip="zxX")
    for i, (x, w, hh) in enumerate(ways):
        m.panel((x - w / 2 - .1, .012, B + .3), (w + .2, 0, 0), (0, 0, -2 * B - .6), Look(COURT, (.8, .79, .77)), cell=1.2, uv0=(0, 0))
        k.door(x, .01, 1.2, w - .02, hh - w / 2 + .9 if False else hh - .95, gate_leaf(Look(TIMBER, (.80, .12, .055), .16), 7 if w > 4 else 5))
        yy = hh - .95
        m.box((x - w / 2, yy, 1.0), (x + w / 2, yy + .30, 1.45), RED_BEAM, bevel=.02, skip="xX")
        t = np.linspace(0, np.pi, 17); r = w / 2; sp = hh - r
        pts = np.array([(np.cos(a) * r, max(np.sin(a) * r + sp, yy + .3)) for a in t if np.sin(a) * r + sp > yy + .28])
        pts = np.concatenate([pts, [(pts[-1, 0], yy + .28), (pts[0, 0], yy + .28)]])
        m.plate(pts, .08, RED_BEAM.tinted(.8), o=(x, 0, 1.26)); k.solid((x - w / 2, yy, 1.1), (x + w / 2, hh, 1.35))
        k.lamps.append(k.spot((x, hh - .8, -1.5)))
        lantern(k, x, hh - .02, 3.4, .24, .56, "palace", drop=.35)
    # Cornice, parapets under little yellow roofs.
    def cor(i, a, z):
        for j, (o, y, q) in enumerate(((.06, -.42, .12), (.14, -.30, .12), (.24, -.18, .18))): m.box((-a - o, h + y, z - .4), (a + o, h + y + q, z + o), MARBLE if j == 2 else arch, bevel=.012, skip="z", axis=0)
        m.block((-a, h, z - .42), (a, h + .75, z), RED_WALL, skip="y", cell=1.1)
        k.solid((-a, h - .3, z - .42), (a, h + .95, z))
        st_ = Style(fine=False, pitch=.32, barrel=.080, length=.5, pan=.6, ridge_h=.17, ridge_w=.16, spread=.1, age=.5, **YELLOW)
        f = Section(.12, [.30], [.6], h + .80)
        r = Roof("gable", a + .02, .42, f, st_, m, at=(0, z - .21), rise=0); r.tiles(); r.ridge(np.array([(x, float(f(.42)) - .03, z - .21) for x in np.linspace(-a, a, 12)]), .16, .17)
    four(k, W, B, cor)
    k.solid((-W, h - .2, -B), (W, h, B)); m.panel((-W + .4, h - .004, B - .4), (2 * W - .8, 0, 0), (0, 0, -2 * B + .8), PAVING, cell=1.5)
    k.box((-W, 0, -B), (-9.3, h, B)); k.box((-5.9, 0, -B), (-2.3, h, B)); k.box((2.3, 0, -B), (5.9, h, B)); k.box((9.3, 0, -B), (W, h, B)); k.box((-W, 4.95, -B), (W, h, B))
    # The hall above.
    k.far = True
    top_hall(k, [-9.2, -5.8, -2.1, 2.1, 5.8, 9.2], [-2.9, 2.9], h, .42, 3.2, .36, .08, (.55, .85), RED_COL, RED_BEAM.tinted(.75),
             dict(tile=YELLOW_TILE, end=YELLOW_END, ridge=YELLOW_RIDGE, spread=.10, board=RED_BEAM.tinted(.7)), "永安", kind="hip")
    k.mark("post", 3.3, 0, B + .9); k.mark("post", -3.3, 0, B + .9)


def top_hall(k, X, Z, y, plinth_h, H, D, u, raises, col, beam_, tiles, text, kind="hipgable", over=1.05, storey=None, paint=True, lat="diamond", trim=GOLD):
    """A shut timber hall on top of masonry, leaves all along its long sides."""
    m = k.m; A, B = X[-1], Z[-1]
    stone = MARBLE if "tile" in tiles and tiles["tile"] is YELLOW_TILE else SLAB
    m.block((-A - .9, y, -B - .9), (A + .9, y + plinth_h, B + .9), stone, skip="y", cell=1.2); k.solid((-A - .9, y, -B - .9), (A + .9, y + plinth_h, B + .9))
    y0 = y + plinth_h; yt = y0 + H
    for x in X:
        for z in (-B, B): column(k, x, y0, yt, z, D, col, base=.18, n=10, solid=False)
    for z in Z[1:-1]:
        for x in (-A, A): column(k, x, y0, yt, z, D, col, base=.18, n=10, solid=False)
    res = {}
    def fr(i, h, z):
        c = X if i % 2 == 0 else Z
        beams(k, c, z, yt, .34, .22, beam_, i if paint else None)
        res[0] = bracket_row(k, h, z, yt + .11, u, 0, BLUE.tinted(.8) if paint else beam_, GREEN.tinted(.8), CREAM.tinted(.65), 1, xs=stations(c, 1.25), wall_look=RED_BEAM.tinted(.7), beam=.11)
        for i_, (a, b) in enumerate(zip(c[:-1], c[1:])): fill_leaves(k, a + D / 2, b - D / 2, y0, z, 2.15, yt - .34, lat, col, trim.tinted(.85), n=4 if b - a < 4 else 6)
    four(k, A, B, fr)
    k.solids = k.solids[:-sum(len(q) - 1 for q in (X, Z, X, Z))]; k.solid((-A - .1, y0, -B - .1), (A + .1, yt + .9, B + .1)); k.box((-A, y, -B), (A, yt, B))
    rise, o = res[0]
    st = Style(wood=beam_, fly=GREEN.tinted(.6), rafter=beam_, edge=OXBLOOD, dia=.105, gap=2.6, ridge_h=.48, ridge_w=.28, pitch=.29, barrel=.08, length=.62, pan=.70, fine=False, **tiles)
    if paint: st = replace(st, fly_end=GREEN, rafter_end=BLUE)
    r = hip_roof(k, A + o, B + o, yt + .11 + rise, over, raises, st, kind, None if kind == "hip" else A + o + over - 1.75, beasts=3)
    if kind != "hip":
        for s in (-1, 1): r.gable_end(s, RED_BEAM.tinted(.5), OXBLOOD); r.verge(s, tails=False)
    if text: sign(k, 0, yt + .11 + rise * .5, B + o + .18, 2.0, .74, text, Look(PLASTER, (.03, .09, .28), .2), GOLD, tilt=.22)
    for x in (X[len(X) // 2 - 1], X[len(X) // 2]): lantern(k, x, yt - .05, B + .60, .20, .48, "palace", drop=.4)
    return r


# ---------------------------------------------------------------- open pavilion
def bell_pavilion(k):
    """Square open pavilion under a pointed roof, seat rails between its columns.
    Holds the temple's bell and drum (props), and stands by ponds."""
    m = k.m
    y0, H, D = .5, 3.35, .30
    a = 2.65
    col, bm = OXBLOOD.tinted(.95), DARK
    def kb(i, h, z): kerb(k, -h, h - .38, z, y0, .38, .15)
    m.block((-3.65, 0, -3.65), (3.65, y0 - .14, 3.65), GREY_BRICK, skip="yY", cell=.6); four(k, 3.7, 3.7, kb)
    m.panel((-3.4, y0 - .006, 3.4), (6.8, 0, 0), (0, 0, -6.8), PAVING, cell=.8, uv0=(0, 0)); k.solid((-3.7, -.1, -3.7), (3.7, y0, 3.7))
    for yaw in (0, np.pi):
        with k.at(0, 0, 0, yaw): steps(k, 0, 3.7, y0, 1.9)
    yt = y0 + H; c = [-a, -1.15, 1.15, a]
    for x in c:
        for z in c:
            if abs(x) == a and abs(z) == a: column(k, x, y0, yt, z, D, col, base=.22)
            elif abs(x) == a or abs(z) == a: column(k, x, y0, yt, z, D * .82, col, base=.20)
    res = {}
    def fr(i, h, z):
        beams(k, c, z, yt, .30, .20, bm, i, nose=.28)
        for p, q in zip(c[:-1], c[1:]): apron(k, p + .13, q - .13, yt - .30, z, col, .34, .04)
        res[0] = bracket_row(k, h, z, yt + .10, .075, 0, GREEN.tinted(.55), BLUE.tinted(.55), CREAM.tinted(.5), 1, xs=stations(c, 1.0), wall_look=RED_BEAM.tinted(.45), beam=.10)
        for p, q in ((c[0], c[1]), (c[2], c[3])) if i % 2 == 0 else zip(c[:-1], c[1:]):   # seat with a leaning rail outside
            m.box((p + .1, y0 + .40, z - .20), (q - .1, y0 + .46, z + .20), col, bevel=.012, skip="xX", axis=0)
            for x in (p + .3, (p + q) / 2, q - .3): post(k, x, y0, y0 + .40, z, .07, col)
            n = int((q - p - .2) / .13)
            for x in np.linspace(p + .17, q - .17, n):
                w = np.array([(x, y0 + .46, z + .17), (x, y0 + .62, z + .15), (x, y0 + .78, z + .24), (x, y0 + .92, z + .36)]); m.sweep(spline(w, 2), [(-.012, -.014), (.012, -.014), (.012, .014), (-.012, .014)], col, up=(1, 0, 0), uprights=False)
            m.tube((p + .05, y0 + .93, z + .37), (q - .05, y0 + .93, z + .37), .035, .035, col, n=8)
            k.solid((p + .1, y0, z - .2), (q - .1, y0 + .46, z + .2)); k.solid((p + .1, y0 + .46, z + .15), (q - .1, y0 + .95, z + .38))
            k.mark("seat", (p + q) / 2, y0, z - .05, np.pi)
    four(k, a, a, fr)
    rise, o = res[0]; yp = yt + .10 + rise
    st = Style(wood=bm, fly=GREENBLACK, rafter=bm, edge=OXBLOOD, dia=.09, ridge_h=.36, ridge_w=.22, length=.42, pan=.48, round=8)
    over = .92; b = a + o + over
    f = Section(over, [(b - over) / 3] * 3, (.60, .85, 1.25), yp + roof_drop(st))
    r = Roof("poly", b, b, f, st, m, n=4)
    r.tiles(); r.eave(); r.hips(beasts=2)
    m.lathe((0, float(f(b)) - .12, 0), [(.34, 0), (.36, .08), (.20, .14), (.16, .26), (.30, .34), (.36, .52), (.33, .72), (.18, .86), (.10, .92), (.13, .98), (.05, 1.10), (0, 1.22)], RIDGE, n=16, crease=45)
    y = f(np.array([0, b])) + .06
    def sol(i, h, z): k.hull(np.array([(-h, y[0] - .15, z), (h, y[0] - .15, z), (.05, y[1] - .15, .05), (-.05, y[1] - .15, .05)]), np.array([(-h, y[0], z), (h, y[0], z), (.05, y[1], .05), (-.05, y[1], .05)]))
    four(k, b, b, sol)
    # Seen from under: crossed beams, a well of battens, rafters running up.
    yb = yt + .12
    for s in (-1, 1):
        m.box((s * 1.15 - .11, yb - .02, -a), (s * 1.15 + .11, yb + .28, a), bm, bevel=.015, axis=2, skip="zZ"); m.box((-a, yb + .27, s * 1.15 - .10), (a, yb + .53, s * 1.15 + .10), bm, bevel=.015, axis=0, skip="xX")
    y2 = float(f(b - 1.15)) - .32
    four(k, 1.15, 1.15, lambda i, h, z: (m.box((-h - .25, y2 - .22, z - .08), (h + .25, y2, z + .08), bm, bevel=.012, axis=0), [post(k, x, yb + .5, y2 - .2, z, .13, bm) for x in (-h,)]))
    m.tube((0, y2 - .75, 0), (0, float(f(b)) - .2, 0), .13, .13, bm, n=12); m.lathe((0, y2 - .95, 0), [(0, 0), (.08, .02), (.15, .10), (.10, .17), (.13, .20)], GOLD.tinted(.6), n=10)
    for i in range(8):
        t = i * np.pi / 4 + np.pi / 8 * 0; q = 1.15 * (1.41 if i % 2 else 1); m.beam((np.sin(t) * q, y2 - .1, np.cos(t) * q), (np.sin(t) * .1, float(f(b - .1)) - .45, np.cos(t) * .1), .10, .13, bm, seg=2)
    for s in (0, 1, 2, 3):                             # boards and rafters between the beams and the point
        with k.at(0, 0, 0, s * np.pi / 2):
            d = np.linspace(over, b - .02, 9); u_ = np.linspace(-1, 1, 7)
            P = np.stack([np.stack([v * (b - d), f(d) - roof_drop(st) + st.dia * .4, b - d], 1) for v in u_]); m.grid(P, BOARDS.tinted(.55), np.stack([P[..., 0], np.broadcast_to(d, P.shape[:2])], -1), n=r._down(P))
            for x in np.arange(-a, a + .01, .235):
                d1 = b - abs(x) - .05
                dd = np.linspace(over, max(d1, over + .1), 3); yy = f(dd) - roof_drop(st) + st.dia * .1
                for i in range(2): m.tube((x, yy[i], b - dd[i]), (x, yy[i + 1], b - dd[i + 1]), .042, .042, bm, n=4, seg=1, caps=(0, 0), arc=(.45, 1.05))
    sign(k, 0, yt + .30, a + o + .12, 1.35, .48, "和風", INK, GOLD, tilt=.2)
    for s in (-1, 1): lantern(k, s * 1.15, yt - .02, a + .5, .17, .40, drop=.35)
    k.mark("bell", 0, y0, 0)
