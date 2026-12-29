extends "res://tests/game_lab.gd"
## tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/eli_views.gd -- OUT
var screen := SubViewport.new()
var lens := Camera3D.new()
var out: String
var failed_capture := false


func _begin() -> void:
	if not OS.get_user_data_dir().contains("veil-test") or OS.get_cmdline_user_args().is_empty():
		printerr("Use an isolated veil-test profile and supply an output directory.")
		quit(1)
		return
	seed(821)
	out = OS.get_cmdline_user_args()[0]
	RenderingServer.render_loop_enabled = false
	screen.size = Vector2i(1280, 720)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(screen)
	game = load("res://main.tscn").instantiate()
	game.testing = true
	screen.add_child(game)
	screen.add_child(lens)
	lens.near = .025
	await seconds(.2)
	await fresh(15.25)
	await put(game.MARKET_CENTRE, 1.45)
	await empty_streets()
	await seconds(1.)
	var p: Node3D = game.player.person
	preload("res://game/sets/squad.gd").on_road(p, "townsman", true)
	await seconds(.3)
	_portrait(p, Vector3(.34, .025, -1.03))
	await _shoot("market-portrait")
	_frame(p, p.global_position + Vector3.UP * .91, Vector3(-1.1,.16,-3.55), 31.)
	await _shoot("market-standing")
	game.state.hour = 20.75
	game._set_clock()
	await put(Vector3(38, 0, 1), 1.65)
	await seconds(2.)
	_portrait(p, Vector3(-.28, -.04, -1.14))
	await _shoot("lantern-street")
	game.to_title()
	await seconds(.2)
	var pages := preload("res://ui/pages.gd").new(game)
	pages.rows("practice")[1].act.call()
	await seconds(.55)
	p = game.player.person
	p.raise("fists")
	for i in 12: p._advance(1. / 60.)
	# The behind-player depth pass is tied to the gameplay camera.
	if game.view._lights.screen: game.view._lights.screen.hide()
	_frame(p, p.head() - Vector3.UP * .145, Vector3(-.67,.045,-1.47), 29.)
	await _shoot("practice")
	game.to_title()
	await seconds(.2)
	await fresh(11.)
	game.tales.append("wake")
	await seconds(.4)
	for i in 5: game.cinema._next_shot()
	await seconds(1.3)
	p = game.cinema._cast.me.person
	_portrait(p, Vector3(-.36,.08,-.94))
	await _shoot("wake")
	game.cinema.finish()
	screen.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed_capture else 0)


func _portrait(p: Node3D, offset: Vector3) -> void:
	_frame(p, p.head() - Vector3.UP * .048, offset, 26.)


func _frame(p: Node3D, centre: Vector3, offset: Vector3, angle: float) -> void:
	p.show()
	lens.fov = angle
	lens.global_position = centre + p.global_basis * offset
	lens.look_at(centre)
	lens.force_update_transform()
	lens.make_current()


func _shoot(label: String) -> void:
	paused = true
	game.ui.hide()
	for k in 5:
		await process_frame
		lens.make_current()
		RenderingServer.force_draw(false)
	var image := screen.get_texture().get_image()
	var error := image.save_png(out.path_join(label + ".png"))
	if error != OK or image.get_size() != screen.size: failed_capture = true
	print(label, " ", image.get_size(), " ", error_string(error))
	paused = false
