extends RefCounted
## Bakes constant blend-shape weights into an ArrayMesh once and strips those
## blend shapes, eliminating per-frame GPU transform-feedback blend passes while
## preserving vertex positions, normals, tangents, UVs and surface materials.
##
## Baked meshes are shared via a WeakRef cache keyed by (source mesh, weights)
## so identical weight sets share one GPU mesh and are freed automatically once
## no MeshInstance3D references them. Reusable across any Godot 4 project.

class _Prepared:
	var source: WeakRef
	var mode: Mesh.BlendShapeMode
	var names: PackedStringArray
	# Per surface: {base: Array, prim: Mesh.PrimitiveType, mat: Material, sname: String, sparse: Array[Dictionary]}
	var surfaces: Array[Dictionary] = []

static var _prepared: Dictionary = {} # int(instance_id) -> _Prepared
static var _cache: Dictionary = {}    # String -> WeakRef(ArrayMesh)
static var _merged: Dictionary = {}   # String -> WeakRef(ArrayMesh)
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
		prep.source = weakref(source)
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
	for mk: StringName in source.get_meta_list():
		out.set_meta(mk, source.get_meta(mk))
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
		out.add_surface_from_arrays(surf.prim, arr, [], surf.get("lods", {}))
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


## Bakes a skinned MeshInstance3D's current skeleton pose into a static
## ArrayMesh and detaches its skin/skeleton so the renderer skips per-frame
## skeletal skinning passes (e.g. transform feedback on WebGL 2). Preserves
## surface override materials. Returns a restore record for `thaw_mesh()`, or
## `{}` if the mesh cannot be baked.
static func freeze_mesh(m: MeshInstance3D) -> Dictionary:
	if m == null or not is_instance_valid(m) or not (m.mesh is ArrayMesh) or m.skin == null:
		return {}
	var sr := m.get_skin_reference()
	if sr == null or not sr.get_skeleton().is_valid():
		return {}
	var orig_mesh: ArrayMesh = m.mesh as ArrayMesh
	var sc := orig_mesh.get_surface_count()
	var overrides: Array[Material] = []
	overrides.resize(sc)
	for i in sc:
		overrides[i] = m.get_surface_override_material(i)
	var baked: ArrayMesh = m.bake_mesh_from_current_skeleton_pose()
	if baked == null or baked.get_surface_count() != sc:
		return {}
	# Godot bakes geometry only. Most of the performer (including the
	# eyes and body) uses mesh materials, not instance overrides.
	for i in sc:
		baked.surface_set_material(i, orig_mesh.surface_get_material(i))
		baked.surface_set_name(i, orig_mesh.surface_get_name(i))
	var rec := {"mesh": orig_mesh, "skin": m.skin, "skeleton": m.skeleton}
	m.mesh = baked
	m.skin = null
	m.skeleton = NodePath()
	var bsc := baked.get_surface_count()
	for i in mini(sc, bsc):
		if overrides[i] != null:
			m.set_surface_override_material(i, overrides[i])
	return rec


## Restores a MeshInstance3D frozen by `freeze_mesh()` back to its original
## live skinned mesh, skeleton path and Skin resource.
static func thaw_mesh(m: MeshInstance3D, rec: Dictionary) -> void:
	if m == null or not is_instance_valid(m) or rec.is_empty():
		return
	var orig_mesh: ArrayMesh = rec.mesh
	var sc := orig_mesh.get_surface_count()
	var cur_sc := m.mesh.get_surface_count() if m.mesh != null else 0
	var overrides: Array[Material] = []
	overrides.resize(mini(sc, cur_sc))
	for i in overrides.size():
		overrides[i] = m.get_surface_override_material(i)
	m.mesh = orig_mesh
	m.skeleton = rec.skeleton
	m.skin = rec.skin
	for i in overrides.size():
		if overrides[i] != null:
			m.set_surface_override_material(i, overrides[i])


