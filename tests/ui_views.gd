extends "res://tests/game_lab.gd"
## tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/ui_views.gd -- OUT world
const Touch := preload("res://ui/touch.gd")
var screen := SubViewport.new()
var out := ""
var touch: Control
var phone := false
var only: Array = []


func _begin() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	phone = "phone" in args
	only = Array(args.slice(1)).filter(func(a: String) -> bool: return a not in ["world", "phone", "wide"])
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	seed(821)
	screen.size = Vector2i(844,390) if phone else Vector2i(1280, 720)
	screen.size_2d_override = Vector2i(1753, 810) if phone else Vector2i(1440, 810)
	screen.size_2d_override_stretch = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	game = load("res://main.tscn").instantiate()
	game.testing = true
	game.greybox = not "world" in args
	screen.add_child(game)
	game.settings.change("quality", "Low")
	game.settings.apply(screen, game.world)
	await seconds(.15)
	await fresh(15.4)
	await put(game.ways.nearest(Vector3(38, 0, 1)), PI * .5)
	game.player.pitch = -.08
	await seconds(1.3)
	var state: RefCounted = game.state
	for id: String in ["field_note", "second_ledger", "debt_note", "petition_form", "muster", "tax_roll"]: game.story.learn(id)
	for ward: String in ["Silk Market", "Old Quarter", "South Ward", "Grand Canal", "The Yamen"]: state.found[ward] = true
	for id: String in ["mei", "lan", "ma", "su", "zhou", "tian"]: state.facts[id + ".met"] = true
	state.bonds["ma"] = 2
	state.missions.act = 2
	state.missions.at = {"knot": 1, "stamp": 0}
	state.missions.done = ["barrow", "teahouse"]
	state.missions.followed = "knot"
	state.bag.merge({"coin": 21, "timber": 9, "salvage": 6, "rounds": 11, "medicine": 1, "stone": 3, "cracker": 1, "thunder": 1}, true)
	state.clothes = ["field", "townsman", "servant", "monk"]
	game.notices.clear()
	game.guide.cards.clear()
	game.lessons.row = {}
	for i in game.ui.TABS.size():
		var tab: String = game.ui.TABS[i].to_lower()
		if only.is_empty() or tab in only:
			game.ui.switch(i)
			if tab == "people":
				game.ui.book.at = 1
			await capture(tab)
	# Keep the extra phone examples together with the three main sizes.
	if only.is_empty() or "examples" in only:
		var full_matrix := not phone
		phone = true
		game.open_book(2)
		game.ui.book.at = 0
		await capture("standing")
		game.open_book(0)
		var book: Control = game.ui.book
		for level: float in [.34, .65, 1., 1.45, 2., 2.8, 3.65, 4.5, 6.]:
			book.zoom = level
			book.queue_redraw()
			await process_frame
			await process_frame
			for i in book._label_boxes.size():
				for k in i: assert(not book._label_boxes[i].intersects(book._label_boxes[k]))
		book.zoom = 1.15
		if book.panel_open: book.toggle_panel()
		await capture("town")
		book.toggle_legend()
		await capture("legend")
		book.toggle_legend()
		book.set_filter(5)
		await capture("field")
		phone = not full_matrix
	if not only.is_empty() and not only.any(func(a: String) -> bool: return a in ["play", "combat", "dialogue", "scene"]):
		await _finish()
		return
	game.open("")
	game.guide.pin(-46, 14)
	game.note("Your waypoint is marked.")
	await capture("play")
	game.draw_rifle(true)
	await seconds(.9)
	var guard := one_guard(game.ways.nearest(game.player.global_position + Vector3(-5, 0, .6)))
	guard.spot()
	game.player.hurt(20., guard.global_position)
	await seconds(.22)
	await capture("combat")
	if not only.is_empty() and not "dialogue" in only and not "scene" in only:
		await _finish()
		return
	await fresh(14.)
	var ma: Node3D = game.court.who("ma")
	await put(game.ways.nearest(ma.global_position + Vector3(-1.4, 0, 1.0)))
	aim_at(ma.eye())
	await seconds(.6)
	game.talk(ma)
	await seconds(1.2)
	await capture("dialogue")
	if not only.is_empty() and not "scene" in only:
		await _finish()
		return
	await fresh(10.)
	game.tales.append("wake")
	await until(func() -> bool: return game.page == "scene" and game.cinema.words != "" and game.cinema.black <= 0., 25.)
	await capture("scene")
	game.cinema.abort()
	await _finish()


func _finish() -> void:
	screen.queue_free()
	for i in 4: await process_frame
	quit()


func capture(label: String) -> void:
	var sizes := [Vector2i(1280,720), Vector2i(1920,1080), Vector2i(844,390)]
	if phone: sizes = [Vector2i(844,390)]
	if "wide" in OS.get_cmdline_user_args(): sizes = [Vector2i(2560,1440), Vector2i(2520,1080)]
	if not only.is_empty() and not label in only and not ("examples" in only and label in ["standing", "town", "legend", "field"]): return
	for dim: Vector2i in sizes:
		screen.size = dim
		screen.size_2d_override = Vector2i(roundi(810. * dim.x / dim.y), 810)
		if dim.x == 844:
			touch = Touch.new()
			touch.game = game
			game.ui.get_parent().add_child(touch)
		game.ui.current().queue_redraw()
		game.ui.hud.queue_redraw()
		screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in (5 if label in ["people","play","combat","dialogue","scene"] else 3):
			await process_frame
			RenderingServer.force_draw(false)
		if label == "map":
			var labels: Array = game.ui.book._label_boxes
			for i in labels.size():
				for k in i: assert(not labels[i].intersects(labels[k]))
		if dim.x == 844 and game.ui.tab >= 0:
			for rect: Rect2 in game.ui.tabs + game.ui.current()._boxes:
				assert(minf(rect.size.x, rect.size.y) >= 92., label + " has a small touch target")
		var image := screen.get_texture().get_image()
		image.save_jpg("%s/%d-%s.jpg" % [out, dim.x, label], .47)
		print(dim.x, " ", label, " ", game.page)
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if touch:
			touch.free()
			touch = null
