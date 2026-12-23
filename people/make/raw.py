"""Reads what extract.gd writes."""
import json
from pathlib import Path

import numpy as np


def square(m):
    """3x4 rows to 4x4."""
    m = np.asarray(m, float).reshape(-1, 3, 4)
    out = np.zeros((len(m), 4, 4))
    out[:, :3] = m
    out[:, 3, 3] = 1
    return out


class Raw:
    def __init__(self, path):
        path = Path(path)
        self.info = json.loads(path.with_suffix(".json").read_text())
        blob = path.with_suffix(".bin").read_bytes()
        self.a = {}
        for k, v in self.info["arrays"].items():
            n = int(np.prod(v["shape"]))
            self.a[k] = np.frombuffer(blob, "<" + v["kind"], n, v["at"]).reshape(v["shape"]).copy()
        self.bones = self.info.get("bones", [])
        self.parents = self.info.get("parents", [])
        if "rest" in self.a and "rig" in self.info:
            self.rest = square(self.a["rest"])
            self.rig = square(self.info["rig"])[0]
            self.world = chain(self.rest, self.parents, self.rig)

    def part(self, word):
        for p in self.info["parts"]:
            if word in p["material"]:
                return p
        return None


def chain(local, parents, top=None):
    """Global transforms from local ones. Parents may come later than children."""
    local = np.asarray(local)
    out = [None] * len(parents)

    def go(i):
        if out[i] is None:
            p = parents[i]
            up = (np.eye(4) if top is None else top) if p < 0 else go(p)
            out[i] = up @ local[..., i, :, :]
        return out[i]

    for i in range(len(parents)):
        go(i)
    return np.stack(out, -3)
