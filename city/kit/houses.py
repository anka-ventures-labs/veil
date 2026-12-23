"""Hard-gabled brick and timber houses: shops, dwellings, wings.

Proportions: bay to column height 10 to 8, column height 11 diameters, eave
overhang 3/10 of the column, plinth edge 4/5 of the overhang out (Gongcheng
Zuofa; Ma Bingjian). Pingyao shops are taller in the bay than the rule since
they carry two rows of lights over the boards (photographs, docs/KIT.md).
"""
import numpy as np

import goods
from kit import paper
from looks import *
from mesh import Look, spline, unit
from parts import *
from roof import Roof, Section, Style


def style_of(kind, **more):
    if kind == "house":
        s = dict(wood=DARK, fly=DARK, rafter=DARK, edge=OXBLOOD)
    elif kind == "plain":
        s = dict(wood=RAW, fly=RAW, rafter=RAW, edge=RAW, ridge_h=.28)
    elif kind == "shop":
        s = dict(wood=BLACK, fly=GREENBLACK, rafter=BLACK, edge=OXBLOOD, ridge_h=.42, ridge_w=.22)
    s.update(more)
    return Style(**s)


def gable_roof(k, w, zf, out, back, eave_y, style, steps=3, raises=(.5, .66, .86), over=.06, rp=.105):
    """Roof over a gable house. eave_y is the axis of the front purlin."""
    B = (zf + out - back) / 2; cz = (zf + out + back) / 2
    drop = .035 + .02 + style.dia * .95 + .02 + style.dia
    n = len(raises)
    f = Section(out, [(B - out) / n] * n, raises, eave_y + rp + drop)
    r = Roof("gable", w / 2 + over, B, f, style, k.m, at=(0, cz), rise=.07)
    r.back = back
    return r


def gable_solid(k, r, half=None, thick=.16, n=4):
    d = np.concatenate([[0], np.linspace(r.over * .9, r.B, n)])
    y = r.f(d) + .09
    A = half or r.A
    for s in (1, -1):
        for i in range(len(d) - 1):
            z0, z1 = r.cz + s * (r.B - d[i]), r.cz + s * (r.B - d[i + 1])
            k.ramp(-A, A, z0, z1, y[i], y[i + 1], thick=thick)


def gables(k, r, w, d, zf, y0, t=.42, look=GREY_BRICK, inner=None, pier=.34, courses=None, foot=.95, tails=True, back=None, fromy=None, verge=True, top_z=None):
    """Both gable walls with piers, corbelled heads, raking courses and verge."""
    zb = -d / 2 if back is None else back
    base = y0 if fromy is None else fromy
    zp = zf + pier
    def top(z):
        return r.f(r.B - np.abs(z - r.cz)) - .07
    for s in (1, -1):
        x = s * (w / 2 - t / 2)
        if s > 0: a, b, T = (x, zp), (x, zb), (lambda q: top(zp - q))
        else: a, b, T = (x, zb), (x, zp), (lambda q: top(zb + q))
        wall(k, a, b, base, T, t, look, inner, ends=(1, 1), foot=(base + foot, .02, DADO) if foot else None, cell=.6)
        # Head of the pier under the eave.
        ye = float(r.f(.12)) - .10
        n = 9
        corbels(k, x - t / 2, x + t / 2, zp, ye - .62, ye + .02, r.cz + r.B - zp - .07, look, n)
        k.m.block((x - t / 2 - .015, ye - .70, zp - .3), (x + t / 2 + .015, ye - .63, zp + .02), CUT_BRICK, skip="z")
        raking(k, r, s * w / 2, s)
        if verge: r.verge(s, tails)


def closed_eave(k, r, w, zb, look=GREY_BRICK, y0=None, n=5):
    """Rear eave without rafters: brick courses stepped out under the tiles (LDK: feng hu yan)."""
    ye = float(r.f(.05)) - .06
    h = .075
    reach = zb - (r.cz - r.B) - .05
    for i in range(n):
        out = reach * (i + 1) / n
        k.m.block((-w / 2, ye - h * (n - i), zb - out), (w / 2, ye - h * (n - i - 1) - .005, zb + .2), CUT_BRICK.tinted(.92 + .08 * k.rng.random()), skip="ZY", cell=.9)


