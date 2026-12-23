"""The skeleton in numpy: poses, two-bone reach, skinning. World space is
metres, Y up, the person facing +Z as Rocketbox does. person.gd turns them
round to -Z."""
import numpy as np

from raw import Raw, chain, square

PRE = "Bip01 "
BODY = ["Bip01", "Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head",
        "L Clavicle", "L UpperArm", "L Forearm", "L Hand", "R Clavicle", "R UpperArm", "R Forearm", "R Hand",
        "L Thigh", "L Calf", "L Foot", "L Toe0", "R Thigh", "R Calf", "R Foot", "R Toe0"]
FINGERS = [f"{s} Finger{f}{j}" for s in "LR" for f in range(5) for j in ("", "1", "2")]


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def turn(axis, angle):
    """Rotation matrix about an axis. Both may carry leading dimensions."""
    a = unit(axis)
    c, s = np.cos(angle), np.sin(angle)
    x, y, z = a[..., 0], a[..., 1], a[..., 2]
    o = np.zeros(np.broadcast_shapes(x.shape, np.shape(angle)))
    k = np.stack([np.stack([o, -z + o, y + o], -1), np.stack([z + o, o, -x + o], -1), np.stack([-y + o, x + o, o], -1)], -2)
    return np.eye(3) + s[..., None, None] * k + (1 - c)[..., None, None] * (k @ k) if np.ndim(s) else np.eye(3) + s * k + (1 - c) * (k @ k)


def between(a, b):
    """Shortest rotation that takes direction a to b."""
    a, b = np.broadcast_arrays(unit(a), unit(b))
    axis = np.cross(a, b)
    s = np.linalg.norm(axis, axis=-1)
    c = (a * b).sum(-1)
    side = np.where(np.abs(a[..., :1]) < 0.9, np.array([1.0, 0, 0]), np.array([0, 1.0, 0]))
    axis = np.where(s[..., None] < 1e-7, np.cross(a, side), axis)
    return turn(axis, np.arctan2(s, c))


