"""What only the capital has: its theatre, the house of files, tall poor houses
with ways over their roofs, piers, river ships, a crane.

Numbers, and where they come from. Checked online on 25 December 2026 unless a
line says otherwise:

  The house of files follows Huangshicheng in Beijing, decided on in 1534: all
    of stone and brick with no wood that could burn, on a platform 2 m high,
    five doors in its front of 2 tons each, 152 gilded chests on a bench of
    white stone (shine.cn, "Only surviving 'safe' held empires' top secrets";
    chinadaily.com.cn, 17 March 2023). Its length was not found; ours is 22 m.
  The avenue: the Imperial Way of Kaifeng is told of as 200 paces wide; those
    who dug hold 40 to 50 m likely (Kaifeng street studies, ucl.ac.uk 10183429).
    Ours is 26 m, in a city that is a tenth of that one.
  Theatre: a roofed stage open on three sides with galleries on two floors
    round a yard, as at Zhengyici and the Huguang hall in Beijing (Wikipedia
    on both). NOT FOUND: measures of either. The stage here is 10 m wide.
  River ships: flat-bottomed barges carried the grain (Wikipedia "Grand
    Canal"). The Ming ship of Liangshan as 21.8 by 3.4 m is from memory. NOT
    CHECKED: nothing with measures was found online.
"""
import numpy as np

import goods
from halls import stair
from houses import bowl_wares, cloth_wares, gable_roof, gable_solid, gables, shop_two, style_of, tea_wares, wine_wares
from looks import *
from mesh import METAL, PLASTER, TIMBER, THATCH, Look, unit
from palace import beams, bracket_row, four, hip_roof, stations
from parts import *
from roof import Style
from street import WATER

TYPES = ["opera_stage", "opera_side", "archive_hall", "tenement", "tenement_2", "roof_plank", "roof_deck", "pier", "ship_river", "ship_grain", "harbour_crane", "shop_e", "shop_e_2", "covered_way"]

HULL = Look(TIMBER, (.62, .47, .34), 0, .14)
DECK = Look(PLANKS, (.84, .74, .62), 0, .14)
MAT = Look(THATCH, (.70, .60, .44), 0, .1)
SAIL = Look(CLOTH, (.52, .36, .22), 0, .06)
ROPE = Look(THATCH, (.60, .50, .36), 0, .05)
POOR = dict(wood=RAW, fly=RAW, rafter=RAW, edge=RAW, round=6, pitch=.30, barrel=.078, length=.62, pan=.70, dia=.08, gap=4.5, ridge_h=.22, ridge_w=.20, arcs=2, fine=False, plainest=True)


# ------------------------------------------------------------- the theatre
def opera_stage(k):
    """12 by 10 m. A stage breast high under a great roof, open on three sides, a room for the players behind."""
    m = k.m; y0, H, D = 1.15, 3.7, .32; A, B = 5.0, 4.0
    col, bm = VERMILION.tinted(.55), GREENBLACK
    m.block((-6, 0, -5), (6, y0 - .16, 5), GREY_BRICK, skip="yY", cell=.7); four(k, 6.02, 5.02, lambda i, h, z: kerb(k, -h, h - .4, z, y0, .4, .16))
    m.panel((-5.7, y0 - .004, 4.7), (11.4, 0, 0), (0, 0, -9.4), FLOORBOARD, cell=1.); k.solid((-6, -.1, -5), (6, y0, 5))
    X, Z = [-A, -2.1, 2.1, A], [-B, -.9, B]; yt = y0 + H
    for x in X:
        for z in Z:
            if z == B and abs(x) < 3: continue                      # nothing stands before the players
            column(k, x, y0, yt, z, D, col, base=.2)
    res = {}
    def fr(i, h, z):
        c = [-A, A] if i == 0 else X if i == 2 else Z if i == 1 else [-q for q in Z[::-1]]
        beams(k, c, z, yt, .40 if i == 0 else .34, .24, bm, i, nose=.3)
        for p, q in zip(c[:-1], c[1:]): apron(k, p + .17, q - .17, yt - .36, z, col, .44, .04)
        res[0] = bracket_row(k, h, z, yt + .10, .085, 0, GREEN.tinted(.7), BLUE.tinted(.7), CREAM.tinted(.6), 1, xs=stations(c, 1.3), wall_look=RED_BEAM.tinted(.55), beam=.11)
    four(k, A, B, fr)
    rise, o = res[0]
    st = Style(wood=bm, fly=GREENBLACK, rafter=bm, edge=OXBLOOD, dia=.10, gap=2.8, fine=False, pitch=.28, barrel=.076, length=.6, pan=.62, ridge_h=.46, ridge_w=.26, end=GREEN_END, ridge=GREEN_RIDGE)
    r = hip_roof(k, A + o, B + o, yt + .10 + rise, 1.05, (.52, .74, 1.0), st, "hipgable", A + o + 1.05 - 1.7, beasts=3)
    for s in (-1, 1): r.gable_end(s, RED_BEAM.tinted(.6), OXBLOOD); r.verge(s, tails=False)
    m.panel((-A, yt + .08, -B), (2 * A, 0, 0), (0, 0, 2 * B), Look(PLASTER, (.24, .10, .06), 0, .05))
    for x in np.linspace(-A, A, 9): m.box((x - .05, yt - .02, -B), (x + .05, yt + .08, B), bm, skip="zZY", seg=2)
    # The wall between stage and dressing room: a painted cloth, and a curtain either side to come and go by.
    zw = -.9
    for a, b in ((-1.75, 1.75), (-A + .2, -3.75), (3.75, A - .2)): boarding(k, a, b, y0, yt - .4, zw, col.tinted(.8)); k.solid((a, y0, zw - .08), (b, yt - .3, zw + .06))
    m.panel((-1.7, y0 + .25, zw + .06), (3.4, 0, 0), (0, 2.8, 0), cloth(.10, .20, .30), cell=1.)
    for a, b in ((-1.7, -1.55), (1.55, 1.7)): m.panel((a, y0 + .25, zw + .065), (b - a, 0, 0), (0, 2.8, 0), GOLD)
    for x, z, q in ((-.9, .8, .55), (.75, 1.5, .8), (.1, 2.3, .42)): m.lathe((x * 1., y0 + z, zw + .068), [(0, 0), (q * .5, 0)], GOLD.tinted(.8), n=24) if False else m.panel((x - q / 2, y0 + z - q / 2, zw + .07), (q, 0, 0), (0, q, 0), cloth(.55, .12, .07))
    for s in (-1, 1):
        x = np.linspace(-1, 1, 15); y = np.linspace(y0 + .05, y0 + 2.5, 4); U, V = np.meshgrid(x, y, indexing="ij")
        m.grid(np.stack([s * 2.75 + U, V, zw + .03 + .06 * np.sin(U * 13)], -1), cloth(.50, .09, .06), np.stack([U, V], -1), n=np.array([0, 0, 1.])); m.grid(np.stack([s * 2.75 + U, V, zw - .03 + .06 * np.sin(U * 13)], -1), cloth(.40, .08, .05), np.stack([U, V], -1), n=np.array([0, 0, -1.]))
        boarding(k, s * 2.75 - 1, s * 2.75 + 1, y0 + 2.5, yt - .4, zw, col.tinted(.8))
    # Walls of the room behind.
    for a, b, h in (((A - .1, -B), (-A + .1, -B), [(1.2, 2.2, y0, y0 + 2.1)]),): wall(k, a, b, y0, yt, .3, GREY_BRICK, OLD_LIME, holes=h, jamb=DARK)
    wall(k, (-A, -B), (-A, zw), y0, yt, .3, GREY_BRICK, OLD_LIME); wall(k, (A, zw), (A, -B), y0, yt, .3, GREY_BRICK, OLD_LIME)
    k.box((-6, 0, -5), (6, y0, 5))
    # A low rail round the open sides, steps at the back door and at one side of the stage.
    for a, b, yaw, z in ((-A + .2, A - .2, 0, B), (-B + .2, .9 - .2, np.pi / 2, A), (-.9 + .2, B - .2, -np.pi / 2, A)):
        with k.at(0, 0, 0, yaw): baluster_rail(k, a, b, y0, z, .46, col, "step", .08) if yaw != np.pi / 2 else baluster_rail(k, -2.2, b, y0, z, .46, col, "step", .08)
    with k.at(0, 0, 0, np.pi): steps(k, -3.3, 5.0, y0, 1.3, n=6)
    with k.at(0, 0, 0, np.pi / 2): steps(k, -3.1, 6.0, y0, 1.2, n=6)
    for x in (-3.4, 0, 3.4): lantern(k, x, yt - .1, B + .7, .26, .52, drop=.4)
    goods.table(k, -3.4, y0, -3.2, 1.5, .55, look=DARK); goods.stool(k, -3.4, y0, -2.6); goods.crate(k, 4.35, y0, -2.6, .9, .6, .6, 1.5); goods.crate(k, 4.35, y0 + .6, -2.6, .7, .5, .5, 1.4)
    k.solid((4.0, y0, -3.1), (4.75, y0 + 1.1, -2.1)); k.room((-A + .2, y0, -B + .2), (A - .2, yt, zw - .1)); k.lamp(0, y0 + 2.6, -2.4)
    k.mark("chest", -4.3, y0, -1.6, np.pi / 2); k.mark("post", 0, y0, 1.6); k.mark("door", 3.3, y0, -3.2, np.pi)