def transom(k, x0, x1, ya, yb, z, look, rows=1, kind="step", panel=.8, art=False, bar=None):
    """Lights over the doors: framed lattices, or painted boards (photo)."""
    m = k.m
    e = np.linspace(ya, yb, rows + 1)
    for j in range(rows):
        a, b = e[j], e[j + 1]
        boards = art and j == 0 and rows > 1
        if boards: b = e[j + 1]
        n = max(1, int(round((x1 - x0) / (panel * (1. if not boards else .72)))))
        q = np.linspace(x0, x1, n + 1)
        if j: rail(k, x0, x1, a - .035, z, .07, .10, look)
        for p in q[1:-1]: post(k, p, a + (.035 if j else 0), b - (.035 if j < rows - 1 else 0), z, .06, look, .09)
        for p, s in zip(q[:-1], q[1:]):
            p, s = p + (.03 if p > x0 else 0), s - (.03 if s < x1 else 0)
            lo, hi = a + (.035 if j else 0), b - (.035 if j < rows - 1 else 0)
            if boards:
                m.panel((p, lo, z + .008), (s - p, 0, 0), (0, hi - lo, 0), OLD_LIME.tinted(.40, .42, .40))
                bars(k, [(p, lo + .008, s, lo + .008), (p, hi - .008, s, hi - .008), (p + .008, lo, p + .008, hi), (s - .008, lo, s - .008, hi)], look, .02, .02, z)
                m.panel((s, lo, z - .008), (-(s - p), 0, 0), (0, hi - lo, 0), BOARDS)
            else:
                with k.at(p, lo, z - .022): leaf(k, s - p, hi - lo, kind, look, skirt=0, thick=.045, bar=bar)


def bay(k, x0, x1, y0, z, head, top, kind, look, inside=None, rows=2, lat="step", art=True, bar=None, door_look=None, inner=1.6):
    """Fill one bay of a timber front from column to column. y0 floor, head the
    door height, top the underside of the architrave."""
    m = k.m
    w = x1 - x0
    sill = .10
    door_look = door_look or look
    if kind != "wall":
        rail(k, x0, x1, y0 + head, z, .13, .13, look)
        if top - y0 - head - .13 > .22:
            transom(k, x0, x1, y0 + head + .13, top, z, look, rows, lat, art=art, bar=bar)
    if kind == "leaves":                               # four screen leaves, the middle pair the way in
        n = 4 if w > 2 else 2
        rail(k, x0, x1, y0, z, .07, .12, look)
        lw = (w - .12) / n
        for s, x in ((-1, x0), (1, x1)): post(k, x - s * .03, y0 + .07, y0 + head, z, .06, look, .11)
        for i in range(n):
            if n == 4 and i in (1, 2): continue
            with k.at(x0 + .06 + lw * i + .003, y0 + .075, z - .028): leaf(k, lw - .006, head - .08, lat, door_look, bar=bar)
        def draw(k_, lw_, h, s):
            with k.at(0 if s > 0 else -lw_, .075, -.028): leaf(k_, lw_, h - .08, lat, door_look, both=True, bar=bar)
        k.door((x0 + x1) / 2, y0, z, 2 * lw if n == 4 else w - .12, head, draw)
        if n == 4:
            for a, b in ((x0, x0 + .06 + lw), (x1 - .06 - lw, x1)): k.solid((a, y0, z - .06), (b, y0 + head, z + .06))
    elif kind == "window":                             # brick breast, sill, casements
        h = .92
        m.block((x0, y0, z - .13), (x1, y0 + h - .07, z + .11), GREY_BRICK, skip="yxX", cell=.5)
        m.box((x0, y0 + h - .07, z - .15), (x1, y0 + h, z + .15), look, bevel=.01, skip="xX", ease=False)
        n = max(2, int(round(w / .72))); lw = w / n
        for i in range(n):
            with k.at(x0 + lw * i + .003, y0 + h, z - .028): leaf(k, lw - .006, head - h, lat, door_look, skirt=0, bar=bar)
        k.solid((x0, y0, z - .12), (x1, y0 + head, z + .12))
    elif kind == "boards":
        rail(k, x0, x1, y0, z, .09, .14, look)
        boarding(k, x0, x1, y0 + .09, y0 + head, z, door_look)
        k.solid((x0, y0, z - .06), (x1, y0 + head, z + .06))
    elif kind == "open":                               # boards taken down, a few stacked at the side
        rail(k, x0, x1, y0 - .01, z, .07, .14, look, tint=np.full(3, 1.4))
        for i in range(5):
            with k.at(x0 + .16 + .05 * i, y0 + .06, z - .22 - .012 * i): m.beam((0, 0, 0), (.10, head - .15, -.05), .26, .034, door_look, up=(1, 0, 0), bevel=.004, tint=np.full(3, np.exp(k.rng.normal(0, .15))))
        k.solid((x0, y0, z - .35), (x0 + .42, y0 + head, z - .06))
    elif kind == "counter":                            # counter to the street, boards down above it
        goods.counter(k, x0 + .02, x1 - .02, y0, z - .22, h=.95, d=.55, look=look)
    elif kind == "plank":                              # pair of plank doors between side panels
        dw = min(1.5, w - .5); a, b = (x0 + x1) / 2 - dw / 2, (x0 + x1) / 2 + dw / 2
        for p, q in ((x0, a - .10), (b + .10, x1)):
            if q - p < .05: continue
            m.panel((p, y0 + .3, z), (q - p, 0, 0), (0, head - .3, 0), door_look); m.panel((q, y0 + .3, z - .03), (p - q, 0, 0), (0, head - .3, 0), door_look)
            m.box((p, y0, z - .08), (q, y0 + .32, z + .08), look, bevel=.008, skip="yxX")
            m.box((p + .06, y0 + .5, z), (q - .06, y0 + head - .15, z + .02), door_look, bevel=.012, skip="z")
            k.solid((p, y0, z - .07), (q, y0 + head, z + .07))
        for q in (a - .05, b + .05): post(k, q, y0, y0 + head, z, .10, look, .13)
        rail(k, a, b, y0 - .01, z, .10, .10, look, tint=np.full(3, 1.5))
        def draw(k_, lw_, h, s):
            with k.at(0, .10, -.028): plank_leaf(k_, lw_, h - .11, s, door_look)
        k.door((a + b) / 2, y0, z, dw, head, draw)
        for q in (a - .02, b + .02): m.box((q - .10, y0, z - .02), (q + .10, y0 + .26, z + .22), SLAB, bevel=.02, skip="yz", ease=True)
    elif kind == "wall":                               # plastered wall on a brick foot, with a barred window
        t = .24
        hole = (w / 2 - .5, w / 2 + .5, y0 + 1.15, y0 + 2.0)
        wall(k, (x0, z), (x1, z), y0, top, t, OLD_LIME, LIME, holes=[hole] if w > 1.6 else [], jamb=look, foot=(y0 + .9, .03, GREY_BRICK), cell=.6)
        if w > 1.6:
            with k.at(x0 + hole[0], hole[2], z - .02): leaf(k, 1.0, .85, "bars", look, skirt=0, bar=bar)


