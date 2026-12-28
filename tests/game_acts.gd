extends "res://tests/game_lab.gd"
## Acts: that each has one boss with several ways, that it can be seen and heard
## when he is done with, that the end of an Act tells what changed and what is
## left, that the journal says how far one is, and that a save from the time when
## the missions came in another order goes on to the end.
##   tools/godot.sh --headless --fixed-fps 60 --script res://tests/game_acts.gd [-- world]

const Saves := preload("res://game/saves.gd")


func play() -> void:
	await _data()
	await _the_captain()
	await _the_fight()
	await _the_end_of_the_farm()
	await _the_end_of_the_city()
	await _journal()
	await _old_saves()


func _data() -> void:
	part("Every Act has its boss at the end, and a scene for each way he can end")
	await fresh()
	var bad: Array = []
	var before := 0
	for r: Dictionary in game.missions.rows:
		if r.get("side", false): continue
		if int(r.act) < before: bad.append("%s stands after a later Act" % r.id)
		before = int(r.act)
	for a: Dictionary in game.acts.rows:
		if not a.has("boss"): continue
		var all: Array = game.acts.mains(int(a.id))
		if all[-1].id != a.boss.mission: bad.append("%s does not end %s" % [a.boss.mission, a.name])
		if not all[-1].steps.any(func(s: Dictionary) -> bool: return s.id == a.boss.step): bad.append(a.name + " has no step with its boss")
	check(bad.is_empty(), "the main missions stand in the order of the Acts", bad)
	for row: Array in [["thunder", "stop", 2], ["only_door", "decide", 4]]:
		game.state.missions.at = {row[0]: game.missions.row(row[0]).steps.map(func(s: Dictionary) -> String: return s.id).find(row[1])}
		check(game.missions.options(row[0]).size() == int(row[2]), "%s can be done in %d ways" % [row[0], game.missions.options(row[0]).size()])


## The farm, with the captain in the yard and the player on the ledge.
func _yard(step := 2) -> void:
	# Every pre-expansion response must still work on a continued save.
	await fresh(9.0)
	var old: Dictionary = game.packed()
	old.version = 11
	old.state.missions.done = ["warm_room", "roll_call", "two_of_you", "first_horse", "red_thread", "open_hand", "mountain_kept"]
	game.begin(Saves.bring_up(old, game.State.VERSION))
	game.open("")
	game.player.puppet = true
	await empty_streets()
	game.state.missions = {"original_levy":true,"at": {"thunder": step}, "done": ["warm_room", "roll_call", "two_of_you", "first_horse", "red_thread", "open_hand", "mountain_kept"], "act": 1, "told": 1, "followed": "thunder", "from": {1: {"bonds": {}, "trust": {"Stone Ford": 0}, "coin": 0, "fame": 0, "has": []}}}
	game.state.facts["has.glass"] = true
	game.state.facts["lan.shrine"] = true
	game.state.papers.append("owens_tag")
	game.scenes.set_up("levy")
	await put(game.perch("farm_ledge").at)
	await seconds(0.3)


## Turns the pages and says which there were, in their order.
func _told(most := 30) -> Array:
	var out: Array = []
	for i in most * 10:
		await seconds(0.1)
		if game.page == "scene":
			out.append(game.cinema.id)
			game.cinema.finish()
		elif game.page == "tale":
			if out.is_empty() or out[-1] != game.telling.id: out.append(game.telling.id)
			game.turn_tale()
		elif game.page != "": game.open("")
		elif game.tales.is_empty() and game.endings.is_empty(): break
	return out


