#!/usr/bin/env python3
"""Writes art/materials/cloud.png: three octaves of value noise that tile, 32
units across. Shaders read stains and wear from it for the price of one
lookup."""
from pathlib import Path
import numpy as np
from PIL import Image

SIDE, UNITS = 512, 32


def octave(cells, seed):
    grid = np.random.default_rng(seed).random((cells, cells))
    p = np.arange(SIDE) * cells / SIDE
    i = np.floor(p).astype(int)
    f = p - i
    f = f * f * (3 - 2 * f)
    j = (i + 1) % cells
    a = grid[i][:, i] * (1 - f) + grid[i][:, j] * f
    b = grid[j][:, i] * (1 - f) + grid[j][:, j] * f
    return a * (1 - f[:, None]) + b * f[:, None]


field = octave(UNITS, 1) * .55 + octave(round(UNITS * 2.7), 2) * .3 + octave(round(UNITS * 7.1), 3) * .15
Image.fromarray(np.uint8(field * 255 + .5)).save(Path(__file__).resolve().parent.parent / "art/materials/cloud.png")
