"""The inner parts of a palace: halls one can walk into, side rooms in rows,
doors in red walls, a drain under the wall, and a tower to see it all from.

Numbers, and where they come from. Checked online on 25 December 2026 unless a
line says otherwise:

  The palace in Beijing is 961 by 753 m, in a moat 52 m wide; its wall is told
    of as 7.9 m high and as about ten (Wikipedia "Forbidden City", the Palace
    Museum in govt.chinadaily.com.cn, 16 August 2019). Ours: 247 by 197 m
    over its walls, a tenth of the ground, a moat of 12 m, walls of 10 m.
  Three halls of state stand one behind another on white terraces, the private
    rooms behind them; from the 18th century the Emperor lived in a smaller
    hall to the west of the middle line (wikiwand.com, "Hall of Mental
    Cultivation").
  Rain runs through ditches into a stream and from there under the wall into
    the moat (travelchinaguide.com, "Drainage System"). That is the way in by
    water. The width of those openings was not found.
  Behind the palace in Beijing stands a hill made of what the moat gave. Here
    a tower of brick does its work, 24 m to its floor. INVENTED.
"""
import numpy as np

import goods
from halls import stair
from houses import gable_roof, gable_solid, style_of
from looks import *
from mesh import METAL, PLASTER, TIMBER, Look, unit
from palace import RED_COL, beams, bracket_row, fill_leaves, four, gate_leaf, hip_roof, stations, sumeru
from parts import *
from roof import Style
from walls import BLOCK, WALK, crenels

TYPES = ["palace_hall", "palace_rooms", "palace_row", "palace_door", "sky_tower", "drain_wall", "drain_cover", "drain_steps"]

RED_FACE = Look(PLASTER, (.60, .115, .075), 0, .04)
INNER = Look(PLASTER, (.70, .58, .40), 0, .04)
GOLDEN = dict(tile=YELLOW_TILE, end=YELLOW_END, ridge=YELLOW_RIDGE, pitch=.48, barrel=.130, length=2.0, pan=2.2, arcs=2, round=8, fine=False, plainest=True, gap=3.2, ridge_h=.46, ridge_w=.28)
WATER = -1.1


