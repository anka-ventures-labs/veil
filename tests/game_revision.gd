extends "res://tests/game_fight.gd"
## Check the boundaries between systems as well as each individual move or film.


func play() -> void:
	await _promotions()
	await _ring()
	await _inputs()
	await _courier()
	await _intent_and_contact()
	await _answer()
	await _read_guard()
	await _evidence()
	await _confidence()
	await _two_records()
	await _return_to_the_farm()
	await _last_call()
	await _two_campaigns()
	await _six_chests()
	await _capital_milestones()


func _promotions() -> void:
	part("An older campaign keeps one main mission")
	await fresh()
	var old: Dictionary = game.packed()
	old.version = 8
	var done := ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow", "teahouse", "second_column", "magistrate", "knot", "names", "one_part", "only_door"]
	old.state.missions = {"at": {"old_master": 1, "first_horse": 2, "border_road": 0}, "done": done, "act": 3, "told": 3, "followed": "border_road"}
	game.begin(game.Saves.bring_up(old, game.State.VERSION))
	var m: RefCounted = game.missions
	check(m.step_of("first_horse").id == "ride" and m.row("first_horse").side, "the optional ride keeps its progress")
	m._move("old_master", [])
	check(game.acts.over(2) and m.doing("border_road") and not m.doing("last_well"), "finishing a former errand cannot fork the story")
	m._move("border_road", [])
	m._move("border_road", [])
	check(m.doing("last_well") and not m.done("hu_lessons"), "continue at the frontier with new lessons still ahead")


func _ring() -> void:
	part("The palace watch looks away only for the fight")
	await fresh(20.0)
	game.state.missions.done = game.missions.rows.filter(func(r: Dictionary) -> bool: return r.act < 5 and not r.get("side", false)).map(func(r: Dictionary) -> String: return r.id)
	game.missions.begin("palace_ring")
	var palace := one_guard(game.spot("throne", [0, 0, 34]))
	var outside := one_guard(YARD)
	var clan: Node3D = game.scenes.actor("palace_ring.one")
	palace.spot()
	check(not palace.active() and not game.fight._eligible(palace) and game.fight._eligible(clan), "only the clan guard fights in the palace")
	check(game.fight._eligible(outside), "a street guard in another ward is still a valid opponent")
	for who: Node3D in game.scenes._meant("palace_ring"): game.knocked(who, Vector3.ZERO)
	game.scenes.tick(0.2)
	game.missions.look()
	palace.spot()
	check(game.missions.doing("chair") and palace.active() and game.fight._eligible(palace), "vigilance returns as the hearing begins")
	game.story.apply(["fate zhao persuaded"])
	game.killed(game.court.who("zhao"), Vector3.ZERO, "knife")
	check(game.curfew() and game.state.know("martial") and game.cinema.ending("chair") == ["court_falls"], "a dead ruler cannot open the gates")
	check(not game.story.holds(game.missions.row("seed_return").needs) and game.finish().any(func(line: String) -> bool: return line.begins_with("Emperor Zhao lived long enough")), "the epilogue remembers the order without starting a new delivery")
	game.state.hour = 19.0 + 59.0 / 60.0
	var day: int = game.state.day
	game.wait_until(20.0, false)
	check(game.state.day == day and is_equal_approx(game.state.hour, 20.0), "a minute to opening stays a minute")
	game.state.facts.lantern_pass = true
	game.state.pass_time(10.0)
	check(not game.state.know("lantern_pass"), "a journey that skips dawn still expires the pass")
	game.state.elsewhere.border = {"evidence": {"items": {"sidearm": 1, "rifle": 1}}}
	check(not game.rifle.have("pistol") and not game.rifle.have("rifle"), "travel cannot release a seized gun")


func _inputs() -> void:
	part("Uppercuts with all techniques learned")
	await ring(1.5)
	var f: Node = game.fight
	for move: Dictionary in f.moves: game.state.facts["move." + move.id] = true
	for keys: String in ["HL", "LHL", "HHL", "KHL"]:
		f._cancel()
		for key_: String in keys: f._go(key_, false)
		check(f._blow[0] == ("hip_throw" if keys == "HL" else "rising"), keys, f._blow)


