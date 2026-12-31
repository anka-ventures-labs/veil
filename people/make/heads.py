"""Faces for the city from Rocketbox heads.

The heads of one sex share the points of the face, and all heads share one
layout of the picture. So each face is moved to one clean skull, wears one
combed-back hairline, and faces can be mixed into new people.
  python3 people/make/heads.py WORK ART"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from scipy.sparse import coo_matrix, diags, identity
from scipy.sparse.csgraph import connected_components
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree

import hair
import shape
from out import curvature, normals, open_sky, write
from rig import Rig

SIZE, SRC = 1024, 2048
FILES = {"m008": "Business_Male_02", "m017": "Male_Adult_09", "m024": "Male_Adult_10", "sm024": "Military_Male_02",
         "f003": "Female_Adult_03", "f011": "Female_Adult_11", "f013": "Sports_Female_02", "f152": "Medical_Female_01",
         "f202": "Female_Adult_06", "f007": "Female_Adult_07", "f201": "Female_Adult_10", "f022": "Female_Party_02", "f018": "Female_Adult_15", "f153": "Medical_Female_02",
         "f014": "Business_Female_01", "f006": "Female_Adult_17", "f017": "Female_Adult_14", "m003": "Male_Adult_02", "m013": "Male_Adult_07", "m014": "Male_Adult_08",
         # Only for a clean skull and for the lines of age, never as a face.
         "m015": "Business_Male_04", "m018": "Business_Male_07"}
# The first faces are mixed only from the avatars drawn from East and Southeast
# Asian people. There are four such women and two share a face, so from f9 on
# others lend their skin, brows and lips; shape.py still gives every head the
# measures of the city, but for Vega, who is not from there, and Roshan and Nara,
# who came down the road. f9 to f23 belong to one woman of the story each, and
# nobody in the street wears them (Stock.body). name: sources with shares, skin as sRGB on the cheek, what is done to
# the picture, and how the person differs from the mean face of the city, in
# standard deviations (shape.MEAN).
# Reflectance of East Asian faces averages near L* 62, a* 10, b* 18 (Xiao et
# al. 2017, Skin Research and Technology), darker for people who work outdoors.
PEOPLE = {
    "m1": ([("m008", 1)], (184, 143, 117), {}, dict(face=-0.6, jaw=-0.3, long=0.4, tip=0.5, root=0.4, lid=0.3)),
    "m2": ([("m017", 1)], (181, 140, 113), {}, dict(face=0.7, long=0.5, nose=0.2, root=-0.3, lid=0.8, full=0.4)),
    "m3": ([("m024", 1)], (173, 131, 103), {}, dict(face=-0.4, jaw=-0.6, nose=0.3, root=-0.2, tilt=0.5, cheek=0.6, lid=-1.4, full=-1.2)),
    "m4": ([("sm024", 0.55), ("m017", 0.45)], (158, 116, 88), {}, dict(face=0.6, jaw=0.9, nose=0.9, lips=0.5, cheek=0.7, open=-0.8, lid=-1.5)),
    "m5": ([("m017", 0.55), ("m008", 0.45)], (172, 130, 104), {"grey": 0.75, "old": 0.8}, dict(long=0.7, nose=0.5, cheek=0.9, open=-1.1, lid=-1.5, old=0.9)),
    "m6": ([("m024", 0.6), ("m017", 0.4)], (165, 122, 94), {"grey": 0.2, "old": 0.5}, dict(face=0.5, jaw=0.3, nose=0.8, open=-0.9, tilt=-0.6, lid=-0.8, old=0.6)),
    "m7": ([("m008", 0.55), ("sm024", 0.45)], (163, 120, 92), {}, dict(face=0.1, jaw=0.6, long=-0.6, nose=0.6, open=-0.3, tilt=0.8, lid=-1.5, full=0.5)),
    "m8": ([("m017", 0.45), ("m024", 0.55)], (170, 128, 99), {}, dict(face=0.9, jaw=-0.2, long=-0.4, tip=-0.5, root=-0.8, cheek=1.0, tilt=1.0, lid=0.1)),
    "m9": ([("m008", 0.6), ("m024", 0.4)], (167, 125, 98), {}, dict(face=-1.0, jaw=-1.0, long=0.9, nose=-0.4, tip=0.6, root=0.5, lips=-0.6, lid=0.5, full=-0.8)),
    "m10": ([("sm024", 0.35), ("m008", 0.65)], (160, 117, 88), {}, dict(face=0.4, jaw=1.1, long=0.2, nose=1.0, root=-0.6, brow=0.5, open=-0.6, lid=-1.3)),
    "m11": ([("sm024", 0.45), ("m017", 0.55)], (150, 108, 81), {"grey": 0.45, "old": 0.6}, dict(face=0.6, jaw=0.8, long=0.6, nose=0.7, brow=0.8, cheek=0.6, open=-0.8, lid=-0.4, old=0.6)),
    "m12": ([("m017", 0.75), ("m008", 0.25)], (180, 138, 112), {"grey": 0.1}, dict(face=1.4, jaw=1.4, long=-0.3, nose=0.7, root=-0.5, tilt=-0.5, open=-0.5, lid=-0.6, full=2.4)),
    "m13": ([("m003", 0.45), ("m008", 0.55)], (186, 145, 119), {}, dict(face=-0.8, jaw=-0.4, long=0.5, nose=-0.3, tip=0.8, root=0.9, open=0.6, lid=0.8, chin=0.3, full=-0.4)),
    "m14": ([("m013", 0.5), ("m017", 0.5)], (166, 124, 96), {}, dict(face=0.3, jaw=0.8, long=0.7, nose=0.2, root=0.4, brow=0.7, cheek=0.8, tilt=0.4, lid=-0.4, full=-0.9)),
    "m15": ([("m014", 0.45), ("m024", 0.55)], (157, 114, 86), {}, dict(face=0.7, jaw=0.4, long=-0.8, nose=0.7, tip=-0.3, brow=0.6, open=-0.3, tilt=-0.7, lid=-0.9, lips=0.8, full=0.9)),
    "m16": ([("m003", 0.4), ("m024", 0.6)], (176, 134, 107), {}, dict(face=-0.2, jaw=0.0, long=1.1, nose=0.1, tip=0.4, root=0.5, cheek=1.2, tilt=0.9, lid=-0.6, full=-1.4)),
    "m17": ([("m013", 0.45), ("m008", 0.55)], (170, 127, 99), {}, dict(face=1.1, jaw=0.2, long=-0.9, nose=0.4, root=-0.4, open=0.6, lid=0.4, mouth=0.8, full=1.2)),
    "m18": ([("m014", 0.4), ("m017", 0.6)], (180, 137, 111), {}, dict(face=-0.5, jaw=0.9, long=0.2, nose=0.0, tip=0.5, root=0.8, brow=0.4, cheek=0.3, tilt=0.6, lid=0.1, chin=-0.6)),
    "f1": ([("f003", 1)], (191, 151, 127), {}, dict(face=-0.4, jaw=-0.8, long=0.2, tip=-0.5, root=-0.8, tilt=0.4, lid=0.4)),
    "f2": ([("f011", 1)], (179, 137, 110), {}, dict(face=0.3, jaw=-0.6, long=-0.1, nose=0.2, cheek=0.5, lid=-0.6, open=0.6, mouth=0.4)),
    "f3": ([("f013", 1)], (187, 146, 121), {}, dict(face=0.6, jaw=-0.2, long=-0.4, root=-0.4, open=0.2, lid=0.7, full=0.8)),
    "f4": ([("f152", 1)], (177, 135, 109), {}, dict(face=0.0, jaw=-0.4, long=0.7, tip=0.4, root=0.4, cheek=0.4, tilt=0.6, lid=0.2, open=0.5, mouth=0.3)),
    "f5": ([("f003", 0.5), ("f011", 0.5)], (177, 135, 109), {}, dict(face=-0.8, jaw=-1.2, long=0.5, nose=-0.5, tilt=-0.3, lid=0.9, open=0.4, chin=0.6)),
    "f6": ([("f013", 0.5), ("f152", 0.5)], (170, 127, 100), {}, dict(face=0.9, jaw=0.2, long=-0.7, nose=0.6, root=-0.8, cheek=0.8, open=0.2, lid=-1.2, full=0.8, mouth=0.4)),
    "f7": ([("f011", 0.55), ("f152", 0.45)], (167, 124, 98), {"old": 0.9, "grey": 0.7}, dict(face=0.3, long=0.1, nose=0.8, open=-1.2, lid=-1.2, cheek=0.6, old=1.0)),
    "f8": ([("f152", 0.5), ("f003", 0.5)], (161, 118, 91), {"old": 0.3}, dict(face=0.2, jaw=0.2, long=0.5, nose=0.5, open=-0.2, lid=-0.6, cheek=1.0, old=0.25, full=-0.6, mouth=0.5)),
    # Lan, Su Yin, Wu Qing, Vega, Mei
    "f9": ([("f011", 0.55), ("f022", 0.45)], (196, 151, 123), {}, dict(face=0.1, jaw=-1.2, long=-0.5, nose=-0.5, tip=-0.2, root=0.2, cheek=0.8, open=1.5, outer=0.6, lid=1.0, mouth=0.8, chin=0.6, full=0.5)),
    "f10": ([("f003", 0.6), ("f201", 0.4)], (209, 172, 150), {}, dict(face=-1.0, jaw=-2.0, long=0.5, nose=-1.1, tip=0.2, root=0.8, cheek=0.7, open=0.7, outer=1.0, tilt=1.3, lid=0.8, mouth=0.6, chin=1.5, full=-0.5, brow=-0.4)),
    "f11": ([("f013", 0.55), ("f202", 0.45)], (187, 146, 120), {}, dict(face=0.0, jaw=-0.5, long=0.4, nose=-0.4, tip=0.5, root=1.0, cheek=1.6, open=0.3, outer=0.5, tilt=1.8, lid=0.2, mouth=0.4, chin=0.4, full=-1.2, brow=0.3)),
    "f12": ([("f018", 0.65), ("f014", 0.35)], (178, 131, 103), {}, dict(face=-0.4, jaw=-0.5, long=0.4, nose=-0.5, tip=2.2, root=2.6, cheek=0.7, open=1.2, outer=0.4, inner=-1.0, tilt=-0.4, lid=2.2, mouth=1.6, brow=1.2, full=-0.4)),
    "f13": ([("f152", 0.5), ("f007", 0.5)], (205, 163, 139), {}, dict(face=0.5, jaw=-1.6, long=-1.2, nose=-0.9, tip=-0.5, root=-0.2, cheek=0.4, open=1.8, outer=0.9, tilt=0.0, lid=1.4, mouth=0.9, chin=1.0, full=1.1)),
    # Hua, Yun, Fen, Zhen
    "f14": ([("f003", 0.45), ("f006", 0.55)], (201, 159, 134), {}, dict(face=-0.1, jaw=-1.2, long=0.2, nose=-0.6, tip=0.6, root=1.0, cheek=1.3, open=1.0, outer=1.3, tilt=0.9, lid=1.4, lips=0.6, mouth=1.8, chin=0.5)),
    "f15": ([("f013", 0.5), ("f022", 0.5)], (191, 149, 123), {}, dict(face=-0.4, jaw=-0.9, long=0.6, nose=-0.2, root=0.1, open=0.8, outer=0.3, tilt=-1.0, lid=-0.3, mouth=0.3, chin=0.2, full=0.3)),
    "f16": ([("f011", 0.55), ("f017", 0.45)], (179, 134, 106), {}, dict(face=1.1, jaw=0.0, long=-0.5, nose=0.3, tip=-0.3, cheek=1.3, open=0.7, tilt=0.3, lid=0.4, lips=1.4, mouth=1.0, full=1.3)),
    "f17": ([("f202", 0.45), ("f152", 0.55)], (194, 151, 125), {}, dict(face=0.2, jaw=-1.9, long=-0.8, nose=-0.4, tip=0.3, root=-0.4, open=1.3, outer=0.2, tilt=0.8, lid=0.0, lips=-0.4, mouth=0.6, chin=1.6, full=0.2)),
    # Roshan, Nara, Wen, Yan, Feng, Ning
    "f18": ([("f201", 0.55), ("f153", 0.45)], (185, 140, 111), {}, dict(face=-0.6, jaw=-0.8, long=0.9, nose=-0.6, tip=2.6, root=3.4, brow=1.8, cheek=0.9, open=1.5, outer=0.9, inner=-1.0, tilt=0.4, lid=2.6, mouth=1.2, chin=0.6, full=-0.6)),
    "f19": ([("f013", 0.55), ("f014", 0.45)], (174, 126, 97), {}, dict(face=1.5, jaw=-0.3, long=0.2, nose=0.1, tip=-0.2, root=-0.4, cheek=2.0, open=0.4, outer=0.9, tilt=1.4, lid=-0.8, lips=0.7, mouth=0.9)),
    "f20": ([("f153", 0.5), ("f011", 0.5)], (203, 164, 141), {}, dict(face=-1.2, jaw=-1.6, long=0.9, nose=-0.8, root=0.5, tip=0.2, cheek=0.2, open=0.5, tilt=-0.3, lid=0.5, lips=-0.8, mouth=0.1, chin=1.0, full=-0.5)),
    "f21": ([("f017", 0.4), ("f013", 0.6)], (181, 137, 110), {}, dict(face=-0.2, jaw=-0.7, long=-0.4, nose=0.0, tip=1.0, root=0.3, cheek=0.7, open=0.8, tilt=1.2, lid=1.2, lips=0.3, mouth=0.2, chin=1.2, full=-0.6)),
    "f22": ([("f006", 0.45), ("f011", 0.55)], (189, 146, 120), {}, dict(face=0.1, jaw=-0.1, long=1.1, nose=-0.3, tip=0.5, root=1.2, cheek=1.5, open=0.2, outer=0.8, tilt=1.3, lid=0.6, lips=0.5, mouth=1.1, full=-1.1)),
    "f23": ([("f022", 0.45), ("f003", 0.55)], (197, 156, 132), {}, dict(face=-0.3, jaw=-1.0, long=0.7, nose=-0.3, tip=0.3, root=0.6, cheek=0.5, open=0.3, tilt=0.2, lid=0.9, lips=0.2, mouth=0.4, chin=0.3)),
    # More of the women in the street.
    "f24": ([("f007", 0.55), ("f152", 0.45)], (199, 157, 132), {}, dict(face=0.7, jaw=-1.0, long=-0.8, nose=-0.2, tip=-0.4, open=1.2, tilt=-0.4, lid=0.8, mouth=0.4, full=1.0)),
    "f25": ([("f014", 0.45), ("f013", 0.55)], (172, 128, 100), {}, dict(face=0.4, jaw=-0.6, long=0.3, nose=0.4, cheek=1.2, open=0.6, tilt=0.8, lid=-0.6, lips=0.7, mouth=0.9)),
    "f26": ([("f018", 0.5), ("f011", 0.5)], (187, 144, 117), {}, dict(face=-0.7, jaw=-1.0, long=0.9, nose=-0.4, tip=0.6, root=0.7, open=0.7, tilt=0.2, lid=1.0, mouth=0.2, chin=0.6, full=-0.6)),
    "f27": ([("f202", 0.5), ("f003", 0.5)], (194, 154, 130), {}, dict(face=0.0, jaw=-1.6, long=-0.2, nose=-0.6, open=0.6, outer=0.6, tilt=1.4, lid=-0.8, mouth=0.5, chin=1.4)),
    "f28": ([("f006", 0.5), ("f013", 0.5)], (182, 139, 113), {}, dict(face=1.0, jaw=0.1, long=0.0, nose=0.2, cheek=0.8, open=0.4, tilt=-0.2, lid=0.2, lips=1.0, mouth=0.6, full=0.7)),
    "f29": ([("f201", 0.45), ("f011", 0.55)], (178, 134, 107), {}, dict(face=-0.3, jaw=-0.4, long=0.6, nose=0.1, tip=0.4, root=0.4, cheek=1.0, open=0.5, tilt=0.9, lid=0.4, mouth=1.0, full=-0.8)),
    "s1": ([("m017", 0.4), ("m024", 0.6)], (174, 132, 105), {"shaved": True}, dict(face=0.3, long=0.3, cheek=0.5, lid=-1.2, full=-0.6)),
    "s2": ([("m017", 0.5), ("m008", 0.5)], (170, 127, 100), {"shaved": True, "old": 0.6}, dict(face=0.9, jaw=0.6, nose=0.6, open=-0.9, lid=-0.9, full=1.4, old=0.6)),
    "s3": ([("m017", 0.6), ("sm024", 0.4)], (165, 122, 95), {"shaved": True}, dict(face=0.4, jaw=0.4, long=-0.6, nose=0.6, root=-0.6, tilt=0.6, lid=-1.4)),
    "s4": ([("m008", 0.8), ("m017", 0.2)], (180, 139, 113), {"shaved": True}, dict(face=-0.5, jaw=-0.6, long=0.3, lid=0.4)),
}
BRIGHT = ("f202", "f007", "f201", "f022", "f018", "f153", "f014", "f006", "f017", "m003", "m013", "m014")
# Those worn by one person each, or by few: they need no shapes to differ by.
OWN = ["f7"] + [f"f{k}" for k in range(9, 24)] + ["m5", "m6", "m11", "s1", "s2", "s3", "s4"]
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
        pick = lambda p: np.asarray(Image.open(work / "tex" / f"{name}_head_{p}.webp").convert("RGB")).astype(np.float32)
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
                # By place on the ball: Female_Adult_10 has one eye's sheet turned over.
                mid = lambda p: (p.min(0) + p.max(0)) / 2
                d, i = cKDTree(at[ss] - mid(at[ss])).query(base["at"][bb] - mid(base["at"][bb]))
                move[bb] = at[ss[i]] - base["at"][bb]
                sure[bb] = 1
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


BROW = (0.0665, 0.232, 0.060, 0.030)


def round_(x, y, at, a=0.8, b=1.15):
    """1 inside an ellipse on both sides of the face, 0 outside."""
    return 1 - step(np.hypot((np.abs(x - 0.5) - at[0]) / at[2], (y - at[1]) / at[3]), a, b)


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
        own = gaussian_filter(s.hair, 24 if s.name in ("f003", "f013", "m024") else 16)
        x, y = grid()
        own = step(own, 0.004, 0.05)
        # Some sheets end above the collar.
        own = np.maximum(own, step(gaussian_filter((s.color.max(-1) < 14).astype(float) * (y > 0.45), 14), 0.01, 0.2))
        # Keep the brows, eyes, nose and mouth whatever the hair mask spread to.
        for cx, cy, rx, ry in ((0.0665, 0.262, 0.056, 0.042), (0.0, 0.365, 0.08, 0.08)):
            own = own * step(np.hypot((np.abs(x - 0.5) - cx) / rx, (y - cy) / ry), 0.8, 1.05)
        if s.name in ("f003", "f013"):
            # Their hair and its shadow lie over the forehead and temples.
            own = np.maximum(own, 1 - step(y, 0.185, 0.215) * (1 - step(np.abs(x - 0.5) - 0.10 * step(y, 0.27, 0.33), 0.092, 0.116)))
        if s.name in BRIGHT:
            # Hair that is not black tells nothing by its colour. Keep the face alone.
            own = np.maximum(own, 1 - step(y, 0.165, 0.20) * (1 - step(np.abs(x - 0.5) - 0.09 * step(y, 0.26, 0.34), 0.100, 0.128)))
        if s.name in ("sm024", "m024", "m008"):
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
        good = (gaussian_filter(own, 22) < 0.02) & (y < 0.5) & (y > 0.1)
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
        grey = c @ [0.2126, 0.7152, 0.0722]
        plain = grey[..., None] * tone / (tone @ [0.2126, 0.7152, 0.0722])
        # Painted lashes and liner go: a lid that shuts would carry them down
        # over the eye, and the lashes are strands of their own now.
        rim = 1 - step(np.hypot((np.abs(x - 0.5) - 0.0665) / 0.052, (y - 0.272) / 0.022), 0.75, 1.1)
        level = gaussian_filter(grey, 40)
        lift_ = np.maximum(1, 0.78 * level / np.maximum(gaussian_filter(grey, 2), 1e-3))
        c = c * (1 - rim * step(lift_, 1.0, 1.15))[..., None] + (tone / (tone @ [0.2126, 0.7152, 0.0722]) * (grey * lift_)[..., None]) * (rim * step(lift_, 1.0, 1.15))[..., None]
        lips = 1 - step(np.hypot((x - 0.5) / 0.06, (y - 0.405) / 0.03), 0.8, 1.2)
        if s.name[0] == "f":
            # Wash the make-up off: keep the light and shade, give the lids
            # skin's own colour and the lips part of it.
            lids = 1 - step(np.hypot((np.abs(x - 0.5) - 0.0665) / 0.07, (y - 0.262) / 0.05), 0.8, 1.2)
            c = c + (plain - c) * (0.85 * lids)[..., None]
        c = c + (plain * [1.10, 0.82, 0.80] - c) * ((0.75 if s.name[0] == "f" else 0.6) * lips)[..., None]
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
        # His brows and eyes stay his.
        face = face * (1 - round_(x, y, BROW)) * (1 - round_(x, y, (0.0665, 0.272, 0.045, 0.022)))
        soft = np.stack([gaussian_filter(c[..., i], 40) for i in range(3)], -1)
        color = color * (1 + (np.clip(c / soft, 0.4, 1.6) - 1) * old * face[..., None])
        normal[..., :2] += elder.normal[..., :2] * (old * face)[..., None]
    # Brows: the pictures are washed out by their light, and age greys them.
    x, y = grid()
    k = round_(x, y, BROW)
    soft = np.stack([gaussian_filter(color[..., i], 34) for i in range(3)], -1)
    dark = np.clip(1 - (color / np.maximum(soft, 1e-3)) @ [0.3, 0.5, 0.2], 0, 1)
    thick = step(dark, 0.05, 0.6) * k
    color = color * (1 - (0.55 if sources[0].name[0] != "f" else 0.25) * thick)[..., None]
    if how.get("grey"):
        fine = np.random.default_rng(8).random((SRC, SRC))
        fine = step(gaussian_filter(fine, (0.7, 2.0)) * 6 - 2.5, 0.0, 1.0)
        color = color + (np.array([0.34, 0.29, 0.24]) - color) * (thick * how["grey"] * (0.35 + 0.65 * fine))[..., None] * 0.5
    hair = crown.hair
    if crown.name == "m017":
        # His hair is cut to a line. Let it begin in strands, some here, some there.
        ends = np.random.default_rng(6).normal(size=(SRC, SRC))
        ends = gaussian_filter(ends, (26, 1.6)) + 0.6 * gaussian_filter(ends, (40, 7)) * 4
        ends = ends / ends.std()
        hair = np.where(y < 0.25, step(gaussian_filter(hair, (13, 7)) + 0.13 * ends, 0.34, 0.98), hair)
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


def throat(rgb, relief, mesh):
    """Below the jaw the sheets differ, tear and wear camouflage. There every
    neck gets its own plain skin, wherever the mesh uses the sheet."""
    size = rgb.shape[0]
    mask = Image.new("L", (size, size))
    draw = ImageDraw.Draw(mask)
    uv = remap(mesh["uv"], mesh["kind"]) * size
    for f in mesh["index"][(mesh["kind"][mesh["index"]] == 0).all(1)]:
        if uv[f, 1].max() > 0.68 * size:
            draw.polygon([tuple(q) for q in uv[f]], fill=255)
    mask = gaussian_filter((np.asarray(mask) > 0).astype(float), 5) > 0.02
    y = np.mgrid[0:size, 0:size][0] / size
    k = (step(y, 0.665, 0.715) * mask)[..., None]
    base = np.median(rgb[int(0.63 * size):int(0.66 * size), int(0.3 * size):int(0.7 * size)], axis=(0, 1))
    # The sheet is squeezed fourfold from top to bottom there.
    r = np.random.default_rng(5).normal(size=(size, size))
    spots = sum(a * (lambda q: q / q.std())(gaussian_filter(r, (s / 4, s))) for s, a in ((1.0, 0.018), (4, 0.016), (22, 0.022)))
    plain = base * (1 + spots[..., None] * [0.8, 1.0, 1.1])
    level = np.array([0.5, 0.5, np.median(relief[int(0.6 * size):int(0.66 * size), :, 2])])
    return rgb * (1 - k) + plain * k, relief * (1 - k) + level * k


def eyelids(mesh, bones):
    """Hands the upper lids to their own bones, wholly at the rim."""
    j, w = mesh["bones"], mesh["weights"].copy()
    for s, side in (("L", 1), ("R", -1)):
        b = bones.index(s + "EyeBlinkTop")
        for i in np.where((mesh["shut"] > 0) & (mesh["at"][:, 0] * side > 0))[0]:
            k = mesh["shut"][i]
            own = j[i] == b
            rest = np.where(own, 0, w[i])
            if rest.sum() > 0:
                rest = rest / rest.sum() * (1 - k)
            c = np.flatnonzero(own)[0] if own.any() else int(np.argmin(w[i]))
            rest[c] = 0
            rest[c] = 1 - rest.sum()
            j[i, c], w[i] = b, rest
    mesh["weights"] = w


def grow(work, name, sex, how, mesh, normal, sky, uv, share, bones):
    """What grows on one face, as strands: hair_own_* its lashes and hairline,
    hair_lip_* and hair_<style>_* its beards."""
    face = hair.Face(mesh["at"], uv, mesh["kind"], mesh["index"], mesh["bones"], mesh["weights"], normal, sky)
    lid = {k: [i for i, b in enumerate(bones) if b.endswith("EyeBlink" + k)] for k in ("Top", "Bottom")}

    def rim(points, k):
        # Each lash moves with the nearest skin of its own lid.
        of = np.where((mesh["kind"] == 0) & ((np.isin(mesh["bones"], lid[k]) * mesh["weights"]).sum(1) > (0.35 if k == "Top" else 0.18)))[0]
        i = of[cKDTree(mesh["at"][of]).query(points)[1]]
        return points, normal[i], mesh["bones"][i], mesh["weights"][i]

    def save(item, cards):
        write(work / "out" / f"hair_{item}", {"kind": "hair", "rig": sex, "bones": bones}, **cards.done())

    seed = sum(map(ord, name))
    own = hair.Cards(seed)
    r = own.rng
    hair.lashes(own, face, r, [rim(p, "Top") for p in mesh["rims"]["top"]], [rim(p, "Bottom") for p in mesh["rims"]["low"]], 0.0082 if sex == "f" else 0.0066)
    if not how.get("shaved"):
        s = gaussian_filter(share, 2)
        look = lambda u, v: s[np.clip((v * SIZE).astype(int), 0, SIZE - 1), np.clip((u * SIZE).astype(int), 0, SIZE - 1)]
        edge = lambda u, v: step(look(u, v), 0.12, 0.40) * step(look(u, v), 0.95, 0.70)
        hair.hairline(own, face, r, edge, face.eye + [0, 0.10, -0.16], long_=0.022 if sex == "f" else 0.018)
    save("own_" + name, own)
    if sex == "f" or how.get("shaved"):
        return
    for style in ("lip", "short", "mid", "long", "full"):
        c = hair.Cards(seed + ord(style[0]))
        hair.moustache(c, face, c.rng, **(dict(long_=0.018, droop=0.040) if style == "long" else {}))
        if style != "lip":
            hair.beard(c, face, c.rng, style)
        save(f"{style}_{name}", c)


def main():
    global EYES
    work, art = Path(sys.argv[1]), Path(sys.argv[2])
    only = sys.argv[3].split(",") if len(sys.argv) > 3 and sys.argv[3] else None
    bare = "bare" in sys.argv        # shapes only, leaving the pictures
    (art / "heads").mkdir(parents=True, exist_ok=True)
    todo = {n: v for n, v in PEOPLE.items() if not only or n in only}
    need = {"m008", "m015", "m017", "m018", "f011"} | {k for v in todo.values() for k, _ in v[0]}
    src = {k: Source(work, k) for k in FILES if k in need}
    EYES = src["m008"].color
    bases = {"m": base_mesh(src["m015"]), "f": base_mesh(src["f011"])}
    moves = {}
    for name, (mix, tone, how, who) in PEOPLE.items():
        if only and name not in only:
            continue
        sex = "f" if name[0] == "f" else "m"
        base = bases[sex]
        at = base["at"].copy()
        for k, w in mix:
            if (sex, k) not in moves:
                moves[sex, k] = fit(base, src[k])
            at += w * moves[sex, k]
        _, apart = shape.shapes(at, sex, base["kind"], base["uv"], who)
        at, want = shape.shaped(at, sex, base["kind"], base["uv"], who)
        eyes = base["kind"] == 2
        c0 = at[eyes].mean(0)
        ground = at
        mesh = dict(base, at=at)
        size = shape.SHOWN[sex]
        ahead = lambda m: (m - c0) @ [0, 0, 1.0] > -0.035
        face = lambda m: ahead(m) & (m[:, 1] - c0[1] < 0.050) & (m[:, 1] - c0[1] > -0.128)
        mesh = shape.finer(mesh, 0.0062, face)
        # The brow and the root of the nose, where the moved parts meet.
        q = (mesh["at"] - c0) / [1, 1, 1] * 1000
        even = np.exp(-((q[:, 1] - 13) / 9) ** 2) * (np.abs(q[:, 0]) < 60) + np.exp(-(q[:, 0] / 16) ** 2 - ((q[:, 1] - 6) / 11) ** 2)
        mesh = shape.relax(mesh, np.clip(even, 0, 1) * (mesh["kind"] == 0) * (q[:, 2] > -30))
        socket = lambda m: ahead(m) & (np.hypot((np.abs(m[:, 0]) - 0.033) / 0.024, (m[:, 1] - c0[1] - 0.003) / 0.0135) < 1)
        mesh = shape.finer(mesh, 0.0020, socket)
        mesh = shape.lids(mesh, sex, want, who.get("old", 0))
        mesh = shape.longer(mesh, src[mix[0][0]].rig.names)
        at = mesh["at"]
        eyelids(mesh, src[mix[0][0]].rig.names)
        if not bare:
            crown = src["m017" if sex == "m" else "f011"]
            color, normal, gloss, share = picture([src[k] for k, _ in mix], [w for _, w in mix], tone, how, crown if not how.get("shaved") else src["m015"], crown, src["m018"])
            solid = resample((color.max(-1) > 0.004)[..., None].astype(float), SIZE)[..., 0] > 0.7
            c = to_srgb(np.maximum(resample(color, SIZE), 0))
            c = bleed(c, solid)
            a = resample(share[..., None], SIZE)
            nm = resample(np.concatenate([normal[..., :2] * 0.5 + 0.5, gloss[..., None]], -1), SIZE)
            c, nm = throat(c, nm, base)
            Image.fromarray(np.clip(np.concatenate([c, a * 255], -1), 0, 255).round().astype(np.uint8), "RGBA").save(art / "heads" / f"{name}_color.webp", quality=88, method=6, exact=True, alpha_quality=80)
            Image.fromarray(np.clip(nm * 255, 0, 255).round().astype(np.uint8)).save(art / "heads" / f"{name}_relief.webp", quality=92, method=6)
        n = normals(at, mesh["index"])
        eye = mesh["kind"] == 2
        # The shapes were found on the coarse head: carry them to the fine one.
        carried = {}
        for k in (0, 1, 2):
            to, of = mesh["kind"] == k, np.where(base["kind"] == k)[0]
            d, i = cKDTree(ground[of]).query(at[to], 6)
            w = 1 / np.maximum(d, 2e-4) ** 2
            w /= w.sum(1, keepdims=True)
            for (label, _), move in zip(shape.SHAPES, apart):
                carried.setdefault(label, np.zeros_like(at))[to] = (move[of][i] * w[..., None]).sum(1)
        blends = {}
        for label, move in carried.items() if name not in OWN else ():
            blends["by_" + label] = move
            blends["turn_" + label] = normals(at + move, mesh["index"]) - n
        bend = curvature(at, n, mesh["index"])
        sky = open_sky(at, n, [(at, mesh["index"])], reach=0.12, cell=0.003, bias=0.004)
        # The ball of the eye carries the shade of the upper lid and, in place of
        # the bend, how far it is to the lower one (8 mm = 1).
        sky = np.where(eye, 0.30 + 0.70 * step(mesh["above"], -1.0, 4.5), sky)
        sky = np.maximum(sky, 0.8 * mesh["shut"])
        bend = np.where(eye, np.clip(mesh["under"] / 8, 0, 1) * 200, bend)
        uv = remap(mesh["uv"], mesh["kind"])
        # Iris: the front of the eyeball, in the new layout.
        front = np.where(eye)[0][np.argmax(at[eye][:, 2])]
        rig = src[mix[0][0]].rig
        write(work / "out" / f"head_{name}", {"kind": "head", "rig": sex, "iris": [float(uv[front][0]), float(uv[front][1])], "grey": how.get("grey", 0.0), "shaved": bool(how.get("shaved")), "bones": rig.names, "blends": [] if name in OWN else [b for b, _ in shape.SHAPES]},
              at=at, normal=n, uv=uv, index=mesh["index"], joint=mesh["bones"], weight=mesh["weights"], **blends,
              color=np.stack([sky, np.clip(bend / 200, 0, 1), eye.astype(float), (mesh["kind"] == 1).astype(float)], 1))
        if bare:
            a = np.asarray(Image.open(art / "heads" / f"{name}_color.webp").convert("RGBA"))[..., 3:] / 255.0
        grow(work, name, sex, how, mesh, n, sky, uv, a[..., 0], rig.names)
        print(name, len(at), len(mesh["index"]), flush=True)


if __name__ == "__main__":
    main()