def great(k, w, d, name, inside):
    """A hall on a white terrace, a porch before it, a door in its back."""
    m = k.m; y0, H, D = 1.5, 4.3, .40; A, B = w / 2 - 1.7, d / 2 - 1.8; zf = B - 2.0; col, bm = RED_COL, RED_BEAM.tinted(.8); yt = y0 + H
    k.open = True
    sumeru(k, -w / 2, w / 2, -d / 2, d / 2, 0, y0 - .12, MARBLE)
    for yaw in range(4):
        with k.at(0, 0, 0, yaw * np.pi / 2):
            h, z = (w / 2, d / 2) if yaw % 2 == 0 else (d / 2, w / 2); kerb(k, -h, h - .5, z + .02, y0, .5, .13, MARBLE, 4.)
            if yaw % 2 == 0:
                for s in (-1, 1): p, q = sorted((s * 2.6, s * (h - .15))); stone_rail(k, (p, z - .16), (q, z - .16), y0, MARBLE, step=3.4, ends=(1, 1), plain=True)
            else: stone_rail(k, (-h + .15, z - .16), (h - .15, z - .16), y0, MARBLE, step=3.4, ends=(0, 0), plain=True)
    m.panel((-w / 2 + .4, y0 - .006, d / 2 - .4), (w - .8, 0, 0), (0, 0, -d + .8), PAVING, cell=1.3); k.solid((-w / 2, -.1, -d / 2), (w / 2, y0, d / 2))
    for yaw in (0, np.pi):
        with k.at(0, 0, 0, yaw): steps(k, 0, d / 2, y0, 4.4, look=MARBLE)
    X = [-A, -A * .62, -2.5, 2.5, A * .62, A]
    for x in X:
        column(k, x, y0, yt, B, D, col, base=.24, n=10)
        for z in (zf, -B): column(k, x, y0, yt, z, D * .9, col, base=.2, n=7, solid=False)
    res = {}
    def fr(i, h, z):
        c = X if i % 2 == 0 else [-B, zf, B] if i == 1 else [-B, -zf, B]
        beams(k, c, z, yt, .44, .26, bm, i, nose=.35)
        res[0] = bracket_row(k, h, z, yt + .12, .10, 0, BLUE.tinted(.85), GREEN.tinted(.85), CREAM.tinted(.7), 1, xs=stations(c, 3.8), wall_look=RED_BEAM, beam=.12)
    four(k, A, B, fr)
    rise, o = res[0]
    st = Style(wood=bm, fly=GREEN.tinted(.7), rafter=GREEN.tinted(.55), edge=VERMILION, dia=.12, **GOLDEN)
    r = hip_roof(k, A + o, B + o, yt + .12 + rise, 1.25, (.52, .74, .98), st, "hipgable", A + o + 1.25 - 2.0, beasts=3)
    for s in (-1, 1): r.gable_end(s, RED_BEAM.tinted(.6), VERMILION); r.verge(s, tails=False)
    # Walls: brick under red plaster at the back and the sides, leaves in front.
    L = A - .1
    wall(k, (L, -B), (-L, -B), y0, yt, .5, RED_FACE, INNER, holes=[(L - 1.1, L + 1.1, y0, y0 + 2.7)], foot=(y0 + .9, .05, SLAB), jamb=OXBLOOD)
    k.door(0, y0, -B, 2.18, 2.68, lambda k_, lw, h, s: plank_leaf(k_, lw, h - .02, s, OXBLOOD, .08, studs=4, boards=4), yaw=np.pi)
    for s in (1, -1): a, b = (s * L, s * zf if s > 0 else -B), (s * L, -B if s > 0 else zf); wall(k, a, b, y0, yt, .5, RED_FACE, INNER, foot=(y0 + .9, .05, SLAB))
    for i, (a, b) in enumerate(zip(X[:-1], X[1:])): fill_leaves(k, a + .2, b - .2, y0, zf, 2.9, yt - .44, "grid", col, GOLD.tinted(.8), door=i in (0, 2, 4), n=4 if i != 2 else 6)
    m.panel((-A, yt + .02, -B), (2 * A, 0, 0), (0, 0, B + zf), GREEN.tinted(.35)); m.panel((-A, yt + .02, zf), (2 * A, 0, 0), (0, 0, B - zf), GREEN.tinted(.35))
    for x in X[1:-1]: m.box((x - .13, yt - .34, -B), (x + .13, yt + .02, zf), bm, skip="zZY", seg=3)
    k.box((-A, 0, -B - .25), (A, yt, -B + .25)); k.box((-w / 2, 0, -d / 2), (w / 2, y0, d / 2))
    for s in (-1, 1): k.box((s * A - .25, y0, -B), (s * A + .25, yt, zf))
    sign(k, 0, yt + .5, B + o + .2, 2.2, .8, name, Look(PLASTER, (.03, .09, .28), .2), GOLD, tilt=.22)
    for x in (X[2], X[3]): lantern(k, x, yt - .1, B + .7, .26, .6, "palace", drop=.4)
    k.room((-L, y0, -B + .2), (L, yt, zf - .1)); k.lamp(-A * .55, y0 + 3., -.6); k.lamp(A * .55, y0 + 3., -.6); k.lamp(0, y0 + 3., -1.6)
    inside(k, y0, A - .4, -B + .3, zf - .3)
    for s in (-1, 1): k.mark("post", s * 3.2, y0, B - .8)
    k.mark("door", 0, y0, B + .3)


def carpet(k, x0, x1, z0, z1, y, col=(.42, .07, .05)):
    k.m.panel((x0, y + .012, z1), (x1 - x0, 0, 0), (0, 0, z0 - z1), cloth(*col), cell=1.2)
    for a, b, c, d in ((x0, z0, x1, z0 + .16), (x0, z1 - .16, x1, z1), (x0, z0, x0 + .16, z1), (x1 - .16, z0, x1, z1)): k.m.panel((a, y + .016, d), (c - a, 0, 0), (0, 0, b - d), GOLD.tinted(.6))


