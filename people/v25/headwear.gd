extends RefCounted

# Refit the cap and combed hair to the V25 crown in bind space. Keep the
# ribbons, hairpins, cloth palette, skin weights and material channels.
static var fitted := {}

static func mesh_for(id: String, source: ArrayMesh) -> ArrayMesh:
	if fitted.has(id): return fitted[id]
	var result := ArrayMesh.new()
	for s in source.get_surface_count():
		var arr := source.surface_get_arrays(s)
		var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in points.size():
			var p := points[i]
			var fore := smoothstep(.008, .082, p.z)
			var back := 1.0 - smoothstep(-.066, -.012, p.z)
			var crown := 1.0 - smoothstep(1.777, 1.819, p.y)
			var low := 1.0 - smoothstep(1.66, 1.744, p.y)
			var bare := id == "gear_topknot"
			p.z += (fore * (.033 if bare else .014) - back * .009) * crown
			p.x *= 1.0 + crown * (.048 if bare else .029)
			p.y -= .034 * low * back
			p.y += .004 * smoothstep(1.75, 1.79, p.y)
			if bare: p.y -= .012 * fore * crown
			points[i] = p
		arr[Mesh.ARRAY_VERTEX] = points
		var lods: Dictionary = preload("res://people/phone_mesh.gd").surface_lods(source, s) if preload("res://game/mobile.gd").on() else {}
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	fitted[id] = result
	return result


# The women's period combs and their strand cards share the same crown.
# Expand both over the Atum skull without moving the pins at the back.
# `low` brings the hairline over the brow down to where the performer's own was.
static func crown(source: ArrayMesh, style: String, low := false) -> ArrayMesh:
	var key := [source, style, low]
	if fitted.has(key): return fitted[key]
	var result := ArrayMesh.new()
	for s in source.get_surface_count():
		var arr := source.surface_get_arrays(s)
		var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in points.size():
			var p := points[i]
			var top := smoothstep(1.585, 1.665, p.y) * (1.0 - smoothstep(1.744, 1.795, p.y))
			var front := smoothstep(-.099, -.008, p.z)
			p.z += top * front * (.024 if style == "gear_f_low" else .014)
			p.y += top * (.012 if style == "gear_f_low" else .008)
			p.x *= 1.0 + .065 * top
			if low:
				var rim := smoothstep(.0, .03, p.z) * (1.0 - smoothstep(1.712, 1.745, p.y)) * (1.0 - smoothstep(.038, .064, absf(p.x)))
				p += Vector3(0, -.019, .013) * rim
			points[i] = p
		arr[Mesh.ARRAY_VERTEX] = points
		var lods: Dictionary = preload("res://people/phone_mesh.gd").surface_lods(source, s) if preload("res://game/mobile.gd").on() else {}
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	fitted[key] = result
	return result


# What shows of a man's own hair under a headcloth: clipped short over the
# nape, round the ears and down to the sideburns. Grown out of his own scalp,
# in the frame of the Head bone, and sunk into it along the hairline and again
# where the cloth is wound. `whole`: there is no cloth but a comb, which leaves
# the back of the crown open when the head turns; then it goes on over the top.
static func nape(head: ArrayMesh, local: Transform3D, tones: Array = [], sideburns := true, whole := false) -> ArrayMesh:
	var key := [head, "nape"]
	if fitted.has(key): return fitted[key]
	var arr := head.surface_get_arrays(0)
	var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var tris: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var dark := Color(tones[0] if tones else "1d1612")
	var light := Color(tones[1] if tones else "3f2e24")
	# The face indices are dense. A direct remap avoids hashing each corner
	# of the whole head when a new practice partner steps into the ring.
	var added := PackedInt32Array()
	added.resize(points.size())
	added.fill(-1)
	var out := PackedVector3Array()
	var out_n := PackedVector3Array()
	var dyes := PackedColorArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	for i in points.size():
		var v := local * points[i]
		if v.y < -.01 or v.y > .158 and not whole: continue
		var behind := 1.0 - smoothstep(-.034, .006, v.z)
		# Low on the nape, up over the ear, down again before it.
		var border := lerpf(.096, .020, behind) + .044 * smoothstep(.046, .079, v.z)
		if sideburns: border -= .034 * (1.0 - smoothstep(.006, .021, absf(v.z - .040)))
		border += .003 * sin(v.x * 310.0) + rng.randf_range(-.002, .002)
		var above := v.y - border
		if above < -.012: continue
		var normal: Vector3 = (local.basis * normals[i]).normalized()
		var grown := smoothstep(-.008, .024, above) * (1.0 if whole else 1.0 - smoothstep(.118, .150, v.y))
		var part := (v.x + .129 * (v.y - .1)) * .5 + v.z * .047
		var lock := sin(part * 726.0) * .56 + sin(part * 1398.0 + .8) * .32
		var noise := rng.randf_range(-.44, .46)
		added[i] = out.size()
		out.append(v + normal * (lerpf(-.0035, .0052, grown) + .0007 * (noise + lock) * grown))
		out_n.append((normal + Vector3((noise + lock) * .18, 0.0, noise * .18)).normalized())
		var tone := dark.lerp(light, clampf(.25 + .25 * (noise + lock), 0.0, 1.0)).srgb_to_linear()
		# Between the parts of the comb it lies in their shade.
		dyes.append(tone * lerpf(1.0, .4, smoothstep(.10, .14, v.y)) if whole else tone)
	var index := PackedInt32Array()
	for i in range(0, tris.size(), 3):
		var a := added[tris[i]]
		if a < 0: continue
		var b := added[tris[i + 1]]
		if b < 0: continue
		var c := added[tris[i + 2]]
		if c < 0: continue
		index.append(a)
		index.append(b)
		index.append(c)
	var result := ArrayMesh.new()
	if not index.is_empty():
		var made := []
		made.resize(Mesh.ARRAY_MAX)
		made[Mesh.ARRAY_VERTEX] = out
		made[Mesh.ARRAY_NORMAL] = out_n
		made[Mesh.ARRAY_COLOR] = dyes
		made[Mesh.ARRAY_INDEX] = index
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
		var hair := StandardMaterial3D.new()
		hair.vertex_color_use_as_albedo = true
		hair.roughness = .72
		hair.metallic_specular = .32
		if tones:
			# Close-cropped. A light behind him would silver it like satin.
			hair.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
			hair.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		result.surface_set_material(0, hair)
		if preload("res://game/mobile.gd").on():
			result = preload("res://people/phone_mesh.gd").simplify_static(result, 2200, true)
	fitted[key] = result
	return result