def opera_side(k, w=16., d=4.4):
    """A gallery on two floors for those who pay to sit, open to the yard, its stair at the right end."""
    m = k.m; y0, H, H2, D = .25, 2.55, 2.3, .22; zf, zb = d / 2 - .45, -d / 2 + .3; col = OXBLOOD
    y1 = y0 + H + .2; yt = y1 + H2
    m.block((-w / 2, 0, -d / 2), (w / 2, y0, d / 2), SLAB, skip="y", cell=1.); k.solid((-w / 2, -.1, -d / 2), (w / 2, y0, d / 2))
    st = style_of("shop", wood=col, rafter=col, fly=GREENBLACK, edge=OXBLOOD, fine=False, pitch=.28, barrel=.074, length=.6, pan=.6)
    r = gable_roof(k, w, zf, .75, -d / 2 - .35, yt + .13 + .105, st, raises=(.42, .55)); r.clear = w / 2 - .1
    r.tiles(); r.eave([r.sides[0]]); r.main_ridge(w / 2 - .03); gable_solid(k, r); r.verge(1, False); r.verge(-1, False)
    wall(k, (w / 2, zb), (-w / 2, zb), 0, yt + .5, .3, GREY_BRICK, LIME, foot=(.9, .02, DADO))
    for s in (1, -1):
        a, b = ((s * (w / 2 - .15), zf + .1), (s * (w / 2 - .15), zb)) if s > 0 else ((s * (w / 2 - .15), zb), (s * (w / 2 - .15), zf + .1))
        wall(k, a, b, 0, (lambda q: r.f(r.B - np.abs((zf + .1 - q) - r.cz)) - .07) if s > 0 else (lambda q: r.f(r.B - np.abs((zb + q) - r.cz)) - .07), .3, GREY_BRICK, LIME)
    xs = np.linspace(-w / 2 + .35, w / 2 - .35, 6)
    for x in xs: column(k, x, y0, yt + .1, zf, D, col)
    m.box((-w / 2 + .3, yt - .2, zf - .06), (w / 2 - .3, yt, zf + .06), col, bevel=.012, skip="xX"); m.tube((-w / 2, yt + .235, zf), (w / 2, yt + .235, zf), .105, .105, col, n=10); m.box((-w / 2 + .3, yt, zf - .025), (w / 2 - .3, yt + .14, zf + .025), col, skip="xXyY")
    for p, q in zip(xs[:-1], xs[1:]): apron(k, p + .11, q - .11, yt - .2, zf, col, .24); apron(k, p + .11, q - .11, y0 + H - .1, zf, col, .24)
    cut = w / 2 - 5.4                                                # the floor stops where the stair comes up
    m.box((-w / 2 + .3, y1 - .06, zb + .1), (cut, y1, zf + .16), FLOORBOARD, seg=8, axis=0); m.box((-w / 2 + .3, y0 + H - .1, zf - .08), (w / 2 - .3, y1 + .02, zf + .10), col, bevel=.012, skip="xX")
    for x in np.arange(-w / 2 + .6, cut, .55): m.box((x - .05, y0 + H, zb + .1), (x + .05, y1 - .06, zf), RAW, skip="zZY", seg=2)
    m.panel((-w / 2 + .3, y0 + H + .07, zb + .1), (cut + w / 2 - .3, 0, 0), (0, 0, zf - zb - .1), BOARDS)
    k.solid((-w / 2, y1 - .25, zb), (cut, y1, zf + .16)); k.solid((cut, y1 - .25, zf - .1), (w / 2, y1, zf + .16))
    for p, q in zip(xs[:-1], xs[1:]): baluster_rail(k, p, q, y1, zf + .02, .82, col, "fret" if p < 0 else "step", .07, (0, 0))
    stair(k, w / 2 - 1.5, cut, zb + .98, y0, y1, 1.3, DARK, rail_side=1)
    for y, n in ((y0, 5), (y1, 4)):
        for i in range(n):
            x = -w / 2 + 1.6 + i * 2.5
            if x < cut - 2.4: goods.table(k, x, y, -.35, .75, .75, look=DARK); goods.stool(k, x - .7, y, -.35); goods.stool(k, x + .7, y, -.3)
    for x in xs[1:-1]: lantern(k, x + 1.4, yt - .1, zf + .3, .17, .36, drop=.3)
    k.mark("seat", -w / 2 + 2.3, y1, .7, 0); k.mark("seat", -w / 2 + 2.3, y0, .7, 0); k.mark("post", cut - 1.2, y1, .9); k.box((-w / 2, 0, -d / 2), (w / 2, yt, zb))


