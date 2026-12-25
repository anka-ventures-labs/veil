"""Saddle, blanket, girth, breast strap, crupper, bridle, bit, reins and stirrups,
fitted on whatever body they are given.

After what is known of Tang horse gear, from memory of these and not measured from
them: the horses on the six reliefs of the Zhao Mausoleum (7th century, two of them
in the Penn Museum), the glazed horses of the Qianling tombs (706), the saddles in
the Shosoin at Nara (8th century). A wooden tree with an upright front arch and a
lower one behind that leans back, a seat cloth, a sweat felt, a flap that hangs to
the belly against mud; breast and rump straps hung with leaves of bronze and red
tassels; a plain bit with rings and a headstall; stirrups with a flat tread.

Colour of a point is its own; alpha says what it is: 0.0 leather, 0.33 cloth that
takes the owner's colour, 0.66 wood or lacquer, 1.0 metal."""
import numpy as np
from cast import normals
from rig import NAMES

COL = {n: k for k, n in enumerate(NAMES)}
LEATHER, CLOTH, WOOD, METAL = 0.0, 0.33, 0.66, 1.0


class Kit:
	def __init__(self, skin, at, size):
		self.skin, self.at, self.s = skin, at, size
		self.v, self.f, self.w, self.c, self.uv = [], [], [], [], []
		self.count = 0

	def put(self, v, f, w, colour, what, uv=None):
		v = np.asarray(v, float)
		self.v.append(v); self.f.append(np.asarray(f) + self.count); self.w.append(w if len(w) == len(v) else np.tile(w, (len(v), 1)))
		c = np.asarray(colour, float)
		self.c.append(np.c_[np.broadcast_to(c, (len(v), 3)), np.broadcast_to(what, len(v))])
		self.uv.append(np.zeros((len(v), 2)) if uv is None else uv)
		self.count += len(v)

	def only(self, name):
		w = np.zeros((1, len(NAMES)))
		w[0, COL[name]] = 1
		return w

	def grid(self, p, w, colour, what, uv=None):
		"""p (a,b,3): a sheet."""
		a, b = p.shape[:2]
		i = np.arange(a * b).reshape(a, b)
		q = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
		c = colour.reshape(-1, 3) if np.ndim(colour) == 3 else colour
		m = what.reshape(-1) if np.ndim(what) == 2 else what
		self.put(p.reshape(-1, 3), np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), w.reshape(-1, len(NAMES)) if len(w) > 1 else w, c, m, uv)

	def strap(self, p, n, width, thick, w, colour, what, shut=False, bed=0.006):
		"""A flat band along the points p, lying on normals n."""
		p, n = np.asarray(p, float), np.asarray(n, float)
		# Bedded a little in the coat, or light shows under it where the body is drawn coarser.
		p, thick = p - n * bed, thick + bed
		t = np.gradient(p, axis=0)
		if shut: t = np.roll(p, -1, 0) - np.roll(p, 1, 0)
		side = np.cross(t, n)
		side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
		width = np.broadcast_to(width, len(p))[:, None] / 2
		ring = [p - side * width, p - side * width * 0.86 + n * thick, p + side * width * 0.86 + n * thick, p + side * width]
		g = np.stack(ring, 1)
		if shut: g = np.concatenate([g, g[:1]]); w = np.concatenate([w, w[:1]]) if len(w) > 1 else w
		self.grid(g, np.repeat(w, 4, 0) if len(w) > 1 else w, colour, what)

	def rope(self, p, radius, w, colour, what, sides=6, shut=False):
		p = np.asarray(p, float)
		t = np.gradient(p, axis=0)
		if shut: t = np.roll(p, -1, 0) - np.roll(p, 1, 0)
		t /= np.linalg.norm(t, axis=1, keepdims=True)
		up = np.where(np.abs(t @ [0.1, 0.2, 1])[:, None] > 0.9, [[1., 0, 0]], [[0.1, 0.2, 1]])
		a = np.cross(t, up); a /= np.linalg.norm(a, axis=1, keepdims=True)
		b = np.cross(t, a)
		q = np.linspace(0, 2 * np.pi, sides + 1)
		r = np.broadcast_to(radius, len(p))[:, None, None]
		g = p[:, None] + r * (np.cos(q)[None, :, None] * a[:, None] + np.sin(q)[None, :, None] * b[:, None])
		if shut: g = np.concatenate([g, g[:1]]); w = np.concatenate([w, w[:1]]) if len(w) > 1 else w
		self.grid(g, np.repeat(w, sides + 1, 0) if len(w) > 1 else w, colour, what)

	def round(self, centre, normal, ref, a0, a1, k, off, far=0.55):
		"""Points where a plane through `centre` cuts the body, from angle a0 to a1 (degrees, from `ref`)."""
		normal = np.array(normal, float) / np.linalg.norm(normal)
		u = np.array(ref, float) - normal * (np.array(ref, float) @ normal)
		u /= np.linalg.norm(u)
		v = np.cross(normal, u)
		q = np.radians(np.linspace(a0, a1, k))
		way = np.cos(q)[:, None] * u + np.sin(q)[:, None] * v
		d, n, w = self.skin.last(centre, way, far * self.s)
		bad = ~np.isfinite(d)
		if bad.any(): d[bad] = np.interp(np.flatnonzero(bad), np.flatnonzero(~bad), d[~bad]) if (~bad).any() else 0.1
		# A taut strap spans the hollows.
		flat = np.maximum(d, np.convolve(np.pad(d, 3, mode="edge"), np.ones(7) / 7, "valid"))
		n = way * 0.5 + n
		return np.array(centre) + way * (flat + off)[:, None], n / np.linalg.norm(n, axis=1, keepdims=True), w

	def drape(self, z0, z1, nz, down, ns, off, drop=0.0):
		"""A cloth over the back, both sides: (nz, 2 ns - 1, 3). `down`: length of each half."""
		out = []
		for z in np.linspace(z0, z1, nz):
			mid = np.array([0, self.at["Body"][1] - 0.02 * self.s, z])
			q = np.radians(np.linspace(0, 100, 60))
			way = np.stack([np.sin(q), np.cos(q), 0 * q], 1)
			d, _, _ = self.skin.last(mid, way)
			p = mid + way * (d + off)[:, None]
			# Past the widest place it hangs straight down.
			x = np.maximum.accumulate(p[:, 0])
			p[:, 0] = np.maximum(p[:, 0], x - 0.012 * self.s)
			p = np.r_[p, p[-1:] + np.array([[0, -0.6, 0]])]
			s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
			t = np.linspace(0, down(np.interp(z, sorted((z0, z1)), (0, 1))) if callable(down) else down, ns)
			half = np.stack([np.interp(t, s, p[:, i]) for i in range(3)], 1)
			out.append(np.concatenate([half[:0:-1] * [-1, 1, 1], half]))
		return np.array(out)

	def surface(self):
		v, f = np.concatenate(self.v), np.concatenate(self.f)
		n = normals(v, f)
		uv = np.concatenate(self.uv)
		return dict(v=v, f=f, n=n, uv=uv, uv2=uv, rgba=np.concatenate(self.c), w=np.concatenate(self.w))


