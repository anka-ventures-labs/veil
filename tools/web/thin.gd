extends SceneTree
## Packs the building shapes of an imported COPY of the project for phones:
##   godot --headless --path COPY --script res://tools/web/thin.gd
## The same points, triangles and levels of detail in little more than half the
## graphics memory. Attributes take 24 bytes a point, not 40 (a position is then
## good to a 65,536th of the building, under a millimetre), and the second copy of
## every shape that only shadows are drawn from goes: they use the first one.

const DIR := "res://art/city/"
const PhoneMesh := preload("res://people/phone_mesh.gd")
const THIN_VERSION := 2


func _init() -> void:
	# Else the pictures inside a shape are gone when it is written again.
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	var before := 0
	var after := 0
	var roof_verts := 0
	for file: String in DirAccess.get_files_at(DIR):
		if not file.ends_with(".glb"): continue
		var facts := ConfigFile.new()
		if facts.load(DIR + file + ".import") != OK: continue
		var path: String = facts.get_value("remap", "path", "")
		var root: Node = (load(path) as PackedScene).instantiate()
		for it: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
			var was := it.mesh as ArrayMesh
			before += _weight(was)
			if not _is_thin(was) or _has_gone_levels(was):
				var res := _thin(was, file)
				it.mesh = res.mesh
				roof_verts += int(res.painted)
			after += _weight(it.mesh)
		var packed := PackedScene.new()
		if packed.pack(root) != OK or ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Could not write " + path)
			quit(1)
			return
		root.free()
	print("thin.gd: buildings %d MB, now %d MB (painted %d roof-backing verts)" % [before >> 20, after >> 20, roof_verts])
	_thin_phone_meshes()
	quit()


## Pre-bakes phone LODs and lighter performer/groom/hills/tree meshes into the
## phone export copy so the phone loads less geometry and skips runtime baking.
func _thin_phone_meshes() -> void:
	var saved := 0
	var count := 0
	for dir_path: String in ["res://people/v25/", "res://people/v32/", "res://art/nature/", "res://art/hills/"]:
		var files := DirAccess.get_files_at(dir_path)
		for file: String in files:
			if not file.ends_with(".res"): continue
			var path := dir_path + file
			var kind := ""
			if dir_path == "res://people/v25/":
				if file.ends_with("_body.res"): kind = "body"
				elif file.ends_with("_face.res"): kind = "face"
			elif path == "res://people/v32/lead_groom.res":
				kind = "groom"
			elif dir_path == "res://art/nature/" and file.ends_with("_mid.res"):
				kind = "static_lod"
			elif path == "res://art/hills/hills.res":
				kind = "hills"
			if kind == "": continue
			var res := load(path)
			if not (res is ArrayMesh): continue
			var m := res as ArrayMesh
			if m.get_meta("phone_lods", false): continue
			var w_before := _weight(m)
			var out: ArrayMesh
			match kind:
				"body": out = PhoneMesh.performer(m, false)
				"face": out = PhoneMesh.performer(m, true)
				"groom": out = PhoneMesh.thin_groom(m)
				"hills": out = PhoneMesh.simplify_static(m, 1500)
				"static_lod": out = PhoneMesh.add_static_lods(m)
			if out == null or out == m: continue
			if ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS) != OK:
				push_error("Could not write " + path)
				quit(1)
				return
			var lost := _lost_picture(m, ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh)
			if lost != "":
				push_error("%s lost its picture: %s" % [path, lost])
				quit(1)
				return
			saved += maxi(0, w_before - _weight(out))
			count += 1
	print("thin.gd: pre-baked %d phone meshes (saved %d MB GPU mesh data)" % [count, saved >> 20])


## The name of a picture that the written shape no longer has as it was.
func _lost_picture(was: ArrayMesh, now: ArrayMesh) -> String:
	var had := _pictures(was)
	var has := _pictures(now)
	for id: String in had:
		if had[id] == 0: return id + " (empty before it was written)"
		if has.get(id, 0) != had[id]: return id
	return ""


## Bytes of every picture in the materials of a shape.
func _pictures(mesh: ArrayMesh) -> Dictionary:
	var out := {}
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s)
		if m == null: continue
		for p: Dictionary in m.get_property_list():
			var v: Variant = m.get(p.name)
			if not v is Texture2D: continue
			var id := "%s %s" % [mesh.surface_get_name(s), p.name]
			if v is PortableCompressedTexture2D: out[id] = (v.get("_data") as PackedByteArray).size()
			else: out[id] = v.get_width() * v.get_height()
	return out