func _the_captain() -> void:
	part("The captain is looked for, and everything says how long there is")
	await _yard(1)
	var goal: Dictionary = game.guide.goal()
	var captain: Node3D = game.scenes.actor("levy.captain")
	check(goal.kind == "look" and goal.who == captain and game.guide.objects() == [captain], "from the ledge the captain has the brackets, and only he", [goal.get("kind"), goal.get("does")])
	var clock: Array = game.missions.clock("thunder")
	check(clock.size() == 1 and clock[0][0].begins_with("They leave with the grain in"), "the time that is left is on the screen", clock)
	if game.greybox: check(true, "the binoculars are tried in the real place")
	else:
		game.state.facts["has.glass"] = true
		game._raise_glass()
		var to: Vector3 = captain.global_position + Vector3(0, 1.1, 0)
		for i in 100:
			aim_at(to)
			game.view.tick(0.016)
			await physics_frame
			if game.state.know("levy.captain.marked"): break
		check(game.state.know("levy.captain.marked"), "held in the glass for a moment he is found")
		game._lower_glass()
	game.scenes.looked_at(captain)
	await seconds(0.5)
	check(game.missions.step_of("thunder").id == "stop", "and then it is about stopping him")
	for way: String in ["shoot", "scare"]:
		game.missions.choose("thunder", way)
		var now: Dictionary = game.missions.now("thunder")
		check(now.n == 2 and game.guide.goal().at.distance_to(captain.global_position) < 0.1, "%s: on the ledge the marker is on him" % way, now.text)
	game.missions.choose("thunder", "pay")
	check(game.guide.goal().kind == "use", "pay: the marker says what to hold out", game.guide.goal().get("does"))


func _the_fight() -> void:
	part("Hand to hand he is harder than anybody before")
	await _yard()
	var captain: Node3D = game.scenes.actor("levy.captain")
	var man: Node3D = game.scenes.actor("levy.one")
	check(captain.full_grit() > captain.TOUGH and captain.has_meta("boss"), "he can take more than a captain of the watch", captain.full_grit())
	await put(game.ways.nearest(captain.global_position + Vector3(0, 0, 1.4)))
	captain.spot()
	await seconds(0.1)
	game.player.puppet = false
	game.reach.look()
	check(game.reach.use.is_empty() and preload("res://ui/act_card.gd").boss(game) == captain, "while they fight, E offers no wristwatch, and the screen is about him", game.reach.use)
	# With the keys alone: his balance goes, E, and he gets up once.
	captain.staggered = 3.0
	captain.sway = 0.0
	Input.action_press("use")
	var e := InputEventAction.new()
	e.action = "use"
	e.pressed = true
	game._unhandled_input(e)
	Input.action_release("use")
	await seconds(2.6)
	check(captain.up() and captain.rallied and captain.grit > captain.tough * 0.3 and game.player.doing == "", "E beats him down, and he gets up once more", [captain.rallied, captain.grit, game.player.doing])
	captain.rallied = false
	captain.grit = captain.full_grit()
	game.player.puppet = true
	await put(game.ways.nearest(captain.global_position + Vector3(0, 0, 1.4)))
	var blows := 0
	var rallied := 0
	while captain.grit > 0.0 and blows < 40:
		captain.staggered = 1.0
		blows += 1
		if captain.struck_by_hand(45.0, true, false, Vector3.FORWARD) == "down": break
		if captain.rallied and rallied == 0:
			rallied = blows
			check(captain.staggered == 0.0 and man.mind == man.Mind.HUNT, "half beaten he throws him off and calls his men", captain.grit)
	check(rallied > 0 and blows in range(5, 9), "it takes %d heavy blows" % blows)
	game.knocked(captain, Vector3.FORWARD)
	await seconds(0.5)
	check(game.missions.step_of("thunder").id == "stop", "with him down and his men still there it is not over")
	for tag: String in ["levy.one", "levy.two"]: game.knocked(game.scenes.actor(tag), Vector3.FORWARD)
	await seconds(0.6)
	check(game.missions.step_of("thunder").id == "down" and game.guide.cards.any(func(c: Dictionary) -> bool: return c.kind == "won" and "beaten" in c.title and c.act == "Act One"), "with all three down it is, and a card says so", game.guide.cards)


