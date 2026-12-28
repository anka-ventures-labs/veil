extends "res://tests/game_lab.gd"
## Buying, making, building, sleeping, and every page on the screen.


func play() -> void:
	await _trade()
	await _home()
	await _pages()


func _trade() -> void:
	part("Trade and making")
	await fresh(10.0)
	await empty_streets()
	game.state.bag.coin = 200
	check(not game.economy.buy("hook") and game.state.bag.coin == 200, "no early hook")
	game.state.missions.done.append_array(["barrow","borrowed_coat","back_way"])
	var had: Dictionary = game.state.bag.duplicate()
	for item: String in game.story.goods.trade:
		var cost: int = game.economy.price(item, true)
		var coin: int = game.state.bag.coin
		if not game.economy.buy(item) or game.state.bag.coin != coin - cost or game.state.bag[item] <= had.get(item, 0): check(false, "buying " + item)
		if item in ["timber", "salvage", "medicine", "rounds"] and game.economy.price(item, false) >= cost: check(false, item + " sells for more than it costs")
	game.state.bag.coin = 0
	check(not game.economy.buy("rounds"), "nothing is given away")
	game.state.bag.timber = 40
	game.state.bag.salvage = 40
	game.state.bag.coin = 40
	game.state.tier = 2
	game.state.base = 0
	game.state.health = 40.0
	game.state.facts["has.vest"] = true
	for r: Dictionary in game.story.goods.recipes:
		var before: Dictionary = game.state.bag.duplicate()
		for item: String in r.takes: game.state.bag[item] = maxi(game.state.bag.get(item, 0), int(r.takes[item]))
		check(game.economy.make(r), "%s can be made" % r.name)
		if before.is_empty(): return
	check(game.state.armor == 60.0, "and the armor is mended", game.state.armor)
	var ma: Node3D = game.court.who("ma")
	await put(game.ways.nearest(ma.global_position + Vector3(0.8, 0, 1.0)))
	check(use_named("Speak to Ma"), "the trader talks", ma.stop)
	check(game.state.know("ma.met"), "and then he is known")
	game.speak("")


func _home() -> void:
	part("A place to hide")
	await fresh(21.0)
	await empty_streets()
	var m: Dictionary = game.marks.of("hideout")[0]
	await put(game.ways.nearest(m.at))
	check(use_named("Look over this place") and game.page == "hideout", "an empty house can be looked over")
	check(not game.build(), "it costs timber")
	game.state.bag.timber = 40
	game.state.bag.salvage = 40
	for i in 3: check(game.build() and game.state.tier == i + 1, "level %d is built" % (i + 1))
	check(not game.build(), "and there is no more")
	game.state.health = 30.0
	var day: int = game.state.day
	game.wait_until(8.0, true)
	check(game.state.day == day + 1 and absf(game.state.hour - 8.0) < 0.1 and game.state.health > 80.0, "sleeping brings the morning and mends", [game.state.day, game.state.hour, game.state.health])
	check(game.page == "" and game.crowd.people.size() > 30, "with people in the streets", game.crowd.people.size())
	game.player.hurt(500.0, Vector3.ZERO)
	check(game.player.gone, "beaten down")
	check(await until(func() -> bool: return not game.player.gone, 8.0) and game.at_home(), "one wakes at home", game.player.global_position)


func _pages() -> void:
	part("Pages")
	await fresh(10.0)
	game.state.bag.coin = 30
	game.story.learn("second_ledger")
	game.reading = "second_ledger"
	game.talk_about("board", null)
	game.talking.site = 0
	var ui: Control = game.ui
	for page: String in ["title", "pause", "level", "slots", "settings", "sound", "keys", "credits", "controls", "trade", "hideout", "wait", "talk", "read", "leave"]:
		game.open(page)
		var n: int = ui.page.rows.size()
		var started: int = ui.page.at
		press_key(KEY_DOWN)
		check(n > 0 and ui.page.visible and (n < 3 or ui.page.at != started), "%s: %d choices" % [page, n])
		await physics_frame
	game.open("settings")
	var before: String = game.settings.of("quality")
	ui.page.at = 1
	press_key(KEY_RIGHT)
	check(game.settings.of("quality") != before, "a setting moves", [before, game.settings.of("quality")])
	press_key(KEY_LEFT)
	press_key(KEY_ESCAPE)
	check(game.page == "pause", "Escape goes back one page", game.page)
	press_key(KEY_ESCAPE)
	check(game.page == "", "and then to the city", game.page)
	game.open("map")
	check(ui.book.visible and game.state.know("did.map"), "the map opens")
	for leaf in 3:
		press_key(KEY_E)
		press_key(KEY_DOWN)
	press_key(KEY_ESCAPE)
	check(game.page == "", "and shuts")
	game.open("pause")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	pad.pressed = true
	game._unhandled_input(pad)
	check(game.page == "", "a gamepad does the same")
	game.open("leave")
	ui.page.at = 1
	press_key(KEY_ENTER)
	check(game.page == "epilogue" and ui.page.pages.closing.size() > 5, "leaving tells the end")
	for i in ui.page.pages.closing.size(): press_key(KEY_ENTER)
	check(game.page == "title", "and comes back to the title", game.page)


func press_key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	game._unhandled_input(e)
