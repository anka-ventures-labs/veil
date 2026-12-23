"""Grows the trees: art/nature/<species>_<n>.res (near) and _<n>_mid.res.

    v/bin/python nature/make/trees.py [species ...]
    tools/godot.sh --headless --script res://props/make/bake.gd
    python3 nature/make/catalogue.py

Habits, heights and trunk sizes after Flora of China (eFloras.org) and
photographs of courtyard and temple trees in Shanxi.

Surfaces. "bark": UV metres over the tile, UV2 (bark layer, tone). "leaf" and
"twig" (bare wood): UV in the sprig atlas, UV2 (light through, flutter).
COLOR in both: sky seen, warm or cool, phase of its bough, give of its bough.
"""
import json, sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "props/make")]
import mesh, rays
from growth import A, Wood, ball, smooth, unit
from shoots import frame, path, rotate

SPRIGS = json.loads((mesh.ROOT / "art/nature/sprigs.json").read_text())
TABLE = HERE / "grown.json"
TWIGS = ("elm_a", "elm_b", "scholar_a", "scholar_b", "persimmon_a", "plum_a", "ginkgo_bare")
PINE, WILLOW, ELM, BROWN, STRIPS, CHERRY, FRUIT, CULM = range(8)


class Tree:
    def __init__(self, name, seed, bark, tile, tone=0.0, flute=.03, flare=.7, lobes=5):
        self.name, self.rng = name, np.random.default_rng(seed)
        self.bark, self.tile, self.tone = bark, tile, tone
        self.flute, self.flare, self.lobes = flute, flare, lobes
        self.parts = {"near": [], "mid": []}          # wood
        self.cards = {"near": [], "mid": []}
        self.crown = A([0, 6., 0])
        self.high = 10.

    # -- wood -----------------------------------------------------------------
    def tube(self, p, r, sides, layer, tone, give, phase, which, base=False, closed=False):
        rng, n = self.rng, len(p)
        d = unit(np.gradient(p, axis=0))
        # Carry one frame along, so the tube does not twist.
        a = frame(d[0])[0]; rows = []
        for i in range(n):
            a = unit(a - d[i] * np.dot(a, d[i])); rows.append(a)
        a = A(rows); b = np.cross(d, a)
        ang = 2 * np.pi * np.arange(sides + 1) / sides
        R = np.repeat(r[:, None], sides + 1, 1)
        if base:
            y = p[:, 1:2]; f = rng.uniform(0, 6.3, 4)
            R = R * (1 + self.flute * (np.sin(3 * ang + 1.1 * y + f[0]) + .7 * np.sin(5 * ang - .8 * y + f[1]) + .4 * np.sin(9 * ang + 2.3 * y + f[2])))
            foot = np.exp(-np.maximum(y + .05, 0) / .32)
            R = R * (1 + self.flare * foot * (.55 + .45 * np.cos(self.lobes * ang + f[3] + .6 * np.sin(2 * ang))))
        v = p[:, None] + R[..., None] * (np.cos(ang)[None, :, None] * a[:, None] + np.sin(ang)[None, :, None] * b[:, None])
        # Normals from the surface itself.
        du = np.gradient(v[:, :-1], axis=0)
        ring = v[:, :-1]
        dv = np.roll(ring, -1, 1) - np.roll(ring, 1, 1)
        nn = unit(np.cross(dv, du)); nn = np.concatenate([nn, nn[:, :1]], 1)
        flip = np.sum(nn * (v - p[:, None]), -1, keepdims=True) < 0
        nn = np.where(flip, -nn, nn)
        long = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
        round_ = 2 * np.pi * r.max() / self.tile
        turns = max(1, round(round_)) if round_ > .6 else round_
        u = ang / (2 * np.pi)
        if round_ <= .6: u = np.abs(2 * u - 1)
        uv = np.stack(np.broadcast_arrays(u[None] * turns, long[:, None] / self.tile * max(1.0, turns / max(round_, .05) if round_ > .6 else 1.0)), -1)
        i, k = np.mgrid[0:n - 1, 0:sides]
        s = i * (sides + 1) + k
        # Clockwise from outside, as the engine wants.
        f = np.stack([s, s + sides + 1, s + 1, s + 1, s + sides + 1, s + sides + 2], -1).reshape(-1, 3)
        q0, q1, q2 = (v.reshape(-1, 3)[f[len(f) // 2][j]] for j in range(3))
        if np.dot(np.cross(q1 - q0, q2 - q0), nn.reshape(-1, 3)[f[len(f) // 2][0]]) > 0: f = f[:, ::-1]
        wide = lambda x: np.repeat(np.broadcast_to(x, n)[:, None], sides + 1, 1).ravel()
        self.parts[which].append(dict(v=v.reshape(-1, 3), n=nn.reshape(-1, 3), uv=uv.reshape(-1, 2), uv2=np.c_[wide(float(layer)), wide(tone)],
                                      c=np.c_[np.ones(n * (sides + 1)), np.full(n * (sides + 1), .5), wide(phase), wide(give)], f=f, mid=np.repeat(p, sides + 1, 0)))

    def dress(self, wood, thin=.0045, mid=.022, detail=1.0, kink=.0, tone=None):
        """Strands to tubes, near and mid. Leaves self.give, self.phase, self.dir per node."""
        rng = self.rng
        P, r, runs = A(wood.p), wood.r, wood.strands()
        self.give, self.phase, self.dir = np.zeros(len(P)), np.zeros(len(P)), np.zeros((len(P), 3))
        for run in runs:
            ids = run["nodes"]; p = P[ids].copy(); rad = r[ids].copy()
            if run["parent"] is not None:
                rad[0] = min(rad[0], rad[1] * 1.35)
                phase = self.phase[ids[0]] if run["level"] > 1 else rng.random()
                start = self.give[ids[0]]
            else: phase, start = 0., 0.
            if len(ids) == 1: continue
            length = np.linalg.norm(np.diff(p, axis=0), axis=1)
            slack = np.r_[start, start + np.cumsum(length * .011 / np.maximum(rad[1:], .004))]
            if run["level"] == 0: slack = np.zeros(len(ids)) + np.maximum(0, slack - slack[0]) * .15
            give = np.minimum(slack, 1.0)
            d = unit(np.gradient(p, axis=0))
            skip = 1 if run["parent"] is not None else 0
            self.give[ids[skip:]] = give[skip:]; self.phase[ids[skip:]] = phase; self.dir[ids[skip:]] = d[skip:]
            big = rad[1:].max() if len(rad) > 1 else rad[0]
            trunk = run["level"] == 0
            shade = (lambda q, s: np.full(len(q), self.tone)) if tone is None else tone
            if big >= thin:
                pieces = max(1, int(round((4 if trunk else 2 if big > .05 else 1) * detail)))
                q, s = smooth(p, rad, pieces)
                if kink and len(q) > 3: q[1:-1] += rng.normal(0, 1, (len(q) - 2, 3)) * np.minimum(s[1:-1, None] * kink * (.12 if trunk else 1.), .05)
                g = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, len(give)), give)
                sides = int(np.clip(3 + 22 * np.sqrt(big), 3, 9)) if not trunk else int(np.clip(10 + 40 * big, 12, 26))
                self.tube(q, s, sides, self.bark, shade(q, s), g, phase, "near", trunk)
            if big >= mid:
                keep = np.ones(len(p), bool)
                if not trunk and len(p) > 4: keep[1:-1:2] = False
                self.tube(p[keep], rad[keep], 9 if trunk else 5 if big > .06 else 3, self.bark, shade(p[keep], rad[keep]), give[keep], phase, "mid", trunk)
        self.runs = runs
        return runs

    def bead(self, at, radius, phase, give, layer=FRUIT, squash=.82):
        """A fruit with its calyx, thirty-odd triangles."""
        for which, (n, m) in (("near", (7, 4)), ("mid", (4, 2))):
            t = np.linspace(0, np.pi, m + 1)
            y = np.cos(t) * squash; w = np.maximum(np.sin(t), .02)
            p = A(at) + np.stack([0 * y, y * radius, 0 * y], 1)
            self.tube(p, w * radius, n, layer, self.rng.random(), give, phase, which)

    # -- cards ----------------------------------------------------------------
    def card(self, at, up, face, sprig, scale, phase, give, which=("near", "mid"), bend=.12, pieces=1, flutter=1.0, out=None, centred=False, wide=1.0):
        s = SPRIGS[sprig]; w, h = s["size"][0] * scale * wide, s["size"][1] * scale
        up = unit(A(up, float)); side = unit(np.cross(up, A(face, float))); face = np.cross(side, up)
        u0, v0, uw, vh = s["uv"]
        if self.rng.random() < .5: u0, uw = u0 + uw, -uw
        for k in which:
            t = np.linspace(0, 1, (pieces if k == "near" else 1) + 1)
            low = -.5 if centred else 0.
            c = A(at) + up * ((t + low) * h)[:, None] - face * (bend * h * (t if not centred else np.abs(t - .5) * 2) ** 2)[:, None]
            v = np.stack([c - side * w / 2, c + side * w / 2], 1).reshape(-1, 3)
            uv = np.stack([np.tile([u0 + .002, u0 + uw - .002] if uw > 0 else [u0 - .002, u0 + uw + .002], len(t)), np.repeat(v0 + vh * (1 - t * .996 - .002), 2)], 1)
            n = A(face) if out is None else unit(A(face) * .15 + A(out))
            f = np.concatenate([[(2 * i, 2 * i + 2, 2 * i + 1), (2 * i + 1, 2 * i + 2, 2 * i + 3)] for i in range(len(t) - 1)])
            m = len(v)
            self.cards[k].append(dict(kind="twig" if sprig in TWIGS else "leaf", v=v, n=np.tile(n, (m, 1)), uv=uv, uv2=np.c_[np.ones(m), np.repeat(t, 2) * flutter], f=f,
                                      c=np.c_[np.ones(m), np.full(m, self.rng.random()), np.full(m, phase), np.full(m, give)], mid=np.tile(A(at) + up * h * (.5 + low), (m, 1))))

    def outward(self, at, up=.35):
        return unit((A(at) - self.crown) * A([1, .8, 1]) + A([0, up, 0]))

    # -- out ------------------------------------------------------------------
    def write(self, girth, **more):
        report = {}
        for which in ("near", "mid"):
            surfaces = []
            wood = join(self.parts[which])
            decks = {k: join([c for c in self.cards[which] if c["kind"] == k]) for k in ("leaf", "twig")}
            # How much sky each place sees through the crown.
            tv, tf = [wood["v"]], [wood["f"]]
            for cards in decks.values():
                if cards: tf.append(cards["f"] + sum(len(v) for v in tv)); tv.append(cards["v"])
            scene = rays.Scene(np.vstack(tv), np.vstack(tf))
            thin = more.get("through", .75)
            for name, s in (("bark", wood), *decks.items()):
                if not s: continue
                at, back = np.unique(np.round(s["mid"], 3), axis=0, return_inverse=True)
                if name == "bark":
                    sky = scene.sky(s["v"] + s["n"] * .02, unit(s["n"] + A([0, .4, 0])), 24, 7., floor=0., through=thin)
                    if which == "near" and len(s["v"]) > 24:
                        close = scene.sky(s["v"] + s["n"] * .004, s["n"], 24, .5, through=.6)
                        sky = sky * (.35 + .65 * np.clip(close * 1.15, 0, 1))
                else:
                    o = unit((at - self.crown) * A([1, .8, 1]) + A([0, 2.5, 0]))
                    sky = scene.sky(at, o, 40, 7., floor=0., through=thin)[back.ravel()]
                s["c"][:, 0] = np.clip(sky * 1.12, .05, 1)
                surfaces.append(dict(name=name, vertex=s["v"], normal=s["n"], uv=s["uv"], uv2=s["uv2"], color=np.clip(s["c"], 0, 1), index=s["f"].ravel()))
            mesh.write(self.name + ("" if which == "near" else "_mid"), "nature", surfaces, lods=False)
            report[which] = [len(s["index"]) // 3 for s in surfaces]
        v = join(self.parts["near"])["v"]
        if self.cards["near"]: v = np.vstack([v] + [c["v"] for c in self.cards["near"]])
        book = json.loads(TABLE.read_text()) if TABLE.exists() else {}
        book[self.name] = dict(height=round(float(v[:, 1].max()), 2), spread=round(float(np.percentile(np.hypot(v[:, 0], v[:, 2]), 99.5) * 2), 2), girth=girth, near=report["near"], mid=report["mid"], **more)
        TABLE.write_text(json.dumps(dict(sorted(book.items())), indent=1) + "\n")
        print(f"{self.name:14s} {report['near']} mid {report['mid']}  {book[self.name]['height']} m high, {book[self.name]['spread']} wide", flush=True)


def join(parts):
    if not parts: return None
    out = {k: np.concatenate([p[k] for p in parts]) for k in ("v", "n", "uv", "uv2", "c", "mid")}
    base = np.cumsum([0] + [len(p["v"]) for p in parts[:-1]])
    out["f"] = np.concatenate([p["f"] + b for p, b in zip(parts, base)])
    return out


def trunk(rng, high, lean, wander, step=.35):
    """A stem from just under the ground, leaning and correcting itself."""
    n = int(high / step); p = [A([0, -.35, 0.])]
    d = unit(A([lean[0], 1, lean[1]])); q = A([0, 0, 0.]); p.append(q)
    side = rng.normal(0, 1, 3) * A([1, 0, 1])
    for i in range(n):
        side = side * .8 + rng.normal(0, 1, 3) * A([1, .15, 1]) * .6
        d = unit(d + side * wander + A([0, .06, 0]))
        q = q + d * step; p.append(q)
    return p


def twigs(t, wood, sprigs, size, thick, more=1, spread=50, lift=.2, through=1.0, share=1.0, mid_share=.45, flutter=.5, pieces=1, droop=0.):
    """Cards on every thin node: one along it, and more off its sides."""
    rng = t.rng; P = A(wood.p); r = wood.r
    ends = np.ones(len(P), bool); ends[A(wood.up)[1:]] = False
    seats = np.flatnonzero((r < thick) & (P[:, 1] > .8))
    for i in seats:
        d = t.dir[i]
        for k in range((1 if ends[i] else 0) + more):
            if rng.random() > share: continue
            if ends[i] and k == 0: along = d
            else:
                a, b = frame(d); w = rng.uniform(0, 2 * np.pi); g = np.radians(spread * rng.uniform(.7, 1.3))
                along = d * np.cos(g) + (a * np.cos(w) + b * np.sin(w)) * np.sin(g)
            along = unit(along + A([0, lift - droop, 0]) + t.outward(P[i], 0) * .15)
            both = rng.random() < mid_share
            name = sprigs[int(rng.integers(len(sprigs)))]
            s = size * rng.uniform(.8, 1.2)
            t.card(P[i] - along * .02, along, rng.normal(size=3), name, s, t.phase[i], t.give[i], ("near",), .10 * rng.normal(), pieces, flutter, t.outward(P[i]))
            if both: t.card(P[i] - along * .02, along, rng.normal(size=3), name, s * 1.32, t.phase[i], t.give[i], ("mid",), 0, 1, flutter, t.outward(P[i]))


# -- species --------------------------------------------------------------------

def pine(name, seed, high, lean, plates):
    """Pinus tabuliformis grown old in a courtyard: a bare leaning stem and
    flat plates of needles, the top one an umbrella."""
    t = Tree(name, seed, PINE, .85, flute=.035, flare=.45, lobes=5); rng = t.rng
    w = Wood((0, -.35, 0))
    stem = trunk(rng, high * .93, lean, .055, .38)
    ids = [0] + w.limb(stem[1:], 0)
    P = lambda: A(w.p)
    top = stem[-1]
    turn = rng.uniform(0, 6.3)
    for k in range(plates):
        s = k / (plates - 1)
        y = high * (.42 + .52 * s ** .85)
        i = int(np.argmin(np.abs(A(stem)[:, 1] - y)))
        i = min(i, len(stem) - 2)
        last = k == plates - 1
        turn += 2.4 + rng.uniform(-.5, .5)
        far = high * (.40 * (1 - .55 * s)) * rng.uniform(.75, 1.15)
        out = A([np.cos(turn), 0, np.sin(turn)])
        start = A(stem[i]); base = ids[i]
        if last: far, centre = high * .10, start + A([0, .35, 0])
        else:
            m = max(3, int(far * .62 / .3)); q = start; line = []
            d = unit(out + A([0, rng.uniform(.0, .35), 0]))
            for j in range(m):
                d = unit(d + rng.normal(0, .16, 3) * A([1, .7, 1]) + A([0, -.10 if j < m * .6 else .16, 0]) + out * .12)
                q = q + d * .3; line.append(q)
            base = w.limb(line, base)[-1]; centre = q + out * far * .12
        size = A([1., 0, 1.]) * (far * .52 + .55) * rng.uniform(.9, 1.15)
        count = int(95 * size[0] ** 1.6) + 40
        g = ball(rng, count, centre + A([0, .12, 0]), (size[0], .28 + .05 * far, size[2] * rng.uniform(.8, 1.1)), .2)
        # The plate sags at its rim and is ragged.
        g[:, 1] -= .10 * (np.hypot(g[:, 0] - centre[0], g[:, 2] - centre[2]) / size[0]) ** 2 * far * .5
        since = base if not last else ids[-3]
        w.colonise(rng, g, .21, 1.3, .24, (0, .02, 0), .20, since, stiff=.2)
    w.thickness(.0065, high * .0215, 2.1)
    t.crown = A([top[0] * .6, high * .55, top[2] * .6]); t.high = high
    low = high * .30
    t.dress(w, .006, .020, kink=.10, tone=lambda q, s: np.clip((q[:, 1] - low) / (high * .32), 0, 1) * np.clip(1.15 - s * .5, .7, 1))
    pts, r = A(w.p), w.r
    ends = np.ones(len(pts), bool); ends[A(w.up)[1:]] = False
    for i in np.flatnonzero(r < .0125):
        d = t.dir[i]
        n = 2 if ends[i] else 1
        for k in range(n):
            if not ends[i] and rng.random() < .35: continue
            a = rng.uniform(0, 6.3); flat = A([np.cos(a), 0, np.sin(a)])
            up = unit(d * .5 * (1 if ends[i] else .3) + A([0, .85, 0]) + flat * rng.uniform(.2, .8))
            o = unit(t.outward(pts[i], .2) * .5 + A([0, 1., 0]))
            which = ("near", "mid") if rng.random() < .55 else ("near",)
            t.card(pts[i] - up * .05, up, rng.normal(size=3), ("pine_a", "pine_b")[int(rng.integers(2))], rng.uniform(.72, 1.0), t.phase[i], t.give[i], which, .10, 1, .5, o)
        if rng.random() < .75:
            face = unit(A([0, 1, 0]) + rng.normal(0, .28, 3)); up = np.cross(face, rng.normal(size=3))
            t.card(pts[i] + A([0, .13, 0]), up, face, "pine_top", rng.uniform(.85, 1.25), t.phase[i], t.give[i], ("near", "mid") if rng.random() < .6 else ("near",), .12, 2, .4, A([0, 1., 0]), True)
    t.write(high * .024, through=.55, evergreen=True)


def broad(name, seed, bark, tile, high, fork, centre, size, goals, sprigs, base, step=.34, lean=(0, 0), wander=.03, pull=(0, .05, 0), jitter=.16, kink=.12,
          reach=2.6, kill=.42, card=1.0, thick=.0085, more=1, spread=48, lift=.15, share=1.0, shell=.35, tone=0., flute=.04, flare=.75, tip=.0042, e=2.0, after=None, **kw):
    """Any round-headed tree: a stem that forks and fills an egg of space."""
    t = Tree(name, seed, bark, tile, tone, flute, flare); rng = t.rng
    w = Wood((0, -.35, 0))
    stem = trunk(rng, fork, lean, wander, .35)
    ids = w.limb(stem[1:], 0)
    c = A(centre, float) + A([stem[-1][0], 0, stem[-1][2]])
    g = ball(rng, goals, c, size, shell, fork * .92)
    # Gaps between the limbs: take bites out of the egg.
    for _ in range(5):
        hole = c + unit(rng.normal(size=3)) * A(size) * rng.uniform(.5, .95); g = g[np.linalg.norm(g - hole, axis=1) > size[0] * rng.uniform(.18, .34)]
    w.colonise(rng, g, step, reach, kill, pull, jitter, ids[-min(4, len(ids))], stiff=.45)
    w.thickness(tip, base, e)
    t.crown, t.high = c, high
    t.dress(w, .0042, .020, kink=kink)
    if sprigs: twigs(t, w, sprigs, card, thick, more, spread, lift, share=share, **kw)
    if after: after(t, w)
    t.write(base * 1.15, through=.9 if name.split("_")[0] not in ("ginkgo",) else .7)
    return t


def fruit(t, w):
    rng = t.rng; P, r = A(w.p), w.r
    seats = np.flatnonzero((r < .010) & (P[:, 1] > 2.2)); rng.shuffle(seats)
    for i in seats[:int(len(seats) * .16)]:
        for k in range(rng.integers(1, 3)):
            t.bead(P[i] + rng.normal(0, .03, 3) - A([0, .055, 0]), rng.uniform(.024, .034), t.phase[i], t.give[i])


def willow(name, seed, high, reach_):
    """Salix babylonica: limbs that rise and open, shoots that hang."""
    t = Tree(name, seed, WILLOW, .9, 0., .06, .9, 6); rng = t.rng
    w = Wood((0, -.35, 0))
    stem = trunk(rng, high * .26, (rng.normal(0, .10), rng.normal(0, .10)), .06)
    ids = w.limb(stem[1:], 0)
    c = A([stem[-1][0], high * .62, stem[-1][2]])
    g = ball(rng, 2600, c, (reach_, high * .37, reach_), .15, high * .40)
    w.colonise(rng, g, .36, 2.8, .55, (0, .26, 0), .20, ids[-3], stiff=.6)
    w.thickness(.0055, high * .032, 2.0)
    t.crown, t.high = c - A([0, 1.5, 0]), high
    t.dress(w, .0052, .022, kink=.15)
    P, r = A(w.p), w.r
    ends = np.ones(len(P), bool); ends[A(w.up)[1:]] = False
    for i in np.flatnonzero((r < .013) & (P[:, 1] > high * .36)):
        for k in range(2 if ends[i] else 1):
            if not ends[i] and rng.random() < .45: continue
            # A curtain: out over the end of the twig, then straight down.
            fall = min(rng.uniform(.9, 1.0) * (P[i][1] - rng.uniform(1.5, 3.4)), rng.uniform(1.6, high * .42))
            if fall < .7: continue
            n = max(3, int(fall / .42)); o = unit((t.dir[i] + t.outward(P[i], 0)) * A([1, 0, 1]) + rng.normal(0, .35, 3) * A([1, 0, 1]))
            d = unit(o * .9 + A([0, rng.uniform(-.1, .5), 0])); q = P[i].copy(); line = [q]
            for j in range(n):
                d = unit(d + A([0, -.62, 0]) + rng.normal(0, .04, 3)); q = q + d * fall / n; line.append(q)
            line = A(line); ribbon(t, line, rng, t.phase[i] + rng.uniform(-.08, .08), t.give[i], ("near",) if rng.random() < .55 else ("near", "mid"))
    t.write(high * .034, through=.85)


def ribbon(t, line, rng, phase, give, which):
    """Hanging shoots: one long card, the atlas cell laid end to end."""
    wide = rng.uniform(.30, .48)
    n = len(line); long = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    side = unit(rng.normal(size=3) * A([1, 0, 1])); face = np.cross(side, [0, 1, 0])
    cells = [SPRIGS["willow_b"], SPRIGS["willow_a"]]
    for k in which:
        use = np.arange(n) if k == "near" else np.unique(np.linspace(0, n - 1, max(3, n // 2)).astype(int))
        for a, b in zip(use[:-1], use[1:]):
            t0, t1 = long[a] / long[-1], long[b] / long[-1]
            cell = cells[1 if t0 > .35 or rng.random() < .3 else 0]
            u0, v0, uw, vh = cell["uv"]
            # The lower the piece, the nearer the tips of the shoots.
            s0, s1 = .06 + .92 * t0, .06 + .92 * t1
            w0, w1 = wide * (.55 + .6 * t0) * (1 - .15 * t0), wide * (.55 + .6 * t1) * (1 - .15 * t1)
            v = A([line[a] - side * w0 / 2, line[a] + side * w0 / 2, line[b] - side * w1 / 2, line[b] + side * w1 / 2])
            uv = A([[u0 + .002, v0 + vh * (1 - s0)], [u0 + uw - .002, v0 + vh * (1 - s0)], [u0 + .002, v0 + vh * (1 - s1)], [u0 + uw - .002, v0 + vh * (1 - s1)]])
            sway = np.repeat([t0, t1], 2)
            nn = unit(face * .4 + t.outward(line[a], .1))
            t.cards[k].append(dict(kind="twig", v=v, n=np.tile(nn, (4, 1)), uv=uv, uv2=np.c_[np.ones(4), .4 + 2.2 * sway], f=A([(0, 2, 1), (1, 2, 3)]),
                                   c=np.c_[np.ones(4), np.full(4, rng.random()), np.full(4, phase % 1.), np.minimum(give + sway * .5, 1.)], mid=np.tile((line[a] + line[b]) / 2, (4, 1))))


def ginkgo(name, seed, high):
    """One straight leader, limbs rising at sixty degrees, spurs all along."""
    t = Tree(name, seed, BROWN, .8, 0., .045, .7, 6); rng = t.rng
    w = Wood((0, -.35, 0))
    stem = trunk(rng, high * .96, (rng.normal(0, .02), rng.normal(0, .02)), .012, .36)
    ids = [0] + w.limb(stem[1:], 0)
    S = A(stem); turn = 0.
    y = high * .17
    while y < high * .95:
        s = (y / high - .17) / .78
        i = int(np.argmin(np.abs(S[:, 1] - y)))
        turn += 2.4 + rng.uniform(-.6, .6)
        L = high * .34 * (1 - s) ** .72 * (.62 + .38 * min(1, s * 5)) * rng.uniform(.7, 1.15) + .5
        out = A([np.cos(turn), 0, np.sin(turn)]); d = unit(out + A([0, rng.uniform(.55, .95) + .5 * s, 0])); q = S[i]; at = ids[i]
        for j in range(int(L / .33)):
            d = unit(d + rng.normal(0, .07, 3) + A([0, .015, 0])); q = q + d * .33
            at = w.add(q, at)
            if j > 0 and rng.random() < .78:
                h = unit(np.cross(d, [0, 1, 0])) * rng.choice([-1, 1]); e = unit(d * .75 + h * .8 + rng.normal(0, .25, 3)); z = q; b = at
                for m in range(rng.integers(1, max(2, int((L - j * .33) * 1.6) + 2))):
                    e = unit(e + rng.normal(0, .12, 3) + A([0, .05, 0])); z = z + e * .28; b = w.add(z, b)
        y += high * rng.uniform(.013, .027)
    w.thickness(.0052, high * .0172, 2.0)
    t.crown, t.high = A([0, high * .5, 0]), high
    t.dress(w, .0048, .020, kink=.06)
    P, r = A(w.p), w.r
    ends = np.ones(len(P), bool); ends[A(w.up)[1:]] = False
    for i in np.flatnonzero((r < .020) & (P[:, 1] > high * .15)):
        # The top and the windward side are bare by December.
        lost = np.clip((P[i][1] / high - .35) * 1.0 + .16 * P[i][0] / 4 + rng.normal(0, .18), .08, .92)
        for k in range(3 if ends[i] else 2):
            a, b = frame(t.dir[i]); v = rng.uniform(0, 6.3); g = np.radians(rng.uniform(25, 75)) if not (ends[i] and k == 0) else .1
            along = unit(t.dir[i] * np.cos(g) + (a * np.cos(v) + b * np.sin(v)) * np.sin(g) + A([0, .10, 0]))
            leafy = rng.random() > lost
            if not leafy and rng.random() < .55: continue
            name_ = ("ginkgo_a", "ginkgo_b")[int(rng.integers(2))] if leafy else "ginkgo_bare"
            which = ("near", "mid") if rng.random() < .5 else ("near",)
            t.card(P[i], along, rng.normal(size=3), name_, rng.uniform(.9, 1.35) * (1. if leafy else .75), t.phase[i], t.give[i], which, .1 * rng.normal(), 1, .8, t.outward(P[i]))
    t.write(high * .02, through=.7)


def juniper(name, seed, high, wide):
    """Juniperus chinensis of a temple court: a twisted, ribbed stem under a
    dense dark flame."""
    t = Tree(name, seed, STRIPS, .7, 0., .10, .55, 4); rng = t.rng
    w = Wood((0, -.35, 0))
    stem = trunk(rng, high * .9, (rng.normal(0, .05), rng.normal(0, .05)), .035, .33)
    ids = [0] + w.limb(stem[1:], 0); S = A(stem)
    def girth(y):
        s = np.clip((y / high - .16) / .84, 0, 1)
        return wide * np.clip(s * 6, 0, 1) ** .6 * (1 - s) ** .62
    g = []
    while len(g) < 2600:
        y = rng.uniform(.16, 1.) * high; a = rng.uniform(0, 6.3)
        lump = 1 + .22 * np.sin(3 * a + y * 1.7) + .14 * np.sin(5 * a - y * 2.9 + 1)
        if rng.random() > girth(y) / wide + .1: continue
        k = girth(y) * lump * rng.uniform(.55, 1.) ** .5
        c = S[int(np.argmin(np.abs(S[:, 1] - y)))]
        g.append([c[0] + np.cos(a) * k, y, c[2] + np.sin(a) * k])
    w.colonise(rng, A(g), .24, 1.6, .26, (0, .22, 0), .14, ids[3], stiff=.3)
    w.thickness(.005, high * .026, 2.0)
    t.crown, t.high = A([0, high * .45, 0]), high
    t.dress(w, .010, .03, kink=.10)
    P, r = A(w.p), w.r
    ends = np.ones(len(P), bool); ends[A(w.up)[1:]] = False
    for i in np.flatnonzero((r < .013) & (P[:, 1] > high * .13)):
        o = t.outward(P[i], .1)
        for k in range(3 if ends[i] else 1):
            up = unit(t.dir[i] * .5 + o * .6 + A([0, .75, 0]) + rng.normal(0, .38, 3))
            which = ("near", "mid") if rng.random() < .42 else ("near",)
            t.card(P[i] - up * .06, up, o + rng.normal(0, .9, 3), ("juniper_a", "juniper_b")[int(rng.integers(2))], rng.uniform(1.5, 2.1), t.phase[i], t.give[i] * .5, which, .12, 1, .3, o)
    t.write(high * .03, through=.35, evergreen=True)


def bamboo(name, seed, culms, high, spread):
    """Phyllostachys in a clump by a wall: jointed culms that arch over."""
    t = Tree(name, seed, CULM, .5, 0., 0., 0.); rng = t.rng
    t.crown, t.high = A([0, high * .45, 0]), high
    for c in range(culms):
        a = rng.uniform(0, 6.3); k = spread * np.sqrt(rng.random())
        foot = A([np.cos(a) * k, -.1, np.sin(a) * k * .7]); H = high * rng.uniform(.6, 1.05); R = rng.uniform(.011, .020)
        out = unit(foot * A([1, 0, 1]) + rng.normal(0, .25, 3) * A([1, 0, 1])); arch = rng.uniform(.10, .36)
        n = 22; s = np.linspace(0, 1, n); phase = rng.random(); young = rng.random()
        p = foot + A([0, 1, 0]) * (H * (s - arch * .45 * s ** 4))[:, None] + out * (H * (.05 * s + arch * s ** 3))[:, None]
        rad = R * (1 - .86 * s ** 1.6)
        give = np.clip(s ** 1.8, 0, 1)
        # A joint is a pinch and a ridge.
        q, w2, g2 = [], [], []
        for i in range(n):
            q.append(p[i]); w2.append(rad[i] * 1.14); g2.append(give[i])
            if i < n - 1:
                e = p[i + 1] - p[i]
                q.append(p[i] + e * .05); w2.append(rad[i] * .97); g2.append(give[i])
        t.tube(A(q), A(w2), 6, CULM, young, A(g2), phase, "near")
        t.tube(p[::3], rad[::3], 3, CULM, young, give[::3], phase, "mid")
        for i in range(6, n):
            m = 1 if i < 9 else 2 if i < n - 1 else 3
            for _ in range(m):
                if rng.random() < .18: continue
                a = rng.uniform(0, 6.3); o = A([np.cos(a), 0, np.sin(a)])
                d = unit(p[min(i + 1, n - 1)] - p[i - 1])
                L = H * .11 * (1.15 - s[i]) * rng.uniform(.4, 1.1)
                stem = path(rng, p[i], unit(d * .8 + o), L + .12, 3, .06, (0, -.25, 0))
                t.tube(stem, np.linspace(.003, .0015, 4), 3, CULM, young, give[i], phase, "near")
                for j in range(2, 4):
                    up = unit(stem[j] - stem[j - 1] + A([0, -.15, 0]) + rng.normal(0, .25, 3))
                    which = ("near", "mid") if rng.random() < .5 else ("near",)
                    t.card(stem[j - 1], up, A([0, 1., 0]) + rng.normal(0, .6, 3), ("bamboo_a", "bamboo_b")[int(rng.integers(2))], rng.uniform(.8, 1.15), phase, give[i], which, .25, 1, 1.0, unit(o + A([0, .8, 0])))
    t.write(spread, through=.55, evergreen=True)


GROW = {
    "pine_1": lambda n: pine(n, 11, 9.5, (.16, .05), 9),
    "pine_2": lambda n: pine(n, 27, 7.4, (-.30, .10), 7),
    "pine_3": lambda n: pine(n, 35, 12.0, (.04, -.08), 11),
    "scholar_1": lambda n: broad(n, 5, WILLOW, .95, 13.5, 3.4, (0, 8.4, 0), (5.6, 5.0, 5.2), 4300, ["scholar_a", "scholar_a", "scholar_b"], .40, lean=(.05, 0), jitter=.24, kink=.22, pull=(0, .02, 0)),
    "scholar_2": lambda n: broad(n, 14, WILLOW, .95, 10.5, 2.7, (0, 6.6, 0), (4.5, 3.9, 4.8), 3000, ["scholar_a", "scholar_b"], .30, lean=(-.10, .06), jitter=.26, kink=.22, pull=(0, .02, 0)),
    "scholar_3": lambda n: broad(n, 23, WILLOW, .95, 15.5, 3.0, (0, 9.4, 0), (6.6, 6.0, 6.2), 5200, ["scholar_a", "scholar_a", "scholar_b"], .52, step=.38, lean=(.02, .08), jitter=.24, kink=.25, pull=(0, .02, 0)),
    "elm_1": lambda n: broad(n, 8, ELM, .85, 15.5, 4.2, (0, 10.0, 0), (5.0, 5.8, 5.0), 4600, ["elm_a", "elm_b"], .34, lean=(.03, .02), jitter=.13, pull=(0, .14, 0), lift=.05, droop=.10),
    "elm_2": lambda n: broad(n, 19, ELM, .85, 12.0, 3.4, (0, 7.9, 0), (4.0, 4.4, 4.2), 3300, ["elm_a", "elm_b"], .25, lean=(-.06, .03), jitter=.14, pull=(0, .14, 0), lift=.05, droop=.10),
    "willow_1": lambda n: willow(n, 4, 10.5, 4.6),
    "willow_2": lambda n: willow(n, 12, 8.6, 3.9),
    "willow_3": lambda n: willow(n, 33, 11.8, 5.2),
    "ginkgo_1": lambda n: ginkgo(n, 6, 17.0),
    "ginkgo_2": lambda n: ginkgo(n, 18, 12.5),
    "persimmon_1": lambda n: broad(n, 7, PINE, .40, 7.4, 1.7, (0, 4.6, 0), (3.2, 2.9, 3.1), 1900, ["persimmon_a"], .155, step=.30, lean=(.10, -.04), wander=.06, jitter=.28, kink=.3, tone=-1., after=fruit),
    "persimmon_2": lambda n: broad(n, 21, PINE, .40, 6.0, 1.4, (0, 3.8, 0), (2.7, 2.4, 2.5), 1500, ["persimmon_a"], .120, step=.28, lean=(-.14, .10), wander=.06, jitter=.28, kink=.3, tone=-1., after=fruit),
    "juniper_1": lambda n: juniper(n, 9, 10.5, 1.9),
    "juniper_2": lambda n: juniper(n, 20, 7.6, 1.55),
    "bamboo_1": lambda n: bamboo(n, 3, 26, 6.2, .75),
    "bamboo_2": lambda n: bamboo(n, 13, 16, 5.0, .5),
    "bamboo_3": lambda n: bamboo(n, 24, 40, 6.8, 1.2),
    "plum_1": lambda n: broad(n, 10, CHERRY, .5, 4.4, .9, (0, 2.75, 0), (2.1, 1.75, 1.9), 1300, ["plum_a"], .10, step=.23, lean=(.35, .1), wander=.12, jitter=.32, kink=.4, reach=1.8, kill=.32, lift=.45, spread=40, tone=-.5, flute=.07),
    "plum_2": lambda n: broad(n, 31, CHERRY, .5, 3.7, .7, (0, 2.3, 0), (1.8, 1.45, 2.0), 1100, ["plum_a"], .085, step=.22, lean=(-.4, .25), wander=.14, jitter=.34, kink=.4, reach=1.8, kill=.32, lift=.45, spread=40, tone=-.5, flute=.07),
}

if __name__ == "__main__":
    want = sys.argv[1:]
    for name, grow in GROW.items():
        if not want or any(name.startswith(w) for w in want): grow(name)
