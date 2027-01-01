#!/usr/bin/env python3
"""Puts a mended face.res into one of the private packs, as a new pack beside the old one.

    python3 tools/workshop/cast32/swap_face.py PACKS KEY FACE.res
    sh tools/play_cast.sh --squad --from PACKS
"""
import hashlib, json, pathlib, sys, zipfile

packs, key, face = pathlib.Path(sys.argv[1]), sys.argv[2], pathlib.Path(sys.argv[3])
index = json.loads((packs / "index.json").read_text())
old = packs / f"{key}-{index[key]['sha256'][:12]}.zip"
new = packs / f"{key}-new.zip"
with zipfile.ZipFile(old) as a, zipfile.ZipFile(new, "w") as b:
    for i in a.infolist():
        b.writestr(i, face.read_bytes() if i.filename == "face.res" else a.read(i))
data = new.read_bytes()
index[key].update(sha256=hashlib.sha256(data).hexdigest(), bytes=len(data))
new.rename(packs / f"{key}-{index[key]['sha256'][:12]}.zip")
(packs / "index.json").write_text(json.dumps(index))
print(key, index[key]["sha256"][:12], len(data))
