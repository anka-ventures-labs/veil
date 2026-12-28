extends "res://tests/game_lab.gd"
## The campaign: that its data hangs together, that it can be played from the
## warm room to the storm, that its people can be befriended and lost, and that
## a save in the middle of a scene comes back to it.

## Facts that code writes. The rest must be written by some line of the data.
const BY_CODE := ["did.blended", "did.listened", "did.passed", "did.scoped", "did.named", "did.map", "shrine.found", "camp.1", "boat.leaving", "evidence.held", "tally.clean", "tally.many", "cracked", "captive.jin", "lantern_pass",
	# riding.gd says these.
	"did.mounted", "did.called", "did.stabled", "horse.came", "horse.dead"]
const WORDS := ["hour", "day", "fate", "wears", "has", "trust", "paper", "heard", "calm", "mission", "doing", "act", "bond", "legend", "near", "above", "aboard", "armed", "scoped", "alone", "home", "indoors", "low", "down", "vantage", "out", "carrying", "built", "dark", "blackout"]
const RESULTS := ["fact", "unfact", "give", "take", "clothes", "trust", "fate", "paper", "note", "hours", "begin", "bond", "fear", "known", "in", "once", "drop", "cue", "do", "scene", "strike", "with", "lead", "home", "tell", "wear", "until", "health", "fame", "armor", "if"]


func play() -> void:
	await _hangs_together()
	await _watched()
	await _first_act()
	await _the_rest()
	await _friends()
	await _in_the_street()
	await _legend_grows()
	await _back_to_a_scene()


# ------------------------------------------------------------------ the data

var _made := {}
var _asked := {}
var _bad: Array = []
## Every place and person there is, not only of where he is.
var _spots := {}
var _souls := {}
## The scenes of all places.
var _scenes := {}


func _hangs_together() -> void:
	part("The data hangs together")
	await fresh()
	var story: RefCounted = game.story
	_spots = places_everywhere()
	_souls = people_everywhere()
	for fact: String in BY_CODE: _made[fact] = true
	# So Cao ended in campaigns from before the capital was built.
	for fact: String in ["cao.dead", "cao.taken", "cao.gone"]: _made[fact] = true
	for id: String in game.regard.book:
		if game.regard.book[id].get("court", false):
			_made["love." + id] = true
			_made["wed." + id] = true
	for id: String in game.Places.all():
		var more: Variant = game.Places.brings(id, "cutscenes")
		if more: _scenes.merge(more)
	for n: Dictionary in story.court: _made["seen." + n.id] = true
	for p: String in _souls:
		_made[p + ".rode"] = true
		_made[p + ".dead"] = true
	for id: String in story.read("scenes"):
		var row: Dictionary = story.read("scenes")[id]
		for end: String in ["clear", "over", "left", "ran", "seen", "spared", "there", "won"]: _made["%s.%s" % [id, end]] = true
		for m: Dictionary in game.missions.rows: for s: Dictionary in m.steps: if s.get("mark", {}).get("stage", "") == id and s.mark.has("tag") and not row.actors.any(func(a: Dictionary) -> bool: return a.tag == s.mark.tag): _bad.append("nobody called %s on %s" % [s.mark.tag, id])
		for a: Dictionary in row.get("actors", []) + row.get("things", []):
			for end: String in ["down", "dead", "warned", "met", "marked", "caught"]: _made["%s.%s.%s" % [id, a.tag, end]] = true
			if a.get("place", "") != "" and not _spots.has(a.place): _bad.append("scene %s at %s" % [id, a.place])
	for f: String in _souls: _made[f + ".led"] = true
	_walk_data(story.read("missions"), "missions")
	for row: Dictionary in story.read("encounters"):
		for u: Dictionary in row.get("use", []): _walk_data(u, "encounters")
		if row.when.is_empty() or row.good.is_empty(): _bad.append("encounter " + row.id)
	for file: String in ["talks", "papers", "gossip", "folk", "court", "questions", "epilogue", "goods"]: _walk_data(story.read(file), file)
	_walk_data(story.read("scenes"), "scenes")
	_walk_data(story.read("options"), "options")
	var books: Dictionary = game.cinema.book.duplicate()
	for id: String in game.Places.all():
		for file: String in ["talks", "gossip", "folk", "cutscenes"]:
			var more: Variant = game.Places.brings(id, file)
			if more == null: continue
			_walk_data(more, id + " " + file)
			if file == "cutscenes": books.merge(more)
	var lost: Array = _asked.keys().filter(func(f: String) -> bool: return not _made.has(f) and not f.begins_with("once."))
	var told := {"storm": true, "found": true, "wake": true}
	for file: String in ["missions", "talks", "court"]: for m: RegExMatch in RegEx.create_from_string("tell (\\w+)").search_all(FileAccess.get_file_as_string("res://game/story/%s.json" % file)): told[m.get_string(1)] = true
	# The pages of an Act are told by acts.gd, and what follows an ending by `next`.
	for a: Dictionary in game.acts.rows: for id: String in ["act_%d" % a.id, "act_%d_closed" % a.id]: told[id] = true
	for id: String in story.read("scenes"): told[story.read("scenes")[id].get("meets", "")] = true
	for row: Dictionary in books.values():
		var after: Variant = row.get("next", [])
		for id: String in (after if after is Array else [after]):
			told[id] = true
			if not story.tales.has(id) and not books.has(id): _bad.append("nothing called %s follows" % id)
	for m: RegExMatch in RegEx.create_from_string("\"([a-z_]+)\"").search_all(FileAccess.get_file_as_string("res://game/main.gd")): told[m.get_string(1)] = true
	for id: String in story.tales.keys() + books.keys():
		# The ends of missions, kisses and weddings are found by their names: game_endings.gd, game_regard.gd.
		if not told.has(id) and not id.begins_with("end_") and not id.get_slice("_", 0) in ["kiss", "wed", "night", "morning", "arrive", "confidence"]: _bad.append("nobody tells " + id)
	check(_bad.is_empty(), "every word, place, person, paper and stage in the data exists", _bad)
	check(lost.is_empty(), "every fact that is asked for can come true", lost.map(func(f: String) -> String: return "%s (%s)" % [f, _asked[f]]))
	var mute: Array = []
	for t: String in story.talks:
		var talk: Dictionary = story.talks[t]
		var to := {}
		for n: String in talk.nodes:
			for c: Dictionary in talk.nodes[n].get("choices", []): to[c.get("to", "")] = true
		for n: String in talk.nodes:
			if not n in talk.open and not to.has(n): mute.append(t + " " + n)
		for n: String in talk.open + to.keys():
			if n != "" and not talk.nodes.has(n): _bad.append(t + " " + n)
		if not talk.get("any", false):
			for n: String in talk.open.slice(0, -1):
				if talk.nodes[n].get("when", []).is_empty(): _bad.append("%s %s hides what comes after" % [t, n])
	check(mute.is_empty() and _bad.is_empty(), "every line of every talk can be reached", mute + _bad)


