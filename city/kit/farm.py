"""What country people build: rammed earth, straw, field stone and poles.

After photographs of villages in the Taihang and on the Shanxi plateau
(Wikimedia Commons, looked at while drawing, nothing copied): earth walls on a
foot of field stone, a heated brick bed (kang) that takes the stove's smoke,
maize dried on racks, stacks of straw round a pole, and stone boxes by the
road for the god of the soil.
"""
import numpy as np

import goods
from halls import thatch
from looks import *
from mesh import METAL, PLANKS, PLASTER, RAMMED, ROCK, TIMBER, Look, shape_of, unit
from palace import buddha
from parts import leaf, plank_leaf, post, steps, wall
from roof import Roof, Section, Style
from walls import noise

TYPES = ["farmhouse", "mud_wall", "mud_corner", "farm_gate", "field_shrine", "levy_bar", "haystack", "corn_rack", "grave", "grave_posts", "kiln", "landing", "ruin", "cave"]

MUD = Look(RAMMED, (.50, .61, .84), 0, .05)             # loess is a greyer yellow than the scanned plaster
SMOKED = Look(PLASTER, (.40, .35, .285), 0, .05)       # old limewash over a stove
REED_MAT = Look(BAMBOO, (.80, .66, .42), 0, .08)
COB, PEPPER = Look(PLASTER, (.76, .43, .08), .1, .15), cloth(.50, .06, .03)
TURF = Look(RAMMED, (.36, .43, .52), 0, .05)
WEATHERED = Look(ROCK, (.66, .75, .86), 0, .06)          # the scan is a brown stone, the range is grey limestone
RUBBLE = Look(ROCK, (.60, .67, .74), 0, .08)


def field_stones(k, L, x0, x1, z, y, h=.30, wave=0.):
    """A foot of stones where rain splashes, uneven at the top, facing +Z."""
    x = np.linspace(x0, x1, max(3, int((x1 - x0) / .16))); rng = k.rng
    t = h + .07 * np.sin(x * 5.1 + wave) + rng.normal(0, .035, len(x))
    G = np.stack([np.stack([x, np.full(len(x), y - .3), np.full(len(x), z + .08)], 1), np.stack([x, y + t * .55, z + .06 + rng.normal(0, .012, len(x))], 1),
                  np.stack([x, y + t * .9, z + .035 + rng.normal(0, .01, len(x))], 1), np.stack([x, y + t, np.full(len(x), z - .02)], 1)], 1)
    k.m.grid(G, RUBBLE, np.stack([G[..., 0], G[..., 1]], -1))


def strings(k, x, y, z, n, long=.65, step=.15):
    """Maize and peppers hung to dry on a front."""
    m, rng = k.m, k.rng
    for i in range(n):
        a = x + i * step
        m.tube((a, y, z), (a, y - long - .05, z), .006, .006, SPLIT, n=4, seg=1)
        for j in range(int(long / .07)): m.beam((a + rng.normal(0, .02), y - .08 - j * .07, z + .01), (a + rng.normal(0, .045), y - .17 - j * .07, z + .06), .026, .026, PEPPER if i % 3 == 1 else COB, seg=1, up=(1, 0, 0))


