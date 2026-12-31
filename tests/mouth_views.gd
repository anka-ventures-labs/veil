extends "res://tests/game_lab.gd"
## Large pictures of a mouth while it forms m, f, oo, ee and ah, for everybody
## who speaks in the opening and in Act V, taken from the scenes themselves.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/mouth_views.gd -- OUT [speaker ...]
## or picture by picture round one moment of a line:
##   ... -- OUT line=brake:0.02:0.30
## or a scene of the squad without recordings (game/sets/mime.gd):
##   ... -- OUT scene=reunion
const Lips := preload("res://game/sets/lips.gd")
const SCENES := ["storm", "found", "wake", "end_weather_home"]
## Which track of performances.json has its height in each.
const SOUNDS := {"m": 4, "f": 5, "oo": 2, "ee": 3, "ah": 1}
var screen: SubViewport
var c: Node
var out := ""
var lens := Camera3D.new()
## The second of the line that stands still while it is drawn.
var hold := -1.


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	screen = SubViewport.new()
	screen.size = Vector2i(480, 480)
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	game = load("res://main.tscn").instantiate()
	game.greybox = true
	game.testing = true
	screen.add_child(game)
	await seconds(0.1)
	await fresh(9.)
	c = game.cinema
	screen.add_child(lens)
	lens.fov = 28.
	lens.near = .01
	var tracks: Dictionary = game.story.read("performances")
	for a: String in args.slice(1):
		if a.begins_with("scene="):
			await _unheard(a.get_slice("=", 1))
			quit()
			return
	var line := ""
	var span := Vector2()
	var only := []
	for a: String in args.slice(1):
		if a.begins_with("line="):
			line = a.get_slice("=", 1).get_slice(":", 0)
			span = Vector2(a.get_slice(":", 1).to_float(), a.get_slice(":", 2).to_float())
		elif not a.begins_with("--"): only.append(a)
	# For every speaker the best moment of each sound, over all his lines.
	var best := {}
	var wanted := {}
	for id: String in SCENES:
		for s: Dictionary in c.book[id].shots:
			if not s.has("voice"): continue
			var tag: String = s.says[0][0]
			if line != "":
				if s.voice == line: wanted[line] = range(int(span.x * 60.), int(span.y * 60.) + 1).map(func(i: int) -> Array: return [i / 60., "%s_%03d" % [line, i]])
				continue
			if not only.is_empty() and not tag in only : continue
			var t: Array = tracks[s.voice]
			for sound: String in SOUNDS:
				var row: Array = t[SOUNDS[sound]]
				for i in range(6, row.size() - 6):
					# The clearest: at its height, held, and nothing else going on.
					var much: float = row[i] + .5 * (row[i - 2] + row[i + 2])
					if sound != "m": much -= 2. * (t[4][i] + (t[5][i] if sound != "f" else 0))
					if sound == "ee": much += .4 * t[1][i] - t[2][i]
					if sound == "ah": much -= .5 * t[2][i]
					var key: String = tag + "_" + sound
					# Not everybody has an f to say.
					if row[i] < (35 if sound != "oo" else 45): continue
					# Behind the bank of the greybox field nobody is seen from so near.
					if s.voice in ["brother", "watch_fear"]: continue
					if not best.has(key) or much > best[key][0]: best[key] = [much, s.voice, i / 60.]
	for key: String in best: wanted.get_or_add(best[key][1], []).append([best[key][2], key])
	for id: String in SCENES:
		if not c.book[id].shots.any(func(s: Dictionary) -> bool: return wanted.has(s.get("voice", ""))): continue
		if c.id != "": c.abort()
		game.open("scene")
		c.play(id)
		var speech: Node = (c._prologue if c._prologue else c._call).speech
		speech.ear = func(l: RefCounted) -> float: return hold if hold >= 0. else l.age
		while c.id == id:
			var s: Dictionary = c.book[id].shots[c._shot]
			if not wanted.has(s.get("voice", "")):
				# People take their places in half a second.
				await seconds(.05)
				if c.id == id: c._next_shot()
				continue
			var due: Array = wanted[s.voice]
			due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			var at: int = c._shot
			while c.id == id and c._shot == at and not due.is_empty():
				await physics_frame
				if speech.now and speech.now.age >= due[0][0]:
					var one: Array = due.pop_front()
					hold = one[0] - speech.AHEAD
					for k in 3: await physics_frame
					await _draw(speech.now.tag, one[1])
					hold = -1.
			if c.id == id and c._shot == at: c._next_shot()
	quit()


## The first clear one of each sound, by everybody who speaks.
func _unheard(id: String) -> void:
	game.court.who("vega" if id != "end_legacy_thunder_master_with" else "pike").visible = true
	game.open("scene")
	c.play(id)
	var speech: Node = c._mime.speech
	var done := {}
	while c.id == id:
		await physics_frame
		if c.id != id or speech.now == null: continue
		for sound: String in SOUNDS:
			var key: String = id + "_" + speech.now.tag + "_" + sound
			if done.has(key) or speech.now.read(SOUNDS[sound] - 1, speech.now.age) < (.8 if sound in ["m", "f"] else .7): continue
			done[key] = true
			hold = speech.now.age
			speech.ear = func(_l: RefCounted) -> float: return hold
			for k in 3: await physics_frame
			await _draw(speech.now.tag, key)
			speech.now.age = hold
			speech.ear = Callable()


func _draw(tag: String, name_: String) -> void:
	var p: Node3D = c._cast[tag].person
	var head: Transform3D = p._world() * p._bones.get_bone_global_pose(p._id.Head)
	var jaw: Vector3 = p._world() * p._bones.get_bone_global_pose(p._id.MJaw).origin
	var ahead := head.basis.orthonormalized()
	# A little from the side, where the lens would be.
	var from := jaw + ahead * Vector3(.075, .012, .27)
	lens.global_position = from
	lens.look_at(jaw + ahead * Vector3(0, -.002, .08), ahead.y)
	lens.make_current()
	for l: Node in game.find_children("*", "CanvasLayer", true, false): l.hide()
	if c._prologue and c._prologue._glass: c._prologue._glass.hide()
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in 4:
		await process_frame
		RenderingServer.force_draw(false)
	screen.get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	c._camera.make_current()
