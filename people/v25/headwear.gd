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
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	fitted[id] = result
	return result


# The women's period combs and their strand cards share the same crown.
# Expand both over the Atum skull without moving the pins at the back.
static func crown(source: ArrayMesh, style: String) -> ArrayMesh:
	var key := [source, style]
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
			points[i] = p
		arr[Mesh.ARRAY_VERTEX] = points
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	fitted[key] = result
	return result
