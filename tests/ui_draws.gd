extends "res://tests/game_lab.gd"
## Counts 2D interface draw calls in play on a phone and fails above BUDGET.
##   bash tools/godot.sh --rendering-method gl_compatibility --fixed-fps 60 --audio-driver Dummy --script res://tests/ui_draws.gd

const Touch := preload("res://ui/touch.gd")
const BUDGET := 25
const PHONE := [874, 402, 62, 21, 2.0]
const TABLET := [1210, 834, 0, 20, 1.0]

var _bad := 0


func _begin() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP ui_draws: headless renderer reports 0 draw calls; run with --rendering-method gl_compatibility")
		quit(0)
		return
	RenderingServer.render_loop_enabled = false
	seed(821)
	var screen := SubViewport.new()
	screen.size_2d_override_stretch = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen.disable_3d = true
	root.add_child(screen)
	_fit(screen, PHONE)
	game = load("res://main.tscn").instantiate()
	game.testing = true
	game.greybox = true
	screen.add_child(game)
	await seconds(0.15)
	await fresh(15.4)
	var touch := Touch.new()
	touch.game = game
	game.ui.get_parent().add_child(touch)
	game.fingers = touch
	_resize_touch(screen, touch, PHONE)
	await put(game.ways.nearest(Vector3(38, 0, 1)), PI * 0.5)
	game.player.pitch = -0.08
	await seconds(1.0)
	game.notices.clear()
	game.guide.cards.clear()
	game.lessons.row = {}

	await _check_state(screen, touch, "calm")

	# Moving stick every frame must not re-render static buttons.
	touch.stick = touch._home + Vector2(20, -30)
	await _check_state(screen, touch, "calm_moving_stick", true)
	touch.stick = touch._home
	touch.knob = touch._home

	# Speech subtitle, top notice and interaction prompt.
	var speaker: Node3D = game.court.folk[0] if not game.court.folk.is_empty() else null
	game.notices.append({"text": "The gate closes at dusk.", "left": 3.0})
	if speaker: game.spoken.append({"who": speaker, "text": "Stay close to the wall and keep your head down.", "left": 3.0})
	game.reach.use = {"label": "Speak to Old Tian", "act": Callable()}
	await _check_state(screen, touch, "calm_speech_prompt")
	game.notices.clear()
	game.spoken.clear()
	game.reach.use = {}

	# Transparency change must still settle under budget.
	game.settings.change("touch_clear", 0.5)
	await _check_state(screen, touch, "calm_clear_50")
	game.settings.change("touch_clear", 0.0)

	# Fight state.
	var guard := one_guard(game.ways.nearest(game.player.global_position + Vector3(-3, 0, 0.3)))
	guard.spot()
	await seconds(0.5)
	await _check_state(screen, touch, "fight")

	# Held fight button (steady while held & turning).
	if touch.boxes.has("fire"):
		var ev := InputEventScreenTouch.new()
		ev.index = 7
		ev.position = touch.boxes.fire.get_center()
		ev.pressed = true
		touch._input(ev)
		await _check_state(screen, touch, "fight_pressed")
		ev.pressed = false
		touch._input(ev)

	# Gun state.
	give_guns()
	game.draw_rifle(true)
	await seconds(0.9)
	await _check_state(screen, touch, "gun")

	# Scope state.
	game.player.scoped = true
	await seconds(0.5)
	await _check_state(screen, touch, "scope")

	# Adjust state.
	touch.fine = true
	await _check_state(screen, touch, "adjust")
	touch.fine = false
	game.player.scoped = false
	game.draw_rifle(false)

	# Practice duel state.
	game.practice("duel")
	await seconds(0.3)
	await _check_state(screen, touch, "practice_duel")

	# Tools (More) overlay.
	touch.more = true
	await _check_state(screen, touch, "tools")
	touch.more = false

	# Arrange overlay.
	touch.arrange()
	await _check_state(screen, touch, "arrange")
	touch.arranging = false

	# Tablet resize check.
	_fit(screen, TABLET)
	_resize_touch(screen, touch, TABLET)
	await _check_state(screen, touch, "tablet_practice")

	screen.queue_free()
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	print("UI_DRAWS_SUMMARY failed=%d budget=%d" % [_bad, BUDGET])
	quit(1 if _bad > 0 else 0)


func _fit(screen: SubViewport, spec: Array) -> void:
	var high := maxf(810.0, 1440.0 * spec[1] / spec[0])
	screen.size = Vector2i(Vector2(spec[0], spec[1]) * spec[4])
	screen.size_2d_override = Vector2i(roundi(high * spec[0] / spec[1]), roundi(high))


func _resize_touch(screen: SubViewport, touch: Control, spec: Array) -> void:
	touch.told = "0,%d,%d,%d,%d,%d" % [spec[2], spec[3], spec[2], spec[0], spec[1]]
	touch.size = Vector2(screen.size_2d_override)
	touch._resize()


func _check_state(screen: SubViewport, touch: Control, label: String, keep_moving := false) -> void:
	touch._layout()
	game.ui.hud.queue_redraw()
	touch._again()
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var steady_draws := 0
	var steady_tris := 0
	for i in 4:
		if keep_moving:
			touch.knob = touch.stick + Vector2(30 + i * 6, -50)
			touch.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		if i == 3:
			steady_draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			steady_tris = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var ok := steady_draws > 0 and steady_draws <= BUDGET
	if not ok: _bad += 1
	print("%s %-20s draws=%-3d (budget<=%d) tris=%-6d" % ["OK  " if ok else "FAIL", label, steady_draws, BUDGET, steady_tris])
