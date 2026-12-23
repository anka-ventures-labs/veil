"""Carpentry, masonry and joinery that buildings share. All draw facing +Z.

Sources beside the numbers: GZ = Gongcheng Zuofa and Liang Sicheng's Qing
Structural Regulations; MBJ = Ma Bingjian on Qing carpentry; LDK = Liu Dake on
brick, tile and stone; YZFS = Yingzao Fashi (1103); photo = read off
photographs of Pingyao listed in docs/KIT.md.
"""
import numpy as np

import glyphs
from kit import PANE, SILK, Kit, paper
from looks import *
from mesh import BRICK, STONE, Look, ear, shape_of, spline, unit


# ------------------------------------------------------------------ stone
def drum(k, x, y, z, r, h=.22, look=DRUM):
    """Drum base on a square plinth stone, the common northern form (LDK)."""
    m = k.m
    a = r * 1.62
    m.box((x - a, y - .02, z - a), (x + a, y + .05, z + a), look, bevel=.012, seg=1)
    if h > .16:
        prof = [(r * 1.12, .05), (r * 1.2, .06), (r * 1.22, .075), (r * 1.36, h * .42), (r * 1.4, h * .58), (r * 1.34, h * .76), (r * 1.2, h * .9), (r * 1.18, h * .97), (r * 1.05, h), (r * .8, h)]
    else: prof = [(r * 1.4, .05), (r * 1.36, .07), (r * 1.18, h * .8), (r * 1.1, h), (r * .8, h)]
    if k.far: prof = [prof[i] for i in ((0, 3, 4, 6, 8, 9) if h > .16 else (0, 2, 3, 4))]
    m.lathe((x, y, z), prof, look, n=18 if not k.far else 12, crease=28 if not k.far else 50)
    return y + h


def column(k, x, y0, y1, z, D, look, base=.22, n=14, stone=DRUM, wear=True, solid=True):
    """Eave column, 1/100 taper (GZ). The foot is drawn rubbed and paler."""
    y = drum(k, x, y0, z, D / 2, base, stone) if base else y0
    ys = np.concatenate([[y, y + .05, y + .22, y + .6], np.linspace(y + 1.1, y1, max(2, int((y1 - y - 1) / (.7 if not k.far else 1.9)) + 1))])
    r0 = D / 2; r1 = r0 - (y1 - y) * .005
    r = np.interp(ys, [y, y + .02, y1], [r0, r0, r1])
    t = np.interp(ys, [y, y + .3, y + 1.4], [1.5, 1.25, 1.]) if wear else np.ones(len(ys))
    th = np.linspace(0, 2 * np.pi, n + 1)
    d = np.stack([np.sin(th), 0 * th, np.cos(th)], 1)
    P = np.array([x, 0, z]) + ys[:, None, None] * [0, 1, 0] + r[:, None, None] * d
    u = np.stack(np.broadcast_arrays(ys[:, None], th[None] * r0), -1) + k.m.off()
    k.m.grid(P, look, u if look.slice in (3, 18) else u[..., ::-1], n=np.broadcast_to(d, P.shape), tint=t[:, None, None] * np.ones(3))
    if solid: k.solid((x - r0 * .85, y0, z - r0 * .85), (x + r0 * .85, y1, z + r0 * .85))


def kerb(k, x0, x1, z, y, w=.34, h=.15, look=SLAB, step=1.15, face=1):
    """Edge stones laid end to end, each a hair out of line (LDK: jie tiao shi)."""
    n = max(1, int(round((x1 - x0) / step)))
    cut = np.linspace(x0, x1, n + 1); cut[1:-1] += k.rng.uniform(-.12, .12, n - 1)
    for a, b in zip(cut[:-1], cut[1:]):
        o, q = k.rng.uniform(-.004, .004), k.rng.uniform(-.004, .003)
        k.m.box((a + .003, y - h, z - (w if face > 0 else 0) + o), (b - .003, y + q, z + (0 if face > 0 else w) + o), look, bevel=.014, skip="y", ease=not k.far, seg=max(1, int((b - a) / .6)) if not k.far else 1)


def steps(k, x, z, y, w, n=None, look=SLAB, sides=True, tread=.31, y0=0.):
    """Stone stair rising to y at z, coming down toward +Z. Risers near 0.15 (LDK)."""
    h = y - y0
    n = n or max(1, int(round(h / .155)))
    rise = h / n
    for i in range(n - 1 if n > 1 else 1):
        top = y - rise * (i + 1) if n > 1 else y - rise * .5
        z0 = z + tread * i
        cuts = [-w / 2, w / 2] if w < 2.3 else [-w / 2, k.rng.uniform(-.2, .2) * w, w / 2]
        for a, b in zip(cuts[:-1], cuts[1:]):
            k.m.box((x + a + .002, top - rise - .03, z0 - .03), (x + b - .002, top + k.rng.uniform(-.003, .003), z0 + tread), look, bevel=.016, skip="y", ease=True)
    run = tread * max(1, n - 1)
    if sides and n > 2:
        for s in (-1, 1):
            c = x + s * (w / 2 + .13)
            a, b = np.array([c, y - .06, z]), np.array([c, y0 + .06, z + run + .02])
            k.m.beam(a, b, .25, .13, look, bevel=.015, ease=True)
            k.m.plate([(0, y0), (run, y0), (0, y - .1)], .22, GREY_BRICK if look is SLAB else look, o=(c - .11, 0, z), x=(0, 0, 1)) if s < 0 else \
                k.m.plate([(0, y0), (0, y - .1), (-run, y0)], .22, GREY_BRICK if look is SLAB else look, o=(c + .11, 0, z), x=(0, 0, -1))
    k.ramp(x - w / 2 - .25 * sides, x + w / 2 + .25 * sides, z + run + tread * .4, z, y0, y, under=y0 - .1)


def plinth(k, x0, x1, z0, z1, y, face=GREY_BRICK, floor=PAVING, look=SLAB, hole=None, kerbs="zZxX", rim=.34):
    """Raised floor: kerb stones round the top, courses under them, paving in."""
    m = k.m
    h = .15
    if y > h + .02:
        m.block((x0 + .02, 0 if face.slice == BRICK else 0, z0 + .02), (x1 - .02, y - h + .005, z1 - .02), face, skip="yY")
    if "Z" in kerbs: kerb(k, x0, x1, z1, y, rim, h, look)
    if "z" in kerbs: kerb(k, x0, x1, z0, y, rim, h, look, face=-1)
    with k.at(0, 0, 0, np.pi / 2):
        if "X" in kerbs: kerb(k, -z1 + rim, -z0 - rim, x1, y, rim, h, look)
        if "x" in kerbs: kerb(k, -z1 + rim, -z0 - rim, x0, y, rim, h, look, face=-1)
    m.panel((x0 + .1, y - .006, z1 - .1), (x1 - x0 - .2, 0, 0), (0, 0, -(z1 - z0 - .2)), floor, uv0=(x0, z0), cell=.7)
    k.solid((x0, -.1, z0), (x1, y, z1))