## Whether a thing on a stage stands on something and can be seen from near a
## point, by somebody on his feet or crouched.
func _can_be_shot(stage: String, from: Vector3, within: float) -> Array:
	var bad: Array = []
	game.scenes.set_up(stage)
	await seconds(0.1)
	for tag: String in game.scenes.stages[stage].things:
		var t: Node3D = game.scenes.stages[stage].things[tag]
		var under: Dictionary = game.ray(t.global_position + Vector3(0, 0.3, 0), t.global_position - Vector3(0, 0.5, 0), 1)
		if under.is_empty(): bad.append(tag + " floats")
		t.collision_layer = 0
		var seen := false
		for i in 60:
			var at: Vector3 = from + Vector3(randf_range(-within, within), 0, randf_range(-within, within))
			var foot: Dictionary = game.ray(at + Vector3(0, 2, 0), at - Vector3(0, 2, 0), 1)
			if foot and (game.clear(foot.position + Vector3(0, 1.55, 0), t.global_position + Vector3(0, 0.25, 0)) or game.clear(foot.position + Vector3(0, 1.0, 0), t.global_position + Vector3(0, 0.25, 0))): seen = true
		if not seen: bad.append(tag + " cannot be seen")
	game.scenes.strike(stage)
	return bad


func _watched() -> void:
	part("Things to shoot at")
	await fresh(10.0)
	var unseen: Array = await _can_be_shot("jars", game.world.place("hermitage").at, 6.0)
	check(unseen.is_empty(), "the jars stand on the slope and are seen from the shrine", unseen)
	unseen = await _can_be_shot("scale", game.perch("kiln_knoll").at, 2.0)
	check(unseen.is_empty(), "the hollow weight is seen from Kiln Knoll", unseen)
	for row: Array in [["levy", "farm_ledge"], ["landing", "thunder_rock"]]:
		game.scenes.set_up(row[0])
		await seconds(0.2)
		var from: Vector3 = game.perch(row[1]).at
		var hid: Array = game.scenes.stages[row[0]].who.keys().filter(func(t: String) -> bool: return not [1.5, 1.0].any(func(h: float) -> bool: return game.clear(from + Vector3(0, h, 0), game.scenes.stages[row[0]].who[t].global_position + Vector3(0, 1.3, 0))))
		check(hid.size() <= 1, "%s is overlooked by %s" % row, [hid, int(from.distance_to(game.scenes.middle(row[0])))])
		game.scenes.strike(row[0])
	part("Scenes that are watched")
	await fresh(10.0)
	var bad: Array = []
	var long := 0.0
	for id: String in game.cinema.book:
		var row: Dictionary = game.cinema.book[id]
		# She lives in another town, and he meets her there.
		if id.get_slice("_", 0) in ["kiss", "wed", "night", "morning"] and game.court.who(id.get_slice("_", 1)) == null: continue
		if row.place != "" and game.world.place(row.place).is_empty(): bad.append(id + " at " + row.place)
		var here: Vector3 = game.court.who("lan").global_position
		# As it is when the player is somewhere else: nobody is near him.
		for f: Node3D in game.court.folk + game.court.six: f.person.detail(2)
		game.tales.append(id)
		await seconds(0.1)
		if game.page != "scene": bad.append(id + " does not begin")
		for s: Dictionary in row.shots:
			var length: float = game.cinema._length(s)
			long += length
			var cam: Camera3D = game.cinema._camera
			await seconds(0.1)
			for tag: String in game.cinema._cast: if game.cinema._cast[tag].person._level != 0: bad.append("%s: %s is drawn as from afar" % [id, tag])
			if game.cinema.id != id:
				bad.append(id + " ends early")
				break
			for l: Array in s.get("says", []):
				if not game.cinema._cast.has(l[0]): bad.append("%s: nobody called %s" % [id, l[0]])
			var seen: bool = game.clear(cam.global_position, game.cinema._look) or cam.global_position.distance_to(game.cinema._look) > 12.0
			if not seen: bad.append("%s: a wall before the camera" % id)
			if not game.clear(cam.global_position + Vector3(0, 0.02, 0), cam.global_position + Vector3(0, 0.3, 0)): bad.append("%s: the camera is in something" % id)
			game.cinema._next_shot()
		await seconds(0.2)
		# An evening goes on in the morning. It comes up in this list by itself.
		if game.page == "scene" and "tell " + game.cinema.id in row.get("then", []):
			game.cinema.finish()
			await seconds(0.2)
		if game.page != "": bad.append(id + " does not end")
		# A night later they are where the hour has them.
		var later: bool = row.get("then", []).any(func(line: String) -> bool: return line.begins_with("until"))
		if later:
			game.state.hour = 10.0
			game.court.settle()
		elif game.court.who("lan").global_position.distance_to(here) > 2.0: bad.append(id + " leaves people elsewhere")
	check(bad.is_empty(), "%d scenes, %d s in all, begin, are seen, and end" % [game.cinema.book.size(), int(long)], bad)
	game.tales.append("levy_comes")
	await seconds(0.2)
	for i in 100:
		if game.page != "scene": break
		await seconds(1.0)
	check(game.page == "", "one plays through by itself")


