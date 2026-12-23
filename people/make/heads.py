"""Faces for the city from Rocketbox heads.

The heads of one sex share the points of the face, and all heads share one
layout of the picture. So each face is moved to one clean skull, wears one
combed-back hairline, and faces can be mixed into new people.
  python3 people/make/heads.py WORK ART"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from scipy.sparse import coo_matrix, diags, identity
from scipy.sparse.csgraph import connected_components
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree

from out import curvature, normals, open_sky, write
from rig import Rig

SIZE, SRC = 1024, 2048
FILES = {"m008": "Business_Male_02", "m017": "Male_Adult_09", "m024": "Male_Adult_10", "m018": "Business_Male_07",
         "m015": "Business_Male_04", "sm024": "Military_Male_02", "sm004": "Military_Male_03", "m012": "Male_Adult_14",
         "f003": "Female_Adult_03", "f011": "Female_Adult_11", "f013": "Sports_Female_02", "f202": "Female_Adult_06"}
# name: sources with shares, skin as sRGB on the cheek, and what is done to it.
# Reflectance of East Asian faces averages near L* 62, a* 10, b* 18 (Xiao et
# al. 2017, Skin Research and Technology), darker for people who work outdoors.
PEOPLE = {
    "m1": ([("m008", 1)], (186, 145, 119), {}),
    "m2": ([("m017", 1)], (181, 140, 113), {}),
    "m3": ([("m024", 1)], (178, 136, 107), {}),
    "m4": ([("sm024", 1)], (160, 118, 90), {}),
    "m5": ([("m018", 0.65), ("m017", 0.35)], (174, 131, 105), {"grey": 0.75}),
    "m6": ([("m012", 0.5), ("m017", 0.5)], (170, 127, 99), {"grey": 0.2}),
    "m7": ([("m008", 0.5), ("sm024", 0.5)], (165, 122, 94), {}),
    "m8": ([("m017", 0.45), ("m024", 0.55)], (172, 130, 101), {}),
    "m9": ([("m015", 0.45), ("m017", 0.55)], (168, 126, 99), {}),
    "m10": ([("sm004", 0.45), ("m008", 0.55)], (163, 119, 90), {}),
    "m11": ([("m018", 0.55), ("sm024", 0.45)], (150, 108, 81), {"grey": 0.45, "old": 0.35}),
    "m12": ([("m012", 0.45), ("m008", 0.55)], (179, 137, 111), {"grey": 0.1}),
    "f1": ([("f003", 1)], (190, 149, 125), {}),
    "f2": ([("f011", 1)], (180, 138, 111), {}),
    "f3": ([("f013", 1)], (188, 147, 122), {}),
    "f4": ([("f202", 1)], (176, 134, 109), {}),
    "f5": ([("f003", 0.5), ("f011", 0.5)], (178, 136, 110), {}),
    "f6": ([("f013", 0.5), ("f202", 0.5)], (172, 129, 102), {}),
    "f7": ([("f202", 0.7), ("f011", 0.3)], (168, 125, 99), {"old": 0.8, "grey": 0.7}),
    "f8": ([("f011", 0.4), ("f202", 0.6)], (162, 119, 92), {"old": 0.25}),
    "s1": ([("m015", 0.4), ("m024", 0.6)], (176, 134, 107), {"shaved": True}),
    "s2": ([("m018", 0.7), ("m008", 0.3)], (172, 129, 102), {"shaved": True}),
    "s3": ([("m017", 0.6), ("sm024", 0.4)], (165, 122, 95), {"shaved": True}),
    "s4": ([("m008", 0.8), ("m017", 0.2)], (182, 141, 115), {"shaved": True}),
}
U = ([0, 0.18, 0.82, 1], [0, 0.09, 0.91, 1])
V = ([0, 0.08, 0.50, 0.82], [0, 0.05, 0.72, 0.82])
EYE = ((0.2, 0.868, 0.327, 0.996), (0.2, 0.834, 0.36, 0.995))
MOUTH = ((0.0, 0.615, 0.2, 1.0), (0.0, 0.83, 0.17, 1.0))


def to_linear(c):
    c = np.asarray(c, float) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055) * 255


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def islands(part):
    i, n = part["index"], len(part["at"])
    _, l = connected_components(coo_matrix((np.ones(len(i) * 2), (np.r_[i[:, 0], i[:, 1]], np.r_[i[:, 1], i[:, 2]])), shape=(n, n)))
    return l


def kind_of(part):
    """0 face, 1 mouth, 2 eye, -1 hair and ornaments, for each point."""
    l, out = islands(part), np.full(len(part["at"]), -1)
    uv = part["uv"]
    for q in range(l.max() + 1):
        m = l == q
        lo, hi = uv[m].min(0), uv[m].max(0)
        if np.linalg.norm(uv[m] - [0.5, 0.345], axis=1).min() < 0.02:
            out[m] = 0
        elif lo[0] > 0.2 and hi[0] < 0.325 and lo[1] > 0.87:
            out[m] = 2
        elif hi[0] < 0.2 and lo[1] > 0.6 and hi[1] <= 0.997 and m.sum() > 8 and not (lo[0] > 0.12 and hi[1] < 0.825):
            out[m] = 1
        elif m.sum() == 5 and 0.28 < lo[1] < 0.29:
            out[m] = 0
    return out


def remap(uv, kind):
    out = np.stack([np.interp(uv[:, 0], *U), np.interp(uv[:, 1], *V)], 1)
    for k, (a, b) in ((1, MOUTH), (2, EYE)):
        m = kind == k
        for c in (0, 1):
            out[m, c] = b[c] + (uv[m, c] - a[c]) / (a[c + 2] - a[c]) * (b[c + 2] - b[c])
    return out


def resample(image, size):
    """The source picture in the denser layout."""
    y, x = np.mgrid[0:size, 0:size] + 0.5
    x, y = x / size, y / size
    u, v = np.interp(x, U[1], U[0]), np.interp(y, V[1], V[0])
    for a, b in (MOUTH, EYE):
        m = (x >= b[0]) & (x < b[2] + 0.01) & (y >= b[1] - 0.004)
        u = np.where(m, a[0] + (x - b[0]) / (b[2] - b[0]) * (a[2] - a[0]), u)
        v = np.where(m, a[1] + (y - b[1]) / (b[3] - b[1]) * (a[3] - a[1]), v)
    n = image.shape[0]
    # The face is shrunk by about 1.3, the rest more, so soften a little first.
    return np.stack([map_coordinates(gaussian_filter(image[..., c], 0.45 * SIZE / size), [v * n - 0.5, u * n - 0.5], order=1, mode="nearest") for c in range(image.shape[2])], -1)


class Source:
    def __init__(self, work, name):
        self.name = name
        self.rig = Rig(work / "raw" / FILES[name])
        self.part = self.rig.part("head")
        self.kind = kind_of(self.part)
        pick = lambda p: np.asarray(Image.open(work / "tex" / f"{name}_head_{p}.webp").convert("RGB")).astype(float)
        self.color = pick("color")
        self.normal = pick("normal") / 127.5 - 1
        self.gloss = pick("specular").max(-1) / 255
        self.hair = hair_share(self.color)


def grid(n=SRC):
    y, x = np.mgrid[0:n, 0:n]
    return (x + 0.5) / n, (y + 0.5) / n


def hair_share(rgb):
    """Dark, nearly neutral and off the face."""
    x, y = grid()
    light = gaussian_filter(rgb @ [0.2126, 0.7152, 0.0722], 3)
    top, low = gaussian_filter(rgb.max(-1), 3), gaussian_filter(rgb.min(-1), 3)
    dark = 1 - step(light, 55, 105)
    grey = 1 - step((top - low) / np.maximum(top, 1), 0.5, 0.62)
    # Brows, eyes, nostrils and lips are dark too.
    off = 1.0
    for cx, cy, rx, ry in ((0.0665, 0.265, 0.062, 0.05), (0.0, 0.365, 0.085, 0.085)):
        off = off * step(np.hypot((np.abs(x - 0.5) - cx) / rx, (y - cy) / ry), 0.88, 1.12)
    return dark * np.maximum(grey, step(20 - light, -20, 0)) * off * (1 - step(y, 0.52, 0.56))


def cheeks():
    x, y = grid()
    return ((np.abs(np.abs(x - 0.5) - 0.095) < 0.03) & (np.abs(y - 0.355) < 0.035))


def base_mesh(source):
    """The clean skull: face, mouth and eyes without hair pieces."""
    p, keep = source.part, source.kind >= 0
    index = p["index"][keep[p["index"]].all(1)]
    new = np.cumsum(keep) - 1
    # Godot winds its faces clockwise; everything here is counterclockwise.
    return {"at": p["at"][keep], "uv": p["uv"][keep], "kind": source.kind[keep], "index": new[index][:, ::-1], "bones": p["bones"][keep], "weights": p["weights"][keep]}


def fit(base, source):
    """How the source's face differs from the skull, point by point, fading
    to nothing where the source has hair or no matching point."""
    keep = source.kind >= 0
    uv, at = source.part["uv"][keep], source.part["at"][keep]
    sk, bk = source.kind[keep], base["kind"]
    move, sure = np.zeros_like(base["at"]), np.zeros(len(base["at"]))
    for k in (0, 1, 2):
        s, b = np.where(sk == k)[0], np.where(bk == k)[0]
        if k == 2:  # both eyes share one patch, so tell them apart by side
            for side in (-1, 1):
                ss, bb = s[at[s][:, 0] * side > 0], b[base["at"][b][:, 0] * side > 0]
                d, i = cKDTree(uv[ss]).query(base["uv"][bb])
                move[bb] = at[ss[i]] - base["at"][bb]
                sure[bb] = d < 3e-3
            continue
        d, i = cKDTree(uv[s]).query(base["uv"][b])
        move[b] = at[s[i]] - base["at"][b]
        sure[b] = d < 1.8e-3
    if True:
        px = np.clip((base["uv"] * SRC).astype(int), 0, SRC - 1)
        hairy = gaussian_filter(source.hair, 18)[px[:, 1], px[:, 0]] > 0.12
        sure[(bk == 0) & (hairy | (base["uv"][:, 1] < 0.1))] = 0
        sure[(bk == 0) & (np.linalg.norm(move, axis=1) > 0.022)] = 0
    # Fill in smoothly over the welded skin.
    _, weld = np.unique(np.round(base["at"] * 1e5).astype(np.int64), axis=0, return_inverse=True)
    weld = weld.ravel()
    n = weld.max() + 1
    e = np.concatenate([base["index"][:, [0, 1]], base["index"][:, [1, 2]], base["index"][:, [2, 0]]])
    e = weld[e]
    a = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr()
    a.data[:] = 1
    lap = diags(np.asarray(a.sum(1)).ravel()) - a
    know, value = np.zeros(n), np.zeros((n, 3))
    np.maximum.at(know, weld, sure)
    for v in np.where(sure > 0)[0]:
        value[weld[v]] = move[v]
    system = (lap + diags(know * 40) + identity(n) * 0.02).tocsc()
    out = np.stack([spsolve(system, know * 40 * value[:, c]) for c in range(3)], 1)[weld]
    fixed = bk > 0
    out[fixed] = move[fixed]
    return out


def picture(sources, shares, tone, how, skull, crown, elder):
    """Colour with hair share in alpha, and normal with gloss in blue."""
    tone = to_linear(tone)
    cheek = cheeks()

    def toned(s):
        c = to_linear(s.color)
        return c * (tone / c[cheek].mean(0))

    bald, bald_n, bald_g = toned(skull), skull.normal, skull.gloss
    color, normal, gloss = 0, 0, 0
    for s, w in zip(sources, shares):
        own = gaussian_filter(s.hair, 24 if s.name in ("f003", "f013", "m024") else 11) if s.name != "m015" else s.hair * 0
        x, y = grid()
        own = step(own, 0.006, 0.07)
        # Keep the brows, eyes, nose and mouth whatever the hair mask spread to.
        for cx, cy, rx, ry in ((0.0665, 0.262, 0.056, 0.042), (0.0, 0.365, 0.08, 0.08)):
            own = own * step(np.hypot((np.abs(x - 0.5) - cx) / rx, (y - cy) / ry), 0.8, 1.05)
        if s.name in ("f202",):  # the source wears a scarf: only the face is hers
            own = np.maximum(own, step(np.maximum(np.abs(x - 0.5) / 0.2, np.abs(y - 0.33) / 0.24), 0.80, 0.98))
        if s.name in ("sm004", "sm024", "m024", "m018", "m012", "m008"):
            own = np.maximum(own, step(0.125 - y, 0, 0.03))
        c = toned(s)
        relief = s.normal
        if s.name in ("f003", "f013"):
            # A fringe hides one brow. The other brow stands in for it.
            m = (step(0.5 - x, 0.0, 0.012) * step(x, 0.33, 0.35) * (1 - step(y, 0.268, 0.282)) * step(y, 0.12, 0.15))[..., None]
            c = c * (1 - m) + c[:, ::-1] * m
            relief = relief * (1 - m) + relief[:, ::-1] * [-1, 1, 1] * m
            own = own * (1 - m[..., 0]) + own[:, ::-1] * m[..., 0]
        # Carry this face's own shade outwards over the skull's skin.
        good = (own < 0.05) & (y < 0.5) & (y > 0.1)
        few = lambda q: q[::8, ::8]
        near = few(good.astype(float))
        w1 = gaussian_filter(near, 9) + 1e-5
        w2 = gaussian_filter(near, 40) + 1e-5
        ratio = []
        for i in range(3):
            r = few(np.log(np.clip(c[..., i], 0.01, 1) / np.clip(bald[..., i], 0.01, 1))) * near
            close, wide = gaussian_filter(r, 9) / w1, gaussian_filter(r, 40) / w2
            t = np.clip(w1 / 0.05, 0, 1)
            ratio.append(close * t + wide * (1 - t))
        ratio = np.stack([map_coordinates(r, np.mgrid[0:SRC, 0:SRC] / 8, order=1, mode="nearest") for r in ratio], -1)
        far = bald * np.exp(np.clip(ratio, -0.6, 0.6))
        if s.name[0] == "f":
            # Wash the make-up off: keep the light and shade, give the lids
            # skin's own colour and the lips part of it.
            grey = c @ [0.2126, 0.7152, 0.0722]
            plain = grey[..., None] * tone / (tone @ [0.2126, 0.7152, 0.0722])
            lids = 1 - step(np.hypot((np.abs(x - 0.5) - 0.0665) / 0.07, (y - 0.262) / 0.05), 0.8, 1.2)
            lips = 1 - step(np.hypot((x - 0.5) / 0.06, (y - 0.405) / 0.03), 0.8, 1.2)
            c = c + (plain - c) * (0.8 * lids + 0.45 * lips)[..., None]
        k = own[..., None]
        color = color + w * (c * (1 - k) + far * k)
        normal = normal + w * (relief * (1 - k) + bald_n * k)
        gloss = gloss + w * (s.gloss * (1 - own) + bald_g * own)
    old = how.get("old", 0)
    if old:
        # Lines and blotches of an old face: only its fine and middle detail.
        c = to_linear(elder.color) + 1e-3
        away = 1 - gaussian_filter(elder.hair, 8)
        x, y = grid()
        face = step(1 - np.maximum(np.abs(x - 0.5) / 0.3, np.abs(y - 0.33) / 0.25), 0, 0.2) * away
        soft = np.stack([gaussian_filter(c[..., i], 40) for i in range(3)], -1)
        color = color * (1 + (np.clip(c / soft, 0.4, 1.6) - 1) * old * face[..., None])
        normal[..., :2] += elder.normal[..., :2] * (old * face)[..., None]
    hair = crown.hair
    if how.get("shaved"):
        # Stubble under the skin: a cool grey where hair would grow.
        spots = np.random.default_rng(4).random((SRC, SRC))
        spots = step(gaussian_filter(spots, 0.8), 0.54, 0.62)
        k = (gaussian_filter(hair, 10) * (0.24 + 0.30 * spots))[..., None]
        color = color * (1 - k) + np.array([0.055, 0.06, 0.065]) * k
        share = hair * 0
    else:
        c = to_linear(crown.color)
        c = c * 0.75 + (c @ [0.2126, 0.7152, 0.0722])[..., None] * 0.25
        k = hair[..., None]
        color = color * (1 - k) + c * k
        normal = normal * (1 - k) + crown.normal * k
        gloss = gloss * (1 - hair) + 0.3 * hair
        share = hair
    # Everyone here has brown eyes.
    s = SRC
    box = tuple(int(q * s) for q in EYE[0])
    brown = to_linear(EYES[box[1]:box[3], box[0]:box[2]])
    color[box[1]:box[3], box[0]:box[2]] = brown
    normal = normal / np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-6)
    return color, normal, gloss, share


def bleed(rgb, solid):
    """Run colour out over the empty parts of the sheet for the mipmaps."""
    _, (i, j) = distance_transform_edt(~solid, return_indices=True)
    return rgb[i, j]


def throat(rgb, *more):
    """Some recorded people wore camouflage to the throat. Where the cloth
    begins, the skin above it is mirrored down. rgb 0 to 255."""
    from scipy.ndimage import gaussian_filter
    size = rgb.shape[0]
    smooth = gaussian_filter(rgb.astype(float), (3, 3, 0))
    y0, y1 = int(0.725 * size), int(0.90 * size)
    x = np.arange(size)
    grey = smooth[..., 0] < smooth[..., 2] * 1.32
    cloth = grey | (smooth.sum(-1) < 150)
    first = np.full(size, y1)
    # The mouth and the eyes have the lower left corner; they are red.
    corner = x < 0.375 * size
    for i in x:
        bad = np.flatnonzero((grey if corner[i] else cloth)[y0:y1, i])
        if len(bad):
            first[i] = y0 + max(bad[0] - 14, 0)
    if (first < y1).sum() < 0.2 * size:
        return [rgb] + list(more)
    wide = np.array([first[max(i - 40, 0):i + 41].min() for i in x])
    wide = gaussian_filter(wide.astype(float), 12).astype(int)
    out = [rgb.copy()] + [m.copy() for m in more]
    for m, o in zip((rgb,) + more, out):
        k = m.shape[0] / size
        # Plain neck skin, from the side of the throat, as a small tile.
        q = m[int(0.665 * size * k):int(0.715 * size * k), int(0.80 * size * k):int(0.93 * size * k)]
        base = np.median(q, axis=(0, 1))
        fine = q - gaussian_filter(q.astype(float), (10 * k, 10 * k, 0))
        for i in range(m.shape[1]):
            j = min(int(i / k), size - 1)
            rows = np.arange(int(wide[j] * k), int(y1 * k))
            if corner[j]:
                full = np.minimum((rows / k).astype(int), size - 1)
                rows = rows[(full < 0.80 * size) & (grey[full, j] | (full < wide[j] + 14))]
            if len(rows) == 0:
                continue
            t = np.clip((rows - int(wide[j] * k)) / (34 * k), 0, 1)[:, None]
            edge = m[max(int(wide[j] * k) - 2, 0), i]
            e, f = np.arange(len(rows)) % (2 * len(q) - 2), i % (2 * q.shape[1] - 2)
            e, f = np.where(e < len(q), e, 2 * len(q) - 2 - e), f if f < q.shape[1] else 2 * q.shape[1] - 2 - f
            o[rows, i] = edge * (1 - t) + base * t + fine[e, f]
    return out


def main():
    global EYES
    work, art = Path(sys.argv[1]), Path(sys.argv[2])
    only = sys.argv[3].split(",") if len(sys.argv) > 3 else None
    (art / "heads").mkdir(parents=True, exist_ok=True)
    src = {k: Source(work, k) for k in FILES}
    EYES = src["m008"].color
    bases = {"m": base_mesh(src["m015"]), "f": base_mesh(src["f011"])}
    moves = {}
    for name, (mix, tone, how) in PEOPLE.items():
        if only and name not in only:
            continue
        sex = "f" if name[0] == "f" else "m"
        base = bases[sex]
        at = base["at"].copy()
        for k, w in mix:
            if (sex, k) not in moves:
                moves[sex, k] = fit(base, src[k])
            at += w * moves[sex, k]
        color, normal, gloss, share = picture([src[k] for k, _ in mix], [w for _, w in mix], tone, how, src["m015"], src["m017" if sex == "m" else "f011"], src["m018"])
        solid = resample((color.max(-1) > 0.004)[..., None].astype(float), SIZE)[..., 0] > 0.7
        c = to_srgb(np.maximum(resample(color, SIZE), 0))
        c = bleed(c, solid)
        a = resample(share[..., None], SIZE)
        nm = resample(np.concatenate([normal[..., :2] * 0.5 + 0.5, gloss[..., None]], -1), SIZE // 2)
        c, nm = throat(c, nm)
        Image.fromarray(np.clip(np.concatenate([c, a * 255], -1), 0, 255).round().astype(np.uint8), "RGBA").save(art / "heads" / f"{name}_color.webp", quality=88, method=6, exact=True, alpha_quality=80)
        Image.fromarray(np.clip(nm * 255, 0, 255).round().astype(np.uint8)).save(art / "heads" / f"{name}_relief.webp", quality=92, method=6)
        n = normals(at, base["index"])
        eye = base["kind"] == 2
        bend = curvature(at, n, base["index"])
        sky = open_sky(at, n, [(at, base["index"])], reach=0.12, cell=0.003, bias=0.004)
        uv = remap(base["uv"], base["kind"])
        # Iris: the front of the eyeball, in the new layout.
        front = np.where(eye)[0][np.argmax(at[eye][:, 2])]
        rig = src[mix[0][0]].rig
        write(work / "out" / f"head_{name}", {"kind": "head", "rig": sex, "iris": [float(uv[front][0]), float(uv[front][1])], "grey": how.get("grey", 0.0), "shaved": bool(how.get("shaved")), "bones": rig.names},
              at=at, normal=n, uv=uv, index=base["index"], joint=base["bones"], weight=base["weights"],
              color=np.stack([sky, np.clip(bend / 200, 0, 1), eye.astype(float), (base["kind"] == 1).astype(float)], 1))
        print(name, len(at), len(base["index"]), flush=True)


if __name__ == "__main__":
    main()
