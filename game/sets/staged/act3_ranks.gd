extends Node3D
## Two thousand men, for act III: soldiers who only stand, or only march, and never
## come near. A few are made as everybody is, put into their pose, and that pose is
## written into one plain mesh; a MultiMesh then sets down as many as the picture
## wants, for the price of a few draws and with no skeleton to move. Who marches has
## his stride written down in STEPS pictures, shown one after another.
const Mobile := preload("res://game/mobile.gd")
const STEPS := 8
## Metres a second of a march, and how long its stride is, both feet.
const PACE := 1.35

## Looks -> [[MultiMeshInstance3D of every step]]
var _sets: Array = []
var _shown := 0
var _stride := 1.05
var _clock := 0.0
var _marching := false
## Their spears, which can be left standing where they stood.
var _arms: Array = []


## `where`: feet and the way each faces (-Z), in the world. `looks`: [[role, seed, in
## his hands, pose]], given out in turn. `level` 1 stands a dozen metres off, 2 farther.
func muster(game: Node3D, looks: Array, where: Array, level := 2, marching := false) -> void:
	if DisplayServer.get_name() == "headless" or where.is_empty(): return
	_marching = marching
	if Mobile.on():
		level = 2
		where = where.filter(func(_t: Transform3D) -> bool: return where.size() < 90 or randi() % 2 == 0)
	top_level = true
	global_transform = Transform3D.IDENTITY
	for l in looks.size():
		var mine := []
		for i in range(l, where.size(), looks.size()): mine.append(where[i])
		if mine.is_empty(): continue
		var p: Node3D = game.make_person(looks[l][0], looks[l][1])
		add_child(p)
		p.set_process(false)
		if looks[l][2] != "": p.hold(looks[l][2])
		p.detail(level)
		p.pose(looks[l][3])
		p.move(Vector3(0, 0, -PACE) if marching else Vector3.ZERO)
		for i in 24: p._advance(.06)
		if marching: _stride = p._player.current_animation_length / maxf(.1, p._player.speed_scale)
		var steps := []
		var many := STEPS if marching else 1
		for s in many:
			if marching and s: p._advance(_stride / STEPS)
			steps.append(_write(p, mine))
		_sets.append(steps)
		p.queue_free()
		p.hide()
	_show(0)


func _write(p: Node3D, where: Array) -> Array:
	var out := []
	var far: MeshInstance3D = p._far
	out.append(_many(_posed(far, p), Transform3D.IDENTITY, where, far))
	var prop: Node3D = p._prop_node
	if prop:
		for m: MeshInstance3D in ([prop] if prop is MeshInstance3D else []) + prop.find_children("*", "MeshInstance3D", true, false):
			out.append(_many(m.mesh, p.global_transform.affine_inverse() * m.global_transform, where, m))
			_arms.append(out[-1])
	return out


func _many(mesh: Mesh, own: Transform3D, where: Array, like: MeshInstance3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = where.size()
	for i in where.size(): mm.set_instance_transform(i, where[i] * own)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = like.material_override
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visible = false
	add_child(node)
	for key: String in ["dye_skin", "dye_hair", "dye_main", "dye_under", "dye_trim", "dye_sash", "dye_legs", "dye_shoe", "dye_metal", "dye_extra", "dye_hat", "dye_band", "worn"]:
		var v: Variant = like.get_instance_shader_parameter(key)
		if v != null: node.set_instance_shader_parameter(key, v)
	return node


## The mesh as the skeleton holds it now, in metres of the person.
func _posed(m: MeshInstance3D, p: Node3D) -> ArrayMesh:
	var s: Skeleton3D = p._bones
	var binds: Array[Transform3D] = []
	for i in m.skin.get_bind_count():
		var b := m.skin.get_bind_bone(i)
		if b < 0: b = s.find_bone(m.skin.get_bind_name(i))
		binds.append(p._rig.transform * s.get_bone_global_pose(b) * m.skin.get_bind_pose(i))
	var a := m.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var out_: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var share: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / at.size()
	for i in at.size():
		var v := Vector3.ZERO
		var n := Vector3.ZERO
		for k in per:
			var w := share[i * per + k]
			if w < .02: continue
			var t := binds[bones[i * per + k]]
			v += t * at[i] * w
			n += t.basis * out_[i] * w
		at[i] = v
		out_[i] = n.normalized()
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = out_
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	if a[Mesh.ARRAY_TANGENT] != null: a[Mesh.ARRAY_TANGENT] = null
	var flags := 0
	for c in 4:
		if a[Mesh.ARRAY_CUSTOM0 + c] != null: flags |= ((m.mesh.surface_get_format(0) >> (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	made.surface_set_material(0, m.mesh.surface_get_material(0))
	return made


func _show(step: int) -> void:
	for i in _sets.size():
		var steps: Array = _sets[i]
		for s in steps.size():
			# Not everybody on the same foot.
			for m: Node3D in steps[s]: m.visible = s == (step + i * 5) % steps.size()
	_shown = step


## They have gone, and what they carried stands on in the ground.
func only_arms(on: bool) -> void:
	for steps: Array in _sets: for made: Array in steps: for m: Node3D in made: m.visible = not on or m in _arms


## Forward along `way`, all together. Call it from the script's `tick`.
func march(dt: float, way: Vector3) -> void:
	if not _marching or not visible: return
	_clock += dt
	global_position += way.normalized() * PACE * dt
	var step := int(_clock / _stride * STEPS) % STEPS
	if step != _shown: _show(step)


## Rows of men: `n` across and `deep`, from the middle of the first rank, in the
## frame `f` and facing its -Z, each a little out of line. `ground` gives the height.
static func rows(f: Transform3D, n: int, deep: int, side: float, back: float, ground: Callable, loose := .10, seed_ := 5) -> Array:
	var chance := RandomNumberGenerator.new()
	chance.seed = seed_
	var out := []
	for r in deep:
		for c in n:
			var q := f * Vector3((c - (n - 1) * .5) * side + chance.randf_range(-loose, loose), 0, r * back + chance.randf_range(-loose, loose))
			if ground.is_valid(): q.y = ground.call(q)
			out.append(Transform3D(f.basis.orthonormalized() * Basis(Vector3.UP, chance.randf_range(-.09, .09)) * Basis.from_scale(Vector3.ONE * chance.randf_range(.96, 1.04)), q))
	return out
