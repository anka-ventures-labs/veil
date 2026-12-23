#!/usr/bin/env python3
"""Poly Haven models (CC0) into the two textures and one mesh a prop is drawn from.

    props/make/scans.py [name ...]      then props/make/bake.gd

art/props/<name>_albedo.webp   rgb colour, a metallic
art/props/<name>_relief.webp   rg normal, b roughness, a ambient occlusion
Downloads are removed as soon as a prop is converted.
"""
import json, sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import mesh
import sources

OUT = mesh.ROOT / "art/props"
TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

# prop: (asset, texture side, triangle target, options)
#   use     node names to keep       skip   node names to leave out
#   scale   size correction, turn    degrees about Y
#   shade   linear multiplier on the scan's colour
#   take    size to fetch when not the texture side
S = {
    "armchair": ("chinese_armchair", 2048, 0, {"scale": 0.75}),
    "cabinet": ("chinese_cabinet", 2048, 13000, {"scale": 0.72}),
    "lantern_palace": ("chinese_chandelier", 2048, 0, {}),
    "sideboard": ("chinese_commode", 2048, 0, {"scale": .5}),
    "console_table": ("chinese_console_table", 2048, 0, {"scale": 1.25}),
    "screen_lacquer": ("chinese_screen_panels", 2048, 0, {}),
    "daybed": ("chinese_sofa", 2048, 0, {}),
    "stool": ("chinese_stool", 1024, 0, {"scale": 0.78}),
    "tea_table": ("chinese_tea_table", 1024, 0, {}),
    "lantern_hand": ("wooden_lantern_01", 1024, 6000, {"glass": True}),
    "barrel": ("wooden_barrels_01", 1024, 7000, {"use": ["barrel01"], "map": "barrel01"}),
    "barrel_old": ("wooden_barrels_01", 1024, 7000, {"use": ["barrel02"], "map": "barrel02"}),
    "barrel_broken": ("wooden_barrels_01", 1024, 5000, {"use": ["piece01"], "map": "pieces"}),
    "barrel_wine": ("wine_barrel_01", 1024, 7000, {}),
    "chest_plain": ("wooden_crate_01", 1024, 6000, {}),
    "basket_flat": ("wicker_basket_01", 1024, 9000, {}),
    "basket_lidded": ("wicker_basket_02", 1024, 9000, {}),
    "bucket": ("wooden_bucket_01", 1024, 0, {}),
    "tub": ("wooden_bucket_02", 1024, 0, {}),
    "chest_iron": ("treasure_chest", 2048, 14000, {}),
    "stepladder": ("wooden_ladder", 1024, 0, {}),
    "pot_brass": ("brass_pot_01", 1024, 0, {}),
    "pan_brass": ("brass_pot_02", 1024, 0, {}),
    "vase_brass": ("brass_vase_01", 1024, 7000, {}),
    "vase_bronze": ("brass_vase_03", 1024, 0, {}),
    "vase_blue": ("antique_ceramic_vase_01", 1024, 6000, {}),
    "vase_white_bottle": ("ceramic_vase_01", 512, 3000, {}),
    "vase_white_jar": ("ceramic_vase_02", 512, 3000, {"scale": 1.2}),
    "vase_white_square": ("ceramic_vase_03", 512, 2500, {}),
    "vase_white_ewer": ("ceramic_vase_04", 512, 3000, {}),
    "bowl_root": ("wooden_bowl_01", 1024, 5000, {}),
    "bowl_wood": ("wooden_bowl_02", 1024, 0, {}),
    "candlestick": ("wooden_candlestick", 1024, 3500, {}),
    "spinning_wheel": ("spinning_wheel_01", 1024, 14000, {}),
    "stump": ("tree_stump_01", 1024, 9000, {}),
    "rock_a": ("rock_moss_set_01", 1024, 4000, {"use": ["rock01"]}),
    "rock_b": ("rock_moss_set_01", 1024, 4000, {"use": ["rock03"]}),
    "rock_c": ("rock_moss_set_01", 1024, 4000, {"use": ["rock05"]}),
    "boulder": ("boulder_01", 1024, 9000, {}),
    "axe": ("wooden_axe", 1024, 0, {}),
    "spade": ("rusted_spade_01", 1024, 5000, {}),
    "pot_clay": ("planter_pot_clay", 1024, 0, {}),
    "casserole": ("ceramic_pot", 1024, 0, {"scale": 0.72}),
    "pears": ("food_pears_asian_01", 512, 4000, {}),
    "pomegranate": ("food_pomegranate_01", 512, 1500, {}),
    "ginger": ("food_ginger_01", 512, 1500, {"scale": 0.28}),
    "sweet_potato": ("sweet_potato", 512, 800, {}),
    "onion": ("yellow_onion", 512, 1500, {}),
    "lychee": ("food_lychee_01", 512, 1500, {}),
    "stool_rough": ("wooden_stool_02", 1024, 5000, {"scale": 1.5}),
    "stool_folding": ("folding_wooden_stool", 1024, 0, {}),
    "hearth": ("stone_fire_pit", 1024, 0, {}),
    "plate_carved": ("carved_wooden_plate", 512, 0, {}),
    "cutting_board": ("wooden_cutting_board", 512, 0, {}),
    "ladle": ("wooden_spoon", 512, 2000, {"scale": 1.2}),
    "bench": ("WoodenTable_01", 1024, 0, {}),
    "branches": ("dry_branches_medium_01", 1024, 8000, {}),
    "log": ("dead_tree_trunk", 1024, 6000, {}),
}


