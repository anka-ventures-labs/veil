"""Hair, beards, hats, helmets, and the things people carry.
  python3 people/make/gear.py WORK [name ...]

Headgear is shaped on the envelope of every head of that sex, so no skull can
come through whichever face wears it. Props stand in their own space: the grip
at the origin, the long axis up +Y, the working side toward +Z."""
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter1d

import hair as strand
import tresses
from out import open_sky, write
from raw import Raw
from rig import turn, unit
from wardrobe import (BADGE, COTTON, DAMASK, EXTRA, FELT, FUR, GAUZE, GOLD, HAIR, HEMP, IRON, LAMELLA, LEATHER, LEGS, MAIN, METAL, NYLON,
                      QUILT, RIVET, SASH, SHOE, SILK, STRAW, TRIM, UNDER, WOOD, Piece, facing, join, normals, ribbon, step)

none = lambda p: np.zeros((len(p), 1))
AZ = np.linspace(-np.pi, np.pi, 73)
EL = np.linspace(-0.9, np.pi / 2, 40)


class Skull:
    """Distance to the outermost skin of all heads, by direction."""

    def __init__(self, work, sex):
        names = [p.stem for p in sorted((Path(work) / "out").glob(f"head_{sex}*.bin"))]
        if sex == "m":
            names += [p.stem for p in sorted((Path(work) / "out").glob("head_s*.bin"))]
        eye, each = None, []
        for n in names:
            raw = Raw(Path(work) / "out" / n)
            a = raw.a
            if eye is None:
                e = a["at"][a["color"][:, 2] > 0.5]
                eye = e.mean(0) * [0, 1, 1]
                self.eye, self.c = eye, eye + [0, 0.022, -0.080]
                self.bones = raw.info["bones"]
            t = a["at"][a["index"][(a["color"][a["index"]][:, :, 2:] < 0.5).all((1, 2))]]
            b = np.random.default_rng(1).dirichlet([0.7] * 3, 60)
            p = np.einsum("qk,tkd->tqd", b, t).reshape(-1, 3) - self.c
            d = np.linalg.norm(p, axis=1)
            az, el = np.arctan2(p[:, 0], p[:, 2]), np.arcsin(p[:, 1] / d)
            i = np.clip(np.round((el - EL[0]) / (EL[1] - EL[0])).astype(int), 0, len(EL) - 1)
            j = np.round((az + np.pi) / (AZ[1] - AZ[0])).astype(int)
            ears = (np.abs(p[:, 0]) > 0.080) & (p[:, 1] < 0.012)
            r = np.zeros((len(EL), len(AZ)))
            np.maximum.at(r, (i[~ears], j[~ears]), d[~ears])
            r[:, 0] = r[:, -1] = np.maximum(r[:, 0], r[:, -1])
            for i in range(len(EL)):  # fill the thin cells near the crown
                ok = r[i] > 0.03
                r[i] = np.interp(AZ, AZ[ok], r[i][ok]) if ok.any() else r[i - 1]
            each.append(gaussian_filter1d(r, 0.8, 0))
        # The outermost of all, for hats; and the middle one, for hair: a skull
        # that comes through the hair is hair too.
        self.r = r = np.max(each, 0)
        self.lean = np.mean(each, 0)
        self.sex = sex
        self.brow = 0.030          # heights over the skull centre
        self.line = 0.052          # hairline in front
        self.ear = -0.022
        self.nape = -0.060
        self.crown = float(r[-1].mean())

    def out(self, az, el, lean=False):
        r = self.lean if lean else self.r
        az = (np.asarray(az, float) + np.pi) % (2 * np.pi) - np.pi
        i = np.clip((np.asarray(el, float) - EL[0]) / (EL[1] - EL[0]), 0, len(EL) - 1.001)
        j = np.clip((az + np.pi) / (AZ[1] - AZ[0]), 0, len(AZ) - 1.001)
        a, b = i.astype(int), j.astype(int)
        u, v = i - a, j - b
        return (r[a, b] * (1 - u) + r[a + 1, b] * u) * (1 - v) + (r[a, b + 1] * (1 - u) + r[a + 1, b + 1] * u) * v

    def way(self, az, el):
        return np.stack([np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el)], -1)

    def on(self, az, el, lift=0.0):
        az, el = np.broadcast_arrays(np.asarray(az, float), np.asarray(el, float))
        return self.c + self.way(az, el) * (self.out(az, el) + lift)[..., None]

    def level(self, az, y):
        """Elevation at which the skin is y above the centre."""
        az, y = np.broadcast_arrays(np.asarray(az, float), np.asarray(y, float))
        e = np.linspace(-0.85, np.pi / 2, 160)
        out = np.zeros(az.shape)
        for i in np.ndindex(az.shape):
            h = np.sin(e) * self.out(np.full(160, az[i]), e)
            out[i] = np.interp(y[i], np.maximum.accumulate(h), e)
        return out

    def edge(self, az, front, side, back):
        """A line round the head, by heights in front, over the ears, behind."""
        k = np.cos(az)
        return np.where(k > 0, side + (front - side) * np.abs(k) ** 1.3, side + (back - side) * np.abs(k) ** 1.3)


def ringed(rows, slot, stuff, c, edge=True):
    """Rows (R, n, 3) of open rings, closed and turned outward."""
    g = np.asarray(rows, float)
    g = np.concatenate([g, g[:, :1]], 1)
    return facing(ribbon(np.swapaxes(g, 0, 1), slot, stuff, none, edge=edge), c)


