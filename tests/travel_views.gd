extends "res://tests/game_lab.gd"
## Draws the page of places, the card of a journey, and the map of the second place.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/travel_views.gd -- OUT [world]
## With `world` only the second place, as it is, with its people: the street, the fort's street, the inn.
## `arrival` with it draws the scene of coming there instead.
## `fact=...` sets a fact first, `only=avenue` draws that one alone.
## `place=ID` for another than the second, `hour=21` for another hour.

const PEOPLE := {
	"border": [["street", Vector3(30, 0, 0.6), Vector3(60, 0, 0)], ["fort", Vector3(-46, 0, 1.0), Vector3(-90, 0, 6)], ["inn", Vector3(117, 0, 36), Vector3(112, 0, 66)], ["road", Vector3(200, 0, 2), Vector3(150, 0, 0)]],
	"capital": [["avenue", Vector3(1, 0, 70), Vector3(-1, 0, 20)], ["west_market", Vector3(-93, 0, 82), Vector3(-90, 0, 40)], ["harbour", Vector3(-70, 0, 290.5), Vector3(-120, 0, 291)], ["reeds", Vector3(-120, 0, 160), Vector3(-160, 0, 160)], ["opera", Vector3(52, 0, 75), Vector3(60, 0, 52)], ["great_court", Vector3(12, 0, -156), Vector3(-2, 0, -222)], ["kitchen_yard", Vector3(-70, 0, -212), Vector3(-100, 0, -222)]]}

func _begin() -> void:
	seed(821)
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var screen := SubViewport.new()
	screen.size = Vector2i(1280, 720)
	screen.size_2d_override = Vector2i(1440, 810)
	screen.size_2d_override_stretch = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	game = load("res://main.tscn").instantiate()
	var real: bool = "world" in OS.get_cmdline_user_args()
	game.greybox = not real
	game.testing = true
	screen.add_child(game)
	if real:
		game.settings.change("quality", "Low")
		game.settings.apply(screen, game.world)
	await seconds(0.1)
	await fresh(9.0)
	var to := "border"
	var hour := 10.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("place="): to = a.trim_prefix("place=")
		if a.begins_with("hour="): hour = a.trim_prefix("hour=").to_float()
		if a.begins_with("fact="): game.state.facts[a.trim_prefix("fact=")] = true
	game.state.facts["place.%s.open" % to] = true
	var shoot := func(name_: String) -> void:
		screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for k in 3:
			await process_frame
			RenderingServer.force_draw(false)
		screen.get_texture().get_image().save_png("%s/%s.png" % [out, name_])
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if real:
		game.state.reached[to] = true
		await game.travel.go(to)
		game.wait_until(hour, false)
		game.player.puppet = true
		if "arrival" in OS.get_cmdline_user_args():
			# The scene that greets him there, each picture of it in the middle.
			var id := "arrive_" + to
			game.tales.append(id)
			await seconds(0.05)
			for i: int in game.cinema.book[id].shots.size():
				print(id, " ", i, " ", game.page, " ", game.cinema._shot)
				await seconds(minf(game.cinema._length(game.cinema.book[id].shots[i]) * 0.55, 4.0))
				await shoot.call("%s_%d" % [id, i])
				game.cinema._next_shot()
			quit()
			return
		for row: Array in PEOPLE[to]:
			var asked := Array(OS.get_cmdline_user_args())
			if asked.any(func(a: String) -> bool: return a.begins_with("only=")) and not "only=" + row[0] in asked: continue
			await put(game.ways.nearest(row[1]), atan2(row[1].x - row[2].x, row[1].z - row[2].z))
			await seconds(6.0)
			await shoot.call("people_%s_%d" % [row[0], hour])
		quit()
		return
	game.open("map")
	await shoot.call("map_first")
	game.open("")
	await put(game.travel.stops()[0].at)
	game.reach.look()
	await seconds(0.3)
	await shoot.call("stop")
	game.open("places")
	await shoot.call("places")
	game.travel.trip = {"from": "lingzhou", "to": to, "hours": 16.0, "done": 0.6}
	game.open("journey")
	game.ui.roads._shown = 0.6
	await shoot.call("journey")
	game.travel.trip = {}
	game.open("")
	await game.travel.go(to)
	game.wait_until(10.0, false)
	for w: Dictionary in game.world.plan.districts: game.state.found[w.name] = true
	for i in 30: game._learn_places()
	game.open("map")
	await shoot.call("map_" + to)
	game.open("")
	await put(game.ways.nearest(PEOPLE[to][0][1]), -PI * 0.5)
	await seconds(0.6)
	await shoot.call("hud_" + to)
	quit()
