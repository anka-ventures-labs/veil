extends "res://tests/game_lab.gd"
## Draws the middle of every picture of the scenes that are watched.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/scene_views.gd -- OUT world [Low] [far] scene[:hour] ...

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
	game.greybox = not "world" in args
	game.testing = true
	screen.add_child(game)
	if "Low" in args:
		game.settings.change("quality", "Low")
		game.settings.apply(screen, game.world)
	await seconds(0.1)
	for a: String in args.slice(1):
		# "land=border": what follows is of that place.
		if a.begins_with("land="): land = a.trim_prefix("land=")
		if a in ["world", "Low", "far"] or a.begins_with("land="): continue
		await fresh(a.get_slice(":", 1).to_float() if ":" in a else 10.0)
		var id := a.get_slice("#", 0).get_slice(":", 0)
		game.tales.append(id)
		await seconds(0.05)
		var n: int = game.cinema.book[id].shots.size()
		for i in n:
			# "scene#2" draws that picture of it alone.
			if "#" in a and i != a.get_slice("#", 1).to_int():
				game.cinema._next_shot()
				continue
			var s: Dictionary = game.cinema.book[id].shots[i]
			# Before a cutaway, then in it: a shot with an insert is two pictures.
			var first: float = s.insert.at * 0.6 if s.has("insert") else minf(game.cinema._length(s) * 0.55, 4.0)
			await seconds(first)
			if game.cinema.id != id or game.cinema._shot != i: continue
			# "far": as it looked when faces were left to the distance from the player.
			if "far" in args: for c: Dictionary in game.cinema._cast.values(): c.person.detail(2)
			await _draw(screen, "%s/%s_%02d.png" % [args[0], id, i])
			if s.has("insert") and game.cinema.id == id and game.cinema._shot == i:
				await seconds(maxf(0.05, s.insert.at + (s.time - s.insert.at) * 0.5 - game.cinema._time))
				if game.cinema.id == id and game.cinema._shot == i: await _draw(screen, "%s/%s_%02di.png" % [args[0], id, i])
			game.cinema._next_shot()
		if game.page == "scene": game.cinema.finish()
	quit()


## Light in the air gathers over several pictures, so the last of a few is kept.
func _draw(screen: SubViewport, file: String) -> void:
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in 10:
		await process_frame
		RenderingServer.force_draw(false)
	screen.get_texture().get_image().save_png(file)
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
