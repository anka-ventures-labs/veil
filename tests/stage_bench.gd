extends "res://tests/game_lab.gd"
## A game that stays open and draws whatever scene it is sent, as it stands in
## the sender's checkout: its row, its script in game/sets/staged/, its mouths.
## Loading the game takes over a minute, a look at a scene a few seconds.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/stage_bench.gd -- FOLDER
## tools/look.py writes the requests: FOLDER/in/<name>/ask.json, finished when
## FOLDER/out/<name>/done is there. What game/cinema.gd, stage.gd, film.gd and the
## rest of the game are is settled when the bench is started.

var _eye := Camera3D.new()
var _screen := SubViewport.new()
var _folder := ""
var _there := "?"
var _now := ""     # the request at work, and how many frames ago it was last seen to get on
var _still := 0
const LOST := 9000 # so many frames without a picture: a script of theirs has failed in the middle


func _begin() -> void:
	seed(821)
	_folder = OS.get_cmdline_user_args()[0]
	for d: String in ["in", "out"]: DirAccess.make_dir_recursive_absolute(_folder + "/" + d)
	RenderingServer.render_loop_enabled = false
	_screen.size = Vector2i(1280, 720)
	_screen.size_2d_override = Vector2i(1440, 810)
	_screen.size_2d_override_stretch = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_screen)
	game = load("res://main.tscn").instantiate()
	game.greybox = false
	game.testing = true
	_screen.add_child(game)
	_screen.add_child(_eye)
	await seconds(.1)
	await _go("", 10.)
	print("BENCH open")
	while not FileAccess.file_exists(_folder + "/stop"):
		var next := ""
		for d: String in DirAccess.get_directories_at(_folder + "/in"):
			if d.begins_with("."): continue
			if _gone(d):
				_clear(d)
				continue
			# In turn, but those in the place that is open come first, unless one has waited ten minutes longer: a change of place costs half a minute.
			if next == "" or _turn(d) < _turn(next): next = d
		if next == "":
			OS.delay_msec(60)
			await process_frame
			continue
		print("ASKED ", next)
		var began := Time.get_ticks_msec()
		var out := _folder + "/out/" + next
		DirAccess.make_dir_recursive_absolute(out)
		_now = next
		_still = 0
		_serve(JSON.parse_string(FileAccess.get_file_as_string("%s/in/%s/ask.json" % [_folder, next])), "%s/in/%s" % [_folder, next], out)
		# It is not waited for: an error in a scene's script ends that, and not the bench.
		while _now != "" and _still < LOST:
			_still += 1
			await process_frame
		if _now != "": print("GIVEN UP: no picture for %d frames, the scene stands still or its script failed" % LOST)
		_now = ""
		Engine.time_scale = 1.
		if game.cinema.id != "": game.cinema.abort()
		if game.page == "scene": game.open("")
		print("ANSWERED %s in %.1f s" % [next, (Time.get_ticks_msec() - began) * .001])
		if DirAccess.dir_exists_absolute(out):
			var done := FileAccess.open(out + "/done", FileAccess.WRITE)
			if done: done.close()
		_clear(next)
	quit()


func _serve(ask: Dictionary, from: String, out: String) -> void:
	var name_ := _now
	await _answer(ask, from, out)
	if _now == name_: _now = ""


## Who asks writes "here" every second while he waits.
func _gone(name_: String) -> bool:
	var here := "%s/in/%s/here" % [_folder, name_]
	return FileAccess.file_exists(here) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(here) > 20.


func _clear(name_: String) -> void:
	var from := "%s/in/%s" % [_folder, name_]
	for f: String in DirAccess.get_files_at(from): DirAccess.remove_absolute(from + "/" + f)
	DirAccess.remove_absolute(from)


func _turn(name_: String) -> float:
	var came := name_.get_slice("-", 0).to_float()
	var ask: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/in/%s/ask.json" % [_folder, name_]))
	return came + (0. if ask and ask.scenes and ask.scenes[0].land == _there else 600.)


func _go(where: String, hour: float) -> void:
	if where != _there:
		land = where
		_there = where
		var began := Time.get_ticks_msec()
		await fresh(hour)
		print("WENT to %s in %.1f s" % [where if where else "the city", (Time.get_ticks_msec() - began) * .001])
	elif absf(game.state.hour - hour) > .01:
		game.state.hour = hour
		game._set_clock()
		await seconds(.1)