# ---------------------------------------------------------------- masonry
def wall(k, a, b, y0, top, t, out, inn=None, holes=(), cell=.7, ends=(0, 0), cap=None, solid=True, foot=None, jamb=None, arch_look=None, sill=True):
    """A wall from a to b in x z. Going +X its outer face looks +Z, going -Z it
    looks +X. holes: (s0, s1, y0, y1[, "arch"]) along the way from a."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    L = float(np.linalg.norm(b - a)); d = (b - a) / L
    n = np.array([-d[1], d[0]])
    m = k.m; inn = inn or out
    D3, N3 = np.array([d[0], 0, d[1]]), np.array([n[0], 0, n[1]])
    A3 = np.array([a[0], 0, a[1]])
    fix = top if callable(top) else (lambda s: np.full_like(np.asarray(s, float), top))
    holes = [tuple(h) for h in holes]
    ss = {0., L}; ys = {y0}
    for h in holes: ss |= {h[0], h[1]}; ys |= {h[2], h[3]}
    def fill(v, c):
        v = sorted(v); out = [v[0]]
        for p, q in zip(v[:-1], v[1:]):
            r = max(1, int(np.ceil((q - p) / c - 1e-6))); out += [p + (q - p) * i / r for i in range(1, r + 1)]
        return np.array(out)
    ss = fill(ss, cell if not callable(top) else min(cell, .35))
    T = fix(ss); low = float(T.min())
    ys.add(max(low, max(ys)))
    ys = fill(ys, cell)
    base = ys[-1]
    extra = 0 if np.ptp(T) < 1e-4 else max(2, int(np.ceil((T.max() - base) / cell)))
    H = [np.full(len(ss), y) for y in ys] + [base + (T - base) * i / extra for i in range(1, extra + 1)]
    H = np.stack(H, 1)
    S = np.broadcast_to(ss[:, None], H.shape)
    sm = (ss[:-1] + ss[1:]) / 2; ym = np.concatenate([(ys[:-1] + ys[1:]) / 2, np.full(extra, 1e9)])
    keep = np.ones((len(ss) - 1, H.shape[1] - 1), bool)
    for h in holes: keep &= ~((sm[:, None] > h[0]) & (sm[:, None] < h[1]) & (ym[None] > h[2]) & (ym[None] < h[3]))
    u0 = float(a @ d)
    for sg, look in ((1, out), (-1, inn)):
        P = A3 + S[..., None] * D3 + H[..., None] * [0, 1, 0] + N3 * (sg * t / 2)
        m.grid(P, look, np.stack([(S + u0) * sg, H], -1), n=N3 * sg, keep=keep)
    for e, want in enumerate(ends):
        if want:
            s = L if e else 0.
            o = A3 + D3 * s + N3 * (t / 2 if e else -t / 2) + [0, y0, 0]
            m.panel(o, -N3 * t if e else N3 * t, (0, float(T[-1 if e else 0]) - y0, 0), out, cell, uv0=(0, y0))
    if cap: 
        P = np.stack([A3 + ss[:, None] * D3 + T[:, None] * [0, 1, 0] + N3 * q for q in (t / 2, -t / 2)], 1)
        m.grid(P, cap, np.stack([np.stack([ss, 0 * ss], 1), np.stack([ss, 0 * ss + t], 1)], 1), n=np.array([0, 1., 0]))
    for h in holes:
        s0, s1, ya, yb = h[:4]
        jb = jamb or out
        arch = len(h) > 4
        r = (s1 - s0) / 2; spring = yb - r if arch else yb
        def q(s, y, w): return A3 + D3 * s + N3 * w + np.array([0, y, 0])
        m.panel(q(s0, ya, t / 2), -N3 * t, (0, spring - ya, 0), jb, cell, uv0=(0, ya))
        m.panel(q(s1, ya, -t / 2), N3 * t, (0, spring - ya, 0), jb, cell, uv0=(0, ya))
        if ya > y0 + .01 and sill: m.panel(q(s0, ya, t / 2), D3 * (s1 - s0), -N3 * t, jb, cell)
        if not arch: m.panel(q(s0, yb, -t / 2), D3 * (s1 - s0), N3 * t, jb, cell)
        else:
            th = np.linspace(np.pi, 0, 21)
            cs, sn = np.cos(th), np.sin(th)
            c = (s0 + s1) / 2
            w = np.linspace(-t / 2, t / 2, max(2, int(t / cell) + 2))
            P = np.stack([[q(c + r * x, spring + r * y, v) for v in w] for x, y in zip(cs, sn)])
            nn = np.stack([-(cs[:, None] * D3 + sn[:, None] * np.array([0, 1, 0]))] * len(w), 1)
            m.grid(P, jb, np.stack(np.broadcast_arrays(w[None], (th * r)[:, None]), -1), n=nn)
            for sg, look in ((1, out), (-1, inn)):
                P = np.stack([np.stack([q(c + r * x, spring + r * y, sg * t / 2), q(c + r * x, yb, sg * t / 2)]) for x, y in zip(cs, sn)])
                uv = np.stack([np.array([[(c + r * x + u0) * sg, spring + r * y], [(c + r * x + u0) * sg, yb]]) for x, y in zip(cs, sn)])
                m.grid(P, look, uv, n=N3 * sg)
                # Rings of brick on edge round the arch, proud of the wall.
                ra = r
                for i in range(2):
                    rb = ra + (.27 if i == 0 else .07); pr = .02 + .02 * i
                    f = np.array([ra, rb])
                    P = np.stack([[q(c + v * x, spring + v * y, sg * (t / 2 + pr)) for v in f] for x, y in zip(cs, sn)])
                    al = (arch_look or out) if i == 0 else CUT_BRICK
                    m.grid(P, al, np.stack(np.broadcast_arrays(f[None], (th * (r + .15))[:, None]), -1), n=N3 * sg)
                    for v, si in ((rb, 1), (ra, -1)):
                        P = np.stack([[q(c + v * x, spring + v * y, sg * (t / 2 + e)) for e in (0, pr)] for x, y in zip(cs, sn)])
                        m.grid(P, al, np.stack(np.broadcast_arrays(np.array([0, pr])[None], (th * v)[:, None]), -1),
                               n=np.stack([si * (cs[:, None] * D3 + sn[:, None] * np.array([0, 1, 0]))] * 2, 1))
                    ra = rb
    if foot:                                          # stouter lower courses with a cut-stone cap
        h, pr, look = foot
        cuts = [(0, L)]
        for o in holes:
            if o[2] < h: cuts = [c for p, q_ in cuts for c in ((p, min(q_, o[0])), (max(p, o[1]), q_)) if c[1] - c[0] > .05]
        for p, q_ in cuts:
            for sg in (1, -1) if foot[1] > 0 else (1,):
                if sg < 0 and inn is not out: continue
                o = A3 + D3 * (p if sg > 0 else q_) + N3 * sg * (t / 2 + pr) + [0, y0, 0]
                m.panel(o, D3 * (q_ - p) * sg, (0, h - y0 - .06, 0), look, cell, uv0=((p + u0) * sg, y0))
                c0, c1 = (A3 + D3 * s + N3 * sg * (t / 2 + pr / 2 - .03) + [0, h - .03, 0] for s in (p, q_))
                m.beam(c0, c1, .06 + pr + .02, .06, SLAB, bevel=.012, skip="d")
    if solid and callable(top) and not holes:          # a gable: one five-sided slab
        i = int(np.argmax(T))
        q = [(0, y0), (L, y0), (L, float(T[-1])), (ss[i], float(T[i])), (0, float(T[0]))]
        if 0 < i < len(ss) - 1:
            k.hull(*[np.array([[*(a + d * s + n * w)[:1], y, (a + d * s + n * w)[1]] for s, y in q]) for w in (-t / 2, t / 2)])
            solid = False
    if solid:
        cuts = sorted({0., L} | {v for h in holes for v in h[:2]})
        for p, q_ in zip(cuts[:-1], cuts[1:]):
            over = [h for h in holes if h[0] <= p + 1e-6 and h[1] >= q_ - 1e-6]
            spans = [(y0, None)] if not over else ([(y0, over[0][2])] if over[0][2] > y0 + .02 else []) + [(over[0][3], None)]
            corner = np.array([[a + d * s + n * w for s, w in ((p, t / 2), (q_, t / 2), (q_, -t / 2), (p, -t / 2))]])[0]
            for ya, yb in spans:
                if yb is None:
                    if callable(top):
                        c = np.linspace(p, q_, 5 if q_ - p > 3 else 3)
                        for c0, c1 in zip(c[:-1], c[1:]):
                            co = np.array([a + d * s + n * w for s, w in ((c0, t / 2), (c1, t / 2), (c1, -t / 2), (c0, -t / 2))])
                            t0, t1 = float(fix(np.array([c0]))[0]), float(fix(np.array([c1]))[0])
                            k.prism(co, ya, [t0, t1, t1, t0])
                    elif top > ya + .02: k.prism(corner, ya, top)
                else: k.prism(corner, ya, yb)


def corbels(k, x0, x1, z, y0, y1, reach, look=GREY_BRICK, n=8):
    """Head of a gable pier: courses stepping out to carry the eave (LDK: pan tou; photo)."""
    h = (y1 - y0) / n
    for i in range(n):
        out = reach * ((i + 1) / n) ** 1.05
        thin = i in (0, 3)
        k.m.block((x0 - (.012 if thin else 0), y0 + h * i, z - .4), (x1 + (.012 if thin else 0), y0 + h * (i + 1) - .006, z + out), CUT_BRICK.tinted(.9 + .1 * k.rng.random()), skip="z", cell=.5)


def raking(k, roof, x, sign, z0=None, drop=.13, look=CUT_BRICK, courses=((.055, .30, .0), (.09, .055, .30), (.06, .05, .36))):
    """Brick bargeboard of a hard gable and the two thin courses under it. Each
    course: how far proud, how tall, how far below the tiles (LDK: bo feng, ba yan)."""
    B = roof.B
    d = np.linspace(.12 if z0 is None else z0, B, 20)
    f = roof.f(d) + roof.rise
    z = np.concatenate([B - d, -(B - d[::-1])[1:]]) + roof.cz
    y = np.concatenate([f, f[::-1][1:]])
    for proud, h, below in courses:
        prof = np.array([(-.05, -h), (proud, -h), (proud, 0), (-.05, 0)])
        P = np.stack([0 * z + x, y - drop - below, z], 1)
        if sign > 0: P = P[::-1]
        # Going toward -Z the right hand is +X, so the profile's side is out.
        P = P[::-1] if sign < 0 and P[0, 2] > P[-1, 2] else P
        cut = 34 if h > .2 else 24
        k.m.sweep(P, prof, look, tint=np.exp(k.rng.normal(0, .05, len(P)))[:, None, None] * np.ones(3), caps=(1, 1))


# ---------------------------------------------------------------- joinery
def bars(k, segs, look, wide=.016, deep=.022, z=0., back=False):
    """Lattice bars given as (x0, y0, x1, y1) in the leaf's own plane."""
    q = np.asarray(segs, float).reshape(-1, 4)
    if not len(q): return
    a, b = q[:, :2], q[:, 2:]
    d = b - a; L = np.linalg.norm(d, axis=1, keepdims=True); d = d / L
    n = np.stack([-d[:, 1], d[:, 0]], 1) * wide / 2
    j = k.rng.normal(0, .0008, (len(q), 1))
    def P(e, s, w): return np.concatenate([(a if e == 0 else b) + n * s, np.full((len(q), 1), w) + j], 1)
    f, r = z + deep, z
    faces = [((0, -1, f), (1, -1, f), (1, 1, f), (0, 1, f), (0, 0, 1)), ((0, 1, f), (1, 1, f), (1, 1, r), (0, 1, r), None), ((0, -1, r), (1, -1, r), (1, -1, f), (0, -1, f), None)]
    if back: faces.append(((0, 1, r), (1, 1, r), (1, -1, r), (0, -1, r), (0, 0, -1)))
    p, nn, uv, tri = [], [], [], []
    base = 0
    for i, (c0, c1, c2, c3, nrm) in enumerate(faces):
        p += [P(*c) for c in (c0, c1, c2, c3)]
        if nrm is None: v = np.concatenate([n / (wide / 2) * (1 if i == 1 else -1), np.zeros((len(q), 1))], 1)
        else: v = np.broadcast_to(np.array(nrm, float), (len(q), 3))
        nn += [v] * 4
        off = k.rng.uniform(0, 5, (len(q), 2))
        t = wide if nrm is not None else deep
        for u, w in ((0, 0), (1, 0), (1, 1), (0, 1)):
            g = np.concatenate([L * u, np.full_like(L, t * w)], 1) + off
            uv.append(g if look.slice in (3, 18) else g[:, ::-1])
    p, nn, uv = (np.concatenate(v) for v in (p, nn, uv))
    N = len(q); i = np.arange(N)
    for f_ in range(len(faces)):
        o = f_ * 4 * N
        tri += [np.stack([o + i, o + N + i, o + 2 * N + i], 1), np.stack([o + i, o + 2 * N + i, o + 3 * N + i], 1)]
    k.m.add(p, nn, uv, np.concatenate(tri), look, np.tile(np.exp(k.rng.normal(0, .08, N)), 4 * len(faces))[:, None] * np.ones(3))


