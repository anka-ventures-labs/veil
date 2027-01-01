extends "res://tests/game_lab.gd"
## Films scenes with their sound, picture by picture, however slow the machine is.
##   tools/godot.sh --resolution 1280x720 --write-movie FILM.avi --fixed-fps 60 --script res://tests/scene_film.gd -- [world] scene ...
## and what lies between "FROM" and "TO" of the log is the scene:
##   ffmpeg -ss FROM -to TO -i FILM.avi -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k FILM.mp4


const INTRODUCED := {"storm": ["Danny Owens", "Vega", "Eli Tang", "Captain Dolan", "Pike"], "found": ["Tian Lan", "Old Tian"], "wake": ["Auntie Zhou"]}


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	# The film as it is kept has 30 pictures a second: "fps=30" with --fixed-fps 30 draws no others.
	var rate := 60.
	for a: String in args: if a.begins_with("fps="): rate = a.trim_prefix("fps=").to_float()
	# A window that is covered, or a screen that sleeps, is not drawn any more,
	# and the film would go on with one still picture. So it is drawn here.
	RenderingServer.render_loop_enabled = false
	process_frame.connect(func() -> void: RenderingServer.force_draw(false, 1. / rate))
	game = load("res://main.tscn").instantiate()
	game.greybox = not "world" in args
	game.testing = true
	root.add_child(game)
	await seconds(.1)
	for id: String in args:
		if id.begins_with("land="): land = id.trim_prefix("land=")
		if id == "world" or "=" in id: continue
		var hour := id.get_slice(":", 1).to_float() if ":" in id else 10.
		id = id.get_slice(":", 0)
		await fresh(hour)
		var c: Node = game.cinema
		# Whoever the scenes before this one have introduced gets no second card.
		for before: String in INTRODUCED:
			if before == id: break
			for name_: String in INTRODUCED[before]: game.state.introduced[name_] = true
		game.open("scene")
		c.play(id)
		await physics_frame
		var from := Engine.get_process_frames()
		var shot := -1
		var set_: Node = c._prologue if c._prologue else c._stage if c._stage else c._call
		var marked := {}
		while c.id == id:
			if c._shot != shot:
				shot = c._shot
				var s: Dictionary = c.book[id].shots[shot]
				print("SHOT %.3f %s" % [(Engine.get_process_frames() - from) / rate, s.get("voice", s.get("beat", ""))])
			# Where the mouth is in its line, to be held against the sound of the film.
			var line: RefCounted = set_.speech.now if set_ else null
			if line and line.age > line.on:
				var third := int(3. * (line.age - line.on) / (line.off - line.on))
				if third < 3 and not marked.has(line.key + str(third)):
					marked[line.key + str(third)] = true
					print("MOUTH %.3f %s %.3f" % [(Engine.get_process_frames() - from) / rate, line.key, set_.speech.heard(line)])
			await physics_frame
		print("FILM %s FROM %.3f TO %.3f" % [id, from / rate, Engine.get_process_frames() / rate])
	quit()