func _answer(ask: Dictionary, from: String, out: String) -> void:
	# Its scripts first, each text under a name of its own: one that is loaded keeps
	# its text. Those that others are made with go before them.
	var known := {}
	var files := Array(DirAccess.get_files_at(from)).filter(func(f: String) -> bool: return f.ends_with(".gd"))
	files.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_file_as_string(from + "/" + a).count("sets/staged/") < FileAccess.get_file_as_string(from + "/" + b).count("sets/staged/"))
	for file: String in files:
		var text := FileAccess.get_file_as_string(from + "/" + file)
		for other: String in known: text = text.replace("sets/staged/%s.gd" % other, "sets/staged/%s.gd" % known[other])
		known[file.get_basename()] = "sent/%s_%s" % [file.get_basename(), text.md5_text().left(8)]
		var path := "res://game/sets/staged/%s.gd" % known[file.get_basename()]
		if FileAccess.file_exists(path): continue
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
	var mine := _now
	for scene: Dictionary in ask.scenes:
		if _now != mine or _gone(mine): return
		if scene.row.get("stage") is String:
			scene.row.stage = known.get(scene.row.stage, scene.row.stage)
			var script: GDScript = load("res://game/sets/staged/%s.gd" % scene.row.stage)
			if script == null or not script.can_instantiate():
				print("DOES NOT COMPILE: ", scene.row.stage)
				continue
		await _go(scene.land, float(ask.get("hour", 10.)))
		await _film(scene, ask, out)


func _film(scene: Dictionary, ask: Dictionary, out: String) -> void:
	var c: Node3D = game.cinema
	var id: String = scene.id
	for fact: String in scene.get("facts", {}): game.state.facts[fact] = scene.facts[fact]
	c.book[id] = scene.row
	game.open("scene")
	c.play(id)
	await physics_frame
	if c.id != id:
		print("%s did not begin" % id)
		return
	var shots: Array = c.book[id].shots
	var mine := _now
	if ask.get("list", false):
		var so_far := 0.
		for i in shots.size():
			print("%s #%d %s  from %.2f, %.2f s  %s" % [id, i, shots[i].get("beat", ""), so_far, c._length(shots[i]), "" if not shots[i].has("says") else shots[i].says[0][0] + ": " + shots[i].says[0][1]])
			so_far += c._length(shots[i])
	for i in shots.size():
		if c.id != id or _now != mine or _gone(mine): break
		if scene.only and not float(i) in scene.only or shots[i].get("title", false):
			c._next_shot()
			continue
		var long: float = c._length(shots[i])
		for share: float in _moments(ask, id, shots[i], long):
			# Three times as fast up to the last third of a second, in which cloth and eyes come to rest.
			while c.id == id and c._shot == i and c._time < share * long - .009:
				Engine.time_scale = 3. if share * long - c._time > .4 else 1.
				await physics_frame
			Engine.time_scale = 1.
			if c.id != id or c._shot != i: break
			Engine.time_scale = .0001
			await _draw("%s/%s_%02d_%s_%03d" % [out, id, i, shots[i].get("beat", ""), roundi(share * 100.)], ask.get("hands", false))
			Engine.time_scale = 1.
		if c.id == id and c._shot == i: c._next_shot()
	c.abort()
	game.open("")
	await physics_frame


## At which shares of the shot. Left alone: once in every picture there is in it.
func _moments(ask: Dictionary, id: String, shot: Dictionary, long: float) -> Array:
	if ask.get("at", []): return ask.at
	return preload("res://game/sets/cutaways.gd").parts(id, shot, long).map(func(p: Array) -> float: return lerpf(p[0], p[1], .6) / long)


func _draw(file: String, hands: bool) -> void:
	await _keep(file + ".jpg", 10)
	if not hands: return
	var c: Node3D = game.cinema
	var lens: Variant = c._film._screen if c._film else null
	if lens: lens.hide()
	_eye.environment = c._camera.environment
	_eye.near = .02
	_eye.far = c._camera.far
	for tag: String in c._cast:
		var p: Node3D = c._cast[tag].person
		if not p.is_visible_in_tree(): continue
		for side: String in ["L", "R"]:
			var at: Vector3 = p._world() * p._hand(side).origin
			if c._camera.is_position_behind(at): continue
			if not Rect2(-.05, -.06, 1.1, 1.12).has_point(c._camera.unproject_position(at) / Vector2(_screen.size_2d_override)): continue
			_eye.global_position = c._camera.global_position
			_eye.look_at(at, Vector3.UP)
			_eye.fov = clampf(rad_to_deg(2. * atan(.16 / _eye.global_position.distance_to(at))), 1., 70.)
			_eye.make_current()
			await _keep("%s_%s_%s.jpg" % [file, tag, side], 3)
	c._camera.make_current()
	if lens: lens.show()
	if c._stage and c._stage.contact: print(file.get_file(), "  ", c._stage.contact)


func _keep(file: String, turns: int) -> void:
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in turns:
		await process_frame
		RenderingServer.force_draw(false)
	_screen.get_texture().get_image().save_jpg(file, .9)
	_still = 0
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
