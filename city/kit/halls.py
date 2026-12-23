"""Gabled buildings one walks into: yamen hall, library, mansion, teahouse,
barracks, warehouse; and the gatehouse and the poor house.

The frame inside is the northern stacked-beam kind (tai liang shi): columns,
beams of shrinking length one on another with short posts between, purlins on
their ends (Liang Sicheng; Ma Bingjian). Beam depth to width 10 to 8 there, a
little slimmer here so the roof reads. Main beam as thick as 1.1 to 1.2 columns.
"""
import numpy as np

import goods
from houses import bay, gable_roof, gable_solid, style_of, transom
from kit import paper
from looks import *
from mesh import CLOTH, Look, spline, unit
from parts import *
from roof import Roof, Section, Style

TYPES = ["hall_yamen", "library", "mansion", "shop_c", "barracks", "warehouse", "house_gate", "house_poor"]


# ------------------------------------------------------------- frames inside
def axes(r, rp):
    """Purlin centres on the front half, eave first: (z from the ridge line, y)."""
    return [(r.B - d, float(r.f(d)) - r.purlin_drop(i) - rp) for i, d in enumerate(r.f.knots)]


def truss(k, r, x, look, D, rp, inner=0, paint=False):
    """One frame across the building at x. inner: purlin that stands on its own column."""
    m = k.m; P = axes(r, rp); n = len(P) - 1; cz = r.cz
    under = None
    for j in range(n):
        z, y = P[j]
        h = D * (1.12 if j >= inner else .82) * (1 - .09 * max(0, j - inner)); w = h * .72
        top = y - rp * .55
        if j < inner:                                  # short tie from eave column to inner column
            zi = P[inner][0]
            for s in (-1, 1): m.box((x - w / 2, top - h, cz + s * (z + .30)), (x + w / 2, top, cz + s * (zi - .1)), look, bevel=.015, axis=2)
            continue
        m.box((x - w / 2, top - h, cz - z - .32), (x + w / 2, top, cz + z + .32), look, bevel=.022, axis=2, ease=True, seg=max(2, int(z)))
        if paint:
            for s in (-1, 1):
                with k.at(x, 0, cz, s * np.pi / 2): painted(k, -z + .1, z - .1, top - h + .02, w / 2 + .001, h - .04, 1, j)
        if under is not None:
            for s in (-1, 1):
                m.box((x - .085, under - .01, cz + s * z - .085), (x + .085, top - h + .01, cz + s * z + .085), look, bevel=.012, skip="yY", axis=1)
                m.box((x - .10, under - .01, cz + s * z - .30), (x + .10, under + .11, cz + s * z + .30), look, bevel=.035, skip="y", axis=2)
        under = top
    y = P[n][1]
    m.box((x - .08, under - .01, cz - .08), (x + .08, y - rp * .8, cz + .08), look, bevel=.012, skip="yY", axis=1)
    m.box((x - .10, under - .01, cz - .26), (x + .10, under + .12, cz + .26), look, bevel=.035, skip="y", axis=2)
    for s in (-1, 1): m.beam((x, under + .10, cz + s * .62), (x, y - rp * .3, cz + s * .09), .09, .12, look, bevel=.01, seg=1)
    return P


def purlin_set(k, r, half, rp, look, first=1):
    """Purlins with a board and a tie under each, and the rafters over them."""
    P = r.purlins(rp, look, which=range(first, len(r.f.knots)), half=half)
    for z, y in P:
        k.m.box((-half, y - rp - .15, r.cz + z - .02), (half, y - rp * .8, r.cz + z + .02), look, skip="xXY", seg=4)
        k.m.box((-half, y - rp - .30, r.cz + z - .045), (half, y - rp - .14, r.cz + z + .045), look, bevel=.01, skip="xX", ease=False, seg=5)
    r.inner(half)


def floor_boards(k, rects, y, thick=.06, joists=None, look=FLOORBOARD, under=BOARDS):
    """Upper floor in rectangles (x0, x1, z0, z1), so a stair can come through."""
    for x0, x1, z0, z1 in rects:
        k.m.panel((x0, y, z1), (x1 - x0, 0, 0), (0, 0, -(z1 - z0)), look, uv0=(x0, z0), cell=.9)
        k.m.panel((x0, y - thick, z0), (x1 - x0, 0, 0), (0, 0, z1 - z0), under, uv0=(x0, z0), cell=1.2)
        k.solid((x0, y - .25, z0), (x1, y, z1))


def stair(k, x0, x1, z, y0, y1, w, look=DARK, rail_side=1):
    """Timber stair along x, from x0 up to x1, w wide about z. Rail on one side."""
    m = k.m
    n = int(round((y1 - y0) / .185)); L = x1 - x0; s = 1 if L > 0 else -1
    run, rise = L / n, (y1 - y0) / n
    for i in range(n):
        x, y = x0 + run * i, y0 + rise * (i + 1)
        m.box((x - s * .03, y - .042, z - w / 2 + .03), (x + run, y, z + w / 2 - .03), look, bevel=.007, skip="", ease=False, seg=1, axis=2, tint=np.full(3, 1.35))
        m.panel((x + s * .02 if s < 0 else x + .02, y - rise, z + w / 2 * (1 if s > 0 else -1)) if False else (x + s * .012, y - rise, z - s * w / 2 * -1 * -1), (0, 0, s * w), (0, rise - .03, 0), look, cell=2.)
    a, b = np.array([x0 - s * .05, y0 + .02, 0]), np.array([x1, y1 - .06, 0])
    for q in (-1, 1): m.beam(a + [0, 0, z + q * (w / 2 - .02)], b + [0, 0, z + q * (w / 2 - .02)], .05, .30, look, bevel=.008, seg=4)
    q = z + rail_side * (w / 2 - .02); h = .88
    m.beam((x0 + s * .05, y0 + h, q), (x1, y1 + h, q), .06, .07, look, bevel=.015, seg=4)
    for i in range(0, n + 1, 2):
        x, y = x0 + run * (i + .3), y0 + rise * (i + .3)
        if abs(x - x0) > abs(L): break
        big = i == 0
        post(k, x, y, y + h - (0 if not big else -.10), q, .09 if big else .035, look)
    k.stairs.append(dict(at=k.spot((x0 - s * .55, y0, z)), to=k.spot((x1 + s * .45, y1, z))))
    # Smooth to walk on, treads' noses on the line.
    lo, hi = min(x0, x1), max(x0, x1)
    A = np.array([(x0 - run, z - w / 2), (x0 - run, z + w / 2), (x1, z + w / 2), (x1, z - w / 2)])
    Y = np.array([y0, y0, y1, y1])
    k.hull(np.stack([A[:, 0], np.maximum(Y - .30, y0 - .05), A[:, 1]], 1), np.stack([A[:, 0], Y + 1e-3, A[:, 1]], 1))
    d = .03
    B = np.array([(x0, q - d), (x0, q + d), (x1, q + d), (x1, q - d)])
    k.hull(np.stack([B[:, 0], Y, B[:, 1]], 1), np.stack([B[:, 0], Y + h, B[:, 1]], 1))


def inside_lantern(k, x, y, z, r=.20, h=.46, kind="palace", drop=.5):
    """A hanging lamp in a room: its light goes in the list of lamps."""
    n = len(k.lanterns); lantern(k, x, y, z, r, h, kind, drop)
    k.lamps.append(k.lanterns.pop())


