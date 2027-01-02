extends RefCounted
## Phone-only geometry simplification and LOD helpers shared by runtime
## Mobile.on() paths and tools/web/thin.gd phone exports.
## Desktop builds never call into this module.

static var _cache := {} # String -> WeakRef(ArrayMesh)


static func _cached(key: String) -> ArrayMesh:
	var wr: WeakRef = _cache.get(key)
	if wr != null:
		var m: ArrayMesh = wr.get_ref()
		if m != null: return m
		_cache.erase(key)
	return null


static func _store(key: String, mesh: ArrayMesh) -> ArrayMesh:
	_cache[key] = weakref(mesh)
	return mesh


static func _copy_meta(src: Mesh, dst: Mesh) -> void:
	dst.resource_name = src.resource_name
	for mk: StringName in src.get_meta_list():
		dst.set_meta(mk, src.get_meta(mk))
	dst.set_meta("phone_lods", true)


static func _decode_indices(raw: PackedByteArray, vertex_count: int) -> PackedInt32Array:
	if vertex_count > 65536:
		return raw.to_int32_array()
	var out := PackedInt32Array()
	var n := raw.size() >> 1
	out.resize(n)
	for i in n:
		out[i] = raw.decode_u16(i * 2)
	return out


## Compacts a surface's vertex buffer + blend shape arrays to only the vertices
## referenced by `keep_indices`, remapping `keep_indices` and every LOD index
## array in `lods` (edge_length -> PackedInt32Array).
static func _compact_surface(arr: Array, bs_list: Array, keep_indices: PackedInt32Array, lods: Dictionary) -> Dictionary:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var old_n := verts.size()
	var remap := PackedInt32Array()
	remap.resize(old_n)
	remap.fill(-1)
	var order := PackedInt32Array()
	var new_idx := PackedInt32Array()
	new_idx.resize(keep_indices.size())
	for i in keep_indices.size():
		var v := keep_indices[i]
		var nv := remap[v]
		if nv < 0:
			nv = order.size()
			remap[v] = nv
			order.append(v)
		new_idx[i] = nv
	# Also keep any vertices referenced by LOD index buffers so LODs stay valid.
	var new_lods := {}
	for edge: float in lods:
		var src_l: PackedInt32Array = lods[edge]
		var dst_l := PackedInt32Array()
		dst_l.resize(src_l.size())
		for i in src_l.size():
			var v := src_l[i]
			var nv := remap[v]
			if nv < 0:
				nv = order.size()
				remap[v] = nv
				order.append(v)
			dst_l[i] = nv
		new_lods[edge] = dst_l

	var new_n := order.size()
	var out_arr := []
	out_arr.resize(Mesh.ARRAY_MAX)
	out_arr[Mesh.ARRAY_INDEX] = new_idx
	for slot in Mesh.ARRAY_MAX:
		if slot == Mesh.ARRAY_INDEX or arr[slot] == null: continue
		out_arr[slot] = _slice_attr(arr[slot], order, old_n, new_n)

	var out_bs: Array[Array] = []
	if not bs_list.is_empty():
		out_bs.resize(bs_list.size())
		for k in bs_list.size():
			var sb: Array = bs_list[k]
			var db := []
			db.resize(Mesh.ARRAY_MAX)
			for slot in Mesh.ARRAY_MAX:
				if sb[slot] == null: continue
				db[slot] = _slice_attr(sb[slot], order, old_n, new_n)
			out_bs[k] = db

	return {"arrays": out_arr, "blends": out_bs, "lods": new_lods}


static func _slice_attr(src: Variant, order: PackedInt32Array, old_n: int, new_n: int) -> Variant:
	var stride: int = src.size() / old_n
	if src is PackedVector3Array:
		var d := PackedVector3Array()
		d.resize(new_n)
		for i in new_n: d[i] = src[order[i]]
		return d
	if src is PackedVector2Array:
		var d := PackedVector2Array()
		d.resize(new_n)
		for i in new_n: d[i] = src[order[i]]
		return d
	if src is PackedColorArray:
		var d := PackedColorArray()
		d.resize(new_n)
		for i in new_n: d[i] = src[order[i]]
		return d
	if src is PackedFloat32Array:
		var d := PackedFloat32Array()
		d.resize(new_n * stride)
		for i in new_n:
			var so := order[i] * stride
			var do_ := i * stride
			for j in stride: d[do_ + j] = src[so + j]
		return d
	if src is PackedInt32Array:
		var d := PackedInt32Array()
		d.resize(new_n * stride)
		for i in new_n:
			var so := order[i] * stride
			var do_ := i * stride
			for j in stride: d[do_ + j] = src[so + j]
		return d
	if src is PackedByteArray:
		var d := PackedByteArray()
		d.resize(new_n * stride)
		for i in new_n:
			var so := order[i] * stride
			var do_ := i * stride
			for j in stride: d[do_ + j] = src[so + j]
		return d
	return src


