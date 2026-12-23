"""Bare hands for everyone, and the marksman's kit.
  python3 people/make/player.py WORK ART [hands|player]"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

import gear
from cloth import subdivide
from out import curvature, normals, open_sky, write
from rig import standing, unit
from wardrobe import *

SKINS = {"m": "m021", "f": "f021"}


def hand_part(fig, wrist=0.35):
    """The body's hands with some of the forearm, in the bind pose."""
    rig = fig.rig
    p = rig.part("body")
    at, bones, weights = p["at"], p["bones"], p["weights"]
    on = np.zeros(len(at), bool)
    bind = rig.bind[:, :3, 3]
    for s, x in (("L", 1), ("R", -1)):
        a, b = bind[rig.at[s + " Forearm"]], bind[rig.at[s + " Hand"]]
        along = (at - a) @ (b - a) / ((b - a) @ (b - a))
        arm = np.isin(bones, [i for n, i in rig.at.items() if n.startswith(s + " ") and ("Hand" in n or "Finger" in n or "Forearm" in n)])
        on |= ((weights * arm).sum(1) > 0.6) & (along > wrist)
    f = p["index"][on[p["index"]].all(1)]
    keep = np.zeros(len(at), bool); keep[f.ravel()] = True
    new = np.cumsum(keep) - 1
    return {"at": at[keep], "normal": p["normal"][keep], "uv": p["uv"][keep], "bones": bones[keep], "weights": weights[keep], "index": new[f][:, ::-1]}


def hands(work, art, fig):
    """Both hands on one small sheet. The colour is kept as a ratio to the
    mean, so that each person's own skin tone can be laid under it."""
    h = hand_part(fig)
    left = h["at"][:, 0] > 0
    uv = h["uv"].copy()
    name = SKINS[fig.sex]
    pics = [np.asarray(Image.open(Path(work) / "tex" / f"{name}_body_{k}.webp").convert("RGB"), float) / 255 for k in ("color", "normal", "specular")]
    size = 512
    sheets = [np.zeros((size, size, 3)) for _ in pics]
    for k, m in enumerate((left, ~left)):
        lo, hi = uv[m].min(0) - 0.004, uv[m].max(0) + 0.004
        w = pics[0].shape[1]
        box = (int(lo[0] * w), int(lo[1] * w), int(np.ceil(hi[0] * w)), int(np.ceil(hi[1] * w)))
        lo, hi = np.array(box[:2]) / w, np.array(box[2:]) / w
        tall = (hi - lo)[1] > (hi - lo)[0]
        cell = (size // 2, size) if tall else (size, size // 2)
        off = (k * size // 2, 0) if tall else (0, k * size // 2)
        for p, s in zip(pics, sheets):
            c = Image.fromarray((np.clip(p[max(box[1], 0):box[3], max(box[0], 0):box[2]], 0, 1) * 255).astype(np.uint8)).resize(cell, Image.LANCZOS)
            s[off[1]:off[1] + cell[1], off[0]:off[0] + cell[0]] = np.asarray(c, float) / 255
        uv[m] = ((uv[m] - lo) / (hi - lo) * cell + off) / size
    c = sheets[0] ** 2.2
    lum = c.mean(-1)
    # The skin's own colour is the middle of what the hands use.
    px = np.clip((uv * size).astype(int), 0, size - 1)
    used = c[px[:, 1], px[:, 0]]
    mean = np.median(used[used.mean(1) > 0.05], 0)
    ratio = np.clip(c / mean, 0.05, 2.5)
    ratio = np.where((lum > 0.03)[..., None], ratio, 1.0)
    ratio = ratio / np.maximum(gaussian_filter(ratio, (60, 60, 0)), 0.4) ** 0.45
    (Path(art) / "skin").mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(np.sqrt(ratio / 4), 0, 1) * 255).astype(np.uint8)).save(Path(art) / "skin" / f"hands_{fig.sex}_color.webp", quality=90, method=6)
    n = sheets[1]
    gloss = np.clip(0.35 + (sheets[2].mean(-1) - sheets[2].mean()) * 0.8, 0.05, 0.9)
    Image.fromarray((np.dstack([n[..., 0], n[..., 1], gloss]) * 255).astype(np.uint8)).save(Path(art) / "skin" / f"hands_{fig.sex}_relief.webp", quality=92, method=6)
    nn = normals(h["at"], h["index"])
    sky = open_sky(h["at"], nn, [(h["at"], h["index"])], reach=0.05, cell=0.002, bias=0.003)
    bend = curvature(h["at"], nn, h["index"])
    write(Path(work) / "out" / f"hands_{fig.sex}", {"kind": "hands", "rig": fig.sex, "bones": fig.rig.names, "near": 1600}, at=h["at"], normal=nn, uv=uv, index=h["index"], joint=h["bones"], weight=h["weights"],
          color=np.stack([sky, np.clip(bend / 200, 0, 1), np.zeros(len(sky)), np.zeros(len(sky))], 1))
    print("  hands", fig.sex, len(nn), len(h["index"]), flush=True)


