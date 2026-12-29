"""Resize the Web ground and wall arrays in a COPY: tools/lighter.py COPY."""
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
HERE = Path(__file__).resolve().parents[1]
import json

# Match the shipped Web textures. Copied editor imports used to bypass
# size_limit, so applying those caps now would downsample close-up detail.
HALVED = [
    "art/materials/albedo.webp",
    "art/materials/relief.webp",
]
# Directories that never ship in exports and must not pin unused props.
SKIP_SCAN_DIRS = {"tests", "tools", "docs", "build", ".godot", ".git"}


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


# Aliases from world/dressing.gd ALSO so plan.json names resolve to props.json keys.
PROP_ALIASES = {
    "stone_lion_l": "lion_female",
    "stone_lion_r": "lion_male",
    "bronze_vat": "vat_bronze",
    "stone_lantern": "lantern_stone",
    "bronze_bell": "bell",
    "war_drum": "drum",
    "garden_rock": "rock_b",
    "jar_large": "vat",
    "hand_cart": "cart_hand",
    "wooden_barrel": "barrel",
    "wooden_bucket_01": "bucket",
    "wicker_basket_01": "basket_lidded",
    "jar_small": "wine_jar_one",
    "hay_cart": "cart_hay",
}


def prune_unused_props(copy):
    """Drop art/props assets that no place plan or runtime script references.
    Runs only on the disposable Web copy so local tests keep the full catalogue."""
    props_dir = copy / "art" / "props"
    table_path = props_dir / "props.json"
    if not table_path.is_file():
        return 0, 0
    table = json.loads(table_path.read_text())
    kept = set()

    # 1. Every prop placed in any place's plan.json.
    places_dir = copy / "places"
    if places_dir.is_dir():
        for plan_path in places_dir.glob("*/plan.json"):
            try:
                plan = json.loads(plan_path.read_text())
            except (OSError, json.JSONDecodeError):
                continue
            for row in plan.get("props", []):
                name = PROP_ALIASES.get(row.get("name", ""), row.get("name", ""))
                if name in table:
                    kept.add(name)

    # 2. Any prop name referenced as a string literal in runtime GDScript files.
    gd_literals = set()
    for root, dirs, files in os.walk(copy):
        dirs[:] = [d for d in dirs if d not in SKIP_SCAN_DIRS and d != "addons"]
        for fname in files:
            if not fname.endswith(".gd"):
                continue
            try:
                text = (Path(root) / fname).read_text(errors="ignore")
            except OSError:
                continue
            gd_literals.update(re.findall(r'"([A-Za-z0-9_]+)"', text))
    for name in table:
        if name in gd_literals:
            kept.add(name)

    # 3. Follow mesh aliases (e.g. a variant sharing another prop's mesh/textures).
    changed = True
    while changed:
        changed = False
        for name in list(kept):
            alias = table[name].get("mesh")
            if alias and alias in table and alias not in kept:
                kept.add(alias)
                changed = True

    used_files = set()
    for name in kept:
        base = table[name].get("mesh", name)
        used_files.add(name)
        used_files.add(base)

    pruned_props = [name for name in table if name not in kept]
    if not pruned_props:
        return 0, 0

    invalidated = 0
    for name in pruned_props:
        if name in used_files:
            continue
        for suffix in (".res", "_albedo.webp", "_relief.webp"):
            asset = props_dir / f"{name}{suffix}"
            imp = props_dir / f"{name}{suffix}.import"
            if imp.is_file():
                invalidated += invalidate_cache(copy, imp.read_text())
                imp.unlink(missing_ok=True)
            asset.unlink(missing_ok=True)
            uid = props_dir / f"{name}{suffix}.uid"
            uid.unlink(missing_ok=True)

    trimmed = {k: v for k, v in table.items() if k in kept}
    table_path.write_text(json.dumps(trimmed, separators=(",", ":")))
    return len(pruned_props), invalidated


def recompress_textures(copy):
    """Switch Web non-face, non-normal/relief VRAM textures from BPTC (high_quality=true,
    1 B/px) to S3TC (high_quality=false, 0.5 B/px BC1 for opaque RGB / BC3 for RGBA).
    Unlike BasisU (which stalls single-threaded WASM CPU transcoding for tens of seconds),
    S3TC uploads directly to WebGL 2 via compressedTexImage2D with zero runtime decode,
    halves PCK/MEMFS/VRAM size on opaque textures, and compresses ~25-30% better with Brotli.
    Faces, skin, and normal/relief maps stay BPTC high_quality=true for full fidelity."""
    recompressed = 0
    invalidated = 0
    art_dir = copy / "art"
    if not art_dir.is_dir():
        return 0, 0
    for imp in sorted(art_dir.rglob("*.import")):
        rel = imp.relative_to(copy).as_posix()
        # Keep faces, skin, and normal/relief maps at BPTC high quality.
        if "/heads/" in rel or "/skin/" in rel:
            continue
        if "_relief." in rel or "_normal." in rel or rel.endswith("/relief.webp.import"):
            continue
        text = imp.read_text()
        if 'importer="texture"' not in text and 'importer="2d_array_texture"' not in text:
            continue
        if "compress/mode=2" not in text or "compress/high_quality=true" not in text:
            continue
        if "compress/normal_map=1" in text:
            continue
        updated = re.sub(r"compress/high_quality=true\b", "compress/high_quality=false", text)
        if updated != text:
            invalidated += invalidate_cache(copy, text)
            imp.write_text(updated)
            recompressed += 1
    return recompressed, invalidated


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
    pruned, inv_pruned = prune_unused_props(copy)
    halve_paths = [copy / name for name in HALVED if (copy / name).is_file()]
    invalidated = inv_pruned
    if halve_paths:
        workers = min(len(halve_paths), max(1, os.cpu_count() or 2))
        with ProcessPoolExecutor(workers) as pool:
            list(pool.map(halve, halve_paths))
        for path in halve_paths:
            imp = Path(f"{path}.import")
            if imp.is_file():
                invalidated += invalidate_cache(copy, imp.read_text())
    # Keep authored texture quality unless the builder explicitly opts into
    # the smaller S3TC variant. Both variants prune the same unused files.
    recompressed, inv_recomp = (0, 0)
    if os.environ.get("VEIL_WEB_COMPACT") == "1":
        recompressed, inv_recomp = recompress_textures(copy)
    invalidated += inv_recomp
    return {
        "halved": len(halve_paths),
        "pruned_props": pruned,
        "recompressed": recompressed,
        "invalidated": invalidated,
    }


if __name__ == "__main__":
    stats = lighten(sys.argv[1])
    print(
        f"lighter.py: halved {stats['halved']} arrays, "
        f"pruned {stats['pruned_props']} unused props, "
        f"switched {stats['recompressed']} textures to S3TC, "
        f"invalidated {stats['invalidated']} cached import files"
    )