## Picks the coarsest generated LOD index buffer whose triangle count is >= `target_tris`
## (or the finest available LOD if all are below `target_tris`, or null if none fit).
static func _pick_lod(lods: Array, vertex_count: int, target_tris: int) -> PackedInt32Array:
	var best := PackedInt32Array()
	var best_tris := 1 << 30
	for l: Dictionary in lods:
		var idx := _decode_indices(l.index_data, vertex_count)
		var t := idx.size() / 3
		if t >= target_tris and t < best_tris:
			best = idx
			best_tris = t
	if best.is_empty() and not lods.is_empty():
		best = _decode_indices((lods[0] as Dictionary).index_data, vertex_count)
	return best


## Lightens a fitted V25/V32 performer body or face mesh for phones:
## - Keeps hands/body surface (Body0) at 100% original geometry at LOD 0 so close-up
##   hands and fingers stay untouched, with calibrated LODs for gameplay distance.
## - Simplifies over-tessellated sub-parts (14k-tri irises, 11k-tri ears, 14k-tri
##   teeth/tongue) and adds calibrated LODs to Head0 (100% original at close-up
##   LOD 0, ~10k at gameplay distance, ~4.5k far), compacting simplified surfaces
##   to cut GLES transform-feedback skinning/blend-shape passes.
static func performer(source: ArrayMesh, is_face: bool) -> ArrayMesh:
	if source == null or source.get_meta("phone_lods", false):
		return source
	var key := "perf:%d:%d" % [source.get_instance_id(), 1 if is_face else 0]
	var hit := _cached(key)
	if hit != null: return hit

	# Generate meshoptimizer LOD candidates once for all surfaces via ImporterMesh.
	var im := ImporterMesh.new()
	var bsc := source.get_blend_shape_count()
	for k in bsc:
		im.add_blend_shape(source.get_blend_shape_name(k))
	im.set_blend_shape_mode(source.blend_shape_mode)
	for s in source.get_surface_count():
		var a := source.surface_get_arrays(s)
		var bs: Array[Array] = source.surface_get_blend_shape_arrays(s) if bsc > 0 else ([] as Array[Array])
		im.add_surface(source.surface_get_primitive_type(s), a, bs, {}, source.surface_get_material(s), source.surface_get_name(s))
	im.generate_lods(60.0, 60.0, [])
	var with_lods: ArrayMesh = im.get_mesh()

	var out := ArrayMesh.new()
	out.blend_shape_mode = source.blend_shape_mode
	for k in bsc:
		out.add_blend_shape(source.get_blend_shape_name(k))

	for s in with_lods.get_surface_count():
		var prim := with_lods.surface_get_primitive_type(s)
		var a := with_lods.surface_get_arrays(s)
		var bs: Array[Array] = with_lods.surface_get_blend_shape_arrays(s) if bsc > 0 else ([] as Array[Array])
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		var mat := with_lods.surface_get_material(s)
		var sname := with_lods.surface_get_name(s)
		if prim != Mesh.PRIMITIVE_TRIANGLES or idx == null:
			out.add_surface_from_arrays(prim, a, bs)
			var os := out.get_surface_count() - 1
			if mat != null: out.surface_set_material(os, mat)
			if sname != "": out.surface_set_name(os, sname)
			continue

		var orig_idx: PackedInt32Array = idx
		var orig_tris := orig_idx.size() / 3
		var sf := RenderingServer.mesh_get_surface(with_lods.get_rid(), s)
		var vc: int = int(sf.vertex_count)
		var raw_lods: Array = sf.get("lods", [])

		# Calibrate base LOD0 and distance LODs for the 402p phone viewport at
		# mesh_lod_threshold = 5.5 (calibrated for buildings): Godot's C++ projection
		# multiplier is vp.y / tan(fov/2) = 643.3, so edge_length 0.015 triggers at
		# ~1.75 m at lod_bias 1.0 (keeping <1.6 m cutscenes on LOD0, duel on LOD1).
		var keep_body_full: bool = (not is_face) and (sname.begins_with("Body") or (sname == "" and orig_tris >= 12000 and orig_tris <= 14500))
		var base_idx := orig_idx
		var lod_map := {}

		if not raw_lods.is_empty() and orig_tris > 600:
			if is_face and s == 0:
				# Head0 (~50k tris): keep 100% original at close-up LOD0 so cutscene faces
				# are identical to desktop, stepping down to ~6.5k at gameplay distance (d>=1.8m)
				# and ~3.5k farther out.
				var l1 := _pick_lod(raw_lods, vc, maxi(5800, int(orig_tris * 0.12)))
				var l2 := _pick_lod(raw_lods, vc, maxi(3200, int(orig_tris * 0.06)))
				if not l1.is_empty() and l1.size() < base_idx.size(): lod_map[0.015] = l1
				if not l2.is_empty() and l2.size() < (l1.size() if not l1.is_empty() else base_idx.size()): lod_map[0.042] = l2
			elif is_face:
				# Brows, lashes, lids, tear ducts: keep full crisp silhouette close-up (~40%, min 400t),
				# step down at gameplay distance (min 220t so brows/lashes never vanish).
				var b_pick := _pick_lod(raw_lods, vc, maxi(500, int(orig_tris * 0.40)))
				if not b_pick.is_empty() and b_pick.size() < orig_idx.size():
					base_idx = b_pick
				var l1 := _pick_lod(raw_lods, vc, maxi(240, int(orig_tris * 0.18)))
				if not l1.is_empty() and l1.size() < base_idx.size(): lod_map[0.015] = l1
			elif keep_body_full:
				# Body0 (hands/forearms/neck): 100% original at close-up LOD0!
				var l1 := _pick_lod(raw_lods, vc, maxi(2800, int(orig_tris * 0.25)))
				var l2 := _pick_lod(raw_lods, vc, maxi(1800, int(orig_tris * 0.15)))
				if not l1.is_empty() and l1.size() < base_idx.size(): lod_map[0.015] = l1
				if not l2.is_empty() and l2.size() < (l1.size() if not l1.is_empty() else base_idx.size()): lod_map[0.042] = l2
			else:
				# Ears, irises, sclera, mouth interior, teeth: aggressively trim base to ~22% (min 350t)
				# and add gameplay LOD (~10%, min 160t).
				var b_pick := _pick_lod(raw_lods, vc, maxi(350, int(orig_tris * 0.22)))
				if not b_pick.is_empty() and b_pick.size() < orig_idx.size():
					base_idx = b_pick
				var l1 := _pick_lod(raw_lods, vc, maxi(160, int(orig_tris * 0.10)))
				if not l1.is_empty() and l1.size() < base_idx.size(): lod_map[0.015] = l1

		if base_idx.size() < orig_idx.size():
			var comp := _compact_surface(a, bs, base_idx, lod_map)
			out.add_surface_from_arrays(prim, comp.arrays, comp.blends, comp.lods)
		else:
			out.add_surface_from_arrays(prim, a, bs, lod_map)
		var out_s := out.get_surface_count() - 1
		if mat != null: out.surface_set_material(out_s, mat)
		if sname != "": out.surface_set_name(out_s, sname)

	_copy_meta(source, out)
	return _store(key, out)


