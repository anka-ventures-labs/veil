extends SceneTree
## Turns what settle.py wrote into meshes, skins and facts for the engine.
##   tools/godot.sh --headless --script res://people/make/pack.gd -- WORK/pack WORK/out [name ...]
## Each thing gets a near mesh with the engine's own distance levels inside,
## and two thinner ones (_1, _2) that person.gd joins into a single mesh.
const ART := "res://art/people/"
const Figures := preload("res://people/make/figures.gd")
const MID := {"dress": 3500, "head": 1100, "gear": 800, "hands": 360, "prop": 500}
const FAR := {"dress": 620, "head": 230, "gear": 220, "hands": 60, "prop": 110}

var _facts: Dictionary
## The points thin() kept last, by their old numbers.
var _order: PackedInt32Array

func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var from: String = args.pop_front()
	var out: String = args.pop_front()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ART + "meshes"))
	var facts := {}
	if ResourceLoader.exists(ART + "facts.res") and not args.is_empty(): facts = load(ART + "facts.res").get_meta("facts")
	for sex in ["m", "f"]:
		var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("rig_%s.json" % sex)))
		var skin := Skin.new()
		var rests := []
		for i in rig.names.size():
			skin.add_bind(i, frame(rig.inverse[i]))
			rests.append(frame(rig.local[i]))
		ResourceSaver.save(skin, ART + "meshes/skin_%s.res" % sex, ResourceSaver.FLAG_COMPRESS)
		facts["rig_" + sex] = {"names": PackedStringArray(rig.names), "parents": PackedInt32Array(rig.parents), "rests": rests}
	_facts = facts
	var total := 0
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".json"): continue
		var item := file.get_basename()
		if not args.is_empty() and item not in args: continue
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join(file)))
		if info.kind == "hair":
			total += strands(item, info, FileAccess.get_file_as_bytes(from.path_join(item + ".bin")))
			continue
		var made := pack(item, info, FileAccess.get_file_as_bytes(from.path_join(item + ".bin")))
		info.erase("arrays"); info.erase("bones"); info.erase("blends")
		facts[item] = info
		total += made[0]
		print("%s %d %d %d" % [item, made[0], made[1], made[2]])
	# Without fresh motions the ones already packed stay.
	if FileAccess.file_exists(out.get_base_dir().path_join("motion/hands.json")): motions(out.get_base_dir().path_join("motion"), facts)
	var keep := Resource.new()
	keep.set_meta("facts", facts)
	ResourceSaver.save(keep, ART + "facts.res", ResourceSaver.FLAG_COMPRESS)
	print("near triangles in all ", total)
	quit()

func frame(v: Array) -> Transform3D:
	return Transform3D(Vector3(v[0], v[4], v[8]), Vector3(v[1], v[5], v[9]), Vector3(v[2], v[6], v[10]), Vector3(v[3], v[7], v[11]))

func floats(info: Dictionary, blob: PackedByteArray, key: String) -> PackedFloat32Array:
	var a: Dictionary = info.arrays[key]
	var n := 1
	for s in a.shape: n *= int(s)
	return blob.slice(int(a.at), int(a.at) + n * 4).to_float32_array()

func ints(info: Dictionary, blob: PackedByteArray, key: String) -> PackedInt32Array:
	var a: Dictionary = info.arrays[key]
	var n := 1
	for s in a.shape: n *= int(s)
	return blob.slice(int(a.at), int(a.at) + n * 4).to_int32_array()