# -------------------------------------------------------- the house of files
def archive_hall(k):
    """22 by 11 m, brick and stone with nothing in it to burn. One door of its five is ever used."""
    m = k.m; w, d, y0, t, H = 22., 11., 1.1, 1.0, 4.6; zf = d / 2 - 1.2; e = w / 2 - .8 - t
    m.block((-w / 2, 0, -d / 2), (w / 2, y0 - .16, d / 2), Look(BLOCK_ if False else COURT, (.8, .79, .76)), skip="yY", cell=.9); four(k, w / 2 + .02, d / 2 + .02, lambda i, h, z: kerb(k, -h, h - .4, z, y0, .4, .16))
    m.panel((-w / 2 + .3, y0 - .004, d / 2 - .3), (w - .6, 0, 0), (0, 0, -d + .6), PAVING, cell=1.); k.solid((-w / 2, -.1, -d / 2), (w / 2, y0, d / 2))
    A, B = w / 2 - .8, zf; doors = (-7.6, -3.8, 0, 3.8, 7.6); yt = y0 + H
    brick = GREY_BRICK.tinted(1.04)
    wall(k, (-A, B - t / 2), (A, B - t / 2), y0, yt, t, brick, LIME, holes=[(x + A - .95, x + A + .95, y0, y0 + 3.0, "arch") for x in doors], foot=(y0 + 1.0, .04, SLAB), arch_look=CUT_BRICK, jamb=CUT_BRICK)
    wall(k, (A, -B + t / 2), (-A, -B + t / 2), y0, yt, t, brick, LIME, foot=(y0 + 1.0, .04, SLAB))
    for s in (1, -1): a, b = (s * (A - t / 2), s * (B - t)), (s * (A - t / 2), -s * (B - t)); wall(k, a, b, y0, yt, t, brick, LIME, foot=(y0 + 1.0, .04, SLAB), holes=[(B - t - .4, B - t + .4, y0 + 2.6, y0 + 3.4)])
    def draw(k_, lw, h, s): plank_leaf(k_, lw, h - .02, s, OXBLOOD.tinted(.9), .08, studs=5, boards=4)
    for x in doors:
        if x == 0: k.door(0, y0, B - .55, 1.9, 2.98, draw)
        else:
            for s in (1, -1):
                with k.at(x - s * .95, y0, B - .55): draw(k, .945, 2.98, s)
            k.solid((x - .95, y0, B - .6), (x + .95, y0 + 3, B - .42))
        m.box((x - 1.2, y0 - .02, B - .75), (x + 1.2, y0 + .06, B + .12), SLAB, bevel=.02, skip="y")
    # Beams and brackets of the eave are cut in brick and stone, and painted as if of wood.
    for i, (o, h) in enumerate(((.06, .34), (.14, .12), (.26, .12), (.40, .12))):
        y = yt + sum((.34, .12, .12, .12)[:i]); q = (GREEN.tinted(.5), CREAM.tinted(.5), BLUE.tinted(.5), GREY_BRICK)[i]
        m.block((-A - o, y, -B - o), (A + o, y + h - .01, B + o), q, skip="y" if i else "", cell=1.)
    for yaw, h, z in ((0, A, B), (np.pi, A, B), (np.pi / 2, B, A), (-np.pi / 2, B, A)):
        with k.at(0, 0, 0, yaw):
            for x in np.linspace(-h, h, int(h * 2 / 1.3) + 1): m.box((x - .16, yt + .34, z), (x + .16, yt + .68, z + .32), BLUE.tinted(.55), bevel=.03, skip="z")
    ye = yt + .72
    st = Style(wood=GREY_BRICK, fly=GREY_BRICK, rafter=GREY_BRICK, edge=GREY_BRICK, dia=.11, gap=2.4, fine=False, pitch=.29, barrel=.08, length=.62, pan=.68, ridge_h=.5, ridge_w=.28, tile=YELLOW_TILE.tinted(.72), end=YELLOW_END, ridge=YELLOW_RIDGE)
    hip_roof(k, A + .3, B + .3, ye - .10, .85, (.52, .72, .95), st, "hip", beasts=5)
    # Inside: a white vault, a bench of stone, gilded chests on it.
    a = A - t; b = B - t; n = 13; q = np.linspace(0, np.pi, n); X = np.linspace(-a, a, 9); T, U = np.meshgrid(q, X, indexing="ij")
    m.grid(np.stack([U, yt - 1.3 + 1.2 * np.sin(T), np.cos(T) * b], -1), LIME.tinted(.9), np.stack([U, T * b], -1), n=np.stack([0 * T, -np.sin(T), -np.cos(T)], -1))
    m.block((-a + .3, y0, -b + .25), (a - .3, y0 + .75, -b + 1.5), MARBLE, skip="y", cell=1.); k.solid((-a + .3, y0, -b + .25), (a - .3, y0 + .75, -b + 1.5))
    for i, x in enumerate(np.linspace(-a + 1.1, a - 1.1, 12)):
        m.box((x - .55, y0 + .77, -b + .4), (x + .55, y0 + 1.85, -b + 1.2), GOLD.tinted(.55 + .1 * (i % 3)), bevel=.03, skip="y"); m.box((x - .6, y0 + 1.85, -b + .35), (x + .6, y0 + 1.95, -b + 1.25), GOLD.tinted(.4), bevel=.03)
        for y in (1.05, 1.5): m.box((x - .56, y0 + y, -b + 1.2), (x + .56, y0 + y + .06, -b + 1.215), OXBLOOD, skip="z")
    k.solid((-a + .6, y0 + .7, -b + .4), (a - .6, y0 + 1.95, -b + 1.25))
    goods.table(k, -4.6, y0, 1.1, 2.0, .8, look=DARK); goods.books(k, -5.1, y0 + .8, 1.1, 4); goods.books(k, -4.2, y0 + .8, 1.0, 6); goods.stool(k, -4.6, y0, .3); goods.table(k, 5.0, y0, 1.1, 2.0, .8, look=DARK); goods.books(k, 5.0, y0 + .8, 1.1, 7); goods.stool(k, 5.0, y0, .3)
    k.room((-a, y0, -b), (a, y0 + 3.6, b)); k.lamp(-4.2, y0 + 2.8, .5); k.lamp(4.2, y0 + 2.8, .5)
    for s in (0, 1):
        with k.at(0, 0, 0, s * np.pi): k.box((-A, 0, B - t), (A, yt, B)) if s else [k.box((p, 0, B - t), (q_, yt, B)) for p, q_ in ((-A, -1.0), (1.0, A))]
    steps(k, 0, d / 2, y0, 3.2); k.mark("chest", 8.4, y0, .2, -np.pi / 2); k.mark("post", 2.2, y0, zf + .5); k.mark("post", -2.2, y0, zf + .5); k.mark("door", 0, y0, zf + .6)


