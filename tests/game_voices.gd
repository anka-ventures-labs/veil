extends "res://tests/game_lipsync.gd"
## Every recorded line of the staged scenes (docs/STAGE.md) against its own sound,
## as tests/game_lipsync.gd does it for the opening. This one: the scenes of the
## city. Those of the border and the capital are suites of their own.
##   sh tests/check.sh voices voices_2 voices_3 voices_border voices_capital

func where() -> String: return ""


## The city has most of the scenes: they are dealt out to three suites that run side by side.
func share() -> Array: return [0, 3]


func play() -> void:
	land = where()
	await fresh(10.)
	c = game.cinema
	var recorded: Dictionary = game.story.read("performances")
	var own: Variant = game.Places.brings(land, "cutscenes") if land != "" else null
	var rows := {}
	var silent := []
	var scenes := 0
	var turn := -1
	for id: String in c.book:
		var row: Dictionary = c.book[id]
		if not row.has("stage") or land != "" and not own.has(id): continue
		var ids: Array = row.shots.filter(func(s: Dictionary) -> bool: return s.has("voice")).map(func(s: Dictionary) -> String: return s.voice)
		for key: String in ids: if not recorded.has(key) and not key in silent: silent.append(key)
		if not ids.any(func(key: String) -> bool: return recorded.has(key)): continue
		turn += 1
		if turn % int(share()[1]) != int(share()[0]): continue
		scenes += 1
		await _through(id, rows)
		await _hang(id, rows)
	# Some shots are another way when somebody they speak of is dead: those ways too.
	for id: String in c.book if int(share()[0]) == 0 else {}:
		var row: Dictionary = c.book[id].get("raw", c.book[id])
		if not row.has("stage") or land != "" and not own.has(id): continue
		var other: Array = row.shots.filter(func(s: Dictionary) -> bool: return s.has("or"))
		if other.is_empty(): continue
		for s: Dictionary in other: for fact: String in s["or"][0]: game.state.facts[fact] = true
		await _through(id, rows)
		await _hang(id, rows)
		for s: Dictionary in other:
			check(rows.has(s["or"][1].voice), "%s goes another way after %s" % [id, " ".join(s["or"][0])])
			for fact: String in s["or"][0]: game.state.facts.erase(fact)
	for key: String in rows: if recorded.has(key): _judge(key, rows[key])
	check(scenes == 0 or not rows.is_empty(), "%d scenes with %d lines" % [scenes, rows.size()])
	# Whoever is not recorded yet still has a mouth made from his words.
	var mimed: Dictionary = game.story.read("mimed")
	var mute := []
	for id: String in c.book:
		if c.book[id].has("stage"):
			for s: Dictionary in c.book[id].shots:
				for l: Array in s.get("says", []): if not recorded.has(s.get("voice", "")) and not mimed.has(l[1]): mute.append(l[1])
	check(mute.is_empty(), "every line of them has a mouth", mute)
	print("not recorded: ", " ".join(silent) if silent else "none")
