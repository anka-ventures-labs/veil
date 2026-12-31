extends "res://tests/game_lab.gd"

const Keys := preload("res://game/controls.gd")


func press(word: String) -> void:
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
		press("key:69")
	check(ui.tab == 0, "Forward wrap")
	press("pad:9")
	check(ui.tab == 8, "Bumper wraps back")
	press("pad:10")
	check(ui.tab == 0, "Bumper wraps forward")
	game.open_book(4)
	game.story.learn("second_ledger")
	game.open_book(4)
	b.choose()
	check(game.page == "read", "Opens artifact")
	press("pad:1")
	check(ui.tab == 4, "Returns to Papers")
	game.open("")
	press("key:4194305")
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
