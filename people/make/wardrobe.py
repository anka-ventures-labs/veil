"""Cuts, hangs and trims the clothes of the city.
  python3 people/make/wardrobe.py WORK [garment ...]

Everything here is in the neutral stand `standing()`, in metres. Cuts follow
flat-cut robes: body and sleeve in one piece, a straight shoulder line, side
seams that flare from the armpit, a collar band sewn round the neckline and
closed on the wearer's right."""
import sys
import zlib
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates
from scipy.spatial import cKDTree

from cloth import Body, Sheets, dense, hang, inside
from out import normals, open_sky, write
from rig import Rig, between, standing, turn, unit

# Materials, as slices of the cloth sheet made by weave.py.
HEMP, COTTON, SILK, DAMASK, QUILT, RIVET, LAMELLA, LEATHER, FELT, STRAW, GAUZE, FUR, WOOD, IRON, NYLON, GOLD, HAIR, SKIN, PLEAT, BADGE = range(20)
# Dye slots, filled for each person by person.gd.
MAIN, UNDER, TRIM, SASH, LEGS, SHOE, METAL, EXTRA = range(8)


def step(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


STAND_BONES = []


class Figure:
    """One sex: the rig, its body, the neutral stand, and the extra bones
    that carry skirts, wide sleeves and cloaks."""

    def __init__(self, work, sex):
        self.sex = sex
        self.rig = Rig(Path(work) / "raw" / ("Sports_Male_01" if sex == "m" else "Sports_Female_01"))
        rig = self.rig
        self.body = Body(rig, [rig.part("body"), rig.part("head")], 1)
        local, root = standing(rig, 0.0)
        rot, pos = rig.world(local, root)
        self.pos = {n: pos[i].copy() for n, i in rig.at.items()}
        self.rot = {n: rot[i].copy() for n, i in rig.at.items()}
        self.at, self.normal = self.body.posed(local, root)
        self.tree = cKDTree(self.at)
        self.extra = []
        eye = np.eye(3)
        for s in "LR":
            for f in "FB":
                self.bone(f"Skirt {s}{f}", "Pelvis", self.pos[s + " Thigh"], eye)
                self.bone(f"Hem {s}{f}", f"Skirt {s}{f}", self.pos[s + " Calf"], eye)
        for s in "LR":
            self.bone(f"Sleeve {s}", s + " Forearm", self.pos[s + " Hand"], eye)
        for s in "LR":
            self.bone(f"Cuff {s}", s + " Forearm", self.pos[s + " Hand"], eye)
        neck = self.pos["Neck"]
        self.bone("Cloak 1", "Spine2", np.array([0, neck[1] - 0.04, neck[2] - 0.07]), eye)
        self.bone("Cloak 2", "Cloak 1", np.array([0, neck[1] - 0.62, neck[2] - 0.12]), eye)
        self.names = rig.names + [e[0] for e in self.extra]
        STAND_BONES[:] = self.names
        self.index = {n: i for i, n in enumerate(self.names)}
        self.shoulder = self.pos["L UpperArm"]
        self.top = {"m": 1.53, "f": 1.472}[sex]
        self.waist = {"m": 1.06, "f": 1.075}[sex]

    def bone(self, name, parent, at, rot):
        self.extra.append((name, parent, np.array(at, float), rot))
        self.pos[name] = np.array(at, float)
        self.rot[name] = rot

    def facts(self):
        """Bones for person.gd: names, parents, local rest in the neutral
        stand, and the inverse global of that stand for binding."""
        rig = self.rig
        parents = list(rig.parents) + [self.index[p] for _, p, _, _ in self.extra]
        world = np.stack([np.eye(4)] * len(self.names))
        for i, n in enumerate(self.names):
            world[i, :3, :3], world[i, :3, 3] = self.rot[n], self.pos[n]
        local = np.stack([np.linalg.inv(world[p]) @ world[i] if p >= 0 else world[i] for i, p in enumerate(parents)])
        bind = np.concatenate([np.linalg.inv(rig.bind), np.linalg.inv(world[len(rig.names):])])
        return parents, local, np.linalg.inv(world), bind

    def out_of_body(self, at, gap):
        """Push loose points out of the skin."""
        d, k = self.tree.query(at)
        depth = ((at - self.at[k]) * self.normal[k]).sum(1)
        return at + np.maximum(gap - depth, 0)[:, None] * self.normal[k] * (d < 0.12)[:, None]

    # ---- weights ---------------------------------------------------------
    def dense(self, n):
        return np.zeros((n, len(self.names)))

    def trunk(self, at):
        """Share of each spine bone by height."""
        w = self.dense(len(at))
        chain = ["Pelvis", "Spine", "Spine1", "Spine2", "Neck"]
        y = [self.pos[b][1] for b in chain]
        marks = [y[0], y[1] + 0.02, y[2] + 0.04, y[3] + 0.06, y[4] + 0.07]
        h = np.clip(at[:, 1], marks[0], marks[-1])
        for i in range(4):
            t = step((h - marks[i]) / (marks[i + 1] - marks[i]), 0, 1)
            on = (h >= marks[i]) & (h <= marks[i + 1])
            w[on, self.index[chain[i]]] = (1 - t)[on]
            w[on, self.index[chain[i + 1]]] = t[on]
        return w

    def skirt(self, at, w, soft=1.0, hem=True, start=None):
        """Below the waist, hand the cloth to the four skirt bones."""
        hip, knee = self.pos["L Thigh"][1], self.pos["L Calf"][1]
        s = step(-at[:, 1], -(start or self.waist - 0.03), -(hip - 0.13)) * soft
        k = step(-at[:, 1], -(knee + 0.09), -(knee - 0.09)) if hem else np.zeros(len(at))
        left = step(at[:, 0], -0.10, 0.10)
        front = step(at[:, 2], -0.10, 0.09)
        w *= (1 - s)[:, None]
        for a, x in (("L", left), ("R", 1 - left)):
            for b, z in (("F", front), ("B", 1 - front)):
                w[:, self.index[f"Skirt {a}{b}"]] += s * (1 - k) * x * z
                w[:, self.index[f"Hem {a}{b}"]] += s * k * x * z
        return w

    def sleeve(self, at, w, share, hang_from=0.055, long_=False):
        """share: how much each point belongs to an arm. Cloth well below the
        arm hangs from the sleeve bone."""
        for s, x in (("L", 1), ("R", -1)):
            on = share * (at[:, 0] * x > 0)
            a, b, c = self.pos[s + " UpperArm"], self.pos[s + " Forearm"], self.pos[s + " Hand"]
            la, lb = np.linalg.norm(b - a), np.linalg.norm(c - b)
            ta, tb = ((at - a) @ (b - a)) / la, ((at - b) @ (c - b)) / lb
            past = step(tb, -0.07, 0.07)
            da = np.linalg.norm(at - (a + np.clip(ta, 0, la)[:, None] * (b - a) / la), axis=1)
            db = np.linalg.norm(at - (b + np.clip(tb, 0, None)[:, None] * (c - b) / lb), axis=1)
            loose = step(np.minimum(da, db), hang_from, hang_from + 0.10) * step(tb, -0.02, 0.12)
            # A robe's sleeve runs on past the hand and drops from the wrist.
            end = step(tb, lb * 0.86, lb * 1.14) if long_ else 0 * tb
            root = step(ta, 0.10, -0.03) * 0.5
            w *= (1 - on)[:, None]
            w[:, self.index[s + " Clavicle"]] += on * root
            w[:, self.index[s + " UpperArm"]] += on * (1 - root) * (1 - past)
            w[:, self.index[s + " Forearm"]] += on * (1 - root) * past * (1 - loose) * (1 - end)
            w[:, self.index["Sleeve " + s]] += on * (1 - root) * past * loose * (1 - end)
            w[:, self.index["Cuff " + s]] += on * (1 - root) * past * end
        return w

    def legs(self, at):
        """Trouser legs, from the thigh to the ankle."""
        w = self.dense(len(at))
        for s, x in (("L", 1), ("R", -1)):
            on = step(at[:, 0] * x, -0.012, 0.012)
            hip, knee, foot = (self.pos[s + b][1] for b in (" Thigh", " Calf", " Foot"))
            down = step(-at[:, 1], -(hip + 0.05), -(hip - 0.14))
            k = step(-at[:, 1], -(knee + 0.06), -(knee - 0.06))
            f = step(-at[:, 1], -(foot + 0.05), -(foot - 0.03))
            w[:, self.index["Pelvis"]] += on * (1 - down)
            w[:, self.index[s + " Thigh"]] += on * down * (1 - k)
            w[:, self.index[s + " Calf"]] += on * down * k * (1 - f)
            w[:, self.index[s + " Foot"]] += on * down * k * f
        return w

    def like_body(self, at, near=5):
        """Weights of the skin underneath."""
        d, k = self.tree.query(at, near)
        share = 1 / np.maximum(d, 0.004) ** 2
        share /= share.sum(1, keepdims=True)
        w = self.dense(len(at))
        for j in range(near):
            for q in range(self.body.bones.shape[1]):
                np.add.at(w, (np.arange(len(at)), self.body.bones[k[:, j], q]), share[:, j] * self.body.weights[k[:, j], q])
        return w

    def all_on(self, at, name):
        w = self.dense(len(at))
        w[:, self.index[name]] = 1
        return w


def four(w):
    top = np.argsort(-w, 1)[:, :4]
    v = np.take_along_axis(w, top, 1)
    return top, v / np.maximum(v.sum(1, keepdims=True), 1e-9)


def spread_weights(w, index, turns=6):
    """Even the weights out along the cloth."""
    n = len(w)
    e = np.unique(np.sort(np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]]), 1), axis=0)
    count = np.bincount(e.ravel(), minlength=n)[:, None]
    for _ in range(turns):
        s = np.zeros_like(w)
        np.add.at(s, e[:, 0], w[e[:, 1]])
        np.add.at(s, e[:, 1], w[e[:, 0]])
        w = 0.5 * w + 0.5 * s / np.maximum(count, 1)
    return w


class Piece:
    """A bit of an outfit: points, faces and what they are made of."""

    def __init__(self, at, index, uv, weights, slot, stuff, edge=None, sway=None, normal=None, double=False, code2=None):
        self.at, self.index, self.uv, self.w = np.asarray(at, float), np.asarray(index), np.asarray(uv, float), weights
        n = len(self.at)
        self.slot, self.stuff = np.full(n, slot), np.full(n, stuff)
        self.edge = np.full(n, 1.0) if edge is None else edge
        self.sway = np.zeros(n) if sway is None else sway
        self.normal = normals(self.at, self.index) if normal is None else normal
        self.badge = np.zeros(n) if code2 is None else code2
        self.neckline = None
        self.lies = None

    def moved(self, r=np.eye(3), t=(0, 0, 0)):
        self.at = self.at @ np.asarray(r).T + t
        self.normal = self.normal @ np.asarray(r).T
        return self


def join(pieces):
    out = Piece.__new__(Piece)
    base, index = 0, []
    for p in pieces:
        index.append(p.index + base)
        base += len(p.at)
    out.index = np.concatenate(index)
    for k in ("at", "uv", "w", "slot", "stuff", "edge", "sway", "normal", "badge"):
        setattr(out, k, np.concatenate([getattr(p, k) for p in pieces]))
    return out


# ---- flat cuts ------------------------------------------------------------
def patchy(x, y, seed=0):
    """Smooth noise, about -1 to 1, one lump a unit."""
    grid = np.random.default_rng(900 + seed).normal(size=(64, 64))
    return map_coordinates(grid, [np.mod(x, 64), np.mod(y, 64)], order=3, mode="grid-wrap") * 0.8


