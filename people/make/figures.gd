extends SceneTree
## Gives clothes the shapes of different bodies, for the engine to blend: a
## garment is hung once, on one body, and these say where its points go for a
## fuller bust, a narrower waist, wider hips or more weight. pack.gd does it for
## new clothes; run this one for those already packed:
##   tools/godot.sh --headless --script res://people/make/figures.gd [-- dress_woman ...]
## A garment moves as one: its layers, belt and ties are carried by the same
## smooth field, so none comes through another. Arms are left alone (Stock
## widens shoulders by the skeleton) and it dies out at the collar and the hem,
## where neck, hands and feet of the same size as ever come out.
const ART := "res://art/people/meshes/"
const NAMES := ["bust", "waist", "hip", "full"]
## Never worn by anyone but Eli, or not clothes at all.
const PLAIN := ["dress_player", "dress_arms"]
const ARMS := ["UpperArm", "Forearm", "Hand", "Finger", "Sleeve", "Cuff"]


func _initialize() -> void:
	var facts: Dictionary = load("res://art/people/facts.res").get_meta("facts")
	var only := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at(ART):
		var item := file.get_basename()
		if not file.begins_with("dress_") or not file.ends_with(".res"): continue
		var level := int(item.right(1)) if item.right(2) in ["_1", "_2"] else 0
		var dress := item if level == 0 else item.left(-2)
		if level == 2 or dress in PLAIN or (not only.is_empty() and dress not in only): continue
		var old: ArrayMesh = load(ART + file)
		var made := fitted(old.surface_get_arrays(0), facts["rig_" + facts[dress].rig], facts[dress].rig, level == 0)
		ResourceSaver.save(made, ART + file, ResourceSaver.FLAG_COMPRESS)
		print(item, " ", FileAccess.get_file_as_bytes(ART + file).size() / 1024, " KB")
	quit()


static func bump(x: float, at: float, wide: float) -> float:
	return exp(-pow((x - at) / wide, 2.0))


## Where a point of the trunk goes, in the stand the clothes are hung in.
static func moved(p: Vector3, shape: int, her: bool) -> Vector3:
	var axis := -0.012 if her else 0.012
	var out := Vector3(p.x, 0.0, p.z - axis)
	match NAMES[shape]:
		"bust":
			if her:
				var side := bump(absf(p.x), 0.074, 0.062) + 0.35 * bump(p.x, 0.0, 0.05)
				var front := smoothstep(-0.01, 0.07, out.z)
				return p + Vector3(signf(p.x) * 0.004, -0.002, 0.026) * minf(side, 1.0) * front * bump(p.y, 1.268, 0.070)
			# A deep chest and a broad back.
			return p + Vector3(out.x * 0.07, 0.0, out.z * 0.13) * bump(p.y, 1.32, 0.14)
		"waist":
			var y := 1.135 if her else 1.09
			return p - Vector3(out.x * 0.15, 0.0, out.z * 0.10) * bump(p.y, y, 0.085 if her else 0.12)
		"hip":
			var y := 0.925 if her else 0.90
			# Below them the skirt falls from its widest line.
			return p + Vector3(out.x * 0.115, 0.0, out.z * (0.13 if p.z < axis else 0.05)) * bump(p.y, y, 0.105 if p.y > y else 0.36)
	# More flesh all round, most of it about the middle, and before rather than behind.
	var much := bump(p.y, 1.02 if her else 1.05, 0.19 if p.y > 1.02 else 0.30)
	return p + Vector3(out.x * 0.15, 0.0, out.z * (0.24 if p.z > axis else 0.13)) * much


static func fitted(a: Array, rig: Dictionary, sex: String, levels: bool) -> ArrayMesh:
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normal: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var joint: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weight: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var limb := {}
	for i in rig.names.size():
		for w: String in ARMS: if w in rig.names[i]: limb[i] = true
	var trunk := PackedFloat32Array()
	for i in at.size():
		var arm := 0.0
		for k in 4: if limb.has(joint[i * 4 + k]): arm += weight[i * 4 + k]
		trunk.append(1.0 - smoothstep(0.0, 0.7, arm))
	var blends: Array[Array] = []
	for s in NAMES.size():
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		var p2 := PackedVector3Array(); var n2 := PackedVector3Array()
		p2.resize(at.size()); n2.resize(at.size())
		for i in at.size():
			var p := at[i]; var n := normal[i]
			var q := moved(p, s, sex == "f")
			p2[i] = p.lerp(q, trunk[i]); n2[i] = n
			if q.distance_squared_to(p) < 1e-9: continue
			# The normal turns with the surface: follow two short steps along it.
			var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var v := n.cross(u)
			var m := (moved(p + u * 0.002, s, sex == "f") - q).cross(moved(p + v * 0.002, s, sex == "f") - q).normalized()
			if m.dot(n) > 0.2: n2[i] = n.lerp(m, trunk[i]).normalized()
		b[Mesh.ARRAY_VERTEX] = p2; b[Mesh.ARRAY_NORMAL] = n2
		blends.append(b)
	return with_shapes(a, NAMES, blends, levels)


## One surface with its shapes. They hold whole places and normals, not
## differences: the engine keeps normals as directions, so nothing can be small.
static func with_shapes(a: Array, names: Array, blends: Array[Array], levels: bool) -> ArrayMesh:
	var full := ImporterMesh.new()
	full.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	for s: String in names: full.add_blend_shape(s)
	full.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, blends)
	if levels: full.generate_lods(25.0, 60.0, [])
	return full.get_mesh()
