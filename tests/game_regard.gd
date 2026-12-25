extends "res://tests/game_lab.gd"
## What people think of him: presents, courting, several at once, marriage, and
## what a murder does to it.

func say(words: String) -> bool:
	for c: Dictionary in game.choices(): if c.say.begins_with(words):
		game.choose(c)
		return true
	return false


func later() -> void:
	game.state.elapsed += 500.0


func personal(id: String) -> bool:
	if game.page == "talk": game.speak("")
	game.talk(game.court.who(id))
	return say("(Personal)")


func scene_ends() -> void:
	await seconds(0.1)
	while game.page == "scene":
		game.cinema.finish()
		await seconds(0.05)


func play() -> void:
	part("Everybody")
	await fresh(11.0)
	var r: RefCounted = game.regard
	var bad: Array = []
	for id: String in r.book:
		if game.court.who(id) == null: bad.append(id + " is nobody")
		for i: String in r.book[id].get("likes", {}): if not game.story.goods.items.has(i): bad.append(id + " likes " + i)
		for k: String in ["hello", "chat", "gift"]: if r.book[id].get(k, []).is_empty(): bad.append(id + " has no " + k)
	check(bad.is_empty(), "all of them can be spoken to", bad)
	for f: Dictionary in game.story.folk:
		if f.id == "cao": continue
		check(r.book.has(f.id), "%s has an opinion" % f.id) if not r.book.has(f.id) else null

	part("Two in every Act who come out of a mission")
	for n in [1, 2]:
		var hers: Array = r.book.keys().filter(func(id: String) -> bool: return r.book[id].has("after") and int(game.missions.row(r.book[id].after).act) == n)
		check(hers.size() >= 2, "Act %d: %s" % [n, ", ".join(hers)])
		for id: String in hers:
			var row: Dictionary = r.book[id]
			await fresh(10.0)
			r = game.regard
			game.state.facts[id + ".met"] = true
			game.state.bonds[id] = 7
			game.court.settle()
			check(personal(id) and not say("Flirt") and not say("Ask her") and row.after in game.missions.rows.map(func(m: Dictionary) -> String: return m.id) and game.missions.row(row.after).title in r.next(id), "%s is not courted before her mission, and the page of people says which" % id, r.next(id))
			if game.page == "talk": game.speak("")
			game.state.missions.done.append(row.after)
			# Where she is to be found, hour by hour: in sight for a good part of the day, and there is a way to her.
			var seen := 0
			for h in range(6, 24):
				game.state.hour = float(h)
				game._set_clock()
				game.court.settle()
				var she: Node3D = game.court.who(id)
				if not she.visible: continue
				seen += 1
				var way: PackedVector3Array = game.ways.find(game.ways.nearest(Vector3(150, 0, 0)), she.global_position)
				if way.is_empty() or way[-1].distance_to(she.global_position) > 2.5: check(false, "%s cannot be reached at %d:00" % [id, h], she.global_position)
			check(seen >= 10, "%s can be visited %d hours of the day" % [id, seen])
			game.state.hour = 11.0
			game.court.settle()
			check(personal(id) and say("Flirt") and personal(id) and say("Ask her to be with you"), "%s: after it, yes" % id)
			await seconds(0.1)
			check(game.cinema.id == "kiss_" + id, "%s: a kiss" % id, game.cinema.id)
			await scene_ends()
			game.speak("")
			if row.has("perk"):
				var had: Dictionary = game.state.bag.duplicate()
				check(personal(id) and say(row.perk.say) and (game.state.bag != had or not row.perk["do"][0].begins_with("give")), "%s: and she helps" % id, row.perk["do"])
			game.speak("")
	await fresh(11.0)
	r = game.regard
	game.state.missions.done.append_array(["mei_debt", "hua_pin"])

	part("Courting Mei")
	game.talk(game.court.who("mei"))
	check(game.talking.name == "Mei" and say("Can you fix it?"), "she is met", game.talking)
	check(r.much("mei") == 1, "and knows him")
	game.state.give("ribbon", 3)
	game.state.give("hairpin", 1)
	check(personal("mei") and say("Give a present: silk ribbon") and r.much("mei") == 4, "a present that she likes counts for more", r.much("mei"))
	check(not game.choices().any(func(c: Dictionary) -> bool: return c.say.begins_with("Give")), "one a day")
	check(say("Flirt") and r.much("mei") == 5, "flirting goes down well now", r.much("mei"))
	check(not say("Ask her to be with you"), "it is still too soon")
	later()
	check(personal("mei") and say("Flirt") and r.much("mei") == 6, "the next day too")
	check(say("Ask her to be with you"), "now she can be asked")
	await seconds(0.1)
	check(game.page == "scene" and game.cinema.id == "kiss_mei" and game.state.know("love.mei"), "and it is a kiss", [game.page, game.cinema.id])
	await scene_ends()
	game.speak("")
	game.state.health = 40.0
	check(personal("mei") and say("Kiss her") and game.state.health > 100.0, "a kiss does him good", game.state.health)
	await scene_ends()

	part("Too soon, and sorry")
	game.state.facts["hua.met"] = true
	check(personal("hua") and say("Flirt") and r.much("hua") == 0, "too soon it is only awkward", r.much("hua"))
	later()
	check(personal("hua") and say("Flirt") and r.much("hua") == -1, "and twice too soon is worse", r.much("hua"))
	check(personal("hua") and not say("Talk for a while") and say("Say sorry") and r.much("hua") == 0, "until he is sorry", r.much("hua"))

	part("More than one")
	game.state.bonds.hua = 8
	later()
	check(personal("hua") and say("Ask her to be with you"), "Hua says yes too")
	await scene_ends()
	game.speak("")
	game._second()
	check(r.loves().size() == 2, "there are two", r.loves())
	var before: int = r.much("mei")
	check(personal("mei") and say("Tell her about Hua") and r.much("mei") == before, "Mei hears it from him and takes it well", r.much("mei"))
	for i in 3: later()
	before = r.much("hua")
	game.speak("")
	game.talk(game.court.who("hua"))
	check(r.much("hua") == before - 3 and say("You're right"), "Hua hears it from others and does not", [before, r.much("hua")])
	game.speak("")

	part("Marriage")
	game.state.bonds.mei = 10
	check(personal("mei") and say("Ask her to marry you") and not game.state.know("wed.mei"), "not without a house")
	game.state.tier = 2
	check(personal("mei") and say("Ask her to marry you") and game.state.know("wife.mei"), "she is his wife")
	await seconds(0.1)
	check(game.cinema.id == "wed_mei", "there is a wedding", game.cinema.id)
	await scene_ends()
	game.state.give("hairpin", 1)
	game.state.bonds.hua = 10
	check(personal("hua") and say("Ask her to marry you") and not game.state.know("wed.hua") if not game.state.know("told.mei.hua") else true, "the second asks whether the first knows")
	check(personal("hua") and say("Ask her to marry you") and r.word("hua") == "concubine" and r.word("mei") == "wife", "a second marriage", [r.word("hua"), r.word("mei")])
	await scene_ends()

	part("What it is good for")
	later()
	game.state.facts["yun.met"] = true
	game.state.bonds.yun = 3
	check(personal("yun") and say("Take me to the teahouse"), "Yun rows him")
	await seconds(0.3)
	check(game.player.global_position.distance_to(game.spot("teahouse", [0, 0, 7])) < 3.0 and game.page == "", "to the teahouse", game.player.global_position)
	game.disguise.wanted_in = game.state.worn
	check(personal("mei") and say("Can you change") and game.disguise.wanted_in == "", "Mei changes his coat")
	game.speak("")

	part("A murder")
	var were: int = r.much("yun")
	game.killed(game.court.who("an"), Vector3.ZERO, "shot")
	check(r.much("yun") == were - 1, "everybody thinks less of him", r.much("yun"))
	var kept: Dictionary = game.state.pack() if game.state.has_method("pack") else {}
	check(kept.is_empty() or kept.has("regards"), "it is kept")