## Thins lead_groom.res (138k tris, 2 surfaces of paired hair ribbon strips) into
## 1 merged surface with full strand count at close-up LOD 0 (~58k tris, zero
## stringiness in face close-ups), 2/3 strands at fight distance LOD 1 (~38k tris,
## widened slightly over the opaque scalp cap so no light shows through), and
## 1/3 strands farther off LOD 2 (~19k tris).
static func thin_groom(source: ArrayMesh) -> ArrayMesh:
	if source == null or source.get_meta("phone_lods", false):
		return source
	var key := "groom:%d" % source.get_instance_id()
	var hit := _cached(key)
	if hit != null: return hit

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx0 := PackedInt32Array()
	var idx1 := PackedInt32Array()
	var idx2 := PackedInt32Array()
	var kept_strand := 0

	for s in source.get_surface_count():
		var a := source.surface_get_arrays(s)
		var sv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var suv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var suv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var scol: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var sidx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		# Surface 0 = main 3,980 strands (keep ALL at LOD0, 2/3 at LOD1, 1/3 at LOD2);
		# Surface 1 = 760 flyaways (keep every 2nd at LOD0, 1/3 at LOD1).
		var strand_step := 1 if s == 0 else 2
		var seg_step := 3
		var width_mult := 1.22 if s == 0 else 1.15

		# Walk contiguous paired-vertex strands.
		var strand_idx := 0
		var i := 0
		var n := sidx.size()
		while i < n:
			var v_start := mini(sidx[i], mini(sidx[i + 1], sidx[i + 2]))
			var v_end := maxi(sidx[i], maxi(sidx[i + 1], sidx[i + 2]))
			var j := i + 3
			while j < n:
				var lo := mini(sidx[j], mini(sidx[j + 1], sidx[j + 2]))
				if lo > v_end: break
				v_end = maxi(v_end, maxi(sidx[j], maxi(sidx[j + 1], sidx[j + 2])))
				j += 3
			if strand_idx % strand_step == 0:
				var pair_count := (v_end - v_start + 1) / 2
				if pair_count >= 2:
					# Pick subsampled pair indices along this strand, always keeping root & tip.
					var picks := PackedInt32Array()
					var step := maxi(1, mini(seg_step, maxi(1, (pair_count - 1) / 4)))
					var p := 0
					while p < pair_count - 1:
						picks.append(p)
						p += step
					picks.append(pair_count - 1)
					var base_v := verts.size()
					for pk in picks:
						for side in 2:
							var oi := v_start + pk * 2 + side
							verts.append(sv[oi])
							norms.append(sn[oi])
							uvs.append(Vector2(suv[oi].x * width_mult, suv[oi].y))
							uv2s.append(suv2[oi])
							cols.append(scol[oi])
					var in_l1 := (kept_strand % 3 != 2)
					var in_l2 := (kept_strand % 3 == 0)
					for k in picks.size() - 1:
						var a0 := base_v + k * 2
						var a1 := a0 + 1
						var b0 := a0 + 2
						var b1 := a0 + 3
						idx0.append_array(PackedInt32Array([a0, b0, a1, a1, b0, b1]))
						if in_l1: idx1.append_array(PackedInt32Array([a0, b0, a1, a1, b0, b1]))
						if in_l2: idx2.append_array(PackedInt32Array([a0, b0, a1, a1, b0, b1]))
					kept_strand += 1
			strand_idx += 1
			i = j

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx0
	var lods := {}
	if not idx1.is_empty() and idx1.size() < idx0.size(): lods[0.015] = idx1
	if not idx2.is_empty() and idx2.size() < idx1.size(): lods[0.065] = idx2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	_copy_meta(source, out)
	return _store(key, out)


