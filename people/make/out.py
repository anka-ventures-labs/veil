"""Hands meshes to pack.gd: one .json of facts and one .bin of numbers."""
import json
from pathlib import Path

import numpy as np

KINDS = {"f": "f4", "i": "i4"}


def write(path, facts, **arrays):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    facts, at, blob = dict(facts), 0, []
    facts["arrays"] = {}
    for k, v in arrays.items():
        v = np.asarray(v)
        kind = "i4" if v.dtype.kind in "iub" else "f4"
        b = np.ascontiguousarray(v, "<" + kind).tobytes()
        facts["arrays"][k] = {"at": at, "shape": list(v.shape), "kind": kind}
        blob.append(b)
        at += len(b)
    path.with_suffix(".bin").write_bytes(b"".join(blob))
    path.with_suffix(".json").write_text(json.dumps(facts))


def normals(at, index, weld=True):
    """Area-weighted, shared by points in the same place."""
    n = np.cross(at[index[:, 1]] - at[index[:, 0]], at[index[:, 2]] - at[index[:, 0]])
    if weld:
        _, inv = np.unique(np.round(at * 1e5).astype(np.int64), axis=0, return_inverse=True)
        inv = inv.ravel()
    else:
        inv = np.arange(len(at))
    out = np.zeros((inv.max() + 1, 3))
    for k in range(3):
        np.add.at(out, inv[index[:, k]], n)
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)
    return out[inv]


def curvature(at, normal, index):
    """Convex bend per metre at each point, as bake.gd measures it."""
    total, count = np.zeros(len(at)), np.zeros(len(at))
    for a, b in ((0, 1), (1, 2), (2, 0)):
        i, j = index[:, a], index[:, b]
        e = at[j] - at[i]
        k = ((normal[j] - normal[i]) * e).sum(1) / np.maximum((e * e).sum(1), 1e-9)
        for v in (i, j):
            np.add.at(total, v, k)
            np.add.at(count, v, 1)
    return np.maximum(total / np.maximum(count, 1), 0)


def open_sky(at, normal, solids, rays=96, reach=0.35, cell=0.006, bias=0.012):
    """Share of the sky each point sees, from depth pictures of the solids
    taken from many sides. solids: [(at, index)]."""
    pts = []
    for sat, sindex in solids:
        t = sat[sindex]
        area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2
        many = np.clip((area / (cell * cell) * 2.5).astype(int) + 1, 1, 400)
        who = np.repeat(np.arange(len(t)), many)
        r = np.random.default_rng(3).random((len(who), 2))
        s = np.sqrt(r[:, 0])
        pts.append(t[who, 0] * (1 - s)[:, None] + t[who, 1] * (s * (1 - r[:, 1]))[:, None] + t[who, 2] * (s * r[:, 1])[:, None])
    pts = np.concatenate(pts)
    k = np.arange(rays) + 0.5
    phi = np.pi * (1 + 5 ** 0.5) * k
    z = 1 - 2 * k / rays
    ways = np.stack([np.cos(phi) * np.sqrt(1 - z * z), z, np.sin(phi) * np.sqrt(1 - z * z)], 1)
    seen, total = np.zeros(len(at)), np.zeros(len(at))
    low = np.minimum(pts.min(0), at.min(0)) - 0.02
    for w in ways:
        up = np.array([0, 1.0, 0]) if abs(w[1]) < 0.9 else np.array([1.0, 0, 0])
        a = np.cross(up, w); a /= np.linalg.norm(a)
        b = np.cross(w, a)
        weight = np.maximum(normal @ w, 0)
        on = weight > 0
        lo = min((pts @ a).min(), (at @ a).min()), min((pts @ b).min(), (at @ b).min())
        u = ((pts @ a - lo[0]) / cell).astype(int); v = ((pts @ b - lo[1]) / cell).astype(int)
        uu = ((at @ a - lo[0]) / cell).astype(int); vv = ((at @ b - lo[1]) / cell).astype(int)
        wide = max(u.max(), uu.max()) + 1
        # The nearest thing above each point, within reach: look in slabs.
        d, dd = pts @ w, at @ w
        grid = np.full(wide * (max(v.max(), vv.max()) + 1), -1e9)
        np.maximum.at(grid, v * wide + u, d)
        over = grid[vv * wide + uu] - dd - bias
        # A far blocker still passes some light, as a near one does not.
        clear = np.where(over <= 0, 1.0, np.clip(over / reach, 0, 1) * 0.35)
        seen += weight * clear * on
        total += weight * on
    return seen / np.maximum(total, 1e-9)
