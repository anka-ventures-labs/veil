extends "res://tests/game_lab.gd"
## The six: that every place and paper in the data exists, that each of them
## can be dealt with alive, and that the city shows it afterwards.


func play() -> void:
	await _data()
	_opening_canon()
	await _hours()
	await _shen_alive()
	await _jin_alive()
	await _ransom()
	await _every_ending()
	await _after()
	_epilogue()


func _data() -> void:
	part("The data")
	await fresh()
	var bad: Array = []
	for f: Dictionary in game.story.here(game.story.court + game.story.folk):
		for s: Dictionary in f.day + [f.refuge]:
			if s.place != "" and game.world.place(s.place).is_empty(): bad.append(f.id + " " + s.place)
			elif game.spot(s.place, s.get("off", [0, 0, 0])).distance_to(game.spot(s.place, s.get("off", [0, 0, 0]), false)) > 4.0: bad.append("%s cannot stand at %s" % [f.id, s])
	check(bad.is_empty(), "everybody's hours are at real places", bad)
	bad = []
	var start: Vector3 = game.marks.of("post")[0].at
	for id: String in game.story.papers:
		if land_of(game.story.papers[id]) != land: continue
		var at: Vector3 = game.reach.paper_at(id)
		if at == Vector3.INF: continue
		var stand: Vector3 = game.ways.nearest(at)
		var way: PackedVector3Array = game.ways.find(game.ways.nearest(start), stand)
		if way.is_empty() or way[-1].distance_to(at) > 2.4: bad.append([id, at, way[-1] if not way.is_empty() else null])
	# The first is on the lookout, up a ladder.
	bad = bad.filter(func(b: Array) -> bool: return b[0] != "field_note")
	check(bad.is_empty(), "every paper can be walked up to", bad)
	check(game.story.papers.size() >= 25 and game.story.gossip.size() >= 40, "papers and talk to find", [game.story.papers.size(), game.story.gossip.size()])
	for n: Dictionary in game.story.court:
		var alive: Array = n.fates.keys().filter(func(k: String) -> bool: return k != "dead")
		check(n.ways.size() >= 3 and not alive.is_empty(), "%s: %d ways, alive by %s" % [n.name, n.ways.size(), ", ".join(alive)])
	var fallen: Array = []
	for x: Dictionary in game.story.here(game.story.gossip):
		if x.get("place", "") != "" and game.world.place(x.place).is_empty(): fallen.append(x.id)
	check(fallen.is_empty(), "talk happens at real places", fallen)


func _opening_canon() -> void:
	part("Opening rewrite & canon guard")
	var files: Array[String] = []
	for dir_path: String in ["res://game/story", "res://places/border/story", "res://places/capital/story"]:
		var d := DirAccess.open(dir_path)
		if d == null: continue
		for fn: String in d.get_files():
			if fn.ends_with(".json"): files.append(dir_path + "/" + fn)
	check(files.size() >= 25, "scanned live story files", files.size())
	var banned_global := [
		"off its hinges", "marks on the door", "frost was still on the door",
		"carry him on the door", "door that had carried", "plank across the door",
		"old hinge", "for the hinge", "fit the hinge", "laid the kitchen door",
		"on the kitchen door", "pried the kitchen door", "kitchen door back on",
		"hang the kitchen door", "orange thread", "orange stitch", "orange belt",
		"sew it back", "borrow your knife", "lift the black belt", "beyond the belt",
		"past the belt", "black webbing", "seat belt still has",
	]
	var hits: Array = []
	for path: String in files:
		var raw := FileAccess.get_file_as_string(path).to_lower()
		for phrase: String in banned_global:
			if raw.contains(phrase): hits.append("%s: %s" % [path, phrase])
	check(hits.is_empty(), "no old door-carrying or orange-thread beats in live story files", hits)
	var cs: Dictionary = game.story.read("cutscenes")
	var opening_lines := ""
	for sc: String in ["storm", "found", "wake"]:
		for sh: Dictionary in cs[sc].shots:
			for row: Array in sh.get("says", []): opening_lines += str(row[1]).to_lower() + "\n"
	var opening_hits: Array = []
	for phrase: String in ["army boots", "deserter", "hammer", "hinge", "kitchen door", "orange", "seat belt"]:
		if opening_lines.contains(phrase): opening_hits.append(phrase)
	check(opening_hits.is_empty(), "opening scenes free of army boots, deserter, door carrying and orange thread", opening_hits)
	check(opening_lines.contains("carabiner") and opening_lines.contains("handcart") and opening_lines.contains("light on his wrist") and opening_lines.contains("hemp"),
		"opening scenes carry strange-clothes wonder, handcart rescue and carabiner plant")
	var webbing: Dictionary = game.story.papers.get("torn_webbing", {})
	check(str(webbing.get("text", "")).to_lower().contains("key clip") and str(webbing.get("eli", "")).to_lower().contains("rice stalk"),
		"torn_webbing paper pays off Pike's jammed key clip")
	var pike_first: String = JSON.stringify(game.story.talks.pike.nodes.first).to_lower()
	var cap_cs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://places/capital/story/cutscenes.json"))
	var pike_found: String = JSON.stringify(cap_cs.pike_found).to_lower()
	var pike_act4: String = JSON.stringify(cap_cs.end_act_4_pike).to_lower()
	check(pike_first.contains("key clip") and pike_found.contains("key clip") and pike_act4.contains("key clip"),
		"Act IV Pike scenes and dialogue pay off the key clip token")