def farmhouse(k):
    """One room that can be lived in: the bed of brick along the west wall, the
    stove that heats it, a table under the east window, the door in front."""
    m, rng = k.m, k.rng
    w, d, y0, t = 10.2, 6.2, .10, .42
    zf = d / 2 - .55; H = 2.45; e = w / 2 - .45
    f = Section(.55, [(zf + .0) / 2] * 2, (.60, .78), y0 + H + .30)
    r = Roof("gable", w / 2, zf + .55, f, Style(wood=RAW, rafter=RAW, dia=.075), m, rise=0); r.cz = 0
    m.block((-w / 2 + .2, -.4, -d / 2 + .2), (w / 2 - .2, y0, d / 2 - .1), RUBBLE, skip="yY", cell=.4)
    m.panel((-w / 2 + .2, y0, d / 2 - .1), (w - .4, 0, 0), (0, 0, -(d - .3)), Look(RAMMED, (.42, .47, .58)), cell=.5)
    k.solid((-w / 2 + .2, -.4, -d / 2 + .2), (w / 2 - .2, y0, d / 2 - .1)); k.ramp(-w / 2 + .2, w / 2 - .2, d / 2 + .5, d / 2 - .1, -.02, y0, under=-.4)
    dx, dw = .15, 1.06                                   # the door
    lights = ((-2.95, -1.45), (1.75, 3.25))
    holes = [(e + dx - dw / 2 - .07, e + dx + dw / 2 + .07, y0, y0 + 2.0)] + [(e + a, e + b, y0 + .92, y0 + 1.82) for a, b in lights]
    top = lambda z: r.f(r.B - np.abs(z)) + .02
    wall(k, (-e, zf), (e, zf), y0 - .1, y0 + H, t, MUD, SMOKED, holes=sorted(holes), jamb=MUD, cell=.4)
    wall(k, (e, -zf), (-e, -zf), y0 - .1, y0 + H, t, MUD, SMOKED, jamb=MUD, cell=.4, holes=[(3.2, 3.75, y0 + 1.55, y0 + 1.95)])
    for s in (1, -1):
        x = s * e
        a, b, T = ((x, zf + t / 2), (x, -zf - t / 2), lambda q: top(zf + t / 2 - q)) if s > 0 else ((x, -zf - t / 2), (x, zf + t / 2), lambda q: top(-zf - t / 2 + q))
        wall(k, a, b, y0 - .1, T, t, MUD, SMOKED, ends=(1, 1), cell=.4)
    for yaw, L, zz in ((0, w - .48, zf + t / 2), (np.pi, w - .48, zf + t / 2), (np.pi / 2, d - .68, e + t / 2), (-np.pi / 2, d - .68, e + t / 2)):
        with k.at(0, 0, 0, yaw):
            for x0, x1 in (((-L / 2, dx - dw / 2 - .1), (dx + dw / 2 + .1, L / 2)) if yaw == 0 else ((-L / 2, L / 2),)): field_stones(k, L, x0, x1, zz, y0, wave=yaw)
    # Lintels, frames, the door and the windows.
    m.box((dx - dw / 2 - .28, y0 + 1.98, zf - .27), (dx + dw / 2 + .28, y0 + 2.12, zf + .27), RAW, bevel=.02)
    for s in (-1, 1): post(k, dx + s * (dw / 2 + .035), y0, y0 + 1.99, zf, .09, RAW, .2)
    m.box((dx - dw / 2, y0 - .02, zf - .10), (dx + dw / 2, y0 + .035, zf + .10), RAW, bevel=.01)
    k.door(dx, y0 + .02, zf - .02, dw, 1.96, lambda k_, lw, h, s: plank_leaf(k_, lw, h - .03, s, DOOR.tinted(1., .97, .93), .045, ring=True, boards=5), pair=False)
    for a, b in lights:
        m.box((a - .15, y0 + 1.82, zf - .25), (b + .15, y0 + 1.93, zf + .25), RAW, bevel=.02); m.box((a - .05, y0 + .87, zf - .24), (b + .05, y0 + .92, zf + .24), RAW, bevel=.01)
        n = 2; lw = (b - a) / n
        for i in range(n):
            with k.at(a + lw * i, y0 + .92, zf + .04): leaf(k, lw - .01, .89, "grid", RAW, skirt=0, both=True)
        k.solid((a, y0 + .9, zf - .05), (b, y0 + 1.85, zf + .1))
    with k.at(1.35, y0 + 1.55, -zf - .1, np.pi):
        for i in range(4): m.tube((.08 + i * .12, 0, 0), (.08 + i * .12, .4, 0), .018, .018, RAW, n=5, seg=1, caps=(0, 0))
    # The frame: two trusses, purlins, rafters under straw on reed.
    for i, dd in enumerate(f.knots):
        for z in ([0] if i == 2 else [r.B - dd, -(r.B - dd)]): m.tube((-w / 2 - .05, float(f(dd)) - .12, z), (w / 2 + .05, float(f(dd)) - .12 + rng.uniform(-.02, .02), z), .08, .065, RAW.tinted(.72), n=8)
    for x in (-1.95, 1.95):
        yb = y0 + H - .02
        m.tube((x, yb, -zf - .15), (x + .05, yb + .03, zf + .15), .105, .095, RAW.tinted(.62), n=10, seg=5)
        m.tube((x, yb, 0), (x, float(f(r.B)) - .16, 0), .06, .055, RAW.tinted(.62), n=8)
        for s in (1, -1): m.tube((x, yb + .02, s * (r.B * .5)), (x, float(f(r.B * .5)) - .16, s * (r.B * .5)), .05, .05, RAW.tinted(.62), n=8)
    for s in (1, -1):
        for x in np.arange(-w / 2 + .1, w / 2, .36):
            j = rng.uniform(-.04, .04, 2)
            m.tube((x + j[0], float(f(.10)) - .02, s * (r.B - .10)), (x + j[1], float(f(r.B * .55)) - .02, s * r.B * .45), .036, .032, RAW.tinted(.8), n=6, seg=2, caps=(1, 0))
            m.tube((x + j[1], float(f(r.B * .52)) - .02, s * r.B * .48), (x + j[0], float(f(r.B)) - .04, 0), .034, .03, RAW.tinted(.66), n=6, seg=2, caps=(0, 0))
        xs = np.linspace(-w / 2, w / 2, 14); dd = np.linspace(.02, r.B, 5)
        P = np.stack([np.stack([np.full(5, x), f(dd) + .02, s * (r.B - dd)], 1) for x in xs]); m.grid(P, Look(BAMBOO, (.42, .33, .23)), np.stack(np.broadcast_arrays(xs[:, None], dd[None]), -1), n=r._down(P))
    thatch(k, w, r, .06)
    dd = np.array([0, r.B * .5, r.B])
    for s in (1, -1):
        for i in range(2): k.ramp(-w / 2, w / 2, s * (r.B - dd[i]), s * (r.B - dd[i + 1]), float(f(dd[i])) + .16, float(f(dd[i + 1])) + .16, thick=.2)

    # Indoors. Everything keeps clear of three metres square about the origin.
    xi, zi = e - t / 2, zf - t / 2; hk = y0 + .58; kx = -2.30
    m.block((-xi, y0, -zi), (kx, hk - .06, zi), Look(RAMMED, (.72, .70, .68)), skip="yxzZY", cell=.4)
    m.box((kx - .10, hk - .07, -zi), (kx + .03, hk, zi), RAW.tinted(.7), bevel=.015, axis=2)
    a, b = np.meshgrid(np.linspace(-xi, kx - .06, 9), np.linspace(-zi, zi, 17), indexing="ij")
    P = np.stack([a, hk - .015 + .008 * np.sin(a * 7 + b * 5), b], -1); m.grid(P, REED_MAT, np.stack([b, a], -1), flip=True)
    k.solid((-xi, y0, -zi), (kx, hk, zi)); 
    for i, (z, c) in enumerate(((.95, cloth(.16, .20, .30)), (.35, cloth(.34, .11, .08)))):     # quilts, one spread and one half thrown back
        x0, x1 = -xi + .18, kx - (.30 if i else .16)
        u, v = np.meshgrid(np.linspace(0, 1, 15), np.linspace(-1, 1, 13), indexing="ij")
        puff = np.clip(1 - np.abs(v) ** 6, 0, 1) * np.clip(1 - np.abs(2 * u - 1) ** 8, 0, 1)
        y = hk + .02 + puff * (.075 + .035 * noise(u * 5 + i * 9, v * 4, 40, 1., 3)) + (.10 * np.clip(u - .72, 0, 1) * 3 if i else 0)
        P = np.stack([x0 + u * (x1 - x0), y, z + v * .28 + .02 * np.sin(u * 6)], -1); m.grid(P, c, np.stack([P[..., 0], P[..., 2]], -1) * 2.2, flip=True)
    for z in (.95, .35): m.tube((-xi + .24, hk + .09, z - .20), (-xi + .24, hk + .09, z + .20), .085, .085, cloth(.44, .38, .28), n=10, seg=3, caps=(1, 1))
    goods.folded(k, -xi + .42, hk, -.55, .62, .5, 5, [(.30, .12, .10), (.14, .19, .28), (.42, .36, .26), (.10, .12, .15)], .05)
    # A low table on the bed, with the evening's bowls.
    for sx in (-1, 1):
        for sz in (-1, 1): post(k, -3.0 + sx * .24, hk, hk + .24, -1.15 + sz * .22, .045, BROWN)
    m.box((-3.30, hk + .24, -1.43), (-2.70, hk + .275, -.87), BROWN, bevel=.008); goods.bowls(k, -3.08, hk + .275, -1.2, .06, 3, goods.CELADON); goods.pot(k, -2.86, hk + .275, -1.05, .075)
    k.solid((-3.30, hk, -1.43), (-2.70, hk + .28, -.87))
    # The stove against the end of the bed: a brick range, an iron pan, its mouth to the room.
    s0, s1, hs = kx, -1.52, y0 + .74
    m.block((s0 - .02, y0, -zi), (s1, hs, -zi + 1.02), GREY_BRICK.tinted(.62, .58, .55), skip="yzx", cell=.4)
    m.box((s0 - .02, hs, -zi), (s1 + .03, hs + .045, -zi + 1.05), SLAB.tinted(.7), bevel=.01)
    m.lathe(((s0 + s1) / 2, hs + .02, -zi + .50), [(.0, .06), (.16, .035), (.25, .045), (.30, .07), (.31, .055), (.29, .03)], IRON, n=22)
    m.lathe(((s0 + s1) / 2 + .02, hs + .075, -zi + .50), [(.30, 0), (.30, .02), (.05, .075), (0, .08)], BOARDS, n=22)
    m.tube(((s0 + s1) / 2 - .10, hs + .165, -zi + .50), ((s0 + s1) / 2 + .14, hs + .165, -zi + .50), .02, .02, RAW, n=6)
    mouth = -zi + 1.021
    m.panel((s0 + .22, y0 + .10, mouth), (.34, 0, 0), (0, .30, 0), Look(PLASTER, (.012, .010, .009)), cell=.4); m.panel((s0 + .27, y0 + .11, mouth + .002), (.24, 0, 0), (0, .07, 0), Look(PLASTER, (.85, .20, .04)), cell=.2)
    m.box((s0 + .18, y0 + .40, mouth - .02), (s0 + .60, y0 + .45, mouth + .03), CUT_BRICK.tinted(.5), bevel=.008)
    k.solid((s0, y0, -zi), (s1, hs, -zi + 1.03))
    m.block((s0 + .02, hs, -zi), (s0 + .40, y0 + H + .55, -zi + .24), Look(RAMMED, (.42, .37, .33)), skip="yzx", cell=.4)      # flue
    for i in range(16): a_ = rng.uniform(-.09, .09); m.tube((s1 + .16 + rng.uniform(0, .20), y0 + .03 + i * .017, -zi + .15), (s1 + .16 + rng.uniform(0, .20) + a_, y0 + .035 + i * .017, -zi + .75), .017, .012, RAW, n=5, seg=1)
    m.panel((s0 + .52, hs + .62, -zi + .006), (.26, 0, 0), (0, .36, 0), cloth(.62, .10, .05), cell=.3); m.panel((s0 + .57, hs + .67, -zi + .009), (.16, 0, 0), (0, .24, 0), cloth(.78, .62, .36), cell=.3)      # the kitchen god
    # Water, grain and pickles along the back wall.
    for x, rj, h, lid in ((-.35, .27, .66, "wood"), (.28, .30, .74, "wood"), (.92, .24, .55, "red")): goods.jar(k, x, y0, -zi + .34, rj, h, goods.BROWN_GLAZE, lid)
    k.solid((-.65, y0, -zi), (1.2, y0 + .7, -zi + .62))
    goods.sack(k, 1.60, y0, -zi + .36, .24, .62, cloth(.52, .44, .31)); goods.sack(k, 2.12, y0, -zi + .33, .23, .55, cloth(.48, .41, .30)); k.solid((1.34, y0, -zi), (2.4, y0 + .55, -zi + .62))
    goods.shelves(k, 3.35, y0, -zi + .19, 1.5, 1.75, .34, 4, RAW.tinted(.55), "jars"); k.solid((2.58, y0, -zi), (4.12, y0 + 1.7, -zi + .38))
    # The table under the window, two stools, a basket of maize, a coat on a peg.
    goods.table(k, 3.0, y0, 1.35, 1.05, .72, .76, BROWN.tinted(.7)); goods.stool(k, 2.15, y0, 1.42, BROWN.tinted(.7)); goods.stool(k, 3.55, y0, .62, BROWN.tinted(.7))
    goods.bowls(k, 2.78, y0 + .76, 1.30, .065, 2, goods.WHITE_GLAZE); m.lathe((3.2, y0 + .76, 1.42), [(.055, 0), (.03, .02), (.018, .10), (.05, .13), (.052, .145), (0, .135)], IRON, n=12)
    goods.basket(k, 3.95, y0, -.95, .27, .34, COB, .5); goods.basket(k, 3.92, y0, -.30, .24, .28, None)
    with k.at(1.18, y0 + 1.62, zi - .03):                      # a straw hat on a peg, a sieve beside it
        for i in range(2): q = np.linspace(0, 2 * np.pi, 25); R = np.linspace(.02, .27, 7); m.grid(np.stack([np.stack([np.cos(q) * v, np.sin(q) * v, np.full(25, -.17 + .15 * v / .27 + .01)], 1) for v in R]), STRAW.tinted(.9), np.stack(np.broadcast_arrays(R[:, None] * 2, q[None] * .3), -1), flip=bool(i))
    with k.at(1.95, 0, 0, np.pi / 2): strings(k, -1.3, y0 + H - .08, 0, 5, .55, .17)
    k.lamp(3.2, y0 + 1.08, 1.30); k.lamp(-1.9, y0 + .75, -.95)
    # Out of doors: a jar, firewood under the eave, maize on the front.
    goods.jar(k, -3.75, 0, zf + .60, .28, .70, goods.BROWN_GLAZE, "wood"); k.solid((-4.03, 0, zf + .32), (-3.47, .7, zf + .88))
    strings(k, 3.55, y0 + 2.28, zf + .27, 6); strings(k, -1.05, y0 + 2.28, zf + .27, 3)
    k.room((-xi, y0, -zi), (xi, y0 + H, zi))
    k.box((-e, 0, -zf - .2), (e, y0 + H, -zf + .2)); k.box((-e - .2, 0, -zf), (-e + .2, y0 + H, zf)); k.box((e - .2, 0, -zf), (e + .2, y0 + H, zf))
    k.mark("bed", -3.2, hk, .65, np.pi / 2); k.mark("fire", -1.9, y0, -.95); k.mark("door", dx, y0, zf + .8); k.mark("stove", -1.9, y0, -.95, np.pi)