## Merges surfaces of an ArrayMesh that share an identical material, primitive
## type and vertex attribute layout (preserving all blend shapes and metadata).
## When `keep_first` is true, surface 0 stays separate at index 0 for callers
## that override or read surface 0 directly. Shares results via WeakRef.
static func merge_surfaces(source: ArrayMesh, keep_first: bool = false) -> ArrayMesh:
	if source == null: return null
	var scount := source.get_surface_count()
	if scount <= (2 if keep_first else 1): return source
	var key := "%d:%d" % [source.get_instance_id(), 1 if keep_first else 0]
	var wr: WeakRef = _merged.get(key)
	if wr != null:
		var existing: ArrayMesh = wr.get_ref()
		if existing != null: return existing
		_merged.erase(key)

	var order: Array[String] = []
	var groups: Dictionary = {} # sig -> Array[int]
	var any_merged := false
	for s in scount:
		var prim := source.surface_get_primitive_type(s)
		var arr := source.surface_get_arrays(s)
		var sig: String
		if (keep_first and s == 0) or prim != Mesh.PRIMITIVE_TRIANGLES or arr[Mesh.ARRAY_INDEX] == null:
			sig = "__solo_%d" % s
		else:
			var mask := 0
			for slot in Mesh.ARRAY_MAX:
				if arr[slot] != null: mask |= (1 << slot)
			sig = "%d|%s" % [mask, _mat_sig(source.surface_get_material(s))]
		if not groups.has(sig):
			groups[sig] = []
			order.append(sig)
		else:
			any_merged = true
		(groups[sig] as Array).append(s)

	if not any_merged:
		_merged[key] = weakref(source)
		return source

	var out := ArrayMesh.new()
	out.blend_shape_mode = source.blend_shape_mode
	var bs_count := source.get_blend_shape_count()
	for k in bs_count:
		out.add_blend_shape(source.get_blend_shape_name(k))
	for mk: StringName in source.get_meta_list():
		out.set_meta(mk, source.get_meta(mk))

	for sig in order:
		var slist: Array = groups[sig]
		var first_s: int = slist[0]
		if slist.size() == 1:
			var a := source.surface_get_arrays(first_s)
			var lods := _surface_lods(source, first_s)
			if bs_count > 0:
				out.add_surface_from_arrays(source.surface_get_primitive_type(first_s), a, source.surface_get_blend_shape_arrays(first_s), lods)
			else:
				out.add_surface_from_arrays(source.surface_get_primitive_type(first_s), a, [], lods)
		else:
			var merged_a: Array = []
			merged_a.resize(Mesh.ARRAY_MAX)
			var merged_bs: Array[Array] = []
			if bs_count > 0:
				merged_bs.resize(bs_count)
				for k in bs_count:
					var ba: Array = []
					ba.resize(Mesh.ARRAY_MAX)
					merged_bs[k] = ba
			var merged_lods := {}
			var all_lod_edges := {}
			for s_idx: int in slist:
				for edge: float in _surface_lods(source, s_idx).keys():
					all_lod_edges[edge] = true
			var base_v := 0
			for s_idx: int in slist:
				var a := source.surface_get_arrays(s_idx)
				var vcount := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				var s_lods := _surface_lods(source, s_idx)
				for edge: float in all_lod_edges:
					var src_li: PackedInt32Array = a[Mesh.ARRAY_INDEX]
					var best_e := -1.0
					for se: float in s_lods:
						if se <= edge + 0.0001 and se > best_e:
							best_e = se
							src_li = s_lods[se]
					var dst_li: PackedInt32Array = merged_lods.get(edge, PackedInt32Array())
					var old_ln := dst_li.size()
					dst_li.resize(old_ln + src_li.size())
					for j in src_li.size():
						dst_li[old_ln + j] = src_li[j] + base_v
					merged_lods[edge] = dst_li
				for slot in Mesh.ARRAY_MAX:
					if a[slot] == null: continue
					if slot == Mesh.ARRAY_INDEX:
						var src_i: PackedInt32Array = a[slot]
						var dst_i: PackedInt32Array = merged_a[slot] if merged_a[slot] != null else PackedInt32Array()
						var old_n := dst_i.size()
						dst_i.resize(old_n + src_i.size())
						for j in src_i.size():
							dst_i[old_n + j] = src_i[j] + base_v
						merged_a[slot] = dst_i
					else:
						if merged_a[slot] == null:
							merged_a[slot] = a[slot].duplicate()
						else:
							merged_a[slot].append_array(a[slot])
				if bs_count > 0:
					var bs := source.surface_get_blend_shape_arrays(s_idx)
					for k in bs_count:
						var src_b: Array = bs[k]
						var dst_b: Array = merged_bs[k]
						for slot in Mesh.ARRAY_MAX:
							if src_b[slot] == null: continue
							if dst_b[slot] == null:
								dst_b[slot] = src_b[slot].duplicate()
							else:
								dst_b[slot].append_array(src_b[slot])
				base_v += vcount
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, merged_a, merged_bs, merged_lods)
		var out_s := out.get_surface_count() - 1
		var mat := source.surface_get_material(first_s)
		if mat != null: out.surface_set_material(out_s, mat)
		var sname := source.surface_get_name(first_s)
		if sname != "": out.surface_set_name(out_s, sname)

	_merged[key] = weakref(out)
	return out


