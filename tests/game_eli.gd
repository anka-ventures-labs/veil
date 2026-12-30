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
	_carried(p)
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


# In peace he walks and runs as anybody does, with the weapon in his fist. The
# fencing steps are for a fight.
func _carried(p: Node3D) -> void:
	var gaits := {"spear": ["walk_guard", "run_spear"], "sword": ["walk_slow", "walk", "walk_fast", "run", "run_fast"]}
	for weapon: String in gaits:
		p.hold(weapon)
		p.pose("idle")
		for speed: float in [0., 1.6, 5.4]:
			p.move(Vector3.FORWARD * speed)
			for i in 40: p._advance(1. / 60.)
			var from: Vector3 = p._prop_node.basis.y.normalized() if p._prop_node else Vector3.ZERO
			var turn := 0.
			var off := 0.
			for i in 60:
				p._advance(1. / 60.)
				if p._prop_node == null: continue
				turn = maxf(turn, from.angle_to(p._prop_node.basis.y))
				off = maxf(off, Geometry3D.get_closest_point_to_segment(p._hand("R").origin, p._prop_node.transform * Vector3(0, -.8, 0), p._prop_node.transform * Vector3(0, .1, 0)).distance_to(p._hand("R").origin))
			check(not p._in_combat and (speed == 0. or p._clip in gaits[weapon]), "%s at %s m/s: an ordinary gait" % [weapon, speed], p._clip)
			check(p._prop_name == weapon and off < .02 and turn < .5, "and the %s stays in the fist and on its line" % weapon, [p._prop_name, snappedf(off, .001), snappedf(turn, .01)])
		for held: String in ["ready", "winded"]:
			for speed: float in [0., 1.6]:
				p.pose(held)
				p.move(Vector3.FORWARD * speed)
				p._advance(1. / 60.)
				check(p._in_combat and p._prop_name == weapon, "%s, %s at %s m/s: the combat driver" % [weapon, held, speed])
	p.move(Vector3.ZERO)
	p.hold("")
	p.pose("idle")
	p._advance(.1)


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