def mud_wall(k, L=4., h=1.95, t=.46):
    """Rammed earth between boards, a lift at a time, under a cap of straw and mud."""
    m, rng = k.m, k.rng
    top = lambda s: h + .05 * np.sin(np.asarray(s) * 2 * np.pi / L) + .03 * np.sin(np.asarray(s) * 4 * np.pi / L + 1)
    wall(k, (-L / 2, 0), (L / 2, 0), -.35, top, t, MUD, cell=.4, cap=MUD)
    for s in (1, -1):
        with k.at(0, 0, 0, 0 if s > 0 else np.pi): field_stones(k, L, -L / 2, L / 2, t / 2, .04, .24, 0)
    x = np.linspace(-L / 2, L / 2, 17); a = np.linspace(np.pi, 0, 7)
    P = np.stack([np.stack([np.full(7, q), h - .02 + .05 * np.sin(q * 2 * np.pi / L) + .20 * np.sin(a) + .03 * np.sin(q * 4 * np.pi / L + 1), np.cos(a) * (t / 2 + .11)], 1) for q in x])
    m.grid(P, STRAW.tinted(.62, .58, .52), np.stack([P[..., 0], np.broadcast_to(np.linspace(0, .9, 7), P.shape[:2])], -1), flip=True)
    shape = shape_of(lambda q: q.beam((0, 0, 0), (0, -1, 0), 1, 1, STRAW, up=(0, 0, 1), seg=1, end=.55, caps=(0, 1))); M = []
    for s in (1, -1):
        for q in np.arange(-L / 2 + .02, L / 2, .06):
            o = np.array([q + rng.normal(0, .02), h + .02 + .05 * np.sin(q * 2 * np.pi / L) + rng.normal(0, .015), s * (t / 2 + .07)]); d = unit(np.array([[rng.normal(0, .15), -1, s * rng.uniform(.2, .6)]]))[0]; u = unit(np.cross([1, 0, 0], d)[None])[0]
            M.append(np.stack([np.array([1, 0, 0]) * rng.uniform(.04, .08), -d * rng.uniform(.08, .20), u * .05, o], -1))
    m.stamp(shape, np.array(M), STRAW.tinted(.62, .58, .52), np.exp(rng.normal(-.05, .16, (len(M), 1))) * np.ones(3))
    k.box((-L / 2, 0, -t / 2), (L / 2, h - .06, t / 2))


