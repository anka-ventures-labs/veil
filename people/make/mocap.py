"""Captured motion as world turns away from the neutral stand.

A motion is (turn, hip): turn[f, b] carries bone b from where it is in the
neutral stand to where it is in frame f, in the world; hip[f] is how far the
pelvis has moved, in metres of the male figure. That form does not care whose
skeleton it came from, nor whose it goes to."""
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation as Q
from scipy.spatial.transform import Slerp

from raw import Raw, chain, square
from rig import Rig, standing, unit

BONES = ["Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head"] + [f"{s} {b}" for s in "LR" for b in ("Clavicle", "UpperArm", "Forearm", "Hand", "Thigh", "Calf", "Foot", "Toe0")]
AT = {b: i for i, b in enumerate(BONES)}
UP = {"Pelvis": None, "Spine": "Pelvis", "Spine1": "Spine", "Spine2": "Spine1", "Neck": "Spine2", "Head": "Neck"}
for _s in "LR":
    UP.update({_s + " Clavicle": "Spine2", _s + " UpperArm": _s + " Clavicle", _s + " Forearm": _s + " UpperArm", _s + " Hand": _s + " Forearm",
               _s + " Thigh": "Pelvis", _s + " Calf": _s + " Thigh", _s + " Foot": _s + " Calf", _s + " Toe0": _s + " Foot"})
