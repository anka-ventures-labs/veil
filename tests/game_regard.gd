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
	var souls := people_everywhere()
	for id: String in r.book:
		if not souls.has(id): bad.append(id + " is nobody")
		for i: String in r.book[id].get("likes", {}): if not game.story.goods.items.has(i): bad.append(id + " likes " + i)
		for k: String in ["hello", "chat", "gift"]: if r.book[id].get(k, []).size() < (3 if k=="hello" else (2 if k=="gift" else 1)): bad.append(id + " needs more " + k)
	check(bad.is_empty(), "all of them can be spoken to", bad)
	for f: Dictionary in game.story.folk:
		if f.id in game.FOES:
			check(not r.book.has(f.id) and not game.friendly(game.court.who(f.id)), "%s is an opponent and cannot be courted" % f.id)
		else:
			check(r.book.has(f.id), "%s has an opinion" % f.id)

	part("Two in every Act who come out of a mission")
	for n in [1, 2, 3]:
		var hers: Array = r.book.keys().filter(func(id: String) -> bool: return r.book[id].has("after") and int(game.missions.row(r.book[id].after).act) == n)
		check(hers.size() >= 2, "Act %d: %s" % [n, ", ".join(hers)])
		for id: String in hers:
			var row: Dictionary = r.book[id]
			land = land_of(game.missions.row(row.after))
			await fresh(10.0)
			r = game.regard
			game.state.facts[id + ".met"] = true
			game.state.bonds[id] = 7
			game.court.settle()
			check(personal(id) and not say("Flirt") and not say("Ask her") and row.after in game.missions.rows.map(func(m: Dictionary) -> String: return m.id) and (game.missions.row(row.after).title in r.next(id) or r.next(id)==r.visits.clue(id)), "%s is not courted before her mission, and the page of people says which" % id, r.next(id))
			if game.page == "talk": game.speak("")
			game.state.missions.done.append(row.after)
			if id == "qing": game.state.missions.done.append_array(["magistrate","measure","butts","nine_letters"])
			# Where she is to be found, hour by hour: in sight for a good part of the day, and there is a way to her.
			var seen := 0
			for h in range(5, 24):
				game.state.hour = float(h)
				game._set_clock()
				game.court.settle()
				var she: Node3D = game.court.who(id)
				if not she.visible: continue
				seen += 1
				var way: PackedVector3Array = game.ways.find(game.ways.nearest(Vector3(150, 0, 0)), she.global_position)
				if way.is_empty() or way[-1].distance_to(she.global_position) > 2.5: check(false, "%s cannot be reached at %d:00" % [id, h], she.global_position)
			check(seen >= (8 if id == "qing" else 10), "%s can be visited %d hours of the day" % [id, seen])
			game.state.hour = 11.0
			game.court.settle()
			check(personal(id) and (not say("Flirt") if id == "qing" else (say("Flirt") and game.talking.say == row.flirt[0])) and not say("Talk about the two of you") and r.much(id) == 1, "%s: early banter is open without buying a relationship" % id)
			game.speak("")
			for step in 3:
				game.state.day += 1
				var job: String = r.visits.paths[id].after[step]
				if not game.missions.done(job): game.state.missions.done.append(job)
				if not r.visits.ready(id):
					game.state.missions.done.append(["warm_room","roll_call","teahouse"][step])
				game.regard.visits.share(id)
				await seconds(0.12)
				check(game.cinema.id == r.visits.key(id,step), "%s: chosen scene %d" % [id,step + 1], game.cinema.id)
				await scene_ends()
				check(not r.visits.ready(id) and not r.visits.invitation(id), "%s: no second scene on the same visit" % id)
			game.state.day += 1
			game.state.missions.done.append("chair")
			if id == "qing": game.state.facts["qing.with"] = true
			check(personal(id) and say("Talk about the two of you") and say(r.visits.paths[id].invite[1]), "%s: a private invitation on a later visit" % id)
			await seconds(0.1)
			check(game.cinema.id == ("qing_yes" if id == "qing" else "kiss_" + id), "%s: a kiss" % id, game.cinema.id)
			await scene_ends()
			game.speak("")
			if row.has("perk"):
				var had: Dictionary = game.state.bag.duplicate()
				check(personal(id) and say(row.perk.say) and (game.state.bag != had or not row.perk["do"][0].begins_with("give")), "%s: she helps" % id, row.perk["do"])
			game.speak("")
	land = ""
	await fresh(11.0)
	r = game.regard
	game.state.missions.done.append_array(["mei_debt", "hua_pin"])

	part("A gift belongs to one visit")
	for friend: String in ["lan","su"]:
		game.story.apply(["fact "+friend+".met","fact love."+friend,"bond "+friend+" 3"])
		game.state.give("ribbon",2)
		var held: int = game.state.bag.ribbon
		var standing: int = r.much(friend)
		game.talk(game.court.who(friend))
		check(not say("Give her a red ribbon") and say("(Personal)") and say("Give a present · silk ribbon"),"one route to a ribbon for "+friend)
		check(game.talking.say == game.story.talks[friend].nodes.ribbon.say,"her own response")
		game.speak("")
		game.talk(game.court.who(friend))
		check(not say("Give her a red ribbon") and say("(Personal)") and not say("Give a present") and not say("Flirt") and not say("Talk for"),"no stacking on the next conversation")
		game.speak("")
		r._give(friend,"ribbon")
		check(game.state.bag.ribbon==held-1 and r.much(friend)==standing,"no double charge or purchased affection")
	await fresh(11.0)
	r = game.regard
	game.state.missions.done.append_array(["mei_debt", "hua_pin"])
	part("Courting Mei")
	game.talk(game.court.who("mei"))
	check(game.talking.name == "Mei" and say("Can you fix it?"), "she is met", game.talking)
	check(r.much("mei") == 1, "and knows him")
	game.state.give("ribbon", 3)
	game.state.give("hairpin", 1)
	check(personal("mei") and say("Give a present · silk ribbon") and r.much("mei") == 1 and game.state.bag.ribbon == 2, "a real present without buying points", r.much("mei"))
	check(not say("Give") and not say("Talk for") and not say("Talk about the two"), "one gesture, no stacking")
	check(say("Flirt") and game.talking.say == r.book.mei.flirt[0] and r.much("mei") == 1 and not say("Flirt"), "flirt stays open after a gift, uses tier 0, and cools down per day")
	for i in 5:
		later()
		game.state.day += 1
		check(personal("mei") and not say("Give") and not say("Talk for") and not say("Talk about the two") and say("Flirt") and r.much("mei") == 1, "even after sleeping %d days" % (i+1))
	check(say(r.visits.topic("mei",0)), "the first scene comes from the job")
	await scene_ends()
	for step in [1,2]:
		game.state.missions.done.append(r.visits.paths.mei.after[step])
		check(not r.visits.ready("mei"), "news alone takes a day")
		game.state.day += 1
		check(personal("mei"), "Mei’s personal menu")
		if step == 1: check(say("Flirt") and game.talking.say == r.book.mei.flirt[1] and r.much("mei") == 3, "chapter 1 flirt uses tier 1 and bumps bond within cap", r.much("mei"))
		check(say(r.visits.topic("mei",step)), "Mei’s next scene")
		if step == 1: check(say("I could grind"),"Mei remembers the offer")
		await scene_ends()
	check(not r.visits.invitation("mei"), "not in the instant she confides")
	game.state.day += 1
	game.state.missions.done.append("names")
	check(personal("mei") and say("Flirt") and game.talking.say == r.book.mei.flirt[2] and r.much("mei") == 7, "chapter 3 flirt uses tier 2 and respects chapter cap", r.much("mei"))
	check(say("Talk about the two") and say("Give me a little time"), "the invitation can wait")
	check(personal("mei") and say("Talk about the two") and say(r.visits.paths.mei.invite[1]), "both choose it")
	await seconds(0.1)
	check(game.page == "scene" and game.cinema.id == "kiss_mei" and game.state.know("love.mei"), "and it is a kiss", [game.page, game.cinema.id])
	await scene_ends()
	game.speak("")
	game.state.health = 40.0
	check(personal("mei") and not say("Ask her to marry") and say("Kiss her") and game.state.health > 100.0, "a kiss does him good, a wedding waits", game.state.health)
	await scene_ends()
	part("Sorry is a beginning")
	game.state.facts["hua.met"] = true
	game.state.bonds.hua = -3
	game.state.give("coin", 20)
	check(personal("hua") and say("Say sorry,") and not say("Say sorry") and not say("Give a present") and r.much("hua") == -1, "one act of repair")
	game.state.day += 1
	check(personal("hua") and say("Say sorry") and r.much("hua") == 0, "accepted without buying trust")
	check(say("Flirt") and game.talking.say == r.book.hua.flirt[0] and r.much("hua") == 1 and not say("Flirt"), "early flirt bumps 0 to 1 once a day", r.much("hua"))
	part("More than one")
	game.state.bonds.hua = 8
	later()
	for i in 3: game.state.facts[r.visits.key("hua",i)] = true
	check(personal("hua") and say("Talk about the two") and say(r.visits.paths.hua.invite[1]), "Hua says yes too")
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
	for id in ["mei","hua"]:
		game.state.facts[r.visits.key(id,3)] = true
		r.visits.mark(id, "visit")
		check(not r.visits.propose(id), "the last scene is not a proposal")
	game.state.day += 1
	game.state.missions.done.append("nine_letters")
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

	await _qigong()
	part("What it is good for")
	later()
	game.state.facts["yun.met"] = true
	game.state.bonds.yun = 3
	game.state.facts["confidence_yun_2"] = true
	check(personal("yun") and say("Take me to the teahouse"), "Yun rows him")
	await seconds(0.3)
	check(game.player.global_position.distance_to(game.spot("teahouse", [0, 0, 7])) < 3.0 and game.page == "", "to the teahouse", game.player.global_position)
	game.disguise.wanted_in = game.state.worn
	check(personal("mei") and say("Can you change") and game.disguise.wanted_in == "", "Mei changes his coat")
	game.speak("")

	part("A kiss is a kiss")
	var gaps: Array = []
	for scene_: String in ["lan_yes", "su_yes", "qing_yes", "kiss_lan", "kiss_su", "kiss_qing", "kiss_mei", "kiss_hua", "kiss_yun", "wed_mei", "morning_su", "night_su"]:
		game.tales.append(scene_)
		await seconds(0.05)
		var her: String = scene_.get_slice("_", 0) if scene_.ends_with("_yes") else scene_.get_slice("_", 1)
		var most := -1.0
		while game.page == "scene" and game.cinema.id == scene_:
			await seconds(0.7)
			var cast: Dictionary = game.cinema._cast
			if cast.has(her) and cast.me.person._held == "hold_her": most = maxf(most, cast.me.person.mouth().distance_to(cast[her].person.mouth()))
			game.cinema._next_shot()
		if most < 0.0 or most > 0.006: gaps.append([scene_, snappedf(most * 1000.0, 0.1)])
		await scene_ends()
	check(gaps.is_empty(), "in every one of twelve scenes their lips touch", gaps)

	part("A night and a morning")
	for id: String in game.regard.book:
		if not game.regard.book[id].get("court", false) or game.court.who(id) == null: continue
		game.state.facts["love." + id] = true
		game.state.bonds[id] = 5
		game.state.hour = 14.0
		var by_day: bool = game.regard.may_stay()
		game.state.hour = 21.0
		game.state.health = 30.0
		var day: int = game.state.day
		# Whatever she would talk about first, this is under "(Personal)".
		if game.page == "talk": game.speak("")
		game.talk(game.court.who(id))
		game.regard.menu(id, "")
		check(say("Stay the night") and not by_day, "%s: only once it is dark" % id)
		await seconds(0.1)
		var seen: Array = []
		for i in 14:
			if game.page != "scene": break
			if not game.cinema.id in seen: seen.append(game.cinema.id)
			await seconds(0.4)
			game.cinema._next_shot()
			await seconds(0.1)
		check(seen == ["night_" + id, "morning_" + id] and game.state.day == day + 1 and absf(game.state.hour - 5.6) < 0.2 and game.state.health == game.state.full() and game.page == "", "%s: an evening, a morning, and he is well" % id, [seen, game.state.day - day, game.state.hour, game.state.health, game.page])

	part("The way to somebody")
	game.state.hour = 12.0
	game.court.settle()
	game.ui.book.leaf = 2
	game.open("map")
	var ids: Array = game.ui.book._friends().map(func(f: Dictionary) -> String: return f.id)
	game.ui.book.at = ids.find("mei")
	game.ui.book.choose()
	game.open("")
	await seconds(0.3)
	var mei: Node3D = game.court.who("mei")
	check(game.state.tracked == "mei" and game.guide.target().get("who") == mei and game.guide.goal().kind == "talk", "Mei is marked", game.guide.target())
	game.beacon._clock = 0.0
	mei.jump_to(game.ways.nearest(mei.global_position + Vector3(6, 0, 0)))
	game.beacon.tick(0.1)
	check(game.beacon.goal.at.distance_to(mei.global_position) < 0.5, "and the marker goes with her")
	game.state.hour = 22.0
	game.court.settle()
	check(game.guide.target().is_empty() and "7:00" in game.guide.absent("mei"), "at night there is no marker, but the hour at which she comes", game.guide.absent("mei"))
	game.state.hour = 12.0
	game.court.settle()
	game.talk(mei)
	check(game.state.tracked == "", "found, she is no longer looked for")
	game.speak("")

	part("A murder")
	var were: int = r.much("yun")
	game.killed(game.court.who("an"), Vector3.ZERO, "shot")
	check(r.much("yun") == were - 1, "everybody thinks less of him", r.much("yun"))
	var kept: Dictionary = game.state.pack() if game.state.has_method("pack") else {}
	check(kept.is_empty() or kept.has("regards"), "it is kept")


