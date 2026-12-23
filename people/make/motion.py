"""Every motion of the city's people, from captures and from hand-set keys.
  python3 people/make/motion.py WORK [clip ...]

Space: metres of the male figure, +Y up, +Z the way they face, +X their left.
Skirts, wide sleeves and cloaks are swung here, once, and baked with the rest,
so the engine only plays keys back."""
import json
import sys
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
from scipy.spatial.transform import Rotation as Q

from mocap import *
from out import write

Y, Z = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
KIDS = {b: [] for b in BONES}
for _b, _p in UP.items():
    if _p:
        KIDS[_p].append(_b)
FINGERS = [f"{s} Finger{f}{j}" for s in "LR" for f in range(5) for j in ("", "1", "2")]
CLOTH = ["Skirt LF", "Hem LF", "Skirt LB", "Hem LB", "Skirt RF", "Hem RF", "Skirt RB", "Hem RB", "Sleeve L", "Sleeve R", "Cuff L", "Cuff R", "Cloak 1", "Cloak 2"]


def under(b):
    out = [b]
    for k in KIDS[b]:
        out += under(k)
    return out


def ramp(t, a, b):
    x = np.clip((np.asarray(t, float) - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def keys(t, *kv):
    """Smooth path through (time, value) pairs."""
    k = np.array([p[0] for p in kv], float)
    v = np.array([p[1] for p in kv], float)
    return PchipInterpolator(k, v, axis=0)(np.clip(t, k[0], k[-1]))


def rot(v):
    v = np.asarray(v, float)
    return Q.from_rotvec(v.reshape(-1, 3)).as_matrix().reshape(v.shape[:-1] + (3, 3))


def between(a, b):
    a, b = np.broadcast_arrays(unit(np.asarray(a, float)), unit(np.asarray(b, float)))
    x = np.cross(a, b)
    s = np.linalg.norm(x, axis=-1, keepdims=True)
    ang = np.arctan2(s, (a * b).sum(-1, keepdims=True))
    return rot(np.where(s > 1e-9, x / np.maximum(s, 1e-9), [1.0, 0, 0]) * ang)


def frame(y, z):
    """The rotation that carries +Y to y and +Z near z."""
    y = unit(np.asarray(y, float))
    y, z = np.broadcast_arrays(y, np.asarray(z, float))
    x = unit(np.cross(y, z))
    return np.stack([x, y, np.cross(x, y)], -1)


class Actor:
    """A motion being worked on."""

    def __init__(self, st, turn, hip, fps=30.0):
        self.st, self.turn, self.hip, self.fps = st, turn.copy(), hip.copy(), fps
        self.n = len(turn)
        self.t = np.arange(self.n) / fps
        self.fingers = {"L": "relax", "R": "relax"}
        self.info = {}

    def copy(self):
        a = Actor(self.st, self.turn, self.hip, self.fps)
        a.fingers, a.info = dict(self.fingers), dict(self.info)
        return a

    @property
    def m(self):
        return self.turn, self.hip

    def at(self):
        return self.st.places(self.turn, self.hip)

    def swing(self, bone, r):
        """Turn a bone and all below it by a world rotation about its joint."""
        r = np.asarray(r)
        for b in under(bone):
            self.turn[:, AT[b]] = r @ self.turn[:, AT[b]]
        return self

    def lean(self, pitch=0.0, yaw=0.0, roll=0.0, bones=("Spine", "Spine1", "Spine2")):
        """Bend the back evenly. pitch forward, yaw to their left."""
        v = np.stack(np.broadcast_arrays(np.asarray(pitch, float), np.asarray(yaw, float), np.asarray(roll, float), np.zeros(self.n))[:3], -1) / len(bones)
        for b in bones:
            self.swing(b, rot(v))
        return self

    def nod(self, pitch=0.0, yaw=0.0, roll=0.0):
        return self.lean(pitch, yaw, roll, ("Neck", "Head"))

    def limb(self, a, b, c, goal, pole, end=None, weight=1.0):
        st = self.st
        p = self.at()
        i, j, k = AT[a], AT[b], AT[c]
        keep = self.turn[:, k].copy()
        goal = np.broadcast_to(np.asarray(goal, float), (self.n, 3))
        w = np.broadcast_to(np.asarray(weight, float), (self.n,))[:, None]
        goal = p[:, k] + (goal - p[:, k]) * w
        la, lb = np.linalg.norm(st.offset[j]), np.linalg.norm(st.offset[k])
        to = goal - p[:, i]
        d = np.clip(np.linalg.norm(to, axis=1), 0.12, (la + lb) * 0.996)[:, None]
        way = unit(to)
        now = unit(p[:, j] - p[:, i])
        pole = np.broadcast_to(np.asarray(pole, float), (self.n, 3))
        pole = now * (1 - w) + unit(pole) * w
        bend = unit(pole - (pole * way).sum(1, keepdims=True) * way)
        ca = np.clip((la * la + d * d - lb * lb) / (2 * la * d), -1, 1)
        mid = p[:, i] + way * la * ca + bend * la * np.sqrt(1 - ca * ca)
        self.swing(a, between(p[:, j] - p[:, i], mid - p[:, i]))
        p = self.at()
        self.swing(b, between(p[:, k] - p[:, j], p[:, i] + way * d - p[:, j]))
        self.turn[:, k] = keep
        if end is not None:
            e = np.broadcast_to(end, (self.n, 3, 3))
            r = Q.from_matrix(np.swapaxes(keep, -1, -2) @ e).as_rotvec() * w
            self.turn[:, k] = keep @ rot(r)
        for q in under(c)[1:]:
            self.turn[:, AT[q]] = self.turn[:, k]
        return self

    def arm(self, side, goal, pole=None, hand=None, weight=1.0):
        x = 1 if side == "L" else -1
        pole = np.array([0.55 * x, -0.8, -0.35]) if pole is None else pole
        if hand is not None:
            self.twist(side, hand, weight)
        self.limb(f"{side} UpperArm", f"{side} Forearm", f"{side} Hand", goal, pole, hand, weight)
        if hand is not None:
            self.spread(side, weight)
        return self

    def twist(self, side, hand, weight):
        pass

    def spread(self, side, weight):
        """Give half of the hand's roll about the forearm to the forearm."""
        st = self.st
        f, h = AT[f"{side} Forearm"], AT[f"{side} Hand"]
        axis = unit(st.offset[h])
        rel = np.swapaxes(self.turn[:, f], -1, -2) @ self.turn[:, h]
        q = Q.from_matrix(rel).as_quat()
        a = 2 * np.arctan2(q[:, :3] @ axis, q[:, 3])
        a = (a + np.pi) % (2 * np.pi) - np.pi
        self.turn[:, f] = self.turn[:, f] @ rot(axis * (a * 0.5 * np.broadcast_to(weight, (self.n,)))[:, None])

    def leg(self, side, goal, pole=None, foot=None, weight=1.0):
        x = 1 if side == "L" else -1
        self.limb(f"{side} Thigh", f"{side} Calf", f"{side} Foot", goal, np.array([0.12 * x, 0.1, 1.0]) if pole is None else pole, foot, weight)
        return self

    def plant(self, left, right, sink=0.0, pitch=(0, 0), yaw=(0.22, -0.22)):
        """Put the ankles at given x, z on the ground, hips lowered by sink."""
        up = self.st.pos[AT["L Foot"]][1]
        for s, g, p, w in (("L", left, pitch[0], yaw[0]), ("R", right, pitch[1], yaw[1])):
            g = np.asarray(g, float)
            q = np.broadcast_to(np.asarray(p, float), (self.n,))
            rise = up + np.where(q > 0, 0.135 * np.sin(q), -0.06 * np.sin(q)) + (g[..., 2] if g.shape[-1] > 2 else 0)
            g = np.stack(np.broadcast_arrays(g[..., 0], rise, g[..., 1]), -1)
            f = rot(np.stack(np.broadcast_arrays(np.asarray(p, float), np.asarray(w, float), np.zeros(self.n))[:3], -1))
            f = rot(np.array([0, 1.0, 0]) * np.broadcast_to(w, (self.n,))[:, None]) @ rot(np.array([1.0, 0, 0]) * np.broadcast_to(p, (self.n,))[:, None])
            self.leg(s, g, rot(np.array([0, w, 0])) @ np.array([0, 0.1, 1.0]) if np.ndim(w) == 0 else None, f)
        return self

    # ---- hands on things ------------------------------------------------
    def grip(self, side, at, axis, knuckles, weight=1.0, pole=None, fingers="fist"):
        """Close a hand round a bar through `at`. axis: the bar, toward the
        thumb. knuckles: the way the back of the fist leads, about the way the
        fingers would point if they were straight."""
        h = self.st.hand[side]
        r = frame(axis, knuckles) @ h["own"].T
        r = np.broadcast_to(r, (self.n, 3, 3))
        at = np.broadcast_to(np.asarray(at, float), (self.n, 3))
        self.arm(side, at - (r @ h["palm"][:, None])[..., 0], pole, r, weight)
        self.fingers[side] = fingers
        return self

    def carry(self, p, bone="Spine2"):
        """A point given in the neutral stand, carried along by a bone."""
        i = AT[bone]
        return self.at()[:, i] + (self.turn[:, i] @ (np.asarray(p, float) - self.st.pos[i])[:, None])[..., 0]

    def way(self, v, bone="Spine2"):
        return (self.turn[:, AT[bone]] @ np.asarray(v, float)[:, None])[..., 0]

    # ---- the ground -----------------------------------------------------
    def soles(self):
        p = self.at()
        low = []
        for s in "LR":
            f, t = AT[s + " Foot"], AT[s + " Toe0"]
            fp, tp = self.st.pos[f], self.st.pos[t]
            for b, q in ((f, [fp[0], 0, fp[2] - 0.055]), (f, [tp[0], 0, tp[2]]), (t, [tp[0], 0, tp[2]]), (t, [tp[0], 0, tp[2] + 0.055])):
                low.append(p[:, b, 1] + (self.turn[:, b] @ (np.array(q) - self.st.pos[b])[:, None])[:, 1, 0])
        return np.array(low)

    def ground(self, each=False, share=8):
        low = self.soles().min(0)
        self.hip[:, 1] -= low if each else np.percentile(low, share)
        return self

    def lie(self, frames=None):
        """Keep the body itself on top of the ground."""
        low = np.array([self.st.lowest(self.turn[f], self.hip[f]) for f in range(self.n)])
        self.hip[:, 1] -= np.where(low < 0, low, 0)
        if frames is not None:
            self.hip[:, 1] -= np.maximum(low, 0) * frames
        return self


class Player_(Stand):
    def __init__(self, work):
        super().__init__(work)
        r = self.rig
        local, root = standing(r, 0.0)
        w, p = r.world(local, root)
        at = lambda n: p[r.at[n]]
        self.hand = {}
        self.finger = {}
        for s, x in (("L", 1), ("R", -1)):
            wrist = at(s + " Hand")
            knuckle = [at(f"{s} Finger{k}") for k in range(5)]
            f = unit(knuckle[2] - wrist)
            thumb = unit(knuckle[1] - knuckle[4]); thumb = unit(thumb - f * (thumb @ f))
            palm = np.cross(thumb, f) * (1 if s == "L" else -1)
            # The palm looks at the thigh in the stand.
            if palm[0] * x > 0:
                palm = -palm
            self.hand[s] = {"own": frame(thumb, f), "palm": f * 0.083 + palm * 0.027, "f": f, "thumb": thumb, "side": palm}
        self.names = r.names
        b, h = r.part("body"), r.part("head")
        q = np.concatenate([b["at"], h["at"]]); bones = np.concatenate([b["bones"], h["bones"]]); wt = np.concatenate([b["weights"], h["weights"]])
        self.cloud = r.skin(q, bones, wt, local, root)
        def core(i):
            while r.names[i] not in AT:
                i = r.parents[i]
                if i < 0:
                    return 0
            return AT[r.names[i]]
        core = np.array([core(i) for i in range(len(r.names))])
        self.cb, self.cw = core[bones], wt
        self.faces = np.concatenate([b["index"], h["index"] + len(b["at"])])[:, ::-1]

    def flesh(self, turn, hip):
        p = self.places(turn[None], hip[None])[0]
        out = np.zeros_like(self.cloud)
        for k in range(self.cb.shape[1]):
            b = self.cb[:, k]
            out += self.cw[:, k:k + 1] * ((turn[b] @ (self.cloud - self.pos[b])[..., None])[..., 0] + p[b])
        return out

    def lowest(self, turn, hip):
        return self.flesh(turn, hip)[:, 1].min() + 0.0

    def curl(self, side, how):
        """Finger turns in the hand's own space: {bone: rotation vector}."""
        h = self.hand[side]
        k = np.cross(h["f"], h["side"])   # bends a finger toward the palm
        table = {
            "relax": ([12, 16, 10], [16, 20, 12], [20, 24, 14], [24, 26, 16], (0.15, 10)),
            "fist": ([62, 74, 40], [66, 78, 42], [68, 78, 42], [70, 76, 42], (0.75, 38)),
            "flat": ([2, 4, 2], [2, 4, 2], [3, 4, 2], [4, 5, 3], (0.05, 4)),
            "point": ([4, 6, 3], [66, 80, 46], [70, 80, 46], [72, 80, 46], (0.7, 40)),
            "trigger": ([28, 42, 22], [62, 74, 40], [66, 76, 42], [68, 74, 42], (0.65, 30)),
            "hook": ([48, 66, 30], [52, 68, 32], [54, 68, 32], [56, 66, 32], (0.25, 16)),
            "claw": ([24, 44, 26], [26, 46, 26], [28, 46, 26], [30, 46, 26], (0.25, 18)),
        }[how]
        out = {}
        for f in range(1, 5):
            for j, a in enumerate(table[f - 1]):
                out[f"{side} Finger{f}{['', '1', '2'][j]}"] = k * np.radians(a)
        inward, bend = table[4]
        # The thumb swings across the palm, then bends.
        across = np.cross(h["thumb"], h["side"])
        out[f"{side} Finger0"] = across * inward * 0.55 + h["f"] * (-0.35 * inward if side == "L" else 0.35 * inward)
        out[f"{side} Finger01"] = across * np.radians(bend) * 0.8
        out[f"{side} Finger02"] = across * np.radians(bend)
        return out


# ---- cloth swing ----------------------------------------------------------------
def pitch_of(d):
    """Forward angle of a hanging direction."""
    return np.arctan2(d[..., 2], -d[..., 1])


def cloth(a, looped, speed=0.0):
    """Turns of the skirt, hem, sleeve and cloak bones, each in its parent."""
    st, n = a.st, a.n
    turn, p = a.turn, a.at()
    I = lambda b: AT[b]
    pel = turn[:, I("Pelvis")]
    inv = np.swapaxes(pel, -1, -2)
    down = lambda b, c: (turn[:, I(b)] @ unit(st.offset[I(c)])[:, None])[..., 0]
    up = pel[:, 1, 1]                               # 1 upright, 0 lying down
    lying = 1 - np.clip((up - 0.30) / 0.35, 0, 1)
    grav = (inv @ np.array([0, -1.0, 0])[:, None])[..., 0]
    hang = pitch_of(grav)                         # what hangs free, in the pelvis
    side = np.arctan2(grav[:, 0], -grav[:, 1])
    legs = {}
    for s in "LR":
        t = (inv @ down(s + " Thigh", s + " Calf")[..., None])[..., 0]
        c = (inv @ down(s + " Calf", s + " Foot")[..., None])[..., 0]
        legs[s] = dict(pitch=pitch_of(t), out=np.arctan2(t[:, 0], np.hypot(t[:, 1], t[:, 2])), shin=pitch_of(c), shin_out=np.arctan2(c[:, 0], np.hypot(c[:, 1], c[:, 2])),
                       rest=pitch_of(unit(st.offset[I(s + " Calf")])), rest_out=np.arctan2(*unit(st.offset[I(s + " Calf")])[[0, 1]] * [1, -1]),
                       knee=p[:, I(s + " Calf"), 1])
    turns = 3 if looped else 1
    out = {b: np.zeros((n, 3)) for b in CLOTH}
    dt = 1.0 / a.fps
    drag = np.arctan2(0.05 * speed * speed, 9.8) * 2.0
    for s in "LR":
        o = "R" if s == "L" else "L"
        me, it = legs[s], legs[o]
        mp, op = me["pitch"] - me["rest"], it["pitch"] - it["rest"]
        both = np.minimum(mp, op)
        seat = np.clip((both - 0.7) / 0.5, 0, 1)
        for f in "FB":
            if f == "F":
                need = np.maximum(mp + 0.02, 0.55 * op + 0.02)
            else:
                need = np.minimum(mp - 0.02, 0.55 * op - 0.02)
                need = need * (1 - seat) + (mp - 0.12) * seat
            w = np.where(lying > 0.01, lying, 0)
            free = hang - drag
            y, v = float(free[0]), 0.0
            ys = np.zeros(n)
            for k in range(turns * n):
                i = k % n
                sag = free[i] * 0.55
                v += (-(y - sag) * 60.0 - v * 7.0) * dt
                y += v * dt
                lim = need[i] if seat[i] < 0.5 or f == "F" else need[i]
                if f == "F" and y < lim or f == "B" and (y > lim or seat[i] > 0.3):
                    v = 0.5 * v; y = lim
                ys[i] = y
            ys = ys * (1 - w) + (mp + (0.03 if f == "F" else -0.03)) * w
            wide = 0.75 * (me["out"] - me["rest_out"])
            out[f"Skirt {s}{f}"] = np.stack([-ys, np.zeros(n), wide], 1)
            # The hem hangs plumb unless the shin or the ground is in its way.
            y, v = float(hang[0]), 0.0
            hs = np.zeros(n)
            long_ = 0.40
            for k in range(turns * n):
                i = k % n
                v += (-(y - (hang[i] - drag * 1.6)) * 38.0 - v * 5.5) * dt - (ys[i] - ys[i - 1 if i else (n - 1 if looped else 0)]) * 0.35
                y += v * dt
                shin = me["shin"][i] - me["rest"]
                if f == "F" and y < shin + 0.02:
                    y = shin + 0.02; v *= 0.5
                if f == "B" and y > shin - 0.02:
                    y = shin - 0.02; v *= 0.5
                # Too close to the ground to hang: it folds back over the shin.
                h = me["knee"][i]
                if h < long_ and lying[i] < 0.3:
                    y = min(y, hang[i] - np.arccos(np.clip(h / long_, 0, 1))) if f == "B" or shin < -0.6 else max(y, hang[i] + 0.4 * np.arccos(np.clip(h / long_, 0, 1)))
                hs[i] = y
            hs = hs * (1 - w) + (me["shin"] - me["rest"]) * w
            out[f"Hem {s}{f}"] = np.stack([-(hs - ys), np.zeros(n), 0.6 * (me["shin_out"] - me["out"])], 1)
    for s, x in (("L", 1), ("R", -1)):
        axis = unit(st.offset[I(s + " Hand")])
        bag = unit(np.array([-x, 0, 0]) - axis * (np.array([-x, 0, 0]) @ axis))
        fore = turn[:, I(s + " Forearm")]
        g = (np.swapaxes(fore, -1, -2) @ np.array([0, -1.0, 0])[:, None])[..., 0]
        g = g - (g @ axis)[:, None] * axis
        size = np.linalg.norm(g, axis=1)
        ang = np.arctan2(np.cross(bag, g) @ axis, g @ bag) * np.clip((size - 0.12) / 0.45, 0, 1)
        ang = np.clip(ang, -1.9, 1.9)
        y, v = float(ang[0]), 0.0
        ys = np.zeros(n)
        for k in range(turns * n):
            i = k % n
            v += (-(y - ang[i]) * 90.0 - v * 11.0) * dt
            y += v * dt
            ys[i] = y
        out[f"Sleeve {s}"] = axis * ys[:, None]
        # Past the hand the cloth falls straight from the wrist.
        full = (np.swapaxes(fore, -1, -2) @ np.array([0, -1.0, 0])[:, None])[..., 0]
        drop = np.arccos(np.clip(full @ axis, -1, 1))
        about = unit(np.cross(axis, full) + 1e-9)
        out[f"Cuff {s}"] = Q.from_matrix(rot(about * (np.clip(drop, 0, 1.75) * (1 - 0.75 * lying))[:, None]) @ rot(axis * ys[:, None])).as_rotvec()
    back = turn[:, I("Spine2")]
    g = (np.swapaxes(back, -1, -2) @ np.array([0, -1.0, 0])[:, None])[..., 0]
    hang2 = pitch_of(g)
    heel = np.minimum(legs["L"]["pitch"], legs["R"]["pitch"])
    y, v = float(hang2[0]), 0.0
    c1, c2 = np.zeros(n), np.zeros(n)
    z, u = 0.0, 0.0
    for k in range(turns * n):
        i = k % n
        v += (-(y - min(hang2[i] - drag * 1.2, -0.02)) * 40.0 - v * 6.0) * dt
        y += v * dt
        if y > 0.0 and lying[i] < 0.3:
            y, v = 0.0, 0.0
        want = min(hang2[i] - drag * 2.2, heel[i] * 0.8)
        u += (-(z - want) * 26.0 - u * 4.0) * dt
        z += u * dt
        z = min(z, max(heel[i] * 0.9, -1.2) + 0.02) if lying[i] < 0.3 else 0.0
        c1[i] = y * (1 - lying[i]); c2[i] = (z - y) * (1 - lying[i])
    out["Cloak 1"] = np.stack([-c1, 0 * c1, 0 * c1], 1)
    out["Cloak 2"] = np.stack([-c2, 0 * c1, 0 * c1], 1)
    return out


# ---- the clips ------------------------------------------------------------------
class Book:
    def __init__(self, work):
        self.work = Path(work)
        self.st = Player_(work)
        self.clips = {}

    def box(self, name):
        m = rocketbox(self.work, self.st, name)
        return Actor(self.st, *m)

    def cap(self, take, a, b):
        return Actor(self.st, *face(cmu(self.work, self.st, take, a, b)))

    def feet(self, a, speed):
        """Pin the feet of a closed gait. While a ball of the foot bears the
        weight it goes back exactly as fast as the ground, with the lowest
        part of the sole on it; in between the correction fades across."""
        st, n = self.st, a.n
        step_ = np.array([0, 0, speed / a.fps])
        kept = {s: a.turn[:, AT[s + " Toe0"]].copy() for s in "LR"}
        p = a.at()
        low = a.soles().reshape(2, 4, n).min(1)
        plan = {}
        for k, s in enumerate("LR"):
            ball = p[:, AT[s + " Toe0"]]
            v = (np.roll(ball, -1, 0) - np.roll(ball, 1, 0)) / 2 + step_
            fast = np.linalg.norm(v[:, [0, 2]], axis=1) * a.fps
            still = gaussian_filter1d(fast, 0.7, mode="wrap") < max(0.42 * speed, 0.5)
            # The longest closed run of stillness is the time on this foot.
            best = (0, 0)
            for i in range(n):
                if still[i] and not still[i - 1]:
                    j = 0
                    while j < n and still[(i + j) % n]:
                        j += 1
                    best = max(best, (j, i))
            many, i = best
            if many < 3 or many >= n:
                return a
            run = (i + np.arange(many)) % n
            far = np.arange(many)[:, None] * step_
            spot = np.median(ball[run] + far, axis=0)
            fix = np.zeros((n, 3))
            fix[run] = spot - far - ball[run]
            fix[run, 1] = -low[k][run]
            rest = n - many
            t = ((np.arange(1, rest + 1)) / (rest + 1))[:, None]
            t = t * t * (3 - 2 * t)
            air = (i + many + np.arange(rest)) % n
            fix[air] = fix[run[-1]] * (1 - t) + fix[run[0]] * t
            fix[air, 1] = np.maximum(fix[air, 1], 0.004 - low[k][air])
            fix = gaussian_filter1d(fix, 0.6, axis=0, mode="wrap")
            bears = np.zeros(n); bears[run] = 1
            plan[s] = (fix, bears)
        # The hips take up what both feet ask for together.
        w = sum(b for _, b in plan.values())
        lift = sum(f[:, 1] * b for f, b in plan.values()) / np.maximum(w, 1)
        lift = gaussian_filter1d(lift, 1.5, mode="wrap") - 0.004
        ankles = {s: p[:, AT[s + " Foot"]] + plan[s][0] for s in "LR"}
        # And never stand higher than a leg can reach.
        a.hip[:, 1] += lift
        full = (np.linalg.norm(st.offset[AT["L Calf"]]) + np.linalg.norm(st.offset[AT["L Foot"]])) * 0.993
        q = a.at()
        over = np.zeros(n)
        for s in "LR":
            hip = q[:, AT[s + " Thigh"]]
            flat = np.linalg.norm((ankles[s] - hip)[:, [0, 2]], axis=1)
            reach = np.sqrt(np.maximum(full ** 2 - flat ** 2, 0))
            over = np.maximum(over, hip[:, 1] - ankles[s][:, 1] - reach)
        a.hip[:, 1] -= gaussian_filter1d(over, 1.0, mode="wrap")
        q = a.at()
        for s in "LR":
            knee = q[:, AT[s + " Calf"]] - (q[:, AT[s + " Thigh"]] + ankles[s]) / 2
            a.leg(s, ankles[s], unit(unit(knee) * 0.7 + a.way([0, 0, 1.0], "Pelvis") * 0.6))
            a.turn[:, AT[s + " Toe0"]] = kept[s]
        return a

    def put(self, name, a, loop_=False, speed=0.0, climb=0.0, **info):
        if speed > 0 and loop_:
            a = self.feet(a, speed)
        self.clips[name] = dict(actor=a, loop=loop_, speed=speed, climb=climb, **info)

    def still(self, seconds, base="m_idle_neutral_01"):
        """A quiet stand with breath in it, closed on itself."""
        a = self.box(base)
        n = int(seconds * 30)
        a = Actor(self.st, *resample(a.m, np.linspace(0, min(len(a.turn) - 1, n + 9), n + 10)))
        return Actor(self.st, *loop(a.m, 10))

    def gait(self, name):
        a = self.box(name)
        n = a.n - 1
        go = (a.hip[-1] - a.hip[0]) / (n / 30.0)
        go[1] = 0
        a.hip -= np.arange(a.n)[:, None] / 30.0 * go
        out = Actor(self.st, a.turn[:n], a.hip[:n] - a.hip[:n].mean(0) * [1, 0, 1])
        ang = -np.arctan2(go[0], go[2])
        if abs(ang) > 0.01:
            r = rot([0, ang, 0]); out.turn = r @ out.turn; out.hip = out.hip @ r.T
        return out.ground(), float(np.linalg.norm(go))

    def cycle(self, take, a, b, least, most):
        """The best closed stretch of a capture."""
        m = self.cap(take, a, b)
        l = to_local(m.turn)
        v = np.concatenate([l.reshape(m.n, -1), m.hip[:, 1:2] * 6], 1)
        dv = np.gradient(v, axis=0) * 6
        v = np.concatenate([v, dv], 1)
        best = (1e9, 0, 0)
        for i in range(0, m.n - int(least * 30)):
            for j in range(i + int(least * 30), min(i + int(most * 30), m.n)):
                e = np.linalg.norm(v[i] - v[j]) 
                if e < best[0]:
                    best = (e, i, j)
        _, i, j = best
        return m, i, j

    def everything(self):
        self.gaits()
        self.talk()
        self.guards()
        self.labour()
        self.acts()
        self.falls()

    # ---- walking and standing --------------------------------------------
    def gaits(self):
        for out, src in (("walk", "m_walk_neutral"), ("walk_slow", "m_walk_slow_01"), ("stroll", "m_walk_stroll_01"), ("walk_fast", "m_walk_fast_01"), ("walk_f", "f_walk_neutral"),
                         ("walk_slow_f", "f_walk_slow_01"), ("run", "m_run_neutral"), ("run_fast", "m_run_fast_01"), ("run_f", "f_run_neutral")):
            a, v = self.gait(src)
            self.put(out, a, True, v)
        # An old man's walk: slower, stooped, on bent knees, hands behind him.
        a, v = self.gait("m_walk_slow_01")
        a.lean(pitch=0.20); a.nod(pitch=-0.16)
        self.behind(a)
        self.put("walk_elder", a, True, v)
        for out, src, sec in (("idle", "m_idle_neutral_01", 6), ("idle_b", "m_idle_breathe_02", 6), ("idle_f", "f_idle_neutral_01", 6), ("idle_f2", "f_idle_breathe_01", 6)):
            self.put(out, self.still(sec, src).ground(), True)
        a = self.still(6, "m_idle_breathe_02"); a.lean(pitch=0.16); a.nod(pitch=-0.13); self.behind(a)
        self.put("idle_elder", a.ground(), True)
        a = self.still(6, "m_idle_breathe_02"); self.sleeves(a)
        self.put("idle_sleeves", a.ground(), True)
        a, v = self.gait("m_walk_stroll_01"); self.sleeves(a)
        self.put("walk_sleeves", a, True, v)
        a = self.still(6, "f_idle_breathe_01"); self.sleeves(a)
        self.put("idle_sleeves_f", a.ground(), True)
        a, v = self.gait("f_walk_slow_01"); self.sleeves(a)
        self.put("walk_sleeves_f", a, True, v)
        a = self.box("m_idle_look_around_03")
        self.put("look_around", self.fit(a, 3.0).ground(), False)
        a = self.box("m_idle_look_around_03"); a = Actor(self.st, *loop(resample(a.m, np.linspace(0, a.n - 1, min(a.n, 240))), 12))
        self.put("look_loop", a.ground(), True)
        # Crouched.
        a = Actor(self.st, *loop(self.box("m_crouch_idle").m, 10)).ground()
        self.put("crouch", a, True)
        m, i, j = self.cycle("136_09", 3.0, 9.4, 0.9, 1.7)
        seg = Actor(self.st, m.turn[i:j + 7], m.hip[i:j + 7])
        go = (m.hip[j] - m.hip[i]) / ((j - i) / 30); go[1] = 0
        seg.hip = seg.hip - np.arange(seg.n)[:, None] / 30 * go
        r = rot([0, -np.arctan2(go[0], go[2]), 0]); seg.turn, seg.hip = r @ seg.turn, seg.hip @ r.T
        seg = Actor(self.st, *loop(seg.m, 7)); seg.hip -= seg.hip.mean(0) * [1, 0, 1]
        seg.lean(pitch=-0.10); seg.nod(pitch=-0.35)
        for s, x in (("L", 1), ("R", -1)):
            seg.arm(s, seg.carry([x * 0.24, 1.10, 0.24]), [0.8 * x, -0.6, -0.4], weight=0.75)
        self.put("crouch_walk", seg.ground(), True, float(np.linalg.norm(go)))

    def behind(self, a):
        """Hands clasped in the small of the back."""
        for s, x in (("L", 1), ("R", -1)):
            c = a.carry([x * 0.035, 1.015 + (0.02 if x > 0 else 0), -0.185], "Pelvis")
            a.arm(s, c, [x * 0.9, -0.1, -0.7], frame(a.way([-x * 0.9, -0.3, 0.1], "Pelvis"), a.way([-x * 0.35, -0.9, 0], "Pelvis")) @ self.st.hand[s]["own"].T)

    def sleeves(self, a):
        """Hands folded into the opposite sleeve, before the belly."""
        for s, x in (("L", 1), ("R", -1)):
            c = a.carry([-x * 0.045, 1.105 + 0.018 * x, 0.205 + 0.016 * x])
            hand = frame(a.way([0.0, 1.0, 0.25]), a.way([-x * 1.0, -0.05, 0.12])) @ self.st.hand[s]["own"].T
            a.arm(s, c - a.way([-x * 0.07, 0, 0]), [x * 0.8, -0.75, 0.0], hand)
        a.nod(pitch=0.05)

    def fit(self, a, seconds, i=0, j=None):
        j = a.n - 1 if j is None else j
        n = int(round(seconds * 30)) + 1
        return Actor(self.st, *resample(a.m, np.linspace(i, j, n)))

    # ---- talk, sitting ------------------------------------------------------
    def talk(self):
        for out, src in (("talk", "m_gestic_talk_neutral_02"), ("talk_b", "m_gestic_talk_relaxed_02"), ("talk_angry", "m_gestic_talk_angry_01"), ("talk_f", "f_gestic_talk_neutral_01"), ("listen", "m_gestic_listen_neutral_02")):
            a = self.box(src)
            a.hip -= a.hip.mean(0) * [1, 0, 1]
            a = Actor(self.st, *loop(resample(a.m, np.arange(min(a.n, 260))), 12))
            self.put(out, a.ground(), True)
        for out, src in (("sit", "m_sit_chair_idle_neutral_01"), ("sit_f", "f_sit_chair_idle_neutral_01")):
            a = self.box(src)
            a = Actor(self.st, *loop(resample(a.m, np.arange(min(a.n, 200))), 12))
            o = a.hip.mean(0) * [1, 0, 1]
            a.hip -= o
            # A hand on each knee, back straight.
            for s, x in (("L", 1), ("R", -1)):
                p = a.at()
                k = p[:, AT[s + " Calf"]] * 0.62 + p[:, AT[s + " Thigh"]] * 0.38
                d = unit(p[:, AT[s + " Calf"]] - p[:, AT[s + " Thigh"]])
                a.arm(s, k + [x * 0.01, 0.105, 0] - d * 0.02, [x * 0.8, -0.35, -0.5], frame(np.array([-x * 1.0, 0.0, 0.1]), d + [0, -0.12, 0]) @ self.st.hand[s]["own"].T)
            self.put(out, a.ground(share=50), True)
        sit = self.clips["sit"]["actor"]
        self.seat = float(sit.hip[:, 1].mean() + self.st.pos[0][1])
        for out, src, sec in (("sit_down", "m_sit_down_chair_01", 1.5), ("stand_up", "m_sit_stand_up_chair_01", 1.4)):
            a = self.box(src)
            v = np.abs(np.gradient(a.hip[:, 1])) > 0.0012
            on = np.where(v)[0]
            a = self.fit(a, sec, max(on[0] - 5, 0), min(on[-1] + 6, a.n - 1))
            end = a.hip[-1 if out == "sit_down" else 0].copy()
            a.hip -= end * [1, 0, 1]
            ref = sit.hip[0]
            pose = (np.repeat(sit.turn[:1], a.n, 0), np.repeat(sit.hip[:1], a.n, 0))
            w = ramp(a.t, sec - 0.5, sec) if out == "sit_down" else 1 - ramp(a.t, 0, 0.5)
            a = Actor(self.st, *mix(a.m, pose, w))
            self.put(out, a.ground(share=30))
        # On both knees, sitting on the heels.
        a = self.still(6, "m_idle_breathe_02")
        a.turn[:] = np.eye(3); a.hip[:] = 0
        a.hip[:] = [0, -0.905 + 0.255, -0.06]
        a.lean(pitch=0.05 + 0.012 * np.sin(a.t / 6 * 2 * np.pi * 2))
        self.heels(a)
        for s, x in (("L", 1), ("R", -1)):
            c = a.carry([x * 0.012, 1.235, 0.205])
            a.arm(s, c - a.way([0, 0.085, -0.02]), [x * 0.9, -0.45, 0.05], frame(a.way([-x * 0.15, 0.35, 1.0]) * [1, 1, -1] * 1.0, a.way([0, 1.0, 0.25])) @ self.st.hand[s]["own"].T)
            a.fingers[s] = "flat"
        a.nod(pitch=0.28)
        self.put("kneel", a, True)

    def heels(self, a):
        for s, x in (("L", 1), ("R", -1)):
            a.leg(s, [x * 0.085, 0.075, -0.235], [x * 0.10, -0.25, 1.0], rot([2.45, 0, 0]))
            a.turn[:, AT[s + " Toe0"]] = a.turn[:, AT[s + " Foot"]] @ rot([-0.1, 0, 0])

    # ---- arms ---------------------------------------------------------------
    def guards(self):
        R, L = "R", "L"
        # At his post, the spear grounded beside him.
        a = self.still(6, "m_idle_breathe_02")
        a.plant([0.135, 0.02], [-0.135, -0.03], yaw=(0.35, -0.38))
        a.lean(pitch=-0.03)
        sway = 0.010 * np.sin(a.t / 6 * 2 * np.pi)
        at = np.stack([-0.335 + 0 * sway, 1.195 + 0 * sway, 0.175 + 0 * sway], 1)
        a.grip(R, at, np.stack([0.02 + sway, 1 + 0 * sway, -0.02 + 0 * sway], 1), [0.55, 0.0, 0.85], pole=[-0.75, -0.6, -0.4])
        a.grip(L, a.carry([0.215, 1.045, 0.115], "Pelvis"), [-0.25, 0.2, 1.0], [-0.4, -0.85, 0.2], pole=[0.95, -0.1, -0.35])
        self.put("guard", a.ground(), True, prop="spear", hand="R", slide=0.0)
        a, v = self.gait("m_walk_neutral")
        a.arm(L, a.carry([0.245, 0.93, 0.09]), weight=0.25)
        a.grip(R, a.carry([-0.215, 1.225, 0.225]), a.way([0.03, 1.0, 0.13]), a.way([0.45, 0.1, 0.9]), pole=[-0.8, -0.55, -0.45])
        self.put("walk_guard", a, True, v, prop="spear", hand="R", slide=-0.10)
        a, v = self.gait("m_run_neutral")
        self.level(a, low=True)
        self.put("run_spear", a, True, v, prop="spear", hand="R", slide=-0.35)
        # On guard with the spear levelled.
        a = self.still(4, "m_idle_breathe_02")
        self.engarde(a); self.level(a)
        self.put("level", a.ground(), True, prop="spear", hand="R", slide=-0.35)
        n = int(ACTS["thrust"] * 30) + 1
        a = self.still(2, "m_idle_breathe_02"); a = Actor(self.st, a.turn[:n], a.hip[:n])
        t = a.t / a.t[-1]
        push = keys(t, (0, 0), (0.22, -0.55), (0.40, 1.0), (0.50, 1.0), (1, 0))
        self.engarde(a, push); self.level(a, push=push)
        self.put("thrust", a, prop="spear", hand="R", slide=-0.35)
        # Crossbow or gun: held low, walked with, shouldered, loosed.
        a = self.still(5, "m_idle_breathe_02"); self.engarde(a, narrow=0.5); self.bow(a, 0.0)
        self.put("ready", a.ground(), True, prop="crossbow", hand="R", slide=0.0)
        for out, src in (("walk_ready", "m_walk_neutral"), ("run_ready", "m_run_neutral")):
            a, v = self.gait(src); self.bow(a, 0.0)
            self.put(out, a, True, v, prop="crossbow", hand="R", slide=0.0)
        a = self.still(4, "m_idle_breathe_02"); self.engarde(a, narrow=0.35); self.bow(a, 1.0)
        self.put("aim", a.ground(), True, prop="crossbow", hand="R", slide=0.0)
        n = int(ACTS["shoot"] * 30) + 1
        a = Actor(self.st, a.turn[:n], a.hip[:n])
        a = self.still(4, "m_idle_breathe_02"); a = Actor(self.st, a.turn[:n], a.hip[:n])
        self.engarde(a, narrow=0.35)
        t = a.t
        self.bow(a, 1.0, kick=np.where(t < 0.1, 0, np.exp(-(t - 0.1) / 0.09) * ramp(t, 0.1, 0.13)))
        self.put("shoot", a, prop="crossbow", hand="R", slide=0.0)
        # The sabre: out of the scabbard, then a falling cut.
        n = int(ACTS["draw"] * 30) + 1
        a = Actor(self.st, *[q[:n] for q in self.still(2).m]); t = a.t / a.t[-1]
        self.engarde(a, 0 * t, narrow=0.2 + 0.5 * t)
        a.lean(yaw=keys(t, (0, 0), (0.3, 0.45), (0.65, -0.1), (1, -0.15)))
        at = keys(t, (0, [-0.26, 0.92, 0.10]), (0.28, [0.17, 1.06, 0.20]), (0.38, [0.15, 1.10, 0.25]), (0.62, [-0.18, 1.30, 0.52]), (1, [-0.20, 1.16, 0.40]))
        ax = keys(t, (0, [-0.1, 0.2, 1.0]), (0.28, [0.10, 0.72, 0.65]), (0.38, [0.0, 0.70, 0.7]), (0.62, [-0.55, 0.65, 0.65]), (1, [0.12, 0.85, 0.55]))
        kn = keys(t, (0, [0, -1.0, 0.1]), (0.28, [0.85, -0.35, 0.3]), (0.38, [0.8, -0.3, 0.45]), (0.62, [0.1, 0.0, 1.0]), (1, [0.15, -0.4, 0.95]))
        a.grip(R, at, ax, kn, pole=[-0.8, -0.6, -0.2], weight=ramp(t, 0, 0.2))
        a.grip(L, a.carry([0.20, 1.02, 0.12], "Pelvis"), a.way([-0.1, 0.8, 0.6], "Pelvis"), a.way([-0.6, -0.4, 0.6], "Pelvis"), weight=ramp(t, 0, 0.2) * (1 - ramp(t, 0.5, 0.9)))
        self.put("draw", a, prop="sword", hand="R", slide=0.0)
        a = self.still(4, "m_idle_breathe_02"); self.engarde(a, narrow=0.7)
        a.grip(R, a.carry([-0.20, 1.16, 0.40]), a.way([0.12, 0.85, 0.55]), a.way([0.15, -0.4, 0.95]), pole=[-0.8, -0.6, -0.2])
        self.put("sword", a.ground(), True, prop="sword", hand="R", slide=0.0)
        n = int(ACTS["cut"] * 30) + 1
        a = Actor(self.st, *[q[:n] for q in self.still(2).m]); t = a.t / a.t[-1]
        self.engarde(a, keys(t, (0, 0), (0.25, -0.4), (0.5, 0.9), (0.62, 0.9), (1, 0)), narrow=0.7)
        a.lean(yaw=keys(t, (0, 0), (0.28, -0.5), (0.55, 0.55), (0.7, 0.5), (1, 0)), pitch=keys(t, (0, 0), (0.28, -0.12), (0.55, 0.28), (1, 0)))
        at = keys(t, (0, [-0.20, 1.16, 0.40]), (0.28, [-0.30, 1.68, 0.02]), (0.42, [-0.12, 1.55, 0.48]), (0.55, [0.16, 1.02, 0.55]), (0.68, [0.30, 0.86, 0.36]), (1, [-0.20, 1.16, 0.40]))
        ax = keys(t, (0, [0.12, 0.85, 0.55]), (0.28, [0.25, 0.50, -0.85]), (0.42, [-0.1, 0.85, 0.6]), (0.55, [0.25, -0.10, 1.0]), (0.68, [0.75, -0.45, 0.45]), (1, [0.12, 0.85, 0.55]))
        kn = keys(t, (0, [0.15, -0.4, 0.95]), (0.28, [0.0, 0.8, 0.5]), (0.42, [0.2, -0.3, 1.0]), (0.55, [0.6, -0.75, 0.0]), (0.68, [0.4, -0.8, -0.2]), (1, [0.15, -0.4, 0.95]))
        a.grip(R, at, ax, kn, pole=[-0.8, -0.5, -0.2])
        self.put("cut", a, prop="sword", hand="R", slide=0.0)

    def engarde(self, a, push=0.0, narrow=1.0):
        """Side on, left foot forward."""
        push = np.broadcast_to(np.asarray(push, float), (a.n,))
        narrow = np.broadcast_to(np.asarray(narrow, float), (a.n,))
        go = np.clip(push, 0, None)
        a.hip[:, 1] -= 0.055 * narrow + 0.075 * go
        a.hip[:, 2] += 0.17 * push * 0.8
        a.swing("Pelvis", rot(np.array([0, 1.0, 0]) * (-0.55 * narrow)[:, None]))
        lift = 0.07 * np.sin(np.pi * np.clip(go, 0, 1)) * (np.gradient(push) > 0.004)
        lf = np.stack([0.10 + 0 * push, 0.24 * narrow + 0.30 * go, lift], 1)
        rf = np.stack([-0.11 - 0.02 * narrow, -0.20 * narrow, 0 * push], 1)
        a.plant(lf, rf, pitch=(0, 0.35 * go), yaw=(0.05, -0.9 * float(narrow.mean())))
        a.nod(yaw=0.30 * narrow)

    def level(self, a, push=0.0, low=False):
        push = np.broadcast_to(np.asarray(push, float), (a.n,))[:, None]
        base = a.carry([-0.225, 1.06, 0.02]) if low else np.array([-0.215, 1.075, 0.03]) + a.hip * [0.5, 0.6, 1.0] + push * [0.03, 0.10, 0.34]
        ax = unit(np.array([0.26, 0.20, 1.0]) + push * [-0.12, 0.02, 0]) if not low else a.way([0.30, 0.34, 1.0])
        ax = np.broadcast_to(ax, (a.n, 3))
        a.lean(yaw=0.30 * push[:, 0], pitch=0.05 + 0.16 * np.clip(push[:, 0], 0, 1))
        a.grip("R", base, ax, np.array([0.5, -0.85, 0.05]), pole=[-0.75, 0.1, -0.7])
        a.grip("L", base + ax * 0.58, -ax * -1.0, np.array([-0.75, 0.45, 0.35]), pole=[0.6, -0.85, 0.0])

    def bow(self, a, up, kick=0.0):
        """Both hands on a stocked weapon. up 0: low across the body, 1: aimed."""
        kick = np.broadcast_to(np.asarray(kick, float), (a.n,))[:, None]
        if up > 0.5:
            a.lean(yaw=-0.10, pitch=0.06)
            g = np.broadcast_to(np.array([-0.085, 1.435, 0.265]) + a.hip.mean(0), (a.n, 3)) + kick * [0, 0.012, -0.045]
            muzzle = unit(np.array([0.02, 0.0, 1.0]) + kick * [0, 0.06, 0])
            upv = np.array([0, 1.0, 0])
            a.nod(pitch=0.16, roll=-0.22, yaw=-0.02)
        else:
            g = a.carry([-0.125, 1.115, 0.235])
            muzzle = a.way([0.52, -0.42, 0.80])
            upv = a.way([0.25, 0.85, 0.35])
        muzzle = np.broadcast_to(unit(muzzle), (a.n, 3))
        upv = unit(upv - (upv * muzzle).sum(-1, keepdims=True) * muzzle) if np.ndim(upv) > 1 else unit(upv - (muzzle @ upv)[:, None] * muzzle)
        grip = g - upv * 0.045 - muzzle * 0.028
        a.grip("R", grip, upv, muzzle, pole=[-0.85, -0.45, -0.1] if up > 0.5 else [-0.8, -0.5, -0.5], fingers="trigger")
        x = np.cross(upv, muzzle)
        fore = g + muzzle * 0.245 + upv * 0.004
        # The left palm lies under the stock.
        h = self.st.hand["L"]
        own = np.stack([h["f"], -h["side"], np.cross(h["f"], -h["side"])], -1)
        f = unit(-x * 0.65 + muzzle * 0.62 + upv * 0.25)
        dn = unit(-upv - f * (-upv * f).sum(-1, keepdims=True))
        want = np.stack([f, dn, np.cross(f, dn)], -1)
        r = want @ own.T
        a.arm("L", fore - (r @ h["palm"][:, None])[..., 0] - upv * 0.004, [0.45, -0.95, 0.0], r)
        a.fingers["L"] = "claw"

    # ---- work ---------------------------------------------------------------
    def labour(self):
        L, R = "L", "R"
        m, i, j = self.cycle("13_23", 2.0, 14.0, 5.0, 8.0)
        a = Actor(self.st, m.turn[i:j + 12], m.hip[i:j + 12]); a.hip -= a.hip.mean(0) * [1, 0, 1]
        a = Actor(self.st, *loop(smooth(a.m, 0.8), 12)).ground()
        f = np.arctan2(a.turn[:, 0, 0, 2], a.turn[:, 0, 2, 2]); r = rot([0, -np.arctan2(np.sin(f).mean(), np.cos(f).mean()), 0])
        a.turn, a.hip = r @ a.turn, a.hip @ r.T
        p = a.at()
        hi, lo = (L, R) if p[:, AT["L Hand"], 1].mean() > p[:, AT["R Hand"], 1].mean() else (R, L)
        top, low = p[:, AT[hi + " Hand"]], p[:, AT[lo + " Hand"]]
        ax = top - low
        ax = unit(ax * [1, 0.3, 1] + [0, 0.62, 0])
        base = low * 0.7 + (top - ax * 0.42) * 0.3
        base[:, 1] = np.clip(base[:, 1], 0.86, 1.02)
        # The head of the broom stays on the ground.
        base[:, 1] += -(base - ax * 0.955)[:, 1] + 0.012
        a.grip(lo, base, ax, unit(np.cross(ax, [1.0 if lo == "L" else -1.0, 0, 0])) * [1, 1, 1] * (1 if lo == "R" else -1), pole=[0.8 if lo == L else -0.8, -0.5, -0.4])
        a.grip(hi, base + ax * 0.44, ax, a.way([0, -0.2, 1.0]), pole=[0.9 if hi == L else -0.9, -0.2, -0.3])
        self.put("sweep", a, True, prop="broom", hand=lo, slide=0.0)
        # The shoulder pole rides on the left shoulder.
        for out, src in (("pole", None), ("walk_pole", "m_walk_neutral")):
            if src:
                a, v = self.gait(src)
                a.hip[:, 1] *= 1.25
            else:
                a, v = self.still(5, "m_idle_breathe_02"), 0.0
            a.lean(pitch=0.07, roll=0.04)
            a.grip(L, a.carry([0.165, 1.485, 0.34]), a.way([-0.35, 0.05, 1.0]), a.way([-0.6, 0.75, 0.1]), pole=[0.75, -0.6, 0.3], fingers="hook")
            a.nod(roll=-0.08, pitch=-0.03)
            self.put(out, a.ground(), True, v, prop="pole", hand="shoulder", slide=0.0)
        for out, src in (("basket", None), ("walk_basket", "m_walk_neutral"), ("walk_basket_f", "f_walk_neutral")):
            if src:
                a, v = self.gait(src)
            else:
                a, v = self.still(5, "m_idle_breathe_02"), 0.0
            a.lean(roll=-0.05)
            c = a.carry([-0.315, 0.775, 0.06])
            a.grip(R, c, a.way([0.25, 0.0, 1.0]), [0.0, -1.0, 0.0], pole=[-0.7, 0.0, -0.8], fingers="hook")
            self.put(out, a.ground(), True, v, prop="basket", hand="R", slide=0.0)
        for out, src in (("lantern", None), ("walk_lantern", "m_walk_slow_01"), ("walk_lantern_f", "f_walk_slow_01")):
            if src:
                a, v = self.gait(src)
            else:
                a, v = self.still(5, "m_idle_breathe_02"), 0.0
            a.grip(R, a.carry([-0.175, 1.13, 0.27]), a.way([0.05, 0.93, 0.32]), a.way([0.15, -0.35, 0.95]), pole=[-0.75, -0.65, -0.35])
            self.put(out, a.ground(), True, v, prop="lantern", hand="R", slide=0.0)
        # Someone over the shoulder.
        for out, src in (("haul", None), ("walk_haul", "m_walk_slow_01")):
            if src:
                a, v = self.gait(src)
            else:
                a, v = self.still(5, "m_idle_breathe_02"), 0.0
            a.lean(pitch=0.20, roll=0.07); a.hip[:, 1] -= 0.03
            a.nod(pitch=-0.12, roll=-0.12)
            a.arm(L, a.carry([0.155, 1.30, 0.30]), [0.85, -0.4, 0.2], frame(a.way([-0.8, 0.5, 0.2]), a.way([-0.45, -0.75, -0.45])) @ self.st.hand[L]["own"].T)
            a.fingers[L] = "claw"
            self.put(out, a.ground(), True, v)
        a = Actor(self.st, np.tile(np.eye(3), (60, 22, 1, 1)), np.zeros((60, 3)))
        t = np.sin(a.t / 2 * 2 * np.pi) * 0.02
        flip = lambda up, front: frame(np.array(up, float), np.array(front, float))
        chain_ = {"Pelvis": ([0, 0.10, -1.0], [0, -1.0, 0]), "Spine": ([0, -0.25, -1.0], [0, -1, 0.25]), "Spine1": ([0, -0.62, -0.8], [0, -0.8, 0.62]), "Spine2": ([0, -0.88, -0.5], [0, -0.5, 0.88]), "Neck": ([0, -0.95, -0.25], [0, -0.25, 0.95]), "Head": ([0, -0.98, 0.05], [0, 0.05, 0.98])}
        for b, (u, f) in chain_.items():
            for q in under(b):
                a.turn[:, AT[q]] = flip(u, f)
        for s, x in (("L", 1), ("R", -1)):
            # Her left is on his right now that she faces backward.
            for b, d in ((" Thigh", [-x * 0.10, -0.62, 0.80]), (" Calf", [-x * 0.03, -1.0, 0.10]), (" UpperArm", [-x * 0.22, -1.0, -0.10]), (" Forearm", [-x * 0.05, -1.0, 0.16])):
                i, kid = AT[s + b], {" Thigh": " Calf", " Calf": " Foot", " UpperArm": " Forearm", " Forearm": " Hand"}[b]
                a.swing(s + b, between((a.turn[:, i] @ self.st.offset[AT[s + kid]][:, None])[..., 0], np.array(d, float) + np.stack([0 * t, 0 * t, t * 2], 1)))
        a.swing("Head", rot(np.stack([0 * t, 0 * t, t * 2], 1)))
        a.hip[:] = np.array([0.175, 1.585, 0.045]) - self.st.pos[0]
        self.put("carried", a, True)
        a = self.box("m_work_mid"); a.hip -= a.hip.mean(0) * [1, 0, 1]
        a = Actor(self.st, *loop(resample(a.m, np.arange(min(a.n, 240))), 12))
        self.put("work", a.ground(), True)
        m = self.cap("143_28", 0.4, 4.0)
        a = Actor(self.st, *loop(resample(m.m, np.concatenate([np.arange(14, 84), np.arange(84, 14, -1)])), 8)); a.hip -= a.hip.mean(0) * [1, 0, 1]
        self.put("rummage", a.ground(), True)
        a = self.fit(m, ACTS["search"]); a.hip -= a.hip[0] * [1, 0, 1]
        b = self.still(2); k = min(b.n, a.n)
        t = a.t / a.t[-1]
        ends = (np.repeat(b.turn[:1], a.n, 0), np.repeat(b.hip[:1], a.n, 0))
        a.ground()
        self.put("search", Actor(self.st, *mix(ends, a.m, ramp(t, 0, 0.18) * (1 - ramp(t, 0.82, 1)))))
        # A ladder, rungs 0.30 apart, 0.32 ahead of the heels.
        n = 36
        a = Actor(self.st, np.tile(np.eye(3), (n, 22, 1, 1)), np.zeros((n, 3)))
        ph = np.arange(n) / n
        a.hip[:] = [0, 0.0, 0.0]
        a.hip[:, 2] = -0.03 - 0.03 * np.cos(4 * np.pi * ph)
        a.hip[:, 0] = 0.02 * np.sin(2 * np.pi * ph)
        a.lean(pitch=0.10, roll=0.05 * np.sin(2 * np.pi * ph))
        up = self.st.pos[AT["L Foot"]][1]
        for s, x, o in (("L", 1, 0.0), ("R", -1, 0.5)):
            q = (ph + o) % 1
            rise = 0.6 * (ramp(q, 0.0, 0.42) - q)   # climbs two rungs while the body climbs evenly
            z = 0.19 - 0.09 * np.sin(np.pi * np.clip(q / 0.42, 0, 1))
            a.leg(s, np.stack([np.full(n, x * 0.10), 0.05 + rise + up, z], 1), [x * 0.45, 0.2, 1.0], rot([-0.12, x * 0.1, 0]))
            q = (ph + o + 0.5) % 1
            rise = 0.6 * (ramp(q, 0.0, 0.36) - q)
            z = 0.335 - 0.06 * np.sin(np.pi * np.clip(q / 0.36, 0, 1))
            a.grip(s, np.stack([np.full(n, x * 0.20), 1.44 + rise, z], 1), [-x * 1.0, 0, 0], [0, 0.55, 0.8], pole=[x * 0.55, -0.9, -0.1], fingers="hook")
        a.nod(pitch=-0.35)
        self.put("ladder", a, True, 0.0, climb=0.6 / (n / 30))

    # ---- things done once ---------------------------------------------------
    def quiet(self, name):
        n = int(round(ACTS[name] * 30)) + 1
        a = self.still(4, "m_idle_neutral_01")
        a = Actor(self.st, *[q[:n] for q in a.m]).ground()
        return a, a.t / a.t[-1]

    def acts(self):
        L, R = "L", "R"
        own = lambda s: self.st.hand[s]["own"].T
        a, t = self.quiet("point")
        w = ramp(t, 0.0, 0.22) * (1 - ramp(t, 0.78, 1.0))
        a.lean(yaw=0.22 * w, pitch=0.07 * w)
        a.arm(R, a.carry([-0.24, 1.475, 0.0]) + np.array([0.06, 0.02, 0.565]) + np.stack([0 * t, 0.012 * np.sin(t * 18), 0 * t], 1), [-0.6, -0.8, 0.0], frame([0.45, 0.88, 0.0], [0.02, 0.02, 1.0]) @ own(R), w)
        a.fingers[R] = "point"
        self.put("point", a)
        a, t = self.quiet("shout")
        w = ramp(t, 0.0, 0.2) * (1 - ramp(t, 0.8, 1.0))
        a.lean(pitch=keys(t, (0, 0), (0.15, -0.10), (0.3, 0.16), (0.7, 0.12), (1, 0)))
        a.nod(pitch=-0.16 * w)
        p = a.at()[:, AT["Head"]]
        a.arm(L, p + a.way([0.105, 0.000, 0.085], "Head"), [0.8, -0.55, 0.1], frame(a.way([0.25, 0.3, 0.9], "Head"), a.way([-0.20, 0.95, 0.15], "Head")) @ own(L), w)
        a.arm(R, a.carry([-0.33, 1.10, 0.22]), [-0.8, -0.4, -0.4], weight=w * 0.7)
        a.fingers[L] = "flat"
        self.put("shout", a, mouth=1.0)
        # A bow with joined hands.
        a, t = self.quiet("bow")
        w = ramp(t, 0.0, 0.24) * (1 - ramp(t, 0.80, 1.0))
        b = ramp(t, 0.16, 0.46) * (1 - ramp(t, 0.60, 0.88))
        a.swing("Pelvis", rot(np.array([1.0, 0, 0]) * (0.30 * b)[:, None])); a.hip[:, 2] -= 0.085 * b
        a.plant([0.075, 0.0], [-0.075, 0.0], yaw=(0.15, -0.15))
        a.lean(pitch=0.55 * b); a.nod(pitch=0.30 * b)
        for s, x in (("L", 1), ("R", -1)):
            c = a.carry([x * 0.022, 1.335, 0.40 + 0.010 * x])
            a.arm(s, c - a.way([-x * 0.055, 0, 0.055]), [x * 0.9, -0.35, 0.1], frame(a.way([0, 1.0, 0.1]), a.way([-x * 0.75, 0.0, 0.6])) @ own(s), w)
        a.fingers[R] = "fist"; a.fingers[L] = "claw"
        self.put("bow", a)
        a, t = self.quiet("startle")
        w = keys(t, (0, 0), (0.2, 1), (0.55, 0.85), (1, 0))
        a.hip[:, 1] -= 0.045 * w; a.hip[:, 2] -= 0.05 * w
        a.plant([0.10, 0.04], [-0.10, -0.06])
        a.lean(pitch=-0.16 * w, yaw=0.18 * w); a.nod(pitch=0.10 * w)
        for s, x in (("L", 1), ("R", -1)):
            a.arm(s, a.carry([x * 0.20, 1.28, 0.28]), [x * 0.9, -0.5, 0], frame([-x * 0.4, 0.9, 0.1], [0.0, 0.75, 0.75]) @ own(s), w * 0.85)
            a.fingers[s] = "claw"
        self.put("startle", a)
        a, t = self.quiet("hit")
        w = keys(t, (0, 0), (0.18, 1), (0.5, 0.6), (1, 0))
        a.hip[:, 1] -= 0.04 * w; a.plant([0.10, 0.03], [-0.10, -0.03])
        a.lean(pitch=0.30 * w, yaw=-0.35 * w, roll=0.12 * w); a.nod(pitch=0.25 * w)
        a.arm(R, a.carry([0.02, 1.18, 0.17]), [-0.9, -0.4, 0], weight=w)
        self.put("hit", a)
        a, t = self.quiet("throw")
        w = keys(t, (0, 0), (0.30, 1), (0.62, 1), (1, 0))
        y = keys(t, (0, 0), (0.32, -0.65), (0.55, 0.40), (0.7, 0.35), (1, 0))
        a.hip[:, 2] += keys(t, (0, 0), (0.3, -0.06), (0.55, 0.12), (1, 0)); a.hip[:, 1] -= 0.04 * w
        a.plant(np.stack([0.10 + 0 * t, 0.26 * ramp(t, 0.25, 0.5) * (1 - ramp(t, 0.78, 1)), 0.05 * np.sin(np.pi * np.clip((t - 0.25) / 0.25, 0, 1))], 1), [-0.10, -0.05])
        a.lean(yaw=y, pitch=keys(t, (0, 0), (0.32, -0.12), (0.58, 0.22), (1, 0)))
        a.arm(R, keys(t, (0, [-0.27, 0.86, 0.05]), (0.32, [-0.40, 1.60, -0.18]), (0.46, [-0.27, 1.76, 0.25]), (0.56, [-0.14, 1.50, 0.58]), (0.72, [0.05, 1.05, 0.45]), (1, [-0.27, 0.86, 0.05])), [-0.9, 0.0, -0.4], weight=w)
        a.arm(L, a.carry([0.22, 1.32, 0.42]), [0.8, -0.6, 0], weight=0.7 * ramp(t, 0.05, 0.3) * (1 - ramp(t, 0.45, 0.7)))
        self.put("throw", a)
        a = self.fit(self.box("m_try_door_inwards"), 1.2)
        d = self.box("m_try_door_inwards"); f = np.linalg.norm(np.gradient(d.at()[:, AT["R Hand"]], axis=0), axis=1) + np.linalg.norm(np.gradient(d.at()[:, AT["L Hand"]], axis=0), axis=1)
        on = np.where(f > 0.012)[0]
        a = self.fit(d, 1.2, max(on[0] - 3, 0), min(on[0] + 62, d.n - 1))
        a = self.ends(a.ground()); self.put("door", a)
        c = self.cap("115_06", 0.2, 2.3)
        a = self.ends(self.fit(c, 1.4).ground(each=False)); self.put("pickup", a)
        # Up and over a wall: hands, knee, stand.
        n = int(ACTS["mantle"] * 30) + 1
        a = Actor(self.st, np.tile(np.eye(3), (n, 22, 1, 1)), np.zeros((n, 3))); t = a.t / a.t[-1]
        a.hip[:, 1] = keys(t, (0, -0.02), (0.15, -0.20), (0.45, -0.06), (0.62, -0.38), (0.8, -0.30), (1, 0)); a.hip[:, 2] = keys(t, (0, 0), (0.45, -0.05), (0.7, 0.02), (1, 0))
        a.lean(pitch=keys(t, (0, 0), (0.2, 0.1), (0.5, 0.75), (0.75, 0.55), (1, 0))); a.nod(pitch=keys(t, (0, 0), (0.2, -0.35), (0.6, -0.45), (1, 0)))
        up = self.st.pos[AT["L Foot"]][1]
        a.leg(L, keys(t, (0, [0.09, up, 0]), (0.2, [0.09, up, 0.02]), (0.42, [0.10, 0.05 + up, -0.12]), (0.62, [0.10, up + 0.05, 0.10]), (0.75, [0.09, up, 0.06]), (1, [0.09, up, 0])), foot=rot(np.array([1.0, 0, 0]) * keys(t, (0, 0), (0.4, 0.6), (0.7, 0), (1, 0))[:, None]))
        a.leg(R, keys(t, (0, [-0.09, up, 0]), (0.2, [-0.09, up, -0.02]), (0.45, [-0.10, up + 0.30, 0.12]), (0.62, [-0.10, up + 0.02, 0.22]), (0.85, [-0.09, up, 0.06]), (1, [-0.09, up, 0])))
        for s, x in (("L", 1), ("R", -1)):
            a.arm(s, keys(t, (0, [x * 0.27, 0.86, 0.05]), (0.16, [x * 0.22, 1.72, 0.34]), (0.30, [x * 0.22, 1.42, 0.36]), (0.50, [x * 0.24, 0.72, 0.30]), (0.68, [x * 0.24, 0.42, 0.28]), (1, [x * 0.27, 0.86, 0.05])), [x * 0.9, 0.0, -0.7], frame([-x * 1.0, 0.0, 0.1], [0, -0.05, 1.0]) @ own(s), ramp(t, 0, 0.12) * (1 - ramp(t, 0.75, 0.98)))
            a.fingers[s] = "flat"
        self.put("mantle", a)
        self.pair()

    def ends(self, a, share=0.16):
        """Ease a capture out of and back into the plain stand."""
        a.hip -= a.hip[0] * [1, 0, 1]
        s = self.clips["idle"]["actor"]
        t = a.t / a.t[-1]
        q = (np.repeat(s.turn[:1], a.n, 0), np.repeat(s.hip[:1], a.n, 0))
        return Actor(self.st, *mix(q, a.m, ramp(t, 0, share) * (1 - ramp(t, 1 - share, 1))))

    def pair(self):
        """Taken from behind. The one taken stands 0.42 m ahead, both facing
        the same way."""
        L, R = "L", "R"
        own = lambda s: self.st.hand[s]["own"].T
        gap = np.array([0, 0, 0.42])
        ASIDE = 1.0  # the heads part: his to one side, the other to the other
        n = int(ACTS["grabbed"] * 30) + 1
        a = Actor(self.st, *[q[:n] for q in self.still(4).m]).ground(); t = a.t / a.t[-1]
        sink = keys(t, (0, 0), (0.12, 0.0), (0.45, -0.14), (0.62, -0.30), (0.82, -0.62), (1, -0.80))
        back = keys(t, (0, 0), (0.12, 0.02), (0.30, -0.07), (0.62, -0.10), (0.85, -0.06), (1, -0.02))
        a.hip[:, 1] += sink; a.hip[:, 2] += back
        arch = keys(t, (0, 0), (0.10, -0.05), (0.25, -0.20), (0.55, -0.12), (0.75, 0.05), (1, 0.12))
        a.swing("Pelvis", rot(np.array([1.0, 0, 0]) * keys(t, (0, 0), (0.25, -0.13), (0.60, -0.24), (0.85, -0.42), (1, -0.55))[:, None]))
        kick = np.sin(t * 34) * ramp(t, 0.15, 0.25) * (1 - ramp(t, 0.45, 0.62))
        a.plant(np.stack([0.10 + 0.03 * kick, 0.02 + 0.30 * ramp(t, 0.4, 0.95) + 0.06 * kick, 0.04 * np.abs(kick)], 1), np.stack([-0.10 + 0.02 * kick, 0.0 + 0.38 * ramp(t, 0.45, 0.95) - 0.07 * kick, 0.03 * np.abs(kick)], 1), pitch=(-0.25 * ramp(t, 0.5, 0.9), -0.3 * ramp(t, 0.5, 0.9)))
        a.lean(pitch=arch, yaw=0.10 * kick)
        limp = ramp(t, 0.52, 0.72)
        a.nod(pitch=keys(t, (0, 0), (0.14, -0.24), (0.5, -0.20), (0.68, 0.25), (1, 0.55)), roll=ASIDE * 0.22 * ramp(t, 0.06, 0.2) + ASIDE * 0.10 * limp, yaw=0.12 * kick)
        neck = a.at()[:, AT["Neck"]]
        for s, x in (("L", 1), ("R", -1)):
            w = ramp(t, 0.10, 0.24) * (1 - limp)
            a.arm(s, neck + np.stack([x * 0.075 + 0.01 * kick, 0.00 + 0.012 * kick * x, 0.165 + 0 * t], 1), [x * 0.95, -0.3, 0.15], frame([-x * 0.5, 0.2, 0.7], [-x * 0.35, 0.85, -0.45]) @ own(s), w)
            hang = a.carry([x * 0.30, 1.0, -0.02]); hang[:, 1] = np.maximum(hang[:, 1] - 0.10, 0.06)
            a.arm(s, hang, [x * 0.7, -0.3, -0.6], weight=limp)
            a.fingers[s] = "claw"
        self.put("grabbed", a.lie())
        v = a
        a = Actor(self.st, *[q[:n] for q in self.still(4).m]).ground()
        a.hip[:, 1] += sink * 0.62; a.hip[:, 2] += keys(t, (0, 0.05), (0.12, 0.08), (0.35, 0.0), (0.65, -0.05), (1, -0.05))
        a.lean(pitch=keys(t, (0, 0), (0.15, 0.10), (0.35, -0.10), (0.65, 0.10), (1, 0.40)), roll=-ASIDE * 0.10 * ramp(t, 0.06, 0.2))
        a.nod(pitch=0.10, yaw=0.15 * ramp(t, 0.1, 0.25) * (1 - ramp(t, 0.7, 0.95)), roll=-ASIDE * 0.16 * ramp(t, 0.06, 0.2))
        vp = v.at() + gap
        # Two bodies are not in one place: the one behind gives way.
        skull = lambda q, at: at[:, AT["Head"]] + (q.turn[:, AT["Head"]] @ np.array([0, 0.085, 0.02])[:, None])[..., 0]
        ap = a.at(); need = np.zeros(n)
        for mine, his, far in ((skull(a, ap), skull(v, vp), 0.25), (ap[:, AT["Neck"]], skull(v, vp), 0.25), (ap[:, AT["Spine2"]], skull(v, vp), 0.27), (ap[:, AT["Spine2"]], vp[:, AT["Spine2"]], 0.29), (ap[:, AT["Spine1"]], vp[:, AT["Spine1"]], 0.28), (ap[:, AT["Spine2"]], vp[:, AT["Neck"]], 0.27), (ap[:, AT["Spine1"]], vp[:, AT["Spine2"]], 0.28)):
            d = his - mine
            need = np.maximum(need, np.sqrt(np.maximum(far ** 2 - d[:, 0] ** 2 - d[:, 1] ** 2, 0)) - d[:, 2])
        need = gaussian_filter1d(maximum_filter1d(need, 7, mode="nearest"), 2.5, mode="nearest")
        a.hip[:, 2] -= need
        early, late = need[int(n * 0.35)], need[int(n * 0.75)]
        a.plant(np.stack([0.13 + 0 * t, -late * ramp(t, 0.3, 0.55) + 0.16 * (1 - ramp(t, 0.3, 0.55)) + 0.20 * ramp(t, 0.6, 0.8), 0.04 * np.sin(np.pi * np.clip((t - 0.3) / 0.25, 0, 1))], 1), np.stack([-0.13 + 0 * t, -0.16 - early * ramp(t, 0.08, 0.28) - (0.16 + late - early) * ramp(t, 0.55, 0.85), 0.05 * np.sin(np.pi * np.clip((t - 0.08) / 0.2, 0, 1))], 1), pitch=(0, 0.75 * ramp(t, 0.55, 0.9)))
        throat = vp[:, AT["Neck"]] + (v.turn[:, AT["Neck"]] @ np.array([0.115, 0.012, 0.085])[:, None])[..., 0]
        hold = ramp(t, 0.02, 0.13) * (1 - ramp(t, 0.90, 1.0))
        a.arm(R, throat, [-0.75, -0.65, 0.35], frame([-0.1, 0.95, 0.2], [0.95, 0.05, -0.30]) @ own(R), hold)
        skull = vp[:, AT["Head"]] + (v.turn[:, AT["Head"]] @ np.array([0.06, 0.05, -0.135])[:, None])[..., 0]
        a.arm(L, skull, [0.9, -0.5, 0.0], frame([-0.6, 0.6, 0.3], [-0.25, 0.75, 0.6]) @ own(L), ramp(t, 0.08, 0.22) * (1 - ramp(t, 0.80, 0.95)))
        a.fingers[R] = "claw"; a.fingers[L] = "claw"
        self.put("grab", a)

    # ---- falls ----------------------------------------------------------------
    def mirror(self, a):
        """Left for right."""
        s = np.diag([-1.0, 1, 1])
        order = [AT[("R" + b[1:]) if b[0] == "L" and b[1] == " " else ("L" + b[1:]) if b[0] == "R" and b[1] == " " else b] for b in BONES]
        out = Actor(self.st, s @ a.turn[:, order] @ s, a.hip * [-1, 1, 1], a.fps)
        out.fingers = {"L": a.fingers["R"], "R": a.fingers["L"]}
        return out

    def falls(self):
        """Shot. The body goes slack at once: knees first, then all of it."""
        s = self.clips["idle"]["actor"]
        start = lambda n: (np.repeat(s.turn[:1], n, 0), np.repeat(s.hip[:1], n, 0))
        c = self.cap("90_18", 0.75, 3.2)
        low = np.where(c.hip[:, 1] < c.hip[0, 1] - 0.05)[0][0]
        c = Actor(self.st, c.turn[max(low - 4, 0):], c.hip[max(low - 4, 0):])
        c.hip -= c.hip[0] * [1, 0, 1]
        n = min(c.n, 54)
        c = Actor(self.st, c.turn[:n], c.hip[:n])
        # Slack arms, and the head last.
        c = Actor(self.st, *mix(start(n), c.m, ramp(c.t, 0, 0.22)))
        c.hip[:, 1] -= 0.02
        t = c.t
        fold = keys(t, (0, 0), (0.14, 0.22), (0.35, 0.10), (0.6, 0), (2, 0))
        c.lean(pitch=fold); c.nod(pitch=0.5 * fold + 0.25 * np.exp(-((t - 0.62) / 0.12) ** 2))
        for side, x in (("L", 1), ("R", -1)):
            g = c.carry([x * (0.42 if x > 0 else 0.30), 1.08 if x > 0 else 0.98, 0.02]); g[:, 1] = np.maximum(g[:, 1], 0.05)
            c.arm(side, g, [x * 0.8, 0.2, -0.3], weight=ramp(t, 0.35, 0.8))
        self.put("fall_back", self.rest(c))
        # Forward: onto the knees, then the face.
        n = 60
        a = Actor(self.st, *start(n)); t = a.t
        a.hip[:, 1] += keys(t, (0, 0), (0.12, -0.10), (0.36, -0.46), (0.52, -0.54), (0.85, -0.80), (0.95, -0.785), (2, -0.79))
        a.hip[:, 2] += keys(t, (0, 0), (0.12, 0.03), (0.36, 0.12), (0.55, 0.22), (0.85, 0.50), (2, 0.54))
        tip = keys(t, (0, 0), (0.12, 0.05), (0.36, 0.12), (0.52, 0.45), (0.80, 1.45), (0.90, 1.55), (2, 1.55))
        a.swing("Pelvis", rot(np.stack([tip, 0.35 * ramp(t, 0.3, 0.9), 0 * t], 1)))
        a.lean(pitch=keys(t, (0, 0), (0.12, 0.25), (0.36, 0.30), (0.6, 0.15), (0.85, -0.10), (2, -0.02)), yaw=0.25 * ramp(t, 0.2, 0.9))
        a.nod(pitch=keys(t, (0, 0), (0.12, 0.3), (0.5, 0.45), (0.85, -0.15), (2, -0.05)), yaw=0.75 * ramp(t, 0.5, 0.88))
        knee = keys(t, (0, 0), (0.12, 0.25), (0.36, 1.35), (0.55, 1.45), (0.9, 0.30), (1.1, 0.12), (2, 0.12))
        for side, x in (("L", 1), ("R", -1)):
            a.swing(side + " Thigh", rot(np.stack([-tip * 0.0 - keys(t, (0, 0), (0.12, 0.15), (0.36, 0.42), (0.55, 0.35), (0.9, 0.0), (2, 0.0)) * (1.0 if x > 0 else 0.85), 0 * t, x * 0.12 * ramp(t, 0.4, 0.9)], 1)))
            a.swing(side + " Calf", rot(np.array([1.0, 0, 0]) * (knee * (1.0 if x > 0 else 1.1))[:, None]))
            a.swing(side + " Foot", rot(np.array([1.0, 0, 0]) * (0.9 * ramp(t, 0.2, 0.4))[:, None]))
            g = a.carry([x * 0.33, 1.52 if x > 0 else 0.98, 0.06 if x > 0 else -0.02])
            loose = a.carry([x * 0.27, 1.02, 0.14]); loose[:, 1] = np.maximum(loose[:, 1], 0.05)
            g[:, 1] = np.maximum(g[:, 1], 0.05)
            a.arm(side, loose * (1 - ramp(t, 0.55, 0.9))[:, None] + g * ramp(t, 0.55, 0.9)[:, None], [x * 0.9, 0.1, -0.2], weight=ramp(t, 0.05, 0.3))
        self.put("fall_front", self.rest(a, each=True))
        # Sideways: a twist as the legs fold, down on the hip and shoulder.
        a = Actor(self.st, *start(n))
        a.hip[:, 1] += keys(t, (0, 0), (0.12, -0.06), (0.40, -0.42), (0.62, -0.72), (0.75, -0.76), (2, -0.76))
        a.hip[:, 0] += keys(t, (0, 0), (0.40, 0.16), (0.70, 0.40), (2, 0.43))
        roll = keys(t, (0, 0), (0.12, -0.10), (0.40, -0.50), (0.68, -1.35), (0.80, -1.42), (2, -1.40))
        a.swing("Pelvis", rot(np.stack([0.15 * ramp(t, 0.1, 0.5), 0 * t, roll], 1)))
        a.lean(roll=keys(t, (0, 0), (0.15, -0.25), (0.45, 0.10), (0.80, -0.08), (2, -0.05)), pitch=0.30 * ramp(t, 0.05, 0.4), yaw=-0.25 * ramp(t, 0.3, 0.9))
        a.nod(roll=keys(t, (0, 0), (0.15, 0.3), (0.55, 0.35), (0.85, -0.30), (2, -0.25)), pitch=0.25 * ramp(t, 0.05, 0.3))
        for side, x in (("L", 1), ("R", -1)):
            f = np.array([-1.0, 0, 0])
            hipbend = keys(t, (0, 0), (0.40, 0.75), (0.8, 0.60 if x > 0 else 0.25), (2, 0.60 if x > 0 else 0.25))
            kneebend = keys(t, (0, 0), (0.40, 1.35), (0.8, 1.1 if x > 0 else 0.45), (2, 1.1 if x > 0 else 0.45))
            ax = (a.turn[:, 0] @ f[:, None])[..., 0]
            a.swing(side + " Thigh", rot(ax * hipbend[:, None]))
            a.swing(side + " Calf", rot(-ax * kneebend[:, None]))
            g = a.carry([x * 0.16, 1.28, 0.42] if x > 0 else [-0.10, 1.05, 0.30]); g[:, 1] = np.maximum(g[:, 1], 0.05)
            a.arm(side, g, a.way([x * 0.8, -0.5, -0.2]), weight=ramp(t, 0.2, 0.7))
        a = self.rest(a, each=True)
        self.put("fall_left", a)
        self.put("fall_right", self.mirror(a))
        self.put("fall_back_b", self.mirror(self.clips["fall_back"]["actor"]))
        self.put("fall_front_b", self.mirror(self.clips["fall_front"]["actor"]))

    def rest(self, a, each=False):
        """Down on the ground without sinking through it or floating."""
        low = np.array([self.st.lowest(a.turn[f], a.hip[f]) for f in range(a.n)])
        down = ramp(a.t, 0.55, 0.95)
        fix = np.where(low < 0, -low, 0) * (1 - down) - low * down
        from scipy.ndimage import gaussian_filter1d as g
        a.hip[:, 1] += g(fix, 0.8, mode="nearest")
        for f in range(a.n):       # flat hands and feet do not stand on edge
            pass
        return a


ACTS = {"thrust": 1.1, "shoot": 0.9, "draw": 0.8, "cut": 0.9, "point": 1.6, "shout": 1.6, "look_around": 3.0, "grab": 2.2, "grabbed": 2.2, "mantle": 1.3, "door": 1.2, "pickup": 1.4,
        "search": 2.8, "throw": 1.0, "bow": 1.8, "startle": 0.7, "sit_down": 1.5, "stand_up": 1.4, "hit": 0.6}


def quats(turn):
    q = Q.from_matrix(turn.reshape(-1, 3, 3)).as_quat().reshape(turn.shape[:-2] + (4,))
    for f in range(1, len(q)):
        q[f][(q[f] * q[f - 1]).sum(-1) < 0] *= -1
    return q


def main():
    work = sys.argv[1]
    book = Book(work)
    book.everything()
    for n, c in book.clips.items():
        a = c["actor"]
        local = to_local(a.turn)
        cl = cloth(a, c["loop"], c["speed"])
        extra = np.stack([Q.from_rotvec(cl[b]).as_matrix() for b in CLOTH], 1)
        turn = np.concatenate([local, extra], 1)
        hip = a.st.pos[0] + a.hip
        fingers = np.stack([Q.from_rotvec(v).as_quat() for s in "LR" for b, v in sorted(a.st.curl(s, a.fingers[s]).items())])
        names = [b for s in "LR" for b, v in sorted(a.st.curl(s, a.fingers[s]).items())]
        if c["loop"]:
            turn, hip = np.concatenate([turn, turn[:1]]), np.concatenate([hip, hip[:1]])
        assert np.isfinite(turn).all() and np.isfinite(hip).all(), n
        info = {k: v for k, v in c.items() if k != "actor"}
        write(Path(work) / "motion" / n, {"bones": BONES + CLOTH, "fingers": names, "fps": a.fps, "length": (len(turn) - 1) / a.fps, **info}, turn=quats(turn), hip=hip, finger=fingers)
        print(f"{n:16s} {len(turn):4d} frames  {c['speed']:.2f} m/s  sole {a.soles().min():+.3f}", flush=True)
    h = book.st.hand
    (Path(work) / "motion" / "hands.json").write_text(json.dumps({s: {k: np.asarray(v).tolist() for k, v in h[s].items()} for s in "LR"} | {"seat": book.seat, "pelvis": book.st.pos[0].tolist()}))
    import pickle
    pickle.dump({n: (c["actor"].turn, c["actor"].hip) for n, c in book.clips.items()}, open(Path(work) / "motion.pkl", "wb"))


if __name__ == "__main__":
    main()