func _the_end_of_the_farm() -> void:
	part("However it went with the captain, the first Act ends, and says how")
	for row: Array in [["levy.captain.dead", "dead", "won"], ["levy.spared", "spared", "won"], ["levy.clear", "fought", "won"], ["levy.paid", "paid", "won"], ["levy.left", "left", "lost"]]:
		await _yard()
		game.endings_too = true
		var had: int = game.state.bag.coin
		match row[1]:
			"dead": game.killed(game.scenes.actor("levy.captain"), Vector3.FORWARD, "shot")
			"spared": game.scenes._struck({}, {"collider": null, "position": game.scenes.actor("levy.captain").eye() + Vector3(0.5, 0, 0)})
			"fought": for tag: String in ["captain", "one", "two"]: game.knocked(game.scenes.actor("levy." + tag), Vector3.FORWARD)
			"paid": game.story.apply(["fact levy.paid"])
			"left": game.scenes.stages.levy.time = 9999.0
		await seconds(0.6)
		game.watch.forget_all()
		check(game.state.know(row[0]) and game.guide.cards.any(func(c: Dictionary) -> bool: return c.kind == row[2]), "%s: a card says how it went" % row[1], game.guide.cards.map(func(c: Dictionary) -> String: return "%s %s" % [c.kind, c.title]))
		await _told()
		game.story.apply(["fact tian.after"])
		await seconds(0.8)
		check(game.missions.doing("short_iron") and game.missions.followed().id == "thunder", "%s: Lan's errand waits, and does not take the marker" % row[1])
		game.story.apply(["fact slept"])
		await seconds(0.5)
		var told: Array = await _told()
		var want := ["end_thunder_" + row[1], "end_thunder_road", "act_1_closed", "act_2"]
		check(told.slice(0, 4) == want, "%s: its scene, the road, the card, and the next title" % row[1], told)
		check("levy_order" in game.state.papers and game.missions.doing("barrow") and game.state.missions.closed == [1], "%s: the orders are in his bag and the road is open" % row[1], game.state.missions)
		var s: Dictionary = game.acts.summary(1)
		check(s.outcome.get("lost", false) == (row[1] == "left") and s.main == [8, 8] and s.sides.open == ["Owens's Pack", "A Maker's Hands"] and "Sniper rifle" in s.earned, "%s: the card has all of it" % row[1], [s.outcome.head, s.main, s.sides, s.earned])
		check(s.places.any(func(p: Array) -> bool: return p[0] == "Stone Ford" and (p[1] < 0) == (row[1] == "left")), "%s: and what the village thinks" % row[1], s.places)
		# What the farm lost is missed at the market.
		had = game.state.bag.coin
		game.story.apply(game.missions.row("barrow").then.filter(func(l: String) -> bool: return not l.begins_with("begin") and not l.begins_with("home")))
		check(game.state.bag.coin - had == (3 if row[1] == "left" else 9), "%s: %d coins for the millet" % [row[1], game.state.bag.coin - had])
	part("Left before the last page, it comes again")
	await _yard()
	game.endings_too = true
	game.state.missions.done.append("thunder")
	game.state.missions.at = {"barrow": 0}
	game.state.missions.act = 2
	game.state.missions.told = 2
	game.save("2")
	game.load_save("2")
	check((await _told()).has("act_1_closed") and 1 in game.state.missions.closed, "after loading, the card of the Act that is over")
	game.save("2")
	game.load_save("2")
	check(not (await _told()).has("act_1_closed"), "and only once")
	game.endings_too = false


