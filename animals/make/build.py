"""Makes art/animals/<kind>.glb and .json out of the two source meshes.
  python3 animals/make/fetch.py && python3 animals/make/build.py [kind ...]
Needs numpy, scipy, embreex, fast-simplification, pillow."""
import json
import sys
from pathlib import Path

import numpy as np
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree

import fetch
import glb
import hair
import kinds
import rig
import strands
import tack
from cast import Skin, normals

OUT = Path(__file__).parents[2] / "art" / "animals"
PART = {"hide": 0.0, "hoof": 0.2, "gum": 0.4, "teeth": 0.6, "eye": 0.8, "horn": 1.0}
COL = {n: k for k, n in enumerate(rig.NAMES)}


def weld(v, f):
	q, i = np.unique(np.round(v, 5), axis=0, return_inverse=True)
	f = i.reshape(-1)[f]
	return q, f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]


def pieces(v, f):
	from scipy.sparse import coo_matrix
	from scipy.sparse.csgraph import connected_components
	e = np.r_[f[:, :2], f[:, 1:]]
	n, l = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(v),) * 2), False)
	for k in range(n):
		on = l == k
		yield v[on], (np.cumsum(on) - 1)[f[on[f].all(1)]]


def fewer(v, f, share):
	import fast_simplification
	v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), 1 - share)
	return v.astype(float), f.astype(int)


def rigid(v, name):
	w = np.zeros((len(v), len(COL)))
	w[:, COL[name]] = 1
	return w


def source(of):
	"""[(what, points, triangles, weights)], the hide first. +Z ahead."""
	parts = glb.Glb(fetch.get(of)).parts()
	out = []
	if of == "horse":
		v, f = weld(*[(p[1], p[2]) for p in parts if p[0] == 1][0])
		y, z = v[:, 1], v[:, 2]
		bump = lambda c, s, t: np.exp(-((t - c) / s) ** 2)
		# The sculptor left a ledge where thigh and forearm come out of the trunk, and a sheath.
		much = .0012 * bump(1.09, .07, y) * (z < -.80) + .0009 * bump(1.10, .055, y) * (z > .1) + .02 * ((abs(v[:, 0]) < .09) & (z < -.66) & (z > -.86) & (y < 1.26))
		# And cords of muscle over the shoulder that a coat of hair covers.
		much += .00035 * bump(1.45, .30, y) * bump(.30, .30, z) + .0002 * (np.abs(z + .5) < .8) * (y > 1.0)
		v = rig.smoothed(v, f, much + 2e-5)
		out.append(("hide", v, f, rig.weights(v, f, rig.HORSE)))
		for number, what in ((4, "hoof"), (3, "gum"), (6, "teeth"), (2, "eye")):
			for p in parts:
				if p[0] != number: continue
				for a, b in pieces(*weld(p[1], p[2])):
					c = a.mean(0)
					if what == "teeth" and c[2] < 1.27: continue
					a, b = fewer(a, b, {"hoof": .45, "eye": .5}.get(what, .16))
					if what == "hoof": name = ("F" if c[2] > 0 else "H") + ("L" if c[0] > 0 else "R") + "Hoof"
					elif what == "eye": name = "Head"
					else: name = "Jaw" if rig.below(a, rig.HORSE).mean() > 0.5 else "Head"
					w = rigid(a, name)
					if what == "gum" and np.ptp(a[:, 1]) > 0.12:
						low = rig.below(a, rig.HORSE)
						w = np.where(low[:, None], rigid(a, "Jaw"), rigid(a, "Head"))
					out.append((what, a, b, w))
		return out, rig.HORSE
	for p in parts:
		v = (p[1] - [1106, 0, 0]) * [-.001, .001, -.001]
		if p[0] == 1 and len(v) < 5000:
			# Lids, tail and its tuft; the udder stays behind.
			for a, b in pieces(*weld(v, p[2])):
				c = a.mean(0)
				if len(a) in (93,): out.append(("hide", a, b, rigid(a, "Head")))
				if c[2] < -.8:
					line = np.array([rig.OX[f"Tail{i}"][1] for i in range(1, 6)])
					t = np.interp(-a[:, 1], -line, np.arange(5))
					w = np.zeros((len(a), len(COL)))
					for i in range(5): w[:, COL[f"Tail{i + 1}"]] = np.clip(1 - np.abs(t - i), 0, 1)
					out.append(("hide", a, b, w))
		elif p[0] == 1:
			v, f = weld(v, p[2])
			much = .004 * ((v[:, 2] < -.05) & (v[:, 2] > -.66) & (v[:, 1] < .66)) + 1e-5
			v = rig.smoothed(v, f, much)
			out.insert(0, ("hide", v, f, rig.weights(v, f, rig.OX, .8)))
		if p[0] == 0: out.append(("eye", *weld(v, p[2]), None))
	out = [(a, b, c, rigid(b, "Head") if d is None else d) for a, b, c, d in out]
	# Horns, short and turned up, as on the yellow cattle of the south.
	for s in (1, -1):
		t = np.linspace(0, 1, 12)
		mid = np.stack([s * (0.085 + 0.13 * np.sin(t * 1.7)), 1.365 + 0.02 * t + 0.13 * t ** 2.2, 1.015 + 0.05 * np.sin(t * 2.2)], 1)
		q = np.linspace(0, 2 * np.pi, 11)[:-1]
		go = np.gradient(mid, axis=0)
		go /= np.linalg.norm(go, axis=1, keepdims=True)
		a = np.cross(go, [0, 0, 1.]); a /= np.linalg.norm(a, axis=1, keepdims=True)
		b = np.cross(go, a)
		r = 0.030 * (1 - t ** 1.5) + 0.002
		v = (mid[:, None] + r[:, None, None] * (np.cos(q)[None, :, None] * a[:, None] + np.sin(q)[None, :, None] * b[:, None])).reshape(-1, 3)
		f = [(i * 10 + j, i * 10 + (j + 1) % 10, i * 10 + 10 + j) for i in range(11) for j in range(10)] + [(i * 10 + (j + 1) % 10, i * 10 + 10 + (j + 1) % 10, i * 10 + 10 + j) for i in range(11) for j in range(10)]
		out.append(("horn", v, np.array(f), rigid(v, "Head")))
	return out, rig.OX


