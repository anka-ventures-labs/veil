"""Tiled roofs: gable, hip, hip-and-gable, skirt and many-sided, from one rule.

Numbers and where they come from
  raise per step 0.5, 0.65 to 0.7, 0.9     Gongcheng Zuofa (1734); Liang Sicheng, Qing Structural Regulations
  overhang 3/10 of eave column height      small-style rule, Ma Bingjian, Zhongguo Gu Jianzhu Muzuo Yingzao Jishu
  flying rafter takes 1/3 of the overhang  same
  rafter diameter D/3, gaps one diameter   same
  corner: out 3, up 4 rafter diameters     same ("chong san qiao si")
  barrel tile no. 2 / 3: 11 to 14 cm wide, course 22 to 25 cm   Liu Dake, Zhongguo Gu Jianzhu Wa Shi Yingfa
  pan tiles lap seven parts in ten         same ("ya qi lu san")
"""
from dataclasses import dataclass, field

import numpy as np

from mesh import LACQUER, PLANKS, TILE, Look, join, shape_of, sheet, spline, unit
import looks


class Section:
    """Height of the tile bed over distance d in from the eave edge."""

    def __init__(self, out, steps, raises, purlin_y, eave=.40):
        d, y = [-3., 0, out / 3, out], [0, 0, 0, 0]
        y[2] = -out * 2 / 3 * .47
        y[1] = y[2] - out / 3 * eave * .85
        y[0] = y[1] - 3 * eave * .8
        for s, r in zip(steps, raises): d.append(d[-1] + s); y.append(y[-1] + s * r)
        d.append(d[-1] + 3); y.append(y[-1] + 3 * raises[-1])
        self.knots = np.array(d[3:-1])
        x = np.arange(-2., d[-2] + 1.5, .02)
        raw = np.interp(x, d, y)
        w = max(.12, .32 * min([*steps, out]))
        k = np.exp(-.5 * (np.arange(-60, 61) * .02 / w) ** 2)
        soft = np.convolve(raw, k / k.sum(), "same")
        soft[:70], soft[-70:] = raw[:70], raw[-70:]
        # The bed only fills hollows between purlins, it never cuts a rafter.
        self.x, self.y = x, np.maximum(raw, soft) + purlin_y
        self.run = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(self.y)))])

    def __call__(self, d): return np.interp(d, self.x, self.y)
    def arc(self, d): return np.interp(d, self.x, self.run)
    def back(self, s): return np.interp(s, self.run, self.x)


@dataclass
class Style:
    pitch: float = .235         # course to course
    barrel: float = .064        # half width of a barrel tile
    length: float = .36         # what shows of one barrel tile
    pan: float = .42            # what shows of one drawn pan course
    arcs: int = 3
    rear: float = 2.1           # courses drawn this much longer on the back slope of a gable roof
    round: int = 10             # sides of an eave tile
    fine: bool = True           # eave tiles seen from near
    plainest: bool = False      # and these never from less than ten metres
    tile: Look = looks.GREY_TILE
    end: Look = looks.GREY_TILE_END
    ridge: Look = looks.RIDGE
    wood: Look = looks.DARK
    fly: Look = looks.DARK
    fly_end: Look = None
    rafter: Look = looks.DARK
    rafter_end: Look = None
    board: Look = looks.BOARDS
    edge: Look = looks.DARK
    dia: float = .08            # rafter diameter
    gap: float = 2.35           # rafter centres, in diameters
    ridge_h: float = .34
    ridge_w: float = .20
    beasts: int = 0
    spread: float = .21         # tile to tile tint
    age: float = 1.             # sag and slip


@dataclass
class Side:
    apo: float
    half: float
    k: float
    yaw: float
    top: float
    cap: float = None


