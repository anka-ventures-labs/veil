"""Walls and what stands in them: yard, palace, city."""
import numpy as np

from kit import Kit
from looks import *
from mesh import unit
from parts import *
from roof import Roof, Section, Style

TYPES = ["yard_wall", "yard_wall_end", "yard_corner", "palace_wall", "palace_corner", "city_wall", "city_wall_open", "city_bastion", "city_corner", "city_ramp", "city_gate", "water_gate", "water_gate_2"]


def coping(k, L, y, t, style, over=.17, raise_=.62, ends=(0, 0), end_look=None):
    """Two short tiled slopes on a wall along x (LDK: qiang mao). Courses meet at the module's ends."""
    m = k.m
    B = t / 2 + over
    f = Section(over, [B - over], [raise_], y + .02)
    r = Roof("gable", L / 2, B, f, style, m, rise=0)
    r.s.age = .5
    # Courses at an even share of the length, so modules join.
    r.tiles_even = True
    r.tiles()
    top = float(f(B))
    r.ridge(np.array([(x, top - .03, 0) for x in np.linspace(-L / 2, L / 2, max(3, int(L / .5)))]), style.ridge_w, style.ridge_h)
    m.panel((-L / 2, y - .01, B - .04), (0, 0, -(2 * B - .08)), (L, 0, 0), CUT_BRICK, cell=1.)
    return r, top


COPING = dict(pitch=.20, barrel=.055, length=.26, pan=.30, ridge_h=.20, ridge_w=.16)


def yard_wall(k, L=4., h=2.6, t=.37, look=GREY_BRICK, ends=(0, 0)):
    """2.6 m to the top of the ridge. Brick, a cut course, two corbelled courses, tiles."""
    m = k.m
    y = h - .52
    wall(k, (-L / 2, 0), (L / 2, 0), 0, y, t, look, look, ends=ends, solid=False, cell=.6)
    for s in (1, -1):                                  # stouter foot, weathered top edge
        with k.at(0, 0, 0, 0 if s > 0 else np.pi):
            m.panel((-L / 2, 0, t / 2 + .035), (L, 0, 0), (0, .42, 0), DADO, cell=.5, uv0=(-L / 2 * s, 0))
            m.beam((-L / 2, .435, t / 2 + .005), (L / 2, .435, t / 2 + .005), .07, .05, SLAB, bevel=.014, skip="d", seg=5, caps=ends)
            for i, (o, q) in enumerate(((.025, .055), (.065, .06), (.11, .06))):
                m.block((-L / 2, y - .02 + .062 * i, 0), (L / 2, y - .02 + .062 * i + q, t / 2 + o), CUT_BRICK, skip="zY" + ("" if ends[0] else "x") + ("" if ends[1] else "X"), cell=1.)
    st = Style(**COPING)
    coping(k, L, y + .17, t + .20, st)
    k.solid((-L / 2, -.2, -t / 2), (L / 2, y + .16, t / 2))
    B = (t + .20) / 2 + .17
    k.prism([(-L / 2, -B), (L / 2, -B), (L / 2, B), (-L / 2, B)], y + .1, y + .2) if False else None
    k.hull(np.array([(-L / 2, y + .16, B), (L / 2, y + .16, B), (L / 2, y + .16, -B), (-L / 2, y + .16, -B)]), np.array([(-L / 2, h, .08), (L / 2, h, .08), (L / 2, h, -.08), (-L / 2, h, -.08)]))
    k.box((-L / 2, 0, -t / 2), (L / 2, y, t / 2))


def pier(k, a=.30, h=2.66, look=GREY_BRICK):
    """Square pier that hides where two runs meet, with its own little hipped cap."""
    m = k.m
    m.block((-a - .03, 0, -a - .03), (a + .03, .46, a + .03), DADO, skip="yY", cell=.4)
    m.box((-a - .05, .44, -a - .05), (a + .05, .50, a + .05), SLAB, bevel=.014, skip="y", ease=True)
    y = h - .40
    m.block((-a, .48, -a), (a, y, a), look, skip="yY", cell=.4)
    for i, (o, q) in enumerate(((.03, .055), (.07, .06), (.12, .06))): m.block((-a - o, y + .062 * i, -a - o), (a + o, y + .062 * i + q, a + o), CUT_BRICK, skip="Y" if i < 2 else "")
    st = Style(**dict(COPING, dia=.03))
    B = a + .28
    f = Section(.12, [B - .12], [.62], y + .22)
    r = Roof("poly", B, B, f, st, m, n=4, corner=False)
    r.tiles()
    for side in r.sides:
        d = np.linspace(.02, B, 6)
        r.ridge(r.pt(side, side.half - side.k * d, d, -.04), .10, .12)
    m.lathe((0, float(f(B)) + .02, 0), [(.12, 0), (.13, .03), (.07, .06), (.10, .14), (.06, .21), (0, .24)], RIDGE, n=10)
    k.solid((-a, -.2, -a), (a, y + .2, a))
    k.hull(np.array([(-B, y + .2, B), (B, y + .2, B), (B, y + .2, -B), (-B, y + .2, -B)]), np.array([(-.05, h, .05), (.05, h, .05), (.05, h, -.05), (-.05, h, -.05)]))
    k.box((-a, 0, -a), (a, y, a))


def yard_wall_end(k): pier(k)
def yard_corner(k): pier(k)


# ----------------------------------------------------------------- palace
PALACE_COPING = dict(pitch=.27, barrel=.075, length=.40, pan=.40, round=8, ridge_h=.30, ridge_w=.24, dia=.05, tile=YELLOW_TILE, end=YELLOW_END, ridge=YELLOW_RIDGE, spread=.10)