def outward(v, f):
	"""Turns the triangles so that the mesh holds a volume above 0."""
	return f if (v[f[:, 0]] * np.cross(v[f[:, 1]], v[f[:, 2]])).sum() > 0 else f[:, ::-1]


def fitted(parts, marks, shape, withers):
	"""Stretched to the shape, both pairs of feet on the ground, the height asked for."""
	at, end = rig.joints(marks)
	shape = dict(shape)
	for _ in range(6):
		done = [(a, *rig.stretched(v, w, at, end, shape), f, w) for a, v, f, w in parts]
		low = {e: min(v[(w[:, COL[e + "LHoof"]] > 0.5), 1].min() for _, v, _, _, _, w in done if (w[:, COL[e + "LHoof"]] > 0.5).any()) for e in "FH"}
		gap = low["F"] - low["H"]
		if abs(gap) < 2e-4: break
		for bone, share in (("FFore", .5), ("FCann", .5)):
			s = shape.get(bone, (1, 1, 1, 0))
			shape[bone] = (s[0] + gap * share / np.linalg.norm(end["FL" + bone[1:]] - at["FL" + bone[1:]]), *s[1:])
	new, tip = done[0][2], done[0][3]
	hide = done[0][1]
	z = new["FLScap"][2]
	top = hide[(np.abs(hide[:, 2] - z) < .05) & (np.abs(hide[:, 0]) < .06), 1].max()
	k = withers / (top - low["F"])
	move = lambda p: (p - [0, low["F"], 0]) * k
	return [(a, move(v), f, w) for a, v, _, _, f, w in done], {n: move(p) for n, p in new.items()}, {n: move(p) for n, p in tip.items()}