def lattice(kind, x0, y0, x1, y1, rng=None):
    """Patterns named as in Qing joinery (MBJ), as bar segments filling a rectangle."""
    w, h = x1 - x0, y1 - y0
    out = []
    def H(y, a=x0, b=x1): out.append((a, y, b, y))
    def V(x, a=y0, b=y1): out.append((x, a, x, b))
    if kind == "plain":
        for i in range(1, max(2, int(round(w / .16)))): V(x0 + w * i / max(2, int(round(w / .16))))
    elif kind == "bars":                                # close uprights tied by three groups of rails
        n = max(3, int(round(w / .062)))
        for i in range(1, n): V(x0 + w * i / n)
        for c in (.12, .5, .88):
            for j in (-1, 0, 1):
                y = y0 + h * c + j * .055
                if y0 < y < y1: H(y)
    elif kind == "grid":
        n, r = max(2, int(round(w / .095))), max(2, int(round(h / .095)))
        for i in range(1, n): V(x0 + w * i / n)
        for i in range(1, r): H(y0 + h * i / r)
    elif kind == "step":                              # bu bu jin: frames within frames, tied by short bars
        s = min(.10, w / 5.2, h / 4.2); X, Y = (x0 + x1) / 2, (y0 + y1) / 2
        def ring(i): return x0 + i * s, y0 + i * s * 1.15, x1 - i * s, y1 - i * s * 1.15
        n = 1
        while ring(n + 1)[2] - ring(n + 1)[0] > s * .8 and ring(n + 1)[3] - ring(n + 1)[1] > s * .8 and n < 3: n += 1
        for i in range(1, n + 1):
            a, b, c, d = ring(i); p, q, r, t = ring(i - 1)
            H(b, a, c); H(d, a, c); V(a, b, d); V(c, b, d)
            f = (.5,) if i % 2 == 0 or w < .45 else (.27, .73)
            for g in f: V(a + (c - a) * g, q, b); V(a + (c - a) * g, d, t)
            m = max(1, int(round((d - b) / .34)))
            for j in range(m):
                g = (j + .5) / m if i % 2 else (j + .5) / m
                H(b + (d - b) * g, p, a); H(b + (d - b) * g, c, r)
        a, b, c, d = ring(n)
        m = max(1, int(round((d - b) / .20)))
        for j in range(1, m): H(b + (d - b) * j / m, a, c)
    elif kind == "lantern":                           # a quiet field held by a border of short bars
        c = min(.13, w * .24)
        a, b, p, q = x0 + c, x1 - c, y0 + c * 1.25, y1 - c * 1.25
        H(p); H(q); V(a); V(b)
        for f in (.33, .67): V(x0 + w * f, y0, p); V(x0 + w * f, q, y1)
        r = max(3, int(round((q - p) / .19)))
        for i in range(1, r):
            y = p + (q - p) * i / r
            H(y, x0, a); H(y, b, x1)
        if q - p > .5:
            my = (p + q) / 2
            H(my + .075, a, b); H(my - .075, a, b); V((a + b) / 2, my - .075, my + .075)
        if w > .7: V((a + b) / 2, p, q)
    elif kind == "fret":                              # hooked frets round a middle opening (photo)
        c = .10
        nx, ny = max(3, int(round(w / c))), max(3, int(round(h / c)))
        gx, gy = np.linspace(x0, x1, nx + 1), np.linspace(y0, y1, ny + 1)
        for i in range(1, nx):
            for j in range(ny):
                if (i + j * 2) % 3 != 0: V(gx[i], gy[j], gy[j + 1])
        for j in range(1, ny):
            for i in range(nx):
                if (i * 2 + j) % 3 != 1: H(gy[j], gx[i], gx[i + 1])
    elif kind == "diamond":
        s = .125 if w * h < 1.1 else .16
        n = int((w + h) / s) + 1
        for sg in (1, -1):
            for i in range(n + 1):
                c = i * s
                pts = []
                xa, ya = max(0, c - h), min(c, h); xb, yb = min(c, w), max(0, c - w)
                if xb - xa < .02: continue
                if sg > 0: out.append((x0 + xa, y0 + ya, x0 + xb, y0 + yb))
                else: out.append((x1 - xa, y0 + ya, x1 - xb, y0 + yb))
    elif kind == "turtle":                            # squares cut across the corners
        n, r = max(2, int(round(w / .26))), max(2, int(round(h / .26)))
        sx, sy = w / n, h / r
        for i in range(n + 1):
            for j in range(r + 1):
                X, Y, c = x0 + i * sx, y0 + j * sy, .3
                for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
                    p, q = (X + a * c * sx, Y), (X, Y + b * c * sy)
                    if x0 - 1e-6 <= p[0] <= x1 + 1e-6 and y0 - 1e-6 <= q[1] <= y1 + 1e-6: out.append((*p, *q))
                if i < n and 0 < j < r: out.append((X + c * sx, Y, X + sx - c * sx, Y))
                if j < r and 0 < i < n: out.append((X, Y + c * sy, X, Y + sy - c * sy))
    return out