class Rig:
    def __init__(self, path):
        raw = Raw(path)
        self.raw = raw
        self.names = [b.replace(PRE, "") for b in raw.bones]
        self.at = {b: i for i, b in enumerate(self.names)}
        self.parents = list(raw.parents)
        self.rest = raw.rest.copy()
        self.rest[self.parents.index(-1)] = raw.rig @ self.rest[self.parents.index(-1)]
        self.bind = chain(self.rest, self.parents)
        self.offset = self.rest[:, :3, 3]
        self.kids = {i: [j for j, p in enumerate(self.parents) if p == i] for i in range(len(self.parents))}
        order, seen = [], set()
        while len(order) < len(self.parents):
            for i, p in enumerate(self.parents):
                if i not in seen and (p < 0 or p in seen):
                    order.append(i)
                    seen.add(i)
        self.order = order

    def add(self, name, parent, world):
        """An extra bone, placed in the bind pose."""
        self.names.append(name)
        self.at[name] = len(self.names) - 1
        p = self.at[parent]
        self.parents.append(p)
        self.rest = np.concatenate([self.rest, (np.linalg.inv(self.bind[p]) @ world)[None]])
        self.bind = np.concatenate([self.bind, world[None]])
        self.offset = self.rest[:, :3, 3]
        self.order.append(self.at[name])

    def pose(self, frames=None):
        """Local rotations and root path at rest: (F, B, 3, 3), (F, 3)."""
        r, p = self.rest[:, :3, :3], self.rest[self.at["Bip01"], :3, 3]
        if frames is None:
            return r.copy(), p.copy()
        return np.repeat(r[None], frames, 0), np.repeat(p[None], frames, 0)

    def world(self, local, root):
        """World rotations and places of every bone."""
        rot = np.empty_like(local)
        pos = np.empty(local.shape[:-1])
        for i in self.order:
            p = self.parents[i]
            if p < 0:
                rot[..., i, :, :] = local[..., i, :, :]
                pos[..., i, :] = root
            else:
                rot[..., i, :, :] = rot[..., p, :, :] @ local[..., i, :, :]
                pos[..., i, :] = pos[..., p, :] + (rot[..., p, :, :] @ self.offset[i][:, None])[..., 0]
        return rot, pos

    def set_world(self, local, root, bone, rot):
        """Give one bone a world rotation. Children follow."""
        w, _ = self.world(local, root)
        i = self.at[bone]
        p = self.parents[i]
        local[..., i, :, :] = rot if p < 0 else np.swapaxes(w[..., p, :, :], -1, -2) @ rot

    def spin(self, local, root, bone, rot):
        """Turn one bone by a world rotation about its own joint."""
        w, _ = self.world(local, root)
        self.set_world(local, root, bone, rot @ w[..., self.at[bone], :, :])

    def aim(self, local, root, bone, child, way):
        w, p = self.world(local, root)
        now = p[..., self.at[child], :] - p[..., self.at[bone], :]
        self.spin(local, root, bone, between(now, way))

    def reach(self, local, root, limb, goal, pole=None, weight=1.0):
        """Two-bone reach. limb is 'L Arm', 'R Arm', 'L Leg' or 'R Leg'.
        pole: the direction the elbow or knee points in."""
        s = limb[0]
        a, b, c = (f"{s} UpperArm", f"{s} Forearm", f"{s} Hand") if "Arm" in limb else (f"{s} Thigh", f"{s} Calf", f"{s} Foot")
        w, p = self.world(local, root)
        pa, pb, pc = (p[..., self.at[k], :] for k in (a, b, c))
        keep = w[..., self.at[c], :, :]
        goal = pc + (np.asarray(goal) - pc) * weight
        la, lb = np.linalg.norm(self.offset[self.at[b]]), np.linalg.norm(self.offset[self.at[c]])
        to = goal - pa
        d = np.clip(np.linalg.norm(to, axis=-1), 0.05, (la + lb) * 0.9995)
        way = unit(to)
        if pole is None:
            bend = pb - pa
        else:
            bend = np.broadcast_to(np.asarray(pole, float), to.shape)
        bend = unit(bend - (bend * way).sum(-1, keepdims=True) * way)
        ca = np.clip((la * la + d * d - lb * lb) / (2 * la * d), -1, 1)
        elbow = pa + way * (la * ca)[..., None] + bend * (la * np.sqrt(1 - ca * ca))[..., None]
        self.spin(local, root, a, between(pb - pa, elbow - pa))
        w, p = self.world(local, root)
        pb, pc = p[..., self.at[b], :], p[..., self.at[c], :]
        self.spin(local, root, b, between(pc - pb, pa + way * d[..., None] - pb))
        self.set_world(local, root, c, keep)

    def skin(self, at, bones, weights, local, root, normal=None):
        """Linear blend skinning from the bind pose. bones index self.names."""
        rot, pos = self.world(local, root)
        inv = np.linalg.inv(self.bind)
        r = rot @ inv[:, :3, :3]
        t = (rot @ inv[:, :3, 3:])[..., 0] + pos
        out = np.zeros_like(at)
        for k in range(bones.shape[1]):
            out += weights[:, k:k + 1] * ((r[bones[:, k]] @ at[..., None])[..., 0] + t[bones[:, k]])
        if normal is None:
            return out
        n = np.zeros_like(normal)
        for k in range(bones.shape[1]):
            n += weights[:, k:k + 1] * (r[bones[:, k]] @ normal[..., None])[..., 0]
        return out, unit(n)

    def part(self, word):
        """A mesh part with its weights as indices into this rig."""
        p = self.raw.part(word)
        a, i = self.raw.a, p["id"]
        to = np.array(p["binds"])
        w = a[i + "/weights"].astype(float)
        w /= w.sum(1, keepdims=True)
        # The file keeps vertices in the modeller's space, Z up. Its binds
        # carry them into the skeleton's rest pose.
        m = self.bind[to] @ square(a[i + "/bind"])
        m = np.einsum("vk,vkab->vab", w, m[a[i + "/bones"]])
        at = (m[:, :3, :3] @ a[i + "/at"][..., None])[..., 0] + m[:, :3, 3]
        normal = unit((m[:, :3, :3] @ a[i + "/normal"][..., None])[..., 0])
        return {"at": at, "normal": normal, "uv": a[i + "/uv"].astype(float),
                "index": a[i + "/index"], "bones": to[a[i + "/bones"]], "weights": w}


def standing(rig, arm=0.0, out=0.28, bend=0.22):
    """arm 0: the neutral stand cloth is hung in, arms down and a little out.
    arm 1: arms straight out to the side."""
    local, root = rig.pose()
    for s, x in (("L", 1.0), ("R", -1.0)):
        a = np.pi / 2 * arm + (1 - arm) * out
        way = np.array([np.sin(a) * x, -np.cos(a), 0.0])
        rig.aim(local, root, s + " UpperArm", s + " Forearm", way)
        b = np.pi / 2 * arm + (1 - arm) * out * 0.35
        fore = np.array([np.sin(b) * x, -np.cos(b), (1 - arm) * bend])
        rig.aim(local, root, s + " Forearm", s + " Hand", fore)
        rig.aim(local, root, s + " Hand", s + " Finger2", fore)
        rig.aim(local, root, s + " Thigh", s + " Calf", np.array([0.035 * x, -1, 0.0]))
        rig.aim(local, root, s + " Calf", s + " Foot", np.array([0.03 * x, -1, -0.04]))
    return local, root