def lathe(profile, slot, stuff, n=16, at=(0, 0, 0), axis=(0, 1, 0), edge=False, squash=1.0):
    """profile: [(radius, height)] turned about an axis."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    y = unit(np.array(axis, float))
    x = unit(np.cross(y, [0, 0, 1.0]) if abs(y[2]) < 0.9 else np.cross(y, [1.0, 0, 0]))
    z = np.cross(x, y)
    rows = [np.array(at) + y * h + (x * np.sin(a)[:, None] + z * np.cos(a)[:, None] * squash) * r for r, h in profile]
    g = np.stack(rows)
    g = np.concatenate([g, g[:, :1]], 1)
    p = ribbon(np.swapaxes(g, 0, 1), slot, stuff, none, edge=edge)
    n_ = np.cross(p.at[p.index[:, 1]] - p.at[p.index[:, 0]], p.at[p.index[:, 2]] - p.at[p.index[:, 0]])
    m = p.at[p.index].mean(1) - at
    m = m - (m @ y)[:, None] * y
    if (n_ * m).sum() < 0:
        p.index = p.index[:, ::-1]
    p.normal = normals(p.at, p.index)
    return p


def rod(points, radius, slot, stuff, sides=8, tip=True):
    """A round bar along a line of points."""
    p = np.asarray(points, float)
    d = unit(np.gradient(p, axis=0))
    x = np.empty_like(p)
    ref = np.array([1.0, 0, 0]) if abs(d[0][0]) < 0.8 else np.array([0, 0, 1.0])
    for i in range(len(p)):
        ref = unit(ref - d[i] * (ref @ d[i]))
        x[i] = ref
    z = np.cross(d, x)
    r = np.broadcast_to(np.asarray(radius, float), (len(p),))
    if tip:
        p = np.concatenate([p[:1], p, p[-1:]]); x = np.concatenate([x[:1], x, x[-1:]]); z = np.concatenate([z[:1], z, z[-1:]])
        r = np.concatenate([[1e-4], r, [1e-4]])
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    rows = p[:, None] + (x[:, None] * np.cos(a)[:, None] + z[:, None] * np.sin(a)[:, None]) * r[:, None, None]
    g = np.concatenate([rows, rows[:, :1]], 1)
    q = ribbon(np.swapaxes(g, 0, 1), slot, stuff, none, edge=False)
    n = np.cross(q.at[q.index[:, 1]] - q.at[q.index[:, 0]], q.at[q.index[:, 2]] - q.at[q.index[:, 0]])
    axis = np.repeat(p[None], sides + 1, 0).reshape(-1, 3)
    if (n * (q.at[q.index].mean(1) - axis[q.index].mean(1))).sum() < 0:
        q.index = q.index[:, ::-1]
    q.normal = normals(q.at, q.index)
    return q


def slab(outline, thick, slot, stuff, r=np.eye(3), t=(0, 0, 0), bevel=0.0, fold=None):
    """A flat plate from an outline in x, y; the thickness is along z.
    Convex outlines only."""
    o = np.asarray(outline, float)
    c = o.mean(0)
    rows = []
    for s, z in ((0.0, -1), (1 - bevel, -1), (1.0, -1 + 2 * (bevel > 0) * 0.5), (1.0, 1 - 2 * (bevel > 0) * 0.5), (1 - bevel, 1), (0.0, 1)):
        q = c + (o - c) * s
        rows.append(np.column_stack([q, np.full(len(q), z * thick / 2)]))
    g = np.stack(rows)
    if fold is not None:
        g[..., 2] += fold(g[..., 0], g[..., 1])
    g = np.concatenate([g, g[:, :1]], 1)
    p = ribbon(np.swapaxes(g, 0, 1), slot, stuff, none, edge=False)
    # Hard edges: split the faces from each other.
    p = split(p, 0.6)
    m = p.at[p.index].mean(1) - np.append(c, 0)
    n = np.cross(p.at[p.index[:, 1]] - p.at[p.index[:, 0]], p.at[p.index[:, 2]] - p.at[p.index[:, 0]])
    if (n * m).sum() < 0:
        p.index = p.index[:, ::-1]
        p.normal = -p.normal
    p.uv = p.at[:, :2] + p.at[:, 2:]
    return p.moved(r, t)


def split(p, least):
    """Points of their own where faces meet at a sharp angle."""
    at, uv = p.at[p.index].reshape(-1, 3), p.uv[p.index].reshape(-1, 2)
    fn = np.cross(at[1::3] - at[0::3], at[2::3] - at[0::3])
    big = np.linalg.norm(fn, axis=1)
    keep = big > 1e-10
    at, uv, fn = at.reshape(-1, 3, 3)[keep].reshape(-1, 3), uv.reshape(-1, 3, 2)[keep].reshape(-1, 2), fn[keep]
    unitn = np.repeat(fn / big[keep][:, None], 3, 0)
    key = np.unique(np.round(at * 2e4).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
    n = np.zeros_like(at)
    order = np.argsort(key)
    cuts = np.flatnonzero(np.diff(key[order])) + 1
    for g in np.split(order, cuts):
        near = unitn[g] @ unitn[g].T > least
        n[g] = near @ np.repeat(fn, 3, 0)[g]
    n = unit(n)
    q = Piece(at, np.arange(len(at)).reshape(-1, 3), uv, none(at), p.slot[0], p.stuff[0], normal=n)
    return weld(q)


def weld(p):
    k = np.concatenate([np.round(p.at * 2e4), np.round(p.normal * 50), np.round(p.uv * 2e3)], 1).astype(np.int64)
    _, first, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    inv = inv.ravel()
    q = Piece(p.at[first], inv[p.index], p.uv[first], p.w[first], 0, 0, edge=p.edge[first], sway=p.sway[first], normal=p.normal[first], code2=p.badge[first])
    q.slot, q.stuff = p.slot[first], p.stuff[first]
    return q


def round_box(size, slot, stuff, r=np.eye(3), t=(0, 0, 0), corner=0.12):
    x, y, z = np.array(size) / 2
    b = corner * min(x, y)
    return slab([(-x + b, -y), (x - b, -y), (x, -y + b), (x, y - b), (x - b, y), (-x + b, y), (-x, y - b), (-x, -y + b)], z * 2, slot, stuff, r, t, bevel=min(0.12, 0.25 * z / max(x, y)))


# ---- hair -----------------------------------------------------------------
def noise(seed, n, wide):
    r = np.random.default_rng(seed).normal(size=n)
    r = gaussian_filter1d(r, wide, mode="wrap")
    return r / r.std()


def height(h, a, e, t, puff):
    """How far out combed hair lies: out of the scalp where it begins, a
    little behind the painted hairline, and full above."""
    k = step(t, 0.0, 0.45)
    return h.out(a, e, True) * (1 - k) + h.out(a, e) * k - 0.0025 * (1 - step(t, 0.0, 0.10)) + puff * step(t, 0.06, 0.55)


def combed(h, goal, puff=0.008, low=None, n=120, rows=13, part=0.0, seed=3, slot=MAIN):
    """Hair drawn back over the skull to a knot. goal: (az, el)."""
    az = np.linspace(-np.pi, np.pi, n, endpoint=False)
    front, side, back = low or (h.line, h.ear + 0.012, h.nape)
    y = h.edge(az, front, side, back)
    # The temples step back from the brow.
    y = y + 0.007 + 0.010 * np.exp(-((np.abs(az) - 0.75) / 0.25) ** 2)
    e0 = h.level(az, y)
    d0, d1 = h.way(az, e0), h.way(np.array(goal[0]), np.array(goal[1]))
    ang = np.arccos(np.clip(d0 @ d1, -1, 1))
    ridge = noise(seed, n, 1.1) * 0.0011 + noise(seed + 1, n, 3) * 0.0012
    out = []
    for t in np.linspace(0, 0.93, rows):
        d = (np.sin((1 - t) * ang)[:, None] * d0 + np.sin(t * ang)[:, None] * d1) / np.sin(ang)[:, None]
        a, e = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(np.clip(d[:, 1], -1, 1))
        out.append(h.c + d * (height(h, a, e, t, puff) + ridge * step(t, 0, 0.3))[:, None])
    p = ringed(out, slot, HAIR, h.c)
    run = np.repeat(np.linspace(0, 1, rows)[None], n + 1, 0)
    p.uv = np.stack([np.repeat(np.linspace(0, 0.55, n + 1), rows), (run * 0.2).ravel()], 1)
    # It begins under the scalp; strands of their own cover the place (loose).
    p.edge = np.full(p.edge.shape, 0.08)
    return p


def loose(work, name, h, goal, puff, low, knot, size, seed=1, locks=84, fly=60, more=None):
    """Strands over the combed shell of hair: locks that hide where it begins,
    single hairs standing off it, and hairs that slipped from the knot."""
    c = strand.Cards(seed)
    r = c.rng
    front, side, back = low or (h.line, h.ear + 0.012, h.nape)
    d1 = h.way(np.array(goal[0]), np.array(goal[1]))
    root = (np.array([h.bones.index("Head"), 0, 0, 0]), np.array([1.0, 0, 0, 0]))

    def line(az, t, lift):
        y = h.edge(np.array(az), front, side, back) + 0.007 + 0.010 * np.exp(-((abs(az) - 0.75) / 0.25) ** 2)
        d0 = h.way(np.array(az), h.level(np.array(az), y))
        ang = np.arccos(np.clip(d0 @ d1, -1, 1))
        d = (np.sin((1 - t) * ang)[:, None] * d0 + np.sin(t * ang)[:, None] * d1) / np.sin(ang)
        a, e = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(np.clip(d[:, 1], -1, 1))
        return h.c + d * (height(h, a, e, t, puff) + 0.0015 * step(t, 0, 0.1) + 0.0025 * (1 - step(t, 0, 0.1)) + lift)[:, None], d

    def lay(p, d, wide, kind, sky, thin, key):
        c.add(p, np.cross(np.gradient(p, axis=0), d), d, wide, kind, root, sky=sky, thin=thin, key=key)

    for i in range(locks):
        az = -np.pi + 2 * np.pi * (i + r.random()) / locks
        # On the forehead they begin at the hairline, elsewhere among the short
        # hair below it, one lower than the next.
        t = np.linspace(r.uniform(-0.03, 0.05) if abs(az) < 0.95 else r.uniform(-0.24, 0.02), r.uniform(0.28, 0.5), 5)
        p, d = line(az, t, 0.0006 + 0.0012 * np.sin(np.pi * np.linspace(0, 1, 5)) + r.uniform(0, 0.0006))
        lay(p, d, r.uniform(0.010, 0.017), strand.LOCK, 0.9, r.uniform(0.5, 0.95), 0)
    for i in range(fly):
        a0, t0 = r.uniform(-np.pi, np.pi), r.uniform(-0.03, 0.70)
        t = t0 + np.linspace(0, r.uniform(0.10, 0.28), 5)
        s = np.linspace(0, 1, 5)
        p, d = line(a0, t, 0.001 + r.uniform(0.001, 0.0065) * s ** 1.5)
        p = p + np.cross(d, [0, 1.0, 0]) * (r.normal(0, 0.006) * s ** 2)[:, None]
        lay(p, d, r.uniform(0.005, 0.010), strand.WISP, 1.0, r.uniform(0.4, 0.8), 1)
    if knot is not None:
        for i in range(34):
            w = unit(r.normal(size=3)); u = unit(np.cross(w, r.normal(size=3)))
            a = np.linspace(0, r.uniform(0.9, 1.8), 5)
            d = u * np.cos(a)[:, None] + w * np.sin(a)[:, None]
            grow_ = size * r.uniform(0.95, 1.10) + 0.010 * r.random() * np.linspace(0, 1, 5) ** 2
            lay(knot + d * grow_[:, None], d, 0.007, strand.WISP, 1.0, 0.6, 2)
    # Locks that hang (tresses.py), and who carries them.
    for path, across, wide in more[0] if more else ():
        d = unit(np.cross(unit(np.gradient(path, axis=0)), across))
        if (d * (path - h.c) * [1, 0, 1]).sum() < 0:
            d = -d
        c.add(path, across, d, wide * (1 - 0.35 * np.linspace(0, 1, len(path))), strand.LOCK, root, sky=0.9, thin=r.uniform(0.7, 1.0), key=3, sway=0.5)
    a = c.done()
    if more:
        a["joint"], a["weight"] = more[1](a["at"])
    write(Path(work) / "out" / f"hair_{name}", {"kind": "hair", "rig": h.sex, "bones": h.bones}, **a)


def bun(at, axis, size, slot=MAIN, turns=2.0, seed=5, tall=1.0, n=40):
    """A coiled knot: a rope of hair wound on itself."""
    y = unit(np.array(axis, float)); x = unit(np.cross(y, [0, 0.3, 1.0])); z = np.cross(x, y)
    t = np.linspace(0, 1, int(n * turns))
    a = t * turns * 2 * np.pi
    r = size * (0.62 - 0.45 * t ** 1.3)
    line = np.array(at) + (x * np.cos(a)[:, None] + z * np.sin(a)[:, None]) * r[:, None] + y * (size * tall * (0.25 + 0.95 * t))[:, None]
    p = rod(line, size * (0.44 - 0.10 * t), slot, HAIR, sides=9)
    p.uv = np.stack([p.uv[:, 0] * 1.5, p.uv[:, 1]], 1)[:, ::1]
    core = lathe([(1e-4, size * tall * 1.0), (size * 0.5, size * tall * 0.75), (size * 0.8, 0.3 * size), (size * 0.75, -0.2 * size)], slot, HAIR, 14, at, y)
    return [p, core]


def pin(a, b, slot=METAL, stuff=GOLD, r=0.0022, head=None):
    out = [rod(np.linspace(a, b, 4), [r * 0.7, r, r, r * 1.2], slot, stuff, 6)]
    if head:
        out.append(lathe([(1e-4, -head), (head * 0.8, -head * 0.6), (head, 0), (head * 0.8, head * 0.6), (1e-4, head)], slot, stuff, 8, b))
    return out


def beard(h, face, long_, wide, moustache=True, layers=3, seed=1, curl=0.0, full=False):
    """Layered sheets of strands under the chin and over the lip."""
    out = []
    rng = np.random.default_rng(seed)
    front = lambda x, y: face(x, y)
    chin_y = h.eye[1] - 0.100
    for k in range(layers):
        u = np.linspace(-1, 1, 13)
        v = np.linspace(0, 1, 9)
        w0 = wide * (1 - 0.12 * k)
        top = chin_y + (0.010 - 0.010 * k) + (0.030 * np.abs(u) ** 2.2 if full else 0.004 * u * u)
        g = np.zeros((13, 9, 3))
        length = long_ * (1 - 0.35 * np.abs(u) ** 1.6) * (1 - 0.10 * k)
        for i, a in enumerate(u):
            x0 = a * w0
            z0 = front(x0, top[i]) + 0.0015
            narrow = 1 - 0.55 * v ** 1.2
            fall = length[i] * v
            y = top[i] - fall
            zz = z0 + 0.010 * np.sin(np.clip(v * 3, 0, np.pi / 2)) - 0.020 * v * v * long_ / 0.12 - 0.006 * k * v + 0.004 * np.sin(v * 5 + a * 3 + k * 2)
            g[i] = np.stack([x0 * narrow + 0.004 * np.sin(v * 4 + k * 2.1 + a * 2) * v + curl * v * v, y, zz], 1)
        p = ribbon(np.swapaxes(g, 0, 1), MAIN, HAIR, none)
        uu, vv = np.meshgrid(u, v, indexing="xy")
        p.uv = np.stack([(uu * wide + 0.37 * k).ravel(), (vv * long_).ravel()], 1)
        p.edge = (0.08 * np.minimum(np.minimum((1 - np.abs(uu)) * 1.4, 1 - vv ** 1.1), 0.30 + vv * 3) * 0.66).ravel()
        p.normal = unit(p.normal * np.sign((p.normal @ [0, 0.1, 1.0]).mean()) * 0.6 + np.array([0, 0.2, 0.8]))
        out.append(p)
    if moustache:
        for sx in (-1, 1):
            for k in range(2):
                v = np.linspace(0, 1, 8)
                cx = sx * (0.004 + 0.034 * v)
                cy = h.eye[1] - 0.0605 - 0.004 * k - 0.004 * v - 0.030 * v ** 2.6 * (1.3 if long_ > 0.06 else 0.6)
                rows = []
                for q, dy in ((0, 0.0045), (0.5, 0.0), (1, -0.007)):
                    y = cy + dy * (1 - 0.35 * v)
                    rows.append(np.stack([cx, y, np.array([front(a, b) for a, b in zip(cx, y)]) + 0.0010 + 0.0018 * (1 - abs(q - 0.4)) + 0.0008 * k], 1))
                p = ribbon(np.stack(rows, 1), MAIN, HAIR, none)
                p.uv = p.uv[:, ::1]
                vv = np.repeat(v, 3)
                p.edge = 0.08 * np.minimum(0.62, np.minimum((1 - vv) * 1.3, 0.25 + vv * 3)) * np.tile([0.45, 1, 0.25], 8)
                p.normal = unit(p.normal * np.sign((p.normal @ [0, 0, 1.0]).mean()) + np.array([0, 0.1, 0.6]))
                out.append(p)
    return out


# ---- hats ------------------------------------------------------------------
def snug(h, low, high, lift, slot, stuff, n=72, rows=6, bulge=0.0, grain=None):
    """A band on the head between two lines of (front, side, back) heights."""
    az = np.linspace(-np.pi, np.pi, n, endpoint=False)
    a, b = h.level(az, h.edge(az, *low)), h.level(az, h.edge(az, *high))
    g = []
    for t in np.linspace(0, 1, rows):
        e = a + (b - a) * t
        w = lift + bulge * np.sin(np.pi * t) ** 0.7
        if grain is not None:
            w = w + grain(az, t)
        g.append(h.on(az, e, w))
    # Turn the lower edge in.
    g.insert(0, h.on(az, a + 0.02, 0.0005))
    return ringed(g, slot, stuff, h.c)


def crown_cap(h, low, lift, slot, stuff, n=72, rows=10, grow=0.0, grain=None, top=None):
    """A cap over the whole skull above a line."""
    az = np.linspace(-np.pi, np.pi, n, endpoint=False)
    a = h.level(az, h.edge(az, *low))
    g = [h.on(az, a + 0.02, 0.0005)]
    for t in np.linspace(0, 0.985, rows):
        e = a + (np.pi / 2 - a) * t
        w = lift + grow * step(t, 0, 0.7)
        if grain is not None:
            w = w + grain(az, t)
        g.append(h.on(az, e, w))
    return ringed(g, slot, stuff, h.c)


def base_ring(h, az, low, lift):
    return h.on(az, h.level(az, h.edge(az, *low)), lift)


def square_ring(az, x, z, power=4.0):
    k = (np.abs(np.sin(az) / x) ** power + np.abs(np.cos(az) / z) ** power) ** (-1 / power)
    return np.stack([np.sin(az) * k, np.zeros(len(az)), np.cos(az) * k], 1)


def scholar_cap(h):
    """The four-cornered flat-topped cap of Ming gentlemen."""
    az = np.linspace(-np.pi, np.pi, 72, endpoint=False)
    b = base_ring(h, az, (h.line - 0.006, h.ear + 0.030, h.nape + 0.050), 0.004)
    top = h.c + square_ring(az, 0.100, 0.106, 9) + [0, 0.152, -0.010]
    g = [b + (h.c - b) * 0.02]
    for t in np.linspace(0, 1, 8):
        p = b * (1 - t) + top * t
        p = p + (p - h.c) * [1, 0, 1] * (0.03 * np.sin(np.pi * t) - 0.10 * (1 - t) * t)[..., None]
        g.append(p)
    sag = 0.010
    for s in (0.985, 0.8, 0.5, 0.2, 0.01):
        q = h.c + square_ring(az, 0.100 * s, 0.106 * s, 9) + [0, 0.152 + 0.002 - sag * (1 - s ** 2), -0.010]
        g.append(q)
    p = ringed(g, MAIN, GAUZE, h.c)
    band = snug(h, (h.line - 0.008, h.ear + 0.028, h.nape + 0.048), (h.line + 0.012, h.ear + 0.050, h.nape + 0.070), 0.0065, TRIM, SILK, rows=3)
    return [creased(p, 0.5), band]


def creased(p, least=0.6):
    q = split(p, least)
    q.edge = np.ones(len(q.at))
    return q


def six_panel_cap(h):
    """Six gores sewn to a button: the everyday cap of traders."""
    groove = lambda az, t: -0.0035 * np.exp(-(((az * 6 / (2 * np.pi)) % 1 - 0.5) / 0.055) ** 2) * step(1.02 - t, 0, 0.1)
    cap = crown_cap(h, (h.line - 0.004, h.ear + 0.034, h.nape + 0.048), 0.007, MAIN, SILK, n=96, rows=10, grow=0.012, grain=groove)
    band = snug(h, (h.line - 0.008, h.ear + 0.030, h.nape + 0.044), (h.line + 0.014, h.ear + 0.052, h.nape + 0.066), 0.0095, TRIM, SILK, rows=3)
    top = h.on(np.array(0.0), np.array(np.pi / 2), 0.016)
    return [cap, band, lathe([(0.008, -0.004), (0.0095, 0.002), (0.006, 0.008), (1e-4, 0.010)], TRIM, SILK, 10, top)]


def headscarf(h, seed=2, tails=True):
    """A cloth wound round the head and knotted at the back."""
    f1, f2 = noise(seed, 96, 2.5), noise(seed + 4, 96, 5)
    crease = lambda az, t: 0.0030 * np.sin(az * 2.2 + t * 9 + f2[np.round((az + np.pi) / (2 * np.pi) * 96).astype(int) % 96]) * step(t, 0, 0.2)
    cap = crown_cap(h, (h.line - 0.010, h.ear + 0.022, h.nape + 0.030), 0.009, MAIN, HEMP, n=96, rows=12, grow=0.014, grain=crease)
    out = [cap]
    for i, up in enumerate((0.0, 0.016, 0.030)):
        g = lambda az, t, i=i: 0.0018 * np.sin(az * 5 + i * 2 + t * 4) + 0.002 * f1[np.round((az + np.pi) / (2 * np.pi) * 96).astype(int) % 96] * 0.6
        out.append(snug(h, (h.line - 0.014 + up, h.ear + 0.018 + up * 0.8, h.nape + 0.026 + up * 0.7), (h.line + 0.010 + up, h.ear + 0.040 + up * 0.8, h.nape + 0.046 + up * 0.7), 0.013 - 0.0015 * i, MAIN, HEMP, n=96, rows=5, bulge=0.004, grain=g))
    if tails:
        k = h.on(np.array(np.pi), h.level(np.array(np.pi), h.nape + 0.05), 0.014)
        out.append(lathe([(1e-4, -0.014), (0.013, -0.008), (0.016, 0), (0.012, 0.009), (1e-4, 0.014)], MAIN, HEMP, 10, k, (1, 0.2, 0)))
        for sx in (-1, 1):
            t = np.linspace(0, 1, 8)
            mid = k + np.stack([sx * (0.012 + 0.030 * t), 0.004 - 0.105 * t ** 1.2, -0.012 - 0.012 * np.sin(t * 2.6)], 1)
            rows = np.stack([mid + np.array([sx * q * (0.008 + 0.016 * t_), 0.004 * q, 0.004 * np.cos(q * 2)]) for t_ in t for q in (-1, -0.3, 0.4, 1)]).reshape(8, 4, 8, 3)
            grid = np.stack([[rows[i, j, i] for j in range(4)] for i in range(8)])
            out.append(facing(ribbon(grid, MAIN, HEMP, none), k + [0, 0, 0.1]))
    return out


def straw_hat(h, r=0.235, tall=0.135):
    """A wide cone of plaited bamboo and leaf, with a chin cord."""
    top = h.c + [0, h.crown + 0.055, -0.004]
    prof = [(1e-4, 0.0), (0.018, -0.010), (0.07, -0.046), (0.13, -0.080), (0.19, -0.112), (r, -tall), (r + 0.004, -tall - 0.003), (r - 0.002, -tall - 0.006), (0.19, -0.118), (0.13, -0.088), (0.10, -0.072)]
    hat = lathe(prof, MAIN, STRAW, 48, top)
    a = np.repeat(np.linspace(0, 1, 49), len(prof))
    run = np.tile(np.r_[0, np.cumsum(np.hypot(*np.diff(np.array(prof), axis=0).T))], 49)
    hat.uv = np.stack([a * 0.9, run], 1)
    hat.edge = np.tile(np.interp(np.arange(len(prof)), [0, 4, 5, 6, 7, 10], [0.08, 0.02, 0, 0, 0, 0.08]), 49)
    band = snug(h, (h.line + 0.008, h.ear + 0.055, h.nape + 0.075), (h.line + 0.030, h.ear + 0.075, h.nape + 0.095), 0.007, TRIM, HEMP, rows=3)
    out = [hat, band]
    for sx in (-1, 1):
        t = np.linspace(0, 1, 12)
        a0 = h.c + [sx * 0.088, 0.045, 0.010]
        a1 = h.eye + [sx * 0.004, -0.124, -0.030]
        line = a0 * (1 - t[:, None]) + a1 * t[:, None]
        line[:, 0] += sx * 0.026 * np.sin(np.pi * t) ** 0.8
        line[:, 2] += 0.004
        out.append(rod(line, 0.0019, TRIM, HEMP, 5))
    return out


def felt_hat(h, tassel=True, brim=0.045, up=0.018):
    """A round felt hat with a rolled brim, worn over a cloth."""
    az = np.linspace(-np.pi, np.pi, 64, endpoint=False)
    low = (h.line - 0.008, h.ear + 0.030, h.nape + 0.045)
    cap = crown_cap(h, low, 0.010, MAIN, FELT, n=64, rows=10, grow=0.022, grain=lambda a, t: 0.0025 * np.sin(a * 3 + 1) * np.sin(t * 3))
    b = base_ring(h, az, low, 0.010)
    o = unit((b - h.c) * [1, 0, 1])
    wob = 1 + 0.12 * np.sin(az * 2 + 0.7) + 0.05 * np.sin(az * 5)
    rows = [b, b + o * (brim * 0.5 * wob)[:, None] + [0, 0.001, 0], b + o * (brim * wob)[:, None] + [0, up, 0], b + o * ((brim + 0.004) * wob)[:, None] + [0, up + 0.006, 0],
            b + o * ((brim - 0.003) * wob)[:, None] + [0, up + 0.007, 0], b + o * (brim * 0.45 * wob)[:, None] + [0, 0.008, 0], b + o * 0.002 + [0, 0.010, 0]]
    out = [cap, facing(ringed(rows, MAIN, FELT, h.c), h.c - [0, 1.0, 0])]
    band = snug(h, (low[0] + 0.008, low[1] + 0.008, low[2] + 0.008), (low[0] + 0.026, low[1] + 0.026, low[2] + 0.026), 0.013, TRIM, SILK, rows=3)
    out.append(band)
    if tassel:
        out += plume(h.on(np.array(0.0), np.array(np.pi / 2), 0.030), 0.055, 0.03)
    return out


def plume(at, long_, spread, slot=SASH, up=0.012, n=18, seed=3):
    """A tassel of dyed yak hair falling from a point."""
    out = []
    for k in range(2):
        a = np.linspace(0, 2 * np.pi, n, endpoint=False) + k * 0.17
        rows = []
        for t in np.linspace(0, 1, 6):
            r = 0.003 + spread * (np.sin(np.clip(t * 1.7, 0, np.pi / 2)) * (1 - 0.18 * k))
            wob = 1 + 0.10 * noise(seed + k, n, 1.0) * t
            rows.append(at + np.stack([np.sin(a) * r * wob, up * np.sin(np.pi * min(t * 2, 1)) - long_ * t ** 1.5 * (1 - 0.1 * k) * np.ones(n), np.cos(a) * r * wob], 1))
        p = ringed(rows, slot, HAIR, np.array(at) - [0, 0.02, 0])
        t = np.tile(np.linspace(0, 1, 6), n + 1)
        p.uv = np.stack([np.repeat(np.linspace(0, 0.12, n + 1), 6), t * long_], 1)
        p.edge = 0.08 * (1 - t ** 1.5) * 0.95
        p.sway = t
        out.append(p)
    out.append(lathe([(1e-4, 0.020), (0.006, 0.016), (0.008, 0.008), (0.006, 0.0), (0.004, -0.004)], METAL, IRON, 10, at))
    return out


def fur_hat(h):
    """A winter cap with fur flaps turned up round the brow."""
    cap = crown_cap(h, (h.line, h.ear + 0.03, h.nape + 0.04), 0.012, MAIN, SILK, n=72, rows=9, grow=0.018)
    fur = snug(h, (h.line - 0.012, h.ear - 0.004, h.nape + 0.004), (h.line + 0.048, h.ear + 0.062, h.nape + 0.066), 0.013, TRIM, FUR, n=72, rows=8, bulge=0.016, grain=lambda a, t: 0.0018 * np.sin(a * 23 + t * 13) + 0.0015 * np.sin(a * 41 - t * 9))
    return [cap, fur]


def winged_hat(h, wings=True, slot=MAIN):
    """The black gauze hat of officials: a low front, a higher back lobe, and
    two stiff wings that stand out level behind the ears."""
    low = (h.line - 0.010, h.ear + 0.026, h.nape + 0.036)
    cap = crown_cap(h, low, 0.006, slot, GAUZE, n=72, rows=10, grow=0.010)
    az = np.linspace(-np.pi, np.pi, 56, endpoint=False)
    # The back lobe rises behind the front one.
    c = h.c + [0, 0.045, -0.034]
    rows = []
    for t in np.linspace(0, 1, 11):
        a = t * np.pi / 2 * 0.985
        rx, rz = 0.088 * np.cos(a) ** 0.62, 0.070 * np.cos(a) ** 0.62
        rows.append(c + np.stack([np.sin(az) * rx, np.full(56, 0.128 * np.sin(a) ** 0.9), np.cos(az) * rz], 1))
    lobe = ringed(rows, slot, GAUZE, c)
    band = snug(h, (low[0] - 0.003, low[1] - 0.003, low[2] - 0.003), (low[0] + 0.014, low[1] + 0.016, low[2] + 0.016), 0.0085, slot, SILK, rows=3)
    out = [cap, lobe, band]
    if wings:
        for sx in (-1, 1):
            t = np.linspace(0, 1, 16)
            upper = 0.004 + 0.020 * np.sin(np.pi * np.clip(t * 0.92 + 0.08, 0, 1)) ** 0.55 * (0.45 + 0.75 * t)
            root = h.c + np.array([sx * 0.060, 0.044, -0.088])
            rows = []
            for i, a in enumerate(t):
                x = root[0] + sx * a * 0.200
                y = root[1] + 0.006 * a - 0.012 * a * a
                z = root[2] - 0.010 * a
                rows.append([[x, y + upper[i] * np.cos(q), z + 0.0022 * np.sin(q)] for q in np.linspace(0, 2 * np.pi, 11)])
            p = facing(ribbon(np.array(rows), slot, GAUZE, none, edge=False), root + [sx * 0.1, 0, 0])
            out.append(split(p, 0.4))
    return out


def imperial_crown(h):
    """The cap of winged virtue: gauze over gold, its two wings folded up."""
    out = winged_hat(h, wings=False)
    out[1].stuff[:] = GOLD
    out[1].slot[:] = METAL
    out[2].stuff[:] = GOLD
    out[2].slot[:] = METAL
    for sx in (-1, 1):
        t = np.linspace(0, 1, 14)
        rows = []
        for a in t:
            w = 0.004 + 0.021 * np.sin(np.pi * (0.10 + 0.86 * a)) ** 0.7
            o = h.c + np.array([sx * (0.040 + 0.014 * np.sin(a * 2.4)), 0.050 + 0.150 * a, -0.112 + 0.008 * a])
            rows.append([o + np.array([w * np.cos(q), 0, 0.002 * np.sin(q)]) for q in np.linspace(0, 2 * np.pi, 11)])
        out.append(split(facing(ribbon(np.array(rows), METAL, GOLD, none, edge=False), np.array(rows).mean((0, 1))), 0.4))
        # Two dragons climb to a pearl, as cords of gold.
        s = np.linspace(0, 1, 46)
        a = sx * (2.6 - 2.45 * s)
        e = 0.42 + 0.72 * s + 0.10 * np.sin(s * 19)
        line = h.c + [0, 0.045, -0.034] + np.stack([np.sin(a) * 0.092 * np.cos(e * 0.9) ** 0.6, 0.131 * np.sin(e) ** 0.9 * np.ones(46), np.cos(a) * 0.074 * np.cos(e * 0.9) ** 0.6], 1)
        out.append(rod(line, 0.0045 * (0.35 + np.sin(np.pi * np.clip(s * 0.9 + 0.1, 0, 1)) ** 0.6 * 0.75), METAL, GOLD, 6))
    q = h.c + [0, 0.045 + 0.108, 0.018]
    out.append(lathe([(1e-4, -0.008), (0.0065, -0.004), (0.008, 0), (0.0065, 0.004), (1e-4, 0.008)], TRIM, SILK, 10, q))
    return out


def helmet(h, gilt=False, plume_long=0.16, neck=RIVET, plume_slot=SASH):
    """An iron bowl of plates with a brow piece, a tube for the plume, and a
    studded curtain over ears and neck."""
    az = np.linspace(-np.pi, np.pi, 80, endpoint=False)
    metal, stuff = METAL, GOLD if gilt else IRON
    low = (h.line - 0.014, h.ear + 0.036, h.nape + 0.052)
    flute = lambda a, t: 0.0028 * np.abs(np.cos(a * 4)) ** 8 * step(1.0 - t, 0.0, 0.1)
    a = h.level(az, h.edge(az, *low))
    b = base_ring(h, az, low, 0.017)
    apex = h.c + [0, h.crown + 0.052, -0.004]
    g = [b + (h.c - b) * 0.04, b]
    for t in np.linspace(0.12, 0.97, 10):
        e = a + (np.pi / 2 - a) * t
        r = h.on(az, e, 0.017 + 0.012 * step(t, 0, 0.6) + flute(az, t))
        r[:, 1] += 0.022 * step(t, 0.45, 1.0)
        g.append(r)
    bowl = ringed(g, metal, IRON, h.c)
    out = [bowl]
    band = snug(h, (low[0] - 0.003, low[1] - 0.003, low[2] - 0.003), (low[0] + 0.022, low[1] + 0.018, low[2] + 0.018), 0.0205, METAL, stuff, rows=4, n=80)
    out.append(band)
    # Peak over the brow.
    q = np.linspace(-0.95, 0.95, 21)
    lo = h.on(q, h.level(q, h.edge(q, *low)), 0.021)
    o = unit((lo - h.c) * [1, 0, 1])
    k = np.cos(q / 0.95 * np.pi / 2)[:, None]
    rows = np.stack([lo, lo + o * 0.020 * k + [0, -0.002, 0], lo + o * 0.040 * k + [0, -0.010, 0] * k, lo + o * 0.041 * k + [0, -0.012, 0] * k, lo + o * 0.020 * k + [0, -0.005, 0] * k, lo + [0, -0.003, 0]], 1)
    out.append(facing(ribbon(rows, metal, stuff, none, edge=False), h.c - [0, 1.0, 0]))
    top = apex
    out.append(lathe([(0.030, -0.018), (0.026, -0.008), (0.014, 0.0), (0.010, 0.012), (0.013, 0.018), (0.008, 0.024), (0.0045, 0.050), (0.004, 0.105), (1e-4, 0.112)], METAL, stuff, 14, top))
    if plume_long:
        for p in plume(top + [0, 0.085, 0], plume_long * 0.8, 0.034 + plume_long * 0.06, slot=plume_slot, up=0.02, n=22)[:2]:
            out.append(p)
    if gilt:
        for j in range(8):
            t = np.linspace(0.02, 0.95, 14)
            e0 = j * np.pi / 4 + np.pi / 8
            e = h.level(np.array(e0), h.edge(np.array(e0), *low))
            line = h.on(np.full(14, e0), e + (np.pi / 2 - e) * t, 0.021 + 0.012 * step(t, 0, 0.6))
            line[:, 1] += 0.022 * step(t, 0.45, 1.0)
            out.append(rod(line, 0.0028, METAL, GOLD, 5))
    # The curtain: from temple round the back to temple.
    q = np.concatenate([np.linspace(1.02, np.pi, 22), np.linspace(-np.pi, -1.02, 22)[1:]])
    top_ = h.on(q, h.level(q, h.edge(q, *low)) + 0.02, 0.012)
    o = unit((top_ - h.c) * [1, 0, 1])
    back = step(np.cos(q), 0.2, -0.8)[:, None]
    rows = [top_]
    for t in np.linspace(0.12, 1, 7):
        flare = 0.006 + 0.006 * np.sin(np.pi * t * 0.5) + 0.030 * back * t ** 1.6 + 0.004 * (1 - back) * t
        rows.append(top_ + o * flare + np.array([0, -1.0, 0]) * t * (0.140 + 0.022 * back) + np.array([0, 0, 1.0]) * 0.012 * (1 - back) * t)
    rows = np.stack(rows, 1)
    sheet = facing(ribbon(rows, EXTRA, neck, none), h.c)
    out.append(sheet)
    e = np.concatenate([rows[0], rows[:, -1], rows[::-1][0]])
    out.append(rod(gaussian_filter1d(e, 0.6, axis=0, mode="nearest"), 0.0032, TRIM, SILK, 5))
    return out


def nun_cap(h):
    """A soft grey cap that covers the shaved head."""
    return [crown_cap(h, (h.line - 0.016, h.ear + 0.004, h.nape + 0.008), 0.006, MAIN, COTTON, n=72, rows=11, grow=0.012,
                      grain=lambda a, t: 0.0016 * np.sin(a * 4 + t * 6) + 0.001 * np.sin(a * 9 - t * 4)),
            snug(h, (h.line - 0.020, h.ear, h.nape + 0.004), (h.line + 0.006, h.ear + 0.026, h.nape + 0.03), 0.0085, MAIN, COTTON, rows=4, bulge=0.002)]


def hood(h, face):
    """The marksman's hood, up over a knitted cap."""
    f = noise(8, 72, 2.0)
    fold = lambda az, t: 0.0045 * np.sin(np.abs(az) * 5 + t * 7) * step(t, 0, 0.2) * step(1.05 - t, 0, 0.3) + 0.0015 * f[np.round((az + np.pi) / (2 * np.pi) * 72).astype(int) % 72]
    az = np.linspace(-np.pi, np.pi, 72, endpoint=False)
    k = np.cos(az)
    # The opening: over the brow, down past the cheeks, and in to the throat.
    # Behind that the cloth runs on down round the neck, under the scarf.
    y = np.interp(np.abs(az), [0, 0.45, 0.80, 0.98, 1.15, np.pi], [h.line + 0.010, h.line - 0.002, -0.020, -0.075, -0.095, -0.095])
    a = np.maximum(np.arcsin(np.clip(y / 0.150, -0.95, 0.95)), -0.88)
    g = []
    for t in np.linspace(0, 0.985, 13):
        e = a + (np.pi / 2 - a) * t
        lift = 0.017 + 0.014 * step(t, 0, 0.5) + 0.020 * step(-k, 0.0, 1.0) * step(t, 0.1, 0.6) + fold(az, t)
        q = h.on(az, e, lift)
        q[:, 2] += 0.020 * step(k, 0.2, 0.9) * (1 - t) ** 2
        g.append(q)
    rim = g[0][np.abs(az) < 1.02]
    low = step(np.abs(az), 0.86, 1.02)[:, None]
    back = step(np.abs(az), 1.1, 2.0)
    wide = 0.094 + 0.034 * back
    throat = h.c + np.stack([np.sin(az) * wide, -0.200 - 0.012 * back, np.cos(az) * wide - 0.012], 1)
    down = []
    for t in (1.0, 0.75, 0.5, 0.25):
        q = g[0] + (throat - g[0]) * (t * low)
        out_ = unit((q - h.c) * [1, 0, 1])
        down.append(q + out_ * (0.010 * np.sin(np.pi * t) + 0.005 * np.sin(az * 9 + t * 4)[:]*np.sin(np.pi * t))[:, None] * low)
    g = down + g
    shell = ringed(g, MAIN, NYLON, h.c)
    return [shell, rod(rim, 0.0045, MAIN, NYLON, 6, tip=False), crown_cap(h, (h.line - 0.020, h.ear + 0.002, h.nape + 0.01), 0.004, SHOE, COTTON, n=48, rows=8)]