def pane(k, x0, y0, x1, y1, z, back=True, tone=0.):
    seed = k.rng.random()
    for s in (1, -1) if back else (1,):
        k.m.panel((x0 if s > 0 else x1, y0, z), ((x1 - x0) * s, 0, 0), (0, y1 - y0, 0), paper(seed, PANE, tone), cell=.6, uv0=(x0, y0))


def leaf(k, w, h, kind, look, skirt=.42, thick=.055, both=None, bar=None, trim=None, glow=True):
    """A screen leaf: stiles and rails, lattice before paper above, raised
    panels below. 0..w across, back at z 0. Upper part 6 of 10 (GZ)."""
    m = k.m; s = min(.062, w * .13); b = .005 if not k.far else 0
    both = k.open if both is None else both           # seen from inside as well
    bar = bar or look; trim = trim or look
    m.box((0, 0, 0), (s, h, thick), look, bevel=b, skip="yY" if both else "yYz", ease=False)
    m.box((w - s, 0, 0), (w, h, thick), look, bevel=b, skip="yY" if both else "yYz", ease=False)
    ys = [0, h] if not skirt else [0, h * skirt * .78, h * skirt, h]
    for i, y in enumerate(ys):
        a = y if i == 0 else y - s if i == len(ys) - 1 else y - s / 2
        m.box((s, a, .004), (w - s, a + s, thick - .003), look, bevel=b, skip="xX" if both else "xXz", ease=False)
    def raised(y0, y1):
        for sg in (1, -1) if both else (1,):
            z = thick * .5 + sg * thick * .12
            m.panel((s if sg > 0 else w - s, y0, z), ((w - 2 * s) * sg, 0, 0), (0, y1 - y0, 0), look, turn=look.slice == 5)
            a, q = min(.045, (y1 - y0) * .2), thick * .16
            if y1 - y0 < .07 or k.far: continue
            lo = [(s + a, y0 + a), (w - s - a, y0 + a), (w - s - a, y1 - a), (s + a, y1 - a)]
            c = min(.03, (y1 - y0) * .12)
            hi = [(s + a + c, y0 + a + c), (w - s - a - c, y0 + a + c), (w - s - a - c, y1 - a - c), (s + a + c, y1 - a - c)]
            for i in range(4):
                A, B, C, D = lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]
                P = np.array([[(*A, z), (*D, z + sg * q)], [(*B, z), (*C, z + sg * q)]])
                m.grid(P, trim, P[..., :2], n=unit(np.array([(D[0] + C[0]) / 2 - (A[0] + B[0]) / 2, (D[1] + C[1]) / 2 - (A[1] + B[1]) / 2, 0]) * -.6 + [0, 0, sg * c]))
            o = np.array([hi[0][0] if sg > 0 else hi[1][0], hi[0][1], z + sg * q])
            m.panel(o, ((hi[1][0] - hi[0][0]) * sg, 0, 0), (0, hi[3][1] - hi[0][1], 0), look, turn=look.slice == 5)
    y0 = s
    if skirt:
        raised(s, h * skirt * .78 - s / 2); raised(h * skirt * .78 + s / 2, h * skirt - s / 2)
        y0 = h * skirt + s / 2
    bars(k, lattice(kind, s, y0, w - s, h - s), bar, z=thick * .42)
    if glow: pane(k, s, y0, w - s, h - s, thick * .40, both)
    else: pass


