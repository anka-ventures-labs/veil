"""Gives a head the measures of the people of the city, and a finer mesh.

Rocketbox's heads are narrow, deep and high at the root of the nose, also most
of those that were drawn from Asian faces. Here each is brought to the means
measured in China, plus how this one person differs, in standard deviations.

Millimetres, men and women (mean, standard deviation):
  face, bizygomatic, lean people   Du et al. 2008, Ann. Occup. Hyg. 52, 773, table 7,
                                   its row of the 1981 survey GB 2428, n = 9392
  long  sellion to menton          Du et al. 2008, table 5, n = 3000
  jaw, nose, lips, head breadth and length, pupils   the same table
  tip   nose tip before its base   Chinese column of the comparison in PMC3139855,
                                   table 1: 16.1 and 15.4, against 20.6 and 19.3
                                   in Europeans
  inner, outer  between the eye corners, open   opening of the lids
                                   PMC10371930, table 5, East Asians: 35.2, 85.8, 8.7
Not measured there, set from the profile angles in PMC3139855 (nasofrontal 137
and 139 degrees against 131 and 134) and by eye: root and brow, how far they
stand before the eyeball."""
import numpy as np
from scipy.sparse import coo_matrix, diags, identity
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree

from out import normals

MEAN = {
    "m": dict(face=(145.5, 4.0), jaw=(115.6, 5.0), long=(117.3, 4.5), nose=(39.2, 2.2), tip=(16.0, 1.4), lips=(51.5, 2.8), inner=(35.4, 2.2), outer=(87.5, 3.4),
              open=(8.7, 0.8), tilt=(4.5, 1.8), root=(5.2, 1.3), brow=(6.6, 1.5), breadth=(157.2, 5.0), deep=(187.0, 5.0), cheek=(0.0, 1.0), lid=(2.2, 1.2), full=(0.0, 1.0), mouth=(0.0, 1.0), chin=(0.0, 1.0)),
    "f": dict(face=(137.5, 3.8), jaw=(108.0, 5.0), long=(109.5, 4.5), nose=(36.1, 2.0), tip=(14.6, 1.2), lips=(48.5, 2.6), inner=(34.6, 2.0), outer=(85.0, 3.2),
              open=(8.6, 0.7), tilt=(5.0, 1.6), root=(3.2, 1.2), brow=(4.6, 1.2), breadth=(150.5, 5.0), deep=(178.0, 5.0), cheek=(0.0, 1.0), lid=(2.6, 1.2), full=(0.0, 1.0), mouth=(0.0, 1.0), chin=(0.0, 1.0)),
}
# How large a head person.gd shows, times the head bone's own scale there
# (Stock.body, skull). Heads vary much less with stature than bodies.
SHOWN = {"m": 1.675 / 1.81 * 1.03, "f": 1.56 / 1.74 * 1.09}

