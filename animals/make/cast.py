"""A mesh that can be asked where its surface is."""
import numpy as np
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh


class Skin:
	def __init__(self, v, f, w):
		self.v, self.f, self.w = v, f, w
		self.scene = rs.EmbreeScene()
		TriangleMesh(self.scene, v[f].astype(np.float32))
		n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
		self.n = normals(v, f)
		self.flat = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

	def hit(self, at, way):
		"""Distance, normal and weights where rays from `at` leave the body. Distance is inf for none."""
		at, way = np.atleast_2d(at).astype(float), np.atleast_2d(way).astype(float)
		at = np.broadcast_to(at, np.broadcast_shapes(at.shape, way.shape)).copy()
		way = np.broadcast_to(way, at.shape).copy()
		way /= np.linalg.norm(way, axis=1, keepdims=True)
		q = self.scene.run(at.astype(np.float32), way.astype(np.float32), output=1)
		i, ok = np.maximum(q["primID"], 0), q["primID"] >= 0
		k = np.stack([1 - q["u"] - q["v"], q["u"], q["v"]], 1)[..., None]
		n = (self.n[self.f[i]] * k).sum(1)
		n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
		return np.where(ok, q["tfar"], np.inf), n, (self.w[self.f[i]] * k).sum(1)

	def last(self, at, way, far=1.2):
		"""Where the outermost surface is along rays from inside: cast back from outside."""
		at, way = np.atleast_2d(at).astype(float), np.atleast_2d(way).astype(float)
		way = way / np.linalg.norm(way, axis=1, keepdims=True)
		at = np.broadcast_to(at, way.shape)
		d, n, w = self.hit(at + way * far, -way)
		return far - d, n, w

	def near(self, p):
		"""Weights of the skin nearest to each point."""
		from scipy.spatial import cKDTree
		if not hasattr(self, "tree"): self.tree = cKDTree(self.v)
		d, i = self.tree.query(np.atleast_2d(p), k=4)
		k = 1 / (d + 1e-4)
		return (self.w[i] * (k / k.sum(1, keepdims=True))[..., None]).sum(1)

	def shade(self, v, n, rays=48):
		"""How much of the sky and ground around each point is open, 0 to 1."""
		g = np.random.default_rng(3)
		total = np.zeros(len(v))
		for _ in range(rays):
			way = n + _ball(g, len(v))
			way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
			q = self.scene.run((v + n * 0.004).astype(np.float32), way.astype(np.float32), output=1)
			total += np.where(q["primID"] >= 0, np.clip(q["tfar"] / 0.6, 0, 1), 1)
		return total / rays


def _ball(g, n):
	b = g.normal(size=(n, 3))
	return b / np.linalg.norm(b, axis=1, keepdims=True) * 0.99


def normals(v, f):
	n = np.zeros_like(v)
	c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
	for k in range(3): np.add.at(n, f[:, k], c)
	return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