def mud_corner(k, a=.34, h=2.02):
    k.m.block((-a, -.35, -a), (a, h, a), MUD, skip="y", cell=.35); k.solid((-a, -.35, -a), (a, h, a))
    P = [[(-a - .08, h - .03, a + .08), (a + .08, h - .03, a + .08)], [(-a * .3, h + .22, a * .3), (a * .3, h + .22, a * .3)]]
    for q in range(4):
        with k.at(0, 0, 0, q * np.pi / 2): k.m.grid(np.array(P).transpose(1, 0, 2), STRAW.tinted(.62, .58, .52), np.array([[[-a, 0], [-a * .3, .4]], [[a, 0], [a * .3, .4]]]))
    k.m.panel((-a * .3, h + .22, a * .3), (a * .6, 0, 0), (0, 0, -a * .6), STRAW.tinted(.62, .58, .52))


def farm_gate(k):
    """Two posts, a lintel and a cap of straw between ends of earth wall, with leaves of old boards."""
    m = k.m; g, H = 1.18, 2.12
    for s in (-1, 1):
        x0, x1 = sorted((s * (g + .16), s * 2.02)); m.block((x0, -.35, -.27), (x1, 2.05, .27), MUD, skip="y", cell=.4); k.solid((x0, -.35, -.27), (x1, 2.05, .27))
        with k.at(0, 0, 0, 0): field_stones(k, 1, x0, x1, .27, .04, .26)
        with k.at(0, 0, 0, np.pi): field_stones(k, 1, -x1, -x0, .27, .04, .26)
        m.box((s * g if s > 0 else -g - .17, -.2, -.13), (g + .17 if s > 0 else -g, H + .25, .13), RAW, bevel=.02, axis=1); k.solid((s * g, -.2, -.13), (s * (g + .17), H + .2, .13))
        m.tube((s * 1.5, 1.98, -.55), (s * 1.5, 2.02, .55), .06, .055, RAW, n=8)
    m.box((-g - .45, H, -.12), (g + .45, H + .2, .12), RAW, bevel=.02)
    f = Section(.0, [.36, .36], (.50, .62), H + .12); r = Roof("gable", 1.9, .72, f, Style(wood=RAW, rafter=RAW, dia=.05), m, rise=0); r.cz = 0
    for s in (1, -1):
        xs = np.linspace(-1.9, 1.9, 10); dd = np.linspace(.0, r.B, 4)
        P = np.stack([np.stack([np.full(4, x), f(dd) + .02, s * (r.B - dd)], 1) for x in xs]); m.grid(P, Look(BAMBOO, (.5, .42, .30)), np.stack(np.broadcast_arrays(xs[:, None], dd[None]), -1), n=r._down(P))
        for x in np.arange(-1.8, 1.85, .3): m.tube((x, float(f(.0)) - .01, s * r.B), (x, float(f(r.B)) - .02, 0), .03, .028, RAW, n=6, seg=1)
        for x in (-1.6, 1.6): m.tube((x, H + .1, s * .02), (x, float(f(r.B * .5)) - .03, s * .36), .035, .035, RAW, n=6, seg=1)
    thatch(k, 3.8, r, .05, courses=3)
    k.ramp(-1.9, 1.9, .72, 0, float(f(0)) + .1, float(f(r.B)) + .2, thick=.18); k.ramp(-1.9, 1.9, -.72, 0, float(f(0)) + .1, float(f(r.B)) + .2, thick=.18)
    k.door(0, .02, 0, 2 * g, H - .06, lambda k_, lw, h, s: plank_leaf(k_, lw, h, s, DOOR.tinted(.9, .88, .85), .05, ring=True, boards=5))
    k.mark("door", 0, 0, 1.2); k.mark("post", 1.6, 0, 1.0); k.mark("post", -1.6, 0, 1.0)
    for s in (-1, 1): k.box((s * 1.68 - .33, 0, -.27), (s * 1.68 + .33, 2.0, .27))


def field_shrine(k):
    """A stone box for the god of the soil: slabs on a plinth, a roof cut to look like tiles."""
    m, rng = k.m, k.rng; S = WEATHERED
    m.block((-.95, -.4, -.75), (.95, .30, .85), RUBBLE.tinted(.8), skip="y", cell=.3); m.box((-.85, .30, -.66), (.85, .42, .74), S, bevel=.03, seg=3)
    for s in (-1, 1): m.box((s * .62 - .09, .42, -.55), (s * .62 + .09, 1.28, .42), S, bevel=.02)
    m.box((-.62, .42, -.55), (.62, 1.28, -.40), S.tinted(.8), bevel=.01); m.box((-.78, 1.28, -.62), (.78, 1.42, .55), S, bevel=.025)
    for s in (-1, 1):
        with k.at(0, 0, 0, 0 if s > 0 else np.pi):
            a = np.linspace(-.95, .95, 33); q = np.linspace(0, 1, 6)
            P = np.stack([np.stack([np.full(6, x), 1.40 + .52 * (1 - q) ** 1.25 + .022 * np.cos(x * 33) + .05 * (abs(x) / .95) ** 3, -.03 + q * .80], 1) for x in a]); m.grid(P, S.tinted(.9), np.stack([P[..., 0], P[..., 2] * 1.3], -1), flip=True)
            m.panel((-.95, 1.36, .77), (1.9, 0, 0), (0, .06, 0), S)
    m.box((-.99, 1.88, -.07), (.99, 2.02, .07), S, bevel=.03)
    for s in (-1, 1):
        P = np.array([(s * .93, 1.38, .72), (s * .93, 1.38, -.72), (s * .93, 1.90, 0)]); m.add(P, np.tile([s, 0, 0], (3, 1)), P[:, [2, 1]], np.array([[0, 1, 2]] if s > 0 else [[0, 2, 1]]), S)
    # The old man himself, soot, a bowl of ash, a strip of red.
    with k.at(0, .42, -.22): m.lathe((0, 0, 0), [(.17, 0), (.20, .10), (.16, .28), (.10, .36), (.11, .44), (.085, .53), (0, .57)], S.tinted(.75, .70, .66), n=12)
    m.lathe((0, .42, .22), [(.07, 0), (.12, .06), (.13, .13), (.11, .12), (0, .10)], IRON, n=12)
    for i in range(5): m.tube((-.04 + i * .02, .53, .22), (-.05 + i * .025, .70 + .03 * (i % 2), .22), .003, .003, cloth(.40, .10, .06), n=4, seg=1)
    m.box((-.60, 1.16, .425), (.60, 1.27, .432), cloth(.55, .07, .05), seg=6)
    k.solid((-.95, -.4, -.75), (.95, .42, .85)); k.solid((-.78, .42, -.62), (.78, 1.9, .45)); k.box((-.7, .3, -.55), (.7, 1.6, .4)); k.mark("pray", 0, 0, 1.6, np.pi); k.mark("incense_", 0, .5, .22)