def crumple(sheets, at, deep, elbow=None, belt=None, knee=None, keep=()):
    """Folds too small for the hung cloth to find, pressed into it: across a
    sleeve at the elbow and wrist, across a trouser leg at knee and ankle,
    down from a belt, and slantwise from the armpits. Outward only."""
    x, y = np.abs(sheets.cut[:, 0]), sheets.cut[:, 1]
    e = sheets.cut[:, 0] + 3.0
    ridge = lambda q: (0.5 + 0.5 * np.sin(2 * np.pi * q)) ** 1.5
    h = np.zeros(len(at))
    if elbow:
        inner, mid, end = elbow
        on = step(x, inner, inner + 0.06)
        many = 0.35 + 0.9 * np.exp(-((x - mid) / 0.075) ** 2) + 0.7 * step(x, end - 0.17, end - 0.05)
        q = x / 0.047 + 0.9 * patchy(e * 11, y * 9, 1) + 1.6 * np.abs(y - y[x > inner].mean() if (x > inner).any() else 0) / 0.1
        h += on * many * ridge(q) * step(patchy(e * 13, y * 11, 2), -0.9, 0.7)
        slant = (x * 0.75 + y * 0.66) / 0.066 + 0.8 * patchy(e * 7, y * 7, 3)
        h += (1 - on) * 0.7 * ridge(slant) * step(x, 0.05, 0.18) * step(patchy(e * 6, y * 6, 4), -0.4, 0.9)
    if belt:
        q = (x + 0.10 * (y - belt) * patchy(e * 5, y * 3, 5)) / 0.044 + 0.7 * patchy(e * 8, y * 4, 6)
        near = np.exp(-np.abs(y - belt - 0.03) / 0.10) * step(np.abs(y - belt), 0.02, 0.05)
        h += near * 1.1 * ridge(q) * (1 if elbow is None else step(elbow[0] + 0.02 - x, 0, 0.05))
    if knee:
        low, bend_ = knee
        many = 0.25 + 0.8 * np.exp(-((y - bend_) / 0.08) ** 2) + 1.1 * step(-y, -(low + 0.20), -(low + 0.02))
        q = y / 0.050 + 0.9 * patchy(e * 10, y * 10, 7) + x * 5
        h += many * ridge(q) * step(patchy(e * 12, y * 12, 8), -0.8, 0.8)
    for line, reach in keep:
        d, _ = cKDTree(line).query(sheets.cut)
        h *= step(d, reach, reach + 0.05)
    n = normals(at, sheets.index, weld=False)
    return at + n * (h * deep)[:, None]


class Cut:
    """A T-cut garment after hanging, that trims can be laid on."""

    def __init__(self, fig, sheets, at):
        self.fig, self.sheets, self.at = fig, sheets, at
        self.normal = normals(at, sheets.index, weld=False)
        self._find = {}

    def place(self, line, side, lift=0.0):
        """Points of the flat pattern on the hung cloth."""
        if side not in self._find:
            f = self.sheets.index
            m = (self.sheets.side[f] * side >= 0).all(1)
            f = f[m]
            self._find[side] = (f, cKDTree(self.sheets.cut[f].mean(1)))
        f, tree = self._find[side]
        line = np.asarray(line, float)
        _, near = tree.query(line, 14)
        out, nor = np.empty((len(line), 3)), np.empty((len(line), 3))
        for i, p in enumerate(line):
            best, pick = -1e9, None
            for t in near[i]:
                a, b, c = self.sheets.cut[f[t]]
                m = np.array([[b[0] - a[0], c[0] - a[0]], [b[1] - a[1], c[1] - a[1]]])
                uv = np.linalg.solve(m, p - a) if abs(np.linalg.det(m)) > 1e-10 else np.array([9, 9.0])
                w = np.array([1 - uv.sum(), uv[0], uv[1]])
                if w.min() > best:
                    best, pick = w.min(), (f[t], w)
                if best >= -1e-6:
                    break
            w = np.clip(pick[1], -0.6, 1.6)
            out[i] = w @ self.at[pick[0]]
            nor[i] = np.clip(w, 0, 1) @ self.normal[pick[0]]
        nor = unit(nor)
        return out + nor * lift, nor


def tcut(fig, name, step_=0.0165, span=0.86, arm=0.25, mid=0.25, cuff=0.17, chest=0.30, waist=0.30, hem_half=0.5, hem=0.2,
         neck=0.076, vee=0.125, round_=False, slit=None, belt=0.011, gap=0.008, bend=2e-3, frames=(34, 70, 130), belt_y=None, belt_h=0.022, open_front=False, sleeveless=False, crisp=0.0045):
    top = fig.top
    k = fig.shoulder[0] / 0.21
    chest, waist = chest * k, waist * k
    belt_y = belt_y or fig.waist
    if sleeveless:
        x = fig.shoulder[0] + 0.045
        right = [(neck, top), (x, top), (x + 0.012, top - arm), (chest, top - arm - 0.02), (waist, belt_y), (hem_half, hem)]
    else:
        inner = fig.shoulder[0] + 0.33 * k
        right = [(neck, top), (span, top), (span, top - cuff), (inner, top - mid), (chest, top - arm), (waist, belt_y), (hem_half, hem)]
    outline = [(-a, b) for a, b in right] + right[::-1]
    lip = lambda a, b: np.array([a, b])
    if round_:
        a = np.linspace(0, np.pi, 15)
        front = [lip(neck * np.cos(t), top - 0.085 * np.sin(t)) for t in a]
        line = front
        front = [lip(neck, top + 0.01)] + front + [lip(-neck, top + 0.01)]
    else:
        line = [lip(neck, top), lip(0, top - vee), lip(-neck, top)]
        front = [lip(neck, top + 0.01), lip(neck, top), lip(0, top - vee), lip(-neck, top), lip(-neck, top + 0.01)]
    nape = [lip(neck, top), lip(neck * 0.7, top - 0.024), lip(-neck * 0.7, top - 0.024), lip(-neck, top)]
    back = [lip(neck, top + 0.01)] + nape + [lip(-neck, top + 0.01)]

    def sewn(p):
        x, y = np.abs(p[:, 0]), p[:, 1]
        ok = ~((x > span - 1e-6) & (y < top - 1e-6)) if not sleeveless else ~((y < top - 1e-6) & (y > top - arm + 1e-6) & (x > fig.shoulder[0]))
        ok &= ~(y < hem + 1e-6)
        ok &= ~((y > top - 1e-6) & (x < neck - 1e-6))
        if slit:
            ok &= ~(y < slit)
        return ok

    lines = [dense(line, step_ * 0.8), dense(nape, step_ * 0.8)]
    if open_front:
        lines.append([(0, top - vee), (0, hem)])
    s = Sheets(outline, sewn, front, back, step_, lines)
    x, y = s.cut.T
    a = step(np.abs(x), fig.shoulder[0] * 0.85, fig.shoulder[0] * 1.45) if not sleeveless else 0 * x
    deep = 0.155 * (1 - a) + 0.075 * a

    def start(cut, side):
        z = side * deep * np.tanh(s.from_seam * (0.75 * (1 - a) + 0.9 * a) / deep)
        # The arms sit a little behind the middle of the chest.
        back_ = fig.pos["L UpperArm"][2]
        return np.stack([x, y, z + back_ * (0.4 + 0.6 * a)], 1)

    ring = np.concatenate([dense(line, 0.004), dense(nape, 0.004)])
    d, _ = cKDTree(ring).query(s.cut)
    flat_front = np.concatenate([dense(line, 0.004)]); flat_back = np.concatenate([dense(nape, 0.004)])
    df, _ = cKDTree(flat_front).query(s.cut); db, _ = cKDTree(flat_back).query(s.cut)
    pin = np.where(s.side > 0, df, np.where(s.side < 0, db, np.minimum(df, db))) < 0.002
    tie = None
    if belt:
        tie = (np.abs(y - belt_y) < belt_h) & (np.abs(x) < waist * 1.2)
    print(name, fig.sex, flush=True)
    at = hang(s, fig.body, start, gap, cinch=tie, pinned=pin, bend=bend, frames=frames, tie=belt or 0.0)
    crisp = crisp if not sleeveless else 0.0018
    rim = [(dense(line, 0.01), 0.05), (dense(nape, 0.01), 0.05), (np.stack([np.linspace(-0.3, 0.3, 40), np.full(40, hem)], 1), 0.0)]
    at = crumple(s, at, crisp, elbow=None if sleeveless else (fig.shoulder[0] * 1.15, fig.shoulder[0] + 0.27, span), belt=belt_y if belt else None, keep=rim)
    cut = Cut(fig, s, at)
    cut.info = dict(cuff=cuff, top=top, neck=neck, vee=vee, hem=hem, belt_y=belt_y, waist=waist, chest=chest, span=span, line=line, nape=nape, sleeveless=sleeveless, hem_half=hem_half, slit=slit, round=round_)
    cut.trunk = at[np.abs(x) < max(chest, waist) * 1.02]
    return cut


def shell(cut, slot, stuff, hem=True, skirt=True, hidden=None, uvscale=1.0, sleeve=True):
    """The cloth itself, with weights, hem distance and sway."""
    fig, s, i = cut.fig, cut.sheets, cut.info
    at = cut.at
    x, y = np.abs(s.cut[:, 0]), s.cut[:, 1]
    w = fig.trunk(at)
    if skirt:
        w = fig.skirt(at, w)
    if sleeve and not i["sleeveless"]:
        sh = fig.shoulder[0]
        low = np.clip((i["top"] - y) / 0.28, 0, 1)
        share = step(x, sh * (0.62 + 0.45 * low), sh * (1.25 + 0.45 * low))
        # The sides of a wide skirt are as far out as a sleeve, but lower.
        share *= np.maximum(step(y, i["belt_y"] - 0.06, i["belt_y"] + 0.02), step(x, i["hem_half"] + 0.02, i["hem_half"] + 0.06))
        w = fig.sleeve(at, w, share, long_=i["cuff"] > 0.28)
    elif i["sleeveless"]:
        near = 0.3 * step(at[:, 1], fig.waist - 0.12, fig.waist + 0.06)[:, None]
        w = (1 - near) * w + near * fig.like_body(at)
    w = spread_weights(w, s.index, 5)
    # Distance to a cut edge: hem and cuffs.
    edge = y - i["hem"]
    if not i["sleeveless"]:
        edge = np.minimum(edge, np.where(x > i["span"] * 0.7, i["span"] - x, 9))
    if i["slit"]:
        edge = np.minimum(edge, np.where(y < i["slit"], s.from_seam if False else np.abs(x - np.interp(y, [i["hem"], i["belt_y"]], [i["hem_half"], i["waist"]])), 9))
    if i["sleeveless"]:
        # The armholes and the neck are edges too.
        e = np.sort(np.concatenate([s.index[:, [0, 1]], s.index[:, [1, 2]], s.index[:, [2, 0]]]), 1)
        e, many = np.unique(e, axis=0, return_counts=True)
        edge = np.minimum(edge, cKDTree(at[e[many == 1]].mean(1)).query(at)[0])
    sway = np.clip((i["belt_y"] - at[:, 1]) / 0.9, 0, 1) if skirt else np.zeros(len(at))
    if not i["sleeveless"]:
        sway = np.maximum(sway, step(x, 0.55, 0.9) * 0.5)
    index = s.index
    if hidden is not None:
        keep = ~hidden(at[index].mean(1))
        index = index[keep]
    uv = np.stack([s.cut[:, 0], s.cut[:, 1]], 1) * uvscale
    return Piece(at, index, uv, w, slot, stuff, edge=np.clip(edge, 0, 1), sway=sway, normal=cut.normal)


def rimmed(piece):
    """With every open border counted as an edge, a neckline as much as a hem."""
    e = np.sort(np.concatenate([piece.index[:, [0, 1]], piece.index[:, [1, 2]], piece.index[:, [2, 0]]]), 1)
    e, many = np.unique(e, axis=0, return_counts=True)
    piece.edge = np.minimum(piece.edge, cKDTree(piece.at[e[many == 1]].mean(1)).query(piece.at)[0])
    return piece