# Points of the two clean skulls (heads.base_mesh of m015 and f011), her or his
# left side; the other side is found by mirroring.
MARK = {
    "m": dict(glabella=736, root=781, ridge=771, ridge2=718, tip=720, base=863, chin=638, menton=644, wing=1167, crease=1141, corner=1237, inner=1553, outer=1534, up=1528, down=1540,
              cheek=1208, cheek2=1463, brow=1216, brow2=1460, brow3=1215, jaw=1276, bow=835, lip=834, sulcus=685),
    "f": dict(glabella=651, root=698, ridge=688, ridge2=635, tip=638, base=781, chin=552, menton=555, wing=1159, crease=1129, corner=1130, inner=1316, outer=1330, up=1327, down=1338,
              cheek=1208, cheek2=1207, brow=1190, brow2=1189, brow3=1192, jaw=1360, bow=752, lip=751, sulcus=600),
}


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def welded(at):
    _, first, inv = np.unique(np.round(at * 1e5).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    return first, inv.ravel()


def pull(p, where, by, reach):
    """Moves p so that each point of `where` goes by its `by`; the pull dies
    away smoothly at `reach` (Wendland's compact kernel)."""
    k = lambda a, b: (lambda r: np.maximum(1 - r, 0) ** 4 * (4 * r + 1))(np.linalg.norm(a[:, None] - b[None], axis=2) / reach)
    w = np.linalg.solve(k(where, where) + np.eye(len(where)) * 1e-3, by)
    return p + k(p, where) @ w


def measure(p, sex, skin, uv):
    """The measures of a head, in the units of p, seen from between the eyes."""
    q = {k: p[i] for k, i in MARK[sex].items()}
    s = p[skin]
    ear = np.abs(uv[skin, 0] - 0.5) > (0.268 if sex == "m" else 0.285)
    band = lambda a, b, zmin: 2 * np.abs(s[~ear & (s[:, 1] > a) & (s[:, 1] < b) & (s[:, 2] > zmin), 0]).max()
    return dict(face=band(-45, 0, -80), long=q["root"][1] - q["menton"][1], nose=2 * abs(q["wing"][0]), tip=q["tip"][2] - q["base"][2], lips=2 * abs(q["corner"][0]),
                inner=2 * abs(q["inner"][0]), outer=2 * abs(q["outer"][0]), open=q["up"][1] - q["down"][1], jaw=2 * abs(q["jaw"][0]), breadth=2 * np.abs(s[s[:, 1] > 35, 0]).max(),
                deep=np.ptp(s[s[:, 1] > -20, 2]), tilt=np.degrees(np.arctan2(q["outer"][1] - q["inner"][1], abs(q["outer"][0]) - abs(q["inner"][0]))), root=q["root"][2], brow=q["glabella"][2])


def shaped(at, sex, kind, uv, who):
    """at: metres in the modeller's stand. who: how this person differs, in
    standard deviations, by the names in MEAN; `old` from 0 to 1."""
    k = SHOWN[sex] * 1000
    eyes = kind == 2
    c = at[eyes].mean(0) * [0, 1, 1]
    # Millimetres as shown, from the middle between the eyeballs' fronts.
    p = (at - c) * k
    front = p[eyes, 2].max()
    p[:, 2] -= front
    skin = ~eyes
    want = {m: a + s * who.get(m, 0) for m, (a, s) in MEAN[sex].items()}
    now = measure(p, sex, skin, uv)
    x, y, z = p.T
    # The whole skull first: breadth by height, and a flatter back (Ball et al.
    # 2010, Applied Ergonomics 41, 832).
    low, mid, high = want["jaw"] / now["jaw"], want["face"] / now["face"], want["breadth"] / now["breadth"]
    wide = np.interp(y, [-150, -112, -72, -30, 5, 45], [1, 1 + (low - 1) * 0.5, low, mid, mid * 0.55 + high * 0.45, high])
    wide = 1 + (wide - 1) * step(np.abs(x), 22, 62)
    q = p.copy()
    q[:, 0] = x * wide
    back = -82.0
    far = z < back
    more = want["deep"] - now["deep"]
    span = back - z[skin & (y > -20)].min()
    fade = step(y, -125, -40)
    q[far, 2] = back + (z[far] - back) * (1 + more / span * fade[far])
    # Longer or shorter below the root of the nose.
    q[:, 1] = np.where(y < 0, y * (1 + (want["long"] / now["long"] - 1) * step(z, -120, -40) * step(y, -190, -120)), y)
    q[eyes] = p[eyes]

    # Then the features, by their landmarks.
    n = MARK[sex]
    at_, by = [], []

    def put(name, dx=0.0, dy=0.0, dz=0.0):
        a = q[n[name]]
        for s in ((1, -1) if abs(a[0]) > 1 else (1,)):
            at_.append(a * [s, 1, 1])
            by.append([dx * s, dy, dz])

    m = {a: q[i] for a, i in n.items()}
    root, brow = want["root"] - m["root"][2], want["brow"] - m["glabella"][2]
    base = min(0.0, 0.35 * root)
    tip = want["tip"] - (m["tip"][2] - m["base"][2])
    put("glabella", dz=brow)
    put("root", dz=root)
    put("ridge", dz=root * 0.62 + (tip + base) * 0.25)
    put("ridge2", dz=root * 0.30 + (tip + base) * 0.6)
    put("tip", dz=tip + base)
    put("base", dz=base)
    put("wing", dx=want["nose"] / 2 - m["wing"][0], dz=base * 0.5)
    put("corner", dx=want["lips"] / 2 - m["corner"][0])
    # Fuller or thinner lips, a pointed or a broad chin.
    lips = want["mouth"]
    put("bow", dy=0.55 * lips, dz=0.55 * lips)
    put("lip", dy=-0.75 * lips, dz=0.95 * lips)
    put("chin", dz=0.5 * want["chin"])
    put("menton")
    half = (want["inner"] / 2, want["outer"] / 2)
    rise = np.tan(np.radians(want["tilt"])) * (half[1] - half[0])
    mid_y = (m["inner"][1] + m["outer"][1]) / 2
    put("inner", dx=half[0] - m["inner"][0], dy=mid_y - rise * 0.55 - m["inner"][1], dz=0.4)
    put("outer", dx=half[1] - m["outer"][0], dy=mid_y + rise * 0.45 - m["outer"][1])
    # The upper lid hides the top of the iris and the lower one just meets it:
    # 3.5 mm over the pupil and 5.2 under it (PMC10371930, tables 1 and 5).
    put("up", dy=want["open"] * 0.40 - m["up"][1])
    put("down", dy=-want["open"] * 0.60 - m["down"][1])
    b = brow * 0.75
    put("brow", dz=b, dy=0.8)
    put("brow2", dz=b * 0.6 + 0.8)
    put("brow3", dz=b * 0.4)
    ch = want["cheek"]
    put("cheek", dx=0.8 + ch, dz=2.4 + 1.2 * ch)
    put("cheek2", dz=1.6 + 0.9 * ch)
    put("jaw", dz=0.0)
    old = who.get("old", 0)
    if old:
        put("sulcus", dz=-1.0 * old)
    q[skin] = pull(q[skin], np.array(at_), np.array(by), 46.0)
    if want["chin"]:  # drawn in on both sides of the point, or set wider
        w = np.exp(-((np.abs(q[:, 0]) - 24) / 14) ** 2 - ((q[:, 1] + 90) / 17) ** 2) * step(q[:, 2], -60, -25) * skin
        q[:, 0] -= np.sign(q[:, 0]) * w * want["chin"] * 1.7
    full = want["full"] - 2.2 * old
    if full:  # flesh of the lower cheek
        w = np.exp(-((np.abs(q[:, 0]) - 44) / 15) ** 2 - ((q[:, 1] + 58) / 20) ** 2) * step(q[:, 2], -60, -25) * skin
        side = np.stack([np.sign(q[:, 0]) * 0.75, 0 * w, 0 * w + 0.65], 1)
        q += side * (w * full * 1.5)[:, None]
    q[:, 2] += front
    return q / k + c, want


# How one head may still differ from person to person, as shapes the engine
# blends: name, and what is added to the person's measures (Stock.body). Only
# below the eyes and above the collar, so that lids, lashes, hair and clothes
# stay where they are.
SHAPES = (("jaw", dict(jaw=2.4, full=0.7, chin=-1.2)), ("long", dict(long=1.7)), ("nose", dict(nose=1.7, tip=0.7, root=-0.4)), ("lips", dict(lips=0.9, mouth=1.5)))


def shapes(at, sex, kind, uv, who):
    """For each of SHAPES how far every point moves."""
    base, _ = shaped(at, sex, kind, uv, who)
    y = (at[:, 1] - at[kind == 2, 1].mean()) * SHOWN[sex] * 1000
    on = step(-y, 14, 32) * step(y, -132, -104) * (kind != 2)
    out = []
    for _, more in SHAPES:
        there, _ = shaped(at, sex, kind, uv, dict(who, **{k: who.get(k, 0) + v for k, v in more.items()}))
        out.append((there - base) * on[:, None])
    return base, out


def finer(mesh, longer, where):
    """Splits edges longer than `longer` metres among the faces where(middle of
    the face) holds. New points lie on the round surface (Phong tessellation,
    Boubekeur and Alexa 2008), so seams stay shut."""
    at, index = mesh["at"], mesh["index"]
    n = normals(at, index)
    e = np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]])
    take = np.tile(where(at[index].mean(1)), 3)
    _, w = welded(at)
    we = np.sort(w[e], 1)
    key = we[:, 0] * (w.max() + 1) + we[:, 1]
    chosen = np.unique(key[take])
    split = np.isin(key, chosen) & (np.linalg.norm(at[e[:, 0]] - at[e[:, 1]], axis=1) > longer)
    own = np.sort(e, 1)
    ids, inv = np.unique(own[:, 0].astype(np.int64) * len(at) + own[:, 1], return_inverse=True)
    inv = inv.ravel()
    used = np.zeros(len(ids), bool)
    used[inv[split]] = True
    a, b = ids[used] // len(at), ids[used] % len(at)
    new = np.full(len(ids), -1)
    new[used] = len(at) + np.arange(used.sum())
    m = (at[a] + at[b]) / 2
    pa = m - n[a] * ((m - at[a]) * n[a]).sum(1, keepdims=True)
    pb = m - n[b] * ((m - at[b]) * n[b]).sum(1, keepdims=True)
    m = m * 0.35 + (pa + pb) / 2 * 0.65
    out = dict(mesh)
    out["at"] = np.concatenate([at, m])
    out["uv"] = np.concatenate([mesh["uv"], (mesh["uv"][a] + mesh["uv"][b]) / 2])
    out["kind"] = np.concatenate([mesh["kind"], mesh["kind"][a]])
    # Bones of both ends, the four heaviest.
    j = np.concatenate([mesh["bones"][a], mesh["bones"][b]], 1)
    v = np.concatenate([mesh["weights"][a], mesh["weights"][b]], 1) / 2
    for r in range(len(j)):
        for c in range(1, j.shape[1]):
            f = np.flatnonzero(j[r, :c] == j[r, c])
            if len(f):
                v[r, f[0]] += v[r, c]
                v[r, c] = 0
    o = np.argsort(-v, 1)[:, :mesh["bones"].shape[1]]
    v = np.take_along_axis(v, o, 1)
    out["bones"] = np.concatenate([mesh["bones"], np.take_along_axis(j, o, 1)])
    out["weights"] = np.concatenate([mesh["weights"], v / v.sum(1, keepdims=True)])
    f = len(index)
    mid = new[inv].reshape(3, f).T
    tri = []
    for (p0, p1, p2), (m0, m1, m2) in zip(index, mid):
        s = (m0 >= 0) + 2 * (m1 >= 0) + 4 * (m2 >= 0)
        if s == 0:
            tri.append((p0, p1, p2))
        elif s == 7:
            tri += [(p0, m0, m2), (m0, p1, m1), (m2, m1, p2), (m0, m1, m2)]
        else:
            # Turn the face until its first edge is split, and its third is not.
            r = [p0, p1, p2], [m0, m1, m2]
            while not (r[1][0] >= 0 and r[1][2] < 0):
                r = r[0][1:] + r[0][:1], r[1][1:] + r[1][:1]
            (a0, a1, a2), (h0, h1, _) = r
            tri += [(a0, h0, a2), (h0, a1, a2)] if h1 < 0 else [(a0, h0, a2), (h0, h1, a2), (h0, a1, h1)]
    out["index"] = np.array(tri)
    return out


