"""What stands on the dry frontier: rammed earth, mud brick, poles, reed, felt.

Numbers, and where they come from. Checked online on 25 December 2026 unless a
line says otherwise:

  Jiayuguan, Ming, 1372 on. Inner fort 640 m round, 25,000 m2, a trapezium of
    about 160 m a side, wall 10.7 to 11 m high with its battlements, of rammed
    earth, two gates with barbicans, east Guanghua and west Rouyuan, the
    general's office inside (Wikipedia "Jiayu Pass"; Google Arts & Culture;
    travelchinaguide.com). A 6.6 m foot and a 2 m top, gate towers of 17 m and
    an outer wall of 3.8 m are figures from memory of Chinese guide books. NOT
    CHECKED: no source found online for them.
  Yumen pass, Han: Xiaofangpan, 24.4 by 26.4 m, 633 m2, about 9 m high
    (travelchinaguide.com, "Yumenguan"). The small fort on the river is one.
  Khara-Khoto, Tangut and Yuan: 421 by 374 m, walls about 9 m, gates 5.5 m wide
    in the east and west walls, each behind a rectangular outwork, bastions
    along the sides (Wikipedia "Khara-Khoto"; Stein, Innermost Asia, 1928).
  Beacon towers: Han ones by Dunhuang stand 7 to 10 m, square, wider at the
    foot, of gravel, loess and tamarisk by layers; Ming ones 5 to 8 m a side
    (travelchinaguide.com, "Han Dynasty Great Wall" and "Beacon Towers").
  Lifts of rammed earth 8 to 14 cm: common in reports on all of these. Not
    checked against one.

Houses are the flat-roofed ones of the Hexi corridor: walls of mud brick half a
metre thick, poles across, reed and mud on them, a parapet, one door and small
windows on the side away from the wind. Seen on photographs of old villages by
Jiuquan and Zhangye (Wikimedia Commons), nothing copied.
"""
import numpy as np

import goods
from kit import paper
from looks import *
from mesh import METAL, PLASTER, RAMMED, TIMBER, THATCH, Look, shape_of, unit
from parts import *
from street import stall
from walls import KERB, WALK, arch_ring, drain, face, gate_tower, gate_walk, noise, sign, stones, tunnel, wall_face

TYPES = ["flat_tall", "flat_shop_4", "fort_wall", "fort_wall_open", "fort_bastion", "fort_corner", "fort_ramp", "fort_gate", "earth_wall", "earth_corner", "earth_gate",
         "flat_house", "flat_house_2", "flat_house_3", "flat_shop", "flat_shop_2", "flat_shop_3", "flat_row", "stable_row", "smithy", "cells",
         "beacon", "long_wall", "tent", "tent_big", "reed_shade"]

EARTH_WALL = Look(RAMMED, (.74, .72, .70), 0, .03)     # paler and yellower than Shanxi loess: 10YR 6/4 when dry
MUDBRICK = Look(RAMMED, (.70, .69, .69), 0, .05)
RENDER = Look(RAMMED, (.80, .78, .75), 0, .05)          # mud and chopped straw, new every second year
INSIDE = Look(PLASTER, (.52, .46, .37), 0, .05)
FLOOR_MUD = Look(RAMMED, (.52, .53, .56), 0, .04)
POLE = Look(TIMBER, (.78, .70, .60), 0, .16)            # poplar gone grey
REED = Look(THATCH, (.78, .72, .60), 0, .12)
FELT = Look(CLOTH, (.66, .55, .39), 0, .07)
FELT_DARK = Look(CLOTH, (.30, .24, .18), 0, .08)

TOP = 9.0                        # of the fort's wall, where one walks
OUT0, OUT1 = 3.2, 1.95           # half thickness at the foot and at the walk


# ---------------------------------------------------------- rammed earth
_ROWS = np.random.default_rng(31).uniform(-1, 1, 256)


def rammed(k, x0, x1, za, zb, ya, yb, dx=0., look=EARTH_WALL, cell=.62, worn=1., shift=0):
    """A leaning face toward +Z, za at ya to zb at yb, with the lifts it was
    rammed in, rain runnels from the top and a scoured foot. Joins every 10 m."""
    H = yb - ya
    ny = max(3, int(H / .27) + 1); nx = max(3, int((x1 - x0) / cell) + 1)
    d0, d1 = (dx, dx) if np.isscalar(dx) else dx
    A, B = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny), indexing="ij")
    X = x0 + d0 * B + (x1 - x0 - (d0 + d1) * B) * A; Y = ya + H * B
    row = np.arange(ny)
    step = _ROWS[(row * 7 + shift) % 256][None] * .028
    run = np.clip(noise(X, Y, 17, 11., 5 + shift) + .55 * noise(X, Y, 29, 6., 13 + shift) - .28, 0, 1)
    deep = -worn * run * .16 * np.exp(-(yb - Y) / (H * .55))
    foot = -worn * .13 * np.clip(noise(X, Y, 9, 3., 23 + shift) + .3, 0, 1) * np.exp(-np.maximum(Y - ya - .2, 0) / .7)
    edge = np.minimum(1, np.minimum(A, 1 - A) * nx / 1.6) if worn > 0 else 0
    Z = za + (zb - za) * B + (step + deep + foot) * edge
    tone = 1 + .15 * _ROWS[(row * 3 + 40 + shift) % 256][None] + .16 * noise(X, Y, 5, 3.4, 7 + shift) + .09 * noise(X, Y, 23, .8, 33) - .20 * run * np.exp(-(yb - Y) / 3.)
    tone = tone + .16 * np.exp(-((Y - ya - .9) / .5) ** 2) - .10 * np.exp(-(Y - ya) / .35)
    t = np.clip(tone, .55, 1.28)[..., None] * np.array([1., .985, .955])
    k.m.grid(np.stack([X, Y, Z], -1), look, np.stack([X, Y], -1), tint=t)


def holes_in(k, x0, x1, za, zb, y0, y1, step=2.5, rise=1.7):
    """Where the poles of the ramming boards went through."""
    shape = shape_of(lambda q: q.lathe((0, 0, 0), [(.075, .004), (.0, .004)], Look(PLASTER, (.05, .04, .03)), n=7))
    M = []
    lean = np.arctan2(za - zb, y1 - y0)
    turn = np.array([[1, 0, 0], [0, np.sin(lean), -np.cos(lean)], [0, np.cos(lean), np.sin(lean)]]).T
    for j, y in enumerate(np.arange(y0 + 1.4, y1 - .7, rise)):
        for x in np.arange(x0 + step * (.3 + .5 * (j % 2)), x1 - .4, step):
            z = za + (zb - za) * (y - y0) / (y1 - y0) + .02
            M.append(np.concatenate([np.array([[1, 0, 0], [0, 0, 1.], [0, -1, 0]]).T, [[x], [y + k.rng.uniform(-.05, .05)], [z]]], 1))
    if M: k.m.stamp(shape, np.array(M), Look(PLASTER, (.05, .04, .03)))


def merlons(k, x0, x1, z, y=TOP, t=.42, ends=(0, 0), low=.80, high=1.75, wide=2.):
    """Battlements of mud brick under render, their shoulders rounded by rain. Outer face at z, toward +Z."""
    m = k.m
    n = max(1, int(round((x1 - x0) / wide))); p = (x1 - x0) / n; gap = .52
    m.block((x0, y - .02, z - t), (x1, y + low, z), RENDER, skip="yY" + ("" if ends[0] else "x") + ("" if ends[1] else "X"), cell=.8)
    k.solid((x0, y - .1, z - t), (x1, y + low, z))
    m.panel((x0, y + low, z), (x1 - x0, 0, 0), (0, 0, -t), RENDER.tinted(.9), cell=.9)
    for i in range(n):
        a, b = x0 + p * i + gap / 2, x0 + p * (i + 1) - gap / 2; r = .10
        h = high + k.rng.uniform(-.06, .05)
        prof = [(a, low), (b, low), (b, h - r), (b - r * .4, h - r * .3), (b - r * 1.4, h), (a + r * 1.4, h), (a + r * .4, h - r * .3), (a, h - r)]
        m.plate([(q, v) for q, v in prof], t, RENDER, o=(0, y, z))
        k.solid((a, y + low, z - t), (b, y + high, z))
        c = (a + b) / 2                                    # a loophole
        m.panel((c - .09, y + 1.05, z + .003), (.18, 0, 0), (0, .30, 0), Look(PLASTER, (.05, .042, .034)), cell=.4)
        m.panel((c + .09, y + 1.05, z - t - .003), (-.18, 0, 0), (0, .30, 0), Look(PLASTER, (.05, .042, .034)), cell=.4)


def lip(k, x0, x1, z, y=TOP, t=.30, h=.26, ends=(0, 0)):
    """The low inner edge, one step high."""
    k.m.block((x0, y - .02, z - t), (x1, y + h, z), RENDER.tinted(.95), skip="y" + ("" if ends[0] else "x") + ("" if ends[1] else "X"), cell=.8)
    k.solid((x0, y - .1, z - t), (x1, y + h, z))


def walk(k, x0, x1, z0, z1, y=TOP):
    k.m.panel((x0, y, z1), (x1 - x0, 0, 0), (0, 0, z0 - z1), FLOOR_MUD.tinted(1.25), cell=1., uv0=(x0, 0))


def core(k, L, a, b, H):
    """Plain earth a hand behind both faces: seen from far off lengths of wall are drawn with fewer points, and the sky must not show between two."""
    for s in (0, np.pi):
        with k.at(0, 0, 0, s): P = np.array([[(-L / 2, -.3, a - .2), (-L / 2, H, b - .2)], [(L / 2, -.3, a - .2), (L / 2, H, b - .2)]]); k.m.grid(P, EARTH_WALL.tinted(.9), P[..., :2], n=np.array([0, .1, 1.]))


def fort_wall(k, open_=False, L=10.):
    core(k, L + .3, OUT0, OUT1, TOP - .1)
    rammed(k, -L / 2, L / 2, OUT0, OUT1, -.3, TOP); holes_in(k, -L / 2, L / 2, OUT0, OUT1, -.3, TOP)
    with k.at(0, 0, 0, np.pi): rammed(k, -L / 2, L / 2, OUT0, OUT1, -.3, TOP, shift=11); lip(k, -L / 2, L / 2, OUT1)
    walk(k, -L / 2, L / 2, -OUT1, OUT1)
    if not open_: merlons(k, -L / 2, L / 2, OUT1)
    k.hull(np.array([(-L / 2, -.5, OUT0), (L / 2, -.5, OUT0), (L / 2, -.5, -OUT0), (-L / 2, -.5, -OUT0)]), np.array([(-L / 2, TOP, OUT1), (L / 2, TOP, OUT1), (L / 2, TOP, -OUT1), (-L / 2, TOP, -OUT1)]))
    k.box((-L / 2, 0, -OUT1), (L / 2, TOP, OUT1))
    k.mark("post", 0, TOP, .7)


def fort_wall_open(k): fort_wall(k, True)


def tower_block(k, a, z0, z1, H=TOP, lean=1.0, look=EARTH_WALL, back=False):
    """Half width a at the foot, front at z1, back at z0, drawing in by lean."""
    c, d = (z0 + z1) / 2, (z1 - z0) / 2
    rammed(k, -a, a, z1, z1 - lean, -.3, H, dx=lean, look=look, shift=3)
    for s in (1, -1):
        with k.at(0, 0, c, s * np.pi / 2): rammed(k, -d, d, a, a - lean, -.3, H, dx=((lean, lean if back else 0) if s > 0 else (lean if back else 0, lean)), look=look, shift=17 * s)
    if back:
        with k.at(0, 0, 0, np.pi): rammed(k, -a, a, -z0, -z0 - lean, -.3, H, dx=lean, look=look, shift=29)
    b = a - lean; zb = z0 + (lean if back else 0)
    k.m.panel((-b, H, z1 - lean), (2 * b, 0, 0), (0, 0, zb - z1 + lean), FLOOR_MUD.tinted(1.25), cell=1., uv0=(-b, 0))
    k.hull(np.array([(-a, -.5, z1), (a, -.5, z1), (a, -.5, z0), (-a, -.5, z0)]), np.array([(-b, H, z1 - lean), (b, H, z1 - lean), (b, H, zb), (-b, H, zb)]))
    k.box((-b, 0, z0), (b, H, z1 - lean))
    return b


