"""Towers. The market tower follows the one at Pingyao: 18.5 m, square plan of
133 m2 under its eaves, three roofs, a gallery on brackets, open below both
ways (China Daily; photographs in docs/KIT.md). The lookout is a wang huo lou,
the fire-watch platform on four posts in Yingzao Fashi, chapter 19. The
watchtower is the same frame carried up to 18 m, for the corners of the wall."""
from dataclasses import replace

import numpy as np

import goods
from kit import paper
from looks import *
from mesh import unit
from parts import *
from roof import Roof, Section, Style
from houses import transom

TYPES = ["lookout", "watchtower", "market_tower"]


def lookout(k):
    m, rng = k.m, k.rng
    H = 8.0; b, t = 2.95, 2.55
    log = RAW.tinted(.85, .80, .74); old = RAW
    def leg(sx, sz, y): q = b + (t - b) * y / H; return np.array([sx * q, y, sz * q])
    for sx in (-1, 1):
        for sz in (-1, 1):
            f = leg(sx, sz, 0)
            m.box((f[0] - .36, -.05, f[2] - .36), (f[0] + .36, .20, f[2] + .36), SLAB, bevel=.03, skip="y", ease=True)
            m.tube(leg(sx, sz, .18), leg(sx, sz, H - .32), .165, .14, log, n=14)
            for y in (.45, 2.62, 5.22): m.tube(leg(sx, sz, y - .04), leg(sx, sz, y + .04), .172, .172, IRON, n=14, caps=(0, 0))
            k.hull(*[np.array([leg(sx, sz, y) + [dx * .14, 0, dz * .14] for dx, dz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for y in (0, H - .3)])
            k.solid((f[0] - .36, -.1, f[2] - .36), (f[0] + .36, .20, f[2] + .36))
    # Girts tenoned through the legs, wedged; crossed braces notched over each other.
    ys = [2.75, 5.35]
    for y in ys:
        for s in (-1, 1):
            q = b + (t - b) * y / H
            m.beam((-q - .30, y, s * q), (q + .30, y, s * q), .13, .20, old, bevel=.012)
            m.beam((s * q, y + .21, -q - .30), (s * q, y + .21, q + .30), .13, .20, old, bevel=.012)
            for e in (-1, 1):
                m.box((e * (q + .20) - .02, y - .13, s * q - .035), (e * (q + .20) + .02, y + .15, s * q + .035), BROWN, bevel=.004, ease=False)
                m.box((s * q - .035, y + .08, e * (q + .20) - .02), (s * q + .035, y + .36, e * (q + .20) + .02), BROWN, bevel=.004, ease=False)
    for y0, y1 in ((.35, 2.6), (3.0, 5.2), (5.8, 7.55)):
        for a, c in (((-1, 1), (1, 1)), ((1, 1), (1, -1)), ((1, -1), (-1, -1)), ((-1, -1), (-1, 1))):
            if y0 < 1 and a == (-1, 1): continue       # the foot of the ladder side stays open
            n = unit(np.array([a[0] + c[0], 0, a[1] + c[1]], float))
            for i, (p, q) in enumerate(((leg(*a, y0), leg(*c, y1)), (leg(*c, y0), leg(*a, y1)))):
                m.beam(p + n * (.09 + .07 * i), q + n * (.09 + .07 * i), .055, .13, old, up=np.cross(n, q - p), bevel=.008, seg=4)
                for e in (p, q): m.tube(e + n * .10, e + n * (.21 + .02 * i), .018, .018, IRON, n=6, seg=1)
    # Head beams, joists, deck.
    for s in (-1, 1):
        m.beam((-3.3, H - .43, s * t), (3.3, H - .43, s * t), .20, .24, old, bevel=.014)
        for sx in (-1, 1): m.beam((sx * (t + .02), H - .62, s * t), (sx * (t - .85), H - .56, s * t), .17, .16, old, bevel=.01); m.beam(leg(sx, s, H - 1.45), (sx * (t - .75), H - .60, s * t), .10, .12, old, seg=2)
    for x in np.linspace(-3.2, 3.2, 12): m.beam((x, H - .20, -3.3), (x, H - .20, 3.3), .11, .16, old, bevel=.008, skip="u")
    n = 25; e = np.linspace(-3.3, 3.3, n + 1)
    for p, q in zip(e[:-1], e[1:]):
        o = rng.uniform(-.03, .03, 2)
        m.box((-3.3 + o[0], H - .12, p + .004), (3.3 + o[1], H + rng.uniform(-.006, .004), q - .004), Look(PLANKS, (.95, .88, .80), 0, .16), bevel=.006, ease=False, seg=5, axis=0)
    k.solid((-3.3, H - .4, -3.3), (3.3, H, 3.3))
    # Railing, open where the ladder comes up.
    r = 3.18
    def side(x0, x1, yaw):
        with k.at(0, 0, 0, yaw):
            c = max(1, int(round((x1 - x0) / 1.6))); g = np.linspace(x0, x1, c + 1)
            for x in g: post(k, x, H - .35, H + 1.12, r, .10, old, solid=False)
            for y, w in ((1.05, .042), (.56, .032)): m.tube((x0 - .1, H + y, r), (x1 + .1, H + y, r), w, w, log, n=8, seg=c * 2)
            m.box((x0, H + .02, r - .02), (x1, H + .20, r + .02), old, bevel=.005, skip="xX", ease=False)
            k.solid((x0 - .06, H, r - .05), (x1 + .06, H + 1.1, r + .05))
    side(-r, -.48, 0); side(.48, r, 0); side(-r, r, np.pi / 2); side(-r, r, np.pi); side(-r, r, -np.pi / 2)
    # Ladder.
    a, z0, z1 = .24, 3.70, 3.42                       # steep: whoever climbs goes straight up before it
    top = H + 1.0
    d = np.array([0, H - 0, z1 - z0]); L = np.linalg.norm(d)
    for s in (-1, 1): m.beam((s * a, 0, z0), (s * a, top, z0 + (z1 - z0) * top / H), .055, .10, old, up=(0, 0, 1), bevel=.008)
    for i in range(1, 29):
        y = i * .29
        if y > H + .1: break
        z = z0 + (z1 - z0) * y / H
        m.tube((-a - .05, y, z), (a + .05, y, z), .021, .021, log, n=6, seg=1, tint=(1.35, 1.25, 1.1))
    k.hull(np.array([(-.3, 0, z0 - .05), (.3, 0, z0 - .05), (.3, 0, z0 + .05), (-.3, 0, z0 + .05)]), np.array([(-.3, H - .02, z1 - .05), (.3, H - .02, z1 - .05), (.3, H - .02, z1 + .05), (-.3, H - .02, z1 + .05)]))
    k.mark("ladder", 0, 0, z0 + .34, 0, height=H)
    # A lean-to of boards over the back third keeps the watch and the drum dry.
    for x in (-2.9, 0, 2.9):
        m.tube((x, H, -.95), (x, H + 2.42, -.95), .06, .055, log, n=8); m.tube((x, H + 1.0, -3.18), (x, H + 1.98, -3.18), .055, .05, log, n=8)
        m.beam((x, H + 2.62, -.45), (x, H + 1.92, -3.5), .09, .11, old, bevel=.006)
        k.solid((x - .06, H, -1.01), (x + .06, H + 2.4, -.89))
    for z, y in ((-.95, 2.55), (-2.1, 2.29), (-3.18, 2.04)): m.tube((-3.2, H + y + .06, z), (3.2, H + y + .06, z), .045, .045, log, n=8)
    g = np.linspace(-3.35, 3.35, 27)
    for i, (p, q) in enumerate(zip(g[:-1], g[1:])):
        up_ = .022 * (i % 2)
        for u, v, o in ((-.38, -2.2, .02), (-2.05, -3.62, .0)):
            m.beam((((p + q) / 2), H + 2.70 + up_ + o + (u + .45) * .23, u), (((p + q) / 2), H + 2.70 + up_ + o + (v + .45) * .23, v), q - p + .05, .022, Look(PLANKS, (.85, .82, .78), 0, .18), seg=2)
    k.ramp(-3.35, 3.35, -.4, -3.6, H + 2.75, H + 2.02, thick=.12)
    # Alarm drum on its stand, a jar of sand, a lantern.
    with k.at(-1.6, H, -2.35, .35):
        for sx in (-1, 1):
            for sz in (-1, 1): post(k, sx * .30, 0, .78, sz * .26, .05, OXBLOOD)
            m.box((sx * .30 - .02, .70, -.26), (sx * .30 + .02, .78, .26), OXBLOOD)
            m.box((sx * .30 - .015, .16, -.26), (sx * .30 + .015, .21, .26), OXBLOOD)
        with m.at(m=np.array([[1, 0, 0, 0], [0, 0, -1, 1.0], [0, 1, 0, 0], [0, 0, 0, 1.]])):
            m.lathe((0, -.24, 0), [(0, 0), (.27, 0), (.28, .01), (.335, .24), (.28, .47), (.27, .48), (0, .48)], OXBLOOD, n=20, crease=30)
            for y in (.0, .48): m.lathe((0, y - .24, 0), [(0, .003 if y else -.003), (.262, .003 if y else -.003)], Look(PLASTER, (.80, .68, .48)), n=20)
            for y in (.03, .45): m.lathe((0, y - .24, 0), [(.284, -.02), (.296, 0), (.284, .02)], BRASS, n=20)
        k.solid((-.35, 0, -.3), (.35, 1.3, .3)); k.mark("drum", 0, 0, .7)
    goods.jar(k, 2.4, H, -2.7, .22, .5, goods.BROWN_GLAZE, "wood")
    lantern(k, 1.3, H + 2.46, -1.0, .13, .30, drop=.18)
    k.mark("post", 1.5, H, 1.8, 0); k.mark("post", -1.8, H, 1.6, 0)
    k.room((-3.2, H, -3.3), (3.2, H + 2.0, -.9))


def watchtower(k):
    """A lookout of more than twice the height, forgotten in a corner of the
    town wall. No drum, no post and no light: nobody is sent up here. The foot
    is open on all four sides, since a lane runs under it."""
    m, rng = k.m, k.rng
    H = 18.0; b, t = 3.12, 2.55; E = 3.3
    log = RAW.tinted(.80, .75, .69); old = RAW.tinted(.92, .88, .84); board = Look(PLANKS, (.88, .81, .73), 0, .16)
    def half(y): return b + (t - b) * y / H
    def leg(sx, sz, y): return np.array([sx * half(y), y, sz * half(y)])
    ys = [3.30, 7.00, 10.70, 14.30]                    # girts: five storeys, the lowest one to walk through
    ring4 = (((-1, 1), (1, 1)), ((1, 1), (1, -1)), ((1, -1), (-1, -1)), ((-1, -1), (-1, 1)))
    for sx in (-1, 1):
        for sz in (-1, 1):
            f = leg(sx, sz, 0)
            m.box((f[0] - .46, -.05, f[2] - .46), (f[0] + .46, .22, f[2] + .46), SLAB, bevel=.03, skip="y", ease=True)
            m.lathe((f[0], .22, f[2]), [(.33, 0), (.36, .05), (.33, .13), (.26, .16)], SLAB, n=16)
            k.solid((f[0] - .46, -.1, f[2] - .46), (f[0] + .46, .22, f[2] + .46))
            # Each leg is two trunks, scarfed and bound with iron above the second girt.
            j = 8.30
            m.tube(leg(sx, sz, .36), leg(sx, sz, j), .215, .185, log, n=12, seg=5, caps=(0, 0)); m.tube(leg(sx, sz, j), leg(sx, sz, H - .32), .185, .145, log, n=12, seg=5)
            for y in (.62, j - .40, j, j + .40): r = .220 - .07 * y / H; m.tube(leg(sx, sz, y - .045), leg(sx, sz, y + .045), r, r, IRON, n=12, seg=1, caps=(0, 0))
            k.hull(*[np.array([leg(sx, sz, y) + [dx * .17, 0, dz * .17] for dx, dz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for y in (0, H - .3)])
    # Girts tenoned through the legs and wedged, one pair over the other.
    for y in ys:
        q = half(y)
        for s in (-1, 1):
            m.beam((-q - .34, y, s * q), (q + .34, y, s * q), .15, .24, old, bevel=.012, seg=4)
            m.beam((s * q, y + .25, -q - .34), (s * q, y + .25, q + .34), .15, .24, old, bevel=.012, seg=4)
            for e in (-1, 1) if y < 8 else ():
                m.box((e * (q + .24) - .02, y - .16, s * q - .035), (e * (q + .24) + .02, y + .18, s * q + .035), BROWN, seg=1, ease=False)
                m.box((s * q - .035, y + .09, e * (q + .24) - .02), (s * q + .035, y + .43, e * (q + .24) + .02), BROWN, seg=1, ease=False)
    # Under the lowest girt only knees, so that people and carts pass.
    for a, c in ring4:
        for p, o in ((a, c), (c, a)):
            foot = leg(*p, 2.15); d = unit(np.array([o[0] - p[0], 0, o[1] - p[1]], float))
            head = leg(*p, 3.24) + d * 1.10
            m.beam(foot, head, .11, .14, old, seg=2)
    # Crossed braces, notched over each other and pinned, in every storey above.
    for y0, y1 in ((3.72, 6.86), (7.42, 10.56), (11.12, 14.16), (14.72, 17.40)):
        for a, c in ring4:
            n = unit(np.array([a[0] + c[0], 0, a[1] + c[1]], float))
            for i, (p, q) in enumerate(((leg(*a, y0), leg(*c, y1)), (leg(*c, y0), leg(*a, y1)))):
                m.beam(p + n * (.10 + .075 * i), q + n * (.10 + .075 * i), .06, .15, old, up=np.cross(n, q - p), seg=2)
                if y0 < 4:                             # pins, where an eye can find them
                    for e in (p, q): m.tube(e + n * .11, e + n * (.23 + .02 * i), .02, .02, IRON, n=5, seg=1)
    # Level ties from corner to corner stiffen the frame at two of the girts.
    for y in (ys[1], ys[3]):
        q = half(y)
        for i, s in enumerate((-1, 1)): m.beam((-q, y + .06 + .15 * i, -s * q), (q, y + .06 + .15 * i, s * q), .12, .14, old, bevel=.01, seg=4)
    # Head beams on arms, joists, deck.
    for s in (-1, 1):
        m.beam((-E, H - .45, s * t), (E, H - .45, s * t), .22, .26, old, bevel=.014)
        for sx in (-1, 1): m.beam((sx * (t + .02), H - .66, s * t), (sx * (t - .95), H - .60, s * t), .18, .16, old, bevel=.01); m.beam(leg(sx, s, H - 1.55), (sx * (t - .80), H - .64, s * t), .11, .13, old, seg=2)
        for sx in (-1, 1): m.beam(leg(sx, s, H - 1.10), (sx * t, H - .30, s * (E - .12)), .10, .12, old, seg=2)
    for x in np.linspace(-E + .1, E - .1, 12): m.beam((x, H - .20, -E), (x, H - .20, E), .11, .16, old, skip="u", seg=4)
    e = np.linspace(-E, E, 26)
    for p, q in zip(e[:-1], e[1:]):
        o = rng.uniform(-.03, .03, 2)
        m.box((-E + o[0], H - .12, p + .004), (E + o[1], H + rng.uniform(-.006, .004), q - .004), board, skip="y", ease=False, seg=4, axis=0)
    k.solid((-E, H - .4, -E), (E, H, E))
    # Parapet of boards to crouch behind, with a rail on it for a rifle. Open where the ladder comes up.
    r = 3.18; top_ = 1.02
    def side(x0, x1, yaw):
        with k.at(0, 0, 0, yaw):
            c = max(1, int(round((x1 - x0) / 1.6)))
            for x in np.linspace(x0, x1, c + 1): m.box((x - .055, H - .35, r - .055), (x + .055, H + top_, r + .055), old, skip="yY", seg=2, ease=False, axis=1)
            m.beam((x0 - .1, H + top_, r), (x1 + .1, H + top_, r), .15, .075, log, bevel=.012, seg=c)
            n = max(2, int(round((x1 - x0) / .29))); g = np.linspace(x0, x1, n + 1)
            for i, (p, q) in enumerate(zip(g[:-1], g[1:])): m.box((p + .004, H + .06 + rng.uniform(0, .03), r + .055), (q - .004, H + .93 + rng.uniform(-.015, .015), r + .080), board, skip="y", ease=False, seg=1, axis=1)
            for y in (.22, .74): m.box((x0, H + y, r + .01), (x1, H + y + .09, r + .055), old, skip="xX", ease=False, axis=0)
            k.solid((x0 - .06, H, r - .05), (x1 + .06, H + top_ + .04, r + .085))
    side(-r, -.50, 0); side(.50, r, 0); side(-r, r, np.pi / 2); side(-r, r, np.pi); side(-r, r, -np.pi / 2)
    # One ladder all the way, steep, tied back to every girt it passes.
    a, z0, z1 = .24, 3.78, 3.42
    top = H + 1.05
    def lz(y): return z0 + (z1 - z0) * y / H
    for s in (-1, 1):
        g = np.linspace(0, top, 4)                     # three poles spliced end to end
        for p, q in zip(g[:-1], g[1:]): m.beam((s * a, p, lz(p)), (s * a, q, lz(q)), .06, .11, old, up=(0, 0, 1), seg=3)
        for y in g[1:-1]: m.box((s * a - .045, y - .28, lz(y) - .068), (s * a + .045, y + .28, lz(y) + .068), IRON, bevel=.006, ease=False)
        for y in ys: m.beam((s * a, y + .02, half(y)), (s * a, y + .02, lz(y)), .06, .08, old, bevel=.006)
    for i in range(1, 99):
        y = i * .29
        if y > H + .1: break
        m.tube((-a - .06, y, lz(y)), (a + .06, y, lz(y)), .022, .022, log, n=4, seg=1, caps=(0, 0), tint=(1.35, 1.25, 1.1))
    k.hull(np.array([(-.3, 0, z0 - .05), (.3, 0, z0 - .05), (.3, 0, z0 + .05), (-.3, 0, z0 + .05)]), np.array([(-.3, H - .02, z1 - .05), (.3, H - .02, z1 - .05), (.3, H - .02, z1 + .05), (-.3, H - .02, z1 + .05)]))
    k.mark("ladder", 0, 0, z0 + .34, 0, height=H, lean=round((z0 - z1) / H, 4))
    # A roof of boards hipped to a point, well over the head. Its posts stand
    # along two sides, so that all four corners are open to shoot from.
    c, d_, ye = 2.95, 1.35, H + 2.52; A, yp = 3.55, H + 4.02
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.tube((sx * c, H, sz * d_), (sx * c, ye, sz * d_), .080, .070, log, n=10); k.solid((sx * c - .08, H, sz * d_ - .08), (sx * c + .08, ye, sz * d_ + .08))
            m.beam((sx * c, ye - .62, sz * d_), (sx * c, ye - .02, sz * (d_ + .75)), .07, .09, old, seg=2)
            m.beam((sx * c, ye - .62, sz * d_), (sx * (c - .70), ye + .10, sz * d_), .07, .09, old, seg=2)
        m.beam((sx * c, ye + .02, -A + .25), (sx * c, ye + .02, A - .25), .13, .16, old, bevel=.01)
        m.beam((-A + .25, ye + .17, sx * d_), (A - .25, ye + .17, sx * d_), .12, .15, old, bevel=.01)
        m.beam((-c - .2, ye + .17, sx * c), (c + .2, ye + .17, sx * c), .10, .13, old, bevel=.01)
    slope = (yp - ye) / A; low = ye + .10
    def under(d): return low + (A - d) * slope         # d out from the middle
    def roof(i):
        m.beam((A - .06, under(A) + .02, A - .06), (0, under(0) + .02, 0), .10, .13, old, seg=4)
        for x in np.linspace(-A, A, 7)[1:-1]: m.beam((x, under(A) + .04, A - .02), (x, under(abs(x)) + .04, abs(x) + .02), .06, .08, old, skip="u", seg=2)
        # Two laps of boards. Each row is cut along the hips.
        g = np.linspace(-A - .10, A + .10, 23)
        for p, q in zip(g[:-1], g[1:]):
            x = (p + q) / 2; far = A + .10; near = max(abs(p), abs(q)) - (q - p) * .5
            mid = far * .52; lift = rng.uniform(0, .012)
            tone = Look(PLANKS, (.80, .76, .71), 0, .18)
            if near < mid + .1: m.beam((x, under(mid - .12) + .150 + lift, mid + .10), (x, under(near) + .150 + lift, near), q - p + .03, .024, tone, seg=1, caps=(1, 0))
            if near < far - .05: m.beam((x, under(far) + .105 + lift, far), (x, under(max(near, mid - .08)) + .105 + lift, max(near, mid - .08)), q - p + .03, .024, tone, seg=1, caps=(1, 0))
        for y in (A * .97, A * .50): m.beam((-y, under(y) + .165, y), (y, under(y) + .165, y), .05, .05, log, seg=2)
        k.hull(np.array([(-A, low, A), (A, low, A), (.05, yp + .02, .05), (-.05, yp + .02, .05)]), np.array([(-A, low + .14, A), (A, low + .14, A), (.05, yp + .16, .05), (-.05, yp + .16, .05)]))
    ring(roof, k)
    for i in range(4):
        with k.at(0, 0, 0, i * np.pi / 2): m.beam((A + .10, under(A + .10) + .17, A + .10), (0, under(0) + .19, 0), .27, .05, old, seg=4)
    m.lathe((0, under(0) + .10, 0), [(.16, 0), (.17, .10), (.09, .16), (.13, .27), (.10, .36), (.03, .47), (0, .49)], OXBLOOD.tinted(1.1), n=12, crease=50)
    # Somebody has sat up here before: a crate for a table, wine for two, a stool, a mat of straw.
    goods.crate(k, -2.05, H, -2.05, .78, .46, .56, .22); k.solid((-2.48, H, -2.40), (-1.62, H + .46, -1.70))
    m.box((-2.47, H + .46, -2.38), (-1.63, H + .485, -1.72), board, bevel=.004, ease=False)
    goods.jar(k, -2.22, H + .485, -2.12, .115, .27, goods.BROWN_GLAZE, "red")
    for x, z in ((-1.93, -1.95), (-1.82, -2.18)): m.lathe((x, H + .485, z), [(.022, 0), (.026, .012), (.046, .045), (.043, .046), (.020, .016), (0, .015)], glaze(.55, .62, .52), n=12)
    m.tube((-1.20, H, -2.10), (-1.20, H + .36, -2.10), .16, .15, log, n=14)
    m.box((-2.95, H, -.95), (-2.05, H + .035, .95), STRAW, bevel=.012, ease=True, axis=2)
    m.tube((-2.86, H + .10, .78), (-2.14, H + .10, .78), .085, .085, STRAW, n=10, caps=(1, 1))


def ring(draw, k):
    """The same thing on four sides."""
    for i in range(4):
        with k.at(0, 0, 0, i * np.pi / 2): draw(i)


def rails_round(k, half, y, h, look, kind="step", bays=3, trim=None):
    ring(lambda i: k.solid((-half, y, half - .05), (half, y + h, half + .05)), k)
    def one(i):
        g = np.linspace(-half, half, bays + 1)
        for j, (a, b) in enumerate(zip(g[:-1], g[1:])): baluster_rail(k, a, b, y, half, h, look, kind, .10, (1, 0), trim=trim, solid=False)
    ring(one, k)


def bracket_row(k, half, z, y, u, n, look, arm, edge, steps_=2, reach=1., corner=True, beam=.12, wall_look=None, xs=None):
    """Brackets along one side: at the corners, and n between. Plate beam below, eave beam above."""
    m = k.m
    m.box((-half - .28, y - beam, z - .16), (half + .28, y, z + .16), look, bevel=.012, skip="", ease=True, axis=0)
    xs = np.linspace(-half, half, n + 2) if xs is None else xs    # both corners counted
    rise = out = 0
    for i, x in enumerate(xs):
        if i in (0, len(xs) - 1): continue
        rise, out = bracket(k, x, y, z, u, look, arm, 0, steps_, edge, reach=reach)
    if corner:                                         # corner set, drawn once a side at its right end
        with k.at(half, 0, z):
            bracket(k, 0, y, 0, u, look, arm, np.pi / 4, steps_, edge, reach=reach * 1.38, corner=True)
            for a, sx in ((0, -1), (np.pi / 2, 1)):
                bracket(k, 0, y, 0, u, look, arm, a, steps_, edge, reach=reach, corner=True, beak=False)
    if wall_look:                                      # painted boards between the sets
        m.panel((-half, y, z - .01), (2 * half, 0, 0), (0, rise + .02, 0), wall_look)
    m.box((-half - out, y + rise - .02, z + out - .06), (half + out, y + rise + .13, z + out + .06), arm, bevel=.01, skip="", ease=False, axis=0)
    return rise + .13, out


def screens(k, half, z, y, h, look, bays=3, lat="step", col=.20, leaves=None, top=.42):
    """A wall of leaves on one side between corner posts."""
    g = np.linspace(-half, half, bays + 1)
    for x in g[:-1]: k.m.tube((x, y, z), (x, y + h, z), col / 2, col / 2, look, n=10, caps=(0, 0))
    for a, b in zip(g[:-1], g[1:]):
        a, b = a + col * .45, b - col * .45
        rail(k, a, b, y, z, .09, .10, look); rail(k, a, b, y + h - top - .09, z, .09, .10, look); rail(k, a, b, y + h - .10, z, .10, .10, look)
        c = 4 if b - a > 1.7 else 2; lw = (b - a) / c
        for j in range(c):
            with k.at(a + lw * j + .002, y + .09, z - .028): leaf(k, lw - .004, h - top - .18, lat, leaves or look)
        transom(k, a, b, y + h - top, y + h - .10, z, look, 1, "grid", .8)


GREEN_ROOF = dict(fine=False, pitch=.26, barrel=.071, length=.46, pan=.52, tile=GREY_TILE, end=GREEN_END, ridge=GREEN_RIDGE)


def market_tower(k):
    m, rng = k.m, k.rng
    TW = OXBLOOD.tinted(.8); BM = DARK
    y0 = .0
    # Piers of brick on stone, 1.75 m square, 7.1 m clear between them.
    p0, p1 = 3.56, 5.32
    ybeam = 4.95
    for sx in (-1, 1):
        for sz in (-1, 1):
            lo = np.array([min(sx * p0, sx * p1), 0, min(sz * p0, sz * p1)]); hi = lo + [p1 - p0, 0, p1 - p0]
            m.block(lo + [-.10, 0, -.10], hi + [.10, .62, .10], GRANITE, skip="yY", cell=.5)
            c = (lo + hi) / 2; h = (p1 - p0) / 2 + .13
            for i in range(4):
                with k.at(c[0], 0, c[2], i * np.pi / 2): kerb(k, -h, h - .30, h, .74, .30, .13, SLAB, 1.0)
            m.block(lo + [.02, .72, .02], hi + [-.02, ybeam - .5, -.02], GREY_BRICK, skip="yY", cell=.5)
            for i, o in enumerate((.02, .06, .10, .06)): m.block(lo + [-o, ybeam - .5 + .075 * i, -o], hi + [o, ybeam - .43 + .075 * i, o], CUT_BRICK, cell=.9)
            m.block(lo, hi + [0, ybeam - .1, 0], GREY_BRICK, skip="yxXzZ")
            k.solid(lo - [.1, .1, .1], hi + [.1, ybeam, .1])
            # Timber columns standing free at the pier corners, as on the street fronts.
            for a, b in ((p1 + .24, p0 + .2), (p0 + .2, p1 + .24)): column(k, sx * a, 0, ybeam + .02, sz * b, .30, TW, base=.26)
    half = p1 + .24
    def base(i):
        # Great beams over the opening, doubled, with bracket boards.
        for z in (half, p0 + .2):
            m.box((-half - .3, ybeam, z - .15), (half + .3, ybeam + .42, z + .15), BM, bevel=.02, axis=0)
            m.box((-half, ybeam - .34, z - .10), (half, ybeam - .06, z + .10), BM, bevel=.015, axis=0)
        spandrel(k, -p0 - .2 + .15, ybeam - .34, half, 1, 1.15, .52, GREEN.tinted(.5), .09, GOLD.tinted(.6)); spandrel(k, p0 + .2 - .15, ybeam - .34, half, -1, 1.15, .52, GREEN.tinted(.5), .09, GOLD.tinted(.6))
        painted(k, -p0 - .1, p0 + .1, ybeam + .02, half + .15, .38, 1, i)
        painted(k, -p0 - .1, p0 + .1, ybeam - .33, half + .10, .26, 1, i + 1)
    ring(base, k)
    # Boarded ceiling over the crossing on joists.
    yc = ybeam + .42
    m.panel((-half, yc + .16, -half), (2 * half, 0, 0), (0, 0, 2 * half), BOARDS.tinted(.6))
    for x in np.linspace(-half + .3, half - .3, 15): m.beam((x, yc + .08, -half), (x, yc + .08, half), .12, .16, BM, skip="u")
    k.solid((-half, ybeam, -half), (half, yc + .3, half))
    # First brackets and roof.
    u = .085
    H = {}
    def b1(i): H["1"] = bracket_row(k, half, half, yc + .12, u, 7, TW, GREEN.tinted(.62), CREAM.tinted(.55), 1, wall_look=RED_BEAM.tinted(.35))
    ring(b1, k)
    rise, out = H["1"]
    st = Style(wood=BM, fly=GREENBLACK, rafter=BM, edge=OXBLOOD, dia=.10, gap=2.8, ridge_h=.30, ridge_w=.20, **GREEN_ROOF)
    drop = .035 + .02 + st.dia * .95 + .02 + st.dia
    def skirt(z, yp, over, depth, raise_, s=st):
        f = Section(over, [depth - over], [raise_], yp + drop)
        r = Roof("skirt", z + over, z + over, f, s, m, depth=depth)
        r.tiles(); r.eave(); r.hips(beasts=3 if s is st else 2)
        # Ridge where the roof meets the wall.
        t = z + over - depth
        def top(i): r.ridge(np.array([(x, float(r.f(depth)) - .02, t + .06) for x in np.linspace(-t - .1, t + .1, 12)]), .18, .26)
        ring(top, k)
        def sol(i): 
            A, y = z + over, r.f(np.array([0, depth])) + .1
            k.hull(np.array([(-A, y[0] - .15, A), (A, y[0] - .15, A), (A - depth, y[1] - .15, A - depth), (-A + depth, y[1] - .15, A - depth)]), np.array([(-A, y[0], A), (A, y[0], A), (A - depth, y[1], A - depth), (-A + depth, y[1], A - depth)]))
        ring(sol, k)
        return r, t
    r1, t1 = skirt(half + out, yc + .12 + rise, 1.05, 2.65, .55)
    y1 = float(r1.f(2.65))
    # Balcony on brackets.
    hb = t1 - .15
    yb = y1 + .12
    m.block((-hb, y1 - .7, -hb), (hb, yb, hb), BOARDS.tinted(.6), skip="yY")
    def b2(i): H["2"] = bracket_row(k, hb, hb, yb, .078, 5, TW, GREEN.tinted(.62), CREAM.tinted(.55), 1, wall_look=RED_BEAM.tinted(.35))
    ring(b2, k)
    yd = yb + H["2"][0]; deck = hb + H["2"][1] + .22
    m.box((-deck, yd, -deck), (deck, yd + .09, deck), FLOORBOARD, seg=12); k.solid((-deck, yd - .25, -deck), (deck, yd + .09, deck))
    def fascia(i): m.box((-deck - .02, yd - .16, deck - .02), (deck + .02, yd + .10, deck + .03), OXBLOOD, bevel=.012, axis=0); painted(k, -deck, deck, yd - .14, deck + .03, .21, 1, i)
    ring(fascia, k)
    yd += .09
    rails_round(k, deck - .12, yd, .92, OXBLOOD, "step", 4)
    # Gallery columns, screens inside.
    h3 = 2.95; zc = deck - .42; zi = zc - 1.05
    ring(lambda i: [column(k, x, yd, yd + h3, zc, .20, TW, base=.12, n=10, solid=False) for x in (-zc, -zc / 3, zc / 3)], k)
    ring(lambda i: screens(k, zi, zi, yd, h3 - .15, TW, 3, "lantern"), k)
    k.solid((-zi, yd, -zi), (zi, yd + h3 + 1.2, zi)); k.box((-zi, yd, -zi), (zi, yd + h3 + 1.2, zi))
    m.panel((-zc, yd + h3 - .05, -zc), (2 * zc, 0, 0), (0, 0, 2 * zc), BOARDS.tinted(.5))
    def b3(i):
        m.box((-zc - .2, yd + h3 - .24, zc - .08), (zc + .2, yd + h3, zc + .08), BM, bevel=.012, axis=0); painted(k, -zc + .1, zc - .1, yd + h3 - .23, zc + .08, .22, 1, i)
        g = np.linspace(-zc, zc, 4)
        for a, b in zip(g[:-1], g[1:]): apron(k, a + .1, b - .1, yd + h3 - .24, zc, OXBLOOD, .22)
        H["3"] = bracket_row(k, zc, zc, yd + h3 + .10, .074, 5, TW, GREEN.tinted(.62), CREAM.tinted(.55), 1, wall_look=RED_BEAM.tinted(.35), beam=.10)
    ring(b3, k)
    sign(k, 0, yd + h3 - .62, zc + .20, 1.7, .66, "太平", INK, GOLD, tilt=.16)
    k.far = True
    # Second roof, short upper wall with deep brackets, third roof.
    y4 = yd + h3 + .10 + H["3"][0]
    r2, t2 = skirt(zc + H["3"][1], y4, .95, 2.0, .52, replace(st, length=.55, pan=.6))
    y5 = float(r2.f(2.0)) + .05; z5 = t2 - .05
    m.block((-z5, y5 - .8, -z5), (z5, y5 + .6, z5), RED_BEAM.tinted(.5), skip="yY")
    def b5(i): H["5"] = bracket_row(k, z5, z5, y5 + .62, .090, 4, TW, GREEN.tinted(.62), CREAM.tinted(.55), 2, wall_look=RED_BEAM.tinted(.35))
    ring(b5, k)
    ring(lambda i: painted(k, -z5, z5, y5 + .14, z5 + .001, .26, 1, i), k)
    y6 = y5 + .62 + H["5"][0]; e6 = z5 + H["5"][1]
    st3 = replace(st, length=.55, pan=.6, ridge_h=.46, ridge_w=.24) if True else Style(wood=BM, fly=GREENBLACK, rafter=BM, edge=OXBLOOD, dia=.095, ridge_h=.46, ridge_w=.24, **GREEN_ROOF)
    B = e6 + .98
    f = Section(.98, [(B - .98) / 3] * 3, (.52, .70, .95), y6 + drop)
    r3 = Roof("hipgable", B, B, f, st3, m, cap=B - 1.75)
    r3.tiles(); r3.eave(); r3.hips(beasts=3)
    P = r3.main_ridge(r3.cap - .08, ends="big")
    for s in (-1, 1): r3.gable_end(s, OXBLOOD.tinted(.6), OXBLOOD); r3.verge(s, tails=False)
    # Pagoda finial at the middle of the ridge.
    m.lathe((0, P[len(P) // 2][1] + st3.ridge_h - .03, 0), [(.20, 0), (.24, .06), (.13, .12), (.20, .26), (.10, .38), (.17, .48), (.08, .60), (.13, .68), (.05, .80), (.08, .88), (0, 1.0)], GREEN_END, n=12, crease=50)
    for i in range(4):
        with k.at(0, 0, 0, i * np.pi / 2): k.hull(np.array([(-B, f(0), B), (B, f(0), B), (B * .25, f(B * .85), B * .15), (-B * .25, f(B * .85), B * .15)]) - [0, .1, 0], np.array([(-B, f(0), B), (B, f(0), B), (B * .25, f(B * .85), B * .15), (-B * .25, f(B * .85), B * .15)]) + [0, .1, 0])
    k.box((-3.4, y1, -3.4), (3.4, y5, 3.4))
    for i in range(4):
        with k.at(0, 0, 0, i * np.pi / 2): lantern(k, 1.9, ybeam - .34, half, .24, .52); lantern(k, -1.9, ybeam - .34, half, .24, .52)
    k.mark("post", 4.4, 0, 6.3); k.mark("post", -4.4, 0, -6.3, np.pi)


