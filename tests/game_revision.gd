extends "res://tests/game_fight.gd"
## Check the boundaries between systems as well as each individual move or film.


func play() -> void:
	await _intent_and_contact()
	await _answer()
	await _read_guard()
	await _evidence()
	await _confidence()
	await _two_records()
	await _return_to_the_farm()
	await _last_call()


func _intent_and_contact() -> void:
	part("Steering a buffered punch")
	var g := await ring(1.5)
	g._reload = 30.0
	var p: Node3D = game.player
	var f: Node = game.fight
	var h := one_guard(YARD + Vector3(0, 0, -2.5), 0.0)
	h.spot()
	h._reload = 30.0
	await seconds(0.1)
	p.puppet = true
	f.lock(true)
	check(f.foe == g, "the lock starts on the first guard")
	f.strike()
	p.wish = Vector2.UP.rotated(p.yaw)
	f.strike()
	p.wish = Vector2.ZERO
	await seconds(0.92)
	check(f.last == h and f.foe == h and f.flow == 2, "the second punch switches guards even after releasing movement", f.flow)
	g = await ring(1.6)
	g._reload = 30.0
	f = game.fight
	f.charge = f.FULL
	var before: float = g.grit
	check(f.end_it() and g.grit == before and f.full(), "a finisher reserves its target without spending anything")
	f.broken()
	await seconds(0.7)
	check(g.grit == before and f.charge == f.FULL - 3, "an interrupted finisher costs only the normal hit penalty")


func _answer() -> void:
	part("Red attacks")
	var g := await ring(1.5)
	var f: Node = game.fight
	g.red = true
	g.striking = 0.15
	check(f.dodge() and f.reply_to() == g and g.striking < 0.0, "a late dodge opens one reply against the attacker")
	f.strike()
	await seconds(1.2)
	check(f.last == g and f.flow == 3 and not f.reply_to(), "a buffered riposte lands for two points and consumes the opening", f.flow)
	g = await ring(1.5)
	g.red = true
	g.striking = 0.65
	check(game.fight.dodge() and not game.fight.reply_to() and g.striking > 0.0, "an early dodge leaves the attack live")
	var behind := one_guard(YARD + Vector3(-2.7, 0, 0), -PI * 0.5)
	behind.spot()
	behind._reload = 30.0
	await seconds(0.08)
	game.fight._drive(g, Vector3.LEFT)
	check(behind.staggered > 0.0, "driving a guard into another staggers the second")


func _read_guard() -> void:
	part("Reading a repeated opening")
	var g := await ring(1.5)
	g.grit = 500.0
	g.rotation.y = -PI * 0.5
	var hits := []
	for i in 3:
		g.busy = 0.0
		hits.append(g.struck_by_hand(20.0, false, false, Vector3.LEFT))
	check(hits == ["hit", "hit", "blocked"], "a ready guard learns the third identical light opening", hits)
	g.red = true
	g.striking = 0.52
	g.struck_by_hand(20.0, false, false, Vector3.LEFT)
	check(g.striking > 0.0, "a light strike cannot cancel a red attack")
	g.struck_by_hand(20.0, true, false, Vector3.LEFT)
	check(g.striking < 0.0 and g._lights == 0, "a heavy interrupts and changes the pattern")


func _evidence() -> void:
	part("Where the journal points next")
	await fresh()
	var m: RefCounted = game.missions
	game.state.missions.at = {"only_door": 0, "magistrate": 0, "chair": 0}
	game.state.papers.append_array(["salt_sample", "second_ledger", "granary_count", "clan_letters"])
	check(m.chosen("only_door").id == "expose" and m.now("only_door").mark.paper == "porter_tally", "the sample points to the tally")
	check(m.chosen("magistrate").id == "expose" and m.chosen("chair").id == "persuade", "the papers suggest public or private confrontation")
	m.choose("only_door", "kill")
	check(m.chosen("only_door").id == "kill", "a deliberate route always overrides a suggestion")