def neck_scarf(h, long_=0.42):
    """The red scarf, wound twice; its end falls down the front."""
    out = []
    c = h.c + [0, -0.172, -0.016]
    n = 64
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    for k, (dy, r, tilt, wide) in enumerate(((0.0, 0.080, 0.020, 0.036), (-0.030, 0.096, 0.030, 0.040), (0.026, 0.074, 0.010, 0.028))):
        f = noise(20 + k, n, 2.2)
        rows = []
        for q in np.linspace(0, 2 * np.pi, 11):
            wob = 1 + 0.05 * f
            rr = r * (1 + 0.10 * np.cos(a)) * wob + 0.013 * np.cos(q) + 0.0025 * np.sin(a * 6 + q * 3 + k)
            y = dy + wide * 0.62 * np.sin(q) - tilt * np.cos(a) + 0.004 * np.sin(a * 3 + k) + 0.0025 * np.sin(q * 3 + a * 4)
            rows.append(c + np.stack([np.sin(a) * rr, y, np.cos(a) * rr * 1.05], 1))
        g = np.stack(rows)
        g = np.concatenate([g, g[:, :1]], 1)
        p = ribbon(np.swapaxes(g, 0, 1), SASH, COTTON, none, edge=False)
        mid = np.repeat(np.concatenate([g.mean(0)[:, None]] * 1, 1), 11, 1).reshape(-1, 3)
        nn = np.cross(p.at[p.index[:, 1]] - p.at[p.index[:, 0]], p.at[p.index[:, 2]] - p.at[p.index[:, 0]])
        if (nn * (p.at[p.index].mean(1) - mid[p.index].mean(1))).sum() < 0:
            p.index = p.index[:, ::-1]
        p.normal = normals(p.at, p.index)
        out.append(p)
    return out


