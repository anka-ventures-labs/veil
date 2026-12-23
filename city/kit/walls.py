"""Walls and what stands in them: yard, palace, city."""
import numpy as np

from kit import Kit
from looks import *
from mesh import unit
from parts import *
from roof import Roof, Section, Style

TYPES = ["yard_wall", "yard_wall_end", "yard_corner"]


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


COPING = dict(pitch=.20, barrel=.055, length=.22, pan=.20, ridge_h=.20, ridge_w=.16)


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