def screen(k, x, z, w, h, y, look=(.10, .22, .26), yaw=0., n=4):
    """A folding screen, its leaves at small angles to one another."""
    with k.at(x, y, z, yaw):
        lw = w / n
        for i in range(n):
            s = .12 * (1 if i % 2 else -1); a = -w / 2 + lw * i
            k.m.beam((a, .05, -s), (a + lw, .05, s), .05, .08, LACQUER_); k.m.beam((a, h, -s), (a + lw, h, s), .05, .08, LACQUER_)
            for q, c in ((a, -s), (a + lw, s)): k.m.beam((q, 0, c), (q, h + .06, c), .06, .06, LACQUER_)
            for e in (1, -1): p = np.array([[(a, .08, -s + e * .012), (a, h - .04, -s + e * .012)], [(a + lw, .08, s + e * .012), (a + lw, h - .04, s + e * .012)]]); k.m.grid(p, cloth(*look), np.array([[(0, 0), (0, h)], [(lw, 0), (lw, h)]]), n=np.array([0, 0, 1. * e]))
        k.solid((-w / 2, 0, -.14), (w / 2, h, .14))


LACQUER_ = Look(TIMBER, (.16, .05, .035), .5)


def hangings(k, y, a, z0, col):
    """Long silks on the back wall, a gold band at head and foot."""
    for x in (-a + 5.6, -4.2, 4.6, a - .9, a - 6.6):
        k.m.panel((x - .55, y + .9, z0 + .02), (1.1, 0, 0), (0, 2.6, 0), cloth(*col), cell=1.2)
        for q in (y + .9, y + 3.38): k.m.panel((x - .6, q, z0 + .03), (1.2, 0, 0), (0, .14, 0), GOLD.tinted(.55))
        k.m.panel((x - .28, y + 1.9, z0 + .03), (.56, 0, 0), (0, .56, 0), GOLD.tinted(.35))


def audience(k, y, a, z0, z1):
    """Where ministers are heard: a dais, a chair, a screen behind it, desks for those who write it down."""
    m = k.m; carpet(k, -1.6, 1.6, z0 + 2.4, z1, y)
    m.block((-3.2, y, z0 + 1.0), (3.2, y + .5, z0 + 3.4), LACQUER_, skip="y", cell=1.); k.ramp(-1.2, 1.2, z0 + 4.2, z0 + 3.4, y, y + .5, under=y - .05); k.solid((-3.2, y, z0 + 1.0), (3.2, y + .5, z0 + 3.4))
    for i in range(3): m.box((-1.2, y, z0 + 3.4 + .27 * i), (1.2, y + .5 - .165 * i, z0 + 3.67 + .27 * i), LACQUER_, bevel=.012, skip="y")
    screen(k, 0, z0 + 1.35, 4.6, 2.3, y + .5, (.62, .46, .12), n=5)
    m.box((-.75, y + .5, z0 + 1.8), (.75, y + .98, z0 + 2.5), GOLD.tinted(.55), bevel=.03); m.box((-.75, y + .98, z0 + 1.8), (.75, y + 1.75, z0 + 1.92), GOLD.tinted(.6), bevel=.03)
    for s in (-1, 1): m.box((s * .72 - .06, y + .98, z0 + 1.85), (s * .72 + .06, y + 1.3, z0 + 2.45), GOLD.tinted(.6), bevel=.02)
    k.solid((-.8, y + .5, z0 + 1.8), (.8, y + 1.7, z0 + 2.5)); k.mark("throne", 0, y + .98, z0 + 2.2)
    for s in (-1, 1):
        goods.table(k, s * (a - 3.0), y, z0 + 2.2, 2.0, .8, look=DARK); goods.books(k, s * (a - 3.4), y + .8, z0 + 2.2, 6); goods.stool(k, s * (a - 3.0), y, z0 + 1.4)
        m.lathe((s * 4.4, y, z1 - 1.2), [(.30, 0), (.34, .1), (.16, .22), (.14, .5), (.34, .72), (.36, .95), (.30, 1.0)], BRASS, n=14); k.solid((s * 4.4 - .3, y, z1 - 1.5), (s * 4.4 + .3, y + 1., z1 - .9))
    hangings(k, y, a, z0, (.36, .07, .05)); lantern(k, -a * .45, y + 3.7, -.8, .26, .55, "palace", drop=.3); lantern(k, a * .45, y + 3.7, -.8, .26, .55, "palace", drop=.3)
    k.mark("chest", a - .8, y, z1 - 1.0, -np.pi / 2); k.mark("post", 5.6, y, z0 + 3.6)