def relax(mesh, much, times=8):
    """Evens the skin out where `much` (0 to 1 a point) says so."""
    first, w = welded(mesh["at"])
    p, k = mesh["at"][first], much[first][:, None] * 0.5
    i = w[mesh["index"]]
    e = np.concatenate([i[:, [0, 1]], i[:, [1, 2]], i[:, [2, 0]]])
    a = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(len(p),) * 2).tocsr()
    a.data[:] = 1
    n = np.asarray(a.sum(1))
    for _ in range(times):
        p = p + k * (a @ p / np.maximum(n, 1) - p)
        p = p - 0.35 * k * (a @ p / np.maximum(n, 1) - p)
    return dict(mesh, at=p[w])


def lids(mesh, sex, want, old):
    """A full upper lid whose fold lies low over the lashes and runs on past
    the inner corner. want["lid"] is how many millimetres of lid show under
    the fold; near nothing for the single lid of some three in ten (a double
    lid on both eyes in 70 % of 97 Chinese adults, PMC5665901)."""
    k = SHOWN[sex] * 1000
    at, kind = mesh["at"].copy(), mesh["kind"]
    first, w = welded(at)
    n = normals(at, mesh["index"])
    face = kind == 0
    c0 = at[kind == 2].mean(0) * [0, 1, 1]
    mark = MARK[sex]
    under, above = np.full(len(at), 9.0), np.full(len(at), 9.0)
    rims, shut = {"top": [], "low": []}, np.zeros(len(at))
    for side in (1, -1):
        ball = (kind == 2) & (at[:, 0] * side > 0)
        c = np.array([at[ball, 0].mean(), at[ball, 1].mean(), 0])
        v = at[ball]
        # The ball's own middle: the front is its farthest point.
        r = (v[:, 0].max() - v[:, 0].min()) / 2
        c = np.array([(v[:, 0].max() + v[:, 0].min()) / 2, (v[:, 1].max() + v[:, 1].min()) / 2, v[:, 2].max() - r])
        p = (at - c) * k
        p[:, 0] *= side
        inner, outer, up, low = (((at[mark[m]] * [1, 1, 1]) - c * [side, 1, 1]) * k for m in ("inner", "outer", "up", "down"))
        # The edge of the upper lid as a height over x.
        t = np.clip((p[:, 0] - inner[0]) / (outer[0] - inner[0]), 0, 1)
        straight = inner[1] + (outer[1] - inner[1]) * t
        top = up[1] - (inner[1] + outer[1]) / 2
        peak = (up[0] - inner[0]) / (outer[0] - inner[0])
        rim = straight + top * (np.sin(np.pi * t ** (np.log(0.5) / np.log(np.clip(peak, 0.3, 0.7)))) ** 0.8)
        s = p[:, 1] - rim                      # height over the edge
        over = step(p[:, 0], inner[0] - 9, inner[0] - 1) * (1 - step(p[:, 0], outer[0] + 1, outer[0] + 10))
        here = face & (p[:, 2] > -14) & (np.abs(p[:, 0]) < 32)
        # The lid slides over the ball: all of it at the rim, none at the brow.
        near_ = face & (p[:, 2] > -2) & (np.abs(p[:, 1]) < 16) & (p[:, 1] > inner[1] - 1.5) & (np.abs(p[:, 0]) < 19)
        shut = np.maximum(shut, near_ * step(s, -2.6, -1.4) * (1 - step(s, 0.8, 8.5)) * step(p[:, 0], inner[0] - 2.0, inner[0] + 3.5) * (1 - step(p[:, 0], outer[0] - 4.0, outer[0] + 2.5)))
        # Fill the hollow under the brow: a skin stretched from brow to lashes.
        soft = here & (s > 2.0) & (s < 18.0) & (over > 0.02)
        ids = np.unique(w[soft])
        e = np.concatenate([mesh["index"][:, [0, 1]], mesh["index"][:, [1, 2]], mesh["index"][:, [2, 0]]])
        e = w[e]
        m = w.max() + 1
        a = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(m, m)).tocsr()
        a.data[:] = 1
        lap = diags(np.asarray(a.sum(1)).ravel()) - a
        free = np.zeros(m, bool)
        free[ids] = True
        zw = at[first, 2]
        sol = spsolve(lap[free][:, free].tocsc(), -(lap[free][:, ~free] @ zw[~free]))
        flat = zw.copy()
        flat[free] = sol
        gain = (flat[w] - at[:, 2]) * k
        dz = np.clip(gain, 0, 6) * (0.80 - 0.25 * old) * over * step(s, 1.0, 4.0) * (1 - step(s, 10, 18))
        # The pad of the lid, hanging a little over the fold.
        fold = max(want["lid"], 0.5) + 0.8 * (1 - over)
        pad = 1.15 * step(s, fold - 0.7, fold + 0.9) * (1 - step(s, fold + 2.5, 12)) - 0.35 * np.exp(-((s - fold + 0.7) / 0.6) ** 2) * (s > 0.2)
        dz = dz + pad * over * (1 + 0.5 * old)
        dy = -(1.0 + 0.8 * old) * step(s, fold - 0.2, fold + 0.8) * (1 - step(s, fold + 1.5, 9)) * over
        # The fold at the nose: skin of the upper lid drawn down over the corner.
        d = np.hypot((p[:, 0] - inner[0] + 0.8) / 3.2, (p[:, 1] - inner[1] - 0.6) / 3.6)
        web = np.exp(-d ** 2) * here
        dz = dz + 1.1 * web
        dy = dy - 1.0 * web * step(p[:, 1] - inner[1], -1.0, 1.5)
        dx = 0.9 * web
        g = here.astype(float)
        at += np.stack([dx * side * g, dy * g, dz * g], 1) / k
        # Bags under old eyes.
        if old:
            u = p[:, 1] - low[1]
            bag = np.exp(-((p[:, 0] - 0.5) / 9) ** 2) * (0.9 * np.exp(-((u + 5) / 2.6) ** 2) - 1.0 * np.exp(-((u + 10.5) / 2.6) ** 2))
            at[:, 2] += bag * old * g / k
        # How far each point of the ball lies below the upper and above the
        # lower lid: for the shade of the one and the wet edge of the other.
        sag = low[1] - (inner[1] + outer[1]) / 2
        # The two rims, inner to outer corner, for the lashes to stand on.
        q = np.linspace(0, 1, 24)
        wide_ = inner[0] + (outer[0] - inner[0]) * q
        for name, bow in (("top", top * np.sin(np.pi * q ** (np.log(0.5) / np.log(np.clip(peak, 0.3, 0.7)))) ** 0.8 + 0.25), ("low", sag * np.sin(np.pi * q) ** 0.8)):
            high = inner[1] + (outer[1] - inner[1]) * q + bow
            deep_ = np.sqrt(np.maximum((r * k) ** 2 - wide_ ** 2 - high ** 2, 1.0)) + 0.9
            rims[name].append(c + np.stack([wide_ * side, high, deep_], 1) / k)
        above[ball], under[ball] = -s[ball], p[ball, 1] - (straight + sag * np.sin(np.pi * t) ** 0.8)[ball]
        # Nothing of the lids inside the ball.
        q = at - c
        d = np.linalg.norm(q, axis=1)
        near = face & (d < r + 0.0004) & (np.abs(q[:, 0]) < r) & (q[:, 2] > 0) & (np.abs(q[:, 1]) < r * 0.75)
        at[near] = c + q[near] / d[near, None] * (r + 0.0004)
    # Seams stay shut.
    s = np.zeros((w.max() + 1, 3))
    np.add.at(s, w, at)
    out = dict(mesh)
    out["at"] = (s / np.bincount(w)[:, None])[w]
    out["above"], out["under"], out["rims"], out["shut"] = above, under, rims, shut
    # The lower lid is smooth.
    q = (out["at"] - c0) * k
    even = np.exp(-((np.abs(q[:, 0]) - 32) / 13) ** 2 - ((q[:, 1] + 11) / 4.5) ** 2) * face
    return relax(out, even, 4)


