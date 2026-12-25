"""Mane, forelock and tail: narrow ribbons that lie over one another, each with
a strip of strands on it (strands.py paints them). A ribbon follows the skin
from its root and then hangs. uv = place in the strip, uv2 = (how far from the
root, shade of this ribbon)."""
import numpy as np
from cast import normals
from rig import NAMES

COL = {n: k for k, n in enumerate(NAMES)}


class Ribbons:
	def __init__(self):
		self.v, self.n, self.uv, self.uv2, self.f, self.w, self.c = [], [], [], [], [], [], []
		self.count = 0

	def add(self, path, across, face, width, weights, cell, tone, cover=1.0):
		"""path (k,3), across (k,3) unit, face (k,3) normal, width (k,), weights (k,bones)."""
		k = len(path)
		t = np.linspace(0, 1, k)
		for s in (-0.5, 0.5):
			self.v.append(path + across * (width * s)[:, None])
			# Rounded: the edges look away from one another, so that a lock is no sheet.
			n = face + across * s * 0.9
			self.n.append(n / np.linalg.norm(n, axis=1, keepdims=True))
			self.uv.append(np.stack([np.full(k, (cell + 0.04 + 0.92 * (s + 0.5)) / 4), 1 - t], 1))
			self.uv2.append(np.stack([t, np.full(k, tone)], 1))
			self.w.append(weights)
			self.c.append(np.full(k, cover))
		b = self.count
		for i in range(k - 1):
			self.f += [(b + i, b + k + i, b + i + 1), (b + i + 1, b + k + i, b + k + i + 1)]
		self.count += 2 * k

	def surface(self):
		v, n, w = np.concatenate(self.v), np.concatenate(self.n), np.concatenate(self.w)
		c = np.concatenate(self.c)
		return dict(v=v, n=n, f=np.array(self.f), uv=np.concatenate(self.uv), uv2=np.concatenate(self.uv2), w=w, rgba=np.stack([c, c, c, c], 1))


def crest(skin, z0, z1, k):
	"""The top line of the neck."""
	z = np.linspace(z0, z1, k)
	y0 = 3.0
	d, _, _ = skin.hit(np.stack([0 * z, 0 * z + y0, z], 1), [0, -1, 0])
	return np.stack([0 * z, y0 - d, z], 1)


def mane(rib, skin, at, style, size, g):
	"""Along the crest from the withers to between the ears."""
	back, front = at["Neck1"][2] - 0.10 * size, at["EarL"][2] - 0.012 * size
	top = crest(skin, back, front, 200)
	s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(top, axis=0), axis=1))]
	total = s[-1]
	place = lambda q: np.stack([np.interp(q * total, s, top[:, i]) for i in range(3)], -1)
	along = place(1.0) - place(0.0)
	along /= np.linalg.norm(along)
	over = np.cross([1., 0, 0], along)
	if over[1] < 0: over = -over
	if style in ("cropped", "mule"):
		# Stands up like a brush: the mane of the war horses on the Tang reliefs is clipped,
		# with a few tufts left; a mule's is thin and short.
		high = {"cropped": 0.062, "mule": 0.05}[style] * size
		for row in range(5 if style == "cropped" else 3):
			for q in np.linspace(0.015, 1.0, 64 if style == "cropped" else 44):
				q = np.clip(q + g.normal() * 0.004, 0, 1)
				lean = (row / (4 if style == "cropped" else 2) - 0.5) * 0.9 + g.normal() * 0.10
				h = high * (0.45 + 0.55 * min(1, q * 7)) * (0.85 + 0.25 * g.random())
				if style == "cropped" and any(abs(q - c) < 0.032 for c in (0.42, 0.60, 0.78)): h *= 1.5
				p0 = place(q) + np.array([lean * 0.020 * size, 0, 0]) - over * 0.008 * size
				d = over + np.array([lean, 0, 0]) * 0.55 + along * (0.25 + g.normal() * 0.15)
				d /= np.linalg.norm(d)
				t = np.linspace(0, 1, 3)[:, None]
				path = p0 + d * h * t
				face = np.tile([1. if lean > 0 else -1., 0.25, 0], (3, 1))
				rib.add(path, np.tile(along, (3, 1)), face, np.full(3, 0.036 * size), skin.near(np.tile(p0, (3, 1))), g.integers(4), g.random())
		return
	long = {"long": 0.24, "bushy": 0.27}[style] * size
	rows = {"long": 4, "bushy": 5}[style]
	for row in range(rows):
		many = 34 if row < rows - 1 else 26
		for q in (np.arange(many) + g.random()) / many:
			q = np.clip(q + g.normal() * 0.01, 0.0, 0.995)
			side = -1.0
			# A pony's thick mane falls to both sides here and there.
			if style == "bushy" and g.random() < 0.22: side = 1.0
			root = place(q) - over * 0.004 * size
			reach = long * (0.5 + 0.5 * np.sin(np.pi * np.clip(q * 0.8 + 0.18, 0, 1))) * (0.75 + 0.5 * g.random()) * (1 - 0.12 * row)
			k = 7
			path, face = [root + over * (0.004 + 0.004 * row) * size + np.array([side * 0.004, 0, 0])], [over + [side * 0.4, 0, 0]]
			lift = (0.006 + 0.0065 * (rows - row) + 0.006 * g.random()) * size
			step = reach / (k - 1)
			drift = -0.10 + g.normal() * 0.16
			y, z = root[1], root[2]
			for i in range(1, k):
				y -= step * (0.45 if i == 1 else 0.97)
				z += step * (drift - 0.25 * over[2] * (i < 2))
				d, _, _ = skin.last([0, y, z], [side, 0, 0], 0.5)
				x = d[0] if np.isfinite(d[0]) and d[0] < 0.45 else 0.0
				last = path[-1][0] * side
				# Hangs free where the neck falls away under it.
				x = max(x + lift, last - 0.012 * size) if x > 0 else last
				if i == 1: x = min(x, 0.05 * size + lift)
				path.append(np.array([side * x, y, z]))
				face.append(np.array([side, 0.25, 0]))
			path, face = np.array(path), np.array(face, float)
			across = np.cross(np.gradient(path, axis=0), face)
			across /= np.linalg.norm(across, axis=1, keepdims=True)
			width = np.linspace(1.0, 0.75, k) * (0.040 + 0.02 * g.random()) * size
			w = skin.near(np.concatenate([path[:1]] * 2 + [path[1:k - 1]]))
			rib.add(path, across, face / np.linalg.norm(face, axis=1, keepdims=True), width, w, g.integers(4), g.random())