def hang_tail(parts, at, tip, W, style):
	"""Lets the tail hang: bones along its whole length, hair and all, and the dock bent onto it."""
	what, v, f, w = parts[0]
	names = [f"Tail{i}" for i in range(1, 6)]
	on = w[:, [COL[n] for n in names]].sum(1)
	rump = v[(on < .05) & (v[:, 1] > .55 * W) & (v[:, 1] < .9 * W), 2].min()
	b = at["Tail1"]
	low = {1.0: .17, 0.9: .56, 0.6: .30}[style] * W
	pts = np.array([b, b + [0, -.012 * W, -.032 * W], [0, b[1] - .070 * W, min(b[2] - .055 * W, rump - .004 * W)], [0, b[1] - .17 * W, rump - .034 * W], [0, (b[1] - .17 * W) * .5 + low * .5, rump - .040 * W], [0, low, rump - .030 * W]])
	s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
	path = CubicSpline(s / s[-1], pts)
	dock = {1.0: .30, 0.9: .55, 0.6: .36}[style]
	old = np.array([at[n] for n in names] + [tip["Tail5"]])
	so = np.r_[0, np.cumsum(np.linalg.norm(np.diff(old, axis=0), axis=1))]
	fine = np.linspace(0, 1, 200)
	line = np.stack([np.interp(fine * so[-1], so, old[:, i]) for i in range(3)], 1)
	pick = np.flatnonzero(on > 1e-3)
	i = np.linalg.norm(v[pick, None] - line[None], axis=2).argmin(1)
	go = np.gradient(line, axis=0)
	go /= np.linalg.norm(go, axis=1, keepdims=True)
	t = fine[i] * dock
	to = path(t, 1)
	to /= np.linalg.norm(to, axis=1, keepdims=True)
	off = v[pick] - line[i]
	up = np.cross(go[i], [1., 0, 0]); up2 = np.cross(to, [1., 0, 0])
	moved = path(t) + off[:, :1] * [1., 0, 0] + (off * up).sum(1, keepdims=True) * up2 + (off * go[i]).sum(1, keepdims=True) * to * .3
	k = np.clip(on[pick] * 1.15, 0, 1)[:, None]
	v = v.copy()
	v[pick] = v[pick] * (1 - k) + moved * k
	knots = np.array([0, .15, .33, .55, .77])
	mids = (knots + np.r_[knots[1:], 1]) / 2

	def weigh(t):
		out = np.zeros((len(t), len(COL)))
		for j, n in enumerate(names):
			lo, hi = mids[j - 1] if j else -9, mids[j + 1] if j < 4 else 9
			up_ = np.clip((t - lo) / (mids[j] - lo), 0, 1) if j else np.ones(len(t))
			dn = np.clip((hi - t) / (hi - mids[j]), 0, 1) if j < 4 else np.ones(len(t))
			out[:, COL[n]] = np.where(t < mids[j], up_, dn)
		return out / out.sum(1, keepdims=True)
	w = w.copy()
	rest = w[pick].copy()
	rest[:, [COL[n] for n in names]] = 0
	w[pick] = rest + weigh(t) * on[pick][:, None]
	for j, n in enumerate(names): at[n] = path(knots[j])
	tip["Tail5"] = path(1.0)
	parts[0] = (what, v, f, w)
	return path, weigh


def painted(what, v, n, w, at, W, of):
	"""rgba of the hide: how dark the points are here, part, open sky, bare skin."""
	k = len(v)
	x, y, z = np.abs(v[:, 0]) / W, v[:, 1] / W, v[:, 2]
	step = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1))
	legs = w[:, [c for n_, c in COL.items() if n_[0] in "FH" and n_[1] in "LR" and n_[2:] in ("Fore", "Cann", "Shin", "Shank", "Past", "Hoof")]].sum(1)
	dark = legs * step(.52, .30, y)
	if of == "ox": dark = dark * .35
	muzzle = (at["mouth"] - at["Head"])
	long = np.linalg.norm(muzzle)
	t = (v - at["Head"]) @ muzzle / long ** 2
	on = w[:, COL["Head"]] + w[:, COL["Jaw"]]
	dark = np.maximum(dark, on * step(.72, 1.12, t) * .85)
	ear = w[:, COL["EarL"]] + w[:, COL["EarR"]]
	dark = np.maximum(dark, ear * .55 * step(at["EarL"][1], at["EarL"][1] + .07 * W, v[:, 1]))
	# Under the mane the hair is dark at the roots.
	neck = w[:, [COL["Neck1"], COL["Neck2"], COL["Neck3"]]].sum(1) + w[:, COL["Chest"]] * .5 * (z > at["FLScap"][2])
	if of == "horse": dark = np.maximum(dark, neck * step(.022, .008, x) * step(.75, .95, n[:, 1] + .25))
	dark = np.maximum(dark, w[:, [COL[f"Tail{i}"] for i in range(1, 6)]].sum(1))
	eye = at["LidL"]
	round_eye = np.linalg.norm(np.stack([np.abs(v[:, 0]) - eye[0], v[:, 1] - eye[1], v[:, 2] - eye[2]], 1), axis=1) / W
	bare = np.maximum(on * step(.95, 1.15, t), step(.030, .016, round_eye))
	inner = ear * np.clip(n[:, 2] * 1.6 - .2, 0, 1) * .6
	bare = np.maximum(bare, inner)
	part = np.full(k, PART[what])
	if of == "ox":
		if what == "hide": part[y < .045] = PART["hoof"]
		dark = np.maximum(dark, w[:, COL["Tail5"]])
	return np.stack([dark, part, np.ones(k), bare], 1)