def gloves(fig, gap=0.0016):
    """Thin shooting gloves: the hand's own shape, a little proud."""
    h = hand_part(fig, 0.78)
    at, nn, bones, weights, index = subdivide(h["at"], h["normal"], h["bones"], h["weights"], h["index"])
    local, root = standing(fig.rig, 0.0)
    p, n = fig.rig.skin(at, bones, weights, local, root, nn)
    w = fig.dense(len(p))
    for k in range(bones.shape[1]):
        np.add.at(w, (np.arange(len(p)), bones[:, k]), weights[:, k])
    q = Piece(p + n * gap, index, np.stack([p[:, 0] + p[:, 2], p[:, 1]], 1), w, SHOE, LEATHER, normal=n)
    out = [q]
    for s in "LR":
        a, b = fig.pos[s + " Forearm"], fig.pos[s + " Hand"]
        d = unit(b - a)
        u = unit(np.cross(d, [0, 0, 1.0])); v = np.cross(d, u)
        rings = [[b + d * t + (u * np.cos(q_) * 1.0 + v * np.sin(q_) * 1.0) * r for q_ in np.linspace(0, 2 * np.pi, 18, endpoint=False)] for t, r in ((-0.050, 0.036), (-0.046, 0.0385), (-0.012, 0.0365), (-0.008, 0.034))]
        out.append(tube(fig, rings, SHOE, NYLON, lambda p, s=s: fig.all_on(p, s + " Forearm"), centre=b - d * 0.03))
        # A hard shell over the knuckles.
        k = fig.rig.at[s + " Hand"]
        rot = fig.rot[s + " Hand"]
        f = [fig.pos[f"{s} Finger{j}"] for j in (1, 2, 3, 4)]
        back = unit(np.cross(f[3] - f[0], d)) * (1 if s == "L" else -1)
        if back @ unit(fig.pos[s + " Hand"] * [1, 0, 0]) < 0:
            back = -back
        line = np.array([f[0] + (f[0] - f[1]) * 0.3] + f + [f[3] + (f[3] - f[2]) * 0.3])
        rows = []
        for t in np.linspace(0, 1, 13):
            c = np.array([np.interp(t, np.linspace(0, 1, 6), line[:, j]) for j in range(3)])
            hump = 0.004 * np.abs(np.sin(t * np.pi * 4)) ** 0.7
            rows.append([c + d * z + back * (0.0125 + e * (0.0035 + hump)) for z, e in ((-0.020, -0.6), (-0.014, 0.6), (-0.004, 1.0), (0.006, 0.7), (0.011, -0.6))])
        out.append(facing(ribbon(np.array(rows), SHOE, NYLON, lambda p, s=s: fig.all_on(p, s + " Hand"), edge=False), fig.pos[s + " Hand"] + d * 0.06 - back * 0.05))
    return out


class Shell:
    """Radius of the dressed trunk by height and angle."""

    def __init__(self, fig, clouds, lo, hi):
        self.ys = np.arange(lo, hi, 0.02)
        self.r, self.c = [], None
        pts = np.concatenate(clouds)
        for y in self.ys:
            near = pts[np.abs(pts[:, 1] - y) < 0.022]
            ang, r, c = around(fig, [near], float(near[:, 1].mean()), 0.05, hull=0.9)
            self.r.append(r)
        self.ang, self.c = ang, c
        self.r = np.array(self.r)

    def at(self, a, y, lift=0.0):
        a, y, lift = np.broadcast_arrays(np.asarray(a, float), np.asarray(y, float), np.asarray(lift, float))
        f = np.clip((y - self.ys[0]) / 0.02, 0, len(self.ys) - 1.001)
        i = f.astype(int)
        out = np.empty(a.shape)
        for k in np.ndindex(a.shape):
            r0 = np.interp(a[k], self.ang, self.r[i[k]], period=2 * np.pi)
            r1 = np.interp(a[k], self.ang, self.r[i[k] + 1], period=2 * np.pi)
            out[k] = r0 + (r1 - r0) * (f[k] - i[k])
        r = out + lift
        return np.stack([np.sin(a) * r, y, self.c[2] + np.cos(a) * r], -1)


