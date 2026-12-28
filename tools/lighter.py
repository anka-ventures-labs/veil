"""Halves and caps the pictures of a COPY of the project, for the browser: tools/lighter.py COPY"""
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
HERE = Path(__file__).resolve().parents[1]
# Twenty layers of ground and wall each: half of all bytes.
HALVED = ["art/materials/albedo.webp", "art/materials/relief.webp"]
# Longest side in pixels, by folder. Anything else: 2048.
CAPS = {"art/props": 512, "art/rifle": 1024, "art/pistol": 1024, "art/people": 1024}


def halve(path):
    """Layer by layer, so that none bleeds into its neighbour, and channel by
    channel, since alpha here is a height and no veil."""
    image = Image.open(path)
    layout = Path(f"{path}.import").read_text()
    across, down = (int(re.search(rf"slices/{way}=(\d+)", layout)[1]) for way in ("horizontal", "vertical"))
    w, h = image.width // across, image.height // down
    out = Image.new(image.mode, (image.width // 2, image.height // 2))
    for y in range(down):
        for x in range(across):
            layer = image.crop((x * w, y * h, (x + 1) * w, (y + 1) * h))
            small = [c.resize((w // 2, h // 2), Image.Resampling.BOX) for c in layer.split()]
            out.paste(Image.merge(image.mode, small), (x * w // 2, y * h // 2))
    out.save(path, quality=92, method=2, exact=True)


if __name__ == "__main__":
    copy = Path(sys.argv[1]).resolve()
    if copy == HERE:
        sys.exit("This would shrink the originals. Give it a copy.")
    with ProcessPoolExecutor(2) as pool:
        list(pool.map(halve, [copy / name for name in HALVED]))
    for sheet in copy.glob("art/**/*.import"):
        text = sheet.read_text()
        if 'importer="texture"' not in text:
            continue
        name = sheet.relative_to(copy).as_posix()
        cap = next((size for folder, size in CAPS.items() if name.startswith(folder)), 2048)
        # Unchanged imports keep their cached, copy-on-write textures.
        with Image.open(sheet.with_suffix("")) as source:
            if max(source.size) <= cap:
                continue
        sheet.write_text(re.sub(r"process/size_limit=\d+", f"process/size_limit={cap}", text))