def front_frame(k, w, zf, y0, H, D, cols, look, t=.42, purl=.105, board=.13, arch=.22, bases=.20, solid=True, paint=None, inner=None):
    """Columns, architrave, cushion board and purlin along a front."""
    m = k.m
    end = w / 2 - t
    for x in cols: column(k, x, y0, y0 + H + .03, zf, D, look, base=bases, solid=solid)
    for s in (-1, 1): post(k, s * (end + .05), y0, y0 + H, zf, .10, look, D * .9)
    m.box((-end, y0 + H - arch, zf - .055), (end, y0 + H, zf + .055), look, bevel=.012, skip="xX", ease=False)
    m.box((-end, y0 + H, zf - .025), (end, y0 + H + board, zf + .025), look, skip="xXyY")
    m.tube((-end, y0 + H + board + purl, zf), (end, y0 + H + board + purl, zf), purl, purl, look, n=12, caps=(0, 0))
    for x in cols:                                     # beam noses through the column heads
        m.box((x - D * .42, y0 + H - .02, zf - .4), (x + D * .42, y0 + H + board + purl * .9, zf + D * .95), look, bevel=.02, ease=True, axis=2)


def shop(k, w, d, bays, fills, H=3.55, y0=.36, D=.24, out=.95, text="茶", sign_w=1.9, lat="step", wood=BLACK, leaves=None, art=True, bar=None,
         stock=("mixed", "mixed"), lights=2, awn=None, flag=None, tails=True, brick=GREY_BRICK, room=3.6, ink=GOLD, board_look=INK, wares=None, rows=2):
    """One-storey shop: open timber front between brick gables, a sale room, stores behind."""
    m = k.m; rng = k.rng
    t = .42
    zf = d / 2 - .55
    k.open = True
    st = style_of("shop", wood=wood, rafter=wood, fly=GREENBLACK if wood is BLACK else wood)
    r = gable_roof(k, w, zf, out, -d / 2 - .20, y0 + H + .13 + .105, st)
    r.clear = w / 2 - t
    r.tiles(); r.eave([r.sides[0]]); r.main_ridge(w / 2 - .03)
    gables(k, r, w, d, zf, 0, t, brick, OLD_LIME, tails=tails, foot=1.0)
    gable_solid(k, r)
    plinth(k, -w / 2 + .02, w / 2 - .02, -d / 2 + .1, d / 2, y0, kerbs="Z")
    # Back wall, corbelled to the tiles, two small high windows.
    ye = float(r.f(.05)) - .05
    holes = [(w * f - .35, w * f + .35, y0 + 1.7, y0 + 2.3) for f in (.28, .72)]
    wall(k, (w / 2 - t, -d / 2 + .19), (-w / 2 + t, -d / 2 + .19), 0, ye, .38, brick, holes=[(a - t, b - t, c, e) for a, b, c, e in holes], foot=(1.0, .02, DADO), solid=True)
    for a, b, c, e in holes:
        with k.at(w / 2 - b, c, -d / 2 + .14): 
            for i in range(6): m.tube((.06 + i * .116, 0, 0), (.06 + i * .116, .6, 0), .013, .013, IRON, n=5, seg=1, caps=(0, 0))
            m.panel((.7, 0, .12), (-.7, 0, 0), (0, .6, 0), paper(rng.random()))
    closed_eave(k, r, w - .02, -d / 2)
    cols = list(np.cumsum([-(w / 2 - t) + 0] + list(bays))[1:-1])
    front_frame(k, w, zf, y0, H, D, cols, wood)
    # Bays.
    edges = [-(w / 2 - t) + .10] + [c for x in cols for c in (x - D / 2 + .01, x + D / 2 - .01)] + [w / 2 - t - .10]
    head = 2.28
    for i, fill in enumerate(fills):
        a, b = edges[2 * i], edges[2 * i + 1]
        bay(k, a, b, y0, zf, head, y0 + H - .22, fill, wood, rows=rows, lat=lat, art=art, bar=bar, door_look=leaves)
        spandrel(k, a, y0 + H - .22, zf + .07, 1, .50, .22, wood, .035); spandrel(k, b, y0 + H - .22, zf + .07, -1, .50, .22, wood, .035)
    # Sale room.
    zp = zf - room
    wall(k, (-(w / 2 - t), zp), (w / 2 - t, zp), y0, y0 + H + .02, .16, LIME.tinted(.8), GREY_LIME, holes=[(.5, 1.45, y0, y0 + 2.05)], jamb=wood)
    m.panel((-(w / 2 - t) + .5, y0, zp - .5), (.95, 0, 0), (0, 2.05, 0), cloth(.10, .12, .17))   # curtain to the store
    m.panel((-(w / 2 - t), y0 + H, zp), (w - 2 * t, 0, 0), (0, 0, room - .05), BOARDS.tinted(.8), turn=False)
    for x in (*cols, ): m.box((x - .10, y0 + H - .26, zp), (x + .10, y0 + H + .01, zf - .1), wood, bevel=.012, skip="zZ", ease=False)
    for q in np.arange(-(w / 2 - t) + .35, w / 2 - t, .55): m.box((q - .035, y0 + H - .08, zp), (q + .035, y0 + H, zf - .1), wood, skip="zZY", seg=3)
    k.room((-(w / 2 - t), y0, zp), (w / 2 - t, y0 + H, zf))
    k.box((-w / 2, 0, -d / 2), (w / 2, ye, zp - .1))
    xs = np.linspace(-(w / 2 - t), w / 2 - t, 4)
    for i, s in enumerate(stock):
        x0, x1 = (xs[0] + 1.75, xs[2] - .1) if i == 0 else (xs[2] + .1, xs[3] - .15)
        goods.shelves(k, (x0 + x1) / 2, y0, zp + .085, x1 - x0, 2.15, fill=s, look=wood if wood is not RAW else DARK)
    if wares: wares(k, y0, zf, zp, w / 2 - t, edges)
    # What is out front.
    if text: sign(k, 0, y0 + H - .42, zf + .36, sign_w, .62, text, board_look, ink)
    for x in (cols if lights == 2 else [0]): lantern(k, x, y0 + H + .02, zf + .52, .19, .44)
    k.lamp(-w * .22, y0 + 2.5, zf - 1.7); k.lamp(w * .22, y0 + 2.5, zf - 1.7)
    if flag: banner(k, w / 2 - .24, y0 + 2.75, zf + .36, .42, .95, flag[0], flag[1])
    if awn: goods.awning(k, *awn)
    steps(k, 0, d / 2, y0, 2.6, n=2, sides=False)
    k.mark("post", -w * .2, y0, zf - 1.1, 0); k.mark("door", 0, y0, zf + .4, 0)
    return r


