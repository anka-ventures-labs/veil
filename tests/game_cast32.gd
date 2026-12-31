extends SceneTree
## Run after tools/play_cast.sh --prepare, or after --squad for the four of the
## squad alone. This test requires private packs.
const Cast := preload("res://people/v32/cast.gd")
const Person := preload("res://people/person.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("check_cast")


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", what)


func check_cast() -> void:
	var index := Cast.Index.packs
	var whole := index.size() == 99
	if not whole and not (index.size() == 4 and index.has_all(Cast.SQUAD.values())):
		printerr("Prepare all 99 packs, or the squad's four, before running this suite.")
		quit(1)
		return
	var loader := Cast.new()
	root.add_child(loader)
	loader.set_process(false)
	var actors := Cast.PRINCIPALS.values() + Cast.CROWD.m + Cast.CROWD.f + ["p095"]
	check(actors.size() == 99, "Unique cast list")
	var ids := {}
	for key in index:
		var row: Dictionary = index[key]
		check(actors.count(key) == 1 and not ids.has(row.id), "Unique identity " + key)
		ids[row.id] = true
		if key in Cast.CROWD.m or key in Cast.CROWD.f:
			check(key in Cast.CROWD[row.sex], "Crowd rig " + key)
		loader._request(key)
		check(loader._cache.has(key), "Load " + key)
		if key not in loader._cache: continue
		var pair: Array = loader._cache[key]
		var body: ArrayMesh = pair[0]
		var face: ArrayMesh = pair[1]
		check(body.get_meta("cast_id") == row.id and face.get_meta("cast_id") == row.id, "ID " + key)
		check(body.get_meta("master") == row.master and body.get_meta("native_slots") == 128, "Rig " + key)
		check(body.surface_get_material(2) is ShaderMaterial and body.surface_get_material(5) is ShaderMaterial, "Iris " + key)
		check(face.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED, "Expressions " + key)
		for i in 5:
			check(face.get_blend_shape_name(i) == ["Blink","Brace","Speech","Smile","Round"][i], "Channel " + key)
		check(pair[2].has_animation("run") and pair[2].has_animation("run_fast"), "Runs " + key)
	check(loader._cache.size() == mini(index.size(), 8), "Desktop cache limit")
	var invalid := PackedByteArray()
	var some: String = index.keys()[0]
	check(Cast.unpack(some, invalid).is_empty(), "Empty pack")
	invalid.resize(int(index[some].bytes))
	check(Cast.unpack(some, invalid).is_empty(), "Invalid digest")

	var read := func(path: String): return JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	var home: Array = read.call("res://game/story/court") + read.call("res://game/story/folk")
	for place in ["home", "border", "capital"]:
		var extra: Array = [] if place == "home" else read.call("res://places/" + place + "/story/folk")
		var number := 100
		for data in home.filter(func(d): return not extra.any(func(e): return d.id == e.id)) + extra:
			number = int(data.get("number", number))
			if place == "home" or data in extra:
				var p := Person.create(data.role, number)
				check(data.id in Cast.PRINCIPALS, "Principal " + data.id)
				Cast.assign(p, Cast.PRINCIPALS[data.id])
				check(p.cast_key == (Cast.PRINCIPALS[data.id] if whole or data.id in Cast.SQUAD else ""), "Role fit " + data.id + " " + str(number))
				p.free()
			number += 1
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 1.35, 3)
	for role in ["lan", "su", "qing", "vega", "feng", "tian", "townsman"] if whole else ["vega"]:
		var p := Person.create(role, 111)
		root.add_child(p)
		Cast.role_for(p)
		if role == "townsman": p.fit_market_actor("p095", "gear_scarf")
		var original = p._v25_face
		var bones = p._bones
		var dress = p._near[0]
		loader._process(0.25)
		loader._process(0.25)
		check(p.cast_mesh != null and p._near[0] == dress and dress.visible, "On camera " + role)
		if p.cast_mesh:
			check(p._base_parts.all(func(m): return not m.visible), "No duplicate head " + role)
			p.wear(p.outfit)
			p.prepare_combat()
			p._advance(0.02)
			check(p.cast_mesh.get_meta("actor") == p.cast_key and p._bones == bones, "Wear " + role)
			check(p._flow.body.mat == p._v25_face.get_surface_override_material(0), "Combat " + role)
			# Cross the LOD cutoff at a run and seek into the next gait while
			# the V32 animation is still in the blend (caravan escort).
			var lib: String = p._run_library
			p._play("run", .25)
			p._player.advance(.05)
			check(p._player.current_animation == lib + "/run", "Fitted run " + role)
			p.hide()
			loader._process(0.25)
			p._play("walk", .25)
			p._player.seek(.1)
			p._player.advance(.05)
			check(p._player.has_animation_library(lib) and p._player.current_animation == "walk", "Gait after streaming " + role)
			check(not p.cast_mesh and (p._v25_face != null) == (original != null), "Fallback " + role)
		p.free()
		await process_frame
	# The men of the squad are not dressed by distance. They have their faces on
	# from the start, and keep them out of sight.
	for role: String in ["owens", "pike", "dolan"]:
		var p := Person.create("pike" if role == "pike" else "soldier", 15)
		root.add_child(p)
		Cast.role_for(p)
		p.fit_market_actor(Cast.SQUAD[role], "gear_scarf")
		loader._process(0.25)
		check(p.cast_mesh == null and p._v25_body.get_meta("actor") == Cast.SQUAD[role], "Himself from the start " + role)
		check(not p.is_in_group(Cast.GROUP) and p._v25_face.mesh.get_blend_shape_count() == 5, "Left alone by the loader " + role)
		check(is_equal_approx(p.height, p._v25_body.get_meta("height")) and p._flow.body.build.size() == 6, "Own frame " + role)
		p.prepare_combat()
		p._play("run", .25)
		p._advance(.05)
		p.free()
	print(ids.size(), " packs checked, ", failures, " failures")
	quit(int(failures != 0))