def ribbon(rows, slot, stuff, weights, along=None, sway=None, closed=False, edge=True):
    """A strip from a grid of points (R, C, 3). C runs across it."""
    rows = np.asarray(rows, float)
    r, c = rows.shape[:2]
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(rows[:, c // 2], axis=0), axis=1))])
    cross = np.concatenate([np.zeros((r, 1)), np.cumsum(np.linalg.norm(np.diff(rows, axis=1), axis=2), 1)], 1)
    a = np.arange(r * c).reshape(r, c)
    q = np.stack([a[:-1, :-1], a[1:, :-1], a[1:, 1:], a[:-1, 1:]], -1).reshape(-1, 4)
    index = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    at = rows.reshape(-1, 3)
    uv = np.stack([cross.ravel(), np.repeat(run, c)], 1)
    e = np.minimum(cross, cross[:, -1:] - cross).ravel()
    return Piece(at, index, uv, weights(at), slot, stuff, edge=e if edge else None, sway=sway)


def facing(piece, centre):
    """Turn a piece so that it faces away from a point or a vertical axis."""
    n = np.cross(piece.at[piece.index[:, 1]] - piece.at[piece.index[:, 0]], piece.at[piece.index[:, 2]] - piece.at[piece.index[:, 0]])
    m = piece.at[piece.index].mean(1) - centre
    m[:, 1] *= 0.2
    if (n * m).sum() < 0:
        piece.index = piece.index[:, ::-1]
    piece.normal = normals(piece.at, piece.index)
    return piece


def collar(cut, slot=TRIM, stuff=SILK, wide=0.058, inner=UNDER, close=0.20, drop=None, inner_stuff=COTTON):
    """The crossed band: from the wearer's right side up over the left
    shoulder, round the nape and down under itself."""
    i, fig = cut.info, cut.fig
    top, neck, vee = i["top"], i["neck"], i["vee"]
    drop = drop or (top - i["belt_y"]) * 0.86
    slope = neck / vee
    # Outer end, on the front, running to the wearer's right (-x).
    a = dense([(-slope * (drop - vee), top - drop), (neck, top)], 0.012)
    b = dense(i["nape"], 0.010)
    c = dense([(-neck, top), (slope * (vee * 1.45 - vee), top - vee * 1.45)], 0.012)
    pieces = []
    around = []
    lay = np.linspace(0, 1, 7)
    puff = np.array([0.001, 0.0045, 0.0055, 0.0058, 0.0055, 0.0045, 0.001])
    path = [(p, 1, 0.0045) for p in a] + [(p, -1, 0.003) for p in b[1:-1]] + [(p, 1, 0.0) for p in c]
    pts = np.array([p for p, _, _ in path]); side = np.array([q for _, q, _ in path]); lift = np.array([l for _, _, l in path])
    # Which way the cloth lies from the neckline, in the pattern.
    way = np.zeros_like(pts)
    la, lb = len(a), len(b) - 2
    d = unit(np.array([neck, top]) - np.array([-slope * (drop - vee), top - drop]))
    way[:la] = [d[1], -d[0]] if d[1] > 0 else [-d[1], d[0]]
    way[la:la + lb] = [0, -1.0]
    e = unit(np.array([slope * 0.45 * vee, top - 1.45 * vee]) - np.array([-neck, top]))
    way[la + lb:] = [e[1], -e[0]] if e[1] < 0 else [-e[1], e[0]]
    way[:la, 0] = np.abs(way[:la, 0]); way[:la, 1] = -np.abs(way[:la, 1])
    way[la + lb:, 0] = -np.abs(way[la + lb:, 0]); way[la + lb:, 1] = -np.abs(way[la + lb:, 1])
    # Turn the corner at the shoulder smoothly, on the seam itself.
    grid, nor = np.zeros((len(pts), 7, 3)), np.zeros((len(pts), 7, 3))
    for j, t in enumerate(lay):
        q = pts + way * (t * wide)
        for sd in (1, -1):
            m = side == sd
            grid[m, j], nor[m, j] = cut.place(q[m], sd)
    for m in (la - 1, la, la + lb - 1, la + lb):  # corners
        if 0 < m < len(pts) - 1:
            grid[m] = (grid[m - 1] + grid[m + 1]) / 2
            nor[m] = unit(nor[m - 1] + nor[m + 1])
    for _ in range(3):
        grid[1:-1] = grid[1:-1] * 0.5 + (grid[:-2] + grid[2:]) * 0.25
    nor = unit(nor)
    grid = grid + nor * (puff[None, :, None] + lift[:, None, None] + 0.0015)
    low = grid
    for _ in range(3):
        low = fig.out_of_body(low.reshape(-1, 3), 0.012).reshape(grid.shape)
        high = pts[:, 1] > top - vee * 0.5
        low = np.where(high[:, None, None], gaussian_filter1d(low, 1.6, axis=0, mode="nearest"), low)
    # Round the nape hung cloth bunches up, and a band sewn on it would follow
    # every fold. It is laid along the neck and the shoulders instead.
    def lay_on(row, gap):
        for _ in range(3):
            d, k = fig.tree.query(row)
            n = unit(gaussian_filter1d(fig.normal[k], 2.0, axis=0, mode="nearest"))
            row = row + n * (gap - ((row - fig.at[k]) * n).sum(1))[:, None]
        return row, n
    back = np.zeros(len(pts)); back[la - 3:la + lb + 3] = 1
    back = gaussian_filter1d(back, 2.0)[:, None]
    axis = np.array([0, 0, fig.pos["Neck"][2] + 0.01])
    row = low[:, 0]
    laid = []
    for j in range(7):
        row, n = lay_on(row, 0.0125 + puff[j])
        row = gaussian_filter1d(row, 1.2, axis=0, mode="nearest")
        laid.append(row)
        away = unit((row - axis) * [1, 0, 1]) - [0, 1.2, 0]
        row = row + unit(away - n * (away * n).sum(1, keepdims=True)) * wide / 6
    low = low * (1 - back[:, :, None]) + np.stack(laid, 1) * back[:, :, None]
    # The free edge stands on the neckline: roll it under.
    lip = low[:, :1] - nor[:, :1] * 0.006
    # The other edge is sewn down: it ends inside the cloth of the robe, also
    # at the nape, where the neck holds the band away from it.
    foot = np.zeros((len(pts), 1, 3))
    for sd in (1, -1):
        m = side == sd
        q, n = cut.place((pts + way * (wide + 0.006))[m], sd)
        foot[m, 0] = q - n * 0.005
    foot = foot * (1 - back[:, :, None]) + lay_on(row, -0.004)[0][:, None] * back[:, :, None]
    foot = gaussian_filter1d(foot, 1.6, axis=0, mode="nearest")
    low = np.concatenate([lip, low, foot], 1)
    trunk = lambda p: 0.75 * fig.trunk(p) + 0.25 * fig.like_body(p)
    band = facing(ribbon(low, slot, stuff, trunk), np.array([0, top - 0.1, -0.02]))
    pieces.append(band)
    band.lies = (low[:, 1:-1], band.normal.reshape(low.shape)[:, 1:-1])
    high = pts[:, 1] > top - vee * 0.85
    band.neckline = (low[high, 1], unit(low[high, 4] - low[high, 1]))
    if inner is not None:
        # The white collar of the shirt, a finger's breadth inside.
        edge, n0 = low[:, 1], nor[:, 0]
        along = unit(np.gradient(edge, axis=0))
        centre = np.array([0, 0, fig.pos["Neck"][2] + 0.01])
        cross = np.cross(along, n0)
        to = centre - edge; to[:, 1] = 0
        cross *= np.sign((cross * (to + [0, 0.4, 0])).sum(1, keepdims=True))
        # Round the corner at the shoulder it must not break.
        cross = unit(gaussian_filter1d(cross, 3.0, axis=0, mode="nearest"))
        n0 = unit(gaussian_filter1d(n0, 2.0, axis=0, mode="nearest"))
        inn = []
        for t, h in ((-0.35, 0.0), (0.0, 0.003), (0.35, 0.004), (0.75, 0.004), (1.0, 0.001), (1.0, -0.004)):
            inn.append(edge + cross * (0.021 * t) + n0 * (h - 0.004))
        inn = np.stack(inn, 1)
        for _ in range(2):
            inn = fig.out_of_body(inn.reshape(-1, 3), 0.0095).reshape(inn.shape)
            inn = gaussian_filter1d(inn, 1.6, axis=0, mode="nearest")
        # Round the nape it stands along the neck.
        up = np.stack([lay_on(inn[:, j], g)[0] for j, g in enumerate((0.008, 0.0095, 0.0105, 0.0105, 0.0085, 0.004))], 1)
        inn = inn * (1 - back[:, :, None]) + up * back[:, :, None]
        keep = pts[:, 1] > top - vee * 1.0
        inn = inn[keep]
        for _ in range(2):
            inn[1:-1] = inn[1:-1] * 0.5 + (inn[:-2] + inn[2:]) * 0.25
        pieces.append(facing(ribbon(inn, inner, inner_stuff, trunk), np.array([0, top - 0.1, -0.02])))
    return pieces


def ring_collar(cut, slot=TRIM, stuff=SILK, wide=0.022, inner=UNDER):
    """The round neck of an official's robe, with the shirt inside it."""
    i, fig = cut.info, cut.fig
    line = dense(i["line"], 0.010)
    nape = dense(i["nape"][::-1], 0.010)
    pts = np.concatenate([line, nape[1:-1]])
    side = np.concatenate([np.ones(len(line)), -np.ones(len(nape) - 2)])
    p = np.zeros((len(pts), 3)); n = np.zeros((len(pts), 3))
    for sd in (1, -1):
        m = side == sd
        p[m], n[m] = cut.place(pts[m], sd)
    for _ in range(6):
        p = p * 0.5 + (np.roll(p, 1, 0) + np.roll(p, -1, 0)) * 0.25
        n = n * 0.5 + (np.roll(n, 1, 0) + np.roll(n, -1, 0)) * 0.25
    n = unit(n)
    p, n = np.concatenate([p, p[:1]]), np.concatenate([n, n[:1]])
    centre = np.array([0, 0, fig.pos["Neck"][2] + 0.005])
    along = unit(np.gradient(p, axis=0))
    out_ = np.cross(along, n)
    to = p - centre; to[:, 1] = -0.05
    out_ *= np.sign((out_ * to).sum(1, keepdims=True))
    rows = np.stack([p + out_ * (wide * t) + n * h for t, h in ((-0.15, -0.004), (-0.1, 0.004), (0.2, 0.0075), (0.6, 0.0075), (0.95, 0.005), (1.0, 0.0))], 1)
    trunk = lambda q: 0.7 * fig.trunk(q) + 0.3 * fig.like_body(q)
    out = [facing(ribbon(fig.out_of_body(rows.reshape(-1, 3), 0.008).reshape(rows.shape), slot, stuff, trunk), np.array([0, i["top"], -0.02]))]
    up = np.array([0, 1.0, 0])
    rows = np.stack([p - out_ * (0.012 * t) + up * (0.022 * t) + n * h for t, h in ((-0.4, 0.0), (0.2, 0.001), (0.7, 0.002), (1.0, 0.0), (1.0, -0.004))], 1)
    out.append(facing(ribbon(fig.out_of_body(rows.reshape(-1, 3), 0.004).reshape(rows.shape), inner, COTTON, trunk), np.array([0, i["top"], -0.02])))
    return out


def around(fig, clouds, y, half, reach=0.30, bins=96, hull=0.6):
    """How far the clothes stand out at a height, by angle about the body."""
    pts = np.concatenate([c[(np.abs(c[:, 1] - y) < half)] for c in clouds])
    c = np.array([0, y, fig.pos["Spine"][2] + 0.012])
    d = pts - c
    a, r = np.arctan2(d[:, 0], d[:, 2]), np.hypot(d[:, 0], d[:, 2])
    m = r < reach
    out = np.zeros(bins)
    np.maximum.at(out, ((a[m] / (2 * np.pi) + 0.5) * bins).astype(int) % bins, r[m])
    ang = (np.arange(bins) + 0.5) / bins * 2 * np.pi - np.pi
    for k in range(bins):
        if out[k] == 0:
            out[k] = max(out[(k + j) % bins] for j in range(-3, 4))
    # A sash is taut, so it bridges the hollows.
    p = np.stack([np.sin(ang) * out, np.cos(ang) * out], 1)
    from scipy.spatial import ConvexHull
    h = p[ConvexHull(p).vertices]
    h = np.concatenate([h, h[:1]])
    taut = out.copy()
    for k in range(bins):
        w = np.array([np.sin(ang[k]), np.cos(ang[k])])
        for u, v in zip(h[:-1], h[1:]):
            m2 = np.array([w, u - v]).T
            det = np.linalg.det(m2)
            if abs(det) > 1e-9:
                t, q = np.linalg.solve(m2, u)
                if t > 0 and -1e-6 <= q <= 1 + 1e-6:
                    taut[k] = max(taut[k], t)
    out = out + (taut - out) * hull
    for _ in range(3):
        out = out * 0.5 + (np.roll(out, 1) + np.roll(out, -1)) * 0.25
    return ang, out, c


def sash(fig, clouds, y, tall=0.05, slot=SASH, stuff=SILK, wraps=2, thick=0.004, tails=0.45, knot=(0.05, 1.0), tilt=0.012, tail_wide=0.042, hang_slot=None):
    """A cloth belt wound round, knotted in front, ends hanging."""
    out = []
    hold = lambda p: fig.skirt(p, fig.trunk(p), soft=0.35, hem=False)
    rng = np.random.default_rng(int(y * 1000) + wraps)
    for k in range(wraps):
        off = (k - (wraps - 1) / 2) * tall * 0.32
        lean = rng.uniform(-1, 1) * tilt
        rows = []
        for t, h in ((-0.5, -0.004), (-0.48, 0.002), (-0.3, 0.0045), (-0.05, 0.003), (0.15, 0.0048), (0.35, 0.0035), (0.48, 0.002), (0.5, -0.004)):
            yy = y + off + t * tall * (0.86 if wraps > 1 else 1)
            ang, r, c = around(fig, clouds, yy, 0.012)
            r = r + 0.002 + h * (thick / 0.004) + k * 0.0022
            p = np.stack([np.sin(ang) * r, np.zeros(len(r)) + yy - c[1] + lean * np.sin(ang + k), np.cos(ang) * r], 1) + c
            rows.append(np.concatenate([p, p[:1]]))
        out.append(facing(ribbon(np.stack(rows, 1), slot, stuff, hold), c))
    if tails:
        ang, r, c = around(fig, clouds, y, 0.02)
        x0 = knot[0]
        k = np.argmin(np.abs(ang - np.arctan2(x0, 0.13)))
        front = c + np.array([np.sin(ang[k]) * r[k], 0, np.cos(ang[k]) * r[k] + 0.010 + 0.002 * wraps])
        out += bow(fig, front, slot, stuff, clouds, tails, tail_wide, hold, tall)
    return out


def bow(fig, at, slot, stuff, clouds, length, wide, hold, tall):
    """The knot: a lump of folded cloth, and its two ends."""
    out = []
    u, v = np.meshgrid(np.linspace(0, 2 * np.pi, 13), np.linspace(-1, 1, 7), indexing="ij")
    rad = np.sqrt(np.maximum(1 - v ** 2, 0))
    lump = np.stack([rad * np.cos(u) * tall * 0.42, v * tall * 0.46 + 0.10 * tall * np.sin(u * 2), rad * np.sin(u) * 0.015 + 0.002 * np.cos(u * 3)], -1)
    out.append(facing(ribbon(lump + at, slot, stuff, hold), at - [0, 0, 0.05]))
    for s, l, lean in ((1, length, 0.05), (-1, length * 0.86, -0.07)):
        n = 14
        t = np.linspace(0, 1, n)
        rows = []
        for f in np.linspace(-0.5, 0.5, 6):
            fold = np.cos((f + 0.5) * np.pi * 3 + s) * 0.0045 * (1 - 0.5 * t)
            x = at[0] + s * 0.012 + lean * t * l + f * wide * (0.45 + 0.55 * np.minimum(t * 4, 1))
            y = at[1] - tall * 0.25 - t * l
            rows.append(np.stack([x, y, np.full(n, at[2]) + fold], 1))
        g = np.stack(rows, 1)
        # Lie on the cloth below.
        cloud = np.concatenate(clouds)
        cloud = cloud[(np.abs(cloud[:, 0] - at[0]) < 0.12) & (cloud[:, 2] > at[2] - 0.12)]
        tree = cKDTree(cloud[:, :2])
        d, k = tree.query(g.reshape(-1, 3)[:, :2], 6)
        z = np.where(d < 0.03, cloud[k, 2], -9).max(1).reshape(g.shape[:2])
        z = np.maximum(z.max(1, keepdims=True) + 0.004, at[2] - 0.05 * t[:, None])
        for _ in range(2):
            z[1:-1] = 0.5 * z[1:-1] + 0.25 * (z[:-2] + z[2:])
        g[..., 2] = z + (g[..., 2] - at[2]) + 0.002 * (s + 1)
        w = lambda p: fig.skirt(p, fig.trunk(p), soft=1.0)
        out.append(facing(ribbon(g, slot, stuff, w, sway=np.repeat(t, 6)), np.array([at[0], at[1], -0.3])))
    return out


def tube(fig, rings, slot, stuff, weights, cap=False, centre=None, sway=None):
    """Closed rings of points stacked into a skin."""
    g = np.asarray(rings, float)
    g = np.concatenate([g, g[:, :1]], 1)
    p = ribbon(np.swapaxes(g, 0, 1), slot, stuff, weights, edge=False, sway=sway)
    p = facing(p, g.mean((0, 1)) if centre is None else centre)
    if cap:
        pass
    return p


def shoe(fig, side, tall=0.075, slot=SHOE, sole=UNDER, stuff=COTTON, shaft=None, toe_up=0.012, sole_tall=0.016, slack=0.0):
    """A cloth shoe with a stitched sole, or a boot when `shaft` is a height."""
    foot = fig.pos[side + " Foot"]
    toe = fig.pos[side + " Toe0"]
    ahead = toe - foot; ahead[1] = 0
    ahead = unit(ahead)
    across = np.array([ahead[2], 0, -ahead[0]])
    k = 1.0 if fig.sex == "m" else 0.93
    heel = foot * [1, 0, 1] - ahead * 0.062 * k
    long_ = 0.262 * k
    t = np.array([0.0, 0.03, 0.09, 0.2, 0.34, 0.5, 0.66, 0.78, 0.88, 0.95, 0.985, 1.0])
    half = np.array([0.012, 0.026, 0.034, 0.036, 0.036, 0.040, 0.046, 0.046, 0.038, 0.026, 0.014, 0.004]) * k * 1.06
    high = np.array([0.03, 0.055, 0.075, 0.088, 0.092, 0.078, 0.060, 0.050, 0.044, 0.038, 0.033, 0.028]) * k * (tall / 0.075)
    n = 20
    a = np.linspace(0, np.pi, n)
    rings = []
    lift = toe_up * step(t, 0.7, 1.0)
    for i in range(len(t)):
        x = np.cos(a) * half[i]
        y = np.sin(a) ** 0.8 * (high[i] - sole_tall) + sole_tall
        rings.append(heel + ahead * (t[i] * long_) + across * x[:, None] + np.array([0, 1.0, 0]) * (y + lift[i])[:, None])
    grid = np.stack(rings)
    on = lambda p: foot_weights(fig, side, p, ahead, heel, long_)
    out = [facing(ribbon(grid, slot, stuff, on, edge=False), heel + ahead * long_ * 0.5 + [0, 0.02, 0])]
    # The sole: a band round the edge, a little proud.
    rim = np.concatenate([np.stack([heel + ahead * (t[i] * long_) + across * (half[i] + 0.0035) + [0, lift[i], 0] for i in range(len(t))]),
                          np.stack([heel + ahead * (t[i] * long_) - across * (half[i] + 0.0035) + [0, lift[i], 0] for i in range(len(t))[::-1]])])
    rim = np.concatenate([rim, rim[:1]])
    up = np.array([0, 1.0, 0])
    inn = heel + ahead * long_ * 0.5
    rows = np.stack([rim + up * 0.001, rim + up * sole_tall * 0.5, rim + up * (sole_tall + 0.001), inn + (rim - inn) * 0.93 + up * (sole_tall + 0.002)], 1)
    out.append(facing(ribbon(rows, sole, COTTON if sole != SHOE else LEATHER, on, edge=False), inn))
    if shaft:
        rings = []
        calf = fig.pos[side + " Calf"]
        for y in np.concatenate([np.linspace(0.05, 0.12, 4), np.linspace(0.15, shaft, 7)]):
            f = np.clip((y - foot[1]) / (calf[1] - foot[1]), 0, 1)
            c = foot + (calf - foot) * f
            c = c * [1, 0, 1] + [0, y, 0]
            near = fig.at[(np.abs(fig.at[:, 1] - y) < 0.012) & (fig.at[:, 0] * (1 if side == "L" else -1) > 0)]
            aa = np.linspace(0, 2 * np.pi, 24, endpoint=False)
            d = near - c
            ang, r = np.arctan2(d[:, 0], d[:, 2]), np.hypot(d[:, 0], d[:, 2])
            rr = np.array([np.max(r[np.abs((ang - q + np.pi) % (2 * np.pi) - np.pi) < 0.35], initial=0.03) for q in aa])
            rr = np.where(y < 0.13, np.minimum(rr, 0.052 + 0.35 * max(0.13 - y, 0)), rr)
            rr = rr * 0.6 + np.roll(rr, 1) * 0.2 + np.roll(rr, -1) * 0.2 + 0.009 + slack + 0.004 * np.sin(y * 60 + aa * 2)
            rings.append(np.stack([c[0] + np.sin(aa) * rr, np.full(24, y), c[2] + np.cos(aa) * rr], 1))
        top = rings[-1]
        mid = top.mean(0)
        rings.append(mid + (top - mid) * 0.9 - [0, 0.004, 0])
        w = lambda p: fig.legs(p)
        out.append(tube(fig, rings, slot, stuff, w))
    return out


def foot_weights(fig, side, p, ahead, heel, long_):
    w = fig.dense(len(p))
    t = step(((p - heel) @ ahead) / long_, 0.62, 0.80)
    w[:, fig.index[side + " Foot"]] = 1 - t
    w[:, fig.index[side + " Toe0"]] = t
    return w


def trousers(fig, step_=0.0165, bound=True, width=0.17, slot=LEGS, stuff=COTTON, top=None, wraps=HEMP, crisp=0.0050):
    """Straight wide legs, gathered into cloth bindings below the knee."""
    k = fig.pos["L Thigh"][1] / 0.895
    top = top or fig.waist
    crotch, ankle = 0.80 * k, 0.085
    seat = 0.255
    leg = 0.105
    half = width
    right = [(seat, top), (seat + 0.005, crotch + 0.06), (leg + half * 0.62, 0.46), (leg + half * 0.55, ankle)]
    inner = [(leg - half * 0.55, ankle), (leg - half * 0.5, 0.46), (0.0, crotch)]
    outline = right + inner + [(-a, b) for a, b in inner[:-1][::-1]] + [(-a, b) for a, b in right[::-1]]
    sewn = lambda p: ~(p[:, 1] < ankle + 1e-6) & ~(p[:, 1] > top - 1e-6)
    s = Sheets(outline, sewn, None, None, step_)
    x, y = s.cut.T

    def start(cut, side):
        deep = np.interp(y, [0.1, 0.5, 0.8, 1.0], [0.075, 0.08, 0.14, 0.14])
        z = side * deep * np.tanh(s.from_seam * 0.9 / deep)
        flat = np.stack([x, y, z - 0.01], 1)
        # The waistband already goes round the body.
        t = np.clip(x / seat, -1, 1) * (np.pi / 2)
        t = np.where(side >= 0, t, np.pi - t)
        ring = np.stack([np.sin(t) * 0.175, y, np.cos(t) * 0.135 - 0.01], 1)
        f = step(y, top - 0.16, top - 0.02)[:, None]
        return flat * (1 - f) + ring * f

    pin = y > top - 0.004
    tie = (y > top - 0.03)
    if bound:
        tie = tie | (y < 0.42)
    print("trousers", fig.sex, flush=True)
    legs = lambda rig, arm: standing(rig, 0.0)
    at = hang(s, fig.body, start, 0.006, cinch=tie, pinned=pin, bend=1.5e-3, frames=(30, 0, 110), tie=0.004, stand=legs)
    at = crumple(s, at, crisp, knee=(ankle, fig.pos["L Calf"][1]))
    cut = Cut(fig, s, at)
    cut.info = dict(top=top, hem=ankle)
    shin = y < 0.415
    piece = Piece(at, s.index, np.stack([x, y], 1), spread_weights(fig.legs(at), s.index, 3), slot, stuff, normal=cut.normal, edge=np.clip(y - ankle, 0, 1))
    pieces = [piece]
    if bound:
        # Strips wound up the shin over the gathered cloth.
        keep = ~(shin[s.index].all(1))
        piece.index = piece.index[keep]
        for side in "LR":
            sx = 1 if side == "L" else -1
            cloud = at[(at[:, 0] * sx > 0)]
            foot, calf = fig.pos[side + " Foot"], fig.pos[side + " Calf"]
            for j in range(9):
                y0 = 0.075 + j * 0.039
                rows = []
                aa = np.linspace(0, 2 * np.pi, 25)
                for t, h in ((-0.5, 0.0), (-0.4, 0.0035), (0.0, 0.0042), (0.42, 0.0032), (0.55, -0.001)):
                    yy = y0 + t * 0.052 + 0.016 * np.sin(aa + (0.6 if sx > 0 else 2.5)) * (1 if sx > 0 else -1)
                    f = (y0 - foot[1]) / (calf[1] - foot[1])
                    c = foot + (calf - foot) * np.clip(f, 0, 1)
                    d = cloud[np.abs(cloud[:, 1] - y0) < 0.02] - c
                    ang, r = np.arctan2(d[:, 0], d[:, 2]), np.hypot(d[:, 0], d[:, 2])
                    rr = np.array([np.percentile(r[np.abs((ang - q + np.pi) % (2 * np.pi) - np.pi) < 0.6], 75) if (np.abs((ang - q + np.pi) % (2 * np.pi) - np.pi) < 0.6).any() else 0.05 for q in aa])
                    rr = rr * 0.5 + (np.roll(rr[:-1], 1)[np.r_[0:24, 0]] + np.roll(rr[:-1], -1)[np.r_[0:24, 0]]) * 0.25
                    rr[-1] = rr[0]
                    rows.append(np.stack([c[0] + np.sin(aa) * (rr + h), yy, c[2] + np.cos(aa) * (rr + h)], 1))
                pieces.append(facing(ribbon(np.stack(rows, 1), EXTRA if wraps is None else UNDER, wraps or HEMP, fig.legs), foot * [1, 0, 1] + [0, y0, 0]))
    return cut, pieces


def press(piece, grid, normal, under=0.004):
    """Lay cloth flat beneath a band sewn on it, so that no fold of it comes
    through."""
    fine = lambda g: np.concatenate([g[:-1] * (1 - t) + g[1:] * t for t in (0, 1 / 3, 2 / 3)])
    both = lambda g: fine(np.swapaxes(fine(g), 0, 1)).reshape(-1, 3)
    at, n = both(grid), unit(both(normal))
    d, k = cKDTree(at).query(piece.at)
    high = ((piece.at - at[k]) * n[k]).sum(1)
    aside = np.sqrt(np.maximum(d * d - high * high, 0))
    piece.at = piece.at - n[k] * (np.maximum(high + under, 0) * step(-aside, -0.018, -0.006) * (d < 0.04))[:, None]


def stow(work, name, fig, pieces, kind="dress", sky_with=(), near=16000):
    """Write one outfit mesh."""
    for band in [q for q in pieces if q.neckline]:
        edge, into = band.neckline
        for q in pieces:
            if q.slot[0] == MAIN and q is not band and not q.neckline:
                was = q.at
                press(q, *band.lies)
                # But not into the neck: those of the heads differ by 1 cm.
                moved = np.linalg.norm(q.at - was, axis=1) > 1e-5
                moved &= q.at[:, 2] < fig.pos["Neck"][2] + 0.03
                q.at[moved] = fig.out_of_body(q.at[moved], 0.0095)
        lip = cKDTree(edge)
        rows = band.lies[0]
        whole = cKDTree(rows.reshape(-1, 3))
        for q in pieces:
            if q.slot[0] != MAIN or q is band or q.neckline:
                continue
            # Nothing of the robe itself shows inside its collar band.
            d, k = lip.query(q.at)
            bare = (d < 0.05) & (((q.at - edge[k]) * into[k]).sum(1) < 0.003)
            bare &= whole.query(q.at)[1] % rows.shape[1] == 0
            # Behind, only what is nearer to the neck than the band.
            out_ = lambda p: np.hypot(p[:, 0], p[:, 2] - fig.pos["Neck"][2])
            bare &= (q.at[:, 2] > fig.pos["Neck"][2] + 0.03) | (out_(q.at) < out_(edge[k]) + 0.004)
            q.index = q.index[~bare[q.index].any(1)]
    p = join(pieces)
    solids = [(p.at, p.index)] + [(a, i) for a, i in sky_with]
    sky = open_sky(p.at, p.normal, solids, reach=0.30, cell=0.008, bias=0.014)
    joint, weight = four(p.w)
    write(Path(work) / "out" / f"{kind}_{name}", {"kind": kind, "rig": fig.sex, "bones": fig.names, "stand": True, "near": near},
          at=p.at, normal=p.normal, uv=p.uv, uv2=np.stack([p.slot + 16.0 * p.stuff, p.badge], 1), index=p.index, joint=joint, weight=weight,
          color=np.stack([sky, np.clip(p.edge / 0.08, 0, 1), p.sway, np.ones(len(p.at))], 1))
    print(" ", name, len(p.at), "points", len(p.index), "faces", flush=True)
    return p


# ---- the outfits -----------------------------------------------------------
def boot_in(piece, high):
    """Trouser legs end inside the boots."""
    piece.index = piece.index[piece.at[piece.index][:, :, 1].max(1) > high]
    return piece


def beneath(piece, outer, deep=0.010, margin=0.045, cut=True, follow=(0.005, 0.07)):
    """Take away cloth hidden by an outer garment, and tuck the rest in.
    follow: from how near to how far from the outer hem the cloth beneath is
    handed over to the outer garment's bones."""
    tree = cKDTree(outer.at)
    d, k = tree.query(piece.at)
    into = ((piece.at - outer.at[k]) * outer.normal[k]).sum(1)
    aside = np.sqrt(np.maximum(d * d - into * into, 0))
    # An arm hanging at the side is beside the garment, not under it.
    col = lambda b: sum(piece.w[:, STAND_BONES.index(f"{q} {b}" if b not in ("Sleeve", "Cuff") else f"{b} {q}")] for q in "LR")
    arm = step(sum(col(b) for b in ("UpperArm", "Forearm", "Sleeve", "Cuff")), 0.35, 0.7) * step(col("Clavicle"), 0.16, 0.03)
    d = np.where(arm > 0.5, 1.0, d)
    gone = (d < 0.09) & (outer.edge[k] > margin) & (into < 0.012) & (aside < 0.016)
    if not cut:
        gone[:] = False
    tuck = np.maximum(into + deep, 0) * step(0.075 - d, 0, 0.02) * step(outer.edge[k], -0.001, 0.0005) * step(0.05 - aside, 0, 0.02)
    piece.at = piece.at - outer.normal[k] * tuck[:, None]
    piece.index = piece.index[~gone[piece.index].all(1)]
    # What lies under the outer cloth moves with it, or it would show through.
    with_ = (step(outer.edge[k], *follow) * step(0.055 - aside, 0, 0.03) * step(0.10 - d, 0, 0.03) * step(-into, -0.008, 0.002))[:, None]
    piece.w = piece.w * (1 - with_) + outer.w[k] * with_
    return piece


def drawn_in(skirt, coat, room=0.018, flare=0.30):
    """Keeps a skirt inside the hem of the coat over it and lets it widen
    only slowly below. A skirt tucked in at the hem alone springs out under
    it in spikes."""
    low = np.where(coat.edge < 0.012)[0]
    low = low[coat.at[low][:, 1] < coat.at[:, 1].min() + 0.14]
    c = coat.at[low].mean(0) * [1, 0, 1]
    polar = lambda q: (np.arctan2(q[:, 0] - c[0], q[:, 2] - c[2]), np.hypot(q[:, 0] - c[0], q[:, 2] - c[2]))
    n = 48
    around = lambda a: ((a / (2 * np.pi) + 0.5) * n)
    a, r = polar(coat.at[low])
    grid = np.arange(n) + 0.5
    near = lambda b, x: np.abs((b - x + n / 2) % n - n / 2) < 2.5
    hem = np.array([[np.median(r[m]), np.median(coat.at[low][m, 1])] if (m := near(around(a), g)).any() else [np.nan, np.nan] for g in grid])
    ok = ~np.isnan(hem[:, 0])
    hem = np.stack([np.interp(grid, np.r_[grid[ok] - n, grid[ok], grid[ok] + n], np.tile(hem[ok, k], 3)) for k in (0, 1)], 1)
    a, r = polar(skirt.at)
    y = skirt.at[:, 1]
    high = hem[:, 1].mean() + 0.16
    rows = np.linspace(y.min(), high, 14)
    wide = np.array([[np.percentile(r[m], 92) if (m := near(around(a), g) & (np.abs(y - h) < 0.03)).any() else 0.0 for g in grid] for h in rows])
    wide = gaussian_filter(wide, (1.0, 1.5), mode=("nearest", "wrap"))
    at = lambda table, row: map_coordinates(table, np.stack([row, around(a) - 0.5]), order=1, mode="grid-wrap")
    row = np.clip((y - rows[0]) / (rows[1] - rows[0]), 0, len(rows) - 1.001)
    full = np.maximum(at(wide, row), 1e-3)
    edge = at(np.tile(hem[:, 1], (len(rows), 1)), row)
    may = at(np.tile(hem[:, 0], (len(rows), 1)), row) - room + flare * np.maximum(edge - y, 0)
    k = np.minimum(1.0, may / full)
    k = 1 - (1 - k) * step(high - y, 0.0, 0.14)
    skirt.at = skirt.at.copy()
    skirt.at[:, 0] = c[0] + (skirt.at[:, 0] - c[0]) * k
    skirt.at[:, 2] = c[2] + (skirt.at[:, 2] - c[2]) * k
    return skirt


def armless(robe, vest, low, centre=0.0):
    """The robe's body is hidden under a closed vest, from `low` up to the
    armholes. Without it nothing can be dragged out by a raised arm. Taken
    away by the pattern, so that the sleeve ends in a clean line."""
    u, v = np.abs(robe.uv[robe.index][:, :, 0]), robe.uv[robe.index][:, :, 1]
    top = robe.uv[:, 1].max()
    front = (u.max(1) < 0.245) & (u.min(1) >= centre) & (v.max(1) < top - 0.16) & (v.min(1) > low)
    # The sides below the sleeve would stretch from the arm to the belt.
    side = (u.max(1) < 0.42) & (u.min(1) >= 0.20) & (v.max(1) < top - 0.255) & (v.min(1) > max(low, 0.92))
    robe.index = robe.index[~(front | side)]
    return robe


def strapped(robe):
    """Sleeves bound at the wrist do not swing below the arm."""
    n = {k: i for i, k in enumerate(STAND_BONES)}
    for s in "LR":
        for k in ("Sleeve ", "Cuff "):
            robe.w[:, n[s + " Forearm"]] += robe.w[:, n[k + s]]
            robe.w[:, n[k + s]] = 0
    return robe


def tied(cut, slot=TRIM, stuff=COTTON):
    """The two tapes that tie a jacket at the wearer's right side."""
    i, fig = cut.info, cut.fig
    drop = (i["top"] - i["belt_y"]) * 0.86
    x, y = -i["neck"] / i["vee"] * (drop - i["vee"]) - 0.004, i["top"] - drop + 0.012
    hold = lambda p: fig.skirt(p, fig.trunk(p))
    out = []
    for k, (lean, long_) in enumerate(((0.10, 0.19), (-0.13, 0.16), (1.2, 0.055), (-1.3, 0.050))):
        t = np.linspace(0, 1, 12)
        a = np.stack([x + np.sin(lean) * long_ * t + 0.004 * np.sin(t * 5 + k), y - np.cos(lean) * long_ * t - (0.02 * np.sin(t * np.pi) if k > 1 else 0)], 1)
        rows = []
        for q in (-1, -0.4, 0.4, 1):
            p, n = cut.place(a + np.array([np.cos(lean), np.sin(lean)]) * q * 0.0065, 1)
            rows.append(p + n * (0.0085 + 0.0015 * (1 - q * q) + 0.004 * np.sin(t * np.pi)[:, None]))
        out.append(facing(ribbon(np.stack(rows, 1), slot, stuff, hold), np.array([0, y, -0.02])))
    return out


def front_edges(cut, slot, stuff=SILK, wide=0.034, low=None, gap=0.0):
    """Facing bands down an open front."""
    i, fig = cut.info, cut.fig
    out = []
    hold = lambda p: fig.skirt(p, fig.trunk(p))
    ys = np.arange(i["top"] - i["vee"] + 0.004, (low or i["hem"]), -0.014)
    for sx in (1, -1):
        rows = []
        for t, h in ((0.02, 0.001), (0.08, 0.005), (0.5, 0.006), (0.92, 0.005), (1.0, 0.0)):
            p, n = cut.place(np.stack([np.full(len(ys), sx * (gap + t * wide)), ys], 1), 1)
            rows.append(p + n * (h + 0.002))
        g = np.stack(rows, 1)
        for _ in range(2):
            g[1:-1] = 0.5 * g[1:-1] + 0.25 * (g[:-2] + g[2:])
        out.append(facing(ribbon(g, slot, stuff, hold), np.array([0, 1.0, -0.05])))
    return out


def borders(cut, slot, stuff=SILK, wide=0.034, lift=0.0):
    """One band round the whole opening of an open coat: down from the nape
    along the neckline and on to the hem."""
    i, fig = cut.info, cut.fig
    hold = lambda p: fig.skirt(p, 0.8 * fig.trunk(p) + 0.2 * fig.like_body(p))
    top, neck, vee = i["top"], i["neck"], i["vee"]
    out, lay = [], ((-0.10, -0.003), (-0.06, 0.003), (0.10, 0.0065), (0.5, 0.0075), (0.90, 0.0055), (1.0, 0.0))
    for sx in (1, -1):
        path = np.concatenate([dense([(neck, top), (0.0, top - vee)], 0.013), dense([(0.0, top - vee), (0.0, i["hem"])], 0.014)[1:]])
        way = np.gradient(gaussian_filter1d(path, 3.0, axis=0, mode="nearest"), axis=0)
        way = unit(np.stack([-way[:, 1], way[:, 0]], 1))
        # Over the shoulder it runs into the band round the nape.
        turn_ = step(np.arange(len(path)), 0, 7)[:, None]
        way = unit(way * turn_ + np.array([1.0, 0]) * (1 - turn_))
        rows = []
        for t, h in lay:
            q = path + way * (t * wide)
            q[:, 1] = np.minimum(q[:, 1], top)
            q[:, 0] = np.maximum(q[:, 0], 0.001)
            p, n = cut.place(q * [sx, 1], 1)
            rows.append(p + n * (h + lift * (0 < t < 1)))
        g = np.stack(rows, 1)
        for _ in range(4):
            g[1:-1] = 0.5 * g[1:-1] + 0.25 * (g[:-2] + g[2:])
        out.append(facing(ribbon(g, slot, stuff, hold), np.array([0, 1.0, -0.05])))
    q = dense(i["nape"], 0.010)
    aside = np.abs(q[:, 0]) / neck
    way = unit(np.stack([np.sign(q[:, 0]) * step(aside, 0.55, 1.0), -(1 - step(aside, 0.75, 1.0)) - 1e-6], 1))
    rows = []
    for t, h in lay:
        p, n = cut.place(q + way * (t * wide), -1)
        rows.append(p + n * (h + 0.002))
    g = np.stack(rows, 1)
    for _ in range(4):
        g[1:-1] = 0.5 * g[1:-1] + 0.25 * (g[:-2] + g[2:])
    out.append(facing(ribbon(g, slot, stuff, hold), np.array([0, 1.0, 0.0])))
    return out


def badge(cut, size=0.27, y=None):
    """The rank square of an official, on chest and back."""
    i, fig = cut.info, cut.fig
    y = y or i["top"] - 0.10 - size / 2
    out = []
    for side in (1, -1):
        t = np.linspace(-0.5, 0.5, 15)
        a, b = np.meshgrid(t, t, indexing="ij")
        p, n = cut.place(np.stack([b.ravel() * size, y - a.ravel() * size], 1), side)
        g = (p + n * 0.004).reshape(15, 15, 3)
        for _ in range(2):
            g[1:-1, 1:-1] = 0.5 * g[1:-1, 1:-1] + 0.125 * (g[:-2, 1:-1] + g[2:, 1:-1] + g[1:-1, :-2] + g[1:-1, 2:])
        base, nn = p.reshape(15, 15, 3), n.reshape(15, 15, 3)
        g = g + nn * np.maximum(0.005 - ((g - base) * nn).sum(-1), 0)[..., None]
        q = ribbon(g, TRIM, BADGE, lambda p: 0.7 * fig.trunk(p) + 0.3 * fig.like_body(p))
        q.uv = np.stack([(b.ravel() * side + 0.5), (a.ravel() + 0.5)], 1)
        out.append(facing(q, np.array([0, y, -0.02])))
    return out


def roundels(cut, spots, size=0.24):
    """Woven dragon medallions of an emperor's robe."""
    out, fig = [], cut.fig
    for x, y, side in spots:
        r = np.linspace(0, 0.5, 7)
        a = np.linspace(0, 2 * np.pi, 25)
        rr, aa = np.meshgrid(r, a, indexing="ij")
        p, n = cut.place(np.stack([x + rr.ravel() * np.cos(aa.ravel()) * size, y + rr.ravel() * np.sin(aa.ravel()) * size], 1), side)
        g = (p + n * 0.0035).reshape(7, 25, 3)
        def hold(p, x=x):
            w = fig.trunk(p)
            if abs(x) > 0.2:
                w = fig.sleeve(p, w, np.full(len(p), 0.55))
            return fig.skirt(p, w)
        q = ribbon(g, TRIM, BADGE, hold)
        q.uv = np.stack([0.5 + rr.ravel() * np.cos(aa.ravel()) * side, 0.5 - rr.ravel() * np.sin(aa.ravel())], 1)
        q.badge[:] = 1
        out.append(facing(q, np.array([x * 0.6, y, -0.02])))
    return out


def hoop_belt(fig, clouds, y, slot=SASH):
    """An official's stiff belt: leather with set plaques, worn loose."""
    out = []
    hold = lambda p: fig.skirt(p, fig.trunk(p), soft=0.3, hem=False)
    ang, r, c = around(fig, clouds, y, 0.03, hull=1.0)
    r = np.maximum(r + 0.016, 0.0) * (1 + 0.03 * np.cos(ang))
    ring = lambda h, o: np.stack([np.sin(ang) * (r + o), np.full(len(r), h), np.cos(ang) * (r + o)], 1) + [c[0], y, c[2]]
    rows = [np.concatenate([q, q[:1]]) for q in (ring(-0.021, -0.003), ring(-0.021, 0.003), ring(0.021, 0.003), ring(0.021, -0.003))]
    out.append(facing(ribbon(np.stack(rows, 1), SHOE, LEATHER, hold), c))
    for a0 in np.concatenate([np.linspace(-1.9, 1.9, 13), np.linspace(2.35, 3.93, 5)]):
        w = 0.030 if abs(a0) > 0.05 else 0.042
        k = np.interp(a0 % (2 * np.pi), np.sort(ang % (2 * np.pi)), r[np.argsort(ang % (2 * np.pi))])
        n = np.array([np.sin(a0), 0, np.cos(a0)]); t = np.array([np.cos(a0), 0, -np.sin(a0)])
        o = c * [1, 0, 1] + [0, y, 0] + n * (k + 0.004)
        g = []
        for q, h in ((1.0, 0.0), (0.94, 0.0045), (0.6, 0.006), (0.0, 0.0065)):
            b = np.linspace(0, 2 * np.pi, 13)
            sq = np.stack([np.sign(np.cos(b)) * np.abs(np.cos(b)) ** 0.35, np.sign(np.sin(b)) * np.abs(np.sin(b)) ** 0.35], 1)
            g.append(o + t * (sq[:, :1] * q * w / 2) + np.array([0, 1.0, 0]) * (sq[:, 1:] * q * 0.017) + n * h)
        out.append(facing(ribbon(np.stack(g), slot, IRON, hold, edge=False), o - n * 0.05))
    return out


def cord(fig, points, radius, slot, stuff, weights, sides=6):
    p = np.asarray(points, float)
    d = unit(np.gradient(p, axis=0))
    a = unit(np.cross(d, [0.3, 0.1, 1.0])); b = np.cross(d, a)
    t = np.linspace(0, 2 * np.pi, sides + 1)
    radius = np.broadcast_to(radius, (len(p),))[:, None]
    g = np.stack([p + (a * np.cos(q) + b * np.sin(q)) * radius for q in t], 1)
    q = ribbon(g, slot, stuff, weights, edge=False)
    q.normal = normals(q.at, q.index)
    if ((q.normal - 0) * (q.at - np.repeat(p, sides + 1, 0))).sum() < 0:
        q.index = q.index[:, ::-1]; q.normal = -q.normal
    return q


def beads(fig, cut, count=54, radius=0.0075, drop=0.42):
    """A rosary round the neck."""
    i = cut.info
    t = np.linspace(0, 2 * np.pi, count, endpoint=False)
    x = np.sin(t) * 0.092
    y = i["top"] - 0.02 - (drop / 2) * (1 - np.cos(t)) ** 1.2 * 0.9
    front = np.cos(t) < 0.75
    p, n = cut.place(np.stack([x, np.minimum(y, i["top"] - 0.004)], 1), 1)
    pb, nb = cut.place(np.stack([x, np.full(count, i["top"] - 0.03)], 1), -1)
    p = np.where(front[:, None], p, pb); n = np.where(front[:, None], n, nb)
    out = []
    ball = []
    for v in np.linspace(0, np.pi, 5):
        for u in np.linspace(0, 2 * np.pi, 7)[:-1]:
            ball.append([np.sin(v) * np.cos(u), np.cos(v), np.sin(v) * np.sin(u)])
    ball = np.array(ball)
    idx = []
    for r in range(4):
        for k in range(6):
            a, b, c, d = r * 6 + k, r * 6 + (k + 1) % 6, r * 6 + 6 + k, r * 6 + 6 + (k + 1) % 6
            idx += [[a, b, c], [b, d, c]]
    idx = np.array(idx)
    for q, m in zip(p, n):
        big = radius * (1.7 if q[1] == p[:, 1].min() else 1)
        at = ball * big + q + m * (radius + 0.006)
        out.append(Piece(at, idx, ball[:, :2] * 0.02, fig.trunk(at) * 1.0, EXTRA, WOOD, normal=ball))
    return out


def kasaya(fig, cut, slot=EXTRA, stuff=COTTON):
    """A monk's mantle: patched cloth over the left shoulder and under the
    right arm, held by a ring."""
    i = cut.info
    pts, nor = [], []
    cloud = np.concatenate([cut.at])
    n = 46
    rows = []
    for j, h in enumerate(np.linspace(0, 1, 26)):
        line = []
        for t in np.linspace(0, 1, n):
            a = -np.pi + 2 * np.pi * t      # round the body, 0 in front
            # The upper edge climbs from the right hip to the left shoulder.
            high = 1.02 + 0.50 * (0.5 + 0.5 * np.sin(a * 1.0)) ** 1.3 - 0.0
            y = high - h * (high - 0.52)
            line.append((a, y))
        rows.append(line)
    grid = np.zeros((26, n, 3))
    ys = np.arange(0.45, 1.56, 0.02)
    trunk = cut.trunk
    shapes = {}
    for y in ys:
        near = trunk[np.abs(trunk[:, 1] - y) < 0.03] if (np.abs(trunk[:, 1] - y) < 0.03).sum() > 40 else trunk[np.abs(trunk[:, 1] - 1.42) < 0.03]
        ang, r, c = around(fig, [near], near[:, 1].mean(), 0.05, hull=0.7)
        shapes[round(y, 2)] = r
    keys = np.array(sorted(shapes))
    table = np.stack([shapes[k] for k in keys])
    for j in range(26):
        for m in range(n):
            a, y = rows[j][m]
            r0 = table[np.argmin(np.abs(keys - y))]
            r = np.interp(a, ang, r0, period=2 * np.pi)
            wave = 0.006 * np.sin(a * 9 + y * 6) * step(1.2 - y, 0, 0.4)
            grid[j, m] = [np.sin(a) * (r + 0.012 + wave), y, c[2] + np.cos(a) * (r + 0.012 + wave)]
    hold = lambda p: fig.skirt(p, 0.8 * fig.trunk(p) + 0.2 * fig.like_body(p))
    q = facing(ribbon(np.swapaxes(grid, 0, 1), slot, stuff, hold), np.array([0, 1, c[2]]))
    q.badge[:] = 2
    return [q]


def cloak(fig, slot=EXTRA, stuff=COTTON, length=1.18, wide=0.62):
    """A cape tied at the throat, hanging behind the shoulders."""
    top = fig.top - 0.035
    # Hung as cloth from a pinned neckline.
    a0 = np.linspace(-1.15, 1.15, 40)
    s = Sheets([(-wide, 0.0), (wide, 0.0), (0.165, length), (-0.165, length)], lambda p: np.zeros(len(p), bool), None, [(-9, -9), (9, -9), (9, 9), (-9, 9)], 0.021)
    x, y = s.cut.T
    f = np.clip((length - y) / length, 0, 1)
    half = np.interp(y, [0, length], [wide, 0.165])
    neck = fig.pos["Neck"]

    def start(cut, side):
        t = x / half * (1.75 - 0.55 * f ** 0.5)
        # More cloth than room for it, so it falls in folds.
        r = 0.115 + 0.13 * f ** 0.7 + 0.022 * np.sin(x / half * 21) * f ** 0.5
        return np.stack([np.sin(t) * r, top + 0.015 - f * length * 0.92 - 0.02 * np.cos(t), neck[2] + 0.02 - np.cos(t) * r * (0.9)], 1)

    print("cloak", flush=True)
    at = hang(s, fig.body, start, 0.034, pinned=y > length - 0.003, frames=(30, 0, 150), bend=1.2e-3, stand=lambda rig, arm: standing(rig, 0.0))
    n = normals(at, s.index, weld=False)
    w = fig.dense(len(at))
    d = step(top - at[:, 1], 0.05, 0.30); e = step(top - at[:, 1], 0.40, 0.75)
    w[:, fig.index["Spine2"]] = 1 - d
    w[:, fig.index["Cloak 1"]] = d * (1 - e)
    w[:, fig.index["Cloak 2"]] = d * e
    q = Piece(at, s.index, np.stack([x, y], 1), w, slot, stuff, edge=np.minimum(y, half - np.abs(x)).clip(0, 1), sway=np.clip(f, 0, 1), normal=n)
    if (n * (at - [0, 1.0, 0.1])).sum() < 0:
        q.index = q.index[:, ::-1]; q.normal = -n
    # The gathered collar and its tie.
    ring = at[y > length - 0.003]
    ring = ring[np.argsort(x[y > length - 0.003])]
    for _ in range(10):
        ring[1:-1] = 0.5 * ring[1:-1] + 0.25 * (ring[:-2] + ring[2:])
    c = np.array([0, top, neck[2] + 0.02])
    dirn = unit((ring - c) * [1, 0, 1])
    rows = np.stack([ring + dirn * h + np.array([0, v, 0]) for h, v in ((0.004, -0.03), (0.012, -0.012), (0.012, 0.02), (0.002, 0.034), (-0.006, 0.02))], 1)
    return [q, facing(ribbon(rows, slot, stuff, lambda p: fig.trunk(p)), c)]


def pauldron(fig, side, slot, stuff, drop=0.20, gap=0.034, rows_=9):
    """A plate guard over the outer half of the upper arm."""
    s = 1 if side == "L" else -1
    a, b = fig.pos[side + " UpperArm"], fig.pos[side + " Forearm"]
    d = unit(b - a)
    out_ = unit(np.array([s, 0.35, 0.0]) - d * np.dot([s, 0.35, 0.0], d))
    fwd = np.cross(d, out_) * s
    g = []
    for t in np.linspace(-0.055, drop, rows_):
        line = []
        for q in np.linspace(-1.75, 1.75, 17):
            r = 0.062 + gap - 0.012 * step(t, 0.05, drop) + 0.010 * step(t, 0.12, drop) * np.cos(q)
            r *= 1 - 0.45 * step(-t, -0.01, 0.055)
            line.append(a + d * t + (out_ * np.cos(q) + fwd * np.sin(q)) * r + np.array([0, 0.004, 0]))
        g.append(line)
    hold = lambda p: 0.75 * fig.all_on(p, side + " UpperArm") + 0.25 * fig.all_on(p, side + " Clavicle")
    return facing(ribbon(np.array(g), slot, stuff, hold), a)


def vambrace(fig, side, slot, stuff, gap=0.016):
    a, b = fig.pos[side + " Forearm"], fig.pos[side + " Hand"]
    d = unit(b - a)
    u = unit(np.cross(d, [0, 0, 1.0])); v = np.cross(d, u)
    ln = np.linalg.norm(b - a)
    rings = []
    for t in np.linspace(0.30, 0.96, 6):
        rings.append([a + d * (t * ln) + (u * np.cos(q) + v * np.sin(q)) * (np.interp(t, [0.3, 1.0], [0.047, 0.031]) + gap) for q in np.linspace(0, 2 * np.pi, 16, endpoint=False)])
    return tube(fig, rings, slot, stuff, lambda p: fig.all_on(p, side + " Forearm"), centre=(a + b) / 2)


def pleated(fig, length_low=0.135, slot=LEGS, stuff=PLEAT, hem_half=0.68, waist_half=0.36, top=None):
    """A skirt gathered to a waistband, long enough to brush the shoes. top:
    where it is tied, under the bust for the high-waisted ones."""
    top = top or fig.waist + 0.05
    s = Sheets([(-hem_half, length_low), (hem_half, length_low), (waist_half, top), (-waist_half, top)], lambda p: ~(p[:, 1] < length_low + 1e-6) & ~(p[:, 1] > top - 1e-6), None, None, 0.0165)
    x, y = s.cut.T
    hw = np.interp(y, [length_low, top], [hem_half, waist_half])

    def start(cut, side):
        t = x / hw * (np.pi / 2)
        r = np.interp(y, [length_low, 0.85, top], [0.26, 0.19, 0.145])
        t = np.where(side >= 0, t, np.pi - t)
        wave = 0.012 * np.sin(t * 22) * step(top - y, 0.0, 0.1)
        return np.stack([np.sin(t) * (r + wave), y, np.cos(t) * (r + wave) * 0.85 - 0.02], 1)

    print("skirt", flush=True)
    at = hang(s, fig.body, start, 0.012, cinch=y > top - 0.03, pinned=y > top - 0.002, frames=(26, 0, 140), bend=1.2e-3, tie=0.006, stand=lambda rig, arm: standing(rig, 0.0))
    # Held up by its band: put back what slid down.
    cut = Cut(fig, s, at)
    cut.info = dict(top=top, hem=length_low, sleeveless=True)
    cut.trunk = at
    w = fig.skirt(at, fig.trunk(at))
    q = Piece(at, s.index, np.stack([x, y], 1), spread_weights(w, s.index, 4), slot, stuff, edge=np.clip(y - length_low, 0, 1), sway=np.clip((top - y) / 0.9, 0, 1), normal=cut.normal)
    return cut, q


def build(work, want):
    figs = {}
    def fig(s):
        if s not in figs:
            figs[s] = Figure(work, s)
        return figs[s]
    do = lambda n: not want or n in want
    white = lambda f: None
    m = fig("m")
    shoes = lambda f, **k: shoe(f, "L", **k) + shoe(f, "R", **k)
    boots = lambda f, high=0.36, **k: shoe(f, "L", shaft=high, sole_tall=0.022, tall=0.082, **k) + shoe(f, "R", shaft=high, sole_tall=0.022, tall=0.082, **k)

    if do("scholar"):
        c = tcut(m, "scholar", span=0.92, arm=0.27, mid=0.36, cuff=0.44, hem=0.235, hem_half=0.58, waist=0.34)
        stow(work, "scholar", m, [shell(c, MAIN, DAMASK)] + collar(c) + sash(m, [c.trunk], m.waist, tall=0.034, wraps=1, tails=0.62, tail_wide=0.022) + shoes(m))
    if do("towns"):
        c = tcut(m, "towns", span=0.80, arm=0.25, mid=0.23, cuff=0.18, hem=0.42, hem_half=0.46, waist=0.34, bend=1.4e-3)
        t, legs = trousers(m, bound=False, width=0.15)
        legs[0].index = legs[0].index[(legs[0].at[legs[0].index][:, :, 1].min(1) < 0.62)]
        stow(work, "towns", m, [shell(c, MAIN, COTTON)] + collar(c, stuff=COTTON) + [beneath(legs[0], shell(c, MAIN, COTTON), cut=False, deep=0.024, follow=(0.03, 0.34))] + sash(m, [c.trunk], m.waist, tall=0.055, wraps=3, tails=0.34, tail_wide=0.05, stuff=COTTON) + shoes(m))
    if do("labour"):
        c = tcut(m, "labour", span=0.76, arm=0.24, mid=0.21, cuff=0.165, hem=0.80, hem_half=0.33, waist=0.33, bend=1.2e-3)
        t, legs = trousers(m, bound=True, width=0.175, stuff=HEMP)
        legs[0].index = legs[0].index[(legs[0].at[legs[0].index][:, :, 1].min(1) < 0.90)]
        stow(work, "labour", m, [shell(c, MAIN, HEMP)] + collar(c, stuff=HEMP, wide=0.048) + [beneath(legs[0], shell(c, MAIN, HEMP), cut=False, deep=0.024, follow=(0.03, 0.34))] + legs[1:] + sash(m, [c.trunk], m.waist, tall=0.05, wraps=3, tails=0.22, tail_wide=0.05, stuff=HEMP) + shoes(m, stuff=STRAW if False else COTTON))
    if do("padded"):
        c = tcut(m, "padded robe", span=0.80, arm=0.25, mid=0.24, cuff=0.19, hem=0.36, hem_half=0.46, waist=0.33, bend=9e-4)
        v = tcut(m, "padded vest", sleeveless=True, arm=0.27, chest=0.315, waist=0.32, hem_half=0.37, hem=0.62, vee=0.36, neck=0.08, gap=0.024, belt=0, bend=3e-4, open_front=True, slit=0.80)
        vest = shell(v, EXTRA, QUILT)
        robe = armless(beneath(shell(c, MAIN, COTTON), vest, margin=0.13), vest, 0.80, centre=0.10)
        t, legs = trousers(m, bound=False, width=0.15)
        legs[0].index = legs[0].index[(legs[0].at[legs[0].index][:, :, 1].min(1) < 0.55)]
        stow(work, "padded", m, [robe, vest] + collar(c, stuff=COTTON, drop=0.30) + front_edges(v, TRIM, COTTON) + [beneath(legs[0], shell(c, MAIN, COTTON), cut=False, deep=0.024, follow=(0.03, 0.34))] + shoes(m))
    if do("official"):
        c = tcut(m, "official", span=0.98, arm=0.29, mid=0.42, cuff=0.40, hem=0.225, hem_half=0.60, waist=0.36, round_=True, belt=0.045, bend=2.2e-3)
        base = [shell(c, MAIN, DAMASK)] + ring_collar(c, slot=MAIN) + hoop_belt(m, [c.trunk], m.waist + 0.015) + boots(m, high=0.25, slack=-0.006)
        stow(work, "official", m, base + badge(c))
        spots = [(0, m.top - 0.25, 1), (0, m.top - 0.25, -1), (0.36, m.top - 0.14, 1), (-0.36, m.top - 0.14, 1), (0, 0.62, 1), (0, 0.62, -1)]
        stow(work, "emperor", m, base + roundels(c, spots, 0.26))
    if do("monk"):
        c = tcut(m, "monk", span=0.88, arm=0.27, mid=0.30, cuff=0.31, hem=0.30, hem_half=0.52, waist=0.33, bend=1.4e-3, belt=0.03)
        stow(work, "monk", m, [shell(c, MAIN, COTTON)] + collar(c, stuff=COTTON, wide=0.062, slot=MAIN) + kasaya(m, c) + shoes(m) + beads(m, c))
    if do("guard") or do("captain") or do("general") or do("imperial"):
        r = tcut(m, "under robe", span=0.79, arm=0.25, mid=0.215, cuff=0.15, hem=0.46, hem_half=0.46, waist=0.32, bend=1.4e-3)
        v = tcut(m, "brigandine", sleeveless=True, arm=0.27, chest=0.32, waist=0.315, hem_half=0.41, hem=0.52, vee=0.10, neck=0.082, gap=0.022, belt=0.012, bend=2e-4, slit=0.88, step_=0.0175)
        def suit(stuff, trim):
            vest = shell(v, EXTRA, stuff)
            return [strapped(armless(beneath(shell(r, MAIN, COTTON), vest, margin=0.13), vest, 0.72)), vest] + front_edges(v, TRIM, trim, wide=0.026) + collar(r, slot=UNDER, stuff=COTTON, wide=0.04, drop=0.20, inner=None)
        t, legs = trousers(m, bound=False, width=0.145)
        boot_in(legs[0], 0.335)
        legs[0].index = legs[0].index[(legs[0].at[legs[0].index][:, :, 1].min(1) < 0.62)]
        legs[0] = beneath(legs[0], shell(r, MAIN, COTTON), cut=False, deep=0.024, follow=(0.03, 0.34))
        belt = lambda **k: sash(m, [v.trunk], m.waist, tall=0.05, slot=SASH, stuff=LEATHER, wraps=1, tails=0, **k)
        silk = sash(m, [v.trunk], m.waist, tall=0.075, slot=SASH, stuff=SILK, wraps=2, tails=0.40, tail_wide=0.06)
        guards = [vambrace(m, s, SHOE, LEATHER) for s in "LR"]
        if do("guard"):
            stow(work, "guard", m, suit(RIVET, LEATHER) + legs + belt() + boots(m) + guards)
        cape = cloak(m) if do("captain") or do("general") else []
        plates = [pauldron(m, s, METAL, LAMELLA) for s in "LR"]
        if do("captain"):
            stow(work, "captain", m, suit(LAMELLA, LEATHER) + legs + silk + boots(m) + guards + plates + [c for c in cape])
        if do("general"):
            stow(work, "general", m, suit(LAMELLA, SILK) + legs + silk + boots(m) + guards + plates + [c for c in cape])
        if do("imperial"):
            stow(work, "imperial", m, suit(LAMELLA, SILK) + legs + silk + boots(m) + guards + plates)
    if do("coat"):
        c = tcut(m, "coat robe", span=0.90, arm=0.27, mid=0.33, cuff=0.36, hem=0.235, hem_half=0.56, waist=0.33)
        v = tcut(m, "fur coat", span=0.74, arm=0.29, mid=0.33, cuff=0.34, chest=0.33, waist=0.34, hem_half=0.50, hem=0.42, vee=0.42, neck=0.085, gap=0.026, belt=0, bend=5e-4, open_front=True)
        coat = shell(v, EXTRA, DAMASK)
        fur = front_edges(v, TRIM, FUR, wide=0.075)
        stow(work, "coat", m, [beneath(shell(c, MAIN, SILK), coat, margin=0.10), coat] + collar(c, drop=0.34) + fur + [lapel(v)] + shoes(m))
    if any(do(n) for n in ("ruqun", "beizi", "robe_f", "vest_f", "rider_f")):
        women(work, fig("f"), do, shoes, boots)
    if do("jacket_f") or do("abbess") or do("lady"):
        f = fig("f")
        if do("jacket_f"):
            for name, stuff, cuff, mid, stuff2 in (("woman", COTTON, 0.20, 0.24, COTTON),):
                c = tcut(f, "jacket", span=0.76, arm=0.25, mid=mid, cuff=cuff, hem=0.72, hem_half=0.36, waist=0.31, belt=0, bend=1.1e-3, slit=0.86)
                k, sk = pleated(f)
                j = shell(c, MAIN, stuff)
                stow(work, name, f, [j, beneath(sk, j, deep=0.022, margin=0.05)] + collar(c, stuff=stuff2, wide=0.045) + tied(c) + shoes(f))
        if do("abbess"):
            c = tcut(f, "abbess", span=0.85, arm=0.27, mid=0.32, cuff=0.34, hem=0.225, hem_half=0.52, waist=0.31, bend=1.6e-3, belt=0.02)
            stow(work, "abbess", f, [shell(c, MAIN, COTTON)] + collar(c, stuff=COTTON, wide=0.06) + beads(f, c) + shoes(f))
        if do("lady"):
            c = tcut(f, "lady", span=0.95, arm=0.29, mid=0.42, cuff=0.40, hem=0.215, hem_half=0.56, waist=0.34, round_=True, belt=0.045, bend=2.0e-3)
            stow(work, "censor", f, [shell(c, MAIN, DAMASK)] + ring_collar(c, slot=MAIN) + hoop_belt(f, [c.trunk], f.waist + 0.015) + badge(c, size=0.235) + shoes(f))


def women(work, f, do, shoes, boots):
    """What her figure shows in: a skirt tied under the bust, a long robe
    drawn in at the waist, an open coat over a slim dress, a vest over jacket
    and skirt, and a coat to ride in."""
    slim = f.waist + 0.055      # the narrowest part of her, by the body itself

    def topped(skirt, top):
        """The skirt as what lies under it should see it, ending at its band."""
        q = join([skirt])
        q.edge = np.minimum(q.edge, np.maximum(top - q.uv[:, 1], 0))
        return q
    if do("ruqun") or do("beizi"):
        c = tcut(f, "short jacket", span=0.80, arm=0.24, mid=0.25, cuff=0.24, chest=0.285, waist=0.27, hem=0.92, hem_half=0.29, vee=0.150, neck=0.080, belt=0.004, belt_y=1.175, bend=1.1e-3)
        out_ = lambda q: (setattr(q, "at", f.out_of_body(q.at, 0.007)), q)[1]
        blouse = lambda: out_(beneath(shell(c, MAIN, SILK), topped(sk, 1.205), deep=0.010, margin=0.09))
        if do("ruqun"):
            k, sk = pleated(f, 0.150, hem_half=0.72, waist_half=0.33, top=1.205)
            stow(work, "ruqun", f, [blouse(), sk] + collar(c, wide=0.046, drop=0.255) + sash(f, [k.trunk], 1.180, tall=0.050, wraps=2, tails=0.66, tail_wide=0.034, knot=(0.0, 1.0)) + shoes(f))
        if do("beizi"):
            k, sk = pleated(f, 0.150, hem_half=0.56, waist_half=0.30, top=1.205)
            v = tcut(f, "open coat", span=0.715, arm=0.255, mid=0.25, cuff=0.24, chest=0.30, waist=0.30, hem_half=0.47, hem=0.30, vee=0.44, neck=0.122, gap=0.026, belt=0, bend=6e-4, open_front=True)
            coat = rimmed(shell(v, EXTRA, DAMASK))

            def slit(pieces):
                """Only as much of the belt as the open front shows."""
                for q in pieces:
                    c = q.at[q.index].mean(1)
                    q.index = q.index[(np.abs(c[:, 0]) < 0.034) & (c[:, 2] > 0)]
                return pieces

            # Its sleeves cover those of the jacket, of which only the breast shows.
            inner = armless(blouse(), coat, 3.0)
            inner.index = inner.index[np.abs(inner.uv[inner.index][:, :, 0]).max(1) < 0.185]
            stow(work, "beizi", f, [beneath(inner, coat, margin=0.07), beneath(drawn_in(sk, coat), coat, deep=0.026, margin=0.16, follow=(0.0, 0.05)), coat] + collar(c, wide=0.036, drop=0.245) + borders(v, TRIM, SILK, wide=0.036) + slit(sash(f, [k.trunk], 1.180, tall=0.038, wraps=2, tails=0.10, tail_wide=0.016, knot=(0.0, 1.0))) + shoes(f))
    if do("robe_f"):
        c = tcut(f, "long robe", span=0.735, arm=0.25, mid=0.27, cuff=0.31, chest=0.285, waist=0.265, hem=0.165, hem_half=0.56, vee=0.155, neck=0.080, belt=0.004, belt_y=slim, belt_h=0.030, bend=1.4e-3)
        stow(work, "robe_f", f, [shell(c, MAIN, DAMASK)] + collar(c, wide=0.056) + sash(f, [c.trunk], slim, tall=0.078, wraps=2, tails=0, stuff=SILK) + sash(f, [c.trunk], slim - 0.006, tall=0.020, slot=TRIM, wraps=1, tails=0.60, tail_wide=0.020, knot=(0.018, 1.0), thick=0.011) + shoes(f))
    if do("vest_f"):
        c = tcut(f, "jacket", span=0.77, arm=0.25, mid=0.24, cuff=0.20, hem=0.80, hem_half=0.33, chest=0.29, waist=0.28, belt=0.006, belt_y=slim, bend=1.1e-3)
        k, sk = pleated(f, 0.145, hem_half=0.60, waist_half=0.32)
        v = tcut(f, "long vest", sleeveless=True, arm=0.245, chest=0.300, waist=0.285, hem_half=0.42, hem=0.52, vee=0.37, neck=0.116, gap=0.024, belt=0, bend=4e-4, open_front=True)
        vest = shell(v, EXTRA, DAMASK)
        jacket = armless(beneath(shell(c, MAIN, COTTON), vest, margin=0.13), vest, 0.86, centre=0.10)
        stow(work, "vest_f", f, [jacket, beneath(drawn_in(sk, vest), vest, deep=0.030, margin=0.16, follow=(0.0, 0.05)), vest] + collar(c, wide=0.038, drop=0.245) + borders(v, TRIM, SILK, wide=0.027, lift=0.004) + shoes(f))
    if do("rider_f"):
        c = tcut(f, "riding coat", span=0.700, arm=0.235, mid=0.180, cuff=0.135, chest=0.285, waist=0.262, hem=0.50, hem_half=0.44, vee=0.135, neck=0.078, belt=0.004, belt_y=slim, belt_h=0.034, bend=1.0e-3)
        t, legs = trousers(f, bound=False, width=0.150)
        boot_in(legs[0], 0.315)
        legs[0].index = legs[0].index[(legs[0].at[legs[0].index][:, :, 1].min(1) < 0.66)]
        coat = strapped(shell(c, MAIN, DAMASK))
        guards = [vambrace(f, s, SHOE, LEATHER, gap=0.024) for s in "LR"]
        stow(work, "rider_f", f, [coat, beneath(legs[0], shell(c, MAIN, DAMASK), cut=False, deep=0.024, follow=(0.03, 0.34))] + collar(c, wide=0.046, stuff=SILK)
             + sash(f, [c.trunk], slim, tall=0.072, wraps=2, tails=0.40, tail_wide=0.045) + sash(f, [c.trunk], slim, tall=0.026, slot=SHOE, stuff=LEATHER, wraps=1, tails=0, thick=0.012) + boots(f, high=0.34) + guards)


def lapel(cut):
    """A fur collar over the shoulders and nape."""
    i, fig = cut.info, cut.fig
    nape = dense(i["nape"], 0.01)
    p, n = cut.place(nape, -1)
    c = np.array([0, i["top"], fig.pos["Neck"][2]])
    out_ = unit((p - c) * [1, 0, 1] + [0, -0.03, 0])
    rows = np.stack([p + out_ * h + np.array([0, v, 0]) for h, v in ((-0.004, 0.0), (0.004, 0.03), (0.022, 0.034), (0.055, 0.004), (0.075, -0.03), (0.07, -0.045))], 1)
    return facing(ribbon(fig.out_of_body(rows.reshape(-1, 3), 0.02).reshape(rows.shape), TRIM, FUR, lambda q: fig.trunk(q)), c)


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2:])
