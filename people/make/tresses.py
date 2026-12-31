"""Ways for women to wear their hair, besides the plain knots of gear.py: a
parting that lets it down over the temples, plaits, tails, and hair that falls.

What hangs lower than the nape is laid over every garment she may wear, and is
carried by the back it lies on, not by the head."""
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree

import hair as strand
from out import write
from raw import Raw
from rig import unit
from wardrobe import GOLD, HAIR, MAIN, METAL, SILK, Figure, facing, ribbon, step

BAND = 9          # the dye of ribbons and flowers
none = lambda p: np.zeros((len(p), 1))
DRESSES = ("ruqun", "beizi", "robe_f", "vest_f", "rider_f", "woman")


class Tress:
    def __init__(self, work, h, tools):
        self.work, self.h, self.g = Path(work), h, tools
        self.fig = Figure(work, "f")
        at, normal = [self.fig.at], [self.fig.normal]
        for d in DRESSES:
            f = self.work / "out" / f"dress_{d}"
            if f.with_suffix(".bin").exists():
                a = Raw(f).a
                at.append(a["at"]); normal.append(a["normal"])
        at, normal = np.concatenate(at), np.concatenate(normal)
        on = (at[:, 1] > 0.95) & (at[:, 1] < 1.50) & (np.abs(at[:, 0]) < 0.21)
        self.at = at[on]
        self.flat = cKDTree(self.at[:, :2])

    def lay(self, line, gap, front):
        """Rest a line of points on whatever clothes stand out farthest there."""
        line = np.array(line, float)
        s = 1 if front else -1
        d, k = self.flat.query(line[:, :2], 260)
        z = np.where(d < 0.016, s * self.at[k, 2], -9.0)
        # Before the shoulder line only what lies before, behind it what is behind.
        z = np.where(s * (self.at[k, 2] + 0.055) > 0, z, -9.0).max(1)
        want = z + gap
        for _ in range(3):
            want = np.maximum(want, gaussian_filter1d(want, 1.5, mode="nearest"))
        want = np.where(line[:, 1] < 1.50, want, -9.0)
        line[:, 2] = s * np.maximum(s * line[:, 2], want)
        return line

    def weights(self, at):
        """Head above the collar, below it the back and breast underneath. Hair
        loose down the back is handed over more slowly, or it kinks at the nape
        when she looks aside."""
        w = self.fig.trunk(at)
        behind = step(at[:, 2], 0.0, -0.05)
        t = np.clip((at[:, 1] - (1.375 - 0.135 * behind)) / (0.110 + 0.150 * behind), 0, 1)
        up = (t * t * (3 - 2 * t))[:, None]
        w = w * (1 - up)
        w[:, self.fig.index["Head"]] += up[:, 0]
        top = np.argsort(-w, 1)[:, :4]
        v = np.take_along_axis(w, top, 1)
        return top, v / v.sum(1, keepdims=True)

    # ---- on the head ---------------------------------------------------------
    def part_line(self, s, side, goal, low=0.010, off=0.0, deep=0.0):
        """Direction of strand s (0 at the face, 1 at the back) at t from the
        parting to the knot, as a function of t."""
        h = self.h
        front = float(h.level(np.array(0.0), h.line + 0.010))
        middle = abs(goal[0]) > 3
        back = np.pi - goal[1] - 0.25 if middle else np.pi + 0.45
        th = front + (back - front) * s ** 0.85
        p = np.array([side * 0.012 + off * (1 - s), np.sin(th), np.cos(th)])
        a = 1.12 + 1.05 * s
        e = float(h.level(np.array(side * 1.12), low)) + 0.95 * s ** 1.1 - deep * (1 - s)
        m = h.way(np.array(side * a), np.array(e))
        g = h.way(np.array(goal[0] if middle else side * goal[0]), np.array(goal[1]))
        # The last strands run down the middle, straight to the knot.
        k = step(s, 0.30, 1.0)
        m = unit(m * (1 - k) + unit(p + g) * k)
        tm = 0.42
        c = (m - (1 - tm) ** 2 * p - tm ** 2 * g) / (2 * tm * (1 - tm))
        return lambda t: unit((1 - t)[:, None] ** 2 * p + (2 * t * (1 - t))[:, None] * c + t[:, None] ** 2 * g)

    def reach(self, d, s, t, puff):
        h = self.h
        a, e = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(np.clip(d[:, 1], -1, 1))
        full = step(t, 0.0, 0.35) * step(s, 0.0, 0.16)
        # Close to the skin along the face, and fuller only behind that.
        lift = puff * step(t, 0.0, 0.30) * step(s, -0.05, 0.42) * (0.55 + 0.45 * np.sin(np.pi * np.clip(t, 0, 1)))
        return h.out(a, e) * full + h.out(a, e, True) * (1 - full) + 0.0022 + 0.0018 * step(s, 0.0, 0.1) + lift

    def parted(self, goal=(np.pi, 0.0), puff=0.010, low=0.010, off=0.0, seed=21, deep=0.0, n=30, rows=17):
        """Hair combed down from a parting over the temples, then back."""
        out = []
        for side in (-1, 1):
            grid = []
            ridge = self.g.noise(seed + side, n, 0.9) * 0.0010 + self.g.noise(seed + 5 + side, n, 2.6) * 0.0013
            for i, s in enumerate(np.linspace(0, 1, n)):
                t = np.linspace(0, 0.95, rows)
                d = self.part_line(s, side, goal, low, off, deep)(t)
                r = self.reach(d, s, t, puff) + ridge[i] * step(t, 0.02, 0.3)
                grid.append(self.h.c + d * r[:, None])
            grid = np.array(grid)
            # Its lower edge turns under, onto the skin.
            d = unit(grid[0] - self.h.c)
            under = grid[0] - d * 0.007 + unit(grid[1] - grid[0]) * 0.001
            grid = np.concatenate([under[None], grid])
            p = facing(ribbon(np.swapaxes(grid, 0, 1), MAIN, HAIR, none), self.h.c)
            c = len(grid)
            p.uv = np.stack([np.tile(np.linspace(0, 0.30, c), rows), np.repeat(np.linspace(0, 0.2, rows), c)], 1)
            p.edge = np.full(len(p.at), 0.08)
            out.append(p)
        return out

    def swept(self, goals, puff=0.010, seed=31, n=54, rows=12):
        """Two halves, each drawn straight up from its own edge to its knot."""
        h, out = self.h, []
        for side, goal in zip((-1, 1), goals):
            f = float(h.level(np.array(0.0), h.line + 0.010))
            th = np.linspace(f, np.pi + 0.42, n // 2)
            mid = np.stack([np.full(len(th), side * 0.012), np.sin(th), np.cos(th)], 1)
            az = np.linspace(np.pi, 0.02, n - n // 2 + 2)[1:-1]
            y = h.edge(az, h.line, h.ear + 0.014, h.nape - 0.002) + 0.006
            rim = h.way(side * az, h.level(side * az, y))
            d0 = np.concatenate([mid, rim])
            hem = np.concatenate([np.zeros(len(mid)), np.ones(len(rim))])
            d1 = h.way(np.array(goal[0]), np.array(goal[1]))
            ang = np.arccos(np.clip(d0 @ d1, -1, 1))
            ridge = self.g.noise(seed + side, len(d0), 1.0) * 0.0012
            grid = []
            for t in np.linspace(0, 0.92, rows):
                d = (np.sin((1 - t) * ang)[:, None] * d0 + np.sin(t * ang)[:, None] * d1) / np.sin(ang)[:, None]
                a, e = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(np.clip(d[:, 1], -1, 1))
                k = step(t, 0.0, 0.40)
                r = h.out(a, e, True) * (1 - k) + h.out(a, e) * k + 0.0015 * (1 - hem) - 0.002 * hem * (1 - step(t, 0, 0.1)) + puff * step(t, 0.04, 0.5) + ridge * k
                grid.append(h.c + d * r[:, None])
            g = np.array(grid)
            g = np.concatenate([g, g[:, :1]], 1)
            p = facing(ribbon(np.swapaxes(g, 0, 1), MAIN, HAIR, none), h.c)
            m = g.shape[1]
            p.uv = np.stack([np.repeat(np.linspace(0, 0.42, m), rows), np.tile(np.linspace(0, 0.18, rows), m)], 1)
            p.edge = np.full(len(p.at), 0.08)
            out.append(p)
        return out

    # ---- what hangs ------------------------------------------------------------
    def bundle(self, line, wide, thick, uv0=0.0, slot=MAIN, sides=9, thin=0.10, across=None):
        """A flat lock along a line, tapering and thinning out at its end."""
        p = np.asarray(line, float)
        n = len(p)
        d = unit(np.gradient(p, axis=0))
        x = np.tile([1.0, 0, 0], (n, 1)) if across is None else np.broadcast_to(across, (n, 3))
        x = unit(x - d * (x * d).sum(1, keepdims=True))
        z = np.cross(d, x)
        a = np.linspace(0, 2 * np.pi, sides + 1)
        wide, thick = np.broadcast_to(wide, (n,)), np.broadcast_to(thick, (n,))
        g = np.stack([p + x * (np.cos(q) * wide)[:, None] + z * (np.sin(q) * thick)[:, None] for q in a], 1)
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        q = ribbon(g, slot, HAIR, none, edge=False)
        c = np.repeat(p, sides + 1, 0)
        f = np.cross(q.at[q.index[:, 1]] - q.at[q.index[:, 0]], q.at[q.index[:, 2]] - q.at[q.index[:, 0]])
        if (f * (q.at[q.index].mean(1) - c[q.index].mean(1))).sum() < 0:
            q.index = q.index[:, ::-1]
        from out import normals
        q.normal = normals(q.at, q.index)
        q.uv = np.stack([np.tile(np.linspace(0, 1, sides + 1), n) * float(wide.max()) * 3.0 + uv0, np.repeat(run, sides + 1) * 0.55], 1)
        left = np.repeat(run[-1] - run, sides + 1)
        q.edge = np.clip(left / max(thin, 1e-3), 0, 1) * 0.08 if thin else np.full(len(q.at), 0.08)
        q.sway = np.repeat((run / run[-1]) ** 1.5, sides + 1) * 0.55
        return q

    def fall(self, low=1.15, az=1.75, wide=0.085, wave=0.004, locks=11, seed=3, cards=None, top=0.02, end=0.05, turn=5.0):
        """A curtain from ear to ear down the back, in locks side by side."""
        h, out = self.h, []
        rng = np.random.default_rng(seed)
        for layer in (0, 1):
            many = locks - layer * 3
            for i in range(many):
                q = (i / (many - 1) * 2 - 1) * (1 - 0.22 * layer)
                a = np.pi + q * (np.pi - az)
                lift = 0.004 + 0.008 * (1 - layer)
                e = np.linspace(float(h.level(np.array(a), top)), -0.62, 6)
                up = h.on(np.full(6, a), e, 0.0) + h.way(np.full(6, a), e) * (np.array([-0.007, -0.001, 0.6 * lift, lift, lift, lift]) + 0.0)[:, None]
                x1 = np.sin(a) * 0.0 + -q * wide
                last = low + rng.uniform(0, end) + 0.05 * abs(q) ** 2 + 0.03 * layer
                y = np.linspace(up[-1, 1] - 0.022, last, 13)
                f = np.linspace(0, 1, 13)
                x = up[-1, 0] + (x1 - up[-1, 0]) * step(f, 0.0, 0.5)
                x = x * (1 - 0.22 * f)
                x = x + wave * np.sin(turn * f * np.pi + i * 1.7 + layer) * step(f, 0.05, 0.4)
                z = np.linspace(up[-1, 2] - 0.010, -0.12, 13)
                line = np.concatenate([up, np.stack([x, y, z], 1)])
                line = self.lay(line, 0.010 + 0.009 * (1 - layer) + wave * 0.5 * (1 + np.sin(turn * np.r_[np.zeros(6), f] * np.pi + i)), False)
                for _ in range(2):
                    line[1:-1] = 0.5 * line[1:-1] + 0.25 * (line[:-2] + line[2:])
                k = np.linspace(0, 1, len(line))
                w = (wide * 2.5 / many) * (0.75 + 0.45 * np.sin(np.pi * np.clip(k * 0.9 + 0.12, 0, 1))) * (1 - 0.75 * step(k, 0.72, 1.0))
                w = w * (0.35 + 0.65 * step(k, 0.0, 0.16))
                side = np.cross(unit(np.gradient(line, axis=0)), unit((line - [0, 0, -0.03]) * [1, 0, 1]))
                out.append(self.bundle(line, w, 0.007 * (1 - 0.6 * k), uv0=rng.random(), across=side, sides=7, thin=0.13))
                if cards is not None:
                    for _ in range(2):
                        off = rng.uniform(-1, 1) * w[8]
                        path = line[5:] + side[5:] * off
                        path = path + unit((path - [0, 0, 0]) * [0.3, 0, 1]) * 0.004 + [0, -0.02, 0] * np.linspace(0, 1, len(path))[:, None]
                        cards.append((path, side[5:], rng.uniform(0.014, 0.022)))
        return out

    def tail(self, at, low=1.12, wide=0.034, puff=0.05, locks=9, wave=0.004, seed=5, cards=None, lean=0.0):
        """A tail from a high tie, up and over and down the back."""
        out, rng = [], np.random.default_rng(seed)
        at = np.array(at, float)
        for i in range(locks):
            r = 0.0 if i == 0 else 1.0
            a = i / max(locks - 1, 1) * 2 * np.pi
            ox, oz = np.cos(a) * r, np.sin(a) * r
            f = np.linspace(0, 1, 18)
            last = low + rng.uniform(0, 0.07)
            grow = np.interp(f, [0, 0.10, 0.35, 0.75, 1], [0.30, 0.75, 1.0, 0.75, 0.30])
            x = at[0] + ox * wide * grow + lean * step(f, 0.1, 0.8) + wave * np.sin(f * 11 + i)
            y = at[1] + puff * 0.45 * np.sin(np.pi * np.clip(f / 0.22, 0, 1)) - (at[1] - last) * np.clip((f - 0.05) / 0.95, 0, 1) ** 1.25
            z = at[2] - puff * step(f, 0, 0.16) + oz * wide * 0.55 * grow - 0.012 * f
            line = np.stack([x, y, z], 1)
            line = self.lay(line, 0.020 + 0.012 * (oz < 0) + wave, False)
            for _ in range(2):
                line[1:-1] = 0.5 * line[1:-1] + 0.25 * (line[:-2] + line[2:])
            w = wide * 0.62 * np.interp(f, [0, 0.12, 0.4, 0.8, 1], [0.45, 0.8, 1.0, 0.8, 0.15])
            out.append(self.bundle(line, w, w * 0.62, uv0=rng.random(), sides=7, thin=0.12))
            if cards is not None:
                for _ in range(3):
                    path = line[3:] + [rng.uniform(-1, 1) * wide * 0.7, 0, -0.008]
                    path = path + [0, -0.03, 0] * np.linspace(0, 1, len(path))[:, None]
                    cards.append((path, np.tile([1.0, 0, 0], (len(path), 1)), rng.uniform(0.012, 0.020)))
        return out

    def plait(self, line, wide=0.017, turns=7.0, tie=BAND, seed=1, cards=None, rings=()):
        """Three strands plaited along a line, tied, with a brush at the end."""
        p = np.asarray(line, float)
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]) / 1.0
        n = int(turns * 9)
        s = np.linspace(0, run[-1], n)
        p = np.stack([np.interp(s, run, p[:, k]) for k in range(3)], 1)
        p = gaussian_filter1d(p, 2.0, axis=0, mode="nearest")
        d = unit(np.gradient(p, axis=0))
        out_ = unit(np.stack([p[:, 0] * 0.25, 0 * s, np.where(p[:, 2] > -0.06, 1.0, -1.0) * (0.3 + np.abs(p[:, 2] + 0.06) * 12)], 1))
        out_ = unit(gaussian_filter1d(out_, 3.0, axis=0, mode="nearest"))
        x = unit(np.cross(d, out_)); z = np.cross(x, d)
        size = wide * np.interp(s / run[-1], [0, 0.1, 0.6, 1], [0.85, 1.05, 1.0, 0.62])
        out = []
        for k in range(3):
            a = s / run[-1] * turns * 2 * np.pi + k * 2 * np.pi / 3
            q = p + x * (np.sin(a) * size * 0.62)[:, None] + z * (np.sin(2 * a) * size * 0.34)[:, None]
            b = self.bundle(q, size * 0.60, size * 0.50, uv0=k * 0.31, sides=6, thin=0, across=x)
            out.append(b)
        end, way = p[-1], d[-1]
        for i in range(4):
            f = np.linspace(0, 1, 6)
            a = i * np.pi / 2
            q = end + way * (f * 0.055)[:, None] + (x[-1] * np.cos(a) + z[-1] * np.sin(a)) * (0.005 * np.sin(np.pi * f * 0.8))[:, None]
            out.append(self.bundle(q, 0.0065 * (1 - 0.6 * f), 0.0055 * (1 - 0.6 * f), uv0=0.2 * i, sides=5, thin=0.03))
        out.append(self.g.lathe([(wide * 0.45, -0.006), (wide * 0.66, -0.004), (wide * 0.66, 0.004), (wide * 0.45, 0.006)], tie, SILK, 10, end, way))
        for r in rings:
            i = int(r * (n - 1))
            out.append(self.g.lathe([(wide * 0.80, -0.007), (wide * 1.10, -0.005), (wide * 1.16, 0.0), (wide * 1.10, 0.005), (wide * 0.80, 0.007)], METAL, GOLD, 12, p[i], d[i]))
        return out

    def over_shoulder(self, side, start, low=1.15, inner=0.074, gap=0.020):
        """From behind the ear, round the neck and down the breast."""
        y = np.linspace(1.47, low, 12)
        front = np.stack([side * np.interp(y, [low, 1.32, 1.47], [inner * 0.88, inner, 0.094]), y, np.full(12, -0.03)], 1)
        front = self.lay(front, gap, True)
        path = np.concatenate([[np.array(start), np.array(start) * 0.5 + np.array([side * 0.088, 1.505, -0.075]) * 0.5, [side * 0.094, 1.495, -0.045]], front[1:]])
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        s = np.linspace(0, run[-1], 40)
        path = np.stack([np.interp(s, run, path[:, k]) for k in range(3)], 1)
        path = gaussian_filter1d(path, 1.6, axis=0, mode="nearest")
        low_ = path[:, 1] < 1.44
        path[low_] = self.lay(path[low_], gap, True)
        return path

    def tendril(self, side, low, cards, az=1.02, many=5, seed=9, wave=0.004, drop=0.006, wide=0.013):
        """A lock let down before the ear."""
        h, rng = self.h, np.random.default_rng(seed + side)
        out = []
        for i in range(many):
            a = side * (az + rng.uniform(-0.05, 0.10))
            y0 = h.line * 0.45 - 0.012 * i / many
            e = np.linspace(float(h.level(np.array(a), y0)), -0.52, 7)
            up = h.on(np.full(7, a), e, 0.0) * 1.0
            up = up + unit((up - h.c) * [1, 0, 0.4]) * (0.004 + 0.004 * np.linspace(0, 1, 7))[:, None]
            last = low + rng.uniform(-0.008, 0.020)
            if last < up[-1, 1] - 0.02:
                y = np.linspace(up[-1, 1] - 0.02, last, 12)
                f = np.linspace(0, 1, 12)
                more = np.stack([up[-1, 0] + side * 0.004 * f, y, up[-1, 2] - 0.010 * f], 1)
                line = np.concatenate([up, more])
                line = self.lay(line, 0.010 + 0.002 * i, True)
            else:
                line = up[up[:, 1] > last - 0.004]
            k = np.linspace(0, 1, len(line))
            line = line + np.stack([wave * np.sin(k * 7 + i * 0.8) * k, 0 * k, wave * np.cos(k * 6 + i) * k], 1) + rng.normal(0, 0.0014, 3)
            cards.append((line, np.tile(unit(np.array([0.35 * side, 0, 1.0])), (len(line), 1)) if last > 1.47 else np.tile([1.0, 0, 0.25 * side], (len(line), 1)), wide * rng.uniform(0.8, 1.2)))
        # A thin core, that the lock may last beyond where cards are drawn.
        for line, _, _ in cards[-many::2]:
            k = np.linspace(0, 1, len(line))
            out.append(self.bundle(line, 0.0036 * np.sin(np.pi * np.clip(k * 0.86 + 0.10, 0, 1)), 0.0018 * (1 - 0.7 * k), uv0=0.1, sides=4, thin=0.05, across=np.array([0.35 * side, 0, 1.0]) if low > 1.47 else None))
        return out

    # ---- ornaments -----------------------------------------------------------
    def flower(self, at, way, size=0.0075, slot=BAND, petals=5):
        way = unit(np.array(way, float))
        x = unit(np.cross(way, [0, 1.0, 0.2])); y = np.cross(way, x)
        out = []
        for ring, k, up in ((1.0, 0, 0.0), (0.62, 0.5, 0.0022)):
            for j in range(petals):
                a = (j + k) * 2 * np.pi / petals
                o = x * np.cos(a) + y * np.sin(a)
                out.append(self.g.lathe([(1e-4, -0.0012), (size * 0.66 * ring, 0.0), (1e-4, 0.0016)], slot, SILK, 7, at + o * size * ring + way * up, way + o * 0.35))
        out.append(self.g.lathe([(1e-4, 0.001), (size * 0.34, 0.0028), (1e-4, 0.0058)], METAL, GOLD, 6, at, way))
        return out

    def dangles(self, at, long_=0.060, many=3, slot=METAL, wide=0.007):
        """Fine chains with a bead at the end: they step when she does."""
        out = []
        for j in range(many):
            o = at + np.array([0, 0, (j - (many - 1) / 2) * wide])
            l = long_ * (1 - 0.18 * abs(j - (many - 1) / 2))
            b = self.g.rod(np.array([o, o + [0, -l * 0.5, 0], o + [0, -l, 0]]), 0.0008, slot, GOLD, 4)
            b.sway = np.clip((o[1] - b.at[:, 1]) / long_, 0, 1) * 0.5
            out.append(b)
            for q, s in ((0.45, 0.0022), (1.0, 0.0036)):
                p = self.g.lathe([(1e-4, -s * 1.3), (s, 0), (1e-4, s)], slot if q < 1 else BAND, GOLD if q < 1 else SILK, 6, o + [0, -l * q, 0])
                p.sway[:] = q * 0.5
                out.append(p)
        return out

    def comb(self, at, side=1.0):
        """A gilt half-moon comb set in the hair."""
        a = np.linspace(0.12, np.pi - 0.12, 13)
        rows = [np.stack([np.cos(a) * r, np.sin(a) * r * 0.62, np.full(13, z)], 1) + at for r, z in ((0.016, 0.0), (0.030, 0.004), (0.034, 0.002), (0.030, -0.001), (0.016, -0.002))]
        return [facing(ribbon(np.stack(rows, 1), METAL, GOLD, none, edge=False), at - [0, 0, 0.05])]

    def band(self, y=0.026, slot=METAL, stuff=GOLD, wide=0.007, drops=True, lift=0.013, tilt=0.0):
        """A narrow circlet over the brow and round the hair."""
        h = self.h
        az = np.linspace(-np.pi, np.pi, 73)
        yy = y + tilt * (1 - np.cos(az)) / 2
        rows = []
        for t, l in ((-1, -0.002), (-0.9, 0.0012), (0, 0.0022), (0.9, 0.0012), (1, -0.002)):
            rows.append(h.on(az, h.level(az, yy + t * wide / 2), lift * step(1 - np.cos(az), 0.10, 0.75) + l + 0.001))
        out = [facing(ribbon(np.stack(rows, 1), slot, stuff, none, edge=False), h.c)]
        if drops:
            o = h.on(np.array(0.0), h.level(np.array(0.0), y - wide * 0.4), 0.003)
            out.append(self.g.lathe([(1e-4, -0.006), (0.0050, -0.002), (0.0050, 0.002), (1e-4, 0.006)], BAND, SILK, 8, o + [0, -0.004, 0.001], (0, 1, 0)))
        return out

    def loops(self, at, spots, thick=0.0125):
        """Coils of hair standing on the crown. spots: (x, y, z, radius, lean)."""
        out = []
        for x, y, z, r, lean in spots:
            t = np.linspace(0, 2 * np.pi, 22)
            line = np.array(at) + np.stack([x + np.sin(t) * r * np.cos(lean) - (1 - np.cos(t)) * r * np.sin(lean) * 0.9, y + (1 - np.cos(t)) * r * np.cos(lean) + np.sin(t) * r * np.sin(lean), z + 0.012 * np.sin(t)], 1)
            out.append(self.g.rod(line, thick * (0.75 + 0.35 * np.sin(t / 2)), MAIN, HAIR, 8, tip=False))
        return out

    # ---- writing ---------------------------------------------------------------
    def stow(self, name, pieces, near=5200):
        from out import open_sky
        from wardrobe import join
        p = join(pieces)
        sky = open_sky(p.at, p.normal, [(p.at, p.index)], reach=0.12, cell=0.003, bias=0.006)
        joint, weight = self.weights(p.at)
        n = len(p.at)
        write(self.work / "out" / f"gear_{name}", {"kind": "gear", "rig": "f", "bones": self.h.bones, "near": near}, at=p.at, normal=p.normal, uv=p.uv,
              uv2=np.stack([p.slot + 16.0 * p.stuff, p.badge], 1), index=p.index, joint=joint, weight=weight,
              color=np.stack([0.35 + 0.65 * sky, np.clip(p.edge / 0.08, 0, 1), p.sway, np.ones(n)], 1))
        print(" ", name, n, len(p.index), flush=True)

    def strands(self, name, cards, goal, puff=0.010, low=0.010, off=0.0, deep=0.0, seed=1, locks=66, fly=44, knot=None, size=0.04, swept=None):
        """Fine hair over the shells: along the parting's fall, flying hairs,
        and the locks that hang."""
        c = strand.Cards(seed)
        r, h = c.rng, self.h
        root = (np.array([h.bones.index("Head"), 0, 0, 0]), np.array([1.0, 0, 0, 0]))
        put = lambda p, across, d, wide, kind, sky, thin, key, sway=0.0: c.add(p, across, d, wide, kind, root, sky=sky, thin=thin, key=key, sway=sway)
        for i in range(locks if swept is None else 0):
            side = -1 if i % 2 else 1
            s = r.uniform(0, 0.10) if i < locks * 0.4 else r.uniform(0, 1)
            f = self.part_line(s, side, goal, low, off, deep)
            t0 = r.uniform(0.0, 0.05) if i % 3 else r.uniform(0.1, 0.4)
            t = np.linspace(t0, min(t0 + r.uniform(0.35, 0.6), 0.94), 7)
            d = f(t)
            p = h.c + d * (self.reach(d, s, t, puff) + 0.0014 + r.uniform(0, 0.0012))[:, None]
            put(p, np.cross(np.gradient(p, axis=0), d), d, r.uniform(0.010, 0.017), strand.LOCK, 0.9, r.uniform(0.45, 0.9), 0)
        if swept is not None:
            for i in range(locks):
                side = i % 2
                sx = -1 if side == 0 else 1
                az = sx * r.uniform(0.05, np.pi - 0.05)
                y = h.edge(np.array(az), h.line, h.ear + 0.014, h.nape - 0.002) + 0.006
                d0 = h.way(np.array(az), h.level(np.array(az), y)); d1 = h.way(np.array(swept[side][0]), np.array(swept[side][1]))
                ang = np.arccos(np.clip(d0 @ d1, -1, 1))
                t = np.linspace(r.uniform(-0.05, 0.05), r.uniform(0.3, 0.6), 6)
                d = (np.sin((1 - t) * ang)[:, None] * d0 + np.sin(t * ang)[:, None] * d1) / np.sin(ang)
                a, e = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(np.clip(d[:, 1], -1, 1))
                k = step(t, 0.0, 0.40)
                p = h.c + d * (h.out(a, e, True) * (1 - k) + h.out(a, e) * k + puff * step(t, 0.04, 0.5) + 0.0022)[:, None]
                put(p, np.cross(np.gradient(p, axis=0), d), d, r.uniform(0.010, 0.016), strand.LOCK, 0.9, r.uniform(0.5, 0.9), 0)
        for i in range(fly):
            side = -1 if i % 2 else 1
            s, t0 = r.uniform(0, 1), r.uniform(0.0, 0.6)
            t = t0 + np.linspace(0, r.uniform(0.10, 0.28), 5)
            k = np.linspace(0, 1, 5)
            d = self.part_line(s, side, goal, low, off, deep)(t)
            p = h.c + d * (self.reach(d, s, t, puff) + 0.001 + r.uniform(0.0005, 0.0035) * k ** 1.5)[:, None]
            put(p, np.cross(np.gradient(p, axis=0), d), d, r.uniform(0.005, 0.010), strand.WISP, 1.0, r.uniform(0.35, 0.7), 1)
        # Down at the brow and before the ears, where a comb never gets them all.
        for i in range(16):
            sx = -1 if i % 2 else 1
            a = sx * r.uniform(0.25, 1.15)
            y0 = float(h.edge(np.array(a), h.line, h.ear + 0.012, h.nape)) + 0.010
            e0 = float(h.level(np.array(a), y0))
            k = np.linspace(0, 1, 5)
            d = h.way(a + sx * 0.10 * k, e0 - r.uniform(0.03, 0.10) * np.sin(np.pi * k * 0.7))
            aa, ee = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(d[:, 1])
            p = h.c + d * (h.out(aa, ee, True) + 0.0015 + 0.002 * k)[:, None]
            put(p, np.cross(np.gradient(p, axis=0), d), d, r.uniform(0.005, 0.009), strand.WISP, 1.0, r.uniform(0.35, 0.6), 1)
        if knot is not None:
            for spot in np.atleast_2d(knot):
                for i in range(24):
                    w = unit(r.normal(size=3)); u = unit(np.cross(w, r.normal(size=3)))
                    a = np.linspace(0, r.uniform(0.9, 1.8), 5)
                    d = u * np.cos(a)[:, None] + w * np.sin(a)[:, None]
                    grow = size * r.uniform(0.95, 1.10) + 0.008 * r.random() * np.linspace(0, 1, 5) ** 2
                    p = spot + d * grow[:, None]
                    put(p, np.cross(np.gradient(p, axis=0), d), d, 0.007, strand.WISP, 1.0, 0.55, 2)
        for path, across, wide in cards:
            d = unit(np.cross(unit(np.gradient(path, axis=0)), across))
            if (d * (path - h.c) * [1, 0, 1]).sum() < 0:
                d = -d
            k = np.linspace(0, 1, len(path))
            put(path, across, d, wide * (1 - 0.35 * k), strand.LOCK, 0.9, r.uniform(0.7, 1.0), 3, 0.5)
        a = c.done()
        a["joint"], a["weight"] = self.weights(a["at"])
        write(self.work / "out" / f"hair_{name}", {"kind": "hair", "rig": "f", "bones": h.bones}, **a)


