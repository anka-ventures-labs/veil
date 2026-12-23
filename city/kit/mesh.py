"""Geometry in metres for one building, kept as numpy batches.

A Look says what a face is made of: a slice of art/materials, a tint in linear
light, a finish. Every shape writes UV in metres, with the grain or the course
along the axis the scan has it.
"""
from contextlib import contextmanager
from dataclasses import dataclass, replace

import numpy as np

BRICK, PLASTER, RED, LACQUER, TIMBER, PLANKS, TILE, STONE, COURT, ALLEY, EARTH, LEAVES, RAMMED, BAMBOO, THATCH, CLOTH, METAL, PATH, FLOOR, ROCK = range(20)
GRAIN_U = {LACQUER, FLOOR}          # these scans have the grain along u, the other woods along v
COURSED = {BRICK, STONE, COURT, ALLEY, RED, PLASTER, RAMMED}


@dataclass(frozen=True)
class Look:
    slice: int
    tint: tuple = (1., 1., 1.)
    finish: float = 0.
    jitter: float = .07            # piece to piece spread of the tint

    def tinted(self, *k):
        k = k * 3 if len(k) == 1 else k
        return replace(self, tint=tuple(min(1., a * b) for a, b in zip(self.tint, k)))


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def frame(yaw=0., at=(0, 0, 0)):
    c, s = np.cos(yaw), np.sin(yaw)
    return np.array([[c, 0, s, at[0]], [0, 1, 0, at[1]], [-s, 0, c, at[2]], [0, 0, 0, 1.]])