def tea_wares(k, y0, zf, zp, half, e):
    rng = k.rng
    for x in np.arange(e[4] + .3, e[5] - .2, .42):
        if rng.random() < .75: goods.basket(k, x, y0 + .95, zf - .20, .17, .13, goods.GRAINS[[3, 5, 3, 1][rng.integers(4)]])
    goods.abacus(k, e[4] + .5, y0 + .95, zf - .40, .3)
    for x in (e[0] + .35, e[0] + .85, e[0] + 1.35, e[0] + 1.9): goods.jar(k, x, y0, zp + .75 + rng.uniform(0, .2), rng.uniform(.17, .22), rng.uniform(.42, .56), [goods.BROWN_GLAZE, goods.BLACK_GLAZE][rng.integers(2)])
    goods.counter(k, e[0] + .4, e[1] - .2, y0, zf - 1.25, look=DARK)
    for x in np.arange(e[0] + .6, e[1] - .4, .36): goods.jar(k, x, y0 + .98, zf - 1.25, .085, .21, goods.CELADON, "wood", 10)


def grain_wares(k, y0, zf, zp, half, e):
    rng = k.rng
    for i, x in enumerate(np.arange(e[4] + .28, e[5] - .2, .50)): goods.sack(k, x, y0, zf - .95, .22, .55, cloth(.62, .54, .40), goods.GRAINS[i % 6])
    for i, x in enumerate(np.arange(e[0] + .30, e[1] - .2, .56)):
        goods.sack(k, x, y0, zf - .55, .24, .60, cloth(.60, .52, .38), goods.GRAINS[(i + 2) % 6])
        goods.lying_sack(k, x + .1, y0, zp + .75, .8, .24, cloth(.58, .50, .37), .1); goods.lying_sack(k, x + .05, y0 + .27, zp + .75, .8, .24, cloth(.62, .54, .4), -.05)
    for x in np.arange(e[4] + .3, e[5] - .2, .42): goods.basket(k, x, y0 + .95, zf - .20, .18, .12, goods.GRAINS[rng.integers(6)])


