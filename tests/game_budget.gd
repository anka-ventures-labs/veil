extends "res://tests/game_lab.gd"
## What a physics frame of the game costs with the streets full and the ward
## up in arms. The budget is 4 ms on an M2; the limit here leaves room for a
## slow shared machine. place=ID measures another place than the first,
## at=x,z another spot in it, fact=... sets a fact before.

const LIMIT := 12.0
const Mobile := preload("res://game/mobile.gd")
const PhoneMesh := preload("res://people/phone_mesh.gd")
const BlendBake := preload("res://people/blend_bake.gd")
const Person := preload("res://people/person.gd")

var _phone_sub: SubViewport


func _begin() -> void:
	var phone_only := OS.get_cmdline_user_args().has("phone")
	if not (phone_only and DisplayServer.get_name() != "headless"):
		await super._begin()
		return
	if not OS.get_user_data_dir().contains("veil-test"):
		printerr("Run tests/check.sh, which keeps test saves apart from yours.")
		quit(1)
		return
	seed(821)
	RenderingServer.render_loop_enabled = false
	_phone_sub = SubViewport.new()
	_phone_sub.size = Vector2i(874, 402)
	_phone_sub.size_2d_override = Vector2i(874, 402)
	_phone_sub.size_2d_override_stretch = true
	_phone_sub.use_occlusion_culling = false
	_phone_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_phone_sub)
	var scene: PackedScene = load("res://main.tscn")
	game = scene.instantiate()
	game.greybox = not OS.get_cmdline_user_args().has("world")
	game.testing = true
	_phone_sub.add_child(game)
	await seconds(0.1)
	await _phone_geometry()
	print("%d held, %d did not" % [passed, failed])
	quit(1 if failed or passed == 0 else 0)


func play() -> void:
	if OS.get_cmdline_user_args().has("phone"):
		await _phone_geometry()
		return
	part("Cost")
	await fresh(12.0)
	var at := Vector3(20, 0, 0)
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("fact="): game.state.facts[a.trim_prefix("fact=")] = true
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("place="): continue
		game.state.reached[a.trim_prefix("place=")] = true
		await game.travel.go(a.trim_prefix("place="))
		game.wait_until(12.0, false)
		at = Vector3(game.world.site.chart.middle[0], 0, game.world.site.chart.middle[1])
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("at="): at = Vector3(a.trim_prefix("at=").get_slice(",", 0).to_float(), 0, a.get_slice(",", 1).to_float())
	await put(game.ways.nearest(at))
	await _measure("noon, calm")
	var ward: String = game.world.district(game.player.global_position)
	game.watch.raise(ward, game.player.global_position)
	for g: Node3D in game.watch.guards:
		if g.visible and g.global_position.y < 3.0 and g.away < 120.0: g.search_at(game.player.global_position, 60.0)
	await seconds(1.0)
	await _measure("the ward searching")
	game.draw_rifle(true)
	game.player.gone = false
	await seconds(3.0)
	game.state.health = game.State.FULL
	await _measure("and hunting")
	await _phone_geometry()


func _measure(what: String) -> void:
	var spent: Array[float] = []
	game.set_physics_process(false)
	for i in 300:
		await physics_frame
		game.state.health = game.State.FULL
		var t := Time.get_ticks_usec()
		game._physics_process(1.0 / 60.0)
		spent.append((Time.get_ticks_usec() - t) / 1000.0)
	game.set_physics_process(true)
	spent.sort()
	var mean: float = spent.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / spent.size()
	var men: int = game.watch.guards.filter(func(g: Node3D) -> bool: return g.visible).size()
	check(mean < LIMIT, "%s: %d of the watch, %d in the streets" % [what, men, game.crowd.people.size()], "mean %.2f ms, 95th %.2f ms, worst %.2f ms" % [mean, spent[int(spent.size() * 0.95)], spent[-1]])