def forelock(rib, skin, at, head_way, size, g, long):
	"""Between the ears, down over the forehead."""
	rooted = np.zeros((1, len(NAMES)))
	rooted[0, COL["Head"]] = 1
	for i in range(18):
		x = np.clip(g.normal() * 0.013, -.024, .024) * size
		z0 = at["EarL"][2] + (0.004 + 0.02 * g.random()) * size
		reach = long * size * (0.6 + 0.5 * g.random())
		k = 6
		path = []
		for t in np.linspace(0, 1, k):
			z = z0 + head_way[2] * reach * t
			xx = np.clip(x * (1 + 1.6 * t), -.045 * size, .045 * size)
			d, _, _ = skin.hit([[xx, 3.0, z]], [0, -1, 0])
			if path and np.isfinite(d[0]) and 3.0 - d[0] > path[-1][1] + 0.02: d = [3.0 - path[-1][1] + 0.01]
			if not np.isfinite(d[0]) or d[0] > 3.0: d = [3.0 - path[-1][1] + 0.02] if path else [3.0 - at["EarL"][1]]
			path.append([xx, 3.0 - d[0] + (0.007 + 0.010 * g.random() * np.sin(np.pi * t)) * size, z])
		path = np.array(path)
		face = np.tile([x * 8, 0.8, 0.6], (k, 1))
		across = np.cross(np.gradient(path, axis=0), face)
		across /= np.linalg.norm(across, axis=1, keepdims=True)
		rib.add(path, across, face / np.linalg.norm(face, axis=1, keepdims=True), np.linspace(1, .6, k) * 0.030 * size, np.tile(rooted, (k, 1)), g.integers(4), g.random())


def tail(rib, path, weigh, style, size, g):
	"""path(t) -> point down the middle of the tail, t 0 at the dock and 1 at the tip."""
	many, k = {1.0: (110, 11), 0.9: (70, 9), 0.6: (46, 10)}[style]
	for i in range(many):
		a = g.random() * 2 * np.pi
		root = (0.02 + 0.34 * g.random() ** 1.2) if style != 0.6 else (0.18 + 0.34 * g.random())
		if style == 0.9: root *= 1.0
		end = min(1.0, root + 0.5 + 0.5 * g.random()) if style != 0.9 else 1.0
		t = np.linspace(root, end, k)
		mid = path(t)
		s = (t - root) / (end - root)
		# Narrow at the dock, fullest two thirds down, thin at the tip.
		full = (0.020 + 0.052 * np.sin(np.pi * np.clip(t * 0.85 + 0.05, 0, 1)) ** 1.3) * size * (0.35 + 0.75 * np.sqrt(g.random()))
		if style == 0.6: full *= 0.75
		if style == 0.9: full = (0.026 + 0.020 * np.abs(np.sin(np.pi * t * 2.5))) * size * (0.6 + 0.5 * g.random())
		full = full * np.clip(0.55 + s * 3, 0, 1)
		wave = 0.008 * size * np.sin(s * 5 + g.random() * 6)
		off = np.stack([np.cos(a) * full * 0.85 + wave, np.zeros(k), np.sin(a) * full], 1)
		p = mid + off
		face = np.tile([np.cos(a), 0.15, np.sin(a)], (k, 1))
		across = np.cross(np.gradient(p, axis=0), face)
		across /= np.linalg.norm(across, axis=1, keepdims=True)
		rib.add(p, across, face / np.linalg.norm(face, axis=1, keepdims=True), (0.022 + 0.036 * np.sin(np.pi * np.clip(s * 0.8 + .12, 0, 1))) * size * (0.8 if style != 1.0 else 1.0), weigh(t), g.integers(4), g.random(), 0.55 + 0.45 * full.max() / (0.08 * size) if style == 1.0 else 0.85)