# --------------------------------------------- poor lanes and what lies on them
def tall(k, w, d, ladder=False, look=MUD, up=None, ware=False):
    """Two low floors, lived in by four families, a gallery and a stair before them, a roof one can walk on."""
    m, rng = k.m, k.rng; y0, H, H2, t = .18, 2.35, 2.15, .32; zf = d / 2 - .25; zw = zf - 1.2; zb = -d / 2 + t / 2; y1 = y0 + H + .22; yt = y1 + H2; e = w / 2 - t / 2
    r = gable_roof(k, w, zf, .42, -d / 2 - .34, yt + .16, Style(**POOR), raises=(.36, .44), rp=.08); r.clear = w / 2 - .1
    r.tiles(); r.main_ridge(w / 2 - .03); gable_solid(k, r, n=2)
    for s in (1, -1): r.verge(s, False)
    m.block((-w / 2 + .05, -.05, -d / 2 + .05), (w / 2 - .05, y0, d / 2), RUBBLE, skip="yY", cell=.4); m.panel((-w / 2 + .05, y0, d / 2), (w - .1, 0, 0), (0, 0, -d + .1), SOIL, cell=.7); k.solid((-w / 2 + .05, -.1, -d / 2 + .05), (w / 2 - .05, y0, d / 2))
    top = lambda z: r.f(r.B - np.abs(z - r.cz)) - .07
    xd = -w / 2 + 1.5
    low, high = look, up or look
    for y, h, lk, hs in ((y0, H, low, [(xd - .5, xd + .5, 0, 1.9), (w * .08, w * .08 + .9, .85, 1.65)]), (y1, H2 + .3, high, [(xd - .5, xd + .5, 0, 1.85), (xd + 1.4, xd + 2.2, .8, 1.55)])):
        wall(k, (-e, zw), (e, zw), y, y + h, .22, lk, lk.tinted(.7), holes=[(a + e, b + e, y + p, y + q) for a, b, p, q in hs], jamb=RAW, cell=.7)
        for i, (a, b, p, q) in enumerate(hs):
            if i: 
                with k.at(a, y + p, zw + .02): leaf(k, b - a, q - p, "grid", RAW, skirt=0)
                k.solid((a, y + p, zw - .05), (b, y + q, zw + .05))
            else:
                with k.at(a, y, zw + .02): plank_leaf(k, 1.0, q - .03, 1, DOOR.tinted(1, .96, .9), .045, ring=False, boards=5)
                k.solid((a, y, zw - .05), (b, y + q, zw + .06))
    wall(k, (e, zb), (-e, zb), 0, yt + .25, t, low, low.tinted(.7), holes=[(w * .3, w * .3 + .5, y0 + 1.4, y0 + 1.85), (w * .62, w * .62 + .5, y1 + 1.0, y1 + 1.5)], jamb=RAW, cell=.7)
    for s in (1, -1):
        a, b, T = ((s * e, zw), (s * e, -d / 2), lambda q: top(zw - q)) if s > 0 else ((s * e, -d / 2), (s * e, zw), lambda q: top(-d / 2 + q))
        wall(k, a, b, 0, T, t, low, low.tinted(.7), ends=(1, 1), cell=.7)
    for s in (1, -1):                                                # the gable over the gallery is boards
        for z in np.arange(zw + .1, zf, .26): m.box((s * (w / 2 - .06) - .02, yt - .25, z), (s * (w / 2 - .06) + .02, float(top(z)), z + .24), RAW.tinted(.8 + .2 * rng.random()), skip="yY", seg=1)
    # The gallery, with the stair at its right.
    cut = w / 2 - 4.8
    for x in (-w / 2 + .15, cut, w / 2 - .15): m.tube((x, 0, zf - .1), (x + rng.uniform(-.03, .03), yt + .1, zf - .1), .085, .075, RAW, n=8, seg=5); k.solid((x - .09, 0, zf - .19), (x + .09, yt, zf - .01))
    m.tube((-w / 2, yt + .1, zf - .1), (w / 2, yt + .06, zf - .1), .08, .075, RAW, n=8)
    n = int((zf - zw) / .2)
    for i in range(n): z = zw + .1 + i * (zf - zw - .05) / n; m.box((-w / 2 + .05, y1 - .05, z + .004), (cut + rng.uniform(-.04, .05), y1 + rng.uniform(-.006, .004), z + (zf - zw - .05) / n - .004), DECK.tinted(.8), seg=4, axis=0, skip="")
    for x in np.arange(-w / 2 + .3, cut, .7): m.tube((x, y1 - .12, zw), (x, y1 - .12, zf + .12), .055, .05, RAW, n=6, seg=1)
    k.solid((-w / 2, y1 - .2, zw), (cut, y1, zf))
    for y in (.45, .86): m.tube((-w / 2 + .15, y1 + y, zf - .1), (cut, y1 + y + rng.uniform(-.03, .03), zf - .1), .035, .03, RAW, n=6)
    k.solid((-w / 2, y1, zf - .13), (cut, y1 + .86, zf - .07))
    stair(k, w / 2 - 1.35, cut, zw + .62, y0, y1, .82, RAW, rail_side=1)
    # Washing, jars, what does not fit indoors.
    m.tube((-w / 2 + .2, y1 + 1.75, zf + .02), (cut, y1 + 1.7, zf + .02), .015, .015, SPLIT, n=5)
    for i, c in enumerate(((.16, .22, .30), (.58, .54, .46), (.34, .20, .14))):
        x = -w / 2 + .6 + i * .95; L = rng.uniform(.6, .95); X, Y = np.meshgrid(np.linspace(0, .7, 6), np.linspace(0, -L, 5), indexing="ij"); P = np.stack([x + X, y1 + 1.72 + Y, zf + .02 + .03 * np.sin(X * 11 + i) * (-Y)], -1)
        if x + .7 < cut: m.grid(P, cloth(*c), np.stack([X, Y], -1), n=np.array([0, 0, 1.])); m.grid(P - (0, 0, .008), cloth(*c), np.stack([X, Y], -1), n=np.array([0, 0, -1.]))
    goods.jar(k, -w / 2 + .45, y0, zw + .4, .2, .5); goods.basket(k, cut - .4, y0, zw + .5, .22, .3) if hasattr(goods, "basket") else None
    if ware: goods.crate(k, .5, y0, zw + .45, .7, .5, .5, .1)
    k.box((-w / 2, 0, -d / 2), (w / 2, yt, zw))
    lantern(k, -w / 2 + 2.4, y1 - .22, zf - .3, .13, .28, "plain" if False else "red", drop=.12)
    if ladder:
        ye = float(r.f(.35)); zl = r.cz + r.B + .22 * ye * .9
        for s in (-1, 1): m.tube((-w / 2 + .75 + s * .25, 0, zl), (-w / 2 + .75 + s * .25, ye + 1.0, zl - .2 * (ye + 1.0)), .045, .038, RAW, n=8, seg=6)
        for y in np.arange(.32, ye + .8, .30): m.tube((-w / 2 + .45, y, zl - .2 * y), (-w / 2 + 1.05, y, zl - .2 * y), .026, .026, SPLIT, n=6, seg=1)
        k.mark("ladder", -w / 2 + .75, 0, zl + .16, height=round(float(r.f(max(.1, r.cz + r.B - (zl + .16 - 1.45)))) + .09, 3), lean=.2, bare=True)