func _mesh_tris(m: ArrayMesh, lod_idx := -1) -> int:
	var tot := 0
	for s in m.get_surface_count():
		var sf := RenderingServer.mesh_get_surface(m.get_rid(), s)
		var vc: int = int(sf.get("vertex_count", 0))
		var t0: int = (int(sf.get("index_count", 0)) if int(sf.get("index_count", 0)) > 0 else vc) / 3
		if lod_idx < 0:
			tot += t0
		else:
			var lods: Array = sf.get("lods", [])
			if lods.is_empty():
				tot += t0
			else:
				var li: int = mini(lod_idx, lods.size() - 1)
				var raw: PackedByteArray = (lods[li] as Dictionary).index_data
				tot += raw.size() / (4 if vc > 65536 else 2) / 3
	return tot


## Verifies phone geometry budgets: asset-level simplification/LODs unconditionally,
## and full live-scene triangle/draw limits when run with --touch.
func _phone_geometry() -> void:
	part("Phone geometry")
	var body_src := load("res://people/v25/lead_body.res") as ArrayMesh
	var face_src := load("res://people/v25/lead_face.res") as ArrayMesh
	var groom_src := load("res://people/v32/lead_groom.res") as ArrayMesh
	var body := BlendBake.merge_surfaces(PhoneMesh.performer(body_src, false), false)
	var face := BlendBake.merge_surfaces(PhoneMesh.performer(face_src, true), true)
	var groom := PhoneMesh.thin_groom(groom_src)
	var b0 := _mesh_tris(body); var b1 := _mesh_tris(body, 0)
	var f0 := _mesh_tris(face); var f1 := _mesh_tris(face, 0)
	var g0 := _mesh_tris(groom); var g1 := _mesh_tris(groom, 0)
	check(body.get_surface_count() <= 6 and b0 <= 28000 and b1 <= 15000,
		"phone lead body under budget", "%ds %dt -> %dt" % [body.get_surface_count(), b0, b1])
	check(face.get_surface_count() <= 4 and face.get_blend_shape_count() == 5 and f0 <= 64000 and f1 <= 22000,
		"phone lead face under budget with 5 expressions", "%ds %dt -> %dt" % [face.get_surface_count(), f0, f1])
	check(groom.get_surface_count() == 1 and g0 <= 58000 and g1 <= 38000,
		"phone lead hair under budget", "%ds %dt -> %dt" % [groom.get_surface_count(), g0, g1])
	var hills_src := load("res://art/hills/hills.res") as ArrayMesh
	var hills_p := PhoneMesh.simplify_static(hills_src, 1500)
	var ht := _mesh_tris(hills_p)
	check(ht <= 32000, "phone hills ring simplified under 32k tris", "%dt" % ht)
	var tree_src := load("res://art/nature/scholar_3_mid.res") as ArrayMesh
	var tree_p := PhoneMesh.add_static_lods(tree_src)
	var tlods: int = (RenderingServer.mesh_get_surface(tree_p.get_rid(), 0).get("lods", []) as Array).size()
	check(tlods >= 2, "phone mid tree has LODs", "%d lods" % tlods)

	if not Mobile.on(): return
	game.settings.change("quality", "Low")
	_phone_vp()
	if game.greybox:
		await fresh(7.2)
		_phone_vp()
		game.tales.append("storm")
		await seconds(1.25)
		await _check_phone_scene("film", 800000, 200)
		if game.page == "scene": game.cinema.finish()
	else:
		await fresh(10.0)
		game.settings.change("quality", "Low")
		_phone_vp()
		var w: Dictionary = game.wake_at()
		await put(w.at, w.yaw)
		game.player.pitch = -0.08
		await seconds(0.2)
		await _check_phone_scene("room", 500000, 110)

		game.state.hour = 16.6
		game._set_clock()
		await put(Vector3(38, 0, 1), PI * 0.5)
		game.player.pitch = -0.08
		game.crowd.fill()
		await seconds(0.3)
		await _check_phone_scene("street", 900000, 250)
		_check_near_lod_integrity("street", 0)
		game.world.set_adaptive(0.0, 0.46, 0.42, 4)
		_check_near_lod_integrity("street", 6)
		game.world.set_adaptive(1.0, 1.0, 1.0, 12)

		game.practice("duel", true)
		game.settings.change("quality", "Low")
		_phone_vp()
		await seconds(0.3)
		await _check_phone_scene("duel", 750000, 150)
		_check_near_lod_integrity("duel", 0)
		var wvp: Viewport = game.world.get_viewport()
		var was_thr: float = wvp.mesh_lod_threshold
		wvp.mesh_lod_threshold = 11.0
		game.world.set_adaptive(0.0, 0.46, 0.42, 4)
		check(is_equal_approx(wvp.mesh_lod_threshold, 11.0),
			"adaptive rung keeps phone LOD threshold", "%.2f" % wvp.mesh_lod_threshold)
		wvp.mesh_lod_threshold = was_thr
		_check_near_lod_integrity("duel", 6)
		game.world.set_adaptive(1.0, 1.0, 1.0, 12)
		game.to_title()