func _courier() -> void:
	part("A nonlethal chase still allows Yan's race")
	land = "capital"
	await fresh(10.0)
	game.missions.go("roof_runner", "chase")
	game.knocked(game.scenes.actor("runner.yan"), Vector3.ZERO)
	game.missions.look()
	game.missions.look()
	game.court.settle()
	var yan: Node3D = game.court.who("yan")
	check(game.missions.done("roof_runner") and yan.visible and yan.talk_id() == "yan", "Yan can issue the race challenge after a knockout")
	game.killed(game.court.who("feng"), Vector3.ZERO, "knife")
	game.missions.begin("curtain")
	game.missions.look()
	var gallery: Vector3 = game.spot("opera_east", [0, 3, 0])
	game.player.global_position = gallery
	var offers: Array = game.errands(gallery).filter(func(o: Dictionary) -> bool: return "silk robe" in o.label)
	check(not offers.is_empty(), "the gallery has a costume if Feng died before giving one")
	if not offers.is_empty():
		game.story.apply(game.missions.step_of("curtain").use[0].do)
		game.missions.look()
		check(game.missions.step_of("curtain").id == "ear", "the borrowed robe admits him to the play")
	land = ""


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
	check(behind.staggered == 0.0, "the second guard is still standing at launch")
	await seconds(0.23)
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
	g.struck_by_hand(20.0, false, true, Vector3.LEFT)
	check(g.striking > 0.0, "a light cut cannot cancel a red attack")
	g.struck_by_hand(20.0, true, false, Vector3.LEFT)
	check(g.striking < 0.0 and g._lights == 0, "a heavy interrupts and changes the pattern")
	g.red = false
	g.striking = 0.15
	g.struck_by_hand(20.0, false, false, Vector3.LEFT)
	check(g.striking > 0.0, "a late jab trades with a committed swing")
	g.struck_by_hand(20.0, false, true, Vector3.LEFT)
	check(g.striking < 0.0, "a sword cut stops an ordinary swing before the second cut")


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

	m.go("names", "qiao")
	m.follow("names")
	m.choose("names", "persuade")
	for paper: String in ["arrest_list", "hospice_book", "silver_receipt"]: game.story.learn(paper)
	var qiao: Node3D = game.court.who("qiao")
	game.knocked(qiao, Vector3.ZERO)
	check(game.guide.goal().get("kind") == "body", "search Qiao for the letter while she is unconscious")
	game.story.learn("abbess_letter")
	check(game.guide.goal().get("kind") == "wait", "with the letter in hand, let Qiao wake up")
	game.bodies.rouse(game.bodies.row_of(qiao))
	check(game.guide.goal().get("kind") == "talk" and m.now("names").done == ["fate qiao persuaded"], "after she wakes, speak to her without repeating the knockout")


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


func _two_campaigns() -> void:
	part("Saves from both branches")
	await fresh()
	var data: Dictionary = game.packed()
	data.version = 6
	data.state.missions = {"at": {"weather": 1}, "done": ["chair", "steward"], "act": 5, "told": 5, "followed": "weather", "closed": [1, 2, 3, 4]}
	data.state.facts.merge({"storm.listen": true, "cao.taken": true}, true)
	data.pending_story = ["end_steward_taken", "end_steward_grain"]
	var saved: Dictionary = game.Saves.bring_up(data, game.State.VERSION)
	game.endings_too = true
	game.begin(saved)
	check(game.missions.step_of("weather").id == "signal", "an interrupted radio call stays at the farm gate")
	check(game.endings == ["end_legacy_steward_taken", "end_legacy_steward_grain"], "old ferry films stay in Lingzhou", game.endings)
	check(game.state.know("place.palace.open") and game.state.know("cao.taken"), "the capital is open and the old decision stands")
	check(game.missions.done("six_chests"), "the boat only sails once in an old campaign")
	game.endings_too = false
	saved.version = 7
	saved.state.facts.erase("storm.listen")
	saved.pending_story = []
	game.begin(game.Saves.bring_up(saved, game.State.VERSION))
	check(game.missions.step_of("weather").id == "choose", "a capital save already at the choice skips the new radio step")
	check(game.acts.mains(4).size() == 12 and game.acts.mains(5).size() == 4, "the theatre, granary, hearing and storm all have a place")

	# The old version had a timer running on Cao himself. The new version
	# must keep it separate from the capital's encounter.
	await fresh()
	var boat: Dictionary = game.packed()
	boat.version = 6
	var done: Array = []
	for r: Dictionary in game.missions.rows:
		if not r.get("side", false) and (r.act < 4 or r.id in ["reader", "thunder_master", "empty_granary", "chair"]): done.append(r.id)
	boat.state.missions = {"at": {"steward": 0}, "ways": {"steward": "shoot"}, "done": done, "act": 4, "told": 4, "followed": "steward"}
	boat.state.facts.merge({"count.copied": true, "cao.out": true}, true)
	boat.state.later = [[game.state.day * 24.0 + game.state.hour + 3.5, "fact cao.gone"]]
	game.begin(game.Saves.bring_up(boat, game.State.VERSION))
	check(game.missions.doing("river_road") and game.missions.doing("six_chests"), "the ship to Yunjing and the old pursuit are both available")
	check(game.missions.chosen("six_chests").get("id") == "shoot" and game.scenes.actor("landing.one") != null, "the chosen route and escort survive the move")
	check(is_equal_approx(game.missions.time_left("six_chests"), 3.5), "the ship sails at the original time")
	game.state.pass_time(4.0)
	game.story.run_late()
	game.missions.look()
	check(game.missions.done("six_chests") and game.state.know("purser.gone") and not game.state.know("cao.gone"), "the ship leaves without deciding Cao’s fate")