def levy_bar(k):
    """A pole on two trestles across a road, its end free to swing."""
    m = k.m; old = RAW.tinted(.8)
    for x in (-2.3, 2.1):
        for s in (-1, 1): m.tube((x - .12, -.1, s * .42), (x + .10, 1.12, -s * .10), .045, .04, old, n=7, seg=2)
        m.tube((x - .02, .42, -.26), (x - .02, .42, .26), .03, .03, old, n=6)
        k.solid((x - .16, 0, -.4), (x + .16, 1.0, .4))
    a = np.array([-2.9, .98, 0]); b = np.array([3.1, 1.0, 0])
    for i in range(10): p, q = a + (b - a) * i / 10, a + (b - a) * (i + 1) / 10; m.tube(p, q, .055 - .001 * i, .054 - .001 * i, cloth(.46, .07, .05) if i % 2 else Look(PLASTER, (.62, .56, .46)), n=9, seg=1, caps=(1, 1))
    k.solid((-2.9, .9, -.06), (3.1, 1.06, .06)); goods.lying_sack(k, -2.75, 0, 0, .8, .22, cloth(.45, .38, .27), 1.5)


def haystack(k):
    """Millet straw stacked round a pole, combed down so that rain runs off."""
    m, rng = k.m, k.rng
    prof = [(1.42, -.1), (1.50, .25), (1.56, .8), (1.42, 1.35), (1.02, 1.95), (.52, 2.45), (.16, 2.75), (0, 2.80)]
    m.lathe((0, 0, 0), prof, STRAW.tinted(.86), n=22, crease=80)
    shape = shape_of(lambda q: q.beam((0, 0, 0), (0, -1, 0), 1, 1, STRAW, up=(0, 0, 1), seg=1, end=.4, caps=(0, 1))); M = []
    R, Y = np.array(prof).T
    for _ in range(1500):
        y = rng.uniform(.05, 2.7); a = rng.uniform(0, 2 * np.pi); r = np.interp(y, Y, R) + .015; out = np.array([np.cos(a), 0, np.sin(a)]); side = np.array([-np.sin(a), 0, np.cos(a)])
        d = unit((np.array([0, -1, 0]) + out * (.15 + .55 * max(0, y - 1.2)) + side * rng.normal(0, .18))[None])[0]; u = unit(np.cross(side, d)[None])[0]
        M.append(np.stack([side * rng.uniform(.03, .09), -d * rng.uniform(.18, .42), u * .035, out * r + [0, y, 0]], -1))
    m.stamp(shape, np.array(M), STRAW, np.exp(rng.normal(-.06, .2, (len(M), 1))) * np.array([[1, .97, .92]]))
    m.tube((0, 2.6, 0), (.05, 3.25, 0), .04, .03, RAW, n=7)
    for a, b in ((0, .8), (.8, 1.6), (1.6, 2.4)): k.prism([(np.cos(q) * np.interp(a, Y, R), np.sin(q) * np.interp(a, Y, R)) for q in np.arange(8) * np.pi / 4], a, b)
    k.box((-.9, 0, -.9), (.9, 1.7, .9))


def corn_rack(k):
    """Maize in the husk, tied in pairs over rails to dry through the winter."""
    m, rng = k.m, k.rng; L = 1.7
    for x in (-L, 0, L):
        m.tube((x, -.2, 0), (x + rng.uniform(-.05, .05), 2.45, 0), .06, .05, RAW, n=8, seg=3); k.solid((x - .07, 0, -.07), (x + .07, 2.4, .07))
    for x in (-L, L): m.tube((x, 1.5, 0), (x * 1.0, -.1, -.8), .04, .04, RAW, n=6)
    shape = shape_of(lambda q: q.lathe((0, 0, 0), [(0, -1.), (.55, -.85), (1., -.3), (.95, .2), (.6, .8), (0, 1.)], COB, 7)); M = []; tone = []
    for j, y in enumerate((.72, 1.12, 1.52, 1.92, 2.3)):
        m.tube((-L - .2, y + .17, 0), (L + .2, y + .17 + rng.uniform(-.03, .03), 0), .028, .026, RAW, n=6, seg=5)
        for x in np.arange(-L - .1, L + .12, .058):
            for s in (-1, 1):
                a = rng.normal(0, .12); d = unit(np.array([[a, 1, -s * rng.uniform(.05, .3)]]))[0]; o = np.array([x + rng.normal(0, .012), y + rng.normal(0, .02), s * rng.uniform(.045, .10)])
                u = unit(np.cross(d, [0, 0, 1])[None])[0]; q = np.cross(u, d); w = rng.uniform(.021, .028); M.append(np.stack([u * w, d * rng.uniform(.085, .115), q * w, o], -1)); tone.append(np.array([1, rng.uniform(.78, 1.05), rng.uniform(.6, 1.)]) * rng.uniform(.7, 1.05))
    m.stamp(shape, np.array(M), COB, np.array(tone)); k.solid((-L - .2, .55, -.12), (L + .2, 2.45, .12))


def grave(k):
    """A mound of loess gone to grass, and a low stone with nothing left to read."""
    m, rng = k.m, k.rng
    a, q = np.meshgrid(np.linspace(0, 2 * np.pi, 33), np.linspace(0, 1, 9), indexing="ij")
    R = 1.55 * (1 - .06 * np.cos(2 * a)); h = 1.12 * (1 - q ** 2.1) ** .85 + .05 * noise(np.cos(a) * 3 * q + 9, np.sin(a) * 3 * q, 20, 1., 6) - .10 * (q > .97)
    P = np.stack([np.cos(a) * R * q, h, np.sin(a) * R * q * 1.12 - .3], -1); m.grid(P, TURF, P[..., [0, 2]], flip=False)
    shape = shape_of(lambda q: [q.panel((-.5, 0, 0), (1, 0, 0), (0, 1, .25), Look(THATCH)), q.panel((.5, 0, 0), (-1, 0, 0), (0, 1, .25), Look(THATCH))])
    shape = (shape[0], np.ones_like(shape[1]) * np.array([0, 1., 0]), *shape[2:]); M = []
    for _ in range(1300):
        i, j = rng.integers(0, 33), rng.integers(0, 9); u = rng.uniform(0, 6.28); w = rng.uniform(.008, .016); g = rng.uniform(.10, .30); o = P[i, j] + [rng.uniform(-.15, .15), -.04, rng.uniform(-.15, .15)]
        M.append(np.stack([np.array([np.cos(u), 0, -np.sin(u)]) * w, [rng.uniform(-.06, .06), g, rng.uniform(-.06, .06)], np.array([np.sin(u), 0, np.cos(u)]) * g, o], -1))
    m.stamp(shape, np.array(M), Look(THATCH, (.92, .82, .56), 0, .2), np.exp(rng.normal(-.1, .25, (len(M), 1))) * np.ones(3))
    with k.at(rng.uniform(-.05, .05), 0, 1.62, .06): m.box((-.29, -.3, -.08), (.29, .82, .07), WEATHERED.tinted(.85), bevel=.045, seg=4); m.box((-.45, -.2, .10), (.45, .13, .52), WEATHERED.tinted(.8), bevel=.03)
    k.prism([(np.cos(t) * 1.3, np.sin(t) * 1.4 - .3) for t in np.arange(8) * np.pi / 4], -.2, .55); k.prism([(np.cos(t) * .7, np.sin(t) * .75 - .3) for t in np.arange(8) * np.pi / 4], .5, 1.05); k.solid((-.3, 0, 1.54), (.3, .8, 1.7))