def longer(mesh, names, by=0.024):
    """The avatars' necks end where their shirts began, which is above the
    collars worn here. Carry the open edge on down in the direction it runs.
    The new skin mirrors a little of the picture above the edge, less than
    would reach the hair of the nape. The foot of the neck turns
    less with the head, or it would twist out through the clothes."""
    at, index = mesh["at"], mesh["index"]
    _, weld = np.unique(np.round(at * 1e5).astype(np.int64), axis=0, return_inverse=True)
    weld = weld.ravel()
    e = np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]])
    w = weld[e]
    key = np.sort(w, 1)
    _, inv, many = np.unique(key, axis=0, return_inverse=True, return_counts=True)
    skin = mesh["kind"][e].max(1) == 0
    v = mesh["uv"][e][:, :, 1]
    low = (v.min(1) > 0.50) & (v.max(1) < 0.80)      # not the lips, nor the parting
    e = e[(many[inv.ravel()] == 1) & skin & low]
    rim = np.unique(e)
    on = np.zeros(len(at), bool)
    on[np.isin(weld, weld[rim])] = True
    # Inward neighbours of each point of the edge, in its own piece of the sheet.
    s = np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]])
    s = np.concatenate([s, s[:, ::-1]])
    s = s[on[s[:, 0]] & ~on[s[:, 1]]]
    n = np.bincount(s[:, 0], minlength=len(at)).astype(float)
    mean = lambda q: np.stack([np.bincount(s[:, 0], q[s[:, 1], c], len(at)) for c in range(q.shape[1])], 1) / np.maximum(n, 1)[:, None]
    has = n > 0
    inner = np.where(has[:, None], mean(mesh["uv"]), mesh["uv"])
    run = np.where(has[:, None], at - mean(at), 0)
    # One direction for each place, evened out along the edge.
    k = weld.max() + 1
    d = np.stack([np.bincount(weld[rim], run[rim, c], k) for c in range(3)], 1)
    d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
    a, b = weld[e].T
    for _ in range(30):
        m = d.copy()
        np.add.at(m, a, d[b])
        np.add.at(m, b, d[a])
        d = m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
    # Steeper than it was, so that it stays inside the clothes.
    d = d[weld] * [0.6, 1, 0.6] + [0, -1.0, 0]
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    out = dict(mesh)
    far = cKDTree(at[rim]).query(at)[0]
    near = np.where((mesh["kind"] == 0) & (mesh["uv"][:, 1] > 0.45), step(-far, -0.036, -0.006), 0)
    # It also narrows a little, to stay inside the collar.
    axis = at[rim].mean(0)
    out_ = (at - axis) * [1, 0, 1]
    at = out["at"] = at - out_ / np.maximum(np.linalg.norm(out_, axis=1, keepdims=True), 1e-6) * 0.006 * near[:, None]
    # Half of what followed the head there follows the neck.
    share = mesh["weights"] * near[:, None] * 0.5 * (mesh["bones"] == names.index("Head"))
    out["weights"] = np.concatenate([mesh["weights"] - share, share.sum(1, keepdims=True)], 1)
    out["bones"] = np.concatenate([mesh["bones"], np.full((len(at), 1), names.index("Neck"))], 1)
    mesh = dict(out)
    base, r = len(at), len(rim)
    new = np.full(len(at), -1)
    new[rim] = np.arange(r)
    for key_, v in mesh.items():
        if isinstance(v, np.ndarray) and len(v) == base and key_ != "index":
            out[key_] = np.concatenate([v, v[rim], v[rim]])
    out["at"][base:] = np.concatenate([at[rim] + d[rim] * by / 2, at[rim] + (d[rim] * [0.4, 1, 0.4]) * by])
    out["uv"][base:base + r] = mesh["uv"][rim] * 0.75 + inner[rim] * 0.25
    p, q = new[e].T
    quads = []
    for up_p, up_q, dn_p, dn_q in ((e[:, 0], e[:, 1], base + p, base + q), (base + p, base + q, base + r + p, base + r + q)):
        quads += [np.stack([up_q, up_p, dn_p], 1), np.stack([up_q, dn_p, dn_q], 1)]
    out["index"] = np.concatenate([index] + quads)
    return out
