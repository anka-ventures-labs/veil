"""Ground heights from the public terrain tiles (Terrarium PNG on AWS Open
Data): height = R*256 + G + B/256 - 32768 metres. In China they carry SRTM.
"""
import io, math, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

URL = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"


def pixel(lon, lat, z):
    """Web Mercator pixel, fractional."""
    n = 256 * 2 ** z
    s = math.sin(math.radians(lat))
    return (lon + 180) / 360 * n, (.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * n


def lonlat(px, py, z):
    n = 256 * 2 ** z
    return px / n * 360 - 180, math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * py / n))))


def metres(lat, z): return 40075016.7 * math.cos(math.radians(lat)) / (256 * 2 ** z)


def tile(z, x, y, folder):
    f = Path(folder) / f"{z}_{x}_{y}.png"
    if not f.exists():
        ask = urllib.request.Request(URL.format(z=z, x=x, y=y), headers={"User-Agent": "asset-fetch/1.0"})
        f.write_bytes(urllib.request.urlopen(ask, timeout=60).read())
    p = np.asarray(Image.open(io.BytesIO(f.read_bytes())).convert("RGB"), np.float32)
    return p[..., 0] * 256 + p[..., 1] + p[..., 2] / 256 - 32768


def patch(z, x0, y0, x1, y1, folder):
    """Tiles x0..x1, y0..y1 inclusive as one array; its corner is pixel (256*x0, 256*y0)."""
    want = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]
    with ThreadPoolExecutor(8) as pool: got = list(pool.map(lambda t: tile(z, *t, folder), want))
    w = x1 - x0 + 1
    return np.concatenate([np.concatenate(got[i:i + w], 1) for i in range(0, len(got), w)], 0)