def plank_leaf(k, w, h, side, look=DOOR, thick=.055, studs=0, ring=True, metal=IRON, boards=None):
    """A plank door leaf hung at x 0: boards, ledges behind, ring or studs before."""
    m = k.m; s = side
    n = boards or max(2, int(round(w / .22)))
    cut = np.linspace(0, w, n + 1)
    for a, b in zip(cut[:-1], cut[1:]):
        m.box((s * (a + .0015), .012, 0), (s * (b - .0015), h, thick + k.rng.uniform(-.002, .002)), look, bevel=.004, ease=False, axis=1, tint=np.full(3, np.exp(k.rng.normal(0, .12))))
    for y in (.16, .5, .84): m.box((s * .03, h * y - .04, -.03), (s * (w - .03), h * y + .04, .001), look, bevel=.004, skip="Z")
    if studs:
        shape = shape_of(lambda q: q.lathe((0, 0, 0), [(.036, 0), (.026, .020), (0, .028)], look, n=6, crease=80))
        turn = np.array([[1, 0, 0], [0, 0, -1.], [0, 1, 0]])
        M = []
        rows = max(3, int(h / (w / studs) * .82))
        for i in range(studs):
            for j in range(rows): M.append(np.concatenate([turn, [[s * w * (i + .5) / studs], [h * (j + .7) / (rows + .4)], [thick]]], 1))
        m.stamp(shape, np.array(M), metal)
    if ring:
        c = np.array([s * (w - .11), min(1.15, h * .5), thick])
        with m.at(m=np.array([[1, 0, 0, c[0]], [0, 0, -1, c[1]], [0, 1, 0, c[2]], [0, 0, 0, 1.]]).copy()):
            m.lathe((0, 0, 0), [(.062, -.002), (.060, .006), (.040, .010), (.030, .024), (.012, .032), (0, .033)], metal, n=12)
        t = np.linspace(0, 2 * np.pi, 15)
        P = np.stack([c[0] + .048 * np.sin(t), c[1] - .045 - .048 * np.cos(t) * 1 + 0, c[2] + .022 + .006 * np.cos(t)], 1)
        m.sweep(P, [(np.cos(a) * .006, np.sin(a) * .006) for a in np.linspace(0, 2 * np.pi, 6)[:-1]], metal, up=(0, 0, 1), smooth=True, caps=(0, 0))


def boarding(k, x0, x1, y0, y1, z, look=DOOR, wide=.27, gone=(), thick=.035):
    """Removable shop boards standing in a grooved sill (photo)."""
    n = max(1, int(round((x1 - x0) / wide)))
    e = np.linspace(x0, x1, n + 1)
    for i, (a, b) in enumerate(zip(e[:-1], e[1:])):
        if i in gone: continue
        o = k.rng.uniform(-.006, .006)
        k.m.box((a + .002, y0, z - thick / 2 + o), (b - .002, y1, z + thick / 2 + o), look, bevel=.005, skip="yY", ease=False, axis=1, tint=np.full(3, np.exp(k.rng.normal(0, .16))))


def post(k, x, y0, y1, z, w, look, d=None, solid=False, **more):
    d = d or w
    k.m.box((x - w / 2, y0, z - d / 2), (x + w / 2, y1, z + d / 2), look, bevel=.008 if not k.far else 0, skip="yY", ease=False, axis=1, **more)
    if solid: k.solid((x - w / 2, y0, z - d / 2), (x + w / 2, y1, z + d / 2))


def rail(k, x0, x1, y, z, h, d, look, bevel=.008, **more):
    k.m.box((x0, y, z - d / 2), (x1, y + h, z + d / 2), look, bevel=bevel if not k.far else 0, skip="xX", ease=False, axis=0, **more)


def apron(k, x0, x1, y1, z, look, drop=.30, depth=.03, kind=None, wide=.02):
    """Hanging fretwork under an architrave (MBJ: dao gua mei zi)."""
    segs = []
    n = max(3, int(round((x1 - x0) / .22)))
    if n % 2 == 0: n += 1
    e = np.linspace(x0, x1, n + 1)
    a, b = y1 - drop * .5, y1 - drop
    segs += [(x0, a, x1, a)]
    for i in range(n):
        mid = abs(i - (n - 1) / 2) / ((n - 1) / 2 + 1e-9)
        low = y1 - drop * (.72 + .5 * mid ** 2)
        segs += [(e[i], low, e[i + 1], low), (e[i], y1, e[i], low)]
        if i % 2: segs.append(((e[i] + e[i + 1]) / 2, y1, (e[i] + e[i + 1]) / 2, a))
        else: segs += [(e[i] + .05, a, e[i] + .05, low), (e[i + 1] - .05, a, e[i + 1] - .05, low)]
    segs.append((x1, y1, x1, y1 - drop * 1.22))
    bars(k, segs, look, wide, depth, z - depth / 2, True)


def spandrel(k, x, y, z, s, w, h, look, thick=.06, trim=None):
    """Bracket board in the angle of column and beam (MBJ: que ti), a quarter of the bay."""
    top = [(0, 0), (w, 0), (w, -h * .16), (w * .90, -h * .30), (w * .80, -h * .22), (w * .70, -h * .40), (w * .56, -h * .36), (w * .50, -h * .58), (w * .34, -h * .55), (w * .28, -h * .80), (w * .14, -h * .82), (w * .08, -h), (0, -h)]
    poly = np.array(top)[::-1]
    X = (s, 0, 0)
    k.m.plate(poly, thick, look, o=(x, y, z + s * thick / 2), x=X, grain=0)
    inner = (poly - [w * .06, -h * .08]) * [.62, .62] + [w * .10, -h * .10]
    for q in (1, -1):
        if q > 0: k.m.plate(inner, .012, trim or look, o=(x, y, z + s * (thick / 2 + .010)), x=X, back=True)
        else: k.m.plate(inner, .012, trim or look, o=(x, y, z - s * (thick / 2 - .002)), x=X, back=True)