func pack(item: String, info: Dictionary, blob: PackedByteArray) -> Array:
	var kind: String = info.kind
	var at := floats(info, blob, "at")
	var normal := floats(info, blob, "normal")
	var uv := floats(info, blob, "uv")
	var color := floats(info, blob, "color")
	var index := ints(info, blob, "index")
	var n := at.size() / 3
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p3 := PackedVector3Array(); var n3 := PackedVector3Array(); var t2 := PackedVector2Array(); var s2 := PackedVector2Array(); var c4 := PackedColorArray()
	p3.resize(n); n3.resize(n); t2.resize(n); s2.resize(n); c4.resize(n)
	var second := floats(info, blob, "uv2" if info.arrays.has("uv2") else "far")
	for i in n:
		p3[i] = Vector3(at[i * 3], at[i * 3 + 1], at[i * 3 + 2])
		n3[i] = Vector3(normal[i * 3], normal[i * 3 + 1], normal[i * 3 + 2])
		t2[i] = Vector2(uv[i * 2], uv[i * 2 + 1])
		s2[i] = Vector2(second[i * 2], second[i * 2 + 1])
		# Hats have dyes of their own: slot 8 for the hat, 9 for its band.
		if kind == "gear":
			var code := int(s2[i].x + 0.5)
			if code % 16 == 0 and code / 16 != 16: s2[i].x = code + 8
			elif code % 16 == 2: s2[i].x = code + 7
		c4[i] = Color(color[i * 4], color[i * 4 + 1], color[i * 4 + 2], color[i * 4 + 3])
	a[Mesh.ARRAY_VERTEX] = p3; a[Mesh.ARRAY_NORMAL] = n3; a[Mesh.ARRAY_TEX_UV] = t2; a[Mesh.ARRAY_TEX_UV2] = s2; a[Mesh.ARRAY_COLOR] = c4
	if info.arrays.has("joint"):
		a[Mesh.ARRAY_BONES] = ints(info, blob, "joint")
		a[Mesh.ARRAY_WEIGHTS] = floats(info, blob, "weight")
	# The engine winds its faces clockwise.
	for i in range(0, index.size(), 3):
		var t := index[i]; index[i] = index[i + 1]; index[i + 1] = t
	if kind == "head" or kind == "hands":
		a[Mesh.ARRAY_TANGENT] = tangents(p3, n3, t2, index)
	var near := thin(a, index, int(info.get("near", 1 << 30)))
	var fits: bool = kind == "dress" and item not in Figures.PLAIN
	if fits: save(Figures.fitted(near, _facts["rig_" + info.rig], info.rig, true), item)
	else: save(Figures.with_shapes(near, info.get("blends", []), faces(info, blob, near, _order), true), item)
	var plain: Array = near.duplicate()
	plain[Mesh.ARRAY_TANGENT] = null
	if kind == "head" or kind == "hands":
		# Far off, skin is a material of the cloth sheet: 17, coloured from UV.
		plain[Mesh.ARRAY_TEX_UV] = near[Mesh.ARRAY_TEX_UV2]
		var code := PackedVector2Array(); code.resize(near[Mesh.ARRAY_VERTEX].size()); code.fill(Vector2(17 * 16, 0))
		plain[Mesh.ARRAY_TEX_UV2] = code
		var c := PackedColorArray()
		for v in near[Mesh.ARRAY_COLOR]: c.append(Color(v.r, 1.0, 0.0, 1.0))
		plain[Mesh.ARRAY_COLOR] = c
	var mid := thin(plain, plain[Mesh.ARRAY_INDEX], MID[kind])
	var far := thin(mid, mid[Mesh.ARRAY_INDEX], FAR[kind])
	for k in 2:
		var m := ArrayMesh.new()
		if fits and k == 0: m = Figures.fitted(mid, _facts["rig_" + info.rig], info.rig, false)
		else: m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, [mid, far][k])
		save(m, item + "_%d" % (k + 1))
	return [near[Mesh.ARRAY_INDEX].size() / 3, mid[Mesh.ARRAY_INDEX].size() / 3, far[Mesh.ARRAY_INDEX].size() / 3]

## How this head may differ (shape.py, SHAPES), for the points that are left.
func faces(info: Dictionary, blob: PackedByteArray, near: Array, order: PackedInt32Array) -> Array[Array]:
	var out: Array[Array] = []
	for label: String in info.get("blends", []):
		var by := floats(info, blob, "by_" + label)
		var turned := floats(info, blob, "turn_" + label)
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		var p: PackedVector3Array = near[Mesh.ARRAY_VERTEX].duplicate()
		var n: PackedVector3Array = near[Mesh.ARRAY_NORMAL].duplicate()
		for i in order.size():
			var k := order[i] * 3
			p[i] += Vector3(by[k], by[k + 1], by[k + 2])
			n[i] = (n[i] + Vector3(turned[k], turned[k + 1], turned[k + 2])).normalized()
		b[Mesh.ARRAY_VERTEX] = p; b[Mesh.ARRAY_NORMAL] = n
		if near[Mesh.ARRAY_TANGENT] != null: b[Mesh.ARRAY_TANGENT] = near[Mesh.ARRAY_TANGENT]
		out.append(b)
	return out

