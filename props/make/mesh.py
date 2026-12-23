"""What a Python builder hands to props/make/bake.gd: raw arrays and a header.

bake.gd simplifies, adds tangents and levels of detail and writes the .res
that the game loads.
"""
import json
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
BAKE = ROOT / "art/.src/bake"


def write(name, out, surfaces, **extra):
    """surfaces: dicts of name, vertex, normal, uv, index and optionally uv2,
    color, custom0 (n,4), tangent. out: folder under art/. extra: target
    triangles, lods, keep (never simplify), size..."""
    BAKE.mkdir(parents=True, exist_ok=True)
    blob, head = bytearray(), []
    for s in surfaces:
        row = {"name": s["name"], "arrays": {}, "target": int(s.get("target", 0))}
        for key in ("vertex", "normal", "tangent", "uv", "uv2", "color", "custom0", "index"):
            a = s.get(key)
            if a is None: continue
            a = np.ascontiguousarray(a, np.int32 if key == "index" else np.float32)
            row["arrays"][key] = [len(blob), a.size]
            blob += a.tobytes()
        head.append(row)
    (BAKE / f"{name}.bin").write_bytes(blob)
    (BAKE / f"{name}.json").write_text(json.dumps(dict(name=name, out=out, surfaces=head, **extra)))