def sign(k, x, y, z, w, h, text, ground=INK, ink=GOLD, tilt=.22, frame_look=None, upright=False):
    """Name board leaning out from the beam, read right to left. Cut characters."""
    m = k.m; f = frame_look or ink
    c, s = np.cos(tilt), np.sin(tilt)
    with m.at(m=np.array([[1, 0, 0, x], [0, c, -s, y], [0, s, c, z], [0, 0, 0, 1.]])):
        m.box((-w / 2, -h / 2, -.025), (w / 2, h / 2, .012), ground, bevel=.005, ease=False)
        e = .05
        for a, b in (((-w / 2 - .01, -h / 2 - .01), (w / 2 + .01, -h / 2 + e)), ((-w / 2 - .01, h / 2 - e), (w / 2 + .01, h / 2 + .01)),
                     ((-w / 2 - .01, -h / 2 + e), (-w / 2 + e, h / 2 - e)), ((w / 2 - e, -h / 2 + e), (w / 2 + .01, h / 2 - e))):
            m.box((*a, -.03), (*b, .034), f, bevel=.012, skip="z", ease=False)
        n = len(text)
        for i, ch in enumerate(text):
            if upright: size = min(w * .78, (h - .2) / n * .92); o = (0, h / 2 - .1 - (h - .2) * (i + .5) / n)
            else: size = min(h * .74, (w - .2) / n * .92); o = (w / 2 - .1 - (w - .2) * (i + .5) / n, 0)
            for q in glyphs.outlines(ch):
                m.plate(q * size, .007, ink, o=(o[0], o[1], .0185), back=False)
    if not upright:
        for sx in (-1, 1):                            # irons holding it off the wall
            m.tube((x + sx * w * .36, y + h * .45 * c, z + h * .45 * s), (x + sx * w * .36, y + h * .62, z - .10), .009, .009, IRON, n=5, seg=1)


def banner(k, x, y, z, w, h, text, col, ink=CREAM, yaw=0., pole=.9):
    """Cloth shop sign hung from a bracket pole."""
    m = k.m
    with k.at(x, y, z, yaw):
        m.tube((0, 0, 0), (0, .04, pole), .016, .012, DARK, n=6, seg=1)
        cz = pole * .55
        m.tube((0, -.03, cz - w / 2 - .03), (0, -.03, cz + w / 2 + .03), .010, .010, DARK, n=6, seg=1)
        j, i = np.meshgrid(np.linspace(0, 1, 13), np.linspace(0, 1, 9), indexing="ij")
        ph = k.rng.uniform(0, 6)
        X = .018 * np.sin(i * 5 + ph + j * 2) * (.25 + j) + .02 * j * np.sin(j * 4 + ph)
        P = np.stack([X, -.035 - j * h, cz + (i - .5) * w], -1)
        m.grid(P, cloth(*col), np.stack([i * w, j * h], -1)); m.grid(P, cloth(*col), np.stack([i * w, j * h], -1), flip=True)
        size = min(w * .8, h / len(text) * .8)
        for n, ch in enumerate(text):
            for q in glyphs.outlines(ch):
                for sg in (1, -1):
                    yy = -.035 - h * (n + .5) / len(text)
                    f = (yy + .035) / -h
                    dx = .018 * np.sin(2.5 + ph + f * 2) * (.25 + f) + .02 * f * np.sin(f * 4 + ph)
                    m.plate(q * size, .001, cloth(*ink.tint), o=(sg * .011 + dx, yy, cz), x=(0, 0, -sg), back=False, rim=False)


def lantern(k, x, y, z, r=.20, h=.42, kind="red", drop=.35):
    """Paper lantern: ribs, caps, tassel. y is where it hangs from. The light sits at its middle."""
    m = k.m; seed = k.rng.random()
    top = y - drop; cy = top - h / 2
    m.tube((x, y, z), (x, top + .03, z), .006, .006, IRON, n=4, seg=1, caps=(0, 0))
    if kind == "red":
        t = np.linspace(-1, 1, 9)
        prof = np.stack([r * (.55 + .45 * np.sqrt(np.clip(1 - np.abs(t) ** 2.6, 0, 1))), t * h / 2 * .92], 1)
        m.lathe((x, cy, z), prof, paper(seed, SILK), n=14, crease=80)
        for i in range(14):
            a = 2 * np.pi * i / 14
            P = np.stack([x + (prof[:, 0] + .002) * np.sin(a), cy + prof[:, 1], z + (prof[:, 0] + .002) * np.cos(a)], 1)[::2]
            m.sweep(P, [(-.0025, 0), (.0025, 0), (0, .003)], SPLIT, up=(np.sin(a), 0, np.cos(a)), caps=(0, 0))
        for s in (-1, 1):
            m.lathe((x, cy + s * h * .47, z), [(r * .52, -.02), (r * .56, -.018), (r * .56, .018), (r * .52, .02), (0, .02)] if s > 0 else [(0, -.02), (r * .52, -.02), (r * .56, -.018), (r * .56, .018), (r * .52, .02)], BLACK, n=12)
    else:                                             # hexagonal palace lantern, glazed with paper
        for i in range(6):
            a, b = 2 * np.pi * i / 6, 2 * np.pi * (i + 1) / 6
            p0, p1 = (np.array([x + r * np.sin(q), cy, z + r * np.cos(q)]) for q in (a, b))
            m.beam(p0 - [0, h * .52, 0], p0 + [0, h * .52, 0], .016, .016, OXBLOOD, up=(np.sin(a), 0, np.cos(a)), seg=1)
            for s in (-1, -.38, .38, 1): m.beam(p0 + [0, s * h * .47, 0], p1 + [0, s * h * .47, 0], .014, .016, OXBLOOD, seg=1, caps=(0, 0))
            n = unit(p0 + p1 - 2 * np.array([x, cy, z]))
            m.panel(p0 * .97 + np.array([x, cy, z]) * .03 - [0, h * .46, 0], (p1 - p0) * .97, (0, h * .92, 0), paper(seed, PANE, .5), cell=.5)
            o = p0 + [0, h * .52, 0]                  # horned crown
            out = np.array([np.sin(a), 0, np.cos(a)])
            m.sweep(np.array([o - out * .02, o + out * .05 + [0, .015, 0], o + out * .085 + [0, .06, 0]]), [(-.008, -.02), (.008, -.02), (.008, .02), (-.008, .02)], OXBLOOD, scale=[1, .8, .3])
        m.lathe((x, cy + h * .52, z), [(r * 1.02, 0), (r * 1.02, .02), (r * .4, .05), (.02, .07), (0, .07)], BLACK, n=6, crease=20)
        m.lathe((x, cy - h * .54, z), [(0, 0), (r * .98, 0), (r * .98, .02), (0, .02)], BLACK, n=6, crease=20)
    m.tube((x, cy - h * .5, z), (x, cy - h * .5 - .16, z), .008, .016, cloth(.45, .05, .03), n=6, seg=1, caps=(0, 0))
    k.lanterns.append(k.spot((x, cy, z)))


