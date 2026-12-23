"""The country round the town: a basin of the Taihang range in She County,
Hebei (36.549 N, 113.663 E), turned so that the winter sun goes down in the
gap between its two highest mountains.

    python nature/make/hills.py <tile folder>     then props/make/bake.gd

Writes the mesh (art/hills/hills.res by way of bake.gd) and, in the polar
frame of the town (u = bearing from north clockwise / 360, v = log distance):
  land.webp     world normal x, z; sky seen; alpha: bare rock
  cover.webp    scrub and wood; terraces and fields; gully floors
  dusk_a/b.webp the height of the skyline toward the low sun, for the shade
                of one hill on another, far past any shadow map
"""
import json, sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "props/make")]
import mesh, tiles

LON, LAT, TURN = 113.663, 36.549, 98.0
Z = 12                                   # 30.7 m a pixel, the grain of SRTM
R0, R1 = 185.0, 15500.0                  # metres
ROWS, COLS = 1024, 4096
TOWN = (-190.0, -210.0, 190.0, 210.0)    # world/ground.gd lays this part
TARGET = 225_000                         # triangles
OUT = mesh.ROOT / "art/hills"
SUN = (116, 125, 136, 152, 208, 224, 234, 243)   # bearings, as dusk.gdshaderinc has them
SPAN = np.log(R1 / R0)
RASTER, CELL = 2112, 15.0                # a square copy for ray walks


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