def tenement(k): tall(k, 9.0, 6.6, look=MUD, up=OLD_LIME.tinted(.72, .66, .58))
def tenement_2(k): tall(k, 9.0, 6.6, True, look=GREY_BRICK, up=MUD.tinted(1.1), ware=True)


def roof_plank(k, L=5.6):
    """Two planks and a rope from one roof to the next, across a lane. Its own top is 0; it lies along z."""
    m, rng = k.m, k.rng; n = 9; z = np.linspace(-L / 2, L / 2, n); sag = -.10 * (1 - (z / L * 2) ** 2)
    for x in (-.31, 0, .31):
        o = rng.uniform(-.12, .12)
        m.sweep(np.stack([np.full(n, x) + rng.normal(0, .006, n), sag - .03, z + o], 1), [(-.145, -.028), (.145, -.028), (.145, .028), (-.145, .028)], DECK.tinted(.75 + .2 * rng.random()), smooth=True)
    for q in np.linspace(-L / 2 + .4, L / 2 - .4, 6): m.box((-.5, -.10 - .10 * (1 - (q / L * 2) ** 2), q - .05), (.5, -.055 - .10 * (1 - (q / L * 2) ** 2), q + .05), RAW, bevel=.005)
    for s in (-1, 1):
        for e in (-1, 1): m.tube((s * .56, -.25, e * (L / 2 - .15)), (s * .60, 1.0, e * (L / 2 - .15)), .04, .034, RAW, n=7)
        y = .86 - .20 * (1 - (z / L * 2) ** 2); m.sweep(np.stack([np.full(n, s * .59), y, z * (L - .3) / L], 1), [(np.cos(a) * .016, np.sin(a) * .016) for a in np.linspace(0, 6.283, 7)[:-1]], ROPE, smooth=True)
    for a, b, p, q in zip(z[:-1], z[1:], sag[:-1], sag[1:]): k.ramp(-.52, .52, a, b, p, q, thick=.12)


def roof_deck(k, a=1.8, H=5.6):
    """A drying floor on poles as high as the roofs, with a ladder: from here one steps over to them."""
    m, rng = k.m, k.rng
    for x in (-a + .15, a - .15):
        for z in (-a + .15, a - .15): m.tube((x * 1.04, 0, z * 1.04), (x, H + .95, z), .09, .07, RAW, n=8, seg=6); k.solid((x - .09, 0, z - .09), (x + .09, H, z + .09))
    for y in (1.9, 3.9):
        for s in (-1, 1): m.tube((-a, y, s * (a - .15)), (a, y + .05, s * (a - .15)), .045, .04, RAW, n=6); m.tube((s * (a - .15), y + .1, -a), (s * (a - .15), y + .1, a), .045, .04, RAW, n=6)
    for s in (-1, 1): m.tube((-a, .3, s * (a - .15)), (a, 3.8, s * (a - .15)), .04, .035, RAW, n=6)
    for s in (-1, 1): m.tube((-a - .1, H - .14, s * (a - .15)), (a + .1, H - .14, s * (a - .15)), .07, .065, RAW, n=8)
    g = np.linspace(-a, a, 14)
    for p, q in zip(g[:-1], g[1:]): m.box((p + .005, H - .07, -a + rng.uniform(-.06, .03)), (q - .005, H + rng.uniform(-.006, .003), a + rng.uniform(-.03, .06)), DECK.tinted(.7 + .25 * rng.random()), skip="", seg=2, axis=2)
    k.solid((-a, H - .15, -a), (a, H, a))
    for s in (-1, 1): m.tube((s * (a - .15), H + .8, -a), (s * (a - .15), H + .8, a), .032, .03, RAW, n=6)
    m.tube((-a + .1, H + 1.6, -a * .5), (a - .1, H + 1.55, -a * .5), .012, .012, SPLIT, n=5)
    for x in (-a + .15, a - .15): m.tube((x, H, -a * .5), (x, H + 1.65, -a * .5), .035, .03, RAW, n=6)
    for i, c in enumerate(((.16, .24, .34), (.60, .55, .46), (.42, .14, .10))):
        X, Y = np.meshgrid(np.linspace(0, .8, 6), np.linspace(0, -rng.uniform(.7, 1.1), 5), indexing="ij"); P = np.stack([-a + .4 + i * 1.0 + X, H + 1.56 + Y, -a * .5 + .03 * np.sin(X * 9 + i) * (-Y)], -1)
        m.grid(P, cloth(*c), np.stack([X, Y], -1), n=np.array([0, 0, 1.])); m.grid(P - (0, 0, .008), cloth(*c), np.stack([X, Y], -1), n=np.array([0, 0, -1.]))
    zl = a + .15 + .14 * H
    for s in (-1, 1): m.tube((s * .25, 0, zl), (s * .25, H + 1., zl - .14 * (H + 1.)), .045, .038, RAW, n=8, seg=6)
    for y in np.arange(.32, H + .7, .30): m.tube((-.3, y, zl - .14 * y), (.3, y, zl - .14 * y), .026, .026, SPLIT, n=6, seg=1)
    k.mark("ladder", 0, 0, zl + .16, height=H, lean=.14, bare=True)


