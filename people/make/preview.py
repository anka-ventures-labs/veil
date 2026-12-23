"""A small software renderer, to look at shapes without starting the engine."""
import numpy as np
from PIL import Image


def draw(meshes, size=(420, 760), yaw=0.0, centre=(0, 0.9, 0), tall=1.95, pitch=0.0):
    """meshes: [(at, index, colour)], faces lit from the upper left."""
    w, h = size
    c, s = np.cos(np.radians(yaw)), np.sin(np.radians(yaw))
    cp, sp = np.cos(np.radians(pitch)), np.sin(np.radians(pitch))
    view = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]]) @ np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
    k = h / tall
    depth = np.full(w * h, -1e9)
    out = np.full((w * h, 3), 235.0)
    light = np.array([-0.5, 0.55, 0.67])
    for at, index, colour in meshes:
        p = (np.asarray(at) - centre) @ view.T
        t = p[index]
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        smooth = np.zeros_like(p)
        for i in range(3):
            np.add.at(smooth, index[:, i], n)
        smooth /= np.linalg.norm(smooth, axis=1, keepdims=True) + 1e-12
        far = np.linalg.norm(t - np.roll(t, 1, 1), axis=2).max(1) * k
        for q in (2, 4, 8, 16, 32, 64):
            pick = (far <= q) & (far > (q / 2 if q > 2 else -1))
            if not pick.any():
                continue
            m = max(2, int(q * 1.6))
            a, b = np.meshgrid(np.arange(m + 1) / m, np.arange(m + 1) / m)
            ok = a + b <= 1
            bary = np.stack([1 - a[ok] - b[ok], a[ok], b[ok]], 1)
            pts = np.einsum("qk,tkd->tqd", bary, t[pick]).reshape(-1, 3)
            ns = np.einsum("qk,tkd->tqd", bary, smooth[index[pick]]).reshape(-1, 3)
            x = (pts[:, 0] * k + w / 2).astype(int)
            y = (h / 2 - pts[:, 1] * k).astype(int)
            on = (x >= 0) & (x < w) & (y >= 0) & (y < h)
            cell, z, ns = (y * w + x)[on], pts[on, 2], ns[on]
            order = np.argsort(z)
            cell, z, ns = cell[order], z[order], ns[order]
            last = np.full(w * h, -1)
            last[cell] = np.arange(len(cell))
            hit = np.where(last >= 0)[0]
            who = last[hit]
            better = z[who] > depth[hit]
            hit, who = hit[better], who[better]
            depth[hit] = z[who]
            nn = ns[who]
            nn = nn / (np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12)
            back = nn[:, 2] < 0
            nn[back] *= -1
            shade = 0.25 + 0.75 * np.clip(nn @ light / np.linalg.norm(light), 0, 1)
            out[hit] = np.array(colour) * shade[:, None] * np.where(back, 0.6, 1.0)[:, None]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8).reshape(h, w, 3))


def strip(images, path):
    w = sum(i.width for i in images)
    s = Image.new("RGB", (w, max(i.height for i in images)), "white")
    x = 0
    for i in images:
        s.paste(i, (x, 0))
        x += i.width
    s.save(path)