func _walk_data(of: Variant, from: String) -> void:
	if of is Array:
		for x: Variant in of: _walk_data(x, from)
	elif of is Dictionary:
		for key: String in of:
			var v: Variant = of[key]
			if key in ["when", "needs", "done", "lost", "past"] and v is Array:
				for line: Variant in v: if line is String: _condition(line, from)
			elif key == "any" and v is Array:
				for way: Variant in v: for line: String in way: _condition(line, from)
			elif key in ["do", "then", "on", "else", "gives", "death", "knockout"] and v is Array:
				for line: Variant in v: if line is String: _result(line, from)
			elif key == "mark":
				if v.has("who") and not _souls.has(v.who): _bad.append("%s who %s" % [from, v.who])
				if v.has("paper") and not game.story.papers.has(v.paper): _bad.append("%s paper %s" % [from, v.paper])
				if v.has("perch") and not _spots.has(v.perch): _bad.append("%s perch %s" % [from, v.perch])
				if v.has("place") and v.place != "" and not _spots.has(v.place): _bad.append("%s place %s" % [from, v.place])
			else: _walk_data(v, from)


func _condition(line: String, from: String) -> void:
	var w := line.trim_prefix("!").split(" ")
	if w.size() == 1 and not w[0] in WORDS: _asked[w[0]] = from
	elif not w[0] in WORDS: _bad.append("%s: %s" % [from, line])
	elif w[0] in ["mission", "doing"] and game.missions.row(w[1]).is_empty(): _bad.append("%s: %s" % [from, line])
	elif w[0] == "paper" and not game.story.papers.has(w[1]): _bad.append("%s: %s" % [from, line])
	elif w[0] in ["near", "above", "aboard", "blackout"] and w.size() == 3 and w[1] != "evidence" and not _souls.has(w[1]) and not _spots.has(w[1]): _bad.append("%s: %s" % [from, line])


func _result(line: String, from: String) -> void:
	var w := line.split(" ")
	if not w[0] in RESULTS: _bad.append("%s: %s" % [from, line])
	if w[0] == "cue" and not game.cues.CUES.has(w[1]): _bad.append("%s: there is no sound %s" % [from, w[1]])
	if w[0] == "do" and w.size() > 2 and w[1] == "drill": _made["move." + w[2]] = true
	match w[0]:
		"fact": _made[w[1]] = true
		"in", "once", "if": _result(" ".join(w.slice(2)), from)
		"begin": if game.missions.row(w[1]).is_empty(): _bad.append("%s: %s" % [from, line])
		"give", "take": if not game.story.goods.items.has(w[1]): _bad.append("%s: %s" % [from, line])
		"tell": if not game.story.tales.has(w[1]) and not game.cinema.has(w[1]) and not _scenes.has(w[1]) and not w[1].begins_with("end_"): _bad.append("%s: %s" % [from, line])
		"paper": if not game.story.papers.has(w[1]): _bad.append("%s: %s" % [from, line])
		"with", "lead", "home", "bond": if not _souls.has(w[1]): _bad.append("%s: %s" % [from, line])


# ------------------------------------------------------------------- playing

func step() -> String:
	var row: Dictionary = game.missions.followed()
	return "" if row.is_empty() else "%s/%s" % [row.id, game.missions.step_of(row.id).id]


## Turns every page of the story and puts every paper away.
func turn_pages() -> void:
	for i in 80:
		await seconds(0.05)
		if game.page == "tale": game.turn_tale()
		elif game.page == "scene": game.cinema.finish()
		elif game.page == "read": game.open("")
		elif game.page == "talk": return
		elif game.page == "" and game.tales.is_empty(): return


## Stands before somebody and speaks. `picks` are the beginnings of what is
## said; when they run out the first answer is taken that leads on.
func speak_to(id: String, picks: Array = []) -> bool:
	var f: Node3D = game.court.who(id)
	if f == null: f = game.scenes.actor(id)
	await turn_pages()
	await put(game.ways.nearest(f.global_position + Vector3(0, 0, 1.2)))
	if not f.visible or f.talk_id() == "": return false
	game.talk(f)
	if game.page in ["tale", "scene"]:
		await turn_pages()
		if game.page == "" and is_instance_valid(f) and f.visible and f.talk_id() != "": game.talk(f)
	var left := picks.duplicate()
	for i in 14:
		if game.page in ["tale", "scene"]: await turn_pages()
		if game.page != "talk": break
		var all: Array = game.choices()
		if all.is_empty(): break
		var pick: Dictionary = all[0]
		if not left.is_empty():
			for c: Dictionary in all:
				if c.say.begins_with(left[0]):
					pick = c
					left.pop_front()
					break
		game.choose(pick)
	if game.page == "talk": game.speak("")
	elif not game.page in ["tale", "scene"]: game.open("")
	await turn_pages()
	await seconds(0.4)
	return left.is_empty()