# ---- women's hair ----------------------------------------------------------
def woman_hair(h, style):
    if style == "high":
        goal = (np.pi, 1.25)
        k = h.on(np.array(goal[0]), np.array(goal[1]), 0.004)
        out = [combed(h, goal, 0.016, seed=7)] + bun(k, (0, 1, -0.25), 0.044, turns=2.4, tall=1.25)
        for sx in (-1, 1):
            t = np.linspace(0, 2 * np.pi, 26)
            loop = k + np.stack([sx * (0.030 + 0.022 * (1 - np.cos(t)) / 2 * 1.4), 0.018 + 0.030 * np.sin(t), -0.012 + 0.018 * np.cos(t)], 1)
            out.append(rod(loop, 0.0115, MAIN, HAIR, 8, tip=False))
        out += pin(k + [-0.075, 0.028, 0.004], k + [0.078, 0.036, 0.004], head=0.0065)
        for sx in (-1, 1):
            f = k + [sx * 0.040, 0.030, 0.034]
            for j in range(5):
                a = j * 2 * np.pi / 5
                out.append(lathe([(1e-4, -0.002), (0.0062, 0.0), (1e-4, 0.0024)], TRIM, SILK, 7, f + np.array([np.cos(a), np.sin(a), 0]) * 0.0062, (sx * 0.4, 0.2, 1)))
            out.append(lathe([(1e-4, 0), (0.0032, 0.002), (1e-4, 0.005)], METAL, GOLD, 6, f, (sx * 0.4, 0.2, 1)))
        return out
    if style == "low":
        goal = (np.pi, 0.10)
        k = h.on(np.array(goal[0]), np.array(goal[1]), 0.002)
        out = [combed(h, goal, 0.013, seed=9)] + bun(k, (0, 0.35, -1), 0.046, turns=2.2, tall=0.8)
        return out + pin(k + [-0.066, 0.02, -0.020], k + [0.070, 0.004, -0.022], slot=METAL, stuff=WOOD, head=0.004)
    goal = (np.pi, 0.75)
    k = h.on(np.array(goal[0]), np.array(goal[1]), 0.002)
    out = [combed(h, goal, 0.012, seed=11)] + bun(k, (0, 0.9, -0.7), 0.043, turns=2.0, tall=1.0)
    return out + pin(k + [-0.064, 0.014, -0.010], k + [0.068, 0.020, -0.012], head=0.005)


