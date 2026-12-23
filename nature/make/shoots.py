"""Small plant parts as triangles: stems, needles, leaves, whole twigs.

Everything is a Bunch: triangles with a colour each and a share of light they
let through. sprigs.py photographs bunches for the card atlas.
"""
import numpy as np

A = np.asarray


def unit(v): return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


def frame(d):
    """Two directions across d."""
    d = unit(A(d, float))
    up = np.where(np.abs(d[..., 1:2]) < .92, A([0., 1, 0]), A([1., 0, 0]))
    a = unit(np.cross(up, d))
    return a, np.cross(d, a)


def rotate(v, axis, angle):
    v, axis = A(v, float), unit(A(axis, float))
    c, s = np.cos(angle), np.sin(angle)
    return v * c + np.cross(axis, v) * s + axis * np.sum(axis * v, -1, keepdims=True) * (1 - c)


class Bunch:
    def __init__(self, seed=1):
        self.rng = np.random.default_rng(seed)
        self.v, self.f, self.c, self.t, self.n = [], [], [], [], 0

    def add(self, v, f, colour, through=0.0):
        v, f = A(v, float).reshape(-1, 3), A(f, int).reshape(-1, 3)
        self.v.append(v); self.f.append(f + self.n); self.n += len(v)
        self.c.append(np.broadcast_to(A(colour, float), (len(f), 3)).copy())
        self.t.append(np.broadcast_to(A(through, float), (len(f),)).copy())

    def arrays(self):
        return np.vstack(self.v), np.vstack(self.f), np.vstack(self.c), np.concatenate(self.t)

    def tint(self, spread):
        return 1 + self.rng.normal(0, spread) * A([1., .9, .8])

    # -- parts
    def stem(self, path, radii, colour, sides=5, spread=.06):
        path = A(path, float); n = len(path)
        radii = np.broadcast_to(radii, n)
        d = unit(np.gradient(path, axis=0))
        a, b = frame(d)
        ang = 2 * np.pi * np.arange(sides) / sides
        ring = path[:, None] + radii[:, None, None] * (np.cos(ang)[None, :, None] * a[:, None] + np.sin(ang)[None, :, None] * b[:, None])
        f = []
        for i in range(n - 1):
            for k in range(sides):
                p, q = i * sides + k, i * sides + (k + 1) % sides
                f += [(p, q, q + sides), (p, q + sides, p + sides)]
        c = A(colour) * (1 + self.rng.normal(0, spread, (len(f), 1)))
        self.add(ring, f, np.clip(c, 0, 1))

    def needles(self, at, along, length, width, colour, droop=.0, pieces=3, spread=.16, through=.35):
        """Many at once: at, along (n,3); a narrow ribbon each, bent a little."""
        n = len(at)
        rng = self.rng
        side = unit(np.cross(along, unit(rng.normal(size=(n, 3)))))
        L = np.broadcast_to(length, n)[:, None]
        bend = unit(rng.normal(size=(n, 3))) * .10 + A([0, -droop, 0])
        c = A(colour) * (1 + rng.normal(0, spread, (n, 1))) * (1 + rng.normal(0, .05, (n, 3)))
        s = np.linspace(0, 1, pieces + 1)
        rows = []
        for t in s:
            p = at + along * L * t + bend * L * t * t
            w = width * (1 - .75 * t ** 3) * .5
            rows.append(np.stack([p - side * w, p + side * w], 1))
        v = np.stack(rows, 1).reshape(-1, 3)
        base = np.arange(n)[:, None] * 2 * (pieces + 1)
        f = np.concatenate([np.stack([base[:, 0] + 2 * i + A(o)[k] for k in range(3)], 1) for i in range(pieces) for o in ((0, 1, 3), (0, 3, 2))])
        self.add(v, f, np.clip(np.tile(c, (2 * pieces, 1)), 0, 1), through)

    def leaf(self, at, along, face, length, outline, colour, vein=None, curl=.25, fold=.2, twist=0., through=.7, blotch=.12):
        """outline: half widths over length at equal steps, tip last. A strip
        of quads each side of the midrib, folded and curled."""
        along, face = unit(A(along, float)), A(face, float)
        side = unit(np.cross(along, face)); up = np.cross(side, along)
        w = A(outline, float); n = len(w)
        t = np.linspace(0, 1, n)
        ang = curl * t * t * 1.6
        mid = A(at) + (along * np.sin(np.pi / 2 * np.ones(n))[:, None] * (t * length)[:, None] * np.cos(ang * .5)[:, None]) - up * (np.sin(ang) * t * length * .5)[:, None]
        turn = twist * t
        s = side * np.cos(turn)[:, None] + up * np.sin(turn)[:, None]
        rise = up * (w * length * fold)[:, None]
        L, R = mid - s * (w * length)[:, None] + rise, mid + s * (w * length)[:, None] + rise
        mL, mR = (mid + L) / 2 - rise * .25, (mid + R) / 2 - rise * .25
        v = np.concatenate([L, mL, mid, mR, R])
        f, c = [], []
        base = A(colour, float) * self.tint(blotch)
        for i in range(n - 1):
            for k in range(4):
                a, b = k * n + i, (k + 1) * n + i
                f += [(a, b, b + 1), (a, b + 1, a + 1)]
                edge = 1 if k in (0, 3) else 0
                tone = base * (1 + self.rng.normal(0, .06)) * (1 - .12 * edge)
                if vein is not None and not edge: tone = tone * .75 + A(vein) * .25
                c += [tone, tone]
        self.add(v, f, np.clip(c, 0, 1), through)

    def fan(self, at, along, face, size, colour, edge=None, wave=.12, through=.75):
        """A ginkgo leaf: a fan on a long stalk, notched, fluted and wavy."""
        rng = self.rng
        along, face = unit(A(along, float)), A(face, float)
        side = unit(np.cross(along, face)); up = np.cross(side, along)
        at = A(at, float)
        foot = at + along * size * .55
        self.stem([at, (at + foot) / 2 - up * size * .02, foot], size * .016, A(colour) * .8, 3)
        n, rows = 17, 5
        a = np.linspace(-1, 1, n)
        spread = rng.uniform(.95, 1.25)
        r = 1 - .10 * np.abs(a) ** 3 - rng.uniform(.12, .4) * np.exp(-(a / .10) ** 2) + .025 * np.sin(a * 23 + rng.uniform(0, 6))
        cup = rng.uniform(-.25, .45)
        v = []
        for j in range(rows):
            t = (j + .02) / (rows - 1)
            ang = a * spread
            q = foot + (along * np.cos(ang)[:, None] + side * np.sin(ang)[:, None]) * (r * t * size)[:, None]
            q = q + up * (size * (wave * t * np.sin(a * 5 + 1.3) * .6 + cup * t * t * .5 + .02 * np.cos(np.arange(n) * np.pi)))[:, None]
            v.append(q)
        f, c = [], []
        base = A(colour, float) * self.tint(.07)
        edge = base if edge is None else A(edge)
        for j in range(rows - 1):
            for k in range(n - 1):
                p = j * n + k
                f += [(p, p + 1, p + n + 1), (p, p + n + 1, p + n)]
                m = (j / (rows - 2)) ** 3 * rng.uniform(.2, .6)
                tone = (base * (1 - m) + edge * m) * (1 + .06 * (-1) ** k + rng.normal(0, .03))
                c += [tone, tone]
        self.add(np.vstack(v), f, np.clip(c, 0, 1), through)


def path(rng, start, along, length, steps=8, wander=.06, pull=(0, 0, 0), zigzag=0.0, plane=None):
    """A growing tip: keeps its heading, wanders, and is pulled."""
    p, d = [A(start, float)], unit(A(along, float))
    s = length / steps
    side = unit(np.cross(d, plane if plane is not None else rng.normal(size=3)))
    for i in range(steps):
        d = unit(d + rng.normal(0, wander, 3) + A(pull) / steps)
        step = unit(d + side * zigzag * (1 if i % 2 else -1))
        p.append(p[-1] + step * s)
    return A(p)
