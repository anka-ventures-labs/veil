"""The pagoda: eight-sided, brick below and timber above, seven storeys, 45 m.

Read off the Sakyamuni Pagoda of Fogong Temple, Yingxian, 1056 (67.31 m high,
30.27 m across the foot, double eave on the ground floor, balconies on
brackets between storeys, iron spire about a seventh of the height), drawn
slimmer because the site here is 16 m across, with seven storeys for its five.
"""
from dataclasses import replace

import numpy as np

import goods
from kit import paper
from looks import *
from mesh import Look, spline, unit
from palace import RED_COL, buddha, coffers, roof_drop, sumeru
from halls import inside_lantern
from houses import transom
from parts import *
from roof import Roof, Section, Style

TYPES = ["pagoda"]
T = np.tan(np.pi / 8)


def eight(k, draw):
    for i in range(8):
        with k.at(0, 0, 0, i * np.pi / 4): draw(i)


def octagon(a):
    t = np.arange(8) * np.pi / 4 + np.pi / 8
    return np.stack([np.sin(t), np.cos(t)], 1) * a / np.cos(np.pi / 8)


def hull8(k, a0, y0, a1, y1):
    p, q = octagon(a0), octagon(a1)
    k.hull(np.stack([p[:, 0], np.full(8, y0), p[:, 1]], 1), np.stack([q[:, 0], np.full(8, y1), q[:, 1]], 1))


def sets(k, a, y, u, xs, A, B, edge, steps_=1, corner=True, beam=.10, back=None, reach=1.):
    """Brackets on one side at apothem a, and the slanting one on its right corner."""
    h = a * T; m = k.m
    m.box((-h - .08, y - beam, a - .13), (h + .08, y, a + .13), A, axis=0, seg=2)
    rise = out = 0
    for x in xs: rise, out = bracket(k, x, y, a, u, A, B, 0, steps_, edge, reach=reach)
    if corner:
        with k.at(h, 0, a):
            r_, _ = bracket(k, 0, y, 0, u, A, B, np.pi / 8, steps_, edge, reach=reach / np.cos(np.pi / 8), corner=True)
            if not len(xs): rise, out = r_, 3 * u * reach * steps_
    if back: m.panel((-h, y, a - .01), (2 * h, 0, 0), (0, rise + .02, 0), back)
    o = (a + out) * T
    m.box((-o - .05, y + rise - .02, a + out - .05), (o + .05, y + rise + .11, a + out + .05), B, axis=0, seg=2)
    return rise + .11, out