def private(k, y, a, z0, z1):
    """Where one man sleeps, reads and cannot be alone: bed to the west, desk to the east, a screen for whoever listens."""
    m = k.m; carpet(k, -a + .6, -a + 6.6, z0 + .6, z1 - .5, y, (.10, .17, .28)); carpet(k, a - 6.4, a - .8, z0 + .8, z1 - .6, y)
    # The bed is a small room: posts, a roof of cloth, curtains tied back.
    x, z = -a + 2.6, z0 + 1.4; w, d = 3.0, 2.0
    m.block((x - w / 2, y, z - d / 2), (x + w / 2, y + .5, z + d / 2), LACQUER_, skip="y", cell=.8); k.solid((x - w / 2, y, z - d / 2), (x + w / 2, y + .62, z + d / 2)); m.box((x - w / 2 + .08, y + .5, z - d / 2 + .08), (x + w / 2 - .08, y + .62, z + d / 2 - .06), cloth(.62, .50, .16), bevel=.04)
    m.box((x - w / 2 + .15, y + .62, z - .55), (x - w / 2 + .6, y + .74, z + .55), cloth(.50, .09, .07), bevel=.05)
    for sx in (-1, 1):
        for sz in (-1, 1): m.box((x + sx * (w / 2 - .05) - .05, y + .5, z + sz * (d / 2 - .05) - .05), (x + sx * (w / 2 - .05) + .05, y + 2.7, z + sz * (d / 2 - .05) + .05), LACQUER_)
        X, Y = np.meshgrid(np.linspace(0, .7, 9), np.linspace(y + .55, y + 2.6, 4), indexing="ij"); P = np.stack([x + sx * (w / 2 - .06) - sx * X, Y, z + d / 2 + .03 * np.sin(X * 18)], -1)
        for e in (1, -1): m.grid(P + (0, 0, e * .006), cloth(.55, .40, .12), np.stack([X, Y], -1), n=np.array([0, 0, 1. * e]))
    m.box((x - w / 2 - .1, y + 2.68, z - d / 2 - .1), (x + w / 2 + .1, y + 2.86, z + d / 2 + .1), GOLD.tinted(.45), bevel=.03); k.mark("bed", x, y + .62, z, 0)
    screen(k, -a + 6.2, z0 + 1.5, 2.4, 2.1, y, (.14, .24, .20), yaw=np.pi / 2, n=3)
    goods.table(k, a - 3.4, y, z0 + 2.0, 2.4, .95, look=DARK); goods.books(k, a - 4.2, y + .8, z0 + 2.0, 5); goods.books(k, a - 2.8, y + .8, z0 + 1.9, 8); goods.stool(k, a - 3.4, y, z0 + 1.1)
    goods.shelves(k, a - 3.4, y, z0 + .05, 2.4, 2.3, fill="bowls", look=DARK)
    goods.table(k, 3.2, y, z0 + 1.6, 1.3, .9, look=DARK); m.lathe((3.2, y + .8, z0 + 1.6), [(.14, 0), (.17, .05), (.08, .12), (.17, .22), (.15, .32), (0, .33)], BRASS, n=12)
    carpet(k, -2.6, 3.0, z0 + 3.4, z1 - .5, y, (.30, .22, .10)); hangings(k, y, a, z0, (.10, .20, .26))
    for x in (-3.6, 5.2):                                          # stands with candles
        m.lathe((x, y, z1 - .9), [(.22, 0), (.20, .05), (.04, .10), (.035, 1.35), (.16, 1.42), (.16, 1.46), (0, 1.47)], BRASS, n=10); m.tube((x, y + 1.46, z1 - .9), (x, y + 1.72, z1 - .9), .035, .03, cloth(.62, .16, .10), n=6)
    lantern(k, -a * .45, y + 3.7, -.8, .26, .55, "palace", drop=.3); lantern(k, a * .45, y + 3.7, -.8, .26, .55, "palace", drop=.3)
    k.mark("desk", a - 3.4, y, z0 + 2.8, np.pi); k.mark("chest", -a + .7, y, z1 - 1.0, np.pi / 2); k.mark("seat", 2.0, y, z0 + 1.6, np.pi / 2)


def palace_hall(k): great(k, 26., 15., "太和", audience)
def palace_rooms(k): great(k, 26., 15., "天安", private)