def gable_pair(k, r, w, zp, t, brick, foot=1.0, y0=0., tails=True, inner=OLD_LIME):
    """Gable walls of a roof that is alike front and back, a corbelled head at each end."""
    def top(z): return r.f(r.B - np.abs(z - r.cz)) - .07
    ye = float(r.f(.12)) - .10
    for s in (1, -1):
        x = s * (w / 2 - t / 2)
        a, b, T = ((x, zp), (x, -zp), lambda q: top(zp - q)) if s > 0 else ((x, -zp), (x, zp), lambda q: top(-zp + q))
        wall(k, a, b, y0, T, t, brick, inner, ends=(1, 1), foot=(y0 + foot, .02, DADO), cell=.7)
        for f in (0, np.pi):
            with k.at(0, 0, 0, f):
                q = x if f == 0 else -x
                corbels(k, q - t / 2, q + t / 2, zp, ye - .66, ye + .02, r.B - zp - .07, CUT_BRICK, 9)
                k.m.block((q - t / 2 - .015, ye - .74, zp - .3), (q + t / 2 + .015, ye - .67, zp + .02), CUT_BRICK, skip="z")
        raking(k, r, s * w / 2, s)
        r.verge(s, tails)


def big(k, w, d, xs, fills, y0=.6, H=3.4, D=.30, out=1.05, raises=(.5, .66, .84), H2=None, fills2=None, porch=True, wood=DARK, cols=None, leaves=None, lat="step", lat2="lantern",
        head=2.35, t=.5, brick=GREY_BRICK, inner=LIME.tinted(.92, .95, 1.), paint=False, u=None, text=None, sign_w=2.0, ink=GOLD, floor=PAVING, back_door=None, back_holes=(), stair_at=None, rail_kind="step", rail_look=None,
        style=None, tails=True, arch=.30, lights=(), lamps_=3, stylemore=None, rows=1, art=False, rear=True, fine=True):
    """A hall between two brick gables. Returns what the furnishing needs."""
    m, rng = k.m, k.rng
    k.open = True
    two = H2 is not None
    cols = cols or wood
    zf = d / 2 - .85; e = w / 2 - t; n = len(raises); step = zf / n; rp = .10 + D * .08
    y1 = y0 + H + .34 if two else y0
    htop = H2 if two else H
    br = 0.
    if u: br = .12 + 2 * u * 2 + 1.2 * u + .13       # beam, two layers of a one-jump set, eave beam
    st = style or style_of("shop" if not paint else "house", wood=wood, rafter=wood, fly=GREENBLACK if wood is BLACK else wood, dia=.085 + .02 * (D > .33), **{**dict(length=.52, pan=.60, rear=2.1, pitch=.265, barrel=.071, round=8, ridge_h=.46 if w > 17 else .38, ridge_w=.24), **(stylemore or {})})
    eave_y = y1 + htop + br + .13 + rp
    r = gable_roof(k, w, zf, out, -(zf + out), eave_y, st, raises=raises, rp=rp)
    r.clear = e
    r.tiles(); r.eave(); r.main_ridge(w / 2 - .03, ends="small")
    gable_solid(k, r, n=3)
    gable_pair(k, r, w, zf + .36, t, brick, tails=tails, inner=inner)
    plinth(k, -w / 2 - .05, w / 2 + .05, -d / 2 + .05, d / 2, y0, kerbs="Zz", floor=floor)
    zd = zf - step if porch else zf
    inn = 1 if porch else 0
    m.panel((-e, y0 + .002, zd - .03), (2 * e, 0, 0), (0, 0, -(zd + zf - .18)), floor, cell=.6)      # its own light, not the porch's
    P = axes(r, rp)
    # Eave columns, architraves and purlins, front and back.
    ytop = y1 + htop
    for s, yaw in ((1, 0), (-1, np.pi)):
        with k.at(0, 0, 0, yaw):
            for q in (-1, 1): post(k, q * (e + .02), y0, ytop, zf, .12, cols, D * .9)
            m.box((-e, ytop - arch, zf - .075), (e, ytop, zf + .075), wood, bevel=.014, skip="xX", ease=False, axis=0)
            if u:
                rise, o = one_side_brackets(k, e, zf, ytop + .12, u, xs, wood, paint, back=s < 0)
                m.box((-e, ytop, zf - .13), (e, ytop + .12, zf + .13), wood, bevel=.012, skip="xX", ease=False, axis=0)
            m.box((-e, eave_y - rp - .13, zf - .028), (e, eave_y - rp, zf + .028), wood, skip="xXyY", seg=5)
            m.tube((-e, eave_y, zf), (e, eave_y, zf), rp, rp, wood, n=12, caps=(0, 0))
            if paint and s > 0:
                ed = [-e, *xs, e]
                for i, (a, b) in enumerate(zip(ed[:-1], ed[1:])): painted(k, a + D * .5, b - D * .5, ytop - arch + .01, zf + .076, arch - .02, 1, i)
            for x in xs:                               # beam noses
                m.box((x - D * .40, eave_y - rp - .26, zf - .35), (x + D * .40, eave_y - .02, zf + D * .95), wood, bevel=.022, ease=True, axis=2)
    for x in xs:
        column(k, x, y0, ytop + .02, zf, D, cols, base=.24)
        column(k, x, y0, ytop + .02, -zf, D, cols, base=0, solid=False, n=8)
    # Frames.
    for x in xs: truss(k, r, x, wood, D, rp, inn, paint)
    purlin_set(k, r, e, rp, wood)
    zi = P[1][0]
    if inn:
        for x in xs:
            yy = P[1][1] - rp * .55 - D * 1.1
            for z in (zi, -zi): column(k, x, y0, yy, z, D * 1.04, cols, base=.20 if z < 0 or not leaves else .20)
        for z in (zi, -zi):                            # tie beam along the inner columns
            yy = P[1][1] - rp - .62
            m.box((-e, yy, z - .06), (e, yy + .22, z + .06), wood, bevel=.012, skip="xX", ease=False)
            m.panel((-e, yy + .22, z + .001), (2 * e, 0, 0), (0, .12, 0), BOARDS.tinted(.6)); m.panel((e, yy + .22, z - .001), (-2 * e, 0, 0), (0, .12, 0), BOARDS.tinted(.6))
    # Back wall, up to the architrave.
    L = 2 * e
    holes = []
    yh = y0 + H
    for x, a, b, hh in back_holes: holes.append((e - x - a / 2, e - x + a / 2, b, b + hh))
    if back_door is not None: holes.append((e - back_door - .6, e - back_door + .6, y0, y0 + 2.15))
    wall(k, (e, -zf - .05), (-e, -zf - .05), 0, ytop - arch + .02, .40, brick, inner, holes=holes, foot=(1.0, .02, DADO), jamb=wood if back_door is None else brick)
    for x, a, b, hh in back_holes:
        with k.at(x, b, -zf - .10, np.pi):
            with k.at(-a / 2, 0, 0): leaf(k, a, hh, "grid", wood, skirt=0, both=True)
        k.solid((x - a / 2, b, -zf - .12), (x + a / 2, b + hh, -zf - .02))
    if back_door is not None:
        for q in (-.56, .56): post(k, back_door + q, y0, y0 + 2.15, -zf - .05, .08, wood, .30)
        m.box((back_door - .6, y0 + 2.05, -zf - .20), (back_door + .6, y0 + 2.15, -zf + .10), wood, bevel=.01, skip="xX")
        def draw(k_, lw, h, s):
            with k.at(0, .02, -.0275): plank_leaf(k_, lw, h - .03, s, DOOR)
        k.door(back_door, y0, -zf - .10, 1.04, 2.05, draw, yaw=np.pi, pair=False)
        with k.at(back_door, 0, 0, np.pi): steps(k, 0, d / 2 - .05, y0, 1.5, sides=False)
    # Front.
    ed = [-e + .06] + [c for x in xs for c in (x - D / 2 + .01, x + D / 2 - .01)] + [e - .06]
    top1 = y0 + H - (.28 if two else 0)
    if not two: top1 = (P[1][1] - rp - .62) if inn else ytop - arch
    for i, f in enumerate(fills):
        a, b = ed[2 * i], ed[2 * i + 1]
        bay(k, a, b, y0, zd, head, top1, f, wood, rows=rows, lat=lat, art=art, door_look=leaves, inner=None)
        if not inn: k.solid((a, y0 + head, zd - .06), (b, ytop, zd + .06))
        else: spandrel(k, a, ytop - arch, zf, 1, .62, .28, wood, .05, GOLD.tinted(.7) if paint else None); spandrel(k, b, ytop - arch, zf, -1, .62, .28, wood, .05, GOLD.tinted(.7) if paint else None)
    if inn: k.solid((-e, y0 + head + .05, zd - .06), (e, y1 - .3 if two else ytop, zd + .06))
    if text: sign(k, 0, (y1 - .62 if two else ytop - arch - .32), zf + .18, sign_w, sign_w * .31, text, INK, ink, tilt=.2)
    for x in lights: lantern(k, x, (y1 - .28 if two else ytop - .02), zf + (.42 if two else .5), .21, .48, kind="palace" if paint else "red")
    yr = P[-1][1]
    if two:
        zr = -zf + .15
        hole = None
        rects = [(-e, e, zr, zf + .30)]
        if stair_at:
            xa, xb, zs, ws = stair_at                  # foot and head of the stair
            lo, hi = min(xa, xb), max(xa, xb)
            s = 1 if xb > xa else -1
            cut = xa + s * 1.0
            h0, h1 = min(cut, xb), max(cut, xb)
            z1 = zs + ws / 2 + .02
            rects = [(-e, e, z1, zf + .30), (-e, h0, zr, z1), (h1, e, zr, z1)]
            stair(k, xa, xb, zs, y0, y1, ws, wood, 1)
            hole = (h0, h1, z1)
            baluster_rail(k, h0, h1, y1, z1 + .04, .88, rail_look or wood, "bars", .08)
            with k.at(cut, 0, 0, np.pi / 2): baluster_rail(k, -z1, -zr, y1, 0 - s * .02, .88, rail_look or wood, "bars", .07, (0, 0))
        floor_boards(k, rects, y1)
        for x in xs:                                   # floor beams, missing where the stair passes
            back = -zi if hole and hole[0] - .3 < x < hole[1] + .3 else -zf
            m.box((x - .11, y0 + H - .08, back), (x + .11, y1 - .13, zf + .3), wood, bevel=.014, skip="z", axis=2)
        for z in np.arange(-zf + .4, zf, .52):
            spans = [(-e, e)] if not hole or z > hole[2] else [(-e, hole[0]), (hole[1], e)]
            for a, b in spans:
                if b - a > .2: m.box((a, y1 - .16, z - .04), (b, y1 - .06, z + .04), wood, skip="xXY", seg=max(2, int((b - a) / 2)))
        for z in (zf, zi, -zi): m.box((-e, y0 + H - .24, z - .07), (e, y0 + H + .02, z + .07), wood, bevel=.012, skip="xX", ease=False)
        lip = zf + .30
        m.box((-e, y1 - .20, lip - .05), (e, y1 + .01, lip + .03), wood, bevel=.012, skip="xX", axis=0)
        g = [-e, *xs, e]
        for i, (a, b) in enumerate(zip(g[:-1], g[1:])):
            baluster_rail(k, a, b, y1, lip - .09, .92, rail_look or wood, rail_kind, .08, (1, b == g[-1]), solid=False)
            apron(k, ed[2 * i], ed[2 * i + 1], ytop - arch, zf, wood, .26)
        k.solid((-e, y1, lip - .14), (e, y1 + .92, lip - .04))
        for i, f in enumerate(fills2 or fills): bay(k, ed[2 * i], ed[2 * i + 1], y1, zd, 2.14, P[1][1] - rp - .62, f, wood, rows=1, lat=lat2, art=False, door_look=leaves)
        k.solid((-e, y1 + 2.2, zd - .06), (e, ytop + .3, zd + .06))
        k.room((-e, y1, -zf + .15), (e, ytop, zd))
    k.room((-e, y0, -zf + .15), (e, y0 + H, zd))
    steps(k, 0, d / 2, y0, min(3.6, w * .22))
    for x in (np.linspace(-e, e, lamps_ + 2)[1:-1] if lamps_ else ()): inside_lantern(k, x, y0 + H - (.1 if two else .3), zi * .35, drop=.35)
    if two: inside_lantern(k, 0, P[1][1] - .7, 0, drop=.3)
    k.mark("door", 0, y0, zf + .5)
    k.box((-w / 2, 0, -zf - .25), (-e, ytop, zf)); k.box((e, 0, -zf - .25), (w / 2, ytop, zf)); k.box((-w / 2, 0, -zf - .25), (w / 2, ytop - arch, -zf + .15))
    return dict(r=r, y1=y1, zd=zd, zi=zi, zf=zf, e=e, ytop=ytop, P=P, ed=ed)