func do_errand() -> void:
	await turn_pages()
	var row: Dictionary = game.missions.followed()
	var u: Dictionary = game.missions.step_of(row.id).use[0]
	await put(game.spot(u.place, u.get("off", [0, 0, 0])))
	check(use_named(u.label), "\"%s\" is offered" % u.label, step())
	await seconds(float(u.get("seconds", 0.0)) + 0.6)
	await turn_pages()
	await seconds(0.3)


## Stands by while people talk, as near as an ear needs.
func overhear(id: String) -> void:
	var x: Dictionary = game.story.gossip.filter(func(y: Dictionary) -> bool: return y.id == id)[0]
	var at: Vector3 = game.spot(x.place, x.off)
	game.watch.forget_all()
	await put(game.ways.nearest(at + Vector3(0, 0, 22)))
	await seconds(4.0)
	await put(game.ways.nearest(at + Vector3(0, 0, 6)))
	# Nobody minds who stands there in this test.
	game.player.gone = false
	for i in 40:
		if id in game.state.heard: break
		game.watch.forget_all()
		game.state.health = game.State.FULL
		await seconds(1.0)
	check(id in game.state.heard, "overheard: " + id, [game.gossip._scenes.map(func(s: Dictionary) -> String: return s.x.id), game.player.global_position.distance_to(at)])


func go_to(mark: Dictionary) -> void:
	await turn_pages()
	await put(game.ways.nearest(game.find(mark)))
	await seconds(0.5)


## A campaign as a player gets it, but for the words at the beginning.
func campaign(hour := 6.4) -> void:
	game.new_campaign("marksman")
	game.player.puppet = true
	game.state.hour = hour
	game.missions.begin("warm_room")
	await seconds(0.4)


func _first_act() -> void:
	part("The first act")
	await campaign()
	check(not game.state.know("has.rifle") and game.state.worn == "townsman", "he wakes with nothing but a coat", step())
	await speak_to("zhou")
	check(step() == "warm_room/tian", "Auntie Zhou sends him out", step())
	await speak_to("tian")
	await do_errand()
	await do_errand()
	check(step() == "warm_room/eat", "water is drawn and carried", step())
	await speak_to("zhou")
	check(step() == "two_of_you/lan" and int(game.state.bonds.get("lan", 0)) == 1, "breakfast, and Lan is waiting", step())
	await speak_to("lan")
	var lan: Node3D = game.court.who("lan")
	var there: Vector3 = game.spot("graves", [0, 0, 0])
	var from: float = lan.global_position.distance_to(there)
	for i in 240:
		if step() != "two_of_you/walk": break
		await put(game.ways.nearest(lan.global_position + Vector3(1.4, 0, 0)))
		await seconds(0.5)
	check(step() == "two_of_you/tag", "she leads him to the graves", [step(), from, lan.global_position.distance_to(there)])
	await do_errand()
	check("owens_tag" in game.state.papers, "Owens's tag is read")
	await speak_to("lan")
	check(step() == "two_of_you/stone", "Lan stays while the name is put right")
	await do_errand()
	check(step() == "mountain_kept/climb" and not lan.with_me, "she tells where the box is, and goes home", step())
	await go_to({"place": "hermitage"})
	await do_errand()
	check(game.state.know("has.rifle") and "field" in game.state.clothes and step() == "mountain_kept/zero", "the case holds the rifle", step())
	check(game.scenes.stages.has("jars"), "three jars stand on the wall")
	for tag: String in ["one", "two", "three"]:
		var jar: Node3D = game.scenes.stages.jars.things[tag]
		game.scenes._struck({}, {"collider": jar, "position": jar.global_position, "normal": Vector3.UP, "direction": Vector3.FORWARD})
	await seconds(0.5)
	check(step() == "mountain_kept/radio" and int(game.state.bag.rounds) >= 9, "broken, and he has rounds again", [step(), game.state.bag.rounds])
	await do_errand()
	check(step() == "thunder/ledge", "a scream from the farm", step())
	check(game.missions.clock("thunder").any(func(c: Array) -> bool: return "grain in" in c[0]), "and how long they stay is on the screen", game.missions.clock("thunder"))
	var out: Array = game.scenes.stages.levy.who.keys()
	check(out == ["captain", "one", "two"], "levy men stand in the yard", out)
	game.save("2")
	for way: String in ["shot", "beside", "paid", "nothing"]:
		game.load_save("2")
		await turn_pages()
		game.player.puppet = true
		await go_to({"perch": "farm_ledge"})
		await seconds(0.4)
		check(step() == "thunder/scout", "%s: from there he looks for the captain" % way, step())
		game.scenes.looked_at(game.scenes.actor("levy.captain"))
		await seconds(0.4)
		check(step() == "thunder/stop" and game.missions.options("thunder").size() == 4, "%s: found, and there are four ways" % way, step())
		var captain: Node3D = game.scenes.actor("levy.captain")
		var runs: Node3D = game.scenes.actor("levy.one")
		match way:
			"shot": game.killed(captain, Vector3.FORWARD, "shot")
			"beside": game.scenes._struck({}, {"collider": null, "position": captain.eye() + Vector3(0.5, 0, 0), "normal": Vector3.UP, "direction": Vector3.FORWARD})
			"paid": game.story.apply(["fact levy.paid"])
			"nothing": game.scenes.stages.levy.time = 500.0
		await seconds(1.0)
		check(step() == "thunder/down", "%s: it is over" % way, [step(), game.legend.fear])
		if way in ["shot", "beside"]: check(is_instance_valid(runs) and runs.pace > 4.0 and not runs in game.watch.guards, "%s: the others run" % way)
		if way == "beside": check(captain.up() and game.state.tally.killed == 0, "and nobody has died")
		game.watch.forget_all()
		await seconds(0.3)
		await speak_to("tian")
		check(game.state.know("tian.after") and step() == "thunder/sleep", "%s: Old Tian has something to say" % way, step())
	await do_errand()
	check(step() == "barrow/road" and game.missions.act() == 2 and game.state.day == 2, "a night's sleep, and the second act", [step(), game.state.day, game.state.hour])