func _has_gone_levels(mesh: ArrayMesh) -> bool:
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if not _gone_levels(RenderingServer.mesh_get_surface(mesh.get_rid(), s), arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX], mesh.surface_get_name(s)).is_empty(): return true
	return false


## Levels of detail so coarse that one sees through most of a side: a stall or
## a shelter then goes out like a lamp some sixty metres off.
func _gone_levels(facts: Dictionary, points: PackedVector3Array, index: PackedInt32Array, called: String) -> Dictionary:
	var gone := {}
	var box: AABB = facts.aabb
	# The solid is never drawn.
	if called == "solid" or box.size.length() < 4.0 or facts.get("lods", []).is_empty(): return gone
	var whole := _seen(points, index, box)
	for level: Dictionary in facts.lods:
		var now := _seen(points, _numbers(level.index_data, facts.vertex_count), box)
		for side in SIDES.size():
			var had := 0
			var lost := 0
			for i in range(side * RAYS * RAYS, (side + 1) * RAYS * RAYS):
				if whole[i] == INF: continue
				had += 1
				if now[i] > whole[i] + 1.0: lost += 1
			if had > 40 and lost > had * 0.45: gone[level.edge_length] = true
	return gone


const RAYS := 20
const SIDES: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN]


## How far a look from each side and from above goes before it meets a front.
func _seen(points: PackedVector3Array, index: PackedInt32Array, box: AABB) -> PackedFloat32Array:
	var faces := PackedVector3Array()
	faces.resize(index.size())
	for i in index.size(): faces[i] = points[index[i]]
	var shape := TriangleMesh.new()
	shape.create_from_faces(faces)
	var out := PackedFloat32Array()
	var middle := box.get_center()
	var half := box.size * 0.5
	for way in SIDES:
		var u := 0 if way.x == 0.0 else 1
		var v := 2 if way.z == 0.0 else 1
		for i in RAYS:
			for j in RAYS:
				var from := middle - way * (half.length() + 1.0)
				from[u] = middle[u] + half[u] * ((2.0 * i + 1.0) / RAYS - 1.0)
				from[v] = middle[v] + half[v] * ((2.0 * j + 1.0) / RAYS - 1.0)
				var far := INF
				for k in 6:
					var hit := shape.intersect_ray(from, way)
					if hit.is_empty(): break
					var t: int = hit.face_index * 3
					if (faces[t + 2] - faces[t]).cross(faces[t + 1] - faces[t]).dot(way) < 0.0:
						far = (hit.position - middle).dot(way)
						break
					from = hit.position + way * 0.01
				out.append(far)
	return out


## A copy that was kept from the last build.
func _is_thin(mesh: ArrayMesh) -> bool:
	return int(mesh.get_meta("thin_v", 0)) >= THIN_VERSION and mesh.shadow_mesh == null and range(mesh.get_surface_count()).all(func(s: int) -> bool: return mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES != 0)