def one_side_brackets(k, e, z, y, u, xs, wood, paint, back=False):
    """One-jump sets over columns and two or three between, along the front. Returns rise and reach."""
    A, B = (GREEN.tinted(.8), BLUE.tinted(.8)) if paint else (wood, wood)
    edge = CREAM.tinted(.65) if paint else None
    g = [-e, *xs, e]; rise = o = 0
    was, k.far = k.far, back or k.far
    for a, b in zip(g[:-1], g[1:]):
        n = 2 if b - a < 3.6 else 3
        for i in range(n + 1):
            x = a + (b - a) * i / (n + 1)
            if x < -e + .1: continue
            rise, o = bracket(k, x, y, z, u, A if i % 2 else B, B if i % 2 else A, 0, 1, edge, reach=1.)
    k.m.panel((-e, y, z - .005), (2 * e, 0, 0), (0, rise + .02, 0), RED_BEAM.tinted(.6) if paint else BOARDS.tinted(.6))
    k.m.panel((e, y, z - .012), (-2 * e, 0, 0), (0, rise + .02, 0), BOARDS.tinted(.6))
    k.m.box((-e, y + rise - .02, z + o - .05), (e, y + rise + .12, z + o + .05), A, bevel=.01, skip="xX", ease=False, axis=0)
    k.far = was
    return rise, o