def palace_wall(k, L=8., h=6., t=.92):
    """Red wall on a stone foot, brick cornice in steps, yellow tiles (photo: palace city, Beijing)."""
    m = k.m; y = h - 1.02
    m.block((-L / 2, 1.0, -t / 2), (L / 2, y, t / 2), RED_WALL, skip="xXyY", cell=.9)
    for s in (0, np.pi):
        with k.at(0, 0, 0, s):
            cut = np.linspace(-L / 2, L / 2, 6)
            for a, b in zip(cut[:-1], cut[1:]): m.box((a + .003, -.05, 0), (b - .003, .30, t / 2 + .13), SLAB, bevel=.02, skip="yz", ease=False, axis=0, seg=2)
            m.block((-L / 2, .28, 0), (L / 2, .96, t / 2 + .07), DADO, skip="xXyYz", cell=.7)
            m.box((-L / 2, .92, 0), (L / 2, 1.04, t / 2 + .10), SLAB, bevel=.02, skip="yzxX", ease=False, axis=0, seg=5)
            for i, (o, q) in enumerate(((.05, .10), (.11, .10), (.17, .10), (.23, .12))): m.block((-L / 2, y + .10 * i, 0), (L / 2, y + .10 * i + q, t / 2 + o), RED_WALL if i < 3 else GREEN.tinted(.9), skip="zYxX", cell=1.)
    _, top = coping(k, L, y + .42, t + .46, Style(**PALACE_COPING), over=.20, raise_=.52)
    k.solid((-L / 2, -.2, -t / 2 - .06), (L / 2, h, t / 2 + .06)); k.box((-L / 2, 0, -t / 2), (L / 2, h, t / 2))


def palace_corner(k, a=.62, h=6.):
    m = k.m; y = h - 1.02
    m.box((-a - .15, -.05, -a - .15), (a + .15, .30, a + .15), SLAB, bevel=.02, skip="y")
    m.block((-a - .09, .28, -a - .09), (a + .09, .96, a + .09), DADO, skip="yY", cell=.5)
    m.box((-a - .12, .92, -a - .12), (a + .12, 1.04, a + .12), SLAB, bevel=.02, skip="y")
    m.block((-a, 1.0, -a), (a, y, a), RED_WALL, skip="yY", cell=.7)
    for i, (o, q) in enumerate(((.05, .10), (.11, .10), (.17, .10), (.23, .12))): m.block((-a - o, y + .10 * i, -a - o), (a + o, y + .10 * i + q, a + o), RED_WALL if i < 3 else GREEN.tinted(.9), skip="Y")
    B = a + .43
    r = Roof("poly", B, B, Section(.20, [B - .20], [.56], y + .44), Style(**PALACE_COPING), m, n=4, corner=False)
    r.tiles()
    for side in r.sides:
        d = np.linspace(.02, B, 6); r.ridge(r.pt(side, side.half - side.k * d, d, -.04), .15, .18)
    m.lathe((0, float(r.f(B)) + .02, 0), [(.17, 0), (.18, .05), (.10, .10), (.15, .22), (.09, .33), (0, .38)], YELLOW_RIDGE, n=12)
    k.solid((-a, -.2, -a), (a, h, a)); k.box((-a, 0, -a), (a, h, a))


# ------------------------------------------------------------------- city
# Pingyao: about 10 m high, 3 to 6 m thick at the top, brick over rammed earth,
# merlons 2 m apart, a loophole in each (photo; Shanxi survey figures).
WALK = 10.
CITY_BRICK = Look(BRICK, (.80, .775, .74), 0, .02)
FOOT = 1.05                       # courses of dressed stone below the brick


_TABLE = np.random.default_rng(7).uniform(-1, 1, (64, 64))


def noise(x, y, nx, sy, shift=0):
    """Smooth noise, nx cells to ten metres along x (so lengths of wall join), sy metres a cell in y."""
    u, v = np.asarray(x, float) * nx / 10, np.asarray(y, float) / sy + 20
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    f, g = u - i, v - j; f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    T = lambda p, q: _TABLE[(p % nx + shift) % 64, (q + shift * 3) % 64]
    return (T(i, j) * (1 - f) + T(i + 1, j) * f) * (1 - g) + (T(i, j + 1) * (1 - f) + T(i + 1, j + 1) * f) * g


def stain(x, y, top):
    """Rain below the parapet, salt above the foot, patches rebuilt in other brick. Repeats every ten metres."""
    drip = np.clip(noise(x, y, 14, 9., 3) + .5 * noise(x, y, 23, 5., 9) + .15, 0, 1.3)
    d = top - y
    out = 1.02 - .50 * drip * np.exp(-d / 3.2) - .16 * np.exp(-d / .5)
    out += .20 * np.exp(-((y - 1.9 - .8 * noise(x, y, 5, 9., 17)) / .75) ** 2) - .26 * np.exp(-y / .8)
    return out + .13 * noise(x, y, 4, 2.6, 21) + .09 * noise(x, y, 11, 1.1, 31)


def face(k, x0, x1, z0, z1, y0, y1, look=None, cell=.55, dx=0., stained=True):
    """Leaning face toward +Z, z0 at y0 to z1 at y1. dx: how much each end draws in at the top."""
    look = look or CITY_BRICK
    a = np.linspace(0, 1, max(2, int((x1 - x0) / cell) + 1)); b = np.linspace(0, 1, max(2, int((y1 - y0) / cell) + 1))
    A, B = np.meshgrid(a, b, indexing="ij")
    d0, d1 = (dx, dx) if np.isscalar(dx) else dx
    X = x0 + d0 * B + (x1 - x0 - (d0 + d1) * B) * A; Y = y0 + (y1 - y0) * B; Z = z0 + (z1 - z0) * B
    n = unit(np.array([0, (z0 - z1), (y1 - y0)]))
    k.m.grid(np.stack([X, Y, Z], -1), look, np.stack([X, Y], -1), n=n, tint=np.clip(stain(X, Y, y1), .35, 1.25)[..., None] * np.array([1, .995, .985]) if stained else None)