def face_of(v, n, w, at, W):
	"""|x| over a tenth of the withers height on the front of the face, 1 elsewhere: for stars and blazes."""
	muzzle = at["mouth"] - at["Head"]
	up = np.cross([1., 0, 0], muzzle)
	up /= np.linalg.norm(up) * np.sign(up[1])
	front = np.clip((n @ up) * 1.4 - .1, 0, 1) * w[:, COL["Head"]]
	return 1 - front * (1 - np.clip(np.abs(v[:, 0]) / (.1 * W), 0, 1))


def turned(v): return v * [-1, 1, -1]


def pack(v, f, n, uv, uv2, rgba, w):
	w = rig.four(w)
	top = np.argsort(-w, 1)[:, :4]
	k = np.take_along_axis(w, top, 1)
	# glTF turns a front the other way round from none: a half turn keeps it.
	return dict(v=turned(v), n=turned(n), f=f, uv=uv, uv2=uv2, rgba=rgba, joints=np.where(k > 0, top, 0), weights=k / k.sum(1, keepdims=True))


def build(kind):
	spec = kinds.KINDS[kind]
	W = spec["withers"]
	parts, marks = source(spec["of"])
	parts, at, tip = fitted(parts, marks, spec["shape"], W)
	g = np.random.default_rng(7)
	path = None
	if spec["tail"]: path, weigh = hang_tail(parts, at, tip, W, spec["tail"])
	what, v, f, w = parts[0]
	f = outward(v, f)
	skin = Skin(v, f, w)
	# The corner of the lips on this body: the point of the source mesh, taken along.
	src = source_mouth(spec["of"], marks)
	i = cKDTree(parts0(spec["of"])[0]).query(src)[1]
	at["mouth"] = v[i] * [0, 1, 1]
	corner = np.array([abs(v[i][0]), v[i][1], v[i][2]])
	V, F, N, C, U, U2, WW = [], [], [], [], [], [], []
	base = 0
	for what, v, f, w in parts:
		f = outward(v, f) if what != "gum" else f
		n = normals(v, f)
		c = painted(what, v, n, w, at, W, spec["of"])
		if what in ("hide", "hoof"): c[:, 2] = skin.shade(v, n, 64) if what == "hide" else 1
		V.append(v); F.append(f + base); N.append(n); C.append(c); WW.append(w)
		p = turned(v)
		U.append(p[:, :2]); U2.append(np.stack([p[:, 2], face_of(v, n, w, at, W) if what == "hide" else np.ones(len(v))], 1))
		base += len(v)
	if spec["mane"]:
		r = hair.Ribbons()
		hair.mane(r, skin, at, spec["mane"], W, g)
		# The coat is dark under the mane, so that no light gap shows between two locks.
		lies = np.concatenate([a[:-3] for a in r.v])
		far = cKDTree(lies).query(V[0])[0]
		C[0][:, 0] = np.maximum(C[0][:, 0], np.clip((.050 - far) / .025, 0, 1) * (WW[0][:, COL["Head"]] < .5) * .9)
		hair.forelock(r, skin, at, (at["mouth"] - at["Head"]) / np.linalg.norm(at["mouth"] - at["Head"]), W, g, {"bushy": .20, "long": .17, "cropped": .13, "mule": .06}[spec["mane"]])
		hair.tail(r, path, weigh, spec["tail"], W, g)
		s = r.surface()
	surfaces = {"hide": pack(*map(np.concatenate, (V, F, N, U, U2, C, WW)))}
	if spec["mane"]:
		surfaces["hair"] = pack(s["v"], s["f"], s["n"], s["uv"], s["uv2"], s["rgba"], s["w"])
	k = tack.Kit(skin, at, W)
	look = tack.LOOKS.get(spec["tack"], tack.LOOKS["pack"])
	info = {}
	if spec["tack"] != "yoke":
		ring, hand = tack.bridle(k, look, marks, corner)
		seat, treads, span = tack.saddle(k, look, at["FLScap"][2] - .135 * W)
		tack.straps(k, look, span, marks) if spec["tack"] != "plain" else tack.straps(k, look, span, marks)
		info = {"seat": seat, "stirrup": treads["R"] * [-1, 1, 1], "rein": hand, "bit": ring}
	else:
		tack.yoke(k, look)
		d, _, _ = skin.hit([[0, 3., at["Body"][2]]], [0, -1, 0])
		info = {"seat": np.array([0, 3 - d[0], at["Body"][2]]), "stirrup": np.array([.3 * W, .5 * W, at["Body"][2]]), "rein": at["Neck1"] + [.06, .25 * W, 0], "bit": corner}
	if spec["tail"] == 0.9:
		for t in (.42, .62, .95):
			q = np.linspace(0, 2 * np.pi, 13)[:-1]
			c = path(t)
			k.rope(np.stack([np.cos(q) * .030 * W, 0 * q, np.sin(q) * .034 * W], 1) + c, .008 * W, weigh(np.full(12, t)), (.30, .04, .02), tack.LEATHER, 6, True)
	s = k.surface()
	surfaces["tack"] = pack(s["v"], s["f"], s["n"], s["uv"], s["uv2"], s["rgba"], s["w"])
	bones = [(n, rig.NAMES.index(rig.UP[n]) if rig.UP[n] else -1, turned(at[n])) for n in rig.NAMES]
	OUT.mkdir(exist_ok=True)
	glb.write(OUT / (kind + ".glb"), bones, surfaces)
	hide = surfaces["hide"]["v"]
	trunk = hide[(hide[:, 1] > .55 * W) & (np.abs(hide[:, 2] - turned(at["Body"])[2]) < .25 * W)]
	sole = {e: hide[(w_ := surfaces["hide"])["joints"][:, 0] == COL[e + "RHoof"]] for e in "FH"}
	out = {"withers": W, "length": float(np.ptp(hide[:, 2])), "nose": float(hide[:, 2].min()), "rump": float(hide[:, 2].max()), "width": float(np.ptp(trunk[:, 0])),
		"back": float(info["seat"][1]) if spec["tack"] == "yoke" else float(3 - skin.hit([[0, 3., info["seat"][2]]], [0, -1, 0])[0][0]),
		"seat": turned(info["seat"]).tolist(), "stirrup": turned(info["stirrup"] * [-1, 1, 1]).tolist(), "rein": turned(info["rein"] * [-1, 1, 1]).tolist(), "bit": turned(info["bit"] * [-1, 1, 1]).tolist(),
		"mouth": turned(at["mouth"] + (at["mouth"] - at["Head"]) * .18).tolist(), "tail": turned(tip["Tail5"]).tolist() if spec["tail"] else None,
		"toe": {e: float(sole[e][:, 2].min()) for e in "FH"}, "heel": {e: float(sole[e][:, 2].max()) for e in "FH"}, "sideways": {e: float(sole[e][:, 0].mean()) for e in "FH"}}
	(OUT / (kind + ".json")).write_text(json.dumps(out, indent=1, default=float) + "\n")
	print(kind, {n: len(s["f"]) for n, s in surfaces.items()}, "length %.2f width %.2f seat %.2f" % (out["length"], out["width"], out["seat"][1]))


_kept = {}


def parts0(of):
	if of not in _kept: _kept[of] = source(of)[0][0][1:]
	return _kept[of]


def source_mouth(of, marks):
	z, y = marks["mouth"][1]
	v = parts0(of)[0]
	near = (np.abs(v[:, 2] - z) < .02) & (np.abs(v[:, 1] - y) < .02) & (v[:, 0] > 0)
	return [v[near, 0].max(), y, z]


if __name__ == "__main__":
	strands.main()
	for k in sys.argv[1:] or kinds.KINDS: build(k)
