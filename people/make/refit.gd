extends SceneTree
## Alters clothes that are already packed, by moving points and what they hang
## from. pack.gd and figures.gd come first; this one last:
##   tools/godot.sh --headless --script res://people/make/refit.gd
##
## dress_rider_f   The trousers under the riding coat go with its four panels
##                 down to a hand above its hem, and lie a little inside them. On
##                 the legs alone both thighs came through the front of the coat
##                 in every lunge, since cloth lags behind the leg.
## dress_master    dress_emperor with its sleeves taken in to the forearm and
##                 bound at the wrist, for the men who fight in that robe. The
##                 hanging ones stood round the fists like boards and hid the
##                 face behind a raised guard.
const Figures := preload("res://people/make/figures.gd")
const Tailor := preload("res://people/v25/tailor.gd")
const ART := "res://art/people/meshes/"
const DONE := "refit"


func _initialize() -> void:
	var facts: Dictionary = load("res://art/people/facts.res").get_meta("facts")
	for level: String in ["", "_1", "_2"]:
		_alter("dress_rider_f" + level, "dress_rider_f" + level, facts.rig_f, "f", _under_coat)
		_alter("dress_emperor" + level, "dress_master" + level, facts.rig_m, "m", _bound_sleeves)
	quit()


func _alter(from: String, to: String, rig: Dictionary, sex: String, how: Callable) -> void:
	var old: ArrayMesh = ResourceLoader.load(ART + from + ".res", "", ResourceLoader.CACHE_MODE_IGNORE)
	if old.has_meta(DONE): return print(from, " is done")
	var a := old.surface_get_arrays(0)
	var bind: Skin = load(ART + "skin_%s.res" % sex)
	var at := {}
	var id := {}
	for i in rig.names.size():
		id[rig.names[i]] = i
	for i in bind.get_bind_count():
		var bone := bind.get_bind_bone(i)
		var name_: String = rig.names[bone] if bone >= 0 else String(bind.get_bind_name(i))
		at[name_] = bind.get_bind_pose(i).affine_inverse().origin
	how.call(a, at, id)
	var made: ArrayMesh
	if to.ends_with("_2"):
		made = ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	else: made = Figures.fitted(a, rig, sex, not to.ends_with("_1"))
	made.set_meta(DONE, true)
	ResourceSaver.save(made, ART + to + ".res", ResourceSaver.FLAG_COMPRESS)
	print(to, " ", FileAccess.get_file_as_bytes(ART + to + ".res").size() / 1024, " KB")


## Four hangers to a point, the heaviest first and one in all.
static func _hang(ids: PackedInt32Array, w: PackedFloat32Array, i: int, on: Dictionary) -> void:
	var order := on.keys()
	order.sort_custom(func(x: int, y: int) -> bool: return on[x] > on[y])
	var whole := 0.0
	for j in 4: whole += float(on[order[j]]) if j < order.size() else 0.0
	for j in 4:
		ids[i * 4 + j] = order[j] if j < order.size() else 0
		w[i * 4 + j] = float(on[order[j]]) / whole if j < order.size() else 0.0


static func _under_coat(a: Array, bone: Dictionary, id: Dictionary) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var dye: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var hip: float = bone["L Thigh"].y
	var knee: float = bone["L Calf"].y
	for i in v.size():
		if roundi(dye[i].x) != 20: continue
		var p := v[i]
		var share := smoothstep(knee - 0.15, knee - 0.05, p.y)
		if share <= 0.0: continue
		# As wardrobe.py's `skirt` hangs the coat itself.
		var s := smoothstep(-(hip + 0.08), -(hip - 0.13), -p.y)
		var k := smoothstep(-(knee + 0.09), -(knee - 0.09), -p.y)
		var left := smoothstep(-0.10, 0.10, p.x)
		var front := smoothstep(-0.10, 0.09, p.z)
		var on := {id["Pelvis"]: (1.0 - s) * share}
		for j in 4: on[ids[i * 4 + j]] = on.get(ids[i * 4 + j], 0.0) + w[i * 4 + j] * (1.0 - share)
		for side: Array in [["L", left], ["R", 1.0 - left]]:
			for face: Array in [["F", front], ["B", 1.0 - front]]:
				var much: float = s * share * side[1] * face[1]
				for part: Array in [["Skirt ", 1.0 - k], ["Hem ", k]]:
					var b: int = id[part[0] + side[0] + face[0]]
					on[b] = on.get(b, 0.0) + much * part[1]
		_hang(ids, w, i, on)
		var axis := Vector3(signf(p.x) * absf(bone["L Thigh"].x), p.y, 0.0)
		v[i] = axis + (p - axis) * (1.0 - 0.16 * share)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_BONES] = ids
	a[Mesh.ARRAY_WEIGHTS] = w


static func _bound_sleeves(a: Array, bone: Dictionary, id: Dictionary) -> void:
	for s: String in ["L", "R"]:
		Tailor.gather(a, bone[s + " Forearm"], bone[s + " Hand"], [id[s + " UpperArm"], id[s + " Forearm"], id["Sleeve " + s], id["Cuff " + s]])
