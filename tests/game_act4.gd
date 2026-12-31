extends "res://tests/game_riding.gd"
## The fourth Act where a call does not show whether it can be done: the runner
## caught on the roofs of the Reeds, Pike on his ship behind three guards, an evening among the merchants, the fight on the stage with three
## men in one robe, a gate that was paid for, and what those do for him whom he
## has won. With the keys, in the city itself.
##   tools/godot.sh --headless --fixed-fps 60 --script res://tests/game_act4.gd -- world [_stranger _chase _race _ears _ship _theatre _stage _ends _gate _moves _wagon _seen]

var _mains := ["green_flag", "grain_ship", "roof_runner", "ear_qi", "fish_cart", "ears", "reader", "teachers_box", "thunder_master", "curtain", "long_step", "stage_lessons", "stage_part", "steward"]


func play() -> void:
	land = "capital"
	var some := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("_"))
	for name_: String in some if not some.is_empty() else ["_stranger", "_chase", "_race", "_ears", "_ship", "_theatre", "_stage", "_ends", "_gate", "_moves", "_wagon", "_seen"]: await call(name_)


## In the middle of a mission, with all that came before it done.
func _at(id: String, step: String, hour := 10.0) -> void:
	let_go()
	await fresh(hour)
	await empty_streets()
	if id=="green_flag":game.gossip.rows=game.gossip.rows.filter(func(row:Dictionary)->bool:return row.id=="capital_grain")
	else: game.gossip.rows.clear()
	var r: Dictionary = game.missions.row(id)
	var done: Array = game.missions.rows.filter(func(m: Dictionary) -> bool: return not m.get("side", false) and int(m.act) < 4 or m.id in ["string","river_road","passage"]).map(func(m: Dictionary) -> String: return m.id)
	done += _mains.slice(0, _mains.find(id)) if _mains.has(id) else _mains.slice(0, 6)
	game.state.missions = {"at": {id: 0}, "done": done, "act": int(r.act), "told": 4, "followed": id, "closed": [1, 2, 3]}
	for f: String in ["bai.list", "ferryman.bed", "yan.met", "feng.met"]: if id != "green_flag" and (id != "roof_runner" or f != "yan.met"): game.state.facts[f] = true
	game.state.facts["has.knife"] = true
	if not id in ["green_flag", "roof_runner", "ear_qi","fish_cart","ears"]: for f: String in ["ear.qi", "ear.ping", "ear.wen"]: game.state.facts[f] = true
	game.court.settle()
	game.missions.go(id, step)
	game._second()
	await seconds(1.3)


func now(id: String) -> String:
	return game.missions.step_of(id).get("id", "")


func see_through() -> void:
	for i in 30:
		if game.page == "scene": game.cinema.finish()
		elif game.page == "tale": game.turn_tale()
		elif game.page != "": game.open("")
		elif game.tales.is_empty(): return
		await seconds(0.1)


func _say(picks: Array) -> bool:
	for words: String in picks:
		await seconds(0.1)
		var fit: Array = game.choices().filter(func(c: Dictionary) -> bool: return c.say.begins_with(words))
		if fit.is_empty(): return false
		game.choose(fit[0])
	await seconds(0.3)
	return true


func _words() -> Array:
	return game.choices().map(func(c: Dictionary) -> String: return c.say) if game.page == "talk" else []


## Every scene of this place: somebody to be seen, and nothing before the camera.
func _seen() -> void:
	part("The scenes of Yunjing are seen")
	land = "capital"
	await _at("steward", "cao", 12.0)
	var bad: Array = []
	var book: Dictionary = game.Places.brings("capital", "cutscenes")
	for id: String in book:
		game.tales.append(id)
		await seconds(0.1)
		if game.page != "scene" or game.cinema.id != id:
			bad.append(id + " does not begin")
			await see_through()
			continue
		for s: Dictionary in book[id].shots:
			var cam: Camera3D = game.cinema._camera
			await seconds(0.1)
			if game.cinema.id != id: break
			for l: Array in s.get("says", []): if not game.cinema._cast.has(l[0]): bad.append("%s: nobody called %s" % [id, l[0]])
			if not game.clear(cam.global_position, game.cinema._look) and cam.global_position.distance_to(game.cinema._look) < 12.0: bad.append("%s: a wall before the camera, shot %d" % [id, game.cinema._shot])
			if not game.clear(cam.global_position + Vector3(0, 0.02, 0), cam.global_position + Vector3(0, 0.3, 0)): bad.append("%s: the camera is in something, shot %d" % [id, book[id].shots.find(s)])
			for c: Dictionary in game.cinema._cast.values(): if c.node.visible and c.node.global_position.y < -0.9: bad.append("%s: somebody stands in the water" % id)
			game.cinema._next_shot()
		await see_through()
	check(book.size() > 20 and bad.is_empty(), "%d scenes" % book.size(), bad)