def stones(k, x0, x1, z, y0, y1, look=GRANITE, rows=3, length=1.15, deep=.3, lean=.0):
    """Courses of dressed stone, each block its own, joints broken."""
    h = (y1 - y0) / rows
    n = max(1, int(round((x1 - x0) / length)))
    for r in range(rows):
        cut = np.linspace(x0, x1, n + 1)
        if r % 2: cut = np.concatenate([[x0], (cut[:-1] + cut[1:]) / 2, [x1]])
        for a, b in zip(cut[:-1], cut[1:]):
            o = k.rng.uniform(-.008, .008) - lean * r
            k.m.box((a + .003, y0 + h * r + .003, z - deep), (b - .003, y0 + h * (r + 1) - .002, z + o), look, bevel=.014, skip="yzxX" + ("" if r == rows - 1 else "Y"), ease=False, seg=1, axis=0)


BLOCK = Look(PLASTER, (.31, .335, .365), 0, .22)


def body(k, x0, x1, z, lean, top, look=None, dx=0., bands=True, foot=FOOT):
    """One side of the wall: stone foot, brick, two projecting courses under the top."""
    stones(k, x0, x1, z + .06, -.25, foot, BLOCK, 3)
    face(k, x0, x1, z, z - lean, foot - .02, top, look, dx=dx)
    d0, d1 = (dx, dx) if np.isscalar(dx) else dx
    if bands:
        for i, (o, q) in enumerate(((.05, .07), (.10, .07), (.06, .07))): k.m.block((x0 + d0, top - .52 + .07 * i, z - lean - .1), (x1 - d1, top - .52 + .07 * i + q, z - lean + o + .03), CUT_BRICK, skip="z", cell=1.6)


def crenels(k, x0, x1, z, y=WALK, t=.46, ends=(0, 0), low=.82, high=1.80):
    """Battlements along x, outer face at z looking +Z."""
    m = k.m
    n = max(1, int(round((x1 - x0) / 2.))); p = (x1 - x0) / n; gap = .56
    m.block((x0, y - .02, z - t), (x1, y + low, z), CITY_BRICK, skip="yY" + ("" if ends[0] else "x") + ("" if ends[1] else "X"), cell=.8)
    k.solid((x0, y - .1, z - t), (x1, y + low, z))
    for i in range(n):
        a, b = x0 + p * i + gap / 2, x0 + p * (i + 1) - gap / 2
        c = (b - a) / 2; q = .10
        wall(k, (a, z - t / 2), (b, z - t / 2), y + low, y + high, t, CITY_BRICK, holes=[(c - q, c + q, y + low + .22, y + low + .50)], cell=.75, ends=(1, 1), solid=False)
        for o, h0, h1 in ((.05, 0, .07), (.09, .07, .13)): m.block((a - o, y + high + h0, z - t - o), (b + o, y + high + h1, z + o), CUT_BRICK, cell=2.)
        yy = y + high + .13                          # saddle of brick on top
        m.sweep([(a - .05, yy, z - t / 2), (b + .05, yy, z - t / 2)], [(t / 2 + .04, 0), (.05, .15), (-.05, .15), (-t / 2 - .04, 0)], CUT_BRICK)
        k.solid((a, y + low, z - t), (b, y + high + .2, z))
        # the sill of the gap, sloping out
        s0 = b if i < n - 1 or not ends[1] else None
        m.box((b - .02, y + low - .01, z - t - .04), (min(b + gap + .02, x1), y + low + .07, z + .05), CUT_BRICK, seg=1)
        if i == 0: m.box((x0, y + low - .01, z - t - .04), (a + .02, y + low + .07, z + .05), CUT_BRICK, seg=1)


KERB = .34


def low_kerb(k, x0, x1, z, y=WALK, t=.36, ends=(0, 0)):
    """Inner edge of the walk, low enough to step over where a ramp comes up. Outer face at z, toward +Z."""
    k.m.block((x0, y - .02, z - t), (x1, y + KERB - .09, z), CITY_BRICK, skip="yY" + ("" if ends[0] else "x") + ("" if ends[1] else "X"), cell=1.)
    n = max(1, int(round((x1 - x0) / 1.25))); e = np.linspace(x0, x1, n + 1)
    for a, b in zip(e[:-1], e[1:]): k.m.box((a + .002, y + KERB - .10, z - t - .03), (b - .002, y + KERB, z + .04), SLAB, bevel=.014, skip="y", ease=False, seg=1)
    k.solid((x0, y - .1, z - t), (x1, y + KERB, z))


def drain(k, x, z, lean, top=WALK):
    """Brick channel that takes the rain down the inner face (photo)."""
    H = top - .55
    for s in (-1, 1): k.m.beam((x + s * .20, .4, z + .07), (x + s * .20, H, z - lean + .07), .13, .16, CUT_BRICK, up=(0, 0, 1), skip="d", seg=8)
    k.m.box((x - .24, H - .05, z - lean - .3), (x + .24, H + .12, z - lean + .34), SLAB, bevel=.03, seg=1)
    k.m.box((x - .36, 0, z - .1), (x + .36, .14, z + .62), SLAB, bevel=.03, seg=1, skip="y")


T_OUT, T_IN, LEAN = 3., 3., .34


def city_wall(k, open_=False, L=10.):
    m = k.m
    body(k, -L / 2, L / 2, T_OUT, LEAN, WALK)
    with k.at(0, 0, 0, np.pi): body(k, -L / 2, L / 2, T_IN, LEAN * .6, WALK); low_kerb(k, -L / 2, L / 2, T_IN - LEAN * .6); drain(k, 1.4, T_IN, LEAN * .6)
    m.panel((-L / 2, WALK, T_OUT - LEAN), (L, 0, 0), (0, 0, -(T_OUT + T_IN - 1.6 * LEAN)), PAVING, uv0=(-L / 2, 0), cell=1.)
    if not open_: crenels(k, -L / 2, L / 2, T_OUT - LEAN + .06)
    k.hull(np.array([(-L / 2, -.4, T_OUT + .05), (L / 2, -.4, T_OUT + .05), (L / 2, -.4, -T_IN - .05), (-L / 2, -.4, -T_IN - .05)]), np.array([(-L / 2, WALK, T_OUT - LEAN), (L / 2, WALK, T_OUT - LEAN), (L / 2, WALK, -T_IN + LEAN * .6), (-L / 2, WALK, -T_IN + LEAN * .6)]))
    k.box((-L / 2, 0, -T_IN), (L / 2, WALK, T_OUT))
    k.mark("post", 0, WALK, 1.6)