def styles(work, h, tools, do):
    """name: the pieces, and what the strands over them need."""
    if not any(do(n) for n in NAMES):
        return
    k = Tress(work, h, tools)
    on = lambda az, el, lift: h.on(np.array(az), np.array(el), lift)
    pin, bun = tools.pin, tools.bun

    if do("f_plait"):        # one plait over the shoulder, two locks at the cheeks
        goal, cards = (np.pi, -0.12), []
        own = dict(puff=0.011, low=0.004)
        start = on(np.pi - 0.55, -0.34, 0.006)
        p = k.parted(goal, **own) + bun(on(np.pi - 0.25, -0.16, -0.004), (0.25, -0.2, -1), 0.026, turns=1.6, tall=0.7)
        p += k.plait(k.over_shoulder(1, start), 0.0195, 8.5)
        for s in (-1, 1):
            p += k.tendril(s, 1.505, cards)
        k.stow("f_plait", p + k.flower(on(1.95, 0.10, 0.020), (1, 0.2, -0.2), 0.0085))
        k.strands("f_plait", cards, goal, seed=11, **own)
    if do("f_plaits"):       # two of them, ringed, and a circlet: from the grass
        cards, own = [], dict(puff=0.008, low=-0.002)
        goal = (2.25, -0.22)
        p = k.parted(goal, **own)
        for s in (-1, 1):
            p += k.plait(k.over_shoulder(s, on(s * 2.2, -0.30, 0.008), low=1.08), 0.0185, 9.5, rings=(0.10, 0.62, 0.80))
            p += k.tendril(s, 1.515, cards, many=3)
        k.stow("f_plaits", p + k.band(0.030, BAND, SILK, 0.014, drops=False) + k.band(0.030, METAL, GOLD, 0.004, lift=0.0142))
        k.strands("f_plaits", cards, goal, seed=12, **own)
    if do("f_twin"):         # two knots with ribbons
        goals, cards = ((-2.05, 0.80), (2.05, 0.80)), []
        p, spots = k.swept(goals, 0.009), []
        for s, g in zip((-1, 1), goals):
            q = on(g[0], g[1], 0.004)
            way = unit(q - h.c + [0, 0.01, 0])
            p += bun(q, way, 0.034, turns=2.0, tall=1.0)
            p.append(tools.lathe([(0.026, 0.0), (0.031, 0.003), (0.031, 0.010), (0.026, 0.013)], BAND, SILK, 16, q, way))
            for j in (0, 1):
                f = np.linspace(0, 1, 9)
                mid = q + np.stack([s * (0.026 + 0.012 * f + 0.010 * j), 0.004 - (0.115 + 0.02 * j) * f ** 1.1, -0.010 - 0.012 * np.sin(f * 2.4) - 0.012 * j], 1)
                rows = np.stack([mid + [0, 0, z] for z in (-0.0055, 0.0, 0.0055)], 1)
                r = facing(ribbon(rows, BAND, SILK, none), q)
                r.sway = np.repeat(f, 3) * 0.6
                p.append(r)
            spots.append(q + way * 0.020)
            p += k.tendril(s, 1.508, cards, many=6)
        k.stow("f_twin", p)
        k.strands("f_twin", cards, (np.pi, 0.5), puff=0.009, seed=13, swept=goals, knot=spots, size=0.034, fly=0)
    if do("f_tail"):         # a high tail, tied with a long ribbon
        goal, cards = (np.pi, 0.92), []
        q = on(goal[0], goal[1], 0.004)
        p = [tools.combed(h, goal, 0.011, seed=17)] + k.tail(q + [0, 0.010, -0.004], 1.10, 0.036, 0.052, cards=cards)
        p.append(tools.lathe([(0.018, -0.006), (0.0225, -0.003), (0.0225, 0.010), (0.018, 0.014)], BAND, SILK, 16, q, (0, 0.75, -0.7)))
        p.append(tools.lathe([(0.0215, 0.002), (0.0240, 0.003), (0.0240, 0.007), (0.0215, 0.008)], METAL, GOLD, 16, q, (0, 0.75, -0.7)))
        for s in (-1, 1):
            f = np.linspace(0, 1, 16)
            mid = q + np.stack([s * (0.018 + 0.026 * np.sin(f * 2.2)), -0.36 * f ** 1.15, -0.030 - 0.02 * f], 1)
            mid = k.lay(mid, 0.040, False)
            r = facing(ribbon(np.stack([mid + [w, 0, 0] for w in (-0.008, 0.0, 0.008)], 1), BAND, SILK, none), q + [0, 0, 0.2])
            r.sway = np.repeat(f, 3)
            p.append(r)
            p += k.tendril(s, 1.500, cards, many=5)
        k.stow("f_tail", p, 6000)
        tools.loose(work, "f_tail", h, goal, 0.011, None, None, 0.03, 14, more=(cards, k.weights))
    if do("f_half"):         # half of it up in loops, half down the back
        goal, cards = (np.pi, 0.62), []
        own = dict(puff=0.013, low=0.012)
        q = on(np.pi, 0.86, 0.008)
        p = k.parted(goal, **own) + k.fall(1.14, cards=cards, top=0.028)
        p += k.loops(q, ((-0.022, -0.004, -0.004, 0.024, 0.35), (0.022, -0.004, -0.004, 0.024, -0.35), (0.0, 0.004, -0.014, 0.027, 0.0)))
        p += bun(q, (0, 0.9, -0.5), 0.030, turns=1.6, tall=0.8)
        p += k.comb(q + [0, 0.006, 0.030]) + pin(q + [-0.070, 0.014, -0.004], q + [0.074, 0.022, -0.004], head=0.0055)
        p += k.flower(q + [-0.046, 0.004, 0.026], (-0.6, 0.4, 0.8), 0.0085) + k.dangles(q + [0.074, 0.018, -0.004], 0.060)
        for s in (-1, 1):
            p += k.tendril(s, 1.36, cards, many=5, seed=19)
        k.stow("f_half", p, 6800)
        k.strands("f_half", cards, goal, seed=15, knot=q + [0, 0.016, 0], size=0.032, **own)
    if do("f_cloud"):        # high coils leaning to one side, and a pin that steps
        goal, cards = (np.pi, 0.95), []
        own = dict(puff=0.019, low=0.016)
        q = on(np.pi, 1.22, 0.012)
        p = k.parted(goal, **own) + [tools.combed(h, goal, 0.010, seed=27)]
        p += k.loops(q, ((-0.016, 0.0, 0.006, 0.026, 0.42), (0.016, 0.004, -0.006, 0.034, -0.30), (0.030, -0.004, 0.012, 0.023, -0.75), (-0.004, 0.006, -0.018, 0.030, 0.10)), 0.0145)
        p += bun(q + [0, -0.006, -0.006], (0.1, 1, -0.3), 0.036, turns=1.8, tall=0.9)
        p += bun(on(np.pi, 0.15, 0.006), (0, 0.1, -1), 0.040, turns=1.8, tall=0.6)
        p += k.comb(q + [0, -0.004, 0.036]) + pin(q + [-0.086, 0.016, 0.004], q + [0.090, 0.030, 0.004], head=0.0065)
        for x, s_ in ((-0.050, 0.0105), (-0.034, 0.0075), (-0.063, 0.007)):
            p += k.flower(q + [x, -0.002 + abs(x + 0.05) * 0.8, 0.030], (-0.5, 0.35, 0.9), s_)
        p += k.dangles(q + [0.088, 0.026, 0.004], 0.078, 3)
        for s in (-1, 1):
            p += k.tendril(s, 1.500, cards, many=4, seed=23)
        k.stow("f_cloud", p, 6000)
        k.strands("f_cloud", cards, goal, seed=16, knot=q + [0, 0.022, 0], size=0.040, **own)
    if do("f_nape"):         # a full soft knot low on the neck, a jade pin
        goal, cards = (np.pi, -0.18), []
        own = dict(puff=0.014, low=0.002)
        q = on(np.pi, -0.16, 0.004)
        p = k.parted(goal, **own) + bun(q, (0.0, 0.05, -1), 0.049, turns=2.3, tall=0.75)
        p += pin(q + [-0.076, 0.020, -0.020], q + [0.080, 0.002, -0.022], BAND, SILK, r=0.0030, head=0.0055) + k.flower(on(-2.15, 0.02, 0.022), (-1, 0.2, -0.6), 0.0085)
        for s in (-1, 1):
            p += k.tendril(s, 1.500, cards, many=5, seed=29)
        k.stow("f_nape", p)
        k.strands("f_nape", cards, goal, seed=17, knot=q + [0, 0, -0.022], size=0.047, **own)
    if do("f_waves"):        # long loose waves under a gold circlet: down the road from Persia
        goal, cards = (np.pi, 0.30), []
        own = dict(puff=0.015, low=-0.002)
        p = k.parted(goal, **own) + k.fall(1.10, az=1.52, wide=0.112, wave=0.0085, locks=13, cards=cards, top=0.018, turn=6.5, seed=8)
        for s in (-1, 1):
            p += k.tendril(s, 1.27, cards, many=8, wave=0.009, seed=31, wide=0.017)
            p += k.tendril(s, 1.33, cards, az=1.20, many=5, wave=0.008, seed=37, wide=0.016)
        k.stow("f_waves", p + k.band(0.033, wide=0.0055), 6800)
        k.strands("f_waves", cards, goal, seed=18, **own)
    if do("f_bob"):          # cut to the jaw, as nobody here wears it
        goal, cards = (np.pi, 0.30), []
        own = dict(puff=0.015, low=-0.004, off=0.32)
        p = k.parted(goal, **own)
        rng = np.random.default_rng(4)
        for layer in (0, 1):
            for i in range(17 - layer * 2):
                a = np.pi + (i / (16 - layer * 2) * 2 - 1) * (np.pi - 1.20 - 0.10 * layer)
                back = step(-np.cos(a), -0.4, 0.9)
                y0, y1 = 0.022, -0.128 + 0.018 * back + rng.uniform(-0.006, 0.006)
                y = np.linspace(y0, y1, 12)
                f = np.linspace(0, 1, 12)
                e = h.level(np.full(12, a), np.maximum(y, -0.055))
                r = h.out(np.full(12, a), e) * np.cos(e)
                r = np.where(y < -0.055, r[np.argmin(np.abs(y + 0.055))], r)
                r = np.maximum(r, 0.074 + 0.004 * back) + 0.013 + 0.010 * np.sin(np.pi * np.clip(f * 0.9, 0, 1)) - 0.020 * step(f, 0.72, 1.0) - 0.006 * layer
                line = h.c + np.stack([np.sin(a) * r, y, np.cos(a) * r], 1)
                side = np.tile([np.cos(a), 0, -np.sin(a)], (12, 1))
                p.append(k.bundle(line, 0.0165 * (0.85 + 0.25 * np.sin(np.pi * f)) * (1 - 0.35 * step(f, 0.8, 1)), 0.0052, uv0=rng.random(), across=side, sides=6, thin=0.018))
                for _ in range(2):
                    cards.append((line + side * rng.uniform(-0.012, 0.012) + unit((line - h.c) * [1, 0, 1]) * 0.005 + [0, -0.006, 0] * f[:, None], side, rng.uniform(0.013, 0.02)))
        k.stow("f_bob", p)
        k.strands("f_bob", cards, goal, seed=19, **own)


NAMES = ("f_plait", "f_plaits", "f_twin", "f_tail", "f_half", "f_cloud", "f_nape", "f_waves", "f_bob")
