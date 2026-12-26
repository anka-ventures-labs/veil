extends "res://tests/game_lab.gd"
## What a physics frame of the game costs with the streets full and the ward
## up in arms. The budget is 4 ms on an M2; the limit here leaves room for a
## slow shared machine. place=ID measures another place than the first,
## at=x,z another spot in it, fact=... sets a fact before.

const LIMIT := 12.0


func play() -> void:
	part("Cost")
	await fresh(12.0)
	var at := Vector3(20, 0, 0)
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("fact="): game.state.facts[a.trim_prefix("fact=")] = true
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("place="): continue
		game.state.reached[a.trim_prefix("place=")] = true
		await game.travel.go(a.trim_prefix("place="))
		game.wait_until(12.0, false)
		at = Vector3(game.world.site.chart.middle[0], 0, game.world.site.chart.middle[1])
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("at="): at = Vector3(a.trim_prefix("at=").get_slice(",", 0).to_float(), 0, a.get_slice(",", 1).to_float())
	await put(game.ways.nearest(at))
	await _measure("noon, calm")
	var ward: String = game.world.district(game.player.global_position)
	game.watch.raise(ward, game.player.global_position)
	for g: Node3D in game.watch.guards:
		if g.visible and g.global_position.y < 3.0 and g.away < 120.0: g.search_at(game.player.global_position, 60.0)
	await seconds(1.0)
	await _measure("the ward searching")
	game.draw_rifle(true)
	game.player.gone = false
	await seconds(3.0)
	game.state.health = game.State.FULL
	await _measure("and hunting")


func _measure(what: String) -> void:
	var spent: Array[float] = []
	game.set_physics_process(false)
	for i in 300:
		await physics_frame
		game.state.health = game.State.FULL
		var t := Time.get_ticks_usec()
		game._physics_process(1.0 / 60.0)
		spent.append((Time.get_ticks_usec() - t) / 1000.0)
	game.set_physics_process(true)
	spent.sort()
	var mean: float = spent.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / spent.size()
	var men: int = game.watch.guards.filter(func(g: Node3D) -> bool: return g.visible).size()
	check(mean < LIMIT, "%s: %d of the watch, %d in the streets" % [what, men, game.crowd.people.size()], "mean %.2f ms, 95th %.2f ms, worst %.2f ms" % [mean, spent[int(spent.size() * 0.95)], spent[-1]])