def fort_bastion(k):
    """Horse face, 10 m along the wall and 5 m out from it, its back edge on the wall's middle. Brushwood for a signal lies ready on it."""
    b = tower_block(k, 5., -3.4, 5., lean=1.15)
    q = 5. - 1.15
    merlons(k, -b, b, q, ends=(1, 1))
    for s in (1, -1):
        with k.at(0, 0, 0, s * np.pi / 2): merlons(k, *((-q + .42, .1) if s > 0 else (-.1, q - .42)), b)
    bundles(k, -1.7, TOP, 1.6, 1.5, 1.0, 1.1)
    k.solid((-2.5, TOP, .9), (-.9, TOP + .9, 2.3))
    k.mark("post", 1.6, TOP, 2.3); k.mark("post", -1.6, TOP, -.4)


def bundles(k, x, y, z, L, w, h, look=None, yaw=0.):
    """Tamarisk and reed tied in faggots and stacked crosswise."""
    m, rng = k.m, k.rng; look = look or POLE.tinted(.8, .72, .62)
    with k.at(x, y, z, yaw):
        n = max(1, int(h / .24))
        for i in range(n):
            across = i % 2; u, v = (w, L) if across else (L, w); c = max(1, int(v / .30))
            for j in range(c):
                o = (j + .5) * v / c - v / 2; p = np.array([-u / 2 + rng.uniform(-.08, .05), .13 + i * .24, o]); q = np.array([u / 2 + rng.uniform(-.05, .08), .13 + i * .24, o + rng.uniform(-.03, .03)])
                if across: p, q = p[[2, 1, 0]], q[[2, 1, 0]]
                for e in range(5):
                    a_ = rng.uniform(-.09, .09, (2, 2)); m.tube(p + [a_[0, 0] * across, a_[0, 1] * .8, a_[0, 0] * (1 - across)], q + [a_[1, 0] * across, a_[1, 1] * .8, a_[1, 0] * (1 - across)], .040, .022, look, n=5, seg=1, caps=(1, 1), tint=np.full(3, np.exp(rng.normal(0, .16))))


def watch_room(k, y, w=4.6, d=3.8, H=2.5):
    """A flat-roofed room of mud brick for those who keep the night."""
    m = k.m; t = .36; e, f = w / 2 - t / 2, d / 2 - t / 2
    wall(k, (-w / 2, f), (w / 2, f), y, y + H + .3, t, MUDBRICK, INSIDE, holes=[(w / 2 - .5, w / 2 + .5, y, y + 1.95), (.5, 1.0, y + 1.1, y + 1.6)], cell=.7, cap=RENDER, solid=False)
    wall(k, (w / 2, -f), (-w / 2, -f), y, y + H + .3, t, MUDBRICK, INSIDE, cell=.7, cap=RENDER, solid=False)
    for s in (1, -1): wall(k, (s * e, s * d / 2), (s * e, -s * d / 2), y, y + H + .3, t, MUDBRICK, INSIDE, cell=.7, cap=RENDER, solid=False)
    m.panel((-w / 2, y + H, d / 2), (w, 0, 0), (0, 0, -d), RENDER, cell=.8)
    m.box((-.62, y + 1.93, f - .24), (.62, y + 2.08, f + .24), POLE, bevel=.015); m.panel((-.5, y + .02, f - .1), (1., 0, 0), (0, 1.93, 0), DOOR.tinted(.8))
    for x in np.arange(-w / 2 + .35, w / 2, .55): m.tube((x, y + H - .10, f), (x, y + H - .10 + k.rng.uniform(-.02, .02), d / 2 + k.rng.uniform(.18, .34)), .055, .05, POLE, n=7, seg=1)
    k.solid((-w / 2, y, -d / 2), (w / 2, y + H + .3, d / 2)); k.box((-w / 2, y, -d / 2), (w / 2, y + H, d / 2))


def fort_corner(k):
    """South-east corner, 12 m square: outer faces +X and +Z, walls join at -X and -Z. A watch room and room to walk past it."""
    a, lean = 6., 1.25
    for i in range(4):
        with k.at(0, 0, 0, i * np.pi / 2): rammed(k, -a, a, a, a - lean, -.3, TOP, dx=lean, shift=9 * i)
    b = a - lean
    walk(k, -b, b, -b, b)
    k.hull(np.array([(-a, -.5, a), (a, -.5, a), (a, -.5, -a), (-a, -.5, -a)]), np.array([(-b, TOP, b), (b, TOP, b), (b, TOP, -b), (-b, TOP, -b)]))
    k.box((-b, 0, -b), (b, TOP, b))
    # The walls come in at the middle of the north and the west side, 3.9 m of walk.
    for x0, x1, zz in ((-a, -b, 0.), ):
        for yaw, s in ((0, 1), (np.pi / 2, 1)):
            with k.at(0, 0, 0, yaw):
                pass
    merlons(k, -b, b, b, ends=(1, 1))
    with k.at(0, 0, 0, np.pi / 2): merlons(k, -b + .42, b, b, ends=(0, 1))
    with k.at(0, 0, 0, np.pi): merlons(k, -b + .42, -OUT1, b); lip(k, OUT1, b, b)
    with k.at(0, 0, 0, -np.pi / 2): merlons(k, OUT1, b - .42, b); lip(k, -b, -OUT1, b)
    with k.at(1.6, 0, 1.8, np.pi): watch_room(k, TOP, 4.2, 3.4)
    k.mark("post", 4.0, TOP, -1.6, np.pi / 2); k.mark("post", -2.4, TOP, 3.4)


def fort_ramp(k):
    """A horse ramp of earth up the inner face, rising toward +X. The wall's middle is 5 m behind it (-Z). Logs keep the feet."""
    m = k.m; x0, x1, x2 = -13., 9.6, 13.; zi, zo = -3.05, 1.7
    n = 30; x = np.linspace(x0, x1, n + 1); f = lambda q: np.interp(q, [x0, x1, x2], [0, TOP, TOP])
    P = np.stack([np.stack([np.full(5, q), f(q) + .012 * np.sin(np.arange(5) * 2.1 + i), np.linspace(zo, zi, 5)], 1) for i, q in enumerate(np.append(x, x2))])
    m.grid(P, FLOOR_MUD.tinted(1.15), np.stack([P[..., 0], P[..., 2]], -1), n=np.broadcast_to(unit(np.array([-.36, 1, 0])), P.shape))
    for q in np.arange(x0 + .5, x1, .72): m.tube((q, f(q) + .005, zo - .08), (q + k.rng.uniform(-.05, .05), f(q) + .005, zi + 1.3), .055, .05, POLE.tinted(.8), n=6, seg=2)
    # Its outer side: rammed, with a kerb.
    N = 40; X = np.linspace(x0, x2, N + 1); V = np.linspace(0, 1, 9)
    Y = (f(X)[:, None] + .28) * V[None] - .3 * (1 - V[None]); Z = zo + .42 - .30 * V[None] * np.ones((N + 1, 1)) + .03 * noise(X[:, None] * np.ones(9), Y, 13, 2., 5)
    tone = np.clip(1 + .12 * noise(X[:, None] * np.ones(9), Y, 9, 1.1, 3) + .10 * _ROWS[(Y / .27).astype(int) % 256], .6, 1.25)[..., None] * np.array([1., .985, .955])
    m.grid(np.stack([np.broadcast_to(X[:, None], Y.shape), Y, Z], -1), EARTH_WALL, np.stack([np.broadcast_to(X[:, None], Y.shape), Y], -1), tint=tone, flip=False, n=np.array([0, .04, 1.]))
    Q = np.stack([np.stack([X, f(X) + .28, np.full(N + 1, zo + .12)], 1), np.stack([X, f(X) + .28, np.full(N + 1, zo - .20)], 1), np.stack([X, f(X) - .02, np.full(N + 1, zo - .22)], 1)], 1)
    m.grid(Q, RENDER, np.stack([np.broadcast_to(X[:, None], (N + 1, 3)), np.broadcast_to([0, .3, .6], (N + 1, 3))], -1), n=np.broadcast_to(np.array([[0, 1, .2], [0, 1, -.4], [0, .1, -1.]]), (N + 1, 3, 3)))
    with k.at(x2, 0, 0, np.pi / 2): rammed(k, -zo - .1, -zi, 0, 0, -.3, TOP + .02, worn=.3); m.block((-zo - .1, TOP, -.34), (-zi - 1.2, TOP + .9, 0), RENDER, skip="y", cell=.8)
    k.solid((x2 - .34, TOP - .1, zi + 1.2), (x2, TOP + .9, zo + .1))
    k.hull(np.array([(x0, -.5, zo - .2), (x1, -.5, zo - .2), (x1, -.5, zi), (x0, -.5, zi)]), np.array([(x0, .0, zo - .2), (x1, TOP, zo - .2), (x1, TOP, zi), (x0, .0, zi)]))
    k.hull(np.array([(x0, -.5, zo + .4), (x1, -.5, zo + .4), (x1, -.5, zo - .2), (x0, -.5, zo - .2)]), np.array([(x0, .28, zo + .12), (x1, TOP + .28, zo + .12), (x1, TOP + .28, zo - .2), (x0, .28, zo - .2)]))
    k.solid((x1, -.5, zi), (x2, TOP, zo - .2)); k.solid((x1, -.5, zo - .2), (x2, TOP + .28, zo + .3))
    k.box((0, 0, zi), (x2, 4.5, zo))