def city_wall_open(k):
    """The same without battlements, to stand behind a bastion."""
    city_wall(k, True)


def block3(k, a, z0, z1, lean, sides="Zx X"):
    """Tower of the wall: battered faces front and sides. Half width a, back at z0, front at z1."""
    d = (z1 - z0) / 2; c = (z1 + z0) / 2
    body(k, -a, a, z1, lean, WALK, dx=lean)
    for s in (1, -1):
        with k.at(0, 0, c, s * np.pi / 2): body(k, -d, d, a, lean, WALK, dx=(lean, 0) if s > 0 else (0, lean))
    k.m.panel((-a + lean, WALK, z1 - lean), (2 * (a - lean), 0, 0), (0, 0, -(z1 - z0 - lean)), PAVING, cell=1., uv0=(-a, 0))
    k.hull(np.array([(-a - .05, -.4, z1 + .05), (a + .05, -.4, z1 + .05), (a + .05, -.4, z0), (-a - .05, -.4, z0)]), np.array([(-a + lean, WALK, z1 - lean), (a - lean, WALK, z1 - lean), (a - lean, WALK, z0), (-a + lean, WALK, z0)]))
    k.box((-a, 0, z0), (a, WALK, z1))


def watch_house(k, y, w=4.2, d=3.3, H=2.7):
    """Small brick house for the watch, as on every bastion at Pingyao (photo)."""
    m = k.m; t = .34
    st = Style(ridge_h=.30, ridge_w=.18, dia=.075, length=.42, pan=.42)
    f = Section(.42, [d / 4] * 2, (.5, .72), y + H + .19)
    r = Roof("gable", w / 2 + .10, d / 2 + .42, f, st, m)
    r.clear = w / 2 - .05
    r.tiles(); r.eave(); r.main_ridge(w / 2 + .05)
    for z, holes in ((d / 2 - t / 2, [(w / 2 - .45, w / 2 + .45, y, y + 2.0, "arch"), (.55, 1.1, y + 1.1, y + 1.75, "arch"), (w - 1.1, w - .55, y + 1.1, y + 1.75, "arch")]), (-d / 2 + t / 2, [])):
        wall(k, (-w / 2, z) if z > 0 else (w / 2, z), (w / 2, z) if z > 0 else (-w / 2, z), y, y + H + .10, t, GREY_BRICK, OLD_LIME, holes=holes, cell=.8, solid=False)
        with k.at(0, 0, z, 0 if z > 0 else np.pi):
            for i, o in enumerate((.05, .10)): m.block((-w / 2, y + H - .06 + .07 * i, 0), (w / 2, y + H + .01 + .07 * i, t / 2 + o), CUT_BRICK, skip="z")
    for s in (-1, 1):
        a = (s * (w / 2 - t / 2), s * d / 2); b = (s * (w / 2 - t / 2), -s * d / 2)
        wall(k, a, b, y, lambda q: r.f(r.B - np.abs(d / 2 - np.asarray(q, float))) - .05, t, GREY_BRICK, OLD_LIME, cell=.8, solid=False)
        raking(k, r, s * (w / 2), s)
    r.verge(1); r.verge(-1)
    m.panel((-.5, y + .02, d / 2 - .22), (1., 0, 0), (0, 2.05, 0), DOOR)
    for s in (-1, 1): m.panel((s * (w / 2 - .825) - .3, y + 1.05, d / 2 - .20), (.6, 0, 0), (0, .8, 0), DOOR.tinted(.7))
    k.solid((-w / 2, y, -d / 2), (w / 2, y + H + .2, d / 2)); k.box((-w / 2, y, -d / 2), (w / 2, y + H, d / 2))
    top = float(r.f(r.B)); lo = float(r.f(0.)) - .05
    k.hull(np.array([(-w / 2 - .1, lo, r.B), (w / 2 + .1, lo, r.B), (w / 2 + .1, lo, -r.B), (-w / 2 - .1, lo, -r.B)]), np.array([(-w / 2 - .1, top, .1), (w / 2 + .1, top, .1), (w / 2 + .1, top, -.1), (-w / 2 - .1, top, -.1)]))


def city_bastion(k):
    """Horse face: a tower standing out from the wall, a watch house on it. Back edge on the wall's outer face."""
    a, lean = 6., .34
    block3(k, a, -3.4, 3., lean)
    q = a - lean + .06; z1 = 3. - lean + .06
    crenels(k, -q, q, z1, ends=(1, 1))
    for s in (1, -1):
        with k.at(0, 0, 0, s * np.pi / 2): crenels(k, -z1 + .46 if s > 0 else -3.1, 3.1 if s > 0 else z1 - .46, q)
    with k.at(0, 0, -.45): watch_house(k, WALK)
    k.mark("post", 3.9, WALK, 1.2); k.mark("post", -3.9, WALK, 1.2)


