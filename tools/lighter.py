"""Resize the Web ground and wall arrays in a COPY: tools/lighter.py COPY."""
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
HERE = Path(__file__).resolve().parents[1]
# Match the shipped Web textures. Copied editor imports used to bypass
# size_limit, so applying those caps now would downsample close-up detail.
HALVED = [
    "art/materials/albedo.webp",
    "art/materials/relief.webp",
]


def invalidate_cache(copy, import_text):
    """Remove copied .godot/imported artifacts and their .md5 sidecars so
    Godot --headless --import reimports textures whose settings changed.
    Unchanged textures keep their copy-on-write cached .ctex/.md5 files."""
    removed = 0
    imported_dir = copy / ".godot" / "imported"
    if not imported_dir.is_dir():
        return 0
    seen_prefixes = set()
    for rel in set(re.findall(r'"res://(\.godot/imported/[^"]+)"', import_text)):
        dest = copy / rel
        match = re.match(r"^(.+-[0-9a-f]{32})\.", dest.name)
        if match:
            prefix = match.group(1)
            if prefix in seen_prefixes:
                continue
            seen_prefixes.add(prefix)
            for stale in imported_dir.glob(f"{prefix}.*"):
                stale.unlink(missing_ok=True)
                removed += 1
    return removed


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


def lighten(copy):
    copy = Path(copy).resolve()
    if copy == HERE:
        raise SystemExit("This would shrink the originals. Give it a copy.")
    halve_paths = [copy / name for name in HALVED if (copy / name).is_file()]
    invalidated = 0
    if halve_paths:
        workers = min(len(halve_paths), max(1, os.cpu_count() or 2))
        with ProcessPoolExecutor(workers) as pool:
            list(pool.map(halve, halve_paths))
        for path in halve_paths:
            imp = Path(f"{path}.import")
            if imp.is_file():
                invalidated += invalidate_cache(copy, imp.read_text())
    return {"halved": len(halve_paths), "invalidated": invalidated}


if __name__ == "__main__":
    stats = lighten(sys.argv[1])
    print(
        f"lighter.py: halved {stats['halved']} arrays, "
        f"invalidated {stats['invalidated']} cached import files"
    )
