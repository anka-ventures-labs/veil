#!/usr/bin/env python3
"""Builds the suppressed pistol: Atum World's service pistol without its lamp,
with a suppressor turned from a plain tube, and its pictures as WebP.

    python3 props/make/pistol.py <atum-world> <work folder>      then --headless --import

<atum-world> is a checkout at the commit in engine.lock.json that has
tools/weapons. Its recipe pins the source, "Beretta M9A1" by Hung Do, CC BY 4.0.
Needs numpy, scipy and Pillow.
"""
import json, subprocess, sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "art/pistol"
# The bore lies high in it, as in those sold so that a pistol keeps its own
# sights: the top stays 0.8 mm under the line over them. 33 mm across and 175 mm
# long, as listed for the SilencerCo Osprey 9 (1.30 in, 6.90 in), and round here
# where that one is a tall box. Sellers' pages as quoted by a search, not opened.
LOW, WIDE, BACK, LONG = -0.0045, 0.0165, -0.127, 0.175
FRONT = BACK - LONG


def tube():
    w, b, f = WIDE, BACK, FRONT
    line = [[b, .0068], [b, w - .0025], [b - .0025, w], [b - .018, w], [b - .0185, w - .0008], [b - .0205, w - .0008], [b - .021, w]]
    line += [[f + .012, w], [f + .0115, w - .0008], [f + .0095, w - .0008], [f + .009, w], [f + .0015, w], [f, w - .0015], [f, .0105], [f + .03, .0105]]
    return {"name": "Suppressor", "finish": "black", "centre": [0, LOW], "profile": line}


def recipe(engine):
    tools = engine / "tools/weapons"
    r = json.loads((tools / "recipes/pistol9.json").read_text())
    r["leave"] = ["M9_pistol:XC2", "M9_pistol:Glass3"]
    del r["nodes"]["Light"], r["materials"]["material_1"], r["materials"]["Glass"]
    # A little of the threaded barrel shows between the slide and the tube.
    r["turned"] = [tube(), {"name": "Thread", "material": "Suppressor", "finish": "black", "centre": [0, 0], "profile": [[-.112, .0066], [BACK - .002, .0066]]}]
    rifle = json.loads((tools / "chassis_rifle.json").read_text())
    r["finishes"] = {"black": rifle["finishes"]["black"]}
    r["reach"], r["dirt"] = rifle["reach"], rifle["dirt"]
    r["materials"]["Suppressor"] = {"size": 512, "finishes": ["black"], "scratches": 30}
    r["nodes"]["Suppressor"] = {"parts": ["Suppressor", "Thread"], "at": [0, 0, BACK]}
    r["nodes"]["SuppressedMuzzle"] = {"at": [0, 0, FRONT]}
    r["source"]["credit"] = r["source"]["credit"].replace("brands removed.", "brands removed, lamp left out, a suppressor added.")
    return r


def main(engine, work):
    sys.path.insert(0, str(engine / "tools/weapons"))
    sys.dont_write_bytecode = True
    import build
    work.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    r = recipe(engine)
    (work / "pistol.json").write_text(json.dumps(r))
    source = build.fetched(r["source"], work)
    subprocess.run([sys.executable, "-B", engine / "tools/weapons/dress.py", work / "pistol.json", source, work / "pistol.gltf"], check=True)
    d = json.loads((work / "pistol.gltf").read_text())
    # Nothing on it glows. The picture for that is black.
    for m in d["materials"]:
        for key in ("emissiveTexture", "emissiveFactor"): m.pop(key, None)
    used = sorted({t for m in d["materials"] for t in [m["normalTexture"]["index"], m["occlusionTexture"]["index"], m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]})
    d["images"] = [d["images"][d["textures"][t]["source"]] for t in used]
    d["textures"] = [{**d["textures"][t], "source": i} for i, t in enumerate(used)]
    for m in d["materials"]:
        for slot in (m["normalTexture"], m["occlusionTexture"], *m["pbrMetallicRoughness"].values()):
            if isinstance(slot, dict): slot["index"] = used.index(slot["index"])
    for im in d["images"]:
        a = work / im["uri"]
        b = OUT / (a.stem + ".webp")
        normal = a.stem.endswith("_normal")
        Image.open(a).convert("RGB").save(b, quality=92 if normal else 88, method=6)
        im["uri"], im["mimeType"] = b.name, "image/webp"
        importer(b, normal)
    (OUT / "pistol.gltf").write_text(json.dumps(d, separators=(",", ":")))
    (OUT / "pistol.bin").write_bytes((work / "pistol.bin").read_bytes())
    print("%.1f MB" % (sum(f.stat().st_size for f in OUT.iterdir()) / 1e6))


# As props/make/rifle.py has it.
def importer(path, normal):
    f = path.parent / (path.name + ".import")
    if f.exists(): return
    f.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                 f'source_file="res://{path.relative_to(ROOT)}"\n\n[params]\n\n'
                 f"compress/mode=2\ncompress/high_quality={'false' if normal else 'true'}\ncompress/lossy_quality=0.7\ncompress/normal_map={1 if normal else 2}\n"
                 "compress/channel_pack=1\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n")


if __name__ == "__main__": main(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
