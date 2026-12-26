"""Reads and writes binary glTF: just what the animals need."""
import json
import struct
import numpy as np

KIND = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
	def __init__(self, path):
		b = open(path, "rb").read()
		n = struct.unpack("<I", b[12:16])[0]
		self.j = json.loads(b[20:20 + n])
		self.b = b[28 + n:]

	def read(self, i):
		a = self.j["accessors"][i]
		v = self.j["bufferViews"][a["bufferView"]]
		t, k = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
		at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
		r = np.ndarray((a["count"], k), t, self.b, at, (v.get("byteStride") or t.itemsize * k, t.itemsize)).copy()
		return r[:, 0] if k == 1 else r

	def _local(self, n):
		if "matrix" in n: return np.array(n["matrix"]).reshape(4, 4).T
		m = np.eye(4)
		x, y, z, w = n.get("rotation", [0, 0, 0, 1])
		r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
			[2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
			[2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
		m[:3, :3] = r * np.array(n.get("scale", [1, 1, 1]))
		m[:3, 3] = n.get("translation", [0, 0, 0])
		return m

	def parts(self):
		"""(material number, points in the world, triangles, attributes) of each piece without a skin."""
		out = []

		def go(i, up):
			n = self.j["nodes"][i]
			m = up @ self._local(n)
			if "mesh" in n:
				for p in self.j["meshes"][n["mesh"]]["primitives"]:
					a = {k: self.read(v) for k, v in p["attributes"].items()}
					out.append((p.get("material"), a["POSITION"] @ m[:3, :3].T + m[:3, 3], self.read(p["indices"]).reshape(-1, 3).astype(int), a))
			for c in n.get("children", []): go(c, m)
		for r in self.j["scenes"][0]["nodes"]: go(r, np.eye(4))
		return out


def write(path, bones, surfaces):
	"""bones: [(name, number of the parent or -1, where in the world)], all unturned at rest.
	surfaces: {mesh name: dict(v, f, n, uv, uv2, rgba, joints, weights)}."""
	j = {"asset": {"version": "2.0", "generator": "animals/make"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "animal", "children": []}],
		"meshes": [], "materials": [], "skins": [], "accessors": [], "bufferViews": [], "buffers": []}
	blob = bytearray()

	def put(a, kind, target=None, normal=False, bounds=False):
		while len(blob) % 4: blob.append(0)
		v = {"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}
		if target: v["target"] = target
		j["bufferViews"].append(v)
		blob.extend(a.tobytes())
		of = {np.dtype(np.float32): 5126, np.dtype(np.uint32): 5125, np.dtype(np.uint8): 5121, np.dtype(np.uint16): 5123}[a.dtype]
		d = {"bufferView": len(j["bufferViews"]) - 1, "componentType": of, "count": len(a) if a.ndim > 1 or kind == "SCALAR" else 1, "type": kind}
		if normal: d["normalized"] = True
		if bounds: d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
		j["accessors"].append(d)
		return len(j["accessors"]) - 1

	first = 1
	for i, (name, up, at) in enumerate(bones):
		rel = np.array(at) - (np.array(bones[up][2]) if up >= 0 else 0)
		j["nodes"].append({"name": name, "translation": [float(x) for x in rel]})
		(j["nodes"][0] if up < 0 else j["nodes"][first + up]).setdefault("children", []).append(first + i)
	inv = np.tile(np.eye(4, dtype=np.float32), (len(bones), 1, 1))
	for i, b in enumerate(bones): inv[i, :3, 3] = -np.array(b[2])
	ibm = put(inv.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32), "MAT4")
	j["skins"].append({"joints": [first + i for i in range(len(bones))], "inverseBindMatrices": ibm, "skeleton": first})
	for name, s in surfaces.items():
		at = {"POSITION": put(s["v"].astype(np.float32), "VEC3", 34962, bounds=True), "NORMAL": put(s["n"].astype(np.float32), "VEC3", 34962),
			"TEXCOORD_0": put(s["uv"].astype(np.float32), "VEC2", 34962), "TEXCOORD_1": put(s["uv2"].astype(np.float32), "VEC2", 34962),
			"COLOR_0": put((np.clip(s["rgba"], 0, 1) * 255 + .5).astype(np.uint8), "VEC4", 34962, normal=True),
			"JOINTS_0": put(s["joints"].astype(np.uint8), "VEC4", 34962), "WEIGHTS_0": put(s["weights"].astype(np.float32), "VEC4", 34962)}
		j["materials"].append({"name": name})
		j["meshes"].append({"name": name, "primitives": [{"attributes": at, "indices": put(s["f"].astype(np.uint32).reshape(-1), "SCALAR", 34963), "material": len(j["materials"]) - 1}]})
		j["nodes"].append({"name": name, "mesh": len(j["meshes"]) - 1, "skin": 0})
		j["nodes"][0]["children"].append(len(j["nodes"]) - 1)
	while len(blob) % 4: blob.append(0)
	j["buffers"].append({"byteLength": len(blob)})
	head = json.dumps(j, separators=(",", ":")).encode()
	head += b" " * (-len(head) % 4)
	with open(path, "wb") as f:
		f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(blob)))
		f.write(struct.pack("<II", len(head), 0x4E4F534A) + head)
		f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