func _stranger() -> void:
	part("A stranger in Yunjing finds his way by what the screen says")
	await _at("green_flag", "inn")
	var from: Vector3 = game.spot("ship_stop", [0, 0, 2])
	await put(from)
	for step: String in ["inn","weigh", "lu", "store"]:
		check(now("green_flag") == step, "the next is %s" % step, now("green_flag"))
		game.guide.look()
		check(game.guide.route.size() > 2, "%s: a line leads there" % step, [game.guide.metres, game.guide.goal().get("does")])
		game.player.puppet = true
		var there: bool = await walk_to(game.ways.nearest(game.guide.goal().at), true, 1.4, 260.0)
		if step=="weigh":
			check(await until(func()->bool:return game.state.know("quay.tally"),38.), "hears the discrepancy", game.player.global_position)
			await seconds(.46)
			continue
		if step == "store":
			await seconds(0.6)
			break
		var ok_use: bool = there and game.reach.wanted(game.reach.use) and game.reach.use.has("act")
		check(ok_use, "%s: walked, and E is the talk" % step, [game.player.global_position.snappedf(0.1), game.reach.use.get("label", "")])
		if not ok_use: return
		game.reach.use.act.call()
		await seconds(0.3)
		check(await _say(["Then I was", "Thank you", "I might","And if","Keep the page"] if step == "inn" else ["That's it", "What happened","They’re still","Thank you","I’ll find"]), "%s: talked to" % step, _words())
		await seconds(0.5)
	check(game.missions.done("green_flag") and game.missions.doing("grain_ship"), "with the green flag over him, and on", game.state.missions.at)


## Up the ladder as a hand on the keys goes.
func _up() -> void:
	var l: Dictionary = game.marks.of("ladder").filter(func(m: Dictionary) -> bool: return m.place == "roof_deck_1")[0]
	await put(l.at + Vector3(sin(l.yaw), 0, cos(l.yaw)) * 0.8)
	check(use_named("Climb the ladder"), "the ladder is offered", game.reach.use.get("label", ""))
	await until(func() -> bool: return game.player.doing == "ladder", 4.0)
	game.player.wish = Vector2(0, -1)
	await until(func() -> bool: return game.player.doing == "", 20.0)
	game.player.wish = Vector2.ZERO
	await seconds(0.6)


## After her, along the points of the way over the roofs, with forward and run held.
func _after(stage: String, over: Callable, most: float) -> float:
	var p: Node3D = game.player
	var way: Array = game.world.plan.over
	var i := 1
	var from: float = game.state.elapsed
	p.puppet = false
	key("run")
	key("forward")
	while game.state.elapsed - from < most and not over.call():
		if game.page != "": await see_through()
		var she: Node3D = game.scenes.actor(stage)
		var to := Vector2(way[i][0], way[i][1])
		if she and she.away < 5.0 and not game.scenes._book[stage.get_slice(".", 0)].get("race", false): to = Vector2(she.global_position.x, she.global_position.z)
		elif to.distance_to(Vector2(p.global_position.x, p.global_position.z)) < 1.1 and i < way.size() - 1:
			i += 1
			continue
		p.yaw = atan2(-(to.x - p.global_position.x), -(to.y - p.global_position.z))
		await physics_frame
	let_go()
	p.puppet = true
	return game.state.elapsed - from