## Past what other tests play in full: every main step by its shortest way.
func _the_rest() -> void:
	part("Through to the storm")
	var before := ""
	var seen: Array = []
	for i in 240:
		var now := step()
		var id := now.get_slice("/", 0)
		if now == "" or id == "weather" and now.ends_with("choose"): break
		if now == before:
			check(false, "stuck at " + now, [game.page, game.state.missions, game.scenes.stages.keys(), game.player.global_position])
			return
		before = now
		if not game.missions.here(id):
			# The road leads there: from a stop, as the marker says.
			await put(game.ways.nearest(game.travel.nearest_stop()))
			var to: String = game.Places.of(game.missions.row(id))
			check(game.guide.goal().get("does", "") == "Travel", "%s: he is led to a stop" % id, game.guide.goal())
			if not await game.travel.go(to): check(false, "the road to " + to, game.travel.refuses(to))
			game.player.puppet = true
			await turn_pages()
			before = ""
			continue
		if not id in seen: seen.append(id)
		match now:
			"barrow/road", "barrow/gate", "barrow/crowd", "barrow/listen":
				game.story.apply(["fact tian.led", "fact did.blended", "fact did.listened"])
				await go_to({"spot": [150, 0, 0]} if now == "barrow/road" else {"spot": [122, 0, 0]})
			"barrow/ma":
				game.wait_until(10.0, false)
				await speak_to("ma")
			"old_master/meet":
				game.wait_until(10.0, false)
				await speak_to("hong")
			"old_master/learn": game.story.apply(["fact move.elbow"])
			"teahouse/su": await speak_to("su", ["Both", "I'm looking", "Someone who's tired"])
			"second_column/ledger": game.read_paper("second_ledger")
			"second_column/wheel": await speak_to("su")
			"magistrate/decide": game.story.apply(["fate shen exposed"])
			"first_horse/lan":
				game.wait_until(10.0, false)
				await speak_to("lan")
			"first_horse/mount": await _mount()
			"first_horse/ride", "first_horse/race": await _ride_to(game.missions.step_of(id).mark)
			"first_horse/call": game.story.apply(["fact did.called", "fact horse.came"])
			"first_horse/stable": game.story.apply(["fact did.stabled"])
			"measure/meet":
				game.wait_until(10.0, false)
				await speak_to("qing")
			"canal_walk/ask":
				game.wait_until(20.0, false)
				await speak_to("su")
			"canal_walk/walk": await _walk_with("su", game.missions.step_of(id).mark)
			"canal_walk/talk": await speak_to("su")
			"salt_ring/fight", "kill_box/spring", "palace_ring/fight": await _fell(id)
			"one_part/ear": await overhear("clerks_lime")
			"names/ear":
				game.wait_until(9.0, false)
				await overhear("bed_counters")
			"one_part/sample", "only_door/driver", "last_well/register", "empty_granary/witness", "weather/signal": await do_errand()
			"one_part/salt": game.read_paper("salt_sample")
			"only_door/decide": game.story.apply(["fate jin exposed"])
			"knot/porter": await speak_to("porter.porter")
			"knot/an": await speak_to("an")
			"knot/vega":
				# She is only there from the evening drum on.
				game.wait_until(19.5, false)
				await seconds(1.0)
				await speak_to("vega", ["Hey, Doc"])
			"names/list": game.read_paper("arrest_list")
			"names/qiao": await speak_to("qiao", ["Your name", "There is a boat"])
			"reader/lin":
				await seconds(0.5)
				check(game.missions.time_left("reader") > 80.0, "the censor's clock runs from the day he knows of it", game.state.later)
				game.wait_until(12.5, false)
				await seconds(0.5)
				await speak_to("lin", ["There is an order", "Yes. There is a ship"])
			"reader/hand": game.read_paper("steward_note")
			"border_road/ma":
				game.wait_until(10.0, false)
				await speak_to("ma")
			"border_road/stop": await go_to({"place": "south_road", "off": [1.2, 0, 3]})
			"last_well/inn":
				game.wait_until(10.0, false)
				await speak_to("bao")
			"last_well/ear": await overhear("march_talk")
			"last_well/poster", "the_cells/cell", "ning_chest/take", "teachers_box/take": await do_errand()
			"hu_lessons/palm", "hu_lessons/shoulder": game.story.apply(["fact move.palm", "fact move.shoulder"])
			"hu_lessons/straw": game.story.apply(["fact straw.clear"])
			"hu_lessons/back":
				game.wait_until(10.0, false)
				await speak_to("hu")
			"ning_chest/ask", "ning_chest/back":
				game.wait_until(10.0, false)
				await speak_to("ning")
			"stage_lessons/throw", "stage_lessons/spin", "stage_lessons/twin": game.story.apply(["fact move.throw", "fact move.spin", "fact move.twin"])
			"stage_lessons/back":
				game.wait_until(12.0, false)
				await speak_to("feng", ["Thank you"])
			"swallow_race/ask":
				game.wait_until(10.0, false)
				await speak_to("yan", ["Do you want", "I'll be on"])
			"swallow_race/deck": await put(Vector3(-184, 5.8, 137.1))
			"swallow_race/race": await put(Vector3(-39.45, 5.8, 210.5))
			"swallow_race/talk": game.story.apply(["fact yan.raced"])
			"teachers_box/ask":
				game.wait_until(19.0, false)
				await speak_to("wen", ["I'll bring it"])
			"teachers_box/back":
				game.wait_until(19.0, false)
				await speak_to("wen", ["She was proud", "As long as"])
			"pay_caravan/hu": await speak_to("hu")
			"pay_caravan/mount": await _mount()
			"pay_caravan/ride", "the_cells/ride": await _ride_to(game.missions.step_of(id).mark)
			"pay_caravan/raid", "held_letters/chase": await _fell(id)
			"pay_caravan/roshan": await speak_to("roshan")
			"held_letters/nara":
				game.wait_until(12.0, false)
				await speak_to("nara")
			"held_letters/ear": await overhear("pei_talk")
			"held_letters/letters": game.read_paper("held_letters")
			"the_cells/out": await _walk_with("meng", {"place": "barbican_gate", "off": [0, 0, 9]})
			"the_cells/told": await speak_to("meng")
			"nine_letters/look":
				game.wait_until(9.0, false)
				await go_to({"perch": "red_bluff"})
				game.scenes.looked_at(game.court.who("wu"))
			"nine_letters/wu":
				game.wait_until(17.0, false)
				await speak_to("wu", ["Your nine letters", "Read his orders", "Your captains", "Take the army home"])
			"river_road/su": await speak_to("su", ["The orders", "How do I get"])
			"river_road/yun": await speak_to("yun", ["Would he", "Thank you"])
			"green_flag/inn": await speak_to("bai", ["Then I was never", "Thank you"])
			"green_flag/lu": await speak_to("ferryman", ["That's it", "Thank you"])
			"green_flag/store": await go_to({"place": "hideout", "off": [0, 0, 1.6]})
			"roof_runner/deck": await put(Vector3(-184, 5.8, 137.1))
			"roof_runner/chase":
				var yan: Node3D = game.scenes.actor("runner.yan")
				await put(yan.global_position + Vector3(0.6, 0.2, 0))
				await until(func() -> bool: return game.state.know("runner.yan.caught"), 6.0)
			"roof_runner/talk":
				await speak_to("runner.yan", ["Whose", "I'm here", "It isn't", "Read the"])
			"ears/qi":
				game.wait_until(10.0, false)
				await speak_to("qi", ["I want to know", "I'll talk"])
			"ears/men": await _fell(id)
			"ears/qi_back": await speak_to("qi", ["Thank you"])
			"ears/ping": await speak_to("ping", ["I'll read", "\"", "Thank you"])
			"ears/wen":
				game.wait_until(19.0, false)
				await speak_to("wen", ["Who is", "Where is", "I'll get"])
			"ears/order": game.read_paper("arrest_order")
			"ears/wen_back":
				if game.missions.opens_in(id) > 0.0: game.wait_until(19.0, false)
				await speak_to("wen", ["Thank you"])
			"thunder_master/where": await speak_to("ferryman", ["That's Pike", "Thank you"])
			"thunder_master/in", "thunder_master/settle": await speak_to("pike", ["Owens is dead", "Give him Owens", "Yes. Go"])
			"thunder_master/wet":
				await put(game.guide.goal().at + Vector3(0.3, 0.1, 0.6))
				await do_errand()
			"curtain/feng":
				game.wait_until(17.0, false)
				await speak_to("feng", ["I want", "They pay", "Thank you"])
				check("silk" in game.state.clothes, "Sai Feng gives him the robe of a rich man", game.state.clothes)
			"curtain/seat":
				game.wait_until(19.5, false)
				game.story.apply(["wear silk"])
				await go_to({"place": "opera_east", "off": [0, 3, 0]})
			"curtain/ear": await overhear("guild_talk")
			"curtain/book": game.read_paper("guild_book")
			"curtain/feng_back": await speak_to("feng", ["What happened", "I'll remember"])
			"steward/look":
				game.wait_until(9.0, false)
				await go_to({"perch": "steward_view"})
				game.scenes.looked_at(game.court.who("cao"))
			"steward/cao":
				game.missions.choose("steward", "guards")
				game.wait_until(20.0, false)
				await speak_to("rong", ["How much", "Here are", "Go and"])
				game.wait_until(23.5, false)
				await speak_to("cao", ["8 coins", "What the guild", "Now you'll", "Then your", "Take him"])
			"empty_granary/count": game.read_paper("granary_count")
			"empty_granary/clans": game.read_paper("clan_letters")
			"chair/zhao": await speak_to("zhao", ["Your granary", "All of them"])
			"weather/wait": game.wait_until(fposmod(game.state.hour + 11.0, 24.0), true)
			_:
				if now.ends_with("/clear") or now.ends_with("/away"): await go_to({"spot": [38, 0, 0]} if game.state.place == game.Places.first() else {"place": {"border": "inn_yard", "capital": "reeds_square"}[game.state.place]})
		game.watch.forget_all()
		await seconds(0.6)
		await turn_pages()
		await seconds(0.3)
	check(step() == "weather/choose", "the campaign reaches the storm", step())
	check(seen.find("knot") >= 0 and seen.find("knot") < seen.find("only_door") and seen.find("names") < seen.find("only_door") and seen.find("only_door") < seen.find("border_road"), "Vega and the abbess come before the boss of the second Act", seen)
	var main: Array = game.missions.rows.filter(func(r: Dictionary) -> bool: return not r.get("side", false) and int(r.act) >= 2).map(func(r: Dictionary) -> String: return r.id)
	check(main.size() >= 25 and main.all(func(id: String) -> bool: return id in seen), "by all %d main missions after the first act" % main.size(), main.filter(func(id: String) -> bool: return not id in seen))
	check(game.state.fates.size() == 7 and not game.state.fates.values().has("dead"), "and it can be done without killing one of the great", game.state.fates)
	check(game.legend.stage() >= 2, "they have a name for him", game.legend.title())
	game.save("3")
	for way: Array in [["went.home", 0], ["stayed", 1]]:
		game.load_save("3")
		await turn_pages()
		var u: Dictionary = game.missions.step_of("weather").use[way[1]]
		await put(game.spot(u.place, [0, 0, 0]))
		check(use_named(u.label), "\"%s\" is offered" % u.label)
		await turn_pages()
		await seconds(0.6)
		check(game.missions.done("weather") and game.state.know(way[0]), "and ends it: " + way[0])
		var told: Array[String] = game.finish()
		check(told.size() >= 10, "with an ending of %d pages" % told.size(), told[0].left(60))


