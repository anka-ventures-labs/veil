#!/usr/bin/env python3
"""Takes the finished chassis rifle into the game and cuts a light one from it.

    v/bin/pip install xatlas fast-simplification
    v/bin/python props/make/rifle.py <folder with chassis_rifle.gltf>
    then props/make/bake.gd, then --headless --import

The model is "Sniper Rifle" by awakov_dawid, CC BY 4.0, already dressed by
Atum World's tools/weapons/dress.py. Here its pictures become WebP and are
marked for compression with mipmaps; the geometry is copied as it is.
"""
import json, sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import mesh, rays

OUT = mesh.ROOT / "art/rifle"
LOW, SIDE = 4200, 1024
SKIP = ("Bipod", "Trigger")


def importer(path, normal):
    f = path.parent / (path.name + ".import")
    if f.exists(): return
    f.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                 f'source_file="res://{path.relative_to(mesh.ROOT)}"\n\n[params]\n\n'
                 f"compress/mode=2\ncompress/high_quality={'false' if normal else 'true'}\ncompress/lossy_quality=0.7\ncompress/normal_map={1 if normal else 2}\n"
                 "compress/channel_pack=1\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n")


def adopt(src):
    d = json.loads((src / "chassis_rifle.gltf").read_text()); was = now = 0
    for im in d["images"]:
        a = src / im["uri"]; b = OUT / (a.stem + ".webp"); normal = a.stem.endswith("_normal")
        Image.open(a).convert("RGB").save(b, quality=92 if normal else 88, method=6)
        was += a.stat().st_size; now += b.stat().st_size
        im["uri"] = b.name; im["mimeType"] = "image/webp"; importer(b, normal)
    (OUT / "chassis_rifle.gltf").write_text(json.dumps(d, separators=(",", ":")))
    (OUT / "chassis_rifle.bin").write_bytes((src / "chassis_rifle.bin").read_bytes())
    print("pictures %.1f MB, were %.1f" % (now / 1e6, was / 1e6))