func _chase() -> void:
	part("The runner on the roofs")
	await _at("roof_runner", "deck")
	check(game.guide.goal().at.y > 5.0, "the marker is up on the drying floor", game.guide.goal())
	await _up()
	check(now("roof_runner") == "chase", "up the ladder: there somebody waits", [now("roof_runner"), game.player.global_position.snappedf(0.1)])
	var yan: Node3D = game.scenes.actor("runner.yan")
	check(yan != null and yan.global_position.y > 5.5 and yan.away < 16.0, "she stands on the next roof", yan.global_position.snappedf(0.1) if yan else null)
	check(not game.court.who("yan").visible, "and nowhere else")
	var low := [99.0]
	var watch := func() -> bool:
		if yan.walking(): low[0] = minf(low[0], yan.global_position.y)
		return now("roof_runner") != "chase"
	var long := await _after("runner.yan", watch, 110.0)
	check(now("roof_runner") == "talk", "caught", "%d s, at %s, she at %s" % [long, game.player.global_position.snappedf(0.1), yan.global_position.snappedf(0.1)])
	check(long > 8.0 and long < 90.0, "after a run that is worth the name", snappedf(long, 0.1))
	check(low[0] > 5.0, "she kept to the roofs", low[0])
	check(game.watch.crime.until < game.state.elapsed, "and nobody calls it a crime", game.watch.crime)
	await put(yan.global_position + Vector3(0.9, 0.3, 0.0))
	await seconds(0.5)
	var ok_yan: bool = game.reach.use.has("act") and (game.reach.wanted(game.reach.use) and "yan" in str(game.reach.use.get("label", "")).to_lower() or "runner" in str(game.reach.use.get("label", "")))
	check(ok_yan, "E talks to her", game.reach.use.get("label", ""))
	if not ok_yan: return
	game.reach.use.act.call()
	await seconds(0.2)
	check(await _say(["Whose", "I'm here", "It isn't", "Who signed","Read the"]), "and she gives the letter", _words())
	await until(func() -> bool: return game.page == "read", 3.0)
	check(game.reading == "cao_letter", "which is read", game.reading)
	game.open("")
	await seconds(0.8)
	check(game.missions.doing("ear_qi"), "the next mission", game.state.missions.at)
	game.wait_until(10.0, false)
	await seconds(0.4)
	yan = game.court.who("yan")
	check(yan.visible and yan.global_position.distance_to(game.spot("reeds_square", [-6, 0, 3])) < 3.0, "from now on she is at the well", yan.global_position.snappedf(0.1))


func _race() -> void:
	part("First over the roofs")
	for quick: bool in [true, false]:
		await _at("swallow_race", "deck")
		await _up()
		check(now("swallow_race") == "race" and game.scenes.actor("race.yan") != null, "she stands at the start", now("swallow_race"))
		if quick:
			var long := await _after("race.yan", func() -> bool: return now("swallow_race") != "race", 110.0)
			check(now("swallow_race") == "talk", "run to the last roof", [snappedf(long, 0.1), game.player.global_position.snappedf(0.1), "won" if game.state.know("race.won") else "lost"])
		else:
			await until(func() -> bool: return game.state.know("race.there"), 90.0)
			check(game.state.know("race.there"), "whoever stands still has lost, and she waits at the end")
			await put(Vector3(-39.4, 7.0, 208.6))
			await seconds(0.6)
			check(now("swallow_race") == "talk" and not game.state.know("race.won"), "and it goes on all the same", now("swallow_race"))
		await until(func() -> bool: return game.state.know("race.there"), 40.0)
		var yan: Node3D = game.scenes.actor("race.yan")
		await put(yan.global_position + Vector3(0.9, 0.3, 0))
		await seconds(0.5)
		var ok_race_use: bool = game.reach.use.has("act") and game.reach.wanted(game.reach.use)
		check(ok_race_use, "E talks to Yan after the race", game.reach.use.get("label", ""))
		if not ok_race_use: return
		game.reach.use.act.call()
		await seconds(0.2)
		var won: bool = game.state.know("race.won")
		check(await _say(["You let", "I will"] if won else ["Next time", "I will"]), "she has something to say about it", [won, _words()])
		await seconds(0.6)
		check(game.missions.done("swallow_race"), "done")