# ------------------------------------------------------------------ the halls
def hall_yamen(k):
    """Great hall of a yamen (Pingyao yamen, photo): five bays, porch, painted beams, a judge's dais."""
    m = k.m
    red = VERMILION.tinted(.62, .75, .8)
    xs = [-6.1, -2.2, 2.2, 6.1]
    q = big(k, 20, 12, xs, ("window", "leaves", "leaves", "leaves", "window"), y0=.75, H=4.35, D=.40, out=1.30, raises=(.5, .68, .9), wood=OXBLOOD, cols=red, leaves=red, lat="turtle", head=2.9, paint=True, u=.085, arch=.36,
            text="正大光明", sign_w=2.7, lights=(-2.2, 2.2), back_door=7.8, back_holes=[(-7.6, .8, 2.9, .7), (0 - 4.0, .8, 2.9, .7), (4.0, .8, 2.9, .7)], lamps_=2)
    y0, zi = .75, q["zi"]
    # Dais with a screen of sea and sun behind the desk (photo: every county yamen).
    m.box((-1.95, y0, -zi + .15), (1.95, y0 + .30, -zi + 2.3), OXBLOOD, bevel=.02, skip="y", seg=5); k.solid((-1.95, y0, -zi + .15), (1.95, y0 + .30, -zi + 2.3))
    m.box((-.9, y0, -zi + 2.3), (.9, y0 + .15, -zi + 2.62), OXBLOOD, bevel=.015, skip="yz"); k.ramp(-.9, .9, -zi + 2.75, -zi + 2.3, y0, y0 + .30, under=y0 - .05)
    a, b, zs = 1.98, 2.9, -zi + .02
    y = y0 + .30
    for x in (-a, -.68, .68, a): post(k, x, y0, y + b, zs, .10, OXBLOOD, .12)
    for yy in (y, y + b - .1): rail(k, -a, a, yy, zs, .11, .12, OXBLOOD)
    m.panel((-a, y, zs + .02), (2 * a, 0, 0), (0, b, 0), Look(PLASTER, (.42, .58, .60), 0, .02)); m.panel((a, y, zs - .02), (-2 * a, 0, 0), (0, b, 0), OXBLOOD)
    k.solid((-a, y0, zs - .06), (a, y + b, zs + .06))
    t = np.linspace(0, 2 * np.pi, 29)[:-1]
    m.plate(np.stack([np.cos(t), np.sin(t)], 1) * .36, .004, VERMILION, o=(0, y + 2.1, zs + .028), back=False)
    m.plate(np.stack([np.cos(t), np.sin(t)], 1) * .40, .002, GOLD, o=(0, y + 2.1, zs + .025), back=False)
    for row in range(6):                               # waves in scales, dark to pale
        yy = y + 1.15 - row * .17
        for i in range(12):
            x = -a + .1 + (i + (.5 if row % 2 else 0)) * .335
            if x > a - .12: continue
            th = np.linspace(0, np.pi, 9)
            for j, (rr, c) in enumerate(((.20, (.75, .78, .70)), (.18, (.07, .20, .30)), (.12, (.70, .74, .68)), (.10, (.10, .30, .34)), (.045, (.75, .78, .70)))):
                pts = np.stack([np.cos(th) * rr, np.sin(th) * rr], 1)
                pts[:, 0] = np.clip(pts[:, 0], -a + .02 - x, a - .02 - x)
                m.plate(pts, .001, Look(PLASTER, c, .05, .05), o=(x, yy, zs + .024 + .0016 * (row * 5 + j) / 3), back=False, rim=False)
    k.mark("desk", 0, y, -zi + 1.55, 0); k.mark("chair", 0, y, -zi + .75, 0)
    for s in (-1, 1): k.mark("post", s * 3.2, y0, -.6, -s * np.pi / 2); k.mark("weapon_rack", s * (q["e"] - .5), y0, 0, -s * np.pi / 2)
    k.mark("chest", 7.6, y0, -q["zf"] + .9, 0) if False else k.mark("chest", -8.6, y0, -q["zf"] + .7, 0)


def library(k):
    """Two-storey book hall: shelves to the ceiling below, reading room over it."""
    xs = [-5.4, -1.95, 1.95, 5.4]
    q = big(k, 19, 11, xs, ("window", "window", "leaves", "window", "window"), y0=.6, H=3.25, H2=2.75, D=.32, out=1.05, wood=DARK, cols=OXBLOOD.tinted(.8), leaves=DARK, lat="lantern", lat2="step", text="寶書", sign_w=1.7,
            fills2=("window", "window", "leaves", "window", "window"), stair_at=(3.9, 8.0, -3.86, .98), back_door=-7.3, back_holes=[(-3.7, 1.0, 5.5, 1.1), (0, 1.0, 5.5, 1.1)], lights=(-1.95, 1.95), lamps_=2)
    y0, y1, zi, e = .6, q["y1"], q["zi"], q["e"]
    zw = -q["zf"] + .17
    # Double-faced cases across the room, shelves along the walls.
    for x in (-5.4, 5.4):
        for yaw in (np.pi / 2, -np.pi / 2): goods.shelves(k, x + .21 * np.sin(yaw), y0, .15, 2.9, 2.35, .30, 5, DARK, "books", yaw)
    goods.shelves(k, 0, y0, zw, 5.6, 2.35, .34, 5, DARK, "books")
    goods.shelves(k, -e + .02, y0, .2, 3.4, 2.35, .34, 5, DARK, "books", np.pi / 2)
    goods.shelves(k, e - .02, y0, .6, 3.0, 2.35, .34, 5, DARK, "books", -np.pi / 2)
    goods.shelves(k, -e + .02, y1, 0, 4.2, 2.1, .34, 4, DARK, "books", np.pi / 2)
    goods.shelves(k, -3.7, y1, zw, 3.0, .85, .34, 2, DARK, "books")
    k.mark("desk", 0, y0, 1.0, 0); k.mark("chair", 0, y0, .3, 0); k.mark("desk", 1.2, y1, .6, 0); k.mark("seat", 1.2, y1, -.1, 0); k.mark("chest", -6.8, y1, -3.4, 0); k.mark("post", -3.0, y0, 1.6, 0)


def mansion(k):
    """A salt merchant's hall: courtyard-facing gallery on both floors (photo: Shanxi compounds)."""
    xs = [-5.4, -1.95, 1.95, 5.4]
    q = big(k, 19, 11, xs, ("window", "leaves", "leaves", "leaves", "window"), y0=.55, H=3.4, H2=2.7, D=.31, out=1.1, wood=BLACK, cols=BLACK, leaves=BLACK, lat="step", lat2="lantern", text="和永昌", sign_w=2.1,
            fills2=("window", "leaves", "leaves", "leaves", "window"), stair_at=(-3.9, -8.0, -3.86, .98), back_door=7.0, back_holes=[(0, 1.1, 5.5, 1.1), (3.7, 1.1, 5.5, 1.1)], lights=(-5.4, -1.95, 1.95, 5.4), rail_kind="fret",
            lamps_=3)
    y0, y1, zi, e, m = .55, q["y1"], q["zi"], q["e"], k.m
    # Carved partition between hall and side room below, a long altar table before the back screen.
    for x in (-1.95, 1.95): pass
    zs = -zi
    for a, b in ((-1.8, 1.8),):
        n = 6; lw = (b - a) / n
        for i in range(n):
            with k.at(a + lw * i, y0, zs - .03): leaf(k, lw - .005, 2.55, "lantern", OXBLOOD.tinted(.7))
        rail(k, a, b, y0 + 2.55, zs, .14, .12, BLACK); k.solid((a, y0, zs - .06), (b, y0 + 2.6, zs + .06))
        sign(k, 0, y0 + 2.92, zs + .10, 1.7, .42, "天地人" if False else "福寿" if False else "大和", INK, GOLD, tilt=.12)
    k.mark("table", 0, y0, zs + .55, 0)
    for s in (-1, 1): k.mark("chair", s * 1.15, y0, zs + .75, 0); k.mark("seat", s * 2.6, y0, .2, -s * np.pi / 2); k.mark("cabinet", s * (e - .45), y0, .3, -s * np.pi / 2)
    k.mark("bed", 7.2, y1, -2.2, 0); k.mark("chest", 8.2, y1, .8, -np.pi / 2); k.mark("table", 0, y1, .3, 0); k.mark("seat", -.9, y1, .3, np.pi / 2); k.mark("post", 3.4, y1, 3.9, 0); k.mark("desk", -6.9, y0, .9, 0)