def face_front(work, sex):
    """z of the skin as a function of x and y, averaged over the men."""
    from scipy.interpolate import LinearNDInterpolator
    pts = []
    for p in sorted((Path(work) / "out").glob(f"head_{sex}*.bin")):
        a = Raw(p).a
        skin = (a["color"][:, 2] < 0.5) & (a["color"][:, 3] < 0.5) & (a["normal"][:, 2] > 0.05)
        pts.append(a["at"][skin])
    pts = np.concatenate(pts)
    from scipy.spatial import cKDTree
    tree = cKDTree(pts[:, :2])

    def front(x, y):
        d, k = tree.query([x, y], 60)
        near = pts[k[d < max(d[8], 0.006)], 2]
        return float(np.percentile(near, 85))
    return front


# ---- things ------------------------------------------------------------------
def tassel_ring(at, long_=0.10, spread=0.035, slot=SASH):
    return plume(np.array(at, float), long_, spread, slot, up=0.0, n=20)[:2]


def spear():
    shaft = rod(np.stack([np.zeros(12), np.linspace(-1.15, 1.02, 12), 0.003 * np.sin(np.linspace(0, 5, 12))], 1), np.linspace(0.0155, 0.0125, 12), MAIN, WOOD, 10)
    y = np.array([0.0, 0.03, 0.08, 0.15, 0.22, 0.262])
    half = np.array([0.008, 0.017, 0.0235, 0.018, 0.0085, 0.0004])
    rows = []
    for yy, w in zip(y, half):
        t = 0.0060 * (1 - yy / 0.30)
        rows.append([[w, 1.16 + yy, 0], [w * 0.35, 1.16 + yy, t * 0.55], [0, 1.16 + yy, t], [-w * 0.35, 1.16 + yy, t * 0.55], [-w, 1.16 + yy, 0], [-w * 0.35, 1.16 + yy, -t * 0.55], [0, 1.16 + yy, -t], [w * 0.35, 1.16 + yy, -t * 0.55], [w, 1.16 + yy, 0]])
    blade = split(facing(ribbon(np.array(rows), METAL, IRON, none, edge=False), np.array([0, 1.25, 0])), 0.93)
    socket = lathe([(0.0145, 0.98), (0.016, 0.985), (0.0155, 1.05), (0.011, 1.12), (0.013, 1.14), (0.009, 1.165)], METAL, IRON, 12)
    butt = lathe([(1e-4, -1.18), (0.007, -1.165), (0.0165, -1.13), (0.0165, -1.09)], METAL, IRON, 10)
    return [shaft, blade, socket, butt] + tassel_ring([0, 1.055, 0], 0.13, 0.042)