def pad(shell, a0, a1, y0, y1, lift, thick, slot, stuff, hold, na=13, ny=9, round_=0.25, taper=0.0):
    """A stuffed panel laid on the trunk."""
    s = np.linspace(-1, 1, na); t = np.linspace(-1, 1, ny)
    # Rows out to the edge and round to the back.
    s = np.concatenate([[-1.0], s, [1.0]]); t = np.concatenate([[-1.0], t, [1.0]])
    S, T = np.meshgrid(s, t, indexing="ij")
    a = (a0 + a1) / 2 + S * (a1 - a0) / 2 * (1 - taper * np.clip(T, 0, 1) ** 2)
    y = (y0 + y1) / 2 + T * (y1 - y0) / 2 * (1 - round_ * 0.12 * np.abs(S) ** 6)
    e = (1 - np.abs(S) ** 8) * (1 - np.abs(T) ** 8)
    h = lift + thick * np.clip(e, 0, 1) ** 0.3
    h[0], h[-1], h[:, 0], h[:, -1] = -0.004, -0.004, -0.004, -0.004
    return facing(ribbon(shell.at(a, y, h), slot, stuff, hold), np.array([0, (y0 + y1) / 2, shell.c[2]]))


def webbing(shell, a0, a1, y, lift, slot, hold, wide=0.022, stuff=NYLON, n=15):
    a = np.linspace(a0, a1, n)
    rows = np.stack([shell.at(a, y + v * wide / 2, lift + h) for v, h in ((-1.0, 0.0), (-0.95, 0.002), (0.95, 0.002), (1.0, 0.0))], 1)
    return facing(ribbon(rows, slot, stuff, hold), np.array([0, y, shell.c[2]]))


def box_on(centre, size, out_, slot, stuff, hold, up=(0, 1.0, 0)):
    z = unit(np.array(out_, float)); x = unit(np.cross(up, z)); y = np.cross(z, x)
    q = gear.round_box(size, slot, stuff, np.stack([x, y, z], 1), centre)
    q.w = hold(q.at)
    return q


