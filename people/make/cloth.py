"""Garments cut flat, sewn, and hung on a body.

A period robe is two flat sheets joined along the top of the arms, under the
arms and down the sides: the T cut of surviving Ming robes. The sheets are
laid on a body with its arms straight out, then the arms come down and the
cloth is left to fall, so the folds at the armpit, the sash and the hem are
the ones that cut makes."""
import ctypes
import hashlib
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from scipy.spatial import Delaunay, cKDTree

from rig import standing, unit

HERE = Path(__file__).parent
_lib = None


def solver():
    global _lib
    if _lib is None:
        source = (HERE / "cloth.c").read_bytes()
        so = Path(tempfile.gettempdir()) / f"veil_cloth_{hashlib.sha1(source).hexdigest()[:10]}.so"
        if not so.exists():
            subprocess.run(["cc", "-O3", "-ffast-math", "-shared", "-fPIC", "-o", str(so), str(HERE / "cloth.c")], check=True)
        _lib = ctypes.CDLL(str(so))
    return _lib


def ptr(a, kind=ctypes.c_float):
    return a.ctypes.data_as(ctypes.POINTER(kind))


def subdivide(at, normal, bones, weights, index):
    """Midpoint split, welding split vertices first."""
    key = np.round(at * 1e5).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    inv = inv.ravel()
    n = np.zeros((len(first), 3))
    np.add.at(n, inv, normal)
    at, normal, bones, weights = at[first], unit(n), bones[first], weights[first]
    index = inv[index]
    index = index[(index[:, 0] != index[:, 1]) & (index[:, 1] != index[:, 2]) & (index[:, 2] != index[:, 0])]
    e = np.sort(np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]]), 1)
    u, back = np.unique(e, axis=0, return_inverse=True)
    back = back.ravel().reshape(3, -1).T + len(at)
    # Dense weights keep the blend exact at the new points.
    many = bones.max() + 1
    dense = np.zeros((len(at), many))
    np.add.at(dense, (np.arange(len(at))[:, None], bones), weights)
    dense = np.concatenate([dense, dense[u].mean(1)])
    at = np.concatenate([at, at[u].mean(1)])
    normal = unit(np.concatenate([normal, normal[u].sum(1)]))
    top = np.argsort(-dense, 1)[:, :4]
    w = np.take_along_axis(dense, top, 1)
    index = np.concatenate([np.stack([index[:, 0], back[:, 0], back[:, 2]], 1), np.stack([index[:, 1], back[:, 1], back[:, 0]], 1),
                            np.stack([index[:, 2], back[:, 2], back[:, 1]], 1), back])
    return at, normal, top, w / w.sum(1, keepdims=True), index


