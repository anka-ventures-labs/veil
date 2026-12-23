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