def player(work, fig):
    c = tcut(fig, "jacket_player", span=0.76, arm=0.225, mid=0.165, cuff=0.105, hem=0.86, hem_half=0.295, waist=0.29, neck=0.085, vee=0.05, belt=0, bend=7e-4, gap=0.010, round_=True, step_=0.0155, crisp=0.0085)
    t, legs = trousers(fig, bound=False, width=0.155, stuff=NYLON, crisp=0.0085)
    boot_in(legs[0], 0.175)
    hold = fig.trunk
    sh = Shell(fig, [c.trunk], 0.90, 1.44)
    jacket = shell(c, MAIN, NYLON, skirt=False)
    out = [jacket, beneath(legs[0], jacket, cut=False)] + shoe_pair(fig)
    # Placket and hem band.
    out.append(webbing(sh, 0, 2 * np.pi, 0.885 + 0.02, 0.004, MAIN, hold, wide=0.045, n=49))
    # Plates front and back, and the band that joins them.
    y0, y1 = 1.115, 1.415
    out.append(pad(sh, -0.62, 0.62, y0, y1, 0.006, 0.024, EXTRA, NYLON, hold, taper=0.32))
    out.append(pad(sh, np.pi - 0.62, np.pi + 0.62, y0, y1 + 0.02, 0.006, 0.026, EXTRA, NYLON, hold, taper=0.25))
    for s in (1, -1):
        out.append(pad(sh, s * np.pi / 2 - 1.0, s * np.pi / 2 + 1.0, 1.125, 1.245, 0.004, 0.009, EXTRA, NYLON, hold, na=15, ny=5))
        # Shoulder straps, from plate to plate over the trapezius.
        x = s * 0.092
        pts = [sh.at(s * 0.52, 1.385, 0.020)]
        top = fig.at[(np.abs(fig.at[:, 0] - x) < 0.02) & (fig.at[:, 1] > 1.36)]
        for z in np.linspace(0.105, -0.115, 9):
            near = c.at[(np.abs(c.at[:, 0] - x) < 0.025) & (np.abs(c.at[:, 2] - (sh.c[2] + z)) < 0.022)]
            if len(near):
                y = near[:, 1].max()
                if y > 1.40:
                    pts.append(np.array([x, y + 0.010, sh.c[2] + z]))
        pts.append(sh.at(np.pi - s * 0.52, 1.40, 0.022))
        pts = np.array(pts, float)
        from scipy.interpolate import interp1d
        run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
        pts = interp1d(run, pts, axis=0)(np.linspace(0, run[-1], 18))
        for _ in range(3):
            pts[1:-1] = 0.5 * pts[1:-1] + 0.25 * (pts[:-2] + pts[2:])
        d = unit(np.gradient(pts, axis=0)); xx = np.array([1.0, 0, 0]); n = unit(np.cross(xx, d)) ; n *= np.sign(n[:, 1:2] + 1e-6) if False else 1
        ctr = np.array([x, 1.30, sh.c[2]])
        n *= np.sign(((pts - ctr) * n).sum(1))[:, None]
        rows = np.stack([pts + xx * v * 0.024 + n * h for v, h in ((-1, -0.006), (-1, 0.005), (-0.6, 0.008), (0.6, 0.008), (1, 0.005), (1, -0.006))], 1)
        out.append(facing(ribbon(rows, EXTRA, NYLON, hold), ctr))
    lift = 0.0315
    for y in (1.36, 1.325):
        out.append(webbing(sh, -0.40, 0.40, y, lift, EXTRA, hold))
    for y in (1.17, 1.215, 1.26, 1.305, 1.35):
        out.append(webbing(sh, np.pi - 0.52, np.pi + 0.52, y, lift + 0.001, EXTRA, hold))
    # Magazine pouches.
    for a in (-0.36, 0.0, 0.36):
        out.append(pad(sh, a - 0.155, a + 0.155, 1.125, 1.265, 0.030, 0.026, EXTRA, NYLON, hold, na=7, ny=7))
        out.append(pad(sh, a - 0.150, a + 0.150, 1.222, 1.285, 0.050, 0.010, EXTRA, NYLON, hold, na=7, ny=5))
        out.append(webbing(sh, a - 0.03, a + 0.03, 1.215, 0.0585, SHOE, hold, wide=0.030, n=4))
    # Radio, tourniquet, belt with holster and pouches.
    out.append(pad(sh, 1.15, 1.45, 1.15, 1.30, 0.010, 0.036, SHOE, NYLON, hold, na=6, ny=7))
    p = sh.at(1.30, 1.31, 0.028)
    ant = gear.rod(np.array([p, p + [0.004, 0.06, 0], p + [0.010, 0.16, -0.012], p + [0.02, 0.21, -0.03]]), 0.0035, SHOE, NYLON, 6)
    ant.w = hold(ant.at); out.append(ant)
    belt = Shell(fig, [c.trunk], 0.90, 1.02)
    keep = lambda q: fig.skirt(q, fig.trunk(q), soft=0.0)
    out.append(webbing(belt, 0, 2 * np.pi, 0.965, 0.006, SHOE, keep, wide=0.045, n=49))
    out.append(webbing(belt, -0.12, 0.12, 0.965, 0.011, METAL, keep, wide=0.040, stuff=IRON, n=6))
    for a, w, y0_, y1_, th in ((0.85, 0.20, 0.905, 1.005, 0.034), (2.3, 0.30, 0.90, 1.00, 0.050), (-2.4, 0.26, 0.90, 1.0, 0.045)):
        out.append(pad(belt, a - w, a + w, y0_, y1_, 0.006, th, EXTRA, NYLON, keep, na=7, ny=7))
    # Cargo pockets and knee pads follow the legs.
    for s, x in (("L", 1), ("R", -1)):
        hip, knee, foot = fig.pos[s + " Thigh"], fig.pos[s + " Calf"], fig.pos[s + " Foot"]
        leg = legs[0].at
        for y, size, way, slot, thick in ((0.665, (0.135, 0.150, 0.020), (x, 0, 0.1), LEGS, 0.0), (knee[1] - 0.005, (0.105, 0.135, 0.022), (0, 0.05, 1.0), SHOE, 0.0)):
            f = (hip[1] - y) / (hip[1] - knee[1])
            cc = hip + (knee - hip) * f
            near = leg[(np.abs(leg[:, 1] - y) < 0.03) & (leg[:, 0] * x > 0)]
            o = unit(np.array(way, float))
            k = np.percentile((near - cc) @ o, 92)
            q = box_on(cc + o * (k + 0.004), size, o, slot, NYLON, fig.legs)
            # Wrap the box round the limb.
            xx = unit(np.cross([0, 1.0, 0], o))
            off = (q.at - cc) @ xx
            q.at = q.at - o * (off ** 2 / 0.16)[:, None]
            q.normal = normals(q.at, q.index)
            out.append(q)
    out += gloves(fig)
    # The scarf, moved from the head's bind pose to the stand.
    sk = gear.Skull(work, "m")
    to = np.eye(4); to[:3, :3], to[:3, 3] = fig.rot["Head"], fig.pos["Head"]
    m = to @ np.linalg.inv(fig.rig.bind[fig.rig.at["Head"]])
    scarf = gear.neck_scarf(sk)
    for q in scarf:
        q.moved(m[:3, :3], m[:3, 3])
        q.w = 0.5 * fig.trunk(q.at) + 0.5 * fig.all_on(q.at, "Spine2")
        out.append(q)
    # Its end over the front of the vest, stirred by the wind.
    t = np.linspace(0, 1, 18)
    y = 1.490 - 0.365 * t
    a = 0.13 + 0.17 * t + 0.05 * np.sin(t * 4)
    mid = sh.at(np.clip(a, -1, 1), np.minimum(y, 1.42), 0.046 + 0.012 * np.exp(-t * 6))
    mid[:, 1] = y
    mid[:3, 2] -= np.array([0.030, 0.014, 0.004])
    rows = []
    for i in range(18):
        w = 0.030 + 0.042 * step(t[i], 0, 0.5)
        rows.append([mid[i] + np.array([v * w, 0.004 * np.sin(v * 3), 0.011 * np.sin(v * 5.5 + 0.8 + t[i] * 2) * (1 - 0.3 * t[i])]) for v in np.linspace(-1, 1, 13)])
    tail = facing(ribbon(np.array(rows), SASH, COTTON, hold), np.array([0, 1.3, 0]))
    tail.sway = np.repeat(t, 13)
    out.append(tail)
    p = stow(work, "player", fig, out)
    # First person arms: sleeves from above the elbow, and the gloves.
    arm = [i for i, n in enumerate(fig.names) if any(k in n for k in ("Forearm", "Hand", "Finger", "Sleeve", "Cuff"))]
    up = [i for i, n in enumerate(fig.names) if "UpperArm" in n]
    share = p.w[:, arm].sum(1)
    on = share > 0.03
    f = p.index[on[p.index].all(1)]
    keep_ = np.zeros(len(p.at), bool); keep_[f.ravel()] = True
    new = np.cumsum(keep_) - 1
    q = Piece(p.at[keep_], new[f], p.uv[keep_], p.w[keep_], 0, 0, edge=p.edge[keep_], sway=p.sway[keep_] * 0, normal=p.normal[keep_], code2=p.badge[keep_])
    q.slot, q.stuff = p.slot[keep_], p.stuff[keep_]
    stow(work, "arms", fig, [q], near=14000)