def rotation(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def pieces(path):
    """(node name, material, vertices, normals, uv, index) in the model's space."""
    g = json.loads(path.read_text())
    blobs = [(path.parent / b["uri"]).read_bytes() for b in g["buffers"]]

    def access(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        kind, wide = TYPES[a["componentType"]], WIDE[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = v.get("byteStride", 0) or kind().itemsize * wide
        raw = np.frombuffer(blobs[v["buffer"]], np.uint8, count=step * (a["count"] - 1) + kind().itemsize * wide, offset=start)
        rows = np.lib.stride_tricks.as_strided(raw, (a["count"], kind().itemsize * wide), (step, 1))
        out = np.ascontiguousarray(rows).view(kind).reshape(a["count"], wide)
        return out.astype(np.float64) / np.iinfo(kind).max if a.get("normalized") else out

    parent = {c: i for i, n in enumerate(g["nodes"]) for c in n.get("children", [])}
    for i, node in enumerate(g["nodes"]):
        if "mesh" not in node: continue
        for prim in g["meshes"][node["mesh"]]["primitives"]:
            v = access(prim["attributes"]["POSITION"]).astype(np.float64)
            n = access(prim["attributes"]["NORMAL"]).astype(np.float64)
            at = i
            while at is not None:
                t = g["nodes"][at]
                s, r = np.array(t.get("scale", [1, 1, 1])), rotation(t.get("rotation", [0, 0, 0, 1]))
                v = (v * s) @ r.T + np.array(t.get("translation", [0, 0, 0]))
                n = (n / s) @ r.T
                at = parent.get(at)
            n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
            m = g["materials"][prim["material"]]
            yield node["name"], m, v, n, access(prim["attributes"]["TEXCOORD_0"]), access(prim["indices"]).ravel().astype(np.int64), g


def picture(g, path, which):
    if which is None: return None
    image = g["images"][g["textures"][which["index"]]["source"]]["uri"]
    return Image.open(path.parent / image)


def maps(name, g, material, path, side, shade=1.0):
    pbr = material["pbrMetallicRoughness"]
    size = (side, side)
    c = np.asarray(picture(g, path, pbr["baseColorTexture"]).convert("RGB").resize(size, Image.LANCZOS))
    if shade != 1.0:
        c = np.clip(((c / 255.0) ** 2.2 * np.array(shade)) ** (1 / 2.2) * 255 + .5, 0, 255).astype(np.uint8)
    n = np.asarray(picture(g, path, material["normalTexture"]).convert("RGB").resize(size, Image.LANCZOS))
    a = np.asarray(picture(g, path, pbr["metallicRoughnessTexture"]).convert("RGB").resize(size, Image.LANCZOS))
    save(name, np.dstack([c, a[..., 2]]), np.dstack([n[..., 0], n[..., 1], a[..., 1], a[..., 0]]))


def save(name, albedo, relief, folder=OUT, quality=(84, 74)):
    folder.mkdir(parents=True, exist_ok=True)
    for kind, data, q in (("albedo", albedo, quality[0]), ("relief", relief, quality[1])):
        Image.fromarray(data.astype(np.uint8), "RGBA").save(folder / f"{name}_{kind}.webp", quality=q, alpha_quality=70, method=6, exact=True)
        importer(folder / f"{name}_{kind}.webp")


def importer(path, mode=2, good=True):
    """Import settings: video memory compression with mipmaps, as BC7."""
    (path.parent / (path.name + ".import")).write_text(
        '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
        f'source_file="res://{path.relative_to(mesh.ROOT)}"\n\n[params]\n\n'
        f"compress/mode={mode}\ncompress/high_quality={'true' if good else 'false'}\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\n"
        "compress/normal_map=2\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=1\n"
        "process/fix_alpha_border=false\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\n"
        "process/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n")


def convert(name):
    asset, side, target, o = S[name]
    path = sources.model(asset, "2k" if side > 1024 else "1k")
    parts = [p for p in pieces(path) if any(u in p[0] for u in o.get("use", [""])) and not any(u in p[0] for u in o.get("skip", ["\0"]))]
    if not parts: raise SystemExit(f"{name}: no such nodes in {asset}: {[p[0] for p in pieces(path)]}")
    solid = [p for p in parts if "glass" not in p[1]["name"]]
    glass = [p for p in parts if "glass" in p[1]["name"]]
    every = np.vstack([p[2] for p in solid])
    low, high = every.min(0), every.max(0)
    middle = np.array([(low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2])
    if o.get("use"): middle = np.array([(low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2])
    scale, turn = o.get("scale", 1.0), np.radians(o.get("turn", 0))
    spin = np.array([[np.cos(turn), 0, np.sin(turn)], [0, 1, 0], [-np.sin(turn), 0, np.cos(turn)]])

    def join(group, label, limit):
        base, rows = 0, []
        for _, _, v, n, uv, index, _ in group:
            rows.append(((v - middle) * scale @ spin.T, n @ spin.T, uv, index.reshape(-1, 3)[:, ::-1].ravel() + base))
            base += len(v)
        v, n, uv, index = (np.concatenate([r[k] for r in rows]) for k in range(4))
        return dict(name=label, vertex=v, normal=n, uv=uv, index=index, target=limit)

    surfaces = [join(solid, "scan", target)]
    if glass: surfaces.append(join(glass, "glass", 0))
    mesh.write(name, "props", surfaces)
    maps(name, solid[0][6], solid[0][1], path, side, o.get("shade", 1.0))
    size = (high - low) * scale
    print(f"{name:20s} {asset:26s} {sum(len(p[5]) // 3 for p in parts):7d} tris  {size.round(2)}", sorted({p[1]['name'] for p in parts}))


if __name__ == "__main__":
    names = sys.argv[1:] or list(S)
    for i, name in enumerate(names):
        convert(name)
        if not any(S[n][0] == S[name][0] for n in names[i + 1:]): sources.forget(f"models/{S[name][0]}")