func _the_end_of_the_city() -> void:
	part("The second Act ends with Jin Luo")
	for how: String in ["dead", "exposed", "ransomed"]:
		await fresh(10.0)
		await empty_streets()
		game.endings_too = true
		var mains: Array = game.missions.rows.filter(func(r: Dictionary) -> bool: return not r.get("side", false) and int(r.act) < 3 and r.id != "only_door").map(func(r: Dictionary) -> String: return r.id)
		game.state.missions = {"at": {}, "done": mains, "act": 2, "told": 2, "closed": [1], "won": [1], "followed": ""}
		game.state.fates = {"shen": "exposed", "qiao": "warned"}
		game.state.facts["vega.met"] = true
		game.missions.begin("only_door")
		check(game.guide.cards[-1].get("act", "") == "Act Two", "%s: the last mission of the Act is announced as that" % how)
		check((await _told()).has("jin_scales"), "%s: he is shown at his scales" % how)
		if how == "dead": game.state.facts["cracked"] = true
		game.story.apply(["fate jin " + how])
		await seconds(1.2)
		var told: Array = await _told()
		check(told == ["end_only_door_" + how, "ghost"], "%s: the market reacts before the next lead" % how, told)
		check(game.missions.step_of("only_door").id == "driver", "control returns until the parcel is opened")
		game.story.apply(["fact grain.receipt"])
		game.missions.look()
		told = await _told()
		check(told == ["end_only_door_beds", "end_act_2_shot" if how == "dead" else "end_act_2", "act_2_closed", "act_3"], "%s: the receipt leads to the palace and the next act" % how, told)
		check(game.missions.doing("butts") and not game.missions.doing("border_road"),"the receipt goes to Qing before Tang leaves",game.state.missions.at)
		game.missions.go("butts","ask")
		game.story.apply(["fact qing.butts"])
		game.missions.look()
		told=await _told()
		check(game.missions.doing("border_road") and not told.has("end_act_2_road"),"Qing sends Tang to Ma before he sees the road",told)
		game.story.apply(["fact ma.border"])
		game.missions.look()
		told = await _told()
		check(told == ["end_act_2_road"], "the roadblock waits for the caravan enquiry", told)
		check(game.missions.doing("border_road"), "%s: and it goes on, to the border" % how, game.state.missions.at)
		check(game.guide.cards.any(func(c: Dictionary) -> bool: return c.kind == "won"), "%s: a card says that it is won" % how)
	game.endings_too = false
	await fresh(10.0)
	game.state.fates["jin"] = "dead"
	game.tales.append("jin_scales")
	await seconds(0.3)
	check(game.page == "" and game.tales.is_empty(), "nobody is shown at his scales who is dead")


func _journal() -> void:
	part("The journal, by Acts")
	await fresh(10.0)
	var book: Control = game.ui.book
	var first: Array = game.acts.mains(1).map(func(r:Dictionary)->String:return r.id)
	check(first.size()==16 and first[4]=="bread_money" and first[9]=="the_threshold" and first[15]=="thunder","three separate encounters",first)
	game.state.missions = {"at":{"knot":1,"stamp":0},"done": first + ["barrow","teahouse"],"act":2,"told":2,"followed":"knot"}
	var ids: Array = book._journal().map(func(r: Dictionary) -> String: return r.id)
	first.reverse()
	check(ids == ["knot", "stamp", "teahouse", "barrow"] + first,"the current Act first, then the family story in reverse",ids)
	check(game.acts.progress(2) == [2, 24] and game.acts.progress(1) == [16, 16], "how far he is", [game.acts.progress(1), game.acts.progress(2)])
	var names := func() -> Array: return game.acts.targets().map(func(n: Dictionary) -> String: return n.id)
	check(names.call() == ["kou", "shen", "qiao", "jin"], "the targets are those of the Acts he has reached", names.call())
	check(book._ids() == ["shen", "qiao", "jin", "trader", "hideout"], "and on the map the same", book._ids())
	game.state.missions.act = 1
	check(names.call() == ["kou"], "in the first, one", names.call())
	game.state.fates["wu"] = "dead"
	check(names.call() == ["kou", "wu"], "and whoever fell before his time", names.call())
	game.state.missions.act = 4
	check(names.call().size() == 7, "in the fourth, all", names.call())
	for leaf in 5:
		book.leaf = leaf
		game.open("map")
		for i in book._count():
			book.at = i
			book.queue_redraw()
			await process_frame
		book.at = 0
		book.choose()
		game.open("")
	check(true, "every page opens on every line")