def cloth_wares(k, y0, zf, zp, half, e):
    rng = k.rng
    for i, x in enumerate(np.arange(e[4] + .45, e[5] - .3, .85)):
        for j in range(3): goods.bolt(k, x + rng.uniform(-.04, .04), y0 + .95 + (.13 if j == 2 else 0), zf - .33 + (.17 * j if j < 2 else .08), .75, .075, goods.DYES[(i * 3 + j) % 7], rng.normal(0, .05))
    goods.counter(k, e[0] + .35, e[1] - .15, y0, zf - 1.15, look=DARK)
    for i, x in enumerate(np.arange(e[0] + .75, e[1] - .4, .6)): goods.folded(k, x, y0 + .98, zf - 1.15, .42, .30, int(rng.integers(2, 6)), [goods.DYES[v] for v in rng.permutation(7)], rng.normal(0, .06))
    for i, x in enumerate(np.linspace(e[0] + .3, e[1] - .3, 4)):     # lengths hung to show
        c = goods.DYES[(i * 2 + 1) % 7]
        P = np.stack([np.stack([np.linspace(-.22, .22, 9) + x, np.full(9, y0 + 2.15 - q * 1.05), zf - .32 + .03 * np.sin(np.linspace(0, 9, 9) + i) * (.4 + q)], 1) for q in np.linspace(0, 1, 7)], 1)
        for f in (0, 1): k.m.grid(P, cloth(*c), P[..., :2], flip=bool(f))
    k.m.tube((e[0], y0 + 2.16, zf - .32), (e[1], y0 + 2.16, zf - .32), .018, .018, DARK, n=6)


def shop_a(k): 
    shop(k, 10.5, 8, (3.02, 3.62, 3.02), ("window", "open", "counter"), text="茶昌永", stock=("jars", "parcels"), wares=tea_wares, flag=("茶", (.30, .06, .04)), lat="step")


def shop_a_2(k):
    shop(k, 10.5, 8, (3.02, 3.62, 3.02), ("open", "leaves", "counter"), text="米和太", wood=DARK, leaves=OXBLOOD, stock=("mixed", "jars"), wares=grain_wares, lat="grid", H=3.35, art=False, y0=.30,
         flag=("米", (.62, .56, .42)), lights=2, tails=False)


def shop_a_3(k):
    shop(k, 10.5, 8, (3.02, 3.62, 3.02), ("counter", "open", "boards"), text="布義大", wood=GREENBLACK, leaves=DOOR, stock=("cloth", "cloth"), wares=cloth_wares, lat="lantern", H=3.65, y0=.42, D=.25,
         flag=("布", (.10, .14, .26)))


