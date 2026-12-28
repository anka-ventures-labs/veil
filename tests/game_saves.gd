extends "res://tests/game_lab.gd"
## Saving, and coming back to the same moment, even a bad one.

const Saves := preload("res://game/saves.gd")


func play() -> void:
	part("Saves")
	await fresh(21.0, "townsman")
	var p: Node3D = game.player
	var at: Vector3 = game.ways.nearest(Vector3(0, 0, 40))
	await put(at, 1.0)
	game.state.bag.coin = 17
	game.story.learn("second_ledger")
	game.killed(game.court.who("qiao"), Vector3.FORWARD, "knife")
	game.reach.douse(3)
	var near: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "beat" and g.visible)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.away < b.away)
	var dead: Node3D = near[0]
	var out: Node3D = near[1]
	var hidden: Node3D = near[2]
	game.killed(dead, Vector3.FORWARD, "knife")
	game.knocked(out, Vector3.FORWARD)
	game.killed(hidden, Vector3.FORWARD, "knife")
	game.bodies.hide(game.bodies.row_of(hidden))
	var hunter: Node3D = near[3]
	hunter.search_at(at + Vector3(5, 0, 0), 60.0)
	game.watch.wards["Lantern Market"] = 44.0
	await seconds(1.0)
	var spot: Vector3 = hunter.global_position
	var ids := [dead.id, out.id, hidden.id, hunter.id]
	check(hunter.mind == hunter.Mind.SEARCH, "in the middle of a search")
	check(game.save("2"), "it can be saved")
	check(Saves.headline("2").get("day") == 1 and Saves.headline("1").is_empty(), "into its own slot")
	game.new_campaign("ghost")
	check(game.state.bag.coin != 17 and game.world.lamps[3].lit, "a new campaign knows nothing of it", game.world.lamps[3].lit)
	check(game.load_save("2"), "it can be loaded")
	p = game.player
	var g := func(i: int) -> Node3D: return game.watch.by_id(ids[i])
	check(p.global_position.distance_to(at) < 0.6 and game.state.bag.coin == 17 and game.state.difficulty == "marksman", "the same place, the same bag", [p.global_position, at, game.state.bag.coin, game.state.difficulty])
	check("second_ledger" in game.state.papers and game.state.fates.get("qiao") == "dead", "the same papers and fates")
	check(not game.world.lamps[3].lit, "the lamp is still out")
	check(g.call(0).life == 2 and g.call(1).life == 1 and g.call(2).life == 2, "the dead are dead and the sleeping sleep")
	check(not g.call(2).visible and game.bodies.row_of(g.call(2)).hidden, "the hidden are hidden")
	check(g.call(3).mind == g.call(3).Mind.SEARCH and g.call(3).global_position.distance_to(spot) < 0.5, "the search goes on from the same step", g.call(3).Mind.keys()[g.call(3).mind])
	check(game.watch.alarmed("Lantern Market"), "the alarm stands")
	p.puppet = true
	await seconds(5.0)
	check(g.call(3).global_position.distance_to(spot) > 1.0, "and he keeps moving", g.call(3).global_position.distance_to(spot))
	check(game.court.who("qiao").life == 2, "a dead abbess stays dead")
	part("What can go wrong")
	var path: String = Saves.file("2")
	game.state.bag.coin = 99
	game.save("2")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("half a fil")
	f.close()
	check(not game.load_save("3"), "an empty slot is refused")
	check(game.load_save("2") and game.state.bag.coin == 17, "a broken file falls back to the one before", game.state.bag.coin)
	check(Saves.newest() != "", "the newest is found", Saves.newest())
	game.save("2")
	check(Saves.read_file(path + ".old").get("state", {}).get("bag", {}).get("coin") == 17, "saving after recovery keeps a readable backup")
	game.state.elapsed = 7200.0
	game.save("2")
	game.new_campaign("marksman")
	game.state.elapsed = 76.0
	game._second()
	check(Saves.read("auto").get("state", {}).get("elapsed") == 76.0, "the next campaign gets its first autosave")
	var hinge: Basis = game.doors.rows[0].leaves[0].basis
	game.new_campaign("marksman")
	check(hinge.is_equal_approx(game.doors.rows[0].leaves[0].basis), "starting again keeps open gates aligned with their hinges")
	var ladder: Dictionary = game.marks.of("ladder")[0]
	game.player.take_ladder(ladder)
	await until(func() -> bool: return game.player.doing == "ladder", 3.0)
	game.player.global_position = ladder.at + Vector3.UP * (ladder.height - 1.0)
	game.state.health = 5.0
	game.save("2")
	game.load_save("2")
	await seconds(1.6)
	check(game.player.doing == "ladder" and not game.player.gone, "loading halfway down a ladder does not drop the player")
	await _bodies()
	_prototype()
	_practice()