## A save as it was written before the Acts were put in order.
func _old(at: Dictionary, done: Array, act: int, more := {}, version := 4) -> void:
	await fresh(10.0)
	await put(game.ways.nearest(Vector3(30, 0, 0)))
	game.save("3")
	var data: Dictionary = Saves.read("3")
	data.version = version
	data.state.missions = {"at": at, "done": done, "act": act, "told": act, "followed": at.keys()[0]}
	data.state.facts["has.rifle"] = true
	for key: String in more: data.state[key] = more[key]
	Saves.write("3", data)
	if not game.load_save("3"): check(false, "it does not load")
	await seconds(0.3)


## Goes through every main mission from here on, and says which.
func _onwards() -> Array:
	var out: Array = []
	var budget:=1
	for r:Dictionary in game.missions.rows:
		if not r.get("side",false):budget+=r.steps.size()
	for i in budget:
		var on: Array = game.missions.under_way().filter(func(r: Dictionary) -> bool: return not r.get("side", false))
		if on.is_empty(): break
		if on.size() > 1: out.append("two at a time: %s" % [on.map(func(r: Dictionary) -> String: return r.id)])
		var id: String = on[0].id
		if out.is_empty() or out[-1] != id: out.append(id)
		if id == "weather": break
		game.missions._move(id, [])
		game.tales.clear()
		game.open("")
	return out