def palace_row(k, w=24., d=6.6):
    """Side rooms, five in a row, for clerks, eunuchs, guests and guards. One long room behind three doors."""
    m = k.m; y0, H = .45, 2.9; zf = d / 2 - .8; zb = -d / 2 + .25; e = w / 2 - .25; yt = y0 + H; col = RED_COL.tinted(.9); k.open = True
    st = Style(wood=col, fly=GREEN.tinted(.6), rafter=GREEN.tinted(.5), edge=OXBLOOD, dia=.09, **GOLDEN)
    r = gable_roof(k, w, zf, .72, -d / 2 - .25, yt + .13 + .105, st, raises=(.46, .58)); r.clear = e
    r.tiles(); r.main_ridge(w / 2 - .05); gable_solid(k, r, n=3); r.verge(1, False); r.verge(-1, False)
    m.block((-w / 2, 0, -d / 2), (w / 2, y0, d / 2), SLAB, skip="y", cell=1.1); k.solid((-w / 2, -.1, -d / 2), (w / 2, y0, d / 2)); k.ramp(-w / 2, w / 2, d / 2 + .75, d / 2, 0, y0, under=-.1); m.block((-w / 2 + .5, 0, d / 2), (w / 2 - .5, y0 / 2, d / 2 + .4), SLAB, skip="zy", cell=1.1)
    wall(k, (w / 2, zb), (-w / 2, zb), 0, yt + .3, .5, RED_FACE, INNER, foot=(.9, .04, SLAB))
    top = lambda z: r.f(r.B - np.abs(z - r.cz)) - .07
    for s in (1, -1): a, b, T = ((s * e, zf + .3), (s * e, -d / 2), lambda q: top(zf + .3 - q)) if s > 0 else ((s * e, -d / 2), (s * e, zf + .3), lambda q: top(-d / 2 + q)); wall(k, a, b, 0, T, .5, RED_FACE, INNER, ends=(1, 1), foot=(.9, .04, SLAB))
    X = np.linspace(-w / 2 + .6, w / 2 - .6, 6)
    for x in X: column(k, x, y0, yt, zf, .26, col, base=.16, n=10)
    m.box((-e, yt - .24, zf - .07), (e, yt, zf + .07), col, bevel=.012, skip="xX"); m.tube((-w / 2, yt + .235, zf), (w / 2, yt + .235, zf), .105, .105, col, n=8); m.box((-e, yt, zf - .025), (e, yt + .14, zf + .025), col, skip="xXyY")
    for i, (a, b) in enumerate(zip(X[:-1], X[1:])): fill_leaves(k, a + .13, b - .13, y0, zf, 2.25, yt - .24, "step" if i % 2 else "grid", col, OXBLOOD, door=i in (0, 2, 4), n=4)
    m.panel((-e, yt + .02, zb), (2 * e, 0, 0), (0, 0, zf - zb), BOARDS)
    k.room((-e + .2, y0, zb + .25), (e - .2, yt, zf - .1)); k.lamp(-6.5, y0 + 2.3, .2); k.lamp(6.5, y0 + 2.3, .2); k.box((-w / 2, 0, zb - .25), (w / 2, yt, zb + .25))
    for x in (-8.6, 2.6): goods.table(k, x, y0, zb + 1.2, 1.8, .7, look=DARK); goods.stool(k, x, y0, zb + 2.0); goods.shelves(k, x + 2.6, y0, zb + .28, 1.6, 1.8, fill="jars", look=DARK)
    k.mark("chest", e - .9, y0, zb + 1.2, -np.pi / 2); k.mark("desk", -8.6, y0, zb + 2.0, np.pi); k.mark("seat", 2.6, y0, zb + 2.0, np.pi); k.mark("post", 2.4, y0, zf + .5)
    lantern(k, X[2], yt - .05, zf + .5, .18, .4, "palace", drop=.3); lantern(k, X[3], yt - .05, zf + .5, .18, .4, "palace", drop=.3)