def covered_way(k, L=8.):
    """A covered walk through a garden, 8 m of it, a seat along both sides."""
    m = k.m; y0, H, a = .22, 2.6, 1.15; col = OXBLOOD
    m.block((-L / 2, 0, -1.5), (L / 2, y0, 1.5), SLAB, skip="yxX", cell=.8); k.solid((-L / 2, -.1, -1.5), (L / 2, y0, 1.5))
    st = style_of("shop", wood=DARK, rafter=DARK, fly=DARK, fine=False, pitch=.28, barrel=.074, length=.6, pan=.6, ridge_h=.26)
    r = gable_roof(k, L, a, .6, -a - .6, y0 + H + .2, st, raises=(.5,), over=0, rp=.08); r.clear = L / 2; r.tiles(); r.eave(); r.main_ridge(L / 2); gable_solid(k, r, n=2)
    for x in (-L / 4 - L / 8, -L / 8, L / 8, 3 * L / 8):
        for z in (-a, a): column(k, x, y0, y0 + H, z, .17, col, base=.12, n=8)
        m.box((x - .06, y0 + H - .2, -a), (x + .06, y0 + H, a), DARK, skip="zZ")
    for z in (-a, a):
        m.box((-L / 2, y0 + H - .16, z - .05), (L / 2, y0 + H, z + .05), DARK, skip="xX", axis=0); m.tube((-L / 2, y0 + H + .1, z), (L / 2, y0 + H + .1, z), .08, .08, DARK, n=8)
        m.box((-L / 2, y0 + .38, z - .17), (L / 2, y0 + .44, z + .17), col, bevel=.01, skip="xX", axis=0)
        for x in np.arange(-L / 2 + .5, L / 2, 1.0): post(k, x, y0, y0 + .38, z, .06, col)
        k.solid((-L / 2, y0, z - .17), (L / 2, y0 + .44, z + .17))
        for x in np.arange(-L / 2, L / 2, 2.): apron(k, x + .02, x + 1.98, y0 + H - .16, z, col, .24)
    m.panel((-L / 2, y0 + H + .16, -a), (L, 0, 0), (0, 0, 2 * a), BOARDS)


# ------------------------------------------------------------- the harbour
def pier(k, w=4., L=12.):
    """Twelve metres of landing stage on piles, along z, level with the quay."""
    m, rng = k.m, k.rng; y = .06
    for z in np.linspace(-L / 2 + 1.0, L / 2 - 1.0, 4):
        for x in (-w / 2 + .3, w / 2 - .3): m.tube((x * 1.06, -4.2, z), (x, y + (.75 if abs(z) > 4 else -.1), z), .16, .14, HULL, n=9, seg=6); k.solid((x - .15, -4, z - .15), (x + .15, y + (.75 if abs(z) > 4 else -.1), z + .15))
        m.beam((-w / 2 - .15, y - .27, z), (w / 2 + .15, y - .27, z), .18, .22, HULL, bevel=.012)
        m.beam((-w / 2 + .3, -1.6, z + .1), (w / 2 - .3, y - .4, z + .1), .06, .14, HULL)
    for x in (-w / 2 + .4, 0, w / 2 - .4): m.box((x - .09, y - .18, -L / 2), (x + .09, y - .06, L / 2), HULL, skip="Y", seg=6, axis=2)
    n = int(L / .27); g = np.linspace(-L / 2, L / 2, n + 1)
    for p, q in zip(g[:-1], g[1:]): m.box((-w / 2 + rng.uniform(-.05, .05), y - .06, p + .006), (w / 2 + rng.uniform(-.05, .05), y + rng.uniform(-.007, .003), q - .006), DECK.tinted(.62 + .28 * rng.random()), skip="", seg=3, axis=0)
    k.solid((-w / 2, y - .3, -L / 2), (w / 2, y, L / 2)); k.mark("post", 0, y, 0)