func _phone_vp() -> void:
	var vp: Viewport = _phone_sub if _phone_sub != null else root
	game.settings.apply(vp, game.world)
	if DisplayServer.get_name() == "headless": return
	# As on the phone: 874 points wide is the size that the world is drawn at.
	vp.scaling_3d_scale = 1.0
	vp.mesh_lod_threshold *= game.settings._full
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	RenderingServer.directional_shadow_atlas_set_size(1024, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)


func _check_phone_scene(tag: String, max_tris: int, max_draws: int) -> void:
	if game.world and game.world.has_method("set_adaptive"):
		game.world.set_adaptive(1.0, 1.0, 1.0, 12)
	if game.crowd and game.crowd.has_method("set_adaptive"):
		game.crowd.set_adaptive(24)
	Person.far_anim_mult = 1
	var draws := 0
	var tris := 0
	if DisplayServer.get_name() != "headless":
		if game.world and game.world.has_method("show_now"): game.world.show_now(0.0)
		var hidden_ui: Array[CanvasLayer] = []
		for cl in game.find_children("*", "CanvasLayer", true, false):
			var layer := cl as CanvasLayer
			if layer.visible:
				layer.visible = false
				hidden_ui.append(layer)
		if _phone_sub != null: _phone_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await process_frame
		for cl in game.find_children("*", "CanvasLayer", true, false):
			var layer := cl as CanvasLayer
			if layer.visible:
				layer.visible = false
				if layer not in hidden_ui: hidden_ui.append(layer)
		# Flush queued one-shot SubViewports (accumulated while render_loop_enabled=false),
		# then measure a steady-state 3D frame.
		RenderingServer.force_draw(false)
		RenderingServer.force_draw(false)
		if _phone_sub != null: _phone_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
		draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		tris = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		for layer in hidden_ui: layer.visible = true
	else:
		var est := _estimate_scene()
		draws = est.x
		tris = est.y
	check(tris <= max_tris and draws <= max_draws,
		"phone %s under %dk tris / %d draws" % [tag, max_tris / 1000, max_draws],
		"%d draws / %dk tris" % [draws, tris / 1000])