def baluster_rail(k, x0, x1, y, z, h, look, kind="step", post_w=.10, posts=(1, 1), bar=None, solid=True, trim=None):
    """Timber railing (GZ: xun zhang lan gan): newels, hand rail, lattice panel, foot rail."""
    for s, x in zip(posts, (x0, x1)):
        if s:
            post(k, x, y, y + h + .12, z, post_w, look)
            if not k.far: k.m.lathe((x, y + h + .12, z), [(post_w * .5, 0), (post_w * .56, .012), (post_w * .30, .03), (post_w * .46, .07), (post_w * .34, .11), (0, .13)], trim or look, n=8)
    k.m.tube((x0, y + h, z), (x1, y + h, z), .034, .034, look, n=8, caps=(0, 0))
    a, b = x0 + post_w / 2, x1 - post_w / 2
    rail(k, a, b, y + h * .68, z, .05, .05, look); rail(k, a, b, y + .08, z, .05, .055, look)
    n = max(1, int(round((b - a) / .9))); e = np.linspace(a, b, n + 1)
    for x in e[1:-1]: post(k, x, y + .02, y + h - .02, z, .05, look)
    for p, q in zip(e[:-1], e[1:]):
        bars(k, lattice(kind, p + .02, y + .13, q - .02, y + h * .68), bar or look, wide=.024, deep=.026, z=z - .013, back=True)
        c = (p + q) / 2
        if not k.far: k.m.lathe((c, y + h * .68 + .05, z), [(.020, 0), (.040, .03), (.048, h * .32 - .12), (.02, h * .32 - .08)], trim or look, n=8, crease=60)
    if solid: k.solid((x0, y, z - .05), (x1, y + h, z + .05))