def pagoda(k):
    m, rng = k.m, k.rng
    k.open = True
    col, bm = RED_COL.tinted(.85), OXBLOOD
    A1, B1, E1 = BLUE.tinted(.6), GREEN.tinted(.6), CREAM.tinted(.5)
    # Two steps of stone platform, eight-sided.
    y0 = 1.05; ap = 7.0
    def plat(i):
        h = ap * T
        m.block((-h - .2, 0, ap - .9), (h + .2, y0 - .15, ap - .06), GRANITE, skip="zyYxX", cell=.7)
        kerb(k, -h, h, ap, y0, .42, .16); m.box((-h - .02, 0, ap - .3), (h + .02, .16, ap + .10), SLAB, bevel=.02, skip="yz", axis=0, seg=4)
        P = np.array([[(-h * q, y0 - .006, ap * q) for q in np.linspace(.05, .97, 9)], [(h * q, y0 - .006, ap * q) for q in np.linspace(.05, .97, 9)]])
        c, s = np.cos(i * np.pi / 4), np.sin(i * np.pi / 4)
        uv = np.stack([c * P[..., 0] + s * P[..., 2], s * P[..., 0] - c * P[..., 2]], -1)
        m.grid(P, PAVING, uv, n=np.array([0, 1., 0]))
    eight(k, plat); hull8(k, ap, -.1, ap, y0)
    for yaw in (0, np.pi):
        with k.at(0, 0, 0, yaw): steps(k, 0, ap, y0, 2.6)
    # Ground floor: ring of columns, thick brick wall, room inside.
    ag, aw, t = 5.75, 4.65, 1.05
    H = 3.45; yt = y0 + H
    hg = ag * T
    st0 = Style(wood=bm, fly=GREENBLACK, rafter=bm, edge=OXBLOOD, dia=.105, pitch=.28, barrel=.077, length=.50, pan=.56, round=8, ridge_h=.34, ridge_w=.22, fly_end=GREEN.tinted(.8), rafter_end=BLUE.tinted(.8))
    res = {}
    def ground(i):
        for x in (-hg,): column(k, x, y0, yt, ag, .40, col, base=.24)
        for x in (-hg / 2.9, hg / 2.9):
            if i % 2: column(k, x, y0, yt, ag, .34, col, base=.22, solid=False)
        m.box((-hg - .1, yt - .36, ag - .11), (hg + .1, yt, ag + .11), bm, bevel=.018, axis=0); painted(k, -hg + .22, hg - .22, yt - .345, ag + .111, .33, 1, i)
        spandrel(k, -hg + .18, yt - .36, ag, 1, .75, .32, GREEN.tinted(.6), .08, GOLD.tinted(.6)); spandrel(k, hg - .18, yt - .36, ag, -1, .75, .32, GREEN.tinted(.6), .08, GOLD.tinted(.6))
        res[0] = sets(k, ag, yt + .10, .082, [-hg / 3, hg / 3], A1, B1, E1, 1, back=RED_BEAM.tinted(.5))
        m.box((-.10, yt - .30, aw - .1), (.10, yt - .06, ag), bm, skip="zZ")
        ho = aw * T
        door = i % 4 == 0
        z = aw - t / 2
        ins = Look(PLASTER, (.80, .70, .50), 0, .03)
        wall(k, (-ho, z), (ho, z), y0, 9.0, t, GREY_BRICK, ins, holes=[(ho - .95, ho + .95, y0, y0 + 2.95, "arch")] if door else [], foot=(y0 + 1.0, .04, DADO), arch_look=CUT_BRICK, cell=.8, solid=False)
        zz = aw - t
        if door:
            for a, b in ((-ho, -.95), (.95, ho)): k.prism([(a, aw), (b, aw), (b * .72 if b > .95 else b, zz), (a * .72 if a < -.95 else a, zz)], y0, 5.3)
            k.solid((-.95, y0 + 2.75, zz), (.95, 5.3, aw))
        else: k.prism([(-ho, aw), (ho, aw), (ho * .72, zz), (-ho * .72, zz)], y0, 5.3)
        if not door:                                   # window of cut brick bars, blind
            m.box((-.62, y0 + 1.25, aw - .02), (.62, y0 + 2.5, aw + .06), CUT_BRICK, bevel=.03, skip="z")
            m.panel((-.50, y0 + 1.37, aw + .062), (1.0, 0, 0), (0, 1.0, 0), Look(TILE, (.10, .10, .10)))
            bars(k, [(x, y0 + 1.37, x, y0 + 2.37) for x in np.linspace(-.5, .5, 9)], CUT_BRICK.tinted(.9), .05, .05, aw + .06)
    eight(k, ground)
    for yaw in (0, np.pi):
        with k.at(0, 0, 0, yaw):
            k.door(0, y0, aw - .55, 1.88, 2.05, lambda k_, lw, h, s: plank_leaf(k_, lw, h - .02, s, DOOR.tinted(.9, .28, .18), .07, studs=4, metal=IRON))
            m.box((-.95, y0 + 2.05, aw - .65), (.95, y0 + 2.25, aw - .42), bm, bevel=.015, skip="xX")
            th = np.linspace(0, np.pi, 15); m.plate(np.stack([np.cos(th) * .95, np.sin(th) * .92], 1), .06, DOOR.tinted(.7, .24, .16), o=(0, y0 + 2.03, aw - .50)); k.solid((-.95, y0 + 2.05, aw - .65), (.95, y0 + 2.95, aw - .45))
    rise, o = res[0]
    over = 1.0; dep = ag + o + over - aw - .02
    f = Section(over, [(dep - over)], [.52], yt + .10 + rise + roof_drop(st0))
    r = Roof("poly", ag + o + over, ag + o + over, f, st0, m, n=8, depth=dep); r.tiles(); r.eave(); r.hips(beasts=2)
    eight(k, lambda i: r.ridge(np.array([(x, float(f(dep)) - .03, aw + .08) for x in np.linspace(-aw * T - .08, aw * T + .08, 7)]), .2, .3))
    hull8(k, ag + o + over, float(f(0)) - .08, aw, float(f(dep)) + .05)
    sign(k, 0, yt + .45, ag + o + .2, 1.7, .62, "寶天" if False else "天寶", INK, GOLD, tilt=.22)
    for x in (-hg + .5, hg - .5): lantern(k, x, yt - .3, ag + .5, .19, .46, "palace", drop=.3)
    # Room: ceiling, figure on a lotus, offerings.
    ai = aw - t; yc = 5.2
    def ceil(i):
        P = np.array([[(-ai * T * q, yc, ai * q) for q in (.40, .7, 1.)], [(ai * T * q, yc, ai * q) for q in (.40, .7, 1.)]]); m.grid(P, BLUE.tinted(.6), P[..., [0, 2]], n=np.array([0, -1., 0]))
        for q in (.42, .71, .98): m.box((-ai * T * q, yc - .12, ai * q - .06), (ai * T * q, yc + .02, ai * q + .06), GREEN.tinted(.7), skip="xXY", seg=1)
        with k.at(0, 0, 0, np.pi / 8): m.box((-.07, yc - .16, ai * .42), (.07, yc, ai * 1.06), RED_BEAM.tinted(.7), skip="zZY", seg=2)
        for j in range(3): m.panel((-ai * T * .42 * (1 - .28 * j), yc + .28 * j, ai * .42 * (1 - .28 * j)), (2 * ai * T * .42 * (1 - .28 * j), 0, 0), (0, .29, -ai * .42 * .28), GOLD if j % 2 else GREEN)
    eight(k, ceil)
    m.panel((-1, yc + .84, -1), (2, 0, 0), (0, 0, 2), GOLD.tinted(.8))
    eight(k, lambda i: m.box((-.72 * 1.35, y0, 1.35 * 1.7 - .4), (.72 * 1.35, y0 + .75, 1.35 * 1.7 - .38), SLAB, skip="z", axis=0) if False else None)
    sumeru(k, -1.25, 1.25, -1.45, .75, y0, .85, Look(PLASTER, (.40, .42, .44), 0, .05)); m.panel((-1.25, y0 + .85, .75), (2.5, 0, 0), (0, 0, -2.2), SLAB); k.solid((-1.25, y0, -1.45), (1.25, y0 + .85, .75))
    buddha(k, 0, y0 + .85, -.40, 1.32)
    goods.table(k, 0, y0, 1.35, 1.5, .5, .82, OXBLOOD); m.lathe((0, y0 + .82, 1.35), [(.09, 0), (.07, .04), (.14, .09), (.15, .16), (.12, .22), (.15, .24), (0, .20)], BRASS, n=12)
    for x in (-.55, .55): m.lathe((x, y0 + .82, 1.35), [(.07, 0), (.02, .05), (.02, .2), (.05, .22), (.018, .24), (.018, .40), (0, .41)], BRASS, n=8); k.lamps.append(k.spot((x, y0 + 1.36, 1.45)))
    k.mark("pray", 0, y0, 2.15, np.pi); k.mark("post", 2.6, y0, 0, -np.pi / 2)
    k.room((-ai * .92, y0, -ai * .92), (ai * .92, yc, ai * .92))
    # Own eave of the first storey, then six more.
    k.far = True
    st = replace(st0, fine=False, plainest=True, pitch=.34, barrel=.094, length=.9, pan=1.1, dia=.125, gap=4.3, ridge_h=.30, fly_end=None, rafter_end=None)
    pitch = [4.95, 4.8, 4.65, 4.5, 4.35, 4.2]
    a = aw - .15; y = 7.0
    base = float(f(dep)) - .2
    eight(k, lambda i: (m.panel((-a * T, base, a), (2 * a * T, 0, 0), (0, y - base, 0), RED_BEAM.tinted(.55)), painted(k, -a * T, a * T, y - .36, a + .002, .34, 1, i)))
    for s in range(7):
        an = a - .27
        q = {}
        def eave(i):
            h = a * T
            q[0] = sets(k, a, y + .10, .078, [-h / 3, h / 3] if a > 3.4 else [0], A1, B1, None, 2 if s < 1 else 1, back=RED_BEAM.tinted(.5), reach=.95)
        eight(k, eave)
        rise, o = q[0]
        ov = .95 - .03 * s
        yp = y + .10 + rise
        E = a + o + ov
        if s < 6:
            dep = E - an - .02
            f = Section(ov, [dep - ov], [.62], yp + roof_drop(st))
            r = Roof("poly", E, E, f, st, m, n=8, depth=dep); r.tiles(); r.eave(); r.hips(beasts=1)
            yb = float(f(dep))
            eight(k, lambda i: r.ridge(np.array([(x, yb - .03, an + .07) for x in np.linspace(-an * T - .07, an * T + .07, 4)]), .18, .26))
            hull8(k, E, float(f(0)) - .06, an, yb + .05)
        else:
            f = Section(ov, [(E - ov) / 3] * 3, (.62, .85, 1.15), yp + roof_drop(st))
            r = Roof("poly", E, E, f, st, m, n=8); r.tiles(); r.eave(); r.hips(beasts=1)
            hull8(k, E, float(f(0)) - .06, .3, float(f(E)))
        for i in range(8):                             # wind bells at the corners
            c = octagon(E + .10)[i]; yy = float(f(0)) + r.up - .28
            m.lathe((c[0], yy - .30, c[1]), [(.085, 0), (.07, .05), (.055, .16), (0, .19)], BRASS.tinted(.6), n=6, crease=60); m.tube((c[0], yy - .12, c[1]), (c[0], yy + .14, c[1]), .008, .008, IRON, n=3, seg=1, caps=(0, 0))
        if s == 6: break
        # Balcony and wall of the next storey.
        a = an; h = a * T; p = pitch[s]; ys = yb + .10
        top = y + p
        yd = ys + .72
        ad = a + .92; hd = ad * T
        def deck(i):
            m.panel((-h, yb - .3, a), (2 * h, 0, 0), (0, yd - yb + .3, 0), RED_BEAM.tinted(.45))
            sets(k, a, ys + .16, .075, [0], A1, B1, None, 1, reach=1.35)
            for yy, look, n_ in ((yd, FLOORBOARD, 1.), (yd - .09, BOARDS.tinted(.6), -1.)):
                P = np.array([[(-h, yy, a - .05), (-hd, yy, ad)], [(h, yy, a - .05), (hd, yy, ad)]]); m.grid(P, look, P[..., [0, 2]], n=np.array([0, n_, 0]))
            m.box((-hd - .02, yd - .16, ad - .03), (hd + .02, yd + .02, ad + .03), bm, axis=0, seg=2)
            baluster_rail(k, -hd + .03, hd - .03, yd, ad - .08, .84, bm, "plain", .09, (1, 0), solid=False)
            m.tube((-h, yd, a), (-h, top, a), .15, .145, col, n=8, caps=(0, 0), seg=1)
            m.box((-h, top - .32, a - .10), (h, top, a + .10), bm, skip="xX", axis=0, seg=2); painted(k, -h + .12, h - .12, top - .31, a + .101, .29, 1, i + s)
            x0, x1 = -h + .15, h - .15
            if i % 2 == 0:                             # leaves
                c = 4; lw = (x1 - x0) / c; hh = top - .32 - yd - .10
                rail(k, x0, x1, yd, a - .03, .10, .10, col); rail(k, x0, x1, yd + .10 + hh * .80, a - .03, .08, .10, col)
                for j in range(c):
                    with k.at(x0 + lw * j + .003, yd + .10, a - .06): leaf(k, lw - .006, hh * .80, "diamond" if s < 2 else "plain", col, both=False)
                with k.at(x0, yd + .18 + hh * .80, a - .06): leaf(k, x1 - x0, hh * .20 - .08, "grid", col, skirt=0, both=False)
            else:                                      # plaster with a lattice window
                m.panel((x0, yd, a - .02), (x1 - x0, 0, 0), (0, top - .32 - yd, 0), RED_WALL.tinted(.9))
                w = min(1.1, (x1 - x0) * .55)
                with k.at(-w / 2, yd + .75, a - .03): leaf(k, w, 1.0, "diamond", col, skirt=0, both=False)
        eight(k, deck)
        hull8(k, ad, yd - .25, ad, yd); hull8(k, a, yb - .5, a, top + .7)
        for i in range(4): k.box((-a * .7, yb, -a * .7), (a * .7, top, a * .7)) if i == 0 else None
        if s in (0, 2, 4):
            with k.at(0, 0, 0, 0): lantern(k, 0, top - .1, a + .55, .17, .42, drop=.35)
        y = top
    # Spire: brick seat, bowl, seven iron wheels, canopy, crescent and pearl (Fogong).
    yy = float(f(E)) - .25
    iron = Look(METAL, (.34, .30, .27), -.1, .06)
    m.lathe((0, yy, 0), [(.85, 0), (.88, .25), (.70, .32), (.70, .55), (.92, .68), (.95, .85), (.60, .95)], CUT_BRICK, n=8, crease=20)
    m.lathe((0, yy + .92, 0), [(.62, 0), (.78, .15), (.80, .45), (.62, .80), (.25, 1.0), (.14, 1.05)], iron, n=16, crease=60)
    top = 45.0
    m.tube((0, yy + 1.8, 0), (0, top - .5, 0), .10, .05, iron, n=8, seg=4)
    y1 = yy + 2.15; n = 7
    for i in range(n):
        q = y1 + i * .44; R = .66 - .05 * i
        for rr in (R, R * .52): m.lathe((0, q, 0), [(rr - .05, 0), (rr, -.05), (rr + .03, 0), (rr, .05), (rr - .05, 0)], iron, n=16, crease=80)
        for j in range(4): m.beam((-R, q, 0) if j == 0 else (0, q, -R) if j == 1 else (-R * .7, q, -R * .7) if j == 2 else (-R * .7, q, R * .7), (R, q, 0) if j == 0 else (0, q, R) if j == 1 else (R * .7, q, R * .7) if j == 2 else (R * .7, q, -R * .7), .035, .035, iron, seg=1, caps=(0, 0))
    q = y1 + n * .44 + .05
    m.lathe((0, q, 0), [(.62, 0), (.66, .03), (.30, .22), (.10, .34), (.16, .44), (.10, .52), (.06, .7)], BRASS.tinted(.8), n=12, crease=50)
    m.lathe((0, q + .75, 0), [(.05, 0), (.20, .10), (.24, .25), (.17, .42), (.05, .52), (.12, .62), (.13, .72), (.07, .86), (0, 1.05)], BRASS, n=12, crease=60)
    for i in range(8):                                 # chains to the corners of the roof
        c = octagon(E * .82)[i]; e = np.array([c[0], float(f(E * .18)) + .30, c[1]]); b = np.array([0, q + .1, 0]) + unit(np.array([c[0], 0, c[1]])) * .6
        g = np.linspace(0, 1, 7)[:, None]; P = b + (e - b) * g - np.array([0, 1., 0]) * .55 * 4 * g * (1 - g) * .5
        m.sweep(P, [(.012, 0), (0, .012), (-.012, 0), (0, -.012)], iron, smooth=True, caps=(0, 0))
    hull8(k, .8, yy, .15, top - 1)