def shop_c(k):
    """Five-bay teahouse, open below, gallery above, tables on both floors."""
    xs = [-4.8, -1.75, 1.75, 4.8]
    q = big(k, 17, 10, xs, ("counter", "open", "leaves", "open", "window"), y0=.36, H=3.2, H2=2.6, D=.28, out=1.0, t=.42, wood=BLACK, leaves=OXBLOOD.tinted(.85), lat="step", lat2="step", text="平安茶", sign_w=2.4, head=2.3,
            fills2=("window", "leaves", "leaves", "leaves", "window"), stair_at=(3.2, 7.2, -3.42, .92), back_door=-6.4, back_holes=[(-3.2, 1.0, 4.9, 1.1), (0, 1.0, 4.9, 1.1)], lights=(-4.8, -1.75, 1.75, 4.8), lamps_=4)
    y0, y1, zi, e, rng, m = .36, q["y1"], q["zi"], q["e"], k.rng, k.m
    def set_(x, y, z, yaw=0.):
        with k.at(x, y, z, yaw):
            goods.table(k, 0, 0, 0, .92, .92, .78, BROWN)
            for i in range(4):
                if rng.random() < .9:
                    with k.at(0, 0, 0, i * np.pi / 2): goods.bench(k, 0, 0, .74 + rng.uniform(-.04, .06), .95, BROWN)
            goods.pot(k, .05, .78, .02, .075, goods.BROWN_GLAZE)
            for a in rng.permutation(6)[:3]: goods.bowls(k, .27 * np.cos(a * 1.05), .78, .27 * np.sin(a * 1.05), .045, 1, goods.WHITE_GLAZE)
    for x, z in ((-2.95, .9), (0, -.9), (3.1, .75), (6.3, .5)): set_(x, y0, z, rng.normal(0, .06))
    for x, z in ((-6.3, .5), (-3.2, .9), (0, -.6), (3.2, .8), (6.4, .7)): set_(x, y1, z, rng.normal(0, .06))
    # Stove and tea counter at the left, jars on shelves behind it.
    goods.shelves(k, -e + .02, y0, -.5, 3.4, 2.1, .32, 4, DARK, "jars", np.pi / 2)
    goods.shelves(k, -1.6, y0, -q["zf"] + .17, 4.4, 2.1, .32, 4, DARK, "mixed")
    m.block((-7.2, y0, -2.35), (-5.6, y0 + .85, -1.55), GREY_BRICK, skip="y", cell=.6); m.box((-7.25, y0 + .85, -2.4), (-5.55, y0 + .91, -1.5), SLAB, bevel=.012); k.solid((-7.25, y0, -2.4), (-5.55, y0 + .91, -1.5))
    for x in (-6.85, -6.35, -5.9): goods.pot(k, x, y0 + .92, -1.95, .13, Look(METAL, (.75, .42, .25), .3))
    k.mark("post", -6.4, y0, -.9, 0); k.mark("chest", -7.6, y1, -2.0, np.pi / 2)


def barracks(k):
    """Long house of seven bays; a brick sleeping platform runs along the back."""
    xs = [-9.0, -5.4, -1.8, 1.8, 5.4, 9.0]
    m = k.m
    q = big(k, 26, 8, xs, ("wall", "leaves", "wall", "leaves", "wall", "leaves", "wall"), y0=.45, H=3.0, D=.26, out=.85, raises=(.5, .68), porch=False, wood=RAW, leaves=DARK, lat="grid", head=2.2, t=.45, tails=False, lights=(-3.6, 3.6), lamps_=4,
            back_holes=[(x, .8, 2.45, .5) for x in (-10.7, -3.6, 3.6, 10.7)], back_door=0., stylemore=dict(ridge_h=.30))
    y0, zf, e = .45, q["zf"], q["e"]
    zw = -zf + .15
    for a, b in ((-e, -1.1), (1.1, e)):                # kang: brick front, timber edge, mats
        m.block((a, y0, zw), (b, y0 + .50, zw + 1.95), GREY_BRICK, skip="yzY" + ("x" if a < -2 else "X"), cell=.8)
        m.box((a, y0 + .50, zw + 1.83), (b, y0 + .57, zw + 1.99), DARK, bevel=.012, skip="xX", seg=10)
        m.panel((a, y0 + .53, zw + 1.84), (b - a, 0, 0), (0, 0, -1.84), Look(BAMBOO, (.80, .68, .48)), cell=.9)
        k.solid((a, y0, zw), (b, y0 + .56, zw + 1.97))
        for x in np.arange(a + .75, b - .4, 1.35):     # rolled quilts and pillows against the wall
            c = goods.DYES[k.rng.integers(7)]
            goods.lying_sack(k, x, y0 + .54, zw + .30, .95, .17, cloth(*c)); goods.folded(k, x, y0 + .54, zw + .66, .55, .30, 1, [c])
            k.mark("bed", x, y0 + .56, zw + 1.0)
        for x in np.arange(a + 1.6, b, 3.6):
            m.block((x - .20, y0 + .12, zw + 1.94), (x + .20, y0 + .38, zw + 1.955), Look(TILE, (.05, .045, .04)), skip="z")
    for x in (-7.2, 0.0 + 3.6, 10.8): k.mark("weapon_rack", x, y0, zf - .45, np.pi)
    k.mark("table", -3.6, y0, .9); k.mark("seat", -3.6, y0, 1.7, np.pi); k.mark("chest", 11.9, y0, 1.6, -np.pi / 2); k.mark("post", 0, y0, 1.6)