def stone_rail(k, a, b, y, look=MARBLE, h=.95, step=1.55, ends=(1, 1), drop=None, solid=True, plain=False):
    """White stone balustrade (GZ, LDK): square posts with cloud heads, a slab
    pierced under a vase. a, b in x z. drop: height lost from a to b."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    L = np.linalg.norm(b - a); n = max(1, int(round(L / step)))
    yaw = np.arctan2(-(b - a)[1], (b - a)[0])
    drop = drop or 0.
    m = k.m; pw = .19
    for i in range(n + 1):
        if (i == 0 and not ends[0]) or (i == n and not ends[1]): continue
        p = a + (b - a) * i / n; yy = y - drop * i / n
        with k.at(p[0], yy, p[1], yaw):
            m.box((-pw / 2, 0, -pw / 2), (pw / 2, h, pw / 2), look, bevel=.012 if not plain else 0, skip="y", ease=False, seg=2 if not plain else 1)
            if plain: m.lathe((0, h, 0), [(.075, 0), (.05, .035), (.092, .07), (.090, .24), (.05, .31), (0, .325)], look, n=7, crease=60); continue
            m.lathe((0, h, 0), [(.07, 0), (.075, .02), (.055, .035), (.088, .06), (.092, .20), (.085, .26), (.05, .31), (0, .325)], look, n=10, crease=50)
            for r in (.12, .17, .22):
                m.lathe((0, h, 0), [(.0915, r - .008), (.099, r), (.0915, r + .008)], look, n=10, crease=80)
    for i in range(n):
        p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
        ya, yb = y - drop * i / n, y - drop * (i + 1) / n
        W = L / n - pw
        sl = (yb - ya) / W if W else 0
        c = (p + q) / 2
        sh = np.eye(4); cs, sn = np.cos(yaw), np.sin(yaw)
        sh[:3, :3] = np.array([[cs, 0, sn], [0, 1, 0], [-sn, 0, cs]]) @ np.array([[1, 0, 0], [sl, 1, 0], [0, 0, 1.]])
        sh[:3, 3] = (c[0], (ya + yb) / 2, c[1])
        with m.at(m=sh):
            m.box((-W / 2, .0, -.055), (W / 2, .10, .055), look, bevel=.01 if not plain else 0, skip="xXy", ease=False, seg=None if not plain else 1)
            m.box((-W / 2, .10, -.035), (W / 2, h * .56, .035), look, skip="xXyY", seg=2)
            for s in (1, -1) if not plain else ():    # sunk panel edge
                x0, x1, y0, y1 = -W / 2 + .07, W / 2 - .07, .16, h * .50
                for (g, u), (v, w) in (((x0, y0), (x1, y0 + .02)), ((x0, y1 - .02), (x1, y1)), ((x0, y0), (x0 + .02, y1)), ((x1 - .02, y0), (x1, y1))):
                    m.box((g, u, s * .034), (v, w, s * .044), look, skip="z" if s > 0 else "Z", seg=1)
            m.box((-W / 2, h * .56, -.05), (W / 2, h * .62, .05), look, bevel=.012 if not plain else 0, skip="xX", ease=False, seg=None if not plain else 1)
            for x in ((-.25, .25) if plain else (-.25, 0, .25) if W > 1.2 else (0,)):
                m.lathe((x * W, h * .62, 0), [(.03, 0), (.05, .03), (.062, .08), (.045, h * .20 - .03), (.06, h * .20)], look, n=8 if not plain else 6, crease=60)
            m.tube((-W / 2, h * .87, 0), (W / 2, h * .87, 0), .055, .055, look, n=8 if not plain else 6, seg=1, caps=(0, 0))
    if solid:
        d = unit(b - a); w = np.array([-d[1], d[0]]) * .08
        lo = np.array([(*(p + s * w),) for p, s in ((a, 1), (b, 1), (b, -1), (a, -1))])
        k.hull(np.stack([lo[:, 0], [y - .05, y - drop - .05, y - drop - .05, y - .05], lo[:, 1]], 1), np.stack([lo[:, 0], [y + h, y - drop + h, y - drop + h, y + h], lo[:, 1]], 1))


# --------------------------------------------------------------- brackets
def dou(k, x, y, z, w, h, look, yaw=0.):
    """Bearing block: upper half square, lower half cut in (YZFS: ear, flat, splay 4:2:4)."""
    m = k.m
    a, b = w / 2, w / 2 * .72
    with m.at(x, y, z, yaw):
        ring = lambda r, yy: np.array([(-r, yy, r), (r, yy, r), (r, yy, -r), (-r, yy, -r)])
        R = [ring(b, 0), ring(a, h * .42), ring(a, h)] if not k.far else [ring(b, 0), ring(a, h)]
        for i in range(4):
            j = (i + 1) % 4
            n = np.array([(0, 0, 1), (1, 0, 0), (0, 0, -1), (-1, 0, 0)][i], float)
            P = np.array([[r[i], r[j]] for r in R])
            nn = np.array([[unit(n + [0, -.6, 0])] * 2, [unit(n + [0, -.2, 0])] * 2, [n] * 2][-len(R):])
            m.grid(P, look, np.stack([P[..., 1], P[..., 0] + P[..., 2]], -1), n=nn)
        if not k.far: m.add(R[0], np.broadcast_to([0, -1., 0], (4, 3)), R[0][:, [0, 2]], [(0, 1, 2), (0, 2, 3)], look)


def gong(k, x, y, z, half, h, t, look, yaw=0., edge=None, back=True):
    """Bow arm: ends cut up in facets (YZFS: juan sha), one stick across the wall or out from it."""
    c = h * .62
    prof = [(-half, h), (-half, h - c * .55), (-half + c * .35, c * .28), (-half + c * .9, 0), (half - c * .9, 0), (half - c * .35, c * .28), (half, h - c * .55), (half, h)]
    if k.far: prof = [prof[i] for i in (0, 1, 3, 4, 6, 7)]
    with k.m.at(x, y, z, yaw):
        if k.far:                                      # a face or two and the underside
            k.m.plate(prof, t, look, o=(0, 0, t / 2), back=yaw != 0, rim=False)
            q = np.array(prof); P = np.stack([np.column_stack([q, np.full(6, w)]) for w in (t / 2, -t / 2)], 1)
            k.m.grid(P, look, np.stack([P[..., 0], P[..., 2]], -1), n=np.stack([np.stack([np.sign(q[:, 0]) * (np.abs(q[:, 0]) > half * .8), -1. * (q[:, 1] < h * .7) - .2, 0 * q[:, 0]], 1)] * 2, 1))
            return
        k.m.plate(prof, t, look, o=(0, 0, t / 2), crease=50, back=back)
        if edge and not k.far:                         # pale line that follows the arm (photo)
            q = np.array(prof); q2 = np.array([(-half + .02, h), (-half + .02, h - c * .5), (-half + c * .42, c * .28 + .02), (-half + c * .95, .02), (half - c * .95, .02), (half - c * .42, c * .28 + .02), (half - .02, h - c * .5), (half - .02, h)])
            for s in (1,) if yaw == 0 else (1, -1):
                P = np.stack([np.column_stack([q, np.full(8, s * (t / 2 + .0015))]), np.column_stack([q2, np.full(8, s * (t / 2 + .0015))])], 1)
                k.m.grid(P, edge, P[..., :2], n=np.array([0, 0, float(s)]))


def bracket(k, x, y, z, unit_, look, arm, yaw=0., steps_=2, edge=None, beak=True, reach=1., inner=False, corner=False):
    """A bracket set on its beam, unit_ the mouth of the block (GZ: dou kou; the
    big block 3 wide, small ones 1.4, arm 1 thick and 1.4 to 2 deep, step 3).
    Returns the height it gains and how far out it carries."""
    u = unit_
    st = 3 * u * reach
    lay = 2 * u                                        # one layer, arm 1.4 and block 0.6
    with k.m.at(x, y, z, yaw):
        dou(k, 0, 0, 0, 3.1 * u, 2 * u, look)
        yy = 1.2 * u
        for i in range(steps_ + 1):
            out = st * min(i + 1, steps_)
            back = out if inner else u * 1.2
            # arm out from the wall, its nose a slanted beak from the second layer
            L = out + (u * .8 if i < steps_ else u * 2.2)
            if i < steps_ or not beak:
                gong(k, 0, yy, (L - back) / 2, (L + back) / 2, 1.5 * u, u, arm, np.pi / 2, edge)
            if beak and i >= 1:
                n = L + u * 2.6
                poly = [(-back, 1.5 * u), (-back, 0), (L * .75, 0), (n, -u * 1.05), (n + u * .15, -u * .62), (L * .98, u * .8), (L * .86, 1.5 * u)]
                k.m.plate(np.array(poly), u, arm, o=(-u / 2, yy, 0), x=(0, 0, 1))
            # arms along the wall on every line this layer has reached
            for j in range(i + 1 if i < steps_ else steps_ + 1):
                zz = st * j
                last = i - j
                half = (3.1 + 2.3 * min(last, 1)) * u * (1.0 if not corner else .9)
                if last > 2 and j: continue
                gong(k, 0, yy, zz, half, 1.4 * u, u, arm if last % 2 == 0 else look, 0, edge, back=j > 0)
                for sx in (-1, 0, 1) if last == 0 else (-1, 1) if not k.far else (): dou(k, sx * (half - .7 * u), yy + 1.35 * u, zz, 1.5 * u, .95 * u, look if last % 2 == 0 else arm)
            yy += lay
    return yy, st * steps_


# ------------------------------------------------------------ painted beams
def painted(k, x0, x1, y, z, h, face=1, scheme=0, big=False):
    """Beam painting laid as thin coloured fields: end bands, a rosette zone, a
    long middle field with pointed ends (GZ: a third of the beam each)."""
    m = k.m; L = x1 - x0
    A, B = (BLUE, GREEN) if scheme % 2 == 0 else (GREEN, BLUE)
    s = face
    def strip(a, b, y0, y1, look, lift):
        m.panel(((x0 + a) if s > 0 else (x0 + b), y + y0, z + s * lift), ((b - a) * s, 0, 0), (0, y1 - y0, 0), look, cell=.9)
    e = min(.16, h * .6)
    for o, sg in ((0, 1), (L, -1)):
        def f(a, b): return (o + a, o + b) if sg > 0 else (o - b, o - a)
        strip(*f(0, e), 0, h, B, .001)
        for g in (0, e): strip(*f(g - .001 if g else 0, g + .02), 0, h, GOLD, .0025)
        strip(*f(e + .02, L * .30), 0, h, A, .001)
        # rosette: rings of petals
        c0 = f(e + .02, L * .30); cx = x0 + sum(c0) / 2; r = min(h * .44, (c0[1] - c0[0]) * .42)
        n = 10 if not k.far else 5; t = np.linspace(0, 2 * np.pi, 2 * n + 1)[:-1]
        for rr, look, lift in ((1, CREAM, .002), (.93, B, .003), (.62, CREAM, .004), (.55, A, .005), (.24, GOLD, .006))[::1 if not k.far else 2]:
            wob = 1 + (.09 * np.cos(t * n) if rr > .5 else 0)
            m.plate(np.stack([np.cos(t) * r * rr * wob, np.sin(t) * r * rr * wob], 1), .001, look, o=(cx, y + h / 2, z + s * lift), x=(s, 0, 0), back=False, rim=False)
    a, b, p = L * .30, L * .70, h * .45
    for g, look, lift in ((0, GOLD, .002), (.018, CREAM, .003), (.032, B, .004)):
        q = [(a - p * .2 + g * 1.6, h / 2), (a + p * .5 + g, g + .012), (b - p * .5 - g, g + .012), (b + p * .2 - g * 1.6, h / 2), (b - p * .5 - g, h - g - .012), (a + p * .5 + g, h - g - .012)]
        q = np.array(q) - [L / 2, 0]
        if s < 0: q = q * [-1, 1]; q = q[::-1]
        m.plate(q, .001, look, o=((x0 + x1) / 2, y, z + s * lift), x=(s, 0, 0), back=False, rim=False)
    n = max(1, int((b - a) / (.42 if not k.far else .42 * max(1, h / .3))))
    nt = 16 if not k.far else 11
    for i in range(n):                                 # scrolling gold in the field
        c = x0 + a + (b - a) * (i + .5) / n
        t = np.linspace(0, 3.3 * np.pi, nt); rr = np.linspace(.30, .06, nt) * h
        P = np.stack([c + s * np.cos(t) * rr * 1.5, y + h / 2 + np.sin(t) * rr * (1 if i % 2 else -1), 0 * t + z + s * .0052], 1)
        d = np.gradient(P, axis=0); w = unit(np.stack([-d[:, 1], d[:, 0], 0 * t], 1)) * .009
        G = np.stack([P - w, P + w], 1)
        m.grid(G, GOLD, G[..., :2], n=np.array([0, 0, float(s)]))
    strip(0, L, 0, .012, GOLD, .003); strip(0, L, h - .012, h, GOLD, .003)