def fort_gate(k):
    """Gate block faced with brick about its way, rammed at the sides, under a tower of two storeys. 30 by 14 m, walk at TOP."""
    from palace import gate_leaf
    m = k.m; a, z1, lean, w, hh = 15., 7., .5, 4.6, 5.3
    r = w / 2; sp = hh - r; q0 = 6.2                       # brick to 6.2 m either side
    for s in (0, np.pi):
        with k.at(0, 0, 0, s):
            for q in (-1, 1): stones(k, *sorted((q * r, q * q0)), z1 + .06, -.25, 1.05, Look(PLASTER, (.31, .335, .365), 0, .22), 3)
            wall_face(k, q0, r, sp, z1, lean, 1.03, TOP); arch_ring(k, r, sp, z1, lean, top=TOP)
            for q in (-1, 1): rammed(k, *sorted((q * q0, q * a)), z1 - .06, z1 - lean - .06, -.3, TOP, dx=0, shift=5)
            for i in range(2): m.block((-q0, TOP - .34 + .07 * i, z1 - lean - .1), (q0, TOP - .27 + .07 * i, z1 - lean + .06 + .05 * i), CUT_BRICK, skip="z", cell=1.6)
            sign(k, 0, hh + 1.45, z1 - lean * .72 + .16, 2.9, 1.0, "永安" if s == 0 else "太平", Look(PLASTER, (.42, .43, .42), 0, .03), Look(PLASTER, (.10, .10, .10)), tilt=-.03, frame_look=CUT_BRICK)
    for s in (1, -1):
        with k.at(0, 0, 0, s * np.pi / 2): rammed(k, -z1 + .06, z1 - .06, a, a, -.3, TOP, worn=.4, shift=15)
    tunnel(k, r, sp, -z1 + .02, z1 - .02)
    m.panel((-r, .012, z1 + .3), (w, 0, 0), (0, 0, -2 * z1 - .6), Look(COURT, (.72, .69, .64)), cell=1., uv0=(0, 0))
    zd = 2.2; head = 3.9
    k.door(0, .01, zd, w - .02, head, gate_leaf(Look(TIMBER, (.30, .12, .08), .06), 8, IRON, .15, 5))
    m.box((-r, head + .02, zd - .25), (r, head + .38, zd + .25), DARK, bevel=.02, skip="xX")
    t = np.linspace(0, np.pi, 25); pts = np.array([(np.cos(q) * r, np.sin(q) * r + sp) for q in t if np.sin(q) * r + sp > head + .36])
    m.plate(np.concatenate([pts, [(pts[-1, 0], head + .36), (pts[0, 0], head + .36)]]), .1, DOOR.tinted(.7), o=(0, 0, zd + .05)); k.solid((-r, head + .02, zd - .1), (r, hh, zd + .1))
    k.lamp(0, 4.2, -1.5); k.lamp(0, 4.2, 5.)
    for z in (z1 + .5, -z1 - .5):
        for s in (-1, 1):
            m.beam((s * 3.3, 3.9, z - np.sign(z) * .6), (s * 3.3, 3.9, z + np.sign(z) * .25), .08, .10, DARK, seg=1); lantern(k, s * 3.3, 3.86, z + np.sign(z) * .1, .27, .56, drop=.2)
    for s in (-1, 1): k.solid((s * r, -.5, -z1), (s * a, TOP, z1))
    n = 6; g = np.linspace(-r, r, n + 1); hi = np.sqrt(np.maximum(r * r - g * g, 0)) + sp
    for i in range(n):
        lo = np.array([(g[i], hi[i], z1), (g[i + 1], hi[i + 1], z1), (g[i + 1], hi[i + 1], -z1), (g[i], hi[i], -z1)]); up = lo.copy(); up[:, 1] = TOP; k.hull(lo, up)
    k.box((-a, 0, -z1), (-r, TOP, z1)); k.box((r, 0, -z1), (a, TOP, z1)); k.box((-r, hh, -z1), (r, TOP, z1))
    m.panel((-a, TOP, z1 - lean), (2 * a, 0, 0), (0, 0, -2 * (z1 - lean)), PAVING, cell=1.1)
    # The tower is the one of the city's gates, a metre lower because the wall is.
    with k.at(0, TOP - WALK, 0): gate_walk(k, a, z1, -z1, lean); gate_tower(k)
    k.mark("post", 3.4, 0, z1 + 1.2); k.mark("post", -3.4, 0, z1 + 1.2); k.mark("post", 3.4, 0, -z1 - 1.2, np.pi); k.mark("post", -6, TOP, 6.0); k.mark("post", 6, TOP, 6.0)


# ------------------------------------------------- the outer wall of the town
LOW = 4.4


def earth_wall(k, L=8.):
    """The town's own wall: 4.4 m, two paces thick at the foot, its top gone round with rain."""
    m = k.m; a, b = 1.0, .48; core(k, L + .3, a, b, LOW - .3)
    for s in (0, np.pi):
        with k.at(0, 0, 0, s): rammed(k, -L / 2, L / 2, a, b, -.3, LOW - .22, cell=.6, shift=21 if s else 2)
    x = np.linspace(-L / 2, L / 2, 21); q = np.linspace(np.pi, 0, 7)
    bump = lambda v: .07 * np.sin(v * 2 * np.pi / L) + .05 * np.sin(v * 6 * np.pi / L + 1.3)
    P = np.stack([np.stack([np.full(7, v), LOW - .24 + (.30 + bump(v)) * np.sin(q), np.cos(q) * b * 1.02], 1) for v in x])
    m.grid(P, EARTH_WALL.tinted(.96), np.stack([P[..., 0], np.broadcast_to(np.linspace(0, 1.3, 7), P.shape[:2])], -1), flip=True)
    k.hull(np.array([(-L / 2, -.5, a), (L / 2, -.5, a), (L / 2, -.5, -a), (-L / 2, -.5, -a)]), np.array([(-L / 2, LOW, .34), (L / 2, LOW, .34), (L / 2, LOW, -.34), (-L / 2, LOW, -.34)]))
    k.box((-L / 2, 0, -b), (L / 2, LOW - .2, b))


def earth_corner(k):
    b = tower_block(k, 1.5, -1.5, 1.5, H=LOW + .7, lean=.42, back=True)
    k.m.block((-b - .06, LOW + .68, -b - .06), (b + .06, LOW + .84, b + .06), RENDER, cell=.6, skip="y")


def earth_gate(k):
    """A way 4.6 m wide between two blocks of earth under a deck of poles, with a shade of reeds on it. 16 m by 6."""
    m = k.m; a, r, d, H = 8., 2.3, 3., 5.2; hh = 4.1
    for s in (-1, 1):
        x0, x1 = sorted((s * r, s * a)); c, h = (x0 + x1) / 2, (x1 - x0) / 2
        with k.at(c, 0, 0): tower_block(k, h, -d, d, H=H, lean=.32, back=True)
    for z in np.linspace(-d + .5, d - .5, 7): m.tube((-r - .7, hh + .14, z), (r + .7, hh + .14 + k.rng.uniform(-.02, .02), z), .13, .12, POLE.tinted(.8), n=9)
    m.block((-r - .5, hh + .26, -d + .3), (r + .5, H, d - .3), RENDER, cell=.7)
    k.solid((-r - .4, hh + .1, -d + .2), (r + .4, H, d - .2)); k.box((-a + .4, 0, -d + .4), (-r, H, d - .4)); k.box((r, 0, -d + .4), (a - .4, H, d - .4))
    def draw(k_, lw, h, s): plank_leaf(k_, lw, h - .03, s, DOOR.tinted(.8, .74, .68), .10, studs=5, ring=False, boards=5)
    for s in (-1, 1): m.box((s * r - .17 * (s > 0), 0, 1.0), (s * r + .17 * (s < 0), hh, 1.34), POLE.tinted(.75), bevel=.02, axis=1)
    k.door(0, .01, 1.1, 2 * r - .36, hh - .28, draw)
    m.box((-r - .3, hh - .26, .98), (r + .3, hh + .06, 1.36), POLE.tinted(.75), bevel=.02)
    sign(k, 0, hh + .62, d - .27, 2.3, .78, "永安", INK, GOLD, tilt=.12)
    b = a - .4                                             # breastwork, front and back
    for s in (0, np.pi):
        with k.at(0, 0, 0, s): merlons(k, -b, b, d - .34, y=H, t=.30, ends=(1, 1), low=.62, high=1.2) if s == 0 else lip(k, -b, b, d - .34, y=H, h=.5, ends=(1, 1))
    for sx in (-1, 1):
        for sz in (-1, 1): m.tube((sx * 1.7, H, sz * 1.5), (sx * 1.65, H + 2.35 + .25 * (sz < 0), sz * 1.5), .07, .06, POLE, n=8); k.solid((sx * 1.7 - .07, H, sz * 1.5 - .07), (sx * 1.7 + .07, H + 2.3, sz * 1.5 + .07))
    shade(k, -2.3, 2.3, -2.0, 2.1, H + 2.62, H + 2.32)
    # A ladder up the inner side.
    ladder_up(k, 5.2, -d - .38, H, .05, np.pi)
    k.lamp(0, 3.6, 2.4)
    for s in (-1, 1): m.beam((s * 2.75, 3.3, d - .3), (s * 2.75, 3.3, d + .35), .07, .09, DARK, seg=1); lantern(k, s * 2.75, 3.26, d + .25, .24, .5, drop=.16)
    k.mark("post", 3.2, 0, d + 1.0); k.mark("post", -3.2, 0, d + 1.0); k.mark("post", 1.0, H, 1.2)


def ladder_up(k, x, z, H, lean, yaw=0., wide=.52):
    """Two poles and rungs against a wall, its foot at x z, leaning in. A player's ladder."""
    m = k.m
    with k.at(x, 0, z, yaw if yaw else 0):
        for s in (-1, 1): m.tube((s * wide / 2, 0, 0), (s * wide / 2, H + .95, -lean * (H + .95)), .045, .038, POLE, n=8, seg=6)
        for y in np.arange(.32, H + .5, .30): m.tube((-wide / 2 - .05, y, -lean * y), (wide / 2 + .05, y, -lean * y), .026, .026, POLE.tinted(.9), n=6, seg=1)
        k.mark("ladder", 0, 0, .16, height=H, lean=lean, bare=True)


def shade(k, x0, x1, z0, z1, y0, y1, look=REED):
    """Reeds on poles: a roof that keeps off sun and nothing else. y0 at z0."""
    m, rng = k.m, k.rng
    for z in np.linspace(z0 + .15, z1 - .15, 4):
        y = np.interp(z, [z0, z1], [y0, y1]); m.tube((x0 - .1, y - .07, z), (x1 + .1, y - .07, z), .045, .04, POLE, n=7, seg=3)
    for x in np.linspace(x0 + .1, x1 - .1, max(3, int((x1 - x0) / .8))): m.tube((x, y0 - .02, z0 - .1), (x, y1 - .02, z1 + .12), .03, .03, POLE, n=6, seg=2)
    n = max(3, int((x1 - x0) / .16)); X = np.linspace(x0, x1, n + 1); q = np.linspace(0, 1, 6)
    hang = rng.uniform(.05, .28, n + 1)
    P = np.stack([np.stack([np.full(6, x) + .02 * np.sin(q * 9 + i), y0 + (y1 - y0) * q + .03 + .02 * np.sin(q * 7 + i * 1.7) - (q > .9) * .10, z0 - .1 + (z1 - z0 + .1 + h) * q], 1) for i, (x, h) in enumerate(zip(X, hang))])
    t = np.exp(rng.normal(0, .13, (n + 1, 1, 1))) * np.ones(3)
    m.grid(P, look, np.stack([P[..., 0], P[..., 2]], -1), flip=True, tint=np.broadcast_to(t, P.shape)); m.grid(P - (0, .045, 0), look.tinted(.7), np.stack([P[..., 0], P[..., 2]], -1), tint=np.broadcast_to(t, P.shape))
    k.ramp(x0, x1, z0 - .1, z1 + .15, y0 - .06, y1 - .06, thick=.1)


# ------------------------------------------------------------------ houses
def window(k, x, z, y, w=.72, h=.62, yaw=0.):
    with k.at(x, 0, z, yaw):
        k.m.box((-w / 2 - .14, y + h, -.24), (w / 2 + .14, y + h + .09, .24), POLE, bevel=.012)
        k.m.box((-w / 2 - .06, y - .06, -.22), (w / 2 + .06, y, .24), POLE, bevel=.01)
        with k.at(-w / 2, y, .02): leaf(k, w, h - .01, "grid", RAW.tinted(.8), skirt=0, both=True, thick=.04)
        k.solid((-w / 2, y, -.06), (w / 2, y + h, .06))