func _six_chests() -> void:
	part("The ferry after the capital")
	for how: String in ["taken", "dead", "gone", "knocked"]:
		await fresh()
		game.state.fates.cao = "dead"
		game.state.facts["count.copied"] = true
		game.state.missions.done.append("chair")
		game.missions.look()
		var id := "six_chests"
		check(game.missions.doing(id) and game.missions.time_left(id) <= 0.0, "the boat waits until the notice is read")
		await _complete_action(game.missions.step_of(id).use[0])
		if game.page == "scene": game.cinema.finish()
		game.tales.clear()
		check(game.missions.time_left(id) > 13.8 and game.scenes.actor("landing.one") != null, "fourteen hours and a guarded landing")
		game.missions.choose(id, "shoot")
		check(game.missions.now(id).mark.perch == "thunder_rock", "Thunder Rock overlooks the landing")
		var data: Dictionary = game.packed()
		game.begin(data)
		game.open("")
		game.court.settle()
		var paymaster: Node3D = game.court.who("purser")
		check(paymaster.visible and game.scenes.actor("landing.one") != null and game.missions.time_left(id) > 13.8, "the paymaster, escort and deadline survive a reload")
		match how:
			"taken":
				game.talk(paymaster)
				var deals: Array = game.choices().filter(func(c: Dictionary) -> bool: return c.to == "go")
				check(not deals.is_empty(), "the paymaster will trade the chests for his freedom")
				if not deals.is_empty(): game.choose(deals[0])
				game.speak("")
			"dead": game.killed(paymaster, Vector3.ZERO, "shot")
			"knocked": game.knocked(paymaster, Vector3.ZERO)
			"gone":
				game.state.pass_time(15.0)
				game.story.run_late()
		game.missions.look()
		var verdict := "taken" if how == "knocked" else how
		check(game.missions.done(id) and game.cinema.ending(id) == ["end_cargo_" + verdict], "a separate ending for " + how, game.cinema.ending(id))
		check(not game.scenes.stages.has("landing") and game.state.fates.cao == "dead" and game.missions.time_left(id) <= 0.0, "the escort and clock are gone, Cao's fate stays put")


func _capital_milestones() -> void:
	part("New friendships in Yunjing")
	land = "capital"
	await fresh()
	for id: String in game.regard.book:
		check(game.regard.confidences.get(id, []).size() == 4, "four conversations for " + id)
	for id: String in ["yan", "wen", "feng", "bai", "qi", "ferryman"]:
		var who: Node3D = game.court.who(id)
		game.player.global_position = who.global_position + Vector3.RIGHT
		game.state.bonds[id] = 8
		for level in [2, 4, 6, 8]:
			game.regard.goodbye(who)
			var key := "confidence_%s_%d" % [id, level]
			check(game.endings == [key] and game.cinema.has(key), "remember " + key, game.endings)
			game.endings.clear()
			game.state.facts[key] = true
	land = ""