def city_corner(k):
    """South-east corner of the town: outer faces +X and +Z; walls join at -X and -Z, walk 5 m wide."""
    m = k.m; a, lean = 7., .34
    for i in range(4):
        with k.at(0, 0, 0, i * np.pi / 2): body(k, -a, a, a, lean, WALK, dx=lean)
    b = a - lean
    m.panel((-b, WALK, b), (2 * b, 0, 0), (0, 0, -2 * b), PAVING, cell=1.)
    k.hull(np.array([(-a, -.4, a), (a, -.4, a), (a, -.4, -a), (-a, -.4, -a)]), np.array([(-b, WALK, b), (b, WALK, b), (b, WALK, -b), (-b, WALK, -b)]))
    k.box((-a, 0, -a), (a, WALK, a))
    q = b + .06
    crenels(k, -q, q, q, ends=(1, 1))
    with k.at(0, 0, 0, np.pi / 2): crenels(k, -q + .46, q, q, ends=(0, 1))
    with k.at(0, 0, 0, np.pi): crenels(k, -q + .46, -2.7, q, ends=(0, 1)); low_kerb(k, 2.7, q, b, ends=(1, 0))      # north side: outer bit, then the inner
    with k.at(0, 0, 0, -np.pi / 2): crenels(k, 2.7, q - .46, q, ends=(1, 0)); low_kerb(k, -q + .30, -2.7, b, ends=(0, 1))
    # Corner tower: one room square under a crossed hip roof.
    corner_tower(k, .9, .9)
    k.mark("post", 5.3, WALK, 0, np.pi / 2); k.mark("post", 0, WALK, 5.3)


def corner_tower(k, x, z):
    from palace import hip_roof
    m = k.m; A = 2.7; y0 = WALK + .32; H = 3.1; m_ = OXBLOOD.tinted(.85)
    with k.at(x, 0, z):
        m.box((-A - .5, WALK - .02, -A - .5), (A + .5, y0, A + .5), SLAB, bevel=.03, skip="y"); k.solid((-A - .5, WALK, -A - .5), (A + .5, y0, A + .5))
        for i in range(4):
            with k.at(0, 0, 0, i * np.pi / 2):
                wall(k, (-A + .1, A - .2), (A - .1, A - .2), y0, y0 + H, .36, GREY_BRICK, holes=[(A - .1 - .55, A - .1 + .55, y0 + (0 if i == 2 else .9), y0 + 2.2, "arch")], cell=.9, solid=False)
                m.panel((-.6, y0 + .02, A - .36), (1.2, 0, 0), (0, 2.3, 0), DOOR.tinted(.8)); m.box((-.03, y0, A - .37), (.03, y0 + 2.2, A - .33), DARK, seg=2)
                column(k, A, y0, y0 + H, A, .26, m_, base=.16, n=10, solid=False)
                m.box((-A - .3, y0 + H - .30, A - .10), (A + .3, y0 + H, A + .10), DARK, bevel=.015, axis=0)
                m.box((-A - .2, y0 + H, A - .12), (A + .2, y0 + H + .16, A + .12), DARK, bevel=.015, axis=0)
        k.solid((-A, y0, -A), (A, y0 + H, A)); k.box((-A, y0, -A), (A, y0 + H, A))
        st = Style(fine=False, length=.42, pan=.45, ridge_h=.38, ridge_w=.24, dia=.09)
        r = hip_roof(k, A, A, y0 + H + .16, .95, (.55, .85), st, "hipgable", cap=A + .95 - 1.5, beasts=2)
        for s in (-1, 1): r.gable_end(s, OXBLOOD.tinted(.6), OXBLOOD); r.verge(s, tails=False)


def city_ramp(k):
    """Stair up the inner face, rising toward +X. The wall stands at its back (-Z)."""
    m = k.m
    x0, x1, x2, top = -11.9, 8.7, 12., WALK + KERB
    n = 66; tr = (x1 - x0) / n; h = top / n
    zi, zo = -2.05, 1.52                              # the wall leans away from the stair; brick fills it
    for i in range(n):
        a = x0 + tr * i; y = h * (i + 1)
        cut = [zi - .3 * y / top, k.rng.uniform(-.8, -.1), zo] if i % 2 else [zi - .3 * y / top, k.rng.uniform(-1.4, -.9), k.rng.uniform(.1, .7), zo]
        for p, q in zip(cut[:-1], cut[1:]): m.box((a, y - h - .02, p + .002), (a + tr + .03, y + k.rng.uniform(-.003, .003), q - .002), SLAB, bevel=.013, skip="yX", ease=False, axis=2, seg=1)
    f = lambda s: np.interp(np.asarray(s, float), [0, x1 - x0, x2 - x0], [.95, top + .95, top + .95])
    wall(k, (x0, 1.76), (x2, 1.76), 0, f, .48, CITY_BRICK, CITY_BRICK, cell=.8, ends=(1, 1), solid=False)
    stones(k, x0, x2, 2.06, -.25, .62, BLOCK, 2)
    for a, b in (((x0 - .05, .95), (x1, top + .95)), ((x1, top + .95), (x2, top + .95))):
        c = max(1, int(np.hypot(b[0] - a[0], b[1] - a[1]) / 1.3)); q = np.linspace(0, 1, c + 1)
        for u, v in zip(q[:-1], q[1:]): m.beam((a[0] + (b[0] - a[0]) * (u + .001), a[1] + (b[1] - a[1]) * u + .05, 1.76), (a[0] + (b[0] - a[0]) * (v - .001), a[1] + (b[1] - a[1]) * v + .05, 1.76), .60, .13, SLAB, bevel=.018, ease=False, seg=1)
    m.box((x0 - .22, -.05, 1.44), (x0 + .22, 1.25, 2.08), SLAB, bevel=.03, skip="y"); m.box((x0 - .28, 1.23, 1.38), (x0 + .28, 1.36, 2.14), SLAB, bevel=.03)
    m.panel((x1, top, zo), (x2 - x1, 0, 0), (0, 0, -(zo + 2.45)), PAVING, cell=.9)
    # End of the landing: wall below, parapet above.
    with k.at(x2 - .22, 0, 0, np.pi / 2):
        face(k, -2.0, 2.4, .22, .22, 0, top + .02); m.block((-1.6, top - .02, -.24), (2.36, top + .88, .22), CITY_BRICK, skip="y", cell=.9); m.box((-1.6, top + .87, -.30), (2.4, top + 1., .28), SLAB, bevel=.018)
    # Over the kerb of the walk and down on the other side.
    for i in range(2): m.box((x1 + .2, WALK - .02, -2.66 - .32 * (i + 1)), (x2 - .5, top - .115 * (i + 1), -2.66 - .32 * i), SLAB, bevel=.013, skip="yZ")
    zz = -2.45
    k.ramp(x1 + .1, x2 - .4, -3.45, -2.7, WALK, top, under=WALK - .2)
    k.solid((x1, 0, -2.75), (x2, top, 2.))
    k.hull(np.array([(x0 - .25, -.2, 1.55), (x1, -.2, 1.55), (x1, -.2, -2.6), (x0 - .25, -.2, -2.6)]), np.array([(x0 - .25, -.02, 1.55), (x1, top, 1.55), (x1, top, -2.6), (x0 - .25, -.02, -2.6)]))
    k.hull(np.array([(x0 - .22, -.2, 2.), (x1, -.2, 2.), (x1, -.2, 1.52), (x0 - .22, -.2, 1.52)]), np.array([(x0 - .22, 1.05, 2.), (x1, top + 1., 2.), (x1, top + 1., 1.52), (x0 - .22, 1.05, 1.52)]))
    k.solid((x1, top - .1, 1.52), (x2, top + 1., 2.)); k.solid((x2 - .46, top - .1, -2.35), (x2, top + 1., 2.))
    k.box((x1 - 8, 0, -2), (x2, 6, 2))