def mud_box(k, w, d, H, y0=.14, doors=((0., 1.36),), windows=(), back=(), t=.5, look=RENDER, top_walk=True, beams=True, sides=()):
    """Four walls of mud brick, a floor, a flat roof on poles with a parapet
    round it that one can stand on. Doors and windows are in the front (+Z)."""
    m, rng = k.m, k.rng; e, f = w / 2 - t / 2, d / 2 - t / 2; hd = 2.0; P = .42
    m.block((-w / 2 + .1, -.4, -d / 2 + .1), (w / 2 - .1, y0, d / 2 - .1), FLOOR_MUD, skip="y", cell=.8)
    k.solid((-w / 2 + .1, -.4, -d / 2 + .1), (w / 2 - .1, y0, d / 2 - .1)); 
    for x, dw in doors: k.ramp(x - dw / 2 - .5, x + dw / 2 + .5, d / 2 + .75, d / 2 - .1, -.02, y0, under=-.4); m.box((x - dw / 2 - .3, -.2, d / 2 - .05), (x + dw / 2 + .3, .09, d / 2 + .42), SLAB.tinted(1.1), bevel=.03, skip="y")
    holes = [(w / 2 + x - dw / 2 - .06, w / 2 + x + dw / 2 + .06, y0, y0 + hd + .04) for x, dw in doors] + [(w / 2 + x - .36, w / 2 + x + .36, y0 + 1.15, y0 + 1.77) for x in windows]
    top = y0 + H + .24 + P
    wob = rng.uniform(0, 6)
    T = lambda s: top + .035 * np.sin(np.asarray(s, float) * 1.3 + wob)
    kw = dict(cell=.45, cap=look, jamb=look)
    wall(k, (-w / 2, f), (w / 2, f), -.3, T, t, look, INSIDE, holes=sorted(holes), **kw)
    wall(k, (w / 2, -f), (-w / 2, -f), -.3, T, t, look, INSIDE, holes=[(w / 2 - x - .3, w / 2 - x + .3, y0 + 1.35, y0 + 1.75) for x in back], **kw)
    for s in (1, -1): wall(k, (s * e, s * d / 2), (s * e, -s * d / 2), -.3, T, t, look, INSIDE, **kw)
    for x, dw in doors:
        m.box((x - dw / 2 - .26, y0 + hd, f - .3), (x + dw / 2 + .26, y0 + hd + .13, f + .3), POLE, bevel=.02)
        for s in (-1, 1): post(k, x + s * (dw / 2 + .03), y0, y0 + hd, f, .07, POLE, .22)
        k.door(x, y0 + .015, f - .03, dw, hd - .02, lambda k_, lw, h, s: plank_leaf(k_, lw, h - .03, s, DOOR.tinted(1., .93, .85), .045, ring=True, boards=3), pair=True)
    for x in windows: window(k, x, f, y0 + 1.15)
    for x in back:
        with k.at(x, y0 + 1.35, -f - .1, np.pi):
            for i in range(4): m.tube((-.24 + i * .16, 0, 0), (-.24 + i * .16, .4, 0), .018, .018, POLE, n=5, seg=1, caps=(0, 0))
            k.solid((-.3, 0, -.05), (.3, .4, .05))
    # Roof: poles, reed mat, earth. Their ends stand out over the front.
    yr = y0 + H
    for x in np.arange(-w / 2 + t + .12, w / 2 - t, .52):
        j = rng.uniform(-.02, .02, 2); m.tube((x + j[0], yr - .08, -f), (x + j[1], yr - .08, d / 2 + (rng.uniform(.14, .42) if beams else 0)), .068, .056, POLE.tinted(.82), n=8, seg=3, caps=(0, 1))
    m.panel((-e, yr - .01, -f), (2 * e, 0, 0), (0, 0, 2 * f), REED.tinted(.62), cell=1.)
    m.panel((-e + t / 2, yr + .24, f - t / 2), (2 * e - t, 0, 0), (0, 0, -2 * f + t), FLOOR_MUD.tinted(1.35), cell=.9)
    k.solid((-e, yr, -f), (e, yr + .24, f))
    # Wooden spouts through the parapet at the back.
    for x in (-w * .3, w * .3): m.beam((x, yr + .27, -f + .2), (x, yr + .20, -d / 2 - .55), .15, .09, POLE, seg=2)
    k.room((-e + t / 2, y0, -f + t / 2), (e - t / 2, y0 + H, f - t / 2))
    k.box((-w / 2, 0, -d / 2), (w / 2, yr, -d / 2 + t)); k.box((-w / 2, 0, -d / 2), (-w / 2 + t, yr, d / 2)); k.box((w / 2 - t, 0, -d / 2), (w / 2, yr, d / 2)); k.box((-w / 2, yr, -d / 2), (w / 2, yr + .24, d / 2))
    return e - t / 2, f - t / 2, y0, yr


def kang(k, x0, x1, z0, z1, y0, h=.58, quilts=2, yaw=0.):
    """The heated bed of brick, with a mat and quilts folded at its back."""
    m, rng = k.m, k.rng
    m.block((x0, y0, z0), (x1, y0 + h, z1), Look(RAMMED, (.50, .50, .54)), skip="y", cell=.45)
    m.panel((x0 + .05, y0 + h + .012, z1 - .05), (x1 - x0 - .1, 0, 0), (0, 0, z0 - z1 + .1), Look(BAMBOO, (.80, .66, .42), 0, .08), cell=.5)
    k.solid((x0, y0, z0), (x1, y0 + h, z1))
    for i in range(quilts): goods.folded(k, x0 + .42 + i * .75, y0 + h + .012, z0 + .32, .6, .48, 3 + i, [(.30, .12, .10), (.14, .19, .28), (.42, .36, .26), (.20, .24, .16)], rng.uniform(-.08, .08))


def upper(k, x, z, y, w, d, H=2.25, face=0., deck=True):
    """A room more on the roof, for grain, for guests or for the breeze, under reeds, and a shade before it."""
    m = k.m; t = .34; e, f = w / 2 - t / 2, d / 2 - t / 2
    with k.at(x, 0, z, face):
        kw = dict(cell=.6, cap=RENDER, solid=False)
        wall(k, (-w / 2, f), (w / 2, f), y, y + H + .28, t, RENDER, INSIDE, holes=[(w * .28 - .45, w * .28 + .45, y, y + 1.85), (w * .66 - .42, w * .66 + .42, y + .85, y + 1.65)], **kw); wall(k, (w / 2, -f), (-w / 2, -f), y, y + H + .28, t, RENDER, INSIDE, **kw)
        for s in (1, -1): wall(k, (s * e, s * d / 2), (s * e, -s * d / 2), y, y + H + .28, t, RENDER, INSIDE, holes=[(d / 2 - .3, d / 2 + .3, y + 1.2, y + 1.7)], **kw)
        m.panel((-w / 2, y + H, d / 2), (w, 0, 0), (0, 0, -d), FLOOR_MUD.tinted(1.3), cell=.8); m.panel((-e, y + .02, f), (2 * e, 0, 0), (0, 0, -2 * f), Look(PLASTER, (.03, .025, .02)), cell=.8)
        for q, r in ((w * .28 - w / 2, .6), (w * .66 - w / 2, .56)): m.box((q - r, y + (1.85 if r > .58 else 1.65), f - .22), (q + r, y + (1.98 if r > .58 else 1.76), f + .24), POLE, bevel=.012)
        m.panel((w * .28 - w / 2 - .45, y + .02, f - .12), (.9, 0, 0), (0, 1.84, 0), DOOR.tinted(.75), cell=.6)
        with k.at(w * .66 - w / 2 - .42, y + .85, f + .02): leaf(k, .84, .79, "grid", RAW.tinted(.8), skirt=0, both=True, thick=.04)
        for q in np.arange(-w / 2 + .3, w / 2, .5): m.tube((q, y + H - .09, f), (q, y + H - .09, d / 2 + k.rng.uniform(.14, .36)), .05, .045, POLE.tinted(.85), n=7, seg=1)
        k.solid((-w / 2, y, -d / 2), (w / 2, y + H + .28, d / 2)); k.box((-w / 2, y, -d / 2), (w / 2, y + H, d / 2))
        if deck:
            for s in (-1, 1): m.tube((s * (w / 2 - .2), y, d / 2 + 1.7), (s * (w / 2 - .2), y + 2.0, d / 2 + 1.7), .05, .045, POLE, n=7)
            shade(k, -w / 2, w / 2, d / 2 - .05, d / 2 + 1.9, y + H + .02, y + 2.05)


def flat_house(k, w=9., d=6.4):
    xi, zi, y, yr = mud_box(k, w, d, 2.55, doors=((.6, 1.36),), windows=(-2.4, 3.1), back=(1.8,))
    kang(k, -xi, -xi + 2.1, -zi, zi, y)
    k.m.block((-xi + 2.1, y, -zi), (-xi + 2.95, y + .72, -zi + .9), GREY_BRICK.tinted(.62, .56, .50), skip="yz", cell=.4); k.solid((-xi + 2.1, y, -zi), (-xi + 2.95, y + .72, -zi + .9))
    k.m.lathe((-xi + 2.52, y + .73, -zi + .45), [(.0, .05), (.14, .03), (.22, .04), (.27, .06), (.25, .03)], IRON, n=16)
    goods.table(k, 2.4, y, 1.0, 1.05, .72, .76, BROWN.tinted(.7)); goods.stool(k, 1.5, y, 1.35, BROWN.tinted(.7)); goods.stool(k, 3.3, y, .6, BROWN.tinted(.7))
    goods.bowls(k, 2.3, y + .76, 1.0, .065, 2, goods.WHITE_GLAZE)
    for x, r, h in ((.4, .27, .68), (1.05, .30, .76), (3.4, .26, .6)): goods.jar(k, x, y, -zi + .36, r, h, goods.BROWN_GLAZE, "wood"); k.solid((x - r, y, -zi + .36 - r), (x + r, y + h, -zi + .36 + r))
    k.lamp(1.2, y + 1.9, 0); k.mark("bed", -xi + 1.05, y + .6, .4, np.pi / 2); k.mark("door", .6, 0, d / 2 + .9); k.mark("home", .6, 0, d / 2 + 1.1)
    k.m.tube((-xi + 2.5, yr + .2, -zi + .1), (-xi + 2.5, yr + .95, -zi + .1), .17, .13, RENDER, n=9, caps=(0, 0)); k.mark("smoke", -xi + 2.5, yr + 1., -zi + .1)


def flat_house_2(k, w=7.6, d=6.):
    """The same smaller, with a stair of earth up its side to the roof, where fruit dries."""
    m = k.m; W = w; xi, zi, y, yr = mud_box(k, w, d, 2.4, doors=((-1.0, 1.36),), windows=(1.7,))
    kang(k, xi - 2.0, xi, -zi, zi, y, quilts=1)
    goods.table(k, -1.9, y, -1.0, .95, .7, .74, BROWN.tinted(.6)); goods.stool(k, -1.1, y, -1.6, BROWN.tinted(.6)); goods.jar(k, -xi + .4, y, -zi + .4, .28, .7, goods.BROWN_GLAZE, "wood"); k.solid((-xi + .1, y, -zi + .1), (-xi + .7, y + .7, -zi + .7))
    x0, x1 = w / 2, w / 2 + 1.15; top = yr + .66; n = 14; z0, z1 = d / 2 + .3, -d / 2 + 1.3
    for i in range(n):
        a = z0 + (z1 - z0) * i / n; b = z0 + (z1 - z0) * (i + 1) / n; h = top * (i + 1) / n
        m.block((x0 - .02, -.3, b), (x1, h, a), RENDER, skip="yx" + ("z" if i < n - 1 else ""), cell=.7)
    m.block((x0 - .02, -.3, -d / 2 + .1), (x1, top, z1), RENDER, skip="yx", cell=.7)
    k.ramp(x0, x1, z0 + .3, z1, -.02, top, under=-.4); k.solid((x0, -.4, -d / 2 + .1), (x1, top, z1))
    # Down from the parapet on to the roof.
    m.block((x0 - 1.1, yr + .2, -d / 2 + .5), (x0 - .4, yr + .46, z1), RENDER, skip="y", cell=.5); k.solid((x0 - 1.1, yr + .2, -d / 2 + .5), (x0 - .4, yr + .46, z1))
    for x, z, c in ((-1.6, .9, (.62, .24, .06)), (.5, 1.3, (.50, .06, .03)), (-.5, -1.2, (.70, .46, .14))):
        m.panel((x - .7, yr + .26, z + .5), (1.4, 0, 0), (0, 0, -1.), SPLIT.tinted(.8), cell=.5); goods.heap(k, x, yr + .27, z, .42, 40, .05, Look(PLASTER, c, .1, .18), .4)
    k.lamp(-.4, y + 1.8, 0); k.mark("bed", xi - 1., y + .6, .3, -np.pi / 2); k.mark("door", -1., 0, d / 2 + .9); k.mark("home", -1., 0, d / 2 + 1.1); k.mark("roof", 0, yr + .24, 0)