## The horse that the step has brought, and up on it.
func _mount() -> void:
	await turn_pages()
	game._second()
	await seconds(0.4)
	await put(game.ways.nearest(game.riding.mark() + Vector3(1.4, 0, 0)))
	check(use_named("Get on"), "%s: his horse stands there" % step(), game.reach._offers().map(func(o: Dictionary) -> String: return o.label))
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	await seconds(0.4)


## Where he is to ride, he comes on the horse. The road itself is ridden in game_act3.gd.
func _ride_to(mark: Dictionary) -> void:
	if not game.riding.mounted(): await _mount()
	var to: Vector3 = game.ways.nearest(game.find(mark))
	for s: Node3D in [game.riding.on]: s.put(to, s.yaw)
	await seconds(1.0)
	game.story.apply(["do horse off"])
	await seconds(0.4)


## All who stand against him on the stage of this step.
func _fell(id: String) -> void:
	await turn_pages()
	game._second()
	await seconds(0.4)
	var stage: String = game.missions.step_of(id).mark.stage
	var mid: Variant = game.scenes.middle(stage)
	if mid != null: await put(game.ways.nearest(mid + Vector3(9, 0, 0)))
	await seconds(0.6)
	await turn_pages()
	for who: Variant in game.scenes._meant(stage): if is_instance_valid(who) and who.up(): game.knocked(who, Vector3.FORWARD)
	await seconds(0.6)
	await turn_pages()