## Cards of hair keep their order, which is the order they are blended in, and
## have no far levels: person.gd shows them only near.
func strands(item: String, info: Dictionary, blob: PackedByteArray) -> int:
	var at := floats(info, blob, "at"); var normal := floats(info, blob, "normal"); var uv := floats(info, blob, "uv"); var second := floats(info, blob, "uv2"); var color := floats(info, blob, "color")
	var index := ints(info, blob, "index")
	var n := at.size() / 3
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p3 := PackedVector3Array(); var n3 := PackedVector3Array(); var t2 := PackedVector2Array(); var s2 := PackedVector2Array(); var c4 := PackedColorArray()
	for i in n:
		p3.append(Vector3(at[i * 3], at[i * 3 + 1], at[i * 3 + 2])); n3.append(Vector3(normal[i * 3], normal[i * 3 + 1], normal[i * 3 + 2]))
		t2.append(Vector2(uv[i * 2], uv[i * 2 + 1])); s2.append(Vector2(second[i * 2], second[i * 2 + 1]))
		c4.append(Color(color[i * 4], color[i * 4 + 1], color[i * 4 + 2], color[i * 4 + 3]))
	a[Mesh.ARRAY_VERTEX] = p3; a[Mesh.ARRAY_NORMAL] = n3; a[Mesh.ARRAY_TEX_UV] = t2; a[Mesh.ARRAY_TEX_UV2] = s2; a[Mesh.ARRAY_COLOR] = c4
	a[Mesh.ARRAY_BONES] = ints(info, blob, "joint"); a[Mesh.ARRAY_WEIGHTS] = floats(info, blob, "weight")
	a[Mesh.ARRAY_TANGENT] = tangents(p3, n3, t2, index)
	a[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	save(m, item)
	return index.size() / 3

func save(mesh: ArrayMesh, item: String) -> void:
	ResourceSaver.save(mesh, ART + "meshes/%s.res" % item, ResourceSaver.FLAG_COMPRESS)

## Fewer triangles, then only the points they use.
func thin(a: Array, index: PackedInt32Array, target: int) -> Array:
	if index.size() / 3 > target:
		var bare := []
		bare.resize(Mesh.ARRAY_MAX)
		bare[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]; bare[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]; bare[Mesh.ARRAY_INDEX] = index
		var best := index
		# A seam or a loose edge stops the thinning. Then points in one place
		# are taken as one, which costs a little of the picture along the seam.
		for weld in [false, true]:
			if best.size() / 3 <= target * 1.15: break
			if weld:
				var first := {}
				var same := PackedInt32Array()
				var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				for i in p.size():
					var k := Vector3i((p[i] * 20000.0).round())
					if not first.has(k): first[k] = i
					same.append(first[k])
				var joined := PackedInt32Array()
				for i in range(0, best.size(), 3):
					var x := same[best[i]]; var y := same[best[i + 1]]; var z := same[best[i + 2]]
					if x != y and y != z and x != z: joined.append_array([x, y, z])
				bare[Mesh.ARRAY_INDEX] = joined
			var st := SurfaceTool.new()
			st.create_from_arrays(bare)
			var less := st.generate_lod(1.0, target * 3)
			if less.size() > 0 and less.size() < best.size(): best = less
		index = best
		if index.size() / 3 > target * 1.2: index = fewer(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_TEX_UV2], index, target)
	var to := {}
	var order := PackedInt32Array()
	var fresh := PackedInt32Array()
	fresh.resize(index.size())
	for i in index.size():
		var v := index[i]
		if not to.has(v):
			to[v] = order.size(); order.append(v)
		fresh[i] = to[v]
	_order = order
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX: continue
		var wide := 4 if k in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS] else 1
		var column = a[k].duplicate()
		column.resize(order.size() * wide)
		for i in order.size():
			for j in wide: column[i * wide + j] = a[k][order[i] * wide + j]
		out[k] = column
	out[Mesh.ARRAY_INDEX] = fresh
	return out

