"""Bones and skin weights for the two source meshes, and the stretching of one
body into another. All bones are unturned at rest: turning one about X swings
it in the plane the animal walks in, which keeps the motion code short.

Joints are marked on the mesh from its landmarks (point of shoulder, elbow,
knee, fetlock, hip, stifle, hock, atlas), as an equine anatomy names them.
Source axes here: +Z ahead, +Y up, x to the animal's left. main() in build.py
turns them to the game's."""
import numpy as np
import scipy.sparse as sp
import scipy.sparse.linalg as sl

NAMES = ["Body", "Pelvis", "Chest", "Neck1", "Neck2", "Neck3", "Head", "Jaw", "EarL", "EarR", "LidL", "LidR", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5"]
UP = {"Body": None, "Pelvis": "Body", "Chest": "Body", "Neck1": "Chest", "Neck2": "Neck1", "Neck3": "Neck2", "Head": "Neck3", "Jaw": "Head",
	"EarL": "Head", "EarR": "Head", "LidL": "Head", "LidR": "Head", "Tail1": "Pelvis", "Tail2": "Tail1", "Tail3": "Tail2", "Tail4": "Tail3", "Tail5": "Tail4"}
FORE = ["Scap", "Hum", "Fore", "Cann", "Past", "Hoof"]
HIND = ["Thigh", "Shin", "Shank", "Past", "Hoof"]
for end, chain, root in (("F", FORE, "Chest"), ("H", HIND, "Pelvis")):
	for s in "LR":
		up = root
		for b in chain:
			n = f"{end}{s}{b}"
			NAMES.append(n)
			UP[n] = up
			up = n

# (z, y) of each joint and where the last bone of a chain ends; then x of the
# paired ones. Radii say how far a bone's flesh reaches before the next one's.
HORSE = {
	"Body": (-0.32, 1.50), "Pelvis": (-0.68, 1.68), "Chest": (-0.12, 1.58), "Neck1": (0.36, 1.50), "Neck2": (0.53, 1.73), "Neck3": (0.72, 1.97),
	"Head": (0.93, 2.16), "Jaw": (1.00, 2.03), "Ear": (0.955, 2.26), "Lid": (1.095, 2.122), "Tail1": (-1.08, 1.765), "Tail2": (-1.20, 1.725), "Tail3": (-1.30, 1.655), "Tail4": (-1.37, 1.55), "Tail5": (-1.41, 1.43),
	"FScap": (0.12, 1.70), "FHum": (0.44, 1.33), "FFore": (0.26, 1.13), "FCann": (0.315, 0.63), "FPast": (0.285, 0.215), "FHoof": (0.355, 0.085),
	"HThigh": (-0.98, 1.50), "HShin": (-0.86, 1.13), "HShank": (-1.335, 0.67), "HPast": (-1.355, 0.215), "HHoof": (-1.275, 0.085),
	"x": {"Ear": 0.075, "Lid": 0.098, "FScap": 0.17, "FHum": 0.185, "FFore": 0.175, "FCann": 0.175, "FPast": 0.18, "FHoof": 0.183, "HThigh": 0.17, "HShin": 0.215, "HShank": 0.225, "HPast": 0.232, "HHoof": 0.238},
	"ends": {"Lid": (1.12, 2.12), "Head": (1.36, 1.90), "Jaw": (1.30, 1.83), "Ear": (1.04, 2.42), "Tail5": (-1.43, 1.28), "FHoof": (0.40, 0.02), "HHoof": (-1.23, 0.02), "Body": (-0.60, 1.50), "Chest": (0.30, 1.42), "Pelvis": (-1.10, 1.62)},
}
OX = {
	"Body": (-0.20, 1.05), "Pelvis": (-0.50, 1.25), "Chest": (0.02, 1.15), "Neck1": (0.48, 1.08), "Neck2": (0.62, 1.12), "Neck3": (0.76, 1.17),
	"Head": (0.90, 1.22), "Jaw": (0.95, 1.10), "Ear": (0.965, 1.30), "Lid": (1.09, 1.197), "Tail1": (-0.885, 1.36), "Tail2": (-0.93, 1.22), "Tail3": (-0.935, 1.00), "Tail4": (-0.94, 0.78), "Tail5": (-0.95, 0.56),
	"FScap": (0.24, 1.30), "FHum": (0.46, 0.94), "FFore": (0.31, 0.74), "FCann": (0.335, 0.36), "FPast": (0.335, 0.115), "FHoof": (0.355, 0.065),
	"HThigh": (-0.72, 1.12), "HShin": (-0.56, 0.84), "HShank": (-0.815, 0.58), "HPast": (-0.79, 0.12), "HHoof": (-0.755, 0.06),
	"x": {"Ear": 0.13, "Lid": 0.10, "FScap": 0.15, "FHum": 0.17, "FFore": 0.14, "FCann": 0.12, "FPast": 0.12, "FHoof": 0.12, "HThigh": 0.16, "HShin": 0.21, "HShank": 0.17, "HPast": 0.175, "HHoof": 0.175},
	"ends": {"Lid": (1.11, 1.20), "Head": (1.30, 0.92), "Jaw": (1.25, 0.87), "Ear": (0.94, 1.27), "Tail5": (-1.02, 0.30), "FHoof": (0.39, 0.03), "HHoof": (-0.70, 0.0), "Body": (-0.45, 1.05), "Chest": (0.35, 1.05), "Pelvis": (-0.88, 1.25)},
}
WIDE = {"Body": .30, "Pelvis": .24, "Chest": .26, "Neck1": .22, "Neck2": .20, "Neck3": .19, "Head": .20, "Jaw": .035, "Ear": .035, "Lid": .001, "Tail": .035,
	"FScap": .11, "FHum": .13, "FFore": .10, "FCann": .06, "FPast": .055, "FHoof": .06, "HThigh": .20, "HShin": .11, "HShank": .06, "HPast": .055, "HHoof": .06}


def short(n):
	return n[0] + n[2:] if n[0] in "FH" and n[1] in "LR" and len(n) > 4 else n[:3] if n[:3] in ("Ear", "Lid") else n


def side(n):
	if n[:3] in ("Ear", "Lid"): return 1 if n[3] == "L" else -1
	return {"L": 1, "R": -1}.get(n[1], 0) if short(n) != n else 0


def joints(marks):
	"""{bone: where it begins}, {bone: where it ends}, both 3-D."""
	at, end = {}, {}
	for n in NAMES:
		s = short(n)
		at[n] = np.array([side(n) * marks["x"].get(s, 0), marks[s][1], marks[s][0]], float)
	for n in NAMES:
		s, kids = short(n), [k for k in NAMES if UP[k] == n]
		if s in marks["ends"]: z, y = marks["ends"][s]; end[n] = np.array([at[n][0] * (1.8 if s == "Ear" else 1), y, z])
		else: end[n] = at[kids[0]]
	return at, end


def _apart(v, a, b):
	d = b - a
	t = np.clip((v - a) @ d / (d @ d), 0, 1)[:, None]
	return np.linalg.norm(v - a - t * d, axis=1)


def laplacian(v, f):
	"""Cotangent weights over the area around each point."""
	n = len(v)
	i, j, w = [], [], []
	area = np.zeros(n)
	for k in range(3):
		a, b, c = f[:, k], f[:, (k + 1) % 3], f[:, (k + 2) % 3]
		u, t = v[b] - v[a], v[c] - v[a]
		cross = np.linalg.norm(np.cross(u, t), axis=1)
		cot = np.clip((u * t).sum(1) / np.maximum(cross, 1e-12), 0.02, 20) / 2
		i += [b, c]; j += [c, b]; w += [cot, cot]
		np.add.at(area, a, cross / 6)
	g = sp.csr_matrix((np.concatenate(w), (np.concatenate(i), np.concatenate(j))), (n, n))
	return sp.diags(np.asarray(g.sum(1)).ravel()) - g, np.maximum(area, 1e-9)


def weights(v, f, marks, size=1.0):
	"""Each point goes to the bone whose flesh it lies in, then the borders are
	spread over the skin like heat, wide on the trunk and narrow at the joints."""
	at, end = joints(marks)
	far = np.full((len(v), len(NAMES)), 9e9)
	for k, n in enumerate(NAMES):
		s = short(n)
		r = WIDE.get("Tail" if s.startswith("Tail") else s) * size
		d = _apart(v, at[n], end[n]) / r
		if side(n):
			d = d + np.where(v[:, 0] * side(n) < -0.005, 50, 0)
		far[:, k] = d
	y, z = v[:, 1], v[:, 2]
	col = {n: k for k, n in enumerate(NAMES)}
	# What hangs under the body is no leg, and a leg is no belly.
	for n in NAMES:
		s = short(n)
		if s in ("FFore", "FCann", "FPast", "FHoof"): far[y > at[n][1] + 0.06 * size, col[n]] += 20
		if s in ("HShank", "HPast", "HHoof"): far[y > at[n][1] + 0.12 * size, col[n]] += 20
		if s.startswith("Ear"): far[(y < marks["Ear"][1] - 0.01) & (marks is HORSE), col[n]] += 20
		if s == "Jaw": far[:, col[n]] = np.where(below(v, marks), 0, 99)
		if s == "Lid":
			e = v - at[n]
			far[:, col[n]] = np.where((np.linalg.norm(e, axis=1) < marks["eye"] * 1.45) & (e[:, 1] > e[:, 2] * marks["slit"] + 0.004), -1, 99)
		if s.startswith("Tail"): far[_apart(v, at[n], end[n]) > 0.055 * size, col[n]] += 20
	leg = (y < min(marks["FFore"][1], marks["HShin"][1]) - 0.06 * size)
	inner = np.abs(v[:, 0]) > (0.085 if marks is HORSE else 0.05)
	for n in ("Body", "Chest", "Pelvis"): far[leg & inner & ((z > marks["FFore"][0] - .14 * size) | (z < marks["HShin"][0] - .02 * size)) & (y < marks["HShin"][1] - .02), col[n]] += 20
	w = np.zeros_like(far)
	w[np.arange(len(v)), far.argmin(1)] = 1
	# How far, in metres, a border spreads where that bone is.
	wide = np.array([{"Body": .13, "Pelvis": .11, "Chest": .12, "Neck1": .11, "Neck2": .09, "Neck3": .08, "Head": .035, "Jaw": .018, "Ear": .014, "Lid": .006, "Tail": .03, "FScap": .085, "FHum": .075,
		"FFore": .045, "FCann": .026, "FPast": .020, "FHoof": .008, "HThigh": .085, "HShin": .060, "HShank": .030, "HPast": .020, "HHoof": .008}["Tail" if n.startswith("Tail") else short(n)] for n in NAMES]) * size
	l, area = laplacian(v, f)
	spread = wide[far.argmin(1)]
	# The spread itself changes smoothly from one to the next.
	solve = sl.factorized((sp.diags(area) + 0.0016 * size ** 2 * l).tocsc())
	spread = solve(area * spread)
	k = sp.diags(spread ** 2)
	a = (sp.diags(area) + k @ l).tocsc()
	solve = sl.factorized(a)
	for turn in range(2): w = np.stack([solve(area * w[:, c]) for c in range(w.shape[1])], 1)
	w = np.clip(w, 0, None)
	return four(w)


def below(v, marks):
	"""On the lower jaw: under the line of the mouth and the cheek behind it."""
	line = np.array(marks["mouth"])
	return (v[:, 2] > line[0, 0]) & (v[:, 1] < np.interp(v[:, 2], line[:, 0], line[:, 1])) & (np.abs(v[:, 0]) < 0.10)


# The line of the mouth, back to front, (z, y). How large the eyeball is and how its slit slopes.
HORSE.update(mouth=[(1.13, 1.885), (1.268, 1.8455), (1.31, 1.823), (1.36, 1.793)], eye=0.034, slit=-0.12)
OX.update(mouth=[(1.10, 0.905), (1.20, 0.875), (1.30, 0.845)], eye=0.032, slit=-0.2)


def four(w):
	cut = np.sort(w, 1)[:, -4][:, None]
	w = np.where(w >= np.maximum(cut, 0.01 * w.max(1, keepdims=True)), w, 0)
	return w / w.sum(1, keepdims=True)


def stretched(v, w, at, end, spec):
	"""Skins the mesh to bones that were made longer, thicker or turned.
	spec: {short name: (along, across, sideways, degrees)}. Turning is not handed on."""
	new, m = {}, {}
	for n in NAMES:
		s = short(n)
		along, across, wide, turn = spec.get(s, (1, 1, 1, 0))
		d = end[n] - at[n]
		if s in ("Body", "Chest", "Pelvis"): d = np.array([0, 0, 1.])
		d = d * [0, 1, 1]
		d /= np.linalg.norm(d)
		over = np.cross(d, [1, 0, 0])
		q = np.radians(turn)
		r = np.array([[1, 0, 0], [0, np.cos(q), -np.sin(q)], [0, np.sin(q), np.cos(q)]])
		m[n] = r @ (along * np.outer(d, d) + across * np.outer(over, over) + wide * np.outer([1, 0, 0], [1, 0, 0]))
		new[n] = at[n] * 1.0 if UP[n] is None else new[UP[n]] + m[UP[n]] @ (at[n] - at[UP[n]])
	out = np.zeros_like(v)
	for k, n in enumerate(NAMES):
		on = w[:, k] > 0
		out[on] += w[on, k][:, None] * ((v[on] - at[n]) @ m[n].T + new[n])
	tip = {n: new[n] + m[n] @ (end[n] - at[n]) for n in NAMES}
	return out, new, tip


def smoothed(v, f, how_much):
	"""Moves points to the mean of their neighbours, `how_much` squared metres at each."""
	l, area = laplacian(v, f)
	return sl.spsolve((sp.diags(area) + sp.diags(how_much) @ l).tocsc(), sp.diags(area) @ v)