## Repaints the upward-facing PLANKS light-blocker sheet 3 cm under roof tiles
## with the covering tile's UV2 material slice and sunlit vertex colour.
## Invisible at LOD 0 (buried under tiles); keeps roofs tile-coloured at coarse
## LODs when the curved tiles simplify away, at zero extra triangles.
func _paint_roof_backing(arrays: Array) -> int:
	if arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_NORMAL] == null or arrays[Mesh.ARRAY_TEX_UV2] == null or arrays[Mesh.ARRAY_COLOR] == null or arrays[Mesh.ARRAY_INDEX] == null:
		return 0
	var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv2: PackedVector2Array = (arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).duplicate()
	var col: PackedColorArray = (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	var idx0: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if uv2.is_empty() or col.is_empty() or idx0.is_empty(): return 0
	var has_planks := false
	var has_tiles := false
	for v in pts.size():
		var sl := roundi(uv2[v].x)
		if sl == 5 and nrm[v].y > 0.5: has_planks = true
		elif sl == 6 or (sl == 1 and uv2[v].y >= 0.45): has_tiles = true
		if has_planks and has_tiles: break
	if not (has_planks and has_tiles): return 0
	var faces := PackedVector3Array()
	faces.resize(idx0.size())
	for i in idx0.size(): faces[i] = pts[idx0[i]]
	var shape := TriangleMesh.new()
	shape.create_from_faces(faces)
	var painted := PackedByteArray()
	painted.resize(pts.size())
	var count := 0
	for v in pts.size():
		if roundi(uv2[v].x) != 5 or nrm[v].y < 0.5: continue
		var hit: Dictionary = shape.intersect_ray(pts[v] + Vector3.UP * 0.005, Vector3.UP)
		if hit.is_empty():
			hit = shape.intersect_ray(pts[v] + nrm[v] * 0.005, nrm[v])
		if hit.is_empty(): continue
		var hp: Vector3 = hit.position
		var d: float = hp.distance_to(pts[v])
		if d < 0.008 or d > 0.22: continue
		var tv := idx0[int(hit.face_index) * 3]
		var tsl := roundi(uv2[tv].x)
		if not (tsl == 6 or (tsl == 1 and uv2[tv].y >= 0.45)): continue
		uv2[v] = uv2[tv]
		col[v] = col[tv]
		painted[v] = 1
		count += 1
	if count == 0: return 0
	for _pass in 8:
		var added := 0
		for k in range(0, idx0.size(), 3):
			var a := idx0[k]
			var b := idx0[k + 1]
			var c := idx0[k + 2]
			var src := a if painted[a] else (b if painted[b] else (c if painted[c] else -1))
			if src < 0: continue
			for u: int in [a, b, c]:
				if painted[u] == 0 and roundi(uv2[u].x) == 5 and nrm[u].y >= 0.5:
					uv2[u] = uv2[src]
					col[u] = col[src]
					painted[u] = 1
					added += 1
					count += 1
		if added == 0: break
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = col
	return count


## Thin market stall poles cover too little area for a side-ray percentage check
## to catch, so cap coarse LODs where their corner awning poles collapse.
func _max_edge(file: String) -> float:
	match file:
		"stall_a.glb": return 0.08
		"stall_b.glb": return 0.10
		"stall_c.glb": return 0.0
	return INF


func _thin(was: ArrayMesh, file: String = "") -> Dictionary:
	var made := ArrayMesh.new()
	made.resource_name = was.resource_name
	var painted := 0
	var max_edge := _max_edge(file)
	for s in was.get_surface_count():
		var arrays := was.surface_get_arrays(s)
		var flags := was.surface_get_format(s) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		# Only shapes with both have a packed form.
		if arrays[Mesh.ARRAY_NORMAL] != null and arrays[Mesh.ARRAY_TANGENT] != null: flags |= Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		var lods := {}
		var mat := was.surface_get_material(s)
		var sname := was.surface_get_name(s)
		var is_paper := sname == "paper" or (mat != null and mat.resource_name.begins_with("paper"))
		if not is_paper and sname != "solid":
			painted += _paint_roof_backing(arrays)
		if not is_paper:
			var facts := RenderingServer.mesh_get_surface(was.get_rid(), s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var gone := _gone_levels(facts, points, arrays[Mesh.ARRAY_INDEX], sname)
			for level: Dictionary in facts.get("lods", []):
				if gone.has(level.edge_length): continue
				if sname != "solid" and float(level.edge_length) >= max_edge: continue
				lods[level.edge_length] = _numbers(level.index_data, facts.vertex_count)
		made.add_surface_from_arrays(was.surface_get_primitive_type(s), arrays, [], lods, flags)
		made.surface_set_name(s, was.surface_get_name(s))
		made.surface_set_material(s, was.surface_get_material(s))
	if made.get_aabb().size.distance_to(was.get_aabb().size) > 0.01: push_error("A shape changed its size: " + was.resource_name)
	made.set_meta("thin_v", THIN_VERSION)
	return {"mesh": made, "painted": painted}


## Up to 65,536 points the engine keeps the numbers in two bytes.
func _numbers(raw: PackedByteArray, points: int) -> PackedInt32Array:
	if points > 65536: return raw.to_int32_array()
	var out := PackedInt32Array()
	out.resize(raw.size() / 2)
	for i in out.size(): out[i] = raw.decode_u16(i * 2)
	return out


func _weight(mesh: ArrayMesh) -> int:
	var sum := 0
	for m: ArrayMesh in [mesh, mesh.shadow_mesh]:
		if m == null: continue
		for s in m.get_surface_count():
			var facts := RenderingServer.mesh_get_surface(m.get_rid(), s)
			sum += facts.vertex_data.size() + facts.get("attribute_data", PackedByteArray()).size() + facts.index_data.size()
			for level: Dictionary in facts.get("lods", []): sum += level.index_data.size()
	return sum
