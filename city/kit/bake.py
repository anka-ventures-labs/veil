"""Share of the sky each vertex sees, by casting rays with Embree.

A fixed set of directions is used for every vertex, so neighbours agree and
the shade is smooth. Rays that go down land on the ground, which is itself
darker under a roof. What a ray hits near by returns a little bounced light.
"""
import numpy as np
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh

DIRS = 176
BOUNCE = .09        # light off grey brick and dark timber in shade
FAR = 60.
PAPER = .34         # what window paper hands on of the sky it faces


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9)


def sphere(n):
    k = np.arange(n) + .5
    y = 1 - 2 * k / n
    a = np.pi * (1 + 5 ** .5) * k
    r = np.sqrt(1 - y * y)
    return np.stack([r * np.cos(a), y, r * np.sin(a)], 1)


class Sky:
    def __init__(self, p, tri, ground=0., paper=None):
        self.paper = np.zeros(len(tri), bool) if paper is None else paper
        self.tri = p[tri].astype(np.float32)
        g = np.cross(self.tri[:, 1] - self.tri[:, 0], self.tri[:, 2] - self.tri[:, 0])
        self.normal = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-12)
        self.scene = rtcs.EmbreeScene()
        self.keep = TriangleMesh(self.scene, self.tri)
        self.ground = ground
        lo, hi = p.min(0) - 4, p.max(0) + 4
        self.lo, self.step = lo[[0, 2]], .5
        nx, nz = np.ceil((hi - lo)[[0, 2]] / self.step).astype(int) + 1
        x, z = np.meshgrid(self.lo[0] + np.arange(nx) * self.step, self.lo[1] + np.arange(nz) * self.step, indexing="ij")
        q = np.stack([x, np.full_like(x, ground + .03), z], -1).reshape(-1, 3)
        self.map = None
        self.map = self.see(q, np.broadcast_to([0., 1, 0], q.shape))[0].reshape(nx, nz)

    def lit(self, q):
        if self.map is None: return np.ones(len(q))
        k = np.round((q[:, [0, 2]] - self.lo) / self.step).astype(int)
        inside = np.all((k >= 0) & (k < self.map.shape), axis=1)
        k = np.clip(k, 0, np.array(self.map.shape) - 1)
        return np.where(inside, self.map[k[:, 0], k[:, 1]], 1.) * .85

    def see(self, p, n):
        """(share of sky, share of rays that struck the inside of something close)"""
        total, weight, inner = np.zeros(len(p)), np.zeros(len(p)), np.zeros(len(p))
        o = p + n * .012
        for d in sphere(DIRS):
            w = n @ d
            k = np.nonzero(w > .03)[0]
            if not len(k): continue
            w = w[k]
            org = o[k].astype(np.float32)
            dirs = np.broadcast_to(d, org.shape).astype(np.float32).copy()
            r = self.scene.run(org, dirs, dists=np.full(len(k), FAR, np.float32), output=True)
            hit = r["primID"] >= 0
            t = np.where(hit, r["tfar"], FAR)
            value = np.ones(len(k))
            if d[1] < 0:
                reach = (org[:, 1] - self.ground) / -d[1]
                land = org + np.minimum(reach, FAR)[:, None] * d
                value = np.where(reach > FAR, .85, self.lit(land))
                hit &= t < np.maximum(reach, 0) + .01
            value = np.where(hit, BOUNCE * np.clip(t / 1.2, .25, 1), value)
            value[hit] = np.where(self.paper[r["primID"][hit]], PAPER, value[hit])
            back = np.zeros(len(k), bool)
            # Seen from behind, or touching: a cap or moulding laid over the point.
            back[hit] = ((self.normal[r["primID"][hit]] @ d > .02) & (t[hit] < .5)) | (t[hit] < .003)
            total[k] += w * value; weight[k] += w; inner[k] += w * back
        weight = np.maximum(weight, 1e-6)
        return total / weight, inner / weight


def sky_share(p, n, tri, scene=None, ground=0., paper=None):
    scene = scene or Sky(p, tri, ground, paper)
    # Vertices that share a place and a direction are asked once.
    key = np.concatenate([np.round(p * 200).astype(np.int64), np.round(n * 8).astype(np.int64)], 1)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    back = back.ravel()
    v, inner = scene.see(p[first].astype(float), n[first].astype(float))
    v, bad = v[back], inner[back] > .4
    # A vertex buried in another piece takes its neighbours' light instead.
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    for _ in range(4):
        if not bad.any(): break
        use = bad[e[:, 0]] & ~bad[e[:, 1]]
        s = np.bincount(e[use, 0], v[e[use, 1]], len(v)); c = np.bincount(e[use, 0], minlength=len(v))
        got = c > 0
        v[got] = s[got] / c[got] * .85
        bad[got] = False
    # A panel whose every corner is under a moulding: ask at the middle of its faces.
    lost = np.nonzero(bad[tri].any(1))[0]
    if len(lost):
        t = tri[lost]
        m, inner = scene.see(p[t].mean(1).astype(float), unit(n[t].mean(1).astype(float)))
        area = np.linalg.norm(np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), axis=1) * (inner <= .4) + 1e-12
        s = np.bincount(t.ravel(), np.repeat(m * area, 3), len(v)); c = np.bincount(t.ravel(), np.repeat(area, 3), len(v))
        got = bad & (c > 1e-7)
        v[got] = s[got] / c[got]
        bad[got] = False
    v[bad] = BOUNCE
    return np.clip(v, 0, 1), scene
