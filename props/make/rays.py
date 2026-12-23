"""Shade and rounded edges from rays.c, built with the system's C compiler."""
import ctypes, subprocess
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
LIB = HERE.parents[1] / "art/.src/rays.dylib"
if not LIB.exists() or LIB.stat().st_mtime < (HERE / "rays.c").stat().st_mtime:
    LIB.parent.mkdir(parents=True, exist_ok=True)
    subprocess.check_call(["cc", "-O3", "-ffast-math", "-shared", "-fPIC", "-o", str(LIB), str(HERE / "rays.c"), "-lpthread", "-lm"])
_c = ctypes.CDLL(str(LIB))
_c.build.restype = ctypes.c_void_p
F = np.ctypeslib.ndpointer(np.float32, flags="C")
I = np.ctypeslib.ndpointer(np.int32, flags="C")
V = ctypes.c_void_p
_c.build.argtypes = [F, ctypes.c_int, I, ctypes.c_int]
_c.drop.argtypes = [V]
_c.open_sky.argtypes = [V, F, F, ctypes.c_int, ctypes.c_int, ctypes.c_float, ctypes.c_float, ctypes.c_float, F]
_c.rounded.argtypes = [V, F, F, F, ctypes.c_int, ctypes.c_int, ctypes.c_float, F]
_c.nearest.argtypes = [V, F, F, ctypes.c_int, ctypes.c_float, F]


def _f(a): return np.ascontiguousarray(a, np.float32)


class Scene:
    def __init__(self, vertices, triangles):
        v, t = _f(vertices), np.ascontiguousarray(np.asarray(triangles).reshape(-1, 3), np.int32)
        self.bvh = _c.build(v, len(v), t, len(t))
        n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        self.normals = _f(n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-20))

    def __del__(self):
        _c.drop(self.bvh)

    def sky(self, points, normals, rays=48, far=1.5, floor=-1e30, through=0.0):
        """Open share of the cosine-weighted hemisphere, 0 to 1."""
        out = np.zeros(len(points), np.float32)
        _c.open_sky(self.bvh, _f(points), _f(normals), len(points), rays, far, floor, through, out)
        return out

    def rounded(self, points, normals, radius, rays=48):
        """(normal, bend): bend above zero on an outer edge, below in a corner.
        Triangles must face outward (counter-clockwise from outside)."""
        out = np.zeros((len(points), 4), np.float32)
        _c.rounded(self.bvh, self.normals, _f(points), _f(normals), len(points), rays, radius, out)
        return out[:, :3], out[:, 3]

    def distance(self, points, directions, far=1e3):
        out = np.zeros(len(points), np.float32)
        _c.nearest(self.bvh, _f(points), _f(directions), len(points), far, out)
        return out


_c.look.argtypes = [V, F, F, ctypes.c_int, ctypes.c_float, I, F]


def look(scene, origins, directions, far=1e3):
    """First triangle along each ray (or -1), and (distance, u, v)."""
    n = len(origins)
    tri, at = np.zeros(n, np.int32), np.zeros((n, 3), np.float32)
    _c.look(scene.bvh, _f(origins), _f(directions), n, far, tri, at)
    return tri, at