def grave_posts(k):
    """Five posts in a row for those who had no stone. Four are grey and lean.
    The one in the middle was cut this winter, and has a soldier's tag on it."""
    m, rng = k.m, k.rng
    for i, (x, h) in enumerate(((-1.9, .82), (-.95, .96), (0, 1.10), (.92, .74), (1.85, .90))):
        new = x == 0; look = RAW.tinted(1., .86, .66) if new else RAW.tinted(.62, .62, .62); tilt = (0, 0) if new else rng.uniform(-.09, .09, 2)
        a = np.array([x, -.3, 0]); b = np.array([x + tilt[0], h - .06, tilt[1]]); m.beam(a, b, .095, .085, look, bevel=.008, seg=3, up=(0, 0, 1), caps=(1, 0))
        t = b + unit((b - a)[None])[0] * .06
        m.beam(b, t, .095, .085, look, seg=1, up=(0, 0, 1), end=.35)                 # cut to a point so that rain runs off
        k.solid((x - .06, -.2, -.06), (x + .06, h, .06))
        for _ in range(5): r = rng.uniform(.05, .10); m.ball((x + rng.uniform(-.16, .16), .02, rng.uniform(-.14, .16)), r, RUBBLE, 7, 5, .7)
    red = cloth(.62, .03, .03); q = [(-.052, -.048), (.052, -.048), (.052, .048), (-.052, .048)]      # thread tied round the post
    for (ax, az), (bx, bz) in zip(q, q[1:] + q[:1]):
        for y in (.925, .932): m.tube((ax, y, az), (bx, y + .003, bz), .0022, .0022, red, n=5, seg=1)
    for x in (-.008, .012): m.tube((x, .93, .050), (.004, .862, .053), .0016, .0016, red, n=4, seg=1)
    m.box((-.010, .812, .050), (.018, .864, .0525), Look(METAL, (.95, .95, .98), .5, 0), bevel=.0006)


def kiln(k):
    """A brick kiln of the kind villages kept for tiles: a dome half sunk in
    the bank, one mouth to feed it, a stack, and what came out of it cracked."""
    m, rng = k.m, k.rng; B = GREY_BRICK.tinted(1., .82, .68)
    m.lathe((0, -.2, -.6), [(2.35, 0), (2.38, .9), (2.2, 1.6), (1.75, 2.25), (1.1, 2.7), (.45, 2.9), (0, 2.95)], MUD.tinted(.86, .8, .74), n=30, crease=60)
    for a, b, r in ((0, .9, 2.38), (.9, 1.6, 2.2), (1.6, 2.3, 1.7)): k.prism([(np.cos(q) * r, np.sin(q) * r - .6) for q in np.arange(10) * np.pi / 5], a - .2, b)
    wall(k, (-1.5, 1.75), (1.5, 1.75), -.3, 1.95, .55, B, holes=[(1.02, 1.98, -.3, 1.35, "arch")], cell=.4, cap=CUT_BRICK.tinted(1., .85, .72), ends=(1, 1))
    m.panel((-.5, -.1, 1.84), (1.0, 0, 0), (0, 1.5, 0), Look(PLASTER, (.012, .011, .010)), cell=.5); m.box((-.3, 1.36, 2.02), (.3, 1.7, 2.06), Look(PLASTER, (.05, .045, .04)), bevel=.01)      # soot
    for s in (-1, 1): m.block((s * 1.5, -.3, .9), (s * 1.95, 1.3, 2.0), B, skip="y", cell=.4); k.solid((s * 1.5, -.3, .9), (s * 1.95, 1.3, 2.0))
    m.block((-.32, 2.0, -2.5), (.32, 4.1, -1.9), B, skip="y", cell=.35); m.block((-.38, 4.0, -2.56), (.38, 4.16, -1.84), CUT_BRICK.tinted(1., .85, .72), cell=.35)
    brick = shape_of(lambda q: q.box((-.5, -.5, -.5), (.5, .5, .5), CUT_BRICK, seg=1)); M = []; tone = []
    for x0, z0, nx, ny, nz in ((2.7, 1.2, 4, 9, 3), (3.9, .9, 3, 5, 3)):
        for i in range(nx):
            for j in range(ny):
                for l in range(nz):
                    if j > ny - 3 and rng.random() < .3: continue
                    turn = (j % 2) * np.pi / 2; c, s = np.cos(turn), np.sin(turn); M.append(np.stack([np.array([c, 0, -s]) * .25, np.array([0, .06, 0]), np.array([s, 0, c]) * .12, [x0 + i * .27 + rng.normal(0, .008), .03 + j * .064, z0 + l * .27 + rng.normal(0, .008)]], -1)); tone.append(np.array([1., .84, .70]) * rng.uniform(.6, 1.05))
        k.solid((x0 - .15, 0, z0 - .15), (x0 + nx * .27, ny * .064, z0 + nz * .27))
    for _ in range(70): q_ = np.linalg.qr(rng.normal(size=(3, 3)) * [1, .35, 1] + np.eye(3) * .8)[0]; M.append(np.concatenate([q_ * np.array([.24, .06, .12]) * rng.uniform(.4, 1.), np.array([[rng.normal(2.6, .8)], [.03], [rng.normal(2.6, .5)]])], 1)); tone.append(np.array([1., .84, .70]) * rng.uniform(.5, 1.))
    m.stamp(brick, np.array(M), CUT_BRICK, np.array(tone)); goods.jar(k, -2.6, 0, 1.9, .32, .8); goods.jar(k, -3.1, 0, 1.3, .28, .7); k.solid((-3.4, 0, 1.0), (-2.3, .75, 2.2))
    k.box((-1.6, 0, -2), (1.6, 1.8, 1)); k.mark("fire", 0, 0, 2.4)


def landing(k):
    """Planks on posts from a bank down to the water, where the ferry ties up. +Z is out over the water."""
    m, rng = k.m, k.rng; old = RAW.tinted(.70, .66, .62); f = lambda z: np.interp(z, [-1.2, .2, 3.2, 5.2], [.03, .05, -.72, -.74])
    for z in (.1, 1.7, 3.3, 5.1):
        for s in (-1, 1): m.tube((s * 1.05, -2.7, z), (s * 1.02, float(f(z)) + (.75 if z > 3 else -.03), z), .085, .075, old, n=9, seg=4); 
        m.tube((-1.3, float(f(z)) - .12, z), (1.3, float(f(z)) - .12, z), .07, .065, old, n=8)
    for i, z in enumerate(np.arange(-1.1, 5.2, .235)):
        if i == 17: continue
        j = rng.uniform(-.07, .07, 2); m.beam((-1.22 + j[0], float(f(z)) - .02, z), (1.22 + j[1], float(f(z)) - .02 + rng.uniform(-.008, .008), z), .22, .045, Look(PLANKS, (.70, .66, .62), 0, .25), seg=3)
    m.sweep(np.stack([np.full(9, 1.03), -.10 - .12 * np.sin(np.linspace(0, np.pi, 9)), np.linspace(3.3, 5.1, 9)], 1), [(-.014, -.014), (.014, -.014), (.014, .014), (-.014, .014)], STRAW.tinted(.8))
    k.ramp(-1.22, 1.22, -1.2, .2, .0, .05, thick=.12); k.ramp(-1.22, 1.22, .2, 3.2, .05, -.72, thick=.12); k.solid((-1.22, -.86, 3.2), (1.22, -.73, 5.25))
    for z in (3.3, 5.1):
        for s in (-1, 1): k.solid((s * 1.05 - .08, -.8, z - .08), (s * 1.05 + .08, .02, z + .08))
    m.tube((1.9, -.3, -.9), (1.86, .72, -.9), .11, .10, old, n=10); k.solid((1.78, 0, -1.0), (2.0, .72, -.8))


