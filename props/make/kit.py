"""Shapes for props made of the shared scanned surfaces.

A Prop collects parts. Each vertex carries metres along the scan, the slice of
art/materials, a finish, a tint and the share of sky it sees, as
world/surface.gdshader reads them. Metres, Y up, base centre at the origin.
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import mesh
import rays

SLICE = {r["name"]: r["slice"] for r in json.loads((mesh.ROOT / "art/materials/materials.json").read_text())["layers"]}
A = np.asarray


def unit(v):
    v = A(v, float)
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-15)


def turn(axis, degrees):
    x, y, z = unit(axis)
    a = np.radians(degrees)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k


def between(a, b, up=(0, 1, 0)):
    """Frame with Y along a to b."""
    y = unit(A(b, float) - A(a, float))
    up = A(up, float)
    if abs(y @ unit(up)) > .99: up = A([0, 0, 1.0])
    x = unit(np.cross(y, up))
    return np.stack([x, y, np.cross(x, y)], 1)


def srgb(*c):
    """Tint given as it looks on a screen, 0 to 255."""
    c = A(c, float) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def tint(part):
    """As props/made.gdshader and lantern.gdshader read it. Embers and ink
    use the channel for other things."""
    return np.sqrt(np.clip(part["tint"], 0, 6) / 6) if part["group"] in ("surface", "lantern") else np.clip(part["tint"], 0, 1)


class Prop:
    def __init__(self, name, seed=1):
        self.name, self.parts, self.rng = name, [], np.random.default_rng(seed)
        self.other = []

    # -- the one way in ------------------------------------------------------
    def add(self, v, n, uv, f, look, at=(0, 0, 0), rot=None, group="surface"):
        """look: (surface name or number, finish, tint, spread of tone, how many
        times finer than the scan)."""
        v, n = A(v, float), A(n, float)
        if rot is not None: v, n = v @ A(rot).T, n @ A(rot).T
        name, finish, tint, spread, dense = (tuple(look) + (0, (1, 1, 1), .1, 1.0)[len(look) - 1:])[:5]
        tone = A(tint, float) * (1 + (self.rng.random() - .5) * 2 * spread)
        shift = self.rng.random(2) * 3
        self.parts.append(dict(v=v + A(at, float), n=unit(n), uv=A(uv, float) * dense + shift, f=A(f, int).reshape(-1, 3),
                               s=SLICE.get(name, name), finish=finish, tint=np.broadcast_to(tone, v.shape).copy() if tone.ndim == 1 else tone,
                               group=group))
        return self.parts[-1]

    # -- shapes --------------------------------------------------------------
    def box(self, size, at, look, rot=None, bevel=.004, wear=0.0, group="surface"):
        """Box with rounded edges. at is its middle. Grain runs along its
        longest side."""
        h = A(size, float) / 2
        b = min(bevel, h.min() * .45)
        long = int(np.argmax(h))
        v, n, uv, f = [], [], [], []
        at_ = {}
        for axis in range(3):
            for sign in (-1, 1):
                p, q = (axis + 1) % 3, (axis + 2) % 3
                for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    x = np.zeros(3)
                    x[axis], x[p], x[q] = sign * h[axis], a * (h[p] - b), c * (h[q] - b)
                    at_[axis, sign, (a, c)] = len(v)
                    v.append(x)
                    m = np.zeros(3); m[axis] = sign
                    n.append(m)
                    if long == p: uv.append((x[q] + sign * h[axis], x[p]))
                    elif long == q: uv.append((x[p] + sign * h[axis], x[q]))
                    else: uv.append((x[p], x[q]))
                i = [at_[axis, sign, c] for c in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                f += [(i[0], i[1], i[2]), (i[0], i[2], i[3])] if sign > 0 else [(i[0], i[2], i[1]), (i[0], i[3], i[2])]

        def corner(axis, s):  # vertex on face axis nearest the signs s
            p, q = (axis + 1) % 3, (axis + 2) % 3
            return at_[axis, s[axis], (s[p], s[q])]
        for axis in range(3):
            p, q = (axis + 1) % 3, (axis + 2) % 3
            for a in (-1, 1):
                for c in (-1, 1):
                    s0, s1 = [0, 0, 0], [0, 0, 0]
                    for s, e in ((s0, -1), (s1, 1)): s[axis], s[p], s[q] = e, a, c
                    i = [corner(p, s0), corner(p, s1), corner(q, s1), corner(q, s0)]
                    f += [(i[0], i[1], i[2]), (i[0], i[2], i[3])]
        for a in (-1, 1):
            for c in (-1, 1):
                for d in (-1, 1): f.append(tuple(corner(k, (a, c, d)) for k in range(3)))
        v, n, f = A(v), A(n), A(f)
        # turn every face to look the way its normals do
        g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        back = (g * n[f].sum(1)).sum(1) < 0
        f[back] = f[back][:, ::-1]
        return self.add(v, n, uv, f, look, at, rot, group)

    def beam(self, a, b, wide, deep, look, bevel=.004, up=(0, 1, 0), over=0.0):
        a, b = A(a, float), A(b, float)
        return self.box((wide, np.linalg.norm(b - a) + over * 2, deep), (a + b) / 2, look, between(a, b, up), bevel)

    def lathe(self, profile, look, n=32, at=(0, 0, 0), rot=None, sharp=35, wobble=0.0, start=0.0, sweep=360.0, group="surface", tones=None):
        """profile: (radius, height) from the bottom to the top of the outside
        (then down the inside). Corners sharper than sharp degrees stay sharp."""
        p = A(profile, float)
        d = np.diff(p, axis=0)
        keep = np.linalg.norm(d, axis=1) > 1e-7
        p = np.vstack([p[:-1][keep], p[-1:]])
        d = unit(np.diff(p, axis=0))
        m = np.stack([d[:, 1], -d[:, 0]], 1)
        rows, along = [], np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        for i in range(len(p)):
            if i == 0: rows.append((i, m[0]))
            elif i == len(p) - 1: rows.append((i, m[-1]))
            elif np.degrees(np.arccos(np.clip(m[i - 1] @ m[i], -1, 1))) > sharp: rows += [(i, m[i - 1]), (i, m[i])]
            else: rows.append((i, unit(m[i - 1] + m[i])))
        k = n + 1
        a = np.radians(start) + np.linspace(0, np.radians(sweep), k)
        c, s = np.cos(a), np.sin(a)
        off = 1 + wobble * np.sin(a * 2 + self.rng.random() * 6) if wobble else np.ones(k)
        wide = max(p[:, 0].max(), 1e-4)
        v, nn, uv, tt = [], [], [], []
        for i, q in rows:
            r, y = p[i]
            v.append(np.stack([r * c * off, np.full(k, y), -r * s * off], 1))
            nn.append(np.stack([q[0] * c, np.full(k, q[1]), -q[0] * s], 1))
            uv.append(np.stack([a * wide, np.full(k, along[i])], 1))
            if tones is not None: tt.append(np.broadcast_to(tones[i], (k, 3)))
        f = []
        for j in range(len(rows) - 1):
            if rows[j][0] == rows[j + 1][0]: continue
            o = j * k
            for i in range(n): f += [(o + i, o + i + 1, o + k + i + 1), (o + i, o + k + i + 1, o + k + i)]
        v, f = np.vstack(v), A(f)
        area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1)
        part = self.add(v, np.vstack(nn), np.vstack(uv), f[area > 1e-12], look, at, rot, group)
        if tones is not None: part["tint"] = np.vstack(tt).copy()
        return part

    def tube(self, path, radius, look, n=8, caps=True, twist=0.0, flat=1.0, closed=False, group="surface"):
        """A round bar along points. radius may be a list. flat squashes it."""
        p = A(path, float)
        r = np.broadcast_to(A(radius, float), (len(p),))
        if closed: d = unit(np.roll(p, -1, 0) - np.roll(p, 1, 0))
        else: d = unit(np.gradient(p, axis=0))
        x = unit(np.cross(d[0], [0, 1, 0] if abs(d[0][1]) < .9 else [1, 0, 0]))
        frames = []
        for i in range(len(p)):
            x = unit(x - d[i] * (x @ d[i]))
            frames.append((x, np.cross(d[i], x)))
        a = np.linspace(0, 2 * np.pi, n + 1)
        along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        v, nn, uv = [], [], []
        if closed: idx = list(range(len(p))) + [0]; along = np.append(along, along[-1] + np.linalg.norm(p[0] - p[-1]))
        else: idx = range(len(p))
        for j, i in enumerate(idx):
            c, s = np.cos(a + twist * along[j]), np.sin(a + twist * along[j])
            x, y = frames[i]
            v.append(p[i] + r[i] * (c[:, None] * x + s[:, None] * y * flat))
            nn.append(c[:, None] * x * flat + s[:, None] * y)
            uv.append(np.stack([a * r.max(), np.full(n + 1, along[j])], 1))
        f, k = [], n + 1
        for j in range(len(v) - 1):
            for i in range(n): f += [(j * k + i, j * k + i + 1, j * k + k + i + 1), (j * k + i, j * k + k + i + 1, j * k + k + i)]
        if caps and not closed:
            for end, way in ((0, -1), (len(p) - 1, 1)):
                o = sum(len(q) for q in v)
                v.append(np.vstack([p[end][None], v[end]])); nn.append(np.tile(d[end] * way, (k + 1, 1)))
                uv.append(np.vstack([[0, 0], np.stack([np.cos(a), np.sin(a)], 1) * r[end]]))
                for i in range(n): f.append((o, o + 1 + i, o + 2 + i) if way > 0 else (o, o + 2 + i, o + 1 + i))
        return self.add(np.vstack(v), np.vstack(nn), np.vstack(uv), f, look, group=group)

    def sheet(self, grid, look, thick=.0, uv=None, group="surface", both=True, smooth=True):
        """Cloth or paper over a (rows, columns, 3) grid, front along the
        right-hand normal of columns x rows, back as a second skin."""
        g = A(grid, float)
        R, C = g.shape[:2]
        n = unit(np.cross(np.gradient(g, axis=1), np.gradient(g, axis=0)))
        if uv is None:
            u = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(g, axis=1), axis=2).mean(0))])
            w = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(g, axis=0), axis=2).mean(1))])
            uv = np.stack(np.meshgrid(u, w), 2)
        i = np.arange(R * C).reshape(R, C)
        a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel()
        f = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
        self.add((g + n * thick / 2).reshape(-1, 3), n.reshape(-1, 3), uv.reshape(-1, 2), f, look, group=group)
        if both: self.add((g - n * thick / 2).reshape(-1, 3), -n.reshape(-1, 3), uv.reshape(-1, 2), f[:, ::-1], look, group=group)

    def plate(self, outline, thick, look, at=(0, 0, 0), rot=None, bevel=.003, holes=()):
        """A board of any outline (x, y counter-clockwise), thick along Z."""
        import mapbox_earcut as earcut
        from shapely.geometry import Polygon
        shape = Polygon(outline, holes)
        inner = shape.buffer(-bevel, join_style=2) if bevel else shape
        if inner.is_empty or inner.geom_type != "Polygon" or len(inner.interiors) != len(holes): inner, bevel = shape, 0
        rings = [A(r.coords)[:-1] for r in [inner.exterior, *inner.interiors]]
        flat = np.vstack(rings)
        tri = earcut.triangulate_float64(flat, np.cumsum([len(r) for r in rings]).astype(np.uint32)).reshape(-1, 3).astype(int)
        t = flat[tri]
        cw = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) < 0
        tri[cw] = tri[cw][:, ::-1]
        V, N, U, T = [], [], [], []
        def put(v, n, uv, f):
            T.append(A(f) + sum(len(q) for q in V)); V.append(v); N.append(n); U.append(uv)
        z = thick / 2
        put(np.c_[flat, np.full(len(flat), z)], np.tile([0, 0, 1.], (len(flat), 1)), flat, tri)
        put(np.c_[flat, np.full(len(flat), -z)], np.tile([0, 0, -1.], (len(flat), 1)), flat, tri[:, ::-1])
        for ring, outer_ring in zip(rings, [shape.exterior, *shape.interiors]):
            if not outer_ring: continue
            r = ring
            e = np.roll(r, -1, 0) - r
            en = unit(np.stack([e[:, 1], -e[:, 0]], 1))
            area = np.sum(r[:, 0] * np.roll(r[:, 1], -1) - np.roll(r[:, 0], -1) * r[:, 1])
            is_hole = ring is not rings[0]
            if (area < 0) != is_hole: en = -en
            run = np.concatenate([[0], np.cumsum(np.linalg.norm(e, axis=1))])
            for k in range(len(r)):
                a, b, m = r[k], r[(k + 1) % len(r)], np.r_[en[k], 0]
                o = m[:2] * bevel
                zs = z - bevel
                quad = A([[*(a), z], [*(b), z], [*(b + o), zs], [*(a + o), zs], [*(b + o), -zs], [*(a + o), -zs], [*b, -z], [*a, -z]])
                nn = A([[0, 0, 1.], [0, 0, 1.], m, m, m, m, [0, 0, -1.], [0, 0, -1.]])
                uv = A([[z, run[k]], [z, run[k + 1]], [zs, run[k + 1]], [zs, run[k]], [-zs, run[k + 1]], [-zs, run[k]], [-z, run[k + 1]], [-z, run[k]]])
                f = A([(0, 1, 2), (0, 2, 3), (3, 2, 4), (3, 4, 5), (5, 4, 6), (5, 6, 7)])
                g = np.cross(quad[f[2, 1]] - quad[f[2, 0]], quad[f[2, 2]] - quad[f[2, 0]])
                if g @ m < 0: f = f[:, ::-1]
                put(quad, nn, uv, f)
        return self.add(np.vstack(V), np.vstack(N), np.vstack(U), np.vstack(T), look, at, rot)

    def solid(self, v, f, look, crease=40, at=(0, 0, 0), rot=None, uv=None, group="surface", tint=None):
        """Any closed triangle mesh: normals smoothed under crease degrees,
        mapped from its three sides."""
        v, f = A(v, float), A(f, int).reshape(-1, 3)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        flat = unit(fn)
        order = np.argsort(f.ravel(), kind="stable")
        corner = np.zeros((len(f) * 3, 3))
        cut = np.cos(np.radians(crease))
        starts = np.searchsorted(f.ravel()[order], np.arange(len(v) + 1))
        for i in range(len(v)):
            c = order[starts[i]:starts[i + 1]]
            t = c // 3
            like = flat[t] @ flat[t].T > cut
            corner[c] = like @ fn[t]
        corner = unit(corner)
        V = v[f.ravel()]
        side = np.repeat(np.argmax(np.abs(flat), 1), 3)
        if uv is None:
            U = np.where((side == 0)[:, None], V[:, [2, 1]], np.where((side == 1)[:, None], V[:, [0, 2]], V[:, [0, 1]]))
        else: U = A(uv)[f.ravel()]
        key = np.round(np.c_[V, corner, U] * 1e5).astype(np.int64)
        _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
        part = self.add(V[first], corner[first], U[first], back.ravel().reshape(-1, 3), look, at, rot, group)
        if tint is not None: part["tint"] = A(tint)[f.ravel()][first]
        return part

    # -- the way out -----------------------------------------------------------
    def bounds(self):
        v = np.vstack([p["v"] for p in self.parts])
        return v.min(0), v.max(0)

    def settle(self, centre=True):
        lo, hi = self.bounds()
        shift = A([-(lo[0] + hi[0]) / 2 if centre else 0, -lo[1], -(lo[2] + hi[2]) / 2 if centre else 0])
        for p in self.parts: p["v"] = p["v"] + shift
        return shift

    def shade(self, rays_=64, far=.6, floor=True):
        v = np.vstack([p["v"] for p in self.parts])
        base = np.cumsum([0] + [len(p["v"]) for p in self.parts])
        f = np.vstack([p["f"] + o for p, o in zip(self.parts, base)])
        scene = rays.Scene(v, f)
        n = np.vstack([p["n"] for p in self.parts])
        sky = scene.sky(v + n * .001, n, rays_, far, v[:, 1].min() - .002 if floor else -1e30)
        for p, o in zip(self.parts, base): p["sky"] = np.clip(sky[o:o + len(p["v"])] * 1.08, 0.04, 1)

    def surfaces(self):
        out = []
        for group in dict.fromkeys(p["group"] for p in self.parts):
            g = [p for p in self.parts if p["group"] == group]
            base = np.cumsum([0] + [len(p["v"]) for p in g])
            out.append(dict(
                name=group, vertex=np.vstack([p["v"] for p in g]), normal=np.vstack([p["n"] for p in g]),
                uv=np.vstack([p["uv"] for p in g]),
                uv2=np.vstack([np.tile([p["s"], p["finish"]], (len(p["v"]), 1)) for p in g]),
                color=np.vstack([np.c_[tint(p), p.get("sky", np.ones(len(p["v"])))] for p in g]),
                index=np.vstack([p["f"][:, ::-1] + o for p, o in zip(g, base)]).ravel()))
        return out

    def write(self, out="props", settle=True, far=.6, target=0, floor=True, **extra):
        if settle: self.settle()
        self.shade(far=far, floor=floor)
        s = self.surfaces()
        for row in s: row["target"] = target
        mesh.write(self.name, out, s + self.other, **extra)
        print(f"{self.name:22s}", sum(len(p["f"]) for p in self.parts), "tris", (self.bounds()[1] - self.bounds()[0]).round(2))
