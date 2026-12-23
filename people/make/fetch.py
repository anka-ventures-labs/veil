"""Fetches single files of Microsoft Rocketbox (MIT) and shrinks the
textures as they arrive, because the repository is 4 GB.
  python3 -P people/make/fetch.py WORK avatars|clips|cmu
WORK/fbx gets FBX files, WORK/tex gets 2048 px lossless-looking WebP."""
import io
import json
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

COMMIT = "0943055db6ec570bcef9f2c8b41c9e5467c808f9"
ROOT = f"https://raw.githubusercontent.com/microsoft/Microsoft-Rocketbox/{COMMIT}/Assets/"
CMU = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/"
HERE = Path(__file__).parent


def get(url):
    for wait in (1, 3, 8, 0):
        try:
            return urllib.request.urlopen(url, timeout=120).read()
        except Exception as error:
            if not wait:
                raise RuntimeError(f"{url}: {error}")
            time.sleep(wait)


def avatar(work, spec):
    name, prefix = spec["avatar"].split("/")[-1], spec["prefix"]
    fbx = work / "fbx" / (name + ".fbx")
    base = ROOT + "Avatars/" + spec["avatar"]
    if not fbx.exists():
        fbx.write_bytes(get(f"{base}/Export/{name}.fbx"))
    for part in spec["maps"]:
        out = work / "tex" / f"{prefix}_{part}.webp"
        if out.exists():
            continue
        image = Image.open(io.BytesIO(get(f"{base}/Textures/{prefix}_{part}{spec.get('suffix', {}).get(part, '')}.tga")))
        image.save(out, quality=96, method=4, exact=True, alpha_quality=100)
    print(name, flush=True)


def main():
    work = Path(sys.argv[1])
    for d in ("fbx", "tex", "raw", "bvh"):
        (work / d).mkdir(parents=True, exist_ok=True)
    recipe = json.loads((HERE / "sources.json").read_text())
    if sys.argv[2] == "avatars":
        with ThreadPoolExecutor(3) as pool:
            list(pool.map(lambda s: avatar(work, s), recipe["avatars"]))
    if sys.argv[2] == "clips":
        for path in recipe["clips"]:
            out = work / "fbx" / (path.split("/")[-1].replace(".max", ""))
            if not out.exists():
                out.write_bytes(get(ROOT + "Animations/" + path.replace(" ", "%20")))
    if sys.argv[2] == "cmu":
        for name in recipe["cmu"]:
            out = work / "bvh" / (name + ".bvh")
            if not out.exists():
                out.write_bytes(get(f"{CMU}{int(name.split('_')[0]):03d}/{name}.bvh"))


main()
