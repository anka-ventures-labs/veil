extends "res://tests/game_lab.gd"
## Exercise the actual menu flags even though the lab starts with campaign actors.
## Also run on Compatibility in the greybox for real skeleton pose baking.

func play() -> void:
	var guards: int = game.watch.guards.size()
	var figures: Array = game.court._by_id.keys()
	var chests: int = game.chests.rows.size()
	var steeds: int = game.riding.steeds.size()
	game.title_stage = true
	game.begin({})
	check(guards > 0 and game.watch.guards.size() == guards, "Title keeps the patrols in the overlook and its pan")
	check(game.court._by_id.keys() == figures, "Title keeps the scheduled cast as time passes")
	game.practice("finish")
	check(game.court._by_id.keys() == figures and game.court.who("mei") != null and game.court.who("hua") != null, "Practice keeps the market women and everyone on the roads beyond")
	check(game.chests.rows.size() == chests and game.riding.steeds.size() == steeds, "Lookout chests and horses remain in the practice world")
	game.to_title()
	await fresh()
	await empty_streets()
	var at := Vector3(0, 0, 40)
	await put(at)
	# A story seal must close on this tick even between quarter seconds.
	while Engine.get_physics_frames() % 15 == 0: await physics_frame
	var gate := {"want":1., "open":0., "sealed_untils":["test.closed"], "moving":true}
	game.doors._sealed_rows.append(gate)
	game.doors.tick(0.)
	game.doors._sealed_rows.erase(gate)
	check(gate.want == 0., "Newly sealed gate responds this tick")
	var behind := one_guard(game.view.global_position + game.view.global_basis.z * 20.)
	behind.person._process(.016)
	check(behind.person._rig.visible, "A nearby low-sun caster behind the lens keeps its shadow")
	game.watch.stand_down(behind)
	var g := one_guard(at + Vector3.FORWARD)
	g.person.fit_market_actor("p024", "gear_helmet")
	game.knocked(g, Vector3.BACK)
	var p: Node3D = g.person
	check(await until(func() -> bool: return p._still, 7.0), "Partner settles")
	await seconds(.4)
	var face: MeshInstance3D = p._v25_face
	var gpu := RenderingServer.get_current_rendering_method() == "gl_compatibility" and DisplayServer.get_name() != "headless"
	if gpu:
		check(p._frozen_parts.size() >= 3 and p._freeze_queue.is_empty(), "Skinned parts actually frozen")
		for part: MeshInstance3D in p._frozen_parts:
			var original: Mesh = p._frozen_parts[part].mesh
			for i in original.get_surface_count():
				check(part.mesh.surface_get_material(i) == original.surface_get_material(i), "Frozen surface keeps its material")
		game.reach.carry(g)
		check(p._frozen_parts.is_empty() and face.skin != null, "Carry restores the baked skeleton")
		game.reach.put_down()
		await seconds(.65)
	p._thaw_dead()
	face.set_blend_shape_value(0, .94)
	face.set_blend_shape_value(2, .27)
	p._freeze_dead_face()
	check(face.get_blend_shape_count() == 0, "Resting expression baked")
	if gpu:
		p._begin_freeze_dead()
		p._step_freeze_dead()
		check(p._frozen_parts.is_empty(), "Reattached skin waits for the bone upload")
		await process_frame
		await process_frame
		check(not p._frozen_parts.is_empty() and not p._freeze_queue.is_empty(), "Half-baked partner")
	game.reach.carry(g)
	check(p._frozen_parts.is_empty() and p._freeze_queue.is_empty() and face.skin != null and face.get_blend_shape_count() >= 3, "Carried body has its live skin and face")
	check(is_equal_approx(face.get_blend_shape_value(0), .94) and is_equal_approx(face.get_blend_shape_value(2), .27), "Thaw restores the exact expression")
	await seconds(.35)
	game.reach.put_down()
	await seconds(.7)
	game.loot(g)
	check(await until(func() -> bool: return game.bodies.row_of(g).get("stripped", false), 4.), "Search completes after carrying and setting down")
	await seconds(.3)
	check(p._still and not p._limp and (not gpu or not p._frozen_parts.is_empty()), "Searched partner settles again")
	game.bodies.rouse(game.bodies.row_of(g))
	await seconds(.1)
	check(g.up() and g.person._rig.visible and not is_instance_valid(p), "Waking replaces the frozen rig")
	var dressing := preload("res://world/dressing.gd").new()
	dressing.build([{"name":"barrel", "at":[0,0,0], "yaw":0.}])
	var visuals: Array[GeometryInstance3D] = []
	dressing.add_static_batches(visuals)
	dressing.set_quality(0)
	for row: Array in dressing._casters:
		if row.size() > 2:
			check(not row[0].visible and row[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "Small shadow sibling never becomes visible geometry")
	dressing.set_quality(3)
	for row: Array in dressing._casters:
		if row.size() > 2:
			check(row[0].visible and row[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "High quality restores the complete shadow")
	dressing.free()