def smooth_step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def inside(poly, p):
    """Even-odd test of points against one outline."""
    x, y = p[:, 0], p[:, 1]
    out = np.zeros(len(p), bool)
    a = np.asarray(poly)
    b = np.roll(a, -1, 0)
    for (x0, y0), (x1, y1) in zip(a, b):
        if y0 == y1:
            continue
        cross = (y0 > y) != (y1 > y)
        out ^= cross & (x < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
    return out


def dense(line, step, closed=False):
    """Points along a line at even steps, corners kept."""
    line = np.asarray(line, float)
    if closed:
        line = np.concatenate([line, line[:1]])
    out = [line[:1]]
    for a, b in zip(line[:-1], line[1:]):
        k = max(1, int(np.ceil(np.linalg.norm(b - a) / step - 0.25)))
        out.append(a + (b - a) * (np.arange(1, k + 1) / k)[:, None])
    out = np.concatenate(out)
    return out[:-1] if closed else out


def fill(outline, step, lines=(), seed=1):
    """Triangles over a flat shape. lines are kept as rows of points."""
    edge = dense(outline, step, True)
    fixed = [edge] + [dense(l, step) for l in lines]
    fixed = np.concatenate(fixed)
    low, high = edge.min(0), edge.max(0)
    ys = np.arange(low[1], high[1], step * 0.866)
    rows = [np.stack([np.arange(low[0], high[0], step) + (i % 2) * step / 2, np.full(len(np.arange(low[0], high[0], step)), y)], 1) for i, y in enumerate(ys)]
    p = np.concatenate(rows)
    p += np.random.default_rng(seed).uniform(-0.12, 0.12, p.shape) * step
    p = p[inside(outline, p)]
    d, _ = cKDTree(fixed).query(p)
    p = np.concatenate([fixed, p[d > step * 0.62]])
    _, first = np.unique(np.round(p / (step * 0.3)).astype(int), axis=0, return_index=True)
    first = np.sort(first)
    p = p[first]
    tri = Delaunay(p).simplices
    mid = p[tri].mean(1)
    tri = tri[inside(outline, mid)]
    a = p[tri]
    area = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
    tri[area < 0] = tri[area < 0][:, ::-1]
    return p, tri[np.abs(area) > step * step * 0.02]


class Sheets:
    """Front and back of a T-cut garment. `cut` holds pattern coordinates in
    metres, `side` +1 for the front, -1 for the back and 0 on a seam."""

    def __init__(self, outline, sewn, front=None, back=None, step=0.016, lines=()):
        """sewn(p) says which outline points join front to back. front and
        back are outlines cut out of that sheet."""
        p, tri = fill(outline, step, lines)
        edge = dense(outline, step, True)
        d, _ = cKDTree(edge).query(p)
        seam = (d < 1e-6) & sewn(p)
        n = len(p)
        other = np.where(seam, np.arange(n), 0)
        free = np.where(~seam)[0]
        other[free] = n + np.arange(len(free))
        self.cut = np.concatenate([p, p[free]])
        self.side = np.concatenate([np.where(seam, 0, 1), -np.ones(len(free))])
        mid = p[tri].mean(1)
        f = tri if front is None else tri[~inside(front, mid)]
        b = tri if back is None else tri[~inside(back, mid)]
        self.index = np.concatenate([f, other[b][:, ::-1]])
        self.front_faces = len(f)
        used = np.zeros(len(self.cut), bool)
        used[self.index.ravel()] = True
        new = np.cumsum(used) - 1
        self.cut, self.side, self.index = self.cut[used], self.side[used], new[self.index]
        self.step = step
        self.flat = p[tri]
        gap, _ = cKDTree(p[seam]).query(self.cut) if seam.any() else (np.ones(len(self.cut)), 0)
        self.from_seam = gap


def links(cut_a, index):
    """Edges with their flat lengths, and the pairs that face each other
    across an edge, for bending."""
    e = np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]])
    opp = np.concatenate([index[:, 2], index[:, 0], index[:, 1]])
    s = np.sort(e, 1)
    order = np.lexsort((s[:, 1], s[:, 0]))
    s, opp = s[order], opp[order]
    same = (s[1:] == s[:-1]).all(1)
    pairs = np.stack([opp[:-1][same], opp[1:][same]], 1)
    hinge = s[:-1][same]
    first = np.concatenate([[True], ~same])
    return s[first], pairs, hinge


class Body:
    """A skinned body the cloth is hung on."""

    def __init__(self, rig, parts, splits=1):
        at, normal, bones, weights, index = [], [], [], [], []
        base = 0
        for p in parts:
            at.append(p["at"]); normal.append(p["normal"]); bones.append(p["bones"]); weights.append(p["weights"]); index.append(p["index"] + base)
            base += len(p["at"])
        a = (np.concatenate(at), np.concatenate(normal), np.concatenate(bones), np.concatenate(weights), np.concatenate(index))
        for _ in range(splits):
            a = subdivide(*a)
        self.at, self.normal, self.bones, self.weights, self.index = a
        self.rig = rig

    def posed(self, local, root):
        return self.rig.skin(self.at, self.bones, self.weights, local, root, self.normal)