def flat_house_3(k, w=11., d=6.6):
    """Two rooms' width under a porch of poles."""
    m = k.m; xi, zi, y, yr = mud_box(k, w, d, 2.7, doors=((-1.6, 1.4),), windows=(1.6, 3.9), beams=False)
    porch(k, w - .6, d / 2, 2.0, 2.75, 4)
    kang(k, xi - 2.2, xi, -zi, zi, y)
    goods.table(k, .2, y, -1.0, 1.3, .8, .78, BROWN.tinted(.75)); goods.bench(k, .2, y, -.2, 1.2, BROWN.tinted(.75), np.pi); goods.bench(k, .2, y, -1.8, 1.2, BROWN.tinted(.75))
    goods.shelves(k, -xi + .9, y, -zi + .2, 1.5, 1.7, .34, 4, RAW.tinted(.55), "jars"); k.solid((-xi + .15, y, -zi), (-xi + 1.65, y + 1.65, -zi + .38))
    k.mark("chest", -xi + .5, y, .8, np.pi / 2)
    k.lamp(0, y + 1.9, 0); k.mark("bed", xi - 1.1, y + .6, .3, -np.pi / 2); k.mark("door", -1.6, 0, d / 2 + 2.3); k.mark("home", -1.6, 0, d / 2 + 2.6)


def porch(k, w, z, deep, H, bays, dark=False):
    """Poles and reed before a front, open."""
    m = k.m; xs = np.linspace(-w / 2 + .1, w / 2 - .1, bays + 1)
    for x in xs:
        m.box((x - .19, -.1, z + deep - .19), (x + .19, .12, z + deep + .19), SLAB.tinted(1.1), bevel=.03, skip="y")
        m.tube((x, .1, z + deep), (x + k.rng.uniform(-.03, .03), H - .2, z + deep), .085, .072, POLE, n=9); k.solid((x - .08, 0, z + deep - .08), (x + .08, H - .2, z + deep + .08))
        m.tube((x, H - .02, z - .1), (x, H - .2, z + deep + .25), .06, .055, POLE, n=7, seg=2)
    m.tube((-w / 2 - .15, H - .16, z + deep), (w / 2 + .15, H - .16, z + deep), .085, .08, POLE, n=9, seg=5)
    shade(k, -w / 2, w / 2, z - .05, z + deep + .35, H + .12, H - .08)


def flat_row(k, w=18., d=6.2):
    """Three rooms in a row for people who stay a night: a bench of brick to
    sleep on along the back, a door each, and a porch before them."""
    m = k.m; t = .5
    xi, zi, y, yr = mud_box(k, w, d, 2.6, doors=((-6., 1.36), (0., 1.36), (6., 1.36)), windows=(-3.9, 2.1, 8.0), beams=False)
    porch(k, w - .5, d / 2, 2.1, 2.7, 5)
    for x in (-3., 3.): wall(k, (x, zi), (x, -zi), y, yr, .3, INSIDE, cell=.6); k.box((x - .15, 0, -zi), (x + .15, yr, zi))
    for i, c in enumerate((-6., 0., 6.)):
        half = 2.75
        a, b = max(-xi, c - half), min(xi, c + half)
        kang(k, a, b, -zi, -zi + 1.95, y, quilts=3)
        k.lamp(c, y + 1.9, .6); k.mark("bed", c - .6, y + .6, -zi + 1.1); k.mark("bed", c + 1.2, y + .6, -zi + 1.1); k.mark("door", c, 0, d / 2 + 2.4)
        if i != 1: goods.table(k, c + 1.7, y, zi - .55, .9, .6, .74, BROWN.tinted(.7)); goods.stool(k, c + 1.0, y, zi - .8, BROWN.tinted(.7))
        else: k.mark("chest", c + 1.9, y, zi - .45, np.pi)
    k.mark("seat", -3., .02, d / 2 + .5); goods.bench(k, 3., 0, d / 2 + .45, 1.3, POLE); goods.bench(k, -3., 0, d / 2 + .45, 1.3, POLE)


# ------------------------------------------------------------------- shops
def shop_box(k, w, d, dye, goods_, text, col, yard=False):
    """A shop open to the street over a counter, under an awning or reeds. One goes in beside the counter."""
    m, rng = k.m, k.rng; t = .5; H = 2.75; y0 = .16; e, f = w / 2 - t / 2, d / 2 - t / 2; P = .42
    m.block((-w / 2 + .1, -.4, -d / 2 + .1), (w / 2 - .1, y0, d / 2), FLOOR_MUD, skip="y", cell=.8); k.solid((-w / 2 + .1, -.4, -d / 2 + .1), (w / 2 - .1, y0, d / 2)); k.ramp(-w / 2 + .1, w / 2 - .1, d / 2 + .7, d / 2, -.02, y0, under=-.4)
    top = y0 + H + .24 + P; T = lambda s: top + .03 * np.sin(np.asarray(s, float) * 1.4 + 1)
    kw = dict(cell=.5, cap=RENDER)
    wall(k, (w / 2, -f), (-w / 2, -f), -.3, T, t, RENDER, INSIDE, **kw)
    for s in (1, -1): wall(k, (s * e, s * d / 2), (s * e, -s * d / 2), -.3, T, t, RENDER, INSIDE, **kw)
    # The front: a beam on posts, board shutters stacked at one side.
    wall(k, (-w / 2, f), (w / 2, f), y0 + 2.36, T, t, RENDER, INSIDE, **kw)
    m.box((-w / 2 + .1, y0 + 2.12, f - .2), (w / 2 - .1, y0 + 2.38, f + .24), POLE.tinted(.8), bevel=.02)
    door = -w / 2 + t + .85                                # where one goes in
    xs = [door + .85, w / 2 - t]
    for x in np.linspace(door + .85, w / 2 - t, 3): m.box((x - .08, y0, f - .10), (x + .08, y0 + 2.12, f + .10), POLE.tinted(.8), bevel=.012, axis=1); k.solid((x - .08, y0, f - .1), (x + .08, y0 + 2.1, f + .1))
    goods.counter(k, xs[0], xs[1], y0, f, .96, .60, DARK.tinted(1.4), BROWN); k.solid((xs[0], y0, f - .32), (xs[1], y0 + .96, f + .32))
    yr = y0 + H
    for x in np.arange(-w / 2 + t + .15, w / 2 - t, .55): m.tube((x, yr - .08, -f), (x, yr - .08, d / 2 + rng.uniform(.12, .36)), .065, .055, POLE.tinted(.82), n=8, seg=3)
    m.panel((-e, yr - .01, -f), (2 * e, 0, 0), (0, 0, 2 * f), REED.tinted(.62), cell=1.); m.panel((-e + t / 2, yr + .24, f - t / 2), (2 * e - t, 0, 0), (0, 0, -2 * f + t), FLOOR_MUD.tinted(1.35), cell=.9); k.solid((-e, yr, -f), (e, yr + .24, f))
    xi, zi = e - t / 2, f - t / 2
    k.room((-xi, y0, -zi), (xi, yr, zi)); k.box((-w / 2, 0, -d / 2), (w / 2, yr, -d / 2 + t)); k.box((-w / 2, 0, -d / 2), (-w / 2 + t, yr, d / 2)); k.box((w / 2 - t, 0, -d / 2), (w / 2, yr, d / 2)); k.box((-w / 2, yr, -d / 2), (w / 2, yr + .24, d / 2))
    goods_(k, y0, xi, zi, xs)
    deep = 1.7
    for x in (-w / 2 + .35, w / 2 - .35): m.tube((x, 0, d / 2 + deep), (x, 2.36, d / 2 + deep), .055, .05, POLE, n=8); k.solid((x - .06, 0, d / 2 + deep - .06), (x + .06, 2.3, d / 2 + deep + .06))
    if dye: goods.awning(k, -w / 2 + .15, w / 2 - .15, d / 2 - .05, d / 2 + deep + .15, 2.78, 2.34, dye)
    else: shade(k, -w / 2 + .1, w / 2 - .1, d / 2 - .05, d / 2 + deep + .2, 2.80, 2.42)
    banner(k, w / 2 - .5, 2.74, d / 2 + .1, .5, 1.25, text, col, yaw=np.pi / 2 * 0)
    k.lamp(0, y0 + 2.0, 0); lantern(k, door, 2.3, d / 2 + .5, .19, .4, drop=.2)
    k.mark("trade", (xs[0] + xs[1]) / 2, y0, f - .8); k.mark("post", door, 0, d / 2 + 1.); k.mark("home", door, 0, d / 2 + 1.3)


def _cloth(k, y, xi, zi, xs):
    goods.shelves(k, .6, y, -zi + .2, 2.6, 2.0, .36, 5, DARK.tinted(1.5), "cloth"); k.solid((-.7, y, -zi), (1.9, y + 1.9, -zi + .4))
    for i in range(4): goods.bolt(k, xs[0] + .5 + i * .55, y + 1.05, zi + .2, .42, .08, [(.42, .10, .07), (.12, .20, .32), (.48, .34, .12), (.16, .24, .14)][i], .2)
    goods.sack(k, -xi + .5, y, -zi + .5, .28, .66, cloth(.52, .44, .31)); k.mark("chest", xi - .5, y, -zi + .5)


def _grain(k, y, xi, zi, xs):
    for i in range(5): goods.sack(k, -.9 + i * .62, y, -zi + .38, .26, .66, cloth(.52 - .05 * (i % 2), .44, .31))
    k.solid((-1.2, y, -zi), (1.9, y + .6, -zi + .7))
    for i, c in enumerate(((.70, .46, .14), (.46, .24, .10), (.62, .54, .38))): goods.basket(k, xs[0] + .5 + i * .72, y + .97, zi + .22, .25, .22, Look(PLASTER, c, 0, .14), .4)
    goods.jar(k, xi - .45, y, -zi + .5, .32, .8, goods.BROWN_GLAZE, "red")


def _leather(k, y, xi, zi, xs):
    """Saddler's goods: hides, ropes, water skins, straps."""
    m, rng = k.m, k.rng
    for i in range(3):
        x = -.6 + i * 1.0; c = [(.26, .13, .06), (.34, .20, .10), (.18, .10, .06)][i]
        P = [(x - .42, y + .7), (x - .30, y + .5), (x + .30, y + .5), (x + .42, y + .7), (x + .38, y + 1.7), (x + .2, y + 1.95), (x - .2, y + 1.95), (x - .38, y + 1.7)]
        m.plate(P, .02, Look(PLASTER, c, .12, .1), o=(0, 0, -zi + .06))
    for i in range(3): t = np.linspace(0, 2 * np.pi, 13); q = xs[0] + .5 + i * .6; m.sweep(np.stack([q + .15 * np.cos(t), np.full(13, y + 1.02), zi + .2 + .15 * np.sin(t)], 1), [(np.cos(a) * .03, np.sin(a) * .03) for a in np.linspace(0, 2 * np.pi, 7)[:-1]], cloth(.46, .36, .22), smooth=True, caps=(0, 0))
    goods.table(k, .4, y, -.3, 1.4, .7, .8, BROWN.tinted(.7)); goods.barrel(k, xi - .5, y, -zi + .5, .3, .8); k.solid((xi - .8, y, -zi + .2), (xi - .2, y + .8, -zi + .8)); k.mark("chest", -xi + .55, y, -zi + .5)


