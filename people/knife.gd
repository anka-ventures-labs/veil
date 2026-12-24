extends RefCounted
## The tactical knife: a black blade of 17 cm with a clipped point, a guard and
## a ribbed handle. Built here. Its origin is the middle of the handle, the
## blade goes up +Y and the edge looks along +Z.

## How it sits in a closed hand, where +Y runs from the little finger to the
## thumb, as for all that is held.
const GRIP := Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))


static func make() -> Node3D:
	var out := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("3c3f42")
	steel.metallic = 0.85
	steel.roughness = 0.38
	var grip := StandardMaterial3D.new()
	grip.albedo_color = Color("1d1f1c")
	grip.roughness = 0.9
	# Side view of the blade: [z, y].
	var side := PackedVector2Array([Vector2(-0.014, 0.065), Vector2(-0.014, 0.17), Vector2(-0.004, 0.235), Vector2(0.004, 0.215), Vector2(0.017, 0.16), Vector2(0.017, 0.065)])
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	# Thick at the back, nothing at the edge.
	var at := func(p: Vector2, x: float) -> Vector3: return Vector3(x * 0.0024 * smoothstep(0.018, -0.004, p.x), p.y, p.x)
	var tri := Geometry2D.triangulate_polygon(side)
	for i in range(0, tri.size(), 3):
		for k: int in [0, 1, 2]: s.add_vertex(at.call(side[tri[i + k]], 1.0))
		for k: int in [2, 1, 0]: s.add_vertex(at.call(side[tri[i + k]], -1.0))
	for i in side.size():
		var a := side[i]
		var b := side[(i + 1) % side.size()]
		for v: Vector3 in [at.call(a, -1.0), at.call(b, 1.0), at.call(a, 1.0), at.call(a, -1.0), at.call(b, -1.0), at.call(b, 1.0)]: s.add_vertex(v)
	s.generate_normals()
	var blade := MeshInstance3D.new()
	blade.mesh = s.commit()
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material_override = steel
	out.add_child(blade)
	for row: Array in [[Vector3(0.012, 0.010, 0.062), Vector3(0, 0.060, 0.004), steel], [Vector3(0.020, 0.115, 0.030), Vector3(0, 0, 0), grip], [Vector3(0.022, 0.012, 0.034), Vector3(0, -0.060, 0), steel]]:
		var box := BoxMesh.new()
		box.size = row[0]
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = row[1]
		m.material_override = row[2]
		out.add_child(m)
	for i in 5:
		var ring := BoxMesh.new()
		ring.size = Vector3(0.023, 0.006, 0.033)
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.position = Vector3(0, -0.04 + i * 0.02, 0)
		m.material_override = grip
		out.add_child(m)
	return out