func _hours() -> void:
	part("Their hours")
	await fresh(7.0)
	var shen: Node3D = game.court.who("shen")
	var hall: Vector3 = game.world.place("yamen_hall").at
	check(shen.global_position.distance_to(hall) < 14.0, "Shen Wei begins the day at home", shen.global_position)
	game.state.hour = 7.6
	await seconds(25.0)
	var throne: Vector3 = game.world.place("throne").at
	check(shen.walking() and shen.global_position.distance_to(hall) > 14.0, "and sets out for the palace", shen.global_position)
	var men: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "escort" and g.duty.of == shen)
	check(men.size() == 2 and men.all(func(g: Node3D) -> bool: return g.global_position.distance_to(shen.global_position) < 9.0), "with his men beside him", men.map(func(g: Node3D) -> float: return snappedf(g.global_position.distance_to(shen.global_position), 0.1)))
	var far: float = shen.global_position.distance_to(throne)
	await seconds(20.0)
	check(shen.global_position.distance_to(throne) < far - 10.0, "getting nearer to it")
	shen.scare()
	await seconds(3.0)
	check(shen.stop == shen.row.refuge, "after an attempt he goes to ground")


func _shen_alive() -> void:
	part("Shen Wei, exposed, without a drop of blood")
	await fresh(10.0, "servant")
	await empty_streets()
	check(game.story.known("shen").size() == 1, "the dossier begins with one line")
	await put(game.ways.nearest(game.reach.paper_at("second_ledger")))
	check(use_named("Read: "), "his second ledger is by his desk")
	check(game.page == "read" and "second_ledger" in game.state.papers, "and can be read")
	press("pause")
	game.open("")
	check(game.story.known("shen").size() > 1 and game.story.ways("shen").size() > 1, "the dossier fills")
	var board: Dictionary = game.marks.of("notice")[0]
	await put(game.ways.nearest(board.at))
	check(use_named("Read the notice board") and game.page == "talk", "the notice board can be used")
	var nail: Array = game.choices().filter(func(c: Dictionary) -> bool: return c.say.contains("ledger"))
	check(nail.size() == 1, "and offers the ledger")
	game.choose(nail[0])
	check(game.state.fates.get("shen") == "exposed" and game.state.tally.killed == 0, "Shen Wei is out of office and alive")
	game.speak("")
	check(game.court.who("shen").gone_away, "and leaves")
	check(game.page == "" , "and play goes on")


func _jin_alive() -> void:
	part("Persuading, face to face")
	await fresh(15.0, "townsman")
	game.story.learn("second_ledger")
	game.story.learn("debt_note")
	game.court.settle()
	var shen: Node3D = game.court.who("shen")
	await put(game.ways.nearest(shen.global_position + Vector3(0, 0, 1.3)))
	check(use_named("Speak to Shen Wei"), "he can be spoken to in petition hours", [shen.global_position, shen.stop])
	var deep := 0
	while game.page == "talk" and deep < 5:
		var c: Array = game.choices().filter(func(o: Dictionary) -> bool: return o.get("to", "") != "" or o.has("do") and o.do.any(func(d: String) -> bool: return d.begins_with("fate")))
		if c.is_empty(): break
		game.choose(c[0])
		deep += 1
	check(game.state.fates.get("shen") == "persuaded", "and gives way to what is known of him", game.state.fates)
	game.speak("")
	check(not shen.gone_away, "and stays in his office")


