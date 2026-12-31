"""Brings heads, hair, hats and hands from the modeller's pose to the neutral
stand the clothes hang in, drops bones nobody moves, and writes the two
skeletons for the engine.
  python3 people/make/settle.py WORK ART"""
import json
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image

import heads
from out import write
from raw import Raw
from rig import standing, unit
from wardrobe import Figure

FACE = {"REye", "LEye", "MJaw", "REyeBlinkTop", "LEyeBlinkTop", "REyeBlinkBottom", "LEyeBlinkBottom"}
FIRST = heads.PEOPLE


def slim(fig):
    """Which bones stay, and which bone stands in for each that goes."""
    names = fig.names
    parents, local, inv, _ = fig.facts()
    keep = [not (3 < i and names[i][0] in "RLM" and " " not in names[i]) or names[i] in FACE for i in range(len(names))]
    new = np.cumsum(keep) - 1
    to = []
    for i in range(len(names)):
        k = i
        while not keep[k]:
            k = parents[k]
        to.append(int(new[k]))
    # Every bone lies square to the world in the stand, so that one motion
    # serves both sexes and turns can be written in plain directions.
    world = np.linalg.inv(inv)
    world[:, :3, :3] = np.eye(3)
    inv = np.linalg.inv(world)
    kept = [i for i in range(len(names)) if keep[i]]
    par = [to[parents[i]] if parents[i] >= 0 else -1 for i in kept]
    # The recorded rig hangs the shoulders on the neck and the thighs on the
    # spine. The motions are written for the chest and the pelvis, and neither
    # a turning head nor a bending back may take the limbs along.
    named = [names[i] for i in kept]
    for i, n in enumerate(named):
        if n.endswith("Clavicle"):
            par[i] = named.index("Spine2")
        elif n.endswith("Thigh"):
            par[i] = named.index("Pelvis")
    loc = [np.linalg.inv(world[kept[p]]) @ world[i] if p >= 0 else world[i] for i, p in zip(kept, par)]
    return np.array(to), [names[i] for i in kept], par, np.array(loc), np.array([inv[i] for i in kept])


def fold(joint, weight, to):
    """Weights on the kept bones, four at most, heaviest first."""
    n = len(joint)
    d = np.zeros((n, to.max() + 1))
    for k in range(joint.shape[1]):
        np.add.at(d, (np.arange(n), to[joint[:, k]]), weight[:, k])
    top = np.argsort(-d, 1)[:, :4]
    w = np.take_along_axis(d, top, 1)
    return np.where(w > 0, top, 0), w / w.sum(1, keepdims=True)


def main():
    work, art = Path(sys.argv[1]), Path(sys.argv[2])
    rigs = {}
    for sex in "mf":
        fig = Figure(work, sex)
        to, names, par, loc, inv = slim(fig)
        rigs[sex] = (fig, to)
        eye = {}
        for s in "LR":
            eye[s] = [float(v) for v in fig.pos[s + "Eye"]]
        (work / "out" / f"rig_{sex}.json").write_text(json.dumps({"names": names, "parents": par, "local": loc[:, :3].reshape(len(loc), 12).tolist(), "inverse": inv[:, :3].reshape(len(inv), 12).tolist()}))
        print(sex, len(names), "bones", names)
    for p in sorted((work / "out").glob("*.json")):
        kind = p.stem.split("_")[0]
        if kind not in ("head", "gear", "hands", "dress", "hair"):
            continue
        r = Raw(p.with_suffix(""))
        a, info = r.a, {k: v for k, v in r.info.items() if k != "arrays"}
        fig, to = rigs[info["rig"]]
        at, normal = a["at"].astype(float), a["normal"].astype(float)
        moves = {}
        if kind != "dress":
            local, root = standing(fig.rig, 0.0)
            was, bent = at, normal
            at, normal = fig.rig.skin(at, a["joint"], a["weight"], local, root, normal)
            for k in info.get("blends", []):
                by, turned = fig.rig.skin(was + a["by_" + k], a["joint"], a["weight"], local, root, bent + a["turn_" + k])
                moves["by_" + k], moves["turn_" + k] = by - at, turned - unit(normal)
        joint, weight = fold(a["joint"], a["weight"].astype(float), to)
        info.pop("bones", None)
        b = {k: a[k] for k in ("uv", "index", "color")}
        if kind in ("dress", "gear", "hair"):
            b["uv2"] = a["uv2"]
        else:
            # What the far meshes carry in place of a picture: how much is
            # hair, and how light or dark the skin is there.
            if kind == "head":
                name = p.stem[5:]
                i = np.asarray(Image.open(art / "heads" / f"{name}_color.webp").convert("RGBA"), float) / 255
                tone = np.array(FIRST[name][1]) / 255
                info["tone"] = (np.array(FIRST[name][1]) / 255).tolist()
                lin = heads.to_linear(i[..., :3] * 255).mean(-1)
                base = heads.to_linear(tone * 255).mean()
                e = np.where(a["color"][:, 2] > 0.5)[0]
                info["eyes"] = [fig.pos[s + "Eye"].tolist() for s in "LR"]
            else:
                i = np.asarray(Image.open(art / "skin" / f"hands_{info['rig']}_color.webp").convert("RGB"), float) / 255
                i = np.dstack([i, np.zeros(i.shape[:2])])
                lin, base = (i[..., :3] ** 2 * 4).mean(-1), 1.0
            s = i.shape[0]
            u = np.clip((a["uv"] * s).astype(int), 2, s - 3)
            lum = np.mean([lin[u[:, 1] + dy, u[:, 0] + dx] for dx in (-2, 0, 2) for dy in (-2, 0, 2)], 0) / base
            hair = np.mean([i[u[:, 1] + dy, u[:, 0] + dx, 3] for dx in (-2, 0, 2) for dy in (-2, 0, 2)], 0)
            if kind == "head":
                # The points crowd round the lids, and the few that are left far
                # off spread that dark over the whole face. Give each the
                # light of the 2 cm about it, and as much of its own.
                bare = (1 - i[..., 3]) * (lin > 0.004)
                wide = gaussian_filter(lin * bare, 18) / np.maximum(gaussian_filter(bare, 18), 0.02)
                around = wide[u[:, 1], u[:, 0]] / base
                lum = np.where(a["color"][:, 2] > 0.5, lum, lum * 0.55 + np.clip(around, 0.7, 1.3) * 0.45)
            # A hairy spot is darkened by its hair, not by its skin; and one
            # point stands for much of a face, so eyes and nostrils are lifted.
            lum = np.where(hair > 0.12, np.maximum(lum, 0.62), np.clip(lum, 0.42, 1.5)) * (1.0 if kind == "head" else 1.2)
            if kind == "head":      # eyes read as dark from afar
                hair = np.where(a["color"][:, 2] > 0.5, 0.8, hair)
            b["far"] = np.stack([hair, lum], 1)
        write(work / "pack" / p.stem, info, at=at, normal=unit(normal), joint=joint, weight=weight, **b, **moves)
    for p in sorted((work / "out").glob("prop_*.json")):
        r = Raw(p.with_suffix(""))
        write(work / "pack" / p.stem, {k: v for k, v in r.info.items() if k != "arrays"}, **r.a)


if __name__ == "__main__":
    main()