def gate_walk(k, a, z1, z0, lean):
    """Top of a gate block: battlements outside, a kerb inside, open to the walls at either end."""
    q = z1 - lean + .06
    crenels(k, -a, a, q)
    for s in (1, -1):
        with k.at(0, 0, 0, s * np.pi / 2):
            lo, hi = (2.7, q - .46) if s < 0 else (-q + .46, -2.7)
            crenels(k, lo, hi, a, ends=(s < 0, s > 0)); lo, hi = (-(-z0 - lean), -2.7) if s < 0 else (2.7, -z0 - lean)
            low_kerb(k, lo, hi, a, ends=(s > 0, s < 0))
    with k.at(0, 0, 0, np.pi): low_kerb(k, -a, a, -z0 - lean)


def gate_tower(k):
    """What stands on a gate block 30 m by 14, its walk at WALK."""
    from palace import hip_roof, top_hall
    m = k.m
    # The tower: brick storey inside a veranda, skirt roof, timber storey, hip-and-gable roof.
    k.far = True
    col, bm = OXBLOOD.tinted(.9), DARK
    y0 = WALK + .40; X, Z = [-9.6, -5.6, -2.0, 2.0, 5.6, 9.6], [-4.3, 4.3]; H = 3.5
    from palace import beams, four
    m.block((-10.5, WALK, -5.2), (10.5, y0, 5.2), SLAB, skip="y", cell=1.2); k.solid((-10.5, WALK, -5.2), (10.5, y0, 5.2))
    k.ramp(-1.6, 1.6, -5.9, -5.2, WALK, y0, under=WALK - .1); k.ramp(-1.6, 1.6, 5.9, 5.2, WALK, y0, under=WALK - .1)
    for z in (5.55, -5.55): m.box((-1.6, WALK - .02, z - .35), (1.6, WALK + .2, z + .35), SLAB, bevel=.02, skip="y")
    for x in X:
        for z in Z: column(k, x, y0, y0 + H, z, .32, col, base=.18, n=10)
    for x in (X[0], X[-1]): column(k, x, y0, y0 + H, 0, .32, col, base=.18, n=10)
    def fr(i, h, z):
        c = X if i % 2 == 0 else [Z[0], 0, Z[1]]
        beams(k, c, z, y0 + H, .32, .20, bm, i)
        m.box((-h - .25, y0 + H, z - .12), (h + .25, y0 + H + .18, z + .12), bm, bevel=.015, axis=0)
        for p, q in zip(c[:-1], c[1:]): apron(k, p + .17, q - .17, y0 + H - .32, z, col, .26)
    four(k, X[-1], Z[-1], fr)
    A, B = 7.9, 2.7                                   # the brick storey
    for s in (0, np.pi):
        with k.at(0, 0, 0, s):
            wall(k, (-A, B - .3), (A, B - .3), y0, y0 + H + 1.4, .6, GREY_BRICK, holes=[(c + A - u, c + A + u, y0 + v, y0 + 2.6, "arch") for c, u, v in ((-4.6, .75, .9), (0, .95, 0), (4.6, .75, .9))], solid=False, foot=(y0 + .8, .05, DADO))
            for c, u in ((-4.6, .8), (0, 1.), (4.6, .8)):
                m.panel((c - u, y0, B - .42), (2 * u, 0, 0), (0, 2.7, 0), DOOR.tinted(.8))
                for q in np.linspace(-u, u, 7)[1:-1]: m.box((c + q - .012, y0, B - .425), (c + q + .012, y0 + 2.65, B - .41), DARK, seg=1)
    for s in (1, -1):
        with k.at(0, 0, 0, s * np.pi / 2): wall(k, (-B, A - .3), (B, A - .3), y0, y0 + H + 1.4, .6, GREY_BRICK, solid=False, foot=(y0 + .8, .05, DADO))
    k.solid((-A, y0, -B), (A, y0 + H + 1.4, B)); k.box((-A, y0, -B), (A, y0 + H, B))
    st = Style(wood=bm, fly=GREENBLACK, rafter=bm, edge=OXBLOOD, dia=.10, gap=2.6, fine=False, length=.5, pan=.55, ridge_h=.30, ridge_w=.22, end=GREEN_END)
    hip_roof(k, X[-1], Z[-1], y0 + H + .18, 1.0, (.55,), st, depth=2.9, beasts=2)
    top_hall(k, [-7.3, -4.4, -1.6, 1.6, 4.4, 7.3], [-2.3, 2.3], y0 + H + 1.25, .3, 2.5, .30, .075, (.52, .85), col, bm, dict(end=GREEN_END, spread=.18), "太平", kind="hipgable", over=1.0, lat="grid", trim=OXBLOOD)
    k.far = False