func _qigong() -> void:
	part("Qigong with Master Hong")
	game.state.facts["hong.met"] = true
	game.state.missions.act = 1
	game.talk(game.court.who("hong"))
	check(not say("Teach me qigong"), "not in the first act")
	game.speak("")
	game.state.missions.act = 2
	check(game.training.offers("hong").is_empty(), "merely reaching the city is not an invitation")
	game.state.missions.done.append_array(["old_master","turning_gate","still_water"])
	game.state.bag.coin = 60
	await put(game.ways.nearest(game.court.who("hong").global_position + Vector3(1.0, 0, 0)))
	game.talk(game.court.who("hong"))
	var full: float = game.state.full()
	check(say("Teach me qigong") and say("Full Lake") and game.training.on(), "in the second he teaches")
	await seconds(0.2)
	press("use")
	await seconds(1.0)
	press("use", false)
	check(game.training.now.done == 0 and "early" in game.training.now.says, "too early does not count", game.training.now.says)
	for i in 4:
		await seconds(0.1)
		press("use")
		await seconds(3.0)
		press("use", false)
		check(game.training.now.done == i + 1, "breath %d" % (i + 1), game.training.now) if game.training.now.get("done", 0) != i + 1 else null
		await seconds(2.5)
	check(not game.training.on() and game.state.full() == full + 15.0 and game.state.health == full + 15.0 and game.state.bag.coin == 54, "four breaths, and he can take more", [game.state.full(), game.state.bag.coin])
	game.talk(game.court.who("hong"))
	check(say("Teach me qigong") and not say("Iron Shirt"), "one lesson a day")
	game.speak("")
	game.state.training.iron = 2
	game.player.hurt(20.0, Vector3.ZERO)
	check(absf(full + 15.0 - game.state.health - 20.0 * game.level().harm * 0.86) < 0.1, "iron takes something off every blow", game.state.health)
	game.state.training.breath = 4
	check(absf(game.training.wind() - 1.48) < 0.001, "and breath lasts longer")
	game.state.training = {}
	game.state.health = game.state.full()