func _practice() -> void:
	part("Practice stays out of the campaign")
	game.save("auto")
	var before := FileAccess.get_sha256(Saves.file("auto"))
	game.to_title()
	var page: Control = game.ui.page
	var practice: int = page.rows.find_custom(func(row: Dictionary) -> bool: return row.label == "Combat practice")
	check(practice >= 0, "practice is available alongside Continue")
	if practice < 0: return
	page.number(practice)
	page.back()
	check(game.page == "title", "Escape from practice selection goes to title")
	for i in 4:
		page.number(practice)
		check(game.page == "practice" and page.rows.size() == 5, "four rounds and Back")
		page.number(i)
		check(game.sparring and game.page == "" and game.crowd.shut and Saves.apart == "spar_", "disposable fight")
		check(game._surround == (i == 1) and game._pressure == (i == 2) and game._pub == (i == 3), "selected mode")
		check(game.watch.guards.size() == [4, 6, 6, 0][i] and (i != 3 or game.brawls.fighters.size() == 4), "opponents ready")
		check(game.fight.moves.all(func(move: Dictionary) -> bool: return game.fight.knows(move.id)), "all moves unlocked")
		press("map")
		check(game.page == "" and not game.save("auto"), "no campaign map or saves")
		press("pause")
		check(game.page == "pause" and page.rows.map(func(r: Dictionary) -> String: return r.label) == ["Resume", "Restart practice", "Controls", "Settings", "Back to title"], "practice pause menu")
		var was: Node = game.fight
		page.number(1)
		check(game.page == "" and game.fight != was and game.sparring, "restart from pause")
		game._captured()
		press("pause")
		check(game.page == "pause", "pause after defeat")
		page.number(4)
		check(game.page == "title" and not game.sparring and not game.crowd.shut and Saves.apart == "test_", "campaign restored")
	check(FileAccess.get_sha256(Saves.file("auto")) == before, "campaign autosave unchanged")


func _bodies() -> void:
	part("Who came back")
	await fresh()
	var escort: Node3D = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "escort")[0]
	var id: int = escort.id
	game.killed(escort, Vector3.UP, "knife")
	game.watch._turn_out(2, game.player.global_position)
	var reserve: int = game.watch.guards[-1].id
	game.killed(game.court.who("zhao"), Vector3.UP, "shot")
	var last: int = game.watch.guards[-1].id
	var citizen: Node3D = game.crowd.people[0]
	game.knocked(citizen, Vector3.UP)
	game.reach.lift(citizen)
	await until(func() -> bool: return game.player.carrying != null, 4.0)
	game.save("2")
	game.load_save("2")
	check(game.watch.by_id(id).duty.kind == "escort" and not game.watch.by_id(id).up(), "martial law preserves the fallen escort")
	check(game.watch.by_id(reserve).duty.kind == "reserve" and game.watch.by_id(last) != null, "reserves and extra patrols keep distinct identities")
	check(game.player.carrying != null and game.player.carrying.is_in_group("townsfolk"), "a carried townsman stays on the shoulder")
	var older := Saves.read("2")
	older.watch.erase("martial_at")
	game.begin(older)
	check(game.watch.by_id(reserve).duty.kind == "reserve" and game.watch.by_id(last).duty.kind == "beat", "an earlier city save with reserves before martial law")
	game.story.apply(["fate jin ransomed"])
	game.knocked(game.court.who("jin"), Vector3.UP)
	game.save("2")
	game.load_save("2")
	check(not game.court.who("jin").up(), "a later knockout survives Jin's earlier ransom")


func _prototype() -> void:
	var path := "user://test_mandate_1.save"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_var({"vacant": [true, false, false, false, false, true], "coins": 19, "health": 73.0, "timber": 3, "scrap": 4,
		"rounds": 2, "reserve": 11, "charges": 3, "tier": 2, "camp_index": 1, "favor": 2, "tracking": 3, "time": 210.0,
		"pos": Vector3(0, 8, 55), "yaw": 0.0, "pitch": 0.0, "alert": 0, "last_seen": Vector3.ZERO, "trade_timer": 0.0, "crates": []})
	f.close()
	var before := FileAccess.get_sha256(path)
	game.ui.page.pages._open_slots("load")
	var old: Array = game.ui.page.rows.filter(func(r: Dictionary) -> bool: return r.slot == "prototype")
	check(not old.is_empty(), "the old campaign appears alongside current saves")
	if old.is_empty(): return
	old[0].act.call()
	check(game.page == "" and game.state.bag.coin == 19 and game.state.base == 1 and game.state.tier == 2 and game.rifle.gun.count() == 2 and game.state.tracked == "wu", "the old kit, shelter and mark come through")
	check(game.state.fates.get("shen") == "dead" and game.state.know("martial") and not game.court.who("zhao").up(), "old vacancies change the city")
	check(game.save("2") and game.load_save("2") and game.state.bag.rounds == 11 and FileAccess.get_sha256(path) == before, "the imported campaign saves separately")