def warehouse(k):
    """Brick storehouse: thick walls, one great door, small barred lights high up."""
    m, rng = k.m, k.rng
    w, d, y0, t, H, D = 18, 10, .30, .50, 4.0, .30
    zf = d / 2 - .55; e = w / 2 - t; rp = .13; out = .62
    xs = [-5.7, -1.9, 1.9, 5.7]
    st = style_of("plain", wood=RAW, rafter=RAW, round=8, pitch=.255, barrel=.069, length=.45, pan=.52, dia=.095, ridge_h=.36, ridge_w=.24)
    eave = y0 + H + .13 + rp
    r = gable_roof(k, w, zf, out, -(zf + out), eave, st, raises=(.5, .62, .78), rp=rp)
    r.clear = e
    r.tiles(); r.main_ridge(w / 2 - .03); gable_solid(k, r, n=3); gable_pair(k, r, w, zf + .26, t, GREY_BRICK, inner=GREY_BRICK.tinted(.8), tails=False, foot=1.2)
    for s in (0, 1):
        with k.at(0, 0, 0, s * np.pi):                 # brick eaves stepped out, both sides
            ye = float(r.f(.05)) - .06; reach = r.B - (zf + .25) - .05
            for i in range(7): m.block((-w / 2 + .01, ye - .075 * (7 - i), zf + .2), (w / 2 - .01, ye - .075 * (6 - i) - .005, zf + .25 + reach * (i + 1) / 7), CUT_BRICK.tinted(.88 + .1 * rng.random()), skip="zY", cell=1.2)
    plinth(k, -w / 2 - .05, w / 2 + .05, -d / 2 + .1, d / 2 - .1, y0, kerbs="", floor=Look(COURT, (.8, .77, .72)))
    ye = float(r.f(r.B - zf)) - .12
    hi = [(x, .9, y0 + 2.75, .55) for x in (-7.2, -3.8, 3.8, 7.2)]
    holes = [(x + e - a / 2, x + e + a / 2, b, b + h) for x, a, b, h in hi] + [(e - 1.5, e + 1.5, y0, y0 + 3.15, "arch")]
    wall(k, (-e, zf), (e, zf), 0, ye, .50, GREY_BRICK, GREY_BRICK.tinted(.8), holes=holes, foot=(1.2, .02, DADO), arch_look=CUT_BRICK, jamb=CUT_BRICK)
    wall(k, (e, -zf), (-e, -zf), 0, ye, .50, GREY_BRICK, GREY_BRICK.tinted(.8), holes=[(e - x - a / 2, e - x + a / 2, b, b + h) for x, a, b, h in hi], foot=(1.2, .02, DADO), jamb=CUT_BRICK)
    for s in (0, 1):
        with k.at(0, 0, 0, s * np.pi):
            for x, a, b, h in hi:
                m.box((x - a / 2 - .12, b - .10, zf - .2), (x + a / 2 + .12, b, zf + .30), SLAB, bevel=.012); m.box((x - a / 2 - .15, b + h, zf - .1), (x + a / 2 + .15, b + h + .14, zf + .29), SLAB, bevel=.012)
                for i in range(7): m.tube((x - a / 2 + .07 + i * .127, b, zf + .05), (x - a / 2 + .07 + i * .127, b + h, zf + .05), .014, .014, IRON, n=5, seg=1, caps=(0, 0))
                k.solid((x - a / 2, b, zf - .02), (x + a / 2, b + h, zf + .1))
            for x in (-e - .02, -5.5, -2.2, 2.2, 5.5, e + .02): m.block((x - .27, 1.2, zf), (x + .27, ye - .5, zf + .34), GREY_BRICK, skip="zyY", cell=.8); m.block((x - .30, 0, zf), (x + .30, 1.2, zf + .37), DADO, skip="zy", cell=.6)
    # Doors: two leaves of plank with iron straps and studs, hung inside the arch.
    def draw(k_, lw, h, s):
        plank_leaf(k_, lw, h - .02, s, DOOR.tinted(.8), .08, studs=0, boards=6)
        for y in (.35, 1.3, 2.3): m_ = k_.m; m_.box((0, y - .045, .078), (s * (lw - .12), y + .045, .088), IRON, bevel=.003, ease=False)
    k.door(0, y0, zf - .34, 3.0, 3.1, draw)
    m.box((-1.9, y0 + 3.12, zf - .50), (1.9, y0 + 3.4, zf - .25), RAW, bevel=.015)
    m.box((-1.7, y0 - .06, zf - .24), (1.7, y0 + .02, zf + .28), SLAB, bevel=.015, skip="y")
    m.block((-1.9, 0, d / 2 - .12), (1.9, .02, d / 2), PAVING) if False else None
    P0 = np.array([(-1.9, 0, d / 2 + 1.25), (1.9, 0, d / 2 + 1.25), (1.9, y0, d / 2 - .1), (-1.9, y0, d / 2 - .1)])   # cart ramp
    m.grid(np.array([[P0[0] + (P0[3] - P0[0]) * q, P0[1] + (P0[2] - P0[1]) * q] for q in np.linspace(0, 1, 4)]).transpose(1, 0, 2), Look(COURT, (.8, .78, .74)), np.stack(np.meshgrid([0, 3.8], np.linspace(0, 1.4, 4), indexing="ij"), -1), n=unit(np.array([0, 1, .22])))
    for s in (-1, 1): m.plate([(0, 0), (1.35, 0), (0, y0)] if s < 0 else [(0, 0), (0, y0), (-1.35, 0)], .02, DADO, o=(s * 1.9, 0, d / 2 - .1), x=(0, 0, 1) if s < 0 else (0, 0, -1), rim=False, back=True)
    k.ramp(-1.9, 1.9, d / 2 + 1.25, d / 2 - .1, 0, y0, under=-.1)
    # Frame: two rows of posts, trusses, purlins.
    P = axes(r, rp); zi = P[1][0]
    for x in xs:
        truss(k, r, x, RAW, D, rp, 1)
        for z in (zi, -zi): column(k, x, y0, P[1][1] - rp * .55 - D * 1.1, z, D, RAW, base=.12)
    purlin_set(k, r, e, rp, RAW, 0)
    # Goods: salt in sacks on battens, crates, jars.
    sackc = cloth(.60, .54, .42)
    for x0, x1, z0 in ((-7.9, -3.6, -zf + .75), (3.4, 7.9, -zf + .75), (-7.9, -5.6, 2.2)):
        for x in np.arange(x0, x1, .5): m.box((x, y0, z0 - .45), (x + .09, y0 + .10, z0 + .95), RAW, skip="y", seg=1)
        top = 4 if z0 < 0 else 2
        for j in range(top):
            for i, x in enumerate(np.arange(x0 + .45 + .2 * (j % 2), x1 - .2 - .1 * j, .86)):
                for q in range(2): goods.lying_sack(k, x + rng.uniform(-.03, .03), y0 + .10 + j * .27, z0 + (q - .0) * .52, .82, .22, sackc, rng.normal(0, .05))
        k.solid((x0, y0, z0 - .35), (x1 + .2, y0 + .1 + .28 * top, z0 + .85))
    for i, (x, z, y, yaw) in enumerate(((7.6, 1.4, 0, .1), (7.5, 2.3, 0, -.05), (7.6, 1.8, .62, .3), (6.6, 2.4, 0, .4))): goods.crate(k, x, y0 + y, z, .85, .60, .70, yaw, STRAW if i > 1 else None)
    k.solid((6.1, y0, 1.0), (8.2, y0 + .62, 2.8))
    for x in (-1.2, -.5, .3, 1.0): goods.jar(k, x, y0, -zf + .7, .30, .82, goods.BROWN_GLAZE, "wood")
    k.solid((-1.55, y0, -zf + .3), (1.35, y0 + .8, -zf + 1.05))
    k.room((-e, y0, -zf + .25), (e, y0 + H, zf - .25)); k.lamp(-3.8, y0 + 3.2, 0); k.lamp(3.8, y0 + 3.2, 0)
    lantern(k, 1.95, y0 + 3.9, zf + .62, .18, .42, drop=.25); m.beam((1.95, y0 + 3.9, zf + .2), (1.95, y0 + 3.95, zf + .75), .05, .06, RAW)
    k.box((-w / 2, 0, -zf - .25), (w / 2, ye - .3, -zf + .25)); k.box((-w / 2, 0, -zf), (-e, ye - .3, zf)); k.box((e, 0, -zf), (w / 2, ye - .3, zf)); k.box((-e, 0, zf - .25), (-1.6, ye - .3, zf + .25)); k.box((1.6, 0, zf - .25), (e, ye - .3, zf + .25))
    k.mark("chest", -4.4, y0, 2.6, np.pi); k.mark("post", 2.6, y0, 1.0); k.mark("door", 0, y0, zf + .6)


