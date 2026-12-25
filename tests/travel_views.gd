extends "res://tests/game_lab.gd"
## Draws the page of places, the card of a journey, and the map of the second place.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/travel_views.gd -- OUT [world]
## With `world` only the second place, as it is, with its people: the street, the fort's street, the inn.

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
	game.state.facts["place.border.open"] = true
	var shoot := func(name_: String) -> void:
		screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for k in 3:
			await process_frame
			RenderingServer.force_draw(false)
		screen.get_texture().get_image().save_png("%s/%s.png" % [out, name_])
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if real:
		game.state.reached["border"] = true
		await game.travel.go("border")
		game.wait_until(10.0, false)
		game.player.puppet = true
		for row: Array in [["people_street", Vector3(30, 0, 0.6), Vector3(60, 0, 0)], ["people_fort", Vector3(-46, 0, 1.0), Vector3(-90, 0, 6)], ["people_inn", Vector3(117, 0, 36), Vector3(112, 0, 66)], ["people_road", Vector3(200, 0, 2), Vector3(150, 0, 0)]]:
			await put(game.ways.nearest(row[1]), atan2(row[1].x - row[2].x, row[1].z - row[2].z))
			await seconds(6.0)
			await shoot.call(row[0])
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
	game.travel.trip = {"from": "lingzhou", "to": "border", "hours": 16.0, "done": 0.6}
	game.open("journey")
	game.ui.roads._shown = 0.6
	await shoot.call("journey")
	game.travel.trip = {}
	game.open("")
	await game.travel.go("border")
	game.wait_until(10.0, false)
	for w: Dictionary in game.world.plan.districts: game.state.found[w.name] = true
	for i in 30: game._learn_places()
	game.open("map")
	await shoot.call("map_border")
	game.open("")
	await put(game.ways.nearest(Vector3(30, 0, 0)), -PI * 0.5)
	await seconds(0.6)
	await shoot.call("hud_border")
	quit()
