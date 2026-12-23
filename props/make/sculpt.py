"""Carved and cast forms: distance fields turned into meshes."""
import numpy as np

A = np.asarray


def blend(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def carve(a, b, k):
    return -blend(-a, b, k)


def ball(p, c, r):
    """Ellipsoid. r one radius or three."""
    r = np.broadcast_to(A(r, float), (3,))
    q = (p - A(c, float)) / r
    k = np.linalg.norm(q, axis=-1)
    return (k - 1) * k / (np.linalg.norm(q / r, axis=-1) + 1e-9) if r.min() != r.max() else (k - 1) * r[0]


def limb(p, a, b, ra, rb):
    a, b = A(a, float), A(b, float)
    d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def mesh(field, lo, hi, step):
    """Surface nets. Returns vertices, normals and outward triangles."""
    lo, hi = A(lo, float), A(hi, float)
    n = np.ceil((hi - lo) / step).astype(int) + 1
    ax = [lo[k] + np.arange(n[k]) * step for k in range(3)]
    f = np.empty(n, np.float32)
    for i in range(0, n[0], 16):
        g = np.stack(np.meshgrid(ax[0][i:i + 16], ax[1], ax[2], indexing="ij"), -1)
        f[i:i + 16] = field(g.reshape(-1, 3)).reshape(g.shape[:3])
    s = f < 0
    total, count = np.zeros((*(n - 1), 3), np.float32), np.zeros(n - 1, np.int16)
    c = [slice(None, -1), slice(1, None)]
    for axis in range(3):
        o = [k for k in range(3) if k != axis]
        for a in (0, 1):
            for b in (0, 1):
                i0, i1 = [None] * 3, [None] * 3
                i0[axis], i1[axis] = c[0], c[1]
                for k, e in zip(o, (a, b)): i0[k] = i1[k] = c[e]
                x, y = f[tuple(i0)], f[tuple(i1)]
                cross = (x < 0) != (y < 0)
                t = np.where(cross, x / np.where(cross, x - y, 1), 0)
                q = np.zeros((*cross.shape, 3), np.float32)
                q[..., axis] = t
                for k, e in zip(o, (a, b)): q[..., k] = e
                total += q * cross[..., None]
                count += cross
    cell = np.argwhere(count > 0)
    where = np.full(n - 1, -1, np.int64)
    where[tuple(cell.T)] = np.arange(len(cell))
    v = lo + (cell + total[tuple(cell.T)] / count[tuple(cell.T)][:, None]) * step
    tris = []
    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        i0, i1 = [slice(1, -1)] * 3, [slice(1, -1)] * 3
        i0[axis], i1[axis] = slice(None, -1), slice(1, None)
        edge = s[tuple(i0)] != s[tuple(i1)]
        e = np.argwhere(edge)
        inside = s[tuple(i0)][edge]
        off = np.ones(3, int); off[axis] = 0
        e = e + off
        def at(du, dw):
            q = e.copy(); q[:, u] -= du; q[:, w] -= dw
            return where[tuple(q.T)]
        a, b, c_, d = at(1, 1), at(0, 1), at(0, 0), at(1, 0)
        quad = np.stack([a, b, c_, d], 1)
        quad[~inside] = quad[~inside][:, ::-1]
        tris += [quad[:, [0, 1, 2]], quad[:, [0, 2, 3]]]
    f_ = np.vstack(tris)
    h = step * .5
    for _ in range(2):  # pull onto the surface
        g = np.stack([field(v + np.eye(3)[k] * h) - field(v - np.eye(3)[k] * h) for k in range(3)], 1) / (2 * h)
        l = np.linalg.norm(g, axis=1, keepdims=True) + 1e-9
        move = -(field(v)[:, None]) * g / l ** 2
        v = v + np.clip(move, -step * .5, step * .5)
    return v, g / l, f_


def sided(v, n, f):
    """Splits vertices so each triangle is mapped from the side it faces."""
    side = np.argmax(np.abs(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])), 1)
    key = f * 3 + side[:, None]
    used, back = np.unique(key.ravel(), return_inverse=True)
    i, s = used // 3, used % 3
    V, N = v[i], n[i]
    uv = np.where((s == 0)[:, None], V[:, [2, 1]], np.where((s == 1)[:, None], V[:, [0, 2]], V[:, [0, 1]]))
    return V, N, uv, back.reshape(-1, 3)
