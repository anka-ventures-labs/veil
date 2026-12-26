#!/usr/bin/env python3
"""Takes the olive out of the sleeves of Atum World's arms, so that the game can
dye them as the rest of what the player wears (game/player/held.gd).

    python3 props/make/sleeve.py <atum-world>

Reads assets/hands/field there and writes art/hands/field/colour.webp.bin. Skin
stays as it is: the green of `surface` says how much of it there is.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent.parent
src = Path(sys.argv[1]) / "assets/hands/field"
look = Image.open(src / "colour.webp.bin").convert("RGB")
c = np.asarray(look, float) / 255
skin = np.asarray(Image.open(src / "surface.webp.bin").convert("RGB").resize(look.size, Image.BILINEAR), float)[..., 1:2] / 255
line = np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
grey = (line @ [.2126, .7152, .0722])[..., None].repeat(3, -1)
cloth = (skin[..., 0] < .05) & (c.sum(-1) > .02)
# Lighter, so that a pale dye does not have to lift the noise of a dark picture.
grey *= .18 / grey[cloth].mean()
out = grey * (1 - skin) + line * skin
out = np.clip(np.where(out < .0031308, out * 12.92, 1.055 * np.maximum(out, 1e-6) ** (1 / 2.4) - .055), 0, 1)
Image.fromarray((out * 255 + .5).astype(np.uint8)).save(ROOT / "art/hands/field/colour.webp.bin", "WEBP", quality=92, method=6)
print("cloth on average %.3f" % out[cloth].mean())