# --------------------------------------------------------- two-storey shops
def shop_two(k, w, d, bays, fills, H=2.95, H2=2.55, y0=.36, D=.25, out=.9, text="酒正永", wood=BLACK, leaves=None, lat="step", lat2="lantern", art=True, stock=("mixed", "jars"),
             wares=None, gallery=1.05, flag=None, tails=True, brick=GREY_BRICK, room=3.6, rail_kind="step", lights=True, sign_w=1.9, rail_look=None, board_look=INK, ink=GOLD):
    """Two storeys under one gable: shop below, a gallery with a railing above."""
    m, rng = k.m, k.rng
    k.open = True
    t = .42; zf = d / 2 - .55
    y1 = y0 + H + .30                                  # upper floor
    st = style_of("shop", wood=wood, rafter=wood, fly=GREENBLACK if wood is BLACK else wood)
    r = gable_roof(k, w, zf, out, -d / 2 - .20, y1 + H2 + .13 + .105, st, raises=(.5, .64, .8))
    r.clear = w / 2 - t
    r.tiles(); r.eave([r.sides[0]]); r.main_ridge(w / 2 - .03)
    gables(k, r, w, d, zf, 0, t, brick, OLD_LIME, tails=tails, foot=1.0)
    gable_solid(k, r)
    plinth(k, -w / 2 + .02, w / 2 - .02, -d / 2 + .1, d / 2, y0, kerbs="Z")
    ye = float(r.f(.05)) - .05
    e = w / 2 - t
    n = max(1, len(bays) - 1) if w > 6 else 1
    holes = [(2 * e * (i + 1) / (n + 1) - .4, 2 * e * (i + 1) / (n + 1) + .4, y1 + .9, y1 + 1.9) for i in range(n)]
    wall(k, (e, -d / 2 + .19), (-e, -d / 2 + .19), 0, ye, .38, brick, holes=holes, foot=(1.0, .02, DADO))
    for a, b, c, q in holes:
        with k.at(e - (a + b) / 2, c, -d / 2 + .16, np.pi):
            with k.at(-.4, 0, 0): leaf(k, .8, q - c, "grid", wood, skirt=0)
    closed_eave(k, r, w - .02, -d / 2)
    cols = list(np.cumsum([-e] + list(bays))[1:-1])
    # Lower front.
    for x in cols: column(k, x, y0, y1 + H2 + .03, zf, D, wood)
    for s in (-1, 1): post(k, s * (e + .05), y0, y1 + H2, zf, .10, wood, D * .9)
    edges = [-e + .10] + [c for x in cols for c in (x - D / 2 + .01, x + D / 2 - .01)] + [e - .10]
    head = 2.24
    m.box((-e, y0 + H - .2, zf - .06), (e, y0 + H + .02, zf + .06), wood, bevel=.012, skip="xX", ease=False)
    for i, fill in enumerate(fills): bay(k, edges[2 * i], edges[2 * i + 1], y0, zf, head, y0 + H - .2, fill, wood, rows=1, lat=lat, art=False, door_look=leaves)
    # Floor of the gallery: joist ends, a carved fascia, boards.
    lip = zf + .34
    for x in np.arange(-e + .22, e, .48): m.box((x - .05, y0 + H + .02, zf - .6), (x + .05, y1 - .05, lip - .02), wood, skip="zY", seg=2)
    m.box((-e, y1 - .05, zf - gallery - .2), (e, y1, lip + .02), FLOORBOARD, seg=10, axis=0)
    fas = [(0, 0)]
    c = .33; nn = int(2 * e / c)
    for i in range(nn):
        a = 2 * e * i / nn; b = 2 * e / nn
        fas += [(a + b * .12, -.02), (a + b * .3, -.075), (a + b * .5, -.095), (a + b * .7, -.075), (a + b * .88, -.02)]
    poly = [(x - e, y - .16) for x, y in fas] + [(e, -.16), (e, 0), (-e, 0)]
    m.plate(np.array(poly), .03, wood, o=(0, y1 - .02, lip + .03))
    k.solid((-e, y0 + H, zf - gallery - .1), (e, y1, lip + .03))
    rl = rail_look or wood
    xs = [-e + .06, *cols, e - .06]
    for a, b in zip(xs[:-1], xs[1:]): baluster_rail(k, a, b, y1, lip - .09, .86, rl, rail_kind, .08, (1, b == xs[-1]))
    # Upper front: architrave, purlin, screens set back.
    m.box((-e, y1 + H2 - .22, zf - .055), (e, y1 + H2, zf + .055), wood, bevel=.012, skip="xX", ease=False)
    m.box((-e, y1 + H2, zf - .025), (e, y1 + H2 + .13, zf + .025), wood, skip="xXyY")
    m.tube((-e, y1 + H2 + .235, zf), (e, y1 + H2 + .235, zf), .105, .105, wood, n=12, caps=(0, 0))
    for x in cols: m.box((x - D * .42, y1 + H2 - .02, zf - .4), (x + D * .42, y1 + H2 + .22, zf + D * .95), wood, bevel=.02, ease=True, axis=2)
    for i in range(len(bays)):
        apron(k, edges[2 * i], edges[2 * i + 1], y1 + H2 - .22, zf, wood, .24)
        a, b = edges[2 * i], edges[2 * i + 1]
        zg = zf - gallery
        for q in (a - D / 2, b + D / 2): post(k, q, y1, y1 + H2, zg, .16, wood)
        rail(k, a, b, y1, zg, .10, .10, wood); rail(k, a, b, y1 + 2.02, zg, .10, .10, wood)
        c = max(2, int(round((b - a) / .62)))
        c += c % 2
        lw = (b - a) / c
        for j in range(c):
            with k.at(a + lw * j + .003, y1 + .10, zg - .028): leaf(k, lw - .006, 1.92, lat2, leaves or wood, both=False)
        transom(k, a, b, y1 + 2.12, y1 + H2, zg, wood, 1, "grid", .9)
    k.solid((-e, y1, zf - gallery - .1), (e, y1 + H2 + .2, zf - gallery + .05))
    P = np.array([(-e, y1 + H2 + .02, zf - gallery), (2 * e, 0, 0), (0, 0, gallery)])
    m.panel(P[0], P[1], P[2], BOARDS.tinted(.6))
    # Room below.
    zp = zf - room
    wall(k, (-e, zp), (e, zp), y0, y0 + H + .02, .16, LIME.tinted(.8), GREY_LIME, holes=[(.35, 1.25, y0, y0 + 2.05)], jamb=wood)
    m.panel((-e + .35, y0, zp - .5), (.90, 0, 0), (0, 2.05, 0), cloth(.10, .12, .17))
    m.panel((-e, y0 + H, zp), (2 * e, 0, 0), (0, 0, room - .05), BOARDS.tinted(.8))
    for x in cols: m.box((x - .10, y0 + H - .26, zp), (x + .10, y0 + H + .01, zf - .1), wood, bevel=.012, skip="zZ", ease=False)
    for q in np.arange(-e + .35, e, .55): m.box((q - .035, y0 + H - .09, zp), (q + .035, y0 + H, zf - .1), wood, skip="zZY", seg=3)
    k.room((-e, y0, zp), (e, y0 + H, zf)); k.box((-w / 2, 0, -d / 2), (w / 2, ye, zp - .1)); k.box((-w / 2, y1, -d / 2), (w / 2, ye, zf - gallery - .1))
    x0 = -e + 1.45
    if len(bays) > 1:
        mid = (x0 + e) / 2
        for s, (a, b) in zip(stock, ((x0, mid - .1), (mid + .1, e - .15))): goods.shelves(k, (a + b) / 2, y0, zp + .085, b - a, 2.1, fill=s, look=DARK)
    else: goods.shelves(k, (x0 + e) / 2, y0, zp + .085, e - .15 - x0, 2.1, fill=stock[0], look=DARK)
    if wares: wares(k, y0, zf, zp, e, edges)
    sign(k, 0, y1 - .58 if w > 6 else y1 - .55, zf + .44, sign_w, .58, text, board_look, ink, tilt=.18)
    if lights:
        for x in (cols if cols else [-1.4, 1.4]): lantern(k, x, y0 + H, zf + .62, .18, .42, drop=.42)
    k.lamp(0, y0 + 2.4, zf - 1.7)
    if w > 6: k.lamp(w * .3, y0 + 2.4, zf - 1.7)
    if flag: banner(k, w / 2 - .24, y0 + 2.75, zf + .36, .42, .95, flag[0], flag[1])
    steps(k, 0, d / 2, y0, 2.4 if w > 6 else 1.6, n=2, sides=False)
    k.mark("post", 0, y0, zf - 1.1); k.mark("door", 0, y0, zf + .4)
    return r


