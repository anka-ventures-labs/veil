extends "res://tests/game_lab.gd"
## Fast rig check. game_flow exercises actual opponents and damage timing.
const Book := preload("res://people/v25/repertoire.gd")


func play() -> void:
	await fresh()
	var p: Node3D = game.player.person
	var bones: Skeleton3D = p._bones
	for speed: float in [3., 6.]:
		p.move(Vector3.FORWARD * speed)
		p._advance(.03)
		check(p._clip in ["run", "run_fast"] and p._player.current_animation == p._clip, "Lead runs on the whole stock clip at %s m/s" % speed)
	p.move(Vector3.ZERO)
	p._advance(.1)
	var bad := []
	for form: String in Book.BEATS:
		var base: String = Book.BASE.get(form, form)
		p._flow.pending_form = form
		if p.act(base) <= 0.:
			bad.append(form)
			continue
		p._advance(.02)
		p._flow.set_phase(p, 1.)
		p._flow.contact_frame(p)
		if p._flow.form != form or not p.head().is_finite():
			bad.append(form)
			continue
		for i in bones.get_bone_count():
			if not bones.get_bone_global_pose(i).is_finite():
				bad.append(form + ": " + bones.get_bone_name(i))
				break
	check(bad.is_empty(), "%d Freeflow contact poses have finite bones" % Book.BEATS.size(), bad)
	_face_programs()


func _face_programs() -> void:
	# Simulate the Web cache even when running the suite on desktop.
	var person := preload("res://people/person.gd")
	var first: ShaderMaterial
	for id: String in ["p095", "p028", "p024", "p071", "lead"]:
		var mesh := load("res://people/v25/" + id + "_face.res") as ArrayMesh
		var source := mesh.surface_get_material(0) as ShaderMaterial
		var face: ShaderMaterial = person._face_material(source, true)
		if first == null: first = face
		check((face.shader == first.shader) == (id != "lead"), "Only identical partner programs are shared " + id)
		var same := face != source and face.shader.code == source.shader.code
		for param: Dictionary in source.shader.get_shader_uniform_list():
			same = same and face.get_shader_parameter(param.name) == source.get_shader_parameter(param.name)
		check(same, "Separate face with original shader inputs " + id)