## Decimates a simple static mesh (e.g. _scalp cap) to a lighter target triangle count.
static func simplify_static(source: ArrayMesh, target_tris: int, add_lods_too := false) -> ArrayMesh:
	if source == null or source.get_meta("phone_lods", false):
		return source
	var key := "simp:%d:%d:%d" % [source.get_instance_id(), target_tris, 1 if add_lods_too else 0]
	var hit := _cached(key)
	if hit != null: return hit

	var im := ImporterMesh.new()
	for s in source.get_surface_count():
		im.add_surface(source.surface_get_primitive_type(s), source.surface_get_arrays(s), [], {}, source.surface_get_material(s), source.surface_get_name(s))
	im.generate_lods(60.0, 60.0, [])
	var with_lods: ArrayMesh = im.get_mesh()

	var out := ArrayMesh.new()
	for s in with_lods.get_surface_count():
		var a := with_lods.surface_get_arrays(s)
		var mat := with_lods.surface_get_material(s)
		var sname := with_lods.surface_get_name(s)
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		if idx == null:
			out.add_surface_from_arrays(with_lods.surface_get_primitive_type(s), a)
		else:
			var orig_idx: PackedInt32Array = idx
			var sf := RenderingServer.mesh_get_surface(with_lods.get_rid(), s)
			var vc: int = int(sf.vertex_count)
			var raw_lods: Array = sf.get("lods", [])
			var base_idx := _pick_lod(raw_lods, vc, target_tris)
			if base_idx.is_empty() or base_idx.size() >= orig_idx.size():
				base_idx = orig_idx
			var lod_map := {}
			if add_lods_too and not raw_lods.is_empty():
				var l1 := _pick_lod(raw_lods, vc, maxi(200, target_tris / 2))
				if not l1.is_empty() and l1.size() < base_idx.size(): lod_map[0.06] = l1
			var comp := _compact_surface(a, [], base_idx, lod_map)
			out.add_surface_from_arrays(with_lods.surface_get_primitive_type(s), comp.arrays, [], comp.lods)
		var os := out.get_surface_count() - 1
		if mat != null: out.surface_set_material(os, mat)
		if sname != "": out.surface_set_name(os, sname)
	_copy_meta(source, out)
	return _store(key, out)


