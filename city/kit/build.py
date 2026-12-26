#!/usr/bin/env python3
"""Builds the city's buildings.

    python city/kit/build.py                 everything, into art/city
    python city/kit/build.py shop_a pagoda   some of it
    --out DIR   somewhere else   --fast   fewer rays

Needs numpy and embreex: uv venv, then uv pip install numpy embreex.
"""
import importlib
import json
import multiprocessing as mp
import sys
import time
import zlib
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake
from glb import File
from kit import Kit

ROOT = Path(__file__).resolve().parents[2]
MODULES = ["houses", "halls", "palace", "pagoda", "towers", "walls", "street", "farm", "fort", "capital", "court"]


def registry():
    out = {}
    for name in MODULES:
        mod = importlib.import_module(name)
        for key in getattr(mod, "TYPES", [n for n, f in vars(mod).items() if callable(f) and getattr(f, "__module__", "") == name and f.__code__.co_varnames[:f.__code__.co_argcount] == ("k",)]):
            out[key] = getattr(mod, key)
    return out


def surfaces(f, mesh, scene, at, ground):
    p, n, uv, sl, fin, col, tri = mesh.gather()
    q = p + np.asarray(at, np.float32)
    sky, scene = bake.sky_share(q, n, tri, scene, ground, (sl[tri[:, 0]] < 0) & (col[tri[:, 0], 1] < .5))
    w = (sl < 0) & (col[:, 1] < .5)
    if w.any(): sky[w] = np.maximum(sky[w], .85 * scene.see(q[w].astype(float), -n[w].astype(float))[0])   # daylight comes through paper
    col = np.concatenate([col, sky[:, None]], 1)
    out = []
    for kind in (0, 1):
        mine = (sl[tri[:, 0]] < 0) == bool(kind)
        if not mine.any(): continue
        used = np.unique(tri[mine]); back = np.zeros(len(p), np.int64); back[used] = np.arange(len(used))
        out.append(f.surface(p[used], back[tri[mine]], kind, n[used], uv[used], None if kind else np.stack([sl[used], fin[used]], 1), col[used]))
    return out, scene, len(tri)


def make(job):
    name, out, fast = job
    t = time.time()
    if fast: bake.DIRS = 64
    k = Kit(zlib.crc32(name.encode()) & 0xffff)
    k.shut = name.startswith(("house_main", "house_wing", "house_poor"))
    try: registry()[name](k)
    except Exception:
        import traceback
        return name, traceback.format_exc().strip().splitlines()[-7:]
    f = File()
    s, scene, count = surfaces(f, k.m, None, (0, 0, 0), k.ground)
    f.node("mesh", s)
    p, tri, base = [], [], 0
    for a, b in k.solids: p.append(a); tri.append(b + base); base += len(a)
    p, tri = np.concatenate(p), np.concatenate(tri)
    f.node("solid", [f.surface(p, tri, 2)])
    for leaf, at, mesh in k.leaves:
        s, _, c = surfaces(f, mesh, scene, at, k.ground)
        f.node(leaf, s, at); count += c
    v = k.m.gather()[0]; lo, hi = v.min(0), v.max(0)
    f.save(Path(out) / f"{name}.glb")
    r = lambda q: [round(float(x), 3) for x in q]
    doc = dict(size=r(hi - lo), low=r(lo), high=r(hi), boxes=k.boxes, rooms=k.rooms, lanterns=k.lanterns, lamps=k.lamps, doors=k.doors, marks=k.marks, stairs=k.stairs, triangles=count, solid=len(tri))
    (Path(out) / f"{name}.json").write_text(json.dumps(doc, separators=(",", ":")) + "\n")
    return name, count, len(tri), (Path(out) / f"{name}.glb").stat().st_size, time.time() - t


def main():
    args = sys.argv[1:]
    out = ROOT / "art/city"
    if "--out" in args: i = args.index("--out"); out = Path(args[i + 1]); del args[i:i + 2]
    fast = "--fast" in args
    names = [a for a in args if not a.startswith("--")] or list(registry())
    out.mkdir(parents=True, exist_ok=True)
    with mp.Pool(min(4, len(names))) as pool:
        for row in pool.imap_unordered(make, [(n, str(out), fast) for n in names]):
            if len(row) == 2: print(row[0], "FAILED", *row[1], sep="\n  "); continue
            n, c, s, b, t = row
            print(f"{n:16s} {c:7d} triangles  solid {s:4d}  {b / 1e6:5.2f} MB  {t:5.1f} s", flush=True)


if __name__ == "__main__": main()