def ship(k, L, W, deck, mast=0., tilt=True, cargo="sacks"):
    """A flat-bottomed river ship lying at anchor, bow to +z. Heights go by the water; the quay is 0."""
    m, rng = k.m, k.rng; n = 29; s = np.linspace(-1, 1, n); z = s * L / 2
    half = W / 2 * np.where(s > .35, 1 - .50 * (np.clip(s - .35, 0, 1) / .65) ** 2.0, np.where(s < -.5, 1 - .26 * (np.clip(-s - .5, 0, 1) / .5) ** 1.6, 1.))      # square bow, broad stern
    yb = WATER - .75 + 1.35 * np.clip((np.abs(s) - .55) / .45, 0, 1) ** 1.8; yd = WATER + deck + .75 * np.clip((s - .55) / .45, 0, 1) ** 1.7 + .55 * np.clip((-s - .6) / .4, 0, 1) ** 1.5
    yg = yd + .42; flare = .80
    q = np.linspace(0, 1, 7)
    for sd in (-1, 1):
        P = np.stack([np.stack([sd * half * (flare + (1 - flare) * np.sin(v * np.pi / 2)), yb + (yg - yb) * v, z], -1) for v in q], 1)
        dz = np.gradient(half, z); N = np.stack([np.full(n, sd * 1.), np.full(n, -.2), -dz * 1.0], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True)
        m.grid(P, HULL, np.stack([np.broadcast_to(z[:, None], (n, 7)), P[..., 1]], -1), n=np.broadcast_to(N[:, None], P.shape), tint=np.clip((P[..., 1:2] - WATER + .5) * .8, .45, 1.) * np.ones(3))
        inner = np.stack([np.stack([sd * (half - .10), yd + (yg - yd) * v, z], -1) for v in (0, 1)], 1); m.grid(inner, HULL.tinted(.85), np.stack([np.broadcast_to(z[:, None], (n, 2)), inner[..., 1]], -1), n=np.broadcast_to(-N[:, None], inner.shape))
        m.sweep(np.stack([sd * (half - .05), yg, z], -1), [(-.11, -.05), (.11, -.05), (.11, .05), (-.11, .05)], HULL.tinted(.8), smooth=True)
        m.sweep(np.stack([sd * (half * .985 + .02), yg - .45, z], -1), [(-.05, -.09), (.05, -.09), (.05, .09), (-.05, .09)], HULL.tinted(.62), smooth=True)
        for a in range(0, n - 1, 2):
            b = min(a + 2, n - 1); k.hull(np.array([(sd * (half[a] - .14), yb[a], z[a]), (sd * half[a], yb[a], z[a]), (sd * half[b], yb[b], z[b]), (sd * (half[b] - .14), yb[b], z[b])]), np.array([(sd * (half[a] - .14), yg[a], z[a]), (sd * half[a], yg[a], z[a]), (sd * half[b], yg[b], z[b]), (sd * (half[b] - .14), yg[b], z[b])]))
    for e, i in ((1, -1), (-1, 0)):                                   # the square ends
        P = np.array([[(-half[i] * flare, yb[i], z[i]), (-half[i], yg[i] + .1, z[i])], [(half[i] * flare, yb[i], z[i]), (half[i], yg[i] + .1, z[i])]]); m.grid(P, HULL, P[..., :2], n=np.array([0, -.2, e * 1.])); m.grid(P - (0, 0, e * .1), HULL.tinted(.8), P[..., :2], n=np.array([0, .1, -e * 1.])); m.beam((-half[i] - .1, yg[i] + .1, z[i]), (half[i] + .1, yg[i] + .1, z[i]), .24, .16, HULL.tinted(.7), bevel=.02)
        k.solid((-half[i], yb[i], z[i] - .08), (half[i], yg[i] + .15, z[i] + .08))
    P = np.stack([np.stack([v * (half - .10), yd, z], -1) for v in (-1, -.33, .33, 1)], 1); m.grid(P, DECK.tinted(.75), P[..., [2, 0]], n=np.array([0, 1., 0]))
    P = P * [flare, 0, 1] + np.stack([0 * yb, yb, 0 * yb], -1)[:, None]; m.grid(P, HULL.tinted(.4), P[..., [2, 0]], n=np.array([0, -1., 0]))
    for i in range(0, n - 1, 2):
        j = min(i + 2, n - 1); lo = np.array([(-half[i], yb[i], z[i]), (half[i], yb[i], z[i]), (half[j], yb[j], z[j]), (-half[j], yb[j], z[j])]); hi = np.array([(-half[i], yd[i], z[i]), (half[i], yd[i], z[i]), (half[j], yd[j], z[j]), (-half[j], yd[j], z[j])]); k.hull(lo, hi)
    for q_ in np.arange(-L * .36, L * .36, 1.9): i = np.interp(q_, z, half); m.beam((-i, np.interp(q_, z, yd) + .02, q_), (i, np.interp(q_, z, yd) + .02, q_), .10, .07, HULL.tinted(.7))
    D = WATER + deck
    # The house of mats amidships and aft, bent bamboo with reed over it.
    za, zb = (-L * .33, -L * .02); hw = W / 2 - .42; ht = 1.95; a = np.linspace(0, np.pi, 13); bow = lambda f: (np.cos(f) * hw, D + .55 + (ht - .55) * np.sin(f))
    X, Y = bow(a); Z = np.linspace(za, zb, 9)
    P = np.stack([np.broadcast_to(X[:, None], (13, 9)), np.broadcast_to(Y[:, None], (13, 9)) + .025 * np.sin(Z * 5), np.broadcast_to(Z[None], (13, 9))], -1); N = np.stack([np.broadcast_to(np.cos(a)[:, None], (13, 9)), np.broadcast_to(np.sin(a)[:, None], (13, 9)), 0 * P[..., 0]], -1)
    m.grid(P, MAT, np.stack([P[..., 2], np.broadcast_to((a * hw)[:, None], (13, 9))], -1), n=N); m.grid(P - N * .05, MAT.tinted(.5), np.stack([P[..., 2], np.broadcast_to((a * hw)[:, None], (13, 9))], -1), n=-N)
    for q_ in np.linspace(za, zb, 6): m.sweep(np.stack([X * 1.02, Y + .03, np.full(13, q_)], 1), [(-.03, -.02), (.03, -.02), (.03, .02), (-.03, .02)], SPLIT, up=(0, 0, 1), smooth=True)
    for sd in (-1, 1): m.box((sd * hw - .03, D, za), (sd * hw + .03, D + .58, zb), HULL.tinted(.8), skip="y", seg=4, axis=2); k.solid((sd * hw - .06, D, za), (sd * hw + .06, D + .9, zb))
    for i in range(6): k.hull(*[np.array([(bow(f)[0], bow(f)[1] + o, q_) for f, q_ in ((np.pi * i / 6, za), (np.pi * (i + 1) / 6, za), (np.pi * (i + 1) / 6, zb), (np.pi * i / 6, zb))]) for o in (-.12, .0)])
    k.room((-hw, D, za), (hw, D + ht, zb)); k.lamp(0, D + 1.5, (za + zb) / 2); lantern(k, .4, D + ht + .1, zb + .25, .15, .32, drop=.1)
    # Rudder and its post, an oar, the anchor of wood and stone, rope.
    m.box((-.05, WATER - 1.1, -L / 2 - 1.0), (.05, WATER + .3, -L / 2 - .12), HULL.tinted(.7), bevel=.02); m.tube((0, WATER - .9, -L / 2 - .16), (0, yg[0] + .9, -L / 2 - .1), .08, .07, HULL, n=8); m.beam((0, yg[0] + .8, -L / 2 - .1), (0, yg[0] + .75, -L / 2 + 1.7), .08, .07, HULL)
    m.beam((W / 2 - .5, D + .1, zb + .8), (W / 2 - .8, yd[-1] + .5, L / 2 - .4), .07, .09, RAW)
    for r_ in (.26, .20, .14): t = np.linspace(0, 6.283, 17); m.sweep(np.stack([-W * .2 + r_ * np.cos(t), np.full(17, yd[-3] + .06 + (.26 - r_) * .4), L / 2 - 1.5 + r_ * np.sin(t)], 1), [(np.cos(b) * .03, np.sin(b) * .03) for b in np.linspace(0, 6.283, 6)[:-1]], ROPE, smooth=True)
    if mast:
        zm = L * .12; m.tube((0, D - .3, zm), (0, D + mast, zm), .15, .08, HULL.tinted(1.2), n=10, seg=8); m.lathe((0, D + mast, zm), [(.10, 0), (.12, .06), (0, .16)], HULL, n=8); k.solid((-.15, D, zm - .15), (.15, D + mast, zm + .15)); m.box((-.4, D, zm - .4), (.4, D + .35, zm + .4), HULL, bevel=.03, skip="y"); k.solid((-.4, D, zm - .4), (.4, D + .35, zm + .4))
        for sd in (-1, 1): m.tube((0, D + mast * .95, zm), (sd * (W / 2 - .1), D + .4, zm - 1.6), .013, .013, ROPE, n=4, seg=4); m.tube((0, D + mast * .95, zm), (sd * .3, yg[-1], L / 2 - .2), .013, .013, ROPE, n=4, seg=4) if sd > 0 else None
        # The sail of cloth and battens, let down in folds on its boom.
        for i in range(7): y = D + 1.25 + i * .13; m.tube((-.25, y, zm - 2.6), (.05 + .03 * (i % 2), y + .03, zm + 2.3), .035, .03, SPLIT, n=6); 
        P = np.stack([np.stack([-.10 + .14 * np.cos(np.arange(15) * np.pi) + .02 * i, D + 1.22 + np.arange(15) * .062, np.full(15, q_)], -1) for i, q_ in enumerate(np.linspace(zm - 2.5, zm + 2.2, 8))], 0); m.grid(P, SAIL, np.stack([P[..., 2], P[..., 1]], -1), n=np.array([1., 0, 0])); m.grid(P, SAIL, np.stack([P[..., 2], P[..., 1]], -1), n=np.array([-1., 0, 0]), flip=True)
        k.solid((-.3, D + 1.2, zm - 2.6), (.2, D + 2.15, zm + 2.3))
    z0, z1 = zb + 1.0 + (0 if not mast else 0), (L * .12 - 2.9 if mast and False else L * .33)
    if cargo == "sacks":
        for j in range(3):
            for i, x in enumerate(np.arange(-W / 2 + .9, W / 2 - .8, .62)):
                for q_ in np.arange(L * .22, L * .33 - .3 * j, .9): goods.lying_sack(k, x, D + .02 + j * .26, q_, .8, .22, cloth(.60, .54, .42), 1.57 + rng.normal(0, .05))
        k.solid((-W / 2 + .6, D, L * .22 - .4), (W / 2 - .5, D + .62, L * .33 + .2))
    else:
        for x, z_, y, a_ in ((-.7, L * .24, 0, .1), (.4, L * .24, 0, -.05), (-.2, L * .24, .62, .2), (-.6, L * .30, 0, .0)): goods.crate(k, x, D + y, z_, .85, .60, .70, a_, STRAW if y else None)
        for x in (.5, 1.0): goods.jar(k, x, D, L * .31, .24, .7, goods.BROWN_GLAZE, "wood")
        k.solid((-1.2, D, L * .24 - .4), (.9, D + .62, L * .24 + .4)); k.solid((-1.1, D, L * .30 - .4), (1.3, D + .65, L * .31 + .3))
    k.mark("deck", W * .22, D, zb + .7); k.box((-W / 2 + .3, WATER, -L * .4), (W / 2 - .3, D, L * .4))