func _ears() -> void:
	part("What those do for him whom he has won")
	await _at("ear_qi", "men")
	check(game.scenes.standing("collectors") == [2, 2], "two men behind the tower")
	await put(game.ways.nearest(game.scenes.middle("collectors") + Vector3(3, 0, -4)))
	await until(func() -> bool: return game.scenes._meant("collectors").any(func(m: Node3D) -> bool: return m.mind == m.Mind.HUNT), 6.0)
	check(await _beat("collectors", 60.0), "beaten with the hands")
	check(game.watch.heat().level == 0, "and no star for it", game.watch.heat())
	await seconds(0.5)
	check(now("ear_qi") == "qi_back", "back to Qi", now("ear_qi"))
	var w: Node = game.watch
	check(is_equal_approx(w.helped(), 1.0), "as yet nobody helps")
	game.state.facts["ear.qi"] = true
	check(w.helped() > 1.4, "his boys send the guards the wrong way: the stars go out faster", w.helped())
	var gate: Dictionary = game.doors.rows.filter(func(d: Dictionary) -> bool: return d.id == "steward_side_gate")[0]
	var out: Vector3 = gate.at + Vector3(sin(gate.yaw), 0, cos(gate.yaw)) * 2.0
	game.wait_until(23.0, false)
	await seconds(1.2)
	check(not game.doors.can_open(gate, out), "the kitchen gate is barred at night")
	game.state.facts["ear.ping"] = true
	check(game.doors.can_open(gate, out), "until Ping forgets to lock it")
	await put(game.ways.nearest(out))
	await _open(gate)
	await walk_to(game.ways.nearest(game.spot("steward_library", [0, 0, 5.0])), false, 1.0, 120.0)
	# Among the boxes the library is one of them: no door, and what belongs inside lies beside it.
	if not game.greybox: check(use_named("Open the door") or use_named("Pick the lock"), "its door gives way too", game.reach._offers().map(func(o: Dictionary) -> String: return o.label))
	await seconds(7.0)
	check(await walk_to(game.ways.nearest(game.spot("steward_library", [0, 0.6, 1.4])), false, 1.4, 120.0), "and through it he comes to the library", game.player.global_position.snappedf(0.1))
	await seconds(0.3)
	if game.greybox: check(game.reach._papers.any(func(r: Dictionary) -> bool: return r.id == "cao_ledger" and r.at.distance_to(game.player.global_position) < 8.0), "where the ledger lies")
	else: check(game.reach._offers().any(func(o: Dictionary) -> bool: return "ledger" in o.label), "where the ledger lies", game.reach._offers().map(func(o: Dictionary) -> String: return o.label))
	game.wait_until(20.0, false)
	await seconds(0.4)
	game.state.missions.done.append("ears")
	game.court.settle()
	for id: String in ["wen", "yan"]: check(game.court.who(id).visible, "%s can be visited in the evening" % id)


## E at a gate, and it swings open.
func _open(gate: Dictionary) -> void:
	game.reach.look()
	check(use_named("Open the gate"), "E opens it", game.reach.use.get("label", ""))
	await until(func() -> bool: return gate.open > 0.9, 5.0)


## With the left button, R now and then, and his face to the nearest.
func _beat(stage: String, most: float, only := "") -> bool:
	var p: Node3D = game.player
	p.puppet = false
	var from: float = game.state.elapsed
	var n := 0
	while game.state.elapsed - from < most:
		if game.page != "": await see_through()
		game.state.health = game.State.FULL
		var left: Array = game.scenes._meant(stage).filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.up()) if game.scenes.stages.has(stage) else []
		if only != "": left = left.filter(func(m: Node3D) -> bool: return m.get_meta("stage") == stage + "." + only)
		if left.is_empty(): break
		left.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.away < b.away)
		var to: Vector3 = left[0].global_position - p.global_position
		p.yaw = atan2(-to.x, -to.z)
		if left[0].away > 4.0:
			if not Input.is_action_pressed("forward"): key("forward")
		elif Input.is_action_pressed("forward"): key("forward", false)
		await tap("reload" if n % 4 == 3 else "fire")
		n += 1
		await seconds(0.2)
	let_go()
	p.puppet = true
	return not game.scenes.stages.has(stage) or game.scenes.stages[stage].over