class Mesh:
    def __init__(self, seed=0):
        self.rng = np.random.default_rng(seed)
        self.parts = []
        self.stack = [np.eye(4)]

    # ------------------------------------------------------------ placing
    @contextmanager
    def at(self, x=0., y=0., z=0., yaw=0., m=None):
        self.stack.append(self.stack[-1] @ (frame(yaw, (x, y, z)) if m is None else m))
        try:
            yield self
        finally:
            self.stack.pop()

    def place(self, p):
        m = self.stack[-1]
        return np.asarray(p, float) @ m[:3, :3].T + m[:3, 3]

    def add(self, p, n, uv, tri, look, tint=None):
        """tint, where given, multiplies the look's own, one row a vertex or one row for all."""
        p = np.asarray(p, float).reshape(-1, 3)
        n = np.asarray(n, float).reshape(-1, 3)
        tri = np.asarray(tri, np.int64).reshape(-1, 3)
        if not len(tri): return
        m = self.stack[-1]
        q = p @ m[:3, :3].T + m[:3, 3]
        nn = n @ m[:3, :3].T
        if np.linalg.det(m[:3, :3]) < 0: tri = tri[:, ::-1]
        c = np.array(look.tint) * (1 + look.jitter * self.rng.uniform(-1, 1))
        c = np.broadcast_to(c, p.shape) if tint is None else c * np.broadcast_to(np.asarray(tint, float), p.shape)
        self.parts.append((q.astype(np.float32), unit(nn).astype(np.float32), np.asarray(uv, np.float32).reshape(-1, 2),
                           np.full(len(p), look.slice, np.float32), np.full(len(p), look.finish, np.float32),
                           np.clip(c, 0, 1).astype(np.float32), tri))

    def gather(self):
        base, out = 0, [[] for _ in range(7)]
        for part in self.parts:
            for k in range(6): out[k].append(part[k])
            out[6].append(part[6] + base)
            base += len(part[0])
        p, n, uv, sl, fin, col, tri = [np.concatenate(k) for k in out]
        # Faces turn to the side their normals say, and slivers go.
        a, b, c = (p[tri[:, k]].astype(float) for k in range(3))
        g = np.cross(b - a, c - a)
        back = (g * (n[tri[:, 0]] + n[tri[:, 1]] + n[tri[:, 2]])).sum(1) < 0
        tri[back] = tri[back][:, ::-1]
        tri = tri[np.linalg.norm(g, axis=1) > 1e-8]
        return [p, n, uv, sl, fin, col, tri]

    def triangles(self):
        return sum(len(p[6]) for p in self.parts)

    def off(self):
        return self.rng.uniform(0, 8, 2)

    # ------------------------------------------------------------- shapes
    def grid(self, p, look, uv, n=None, flip=False, keep=None, tint=None):
        """A sheet from an (i, j, 3) array. keep is an (i-1, j-1) mask of cells."""
        p = np.asarray(p, float)
        a, b = p.shape[:2]
        i, j = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing="ij")
        if keep is not None: i, j = i[keep], j[keep]
        k = (i * b + j).ravel()
        tri = np.concatenate([np.stack([k, k + b, k + b + 1], 1), np.stack([k, k + b + 1, k + 1], 1)])
        if n is None:
            du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
            n = unit(np.cross(du, dv))
            if flip: n = -n
        n = np.broadcast_to(n, p.shape)
        if flip: tri = tri[:, ::-1]
        used = np.unique(tri)
        back = np.full(a * b, -1); back[used] = np.arange(len(used))
        t = None if tint is None else np.broadcast_to(tint, p.shape).reshape(-1, 3)[used]
        self.add(p.reshape(-1, 3)[used], n.reshape(-1, 3)[used], np.asarray(uv).reshape(-1, 2)[used], back[tri], look, t)

    def panel(self, o, u, v, look, cell=.8, uv0=None, turn=False, tint=None):
        """A flat rectangle from corner o along u and v, facing u x v."""
        o, u, v = (np.asarray(k, float) for k in (o, u, v))
        a, b = np.linalg.norm(u), np.linalg.norm(v)
        i, j = max(2, int(np.ceil(a / cell)) + 1), max(2, int(np.ceil(b / cell)) + 1)
        s, t = np.meshgrid(np.linspace(0, 1, i), np.linspace(0, 1, j), indexing="ij")
        p = o + s[..., None] * u + t[..., None] * v
        q = np.stack([s * a, t * b], -1)
        if turn: q = q[..., ::-1]
        q = q + (self.off() if uv0 is None else np.asarray(uv0))
        self.grid(p, look, q, n=unit(np.cross(u, v)), tint=tint)

    def beam(self, a, b, w, h, look, up=(0, 1, 0), bevel=0., seg=None, caps=(1, 1), skip="", ease=False, end=None, tint=None):
        """A squared timber or stone from a to b, w across and h along up. skip
        names faces left out: u over, d under, l and r. ease bevels the ends.
        end scales the section at b."""
        a, b, up = (np.asarray(k, float) for k in (a, b, up))
        d = b - a
        L = np.linalg.norm(d)
        if L < 1e-6: return
        t = d / L
        side = np.cross(t, up)
        side = unit(side) if np.linalg.norm(side) > 1e-6 else np.array([1., 0, 0])
        over = np.cross(side, t)
        x, y, c = w / 2, h / 2, min(bevel, w * .45, h * .45)
        faces = dict(r=(side, [(x, -y + c), (x, y - c)]), u=(over, [(x - c, y), (-x + c, y)]),
                     l=(-side, [(-x, y - c), (-x, -y + c)]), d=(-over, [(-x + c, -y), (x - c, -y)]))
        order = ["r", "u", "l", "d"]
        xy, nn, run, at = [], [], [], 0.
        for f in order:
            n, (p, q) = faces[f]
            xy += [p, q]; nn += [n, n]; run += [at, at + np.hypot(q[0] - p[0], q[1] - p[1])]
            at = run[-1] + c * 1.4
        xy, nn, run = np.array(xy), np.array(nn), np.array(run)
        if seg is None: seg = max(1, int(np.ceil(L / .75)))
        s = np.linspace(0, 1, seg + 1)
        if ease and c: s = np.concatenate([[c / L], s[1:-1], [1 - c / L]])
        scale = 1 + (np.asarray(end if end is not None else 1.) - 1) * s
        ring = a + s[:, None, None] * d + (xy[None, :, :1] * side + xy[None, :, 1:] * over) * scale[:, None, None]
        off = self.off()
        along = np.broadcast_to((s * L)[:, None], ring.shape[:2]) + off[0]
        across = np.broadcast_to(run, ring.shape[:2]) + off[1]
        uv = np.stack([along, across] if look.slice in GRAIN_U else [across, along], -1)
        tri = []
        for j in range(8):
            if j % 2 == 0 and order[j // 2] in skip: continue
            if j % 2 and (c == 0 or order[j // 2] in skip or order[(j // 2 + 1) % 4] in skip): continue
            k = np.arange(seg) * 8
            jj = (j + 1) % 8
            tri += [np.stack([k + j, k + jj, k + 8 + jj], 1), np.stack([k + j, k + 8 + jj, k + 8 + j], 1)]
        P, N, U = [ring.reshape(-1, 3)], [np.broadcast_to(nn, ring.shape).reshape(-1, 3)], [uv.reshape(-1, 2)]
        base = len(P[0])
        for e, want in enumerate(caps):
            if not want: continue
            r = ring[-1 if e else 0]
            cx = xy * (scale[-1] if e else scale[0])
            if ease and c: cx = np.sign(cx) * np.maximum(np.abs(cx) - c, 0);
            q = (b if e else a) + cx[:, :1] * side + cx[:, 1:] * over
            P.append(q); N.append(np.broadcast_to(t if e else -t, q.shape)); U.append(cx + off)
            k = np.arange(1, 7)
            f = np.stack([np.zeros(6, int), k, k + 1], 1) + base
            tri.append(f if e else f[:, ::-1])
            if ease and c:
                j = np.arange(8); jj = (j + 1) % 8; o = seg * 8 if e else 0
                f = np.concatenate([np.stack([o + j, o + jj, base + jj], 1), np.stack([o + j, base + jj, base + j], 1)])
                tri.append(f if e else f[:, ::-1])
            base += 8
        P, N, U, T = np.concatenate(P), np.concatenate(N), np.concatenate(U), np.concatenate(tri)
        T = T[self._area(P, T) > 1e-9]
        self.add(P, N, U, T, look, tint)

    @staticmethod
    def _area(p, t):
        return np.linalg.norm(np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), axis=1)

    def box(self, lo, hi, look, bevel=0., skip="", seg=None, ease=None, tint=None, axis=None):
        """An upright box between two corners, its grain along the longest side.
        skip: any of x X y Y z Z, small letter for the low face."""
        lo, hi = np.minimum(lo, hi).astype(float), np.maximum(lo, hi).astype(float)
        s = hi - lo
        k = int(np.argmax(s)) if axis is None else axis
        mid = (lo + hi) / 2
        a, b = mid.copy(), mid.copy()
        a[k], b[k] = lo[k], hi[k]
        if k == 0: w, h, up, m = s[2], s[1], (0, 1, 0), dict(r="Z", l="z", u="Y", d="y")
        elif k == 1: w, h, up, m = s[0], s[2], (0, 0, -1), dict(r="X", l="x", u="z", d="Z")
        else: w, h, up, m = s[0], s[1], (0, 1, 0), dict(r="x", l="X", u="Y", d="y")
        name = "xyz"[k]
        self.beam(a, b, w, h, look, up, bevel, seg, (name not in skip, name.upper() not in skip),
                  "".join(q for q, f in m.items() if f in skip), bool(bevel) if ease is None else ease, tint=tint)

    def block(self, lo, hi, look, skip="", cell=.8, tint=None):
        """Masonry box: UV from position, so courses run on from piece to piece."""
        x0, y0, z0 = np.minimum(lo, hi); x1, y1, z1 = np.maximum(lo, hi)
        dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
        jobs = dict(Z=((x0, y0, z1), (dx, 0, 0), (0, dy, 0), (x0, y0)), z=((x1, y0, z0), (-dx, 0, 0), (0, dy, 0), (-x1, y0)),
                    X=((x1, y0, z1), (0, 0, -dz), (0, dy, 0), (-z1, y0)), x=((x0, y0, z0), (0, 0, dz), (0, dy, 0), (z0, y0)),
                    Y=((x0, y1, z1), (dx, 0, 0), (0, 0, -dz), (x0, -z1)), y=((x0, y0, z0), (dx, 0, 0), (0, 0, dz), (x0, z0)))
        for f, (o, u, v, uv0) in jobs.items():
            if f not in skip: self.panel(o, u, v, look, cell, uv0, tint=tint)

    def tube(self, a, b, r0, r1, look, n=10, seg=None, caps=(0, 1), arc=(0, 1), up=None, tint=None):
        """A round timber. arc is the part of the turn that is drawn."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        d = b - a; L = np.linalg.norm(d); t = d / L
        up = np.array(up if up is not None else ((0, 0, 1) if abs(t[1]) > .9 else (0, 1, 0)), float)
        x = unit(np.cross(t, up)); y = np.cross(x, t)
        if seg is None: seg = max(1, int(np.ceil(L / .75)))
        s = np.linspace(0, 1, seg + 1)
        th = np.linspace(arc[0], arc[1], n + 1) * 2 * np.pi
        dirs = np.cos(th)[:, None] * x + np.sin(th)[:, None] * y
        r = (r0 + (r1 - r0) * s)
        p = a + s[:, None, None] * d + r[:, None, None] * dirs
        off = self.off()
        g, h = np.meshgrid(s * L + off[0], th * max(r0, r1) + off[1], indexing="ij")
        self.grid(p, look, np.stack([g, h] if look.slice in GRAIN_U else [h, g], -1), n=np.broadcast_to(dirs, p.shape), flip=True, tint=tint)
        for e, want in enumerate(caps):
            if not want: continue
            q = p[-1 if e else 0][:-1]
            f = np.stack([np.zeros(n - 2, int), np.arange(1, n - 1), np.arange(2, n)], 1)
            self.add(q, np.broadcast_to(t if e else -t, q.shape), np.stack([th[:-1] * 0 + np.cos(th[:-1]) * r0, np.sin(th[:-1]) * r0], 1) + off,
                     f if e else f[:, ::-1], look, None if tint is None else np.broadcast_to(tint, (n, 3)) if np.ndim(tint) == 1 else None)

    def lathe(self, at, prof, look, n=16, arc=(0, 1), crease=35, tint=None):
        """A turned shape about the vertical through at. prof runs from low to high as (radius, y)."""
        prof = np.asarray(prof, float)
        d = np.diff(prof, axis=0)
        nn = unit(np.stack([d[:, 1], -d[:, 0]], 1))
        pts, nrm, run, acc = [], [], [], 0.
        for k in range(len(d)):
            L = np.hypot(*d[k])
            before = k > 0 and np.dot(nn[k - 1], nn[k]) > np.cos(np.radians(crease))
            if not before: pts.append(prof[k]); nrm.append(nn[k]); run.append(acc)
            after = k + 1 < len(d) and np.dot(nn[k], nn[k + 1]) > np.cos(np.radians(crease))
            pts.append(prof[k + 1]); nrm.append(unit(nn[k] + nn[k + 1]) if after else nn[k]); acc += L; run.append(acc)
        pts, nrm = np.array(pts), np.array(nrm)
        th = np.linspace(arc[0], arc[1], n + 1) * 2 * np.pi
        cs = np.stack([np.sin(th), np.cos(th)], 1)
        p = np.stack([pts[:, None, 0] * cs[None, :, 0], np.broadcast_to(pts[:, None, 1], (len(pts), n + 1)), pts[:, None, 0] * cs[None, :, 1]], -1) + np.asarray(at, float)
        m = np.stack([nrm[:, None, 0] * cs[None, :, 0], np.broadcast_to(nrm[:, None, 1], (len(pts), n + 1)), nrm[:, None, 0] * cs[None, :, 1]], -1)
        r = max(prof[:, 0].max(), .01)
        g, h = np.meshgrid(np.array(run), th * r, indexing="ij")
        off = self.off()
        keep = np.linalg.norm(np.diff(pts, axis=0), axis=1) > 1e-7
        uv = np.stack([g, h] if look.slice in GRAIN_U else [h, g], -1) + off
        self.grid(p, look, uv, n=m, flip=True, keep=np.broadcast_to(keep[:, None], (len(pts) - 1, n)), tint=tint)

    def sweep(self, path, prof, look, up=(0, 1, 0), closed=True, caps=(1, 1), smooth=False, uprights=True, scale=None, tint=None):
        """A moulding: prof in (side, up) carried along path. prof runs
        counter-clockwise seen along the path. uprights keeps the profile's up
        axis along up, as masons cut a raking coping."""
        path, prof, up = np.asarray(path, float), np.asarray(prof, float), np.asarray(up, float)
        t = unit(np.gradient(path, axis=0))
        side = unit(np.cross(t, up))
        over = np.broadcast_to(up, t.shape) if uprights else np.cross(side, t)
        q = np.concatenate([prof, prof[:1]]) if closed else prof
        e = np.diff(q, axis=0)
        en = unit(np.stack([e[:, 1], -e[:, 0]], 1))
        if smooth:
            vn = en.copy()
            vn = np.concatenate([[en[0] + (en[-1] if closed else 0)], en[1:] + en[:-1], [en[-1] + (en[0] if closed else 0)]])
            a, m, keep = q, unit(vn), np.ones(len(q) - 1, bool)
        else:
            a = np.stack([q[:-1], q[1:]], 1).reshape(-1, 2); m = np.repeat(en, 2, 0)
            keep = np.arange(len(a) - 1) % 2 == 0
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(a, axis=0), axis=1))])
        sc = np.ones(len(path)) if scale is None else np.asarray(scale)
        p = path[:, None] + (a[None, :, :1] * side[:, None] + a[None, :, 1:] * over[:, None]) * sc[:, None, None]
        nn = m[None, :, :1] * side[:, None] + m[None, :, 1:] * np.cross(side, t)[:, None]
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        off = self.off()
        g, h = np.meshgrid(s + off[0], run + off[1], indexing="ij")
        self.grid(p, look, np.stack([g, h] if look.slice in GRAIN_U | {BRICK, STONE, TILE, PLASTER, RED} else [h, g], -1), n=nn,
                  keep=np.broadcast_to(keep, (len(path) - 1, len(a) - 1)), flip=True, tint=tint)
        for k, want in enumerate(caps):
            if not want or not closed: continue
            i = -1 if k else 0
            c = path[i] + (prof[:, :1] * side[i] + prof[:, 1:] * over[i]) * sc[i]
            f = ear(prof)
            q = None if tint is None else np.broadcast_to(tint, p.shape)[i][0]
            self.add(c, np.broadcast_to(t[i] if k else -t[i], c.shape), prof + off, f if k else f[:, ::-1], look, q)

    def plate(self, poly, thick, look, o=(0, 0, 0), x=(1, 0, 0), y=(0, 1, 0), back=True, holes=(), rim=True, grain=0, tint=None, crease=30):
        """A flat shape cut from a board: poly counter-clockwise in the x y
        plane at o, face at +n, board going back by thick."""
        o, x, y = (np.asarray(k, float) for k in (o, x, y))
        n = np.cross(x, y)
        poly = np.asarray(poly, float)
        flat, f = ear(poly, holes)
        off = self.off()
        uv = flat[:, ::-1] if grain else flat
        P = o + flat[:, :1] * x + flat[:, 1:] * y
        self.add(P, np.broadcast_to(n, P.shape), uv + off, f, look, tint)
        if back: self.add(P - n * thick, np.broadcast_to(-n, P.shape), uv + off, f[:, ::-1], look, tint)
        if not rim: return
        for loop in [poly, *[np.asarray(h, float) for h in holes]]:
            q = np.concatenate([loop, loop[:1]])
            e = np.diff(q, axis=0)
            en = unit(np.stack([e[:, 1], -e[:, 0]], 1))
            A = np.stack([q[:-1], q[1:]], 1).reshape(-1, 2)
            prev, nxt = np.roll(en, 1, 0), np.roll(en, -1, 0)
            c = np.cos(np.radians(crease))
            n0 = np.where((en * prev).sum(1, keepdims=True) > c, unit(en + prev), en)
            n1 = np.where((en * nxt).sum(1, keepdims=True) > c, unit(en + nxt), en)
            m = np.stack([n0, n1], 1).reshape(-1, 2)
            run = np.repeat(np.concatenate([[0], np.cumsum(np.linalg.norm(e, axis=1))]), 2)[1:-1]
            front = o + A[:, :1] * x + A[:, 1:] * y
            p = np.stack([front, front - n * thick])
            nn = np.broadcast_to(m[:, :1] * x + m[:, 1:] * y, p.shape)
            uv = np.stack(np.broadcast_arrays(run[None, :], np.array([0, thick])[:, None]), -1) + off
            self.grid(p, look, uv, n=nn, keep=np.broadcast_to(np.arange(len(A) - 1) % 2 == 0, (1, len(A) - 1)), flip=False, tint=tint)

    def stamp(self, shape, m, look, tint=None, uv=None):
        """Many copies of one small shape. shape is (p, n, uv, tri), m is (k, 3, 4)."""
        p, n, q, tri = shape
        m = np.asarray(m, float); k = len(m)
        if not k: return
        P = np.einsum("kij,vj->kvi", m[:, :, :3], p) + m[:, None, :, 3]
        inv = np.linalg.inv(m[:, :, :3]).transpose(0, 2, 1)
        N = np.einsum("kij,vj->kvi", inv, n)
        off = self.rng.uniform(0, 8, (k, 1, 2)) if uv is None else np.asarray(uv)[:, None]
        T = (tri[None] + np.arange(k)[:, None, None] * len(p)).reshape(-1, 3)
        c = None
        if tint is not None:
            tint = np.asarray(tint, float)
            c = np.repeat(tint, len(p), 0) if tint.ndim == 2 else tint.reshape(-1, 3)
        self.add(P.reshape(-1, 3), N.reshape(-1, 3), (q[None] + off).reshape(-1, 2), T, look, c)

    def ball(self, at, r, look, n=10, m=6, squash=1., tint=None):
        y = np.linspace(-np.pi / 2, np.pi / 2, m + 1)
        self.lathe(np.asarray(at, float), np.stack([np.maximum(np.cos(y) * r, 0), np.sin(y) * r * squash], 1), look, n, crease=80, tint=tint)

    def lathe_disc(self, r):
        """Plain round end facing +z, for eave tiles far off."""
        a = np.linspace(0, 2 * np.pi, 8)[:-1]
        c = np.stack([np.cos(a), np.sin(a), 0 * a], 1); o = np.array([0, r * .12, .012])
        self.add(np.concatenate([[o + [0, 0, .006]], c * r + o]), np.concatenate([[[0, 0, 1.]], unit(c * .5 + [0, 0, 1])]), np.concatenate([[[0, 0]], c[:, :2] * r]), [(0, 1 + i, 1 + (i + 1) % 7) for i in range(7)], Look(0))

    def merge(self, other):
        """Take another mesh in, placed where this one is now."""
        for p, n, uv, s, f, c, tri in other.parts:
            m = self.stack[-1]
            self.parts.append(((p @ m[:3, :3].T + m[:3, 3]).astype(np.float32), (n @ m[:3, :3].T).astype(np.float32), uv, s, f, c, tri))


def sheet(p, n, uv):
    """(p, n, uv, tri) of a small grid, for stamp()."""
    a, b = p.shape[:2]
    i, j = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing="ij")
    k = (i * b + j).ravel()
    return (p.reshape(-1, 3), np.broadcast_to(n, p.shape).reshape(-1, 3), uv.reshape(-1, 2),
            np.concatenate([np.stack([k, k + b, k + b + 1], 1), np.stack([k, k + b + 1, k + 1], 1)]))


def join(*shapes):
    base, out = 0, [[], [], [], []]
    for s in shapes:
        for k in range(3): out[k].append(s[k])
        out[3].append(s[3] + base); base += len(s[0])
    return tuple(np.concatenate(k) for k in out)


def shape_of(draw, seed=0):
    """Record what draw(mesh) makes as one stamp shape (one look)."""
    m = Mesh(seed); draw(m)
    p, n, uv, _, _, c, tri = m.gather()
    return (p.astype(float), n.astype(float), uv.astype(float), tri)


def area(poly):
    x, y = np.asarray(poly).T
    return .5 * np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y)


def ear(poly, holes=None):
    """Triangles of a simple polygon by cutting ears. With holes given,
    returns (points, triangles), since bridges repeat points."""
    P = [tuple(q) for q in np.asarray(poly, float)]
    for h in sorted((np.asarray(h, float) for h in holes or ()), key=lambda h: -h[:, 0].max()):
        h = h[::-1] if area(h) > 0 else h
        k = int(np.argmax(h[:, 0])); a = h[k]
        best, where = 1e18, 0
        for i in range(len(P)):
            q = np.array(P[i])
            if q[0] < a[0] - 1e-9: continue
            d = np.hypot(*(q - a))
            if d < best and all(not _cross(a, q, np.array(P[j]), np.array(P[(j + 1) % len(P)])) for j in range(len(P)) if i not in (j, (j + 1) % len(P))):
                best, where = d, i
        loop = [tuple(q) for q in np.roll(h, -k, 0)]
        P = P[:where + 1] + loop + [loop[0], P[where]] + P[where + 1:]
    pts = np.array(P)
    idx, out = list(range(len(P))), []
    if area(pts) < 0: idx.reverse()
    guard = 0
    while len(idx) > 3 and guard < 20000:
        guard += 1
        best = None
        for i in range(len(idx)):
            a, b, c = (pts[idx[(i + k) % len(idx)]] for k in (-1, 0, 1))
            u, v = b - a, c - b
            cr = u[0] * v[1] - u[1] * v[0]
            if cr <= 1e-12:
                if abs(cr) <= 1e-12 and best is None: best = (-1, i)
                continue
            rest = np.array([pts[j] for j in idx if j not in (idx[i - 1], idx[i], idx[(i + 1) % len(idx)])])
            if len(rest) and np.any(_inside(rest, a, b, c)): continue
            L = np.hypot(*(c - a))
            score = cr / (L * L + 1e-9)
            if best is None or score > best[0]: best = (score, i)
        if best is None: break
        i = best[1]
        if best[0] >= 0: out.append((idx[i - 1], idx[i], idx[(i + 1) % len(idx)]))
        idx.pop(i)
    if len(idx) == 3: out.append(tuple(idx))
    tri = np.array(out, np.int64).reshape(-1, 3)
    return tri if holes is None else (pts, tri)


def _inside(q, a, b, c):
    def s(p, r): return (r[0] - p[0]) * (q[:, 1] - p[1]) - (r[1] - p[1]) * (q[:, 0] - p[0])
    e = 1e-10
    same = (np.abs(q - a).sum(1) < 1e-9) | (np.abs(q - b).sum(1) < 1e-9) | (np.abs(q - c).sum(1) < 1e-9)
    return (s(a, b) > -e) & (s(b, c) > -e) & (s(c, a) > -e) & ~same


def _cross(a, b, c, d):
    def o(p, q, r): return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return o(a, b, c) * o(a, b, d) < -1e-15 and o(c, d, a) * o(c, d, b) < -1e-15


def round_rect(w, h, r, n=3):
    out = []
    for cx, cy, a in ((w / 2 - r, -h / 2 + r, -90), (w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180)):
        for k in range(n + 1):
            t = np.radians(a + 90 * k / n)
            out.append((cx + r * np.cos(t), cy + r * np.sin(t)))
    return np.array(out)


def spline(points, per=6):
    """Catmull-Rom through points."""
    q = np.asarray(points, float)
    q = np.concatenate([[2 * q[0] - q[1]], q, [2 * q[-1] - q[-2]]])
    out = []
    for i in range(1, len(q) - 2):
        t = np.linspace(0, 1, per, endpoint=False)[:, None]
        a, b, c, d = q[i - 1:i + 3]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.concatenate([*out, q[-2:-1]])