class Land:
    def __init__(self, folder):
        px, py = tiles.pixel(LON, LAT, Z); self.m = tiles.metres(LAT, Z)
        reach = int(np.ceil(23500 / self.m / 256))
        x0, y0 = int(px // 256) - reach, int(py // 256) - reach
        H = tiles.patch(Z, x0, y0, x0 + 2 * reach, y0 + 2 * reach, folder)
        M = ndimage.median_filter(H, 7); bad = np.abs(H - M) > 60
        H = np.where(bad, M, H); print("tiles", H.shape, "spikes", int(bad.sum()))
        # SRTM's own noise is a few metres from pixel to pixel.
        self.H = ndimage.spline_filter(ndimage.gaussian_filter(H, .6), 3).astype(np.float32)
        self.at = (px - x0 * 256 - .5, py - y0 * 256 - .5)
        t = np.radians(TURN); self.c, self.s = np.cos(t), np.sin(t)
        near = self.raw(*(500 * np.array([np.sin(np.arange(12)), np.cos(np.arange(12))])))
        self.floor = float(np.median(near)); print("floor", self.floor, "within 500 m", near.min() - self.floor, near.max() - self.floor)
        a = (np.arange(RASTER) - RASTER / 2 + .5) * CELL
        self.gx, self.gz = np.meshgrid(a, a)
        self.grid = self.shape(self.gx, self.gz)

    def raw(self, x, z):
        # A bearing b in the world is b - TURN on the ground.
        e, n = x * self.c + z * self.s, x * self.s - z * self.c
        return ndimage.map_coordinates(self.H, [self.at[1] - n / self.m, self.at[0] + e / self.m], order=3, prefilter=False, mode="nearest")

    def shape(self, x, z):
        """Height over the plain, with what thirty metre data leaves out."""
        x, z = x.astype(np.float32), z.astype(np.float32)
        h = self.raw(x, z) - self.floor
        d = 25.0
        gx, gz = (self.raw(x + d, z) - self.raw(x - d, z)) / (2 * d), (self.raw(x, z + d) - self.raw(x, z - d)) / (2 * d)
        steep = np.hypot(gx, gz)
        far = np.hypot(x, z)
        # Taihang limestone weathers in ledges: treads and cliffs at the same
        # heights right along a face.
        ledge = 74.0; wander = noise(x / 900, z / 900, 3) * 34
        t = (h + wander) / ledge; f = t - np.floor(t)
        h = h + (smooth(.30, .70, f) - f) * ledge * .55 * smooth(.38, .75, steep)
        # Gullies: ripples across the slope that run down it, each octave bent
        # by the last, so that they fork.
        k = 0
        for wave, much in ((230, .090), (105, .085), (48, .075), (23, .05)):
            w, wx, wz = rills(x / wave, z / wave, gx, gz, 11 + k); k += 1
            a = much * wave * smooth(.06, .55, steep)
            h = h + a * w; gx = gx + a / wave * wx; gz = gz + a / wave * wz
        h = h + noise(x / 60, z / 60, 7) * 1.6 * smooth(.05, .3, steep)
        # The plain by the walls is dead level.
        box = np.hypot(np.maximum(np.abs(x) - 190, 0), np.maximum(np.abs(z) - 210, 0))
        return (h * smooth(60, 1250, box)).astype(np.float32)


def hashed(ix, iz, seed):
    h = (ix.astype(np.int64) * 374761393 + iz.astype(np.int64) * 668265263 + seed * 1442695040888963407 % (1 << 40)) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
    h = h ^ (h >> 16)
    return (h & 0xffff).astype(np.float32) / 65535, (h >> 16).astype(np.float32) / 65535


def noise(x, z, seed):
    ix, iz = np.floor(x), np.floor(z); fx, fz = x - ix, z - iz
    fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    v = lambda a, b: hashed(ix + a, iz + b, seed)[0] * 2 - 1
    return (v(0, 0) * (1 - fx) + v(1, 0) * fx) * (1 - fz) + (v(0, 1) * (1 - fx) + v(1, 1) * fx) * fz


def rills(x, z, gx, gz, seed):
    n = np.hypot(gx, gz) + 1e-5; sx, sz = -gz / n, gx / n
    ix, iz = np.floor(x), np.floor(z)
    total = np.zeros_like(x); cosine = np.zeros_like(x); sine = np.zeros_like(x)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            jx, jz = hashed(ix + a, iz + b, seed)
            dx, dz = x - (ix + a + .15 + .7 * jx), z - (iz + b + .15 + .7 * jz)
            w = np.exp(-2.2 * (dx * dx + dz * dz)); p = (dx * sx + dz * sz) * 2 * np.pi
            total += w; cosine += w * np.cos(p); sine += w * np.sin(p)
    c, s = cosine / total, sine / total
    # Sharp floors and round backs.
    return (1 - np.abs(c)) * -.9 + .45 + c * .35, -s * sx * 5, -s * sz * 5


def split_errors(h, own, tall):
    """Longest edge bisection over square tiles, coarse from fine: each point
    carries the greatest error under it, so any threshold closes."""
    N = h.shape[0] - 1; E = np.maximum(own * 0, 0).astype(np.float32)
    s = 2
    def far(e, s):                       # wide triangles would cut the corner
        return np.where(s > 128, 9.0, e)
    while s <= N:
        q = s // 2; H = h
        # Middles of the sides of the squares of size s.
        for axis in (0, 1):
            m = np.abs(H[q::s, ::s] - (H[:-1:s, ::s] + H[s::s, ::s]) / 2) * own[q::s, ::s] if axis == 0 else \
                np.abs(H[::s, q::s] - (H[::s, :-1:s] + H[::s, s::s]) / 2) * own[::s, q::s]
            m = far(m, s)
            if s > 2:
                c = E[s // 4::q, s // 4::q]           # centres of the squares of half the size
                r = q // 1
                C = np.zeros((c.shape[0] + 2, c.shape[1] + 2), np.float32); C[1:-1, 1:-1] = c
                C[:, 0], C[:, -1] = C[:, -2], C[:, 1]  # round the compass
                if axis == 0:
                    i = np.arange(m.shape[0]) * 2; j = np.arange(m.shape[1]) * 2
                    for a in (1, 2):
                        for b in (0, 1): m = np.maximum(m, C[np.ix_(i + a, j + b)])
                else:
                    i = np.arange(m.shape[0]) * 2; j = np.arange(m.shape[1]) * 2
                    for a in (0, 1):
                        for b in (1, 2): m = np.maximum(m, C[np.ix_(i + a, j + b)])
            if axis == 0: m[:, 0] = m[:, -1] = np.maximum(m[:, 0], m[:, -1]); E[q::s, ::s] = m
            else: E[::s, q::s] = m
        # Middles of the squares.
        a, b, c, d = H[:-1:s, :-1:s], H[:-1:s, s::s], H[s::s, :-1:s], H[s::s, s::s]
        i, j = np.indices(a.shape); main = (i + j) % 2 == 0
        m = np.abs(H[q::s, q::s] - np.where(main, (a + d) / 2, (b + c) / 2)) * own[q::s, q::s]
        m = far(m, s)
        for e in (E[q::s, :-1:s], E[q::s, s::s], E[:-1:s, q::s], E[s::s, q::s]): m = np.maximum(m, e)
        E[q::s, q::s] = m
        s *= 2
    return E


def cut(E, limit):
    N = E.shape[0] - 1; tiles_ = (E.shape[1] - 1) // N; T = []
    for t in range(tiles_):
        x = t * N; a, b, c, d = (0, x), (0, x + N), (N, x), (N, x + N)
        # (end, end, right angle)
        T += [(a, d, b), (d, a, c)] if t % 2 == 0 else [(b, c, d), (c, b, a)]
    T = np.array(T, np.int32); done = []
    while len(T):
        a, b, c = T[:, 0], T[:, 1], T[:, 2]; m = (a + b) // 2
        whole = (np.abs(a - b).max(1) > 1) | (np.abs(a - b).min(1) == 0) & (np.abs(a - b).max(1) > 1)
        go = whole & (E[m[:, 0], m[:, 1]] > limit)
        done.append(T[~go]); a, b, c, m = a[go], b[go], c[go], m[go]
        T = np.concatenate([np.stack([c, a, m], 1), np.stack([b, c, m], 1)])
    return np.concatenate(done)


def outside(V, F):
    """What of each triangle lies outside the town's own ground."""
    x0, z0, x1, z1 = TOWN; P = V[F]
    lo, hi = P.min(1), P.max(1)
    free = (hi[:, 0] <= x0) | (lo[:, 0] >= x1) | (hi[:, 2] <= z0) | (lo[:, 2] >= z1)
    keep = [F[free]]; more = []; n = len(V)
    def side(poly, k, at, sign):          # part with sign * (p[k] - at) >= 0
        out = []
        for i in range(len(poly)):
            p, q = poly[i], poly[(i + 1) % len(poly)]; dp, dq = sign * (p[k] - at), sign * (q[k] - at)
            if dp >= 0: out.append(p)
            if (dp > 0 > dq) or (dp < 0 < dq): out.append(p + (q - p) * dp / (dp - dq))
        return out
    faces = []
    for tri in P[~free]:
        rest = [np.array(p) for p in tri]
        for k, at, sign in ((0, x0, -1), (0, x1, 1), (2, z0, -1), (2, z1, 1)):
            if len(rest) < 3: break
            piece = side(rest, k, at, sign); rest = side(rest, k, at, -sign)
            if len(piece) >= 3:
                for i in range(1, len(piece) - 1): faces.append(n + len(more) + np.array([0, i, i + 1]))
                more.extend(piece)
    if faces: keep.append(np.array(faces)); V = np.vstack([V, np.array(more, np.float32)])
    return V, np.concatenate(keep)


def main(folder):
    OUT.mkdir(parents=True, exist_ok=True)
    land = Land(folder)
    az = np.arange(COLS + 1) / COLS * 2 * np.pi; r = R0 * np.exp(np.arange(ROWS + 1) / ROWS * SPAN)
    A, R = np.meshgrid(az, r)
    X, Z_ = (R * np.sin(A)).astype(np.float32), (-R * np.cos(A)).astype(np.float32)
    H = np.concatenate([land.shape(X[k:k + 128], Z_[k:k + 128]) for k in range(0, ROWS + 1, 128)])
    H[:, -1] = H[:, 0]
    # The earth falls away: half a metre at three kilometres, 16 at fifteen.
    H -= R ** 2 / (2 * 6371000 * 1.15)
    print("heights", H.min(), H.max())

    # What can be seen from anywhere in town up to 45 m.
    e = np.arctan((H - 45) / R); top = np.maximum.accumulate(e, 0)
    seen = e >= top - np.radians(.35)
    seen = ndimage.maximum_filter(seen, (5, 41), mode=("nearest", "wrap"))
    own = np.where(seen, 1.0, .12) / R
    E = split_errors(H.astype(np.float32), own.astype(np.float32), None)
    lo, hi = 1e-6, 1e-1
    for _ in range(22):
        mid = np.sqrt(lo * hi); T = cut(E, mid)
        if len(T) > TARGET: lo = mid
        else: hi = mid
    T = cut(E, hi); print("triangles", len(T), "error", np.degrees(hi), "degrees")
    flat = (T[..., 0] * (COLS + 1) + T[..., 1]).astype(np.int64)
    ids, F = np.unique(flat, return_inverse=True); F = F.reshape(-1, 3)
    V = np.stack([X.ravel()[ids], H.ravel()[ids], Z_.ravel()[ids]], 1)
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])[:, 1]
    F[n > 0] = F[n > 0][:, ::-1]           # Godot winds clockwise
    V, F = outside(V.astype(np.float32), F)
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])[:, 1]
    F[n > 0] = F[n > 0][:, ::-1]; F = F[np.abs(n) > 1e-3]
    mid = V[F].mean(1); where = (np.degrees(np.arctan2(mid[:, 0], -mid[:, 2])) % 360 // 30).astype(int)
    surfaces = []
    for k in range(12):
        f = F[where == k]; use, f = np.unique(f, return_inverse=True)
        surfaces.append(dict(name=f"bearing_{k * 30}", vertex=V[use], index=f.ravel()))
    mesh.write("hills", "hills", surfaces, lods=False, compress=False, flat=True)

    pictures(land, X[:, :-1], Z_[:, :-1], H[:, :-1], R[:, :-1])
    eight = np.degrees(np.arctan((H - 8) / R)).max(0)[:-1]
    print("skyline, degrees from 8 m, every 10:", eight[::COLS // 36].round(1).tolist())
    (OUT / "hills.json").write_text(json.dumps(dict(
        source="SRTM by way of Terrain Tiles on AWS", lon=LON, lat=LAT, turned=TURN, kinds=KINDS, trees=planting(land), r0=R0, r1=R1, triangles=len(F),
        skyline=[round(float(v), 2) for v in ndimage.uniform_filter1d(eight, 5, mode="wrap")[(np.arange(360) / 360 * COLS).astype(int)]])) + "\n")


KINDS = ["elm", "scholar", "willow", "juniper", "pine", "persimmon"]


def planting(land):
    """[kind, variant, x, y, z, scale]: rows by the cart tracks, cypresses over
    graves in the fields, and what grows on the hills."""
    rng = np.random.default_rng(12); out = []
    box = lambda x, z: np.hypot(np.maximum(np.abs(x) - 190, 0), np.maximum(np.abs(z) - 210, 0))
    def add(kind, x, z, scale):
        x, z = np.atleast_1d(x), np.atleast_1d(z); d = 12.0
        h = land.shape(x, z); g = np.hypot(land.shape(x + d, z) - land.shape(x - d, z), land.shape(x, z + d) - land.shape(x, z - d)) / (2 * d)
        h = h - (x * x + z * z) / (2 * 6371000 * 1.15)
        for i in range(len(x)):
            if box(x[i], z[i]) < 40: continue
            if kind < 3 and g[i] > .30 or kind > 2 and g[i] > .95: continue
            out.append([int(kind), int(rng.integers(1, 4)), round(float(x[i]), 1), round(float(h[i]) - .25, 2), round(float(z[i]), 1), round(float(scale * rng.uniform(.8, 1.2)), 2)])
    def place(a, b):
        t, r = rng.uniform(0, 2 * np.pi), np.exp(rng.uniform(np.log(a), np.log(b))); return r * np.sin(t), -r * np.cos(t)
    for _ in range(46):
        x, z = place(270, 1900); a = rng.choice([0, np.pi / 2]) + rng.normal(0, .18); n = int(rng.integers(6, 24))
        t = np.arange(n) * rng.uniform(5, 8); t = t[rng.random(n) > .16] + rng.normal(0, .5)
        add(int(rng.choice([0, 0, 1, 2])), x + np.cos(a) * t, z + np.sin(a) * t, .85)
    for _ in range(30):
        x, z = place(290, 2000); n = int(rng.integers(3, 9))
        add(3, x + rng.normal(0, 7, n), z + rng.normal(0, 7, n), .8)
    for _ in range(170):
        x, z = place(270, 1600); add(int(rng.choice([0, 5, 5, 1])), x, z, .8)
    many = 9000; t, r = rng.uniform(0, 2 * np.pi, many), np.exp(rng.uniform(np.log(700), np.log(6000), many))
    x, z = r * np.sin(t), -r * np.cos(t); d = 25.0
    h = land.shape(x, z); gx, gz = (land.shape(x + d, z) - land.shape(x - d, z)) / (2 * d), (land.shape(x, z + d) - land.shape(x, z - d)) / (2 * d)
    slope = np.hypot(gx, gz); n = noise(x / 260, z / 260, 5)
    ok = (h > 35) & (slope > .12) & (slope < .9) & (rng.random(many) < .30 + .55 * n + .5 * np.clip(gz * 1.5, -.3, .6))
    for kind, part in ((3, rng.random(many) < .7), (4, None)):
        pick = ok & part if part is not None else ok & ~last
        last = part if part is not None else last
        add(kind, x[pick], z[pick], .55 if kind == 3 else .7)
    print("trees", len(out)); return out


def pictures(land, X, Z, H, R):
    X, Z, H, R = (a[:ROWS] for a in (X, Z, H, R))
    P = np.stack([X, H, Z], -1)
    du = np.roll(P, -1, 1) - np.roll(P, 1, 1); dv = np.gradient(P, axis=0)
    N = np.cross(du, dv); N /= np.linalg.norm(N, axis=-1, keepdims=True); N[N[..., 1] < 0] *= -1
    slope = np.sqrt(1 - N[..., 1] ** 2) / np.maximum(N[..., 1], .05)
    # Gully floors: lower than the ground round about.
    wide = ndimage.gaussian_filter(H, (6, 6), mode=("nearest", "wrap"))
    low = np.clip((wide - H) / (R * .006 + 1.5) * .5 + .5, 0, 1)
    n1 = noise(X / 340, Z / 340, 21) * .6 + noise(X / 120, Z / 120, 22) * .4
    rock = smooth(.72, 1.15, slope + n1 * .22 + smooth(150, 700, H) * .12)
    north = np.clip(-N[..., 2] * 1.6 + .5, 0, 1)
    scrub = np.clip(smooth(.14, .5, slope + n1 * .16) * (.45 + .55 * north) + (low - .5) * .7 + n1 * .25, 0, 1) * (1 - rock)
    scrub *= smooth(25, 170, H + n1 * 60)
    fields = (1 - smooth(.24, .42, slope + n1 * .06)) * (1 - smooth(230, 420, H + n1 * 90))

    # The skyline from every point: in the bearings of the low winter sun for
    # the shade, and round the compass for how much sky is left.
    r2, c2 = 512, 2048
    x, z = X[1::2, 1::2], Z[1::2, 1::2]; h = H[1::2, 1::2] + 1.5
    G = np.maximum(land.grid, -200); half = RASTER / 2
    def skyline(bearing, steps):
        a = np.radians(bearing); s, c = np.sin(a), -np.cos(a); top = np.zeros((r2, c2), np.float32)
        for d in steps:
            i = ((z + c * d) / CELL + half).astype(np.int32); j = ((x + s * d) / CELL + half).astype(np.int32)
            ok = (i >= 0) & (j >= 0) & (i < RASTER) & (j < RASTER)
            g = np.where(ok, G[np.clip(i, 0, RASTER - 1), np.clip(j, 0, RASTER - 1)], -500)
            top = np.maximum(top, (g - ((x + s * d) ** 2 + (z + c * d) ** 2) / (2 * 6371000 * 1.15) - h) / d)
        return np.arctan(top)
    angle = np.dstack([skyline(b, np.geomspace(22, 12000, 72)) for b in SUN])
    sky = np.mean([np.cos(skyline(k * 45, np.geomspace(22, 6000, 30))) for k in range(8)], 0) ** 2
    sky = ndimage.zoom(sky, 2, order=1, mode="nearest", grid_mode=True)
    sky = sky * (1 - .55 * np.clip(low - .5, 0, .5) * 2)

    byte = lambda *c: (np.clip(np.dstack(c), 0, 1) * 255 + .5).astype(np.uint8)
    save = lambda a, name, q: Image.fromarray(a).save(OUT / name, quality=q, alpha_quality=q, method=6, exact=True)
    save(byte(N[..., 0] * .5 + .5, N[..., 2] * .5 + .5, sky, rock), "land.webp", 90)
    save(byte(scrub, fields, low), "cover.webp", 84)
    # The square root keeps the fine steps for low skylines.
    save(byte(*[np.sqrt(angle[..., k] / 1.2) for k in range(0, 4)]), "dusk_a.webp", 92)
    save(byte(*[np.sqrt(angle[..., k] / 1.2) for k in range(4, 8)]), "dusk_b.webp", 92)
    for n in ("land", "cover", "dusk_a", "dusk_b"): importer(OUT / f"{n}.webp")
    print("pictures", [(OUT / f"{n}.webp").stat().st_size // 1024 for n in ("land", "cover", "dusk_a", "dusk_b")], "kB")


def importer(path):
    if (path.parent / (path.name + ".import")).exists(): return
    (path.parent / (path.name + ".import")).write_text(
        '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
        f'source_file="res://{path.relative_to(mesh.ROOT)}"\n\n[params]\n\n'
        "compress/mode=2\ncompress/high_quality=true\ncompress/lossy_quality=0.7\ncompress/normal_map=2\ncompress/channel_pack=1\n"
        "mipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nprocess/fix_alpha_border=false\nprocess/premult_alpha=false\ndetect_3d/compress_to=0\n")


if __name__ == "__main__": main(sys.argv[1])