## Verifies that at the active ladder rung, every visible near building/prop mesh
## (within 30 m) keeps all surfaces non-empty and keeps its silhouette within 8%
## (0.14 m) inside 24 m (with no plain-box replacement inside 18 m) — catching
## missing walls, blank signs, floating lanterns and collapsed shelves.
func _check_near_lod_integrity(tag: String, lvl: int) -> void:
	var vp: Viewport = _phone_sub if _phone_sub != null else root
	var cam := vp.get_camera_3d()
	if cam == null or game.world == null: return
	var cp := cam.global_position
	var frust := cam.get_frustum()
	var thr: float = vp.mesh_lod_threshold
	# Exact Godot 4 C++ RendererSceneCull LOD threshold formula:
	#   lod_threshold = (mesh_lod_threshold / vp.x) * proj.get_lod_multiplier()
	#   choose LOD i when edge_length < distance * lod_threshold / lod_bias
	var lod_thr: float = (thr / 874.0) * cam.get_camera_projection().get_lod_multiplier()
	var checked := 0
	var bad: Array[String] = []
	var roots: Array[Node] = []
	if game.world.get("city"): roots.append(game.world.city)
	if game.world.get("dressing"): roots.append(game.world.dressing)
	for r: Node in roots:
		var stack: Array[Node] = [r]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is Node3D and not (n as Node3D).visible: continue
			for c in n.get_children(): stack.append(c)
			if not (n is MeshInstance3D or n is MultiMeshInstance3D): continue
			var gi := n as GeometryInstance3D
			if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
			if gi.visibility_range_begin > 0.0:
				var pb := gi.global_transform * (gi.custom_aabb if gi.custom_aabb.has_volume() else gi.get_aabb())
				var p_near := cp.distance_to(cp.clamp(pb.position, pb.end))
				var p_center := cp.distance_to(pb.get_center())
				if p_near <= 18.0 and p_center >= gi.visibility_range_begin:
					bad.append("plain_box replaced near building (near=%.1f center=%.1f begin=%.1f)" % [p_near, p_center, gi.visibility_range_begin])
				continue
			var mesh: Mesh
			if n is MeshInstance3D: mesh = (n as MeshInstance3D).mesh
			else:
				var mm := (n as MultiMeshInstance3D).multimesh
				if mm == null or mm.instance_count <= 0: continue
				mesh = mm.mesh
			if not (mesh is ArrayMesh): continue
			var aabb := gi.global_transform * (gi.custom_aabb if gi.custom_aabb.has_volume() else gi.get_aabb())
			var dist := cp.distance_to(cp.clamp(aabb.position, aabb.end))
			if dist > 30.0: continue
			if gi.visibility_range_end > 0.0 and dist > gi.visibility_range_end: continue
			var in_f := true
			for pl: Plane in frust:
				var p := Vector3(aabb.position.x if pl.normal.x >= 0.0 else aabb.end.x, aabb.position.y if pl.normal.y >= 0.0 else aabb.end.y, aabb.position.z if pl.normal.z >= 0.0 else aabb.end.z)
				if pl.distance_to(p) > 0.0: in_f = false; break
			if not in_f: continue
			var lb := maxf(0.01, gi.lod_bias)
			var am := mesh as ArrayMesh
			var d_eval := maxf(0.5, dist)
			var cut: float = d_eval * lod_thr / lb
			for s in am.get_surface_count():
				var sf := RenderingServer.mesh_get_surface(am.get_rid(), s)
				var vc: int = int(sf.get("vertex_count", 0))
				var ic0: int = int(sf.get("index_count", 0))
				if ic0 <= 0 and vc <= 0: continue
				checked += 1
				var lods: Array = sf.get("lods", [])
				if lods.is_empty(): continue
				var picked_idx := -1
				var picked_bytes: PackedByteArray
				for li in lods.size():
					var l: Dictionary = lods[li]
					if float(l.edge_length) < cut:
						picked_idx = li
						picked_bytes = l.index_data
				if picked_idx < 0: continue
				var lod_indices: PackedInt32Array = PhoneMesh._decode_indices(picked_bytes, vc)
				var sname: String = am.surface_get_name(s)
				var label := "%s#%d(%s)" % [am.resource_name if am.resource_name != "" else gi.name, s, sname]
				if lod_indices.size() < 3:
					bad.append("%s dropped to 0 tris (d=%.1f lb=%.2f)" % [label, dist, lb])
					continue
				var t0 := (ic0 if ic0 > 0 else vc) / 3
				var tl := lod_indices.size() / 3
				var arr := am.surface_get_arrays(s)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx0: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var b0 := _indices_aabb(verts, idx0)
				var bl := _indices_aabb(verts, lod_indices)
				var pct := 0.08 if dist <= 24.0 else 0.55
				var tol := Vector3(maxf(0.14, b0.size.x * pct), maxf(0.14, b0.size.y * pct), maxf(0.14, b0.size.z * pct))
				var shrunk: bool = (bl.size.x + tol.x < b0.size.x) or (bl.size.y + tol.y < b0.size.y) or (bl.size.z + tol.z < b0.size.z)
				if b0.size.y >= 1.8 and bl.size.y < b0.size.y * 0.55:
					shrunk = true
				if shrunk or (t0 >= 200 and tl < 24):
					bad.append("%s AABB %s->%s %dt->%dt (d=%.1f lb=%.2f)" % [label, str(b0.size.snapped(Vector3(0.01, 0.01, 0.01))), str(bl.size.snapped(Vector3(0.01, 0.01, 0.01))), t0, tl, dist, lb])
	check(bad.is_empty(),
		"phone %s L%d near buildings/props keep big faces (%d surfs)" % [tag, lvl, checked],
		"ok" if bad.is_empty() else "; ".join(bad.slice(0, 5)))