LOOKS = {
	"plain": dict(strap=(.10, .055, .03), seat=(.16, .085, .045), wood=(.13, .075, .04), cloth=(.34, .30, .24), edge=(.12, .08, .05), metal=(.24, .22, .20), flap=False, leaves=0, tassel=None),
	"courier": dict(strap=(.055, .035, .025), seat=(.10, .04, .025), wood=(.045, .03, .025), cloth=(.22, .055, .035), edge=(.35, .25, .10), metal=(.42, .33, .17), flap=True, leaves=0, tassel=None),
	"war": dict(strap=(.20, .035, .02), seat=(.07, .035, .025), wood=(.16, .03, .015), cloth=(.10, .14, .13), edge=(.42, .30, .11), metal=(.55, .42, .20), flap=True, leaves=1, tassel=(.34, .035, .02)),
	"pack": dict(strap=(.12, .075, .045), seat=(.19, .14, .09), wood=(.20, .13, .07), cloth=(.26, .21, .15), edge=(.12, .08, .05), metal=(.22, .20, .18), flap=False, leaves=0, tassel=None),
}


def bridle(k, look, marks, mouth):
	"""Headstall, bit, reins. mouth: the corner of the lips, (x, y, z)."""
	at, s, w = k.at, k.s, k.only("Head")
	head = at["Head"]
	axis = np.array([0, mouth[1] - head[1], mouth[2] - head[2]])
	long = np.linalg.norm(axis)
	axis /= long
	inside = lambda t: head + axis * long * t + np.array([0, 0.008 * s, 0])
	up = np.cross([1., 0, 0], axis)
	if up[1] < 0: up = -up
	strap = dict(width=0.0145 * s, thick=0.004, colour=look["strap"], what=LEATHER)
	# Over the nose and round the jaw, a hand above the lips.
	p, n, _ = k.round(inside(0.74), axis, up, 0, 352, 30, 0.003, 0.24)
	k.strap(p, n, w=w, shut=True, **strap)
	# Cheek pieces: from behind the ears down to the bit.
	ring = np.array(mouth) + np.array([0.012 * s, -0.002 * s, -0.012 * s])
	poll = np.array([0, at["EarL"][1] + 0.02 * s, at["EarL"][2] - 0.035 * s])
	low = np.array([0, ring[1], ring[2]])
	mid = (poll + low) / 2
	fore = np.cross([1., 0, 0], low - poll)
	p, n, _ = k.round(mid, fore, poll - mid, -172, 172, 45, 0.003, 0.24)
	keep = p[:, 1] > ring[1] + 0.004 * s
	k.strap(p[keep], n[keep], w=w, **strap)
	# Browband, and the strap under the throat.
	brow = np.array([0, at["LidL"][1], at["EarL"][2] + 0.0]) if "LidL" in at else inside(.2)
	p, n, _ = k.round(brow + [0, 0.0 * s, 0], np.array([0, 0.62, -0.78]), [0, 1, 1], -78, 78, 17, 0.003, 0.24)
	k.strap(p, n, w=w, **strap)
	p, n, _ = k.round(inside(0.10) - up * 0.03 * s, np.array([0, .25, 1.]), [0, -1, 0], -100, 100, 25, 0.006, 0.24)
	k.strap(p, n, w=w, **dict(strap, width=0.010 * s))
	q = np.linspace(0, 2 * np.pi, 17)[:-1]
	for sd in (1, -1):
		c = ring * [sd, 1, 1]
		k.rope(c + np.stack([0 * q, np.cos(q) * 0.021 * s, np.sin(q) * 0.021 * s], 1), 0.0035 * s, w, look["metal"], METAL, 5, True)
	bar = np.linspace(-1, 1, 5)[:, None] * [ring[0], 0, 0] + [0, ring[1], ring[2]]
	k.rope(bar, 0.005 * s, w, look["metal"], METAL, 5)
	if look["leaves"]:
		# A plate of bronze on the brow, as on the horses of the princes.
		d, nn, _ = k.skin.last(inside(0.32), up, 0.24 * s)
		c = inside(0.32) + up * (d[0] + 0.004)
		disc(k, c, up, axis, 0.026 * s, 0.040 * s, w, look["metal"])
	# Reins: from the ring along the neck to where the rider's hands are.
	hand = np.array([0.055 * s, at["FLScap"][1] + 0.16 * s, at["FLScap"][2] + 0.10 * s])
	for sd in (1, -1):
		a, b = ring * [sd, 1, 1] + [0, -0.02 * s, -0.01 * s], hand * [sd, 1, 1]
		t = np.linspace(0, 1, 14)[:, None]
		p = a + (b - a) * t - np.array([0, 0.10 * s, 0]) * (4 * t * (1 - t)) * (1 - t)
		half = np.array([0, 0, 0.])
		for i in range(1, 13):
			d, n, _ = k.skin.last([0, p[i, 1], p[i, 2]], [sd, 0, 0], 0.5)
			if np.isfinite(d[0]): p[i, 0] = sd * max(abs(p[i, 0]), d[0] + 0.012 * s)
		ways = np.zeros((14, len(NAMES)))
		knots = [("Head", 0.0), ("Neck3", .22), ("Neck2", .52), ("Neck1", .80), ("Chest", 1.0)]
		for j, (nm, c) in enumerate(knots):
			lo = knots[j - 1][1] if j else -1
			hi = knots[j + 1][1] if j + 1 < len(knots) else 2
			tt = t[:, 0]
			ways[:, COL[nm]] = np.clip(np.minimum((tt - lo) / (c - lo) if j else 1, (hi - tt) / (hi - c) if j + 1 < len(knots) else 1), 0, 1)
		k.strap(p, np.tile([sd * 1., .15, 0], (14, 1)), 0.016 * s, 0.003, ways / ways.sum(1, keepdims=True), look["strap"], LEATHER)
	t = np.linspace(-1, 1, 5)[:, None]
	k.strap(hand * [0, 1, 1] + t * [hand[0], 0, 0] - (1 - t * t) * [0, .015 * s, 0], np.tile([0, .3, -1.], (5, 1)), 0.016 * s, 0.003, k.only("Chest"), look["strap"], LEATHER)
	return ring, hand


