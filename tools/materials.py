#!/usr/bin/env python3
"""Pack the scanned surfaces into two texture arrays, one slice a surface.

    art/materials/albedo.webp   rgb colour, a = how far a vertex tint applies
    art/materials/relief.webp   rg normal, b roughness, a cavity
    art/materials/materials.json  names, slice, metres a tile, metallic

The colour of each scan is kept and moved to a chosen mean reflectance, since
fired grey clay, lime plaster and dressed granite are known better than the
exposure of one photograph. Needs numpy and Pillow.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/.src/textures"
OUT = ROOT / "art/materials"
SIDE, COLS = 2048, 4

# name, scan, metres a tile, mean linear reflectance, (r, g, b) balance, saturation, metallic, note
LAYERS = [
    ("brick", "brick_wall_09", 2.01, .175, (.97, 1., 1.03), .10, 0, "grey fired brick, thin lime joints"),
    ("plaster", "grey_plaster_02", 1.6, .46, (1.04, 1., .93), .55, 0, "aged lime plaster"),
    ("red_plaster", "red_plaster_weathered", 2.0, .16, (1.5, .72, .58), 1.1, 0, "red ochre limewash of palace walls"),
    ("lacquer", "wood_peeling_paint_weathered", .762, .5, None, 1., 0, "paint over timber: the paint takes the tint, bare wood does not"),
    ("timber", "rough_wood", .5, .13, (1.1, 1., .9), .8, 0, "weathered structural timber, grain along v"),
    ("planks", "weathered_planks", 2.0, .10, (1.1, 1., .88), .9, 0, "boards along v"),
    ("tile", "concrete_floor_worn_001", 3.0, .115, (.96, 1., 1.05), .3, 0, "fired clay roof tile body"),
    ("stone", "rock_tile_floor", 1.96, .27, (1.02, 1., .96), .7, 0, "dressed granite in courses"),
    ("court", "large_floor_tiles_02", 3.0, .2, (1., 1., 1.), .7, 0, "square grey courtyard brick"),
    ("alley", "brick_floor_003", 2.0, .13, (1., 1., .98), .35, 0, "brick on edge"),
    ("earth", "dry_ground_01", 4.0, .17, (1.12, 1., .84), 1., 0, "trodden loess"),
    ("leaves", "leaves_forest_ground", 1.26, .13, (1., 1., 1.), 1., 0, "leaf litter"),
    ("rammed", "clay_plaster", 2.0, .2, (1.1, 1., .82), .9, 0, "rammed earth and mud render"),
    ("bamboo", "bamboo_wall", 2.0, .16, (1., 1., 1.), .8, 0, "split bamboo"),
    ("thatch", "thatch_roof_angled", .54, .1, (1.15, 1., .8), .9, 0, "reed thatch"),
    ("cloth", "rough_linen", .271, .62, (1., 1., 1.), 0., 0, "plain weave, takes the tint"),
    ("metal", "rusty_metal_04", 2.0, .14, (1.05, 1., .92), .7, 1, "old iron and bronze"),
    ("path", "grey_stone_path", 1.8, .19, (1., 1., .97), .7, 0, "garden stones"),
    ("floor", "old_wood_floor", 3.0, .09, (1.15, 1., .82), .9, 0, "worn indoor boards"),
    ("rock", "rock_face_03", 2.7, .2, (1., 1., .97), .6, 0, "bedrock"),
]
LUMA = np.array([.2126, .7152, .0722], np.float32)


def linear(name, short):
    im = Image.open(SRC / f"{name}_{short}.jpg").convert("RGB").resize((SIDE, SIDE), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    return np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4) if short == "diff" else a


def encode(a):
    a = np.clip(a, 0, 1)
    return np.where(a <= .0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - .055)


def colour(name, scan, mean, balance, saturation):
    c = linear(scan, "diff")
    mask = np.ones(c.shape[:2], np.float32)
    if name == "lacquer":
        # Bare wood is the warm part of the scan. The paint is dark and neutral.
        warm = (c[..., 0] - c[..., 2]) / (c.max(-1) + .02)
        bare = np.clip((warm - .42) / .25, 0, 1)
        light = c @ LUMA
        paint = np.clip(.5 * (light / light[bare < .1].mean()) ** .45, .2, .8)
        wood = c * (.09 / max((c @ LUMA)[bare > .9].mean(), 1e-3))
        return paint[..., None] * (1 - bare[..., None]) + wood * bare[..., None], 1 - bare
    grey = (c @ LUMA)[..., None]
    c = grey + (c - grey) * saturation
    c = c * np.array(balance, np.float32)
    c = np.clip(c, 0, None)
    # Move the mean, keep highlights below white.
    c *= mean / (c @ LUMA).mean()
    return c / (1 + np.clip(c - .75, 0, None)), mask


def main():
    rows = -(-len(LAYERS) // COLS)
    albedo = Image.new("RGBA", (SIDE * COLS, SIDE * rows))
    relief = Image.new("RGBA", albedo.size)
    table = []
    for k, (name, scan, metres, mean, balance, saturation, metallic, note) in enumerate(LAYERS):
        at = (k % COLS * SIDE, k // COLS * SIDE)
        c, mask = colour(name, scan, mean, balance, saturation)
        albedo.paste(Image.fromarray((np.dstack([encode(c), mask]) * 255 + .5).astype(np.uint8), "RGBA"), at)
        n, arm = linear(scan, "nor"), linear(scan, "arm")
        relief.paste(Image.fromarray((np.dstack([n[..., 0], n[..., 1], arm[..., 1], arm[..., 0]]) * 255 + .5).astype(np.uint8), "RGBA"), at)
        table.append(dict(name=name, slice=k, metres=metres, metallic=metallic, scan=scan, note=note))
        print(name, "mean", round(float((c @ LUMA).mean()), 3))
    OUT.mkdir(parents=True, exist_ok=True)
    albedo.save(OUT / "albedo.webp", quality=90, method=4, exact=True)
    relief.save(OUT / "relief.webp", quality=82, method=4, exact=True)
    (OUT / "materials.json").write_text(json.dumps(dict(side=SIDE, columns=COLS, rows=rows, layers=table), indent=1) + "\n")


main()
