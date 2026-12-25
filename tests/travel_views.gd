extends "res://tests/game_lab.gd"
## Draws the page of places, the card of a journey, and the map of the second place.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/travel_views.gd -- OUT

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
	game.greybox = true
	game.testing = true
	screen.add_child(game)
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
