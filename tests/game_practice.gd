extends "res://tests/game_lab.gd"
## Title practice uses Freeflow's rooms and must never write campaign saves.

func play() -> void:
	var pages := preload("res://ui/pages.gd").new(game)
	var rows: Array = pages.rows("practice")
	check(rows.size() == 14, "Twelve rooms, Endless toggle and move list")
	check(game.practice_endless and rows[12].note == "On", "Endless by default")
	rows[12].act.call()
	rows = pages.rows("practice")
	check(not game.practice_endless and rows[12].note == "Off", "Fixed round selected")
	for i in 12:
		rows[i].act.call()
		await seconds(0.15)
		check(game.sparring and not game.ring and game.round_left() > 0
			and game.player.person._v25_body != null and not game.save("1"), rows[i].label)
		game.open("practice")
	rows[12].act.call()
	rows = pages.rows("practice")
	rows[2].act.call()
	await seconds(0.15)
	check(game.ring != null and game._finish_drill and game.fight.charge == game.fight.FULL, "Endless finishing drill")
	game.to_title()
	await seconds(0.15)
	check(not game.sparring and game.page == "title" and game.Saves.apart == "test_", "Return to campaign slots")