def palace_door(k, w=9., d=4.6):
    """A door in a red wall, just wide enough for two: whoever goes in or out is seen."""
    m = k.m; hw, H = 1.6, 3.5; top = 5.2; z = d / 2 - .7
    for s in (-1, 1):
        a, b = sorted((s * hw, s * w / 2))
        m.block((a, 0, -z), (b, top, z), RED_FACE, skip="yY", cell=.8); m.block((a - .04, 0, -z - .05), (b + .04, .9, z + .05), SLAB, skip="yY", cell=.9); k.solid((a, -.1, -z), (b, top, z)); k.box((a, 0, -z), (b, top, z))
        m.box((s * hw - .14, 0, -z - .06), (s * hw + .14, H, z + .06), OXBLOOD, bevel=.02, skip="y")
        thing = m.block((s * 2.6 - .5, 1.5, z), (s * 2.6 + .5, 2.9, z + .04), GREEN.tinted(.7), skip="z", cell=.6)
    m.box((-hw - .2, H, -z - .08), (hw + .2, H + .34, z + .08), OXBLOOD, bevel=.02); m.block((-hw, H + .3, -z), (hw, top, z), RED_FACE, skip="xX", cell=.8); k.solid((-hw, H, -z), (hw, top, z)); k.box((-hw, H, -z), (hw, top, z))
    k.door(0, .04, 0, 2 * hw - .3, H - .06, gate_leaf(Look(TIMBER, (.42, .07, .045), .2), 7, BRASS, .11, 4)); m.box((-hw, 0, -.25), (hw, .05, .25), SLAB, bevel=.015, skip="y")
    st = Style(wood=RED_BEAM, fly=GREEN.tinted(.7), rafter=GREEN.tinted(.55), edge=VERMILION, dia=.09, **GOLDEN)
    for yaw, h, q in ((0, w / 2, z), (np.pi, w / 2, z), (np.pi / 2, z, w / 2), (-np.pi / 2, z, w / 2)):
        with k.at(0, 0, 0, yaw): m.box((-h, top, q - .1), (h, top + .3, q + .1), BLUE.tinted(.8), skip="", axis=0); painted(k, -h + .2, h - .2, top + .03, q + .101, .24, 1, 1)
    hip_roof(k, w / 2, z, top + .3, .8, (.52, .78), st, "hipgable", w / 2 + .8 - 1.2, beasts=2)
    for s in (-1, 1): lantern(k, s * 2.2, 3.5, z + .5, .2, .44, "palace", drop=.2); m.beam((s * 2.2, 3.5, z), (s * 2.2, 3.55, z + .6), .05, .07, DARK); k.mark("post", s * 2.4, 0, z + .9)
    k.lamp(0, 3.0, z + .6); k.lamp(0, 3.0, -z - .6); k.mark("post", 2.4, 0, -z - .9, np.pi)