def light(src):
    import fast_simplification, xatlas
    d = json.loads((src / "chassis_rifle.gltf").read_text()); blob = (src / "chassis_rifle.bin").read_bytes()
    def acc(i):
        a = d["accessors"][i]; v = d["bufferViews"][a["bufferView"]]; n = dict(VEC3=3, VEC2=2, VEC4=4, SCALAR=1)[a["type"]]
        return np.frombuffer(blob, {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]], a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)
    P, N, T, U, F, M = [], [], [], [], [], []; base = 0
    for node in d["nodes"]:
        if "mesh" not in node or node["name"] in SKIP: continue
        for p in d["meshes"][node["mesh"]]["primitives"]:
            t = p["attributes"]; v = acc(t["POSITION"]) + np.float32(node.get("translation", (0, 0, 0)))
            f = acc(p["indices"]).reshape(-1, 3).astype(np.int64)
            P.append(v); N.append(acc(t["NORMAL"])); T.append(acc(t["TANGENT"])); U.append(acc(t["TEXCOORD_0"])); F.append(f + base); M.append(np.full(len(f), p["material"])); base += len(v)
    P, N, T, U, F, M = (np.concatenate(x) for x in (P, N, T, U, F, M))
    # Weld by place, thin out, and drop what is left of screw heads.
    at, back = np.unique(np.round(P, 5), axis=0, return_inverse=True); f = back.ravel()[F]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    v, f = fast_simplification.simplify(at.astype(np.float32), f.astype(np.int32), target_count=LOW, agg=3)
    print("from", len(F), "to", len(f), "triangles")
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); un = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-20)
    # Soft under 50 degrees.
    corner = np.zeros((len(f), 3, 3)); order = np.argsort(f.ravel(), kind="stable"); s = np.searchsorted(f.ravel()[order], np.arange(len(v) + 1))
    for i in range(len(v)):
        c = order[s[i]:s[i + 1]]; t = c // 3; corner[t, c % 3] = (un[t] @ un[t].T > np.cos(np.radians(50))) @ n[t]
    corner /= np.linalg.norm(corner, axis=-1, keepdims=True) + 1e-20
    key = np.round(np.c_[v[f.ravel()], corner.reshape(-1, 3)] * 1e5).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    lv, ln, lf = v[f.ravel()][first], corner.reshape(-1, 3)[first], inv.ravel().reshape(-1, 3)
    remap, lf, luv = xatlas.parametrize(lv.astype(np.float32), lf.astype(np.uint32), ln.astype(np.float32))
    lv, ln, lf = lv[remap], ln[remap], lf.astype(np.int64)
    # Where each texel lies.
    S = SIDE * 2; tri = np.full((S, S), -1); bary = np.zeros((S, S, 3), np.float32)
    for k, t in enumerate(lf):
        p = luv[t] * S; lo = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0); hi = np.minimum(np.ceil(p.max(0)).astype(int) + 1, S)
        yy, xx = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]; q = np.stack([xx + .5, yy + .5], -1) - p[0]
        e1, e2 = p[1] - p[0], p[2] - p[0]; det = e1[0] * e2[1] - e1[1] * e2[0]
        if abs(det) < 1e-9: continue
        b = (q[..., 0] * e2[1] - q[..., 1] * e2[0]) / det; c = (e1[0] * q[..., 1] - e1[1] * q[..., 0]) / det
        ok = (b >= -.02) & (c >= -.02) & (b + c <= 1.02)
        tri[yy[ok], xx[ok]] = k; bary[yy[ok], xx[ok]] = np.stack([1 - b - c, b, c], -1)[ok]
    on = tri >= 0; t = lf[tri[on]]; w = bary[on][..., None]
    pos, nor = (lv[t] * w).sum(1), (ln[t] * w).sum(1); nor /= np.linalg.norm(nor, axis=1, keepdims=True)
    e1, e2 = lv[lf[:, 1]] - lv[lf[:, 0]], lv[lf[:, 2]] - lv[lf[:, 0]]; u1, u2 = luv[lf[:, 1]] - luv[lf[:, 0]], luv[lf[:, 2]] - luv[lf[:, 0]]
    det = u1[:, 0] * u2[:, 1] - u1[:, 1] * u2[:, 0]; tan = (e1 * u2[:, 1:] - e2 * u1[:, 1:]) * np.sign(det)[:, None]; hand = np.sign(det)
    tv = np.zeros_like(lv, dtype=float); np.add.at(tv, lf.ravel(), np.repeat(tan, 3, 0)); hv = np.zeros(len(lv)); np.add.at(hv, lf.ravel(), np.repeat(hand, 3)); hv = np.where(hv < 0, -1.0, 1.0)
    tv -= ln * (tv * ln).sum(1, keepdims=True); tv /= np.linalg.norm(tv, axis=1, keepdims=True) + 1e-20
    # Look back at the full model from just outside.
    scene = rays.Scene(P, F); hit = np.full(len(pos), -1, np.int64); uv = np.zeros((len(pos), 2)); dist = np.full(len(pos), 9.0)
    for way in (1, -1):
        g, a = rays.look(scene, (pos + nor * .006 * way).astype(np.float32), (-nor * way).astype(np.float32), .02)
        near = (g >= 0) & (np.abs(a[:, 0] - .006) < dist); hit[near] = g[near]; uv[near] = a[near, 1:]; dist[near] = np.abs(a[near, 0] - .006)
    print("texels that found nothing: %.1f%%" % (100 * (hit < 0).mean()))
    good = hit >= 0; g = F[hit[good]]; b = np.c_[1 - uv[good].sum(1), uv[good]][..., None]
    hn, ht, hu = (N[g] * b).sum(1), (T[g][..., :3] * b).sum(1), (U[g] * b).sum(1); hs = T[g[:, 0], 3]
    colour, surf, bump = np.zeros((good.sum(), 3)), np.zeros((good.sum(), 3)), np.zeros((good.sum(), 3))
    for m, mat in enumerate(d["materials"]):
        i = M[hit[good]] == m
        if not i.any(): continue
        pic = lambda ref: np.asarray(Image.open(src / d["images"][d["textures"][ref["index"]]["source"]]["uri"]).convert("RGB").resize((512, 512), Image.LANCZOS), np.float32) / 255
        px = (np.floor((hu[i] % 1) * 512).astype(int) % 512); at_ = (px[:, 1], px[:, 0])
        colour[i], surf[i], bump[i] = pic(mat["pbrMetallicRoughness"]["baseColorTexture"])[at_], pic(mat["pbrMetallicRoughness"]["metallicRoughnessTexture"])[at_], pic(mat["normalTexture"])[at_] * 2 - 1
    hn /= np.linalg.norm(hn, axis=1, keepdims=True); hb = np.cross(hn, ht) * hs[:, None]
    full = ht * bump[:, :1] + hb * bump[:, 1:2] + hn * bump[:, 2:]; full /= np.linalg.norm(full, axis=1, keepdims=True) + 1e-9
    lt = (tv[t] * w).sum(1)[good]; lt /= np.linalg.norm(lt, axis=1, keepdims=True) + 1e-9; lnn = nor[good]; lb = np.cross(lnn, lt) * hv[t[good][:, 0]][:, None]
    # glTF pictures hang from the top as ours do; Y of the normal points up the page.
    small = np.stack([(full * lt).sum(1), -(full * lb).sum(1), (full * lnn).sum(1)], 1)
    A, R = np.zeros((S, S, 4)), np.zeros((S, S, 4)); ys, xs = np.nonzero(on); ys, xs = ys[good], xs[good]
    A[ys, xs] = np.c_[colour, surf[:, 2]]; R[ys, xs] = np.c_[small[:, :2] * .5 + .5, surf[:, 1], surf[:, 0]]
    have = np.zeros((S, S), bool); have[ys, xs] = True
    near = ndimage.distance_transform_edt(~have, return_distances=False, return_indices=True)
    for X, name in ((A, "albedo"), (R, "relief")):
        X = X[near[0], near[1]].reshape(SIDE, 2, SIDE, 2, 4).mean((1, 3)); f_ = OUT / f"rifle_low_{name}.webp"
        Image.fromarray((np.clip(X, 0, 1) * 255 + .5).astype(np.uint8)).save(f_, quality=88, alpha_quality=88, method=6, exact=True); importer(f_, False)
    mesh.write("rifle_low", "rifle", [dict(name="own", vertex=lv, normal=ln, tangent=np.c_[tv, -hv], uv=luv, index=lf[:, ::-1].ravel())], lods=False)


def main(src):
    OUT.mkdir(parents=True, exist_ok=True); adopt(src); light(src)
    print("%.1f MB" % (sum(f.stat().st_size for f in OUT.iterdir()) / 1e6))


if __name__ == "__main__": main(Path(sys.argv[1]))
