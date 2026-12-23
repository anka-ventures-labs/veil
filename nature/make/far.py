"""Packs the photographs of photograph.gd: art/nature/far_{albedo,relief}.webp,
one layer a tree, eight frames of 256 each, and writes frame sizes and layers
into art/nature/trees.json.

    v/bin/python nature/make/far.py <raw dir>
"""
import json, sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "props/make")]
import mesh
from bark import coded, importer, linear

OUT, F, ACROSS = mesh.ROOT / "art/nature", 256, 6


def shrink(a, k): return a.reshape(a.shape[0] // k, k, a.shape[1] // k, k, -1).mean((1, 3))


def main(raw):
    book = json.loads((OUT / "trees.json").read_text())
    frames = json.loads((raw / "frames.json").read_text())
    down = -(-len(book) // ACROSS)
    A = np.zeros((down * F * 2, ACROSS * F * 4, 4), np.uint8); R = np.full_like(A, 128)
    # Only what was photographed this time is replaced.
    if (OUT / "far_albedo.webp").exists():
        a, r = (np.array(Image.open(OUT / f"far_{k}.webp").convert("RGBA")) for k in ("albedo", "relief"))
        if a.shape == A.shape: A, R = a, r
    for name, row in book.items():
        row["frame"] = round(frames[name], 3)
        L = row["layer"]
        if not (raw / f"{name}_7_2.png").exists(): continue
        for k in range(8):
            pics = [np.asarray(Image.open(raw / f"{name}_{k}_{p}.png").convert("RGBA"), np.float32) / 255 for p in range(3)]
            hit = pics[0][..., 3:] > .5
            s = hit.shape[0] // F
            cover = shrink(hit.astype(np.float32), s)
            mean = lambda x: shrink(x * hit, s) / np.maximum(cover, 1e-6)
            colour, n, extra = mean(linear(pics[0][..., :3])), mean(pics[1][..., :3] * 2 - 1), mean(pics[2][..., :3])
            n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-6
            near = ndimage.distance_transform_edt(cover[..., 0] < .08, return_distances=False, return_indices=True)
            colour, n, extra = colour[near[0], near[1]], n[near[0], near[1]], extra[near[0], near[1]]
            y, x = L // ACROSS * F * 2 + k // 4 * F, L % ACROSS * F * 4 + k % 4 * F
            a = cover[..., 0].copy(); a[:1] = 0; a[:, :1] = 0; a[:, -1:] = 0
            A[y:y + F, x:x + F] = np.dstack([coded(np.clip(colour, 0, 1)), a]) * 255 + .5
            R[y:y + F, x:x + F] = np.clip(np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, extra[..., 0], extra[..., 1]]), 0, 1) * 255 + .5
    Image.fromarray(A, "RGBA").save(OUT / "far_albedo.webp", quality=84, alpha_quality=90, method=4, exact=True)
    Image.fromarray(R, "RGBA").save(OUT / "far_relief.webp", quality=76, alpha_quality=60, method=4, exact=True)
    for k in ("albedo", "relief"): importer(OUT / f"far_{k}.webp", ACROSS, down)
    (OUT / "trees.json").write_text(json.dumps(book, indent=1) + "\n")
    print("layers", len(book), A.shape)


if __name__ == "__main__": main(Path(sys.argv[1]))