func _confidence() -> void:
	part("A favour remembered at the next meeting")
	await fresh()
	var lan: Node3D = game.court.who("lan")
	await put(game.ways.nearest(lan.global_position))
	game.player.global_position = lan.global_position + Vector3.RIGHT
	game.endings_too = true
	game.state.bonds.lan = 4
	for level: int in [2, 4]:
		var name_ := "confidence_lan_%d" % level
		game.talk(lan)
		game.speak("")
		check(game.endings == [name_] and name_ in game.packed().pending_story, "one earned memory waits for each goodbye", game.endings)
		await seconds(0.12)
		check(game.cinema.id == name_, "the memory plays when the conversation closes", game.cinema.id)
		game.cinema.skip()
		game.cinema.skip()
		check(game.state.know(name_) and game.page == "", "skipping still records this conversation")
	game.regard.goodbye(lan)
	check(game.endings.is_empty(), "a third goodbye does not repeat a memory")
	game.endings_too = false
	game.talk(game.court.who("qing"))
	check(game.cinema.id == "measure", "Qing demonstrates the shot when the player actually meets her")
	game.cinema.finish()
	check(game.page == "talk" and game.talking.id == "qing", "the conversation resumes after her demonstration")
	game.speak("")


func _complete_action(use: Dictionary) -> void:
	await put(game.spot(use.place, use.get("off", [0, 0, 0])))
	check(use_named(use.label), "the player can " + use.label.to_lower())
	await seconds(float(use.get("seconds", 0.0)) + 0.6)


func _two_records() -> void:
	part("The spare register")
	for i in 2:
		await fresh()
		var m: RefCounted = game.missions
		m.begin("witnesses")
		await _complete_action(m.step_of("witnesses").use[0])
		m.choose("witnesses", ["burn", "keep"][i])
		var use: Dictionary = m.step_of("witnesses").use[i]
		check(m.now("witnesses").mark.place == use.place, "the selected route points to the interaction", use.place)
		await _complete_action(use)
		check(m.done("witnesses") and game.state.know("ward.burned") == (i == 0) and game.state.know("ward.hidden") == (i == 1), "the two choices leave different evidence")
		check(game.cinema.ending("witnesses").size() == 1, "one closing scene fits this outcome")


func _return_to_the_farm() -> void:
	part("Returning the grain and leaving a record")
	await fresh()
	var m: RefCounted = game.missions
	for id: String in ["receipts", "seed_return", "owens_letter"]:
		m.begin(id)
		for step: Dictionary in m.row(id).steps:
			await _complete_action(step.use[0])
		check(m.done(id) and game.cinema.ending(id).size() == 1, "a film closes " + id)
	var epilogue: Array = game.finish()
	var linked := false
	for page: Dictionary in game.story.epilogue:
		if "seed.sent" in page.when and "claims.up" in page.when: linked = page.text in epilogue
	check(linked, "posting the tally in the city changes the outcome at the farm")
	check(game.state.know("letter.sealed"), "the family keeps a letter for Owens's daughter")


func _last_call() -> void:
	part("The last call")
	for i in 2:
		await fresh()
		var m: RefCounted = game.missions
		m.begin("weather")
		game.state.missions.at.weather = 1
		if i == 1: game.state.facts["storm.listen"] = true
		m.resume()
		check(m.step_of("weather").id == ["choose", "signal"][i], "old saves keep the choice and new saves keep the radio")
		m.go("weather", "choose")
		var route: String = ["home", "stay"][i]
		m.choose("weather", route)
		var use: Dictionary = m.step_of("weather").use[i]
		check(m.now("weather").use[0] == use, "journal and field agree on " + route)
		game.endings_too = true
		game.story.apply(use.do)
		m.look()
		check(m.done("weather") and game.endings == ["end_weather_" + route, route], "the choice queues a film before the last page", game.endings)
		var saved: Dictionary = game.packed()
		game.begin(saved)
		game.open("")
		await seconds(0.15)
		check(game.cinema.id == "end_weather_" + route, "the film survives a save and reload", game.cinema.id)
		game.cinema.finish()
		for n in 5:
			if game.page == "tale": game.turn_tale()
		check(game.page == "epilogue" and game.ui.page.pages.closing.size() > 1, "the last page opens the consequences of the journey", game.page)
		game.endings_too = false