func _ship() -> void:
	part("The powder ship")
	await _at("thunder_master", "in", 22.0)
	var pike: Node3D = game.court.who("pike")
	check(pike.visible and pike.global_position.y > -0.6 and absf(pike.global_position.x - 145.7) < 1.8, "Pike stands on the deck", pike.global_position.snappedf(0.1))
	var men: Array = game.scenes._meant("powder")
	check(men.size() == 3 and men.all(func(g: Node3D) -> bool: return absf(g.global_position.x - 150.0) < 2.2), "three guards on the pier", men.map(func(g: Node3D) -> Vector3: return g.global_position.snappedf(0.1)))
	check(game.zones.at(Vector3(150, 0, 310), 12.0).rank == 2 and game.zones.at(Vector3(110, 0, 310), 12.0).rank == 0, "that pier alone is not for everybody")
	# In a guard's coat, from the quay along the pier and over the side of the ship.
	var p: Node3D = game.player
	game.story.apply(["clothes watchman", "wear watchman"])
	await put(game.ways.nearest(Vector3(150, 0, 292)))
	check(await walk_to(game.ways.nearest(Vector3(149.0, 0, 316.0)), false, 0.8, 40.0), "nobody stops him on the pier", p.global_position.snappedf(0.1))
	p.puppet = false
	p.yaw = PI * 0.5
	key("forward")
	await until(func() -> bool: return p.global_position.x < 146.6, 4.0)
	let_go()
	p.puppet = true
	await seconds(0.4)
	check(absf(p.global_position.x - 145.7) < 1.9 and p.global_position.y > -0.8 and not game.watch.hunted(), "and he steps on board", [p.global_position.snappedf(0.1), game.watch.heat()])
	await put(pike.global_position + Vector3(0, 0.1, 1.0))
	await seconds(0.4)
	var ok_pike: bool = game.reach.wanted(game.reach.use) and game.reach.use.has("act")
	check(ok_pike, "E talks to Pike", game.reach.use.get("label", ""))
	if not ok_pike: return
	game.state.papers.append("owens_tag")
	game.reach.use.act.call()
	for i in 12:
		await seconds(0.2)
		if game.page == "talk":
			for words: String in ["Yes. Go", "Keep it.", "Give him", "Owens is dead"]: if await _say([words]): break
		elif game.page != "" or not game.tales.is_empty(): await see_through()
		elif not game.state.know("pike.with"): game.talk(pike)
	await seconds(0.5)
	check(now("thunder_master") == "wet" and game.state.know("pike.with"), "he comes along", [now("thunder_master"), game.page])
	await put(game.guide.goal().at + Vector3(0, 0.1, 0.8))
	await seconds(0.4)
	var ok_wet: bool = game.reach.wanted(game.reach.use) and "water" in str(game.reach.use.get("label", "")) and game.reach.use.has("act")
	check(ok_wet, "the powder is at hand", game.reach.use.get("label", ""))
	if not ok_wet: return
	game.reach.use.act.call()
	await until(func() -> bool: return now("thunder_master") == "away", 8.0)
	check(now("thunder_master") == "away", "and wet", now("thunder_master"))
	await put(game.ways.nearest(Vector3(60, 0, 288)))
	game.watch.forget_all()
	await seconds(1.0)
	check(game.missions.done("thunder_master") and game.missions.doing("curtain"), "out of the harbour", game.state.missions.at)
	game.court.settle()
	await seconds(0.2)
	pike = game.court.who("pike")
	check(pike.visible and pike.global_position.distance_to(game.spot("hideout", [0, 0, 5])) < 6.0, "he lives under the green flag now", pike.global_position.snappedf(0.1))