def ragged(rng, L, lo, hi, n=14):
    """A broken top for a wall of length L."""
    s = np.linspace(0, L, n); h = np.clip(np.interp(s, np.linspace(0, L, 5), rng.uniform(lo, hi, 5)) + rng.normal(0, .12, n), lo * .8, hi); h = np.round(h / .07) * .07
    return lambda q: np.interp(np.asarray(q, float), s, h)


def ruin(k):
    """What is left of a mountain shrine 7 m by 5: plinth, walls to the knee or
    the shoulder, two columns with their beam, and a stone Buddha who stayed."""
    m, rng = k.m, k.rng; y0 = .42; W, D = 3.6, 2.6; B = GREY_BRICK.tinted(.92, .90, .86)
    m.block((-W - .5, -.5, -D - .4), (W + .5, y0 - .02, D + .5), RUBBLE.tinted(.82), skip="yY", cell=.4); m.panel((-W - .5, y0, D + .5), (2 * W + 1, 0, 0), (0, 0, -2 * D - .9), YARD.tinted(.78, .76, .70), cell=.5)
    k.solid((-W - .5, -.5, -D - .4), (W + .5, y0, D + .5))
    for i in range(3): m.box((-1.3 + .03 * i, -.1 + .15 * i, D + .5 + .30 * (2 - i)), (1.3, .02 + .15 * i, D + .82 + .30 * (2 - i)), SLAB.tinted(.9), bevel=.02, seg=4)
    k.ramp(-1.35, 1.35, D + 1.55, D + .45, 0, y0, under=-.4)
    wall(k, (W, -D), (-W, -D), y0 - .1, ragged(rng, 2 * W, 1.5, 2.6), .42, B, OLD_LIME.tinted(.55, .50, .44), cell=.35, cap=CUT_BRICK.tinted(.7), ends=(1, 1))
    wall(k, (-W, -D), (-W, D), y0 - .1, ragged(rng, 2 * D, .7, 2.1), .42, B, OLD_LIME.tinted(.55, .50, .44), cell=.35, cap=CUT_BRICK.tinted(.7), ends=(1, 1))
    wall(k, (W, 1.4), (W, -D), y0 - .1, ragged(rng, D + 1.4, .4, 1.7), .42, B, OLD_LIME.tinted(.55, .50, .44), cell=.35, cap=CUT_BRICK.tinted(.7), ends=(1, 1))
    wall(k, (-W, D), (-1.9, D), y0 - .1, ragged(rng, W - 1.9, .3, .9), .42, B, B, cell=.35, cap=CUT_BRICK.tinted(.7), ends=(1, 1))
    old = Look(TIMBER, (.60, .50, .44), 0, .14)
    for x, h in ((-1.6, 2.95), (1.6, 2.95)): m.tube((x, y0 - .02, .9), (x + .04, y0 + h, .92), .15, .135, old, n=14, seg=6); m.lathe((x, y0, .9), [(.27, 0), (.27, .08), (.2, .13)], DRUM, n=14); k.solid((x - .14, y0, .76), (x + .14, y0 + h, 1.04))
    m.box((-2.2, y0 + 2.95, .80), (2.0, y0 + 3.2, 1.02), old, bevel=.02, seg=5)
    m.beam((1.6, y0 + 3.05, .95), (1.95, y0 + .25, -2.2), .19, .23, old, bevel=.02, seg=6); m.beam((-2.7, y0 + .13, 1.9), (.6, y0 + .16, 2.35), .2, .22, old, bevel=.02, seg=6); k.solid((-2.7, y0, 1.85), (.6, y0 + .25, 2.4))
    for i in range(9): x = rng.uniform(1.0, 3.2); m.tube((x, y0 + .1 + .03 * i, rng.uniform(-2.2, -1.2)), (x + rng.uniform(-.8, .8), y0 + .12 + .02 * i, rng.uniform(.2, 1.2)), .05, .045, RAW.tinted(.7), n=7, seg=2)
    # Altar and image.
    m.block((-1.25, y0, -2.35), (1.25, y0 + .62, -1.35), RUBBLE.tinted(.8), skip="y", cell=.3); m.box((-1.35, y0 + .62, -2.38), (1.35, y0 + .74, -1.25), WEATHERED.tinted(.85), bevel=.025, seg=5); k.solid((-1.35, y0, -2.38), (1.35, y0 + .74, -1.25))
    n0 = len(m.parts); 
    with k.at(0, y0 + .74, -1.82): buddha(k, 0, 0, 0, .62)
    for part in range(n0, len(m.parts)):              # its gold went long ago
        p, n, uv, s_, f_, c, tri = m.parts[part]; g = c[:, :3] @ np.array([.3, .5, .2]); m.parts[part] = (p, n, uv, np.full_like(s_, ROCK), f_ * 0, np.concatenate([np.clip(.42 + .5 * g[:, None], 0, .8) * np.array([1., .97, .9]), c[:, 3:]], 1).astype(c.dtype), tri)
    m.lathe((.75, y0 + .74, -1.5), [(.08, 0), (.13, .07), (.14, .15), (.12, .14), (0, .11)], IRON, n=12)
    # Bricks and tiles where they fell.
    brick = shape_of(lambda q: q.box((-.5, -.5, -.5), (.5, .5, .5), CUT_BRICK, seg=1)); M = []; tone = []
    for _ in range(330):
        side = rng.integers(3); o = np.array([[rng.normal(W + .1, .7), 0, rng.uniform(-D, D)], [rng.uniform(-W, W), 0, rng.normal(-D + .3, .35)], [rng.normal(-W + .3, .45), 0, rng.uniform(-D, D)]][side]); on = abs(o[0]) < W + .5 and abs(o[2]) < D + .4
        o[1] = (y0 if on else .02) + .03 + abs(rng.normal(0, .07)); q_ = np.linalg.qr(rng.normal(size=(3, 3)) * [1, .35, 1] + np.eye(3) * .8)[0]; M.append(np.concatenate([q_ * np.array([.26, .06, .13]) * rng.uniform(.5, 1.05), o[:, None]], 1)); tone.append(np.ones(3) * rng.uniform(.45, .95))
    m.stamp(brick, np.array(M), CUT_BRICK, np.array(tone))
    k.box((-W, 0, -D - .2), (W, 1.6, -D + .2)); k.mark("pray", 0, y0, -.6, np.pi); k.mark("seat", -2.4, y0, -.4, np.pi / 2)