def crossbow():
    """A hand-drawn crossbow with a bronze lock. The tiller runs along +Z,
    the grip hangs below the origin."""
    z = np.array([-0.30, -0.27, -0.12, 0.0, 0.14, 0.30, 0.40, 0.44])
    w = np.array([0.012, 0.016, 0.014, 0.0165, 0.0155, 0.0165, 0.0185, 0.016])
    h = np.array([0.028, 0.032, 0.022, 0.027, 0.022, 0.022, 0.026, 0.022])
    rows = []
    for a, b, c in zip(z, w, h):
        q = np.linspace(0, 2 * np.pi, 13)
        x = np.sign(np.cos(q)) * np.abs(np.cos(q)) ** 0.5 * b
        y = np.sign(np.sin(q)) * np.abs(np.sin(q)) ** 0.5 * c * 0.5 + 0.045 - c * 0.5
        rows.append(np.stack([x, y, np.full(13, a)], 1))
    tiller = facing(ribbon(np.array(rows), MAIN, WOOD, none, edge=False), np.array([0, 0.035, 0.05]))
    grip = rod(np.array([[0, 0.028, -0.012], [0, -0.01, -0.020], [0, -0.055, -0.034], [0, -0.088, -0.046]]), [0.014, 0.0135, 0.0145, 0.012], MAIN, WOOD, 9)
    t = np.linspace(-1, 1, 21)
    prod = np.stack([t * 0.36, 0.036 + 0.0 * t, 0.405 - 0.115 * np.abs(t) ** 1.8 + 0.020 * np.abs(t) ** 9], 1)
    bow = rod(prod, 0.012 * (1 - 0.55 * np.abs(t) ** 1.5) + 0.002, EXTRA, WOOD, 8)
    tips = [prod[1] + [0, 0, 0], prod[-2]]
    nut = np.array([0, 0.052, 0.012])
    string = rod(np.array([tips[0], nut + [-0.012, 0, 0.0], nut + [0.012, 0, 0.0], tips[1]]), 0.0019, UNDER, HEMP, 5)
    lock = round_box((0.022, 0.022, 0.052), METAL, GOLD, t=(0, 0.046, -0.004))
    trig = rod(np.array([[0, 0.03, 0.020], [0, 0.008, 0.022], [0, -0.012, 0.014]]), [0.003, 0.0032, 0.0026], METAL, GOLD, 6)
    wraps = [lathe([(0.021, a), (0.0225, a + 0.004), (0.0225, a + 0.020), (0.021, a + 0.024)], UNDER, HEMP, 10, (0, 0.034, 0), (0, 0, 1)) for a in (0.385,)]
    bolt = rod(np.array([[0, 0.052, 0.02], [0, 0.052, 0.36]]), 0.0036, UNDER, WOOD, 6)
    tip = lathe([(1e-4, 0.42), (0.0055, 0.385), (0.0038, 0.36)], METAL, IRON, 6, (0, 0.052, 0), (0, 0, 1))
    return [tiller, grip, bow, string, lock, trig, bolt, tip] + wraps


