extends RefCounted
## Bakes constant blend-shape weights into an ArrayMesh once and strips those
## blend shapes, eliminating per-frame GPU transform-feedback blend passes while
## preserving vertex positions, normals, tangents, UVs and surface materials.
##
## Baked meshes are shared via a WeakRef cache keyed by (source mesh, weights)
## so identical weight sets share one GPU mesh and are freed automatically once
## no MeshInstance3D references them. Reusable across any Godot 4 project.

class _Prepared:
	var mode: Mesh.BlendShapeMode
	var names: PackedStringArray
	# Per surface: {base: Array, prim: Mesh.PrimitiveType, mat: Material, sname: String, sparse: Array[Dictionary]}
	var surfaces: Array[Dictionary] = []

static var _prepared: Dictionary = {} # int(instance_id) -> _Prepared
static var _cache: Dictionary = {}    # String -> WeakRef(ArrayMesh)
static var _bytes: Dictionary = {}    # String -> int
static var _builds := 0
static var _hits := 0
static var _evicted := 0
static var _ops := 0


## Returns a 0-blend-shape ArrayMesh with the given weights baked into its base
## vertices and normals. Shares results via WeakRef; returns `source` unchanged
## if `source` has no blend shapes.
static func bake(source: ArrayMesh, weights: Dictionary) -> ArrayMesh:
	if source == null or source.get_blend_shape_count() == 0:
		return source
	var sid := source.get_instance_id()
	var prep: _Prepared = _prepared.get(sid)
	if prep == null:
		prep = _prepare(source)
		_prepared[sid] = prep

	var active_idx := PackedInt32Array()
	var active_w := PackedFloat32Array()
	var key_parts := PackedStringArray()
	for i in prep.names.size():
		var w: float = float(weights.get(prep.names[i], 0.0))
		if absf(w) < 0.0001: continue
		var q: float = snappedf(w, 0.0001)
		active_idx.append(i)
		active_w.append(q)
		key_parts.append("%d=%.4f" % [i, q])

	var key := "%d:%s" % [sid, ",".join(key_parts) if not key_parts.is_empty() else "0"]
	var wr: WeakRef = _cache.get(key)
	if wr != null:
		var existing: ArrayMesh = wr.get_ref()
		if existing != null:
			_hits += 1
			return existing
		_cache.erase(key)
		_bytes.erase(key)
		_evicted += 1

	var out := ArrayMesh.new()
	var total_bytes := 0
	for surf: Dictionary in prep.surfaces:
		var base_arr: Array = surf.base
		var arr: Array = base_arr.duplicate()
		var v_base: PackedVector3Array = base_arr[Mesh.ARRAY_VERTEX]
		if not active_idx.is_empty():
			var v := v_base.duplicate()
			var has_n: bool = base_arr[Mesh.ARRAY_NORMAL] != null
			var n: PackedVector3Array = (base_arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate() if has_n else PackedVector3Array()
			var touched := PackedByteArray()
			if has_n: touched.resize(v.size())
			var sparse_list: Array = surf.sparse
			for a in active_idx.size():
				var sp: Dictionary = sparse_list[active_idx[a]]
				var idx: PackedInt32Array = sp.idx
				var dv: PackedVector3Array = sp.dv
				var dn: PackedVector3Array = sp.dn
				var w: float = active_w[a]
				var use_n: bool = has_n and not dn.is_empty()
				for j in idx.size():
					var vi := idx[j]
					v[vi] += dv[j] * w
					if use_n:
						n[vi] += dn[j] * w
						touched[vi] = 1
			if has_n:
				for vi in v.size():
					if touched[vi] != 0:
						n[vi] = n[vi].normalized()
				arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(surf.prim, arr)
		var si := out.get_surface_count() - 1
		if surf.mat != null: out.surface_set_material(si, surf.mat)
		if surf.sname != "": out.surface_set_name(si, surf.sname)
		var idx_arr: Variant = arr[Mesh.ARRAY_INDEX]
		var idx_n: int = (idx_arr as PackedInt32Array).size() if idx_arr != null else 0
		# Approximate GPU vertex+index footprint (pos+norm+tan+uv+uv2+bones+weights ~ 64 B/vert).
		total_bytes += v_base.size() * 64 + idx_n * 4

	_cache[key] = weakref(out)
	_bytes[key] = total_bytes
	_builds += 1
	_ops += 1
	if _ops >= 32:
		_ops = 0
		_prune()
	return out


## Live cache metrics for profiling memory cost and reuse ratio.
static func stats() -> Dictionary:
	_prune()
	var bytes := 0
	for b: int in _bytes.values(): bytes += b
	return {
		"live": _cache.size(),
		"bytes": bytes,
		"builds": _builds,
		"hits": _hits,
		"evicted": _evicted,
	}


static func clear_prepared() -> void:
	_prepared.clear()


static func _prune() -> void:
	for k: String in _cache.keys():
		if (_cache[k] as WeakRef).get_ref() == null:
			_cache.erase(k)
			_bytes.erase(k)
			_evicted += 1


static func _prepare(source: ArrayMesh) -> _Prepared:
	var prep := _Prepared.new()
	prep.mode = source.blend_shape_mode
	var count := source.get_blend_shape_count()
	prep.names = PackedStringArray()
	prep.names.resize(count)
	for i in count:
		prep.names[i] = String(source.get_blend_shape_name(i))
	var rel := prep.mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	for s in source.get_surface_count():
		var base := source.surface_get_arrays(s)
		var base_v: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
		var has_n: bool = base[Mesh.ARRAY_NORMAL] != null
		var base_n: PackedVector3Array = base[Mesh.ARRAY_NORMAL] if has_n else PackedVector3Array()
		var blends := source.surface_get_blend_shape_arrays(s)
		var sparse_list: Array = []
		for k in blends.size():
			var b: Array = blends[k]
			var bv: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
			var has_bn: bool = has_n and b[Mesh.ARRAY_NORMAL] != null
			var bn: PackedVector3Array = b[Mesh.ARRAY_NORMAL] if has_bn else PackedVector3Array()
			var idx := PackedInt32Array()
			var dv := PackedVector3Array()
			var dn := PackedVector3Array()
			for i in base_v.size():
				var delta_v: Vector3 = bv[i] if rel else (bv[i] - base_v[i])
				var delta_n: Vector3 = (bn[i] if rel else (bn[i] - base_n[i])) if has_bn else Vector3.ZERO
				if delta_v.length_squared() > 1e-10 or delta_n.length_squared() > 1e-8:
					idx.append(i)
					dv.append(delta_v)
					if has_bn: dn.append(delta_n)
			sparse_list.append({"idx": idx, "dv": dv, "dn": dn})
		prep.surfaces.append({
			"base": base,
			"prim": source.surface_get_primitive_type(s),
			"mat": source.surface_get_material(s),
			"sname": source.surface_get_name(s),
			"sparse": sparse_list,
		})
	return prep