def cave(k):
    """A half-cave under a bed of limestone: 5 m wide, 5 deep, a man and a half
    high at the lip and dry at the back. The hill is laid against its shell."""
    m, rng = k.m, k.rng; W, D, H = 2.7, 5.2, 3.0; Z1 = 2.6
    n1 = lambda x, y, s: .30 * noise(x * .2 + 40, y * .8 + 40, 40, 1., s) + .15 * noise(x * .5 + 40, y * 2 + 60, 40, 1., s + 1) + .06 * noise(x * 1.3 + 40, y * 5.2 + 80, 40, 1., s + 2)
    arch = lambda A: (np.sign(np.cos(A)) * np.abs(np.cos(A)) ** .72, np.clip(np.sin(A), 0, 1) ** .62)
    # The inside: rings from the lip to the back, each a low arch, smaller as it goes in.
    A, Q = np.meshgrid(np.linspace(0, np.pi, 57), np.linspace(-.12, 1, 37), indexing="ij")
    s = np.where(Q < .75, 1 - .22 * Q / .75, .78 * np.sqrt(np.clip(1 - ((Q - .75) / .27) ** 2, .02, 1)))
    c, h = arch(A); rough = n1(A * W * 1.3, Q * D, 5) * 1.5
    X = c * W * s + -c * rough * h; Y = -.25 + (H + .25) * h * (.55 + .45 * s) - h * rough; Z = Z1 - Q * D + .4 * rough
    P = np.stack([X, Y, Z], -1); soot = np.clip(1 - .55 * np.exp(-((Z - .6) / 1.3) ** 2) * h, .3, 1)[..., None] * (1 - .35 * Q[..., None])
    m.grid(P, WEATHERED, np.stack([A * W * .9, Q * D], -1), flip=False, tint=np.broadcast_to(soot, P.shape))
    U, V = np.meshgrid(np.linspace(-2.6, 2.6, 25), np.linspace(-.4, 3.1, 19), indexing="ij"); rough = n1(U + 30, V * 1.4, 15) * 1.3
    P = np.stack([U, V, Z1 - D * .93 + rough - .10 * np.abs(U)], -1); m.grid(P, WEATHERED.tinted(.62), np.stack([U, V], -1), flip=False)
    # The rock over it: a shell from the lip up and back, with an overhanging brow.
    A, V = np.meshgrid(np.linspace(-.12, np.pi + .12, 73), np.linspace(0, 1, 37), indexing="ij"); c, h = arch(A)
    rough = n1(A * W * 1.6 + 9, V * 5, 7) * 2.2 * np.interp(V, [0, .1, 1], [.35, 1, 1]); step = np.round(V * 9 + rough) * .10        # beds stand back from one another
    grow = 1 + np.interp(V, [0, .12, .4, 1], [-.01, .20, .58, .95]) + .12 * rough; Zs = Z1 + np.interp(V, [0, .12, .35, 1], [0, .34, .10, -3.6]) + .6 * rough + .7 * h ** 2 * np.interp(V, [0, .15, .4, 1], [0, .8, .3, 0])
    P = np.stack([c * W * grow, -.5 + (H + .5) * h * (np.interp(V, [0, .12, .4, 1], [1, 1.10, 1.36, 1.48]) + .10 * rough) - .6 * V * (h < .05), Zs], -1)
    beds = .74 + .42 * noise(P[..., 1] * 1.1 + 20, P[..., 0] * .3 + P[..., 2] * .3 + 20, 40, 1., 12); m.grid(P, WEATHERED, np.stack([A * W * 1.3, V * 4.2], -1), flip=True, tint=np.broadcast_to(beds[..., None], P.shape))
    m.grid(P, WEATHERED.tinted(.55), np.stack([A * W * 1.3, V * 4.2], -1), flip=False)          # its underside, where the two do not meet
    X, Z = np.meshgrid(np.linspace(-W, W, 13), np.linspace(Z1 + .6, Z1 - D + .2, 13), indexing="ij"); P = np.stack([X, .02 + .05 * n1(X * 2 + 5, Z * 2, 9), Z], -1); m.grid(P, SOIL.tinted(.72), P[..., [0, 2]], flip=False)
    # Fallen blocks at the sides, and an old fire.
    for x, z, r in ((-2.5, 2.7, .55), (2.6, 2.4, .62), (2.2, 3.0, .32), (-2.0, 3.2, .26), (-2.1, -1.2, .4), (1.9, -1.5, .33)):
        with k.at(x, r * .3, z, rng.uniform(0, 6)): m.box((-r, -r * .7, -r * .8), (r, r * .6, r * .8), WEATHERED.tinted(rng.uniform(.75, 1.)), bevel=r * .28, seg=3, ease=True)
        k.solid((x - r * .8, 0, z - r * .7), (x + r * .8, r * .8, z + r * .7))
    for i in range(9): t = i * .7; m.ball((.8 + .32 * np.sin(t), .05, .9 + .32 * np.cos(t)), .08 + .02 * (i % 3), RUBBLE, 7, 5, .8)
    m.lathe((.8, .035, .9), [(.27, 0), (.1, .025), (0, .03)], Look(PLASTER, (.10, .095, .09)), n=12)
    # Contact: floor, sides, back, roof, in slabs a body cannot get between.
    k.solid((-W - 1.6, -.6, Z1 - D - .8), (W + 1.6, .0, Z1 + .2))
    for s in (-1, 1): k.hull(np.array([(s * 2.35, -.2, Z1), (s * 4.4, -.2, Z1), (s * 4.4, -.2, Z1 - D - .6), (s * 1.75, -.2, Z1 - D * .85)]), np.array([(s * 1.95, 2.5, Z1), (s * 3.6, 3.2, Z1), (s * 3.6, 3.2, Z1 - D - .6), (s * 1.35, 2.2, Z1 - D * .85)]))
    k.solid((-2.6, -.2, Z1 - D - .9), (2.6, 3.2, Z1 - D + .35)); k.ramp(-3.4, 3.4, Z1 - D - .6, Z1 + .3, 2.55, 2.85, thick=None, under=None) if False else k.hull(np.array([(-3.4, 2.15, Z1 - D - .6), (3.4, 2.15, Z1 - D - .6), (3.4, 2.75, Z1 + .2), (-3.4, 2.75, Z1 + .2)]), np.array([(-3.0, 3.6, Z1 - D - .6), (3.0, 3.6, Z1 - D - .6), (3.0, 3.9, Z1 + .2), (-3.0, 3.9, Z1 + .2)]))
    k.room((-1.9, 0, Z1 - D + .4), (1.9, 2.2, Z1 - .4)); k.lamp(.8, .7, .9); k.mark("bed", -1.0, .05, -1.2, np.pi / 2); k.mark("fire", .8, 0, .9)
    k.box((-2.6, 0, Z1 - D - .9), (2.6, 3.0, Z1 - D)); 