func _old_saves() -> void:
	part("Saves from the old order")
	var one := ["warm_room", "two_of_you", "mountain_kept", "thunder"]
	var two := one + ["barrow", "teahouse", "second_column", "magistrate"]
	var border := ["border_road", "last_well", "pay_caravan", "held_letters", "the_cells", "nine_letters"]
	var capital := ["river_road", "green_flag", "roof_runner", "ears", "reader", "thunder_master", "curtain", "steward"]
	var present := ["string","river_road","passage","green_flag","grain_ship","roof_runner","ear_qi","fish_cart","ears","reader","teachers_box","thunder_master","curtain","long_step","stage_lessons","stage_part","steward"]
	var palace := ["cold_tea","receipts","witnesses","night_tea","empty_granary","chair","first_cart","last_cup","owens_letter","seed_return","supper","weather"]
	var after := border + present + palace
	var from_river: Array = ["butts","border_road","last_well","sand_school","pay_caravan","ning_chest","borrowed_steel","wolf_well","hu_lessons","toll_post","tax_wagon","held_letters","reed_step","the_cells","silver_key","nine_letters"] + present + palace
	for row: Array in [[0, "ledge"], [1, "stop"], [2, "down"], [3, "sleep"]]:
		await _old({"thunder": row[0]}, ["warm_room", "two_of_you", "mountain_kept"], 1)
		check(game.missions.step_of("thunder").id == row[1], "the yard, before %s" % row[1], game.state.missions.at)
	await _old({"magistrate": 0}, two.slice(0, -1), 2)
	check(await _onwards() == ["magistrate", "knot", "names", "one_part", "only_door"] + from_river, "with Shen Wei still to do: the new order")
	await _old({"one_part": 1}, two, 2)
	var way: Array = await _onwards()
	check(way == ["one_part", "only_door", "knot", "names"] + from_river, "in the middle of the salt: on with Jin Luo, then Vega", way)
	check(game.missions.done("knot") and game.acts.over(2), "and nothing is left out")
	await _old({"only_door": 1}, two + ["one_part"], 2, {"fates": {"jin": "dead"}})
	way = await _onwards()
	check(way.slice(-from_river.size() - 2) == ["knot", "names"] + from_river and game.missions.done("only_door"), "Jin Luo just dead: the same", way)
	await _old({"knot": 2}, two + ["one_part", "only_door"], 3, {"fates": {"jin": "dead", "shen": "dead"}})
	check(game.missions.act() == 2 and game.state.missions.closed == [1], "at Vega's door: she belongs to the second Act now", game.state.missions)
	way = await _onwards()
	check(way == ["knot", "names"] + after, "and then to the censor", way)
	await _old({"names": 1}, two + ["one_part", "only_door", "knot"], 3, {"fates": {"jin": "dead", "shen": "dead"}, "later": [[50.0, "fate qiao taken"]]})
	check(game.missions.time_left("names") > 0.0, "with the list still to find, its clock runs on", game.missions.time_left("names"))
	game.endings_too = true
	await _old({"names": 2}, two + ["one_part", "only_door", "knot"], 3, {"fates": {"jin": "dead", "shen": "dead", "qiao": "warned"}})
	await seconds(0.6)
	var told: Array = await _told()
	check(told.has("act_2_closed") and told.has("act_3") and told.find("act_2_closed") < told.find("act_3") and game.missions.doing("border_road"), "there the second Act ends with the abbess", told)
	game.endings_too = false
	# The third Act was in the city then, and began with the censor.
	var past := two + ["one_part", "only_door", "knot", "names"]
	await _old({"reader": 0}, past, 3, {"later": [[70.0, "fate lin taken"]]})
	check(game.missions.doing("border_road") and not game.missions.doing("reader") and game.state.missions.closed == [1, 2] and game.state.later.is_empty(), "with the censor: she is in the capital now, and nobody comes for her before he is there", game.state.missions)
	way = await _onwards()
	check(way == after, "first the border, then the capital, and after it the palace", way)
	await _old({"nine_letters": 0}, past + ["reader"], 3)
	check(game.missions.doing("border_road") and not game.missions.doing("nine_letters") and game.guide.cards.any(func(c: Dictionary) -> bool: return c.kind == "begun"), "General Wu still to do: he is at the border now", game.state.missions)
	check(game.tales.has("act_3") or game.telling.get("id", "") == "act_3", "and the title of the new Act is shown", [game.tales, game.telling])
	game.tales.clear()
	way = await _onwards()
	check(way == border + present.filter(func(id: String) -> bool: return id != "reader") + palace, "the road there first", way)
	await _old({"nine_letters": 1}, past + ["reader"], 3, {"fates": {"wu": "persuaded"}})
	check(game.missions.doing("river_road") and game.missions.done("nine_letters") and 3 in game.state.missions.closed and game.state.know("place.border.open"), "won over in the city: that Act is behind him, and the town is open", game.state.missions)
	await _old({"chair": 0}, past + ["reader", "nine_letters", "thunder_master", "empty_granary"], 4, {"fates": {"wu": "dead"}})
	way = await _onwards()
	check(way == ["river_road", "green_flag", "roof_runner", "ears", "curtain", "steward", "chair", "weather"], "later than that: to the capital first, and then back to where he was", way)
	# So it was until the capital was built: the same missions, in the city, and the boss at a boat.
	for row: Array in [[{"reader": 0}, [], 4, capital, {"later": [[70.0, "fate lin taken"]]}], [{"reader": 1}, [], 4, capital.filter(func(id: String) -> bool: return id != "reader"), {"fates": {"wu": "beaten", "lin": "warned"}}], [{"steward": 0}, ["reader", "thunder_master", "empty_granary", "chair"], 4, ["river_road", "green_flag", "roof_runner", "ears", "curtain", "steward"], {"fates": {"wu": "dead", "zhao": "persuaded"}, "facts": {"cao.out": true, "has.rifle": true}, "later": [[70.0, "fact cao.gone"]]}]]:
		await _old(row[0], past + border + row[1], row[2], row[4], 6)
		check(game.missions.doing("river_road") and (game.tales.has("act_4") or game.telling.get("id", "") == "act_4") and not game.state.know("cao.out") and game.state.later.is_empty(), "%s: the ship to the capital, and the title of the new Act" % [row[0]], [game.state.missions, game.state.later])
		game.tales.clear()
		way = await _onwards()
		check(way.slice(0, row[3].size()) == row[3] and way[-1] == "weather" and way.has("chair") != row[1].has("chair"), "and on to the storm", way)
	await _old({"weather": 0}, past + ["reader", "nine_letters", "thunder_master", "empty_granary", "chair", "steward"], 5, {"fates": {"wu": "dead"}})
	check(game.missions.step_of("weather").id == "wait" and game.state.missions.closed == [1, 2, 3, 4], "before the storm", game.state.missions)