def ship_river(k): ship(k, 20., 4.8, .95, 9.5, cargo="crates")
def ship_grain(k): ship(k, 15., 4.0, .75, 0., cargo="sacks")


def harbour_crane(k):
    """A post with a long arm and a wheel men walk in turn round, for what is too heavy to carry aboard."""
    m = k.m; H = 6.4
    m.block((-1.5, 0, -1.5), (1.5, .3, 1.5), SLAB, skip="y", cell=1.); k.solid((-1.5, -.1, -1.5), (1.5, .3, 1.5))
    m.tube((0, .3, 0), (0, H, 0), .24, .18, HULL.tinted(1.1), n=12, seg=6); k.solid((-.22, .3, -.22), (.22, H, .22))
    for a in range(4): c, s = np.cos(a * np.pi / 2 + .78), np.sin(a * np.pi / 2 + .78); m.beam((c * 1.6, .3, s * 1.6), (c * .1, 3.2, s * .1), .16, .18, HULL)
    m.beam((0, H - .3, -2.6), (0, H + 1.5, 5.6), .20, .28, HULL.tinted(1.1), bevel=.02); m.beam((0, H + .9, 0), (0, H + 1.45, 5.2), .03, .03, ROPE); m.beam((0, H + .9, 0), (0, H - .15, -2.5), .03, .03, ROPE); m.tube((0, H - .3, 0), (0, H + 1.0, 0), .16, .12, HULL, n=10)
    m.block((-.55, H - 1.1, -3.0), (.55, H - .35, -2.2), RUBBLE, cell=.5)
    m.tube((0, H + 1.35, 5.4), (0, 2.6, 5.4), .025, .025, ROPE, n=6, seg=3)
    for i, (x, y) in enumerate(((-.3, 2.1), (.3, 2.1), (0, 2.42))): goods.lying_sack(k, x, y, 5.4, .8, .24, cloth(.58, .52, .40), 1.57)
    m.tube((-.75, 1.35, -.45), (.75, 1.35, -.45), .13, .13, HULL, n=10)
    for s in (-1, 1):
        for a in range(4): c, q = np.cos(a * np.pi / 2), np.sin(a * np.pi / 2); m.beam((s * .7, 1.35, -.45), (s * .7, 1.35 + c * .8, -.45 + q * .8), .05, .06, RAW)
    k.mark("post", 1.1, .3, 1.0)


# ------------------------------------------------------- shops of the avenue
def shop_e(k):
    shop_two(k, 10.5, 9, (3.02, 3.62, 3.02), ("window", "open", "boards"), text="永昌布", wood=VERMILION.tinted(.42), leaves=GREENBLACK, lat="step", lat2="lantern", stock=("mixed", "bowls"), wares=cloth_wares, H=3.2, H2=2.75, y0=.45, rail_kind="fret", board_look=Look(PLASTER, (.05, .10, .22), .2), flag=("布", (.42, .09, .06)), art=False)


def shop_e_2(k):
    shop_two(k, 10.5, 9, (3.02, 3.62, 3.02), ("counter", "leaves", "window"), text="玉和茶", wood=GREEN.tinted(.55), leaves=OXBLOOD, lat="grid", lat2="step", stock=("jars", "mixed"), wares=tea_wares, H=3.1, H2=2.7, y0=.40, rail_kind="step", tails=False, flag=("茶", (.12, .26, .20)), art=False)