def wine_wares(k, y0, zf, zp, half, e):
    rng = k.rng
    for x in np.arange(e[0] + .35, e[1] - .2, .62):
        goods.jar(k, x, y0, zf - .75, .27, rng.uniform(.66, .78), goods.BLACK_GLAZE if rng.random() < .5 else goods.BROWN_GLAZE)
        goods.jar(k, x + .1, y0, zp + .85, .24, rng.uniform(.55, .7), goods.BROWN_GLAZE)
    a, b = (e[4], e[5]) if len(e) > 4 else (e[0], e[1])
    goods.counter(k, a + .15, b - .1, y0, zf - 1.35, look=DARK)
    for x in np.arange(a + .4, b - .3, .34):
        if rng.random() < .8: goods.bowls(k, x, y0 + .98, zf - 1.35, .075, int(rng.integers(2, 7)), goods.WHITE_GLAZE)


def bowl_wares(k, y0, zf, zp, half, e):
    rng = k.rng
    a, b = (e[4], e[5]) if len(e) > 4 else (e[0], e[1])
    for x in np.arange(a + .25, b - .15, .27): goods.bowls(k, x, y0 + .95, zf - .25 + rng.uniform(-.05, .05), .10, int(rng.integers(2, 8)), [goods.WHITE_GLAZE, goods.BLUE_GLAZE, goods.CELADON][rng.integers(3)])
    for x in np.arange(e[0] + .3, e[1] - .2, .5): goods.jar(k, x, y0, zf - .8, .2, rng.uniform(.4, .6), [goods.CELADON, goods.BLUE_GLAZE, goods.BROWN_GLAZE][rng.integers(3)], None)


def shop_b(k):
    shop_two(k, 10.5, 9, (3.02, 3.62, 3.02), ("boards", "open", "window"), text="酒正永", wares=wine_wares, flag=("酒", (.12, .17, .27)), art=False)


def shop_b_2(k):
    shop_two(k, 10.5, 9, (3.02, 3.62, 3.02), ("window", "leaves", "counter"), text="和昌公", wood=DARK, leaves=OXBLOOD, lat="lantern", lat2="step", stock=("bowls", "pots"), wares=bowl_wares, H=2.9, H2=2.45, y0=.42,
             rail_kind="bars", tails=False, art=False)


def shop_b_3(k):
    shop_two(k, 10.5, 9, (3.02, 3.62, 3.02), ("open", "boards", "boards"), text="永安米", wood=GREENBLACK, leaves=DOOR, lat="grid", lat2="bars", stock=("jars", "mixed"), wares=grain_store, H=3.0, H2=2.6, y0=.30, rail_kind="fret",
             flag=("米", (.62, .56, .42)), art=False)


def grain_store(k, y0, zf, zp, half, e):
    for i, x in enumerate(np.arange(e[2] + .3, e[3] - .2, .52)): goods.lying_sack(k, x, y0, zf - 1.4, .8, .24, cloth(.58, .50, .37), 1.57)
    for i, x in enumerate(np.arange(e[0] + .9, e[1] - .2, .54)): goods.sack(k, x, y0, zf - .6, .23, .58, cloth(.60, .52, .38), goods.GRAINS[i % 6])


def shop_d(k):
    shop_two(k, 5, 9, (4.16,), ("open",), text="玉寶", wood=BLACK, lat="turtle", lat2="step", stock=("pots",), wares=lambda k_, y0, zf, zp, h, e: goods.counter(k_, e[0] + 1.4, e[1] - .1, y0, zf - 1.3, look=DARK), sign_w=1.35, D=.22, art=False)