def sky_tower(k):
    """Three steps of brick, 24 m to the floor, a stair up each, a pavilion: the whole city lies under it."""
    m = k.m; steps_ = [(11., 0., 8.), (8.2, 8., 16.), (5.6, 16., 24.)]; brick = GREY_BRICK.tinted(.92)
    for i, (a, y0, y1) in enumerate(steps_):
        # Each stage is smaller by the width of its walk; the stair climbs along one face of it, out on the walk below.
        for yaw in range(4):
            with k.at(0, 0, 0, yaw * np.pi / 2):
                m.block((-a, y0, a - .02), (a, y1 - .3, a), brick, skip="zyYxX", cell=1.4); m.block((-a - .05, y1 - .3, a - .3), (a + .05, y1, a + .08), SLAB, skip="yz", cell=1.4)
                m.block((-a - .03, y0, a - .1), (a + .03, y0 + 1.0, a + .06), SLAB, skip="yz", cell=1.2)
                for x in np.arange(-a + 1.6, a - .8, 3.2): m.box((x - .5, y0 + 3.2, a), (x + .5, y0 + 5.0, a + .03), DARK.tinted(.6), skip="z"); m.block((x - .7, y0 + 5.0, a), (x + .7, y0 + 5.25, a + .10), CUT_BRICK, skip="z")
        m.panel((-a, y1 - .004, a), (2 * a, 0, 0), (0, 0, -2 * a), PAVING, cell=1.2); k.solid((-a, y0 - .1, -a), (a, y1, a)); k.box((-a, y0, -a), (a, y1, a))
    W_ = 2.0                                                     # of the stairs
    for i, (a, y0, y1) in enumerate(steps_):
        yaw = i * np.pi / 2; run = 13.4 if i < 2 else 12.4; n = 40; z0, z1 = a, a + W_
        with k.at(0, 0, 0, yaw):
            x0, x1 = (a - run, a - 0.) if i == 0 else (a - run - .0, a) ; x0 = max(x0, -a - 0.0) if i == 0 else x0
            L = x1 - 1.9 - x0
            for j in range(n):
                x = x0 + L * j / n; y = y0 + (y1 - y0) * (j + 1) / n; m.box((x, y - .22, z0), (x + L / n + .04, y, z1), SLAB, bevel=.012, skip="zyx", ease=False, seg=2, axis=2)
            xs = np.linspace(x0, x0 + L, 9)
            for p, q in zip(xs[:-1], xs[1:]): yy = y0 + (y1 - y0) * (p - x0) / L; m.block((p, y0 - .1, z0), (q, yy, z1 - .02), brick, skip="zyx", cell=1.4)
            m.block((x0 + L, y0 - .1, z0), (x1, y1, z1), brick, skip="zy", cell=1.4); m.panel((x0 + L, y1 - .003, z1), (x1 - x0 - L, 0, 0), (0, 0, -W_), PAVING, cell=1.)
            lo = np.array([(x0 - .3, y0 - .1, z0), (x0 + L, y0 - .1, z0), (x0 + L, y0 - .1, z1), (x0 - .3, y0 - .1, z1)]); hi = lo.copy(); hi[[0, 3], 1] = y0; hi[[1, 2], 1] = y1; k.hull(lo, hi); k.solid((x0 + L, y0 - .1, z0), (x1, y1, z1))
            # Its parapet, and one round the head of the stair.
            P = np.array([(x0, y0 + .95, z1 - .1), (x0 + L, y1 + .95, z1 - .1)]); m.beam(P[0], P[1], .22, .16, SLAB, bevel=.03, seg=6)
            for x in np.linspace(x0, x0 + L, 11): yy = y0 + (y1 - y0) * (x - x0) / L; m.box((x - .1, yy - .1, z1 - .2), (x + .1, yy + .95, z1), SLAB, skip="y")
            B = np.array([(x0, z1 - .2), (x0 + L, z1 - .2), (x0 + L, z1), (x0, z1)]); Y = np.array([y0, y1, y1, y0]); k.hull(np.stack([B[:, 0], Y - .1, B[:, 1]], 1), np.stack([B[:, 0], Y + .98, B[:, 1]], 1))
            m.block((x0 + L, y1, z1 - .2), (x1, y1 + .95, z1), SLAB, skip="y"); k.solid((x0 + L, y1, z1 - .2), (x1, y1 + .95, z1)); m.block((x1 - .2, y1, z0), (x1, y1 + .95, z1), SLAB, skip="y"); k.solid((x1 - .2, y1, z0), (x1, y1 + .95, z1))
    # Low walls round the walks, broken where a stair comes up or goes on.
    for i, (a, y0, y1) in enumerate(steps_):
        for yaw in range(4):
            with k.at(0, 0, 0, yaw * np.pi / 2):
                spans = [(-a, a - 1.9)] if yaw == i else [(-a, a)]
                for p, q in spans: m.block((p, y1, a - .3), (q, y1 + .95, a - .02), brick, skip="y", cell=1.); m.block((p, y1 + .95, a - .36), (q, y1 + 1.05, a + .04), SLAB, skip="", cell=1.); k.solid((p, y1, a - .3), (q, y1 + 1.0, a))
    # The pavilion.
    y0 = 24.; H = 3.3; q = 3.4; yt = y0 + H; col = RED_COL
    for x in (-q, -1.2, 1.2, q):
        for z in (-q, -1.2, 1.2, q):
            if max(abs(x), abs(z)) == q: column(k, x, y0, yt, z, .30 if abs(x) == abs(z) else .24, col, base=.2)
    res = {}
    def fr(i, h, z): beams(k, [-q, -1.2, 1.2, q], z, yt, .34, .22, RED_BEAM, i); res[0] = bracket_row(k, h, z, yt + .1, .085, 0, BLUE, GREEN, CREAM.tinted(.7), 1, xs=stations([-q, -1.2, 1.2, q], 1.6), wall_look=RED_BEAM, beam=.1)
    four(k, q, q, fr); rise, o = res[0]
    hip_roof(k, q + o, q + o - .02, yt + .1 + rise, 1.1, (.55, .8, 1.15), Style(wood=RED_BEAM, fly=GREEN.tinted(.7), rafter=GREEN.tinted(.55), edge=VERMILION, dia=.10, **GOLDEN), "hip", beasts=2)
    m.panel((-q, yt + .08, -q), (2 * q, 0, 0), (0, 0, 2 * q), GREEN.tinted(.4)); lantern(k, 0, yt, 0, .3, .6, "palace", drop=.3); k.lamp(0, y0 + 2.6, 0)
    k.mark("post", 2.2, y0, 4.4); k.mark("post", 9.4, 8., 9.4, np.pi / 4)