def hang(sheets, body, start, gap, cinch=None, frames=(36, 70, 130), bend=2e-3, heavy=1.0, self_gap=None, pinned=None, tie=0.011, stand=None, swell=None, quiet=False, shrink=None, watch=None):
    """Drape. start(cut, side) gives first places. cinch marks points held in
    by a tie. bend: compliance of folding, smaller is stiffer."""
    lib = solver()
    n = len(sheets.cut)
    e, pairs, hinge = links(sheets.cut, sheets.index)
    # Flat distances. A pair across a seam unfolds over it.
    flat = np.concatenate([sheets.cut, np.zeros((n, 1))], 1)
    rest_e = np.linalg.norm(flat[e[:, 0]] - flat[e[:, 1]], axis=1)
    if shrink is not None:
        rest_e = rest_e * (1 - (shrink[e[:, 0]] + shrink[e[:, 1]]) / 2)
    a, b, h0, h1 = sheets.cut[pairs[:, 0]], sheets.cut[pairs[:, 1]], sheets.cut[hinge[:, 0]], sheets.cut[hinge[:, 1]]
    axis = unit(h1 - h0)
    ya = np.abs(np.cross(axis, a - h0)); yb = np.abs(np.cross(axis, b - h0))
    xa = ((a - h0) * axis).sum(1); xb = ((b - h0) * axis).sum(1)
    rest_b = np.hypot(xa - xb, ya + yb)
    links_all = np.concatenate([e, pairs]).astype(np.int32)
    rest = np.concatenate([rest_e, rest_b]).astype(np.float32)
    bend = np.broadcast_to(np.asarray(bend, float), (n,))
    fold = (bend[pairs[:, 0]] + bend[pairs[:, 1]]) / 2
    soft = np.concatenate([np.full(len(e), 2e-6), fold]).astype(np.float32)
    squash = np.concatenate([np.full(len(e), 2e-4), fold]).astype(np.float32)
    # Shuffle so that errors do not run along the rows.
    order = np.random.default_rng(5).permutation(len(rest))
    links_all, rest, soft, squash = links_all[order], rest[order], soft[order], squash[order]
    x = np.ascontiguousarray(start(sheets.cut, sheets.side), np.float32)
    v = np.zeros_like(x)
    w = np.ones(n, np.float32)
    if pinned is not None:
        # A collar is a stiff band sewn to the neckline. Lay that line on the
        # body and keep it there.
        w[pinned] = 0
        bx, bn = body.posed(*(stand or standing)(body.rig, 1))
        for _ in range(4):
            _, k = cKDTree(bx).query(x[pinned])
            d = ((x[pinned] - bx[k]) * bn[k]).sum(1)
            x[pinned] += (np.maximum(np.broadcast_to(gap, (n,))[pinned] - d, -0.02)[:, None] * bn[k]).astype(np.float32)
    twin = np.concatenate([sheets.cut, (np.minimum(sheets.from_seam, 0.2) * sheets.side)[:, None]], 1).astype(np.float32)
    gap = np.broadcast_to(np.asarray(gap, np.float32), (n,)).copy()
    before = None
    total = sum(frames)
    stand = stand or standing
    for f in range(total):
        t = np.clip((f - frames[0]) / max(frames[1], 1), 0, 1)
        arm = 1 - t * t * (3 - 2 * t)
        if before is None or arm != last:
            bx, bn = body.posed(*stand(body.rig, arm))
            last = arm
        bv = (bx - before) * 60 if before is not None else np.zeros_like(bx)
        before = bx
        settle = f >= frames[0] + frames[1]
        hold = np.full(n, -1.0, np.float32)
        if cinch is not None and f > frames[0] * 0.5:
            ease = np.clip((f - frames[0] * 0.5) / 60, 0, 1)
            hold = np.where(cinch, 0.16 * (1 - ease) + (gap + tie) * ease, -1.0).astype(np.float32)
        ax, an, av = (np.ascontiguousarray(q, np.float32) for q in (bx, bn, bv))
        lib.cloth_frame(n, ptr(x), ptr(v), ptr(w), len(rest), ptr(links_all, ctypes.c_int), ptr(rest), ptr(soft), ptr(squash),
                        len(ax), ptr(ax), ptr(an), ptr(av), ptr(gap), ptr(hold), ptr(twin),
                        ctypes.c_float(1 / 60), 12, ctypes.c_float(9.8 * heavy * (0.35 if f < frames[0] else 1.0)),
                        ctypes.c_float(22.0 if f < frames[0] else 4.0 if not settle else 1.5 + 5.0 * (f - frames[0] - frames[1]) / max(frames[2], 1)),
                        ctypes.c_float(0.35), ctypes.c_float(sheets.step * 0.62 if self_gap is None else self_gap),
                        ctypes.c_float(0.8 if f < frames[0] else 4.0))
        if watch:
            watch(f, x, bx)
        if not np.isfinite(x).all():
            raise RuntimeError(f"cloth blew up at frame {f}")
    if not quiet:
        l = np.linalg.norm(x[e[:, 0]] - x[e[:, 1]], axis=1) / rest_e
        print(f"  hung {n} points, {len(sheets.index)} faces, stretch {np.percentile(l, 50):.3f} median {np.percentile(l, 99):.3f} at 99%")
    return x.astype(float)