func _walk_with(id: String, mark: Dictionary) -> void:
	await turn_pages()
	await seconds(0.4)
	check(game.scenes.along.has(id), "%s comes along" % id)
	await go_to(mark)
	game.court.who(id).jump_to(game.ways.nearest(game.player.global_position + Vector3(2, 0, 0)))
	await seconds(0.6)


func _friends() -> void:
	part("Friends, and more than that")
	await campaign()
	game.state.missions = {"at": {}, "done": ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow", "short_iron", "first_horse"], "act": 3, "told": 5, "followed": ""}
	game.story.apply(["fact has.rifle", "fact zhou.met", "fact tian.met", "fact lan.met", "fact lan.shrine", "fact levy.over", "fact tian.after", "bond lan 3", "fear 40"])
	game.state.papers.append("owens_tag")
	await seconds(0.5)
	check(game.missions.doing("haws"), "Lan remembers something red")
	game.state.give("haws", 1)
	await seconds(0.5)
	await speak_to("lan", ["There's sugar"])
	await seconds(0.5)
	check(game.missions.done("haws") and game.missions.doing("ledge") and not game.state.has("haws"), "haws are given, and she has worked something out", game.state.missions.at)
	await speak_to("lan")
	var lan: Node3D = game.court.who("lan")
	check(lan.with_me, "she comes along")
	await go_to({"perch": "farm_ledge"})
	lan.jump_to(game.ways.nearest(game.player.global_position + Vector3(2, 0, 0)))
	await seconds(0.5)
	check(game.missions.step_of("ledge").get("id") == "walk", "arriving before seven waits for daylight")
	game.state.hour = 7.0
	game._set_clock()
	await seconds(1.0)
	await speak_to("lan", ["Your father's arm", "Sit closer"])
	check(game.missions.done("ledge") and int(game.state.bonds.lan) >= 6 and not lan.with_me, "they sit on the ledge", game.state.bonds)
	await seconds(0.5)
	check(game.missions.doing("new_year"), "and Auntie Zhou counts bowls")
	await speak_to("lan", ["Kiss her"])
	check(game.state.know("love.lan") and game.missions.done("new_year"), "it is said")
	game.story.apply(["bond su 9"])
	game.state.missions.done.append_array(["second_column", "magistrate", "strings", "canal_walk"])
	await seconds(0.6)
	check(game.missions.doing("last_table"), "and Su Yin asks him all the same")
	game.killed(lan, Vector3.FORWARD, "shot")
	check(not game.state.know("love.lan") and int(game.state.trust["Stone Ford"]) < 0, "the dead are not loved lightly")
	part("Papers under a stone")
	await fresh(21.0)
	game.state.missions.act = 2
	game.story.apply(["fact shrine.found"])
	await seconds(0.6)
	check(game.missions.doing("pass_seller"), "somebody has written to the Ghost", game.state.missions.at)
	var ku: Node3D = game.scenes.actor("ku.ku")
	check(ku != null and ku.title.begins_with("Sergeant Ku"), "Sergeant Ku is on the bridge")
	game.scenes._struck({}, {"collider": null, "position": ku.eye() + Vector3(0.4, 0, 0), "normal": Vector3.UP, "direction": Vector3.FORWARD})
	await seconds(0.6)
	check(game.missions.done("pass_seller") and not game.state.know("ku.ku.down") and int(game.state.trust["Grand Canal"]) == 2, "a hole beside his head will do")


func _in_the_street() -> void:
	part("Things that happen in the street")
	for row: Dictionary in game.story.read("encounters"):
		for good: bool in [true, false]:
			await fresh(15.0)
			game.state.missions.act = 3
			await put(game.ways.nearest(Vector3(30, 0, 0)))
			game.encounters.begin(row, game.ways.nearest(Vector3(20, 0, 2)))
			await seconds(1.0)
			var helped: int = game.state.tally.helped
			var there: bool = row.actors.all(func(a: Dictionary) -> bool: return game.scenes.actor("%s.%s" % [row.id, a.tag]) != null)
			if good:
				for f: String in row.good[0]: game.state.facts[f if f.contains(row.id) or f.begins_with("poet") else "%s.%s" % [row.id, f]] = true
			else: game.encounters._after = 999.0
			await seconds(0.5)
			check(there and game.encounters.now.is_empty() and (game.state.tally.helped > helped) == good and not game.scenes.stages.has(row.id), "%s, %s" % [row.id, "dealt with" if good else "walked past"])
	var thief: Dictionary = game.story.read("encounters")[0]
	await fresh(10.0)
	await put(game.ways.nearest(Vector3(20, 0, 0)))
	game.encounters.begin(thief, game.ways.nearest(Vector3(12, 0, 1)))
	await seconds(2.0)
	var who: Node3D = game.scenes.actor("thief.thief")
	check(who != null and who.speed_now() > 2.0, "the thief runs")
	if who:
		game.player.global_position = who.global_position + Vector3(0.6, 0.05, 0)
		await seconds(0.4)
		check(game.state.know("thief.thief.caught"), "and can be run down")


func _legend_grows() -> void:
	part("What the city believes")
	await fresh(10.0)
	check(game.legend.title() == "Nobody" and game.legend.fear == 0.0, "nobody knows of him")
	var far: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.up() and g.visible)
	game.killed(far[0], Vector3.FORWARD, "shot")
	var unseen: float = game.legend.fear
	check(unseen > 0.0 and game.legend.known == 0.0, "a shot nobody could place is feared", unseen)
	far[1].jump_to(game.ways.nearest(game.player.global_position + Vector3(6, 0, 0)))
	game.draw_rifle(true)
	far[1].spot()
	await seconds(0.3)
	game.killed(far[2], Vector3.FORWARD, "shot")
	check(game.legend.known > 0.0 and absf(game.legend.fear - unseen) < 0.002, "one that was seen makes him known", game.legend.known)
	game.story.apply(["fear 40"])
	check(game.legend.stage() == 2, "and then there is a name", game.legend.title())
	var was: float = game.legend.known
	game.wait_until(9.0, false)
	check(game.legend.known < was and game.legend.stage() == 2, "faces fade in a day. The name does not")
	part("Things that happen by themselves")
	game.story.apply(["in 5 fact later.one", "in 30 fate qiao taken"])
	game.wait_until(12.0, false)
	check(not game.state.know("later.one"), "not before their hour")
	game.wait_until(15.0, false)
	check(game.state.know("later.one") and not game.state.fates.has("qiao"), "at it")
	game.wait_until(14.0, false)
	game.wait_until(16.0, false)
	check(game.state.fates.get("qiao") == "taken" and game.court.who("qiao").gone_away, "nobody waits for the player for ever", game.state.fates)
	await turn_pages()


func _back_to_a_scene() -> void:
	part("Saving in the middle")
	await campaign()
	game.story.apply(["fact has.rifle"])
	game.state.missions = {"at": {"thunder": 2}, "done": ["warm_room", "two_of_you", "mountain_kept"], "act": 1, "followed": "thunder"}
	game.scenes.set_up("levy")
	await seconds(0.3)
	game.knocked(game.scenes.actor("levy.one"), Vector3.FORWARD)
	var men: int = game.watch.guards.size()
	check(game.save("1") and game.load_save("1"), "saved and loaded")
	check(game.scenes.actor("levy.captain") != null and game.scenes.actor("levy.one") == null, "the stage stands again, without the one who was down")
	check(game.watch.guards.size() <= men, "and nobody stands there twice", [men, game.watch.guards.size()])
	check(step() == "thunder/stop", "at the same step", step())