PARENT = [AT[UP[b]] if UP[b] else -1 for b in BONES]
CMU = {"Hips": "Pelvis", "LowerBack": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Neck1": "Neck", "Head": "Head"}
for _a, _s in (("Left", "L"), ("Right", "R")):
    CMU.update({_a + "Shoulder": _s + " Clavicle", _a + "Arm": _s + " UpperArm", _a + "ForeArm": _s + " Forearm", _a + "Hand": _s + " Hand",
                _a + "UpLeg": _s + " Thigh", _a + "Leg": _s + " Calf", _a + "Foot": _s + " Foot", _a + "ToeBase": _s + " Toe0"})


class Stand:
    """The neutral stand of the male: where bones are, and how they lie."""

    def __init__(self, work):
        self.rig = Rig(Path(work) / "raw" / "Sports_Male_01")
        local, root = standing(self.rig, 0.0)
        r, p = self.rig.world(local, root)
        self.rot = np.stack([r[self.rig.at[b]] for b in BONES])
        self.pos = np.stack([p[self.rig.at[b]] for b in BONES])
        local, root = standing(self.rig, 1.0)
        r, _ = self.rig.world(local, root)
        tee = np.stack([r[self.rig.at[b]] for b in BONES])
        self.tee = tee @ np.swapaxes(self.rot, -1, -2)
        self.offset = np.stack([self.pos[i] - self.pos[p] if p >= 0 else self.pos[i] for i, p in enumerate(PARENT)])

    def places(self, turn, hip):
        """World places of the joints: (F, B, 3)."""
        out = np.empty(turn.shape[:-2] + (3,))
        for i, p in enumerate(PARENT):
            out[..., i, :] = self.pos[i] + hip if p < 0 else out[..., p, :] + (turn[..., p, :, :] @ self.offset[i][:, None])[..., 0]
        return out


def rocketbox(work, stand, name):
    raw = Raw(Path(work) / "raw" / name)
    names = [b.replace("Bip01 ", "") for b in raw.bones]
    key = [k for k in raw.a if k.startswith("clip/")][0]
    c = raw.a[key].astype(float)
    m = np.zeros(c.shape[:2] + (4, 4)); m[..., :3, :] = c.reshape(c.shape[:2] + (3, 4)); m[..., 3, 3] = 1
    w = chain(m, raw.parents, raw.rig)
    r = np.stack([w[:, names.index(b), :3, :3] for b in BONES], 1)
    r = r / np.linalg.norm(r, axis=-2, keepdims=True)
    hip = w[:, names.index("Pelvis"), :3, 3] - stand.pos[0]
    return r @ np.swapaxes(stand.rot, -1, -2), hip


def bvh(path):
    lines = Path(path).read_text().split("\n")
    names, parents, offsets, chans, stack, i = [], [], [], [], [], 0
    while not lines[i].startswith("MOTION"):
        t = lines[i].split()
        if t and t[0] in ("ROOT", "JOINT"):
            names.append(t[1]); parents.append(stack[-1] if stack else -1); stack.append(len(names) - 1)
        elif t and t[0] == "End":
            stack.append(-2)
        elif t and t[0] == "OFFSET" and stack[-1] != -2:
            offsets.append([float(v) for v in t[1:4]])
        elif t and t[0] == "CHANNELS":
            chans.append(t[2:])
        elif t and t[0] == "}":
            stack.pop()
        i += 1
    n, dt = int(lines[i + 1].split()[1]), float(lines[i + 2].split()[-1])
    d = np.array([[float(v) for v in l.split()] for l in lines[i + 3:i + 3 + n]])
    return names, parents, np.array(offsets), chans, d, dt


def cmu(work, stand, take, start=0.0, end=None, fps=30):
    names, parents, offsets, chans, d, dt = bvh(Path(work) / "bvh" / f"{take}.bvh")
    step = max(int(round(1 / fps / dt)), 1)
    a = max(int(start / dt), 1)
    b = len(d) if end is None else int(end / dt)
    rows = np.concatenate([d[:1], d[a:b:step]])
    rot, pos, k = {}, {}, 0
    for i, n in enumerate(names):
        c = chans[i]
        v = rows[:, k:k + len(c)]
        k += len(c)
        t = np.repeat(offsets[i][None], len(rows), 0)
        if len(c) == 6:
            t, v, c = v[:, :3], v[:, 3:], c[3:]
        local = Q.from_euler("".join(x[0] for x in c), v, degrees=True).as_matrix()
        p = parents[i]
        rot[n] = local if p < 0 else rot[names[p]] @ local
        pos[n] = t if p < 0 else pos[names[p]] + (rot[names[p]] @ t[..., None])[..., 0]
    turn = np.stack([rot[k_] @ np.swapaxes(rot[k_][:1], -1, -2) for k_ in CMU], 1)
    order = [list(CMU.values()).index(b_) for b_ in BONES]
    turn = turn[:, order] @ stand.tee
    leg = lambda q: np.linalg.norm(q("LeftUpLeg") - q("LeftLeg")) + np.linalg.norm(q("LeftLeg") - q("LeftFoot"))
    mine = np.linalg.norm(stand.pos[AT["L Thigh"]] - stand.pos[AT["L Calf"]]) + np.linalg.norm(stand.pos[AT["L Calf"]] - stand.pos[AT["L Foot"]])
    size = mine / leg(lambda n: pos[n][0])
    hip = pos["Hips"] * size
    ankle = min(pos["LeftFoot"][0][1], pos["RightFoot"][0][1]) * size
    # Height is judged from the ankles, since the floors differ.
    up = stand.pos[AT["L Foot"]][1]
    hip[:, 1] += up - ankle - stand.pos[0][1]
    return turn[1:], hip[1:]


# ---- working on motions -----------------------------------------------------
def to_local(turn):
    out = turn.copy()
    for i, p in enumerate(PARENT):
        if p >= 0:
            out[..., i, :, :] = np.swapaxes(turn[..., p, :, :], -1, -2) @ turn[..., i, :, :]
    return out


def to_world(local):
    out = local.copy()
    for i, p in enumerate(PARENT):
        if p >= 0:
            out[..., i, :, :] = out[..., p, :, :] @ local[..., i, :, :]
    return out


def mix(a, b, t):
    """Between two poses or motions, bone by bone. t may vary by frame."""
    la, lb = to_local(a[0]), to_local(b[0])
    t = np.asarray(t, float)
    d = Q.from_matrix((np.swapaxes(la, -1, -2) @ lb).reshape(-1, 3, 3)).as_rotvec().reshape(la.shape[:-1])
    tt = np.broadcast_to(t[..., None, None] if t.ndim else t, d.shape)
    l = la @ Q.from_rotvec((d * tt).reshape(-1, 3)).as_matrix().reshape(la.shape)
    h = a[1] + (b[1] - a[1]) * (t[..., None] if t.ndim else t)
    return to_world(l), h


def resample(m, times):
    """Frames at fractional positions."""
    l = to_local(m[0])
    n = len(l)
    times = np.clip(times, 0, n - 1)
    out = np.empty((len(times),) + l.shape[1:])
    for b in range(l.shape[1]):
        out[:, b] = Slerp(np.arange(n), Q.from_matrix(l[:, b]))(times).as_matrix()
    h = np.stack([np.interp(times, np.arange(n), m[1][:, k]) for k in range(3)], 1)
    return to_world(out), h


def smooth(m, s):
    l = to_local(m[0])
    q = Q.from_matrix(l.reshape(-1, 3, 3)).as_quat().reshape(l.shape[:2] + (4,))
    for f in range(1, len(q)):
        flip = (q[f] * q[f - 1]).sum(-1) < 0
        q[f][flip] *= -1
    q = gaussian_filter1d(q, s, axis=0, mode="nearest")
    l = Q.from_quat(q.reshape(-1, 4)).as_matrix().reshape(l.shape)
    return to_world(l), gaussian_filter1d(m[1], s, axis=0, mode="nearest")


def face(m, angle=None, at=None):
    """Turn a motion so that it starts facing +Z, over the origin."""
    if angle is None:
        f = m[0][0, 0] @ np.array([0, 0, 1.0])
        angle = -np.arctan2(f[0], f[2])
    r = Q.from_rotvec([0, angle, 0]).as_matrix()
    h = m[1].copy()
    o = h[0].copy() if at is None else np.array(at, float)
    h[:, [0, 2]] -= o[[0, 2]]
    return r @ m[0], h @ r.T


def loop(m, blend=8):
    """Close a motion on itself: its end melts into its start."""
    n = len(m[0]) - blend
    t = np.arange(blend) / blend
    t = t * t * (3 - 2 * t)
    head = (m[0][:blend], m[1][:blend])
    tail = (m[0][n:], m[1][n:])
    turn, hip = mix(tail, head, t)
    return np.concatenate([turn, m[0][blend:n]]), np.concatenate([hip, m[1][blend:n]])
