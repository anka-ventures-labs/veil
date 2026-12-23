"""Hair in fine strands: beards, lashes, brows and the loose hairs of a hairline,
as narrow cards that wear a picture of tapering strands.
  python3 people/make/hair.py ART        draws the picture of strands
heads.py grows the hair of each face with it, gear.py the loose hairs of each
way of dressing the head.

Hairs of the scalp measure 0.07 to 0.08 mm across and hairs of the beard 0.12 to
0.14 mm, 1.6 to 2 times as much; Chinese hairs of both kinds tend to be the
coarser and rounder (Tolgyesi et al. 1983, J. Soc. Cosmet. Chem. 34, 361; East
Asian scalp hair is the thickest of 24 groups in Loussouarn et al. 2016, Eur. J.
Dermatology 26, 144). A point of the picture is about 0.12 mm of a card."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.spatial import cKDTree

SIZE, ROW = 1024, 64
LOCK, BEARD, WISP, SHORT = range(4)      # four rows of the picture for each


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


# ---- the picture -----------------------------------------------------------
# U runs from root to tip, V across the card.
KINDS = {LOCK: dict(n=64, wide=(0.8, 1.5), long=(0.70, 1.0), gather=0.10, wave=3.0, taper=0.40, root=0.28),
         BEARD: dict(n=18, wide=(0.8, 1.35), long=(0.55, 1.0), gather=0.16, wave=6.5, taper=0.55, root=0.16),
         WISP: dict(n=7, wide=(0.7, 1.1), long=(0.45, 1.0), gather=0.10, wave=9.0, taper=0.60, root=0.10),
         SHORT: dict(n=10, wide=(0.9, 1.5), long=(0.45, 1.0), gather=0.10, wave=4.0, taper=0.85, root=0.30)}


def strands(rng, n, wide, long, gather, wave, taper, root):
    u = (np.arange(SIZE) + 0.5) / SIZE
    y = np.arange(ROW)[:, None] + 0.5
    cover, tint, deep = np.zeros((ROW, SIZE)), np.full((ROW, SIZE), 0.5), np.full((ROW, SIZE), 0.5)
    mid = ROW / 2 + rng.normal(0, 2.0)
    for i in range(n):
        a0 = rng.uniform(0, root)
        a1 = a0 + (1 - a0) * rng.uniform(*long)
        at = mid + (np.clip(rng.normal(0, 0.30), -0.80, 0.80) if n > 12 else rng.uniform(-0.75, 0.75)) * ROW * 0.55
        bend = gaussian_filter1d(rng.normal(size=SIZE + 400), rng.uniform(90, 170))[200:-200]
        bend = (bend - bend[0]) / (np.abs(bend).max() + 1e-9) * wave * rng.uniform(0.3, 1.0)
        line = at + (mid - at) * gather * u ** 1.5 + bend * u
        t = np.clip((u - a0) / (a1 - a0), 0, 1)
        w = rng.uniform(*wide) * np.clip((1 - t) / taper, 0, 1) ** 0.7 * np.clip(t * 25, 0, 1)
        a = np.clip(0.5 + w / 2 - np.abs(y - line), 0, 1) * np.minimum(w, 1)
        a = np.where((u > a0) & (u < a1) & (np.abs(y - ROW / 2) < ROW / 2 - 2), a, 0)
        z = i / max(n - 1, 1)
        shade = np.clip(rng.normal(0.5, 0.20), 0.02, 0.98)
        tint, deep = tint * (1 - a) + shade * a, deep * (1 - a) + (0.35 + 0.65 * z) * a
        cover = 1 - (1 - cover) * (1 - a)
    # Colour runs out past the strands, so that small copies keep it.
    fill = gaussian_filter(cover, (3, 6)) + 1e-4
    tint = np.where(cover > 0.02, tint, gaussian_filter(tint * cover, (3, 6)) / fill * 1.0)
    deep = np.where(cover > 0.02, deep, gaussian_filter(deep * cover, (3, 6)) / fill * 1.0)
    return np.stack([tint, deep, 0 * cover, cover], -1)


def picture(art):
    rows = [strands(np.random.default_rng(100 * k + j), **KINDS[k]) for k in range(4) for j in range(4)]
    (art / "hair").mkdir(parents=True, exist_ok=True)
    out = np.clip(np.concatenate(rows) * 255, 0, 255).round().astype(np.uint8)
    Image.fromarray(out, "RGBA").save(art / "hair" / "strands.webp", quality=92, method=6, exact=True, alpha_quality=95)


# ---- cards -----------------------------------------------------------------
class Cards:
    """Collects narrow strips, each along one path."""

    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.list = []

    def add(self, path, across, normal, wide, kind, root, sky=1.0, thin=1.0, grey=1.0, key=0.0, sway=0.0):
        """path (n, 3); across and normal (n, 3); wide a number or (n,).
        root: joints and weights of the skin it grows from."""
        n = len(path)
        t = np.linspace(0, 1, n)
        along = unit(np.gradient(path, axis=0))
        across = unit(across - along * (across * along).sum(1, keepdims=True))
        normal = unit(normal - along * (normal * along).sum(1, keepdims=True))
        w = np.broadcast_to(np.asarray(wide, float), (n,))[:, None] / 2
        at = np.stack([path - across * w, path + across * w], 1).reshape(-1, 3)
        row = (kind * 4 + self.rng.integers(4)) * ROW
        lo, hi = (row + 1.5) / SIZE, (row + ROW - 1.5) / SIZE
        if self.rng.random() < 0.5:
            lo, hi = hi, lo
        uv = np.stack([np.repeat(t, 2) * 0.998 + 0.001, np.tile([lo, hi], n)], 1)
        a = np.arange(n - 1) * 2
        index = np.concatenate([np.stack([a, a + 1, a + 3], 1), np.stack([a, a + 3, a + 2], 1)], 1).reshape(-1, 3)
        chance = self.rng.random()
        self.list.append((key, dict(at=at, normal=np.repeat(normal, 2, 0), uv=uv, uv2=np.tile([chance, thin], (n * 2, 1)), index=index,
                                    joint=np.tile(root[0], (n * 2, 1)), weight=np.tile(root[1], (n * 2, 1)),
                                    color=np.stack([np.repeat(np.broadcast_to(sky, (n,)), 2), np.repeat(t, 2), np.repeat(t * sway, 2), np.full(n * 2, grey)], 1))))

    def done(self):
        """Inner strips first: the engine blends them in this order."""
        order = sorted(range(len(self.list)), key=lambda i: self.list[i][0])
        out, before = {k: [] for k in self.list[0][1]}, 0
        for i in order:
            p = self.list[i][1]
            for k, v in p.items():
                out[k].append(v + before if k == "index" else v)
            before += len(p["at"])
        return {k: np.concatenate(v) for k, v in out.items()}


class Face:
    """The skin of one head, to grow hair from by place on the sheet."""

    def __init__(self, at, uv, kind, index, joint, weight, normal, sky):
        self.at, self.uv, self.normal, self.joint, self.weight, self.sky = at, uv, normal, joint, weight, sky
        self.skin = index[(kind[index] == 0).all(1)]
        t = at[self.skin]
        self.area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2
        used = np.unique(self.skin)
        self.used, self.tree = used, cKDTree(at[used])
        self.eye = at[kind == 2].mean(0)

    def sow(self, rng, share, count):
        """Spots spread by area times share(u, v): place, normal, joints,
        weights, uv, sky. No two lie much closer than their even spacing."""
        many = 40000
        f = rng.choice(len(self.area), many, p=self.area / self.area.sum())
        b = rng.dirichlet([1, 1, 1], many)
        uv = np.einsum("nk,nkd->nd", b, self.uv[self.skin[f]])
        p = share(uv[:, 0], uv[:, 1])
        keep = rng.random(many) < p / max(p.max(), 1e-9)
        f, b, uv = f[keep], b[keep], uv[keep]
        at = np.einsum("nk,nkd->nd", b, self.at[self.skin[f]])
        size = self.area.sum() * keep.mean()
        gap = 0.62 * np.sqrt(size / count)
        while True:
            pick = []
            cells = {}
            for i in range(len(at)):
                c = tuple((at[i] / gap).astype(int))
                near = [j for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1) for j in cells.get((c[0] + dx, c[1] + dy, c[2] + dz), ())]
                if all(((at[i] - at[j]) ** 2).sum() > gap * gap for j in near):
                    pick.append(i)
                    cells.setdefault(c, []).append(i)
                    if len(pick) >= count:
                        break
            if len(pick) >= count * 0.9 or gap < 2e-4:
                break
            gap *= 0.9
        pick = np.array(pick)
        f, b, uv, at = f[pick], b[pick], uv[pick], at[pick]
        n = unit(np.einsum("nk,nkd->nd", b, self.normal[self.skin[f]]))
        big = self.skin[f][np.arange(len(f)), b.argmax(1)]
        return [dict(at=at[i], normal=n[i], root=(self.joint[big[i]], self.weight[big[i]]), uv=uv[i], sky=float(self.sky[big[i]])) for i in range(len(f))]

    def lift(self, p, least):
        """Out of the skin again, if a path went into it."""
        _, i = self.tree.query(p)
        i = self.used[i]
        d = ((p - self.at[i]) * self.normal[i]).sum(-1)
        return p + self.normal[i] * np.maximum(least - d, 0)[..., None], self.normal[i]

    def path(self, spot, way, long_, steps, rise, fall, rng, wander=0.10, least=0.0006, close=0.0):
        """A hair from a spot: starts along `way`, standing off the skin by
        `rise`, and is drawn down by its weight, more the longer it is."""
        n = spot["normal"]
        way = unit(way - n * (way @ n))
        d = unit(way + n * rise)
        p, out, norm = spot["at"] - n * 0.0004, [], []
        step = long_ / (steps - 1)
        drift = rng.normal(0, wander, 3)
        for k in range(steps):
            out.append(p)
            q = p + d * step
            q, at_n = self.lift(q, least + 0.002 * (k + 1) / steps * rise)
            norm.append(at_n)
            real = unit(q - p)
            t = (k + 1) / steps
            d = unit(real + np.array([0, -1.0, 0]) * fall * step / 0.01 + drift * 0.5 * t - at_n * close * t)
            p = q
        return np.array(out), np.array(norm)


def card(cards, face, spot, way, long_, wide, kind, rng, steps=4, rise=0.5, fall=0.12, roll=0.5, soft=0.6, thin=1.0, key=None, taper=1.0, wander=0.10, close=0.0, sway=0.0, sky=None, grey=1.0):
    path, n = face.path(spot, way, long_, steps, rise, fall, rng, wander, close=close)
    along = unit(np.gradient(path, axis=0))
    flat = unit(np.cross(along, n))
    a = rng.normal(0, roll)
    across = flat * np.cos(a) + n * np.sin(a)
    own = np.cross(across, along)
    own *= np.sign((own * n).sum(1, keepdims=True) + 1e-9)
    t = np.linspace(0, 1, steps)
    s = spot["sky"] if sky is None else sky
    cards.add(path, across, own * (1 - soft) + n * soft, wide * (1 + (taper - 1) * t), kind, spot["root"], sky=np.clip(s * (0.55 + 0.45 * t), 0, 1), thin=thin,
              key=key if key is not None else path[len(path) // 2] @ [0, 0.4, 1.0], sway=sway, grey=grey)


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# Where hair grows, on the sheet all heads share.
def lip(u, v):
    x = np.abs(u - 0.5)
    return step(x, 0.074, 0.050) * step(v, 0.512, 0.526) * step(v - x * 0.62, 0.560, 0.548) * (0.35 + 0.65 * step(x, 0.002, 0.010))


def chin(u, v):
    x = np.abs(u - 0.5)
    tuft = step(x, 0.016, 0.008) * step(v, 0.602, 0.608) * step(v, 0.640, 0.630) * 0.45       # under the lip
    return np.maximum(tuft, step(x, 0.062, 0.030) * step(v, 0.628, 0.646) * step(v, 0.715, 0.690))


def jaw(u, v):
    x = np.abs(u - 0.5)
    side = step(x, 0.25, 0.20) * step(v + x * 0.55, 0.660, 0.700) * step(v, 0.735, 0.705)
    return np.maximum(chin(u, v), 0.75 * side)


def moustache(cards, face, rng, long_=0.012, droop=0.016, count=130):
    for s in face.sow(rng, lip, count):
        x = s["uv"][0] - 0.5
        side = np.sign(x) if abs(x) > 1e-4 else rng.choice([-1, 1])
        out = min(abs(x) / 0.055, 1.0)
        way = np.array([side * (0.22 + 0.62 * out) + rng.normal(0, 0.16), -1.0, 0.15])
        length = (long_ * (0.55 + 0.45 * out) + droop * step(np.array(out), 0.55, 1.0)) * rng.uniform(0.75, 1.15)
        # Above the mouth it is trimmed; past the corners it hangs.
        card(cards, face, s, way, float(length), 0.0046, BEARD if rng.random() < 0.7 else SHORT, rng, steps=4 if out > 0.55 else 3, rise=0.36, fall=0.14 + 0.16 * out, roll=0.45, taper=0.9, thin=rng.uniform(0.65, 1.0) * (1 - 0.35 * out), key=s["at"][1], close=0.45)


def beard(cards, face, rng, style):
    where = {"short": chin, "mid": chin, "long": chin, "full": jaw}[style]
    long_, count, wide, steps, fall = {"short": (0.021, 170, 0.0052, 3, 0.18), "mid": (0.064, 150, 0.0076, 5, 0.32), "long": (0.150, 130, 0.0100, 6, 0.38), "full": (0.046, 300, 0.0070, 4, 0.28)}[style]
    for s in face.sow(rng, where, count):
        x, v = s["uv"][0] - 0.5, s["uv"][1]
        tuft = v < 0.640
        out = min(abs(x) / 0.055, 1.0)
        far = step(np.array(abs(x)), 0.05, 0.20)
        way = np.array([np.sign(x) * 0.10 - x * 1.2, -1.0, 0.45 * (1 - far)])
        length = long_ * rng.uniform(0.45, 1.12) * (1 - 0.45 * out ** 1.5 * (style != "full"))
        if style == "full":
            length *= 1 - 0.62 * far
        if tuft:
            length = min(length, 0.018)
        under = step(np.array(s["normal"][1]), -0.35, -0.9)     # under the jaw: shorter, behind
        card(cards, face, s, way, float(length * (1 - 0.25 * under)), wide * (0.7 if tuft else 1.0), WISP if rng.random() < 0.22 else BEARD, rng, steps=3 if tuft else steps,
             rise=0.75 if not tuft else 0.4, fall=fall, roll=0.7, soft=0.45, thin=rng.uniform(0.75, 1.1) * (1 - 0.40 * float(far)) * (0.55 if tuft else 1.0), taper=0.62 if long_ > 0.05 else 0.85, wander=0.16, close=0.12 if style in ("short", "full") else 0.05, sway=0.5 if long_ > 0.1 else 0.0,
             key=s["at"] @ [0, 0.8, 1.0])


def lashes(cards, face, rng, lid_top, lid_low, long_):
    """lid_top, lid_low: for each eye the points of the lid's rim, inner to
    outer corner: (points, normals, joints, weights)."""
    for (at, n, joint, weight), top in [(e, True) for e in lid_top] + [(e, False) for e in lid_low]:
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(at, axis=0), axis=1))])
        many = 22 if top else 11
        for q in np.linspace(0.10 if top else 0.25, 0.98, many):
            i = int(np.argmin(np.abs(run / run[-1] - q)))
            side = np.sign(at[i][0])
            p = np.array([np.interp(q * run[-1], run, at[:, c]) for c in range(3)])
            # Lashes here are fewer and thicker than European ones, and lift
            # and curl less (Na et al. 2006, British J. Dermatology 155, 1170).
            size = long_ * (0.62 + 0.38 * np.sin(np.pi * min(q * 0.80 + 0.12, 1))) * (1.0 if top else 0.55) * rng.uniform(0.85, 1.1)
            fan = side * (q - 0.40) * 1.1
            t = np.linspace(0, 1, 3)[:, None]
            if top:
                path = p + size * (np.array([fan * 0.8, -0.16, 0.95]) * t + np.array([0, 0.34, 0.0]) * t ** 2)
                n_ = np.array([0, 0.9, 0.45])
            else:
                path = p + size * (np.array([fan * 0.8, -0.55, 0.75]) * t + np.array([0, 0.06, 0.0]) * t ** 2)
                n_ = np.array([0, 0.6, 0.8])
            cards.add(path, np.tile([1.0, 0, -side * 0.35], (3, 1)), np.tile(n_, (3, 1)), 0.0040, SHORT, (joint[i], weight[i]), sky=0.55, thin=1.0 if top else 0.45, grey=0.0, key=5.0)


def brows(cards, face, rng, dark, count=44):
    """Short hairs over the painted brows, wherever the picture is dark."""
    for s in face.sow(rng, dark, count):
        side = np.sign(s["uv"][0] - 0.5)
        out = np.clip((abs(s["uv"][0] - 0.5) - 0.03) / 0.08, 0, 1)
        way = np.array([side * (0.35 + 0.9 * out), 1.0 - 1.45 * out, 0.0])
        card(cards, face, s, way, 0.0085 * rng.uniform(0.8, 1.15), 0.0040, SHORT, rng, steps=3, rise=0.22, fall=0.0, roll=0.15, soft=0.8, thin=0.75, wander=0.05, key=4.0)


def hairline(cards, face, rng, share, goal, count=130, long_=0.020):
    """Loose short hairs where the hair begins, combed toward the knot."""
    for s in face.sow(rng, share, count):
        if s["at"][1] < face.eye[1] - 0.035:
            continue
        way = goal - s["at"]
        stray = rng.normal(0, 0.28, 3)
        card(cards, face, s, unit(way) + stray, long_ * rng.uniform(0.5, 1.3), 0.0050, SHORT if rng.random() < 0.7 else WISP, rng, steps=4, rise=0.10, fall=0.0, roll=0.2, soft=0.8, thin=rng.uniform(0.45, 0.85), wander=0.10, close=0.3, key=s["at"] @ [0, 1.0, 0], sky=0.9)


if __name__ == "__main__":
    picture(Path(sys.argv[1]))