def drain_wall(k):
    """Ten metres of the outer wall with the mouth of a drain in it: 2.4 m wide, its bars rusted through at one side."""
    from walls import FOOT, body, low_kerb, stones, wall_face, KERB
    m = k.m; a, z1, lean, r, sp = 5., 3., .34, 1.2, -.62; crown = sp + r
    for s in (0, np.pi):
        with k.at(0, 0, 0, s):
            wall_face(k, a, r, sp, z1, lean, -3.0, WALK)
            for q in (-1, 1): stones(k, *sorted((q * (r + .5), q * a)), z1 + .06, -.2, FOOT, BLOCK, 3)
            t = np.linspace(np.pi, 0, 13); P = np.stack([np.stack([np.cos(t) * v, sp + np.sin(t) * v, np.full(13, z1 + .05)], -1) for v in (r, r + .42)], 1); m.grid(P, BLOCK, np.stack(np.broadcast_arrays(np.array([0, .42])[None], (t * 1.4)[:, None]), -1), n=np.array([0, 0, 1.]))
    crenels(k, -a, a, z1 - lean + .06)
    with k.at(0, 0, 0, np.pi): low_kerb(k, -a, a, z1 - lean)
    m.panel((-a, WALK, z1 - lean), (2 * a, 0, 0), (0, 0, -2 * (z1 - lean)), PAVING, cell=1.1)
    z = np.linspace(-z1, z1, 9); t = np.linspace(np.pi, 0, 13); T, Z = np.meshgrid(t, z, indexing="ij"); m.grid(np.stack([np.cos(T) * r, sp + np.sin(T) * r, Z], -1), BLOCK.tinted(.7), np.stack([Z, T * r], -1), n=np.stack([-np.cos(T), -np.sin(T), 0 * T], -1))
    for s in (-1, 1):
        Y, Z = np.meshgrid(np.linspace(-3., sp, 4), z, indexing="ij"); m.grid(np.stack([0 * Y + s * r, Y, Z], -1), BLOCK.tinted(.7), np.stack([Z, Y], -1), n=np.array([-s, 0, 0.])); k.solid((s * r, -3.2, -z1), (s * a, WALK, z1)); k.box((s * r, 0, -z1), (s * a, WALK, z1))
    k.solid((-r, crown - .05, -z1), (r, WALK, z1)); k.box((-r, crown + .1, -z1), (r, WALK, z1))
    for x in (-.95, -.6, -.25): m.tube((x, -3., z1 - .4), (x, crown, z1 - .4), .035, .035, IRON, n=6, seg=3)
    m.tube((.35, -.4, z1 - .4), (.75, crown, z1 - .4), .035, .03, IRON, n=6, seg=2); m.tube((.9, -3., z1 - .4), (1.05, -1.4, z1 - .3), .035, .03, IRON, n=6, seg=2); k.solid((-1.2, -3.2, z1 - .46), (-.2, crown, z1 - .34))


def drain_cover(k, L=6.):
    """Slabs over a ditch in the ground, level with the yard."""
    rng = k.rng; e = np.linspace(-L / 2, L / 2, 9)
    for a, b in zip(e[:-1], e[1:]): k.m.box((a + .006, -.26, -1.5), (b - .006, .02 + rng.uniform(-.006, .008), 1.5), SLAB.tinted(.85 + .2 * rng.random()), bevel=.02, skip="", seg=2, axis=2)
    k.solid((-L / 2, -.26, -1.5), (L / 2, .02, 1.5))


def drain_steps(k):
    """Out of the water, where the cooks wash their pots: 5 m of steps up along +z, 2.4 m wide, foot at z -2.5."""
    n = 14
    for i in range(n): y = -2.6 + 2.62 * (i + 1) / n; z = -2.5 + 4.6 * i / n; k.m.box((-1.2, y - .3, z), (1.2, y, z + 4.6 / n + .05), BLOCK.tinted(.8 if y > -1 else .55), bevel=.018, skip="z", ease=False, seg=3, axis=0)
    k.ramp(-1.2, 1.2, -2.7, 2.1, -2.6, .02, under=-2.8); k.solid((-1.2, -2.8, 2.05), (1.2, .02, 2.5)); k.m.box((-1.2, -.3, 2.08), (1.2, .02, 2.5), SLAB, bevel=.02)