# ---------------------------------------------------------- gate, poor house
def house_gate(k):
    """Street gate of a courtyard (jin zhu men, Pingyao photo): two leaves under a deep tiled roof."""
    m = k.m
    w, d, y0, t = 4.0, 4.0, .32, .36
    H, D = 3.05, .22
    zf = 1.25; out = .78; e = w / 2 - t; rp = .10; zd = .35
    wood = BLACK
    st = style_of("shop", ridge_h=.40, ridge_w=.20)
    ey = y0 + H + .13 + rp
    r = gable_roof(k, w, zf, out, -(zf + out), ey, st, raises=(.52, .74), rp=rp)
    r.clear = e
    r.tiles(); r.eave(); r.main_ridge(w / 2 - .03); gable_solid(k, r, n=2)
    gable_pair(k, r, w, zf + .32, t, GREY_BRICK)
    plinth(k, -w / 2 - .02, w / 2 + .02, -zf - .55, zf + .55, y0, kerbs="Zz")
    for s in (0, np.pi):
        with k.at(0, 0, 0, s):
            for q in (-1, 1): column(k, q * (e - .06), y0, y0 + H + .03, zf, D, wood, base=.18, solid=False)
            m.box((-e, y0 + H - .24, zf - .06), (e, y0 + H, zf + .06), wood, bevel=.012, skip="xX", ease=False)
            m.box((-e, y0 + H, zf - .025), (e, y0 + H + .13, zf + .025), wood, skip="xXyY"); m.tube((-e, ey, zf), (e, ey, zf), rp, rp, wood, n=12, caps=(0, 0))
            if s == 0:
                apron(k, -e + .06, e - .06, y0 + H - .24, zf, wood, .30)
                painted(k, -e + .12, e - .12, y0 + H - .23, zf + .061, .22, 1, 0) if False else None
            else: spandrel(k, -e + .05, y0 + H - .24, zf, 1, .5, .22, wood, .04); spandrel(k, e - .05, y0 + H - .24, zf, -1, .5, .22, wood, .04)
    purlin_set(k, r, e, rp, wood)
    P = axes(r, rp)
    for q in (-1, 1): truss(k, r, q * (e - .09), wood, .20, rp, 0)
    # The door wall: posts, side panels, lintel with four bolts, a panel over it.
    head = 2.35; dw = 1.9
    for q in (-1, 1):
        post(k, q * (dw / 2 + .07), y0, y0 + head + .2, zd, .14, wood, .18)
        a, b = sorted((q * (dw / 2 + .14), q * e))
        m.panel((a, y0 + .3, zd + .03), (b - a, 0, 0), (0, head - .1, 0), DOOR.tinted(.5)); m.panel((b, y0 + .3, zd - .03), (a - b, 0, 0), (0, head - .1, 0), DOOR.tinted(.5))
        m.box((a, y0, zd - .09), (b, y0 + .32, zd + .09), SLAB, bevel=.012, skip="yxX")
        k.solid((a - .02, y0, zd - .08), (b + .02, y0 + H, zd + .08))
        x = q * (dw / 2 + .12)                         # drum stones at the foot of the posts
        m.box((x - .13, y0, zd), (x + .13, y0 + .28, zd + .52), SLAB, bevel=.02, skip="yz", ease=True)
        with m.at(m=np.array([[0, 1, 0, x - .09], [1, 0, 0, y0 + .47], [0, 0, 1, zd + .30], [0, 0, 0, 1.]])): m.lathe((0, 0, 0), [(0, 0), (.15, 0), (.17, .015), (.20, .04), (.205, .09), (.20, .14), (.17, .165), (.15, .18), (0, .18)], SLAB, n=18, crease=40)
        k.solid((x - .13, y0, zd), (x + .13, y0 + .65, zd + .52))
    m.box((-e, y0 + head, zd - .09), (e, y0 + head + .20, zd + .09), wood, bevel=.012, skip="xX")
    for q in (-.62, -.21, .21, .62):
        with m.at(m=np.array([[1, 0, 0, q], [0, 0, -1, y0 + head + .10], [0, 1, 0, zd + .09], [0, 0, 0, 1.]])): m.lathe((0, 0, 0), [(.062, 0), (.065, .05), (.05, .075), (0, .08)], OXBLOOD, n=6, crease=20)
    a = y0 + head + .20; b = float(P[1][1]) - .25
    m.panel((-e, a, zd + .02), (2 * e, 0, 0), (0, b - a, 0), OLD_LIME.tinted(.6)); m.panel((e, a, zd - .02), (-2 * e, 0, 0), (0, b - a, 0), OLD_LIME.tinted(.6))
    k.solid((-e, y0 + head, zd - .08), (e, b, zd + .08))
    rail(k, -dw / 2, dw / 2, y0 - .01, zd, .11, .10, wood, tint=np.full(3, 1.5))
    def draw(k_, lw, h, s):
        with k.at(0, .11, -.03): plank_leaf(k_, lw, h - .12, s, DOOR.tinted(.42, .40, .40), .06, boards=4)
    k.door(0, y0, zd - .02, dw, head, draw)
    sign(k, 0, y0 + head + .52, zd + .16, 1.35, .44, "平安", INK, GOLD, tilt=.16)
    for q in (-1, 1): lantern(k, q * .95, y0 + H - .02, zf + .34, .16, .38, drop=.20)
    steps(k, 0, zf + .55, y0, 2.0, n=2, sides=False)
    with k.at(0, 0, 0, np.pi): steps(k, 0, zf + .55, y0, 2.0, n=2, sides=False)
    k.box((-w / 2, 0, -zf - .3), (-e, y0 + H, zf + .3)); k.box((e, 0, -zf - .3), (w / 2, y0 + H, zf + .3))
    k.mark("door", 0, y0, zf + .2)


def thatch(k, w, r, over_x, courses=8, look=STRAW):
    """Straw laid in courses from the eave up, butts showing, ragged at the edge."""
    m, rng = k.m, k.rng
    shape = shape_of(lambda q: q.beam((0, 0, 0), (0, -1, 0), 1, 1, STRAW, up=(0, 0, 1), seg=1, end=(.55), caps=(0, 1)))
    A = w / 2 + over_x
    for s in (1, -1):
        d = np.linspace(0, r.B, courses + 1)
        for j in range(courses):
            d0, d1 = d[j] - .16, min(d[j + 1] + .10, r.B + .02)
            x = np.linspace(-A, A, int(2 * A / .22) + 1)
            q = np.linspace(0, 1, 4)
            D = d0 + (d1 - d0) * q
            lift = .16 - .10 * q
            y = r.f(D)[None] + lift[None] + .025 * np.sin(x * 2.1 + j)[:, None] + rng.normal(0, .010, (len(x), 4))
            z = s * (r.B - D)[None] + rng.normal(0, .012, (len(x), 4)) * 1.
            P = np.stack([np.broadcast_to(x[:, None], y.shape), y, np.broadcast_to(z, y.shape)], -1)
            tone = np.exp(rng.normal(0, .06, (len(x), 1, 1)) - .10 * (j % 2)) * np.ones(3) * np.array([1, .98, .95])
            m.grid(P, look, np.stack([P[..., 0], np.broadcast_to(D * 1.1, y.shape)], -1), flip=s < 0, tint=np.broadcast_to(tone, P.shape))
            # Bundles' ends along the lower edge.
            n = int(2 * A / .075); xs = np.linspace(-A, A, n) + rng.normal(0, .014, n)
            slope = float(r.f(d0 + .2) - r.f(d0)) / .2
            t = unit(np.array([0, -slope * .7 - .25, s * 1.]))
            up = unit(np.cross(t, [1, 0, 0])); up = up if up[1] > 0 else -up
            L = rng.uniform(.10, .24, n) * (1.25 if j == 0 else 1); wd = rng.uniform(.06, .11, n); th = rng.uniform(.07, .12, n) * (1.3 if j == 0 else .8)
            o = np.stack([xs, np.full(n, float(r.f(d0 + .05)) + .10) + rng.normal(0, .012, n), np.full(n, s * (r.B - d0 - .05))], 1)
            M = np.stack([np.stack([np.array([1., 0, 0]) + rng.normal(0, .08) * up for _ in range(n)]) * wd[:, None], -np.broadcast_to(t, (n, 3)) * L[:, None], np.broadcast_to(up, (n, 3)) * th[:, None], o], -1)
            m.stamp(shape, M, look, np.exp(rng.normal(-.08, .16, (n, 1))) * np.array([[1, .97, .92]]))
    # Ridge roll, tied down with split bamboo.
    top = float(r.f(r.B))
    x = np.linspace(-A, A, 25); a = np.linspace(0, 2 * np.pi, 13)[:-1]
    m.sweep(np.stack([x, top + .10 + .02 * np.sin(x * 3), 0 * x], 1), np.stack([np.cos(a) * .26, np.sin(a) * .15], 1), look.tinted(.9), smooth=True, scale=1 + .06 * np.sin(x * 9))
    for s in (1, -1):
        m.tube((-A, top + .02, s * .30), (A, top + .02, s * .30), .022, .022, SPLIT, n=6)
        for q in np.arange(-A + .3, A, .75): m.tube((q, top + .02, s * .30), (q + .12, top + .26, 0), .012, .012, SPLIT, n=5, seg=1)
        yy = r.f(.62) + .17
        m.tube((-A, float(yy), s * (r.B - .62)), (A, float(yy), s * (r.B - .62)), .02, .02, SPLIT, n=6)