def flat_shop(k): shop_box(k, 8., 7., None, _grain, "米", (.38, .10, .06))
def flat_shop_2(k): shop_box(k, 8., 7., (.24, .30, .34), _cloth, "布", (.12, .20, .30))
def flat_shop_3(k): shop_box(k, 8., 7., (.42, .27, .13), _leather, "永", (.30, .20, .10))


def flat_shop_4(k):
    """Rice and dates below, a room to let above."""
    shop_box(k, 8., 7., (.46, .34, .16), _grain, "茶", (.34, .08, .05)); upper(k, 1.3, -1.1, .16 + 2.75 + .24, 4.4, 3.6)
    k.m.tube((-2.6, 3.2, -1.6), (-2.6, 5.4, -1.6), .04, .035, POLE, n=7); k.m.tube((-.95, 3.2, -1.9), (-.95, 5.2, -1.9), .04, .035, POLE, n=7); k.m.tube((-2.6, 5.05, -1.6), (-.95, 5.0, -1.9), .012, .012, SPLIT, n=5)
    for i, c in enumerate(((.40, .30, .22), (.16, .22, .32), (.42, .12, .08))): felt_sheet(k, [[(-2.4 + i * .5, 5.0, -1.63 - i * .09), (-2.4 + i * .5, 4.5, -1.60 - i * .09), (-2.4 + i * .5, 4.05, -1.62 - i * .09)], [(-1.98 + i * .5, 5.0, -1.71 - i * .09), (-1.98 + i * .5, 4.5, -1.68 - i * .09), (-1.98 + i * .5, 4.05, -1.7 - i * .09)]], cloth(*c))


def flat_tall(k, w=10., d=6.8):
    """A house of somebody who does well: a second room on the roof, a stair to it outside."""
    m = k.m; xi, zi, y, yr = mud_box(k, w, d, 2.7, doors=((-.8, 1.4),), windows=(-3.2, 1.8, 3.7), back=(2.,))
    kang(k, -xi, -xi + 2.1, -zi, zi, y); goods.table(k, 2.4, y, .4, 1.2, .8, .78, BROWN.tinted(.75)); goods.stool(k, 1.5, y, .4, BROWN.tinted(.75)); goods.stool(k, 3.3, y, .4, BROWN.tinted(.75))
    goods.shelves(k, 2.6, y, -zi + .2, 1.5, 1.7, .34, 4, RAW.tinted(.55), "mixed"); k.solid((1.85, y, -zi), (3.35, y + 1.65, -zi + .38)); k.mark("chest", xi - .5, y, -zi + .5)
    upper(k, -1.9, -.9, yr + .24, 5.2, 3.9)
    x0, x1 = w / 2, w / 2 + 1.15; top = yr + .66; n = 15; z0, z1 = d / 2 + .3, -d / 2 + 1.3
    for i in range(n):
        a = z0 + (z1 - z0) * i / n; b = z0 + (z1 - z0) * (i + 1) / n; h = top * (i + 1) / n; m.block((x0 - .02, -.3, b), (x1, h, a), RENDER, skip="yx" + ("z" if i < n - 1 else ""), cell=.7)
    m.block((x0 - .02, -.3, -d / 2 + .1), (x1, top, z1), RENDER, skip="yx", cell=.7); k.ramp(x0, x1, z0 + .3, z1, -.02, top, under=-.4); k.solid((x0, -.4, -d / 2 + .1), (x1, top, z1))
    m.block((x0 - 1.1, yr + .2, -d / 2 + .5), (x0 - .4, yr + .46, z1), RENDER, skip="y", cell=.5); k.solid((x0 - 1.1, yr + .2, -d / 2 + .5), (x0 - .4, yr + .46, z1))
    k.lamp(1., y + 1.9, 0); k.mark("bed", -xi + 1.05, y + .6, .4, np.pi / 2); k.mark("door", -.8, 0, d / 2 + .9); k.mark("home", -.8, 0, d / 2 + 1.1); k.mark("roof", 3.6, yr + .24, 1.4)


def stable_row(k, w=18., d=5.6):
    """Five stalls under a roof of poles, reed and earth, open in front, a trough of clay along the back."""
    m, rng = k.m, k.rng; t = .5; H = 2.75; e, f = w / 2 - t / 2, d / 2 - t / 2
    T = lambda s: H + .55 + .04 * np.sin(np.asarray(s, float) * 1.1)
    kw = dict(cell=.6, cap=RENDER)
    wall(k, (w / 2, -f), (-w / 2, -f), -.3, T, t, RENDER, MUDBRICK, **kw)
    for s in (1, -1): wall(k, (s * e, s * d / 2), (s * e, -s * d / 2), -.3, T, t, RENDER, MUDBRICK, **kw)
    xs = np.linspace(-e + t / 2, e - t / 2, 6)
    for i, x in enumerate(xs):
        if 0 < i < 5:
            m.tube((x, -.1, f), (x, H - .1, f), .10, .085, POLE, n=9); k.solid((x - .1, 0, f - .1), (x + .1, H, f + .1))
            for y in (.55, 1.05): m.tube((x, y, f - .1), (x, y + rng.uniform(-.03, .03), -f + 1.0), .05, .045, POLE, n=7)
            k.solid((x - .05, 0, -f + 1.), (x + .05, 1.15, f - .1)); m.tube((x, 0, -f + 1.0), (x, 1.2, -f + 1.0), .06, .06, POLE, n=7)
    m.tube((-w / 2, H - .02, f), (w / 2, H - .02, f), .11, .10, POLE, n=9, seg=8)
    for x in np.arange(-w / 2 + .3, w / 2, .62): m.tube((x, H + .08, -f), (x, H + .06, d / 2 + rng.uniform(.25, .5)), .06, .05, POLE.tinted(.85), n=7, seg=3)
    m.panel((-e, H + .13, -f), (2 * e, 0, 0), (0, 0, 2 * f + .2), REED.tinted(.6), cell=1.2); m.panel((-w / 2, H + .30, f + .2), (w, 0, 0), (0, 0, -2 * f - .2), FLOOR_MUD.tinted(1.35), cell=1.); m.block((-w / 2, H + .13, f + .18), (w / 2, H + .32, f + .24), RENDER, skip="y", cell=.8)
    k.solid((-e, H + .1, -f), (e, H + .3, f + .2)); k.box((-w / 2, 0, -d / 2), (w / 2, H, -d / 2 + t))
    zt = -f + t / 2                                        # the trough, with cut straw in it
    m.block((xs[0], 0, zt), (xs[-1], .72, zt + .14), MUDBRICK, skip="yz", cell=.6); m.block((xs[0], 0, zt + .48), (xs[-1], .72, zt + .62), MUDBRICK, skip="y", cell=.6); m.panel((xs[0], .58, zt + .5), (xs[-1] - xs[0], 0, 0), (0, 0, -.4), STRAW.tinted(.9), cell=.4)
    k.solid((xs[0], 0, zt), (xs[-1], .72, zt + .62)); m.panel((xs[0], .015, f), (xs[-1] - xs[0], 0, 0), (0, 0, -2 * f + 1.1), STRAW.tinted(.55, .5, .42), cell=.8)
    for i in range(5):
        c = (xs[i] + xs[i + 1]) / 2; k.mark("horse", c, .02, .2, np.pi); m.tube((c, .95, zt + .62), (c, .95, zt + .70), .035, .035, IRON, n=7)
    k.lamp(0, 2.3, f - .2); k.mark("post", 0, 0, d / 2 + 1.2)


def smithy(k, w=9., d=6.4):
    """A shed open on two sides about a hearth of brick, an anvil on a stump, a tub, and what hangs to be mended."""
    m, rng = k.m, k.rng; t = .5; H = 3.0; e, f = w / 2 - t / 2, d / 2 - t / 2
    T = lambda s: H + .5 + .04 * np.sin(np.asarray(s, float) * 1.1); kw = dict(cell=.6, cap=RENDER)
    soot = INSIDE.tinted(.5)
    wall(k, (w / 2, -f), (-w / 2, -f), -.3, T, t, RENDER, soot, **kw); wall(k, (-e, -d / 2), (-e, d / 2), -.3, T, t, RENDER, soot, **kw)
    m.panel((-w / 2, .012, d / 2), (w, 0, 0), (0, 0, -d), Look(EARTH, (.42, .38, .34)), cell=1.)
    for x in (-w / 2 + .2, 0, w / 2 - .15):
        m.tube((x, 0, f), (x, H, f), .12, .10, POLE, n=9); k.solid((x - .11, 0, f - .11), (x + .11, H, f + .11))
    m.tube((w / 2 - .15, 0, 0), (w / 2 - .15, H, 0), .11, .10, POLE, n=9); k.solid((w / 2 - .26, 0, -.11), (w / 2 - .04, H, .11))
    for z in (-f, 0, f): m.tube((-w / 2, H + .02, z), (w / 2 + .2, H + .02, z), .10, .09, POLE, n=8, seg=5)
    for x in np.arange(-w / 2 + .3, w / 2, .62): m.tube((x, H + .14, -f), (x, H + .12, d / 2 + rng.uniform(.2, .45)), .06, .05, POLE.tinted(.7), n=7, seg=3)
    m.panel((-e, H + .19, -f), (2 * e + .3, 0, 0), (0, 0, 2 * f + .3), REED.tinted(.45), cell=1.2); m.panel((-w / 2, H + .36, f + .3), (w + .1, 0, 0), (0, 0, -2 * f - .3), FLOOR_MUD.tinted(1.35), cell=1.); m.block((-w / 2, H + .19, f + .28), (w / 2 + .1, H + .38, f + .34), RENDER, skip="y", cell=.8)
    k.solid((-e, H + .16, -f), (e + .2, H + .36, f + .3)); k.box((-w / 2, 0, -d / 2), (w / 2, H, -d / 2 + t))
    # The hearth against the back wall, its hood and its fire.
    x0, x1, z0, z1 = -2.6, -.6, -f + .25, -f + 1.55
    m.block((x0, 0, z0), (x1, .82, z1), GREY_BRICK.tinted(.55, .48, .42), skip="yz", cell=.45); k.solid((x0, 0, z0), (x1, .82, z1))
    m.panel((x0 + .3, .825, z1 - .25), (x1 - x0 - .6, 0, 0), (0, 0, z0 - z1 + .5), Look(PLASTER, (.9, .20, .03)), cell=.3); goods.heap(k, (x0 + x1) / 2, .80, (z0 + z1) / 2, .48, 60, .07, Look(PLASTER, (.05, .04, .04), 0, .3), .5)
    P = [[(x0 - .1, 1.9, z1 + .05), (x1 + .1, 1.9, z1 + .05)], [(x0 + .55, H + .3, z0 + .5), (x1 - .55, H + .3, z0 + .5)]]
    m.grid(np.array(P).transpose(1, 0, 2), soot, np.array([[[0, 0], [0, 1.2]], [[2.2, 0], [1.2, 1.2]]]))
    for s, x in ((-1, x0 - .1), (1, x1 + .1)): m.grid(np.array([[(x, 1.9, z0), (x - s * .65, H + .3, z0)], [(x, 1.9, z1 + .05), (x - s * .65, H + .3, z0 + .5)]]), soot, np.array([[[0, 0], [0, 1.2]], [[1.3, 0], [.5, 1.2]]]), flip=s > 0)
    m.block(((x0 + x1) / 2 - .4, H + .2, z0), ((x0 + x1) / 2 + .4, H + 1.4, z0 + .7), GREY_BRICK.tinted(.6), skip="y", cell=.4); k.mark("smoke", (x0 + x1) / 2, H + 1.5, z0 + .35)
    # Bellows, anvil, tub, a bench of tools.
    m.box((x0 - 1.15, .25, z0 + .25), (x0 - .1, .95, z0 + .95), BOARDS.tinted(.7), bevel=.02); m.tube((x0 - 1.15, .6, z0 + .6), (x0 - 1.65, .6, z0 + .6), .03, .03, POLE, n=6); k.solid((x0 - 1.2, 0, z0 + .2), (x0 - .1, 1., z0 + 1.))
    m.tube((-.4, 0, .55), (-.4, .52, .55), .27, .25, POLE.tinted(.6), n=11); m.box((-.62, .52, .43), (-.18, .70, .67), IRON.tinted(1.4), bevel=.02); m.tube((-.18, .63, .55), (.06, .65, .55), .055, .015, IRON.tinted(1.4), n=8); k.solid((-.68, 0, .28), (.05, .7, .82))
    m.lathe((.9, 0, -1.3), [(.32, 0), (.36, .5), (.33, .5), (.31, .40), (0, .40)], BOARDS.tinted(.7), n=16); k.solid((.55, 0, -1.65), (1.25, .5, -.95))
    goods.table(k, 2.7, 0, -f + .75, 1.9, .7, .85, BROWN.tinted(.5))
    for i in range(7):
        x = 1.2 + i * .42; h = rng.uniform(.5, .95); m.tube((x, 2.05, -f + .3), (x, 2.05 - h, -f + .3), .012, .02, IRON.tinted(1.2), n=5, seg=1); m.box((x - .05, 2.0 - h, -f + .27), (x + .05, 2.1 - h, -f + .33), IRON.tinted(1.2), seg=1)
    m.box((1.0, 2.05, -f + .26), (4.0, 2.12, -f + .34), POLE, bevel=.01)
    for i in range(5): t_ = np.linspace(.5, 5.8, 9); q = 1.9 + i * .28; m.sweep(np.stack([q + .07 * np.sin(t_), .87 + .02 * i % .05 + 0 * t_, -f + .6 - .08 * np.cos(t_)], 1), [(.012, .006), (-.012, .006), (-.012, -.006), (.012, -.006)], IRON.tinted(1.3))
    k.lamp((x0 + x1) / 2, 1.3, z1 + .2); k.mark("smith", -.4, 0, 1.25, np.pi); k.mark("fire", (x0 + x1) / 2, .9, z0 + .6); k.mark("post", 2.5, 0, d / 2 + 1.); k.mark("home", 2.5, 0, d / 2 + 1.3)


