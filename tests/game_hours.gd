extends "res://tests/game_ways.gd"
## What is to be done at certain hours can only be done then: outside of them
## nothing leads there, nobody stands there, and talking does not do it.
##   tools/godot.sh --headless --fixed-fps 60 --script res://tests/game_hours.gd [-- world]


func play() -> void:
	part("Hours are kept")
	await fresh(10.0)
	var bad: Array = []
	var n := 0
	var all: Array = game.missions.rows.duplicate()
	all = all.filter(func(r: Dictionary) -> bool: return land_of(r) == "") + all.filter(func(r: Dictionary) -> bool: return land_of(r) != "")
	for r: Dictionary in all:
		if land != land_of(r):
			land = land_of(r)
			await fresh(10.0)
		for i in r.steps.size():
			var list: Array = []
			if r.steps[i].has("open"): list.append([{}, 0, r.steps[i]])
			# The ways to deal with somebody are only there while the step is under way.
			game.state.missions = {"at": {r.id: i}, "done": [], "act": int(r.act), "told": int(r.act), "followed": r.id}
			for o: Dictionary in game.missions.options(r.id): for k in o.steps.size(): if o.steps[k].has("open"): list.append([o, k, r.steps[i].merged(o.steps[k], true)])
			for row: Array in list:
				n += 1
				var s: Dictionary = row[2]
				var name_ := "%s/%s%s" % [r.id, s.id, "" if row[0].is_empty() else "/%s/%d" % [row[0].id, row[1] + 1]]
				var from: float = s.open[0]
				var to: float = s.open[1]
				# In the middle of the hours in which it is shut.
				var shut_at := fposmod(to + fposmod(from - to, 24.0) * 0.5, 24.0)
				await _at(r, i, row[0], row[1], shut_at)
				if not game.missions.shut(r.id): bad.append(name_ + " is not shut")
				if not game.guide.goal().is_empty() or not game.guide.target().is_empty(): bad.append(name_ + " is still led to")
				if s.get("mark", {}).has("who"):
					var who: Node3D = game.court.who(s.mark.who)
					var there: Vector3 = who.place_at(from + 0.1)
					var stands: bool = who.visible and who.global_position.distance_to(there) < 6.0
					# Su Yin keeps a house that is open all day: then it is the talk that keeps the hours.
					# Lin Yue reads there by day as well. Her hours are those of the lamp that shows her.
					if stands and not s.mark.who in ["su", "lin"]: bad.append("%s: %s stands there at %.1f" % [name_, s.mark.who, shut_at])
					if stands:
						await put(game.ways.nearest(there + Vector3(0.8, 0, 0)))
						if await _talk(s, {"who": who, "at": who.global_position}, row[0]): bad.append(name_ + " can be done by talking")
				if s.get("mark", {}).has("stage") and game.scenes.middle(s.mark.stage) != null: bad.append(name_ + ": they stand there")
				# An hour before he is led there.
				await _at(r, i, row[0], row[1], fposmod(from - 1.0, 24.0))
				if not s.get("mark", {}).has("stage") and game.guide.goal().is_empty(): bad.append(name_ + " is not led to an hour before")
				# And waiting for it is one choice.
				if not game.missions.opens_in(r.id) > 0.0: continue
				game.open("wait")
				var first: Dictionary = preload("res://ui/pages.gd").new(game).rows("wait")[0]
				if not "for your mission" in first.label: bad.append(name_ + " cannot be waited for")
				game.wait_until(from, false)
				game.open("")
				await seconds(0.3)
				if game.missions.opens_in(r.id) > 0.0 or game.guide.goal().is_empty() and not s.get("mark", {}).has("stage"): bad.append(name_ + " does not open")
	check(n > 14 and bad.is_empty(), "%d steps with hours" % n, bad)
	await _yard()


func _yard() -> void:
	part("Lights Out in the Salt Yard")
	land = ""
	await fresh(12.0)
	game.missions.begin("lights_out")
	var step: Dictionary = game.missions.step_of("lights_out")
	var at: Vector3 = game.world.place("salt_store_111").at
	var lamps: Array = game.world.lamps.filter(func(l: Dictionary) -> bool: return l.get("kind", "") != "window" and l.at.distance_to(at) <= 8.0)
	check(lamps.size() == 3 and not game.missions._met(step), "the middle store starts with its own three lamps")
	if lamps.is_empty(): return
	var master: Vector3 = game.find(step.mark)
	check(not game.errands(master).any(func(o: Dictionary) -> bool: return o.label == step.use[0].label), "the master lantern cannot be snuffed at noon")
	game.state.hour = 22.0
	game._set_clock()
	for l: Dictionary in lamps: game.reach.douse(game.world.lamps.find(l))
	var repair: Dictionary = game.watch.oddities[-1]
	game.missions.look()
	game.watch.put_right(repair)
	check(game.missions.step_of("lights_out").id == "take" and lamps.all(func(l: Dictionary) -> bool: return not l.lit), "dousing the lamps works and a pending repair cannot undo the blackout")
	check(game.save("2") and game.load_save("2"), "a blackout can be saved and restored")
	check(game.scenes.standing("salt_blackout") == [4, 4] and game.story.holds(["blackout salt_store_111 8"]), "four guards return to a dark yard")
	game.state.hour = 12.0
	var take: Dictionary = game.missions.step_of("lights_out")
	check(not game.errands(game.find(take.mark)).any(func(o: Dictionary) -> bool: return o.label == take.use[0].label), "the tally cannot be stolen at noon")
	await fresh(22.0)
	game.missions.begin("lights_out")
	game.story.apply(step.use[0].do)
	game.missions.look()
	check(game.story.holds(["blackout salt_store_111 8"]) and game.scenes.standing("salt_blackout") == [4, 4], "the master lantern also blacks out the yard")


func _at(r: Dictionary, i: int, way: Dictionary, k: int, hour: float) -> void:
	await fresh(hour)
	await empty_streets()
	game.state.missions = {"at": {r.id: i}, "done": [], "act": int(r.act), "told": int(r.act), "followed": r.id}
	for f: String in _wants(r, i): game.story.apply(["fact " + f])
	_before(r)
	game.missions._clock = 999.0
	game.tales.clear()
	if not way.is_empty(): game.missions.choose(r.id, way.id)
	for j in k: for c: String in way.steps[j].done: await _bring(c)
	game.court.settle()
	game._second()
	await seconds(0.3)