def house_poor(k):
    """Rammed-earth cottage: straw roof on crooked poles, plank door, one paper window."""
    m, rng = k.m, k.rng
    w, d, y0, t = 8.0, 5.0, .16, .42
    zf = d / 2 - .55; H = 2.35; e = w / 2 - .45
    yp = y0 + H + .10
    f = Section(.55, [zf / 2] * 2, (.62, .80), yp + .20)
    r = Roof("gable", w / 2, zf + .55, f, Style(wood=RAW, rafter=RAW, dia=.075), m, rise=0)
    r.cz = 0
    m.block((-w / 2 + .25, -.05, -d / 2 + .2), (w / 2 - .25, y0, d / 2 - .15), RUBBLE, skip="yY", cell=.4); m.panel((-w / 2 + .25, y0, d / 2 - .15), (w - .5, 0, 0), (0, 0, -(d - .35)), SOIL, cell=.6); k.solid((-w / 2 + .25, -.1, -d / 2 + .2), (w / 2 - .25, y0, d / 2 - .15))
    holes = [(e - .55 - .3, e + .55 - .3, y0, y0 + 1.95), (e + 1.3, e + 2.3, y0 + .95, y0 + 1.75)]
    def top(z): return r.f(r.B - np.abs(z)) + .02
    wall(k, (-e, zf), (e, zf), y0 - .1, y0 + H, t, MUD, MUD.tinted(.8), holes=holes, jamb=MUD, cell=.5)
    wall(k, (e, -zf), (-e, -zf), y0 - .1, y0 + H, t, MUD, MUD.tinted(.8), jamb=MUD, cell=.5, holes=[(3.2, 3.7, y0 + 1.5, y0 + 1.9)])
    for s in (1, -1):
        x = s * (e + .0)
        a, b, T = ((x, zf + t / 2), (x, -zf - t / 2), lambda q: top(zf + t / 2 - q)) if s > 0 else ((x, -zf - t / 2), (x, zf + t / 2), lambda q: top(-zf - t / 2 + q))
        wall(k, a, b, y0 - .1, T, t, MUD, MUD.tinted(.8), ends=(1, 1), cell=.5)
    # Field stones at the foot, where rain splashes, their top edge uneven.
    for yaw, L, zz in ((0, w - .48, zf + t / 2), (np.pi, w - .48, zf + t / 2), (np.pi / 2, d - .68, e + t / 2), (-np.pi / 2, d - .68, e + t / 2)):
        with k.at(0, 0, 0, yaw):
            for x0, x1 in (((-L / 2, -.92), (.32, L / 2)) if yaw == 0 else ((-L / 2, L / 2),)):
                x = np.linspace(x0, x1, max(3, int((x1 - x0) / .16)))
                h = .30 + .07 * np.sin(x * 5.1 + yaw) + rng.normal(0, .035, len(x))
                G = np.stack([np.stack([x, np.full(len(x), y0 - .16), np.full(len(x), zz + .07)], 1), np.stack([x, y0 + h * .55, zz + .06 + rng.normal(0, .012, len(x))], 1),
                              np.stack([x, y0 + h * .9, zz + .035 + rng.normal(0, .01, len(x))], 1), np.stack([x, y0 + h, np.full(len(x), zz - .02)], 1)], 1)
                m.grid(G, RUBBLE, np.stack([G[..., 0], G[..., 1]], -1))
    m.box((-.99, y0 + 1.93, zf - .26), (.39, y0 + 2.07, zf + .26), RAW, bevel=.02); m.box((1.15, y0 + 1.75, zf - .25), (2.45, y0 + 1.86, zf + .25), RAW, bevel=.02)
    for q in (-.81, .21): post(k, q, y0, y0 + 1.95, zf, .10, RAW, .16)
    def draw(k_, lw, h, s): plank_leaf(k_, lw, h - .03, s, DOOR.tinted(1., .97, .93), .045, ring=False, boards=5)
    k.door(-.30, y0, zf - .02, .92, 1.93, draw, pair=False)
    with k.at(1.3, y0 + .95, zf + .04): leaf(k, 1.0, .80, "grid", RAW, skirt=0)
    k.solid((1.3, y0 + .95, zf), (2.3, y0 + 1.75, zf + .1))
    with k.at(.45 - .0, y0 + 1.5, -zf - .1, np.pi):
        for i in range(4): m.tube((.08 + i * .12 - .05, 0, 0), (.08 + i * .12 - .05, .4, 0), .018, .018, RAW, n=5, seg=1, caps=(0, 0))
    # Poles: plate, purlins and rafters poking out under the straw.
    for i, dd in enumerate(f.knots):
        for z in ([0] if i == 2 else [r.B - dd, -(r.B - dd)]): m.tube((-w / 2 - .05, float(f(dd)) - .12, z), (w / 2 + .05, float(f(dd)) - .12 + rng.uniform(-.02, .02), z), .075, .06, RAW, n=8)
    for s in (1, -1):
        for x in np.arange(-w / 2 + .1, w / 2, .36):
            j = rng.uniform(-.04, .04, 2)
            m.tube((x + j[0], float(f(.10)) - .02, s * (r.B - .10)), (x + j[1], float(f(r.B * .55)) - .02, s * r.B * .45), .036, .032, RAW, n=6, seg=2, caps=(1, 0))
        xs = np.linspace(-w / 2, w / 2, 12); dd = np.linspace(.02, r.B, 5)
        P = np.stack([np.stack([np.full(5, x), f(dd) + .02, s * (r.B - dd)], 1) for x in xs]); m.grid(P, Look(BAMBOO, (.55, .46, .33)), np.stack(np.broadcast_arrays(xs[:, None], dd[None]), -1), n=r._down(P))
    thatch(k, w, r, .06)
    dd = np.array([0, r.B * .5, r.B])
    for s in (1, -1):
        for i in range(2): k.ramp(-w / 2, w / 2, s * (r.B - dd[i]), s * (r.B - dd[i + 1]), float(f(dd[i])) + .16, float(f(dd[i + 1])) + .16, thick=.2)
    # Things by the wall: jar, firewood, dried corn and peppers hung in strings.
    goods.jar(k, -2.9, 0, zf + .62, .30, .74, goods.BROWN_GLAZE, "wood"); k.solid((-3.2, 0, zf + .32), (-2.6, .74, zf + .92))
    for i in range(5):
        x = 2.75 + i * .16
        m.tube((x, y0 + 2.2, zf + .27), (x, y0 + 1.5, zf + .27), .006, .006, SPLIT, n=4, seg=1)
        for j in range(9): m.beam((x + rng.normal(0, .02), y0 + 2.12 - j * .07, zf + .28), (x + rng.normal(0, .045), y0 + 2.12 - j * .07 - .09, zf + .33), .022, .022, cloth(.50, .06, .03) if i % 2 else Look(PLASTER, (.75, .42, .08)), seg=1, up=(1, 0, 0))
    k.box((-e, 0, -zf), (e, y0 + H, zf)); k.lamp(0, y0 + 1.7, 0); k.solid((-e + .2, y0, -zf + .2), (e - .2, y0 + H, zf - .6))
    k.mark("door", -.3, y0, zf + .7)
