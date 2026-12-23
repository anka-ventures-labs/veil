extends SceneTree
## Turns the raw arrays of props/make/mesh.py into .res meshes with levels
## of detail, and empties the queue.
##   tools/godot.sh --headless --script res://props/make/bake.gd

const QUEUE := "res://art/.src/bake"
const SLOT := {"vertex": Mesh.ARRAY_VERTEX, "normal": Mesh.ARRAY_NORMAL, "tangent": Mesh.ARRAY_TANGENT, "uv": Mesh.ARRAY_TEX_UV,
	"uv2": Mesh.ARRAY_TEX_UV2, "color": Mesh.ARRAY_COLOR, "custom0": Mesh.ARRAY_CUSTOM0, "index": Mesh.ARRAY_INDEX}

func _init() -> void:
	var report := {}
	for file in DirAccess.get_files_at(QUEUE):
		if not file.ends_with(".json"): continue
		var path := QUEUE + "/" + file
		var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var bytes := FileAccess.get_file_as_bytes(path.trim_suffix(".json") + ".bin")
		report[head.name] = _bake(head, bytes)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path.trim_suffix(".json") + ".bin"))
	var out := FileAccess.open("res://art/.src/baked.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(report, " "))
	print("baked ", report.size())
	quit()

func _arrays(row: Dictionary, bytes: PackedByteArray) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for key in row.arrays:
		var at: Array = row.arrays[key]
		var part := bytes.slice(int(at[0]), int(at[0]) + int(at[1]) * 4)
		if key == "index":
			arrays[Mesh.ARRAY_INDEX] = part.to_int32_array()
		elif key == "vertex" or key == "normal":
			arrays[SLOT[key]] = part.to_vector3_array()
		elif key == "uv" or key == "uv2":
			arrays[SLOT[key]] = part.to_vector2_array()
		elif key == "color":
			arrays[SLOT[key]] = part.to_color_array()
		else:
			arrays[SLOT[key]] = part.to_float32_array()
	return arrays

## Keeps only the vertices an index list uses.
func _compact(arrays: Array, index: PackedInt32Array) -> Array:
	var seen := {}
	var order := PackedInt32Array()
	var fresh := PackedInt32Array()
	fresh.resize(index.size())
	for i in index.size():
		var v := index[i]
		if not seen.has(v):
			seen[v] = order.size()
			order.append(v)
		fresh[i] = seen[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_INDEX] = fresh
	for slot in Mesh.ARRAY_MAX:
		if slot == Mesh.ARRAY_INDEX or arrays[slot] == null: continue
		var from: Variant = arrays[slot]
		var to: Variant = from.duplicate()
		var wide: int = from.size() / arrays[Mesh.ARRAY_VERTEX].size()
		to.resize(order.size() * wide)
		for i in order.size():
			for k in wide: to[i * wide + k] = from[order[i] * wide + k]
		out[slot] = to
	return out

func _bake(head: Dictionary, bytes: PackedByteArray) -> Dictionary:
	var made := ImporterMesh.new()
	var custom := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var triangles := 0
	for row in head.surfaces:
		var arrays := _arrays(row, bytes)
		var target := int(row.target)
		if target > 0 and arrays[Mesh.ARRAY_INDEX].size() / 3 > target:
			var rough := ImporterMesh.new()
			rough.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
			rough.generate_lods(60.0, 25.0, [])
			var chosen: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for l in rough.get_surface_lod_count(0):
				if chosen.size() / 3 <= target * 1.15: break
				chosen = rough.get_surface_lod_indices(0, l)
			arrays = _compact(arrays, chosen)
		if arrays[Mesh.ARRAY_TANGENT] == null and arrays[Mesh.ARRAY_TEX_UV] != null and not head.get("flat", false):
			var keep: Variant = arrays[Mesh.ARRAY_CUSTOM0]
			var tool := SurfaceTool.new()
			arrays[Mesh.ARRAY_CUSTOM0] = null
			if keep == null:
				tool.create_from_arrays(arrays)
				tool.generate_tangents()
				arrays = tool.commit_to_arrays()
			else:
				arrays[Mesh.ARRAY_CUSTOM0] = keep
		var flags := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if head.get("compress", true) else 0
		if arrays[Mesh.ARRAY_CUSTOM0] != null: flags |= custom
		made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, row.name, flags)
		triangles += arrays[Mesh.ARRAY_INDEX].size() / 3
	if head.get("lods", true): made.generate_lods(60.0, 25.0, [])
	var mesh := made.get_mesh()
	mesh.resource_name = head.name
	var folder := "res://art/%s" % head.out
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var path := "%s/%s.res" % [folder, head.name]
	var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK: push_error("%s: %s" % [path, error_string(err)])
	var box := mesh.get_aabb()
	var lods := []
	for s in made.get_surface_count():
		var row := []
		for l in made.get_surface_lod_count(s): row.append(made.get_surface_lod_indices(s, l).size() / 3)
		lods.append(row)
	return {"triangles": triangles, "size": [box.size.x, box.size.y, box.size.z], "low": [box.position.x, box.position.y, box.position.z], "surfaces": mesh.get_surface_count(), "lods": lods}
