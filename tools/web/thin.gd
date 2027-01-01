extends SceneTree
## Packs the building shapes of an imported COPY of the project for phones:
##   godot --headless --path COPY --script res://tools/web/thin.gd
## The same points, triangles and levels of detail in little more than half the
## graphics memory. Attributes take 24 bytes a point, not 40 (a position is then
## good to a 65,536th of the building, under a millimetre), and the second copy of
## every shape that only shadows are drawn from goes: they use the first one.

const DIR := "res://art/city/"


func _init() -> void:
	var before := 0
	var after := 0
	for file: String in DirAccess.get_files_at(DIR):
		if not file.ends_with(".glb"): continue
		var facts := ConfigFile.new()
		if facts.load(DIR + file + ".import") != OK: continue
		var path: String = facts.get_value("remap", "path", "")
		var root: Node = (load(path) as PackedScene).instantiate()
		for it: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
			var was := it.mesh as ArrayMesh
			before += _weight(was)
			if not _is_thin(was): it.mesh = _thin(was)
			after += _weight(it.mesh)
		var packed := PackedScene.new()
		if packed.pack(root) != OK or ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Could not write " + path)
			quit(1)
			return
		root.free()
	print("thin.gd: buildings %d MB, now %d MB" % [before >> 20, after >> 20])
	quit()


## A copy that was kept from the last build.
func _is_thin(mesh: ArrayMesh) -> bool:
	return mesh.shadow_mesh == null and range(mesh.get_surface_count()).all(func(s: int) -> bool: return mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES != 0)


func _thin(was: ArrayMesh) -> ArrayMesh:
	var made := ArrayMesh.new()
	made.resource_name = was.resource_name
	for s in was.get_surface_count():
		var arrays := was.surface_get_arrays(s)
		var flags := was.surface_get_format(s) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		# Only shapes with both have a packed form.
		if arrays[Mesh.ARRAY_NORMAL] != null and arrays[Mesh.ARRAY_TANGENT] != null: flags |= Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		var lods := {}
		var facts := RenderingServer.mesh_get_surface(was.get_rid(), s)
		for level: Dictionary in facts.get("lods", []):
			lods[level.edge_length] = _numbers(level.index_data, facts.vertex_count)
		made.add_surface_from_arrays(was.surface_get_primitive_type(s), arrays, [], lods, flags)
		made.surface_set_name(s, was.surface_get_name(s))
		made.surface_set_material(s, was.surface_get_material(s))
	if made.get_aabb().size.distance_to(was.get_aabb().size) > 0.01: push_error("A shape changed its size: " + was.resource_name)
	return made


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
