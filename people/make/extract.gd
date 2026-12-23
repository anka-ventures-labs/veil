extends SceneTree
## Reads FBX or BVH-free sources with Godot's own importer and writes plain
## numbers for numpy: one .json that lists arrays and one .bin that holds them.
##   tools/godot.sh --headless --script res://people/make/extract.gd -- IN_DIR OUT_DIR [name ...]
## Everything is in metres, Y up, in the space of the scene root.
var at := 0
var file: FileAccess
var arrays := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at(args[0]):
		if f.get_extension().to_lower() != "fbx": continue
		var id := f.get_basename().replace(".max", "")
		if args.size() > 2 and not id in args.slice(2): continue
		read(args[0].path_join(f), args[1].path_join(id))
	quit()


func put(id: String, data, shape: Array, kind := "f4") -> void:
	var bytes: PackedByteArray = data.to_byte_array()
	arrays[id] = {"at": at, "shape": shape, "kind": kind}
	file.store_buffer(bytes)
	at += bytes.size()


func flat(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z]


func to_root(n: Node) -> Transform3D:
	var t := Transform3D()
	while n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func read(from: String, to: String) -> void:
	var doc := FBXDocument.new()
	var state := FBXState.new()
	var err := doc.append_from_file(from, state, 0)
	if err != OK:
		printerr("cannot read ", from)
		return
	var scene := doc.generate_scene(state, 30.0, false, false)
	root.add_child(scene)
	file = FileAccess.open(to + ".bin", FileAccess.WRITE)
	at = 0
	arrays = {}
	var out := {"parts": [], "clips": []}
	var rig: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0] if scene.find_children("*", "Skeleton3D", true, false) else null
	if rig:
		var names := []
		var parents := []
		var rest := PackedFloat32Array()
		for b in rig.get_bone_count():
			names.append(String(rig.get_bone_name(b)))
			parents.append(rig.get_bone_parent(b))
			rest.append_array(PackedFloat32Array(flat(rig.get_bone_rest(b))))
		out.bones = names
		out.parents = parents
		out.rig = flat(to_root(rig))
		put("rest", rest, [names.size(), 3, 4])
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s)
			var id := "%s/%d" % [m.name, s]
			var n: int = a[Mesh.ARRAY_VERTEX].size()
			var part := {"id": id, "node": String(m.name), "material": String(m.mesh.surface_get_material(s).resource_name) if m.mesh.surface_get_material(s) else "", "to_root": flat(to_root(m)), "vertices": n}
			put(id + "/at", a[Mesh.ARRAY_VERTEX], [n, 3])
			put(id + "/normal", a[Mesh.ARRAY_NORMAL], [n, 3])
			if a[Mesh.ARRAY_TEX_UV]: put(id + "/uv", a[Mesh.ARRAY_TEX_UV], [n, 2])
			put(id + "/index", a[Mesh.ARRAY_INDEX], [a[Mesh.ARRAY_INDEX].size() / 3, 3], "i4")
			if a[Mesh.ARRAY_BONES]:
				var per: int = a[Mesh.ARRAY_BONES].size() / n
				put(id + "/bones", PackedInt32Array(a[Mesh.ARRAY_BONES]), [n, per], "i4")
				put(id + "/weights", PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS]), [n, per])
			if m.skin:
				var binds := PackedFloat32Array()
				var to_bone := []
				for i in m.skin.get_bind_count():
					binds.append_array(PackedFloat32Array(flat(m.skin.get_bind_pose(i))))
					var name_ := String(m.skin.get_bind_name(i))
					to_bone.append(rig.find_bone(name_) if name_ else m.skin.get_bind_bone(i))
				part.binds = to_bone
				put(id + "/bind", binds, [to_bone.size(), 3, 4])
			if m.mesh is ArrayMesh and m.mesh.get_blend_shape_count(): part.shapes = m.mesh.get_blend_shape_count()
			out.parts.append(part)
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0] if scene.find_children("*", "AnimationPlayer", true, false) else null
	if player and rig:
		for clip in player.get_animation_list():
			var anim := player.get_animation(clip)
			var frames := int(roundf(anim.length * 30.0)) + 1
			var pose := PackedFloat32Array()
			player.play(clip)
			for f in frames:
				player.seek(minf(f / 30.0, anim.length), true)
				for b in rig.get_bone_count(): pose.append_array(PackedFloat32Array(flat(rig.get_bone_pose(b))))
			var id := "clip/" + String(clip)
			put(id, pose, [frames, rig.get_bone_count(), 3, 4])
			out.clips.append({"name": String(clip), "id": id, "frames": frames})
	out.arrays = arrays
	file.close()
	var text := FileAccess.open(to + ".json", FileAccess.WRITE)
	text.store_string(JSON.stringify(out))
	text.close()
	print(to.get_file(), " bones ", out.get("bones", []).size(), " parts ", out.parts.map(func(p): return [p.id, p.material, p.vertices, p.get("shapes", 0)]), " clips ", out.clips)
	scene.free()