def disc(k, c, n, up, rx, ry, w, colour, what=METAL):
	n = n / np.linalg.norm(n)
	side = np.cross(up, n)
	q = np.linspace(0, 2 * np.pi, 11)[:-1]
	rim = c + np.cos(q)[:, None] * side * rx + np.sin(q)[:, None] * up * ry
	p = np.concatenate([[c + n * rx * 0.35], rim])
	k.put(p, [(0, 1 + i, 1 + (i + 1) % 10) for i in range(10)], w, colour, what)


def tassel(k, c, n, size, w, colour):
	q = np.linspace(0, 2 * np.pi, 9)
	rings = [(0.0, .004), (.010, .013), (.020, .009), (.060, .017), (.085, .015), (.09, .002)]
	g = np.array([[c + n * 0.012 * size + np.array([np.cos(a) * r, -y, np.sin(a) * r]) * size for a in q] for y, r in rings])
	k.grid(g, w, colour, CLOTH * 0)


def saddle(k, look, girth_z):
	"""Returns the lowest place of the seat and the treads of the stirrups."""
	at, s = k.at, k.s
	top = at["FLScap"][2]
	z0, z1 = top - 0.050 * s, top - 0.315 * s
	body = k.only("Body")
	edge = lambda p, m: 1
	# Sweat felt or blanket, longer behind than the saddle.
	if look["flap"]:
		down = lambda u: (0.47 + 0.03 * np.sin(np.pi * u)) * s
		a, b = 17, 25
		p = k.drape(z0 + 0.035 * s, z1 - 0.075 * s, a, down, b // 2 + 1, 0.008 * s)
		u, t = np.meshgrid(np.linspace(0, 1, a), np.abs(np.linspace(-1, 1, p.shape[1])), indexing="ij")
		trim = (u < .075) | (u > .925) | (t > .92)
		c = np.where(trim[..., None], look["edge"], look["cloth"])
		k.grid(p, k.skin.near(p.reshape(-1, 3)) * 0.35 + body * 0.65, c, np.where(trim, LEATHER, CLOTH))
	p = k.drape(z0 + 0.020 * s, z1 - 0.050 * s, 13, 0.27 * s if look["flap"] else 0.33 * s, 9, 0.016 * s)
	u = np.linspace(0, 1, 13)
	c = np.tile(look["cloth"], (13, p.shape[1], 1)) * (0.75 if not look["flap"] else 0.55)
	k.grid(p, k.skin.near(p.reshape(-1, 3)) * 0.25 + body * 0.75, c, CLOTH)
	# The tree: a front arch that stands, a seat, a lower arch that leans back.
	q = np.radians(np.linspace(-61, 61, 25))
	c, sn = np.cos(q), np.sin(q)
	mid = lambda z: np.array([0, at["Body"][1] - 0.02 * s, z])

	def ring(z, off, lean=0.0):
		d, _, _ = k.skin.last(mid(z), np.stack([sn, c, 0 * q], 1))
		r = d + off
		return mid(z) + np.stack([sn * r, c * r, lean * (off / (0.1 * s))], 1)
	arch = np.clip(np.cos(q * 1.75), 0, 1) ** 0.9
	wide = np.clip(1 - np.abs(q) / np.radians(61), 0, 1)
	base = 0.030 * s
	zz = lambda u: z0 + (z1 - z0) * u
	rows = [
		(ring(zz(0.00), 0 * q + 0.012 * s), "wood"),
		(ring(zz(0.00), base + 0.078 * s * arch, 0.010 * s), "wood"),
		(ring(zz(0.03), base + 0.088 * s * arch, 0.010 * s), "wood"),
		(ring(zz(0.075), base + 0.080 * s * arch, 0.006 * s), "wood"),
		(ring(zz(0.105), base + 0.030 * s * arch), "wood"),
		(ring(zz(0.16), base + 0.018 * s * arch), "seat"),
		(ring(zz(0.30), base + 0.006 * s * arch), "seat"),
		(ring(zz(0.50), base + 0.002 * s * arch), "seat"),
		(ring(zz(0.68), base + 0.010 * s * arch), "seat"),
		(ring(zz(0.82), base + 0.026 * s * arch), "seat"),
		(ring(zz(0.90), base + 0.040 * s * arch, -0.008 * s), "wood"),
		(ring(zz(0.97), base + 0.058 * s * arch, -0.018 * s), "wood"),
		(ring(zz(1.02), base + 0.062 * s * arch, -0.022 * s), "wood"),
		(ring(zz(1.03), base + 0.050 * s * arch, -0.020 * s), "wood"),
		(ring(zz(1.00), 0 * q + 0.012 * s), "wood")]
	g = np.array([r for r, _ in rows])
	# The side boards run in under the seat's edge.
	col = np.array([[look[n]] * len(q) for _, n in rows], float)
	what = np.array([[WOOD if n == "wood" else LEATHER] * len(q) for _, n in rows])
	lip = [r + (r - mid(r[:, 2].mean())) * 0 for r, _ in rows]
	k.grid(g, body, col, what)
	for e, d in ((0, 1), (-1, -1)):
		inner = g[:, e] + np.stack([np.full(len(g), -np.sign(sn[e]) * 0.004), np.full(len(g), -0.018 * s), 0 * g[:, e, 2]], 1)
		k.grid(np.stack([g[:, e], inner], 1), body, look["wood"], WOOD)
	seat = g[7, len(q) // 2]
	# Girth, under the breastbone.
	p, n, w = k.round([0, at["Body"][1] - 0.05 * s, girth_z], [0, 0, 1], [0, -1, 0], *((-60, 60) if look["flap"] else (-112, 112)), 41, 0.004)
	k.strap(p, n, 0.045 * s, 0.005, w * 0.5 + body * 0.5, look["strap"], LEATHER)
	# Stirrups hang from under the front of the seat.
	treads = {}
	for sd in (1, -1):
		z = zz(0.27)
		high = ring(z, 0 * q + base * 0.7)[-1 if sd > 0 else 0]
		x, _, _ = k.skin.last([0, at["Body"][1] - 0.06 * s, z], [sd, 0, 0])
		out = sd * max(abs(high[0]), x[0] + 0.030 * s)
		length = 0.33 * s
		pts = [high, [out, high[1] - 0.07 * s, z], [out, high[1] - length * 0.6, z], [out, high[1] - length, z]]
		pts = np.array([np.array(a, float) for a in pts])
		k.strap(pts, np.tile([sd * 1., 0, 0], (4, 1)), 0.028 * s, 0.004, body, look["strap"], LEATHER)
		low = pts[-1]
		a = np.radians(np.linspace(-38, 218, 15))
		hoop = low + np.stack([np.cos(a) * 0.062, np.sin(a) * 0.066 - 0.070, 0 * a], 1)
		k.rope(hoop, 0.0055, body, look["metal"], METAL, 5)
		foot = low + [0, -0.080, 0]
		b = np.array([[[x_, y_, z_] for x_, y_, z_ in ((-.056, .004, dz), (0, .000, dz), (.056, .004, dz))] for dz in (-.032, .032)]) + foot
		k.grid(b, body, look["metal"], METAL)
		k.grid(b - [0, .007, 0], body, look["metal"], METAL)
		treads["L" if sd > 0 else "R"] = foot
	return seat, treads, (z0, z1)


def straps(k, look, span, marks):
	"""Across the breast and round the rump."""
	at, s = k.at, k.s
	z0, z1 = span
	body = k.only("Body")
	band = dict(width=0.024 * s, thick=0.006, bed=0.016, colour=look["strap"], what=LEATHER)
	a = np.array([0, at["Body"][1] + 0.075 * s, z0])
	b = np.array([0, at["FLHum"][1] + 0.02 * s, at["FLHum"][2] + 0.10 * s])
	c = a * 0.42 + b * 0.58
	p, n, w = k.round(c, np.cross([1., 0, 0], b - a), b - a, -146, 146, 61, 0.006)
	keep = p[:, 2] < z0 + 9
	k.strap(p[keep], n[keep], w=w[keep], **band)
	hung(k, look, p, n, w, range(12, 50, 6))
	a = np.array([0, at["Body"][1] + 0.10 * s, z1])
	b = np.array([0, at["FLScap"][1] * 0 + at["HLThigh"][1] - 0.035 * s, at["Tail1"][2] - 0.02 * s])
	c = a * 0.45 + b * 0.55
	p, n, w = k.round(c, np.cross([1., 0, 0], b - a), b - a, -140, 140, 71, 0.006)
	k.strap(p, n, w=w, **band)
	hung(k, look, p, n, w, range(10, 61, 7))
	# Over the croup, from the saddle to the tail and across.
	z = np.linspace(z1 + 0.01 * s, at["Tail1"][2] + 0.02 * s, 16)
	d, n, w = k.skin.hit(np.stack([0 * z, 0 * z + 3, z], 1), [0, -1, 0])
	k.strap(np.stack([0 * z, 3 - d + 0.005, z], 1), n, w=w, **band)
	if look["leaves"]:
		zc = at["Pelvis"][2] * 0.35 + at["Tail1"][2] * 0.65
		p, n, w = k.round([0, at["HLThigh"][1] - 0.02 * s, zc], [0, 0.15, 1], [0, 1, 0], -78, 78, 31, 0.006)
		k.strap(p, n, w=w, **band)
		hung(k, look, p, n, w, (3, 9, 21, 27))


def hung(k, look, p, n, w, where):
	if not look["leaves"]: return
	for i in where:
		c = p[i] + n[i] * 0.008 * k.s - [0, 0.030 * k.s, 0]
		disc(k, c, n[i], np.array([0, 1., 0]), 0.017 * k.s, 0.026 * k.s, w[i:i + 1], look["metal"])
		if look["tassel"]: tassel(k, c - [0, 0.022 * k.s, 0], n[i], k.s * 0.9, w[i:i + 1], look["tassel"])


def yoke(k, look):
	"""A bent beam before the hump, with a strap under the throat, and a rope to the nose."""
	at, s = k.at, k.s
	z = at["Neck1"][2] - 0.02 * s
	t = np.linspace(-1, 1, 17)
	d, _, w = k.skin.hit([[0, 3., z]], [0, -1, 0])
	top = 3 - d[0]
	p = np.stack([t * 0.27 * s, top + 0.026 * s - 0.17 * s * np.abs(t) ** 1.8, z + 0 * t], 1)
	hold = k.only("Neck1") * 0.5 + k.only("Chest") * 0.5
	k.rope(p, 0.030 * s * (1 - 0.35 * np.abs(t)), hold, look["wood"], WOOD, 8)
	q, n, w2 = k.round([0, at["Neck1"][1] - 0.04 * s, z - 0.01 * s], [0, 0, 1], [0, -1, 0], -118, 118, 37, 0.006)
	k.rope(q, 0.009 * s, w2, look["strap"], LEATHER, 5)
	for sd in (1, -1):
		a = np.linspace(0, 1, 8)[:, None]
		e = np.array([sd * 0.24 * s, p[0, 1] + 0.02 * s, z])
		b = np.array([sd * 0.34 * s, at["Body"][1] - 0.16 * s, at["Tail1"][2] - 0.10 * s])
		k.rope(e + (b - e) * a, 0.011 * s, hold * (1 - a) + k.only("Body") * a, look["strap"], LEATHER, 5)