def cells(k, w=17., d=8.):
    """The fort's prison: a guard's room, a passage along the front, and three cells behind bars of poplar shod with iron."""
    m, rng = k.m, k.rng
    xi, zi, y, yr = mud_box(k, w, d, 3.0, doors=((-6., 1.4),), windows=(-3.6, 1., 5.4), look=MUDBRICK, beams=False)
    zb = -.4                                              # the bars
    wall(k, (-3.3, zi), (-3.3, .9), y, yr, .34, INSIDE, cell=.6, holes=[]); wall(k, (-3.3, -.5), (-3.3, -zi), y, yr, .34, INSIDE, cell=.6)
    m.box((-3.5, y + 2.05, -.55), (-3.1, y + 2.2, .95), POLE, bevel=.02); k.solid((-3.47, y + 2.05, -.5), (-3.13, yr, .9)); wall(k, (-3.3, .9), (-3.3, -.5), y + 2.2, yr, .34, INSIDE, cell=.6, solid=False)
    bar = IRON.tinted(1.1)
    for i in range(3):
        a, b = -3.13 + i * 3.62, -3.13 + (i + 1) * 3.62; b = min(b, xi); g0, g1 = a + 1.1, a + 2.2
        if i: wall(k, (a, zb), (a, -zi), y, yr, .3, INSIDE, cell=.6)
        def grille(p, q):
            for x in np.arange(p + .07, q, .165): m.box((x - .035, y, zb - .035), (x + .035, yr, zb + .035), POLE.tinted(.6), skip="yY", seg=4, axis=1)
            for v in (.5, 1.25, 2.1): m.box((p, y + v, zb + .03), (q, y + v + .07, zb + .06), bar, seg=2, axis=0)
            k.solid((p, y, zb - .05), (q, yr, zb + .06))
        grille(a, g0); grille(g1, b)
        m.box((g0, y + 2.02, zb - .05), (g1, y + 2.14, zb + .05), POLE.tinted(.6), seg=1)
        for x in np.arange(g0 + .07, g1, .165): m.box((x - .035, y + 2.14, zb - .035), (x + .035, yr, zb + .035), POLE.tinted(.6), skip="yY", seg=1, axis=1)
        k.solid((g0, y + 2.02, zb - .05), (g1, yr, zb + .05))
        def draw(k_, lw, h, s):
            for x in np.linspace(.05, lw - .05, 6): k_.m.box((x - .03, .01, -.03), (x + .03, h, .03), POLE.tinted(.6), seg=3, axis=1)
            for v in (.12, 1., h - .1): k_.m.box((0, v - .04, .025), (lw, v + .04, .055), bar, seg=1, axis=0)
        k.door((g0 + g1) / 2, y + .01, zb, g1 - g0, 2.0, draw, pair=False)
        m.block((a + .25, y, -zi), (b - .3, y + .42, -zi + 1.0), Look(RAMMED, (.42, .42, .46)), skip="yz", cell=.5); k.solid((a + .25, y, -zi), (b - .3, y + .42, -zi + 1.)); m.panel((a + .3, y + .43, -zi + .95), (b - a - .7, 0, 0), (0, 0, -.9), STRAW.tinted(.7, .62, .5), cell=.4)
        k.mark("cell", (a + b) / 2, y, zb - 1.3, 0, number=i + 1)
        k.lamp((a + b) / 2, y + 2.0, zb + 1.5)
    goods.table(k, -6.3, y, -1.6, 1.5, .8, .78, BROWN.tinted(.6)); k.mark("desk", -6.3, y, -2.4); goods.stool(k, -6.3, y, -2.5, BROWN.tinted(.6)); goods.bench(k, -4.1, y, 1.9, 1.3, BROWN.tinted(.6), -np.pi / 2)
    k.mark("chest", -7.4, y, .4, np.pi / 2); k.mark("weapon_rack", -5.0, y, -zi + .4); k.lamp(-6., y + 2., 0); k.mark("post", -7.4, 0, d / 2 + 1.); k.mark("post", 3.5, y, 1.8)


# ------------------------------------------------------- out in the open
def beacon(k):
    """A signal tower: 8 m square at the foot, 9.6 m to its floor, reeds between the lifts, a breast-high wall, a hut and
    fuel laid by. The ladder stands at the front, where the face is steep."""
    m, rng = k.m, k.rng; a, H = 4.1, 9.6; lean = .75
    b = tower_block(k, a, -a, a, H=H, lean=lean, back=True)
    # Reed and tamarisk laid in every half metre or so, their ends weathered out.
    reed = shape_of(lambda q: q.beam((0, 0, 0), (0, 0, 1), 1, 1, REED, seg=1, end=.4, caps=(0, 1)))
    for i in range(4):
        with k.at(0, 0, 0, i * np.pi / 2):
            M = []
            for y in np.arange(1.0, H - .5, .82):
                q = a - lean * (y + .3) / (H + .3)
                for x in np.arange(-q + .1, q - .1, .19): M.append(np.stack([np.array([rng.uniform(.03, .07), 0, 0]), np.array([0, rng.uniform(.015, .035), 0]), np.array([rng.normal(0, .02), rng.uniform(-.05, .02), rng.uniform(.04, .15)]), np.array([x + rng.uniform(-.06, .06), y + rng.uniform(-.03, .03), q - .02])], -1))
            m.stamp(reed, np.array(M), REED.tinted(.75, .68, .56), np.exp(rng.normal(0, .2, (len(M), 1))) * np.ones(3))
    t = .36
    for i in range(4):                                     # breastwork, with a gap where the ladder comes up
        with k.at(0, 0, 0, i * np.pi / 2):
            for p, q in (((-b, -.62), (.62, b)) if i == 0 else ((-b + t, b - t),) if i % 2 else ((-b, b),)):
                m.block((p, H - .05, b - t), (q, H + .92, b), RENDER, skip="y", cell=.6); k.solid((p, H - .1, b - t), (q, H + .92, b))
    with k.at(-1.45, 0, -1.65, 0):                         # the hut
        w, d, h = 2.6, 2.1, 1.95
        for p, q in (((w / 2, -d / 2), (-w / 2, -d / 2)), ((-w / 2, -d / 2), (-w / 2, d / 2)), ((w / 2, d / 2), (w / 2, -d / 2))): wall(k, p, q, H, H + h, .24, MUDBRICK, INSIDE, cell=.6)
        shade(k, -w / 2 - .15, w / 2 + .15, -d / 2 - .15, d / 2 + .25, H + h + .16, H + h - .02)
        m.panel((-w / 2 + .1, H + .03, d / 2), (w - .2, 0, 0), (0, 0, -d + .1), STRAW.tinted(.7), cell=.5)
    bundles(k, 1.75, H, -1.5, 1.6, 1.4, 1.2); k.solid((.9, H, -2.3), (2.6, H + 1.1, -.7))
    # The fire basket on its pole.
    m.tube((2.35, H, 2.35), (2.35, H + 2.7, 2.35), .08, .065, POLE, n=9); k.solid((2.27, H, 2.27), (2.43, H + 2.6, 2.43))
    for v, r in ((2.7, .22), (2.9, .32), (3.12, .38)): t_ = np.linspace(0, 2 * np.pi, 13); m.sweep(np.stack([2.35 + r * np.cos(t_), np.full(13, H + v), 2.35 + r * np.sin(t_)], 1), [(.015, .02), (-.015, .02), (-.015, -.02), (.015, -.02)], IRON, caps=(0, 0))
    for q in np.arange(0, 2 * np.pi, np.pi / 4): m.beam((2.35 + .16 * np.cos(q), H + 2.62, 2.35 + .16 * np.sin(q)), (2.35 + .40 * np.cos(q), H + 3.22, 2.35 + .40 * np.sin(q)), .02, .02, IRON, seg=1)
    ladder_up(k, 0, a + .24, H, .052)
    k.lanterns.append(k.spot((2.35, H + 3.0, 2.35)))
    k.mark("post", 1.6, H, 1.6); k.mark("lookout_top", 0, H, .9)
    k.ground = 0.