def city_gate(k):
    """Gate block with one vaulted way, 5 m wide, iron-bound leaves, and a two-storeyed tower on top."""
    from palace import gate_leaf
    m = k.m; a, z1, lean, w, hh = 15., 7., .34, 5., 6.1
    r = w / 2; sp = hh - r
    for s in (0, np.pi):                              # faces with the way cut through
        with k.at(0, 0, 0, s):
            for q in (-1, 1): stones(k, *sorted((q * r, q * a)), z1 + .06, -.25, FOOT, BLOCK, 3)
            wall_face(k, a, r, sp, z1, lean, FOOT - .02, WALK)
            for i, (o, q) in enumerate(((.05, .07), (.10, .07), (.06, .07))): m.block((-a, WALK - .52 + .07 * i, z1 - lean - .1), (a, WALK - .45 + .07 * i, z1 - lean + o + .03), CUT_BRICK, skip="z", cell=1.6)
            arch_ring(k, r, sp, z1, lean)
            sign(k, 0, hh + 1.35, z1 - lean * .72 + .14, 2.9, 1.05, "永昌" if s == 0 else "太和", Look(PLASTER, (.42, .43, .42), 0, .03), Look(PLASTER, (.10, .10, .10)), tilt=-.03, frame_look=CUT_BRICK)
    for s in (1, -1):
        with k.at(0, 0, 0, s * np.pi / 2): body(k, -z1, z1, a, 0, WALK)
    # The vault, lower beyond the leaves (photo: Yongding men, Pingyao south gate).
    tunnel(k, r, sp, -z1 + .02, z1 - .02)
    m.panel((-r, .012, z1 + .3), (w, 0, 0), (0, 0, -2 * z1 - .6), Look(COURT, (.72, .71, .69)), cell=1., uv0=(0, 0))
    zd = 2.2; head = 4.35
    k.door(0, .01, zd, w - .02, head, gate_leaf(Look(TIMBER, (.36, .13, .085), .1), 8, IRON, .15, 5))
    m.box((-r, head + .02, zd - .25), (r, head + .42, zd + .25), DARK, bevel=.02, skip="xX")
    t = np.linspace(0, np.pi, 25); pts = np.array([(np.cos(q) * r, np.sin(q) * r + sp) for q in t if np.sin(q) * r + sp > head + .4])
    m.plate(np.concatenate([pts, [(pts[-1, 0], head + .4), (pts[0, 0], head + .4)]]), .1, DOOR.tinted(.7), o=(0, 0, zd + .05)); k.solid((-r, head + .02, zd - .1), (r, hh, zd + .1))
    for s in (-1, 1): m.box((s * r - .35 * (s > 0), 0, zd - .22), (s * r + .35 * (s < 0), .36, zd + .22), SLAB, bevel=.03, skip="y") if False else None
    k.lamp(0, 4.6, -1.5); k.lamp(0, 4.6, 5.)
    for z in (z1 + .5, -z1 - .5):
        for s in (-1, 1):
            m.beam((s * 3.6, 4.1, z - np.sign(z) * .6), (s * 3.6, 4.1, z + np.sign(z) * .25), .08, .10, DARK, seg=1); lantern(k, s * 3.6, 4.06, z + np.sign(z) * .1, .27, .56, drop=.2)
    # Solids: two sides, the crown.
    for s in (-1, 1): k.solid((s * r, -.4, -z1), (s * a, WALK, z1))
    n = 6; g = np.linspace(-r, r, n + 1); hi = np.sqrt(np.maximum(r * r - g * g, 0)) + sp
    for i in range(n):
        lo = np.array([(g[i], hi[i], z1), (g[i + 1], hi[i + 1], z1), (g[i + 1], hi[i + 1], -z1), (g[i], hi[i], -z1)])
        up = lo.copy(); up[:, 1] = WALK; k.hull(lo, up)
    k.box((-a, 0, -z1), (-r, WALK, z1)); k.box((r, 0, -z1), (a, WALK, z1)); k.box((-r, hh, -z1), (r, WALK, z1))
    m.panel((-a, WALK, z1 - lean), (2 * a, 0, 0), (0, 0, -2 * (z1 - lean)), PAVING, cell=1.1)
    gate_walk(k, a, z1, -z1, lean)
    gate_tower(k)
    k.mark("post", 3.4, 0, z1 + 1.2); k.mark("post", -3.4, 0, z1 + 1.2); k.mark("post", 3.4, 0, -z1 - 1.2, np.pi); k.mark("post", -6, WALK, 6.0); k.mark("post", 6, WALK, 6.0)


def wall_face(k, a, r, sp, z, lean, y0, y1):
    """Battered face with an arched way cut in it."""
    n = 14; t = np.linspace(np.pi, 0, n + 1)
    lz = lambda y: z - lean * np.clip((y - y0) / (y1 - y0), 0, 1)
    def sheet_(X, Y):
        P = np.stack([X, Y, lz(Y)], -1)
        k.m.grid(P, CITY_BRICK, np.stack([X, Y], -1), n=unit([0, lean, y1 - y0]), tint=np.clip(stain(X, Y, y1), .35, 1.25)[..., None] * np.array([1, .995, .985]))
    for s in (-1, 1):
        x = np.linspace(*sorted((s * r, s * a)), int((a - r) / .6) + 1); y = np.linspace(y0, y1, int((y1 - y0) / .6) + 1)
        sheet_(*np.meshgrid(x, y, indexing="ij"))
    X = np.cos(t) * r; Y0 = sp + np.sin(t) * r
    q = np.linspace(0, 1, 9)
    sheet_(np.broadcast_to(X[:, None], (n + 1, 9)), Y0[:, None] + (y1 - Y0[:, None]) * q)


