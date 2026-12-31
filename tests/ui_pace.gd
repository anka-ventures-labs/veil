extends "res://tests/game_lab.gd"
## Run unchanged against both trees. Use the project's measured frame loop
## to avoid double-counting draws dispatched by Godot itself.
const Pace := preload("res://addons/anka_world/lab/pace.gd")
var tick := 0


func _begin() -> void:
	seed(821)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.render_loop_enabled = false
	var screen := SubViewport.new()
	screen.size = Vector2i(1920, 1080)
	screen.size_2d_override = Vector2i(1440, 810)
	screen.size_2d_override_stretch = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	game = load("res://main.tscn").instantiate()
	game.testing = true
	game.greybox = "greybox" in OS.get_cmdline_user_args()
	screen.add_child(game)
	game.settings.change("quality", "Medium")
	game.settings.apply(screen, game.world)
	await seconds(.2)
	await fresh(16.)
	await put(game.ways.nearest(Vector3(38, 0, 1)), PI * .5)
	game.player.pitch = -.08
	for ward: String in ["Silk Market", "Old Quarter", "South Ward", "Grand Canal", "The Yamen"]: game.state.found[ward] = true
	game.guide.pin(-46, 14)
	await seconds(2.)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	print("UI PACE ", "greybox " if game.greybox else "city ", RenderingServer.get_current_rendering_method(), " ", screen.size, " ", game.settings.of("quality"))
	await _sample("hud", _look)
	game.open_book(0)
	tick = 0
	await _sample("map", _pan)
	screen.queue_free()
	for i in 3: await process_frame
	quit()


func _sample(label: String, step: Callable) -> void:
	var steady := "steady" in OS.get_cmdline_user_args()
	var result := await Pace.measure(self, step, 240 if steady else 60, 90 if steady else 20)
	print("UI PACE ", label, " ", result, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _look() -> void:
	game.player.yaw = PI * .5 + sin(tick * .06) * .21
	tick += 1


func _pan() -> void:
	var b: Control = game.ui.book
	b.zoom = 1.85 + .82 * sin(tick * .11)
	b.middle = Vector2(38 + 44 * sin(tick * .09), 1 + 36 * cos(tick * .09))
	tick += 1