func _theatre() -> void:
	part("An evening at the theatre")
	await _at("curtain", "seat", 19.6)
	game.gossip.rows = game.story.here(game.story.gossip)
	await put(game.ways.nearest(game.spot("opera_gate", [0, 0, 3])))
	game.guide.look()
	check(game.guide.route.size() > 2 and game.guide.route[-1].y > 2.4, "a line leads up to the gallery", game.guide.metres)
	game.state.clothes.append("silk")
	check(await walk_to(game.ways.nearest(game.guide.goal().at), false, 1.0, 90.0), "up the stairs on foot", game.player.global_position.snappedf(0.1))
	await seconds(0.5)
	check(now("curtain") == "seat", "in a farmer's coat it does not count", now("curtain"))
	await seconds(5.5)
	check(game.gossip.hearing().is_empty() and not game.state.know("guild.heard"),"nobody talks business to an uninvited man")
	game.story.apply(["wear silk"])
	await seconds(0.5)
	check(now("curtain") == "ear" and (game.tales.has("theatre_play") or game.cinema.id == "theatre_play"), "in silk the play begins", [now("curtain"), game.tales, game.cinema.id])
	await see_through()
	game.disguise.weigh(game)
	check(game.disguise.offence < 0.2, "and nobody minds him", [game.disguise.offence, game.disguise.why])
	check(await until(func() -> bool: return now("curtain") == "book", 60.0), "the merchants talk, and he hears it", [now("curtain"), game.gossip._scenes.map(func(s: Dictionary) -> Array: return [s.x.id, s.line]), game.player.global_position.snappedf(0.1), game.gossip.place_of("guild_talk")])
	check(await walk_to(game.ways.nearest(game.guide.goal().at), false, 0.8, 20.0), "to the book it is a few steps", game.player.global_position.snappedf(0.1))
	await seconds(0.3)
	check(game.reach.wanted(game.reach.use), "E takes it", game.reach.use.get("label", ""))


func _stage() -> void:
	part("Three men in one robe")
	for how: String in ["out", "dead"]:
		await _at("steward", "cao", 20.5)
		game.missions.choose("steward", "stage")
		game.state.facts.merge({"seen.cao": true, "cao.called": true}, true)
		game._second()
		await seconds(0.4)
		var cao: Node3D = game.scenes.actor("cao_stage.cao")
		check(cao != null and cao.has_meta("boss") and not game.court.who("cao").visible and cao.global_position.y > 1.0, "%s: he stands on the stage, and nowhere else" % how, cao.global_position.snappedf(0.1) if cao else null)
		check(game.scenes._meant("cao_stage").size() == 3 and game.scenes._meant("cao_stage").all(func(m: Node3D) -> bool: return m.kind == "cao"), "%s: with two in the same robe" % how)
		check(game.guide.goal().at.distance_to(cao.global_position) < 1.0, "%s: the marker is on him before it begins" % how)
		await put(game.ways.nearest(game.spot("opera_stage", [0, 1.2, 3.4])))
		await until(func() -> bool: return game.page == "scene", 3.0)
		check(game.cinema.id == "stage_begins", "%s: they speak first" % how, game.cinema.id)
		await see_through()
		check(await until(func() -> bool: return cao.mind == cao.Mind.HUNT, 6.0), "%s: then they come" % how)
		check(game.watch.heat().level == 0, "%s: no star for it" % how)
		var smokes := [0]
		var jumped := [0]
		var was := cao.global_position
		var p: Node3D = game.player
		p.puppet = false
		var from: float = game.state.elapsed
		var n := 0
		while cao.up() and game.state.elapsed - from < 150.0:
			if game.page != "": await see_through()
			game.state.health = game.State.FULL
			var to: Vector3 = cao.global_position - p.global_position
			p.yaw = atan2(-to.x, -to.z)
			if to.length() > 4.0: key("forward")
			elif Input.is_action_pressed("forward"): key("forward", false)
			was = cao.global_position
			await tap("kill" if how == "dead" else ("reload" if n % 3 == 2 else "fire"))
			n += 1
			await seconds(0.22)
			var s: Dictionary = game.scenes.stages.get("cao_stage", {})
			if int(s.get("smokes", smokes[0])) > smokes[0]:
				smokes[0] = int(s.smokes)
				if cao.global_position.distance_to(was) > 1.0: jumped[0] += 1
		let_go()
		p.puppet = true
		check(not cao.up() and smokes[0] == 3, "%s: three times in smoke he is another, and then he falls" % how, "%d keys, %d s, %d smokes, %d far jumps" % [n, game.state.elapsed - from, smokes[0], jumped[0]])
		await seconds(1.0)
		check(game.state.fates.get("cao", "") == ("beaten" if how == "out" else "dead"), "%s: his fate is told" % how, game.state.fates)
		check(game.scenes._meant("cao_stage").all(func(m: Variant) -> bool: return not is_instance_valid(m) or not m.up()) if game.scenes.stages.has("cao_stage") else true, "%s: with him it is over for the others" % how)
		check(game.guide.cards.any(func(c: Dictionary) -> bool: return c.kind == "won"), "%s: a card says so" % how, game.guide.cards.map(func(c: Dictionary) -> String: return c.title))