class Roof:
    def __init__(self, kind, A, B, section, style, m, cap=None, depth=None, n=8, corner=True, at=(0, 0), rise=.05):
        """A, B: half the eave line along x and z. cap: half length of the upper
        gable of a hip-and-gable. depth: how far in a skirt goes."""
        self.kind, self.A, self.B, self.f, self.s, self.m = kind, A, B, section, style, m
        self.cx, self.cz = at
        self.cap = cap
        self.rise, self.clear = rise if kind == "gable" else 0, None
        self.up = 4 * style.dia if corner and kind != "gable" else 0
        self.out = 3 * style.dia if corner and kind != "gable" else 0
        over = section.knots[0]
        self.over = over
        self.reach = over + (section.knots[1] - section.knots[0] if len(section.knots) > 1 else .8)
        P = np.pi
        if kind == "gable":
            self.sides = [Side(B, A, 0, 0, B), Side(B, A, 0, P, B)]
        elif kind == "hip":
            self.sides = [Side(B, A, 1, 0, B), Side(A, B, 1, P / 2, B), Side(B, A, 1, P, B), Side(A, B, 1, -P / 2, B)]
        elif kind == "hipgable":
            t = A - cap + .4
            self.sides = [Side(B, A, 1, 0, B, cap), Side(A, B, 1, P / 2, t), Side(B, A, 1, P, B, cap), Side(A, B, 1, -P / 2, t)]
        elif kind == "skirt":
            self.sides = [Side(B, A, 1, 0, depth), Side(A, B, 1, P / 2, depth), Side(B, A, 1, P, depth), Side(A, B, 1, -P / 2, depth)]
        else:
            k = np.tan(P / n)
            self.sides = [Side(A, A * k, k, 2 * P * i / n, depth or A) for i in range(n)]
        self.R = min(self.reach * 1.15, min(q.half for q in self.sides) / (self.sides[0].k or 1) * .8)
        self.phase = m.rng.uniform(0, 9, 4)

    # ---------------------------------------------------------- the surface
    def bend(self, t):
        return np.clip((1 - np.asarray(t, float) / self.R) / (1 + self.out / self.R), 0, 1.05) ** 2

    def edge(self, side, x):
        if not side.k: return np.zeros_like(np.asarray(x, float))
        return -self.out * self.bend((side.half - np.abs(x)) / side.k)

    def limit(self, side, x):
        x = np.abs(np.asarray(x, float))
        if not side.k: return np.full_like(x, side.top)
        hip = np.minimum(side.top, (side.half - x) / side.k)
        return np.where(x <= side.cap, side.top, hip) if side.cap else hip

    def height(self, side, x, d):
        x, d = np.asarray(x, float), np.asarray(d, float)
        y = self.f(d)
        if side.k: y = y + self.up * self.bend((side.half - np.abs(x)) / side.k) * self.bend(d) * 1.0
        y = y + self.rise * (np.abs(x) / side.half) ** 3
        c, s = np.cos(side.yaw), np.sin(side.yaw)
        X, Z = c * x + s * (side.apo - d), -s * x + c * (side.apo - d)
        a = self.phase
        return y + .009 * self.s.age * (np.sin(X * 1.1 + a[0]) * np.cos(Z * .9 + a[1]) + .7 * np.sin(X * 2.3 + a[2]) * np.sin(Z * 1.7 + a[3]) - .4)

    def pt(self, side, x, d, drop=0.):
        x, d = np.broadcast_arrays(np.asarray(x, float), np.asarray(d, float))
        y = self.height(side, x, d) - drop
        c, s = np.cos(side.yaw), np.sin(side.yaw)
        z = side.apo - d
        return np.stack([c * x + s * z + self.cx, y, -s * x + c * z + self.cz], -1)

    def _across(self, side, step=.5):
        """Stations along an eave, closer where the corner sweeps up."""
        W = self.tip(side)
        xs = np.linspace(-W, W, max(3, int(2 * W / step)) + 1)
        if side.k:
            c = np.linspace(W - min(self.R * side.k + self.out, W), W, 13 if not self.s.plainest else 5)
            xs = np.unique(np.concatenate([-c, c, xs[np.abs(xs) < c[0] - .1]]))
        return xs

    def tip(self, side): return side.half + side.k * self.out

    # -------------------------------------------------------------- pieces
    def tiles(self):
        m, st = self.m, self.s
        r, p = st.barrel, st.pitch
        lift = .032                                  # pan edge over pan bed
        th = np.linspace(-.02, 1.02, (st.arcs if st.fine else min(st.arcs, 2)) + 1) * np.pi
        ring = np.stack([-np.cos(th), np.sin(th)], 1)
        n = np.stack([ring[:, 0], ring[:, 1], np.full(len(ring), .02)], 1)
        s = np.array([0., 1.])
        q = np.stack([np.stack([ring[:, 0] * r * k, ring[:, 1] * r * k, np.full(len(ring), z)], 1) for z, k in ((0, .93), (1, 1.02))])
        barrel = sheet(q, np.stack([n, n]), np.stack(np.broadcast_arrays(th[None] * r, s[:, None] * st.length), -1))
        w = p - r * 1.15
        x = np.array([-w / 2, 0, w / 2]); y = np.array([lift, 0, lift])
        nx = unit(np.stack([-x * 2.6 * lift / w * 4, np.ones(3), np.zeros(3)], 1))
        tread = sheet(np.stack([np.stack([x, y - .002, 0 * x], 1), np.stack([x, y + .014, 0 * x + 1], 1)]), np.stack([nx, nx]),
                      np.stack(np.broadcast_arrays(x[None], s[:, None] * st.pan), -1))
        # The thickness of the tile above shows in the hollow and dies out under the covers.
        rim = np.array([(-w / 2, lift + .014, 1), (0, .014, 1), (w / 2, lift + .014, 1), (0, -.012, .97)])
        lip = (rim, np.broadcast_to([0, .15, .99], rim.shape), rim[:, :2], np.array([(0, 3, 1), (1, 3, 2)]))
        pan = join(tread, lip) if st.fine else tread
        disc = shape_of(lambda k: self._disc(k, r * 1.1, st.round if st.fine else 7, st.fine and st.round > 8) if not st.plainest else k.lathe_disc(r * 1.1))
        plain = shape_of(lambda k: self._disc(k, r * 1.1, 8, False)) if st.fine else disc     # on the back slope
        drip = shape_of(lambda k: self._drip(k, w, lift) if not st.plainest else k.plate([(-w / 2, .035), (0, -.085), (w / 2, .035)], .01, Look(0), o=(0, 0, .01), back=False, rim=False))
        for side in self.sides:
            # A sheet facing the sun under the tiles, or light finds the joints.
            xs = self._across(side, 1.); e = self.edge(side, xs)
            top = np.maximum(self.limit(side, xs), e + .02)
            f = np.linspace(0, 1, max(5, int(side.top / .55)))
            g = np.stack([self.pt(side, xs, e + .03 + (top - e - .03) * q, .030) for q in f], 1)
            m.grid(g, st.board, np.stack(np.broadcast_arrays(xs[:, None], f[None] * side.top), -1), n=-self._down(g))
            W = self.tip(side)
            count = int(np.floor(2 * W / p))
            if not side.k:                          # verge courses sit just inside the gable edge
                count = int(round((2 * W - 2 * r) / p)); step = (2 * W - 2 * r - .02) / count
                bx = -W + r + .01 + step * np.arange(count + 1)
            else:
                step = p
                bx = (np.arange(-(count // 2), count // 2 + 1) + (0 if count % 2 else 0)) * step
                bx = bx[np.abs(bx) < W - r]
            px = (bx[:-1] + bx[1:]) / 2
            far = st.rear if self.kind == "gable" and side.yaw else 1.
            for kind, xs, shape, L in (("b", bx, barrel, st.length * far), ("p", px, pan, st.pan * far)):
                M, T, E = [], [], []
                rows = m.rng.normal(1, st.spread * .35, len(xs))
                for i, x0 in enumerate(xs):
                    a, b = float(self.edge(side, x0)), float(self.limit(side, x0))
                    if b - a < .08: continue
                    s0, s1 = self.f.arc(a), self.f.arc(b)
                    cut = np.append(np.arange(s0, max(s1 - L * .4, s0 + 1e-3), L), s1)
                    if kind == "b": cut[1:-1] += m.rng.normal(0, .008, len(cut) - 2)
                    d = self.f.back(cut)
                    j = len(d)
                    slip = (m.rng.normal(0, .0035, j) if kind == "b" else np.zeros(j)) * st.age
                    P = self.pt(side, x0 + slip, d)
                    P[:, 1] += (lift + m.rng.normal(0, .0025, j) * st.age) if kind == "b" else 0
                    up, down = P[1:], P[:-1]
                    t = down - up
                    X = np.array([np.cos(side.yaw), 0, -np.sin(side.yaw)])
                    N = unit(np.cross(unit(t), X))
                    M.append(np.stack([np.broadcast_to(X, t.shape), N, t, up], -1))
                    tint = rows[i] * np.exp(m.rng.normal(0, st.spread, j - 1))
                    odd = m.rng.random(j - 1)
                    tint = tint * np.where(odd < .025, 1.45, np.where(odd > .975, .6, 1))
                    warm = 1 + m.rng.normal(0, .035, (j - 1, 1)) * np.array([1, 0, -1])
                    T.append(tint[:, None] * warm)
                    E.append((np.stack([X, unit(N[0] * .3 + np.array([0, 1, 0]) * .7), np.cross(X, unit(N[0] * .3 + np.array([0, 1, 0]) * .7)), down[0] + unit(t[0]) * .004], -1), T[-1][0]))
                if not M: continue
                m.stamp(shape, np.concatenate(M), st.tile, np.concatenate(T))
                m.stamp((disc if far == 1 else plain) if kind == "b" else drip, np.array([e[0] for e in E]), st.end, np.array([e[1] for e in E]) * 1.05)

    def _disc(self, k, r, n=12, fine=True):
        """Round eave tile: rim, sunk field, boss."""
        a = np.linspace(0, 2 * np.pi, n + 1)
        cs = np.stack([np.cos(a), np.sin(a), 0 * a], 1)
        o = np.array([0, r * .12, 0])
        rings = [(1, .012, .0), (.80, .012, .0), (.72, .003, .8), (.40, .004, -.1), (0, .017, -.35)] if fine else [(1, .012, .15), (.62, .005, .6), (0, .014, -.3)] if self.s.fine else [(1, .012, .5), (0, .004, -.2)]
        k.grid(np.stack([cs * r + o - [0, 0, .03], cs * r + o + [0, 0, .012]]), Look(0), np.stack(np.broadcast_arrays(a[None] * r, np.array([0, .04])[:, None]), -1), n=np.broadcast_to(cs, (2, n + 1, 3)))
        P = np.stack([cs * r * q + o + [0, 0, z] for q, z, _ in rings])
        N = np.stack([unit(-cs * t + [0, 0, 1]) for _, _, t in rings])
        k.grid(P, Look(0), P[..., :2], n=N)

    def _drip(self, k, w, lift):
        """Drip tile: a tongue with a scalloped point under each pan."""
        x = np.linspace(-1, 1, 8 if self.s.fine else 5) * w / 2
        top = lift * (x / (w / 2)) ** 2 + .014
        f = np.abs(x) / (w / 2)
        low = top - .028 - .055 * np.array([max(0, np.cos(q * 1.45)) + .10 * np.cos(q * 9) for q in f])
        z = np.array([.004, .010])
        front = np.stack([np.stack([x, top, 0 * x + z[0]], 1), np.stack([x, low, 0 * x + z[1]], 1)])
        k.grid(front, Look(0), front[..., :2], n=unit(np.array([0, -.08, 1])))
        if not self.s.fine: return
        rim = np.stack([front[1], front[1] - [0, 0, .014]])
        k.grid(rim, Look(0), rim[..., [0, 2]], n=np.array([0, -1., 0]))

    def eave(self, sides=None):
        """Eave board, boarding, flying rafters over round ones, corner beams."""
        m, st = self.m, self.s
        dia, over = st.dia, self.over
        fh = dia * .95                                 # flying rafter, square
        bed = .035
        self.rafter_drop = bed + .02 + fh + .02        # tile bed to top of round rafter, at the eave
        rng = m.rng
        for side in sides or self.sides:
            W = self.tip(side)
            xs = self._across(side)
            e = self.edge(side, xs)
            # Eave boards: the big one under the tiles, the small one at the round rafters' ends.
            m.sweep(self.pt(side, xs, e + .035, bed - .012), [(-.022, -.055), (.022, -.055), (.022, .012), (-.022, .012)], st.edge)
            m.sweep(self.pt(side, xs, e + over / 3 + .02, bed + fh + .022), [(-.02, -.012), (.02, -.012), (.02, .045), (-.02, .045)], st.edge)
            inner = over + .02
            f = np.linspace(0, 1, 6 if not st.plainest else 3)
            grid = np.stack([self.pt(side, xs, np.minimum(e + .05 + (inner - e - .05) * q, np.maximum(self.limit(side, xs), e + .051)), bed + .012) for q in f], 1)
            uv = np.stack(np.broadcast_arrays(xs[:, None], f[None] * over), -1)
            m.grid(grid, st.board, uv, flip=False, n=self._down(grid))
            # Sheet under the tiles on up to the top, and blocking over the purlin between rafters.
            f2 = np.linspace(0, 1, 9 if not st.plainest else 4)
            top = np.maximum(self.limit(side, xs), inner)
            up = np.stack([self.pt(side, xs, inner + (top - inner) * q, bed + .012) for q in f2], 1)
            m.grid(up, st.board, np.stack(np.broadcast_arrays(xs[:, None], f2[None] * side.top), -1), n=self._down(up))
            hi = self.pt(side, xs, np.minimum(over - .01, top), bed + .01)
            lo = self.pt(side, xs, np.minimum(over - .01, top), self.rafter_drop + dia * 1.05)
            m.grid(np.stack([lo, hi], 1), st.wood, np.stack([np.stack([0 * xs, xs], 1), np.stack([0 * xs + .2, xs], 1)], 1), n=np.array([np.sin(side.yaw), 0, np.cos(side.yaw)]))
            # Rafters.
            gap = dia * st.gap
            foot = side.half - side.k * self.reach if side.k else (self.clear or side.half) - dia * .6
            n = max(2, int(round(2 * foot / gap)))
            straight = np.linspace(-foot, foot, n + 1)
            rows = [(x, x) for x in straight]
            if side.k:
                fan = max(3, int(round((W - foot) / gap * .95)))
                g = (np.arange(1, fan + 1) / (fan + .75))
                for sgn in (-1, 1): rows += [(sgn * foot, sgn * (foot + (W - foot) * q)) for q in g]
            for x0, x1 in rows:
                j = rng.normal(0, .004)
                d1 = float(self.edge(side, x1))
                d0 = self.reach if side.k else over + .05
                def at(q, drop):               # q: 0 at the eave, 1 at the head
                    d = d1 + (d0 - d1) * q
                    x = x1 + (x0 - x1) * q + j
                    return self.pt(side, x, d, drop)
                span = d0 - d1
                a, b = at((.055 + rng.uniform(0, .008)) / span, bed + .024 + fh / 2), at(over * .74 / span, bed + .024 + fh / 2 - .012)
                m.beam(a, b, dia * .92, fh, st.fly, seg=1, caps=(st.fly_end is None, 0), skip="u")
                if st.fly_end: self._cap(a, a - b, dia * .92, fh, st.fly_end)
                a, b = at((over / 3 + rng.uniform(0, .01)) / span, self.rafter_drop + dia / 2), at(min(1, (over + .10) / span), self.rafter_drop + dia / 2 - .004)
                m.tube(a, b, dia / 2, dia / 2, st.rafter, n=6 if st.fine else 4, seg=1, caps=(0, 0), arc=(.42, 1.08))
                if st.rafter_end is None: self._cap(a, a - b, dia, dia, st.rafter, True, 8 if st.fine else 6)
                if st.rafter_end: self._cap(a, a - b, dia, dia, st.rafter_end, True)
        if self.up:
            for side in self.sides: self.corner_beam(side)

    def _cap(self, a, d, w, h, look, rnd=False, plain=0):
        """Painted end of a rafter: ground, border, dot. plain: bare wood, that many sides."""
        t = unit(d); x = unit(np.cross([0, 1, 0], t)); y = np.cross(t, x)
        if plain:
            a_ = np.linspace(0, 2 * np.pi, plain + 1)[:-1]; q = np.stack([np.cos(a_) * w / 2, np.sin(a_) * h / 2], 1)
            i = np.arange(1, plain - 1); P = a + q[:, :1] * x + q[:, 1:] * y
            self.m.add(P, np.broadcast_to(t, P.shape), q, np.stack([0 * i, i, i + 1], 1), look)
            return
        rgb = np.array(look.tint)
        for k, (size, tone) in enumerate(((1, (.55, .42, .16)), (.78, rgb), (.32, (.75, .72, .6)))[0 if self.s.fine else 1:]):
            if rnd or k == 2:
                a_ = np.linspace(0, 2 * np.pi, 9)[:-1]; q = np.stack([np.cos(a_), np.sin(a_)], 1) * [w / 2, h / 2] * size
            else: q = np.array([(-1, -1), (1, -1), (1, 1), (-1, 1)]) * [w / 2, h / 2] * size
            P = a + t * (.0015 * k) + q[:, :1] * x + q[:, 1:] * y
            i = np.arange(1, len(q) - 1)
            self.m.add(P, np.broadcast_to(t, P.shape), q, np.stack([0 * i, i, i + 1], 1), Look(LACQUER, tuple(tone), .1, .04))

    @staticmethod
    def _down(p):
        du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
        n = np.cross(du, dv); n = unit(n)
        return np.where(n[..., 1:2] > 0, -n, n)

    def corner_beam(self, side):
        m, st, d = self.m, self.s, self.s.dia
        def hip(q, drop): return self.pt(side, side.half - side.k * q, q, drop)
        tip = -self.out
        low = self.rafter_drop + d * .6
        m.beam(hip(tip + self.over * .36, low + d * .2), hip(self.reach, low + d * .4), d * 1.7, d * 2.3, st.wood, bevel=.012 if not st.plainest else 0, seg=3)
        a, b = hip(tip + .03, .09 + d * .9), hip(tip + self.over * .85, .10 + d * .9)
        m.beam(a, b, d * 1.6, d * 1.9, st.wood, bevel=.012 if not st.plainest else 0, seg=2)
        # Tile beast's head over the beam end.
        t = unit((a - b) * [1, .6, 1])
        for k, (r, s) in enumerate(((.105, 0), (.095, .07), (.07, .13), (.045, .17))):
            pass
        e = a + t * .02
        m.sweep([e - t * .06, e + t * .02, e + t * .09, e + t * .15, e + t * .185], self._oval(d * 1.15, d * 1.2), st.end, smooth=True, uprights=False, scale=[1, 1.08, .95, .72, .45])

    @staticmethod
    def _oval(a, b, n=10):
        t = np.linspace(0, 2 * np.pi, n + 1)[:-1]
        return np.stack([np.cos(t) * a, np.sin(t) * b], 1)

    def ridge_profile(self, w, h):
        """Bedding courses, a sunk band, two thin tiles, then the round cover."""
        a = w / 2
        if self.s.plainest: return np.array([(a * 1.25, -.12), (a * 1.1, h * .10), (a * .8, h * .55), (a, h * .72), (a * .5, h), (-a * .5, h), (-a, h * .72), (-a * .8, h * .55), (-a * 1.1, h * .10), (-a * 1.25, -.12)])
        half = [(a * 1.25, -.12), (a * 1.25, .03), (a * 1.05, .035), (a * 1.05, .065), (a * .78, .07), (a * .72, h * .62), (a * 1.0, h * .66),
                (a * 1.0, h * .74), (a * .82, h * .75), (a * .82, h * .80), (a * .62, h * .82), (a * .56, h * .92), (a * .32, h * .985)]
        return np.array(half + [(0, h)] + [(-x, y) for x, y in half[::-1]])

    def ridge(self, path, w, h, look=None, ends=False, segs=None, up=(0, 1, 0)):
        look = look or self.s.ridge
        n = len(path)
        P = np.asarray(path, float)
        prof = self.ridge_profile(w, h)
        # Broken into laid lengths so joints and tints differ along it.
        L = np.linalg.norm(np.diff(P, axis=0), axis=1); s = np.concatenate([[0], np.cumsum(L)])
        step = .42 if not self.s.plainest else .8
        cut = np.linspace(0, s[-1], max(2, int(round(s[-1] / step)) + 1))
        Q = np.stack([np.interp(cut, s, P[:, k]) for k in range(3)], 1)
        Q[:, 1] += self.m.rng.normal(0, .003, len(Q))
        tint = np.exp(self.m.rng.normal(0, .10, len(Q)))
        self.m.sweep(Q, prof, look, tint=np.repeat(tint[:, None, None], 3, 2), up=up)
        return Q

    def main_ridge(self, half, y=None, ends="small", band=True):
        """The ridge along x at the top, lifted a little toward its ends."""
        m, st = self.m, self.s
        x = np.linspace(-half, half, max(8, int(half / .3)))
        y0 = self.f(self.B) if y is None else y
        P = np.stack([x + self.cx, y0 + self.rise * (np.abs(x) / half) ** 3 + .09 * (np.abs(x) / half) ** 6, 0 * x + self.cz], 1)
        Q = self.ridge(P, st.ridge_w, st.ridge_h)
        if band and st.ridge_h > .3:                   # raised flower panels along the sunk band
            h = st.ridge_h
            step = .52
            n = int(2 * half / step)
            for z in (-1, 1):
                for i in range(n):
                    x0 = -half + (i + .5) * 2 * half / n
                    if m.rng.random() < .04: continue
                    yy = np.interp(x0, x, P[:, 1])
                    a, b = .19, h * .19
                    poly = [(-a, 0), (-a * .8, -b * .8), (-a * .3, -b), (a * .3, -b), (a * .8, -b * .8), (a, 0), (a * .8, b * .8), (a * .3, b), (-a * .3, b), (-a * .8, b * .8)]
                    m.plate(poly, .016, st.ridge.tinted(1.12), o=(x0 + self.cx, yy + h * .355, self.cz + z * (st.ridge_w * .375 + .012)), x=(z, 0, 0), back=False)
                    if st.fine: m.plate(np.array(poly) * [.45, .5], .012, st.ridge.tinted(1.2), o=(x0 + self.cx, yy + h * .355, self.cz + z * (st.ridge_w * .375 + .022)), x=(z, 0, 0), back=False)
        for s in (-1, 1):
            p = P[0 if s < 0 else -1]
            self.beast(p + [0, -.02, 0], s, st.ridge_h * (1.9 if ends == "small" else 3.2), ends)
        return P

    def beast(self, at, s, h, kind="small", yaw=0.):
        """Ridge end: a fish-tailed dragon biting the ridge, cut as three layers."""
        m, st = self.m, self.s
        body = spline([(-.30, .0), (.16, .0), (.20, .22), (.10, .36), (.22, .52), (.30, .74), (.20, .95), (.02, 1.0), (-.08, .93), (.06, .86), (.12, .74), (.02, .62),
                       (-.12, .52), (-.30, .46), (-.42, .34), (-.34, .27), (-.20, .28), (-.36, .18), (-.40, .06)], 3)[:-2]
        fin = spline([(.12, .30), (.26, .44), (.38, .50), (.30, .56), (.40, .70), (.29, .72), (.24, .62), (.12, .46)], 3)
        eye = [(np.cos(t) * .045 - .18, np.sin(t) * .045 + .38) for t in np.linspace(0, 2 * np.pi, 9)[:-1]]
        t = h * .17
        c, d = np.cos(yaw) * s, -np.sin(yaw) * s
        X = np.array([c, 0, d]); N = np.cross(X, [0, 1, 0])
        def cut(poly, k, look):
            m.plate(np.array(poly) * h, 2 * k, look, o=np.asarray(at) + N * k, x=X)
        cut(body, t * .5, st.ridge); cut(fin, t * .3, st.ridge.tinted(1.1)); cut(eye, t * .68, st.ridge.tinted(1.25))
        curl = [(np.cos(a) * r - .02, np.sin(a) * r + .20) for a, r in zip(np.linspace(0, 2 * np.pi, 11)[:-1], [.11, .12, .10, .12, .11, .12, .10, .12, .11, .12])]
        cut(curl, t * .64, st.ridge.tinted(1.08))

    def verge(self, x_sign, tails=True, stop=None):
        """Gable edge of a tiled roof: small ridge down each slope, and a row of
        short tiles across it whose ends look out over the gable."""
        m, st = self.m, self.s
        r = st.barrel
        for side in self.sides[::2] if len(self.sides) == 4 else self.sides:
            W = side.cap or side.half
            sg = x_sign * (1 if side.yaw == 0 else -1)
            d = np.linspace((side.half - W) + .02 if side.cap else .10, side.top - .02, 26)
            x = sg * (W - .21)
            self.ridge(self.pt(side, x, d, -.075), st.ridge_w * .72, st.ridge_h * .52)
            foot = self.pt(side, x, d[0], -.075)
            self.finial(foot, side.yaw)
            if not tails: continue
            s0, s1 = self.f.arc(d[0]), self.f.arc(d[-1])
            dd = self.f.back(np.arange(s0 + .10, s1 - .05, st.pitch * .92))
            out = np.array([np.cos(side.yaw), 0, -np.sin(side.yaw)]) * sg
            for q in dd:
                p = self.pt(side, sg * (W + .045), q, -.052)
                m.tube(p - out * .24, p, r * .92, r * .96, st.tile, n=3, seg=1, caps=(0, 0), arc=(0, .5), up=(0, 1, 0))
                z = out; X = np.cross([0, 1, 0], z)
                m.stamp(self._verge_disc, np.array([np.stack([X, [0, 1, 0], z, p], -1)]), st.end)
            mid = (dd[:-1] + dd[1:]) / 2
            M = []
            for q in mid:
                p = self.pt(side, sg * (W + .045), q, -.012)
                M.append(np.stack([np.cross([0, 1, 0], out), [0, 1, 0], out, p], -1))
            if M: m.stamp(self._verge_drip, np.array(M), st.end)

    @property
    def _verge_disc(self): return shape_of(lambda k: self._disc(k, self.s.barrel * 1.02, 7, False))
    @property
    def _verge_drip(self): return shape_of(lambda k: self._drip(k, self.s.pitch - self.s.barrel * 1.3, .02))

    def finial(self, p, yaw=0., size=1.):
        """Crouched beast at the foot of a ridge."""
        m, st = self.m, self.s
        h = st.ridge_h * .95 * size
        z = np.array([np.sin(yaw), 0, np.cos(yaw)]); N = np.cross(z, [0, 1, 0])
        body = spline([(-.45, 0), (.38, 0), (.42, .18), (.34, .34), (.52, .46), (.62, .60), (.50, .74), (.34, .78), (.28, 1.0), (.18, .82), (.02, .72), (-.08, .92), (-.18, .66), (-.30, .52), (-.42, .60), (-.40, .30)], 2 if st.fine else 1)[:-1]
        base = np.asarray(p) + [0, h * .25, 0]
        m.plate(np.array(body) * h, h * .34, st.ridge.tinted(1.05), o=base + N * h * .17, x=z)
        if st.fine: m.plate((np.array(body)[::2] - [.05, .42]) * [.7, .72] * h + np.array([.05, .42]) * h, h * .46, st.ridge.tinted(1.15), o=base + N * h * .23, x=z)

    def hips(self, beasts=None, start=None):
        m, st = self.m, self.s
        n = st.beasts if beasts is None else beasts
        for side in self.sides:
            top = side.half if side.k == 1 and self.kind == "hip" else (self.limit(side, side.half * 0) if self.kind != "hipgable" else None)
            if self.kind == "hip": top = min(side.top, side.half / side.k)
            elif self.kind == "hipgable": top = self.A - self.cap
            else: top = side.top
            d = np.linspace(-self.out + .10, top, 30 if st.fine else 17)
            P = self.pt(side, side.half - side.k * d, d, -.05)
            e = (d + self.out) / (self.over + self.out)
            P[:, 1] += .10 * np.clip(1 - e * 1.6, 0, 1) ** 2          # the last tiles kick up
            self.ridge(P, st.ridge_w * .78, st.ridge_h * .55)
            t = P[0] - P[3 if st.fine else 2]; yaw = np.arctan2(t[0], t[2])
            self.finial(P[0] + (P[1] - P[0]) * .3, yaw, .9)
            if n:
                k0 = np.interp(self.over * .30, d + self.out, np.arange(len(d)))
                for i in range(n):
                    q = self.over * .30 + i * st.ridge_h * .72
                    p = np.array([np.interp(q, d + self.out, P[:, c]) for c in range(3)])
                    self.finial(p + [0, st.ridge_h * .28, 0], yaw, .62)

    def gable_end(self, x_sign, wall, board, inset=.38):
        """Upper gable of a hip-and-gable: infill, bargeboards, hanging fish."""
        m, st = self.m, self.s
        X = x_sign * (self.cap - inset)
        d0 = self.A - self.cap
        side = self.sides[0]
        z = np.linspace(-(self.B - d0) - .1, self.B - d0 + .1, 25)
        top = self.f(self.B - np.abs(z)) - .16
        base = np.minimum(self.f(d0 + inset) - .05, top)
        f = np.linspace(0, 1, 5)
        P = np.stack([np.stack([0 * z + X + self.cx, base + (top - base) * q, z + self.cz], 1) for q in f], 1)
        m.grid(P, wall, np.stack([P[..., 2], P[..., 1]], -1), n=np.array([x_sign, 0, 0.]))
        self.bargeboard(x_sign, self.cap - .03, d0 - .15, board, .42)

    def bargeboard(self, x_sign, x, d0, board, h, fish=True, thick=.055):
        m = self.m
        d = np.linspace(d0, self.B, 14)
        for sg in (1, -1):
            P = np.stack([0 * d + x_sign * x + self.cx, self.f(d) - .075, sg * (self.B - d) + self.cz], 1)
            hh = h * (1 - .18 * (d - d0) / (self.B - d0))
            low = P - np.stack([0 * d, hh, 0 * d], 1)
            for k, n in ((thick / 2, x_sign), (-thick / 2, -x_sign)):
                G = np.stack([low, P], 1) + [x_sign * k, 0, 0]
                m.grid(G, board, np.stack([G[..., 2], G[..., 1]], -1)[..., ::1], n=np.array([np.sign(n) * 1., 0, 0]))
            under = np.stack([low - [thick / 2, 0, 0], low + [thick / 2, 0, 0]], 1)
            m.grid(under, board, np.stack([under[..., 2], under[..., 0]], -1), n=np.array([0, -1., 0]))
        if fish:
            y = self.f(self.B) - .075 - h * .62
            half = [(0, -1.25), (.10, -1.08), (.06, -.98), (.26, -.80), (.20, -.62), (.34, -.45), (.24, -.30), (.16, -.12), (.18, .0)]
            poly = np.array(half + [(-a, b) for a, b in half[:0:-1]]) * .55
            m.plate(poly, .045, board.tinted(1.1), o=(x_sign * (x + thick / 2 + .02) + self.cx, y, self.cz), x=(0, 0, -x_sign))

    def purlins(self, r, look, which=None, half=None, ends=0.):
        """Round purlins under the rafters, for frames that are seen."""
        m = self.m
        out = []
        for i, d in enumerate(self.f.knots):
            if which is not None and i not in which: continue
            y = self.f(d) - self.purlin_drop(i) - r
            zs = [0] if abs(self.B - d) < .05 else [self.B - d, -(self.B - d)]
            for z in zs:
                h = half(d) if callable(half) else half
                m.tube((-h - ends + self.cx, y, z + self.cz), (h + ends + self.cx, y, z + self.cz), r, r, look, n=10, seg=max(3, int(h)))
                out.append((z, y))
        return out

    def purlin_drop(self, i=0):
        return (.035 + .02 + self.s.dia * .95 + .02 + self.s.dia) if i == 0 else .035 + .03 + self.s.dia

    def inner(self, half, look=None, board=None, ends=None):
        """Rafters and boarding seen from inside, purlin to purlin."""
        m, st = self.m, self.s
        look, board = look or st.rafter, board or st.board
        K = self.f.knots
        dia = st.dia
        for side in self.sides[::2] if len(self.sides) == 4 else self.sides[:2]:
            xs = np.arange(-half + dia, half - dia * .5, dia * st.gap * 1.15)
            for i in range(len(K) - 1):
                a, b = K[i] + (.10 if i == 0 else 0), K[i + 1]
                o0, o1 = self.purlin_drop(i) - dia / 2 - .004 * (i > 0), self.purlin_drop(i + 1) - dia / 2
                A = self.pt(side, xs, np.full(len(xs), a), o0); B = self.pt(side, xs, np.full(len(xs), b), o1)
                for p, q in zip(A, B): m.tube(p, q, dia / 2, dia / 2, look, n=6, seg=1, caps=(0, 0), arc=(.5, 1.0))
                g = np.linspace(-half, half, max(3, int(half * 2 / .8)))
                P = np.stack([self.pt(side, g, np.full(len(g), d), self.purlin_drop(i if d < (a + b) / 2 else i + 1) - dia - .004) for d in np.linspace(a, b, 3)], 1)
                m.grid(P, board, np.stack(np.broadcast_arrays(g[:, None], np.linspace(a, b, 3)[None]), -1), n=self._down(P))