static func _surface_lods(mesh: ArrayMesh, s: int) -> Dictionary:
	var sf := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
	var raw_lods: Array = sf.get("lods", [])
	if raw_lods.is_empty(): return {}
	var vc: int = int(sf.get("vertex_count", 0))
	var out := {}
	for l: Dictionary in raw_lods:
		var raw: PackedByteArray = l.index_data
		if vc > 65536:
			out[float(l.edge_length)] = raw.to_int32_array()
		else:
			var arr := PackedInt32Array()
			var n := raw.size() >> 1
			arr.resize(n)
			for i in n: arr[i] = raw.decode_u16(i * 2)
			out[float(l.edge_length)] = arr
	return out


static func _mat_sig(mat: Material) -> String:
	if mat == null: return "null"
	if mat is StandardMaterial3D:
		var m := mat as StandardMaterial3D
		return "STD|%s|%.4f|%.4f|%.4f|%d|%.4f|%d|%d|%d|%d|%d|%d|%d|%d|%.4f|%d|%d|%d|%d|%d|%d|%s|%d|%s|%d|%.4f|%s|%s|%d|%d" % [
			m.albedo_color, m.roughness, m.metallic, m.metallic_specular,
			m.transparency, m.alpha_scissor_threshold, m.cull_mode, m.shading_mode,
			m.diffuse_mode, m.specular_mode, 1 if m.vertex_color_use_as_albedo else 0,
			m.albedo_texture.get_instance_id() if m.albedo_texture else 0,
			1 if m.normal_enabled else 0,
			m.normal_texture.get_instance_id() if m.normal_texture else 0, m.normal_scale,
			m.roughness_texture.get_instance_id() if m.roughness_texture else 0, m.roughness_texture_channel,
			m.metallic_texture.get_instance_id() if m.metallic_texture else 0,
			1 if m.ao_enabled else 0, m.ao_texture.get_instance_id() if m.ao_texture else 0,
			1 if m.emission_enabled else 0, m.emission,
			1 if m.backlight_enabled else 0, m.backlight,
			1 if m.subsurf_scatter_enabled else 0, m.subsurf_scatter_strength,
			m.uv1_scale, m.uv1_offset, 1 if m.rim_enabled else 0, 1 if m.clearcoat_enabled else 0
		]
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader == null: return "SHD|null"
		var sid := "code:%d" % hash(sm.shader.code) if sm.shader.is_built_in() else str(sm.shader.get_instance_id())
		var parts := PackedStringArray(["SHD", sid])
		for u: Dictionary in sm.shader.get_shader_uniform_list():
			var uname: String = u.name
			var val: Variant = sm.get_shader_parameter(uname)
			parts.append("%s=%s" % [uname, str(val.get_instance_id()) if val is Object else str(val)])
		return "|".join(parts)
	return "MAT|%d" % mat.get_instance_id()


static func _prune() -> void:
	# A merged face can itself be a transient source. Its CPU arrays must
	# not survive indefinitely after the last fighter leaves.
	for sid: int in _prepared.keys():
		if _prepared[sid].source.get_ref() == null: _prepared.erase(sid)
	for k: String in _merged.keys():
		if _merged[k].get_ref() == null: _merged.erase(k)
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
		var surf_lods := {}
		if preload("res://game/mobile.gd").on():
			surf_lods = preload("res://people/phone_mesh.gd").surface_lods(source, s)
		prep.surfaces.append({
			"base": base,
			"prim": source.surface_get_primitive_type(s),
			"mat": source.surface_get_material(s),
			"sname": source.surface_get_name(s),
			"sparse": sparse_list,
			"lods": surf_lods,
		})
	return prep