func _ends() -> void:
	part("The way he ended is the way it is told")
	for how: String in ["dead", "beaten", "exposed", "taken"]:
		await _at("steward", "cao", 12.0)
		game.endings_too = true
		game.story.apply(["fate cao " + how])
		await seconds(0.6)
		game.watch.forget_all()
		await seconds(0.8)
		game.watch.forget_all()
		var told: Array = []
		for i in 240:
			await seconds(0.1)
			if game.page == "scene":
				told.append(game.cinema.id)
				game.cinema.finish()
			elif game.page == "tale":
				if told.is_empty() or told[-1] != game.telling.id: told.append(game.telling.id)
				game.turn_tale()
			elif game.tales.is_empty() and game.endings.is_empty(): break
		check(told == ["end_steward_" + how, "end_act_4", "end_act_4_gate", "end_act_4_alone_sail", "act_4_closed", "act_5"], "%s: the street, the papers, the gate, the sail, the card, the next Act" % how, told)
		check(game.missions.doing("cold_tea") and game.missions.now("cold_tea").text == "Travel to Lingzhou.", "%s: and the marker leads to a ship" % how, game.missions.now("cold_tea").get("text"))
		check(game.state.know("place.palace.open"), "%s: the palace is open" % how)
	game.endings_too = false


func _gate() -> void:
	part("A gate that was paid for")
	await _at("steward", "cao", 23.2)
	game.missions.choose("steward", "guards")
	game.state.papers.append("guild_book")
	var gate: Dictionary = game.doors.rows.filter(func(d: Dictionary) -> bool: return d.id == "steward_gate")[0]
	var out: Vector3 = gate.at + Vector3(sin(gate.yaw), 0, cos(gate.yaw)) * 2.0
	check(not game.doors.can_open(gate, out), "at night the front gate is barred")
	game.state.facts["rong.paid"] = true
	check(game.doors.can_open(gate, out), "for 8 coins it is not")
	await put(game.ways.nearest(out))
	await _open(gate)
	check(await walk_to(game.ways.nearest(game.guide.goal().at), false, 1.4, 120.0), "through it and the hall, to where he sits", [game.player.global_position.snappedf(0.1), game.guide.goal().get("does")])
	game.disguise.weigh(game)
	check(game.disguise.offence < 0.4, "and no guard would stop him", [game.disguise.offence, game.disguise.why])
	await seconds(0.4)
	var ok_cao: bool = game.reach.wanted(game.reach.use) and game.reach.use.has("act")
	check(ok_cao, "E talks to him", game.reach.use.get("label", ""))
	if not ok_cao: return
	game.reach.use.act.call()
	await seconds(0.2)
	check(await _say(["8 coins", "What the guild", "Now you'll", "Then your", "Take him"]), "and he gives up", _words())
	check(game.state.fates.get("cao", "") == "taken", "he walks to the gate himself", game.state.fates)
	game.state.fates.erase("cao")
	game.wait_until(12.0, false)
	await seconds(0.4)
	await put(game.ways.nearest(game.spot("steward_court", [0, 0, 4])))
	game.disguise.weigh(game)
	check(game.disguise.offence > 0.6, "by day it is as forbidden as ever", game.disguise.offence)