## Leaves out the smallest pieces (studs, straps, ties) until few enough stay.
func fewer(p: PackedVector3Array, code: PackedVector2Array, index: PackedInt32Array, target: int) -> PackedInt32Array:
	var first := {}
	var head := []
	for i in p.size():
		var k := Vector3i((p[i] * 5000.0).round())
		if not first.has(k): first[k] = i
		head.append(first[k])
	var find := func(i: int) -> int:
		while head[i] != i: i = head[i]
		return i
	for i in range(0, index.size(), 3):
		var x: int = find.call(index[i])
		for j in [1, 2]:
			var y: int = find.call(index[i + j])
			if x != y: head[y] = x
	var pieces := {}
	for i in range(0, index.size(), 3):
		var k: int = find.call(index[i])
		if not pieces.has(k): pieces[k] = {"area": 0.0, "list": PackedInt32Array(), "shoe": int(code[index[i]].x) % 16 == 5}
		pieces[k].area += (p[index[i + 1]] - p[index[i]]).cross(p[index[i + 2]] - p[index[i]]).length() * 0.5
		pieces[k].list.append_array([index[i], index[i + 1], index[i + 2]])
	var order := pieces.values()
	order.sort_custom(func(u: Dictionary, v: Dictionary) -> bool: return u.area > v.area)
	var out := PackedInt32Array()
	for piece: Dictionary in order:
		if not out.is_empty() and (out.size() + piece.list.size()) / 3 > target * 1.2 and piece.area < (0.012 if piece.shoe else 0.03): continue
		out.append_array(piece.list)
	return out

func tangents(p: PackedVector3Array, n: PackedVector3Array, t: PackedVector2Array, index: PackedInt32Array) -> PackedFloat32Array:
	var st := SurfaceTool.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = t; a[Mesh.ARRAY_INDEX] = index
	st.create_from_arrays(a)
	st.generate_tangents()
	return st.commit_to_arrays()[Mesh.ARRAY_TANGENT]

## One library of motions for everyone. Turns only, but for the pelvis.
func motions(from: String, facts: Dictionary) -> void:
	var library := AnimationLibrary.new()
	var about := {}
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".json") or file == "hands.json": continue
		var item := file.get_basename()
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join(file)))
		var blob := FileAccess.get_file_as_bytes(from.path_join(item + ".bin"))
		var turn := floats(info, blob, "turn")
		var hip := floats(info, blob, "hip")
		var finger := floats(info, blob, "finger")
		var clip := Animation.new()
		clip.length = info.length
		clip.loop_mode = Animation.LOOP_LINEAR if info.loop else Animation.LOOP_NONE
		var wide: int = info.bones.size()
		var frames := turn.size() / 4 / wide
		var step: float = 1.0 / info.fps
		var t := clip.add_track(Animation.TYPE_POSITION_3D)
		clip.track_set_path(t, "Skeleton3D:Pelvis")
		for f in frames: clip.position_track_insert_key(t, f * step, Vector3(hip[f * 3], hip[f * 3 + 1], hip[f * 3 + 2]))
		for b in wide:
			t = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(t, "Skeleton3D:" + info.bones[b])
			for f in frames:
				var i := (f * wide + b) * 4
				clip.rotation_track_insert_key(t, f * step, Quaternion(turn[i], turn[i + 1], turn[i + 2], turn[i + 3]).normalized())
		for b in info.fingers.size():
			t = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(t, "Skeleton3D:" + info.fingers[b])
			clip.rotation_track_insert_key(t, 0.0, Quaternion(finger[b * 4], finger[b * 4 + 1], finger[b * 4 + 2], finger[b * 4 + 3]).normalized())
		clip.optimize(0.004, 0.003)
		library.add_animation(item, clip)
		var note := {"length": info.length, "loop": info.loop, "speed": info.speed, "climb": info.climb}
		for k in ["prop", "hand", "slide", "mouth"]:
			if info.has(k): note[k] = info[k]
		about[item] = note
	facts["motion"] = about
	var hands: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("hands.json")))
	for s in ["L", "R"]:
		var h: Dictionary = hands[s]
		for k in ["palm", "f", "thumb", "side"]: h[k] = Vector3(h[k][0], h[k][1], h[k][2])
		h.own = Basis(Vector3(h.own[0][0], h.own[1][0], h.own[2][0]), Vector3(h.own[0][1], h.own[1][1], h.own[2][1]), Vector3(h.own[0][2], h.own[1][2], h.own[2][2]))
	facts["hands"] = hands
	ResourceSaver.save(library, ART + "motion.res", ResourceSaver.FLAG_COMPRESS)
	print("motions ", about.size())
