#!/usr/bin/env python3
"""How a building is drawn from far off: its solid form with the surfaces of
the real one, some two hundred triangles each.

    python city/kit/plain.py            all of them, into art/city/plain.bin and plain.json

world/city.gd joins those of a block into one mesh for places that ask for it
(`plain_from` in place.json). Run it again when a building of the kit changes.
"""
import gzip
import json
import multiprocessing as mp
import sys
import zlib
from pathlib import Path

import numpy as np
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import ROOT, registry
from kit import Kit

SMALL = .30                     # square metres under which a face is let go


def scene(p, t): s = rs.EmbreeScene(); TriangleMesh(s, p.astype(np.float32), t.astype(np.int32)); return s


def plain(name):
    k = Kit(zlib.crc32(name.encode()) & 0xffff); k.shut = False; registry()[name](k)
    p, n, uv, sl, fin, col, tri = k.m.gather(); real = scene(p, tri)
    P, base, T = [], 0, []
    for a, t in k.solids:
        size = np.ptp(a, 0)
        if np.sort(size)[1] < .5: continue                          # posts, rails, counters
        P.append(a); T.append(t + base); base += len(a)
    if not P: return name, np.zeros((0, 14), np.float32)
    P, T = np.concatenate(P), np.concatenate(T); form = scene(P, T); v = P[T]
    N = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); area = np.linalg.norm(N, axis=1) / 2; ok = area > SMALL; v, N, area = v[ok], N[ok] / (2 * area[ok, None]), area[ok]
    w = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4]], float); w /= w.sum(1, keepdims=True); at = np.einsum("sk,tkd->tsd", w, v)                           # four points on each face
    # Kept is only what somebody outside can see.
    rng = np.random.default_rng(3); D = rng.normal(size=(40, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True); D[:, 1] = np.abs(D[:, 1]) * 1.; seen = np.zeros(len(v), bool)
    for d in D:
        side = np.sign(N @ d)[:, None]; o = at + (N * .03)[:, None]; q = o.reshape(-1, 3).astype(np.float32); hit = form.run(q, np.broadcast_to(d.astype(np.float32), q.shape).copy(), query="INTERSECT").reshape(at.shape[:2]); seen |= ((hit < 0).any(1)) & (side[:, 0] > 0)
    low = (at[..., 1].max(1) < -.1) & (N[:, 1] < .5) | (N[:, 1] < -.7); keep = seen & ~low; v, N, at = v[keep], N[keep], at[keep]
    # What the real one is made of there: the first face met coming in from outside.
    o = (at + N[:, None] * 1.0).reshape(-1, 3).astype(np.float32); d = np.repeat(-N, 4, 0).astype(np.float32); r = real.run(o, d, output=1); hit = (r["geomID"] >= 0) & (r["tfar"] < 2.2); i = tri[np.where(hit, r["primID"], 0), 0]
    S = np.where(hit, sl[i], -99).reshape(-1, 4); C = col[i][:, :3].reshape(-1, 4, 3); F = fin[i].reshape(-1, 4); out = []
    for t in range(len(v)):
        good = S[t] > -1; s = np.bincount(S[t][good].astype(int)).argmax() if good.any() else 0; m = S[t] == s; c = C[t][m].mean(0) if m.any() else np.array([.5, .5, .5]); f = F[t][m].mean() if m.any() else 0
        a = np.array([-N[t][2], 0, N[t][0]]) if abs(N[t][1]) < .95 else np.array([1., 0, 0]); a /= np.linalg.norm(a); b = np.cross(N[t], a)
        # Under an eave and at the foot it is darker: a quarter of a sky for what faces down, most of one for walls.
        sky = .95 if N[t][1] > .3 else .30 if N[t][1] < -.2 else .62
        for q in v[t][[0, 2, 1]]: out.append(np.concatenate([q, N[t], [q @ a, q @ b, s, f], c, [sky]]))
    return name, np.array(out, np.float32).reshape(-1, 14)


def main():
    names = sorted(n for n in registry() if (ROOT / f"art/city/{n}.glb").exists()); data, rows, at = [], {}, 0
    with mp.Pool(3) as pool:
        for name, a in pool.imap(plain, names): rows[name] = [at, len(a)]; at += len(a); data.append(a)
    raw = np.concatenate(data).tobytes(); (ROOT / "art/city/plain.bin").write_bytes(gzip.compress(raw, 9, mtime=0)); (ROOT / "art/city/plain.json").write_text(json.dumps(dict(floats=14, count=at, rows=rows), separators=(",", ":")) + "\n")
    print(len(names), "forms,", at // 3, "triangles,", (ROOT / "art/city/plain.bin").stat().st_size // 1024, "kB", {n: rows[n][1] // 3 for n in ("shop_b", "house_main", "tenement", "city_wall", "yard_wall", "hall_yamen", "warehouse") if n in rows})


if __name__ == "__main__": main()