def sword():
    """A single-edged guard's sabre, slightly curved."""
    t = np.linspace(0, 1, 14)
    bend = lambda a: -0.045 * a ** 2
    rows = []
    for a in t:
        y = 0.075 + a * 0.70
        w = 0.016 * (1 - 0.10 * a) * (1 if a < 0.93 else 1 - ((a - 0.93) / 0.07) ** 1.5 * 0.96)
        k = 0.0034 * (1 - 0.35 * a)
        z = bend(a)
        rows.append([[0, y + (0.02 * (1 - a) if False else 0), z + w], [k * 0.5, y, z + w * 0.35], [k, y, z - w * 0.4], [k * 0.7, y, z - w], [-k * 0.7, y, z - w], [-k, y, z - w * 0.4], [-k * 0.5, y, z + w * 0.35], [0, y, z + w]])
    blade = split(facing(ribbon(np.array(rows), METAL, IRON, none, edge=False), np.array([0, 0.4, -0.012])), 0.95)
    grip = rod(np.stack([np.zeros(8), np.linspace(-0.13, 0.062, 8), 0.010 * np.linspace(-1, 0.4, 8) ** 2 + 0.0], 1), [0.0135, 0.0145, 0.0135, 0.0145, 0.0135, 0.0145, 0.0135, 0.0145], SASH, SILK, 10)
    guard = lathe([(0.006, 0.060), (0.034, 0.062), (0.037, 0.066), (0.034, 0.070), (0.010, 0.073)], METAL, GOLD, 18, squash=1.15)
    pommel = lathe([(0.013, -0.128), (0.0175, -0.133), (0.0175, -0.146), (0.011, -0.155), (1e-4, -0.158)], METAL, GOLD, 12, (0, 0, 0.010))
    return [blade, grip, guard, pommel] + tassel_ring([0, -0.158, 0.010], 0.085, 0.012)


def scabbard():
    rows = []
    for a in np.linspace(0, 1, 12):
        y = -a * 0.74
        w = 0.0215 * (1 - 0.12 * a) * (1 if a < 0.97 else 0.55)
        q = np.linspace(0, 2 * np.pi, 13)
        rows.append(np.stack([np.sin(q) * 0.0095, np.full(13, y), np.cos(q) * w - 0.045 * a ** 2], 1))
    body = facing(ribbon(np.array(rows), SHOE, LEATHER, none, edge=False), np.array([0, -0.37, -0.012]))
    bands = [lathe([(0.0100, a), (0.0118, a + 0.004), (0.0118, a - 0.022), (0.0100, a - 0.026)], METAL, GOLD, 14, (0, 0, -0.045 * (a / 0.74) ** 2), squash=2.05) for a in (-0.004, -0.13, -0.30, -0.71)]
    return [body] + bands


def lantern(pole=True):
    """A paper lantern of thin ribs. The paper takes the badge number 9, which
    the shader lights from inside."""
    out = []
    c = np.array([0, 0.0, 0.0])
    if pole:
        t = np.linspace(0, 1, 14)
        line = np.stack([0 * t, -0.35 + 1.25 * t, -0.25 + 0.75 * t ** 1.15 + 0.0 * t], 1)
        out.append(rod(line, np.linspace(0.013, 0.007, 14), MAIN, WOOD, 8))
        tip = line[-1]
        out.append(rod(np.array([tip, tip + [0, 0.02, 0.02], tip + [0, 0.008, 0.042], tip + [0, -0.018, 0.034]]), 0.003, METAL, IRON, 6))
        c = tip + [0, -0.30, 0.034]
        out.append(rod(np.array([c + [0, 0.17, 0], tip + [0, -0.018, 0.034]]), 0.0030, TRIM, HEMP, 5))
    else:
        c = np.array([0, -0.24, 0.0])
        out.append(rod(np.array([c + [0, 0.17, 0], [0, 0.0, 0]]), 0.0030, TRIM, HEMP, 5))
    a = np.linspace(0, np.pi, 25)[1:-1]
    prof = [(0.045 + 0.075 * np.sin(q) ** 0.8 + 0.0022 * np.cos(i * np.pi), 0.128 * np.cos(q)) for i, q in enumerate(a)]
    paper = lathe(prof, UNDER, SILK, 24, c)
    paper.badge[:] = 9
    out.append(paper)
    for y, r in ((0.122, 0.052), (-0.140, 0.052)):
        out.append(lathe([(r - 0.012, y), (r + 0.003, y), (r + 0.004, y + 0.010), (r + 0.003, y + 0.018), (r - 0.012, y + 0.018), (r - 0.012, y)], MAIN, WOOD, 20, c))
    t = np.linspace(0, np.pi, 12)
    out.append(rod(c + np.stack([np.cos(t) * 0.050, 0.135 + np.sin(t) * 0.036, 0 * t], 1), 0.0018, METAL, IRON, 5))
    out.append(rod(np.array([c + [0, -0.14, 0], c + [0, -0.165, 0]]), 0.002, SASH, SILK, 5))
    out += tassel_ring(c + [0, -0.165, 0], 0.09, 0.012)
    return out, c


def broom():
    """Sorghum straw bound to a bamboo stick."""
    out = [rod(np.stack([np.zeros(12), np.linspace(-0.62, 0.72, 12), 0.004 * np.sin(np.linspace(0, 7, 12))], 1), 0.0125 + 0.0012 * np.cos(np.arange(12) * np.pi), MAIN, WOOD, 9)]
    r = np.random.default_rng(4)
    for k in range(46):
        a, q = r.uniform(0, 2 * np.pi), r.uniform(0.2, 1)
        d = np.array([np.cos(a) * 0.13 * q, 0, np.sin(a) * 0.055 * q])
        t = np.linspace(0, 1, 5)[:, None]
        start = np.array([np.cos(a) * 0.016, -0.50, np.sin(a) * 0.016])
        line = start + t * [0, -0.42 - 0.05 * r.random(), 0] + d * t ** 1.4 + np.array([0, 0, 0.05]) * t ** 2
        out.append(rod(line, [0.006, 0.0055, 0.0045, 0.003, 0.0012], EXTRA, STRAW, 4))
    for y in (-0.52, -0.565, -0.61):
        out.append(lathe([(0.020, y - 0.007), (0.029, y - 0.004), (0.029, y + 0.004), (0.020, y + 0.007)], TRIM, HEMP, 12))
    return out


def basket(r=0.17, tall=0.20, handle=True, load=True):
    """A woven basket. The origin is the middle of its handle."""
    y0 = -tall - (0.24 if handle else 0.0)
    prof = [(1e-4, y0 + 0.012), (r * 0.72, y0 + 0.008), (r * 0.74, y0)]
    for t in np.linspace(0, 1, 9):
        prof.append((r * (0.74 + 0.30 * np.sin(t * 1.7)), y0 + tall * t))
    rr = prof[-1][0]
    prof += [(rr + 0.008, y0 + tall + 0.003), (rr + 0.006, y0 + tall + 0.014), (rr - 0.006, y0 + tall + 0.014), (rr - 0.008, y0 + tall), (rr - 0.012, y0 + tall * 0.6)]
    out = [lathe(prof, MAIN, STRAW, 28)]
    if handle:
        t = np.linspace(0, np.pi, 18)
        for z in (-0.007, 0.007):
            out.append(rod(np.stack([np.cos(t) * rr, y0 + tall + np.sin(t) ** 0.8 * 0.24, np.full(18, z)], 1), 0.0062, MAIN, WOOD, 6))
    if load:
        rng = np.random.default_rng(6)
        for k in range(16):
            a, q = rng.uniform(0, 2 * np.pi), np.sqrt(rng.uniform(0, 0.42))
            s = rng.uniform(0.030, 0.042)
            p = np.array([np.cos(a) * rr * q, y0 + tall * 0.72 + rng.uniform(0, 0.035) + 0.03 * (1 - q), np.sin(a) * rr * q])
            out.append(lathe([(1e-4, -s * 0.8), (s * 0.7, -s * 0.6), (s, 0), (s * 0.7, s * 0.6), (1e-4, s * 0.72)], EXTRA, LEATHER, 9, p, unit(rng.normal(size=3))))
    return out


def shoulder_pole():
    """A springy flat pole with a basket on cords at each end. The origin is
    the shoulder, the pole runs along Z."""
    t = np.linspace(-1, 1, 25)
    line = np.stack([0 * t, 0.018 - 0.075 * np.abs(t) ** 2.2, t * 0.78], 1)
    rows = []
    for p, a in zip(line, t):
        w, h = 0.030 * (1 - 0.45 * abs(a) ** 2), 0.011
        q = np.linspace(0, 2 * np.pi, 11)
        rows.append(p + np.stack([np.cos(q) * w, np.sin(q) * h, 0 * q], 1))
    out = [facing(ribbon(np.array(rows), MAIN, WOOD, none, edge=False), np.array([0, -0.01, 0]))]
    for sz in (-1, 1):
        tip = line[1 if sz < 0 else -2]
        b = [p.moved(t=tip + [0, -0.52, 0]) for p in basket(0.18, 0.19, False)]
        out += b
        for a in np.arange(4) * np.pi / 2 + np.pi / 4:
            e = tip + [np.cos(a) * 0.18, -0.52 + 0.004, np.sin(a) * 0.18]
            out.append(rod(np.linspace(tip + [0, -0.008, 0], e, 3), 0.0032, TRIM, HEMP, 5))
    return out


