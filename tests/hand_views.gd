extends "res://tests/scene_views.gd"
## Every hand that is in the picture in a watched scene, close up, at several
## moments of every shot: the whole frame first, then each hand from where the
## camera stands, without its lens.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/hand_views.gd -- OUT [world] [at=0.12,0.5,0.9] [side] [frames] scene[#shot[+shot...]] ...
## "side" adds the same hand from a quarter to the left and to the right; "frames" leaves out the
## hands. A shot with close views inside it (cutaways.gd) gives each of them.

var _near_by := Camera3D.new()


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	var screen := SubViewport.new()
	screen.size = Vector2i(960, 540)
	screen.size_2d_override = Vector2i(1440, 810)
	screen.size_2d_override_stretch = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	game = load("res://main.tscn").instantiate()
	if not game.has_method("open"): # a script did not load
		quit(1)
		return
	game.greybox = not "world" in args
	game.testing = true
	screen.add_child(game)
	screen.add_child(_near_by)
	await seconds(0.1)
	if game.get("cinema") == null: # a script did not load
		quit(1)
		return
	var moments: Array = [0.12, 0.5, 0.9]
	for a: String in args.slice(1):
		if a.begins_with("at="): moments = Array(a.trim_prefix("at=").split(",")).map(func(t: String) -> float: return t.to_float())
		if a in ["world", "side", "frames"] or a.contains("="): continue
		await fresh(10.0)
		var id := a.get_slice("#", 0)
		var only: Array = Array(a.get_slice("#", 1).split("+")).map(func(t: String) -> int: return t.to_int()) if "#" in a else []
		game.tales.append(id)
		await seconds(0.05)
		var film: Node3D = game.cinema
		for i in film.book[id].shots.size():
			var s: Dictionary = film.book[id].shots[i]
			if not only.is_empty() and not i in only or s.get("title", false):
				film._next_shot()
				continue
			var long: float = film._length(s)
			var parts: Array = preload("res://game/sets/cutaways.gd").parts(id, s, long)
			for k in parts.size():
				# A second camera without a name is the shot's own.
				if parts[k][2] == "" and k > 0: parts[k][2] = "i" if k == 1 else "i%d" % k
			for part: Array in parts:
				for k in moments.size():
					var at: float = lerpf(part[0], part[1], moments[k])
					await seconds(maxf(0.017, at - film._time))
					if film.id != id or film._shot != i: break
					Engine.time_scale = 0.0001
					await _hands(screen, "%s/%s_%02d%s_%d" % [args[0], id, i, part[2], k], "side" in args, not "frames" in args)
					Engine.time_scale = 1.0
			if film.id == id and film._shot == i: film._next_shot()
		if game.page == "scene": film.finish()
	quit()


func _hands(screen: SubViewport, file: String, beside: bool, hands := true) -> void:
	var film: Node3D = game.cinema
	await _keep(screen, file + ".jpg", 8)
	if not hands: return
	var eye: Camera3D = film._camera
	var pane: Variant = film._prologue._glass if film._prologue else null
	if pane: pane.hide()
	_near_by.environment = eye.environment
	_near_by.near = 0.02
	_near_by.far = eye.far
	var out := []
	var people := {}
	for tag: String in film._cast: people[tag] = film._cast[tag].person
	var stage: Variant = film.get("_set")
	if stage and stage.get("convoy") and stage.convoy._watch: people.gate = stage.convoy._watch
	for tag: String in people:
		var p: Node3D = people[tag]
		if not p.is_visible_in_tree(): continue
		for side: String in ["L", "R"]:
			var at: Vector3 = p._world() * p._hand(side).origin
			if eye.is_position_behind(at): continue
			var uv := eye.unproject_position(at) / Vector2(screen.size_2d_override)
			if not Rect2(-0.05, -0.06, 1.1, 1.12).has_point(uv): continue
			var off: Vector3 = eye.global_position - at
			for turn: float in ([0.0, 1.2, -1.2] if beside else [0.0]):
				var from := at + (off.normalized() * clampf(off.length(), 0.30, 0.8)).rotated(Vector3.UP, turn)
				if turn == 0.0: from = eye.global_position
				_near_by.global_position = from
				_near_by.look_at(at, Vector3.UP)
				_near_by.fov = clampf(rad_to_deg(2.0 * atan(0.14 / from.distance_to(at))), 1.0, 70.0)
				_near_by.make_current()
				await _keep(screen, "%s_%s_%s%s.jpg" % [file, tag, side, "b" if turn > 0.0 else "c" if turn < 0.0 else ""], 3)
			out.append("%s.%s (%.2f, %.2f)" % [tag, side, uv.x, uv.y])
	eye.make_current()
	if pane: pane.show()
	print(file.get_file(), "  ", ", ".join(out), "  ", film._prologue.contact if film._prologue else {})


func _keep(screen: SubViewport, file: String, turns: int) -> void:
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in turns:
		await process_frame
		RenderingServer.force_draw(false)
	screen.get_texture().get_image().save_jpg(file, 0.9)
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
