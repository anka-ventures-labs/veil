"""How a tree fills the space it is given, and how thick that makes its wood.

Space colonisation: Runions, Lane, Prusinkiewicz, Modeling Trees with a Space
Colonization Algorithm, 2007. Thickness: da Vinci's rule, that a limb's
section is about the sum of those it feeds.
"""
import numpy as np
from scipy.spatial import cKDTree

A = np.asarray


def unit(v): return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


class Wood:
    """Nodes with a parent each; the parent always comes first."""
    def __init__(self, start=(0, 0, 0)):
        self.p, self.up = [A(start, float)], [-1]

    def add(self, at, parent):
        self.p.append(A(at, float)); self.up.append(int(parent)); return len(self.p) - 1

    def limb(self, points, parent):
        """A run of nodes from a node on; returns their numbers."""
        out = []
        for q in points:
            parent = self.add(q, parent); out.append(parent)
        return out

    def colonise(self, rng, goals, step, reach, kill, pull=(0, 0, 0), wander=.12, since=0, most=260, stiff=.35):
        goals = A(goals, float)
        near = np.full(len(goals), np.inf); who = np.zeros(len(goals), int)
        live = np.ones(len(goals), bool)
        first = since
        heading = {}
        for turn in range(most):
            P = A(self.p[first:])
            d, i = cKDTree(P).query(goals)
            better = d < near
            near[better] = d[better]; who[better] = i[better] + first
            first = len(self.p)
            live &= near > kill
            use = live & (near < reach)
            if not use.any(): break
            seats, where = np.unique(who[use], return_inverse=True)
            P = A(self.p)
            aim = np.zeros((len(seats), 3))
            np.add.at(aim, where, unit(goals[use] - P[who[use]]))
            aim = unit(aim)
            grown = 0
            for s, a in zip(seats, aim):
                back = self.up[s]
                h = unit(self.p[s] - self.p[back]) if back >= 0 else A([0, 1., 0])
                a = unit(a + h * stiff + A(pull) + rng.normal(0, wander, 3))
                key = heading.get(s)
                if key is not None and any(np.dot(a, k) > .94 for k in key): continue
                heading.setdefault(s, []).append(a)
                self.add(self.p[s] + a * step * rng.uniform(.85, 1.15), s); grown += 1
            if not grown: break
        return self

    def thickness(self, tip, base, e=2.0):
        """Radius of every node, tip at the ends and base at the root."""
        up = A(self.up); n = len(up)
        load = np.zeros(n)
        ends = np.ones(n, bool); ends[up[up >= 0]] = False
        load[ends] = tip ** e
        for i in range(n - 1, 0, -1):
            load[i] += (tip * .11) ** e
            load[up[i]] += load[i]
        r = load ** (1 / e)
        k = (base - tip) / (r[0] - tip)
        t = (r - tip) / (r[0] - tip)
        # Limbs take most of the correction, twigs none.
        self.r = tip + (r - tip) * (1 + (k - 1) * np.clip(t, 0, 1) ** .35)
        return self

    def strands(self):
        """Runs of nodes, each leaving its parent run where it forks. The
        thickest child carries a run on."""
        n = len(self.up); kids = [[] for _ in range(n)]
        for i in range(1, n): kids[self.up[i]].append(i)
        out, todo = [], [(-1, 0, None, 0)]
        while todo:
            seat, i, of, level = todo.pop()
            run = ([seat] if seat >= 0 else []) + [i]
            mine = len(out); out.append(None)
            while kids[i]:
                order = sorted(kids[i], key=lambda k: -self.r[k])
                if len(order) > 1 and len(run) > 1:
                    # A slightly thinner child that goes straighter is the leader.
                    h = unit(self.p[i] - self.p[run[-2]])
                    order = sorted(kids[i], key=lambda k: -self.r[k] * (1.0 + .5 * np.dot(h, unit(self.p[k] - self.p[i]))))
                for k in order[1:]: todo.append((i, k, mine, level + 1))
                i = order[0]; run.append(i)
            out[mine] = dict(nodes=run, parent=of, level=level)
        return out


def smooth(p, r, pieces):
    """Catmull-Rom through the points, each span cut into pieces."""
    if len(p) < 3 or pieces < 2: return p, r
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out, rad = [], []
    for i in range(1, len(q) - 2):
        for k in range(pieces):
            t = k / pieces
            a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
            out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3))
            rad.append(r[i - 1] * (1 - t) + r[i] * t)
    out.append(p[-1]); rad.append(r[-1])
    return A(out), A(rad)


def ball(rng, count, centre, size, shell=.35, floor=None):
    """Points in an ellipsoid, thicker towards its skin."""
    d = unit(rng.normal(size=(count * 2, 3)))
    k = rng.random(count * 2) ** (1 / 3 * (1 - shell))
    q = A(centre) + d * k[:, None] * A(size)
    if floor is not None: q = q[q[:, 1] > floor]
    return q[:count]