def fan():
    """A folding fan, open. Origin at the pivot, held upward."""
    out = []
    n = 25
    a = np.linspace(-0.95, 0.95, n)
    rows = []
    for i, q in enumerate(a):
        z = 0.0035 * (-1) ** i
        rows.append([[np.sin(q) * r, np.cos(q) * r + 0.02, z] for r in (0.115, 0.17, 0.225)])
    leaf = split(ribbon(np.array(rows), UNDER, SILK, none), 0.7)
    leaf.badge[:] = 3
    out.append(leaf)
    for q in a[::2]:
        out.append(rod(np.array([[0, 0.0, 0], [np.sin(q) * 0.205, np.cos(q) * 0.205 + 0.02, 0]]), 0.0021, MAIN, WOOD, 4))
    return out


def rifle():
    """A plain stand-in for the marksman's rifle: +Z is the muzzle, the
    origin is the pistol grip."""
    f = np.eye(3)
    out = [round_box((0.046, 0.062, 0.30), MAIN, NYLON, f, (0, 0.045, 0.06)), round_box((0.040, 0.105, 0.26), MAIN, NYLON, f, (0, 0.010, -0.25)),
           round_box((0.050, 0.050, 0.30), MAIN, NYLON, f, (0, 0.046, 0.33)), round_box((0.026, 0.09, 0.060), SHOE, NYLON, f, (0, -0.012, 0.115)),
           rod(np.array([[0, 0.03, -0.005], [0, -0.03, -0.018], [0, -0.085, -0.034]]), [0.0165, 0.0175, 0.019], SHOE, NYLON, 10),
           rod(np.array([[0, 0.062, 0.18], [0, 0.062, 0.92]]), 0.0115, METAL, IRON, 12), rod(np.array([[0, 0.062, 0.92], [0, 0.062, 1.10]]), 0.021, METAL, IRON, 14),
           rod(np.array([[0, 0.125, -0.10], [0, 0.125, -0.05], [0, 0.125, 0.12], [0, 0.125, 0.17], [0, 0.125, 0.25]]), [0.021, 0.017, 0.017, 0.026, 0.029], METAL, IRON, 16),
           rod(np.array([[0.022, 0.060, 0.02], [0.050, 0.050, 0.012], [0.066, 0.040, 0.010]]), [0.0045, 0.0045, 0.0085], METAL, IRON, 8)]
    for z in (-0.02, 0.10):
        out.append(round_box((0.022, 0.044, 0.022), METAL, IRON, f, (0, 0.095, z)))
    return out


def grown(work, name, h, pieces, near=4000):
    p = join(pieces)
    p.w = none(p.at)
    sky = open_sky(p.at, p.normal, [(p.at, p.index)], reach=0.12, cell=0.003, bias=0.006)
    n = len(p.at)
    write(Path(work) / "out" / f"gear_{name}", {"kind": "gear", "rig": h.sex, "bones": h.bones, "near": near}, at=p.at, normal=p.normal, uv=p.uv,
          uv2=np.stack([p.slot + 16.0 * p.stuff, p.badge], 1), index=p.index, joint=np.tile([h.bones.index("Head"), 0, 0, 0], (n, 1)), weight=np.tile([1.0, 0, 0, 0], (n, 1)),
          color=np.stack([0.35 + 0.65 * sky, np.clip(p.edge / 0.08, 0, 1), p.sway, np.ones(n)], 1))
    print(" ", name, n, len(p.index), flush=True)


def made(work, name, pieces, near=3000, facts=None):
    p = join(pieces)
    sky = open_sky(p.at, p.normal, [(p.at, p.index)], reach=0.2, cell=0.004, bias=0.007)
    n = len(p.at)
    write(Path(work) / "out" / f"prop_{name}", {"kind": "prop", "near": near, **(facts or {})}, at=p.at, normal=p.normal, uv=p.uv, uv2=np.stack([p.slot + 16.0 * p.stuff, p.badge], 1), index=p.index,
          color=np.stack([sky, np.clip(p.edge / 0.08, 0, 1), p.sway, np.ones(n)], 1))
    print(" ", name, n, len(p.index), flush=True)


def main():
    work, want = sys.argv[1], sys.argv[2:]
    do = lambda n: not want or n in want
    m, f = Skull(work, "m"), Skull(work, "f")
    face = face_front(work, "m")
    top = (np.pi, 1.15)
    k = m.on(np.array(top[0]), np.array(top[1]), 0.003)
    knot = lambda size=0.030, tall=1.2: [combed(m, top, 0.007)] + bun(k, (0, 1, -0.2), size, turns=1.8, tall=tall)
    ribbon_ = lambda: [lathe([(0.026, 0.002), (0.030, 0.005), (0.030, 0.013), (0.026, 0.016)], TRIM, SILK, 16, k, (0, 1, -0.2))]
    gear = {
        "topknot": lambda: (m, knot() + ribbon_() + pin(k + [-0.052, 0.016, -0.004], k + [0.055, 0.019, -0.004], METAL, WOOD, head=0.003)),
        "crownlet": lambda: (m, knot(0.026, 1.0) + [lathe([(0.030, 0.0), (0.033, 0.004), (0.030, 0.030), (0.034, 0.040), (0.026, 0.044), (0.010, 0.050), (1e-4, 0.051)], METAL, GOLD, 18, k, (0, 1, -0.2))] + pin(k + [-0.060, 0.020, -0.004], k + [0.062, 0.022, -0.004], head=0.005)),
        "scholar": lambda: (m, [combed(m, top, 0.004)] + scholar_cap(m)),
        "sixcap": lambda: (m, [combed(m, top, 0.003)] + six_panel_cap(m)),
        "scarf": lambda: (m, [combed(m, top, 0.003)] + headscarf(m)),
        "straw": lambda: (m, knot(0.02, 0.8) + straw_hat(m)),
        "felt": lambda: (m, [combed(m, top, 0.003)] + felt_hat(m)),
        "furhat": lambda: (m, [combed(m, top, 0.003)] + fur_hat(m)),
        "winged": lambda: (m, [combed(m, top, 0.002)] + winged_hat(m)),
        "crown": lambda: (m, [combed(m, top, 0.002)] + imperial_crown(m)),
        "helmet": lambda: (m, helmet(m)),
        "helmet_captain": lambda: (m, helmet(m, plume_long=0.26, neck=LAMELLA)),
        "helmet_general": lambda: (m, helmet(m, gilt=True, plume_long=0.30, neck=LAMELLA)),
        "hood": lambda: (m, hood(m, face)),
        "neck_scarf": lambda: (m, neck_scarf(m)),
        "beard_long": lambda: (m, beard(m, face, 0.150, 0.030, layers=4)),
        "beard_mid": lambda: (m, beard(m, face, 0.070, 0.026, layers=3)),
        "beard_short": lambda: (m, beard(m, face, 0.028, 0.020, layers=2)),
        "beard_full": lambda: (m, beard(m, face, 0.075, 0.050, layers=4, full=True)),
        "moustache": lambda: (m, beard(m, face, 0.03, 0.02, layers=0)),
        "f_high": lambda: (f, woman_hair(f, "high")),
        "f_low": lambda: (f, woman_hair(f, "low")),
        "f_mid": lambda: (f, woman_hair(f, "mid")),
        "f_scarf": lambda: (f, [combed(f, (np.pi, 0.3), 0.006, seed=9)] + bun(f.on(np.array(np.pi), np.array(-0.05), 0.002), (0, 0.2, -1), 0.038, tall=0.8) + headscarf(f, 5, False)),
        "f_cap": lambda: (f, nun_cap(f)),
        "f_winged": lambda: (f, [combed(f, (np.pi, 1.1), 0.002)] + winged_hat(f)),
    }
    for n, make in gear.items():
        if do(n):
            h, p = make()
            grown(work, n, h, p, 2600 if n in ("topknot", "crownlet") else 3600 if n.startswith("helmet") else 4000)
    # Hair that shows, with the goals and lifts given above.
    kf = lambda az, el, lift: f.on(np.array(az), np.array(el), lift)
    if do("topknot"):
        loose(work, "topknot", m, top, 0.007, None, k + [0, 0.018, -0.004], 0.028, 1)
    if do("f_high"):
        loose(work, "f_high", f, (np.pi, 1.25), 0.016, None, kf(np.pi, 1.25, 0.034), 0.046, 2)
    if do("f_low"):
        loose(work, "f_low", f, (np.pi, 0.10), 0.013, None, kf(np.pi, 0.10, 0.026), 0.044, 3)
    if do("f_mid"):
        loose(work, "f_mid", f, (np.pi, 0.75), 0.012, None, kf(np.pi, 0.75, 0.030), 0.042, 4)
    tresses.styles(work, f, sys.modules[__name__], do)
    props = {"spear": spear, "crossbow": crossbow, "sword": sword, "scabbard": scabbard, "broom": broom, "basket": basket, "pole": shoulder_pole, "fan": fan, "rifle": rifle}
    for n, make in props.items():
        if do(n):
            made(work, n, make())
    if do("lantern"):
        for n, pole in (("lantern", True), ("lantern_hand", False)):
            p, c = lantern(pole)
            made(work, n, p, facts={"light": [float(v) for v in c]})


if __name__ == "__main__":
    main()
