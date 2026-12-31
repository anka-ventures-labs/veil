extends "res://tests/game_lab.gd"

const Keys := preload("res://game/controls.gd")


func stroke_word(word: String) -> void:
	var event := Keys.event(word)
	event.pressed = true
	game._unhandled_input(event)
	event.pressed = false
	game._unhandled_input(event)


func play() -> void:
	await fresh(10.)
	var ui: Control = game.ui
	var b: Control = ui.book
	game.open_book(0)
	for i in 9:
		check(ui.tab == i, "Tab %s" % ui.TABS[i], ui.tab)
		stroke_word("key:69")
	check(ui.tab == 0, "Forward wrap")
	stroke_word("pad:9")
	check(ui.tab == 8, "Bumper wraps back")
	stroke_word("pad:10")
	check(ui.tab == 0, "Bumper wraps forward")
	game.open_book(4)
	game.story.learn("second_ledger")
	game.open_book(4)
	b.choose()
	check(game.page == "read", "Opens artifact")
	stroke_word("pad:1")
	check(ui.tab == 4, "Returns to Papers")
	game.open("")
	stroke_word("key:4194305")
	check(ui.tab == 4, "Pause recalls the last tab")
	game.state.found.clear()
	game.state.missions.act = 1
	game.state.facts.erase("ma.met")
	game.state.facts.erase("seen.shen")
	game.state.bonds.clear()
	game.state.facts.erase("mei.met")
	game.state.base = -1
	game.open_book(0)
	var names: Array = b.index().map(func(row: Array) -> String: return row[0])
	check(not "Mei" in names and not "Stone Ford" in names and not "War drum" in names, "Unmet people and unexplored places stay hidden", names)
	check(not game.story.court[0].name in names, "No unseen court identity")
	game.state.found["place hamlet"] = true
	game.state.facts["mei.met"] = true
	game.state.missions.act = 2
	game.court.settle()
	game.open_book(0)
	b.seek()
	b.words = "stone fo"
	b._look_up()
	check(b._finds.any(func(row: Array) -> bool: return row[0] == "Stone Ford"), "Found place")
	b.set_filter(2)
	check(b._finds.is_empty(), "People filter excludes places")
	b.words = "mei"
	b._look_up()
	check(b._finds.any(func(row: Array) -> bool: return row[0] == "Mei"), "Met person at work")
	b.set_filter(4)
	b.words = "food"
	b._look_up()
	check(b._finds.any(func(row: Array) -> bool: return row[0] == "Food store"), "Known services")
	b._go_to(0)
	check(game.state.tracked.begins_with("@") and b.zoom >= 2., "Jump sets a waypoint")
	b.clear_pin()
	check(game.state.tracked == "", "Explicit clear")
	b.middle = Vector2(32, 14)
	b.mark_centre()
	check(game.guide.target().get("kind") == "pin", "Set at crosshair")
	b.mark_centre()
	check(game.state.tracked == "", "Mark twice to remove")
	game.missions.begin("warm_room")
	game.open_book(0)
	b.set_filter(3)
	check(b._finds.any(func(row: Array) -> bool: return row[0] == game.missions.row("warm_room").title), "Active mission by title")
	game.open("controls")
	var page: Control = ui.page
	Keys.pad = false
	Keys.restore()
	page.listen("reload")
	stroke_word("key:69")
	check(page.pending == "key:69" and Keys.hint("use") == "E", "Warn before moving an occupied key")
	stroke_word(Keys.ESCAPE)
	check(page.catching == "" and Keys.hint("use") == "E", "Escape cancels a conflict")
	page.listen("reload")
	stroke_word("key:69")
	stroke_word("key:4194309")
	check(Keys.hint("reload") == "E" and Keys.words("use", 0).is_empty(), "Confirm moves only that binding")
	Keys.reset_action("use")
	check(Keys.hint("use") == "E" and Keys.words("reload", 0).is_empty(), "Reset one reclaims its defaults")
	Keys.restore()
	Keys.rebind("pause", Keys.event("key:80"))
	check(not Keys.rebind("use", Keys.event(Keys.ESCAPE)) and InputMap.event_is_action(Keys.event(Keys.ESCAPE), "pause"), "Escape is permanent")
	Keys.rebind("jump", Keys.event("mouse:3"))
	Keys.rebind("jump", Keys.event("pad:15"))
	Keys.rebind("look_left", Keys.event("axis:0-"))
	check(Keys.custom_look and InputMap.event_is_action(Keys.event("axis:0-"), "look_left"), "Controller look axis uses InputMap")
	game.settings.write(Keys)
	Keys.restore()
	var loaded := preload("res://game/settings.gd").new()
	loaded.read(Keys)
	Keys.install()
	Keys.pad = false
	check(Keys.expand("Press {jump}") == "Press Middle mouse", "Mouse prompt survives a settings reload")
	Keys.pad = true
	check(Keys.hint("jump") == Keys.name_of("pad:15"), "Controller prompt survives a settings reload")
	Keys.restore()
	check(Keys.hint("jump") == "A" and not Keys.custom_look, "Reset all restores the default gamepad")
	Keys.pad = false
	check(Keys.hint("jump") == "Space", "Reset all restores the default keyboard")
	game.open("bag")
	var bag: Control = ui.bag
	bag.at = bag.things().map(func(row: Dictionary) -> String: return row.icon).find("cracker")
	bag.prefer()
	check(game.wheel_item(7) == "cracker", "Preferred member of a shared slot")
	game.open("")
	# Exercise the two device columns for every action, including inputs
	# normally consumed before the active page and the old implicit camera.
	var broken := []
	for id: String in Keys.ACTIONS:
		Keys.restore()
		Keys.pad = false
		Keys.rebind(id, Keys.event("mouse:3"))
		if Keys.hint(id) != "Middle mouse": broken.append(id)
		Keys.pad = true
		Keys.rebind(id, Keys.event("pad:15"))
		if Keys.hint(id) != Keys.name_of("pad:15"): broken.append(id)
		Keys.reset_action(id)
		if Keys.words(id, 0) != Keys.ACTIONS[id][1] or Keys.words(id, 1) != Keys.ACTIONS[id][2]: broken.append(id)
	check(broken.is_empty(), "All 53 actions change and reset independently on both devices", broken)
	Keys.restore()
	Keys.pad = false
	var old := ConfigFile.new()
	old.set_value("settings", "text", 1.15)
	old.set_value("settings", "keys", {"glass": [["key:67"], []]})
	old.save(loaded.FILE)
	loaded.read(Keys)
	Keys.install()
	check(Keys.hint("glass") == "C" and loaded.of("text") == 1.15 and loaded.of("subtitle_size") == 1., "Legacy settings keep keys and inherit sizes")
	Keys.restore()
	game.settings.change("hud_size", 1.2)
	game.settings.change("subtitle_size", 1.4)
	game.settings.write(Keys)
	loaded.read(Keys)
	check(loaded.of("hud_size") == 1.2 and loaded.of("subtitle_size") == 1.4, "Size controls round trip")
	game.open_book(0)
	b.set_filter(0)
	stroke_word("pad:2")
	check(b.keyboard(), "Gamepad opens search keyboard")
	stroke_word("pad:0")
	check(b.words == "A", "Gamepad enters text")
	stroke_word("pad:1")
	check(not b.seeking and game.page == "map", "Back cancels text before leaving map")
	stroke_word("pad:1")
	check(game.page == "", "Back exits the map")
	game.open_book(2)
	b.at = b._friends().map(func(f: Dictionary) -> String: return f.id).find("mei")
	b.show_on_map()
	check(ui.tab == 0 and game.state.tracked == "mei", "Person opens their current location")
	stroke_word("pad:1")
	check(ui.tab == 3, "Back returns to the dossier")
	game.open_book(1)
	b.at = b._journal().map(func(r: Dictionary) -> String: return r.id).find("warm_room")
	b.show_on_map()
	check(ui.tab == 0 and game.missions.followed().id == "warm_room", "Mission links to the current objective")
	stroke_word("pad:1")
	check(ui.tab == 1, "Back returns to Missions")