## Adds automatic meshoptimizer LODs to any static ArrayMesh (hills, trees, thorns, etc.)
## without altering LOD 0. Returns `source` unchanged if it already has LODs.
static func add_static_lods(source: ArrayMesh, normal_merge := 60.0) -> ArrayMesh:
	if source == null or source.get_meta("phone_lods", false):
		return source
	var key := "slod:%d" % source.get_instance_id()
	var hit := _cached(key)
	if hit != null: return hit
	var has_any := false
	for s in source.get_surface_count():
		var sf := RenderingServer.mesh_get_surface(source.get_rid(), s)
		if not (sf.get("lods", []) as Array).is_empty():
			has_any = true
			break
	if has_any:
		source.set_meta("phone_lods", true)
		return source
	var im := ImporterMesh.new()
	for s in source.get_surface_count():
		im.add_surface(source.surface_get_primitive_type(s), source.surface_get_arrays(s), [], {}, source.surface_get_material(s), source.surface_get_name(s))
	im.generate_lods(normal_merge, 60.0, [])
	var out: ArrayMesh = im.get_mesh()
	_copy_meta(source, out)
	return _store(key, out)


## Strips coarse LOD levels from tiny building window-paper surfaces (typically
## 200-750 tris) whose importer LODs drop upper-floor panes and let sky shine
## through wooden lattice at phone distance or low adaptive rungs.
static func fix_paper_lods(source: ArrayMesh) -> ArrayMesh:
	if source == null: return source
	var need := false
	for s in source.get_surface_count():
		var mat := source.surface_get_material(s)
		var sname := source.surface_get_name(s)
		var is_paper := sname == "paper" or (mat != null and mat.resource_name.begins_with("paper"))
		if not is_paper: continue
		var sf := RenderingServer.mesh_get_surface(source.get_rid(), s)
		if not (sf.get("lods", []) as Array).is_empty():
			need = true
			break
	if not need: return source
	var out := ArrayMesh.new()
	out.resource_name = source.resource_name
	for s in source.get_surface_count():
		var mat := source.surface_get_material(s)
		var sname := source.surface_get_name(s)
		var is_paper := sname == "paper" or (mat != null and mat.resource_name.begins_with("paper"))
		var a := source.surface_get_arrays(s)
		var lods := {} if is_paper else surface_lods(source, s)
		out.add_surface_from_arrays(source.surface_get_primitive_type(s), a, [], lods)
		out.surface_set_material(s, mat)
		if sname != "": out.surface_set_name(s, sname)
	for mk: StringName in source.get_meta_list():
		out.set_meta(mk, source.get_meta(mk))
	return out


## Extracts the existing LOD dictionary (edge_length -> PackedInt32Array) for a surface.
static func surface_lods(mesh: ArrayMesh, s: int) -> Dictionary:
	var out := {}
	if mesh == null: return out
	var sf := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
	var vc: int = int(sf.get("vertex_count", 0))
	for l: Dictionary in sf.get("lods", []):
		out[float(l.edge_length)] = _decode_indices(l.index_data, vc)
	return out
