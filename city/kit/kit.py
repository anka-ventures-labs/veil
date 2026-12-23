"""One building being made: what is seen, what is walked on, doors, lights, marks."""
from contextlib import contextmanager

import numpy as np

from mesh import Look, Mesh, unit

PANE, SILK = 0., 1.             # COLOR_0.g on the paper surface


def paper(seed, kind=PANE, tone=0.):
    return Look(-1, (float(seed), kind, tone), 0, 0)


class Kit:
    def __init__(self, seed=0):
        self.m = Mesh(seed)
        self.rng = self.m.rng
        self.solids = []                 # (points, triangles), each closed
        self.doors, self.leaves = [], []
        self.boxes, self.rooms, self.lanterns, self.lamps, self.marks = [], [], [], [], []
        self.shut = False                # houses nobody enters: leaves are part of the wall
        self.stairs = []                 # foot and head of each flight, for the test
        self.ground = 0.
        self.far = False                 # high up: brackets drawn plainer
        self.open = False                # rooms one can stand in: draw both sides

    def at(self, x=0., y=0., z=0., yaw=0.):
        return self.m.at(x, y, z, yaw)

    def spot(self, p):
        return [round(float(v), 3) for v in self.m.place(np.asarray(p, float))]

    def heading(self, yaw=0.):
        s = self.m.stack[-1]
        return float(np.arctan2(s[0, 2], s[2, 2]) + yaw)

    # ------------------------------------------------------- what is solid
    def solid(self, lo, hi):
        x0, y0, z0 = np.minimum(lo, hi); x1, y1, z1 = np.maximum(lo, hi)
        self.prism([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y0, y1)

    def prism(self, poly, y0, y1):
        """Upright prism on a convex polygon in x z. y1 may be one height a corner."""
        poly = np.asarray(poly, float); n = len(poly)
        lo = np.concatenate([poly[:, :1], np.full((n, 1), y0) if np.isscalar(y0) else np.reshape(y0, (n, 1)), poly[:, 1:]], 1)
        hi = lo.copy(); hi[:, 1] = y1
        self.hull(lo, hi)

    def hull(self, lo, hi):
        """Closed solid between two matching convex rings."""
        n = len(lo); p = np.concatenate([lo, hi]).astype(float)
        i = np.arange(n); j = (i + 1) % n; k = np.arange(1, n - 1)
        t = np.concatenate([np.stack([i, j, n + j], 1), np.stack([i, n + j, n + i], 1),
                            np.stack([0 * k, k + 1, k], 1), np.stack([0 * k + n, n + k, n + k + 1], 1)])
        a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
        if np.einsum("ij,ij->", a, np.cross(b, c)) < 0: t = t[:, ::-1]
        self.solids.append((self.m.place(p), t if np.linalg.det(self.m.stack[-1][:3, :3]) > 0 else t[:, ::-1]))

    def ramp(self, x0, x1, z0, z1, y0, y1, thick=None, under=None):
        """Smooth slope for stairs, y0 at z0 to y1 at z1, down to under or by thick."""
        lo0, lo1 = (y0 - thick, y1 - thick) if thick else (under, under)
        lo = np.array([(x0, lo0, z0), (x1, lo0, z0), (x1, lo1, z1), (x0, lo1, z1)], float)
        hi = np.array([(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1)], float)
        lo[:, 1] = np.minimum(lo[:, 1], hi[:, 1] - .02)
        self.hull(lo, hi)

    def slope(self, path, half_a, half_b=None, thick=.18, axis="x"):
        """Slabs following a profile [(z, y) ...], spanning x from -half to half."""
        for (z0, y0), (z1, y1) in zip(path[:-1], path[1:]):
            a = half_a if np.isscalar(half_a) else None
            self.ramp(-a, a, z0, z1, y0, y1, thick=thick)

    # ---------------------------------------------------------------- JSON
    def box(self, lo, hi):
        a, b = self.m.place(np.asarray(lo, float)), self.m.place(np.asarray(hi, float))
        self.boxes.append(dict(at=[round(float(v), 3) for v in (a + b) / 2], size=[round(float(v), 3) for v in np.abs(b - a)]))

    def room(self, lo, hi):
        a, b = self.m.place(np.asarray(lo, float)), self.m.place(np.asarray(hi, float))
        self.rooms.append(dict(at=[round(float(v), 3) for v in (a + b) / 2], size=[round(float(v), 3) for v in np.abs(b - a)]))

    def mark(self, kind, x, y, z, yaw=0., **more):
        d = dict(kind=kind, at=self.spot((x, y, z)), yaw=round(self.heading(yaw), 4))
        d.update(more)
        self.marks.append(d)

    def lamp(self, x, y, z): self.lamps.append(self.spot((x, y, z)))

    @contextmanager
    def leaf(self, name, hinge):
        """Draw a door leaf in building coordinates; it is stored about its hinge."""
        own = Mesh(int(self.rng.integers(1 << 30)))
        own.stack = list(self.m.stack)
        main, self.m = self.m, own
        try:
            yield own
        finally:
            self.m = main
        at = main.place(np.asarray(hinge, float))
        own.parts = [(p - at.astype(np.float32), *rest) for p, *rest in own.parts]
        self.leaves.append((name, at, own))

    def door(self, x, y, z, width, height, draw, yaw=0., pair=True, ajar=0.):
        """A doorway facing yaw, with one or two leaves. draw(kit, w, h, side)
        makes a leaf from x 0 (hinge) to w, or 0 to -w for the right one, z 0 its back."""
        n = len(self.doors)
        if self.shut:
            w = width / 2 if pair else width
            for s in (1, -1) if pair else (1,):
                with self.at(x, y, z, yaw):
                    with self.at(-s * width / 2, 0, 0): draw(self, w - .004, height, s)
            return
        with self.at(x, y, z, yaw):
            self.doors.append(dict(at=self.spot((0, 0, 0)), yaw=round(self.heading(), 4), width=round(width, 3), height=round(height, 3)))
            w = width / 2 if pair else width
            with self.leaf(f"door_{n}_l", (-width / 2, 0, 0)):
                with self.at(-width / 2, 0, 0): draw(self, w - .004, height, 1)
            if pair:
                with self.leaf(f"door_{n}_r", (width / 2, 0, 0)):
                    with self.at(width / 2, 0, 0): draw(self, w - .004, height, -1)
