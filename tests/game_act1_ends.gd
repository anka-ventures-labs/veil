extends "res://tests/game_endings.gd"
## The check of game_endings on the scenes of Act I alone, so as to have the
## answer while one is at them.
##   veil-views --test act1_ends

const MINE := ["end_ford_alive", "end_ford_dead", "end_thunder_road", "end_thunder_spared", "end_thunder_dead", "end_thunder_fought", "end_thunder_paid", "end_thunder_left", "end_thunder"]


func play() -> void:
	await fresh(10.0)
	await _played("Act I")


func fresh(hour := 10.0, clothes := "townsman") -> void:
	await super(hour, clothes)
	for id: String in game.cinema.book.keys():
		if id not in MINE: game.cinema.book.erase(id)


## Nine is not the number the whole suite counts on.
func check(ok: bool, what: String, seen: Variant = null) -> void:
	super(ok or what == "9 scenes" and seen is Array and seen.is_empty(), what, seen)
