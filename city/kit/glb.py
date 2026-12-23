"""Writes the few glTF things the kit needs: named nodes, one or two surfaces."""
import json
import struct

import numpy as np

FLOAT, BYTE, UBYTE, USHORT, UINT = 5126, 5120, 5121, 5123, 5125


class File:
    def __init__(self):
        self.blob, self.views, self.acc, self.meshes, self.nodes = bytearray(), [], [], [], []
        self.materials = [dict(name=n, doubleSided=False) for n in ("surface", "paper", "solid")]

    def put(self, a, kind, comp, target, norm=False, span=False, stride=0):
        a = np.ascontiguousarray(a)
        while len(self.blob) % 4: self.blob.append(0)
        self.views.append(dict(buffer=0, byteOffset=len(self.blob), byteLength=a.nbytes, target=target, **(dict(byteStride=stride) if stride else {})))
        self.blob += a.tobytes()
        d = dict(bufferView=len(self.views) - 1, componentType=comp, count=len(a) if kind != "SCALAR" else a.size, type=kind)
        if norm: d["normalized"] = True
        if span: d.update(min=[float(x) for x in a.min(0)], max=[float(x) for x in a.max(0)])
        self.acc.append(d)
        return len(self.acc) - 1

    def surface(self, p, tri, material, n=None, uv=None, uv2=None, colour=None):
        if n is not None:                              # weld what is the same in every way
            row = np.concatenate([np.round(p, 5), np.round(n * 127), np.round(uv, 4), *([uv2] if uv2 is not None else []), np.round(colour * 255)], 1).astype(np.float32) + 0.
            _, first, back = np.unique(np.ascontiguousarray(row).view([("", np.void, row.shape[1] * 4)]).ravel(), return_index=True, return_inverse=True)
            order = np.argsort(first); rank = np.empty_like(order); rank[order] = np.arange(len(order)); keep = first[order]
            p, n, uv, colour, tri = p[keep], n[keep], uv[keep], colour[keep], rank[back.ravel()][tri]
            if uv2 is not None: uv2 = uv2[keep]
        at = dict(POSITION=self.put(p.astype("<f4"), "VEC3", FLOAT, 34962, span=True))
        if n is not None: at["NORMAL"] = self.put(np.concatenate([np.round(n * 127), np.zeros((len(n), 1))], 1).astype(np.int8), "VEC3", BYTE, 34962, True, stride=4)   # a byte an axis, padded to four
        if uv is not None: at["TEXCOORD_0"] = self.put(uv.astype("<f4"), "VEC2", FLOAT, 34962)
        if uv2 is not None: at["TEXCOORD_1"] = self.put(uv2.astype("<f4"), "VEC2", FLOAT, 34962)
        if colour is not None: at["COLOR_0"] = self.put((np.clip(colour, 0, 1) * 255 + .5).astype(np.uint8), "VEC4", UBYTE, 34962, True)
        small = len(p) < 65536
        idx = self.put(tri.reshape(-1).astype("<u2" if small else "<u4"), "SCALAR", USHORT if small else UINT, 34963)
        return dict(attributes=at, indices=idx, material=material, mode=4)

    def node(self, name, surfaces, at=(0, 0, 0)):
        self.meshes.append(dict(name=name, primitives=surfaces))
        d = dict(name=name, mesh=len(self.meshes) - 1)
        if any(at): d["translation"] = [float(x) for x in at]
        self.nodes.append(d)

    def save(self, path):
        while len(self.blob) % 4: self.blob.append(0)
        # Named as used, not required: Godot reads byte normals but does not know the extension.
        doc = dict(asset=dict(version="2.0", generator="veil kit"), extensionsUsed=["KHR_mesh_quantization"], scene=0, scenes=[dict(nodes=list(range(len(self.nodes))))],
                   nodes=self.nodes, meshes=self.meshes, materials=self.materials, accessors=self.acc, bufferViews=self.views,
                   buffers=[dict(byteLength=len(self.blob))])
        j = json.dumps(doc, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(self.blob)))
            f.write(struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(self.blob), 0x004E4942) + self.blob)