func _ransom() -> void:
	part("Taking one alive")
	await fresh(10.0)
	await empty_streets()
	game.state.base = 0
	game.state.tier = 1
	var jin: Node3D = game.court.who("jin")
	var home: Vector3 = game.ways.nearest(game.home_at() + Vector3(1.5, 0, 1.5))
	await put(home)
	jin.halt()
	jin.jump_to(home + Vector3(0, 0, -1))
	game.knocked(jin, Vector3.FORWARD)
	check(game.state.fates.is_empty(), "knocked out is not out of office")
	game.reach.lift(jin)
	await until(func() -> bool: return game.player.carrying != null, 4.0)
	game.reach.put_down()
	check(game.state.know("captive.jin"), "carried to the hideout, he is a captive")
	var lin: Node3D = game.court.who("shen")
	game.knocked(lin, Vector3.UP)
	game.bodies.hide(game.bodies.row_of(lin))
	game.wait_until(16.5, false)
	check(lin.visible and lin.up() and not jin.up(), "a hidden mark wakes for the next appointment unless held for ransom")
	await fresh()
	var qiao: Node3D = game.court.who("qiao")
	game.knocked(qiao, Vector3.FORWARD)
	game.reach.lift(qiao)
	await until(func() -> bool: return game.player.carrying != null, 4.0)
	game.reach.stash({"at": Vector3(0, -1.8, 60), "drown": true})
	check(game.state.fates.get("qiao") == "dead" and game.state.tally.killed == 1, "drowning a mark changes the office and counts once")


func _every_ending() -> void:
	part("Every fate of everyone")
	await fresh()
	var n := 0
	for noble: Dictionary in game.story.court:
		for how: String in noble.fates:
			game.new_campaign("marksman")
			game.story.apply(["fate %s %s" % [noble.id, how]])
			n += 1
			if game.state.fates.get(noble.id) != how or noble.fates[how].get("city", "") == "" or noble.fates[how].get("note", "") == "": check(false, "%s %s" % [noble.id, how])
			await physics_frame
	check(n >= 14, "all can happen and are told", n)


func _after() -> void:
	part("What stays changed")
	await fresh(10.0)
	var before: Dictionary = {}
	for item: String in game.story.goods.items: before[item] = game.economy.price(item, true)
	var moved := {}
	for noble: Dictionary in game.story.court:
		for how: String in noble.fates:
			game.state.fates = {noble.id: how}
			for item: String in before:
				if game.economy.price(item, true) != before[item]: moved[noble.id] = true
	check(moved.size() >= 2, "prices follow who holds office", moved.keys())
	await fresh(10.0)
	var men: int = game.watch.guards.size()
	game.killed(game.court.who("zhao"), Vector3.FORWARD, "shot")
	check(game.watch.city > 0.0 and game.watch.guards.size() > men, "the emperor's death raises the city and puts more men on the streets", [men, game.watch.guards.size()])
	await fresh(22.0)
	check(game.curfew(), "there is a curfew")
	game.state.fates["zhao"] = "persuaded"
	check(not game.curfew(), "unless he was persuaded to lift it")


func _epilogue() -> void:
	part("The end")
	var ends := {}
	for t in 5:
		game.new_campaign("marksman")
		if t > 0:
			for noble: Dictionary in game.story.court:
				var ways: Array = noble.fates.keys()
				game.state.fates[noble.id] = "dead" if t == 1 else ways[t % ways.size()]
			game.state.tally.killed = 14 if t == 1 else 0
		var told: Array[String] = game.finish()
		ends["\n".join(told)] = true
		check(told.size() >= 6 and not told.any(func(s: String) -> bool: return s.strip_edges() == ""), "an ending of %d pages" % told.size())
	check(ends.size() >= 4, "and they differ", ends.size())
