"""Six bark scans into two texture arrays, art/nature/bark_{albedo,relief}.webp."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "props/make"))
import mesh, sources

OUT = mesh.ROOT / "art/nature"
SIDE, ACROSS, DOWN = 1024, 3, 2
# scan, mean colour it is brought to (linear), how much of its own hue is kept
LAYERS = [
    ("pine_bark", (.105, .078, .062), .9),
    ("bark_willow_02", (.120, .105, .088), .7),
    ("tree_bark_03", (.135, .122, .104), .25),
    ("bark_brown_01", (.135, .118, .096), .35),
    ("metasequoia_bark", (.120, .085, .064), .8),
    ("sakura_bark", (.130, .108, .092), .7),
]


def importer(path, across, down, normal=False):
    (path.parent / (path.name + ".import")).write_text(
        '[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\n'
        f'source_file="res://{path.relative_to(mesh.ROOT)}"\n\n[params]\n\n'
        "compress/mode=2\ncompress/high_quality=true\ncompress/lossy_quality=0.7\ncompress/uastc_level=0\ncompress/rdo_quality_loss=0.0\n"
        f"compress/hdr_compression=1\ncompress/channel_pack=1\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal={across}\nslices/vertical={down}\n")


def linear(a): return np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
def coded(a): return np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 0, None) ** (1 / 2.4) - .055)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    A = np.zeros((SIDE * DOWN, SIDE * ACROSS, 3), np.uint8)
    R = np.zeros((SIDE * DOWN, SIDE * ACROSS, 4), np.uint8)
    for i, (name, mean, hue) in enumerate(LAYERS):
        files = sources.texture(name, "1k")
        load = lambda k: np.asarray(Image.open(files[k]).convert("RGB").resize((SIDE, SIDE), Image.LANCZOS), np.float32) / 255
        d, n, a = linear(load("diff")), load("nor"), load("arm")
        grey = d @ np.array([.25, .6, .15], np.float32)
        d = grey[..., None] * (1 - hue) + d * hue
        d *= np.array(mean) / d.mean((0, 1))
        y, x = i // ACROSS * SIDE, i % ACROSS * SIDE
        A[y:y + SIDE, x:x + SIDE] = np.clip(coded(np.clip(d, 0, 1)) * 255 + .5, 0, 255)
        R[y:y + SIDE, x:x + SIDE] = np.clip(np.dstack([n[..., 0], n[..., 1], a[..., 1], a[..., 0]]) * 255 + .5, 0, 255)
        sources.forget(*[f"textures/{name}_{k}.jpg" for k in files])
        print(name, d.mean((0, 1)).round(3))
    Image.fromarray(A).save(OUT / "bark_albedo.webp", quality=88, method=6)
    Image.fromarray(R, "RGBA").save(OUT / "bark_relief.webp", quality=82, alpha_quality=70, method=6, exact=True)
    for k in ("albedo", "relief"): importer(OUT / f"bark_{k}.webp", ACROSS, DOWN)


if __name__ == "__main__": main()