static func _indices_aabb(verts: PackedVector3Array, indices: PackedInt32Array) -> AABB:
	if verts.is_empty(): return AABB()
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	if indices.is_empty():
		for v: Vector3 in verts:
			lo = lo.min(v)
			hi = hi.max(v)
	else:
		for i: int in indices:
			var v := verts[i]
			lo = lo.min(v)
			hi = hi.max(v)
	return AABB(lo, hi - lo)


func _estimate_scene() -> Vector2i:
	var cam := root.get_camera_3d()
	if cam == null: return Vector2i.ZERO
	var cp := cam.global_position
	var frust := cam.get_frustum()
	var thr: float = root.mesh_lod_threshold
	var k_proj := 402.0 / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
	var draws := 0
	var tris := 0
	var stack: Array[Node] = [game]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible: continue
		for c in n.get_children(): stack.append(c)
		if not (n is MeshInstance3D or n is MultiMeshInstance3D): continue
		var gi := n as GeometryInstance3D
		var mesh: Mesh
		var ic := 1
		if n is MeshInstance3D: mesh = (n as MeshInstance3D).mesh
		else:
			var mm := (n as MultiMeshInstance3D).multimesh
			if mm == null: continue
			mesh = mm.mesh
			ic = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		if mesh == null or ic <= 0: continue
		var aabb := gi.global_transform * (gi.custom_aabb if gi.custom_aabb.has_volume() else gi.get_aabb())
		var dist := maxf(0.2, cp.distance_to(cp.clamp(aabb.position, aabb.end)))
		if gi.visibility_range_end > 0.0 and dist > gi.visibility_range_end: continue
		if gi.visibility_range_begin > 0.0 and dist < gi.visibility_range_begin: continue
		if not gi.visibility_parent.is_empty():
			var vpn := gi.get_node_or_null(gi.visibility_parent) as GeometryInstance3D
			if vpn != null and vpn.visibility_range_begin > 0.0:
				var pa := vpn.global_transform * (vpn.custom_aabb if vpn.custom_aabb.has_volume() else vpn.get_aabb())
				if cp.distance_to(cp.clamp(pa.position, pa.end)) >= vpn.visibility_range_begin: continue
		var in_f := true
		for pl: Plane in frust:
			var p := Vector3(aabb.position.x if pl.normal.x >= 0.0 else aabb.end.x, aabb.position.y if pl.normal.y >= 0.0 else aabb.end.y, aabb.position.z if pl.normal.z >= 0.0 else aabb.end.z)
			if pl.distance_to(p) > 0.0: in_f = false; break
		var sh := gi.cast_shadow
		var draws_main := in_f and sh != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		var draws_sh := sh != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and dist < 34.0
		if not draws_main and not draws_sh: continue
		var lb := maxf(0.01, gi.lod_bias)
		var sc := mesh.get_surface_count()
		var mt := 0
		for s in sc:
			var sf := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
			var vc: int = int(sf.get("vertex_count", 0))
			var chosen: int = (int(sf.get("index_count", 0)) if int(sf.get("index_count", 0)) > 0 else vc) / 3
			for l: Dictionary in sf.get("lods", []):
				if float(l.edge_length) * k_proj * lb / dist < thr:
					var lt: int = (l.index_data as PackedByteArray).size() / (4 if vc > 65536 else 2) / 3
					if lt < chosen: chosen = lt
			mt += chosen
		if draws_main:
			draws += sc
			tris += mt * ic
		if draws_sh:
			draws += sc
			tris += mt * ic
	return Vector2i(draws, tris)