func _moves() -> void:
	part("What Sai Feng teaches")
	await _at("stage_lessons", "throw", 12.0)
	game.state.bag.coin=0
	game.state.facts["move.flight"]=true
	game.state.facts["move.palm"]=true
	await put(game.ways.nearest(game.spot("opera_back",[-2,0,-2])))
	for lesson:Array in [["throw","HL"],["spin","LLLH"],["twin","LLH"]]:
		if not await learn_part(lesson[0],lesson[1]):return
	await seconds(2.)
	check(now("stage_lessons")=="back" and not game.yard.live(),"three real hits and the borrowed weapons go back",[now("stage_lessons"),game.in_hand()])
	await put(game.ways.nearest(game.court.who("feng").global_position + Vector3(1.1,0,0)))
	game.talk(game.court.who("feng"))
	check(await _say(["Thank you"]),"the real pair is a gift",_words())
	await seconds(.75)
	await see_through()
	check(game.state.has("sword",2) and not game.state.has("coin"),"he can afford every lesson",game.state.bag)
	part("What they do")
	var p: Node3D = game.player
	await put(Vector3(58, 0.1, 74))
	var men: Array = []
	for at: Vector3 in [Vector3(58, 0, 72.8), Vector3(57.4, 0, 75.4)]:
		var g := one_guard(game.ways.nearest(at))
		men.append(g)
	p.puppet = false
	await seconds(0.2)
	p.yaw = 0.0
	game.equip("")
	var was: Vector3 = men[0].global_position
	await tap("reload")
	await until(func() -> bool: return game.fight._wait <= 0.0, 2.0)
	men[0].jump_to(game.ways.nearest(p.global_position + p.forward() * 1.2))
	was = men[0].global_position
	await tap("fire")
	await seconds(0.9)
	check(not men[0].up() or men[0].staggered > 0.0 and (men[0].global_position - p.global_position).dot(p.forward()) < (was - p.global_position).dot(p.forward()) - 0.4, "thrown over the hip, past him", [men[0].life, men[0].staggered, (men[0].global_position - was).snappedf(0.1)])
	game.equip("sword")
	await seconds(1.2)
	for i in 2: men[i].grit = 60.0
	for i in 2: if men[i].up(): men[i].jump_to(game.ways.nearest(p.global_position + p.forward().rotated(Vector3.UP, [0.2, 1.6][i]) * 1.4))
	for c in ["fire", "fire", "reload"]:
		await tap(c)
		await until(func() -> bool: return game.fight._wait <= 0.0, 2.0)
	check(men.filter(func(g: Node3D) -> bool: return g.up()).is_empty(), "both blades once round: nobody near him stands", men.map(func(g: Node3D) -> int: return g.life))
	await seconds(1.2)
	check(p.person._other == null, "and the second sword is put away")
	p.puppet = true
	part("Her play")
	await _at("stage_part", "play", 19.5)
	check(game.scenes.standing("play") == [4, 4], "four actors on the stage", game.scenes.standing("play"))
	game.state.give("sword",1)
	game.equip("sword")
	await put(game.ways.nearest(game.spot("opera_stage", [0, 1.2, 3.0])))
	await seconds(.25)
	await tap("slot5")
	check(game.in_hand()=="" and game.missions.capital.performing(),"weapons remain in the wings",game.in_hand())
	check(await _beat("play", 90.0), "beaten with the hands, on the stage")
	await seconds(0.6)
	check(now("stage_part") == "back" and game.watch.heat().level == 0, "nobody calls the guards", [now("stage_part"), game.watch.heat()])


func _wagon() -> void:
	part("The tax wagon, at the border")
	land = "border"
	await _at("tax_wagon", "rob")
	game.state.missions.done = ["pay_caravan", "held_letters"]
	check(game.scenes.standing("wagon") == [4, 4], "four soldiers stand about it", game.scenes.standing("wagon"))
	await put(game.ways.nearest(game.scenes.middle("wagon") + Vector3(9, 0, 6)))
	for m: Node3D in game.scenes._meant("wagon"): game.killed(m, Vector3.FORWARD, "blade")
	await seconds(0.8)
	check(now("tax_wagon") == "chest", "beaten, the chest is there", now("tax_wagon"))
	await put(game.ways.nearest(game.guide.goal().at))
	await seconds(0.4)
	var ok_chest: bool = game.reach.wanted(game.reach.use) and game.reach.use.has("act")
	check(ok_chest, "E opens it", game.reach.use.get("label", ""))
	if not ok_chest: return
	var had: int = game.state.bag.coin
	game.reach.use.act.call()
	await until(func() -> bool: return game.page=="read",5.)
	check(game.page=="read" and game.story.holds(["paper wagon_names"]),"read the pay list first",game.page)
	await see_through()
	await until(func() -> bool: return now("tax_wagon") == "back", 6.0)
	check(now("tax_wagon")=="back" and game.state.know("wagon.open") and int(game.state.bag.coin)==had, "the forty silver stay sealed until Nara sees the names", game.state.bag.coin)
	land = "capital"