# --------------------------------------------------------------- dwellings
def dwelling(k, w, d, bays, fills, H=2.95, y0=.45, D=.22, out=.88, wood=DARK, leaves=None, lat="step", kind="house", brick=GREY_BRICK, porch=0., rear=True, tails=True, chimney=True, light=1, raises=(.5, .64, .8), text=None, back_look=None):
    """House of a courtyard: brick on three sides, screens to the yard."""
    m, rng = k.m, k.rng
    t = .42; zf = d / 2 - .55; e = w / 2 - t
    st = style_of(kind, wood=wood, rafter=wood, fly=wood)
    r = gable_roof(k, w, zf, out, -d / 2 - .18, y0 + H + .13 + .105, st, raises=raises)
    r.clear = e
    r.tiles(); r.eave([r.sides[0]]); r.main_ridge(w / 2 - .03)
    gables(k, r, w, d, zf, 0, t, brick, OLD_LIME, tails=tails, foot=.95)
    gable_solid(k, r)
    plinth(k, -w / 2 + .02, w / 2 - .02, -d / 2 + .1, d / 2, y0, kerbs="Z")
    ye = float(r.f(.05)) - .05
    holes = [(2 * e * f - .3, 2 * e * f + .3, y0 + 1.8, y0 + 2.35) for f in ((.25, .75) if w > 7 else (.5,))]
    wall(k, (e, -d / 2 + .19), (-e, -d / 2 + .19), 0, ye, .38, back_look or brick, holes=holes, foot=(.95, .02, DADO))
    for a, b, c, q in holes:
        with k.at(e - (a + b) / 2, c, -d / 2 + .16, np.pi):
            with k.at(-.3, 0, 0): leaf(k, .6, q - c, "bars", wood, skirt=0)
    closed_eave(k, r, w - .02, -d / 2)
    cols = list(np.cumsum([-e] + list(bays))[1:-1])
    front_frame(k, w, zf, y0, H, D, cols, wood)
    zw = zf - porch
    edges = [-e + .10] + [c for x in cols for c in (x - D / 2 + .01, x + D / 2 - .01)] + [e - .10]
    head = 2.12
    for i, fill in enumerate(fills):
        a, b = edges[2 * i], edges[2 * i + 1]
        if porch:
            for q in (a - D / 2, b + D / 2): post(k, q, y0, y0 + H, zw, .17, wood)
        bay(k, a, b, y0, zw, head, y0 + H - (.22 if not porch else 0), fill, wood, rows=1, lat=lat, art=False, door_look=leaves)
        spandrel(k, a, y0 + H - .22, zf, 1, .55, .22, wood, .04); spandrel(k, b, y0 + H - .22, zf, -1, .55, .22, wood, .04)
    k.box((-w / 2, 0, -d / 2), (w / 2, ye, zw - .1)); k.solid((-e, y0, zw - .4), (e, y0 + H, zw - .12))
    m.panel((-e, y0 + H + .02, zw - .02), (2 * e, 0, 0), (0, 0, zf - zw + .02), BOARDS.tinted(.6)) if porch else None
    if chimney:
        x = w * .31 * (1 if rng.random() < .5 else -1); z = r.cz - .9
        y = float(r.f(r.B - .9)); h = 1.15
        m.block((x - .20, y - .3, z - .20), (x + .20, y + h, z + .20), brick, skip="y", cell=.6)
        for a, b, c in ((.24, h - .14, h - .08), (.27, h - .08, h), (.17, h, h + .16), (.25, h + .16, h + .22)): m.block((x - a, y + b, z - a), (x + a, y + c, z + a), CUT_BRICK)
        m.lathe((x, y + h + .22, z), [(.14, 0), (.10, .06), (.07, .10), (.09, .15), (0, .18)], CUT_BRICK, n=8)
    if text: sign(k, 0, y0 + H - .30, zf + .18, 1.45, .46, text, INK, GOLD, tilt=.2)
    for x in ((-.0,) if light == 1 else [c for c in cols] if light == 2 else ()): lantern(k, x, y0 + H + .02, zf + .45, .16, .38)
    n = 3
    steps(k, 0, d / 2, y0, 1.7, n=n)
    k.mark("door", 0, y0, zf + .3)
    if porch: k.mark("seat", w * .3, y0, zw + .5)
    return r


def house_main(k): dwelling(k, 11, 7.5, (3.2, 3.76, 3.2), ("window", "leaves", "window"), porch=.95, text="安和", lat="step", light=2)
def house_main_2(k): dwelling(k, 11, 7.5, (3.2, 3.76, 3.2), ("wall", "leaves", "wall"), wood=RAW, leaves=DARK, porch=.8, lat="grid", H=2.8, y0=.36, tails=False, kind="plain", light=2)
def house_main_3(k): dwelling(k, 11, 7.5, (3.2, 3.76, 3.2), ("window", "plank", "window"), wood=BLACK, leaves=BLACK, porch=0, lat="lantern", H=3.05, y0=.55, text="平安", light=2)
def house_wing(k): dwelling(k, 9, 5, (2.6, 2.96, 2.6), ("window", "leaves", "window"), H=2.6, y0=.3, D=.19, out=.72, lat="lantern", raises=(.48, .62), tails=False, light=1)