def long_wall(k, L=8.):
    """What is left of the older wall across the plain: gravel and reed by turns, a man high, worn through."""
    m, rng = k.m, k.rng; h0 = 1.9; n = 21
    x = np.linspace(-L / 2, L / 2, n)
    h = h0 + .5 * np.sin(x * 2 * np.pi / L + .7) + .28 * np.sin(x * 6 * np.pi / L); q = np.linspace(np.pi, 0, 13)
    wide = lambda s: 1.15 + .12 * np.sin(x * 4 * np.pi / L + s)
    prof = lambda a: (np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .55, np.sin(a) ** .72)
    c, s = prof(q); P = np.stack([np.stack([np.full(13, x[i]), -.3 + (h[i] + .3) * s, c * (wide(0)[i])], 1) for i in range(n)])
    P[1:-1] += rng.normal(0, .045, P[1:-1].shape) * (1, .6, 1)
    band = np.where((P[..., 1] / .26).astype(int) % 2 == 0, 1.12, .78)
    m.grid(P, EARTH_WALL.tinted(.86, .84, .82), np.stack([P[..., 0], np.broadcast_to(np.linspace(0, 5, 13), P.shape[:2])], -1), flip=True, tint=band[..., None] * np.array([1, .98, .95]))
    reed = shape_of(lambda q_: q_.beam((0, 0, 0), (0, 0, 1), 1, 1, REED, seg=1, end=.4, caps=(0, 1))); M = []
    for sg in (1, -1):
        for y in np.arange(.35, 1.7, .5):
            for v in np.arange(-L / 2 + .1, L / 2, .2):
                i = np.interp(v, x, np.arange(n)); top = np.interp(v, x, h)
                if y > top - .3: continue
                z = sg * 1.13 * (1 - (y / top) ** 3 * .35); M.append(np.stack([np.array([rng.uniform(.03, .06), 0, 0]), np.array([0, .03, 0]), np.array([rng.normal(0, .03), -.03, sg * rng.uniform(.05, .22)]), np.array([v, y + rng.uniform(-.05, .05), z - sg * .04])], -1))
    m.stamp(reed, np.array(M), REED.tinted(.8, .72, .6))
    k.hull(np.array([(-L / 2, -.5, 1.15), (L / 2, -.5, 1.15), (L / 2, -.5, -1.15), (-L / 2, -.5, -1.15)]), np.array([(-L / 2, 1.8, .7), (L / 2, 1.8, .7), (L / 2, 1.8, -.7), (-L / 2, 1.8, -.7)]))
    k.box((-L / 2, 0, -.7), (L / 2, 1.4, .7))


def felt_sheet(k, pts, look, seams=0):
    """A stretched sheet through a grid of points, both sides."""
    P = np.asarray(pts, float); uv = np.stack([np.cumsum(np.concatenate([np.zeros((1, P.shape[1])), np.linalg.norm(np.diff(P, axis=0), axis=2)]), 0), np.cumsum(np.concatenate([np.zeros((P.shape[0], 1)), np.linalg.norm(np.diff(P, axis=1), axis=2)], 1), 1)], -1)
    t = np.clip(1 + .10 * np.sin(uv[..., :1] * 2.1) + k.rng.normal(0, .03, P.shape[:2] + (1,)), .7, 1.2) * np.ones(3)
    k.m.grid(P, look, uv, tint=t); k.m.grid(P - (0, .012, 0), look.tinted(.75), uv, flip=True, tint=t)


def tent(k):
    """A soldiers' tent for eight: 4.6 by 5.6 m, a ridge pole 2.5 m up, walls of felt a knee high, open at the front."""
    m, rng = k.m, k.rng; w, d, H, h = 2.3, 2.8, 2.75, .85
    for z in (-d + .25, 0, d - .25): m.tube((0, 0, z), (0, H, z), .05, .045, POLE, n=8); k.solid((-.06, 0, z - .06), (.06, H, z + .06))
    m.tube((0, H, -d - .1), (0, H, d + .15), .045, .045, POLE, n=8, seg=4)
    Z = np.linspace(-d, d, 13)
    for s in (1, -1):
        rows = []
        for z in Z:
            sag = .07 * np.sin((z / d) * np.pi * 1.5) ** 2; q = np.linspace(0, 1, 8)
            rows.append(np.stack([s * w * q, H + .05 - (H - h) * q - .16 * np.sin(q * np.pi) - sag * np.sin(q * np.pi), np.full(8, z)], 1))
        felt_sheet(k, np.array(rows)[::s], FELT)
        felt_sheet(k, np.array([[(s * w, h, z), (s * (w + .10), h * .5, z), (s * (w + .22), .0, z)] for z in Z])[::s], FELT.tinted(.82, .78, .72))
        k.ramp(0, .01, -d, d, .0, .0, thick=.01) if False else None
        lo = np.array([(s * .0, H - .12, d), (s * w, h - .12, d), (s * w, h - .12, -d), (0, H - .12, -d)]); k.hull(lo, lo + (0, .14, 0)); k.solid((s * (w - .02), 0, -d), (s * (w + .18), h, d))
        for z in (-d + .3, 0, d - .3):
            e = np.array([s * (w + 1.25), .02, z * 1.06]); m.tube((s * w, h, z), e, .011, .011, cloth(.42, .34, .22), n=4, seg=1); m.tube(e + [-s * .05, .22, 0], e + [s * .05, -.12, 0], .028, .018, POLE, n=6, seg=1)
    # The back, and flaps tied open at the front.
    q = np.linspace(-1, 1, 9); felt_sheet(k, [[(w * v, 0, -d - .02), (w * v, .5 * (H - (H - h) * abs(v)), -d - .02), (w * v, H - (H - h) * abs(v) - .02, -d - .02)] for v in q], FELT.tinted(.88)); k.solid((-w, 0, -d - .05), (w, h + .8, -d + .05))
    for s in (-1, 1): felt_sheet(k, [[(s * w, 0, d + .02), (s * w, h * .6, d + .02), (s * w, h, d + .02)], [(s * (w - .45), 0, d + .22), (s * (w - .5), .7, d + .16), (s * (w - .55), 1.05, d + .03)], [(s * (w - .72), 0, d + .45), (s * (w - .8), .9, d + .32), (s * (w - 1.), 1.55, d + .03)]][::-s], FELT.tinted(.9))
    m.panel((-w + .1, .02, d - .2), (2 * w - .2, 0, 0), (0, 0, -2 * d + .4), STRAW.tinted(.62, .56, .46), cell=.6)
    for i in range(3): goods.folded(k, -w + .5, .04, -d + .7 + i * 1.5, .5, .42, 3, [(.30, .22, .14), (.20, .20, .22), (.34, .26, .18)], .1)
    k.room((-w + .1, 0, -d), (w - .1, 1.9, d)); k.lamp(0, 1.8, .2); k.mark("bed", 1.2, .05, -.6); k.mark("post", 1.4, 0, d + 1.3)


def tent_big(k):
    """A commander's tent: a round of 8.4 m, felt over a lattice, a band of red cloth, a pole through its crown."""
    m, rng = k.m, k.rng; R, h, H, r1 = 4.2, 2.3, 4.1, .55; n = 40
    A = np.linspace(0, 2 * np.pi, n + 1); gap = (np.abs(np.angle(np.exp(1j * (A[:-1] + np.pi / n)))) < .27)
    ring = lambda r, y, f=0.: np.stack([r * np.sin(A), np.full(n + 1, y) + f * np.sin(A * 9), r * np.cos(A)], 1)
    side = np.stack([ring(R + .05, 0), ring(R, h * .5), ring(R - .05, h)], 1); rows = np.stack([ring(R + .28, h - .16, .03), ring(R * .8, h + .62, .03), ring(R * .48, h + 1.32, .02), ring(r1, H, 0)], 1)
    uv = lambda P: np.stack([np.broadcast_to(A[:, None] * R, P.shape[:2]), P[..., 1]], -1)
    keep = np.broadcast_to(~gap[:, None], (n, 2)); tone = np.clip(1 + .09 * np.sin(A * 13), .8, 1.2)[:, None, None] * np.ones((n + 1, 3, 3))
    m.grid(side, FELT.tinted(1.15), uv(side), keep=keep, tint=tone); m.grid(side * (.985, 1, .985), FELT.tinted(.7), uv(side), keep=keep, flip=True)
    tone = np.clip(1 + .10 * np.sin(A * 9), .8, 1.2)[:, None, None] * np.ones((n + 1, 4, 3)); m.grid(rows, FELT.tinted(1.25), uv(rows), tint=tone); m.grid(rows - (0, .03, 0), FELT.tinted(.7), uv(rows), flip=True)
    red = cloth(.46, .06, .04)
    band = np.stack([ring(R + .30, h - .52, .03), ring(R + .30, h - .14, .03)], 1); m.grid(band, red, uv(band)); m.grid(band * (.995, 1, .995), red.tinted(.7), uv(band), flip=True)
    cap = np.stack([ring(r1 + .10, H - .1), ring(r1 * .6, H + .22), ring(.03, H + .30)], 1); m.grid(cap, red, uv(cap))
    m.tube((0, 0, 0), (0, H + 1.1, 0), .085, .06, OXBLOOD, n=10); k.solid((-.09, 0, -.09), (.09, H, .09)); m.lathe((0, H + 1.1, 0), [(.05, 0), (.10, .06), (.03, .16), (0, .34)], BRASS, n=10)
    for i in range(n):
        if gap[i]: continue
        a, b = A[i], A[i + 1]; p = lambda q, r: (r * np.sin(q), r * np.cos(q)); k.prism([p(a, R + .06), p(b, R + .06), p(b, R - .1), p(a, R - .1)], 0, h)
    for i in range(0, n, 5):
        a, b = A[i], A[i + 5]; q = [(R * np.sin(a), h, R * np.cos(a)), (R * np.sin(b), h, R * np.cos(b)), (r1 * np.sin(b), H, r1 * np.cos(b)), (r1 * np.sin(a), H, r1 * np.cos(a))]; q = np.array(q); k.hull(q, q + (0, .12, 0))
    g = .27
    for s in (-1, 1): m.box((s * R * np.sin(g) - .06, 0, R * np.cos(g) - .06), (s * R * np.sin(g) + .06, h - .1, R * np.cos(g) + .08), OXBLOOD, bevel=.01, axis=1)
    for q in np.arange(0, 2 * np.pi, np.pi / 6):
        if abs(np.angle(np.exp(1j * q))) < .3: continue
        e = np.array([(R + 1.5) * np.sin(q), .02, (R + 1.5) * np.cos(q)]); m.tube((R * np.sin(q), h - .1, R * np.cos(q)), e, .013, .013, cloth(.42, .34, .22), n=4, seg=1); m.tube(e + [0, .25, 0], e - [0, .1, 0], .03, .02, POLE, n=6, seg=1)
    m.lathe((0, .015, 0), [(3.6, 0), (3.6, .01), (0, .01)], cloth(.30, .07, .05), n=32)
    goods.table(k, 0, 0, -1.9, 1.9, .85, .78, OXBLOOD.tinted(.8)); k.mark("desk", 0, 0, -2.8); goods.stool(k, 0, 0, -2.8, BROWN); goods.stool(k, -1.6, 0, -.9, BROWN); goods.stool(k, 1.6, 0, -.9, BROWN)
    k.mark("chest", -2.6, 0, -1.9, np.pi / 4); k.mark("bed", 2.5, .05, -1.8); k.mark("weapon_rack", -3.1, 0, .6, np.pi / 2)
    k.room((-2.9, 0, -2.9), (2.9, 2.6, 2.9)); k.lamp(0, 2.2, .7); k.mark("post", 1.6, 0, R + 1.2); k.mark("post", -1.6, 0, R + 1.2)


def reed_shade(k):
    """Four poles and a roof of reed over a trodden place, 6 by 4 m: for tables, goods or beasts."""
    m = k.m
    for x in (-2.8, 0, 2.8):
        for z in (-1.8, 1.8): m.tube((x, 0, z), (x + k.rng.uniform(-.05, .05), 2.55 + .14 * (z < 0), z), .075, .06, POLE, n=8); k.solid((x - .07, 0, z - .07), (x + .07, 2.5, z + .07))
    for z in (-1.8, 1.8): m.tube((-3.05, 2.52 + .14 * (z < 0), z), (3.05, 2.52 + .14 * (z < 0), z), .06, .055, POLE, n=8, seg=3)
    shade(k, -3., 3., -2., 2., 2.80, 2.62)