def shoe_pair(fig):
    """Combat boots."""
    out = []
    for s in "LR":
        out += shoe(fig, s, shaft=0.20, sole_tall=0.030, tall=0.088, toe_up=0.008, slot=SHOE, sole=SHOE, stuff=LEATHER, slack=0.002)
        foot, toe = fig.pos[s + " Foot"], fig.pos[s + " Toe0"]
        ahead = unit((toe - foot) * [1, 0, 1]); across = np.array([ahead[2], 0, -ahead[0]])
        for j in range(7):
            f = j / 6
            c = foot * [1, 0, 1] + ahead * (0.115 - 0.085 * min(f * 1.4, 1)) + [0, 0.088 + 0.115 * f ** 1.3, 0]
            line = c + np.array([across * v * 0.022 - ahead * 0.012 * v * v + np.array([0, -0.010 * v * v, 0]) for v in np.linspace(-1, 1, 7)])
            q = gear.rod(line, 0.0022, SHOE, NYLON, 5)
            q.w = foot_weights(fig, s, q.at, ahead, foot * [1, 0, 1], 9.0) if f < 0.5 else fig.legs(q.at)
            out.append(q)
    return out


if __name__ == "__main__":
    work, art = sys.argv[1], sys.argv[2]
    want = sys.argv[3:] or ["hands", "player"]
    if "hands" in want:
        for s in "mf":
            hands(work, art, Figure(work, s))
    if "player" in want:
        player(work, Figure(work, "m"))