def arch_ring(k, r, sp, z, lean, rings=3, top=WALK, voussoir=.30):
    """Rings of brick on edge, each a header deep (LDK: wu quan wu fu, here three)."""
    t = np.linspace(np.pi, 0, 33); ra = r
    for i in range(rings):
        rb = ra + (voussoir if i % 1 == 0 else .07); pr = .05 + .025 * i
        Z = lambda y: z - lean * np.clip(y / top, 0, 1) + pr
        P = np.stack([np.stack([np.cos(t) * v, sp + np.sin(t) * v, Z(sp + np.sin(t) * v)], -1) for v in (ra, rb)], 1)
        k.m.grid(P, CITY_BRICK.tinted(1. - .12 * (i % 2)), np.stack(np.broadcast_arrays(np.array([ra, rb])[None], (t * (ra + rb) / 2)[:, None]), -1), n=np.array([0, 0, 1.]))
        for v, s in ((rb, 1), (ra, -1)):
            P = np.stack([np.stack([np.cos(t) * v, sp + np.sin(t) * v, Z(sp + np.sin(t) * v) - e], -1) for e in (.14, 0)], 1)
            k.m.grid(P, CUT_BRICK, np.stack(np.broadcast_arrays(np.array([0, .14])[None], (t * v)[:, None]), -1), n=np.stack([s * np.stack([np.cos(t), np.sin(t), 0 * t], -1)] * 2, 1))
        ra = rb


def tunnel(k, r, sp, z0, z1, look=None):
    """Barrel vault on stone-footed sides, the soot of torches along the crown."""
    look = look or CITY_BRICK.tinted(.82)
    n = max(2, int((z1 - z0) / .7)); z = np.linspace(z0, z1, n + 1)
    for s in (-1, 1):
        y = np.linspace(FOOT - .02, sp, 5); Y, Z = np.meshgrid(y, z, indexing="ij")
        k.m.grid(np.stack([0 * Y + s * r, Y, Z], -1), look, np.stack([Z, Y], -1), n=np.array([-s, 0, 0.]), tint=(1.08 - .12 * np.exp(-(Y - 1) / .5))[..., None] * np.ones(3))
        with k.at(s * r, 0, (z0 + z1) / 2, -s * np.pi / 2): stones(k, -(z1 - z0) / 2, (z1 - z0) / 2, .06, -.1, FOOT, BLOCK, 3)
    t = np.linspace(np.pi, 0, 19); T, Z = np.meshgrid(t, z, indexing="ij")
    k.m.grid(np.stack([np.cos(T) * r, sp + np.sin(T) * r, Z], -1), look, np.stack([Z, T * r], -1), n=np.stack([-np.cos(T), -np.sin(T), 0 * T], -1), tint=(1 - .35 * np.sin(T) ** 3)[..., None] * np.ones(3))


def water_gate(k, open_=False):
    """Where the canal passes under the wall: vault 12 m wide, timber grille. 30 m long, to meet the next lengths of wall."""
    m = k.m; a, z1, lean, r, sp = 15., 3.5, .34, 6., 1.35
    for s in (0, np.pi):
        with k.at(0, 0, 0, s):
            for q in (-1, 1): stones(k, *sorted((q * r, q * a)), z1 + .06, -3.0, FOOT, BLOCK, 9)
            wall_face(k, a, r, sp, z1, lean, FOOT - .02, WALK); arch_ring(k, r, sp, z1, lean, 2, voussoir=.42)
            for i, (o, q) in enumerate(((.05, .07), (.10, .07), (.06, .07))): m.block((-a, WALK - .52 + .07 * i, z1 - lean - .1), (a, WALK - .45 + .07 * i, z1 - lean + o + .03), CUT_BRICK, skip="z", cell=1.6)
    tunnel(k, r, sp, -z1 + .02, z1 - .02)
    for s in (-1, 1):
        with k.at(s * r, 0, 0, -s * np.pi / 2): stones(k, -z1, z1, .06, -3.0, -.1, BLOCK, 6)
    m.panel((-a, WALK, z1 - lean), (2 * a, 0, 0), (0, 0, -2 * (z1 - lean)), PAVING, cell=1.1)
    crenels(k, -a, a, z1 - lean + .06)
    with k.at(0, 0, 0, np.pi): low_kerb(k, -a, a, z1 - lean)
    # Grille of squared timbers shod with iron. Drawn up, only its teeth hang in the arch.
    if not open_:
        zz = .4
        for x in np.linspace(-r + .3, r - .3, 25): m.box((x - .07, -2.7, zz - .07), (x + .07, sp + np.sqrt(max(r * r - x * x, 0)) + .05, zz + .07), DARK, skip="yY", seg=8, axis=1)
        for y in (-.55, 1.0, 2.7, 4.5): q = np.sqrt(max(r * r - max(y - sp, 0) ** 2, 0)); m.box((-q, y, zz + .06), (q, y + .20, zz + .20), DARK, bevel=.012, skip="xX", seg=12, axis=0); m.box((-q, y + .06, zz + .20), (q, y + .14, zz + .215), IRON, skip="xXz", axis=0)
        k.solid((-r, -3, zz - .1), (r, sp + r, zz + .2))
    else:
        for x in np.linspace(-r + .3, r - .3, 25): m.box((x - .07, sp + np.sqrt(r * r - x * x) - .55, .33), (x + .07, sp + np.sqrt(max(r * r - x * x, 0)) + .05, .47), DARK, seg=1)
    for s in (-1, 1): k.solid((s * r, -3.2, -z1), (s * a, WALK, z1)); k.box((s * r, 0, -z1), (s * a, WALK, z1))
    n = 6; g = np.linspace(-r, r, n + 1); hi = np.sqrt(np.maximum(r * r - g * g, 0)) + sp
    for i in range(n):
        lo = np.array([(g[i], hi[i], z1), (g[i + 1], hi[i + 1], z1), (g[i + 1], hi[i + 1], -z1), (g[i], hi[i], -z1)]); up = lo.copy(); up[:, 1] = WALK; k.hull(lo, up)
    k.box((-r, sp + r * .6, -z1), (r, WALK, z1))
    k.mark("post", 8, WALK, 1.6)


def water_gate_2(k): water_gate(k, True)
