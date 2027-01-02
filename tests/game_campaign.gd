extends "res://tests/game_lab.gd"
## The campaign: that its data hangs together, that it can be played from the
## warm room to the storm, that its people can be befriended and lost, and that
## a save in the middle of a scene comes back to it.

## Facts that code writes. The rest must be written by some line of the data.
const BY_CODE := ["storm.back","went.home","stayed","pot.inside","copies.dry", "school.hip", "school.spin", "school.twin", "move.throw", "move.spin", "move.twin", "move.sweep", "luo.bound","cloth.sheltered","cloth.dressed","cloth.out","cloth.through","cloth.back","cloth.home","cloth.left","line.under","line.above","line.below","ford.off","levy.jar.down","ford.break","ford.balance","ford.finish","ford.watch","ford.spark","ford.made","ford.dark","bread.alert","bread.lured","bread.clear","bread.cover","qing.line","qing.precise","qing.wide","range.first","move.reed","school.counter", "school.sweep", "school.palm", "school.caught", "school.point", "school.flight", "school.finish", "school.breath", "move.counter", "move.flight",
	"ford.map", "ford.combo", "ford.cover", "ford.dodge", "ford.throw", "did.blended", "did.listened", "did.passed", "did.scoped", "did.named", "did.map", "shrine.found", "camp.1", "camp.counted", "market.hidden", "boat.leaving", "evidence.held", "tally.clean", "tally.many", "cracked", "captive.jin", "lantern_pass",
	# riding.gd says these.
	"did.mounted", "did.called", "did.stabled", "horse.came", "horse.dead"]
const WORDS := ["invite", "astride", "in_saddle", "hour", "day", "fate", "wears", "has", "trust", "paper", "heard", "calm", "mission", "doing", "act", "bond", "legend", "near", "above", "aboard", "armed", "scoped", "alone", "home", "indoors", "low", "dark", "blackout", "down", "vantage", "out", "carrying", "built"]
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
	# A dialogue ID reused in another region silently shadows the
	# second speaker when Story merges the dictionaries.
	var keys := {}
	for land_id: String in game.Places.all():
		var path: String = "res://places/" + land_id + "/story/talks.json"
		if not FileAccess.file_exists(path): continue
		for key: String in JSON.parse_string(FileAccess.get_file_as_string(path)):
			if keys.has(key): _bad.append("duplicate dialogue " + key)
			keys[key] = true
	var common: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/story/talks.json"))
	for key: String in keys:
		if common.has(key): _bad.append("shadowed dialogue " + key)
	_spots = places_everywhere()
	_souls = people_everywhere()
	for fact: String in BY_CODE: _made[fact] = true
	# So Cao ended in campaigns from before the capital was built.
	for fact: String in ["cao.dead", "cao.taken", "cao.gone"]: _made[fact] = true
	for id: String in game.regard.book: if game.regard.book[id].get("court", false): _made["love." + id] = true
	for id: String in game.Places.all():
		var more: Variant = game.Places.brings(id, "cutscenes")
		if more: _scenes.merge(more)
	for n: Dictionary in story.court: _made["seen." + n.id] = true
	for p: String in _souls: _made[p + ".rode"] = true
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
	_walk_data(story.read("ford_legacy").options, "pre-expansion choices")
	var books: Dictionary = game.cinema.book.duplicate()
	for id: String in game.Places.all():
		for file: String in ["talks", "gossip", "folk", "cutscenes"]:
			var more: Variant = game.Places.brings(id, file)
			if more == null: continue
			_walk_data(more, id + " " + file)
			if file == "cutscenes": books.merge(more)
	var lost: Array = _asked.keys().filter(func(f: String) -> bool: return not _made.has(f) and not f.begins_with("once."))
	var told := {"storm": true, "found": true, "wake": true}
	for file: String in ["missions", "talks", "court", "ford_legacy", "palace_legacy"]: for m: RegExMatch in RegEx.create_from_string("tell (\\w+)").search_all(FileAccess.get_file_as_string("res://game/story/%s.json" % file)): told[m.get_string(1)] = true
	# The pages of an Act are told by acts.gd, and what follows an ending by `next`.
	for a: Dictionary in game.acts.rows: for id: String in ["act_%d" % a.id, "act_%d_closed" % a.id]: told[id] = true
	for id: String in story.read("scenes"): told[story.read("scenes")[id].get("meets", "")] = true
	# Some scenes close a single step. Look up their "ends" keys exactly as main.gd does.
	var milestones: Dictionary = {}
	for m: Dictionary in game.missions.rows:
		for s: Dictionary in m.steps:
			if s.has("milestone"): milestones[s.milestone] = true
	for key:String in books:
		var row: Dictionary = books[key]
		if milestones.has(row.get("ends", "")): told[key] = true
		var after: Variant = row.get("next", [])
		for id: String in (after if after is Array else [after]):
			told[id] = true
			if not story.tales.has(id) and not books.has(id): _bad.append("nothing called %s follows" % id)
	for source in ["res://game/main.gd","res://game/people/regard.gd"]:
		for m: RegExMatch in RegEx.create_from_string("\"([a-z_]+)\"").search_all(FileAccess.get_file_as_string(source)): told[m.get_string(1)] = true
	for legacy: Dictionary in story.read("ford_legacy").first:
		for a: Dictionary in legacy.steps:
			for action: String in a.get("on", []):
				if action.begins_with("tell "): told[action.substr(5)] = true
	for id: String in story.tales.keys() + books.keys():
		# The ends of missions, kisses and weddings are found by their names: game_endings.gd, game_regard.gd.
		if not told.has(id) and not id.begins_with("end_") and not id.begins_with("old_end_") and not id.get_slice("_", 0) in ["kiss", "wed", "night", "morning", "arrive", "confidence"]: _bad.append("nobody tells " + id)
	check(_bad.is_empty(), "every word, place, person, paper and stage in the data exists", _bad)
	check(lost.is_empty(), "every fact that is asked for can come true", lost.map(func(f: String) -> String: return "%s (%s)" % [f, _asked[f]]))
	var mute: Array = []
	var talk_bad: Array = []
	for t: String in story.talks:
		var talk: Dictionary = story.talks[t]
		var to := {}
		for n: String in talk.nodes:
			for c: Dictionary in talk.nodes[n].get("choices", []): to[c.get("to", "")] = true
		for n: String in talk.nodes:
			if not n in talk.open and not to.has(n): mute.append(t + " " + n)
		for n: String in talk.open + to.keys():
			if n != "" and not talk.nodes.has(n): talk_bad.append(t + " " + n)
		if not talk.get("any", false):
			for n: String in talk.open.slice(0, -1):
				if talk.nodes[n].get("when", []).is_empty(): talk_bad.append("%s %s hides what comes after" % [t, n])
	check(mute.is_empty() and talk_bad.is_empty(), "every line of every talk can be reached", mute + talk_bad)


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
				# A camera has a "when" too: the words at which it moves.
				for line: Variant in v: if line is String and not line.begins_with("="): _condition(line, from)
			elif key == "or" and v is Array:
				for line: String in v[0]: _condition(line, from)
				_walk_data(v[1], from)
			elif key == "any" and v is Array:
				for way: Variant in v: for line: String in way: _condition(line, from)
			elif key in ["do", "then", "on", "else", "gives", "death", "knockout"] and v is Array:
				for line: Variant in v: if line is String: _result(line, from)
			elif key == "mark" and v is Dictionary:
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
	elif w[0] == "blackout" and (w.size() < 2 or not _spots.has(w[1])): _bad.append("%s: %s" % [from, line])
	elif w[0] in ["near", "above", "aboard"] and w.size() == 3 and w[1] != "evidence" and not _souls.has(w[1]) and not _spots.has(w[1]): _bad.append("%s: %s" % [from, line])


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
	var offset:=Vector3(0,0,-1.4) if id=="guild_talk" else Vector3(0,0,6)
	await put(game.ways.nearest(at + offset))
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


func _beat(action:String) -> void:
	press(action)
	press(action,false)


func _yard_lesson() -> void:
	var f:Node=game.fight
	var y:RefCounted=game.yard
	var hp:float=game.state.health
	var coins:int=game.state.bag.get("coin",0)
	check(await until(func()->bool:return y.live(),3.), "Wei comes out to spar", [step(),game.page])
	if not y.live():return
	_beat("reload")
	await seconds(1.2)
	check(step()=="open_hand/one","swinging alone is no combination")
	_beat("fire")
	await seconds(.21)
	_beat("reload")
	check(await until(func()->bool:return y.topic=="guard",2.),"punch to elbow must connect",[step(), f.landed_form, f.form, y._first,game.state.elapsed, y.partner.global_position])
	if y.topic!="guard":return
	check(not f.can_counter() and f.open()==null,"no finish or parry on Wei")
	check(await until(func()->bool:return is_instance_valid(f.cue),6.),"Wei throws a punch")
	await seconds(.95)
	check(y.topic=="guard" and game.state.health==hp,"a missed guard costs nothing")
	press("counter")
	check(await until(func()->bool:return y.topic=="balance",6.), "hold through the punch", [step(),f.absorbed, f.locked, game.page])
	await seconds(.75)
	check(y.topic=="balance" and f.strain>.2,"holding guard builds strain")
	press("counter",false)
	check(await until(func()->bool:return y.topic=="dodge",5.),"lower guard to recover balance", [y.topic, f.strain])
	if y.topic!="dodge": return
	check(await until(func()->bool:return is_instance_valid(f.cue) and f.cue.red,5.),"heavy is marked red")
	_beat("jump")
	check(await until(func()->bool:return y.topic=="throw",2.),"dodge the real swing", [step(),f.slips])
	await seconds(.66)
	_beat("takedown")
	check(await until(func()->bool:return f.clinched(),3.),"take the wrist",[f.form, y.topic,game.player.global_position, y.partner.global_position])
	_beat("takedown")
	check(await until(func()->bool:return step()=="open_hand/break",3.),"finish the throw",[step(),f.landed_form])
	await seconds(1.5)
	for i in 8:
		if y.topic!="break":break
		_beat("reload")
		await seconds(.94)
	check(y.topic=="close","kicks broke his guard", [y.topic, f.form, y.partner.sway if y.live() else null])
	check(await until(func()->bool:return y.finisher()!=null,5.), "spinning elbow opportunity", [y.topic, game.in_hand()])
	_beat("use")
	check(await until(func()->bool:return game.state.know("ford.finish"),3.), "finish by striking, not by opening a book", [f.form,f.landed_form,game.page])
	await seconds(2.5)
	check(not y.live() and game.brawls.fighters.is_empty() and not f.hot(),"the spar ends cleanly")
	check(game.state.health==hp and coins==game.state.bag.get("coin",0) and game.watch.calm(),"no wounds or fines")


## The steering itself is exercised in game_riding.gd. Here we test that
## the ride fits the sequence and can't be completed on foot.
func _ford_ride() -> void:
	var lan: Node3D=game.court.who("lan")
	await speak_to("lan")
	check(not game.state.know("lan.horse") and game.riding.by_name("Cloud")==null,"no riding talk or horse at the grave")
	var rail:Vector3=game.riding.front("stable_ford")
	await put(game.ways.nearest(rail))
	lan.jump_to(game.ways.nearest(rail+Vector3(1.,0,1.)))
	await seconds(.47)
	await speak_to("lan")
	await until(func() -> bool:return game.riding.by_name("Cloud") != null, 4.)
	var s: Node3D = game.riding.by_name("Cloud")
	check(step()=="first_horse/mount" and s != null,"Lan lends Cloud", step())
	if s == null: return
	await _mount()
	await until(func() -> bool:return game.court.who("lan").steed != null, 12.)
	if not game.riding.mounted():return
	check(game.lessons.knows("mount"),"the completed mount closes the lesson even after a quick press")
	var start:Vector3=s.global_position
	var facing:Vector3=s.forward()
	game.player.wish=Vector2(0,-1)
	await seconds(1.6)
	game.player.wish=Vector2.ZERO
	var moved:float=(s.global_position-start).dot(facing)
	check(moved>1.2,"riding straight off the rail",[start,s.global_position,moved])
	s.put(game.ways.nearest(game.spot("storm_field",[0,0,0])),s.yaw)
	await seconds(1.7)
	await turn_pages()
	check(step()=="first_horse/search" and not game.riding.mounted(),"dismount in the field",step())
	if step()!="first_horse/search":return
	await do_errand()
	await do_errand()
	check(step()=="first_horse/call" and "torn_webbing" in game.state.papers,"carabiner and furrows before remount",step())
	await put(game.ways.nearest(s.global_position+Vector3(0,0,11)))
	_beat("horse")
	check(await until(func()->bool:return step()=="first_horse/race",25.),"Cloud answers the whistle",step())
	await put(s.beside(1.,1.))
	check(use_named("Get on"), "mount for the race")
	if not await until(func()->bool:return game.riding.mounted(),6.):return
	s.put(game.ways.nearest(game.spot("stable_ford",[0,0,4.5])),s.yaw)
	await seconds(1.)
	game.riding.get_off()
	await until(func()->bool:return game.player.doing=="",6.)
	await put(game.ways.nearest(game.guide.goal().at))
	await seconds(.5)
	check(use_named("Stable Cloud"),"put her up before riding alone",step())
	await seconds(.8)
	await turn_pages()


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
	check(step() == "roll_call/pocket", "breakfast, and time to take stock", step())
	if step() != "roll_call/pocket": return
	await do_errand()
	check("team_list" in game.state.papers and step() == "roll_call/map", "the convoy card comes before the map", step())
	_beat("map")
	check(game.page == "map" and game.ui.book.leaf == 0 and not game.state.know("ford.map"), "use the map key")
	var b: Control = game.ui.book
	b.turn_leaf(1)
	b.turn_leaf(3)
	check(game.state.know("ford.paper") and not game.state.know("ford.map"),"read the convoy card under Papers")
	b.turn_leaf(1)
	check(game.state.know("ford.map") and b.field.rows[b.at].id=="notes","find the lesson before leaving")
	game.open("")
	await seconds(.55)
	if step() != "roll_call/date":
		check(false, "the tax receipt follows the map", step())
		return
	await do_errand()
	check("ford_date" in game.state.papers, "read the date")
	check(await speak_to("tian", ["In my country"]), "date question has a discreet route")
	check(game.state.know("ford.discreet") and not game.state.know("ford.cover") and "crossing_one" in game.state.papers, "a cover story never passes the guard lesson")
	check(step() == "two_of_you/lan" and int(game.state.bonds.get("lan", 0)) == 1, "Lan is waiting after the questions", step())
	if step() != "two_of_you/lan": return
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
	check(step() == "first_horse/lan" and lan.with_me, "first the graves, then the ride", step())
	if step() != "first_horse/lan": return
	await _ford_ride()
	await _the_receipt()
	check(step() == "red_thread/meet" and game.riding.independent(), "independent riding follows Lan's lesson", step())
	if step() != "red_thread/meet": return
	await go_to({"place":"farm_field"})
	await turn_pages()
	await go_to({"place":"farm_well","off":[0,0,3.6]})
	check(step() == "red_thread/down", "walking upright is not sneaking", step())
	_beat("crouch")
	await seconds(.55)
	await turn_pages()
	check(step() == "red_thread/knot", "crouching reveals a clue", step())
	if step() != "red_thread/knot": return
	await do_errand()
	_beat("whistle")
	await seconds(.5)
	check("seed_count" in game.state.papers and step()=="red_thread/account", "the real whistle signals Lan", step())
	if game.player.crouched: _beat("crouch")
	await speak_to("zhou")
	check(step()=="open_hand/meet","Zhou sends us to Wei",step())
	if step()!="open_hand/meet":return
	await do_errand()
	await _yard_lesson()
	await _at_the_gate()
	await _the_watch()
	check(step() in ["mountain_kept/climb", "mountain_kept/case"] and not lan.with_me and game.state.day >= 3, "next morning, the case at the shrine", [step(),game.state.day])
	if step() not in ["mountain_kept/climb", "mountain_kept/case"]:return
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
	check(game.ford.clock() < 0.0, "the countdown waits for a clear view and the end of the film")
	await go_to({"perch":"farm_ledge"})
	await turn_pages()
	await seconds(.6)
	check(step()=="thunder/scout","above the yard",step())
	if step()!="thunder/scout":return
	var out: Array = game.scenes.stages.levy.who.keys()
	check(out == ["captain", "one", "two"], "Kou returns with both men", out)
	check(game.ford.clock()>0. and game.ford.clock()<20.1,"rescue clock",game.ford.clock())
	game.save("2")
	for way: String in ["shot","jar","beside"]:
		game.load_save("2")
		game.player.puppet = true
		await turn_pages()
		await seconds(.35)
		var captain: Node3D = game.scenes.actor("levy.captain")
		game.scenes.looked_at(captain)
		await seconds(.46)
		check(step()=="thunder/stop" and game.missions.options("thunder").size()==2, "%s: two choices from the ridge" % way, step())
		var runs: Node3D = game.scenes.actor("levy.one")
		match way:
			"shot":game.killed(captain,Vector3.FORWARD,"shot")
			"jar":
				var jar:Node3D=game.scenes.stages.levy.things.jar
				game.scenes._struck({},{"collider":jar,"position":jar.global_position,"normal":Vector3.UP})
			"beside":game.scenes._struck({},{"collider":null,"position":captain.eye()+Vector3(.5,0,0),"normal":Vector3.UP})
		await seconds(.8)
		check(step()=="thunder/down" and game.ford.clock()<0., "%s: deadline cleared" % way, step())
		check(is_instance_valid(runs) and runs.pace>4.0 and not runs in game.watch.guards, "%s: both soldiers run" % way)
		if way!="shot":check(captain.up() and game.state.tally.killed==0 and game.state.know("levy.spared"),"only a warning")
		game.watch.forget_all()
		await turn_pages()
		await speak_to("tian")
		check(step()=="thunder/orders" and game.state.know("tian.after"),"check his hand",step())
		if step()!="thunder/orders":return
		await do_errand()
		check("levy_order" in game.state.papers and step()=="thunder/sleep","compare the seals",step())
	await do_errand()
	check(step()=="barrow/road" and game.missions.act()==2 and game.state.day>=4, "a night's sleep, and the second act", [step(), game.state.day, game.state.hour])


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = k
	e.physical_keycode = k
	game._unhandled_input(e)
	e.pressed = false
	game._unhandled_input(e)


func _toss(at: Vector3, item: String) -> void:
	var p: Node3D = game.player
	for i in 5:
		_beat("slot8")
		if game.throwing.held and game.throwing.kind == item: break
	check(game.throwing.held and game.throwing.kind == item, "selected " + item, game.in_hand())
	aim_at(at)
	var speed: float = game.throwing.SPEED[item]
	var y: float = at.y - p.eye().y
	var d: float = (at - p.eye()).length() - .35
	var b: float = game.throwing.DOWN * d * d / (2 * speed * speed)
	p.pitch = atan((d - sqrt(d*d - 4*b*(b+y))) / (2*b)) - .22
	press("throw")
	await seconds(.15)
	press("throw", false)
	await seconds(1.6)


func _the_receipt()->void:
	check(step()=="bread_money/sack","first the family loses a week of food",step())
	if step()!="bread_money/sack":return
	await speak_to("tian")
	check(step()=="bread_money/willow","purse in the toll box",step())
	if step()!="bread_money/willow":return
	check(not game.scenes.stages.has("toll"),"no sentry to pick a fight with before watching with Lan")
	await do_errand()
	await put(game.spot("levy_post",[12,0,6]))
	if not game.player.low():_beat("crouch")
	await seconds(.6)
	check(step()=="bread_money/stone","crouch behind cart",step())
	await _toss(game.spot("levy_post",[8,0,-3]),"stone")
	check(step()=="bread_money/purse","sentry follows the sound",step())
	if step()!="bread_money/purse":return
	await seconds(2.)
	var g:Node3D=game.scenes.actor("toll.sentry")
	check(g!=null and g.global_position.distance_to(game.spot("levy_post",[4,0,1]))>2.0, "guard moved", g.global_position if g else null)
	await do_errand()
	check(step()=="bread_money/clear","purse",step())
	await put(game.spot("levy_post",[19,0,10]))
	await seconds(.6)
	check(step()=="bread_money/return" and not game.scenes.stages.has("toll"),"clear of the post",step())
	if game.player.low():_beat("crouch")
	await speak_to("tian")
	check(step()=="fen_tools/ask" and not game.state.tally.killed,"Tian sends you to the potter",step())
	await speak_to("fen")
	if step()!="fen_tools/take":
		check(false,"Fen's axle pin",step())
		return
	await do_errand()
	await speak_to("fen")
	check(step()=="four_bowls/door","flour and a latch",step())
	if step()!="four_bowls/door":return
	await do_errand()
	await do_errand()
	check(game.state.hour>=18. and step()=="four_bowls/ask","supper at dusk",[step(),game.state.hour])
	await speak_to("lan")
	check(game.state.know("lan.grace") and step()=="four_bowls/rest","Grace at the door",step())
	if step()=="four_bowls/rest":await do_errand()


func _at_the_gate()->void:
	check(step()=="the_threshold/door","the captain comes to the house",step())
	if step()!="the_threshold/door":return
	await do_errand()
	for phase in ["doormen","collector"]:
		await until(func()->bool:return game.scenes.stages.has(phase),3.)
		if not game.scenes.stages.has(phase):
			check(false,"guard stage "+phase,step())
			return
		var fighters:Array=game.scenes.stages[phase].who.values()
		check(fighters.size()==(2 if phase=="doormen" else 1) and game.in_hand()=="","fight without weapons", fighters.size())
		for g:Node3D in fighters: game.knocked(g,Vector3.FORWARD)
		await seconds(.75)
	check(step()=="the_threshold/check" and not game.state.tally.killed and not game.state.know("levy.over"),"Kou lives to return",step())
	await speak_to("lan")
	check(step()=="short_iron/ask","check Lan, then the other pack",step())
	if step()!="short_iron/ask":return
	await speak_to("lan")
	await do_errand()
	await do_errand()
	check("watch_card" in game.state.papers and step()=="zhen_herbs/find","the time of the crash",step())
	await put(game.spot("farm_ledge",[-2.4,0,2.]))
	await seconds(1.)
	await speak_to("zhen")
	check(step()=="zhen_herbs/bind","find the missing healer",step())
	if step()!="zhen_herbs/bind":return
	await do_errand()
	await _walk_with("zhen",{"place":"hamlet"})
	await speak_to("zhen")
	check(step()=="night_shift/fen","Zhen can get home",step())


func _the_watch()->void:
	if step()!="night_shift/fen":return
	await speak_to("fen")
	check(step()=="night_shift/make","Fen gives a pattern",step())
	_beat("craft")
	await seconds(.2)
	check(game.page=="craft" and game.ui.bag.leaf==4 and game.ui.bag.things().size()==1 and game.ui.bag.things()[0].name=="Make 2 firecrackers","a first recipe",game.page)
	_key(KEY_ENTER)
	if game.page!="":game.open("")
	await seconds(.65)
	check(step()=="night_shift/lan" and game.state.know("ford.made"),"actually make the signals",step())
	if step()!="night_shift/lan":return
	await do_errand()
	await put(game.spot("farm_field",[2,0,2]))
	_beat("goggles")
	await seconds(.6)
	check(step()=="night_shift/sound","goggles on",step())
	await _toss(game.spot("farm_field",[2,0,-6]),"cracker")
	check(step()=="night_shift/bed","the test signal",step())
	if step()!="night_shift/bed":return
	if game.goggles.on:_beat("goggles")
	await seconds(.4)
	await do_errand()
	check(step()=="camp/chest","next morning build a refuge",step())
	await put(game.guide.goal().at+Vector3.BACK*1.65)
	await seconds(.56)
	_key(KEY_E)
	await seconds(2.4)
	_key(KEY_I)
	_key(KEY_3)
	await seconds(.1)
	_key(KEY_ENTER)
	await seconds(.78)
	check(step()=="camp/build" and game.has_building_supplies(),"find the parts and count them",step())
	await put(game.find({"hideout":"hermitage"})+Vector3.RIGHT)
	await seconds(.5)
	_key(KEY_E)
	await seconds(.3)
	_key(KEY_ENTER)
	await seconds(.85)
	check(game.state.tier==1 and game.missions.done("camp"),"a shelter before recovering the rifle",step())


func _at_queue() -> void:
	check(not game.state.know("market.hidden") and not game.state.know("market.heard"),"earlier crowds and gossip give no credit")
	game.watch.forget_all()
	game.player.armed=false
	game.player.crouch(false)
	if game.in_hand()!="":game.equip("")
	var at: Vector3 = game.guide.goal().at
	await put(game.ways.nearest(at))
	await seconds(.9)
	check(step()=="barrow/crowd", "blend takes time", step())
	await until(func()->bool:return step()=="barrow/listen",8.)
	check(step()=="barrow/listen" and game.disguise.blended, "become one of the queue", [step(), game.state.worn, game.disguise.degree, game.player.doing])
	await seconds(2.)
	check(step()=="barrow/listen" and not game.state.know("market.heard"),"first line is not the whole lead")
	await until(func()->bool:return step()=="barrow/ma", 35.)
	check("market_queue" in game.state.heard and step()=="barrow/ma", "deduction points to Ma",step())


func _reply(text: String) -> bool:
	if game.page != "talk": return false
	for c: Dictionary in game.choices():
		if c.say.begins_with(text):
			game.choose(c)
			return true
	return false


func _change_in_hay(cloth: String) -> void:
	if not game.player.hidden:
		await put(Vector3(-18.55,0,53.25))
		game.reach.look()
		check(game.reach.use.get("label","")=="Hide in the hay","the cart takes priority")
		use()
		await seconds(.75)
	_beat("dress")
	check(game.page=="clothes","can change at the cart",game.page)
	game.change_clothes(cloth)
	await seconds(3.3)
	check(game.state.worn==cloth and game.player.hidden,"still concealed in "+cloth, [step(),game.player.doing])
	_beat("use")
	await seconds(.75)


func _river_step(now:String) -> bool:
	var p: Node3D = game.player
	var s: RefCounted = game.state
	var f: Node = game.fight
	match now:
		"mei_debt/ask":
			game.wait_until(9.0,false)
			await speak_to("mei",["Where is he?"])
		"mei_debt/bao":
			var man: Node3D = game.scenes.actor("bao.bao")
			if not is_instance_valid(man): return false
			await put(game.ways.nearest(man.global_position + Vector3.RIGHT*1.5))
			check(use_named("Speak to Bao") and _reply("Mei") and _reply("Mark") and _reply("I’ll"),"recover wages without fighting",game.page)
		"mei_debt/back": await speak_to("mei")
		"borrowed_coat/hide", "borrowed_coat/coat":
			await _change_in_hay("watchman")
		"borrowed_coat/gate":
			await put(Vector3(-42,0,54))
			if game.greybox: await put(Vector3(-42,0,42))
			else:
				var entered:bool = await walk_to(Vector3(-42,0,42), false, .8, 11.)
				check(entered,"walk through the real gate",p.global_position)
			await seconds(.95)
			check(game.disguise.offence < .1, "a guard may cross the tax yard", game.disguise.why)
		"borrowed_coat/copy","turning_gate/begin","river_tally/brace","hua_pin/pin","little_fish/brazier": await do_errand()
		"borrowed_coat/back","borrowed_coat/change":
			if not game.greybox and now=="borrowed_coat/back":
				check(game.guide.target().at.distance_to(Vector3(-42,0,54))<1., "a straight line out of the tax yard",game.guide.target())
				check(await walk_to(Vector3(-42,0,54),false,1.,12.),"walk out between the guards")
				check(not game.watch.hunted() and game.guide.target().at.distance_to(Vector3(-18.55,0,53.25))<1., "then the cart")
			await _change_in_hay("townsman")
		"old_master/meet","old_master/learn":
			game.wait_until(11.5,false)
			check(await speak_to("hong",["Men in","Mantis Elbow"]),"a free lesson from Hong")
			for i in 3:
				_beat("fire")
				await seconds(.207)
				_beat("reload")
				await seconds(1.42)
		"turning_gate/counter":
			check(await until(func()->bool:return is_instance_valid(f.cue),7.),"Bo's cue")
			_beat("counter")
			await seconds(.7)
		"turning_gate/sweep":
			_beat("reload")
			await seconds(.29)
			_beat("reload")
			await seconds(3.7)
		"back_way/wall","back_way/up":
			await put(Vector3(30.8,0,108.95),PI)
			await seconds(.65)
			check(use_named("Climb"),"hook over the eaves", [p.rope(), p.global_position])
			check(await until(func()->bool:return p.doing=="ladder",3.),"take hold of the rope")
			p.wish=Vector2.UP
			await seconds(3.35)
			p.wish=Vector2.ZERO
		"back_way/box":
			check(use_named("Pick the lock"),"try the real lock",p.global_position)
			await seconds(5.9)
		"back_way/down":
			p.yaw=0.
			var line: Dictionary = p.rope()
			check(line.get("at",Vector3.INF).z<110. and use_named("Climb down"),"the return line clears the outer wall",line)
			await seconds(2.)
			p.wish=Vector2.DOWN
			await seconds(2.8)
			p.wish=Vector2.ZERO
			check(p.global_position.z<110. and p.global_position.y<1., "back on the public side",p.global_position)
		"back_way/tell","strings/give","canal_walk/talk": await speak_to("su")
		"haws/buy","strings/buy":
			game.wait_until(10.5,false)
			var item:=now.get_slice("/",0)
			var before:int=s.bag.get("coin",0)
			await put(game.ways.nearest(game.court.who("ma").global_position+Vector3.RIGHT))
			game.talk(game.court.who("ma"))
			check(_reply("Trade") and game.page=="trade","Ma stocks "+item,[game.page,game.talking.get("say")])
			var page: Control = game.ui.page
			check(page.rows[page.at].get("item","")==item and game.economy.credited(item),"Ma sets the right item in front of him", item)
			page.choose()
			check(s.has(item) and int(s.bag.get("coin",0))==before and not game.economy.credited(item),"one purchase on account, even if broke",s.bag)
			game.open("")
		"haws/give","ledge/ask","ledge/talk": await speak_to("lan",["His hand"] if now.ends_with("talk") else [])
		"ledge/walk":await _walk_with("lan",{"perch":"farm_ledge"})
		"still_water/breathe":
			game.wait_until(10.,false)
			var teacher: Node3D=game.court.who("hong")
			await put(game.ways.nearest(teacher.global_position+Vector3.RIGHT))
			game.talk(teacher)
			check(_reply("Teach me qigong") and _reply("Full Lake") and game.training.on(),"Hong invites Tang to breathe",[game.page,game.talking.get("say")])
			for i in 4:
				press("use")
				await seconds(3.)
				press("use",false)
				await seconds(2.75)
		"river_tally/ask","river_tally/answer":await speak_to("yun")
		"stamp/ask","stamp/back":
			game.wait_until(10.5,false)
			await speak_to("ma")
		"stamp/bill":game.read_paper("seizure")
		"third_spear/ask","third_spear/tell":await speak_to("geng")
		"third_spear/roll":game.read_paper("muster")
		"canal_walk/ask":
			game.wait_until(19.5,false)
			await speak_to("su")
		"canal_walk/walk": await _walk_with("su",{"place":"great_bridge"})
		"hua_pin/child","little_fish/door","little_fish/burn":
			if now=="hua_pin/child":game.wait_until(10.75,false)
			await speak_to("an")
		"hua_pin/ask","hua_pin/back": await speak_to("hua")
		"hua_pin/contracts": game.read_paper("contract")
		"measure/meet":
			game.wait_until(10.5,false)
			await speak_to("qing")
		_: return false
	return true



func _east_step(here: String) -> bool:
	match here:
		"string/face":
			game.wait_until(6.,false)
			await speak_to("qing")
		"string/case","river_road/ink","passage/fare","grain_ship/scale","grain_ship/sacks","fish_cart/basket","teachers_box/take":
			await do_errand()
		"river_road/su":await speak_to("su")
		"passage/yun":await speak_to("yun")
		"passage/pier":
			game.wait_until(18.5,false)
			await do_errand()
		"green_flag/inn":await speak_to("bai")
		"green_flag/weigh":
			if not game.state.between(game.state.hour,6.,19.):game.wait_until(9.,false)
			await overhear("capital_grain")
		"green_flag/lu","grain_ship/ask","grain_ship/back","thunder_master/where":await speak_to("ferryman")
		"green_flag/store":await go_to({"place":"hideout","off":[0,0,1.6]})
		"roof_runner/deck":await put(Vector3(-184,5.8,137.1))
		"roof_runner/chase":
			var yan: Node3D = game.scenes.actor("runner.yan")
			await put(yan.global_position+Vector3(.6,.2,0))
			await until(func()->bool:return game.state.know("runner.yan.caught"),6.)
		"roof_runner/talk":await speak_to("runner.yan",["Whose","I'm here","It isn't","Who signed","Read the"])
		"ear_qi/qi","ear_qi/qi_back":
			if not game.state.between(game.state.hour,7.,19.):game.wait_until(10.,false)
			await speak_to("qi")
		"ear_qi/men":await _fell("ear_qi")
		"fish_cart/ping":
			game.wait_until(8.,false)
			await speak_to("ping")
		"fish_cart/kitchen":
			game.wait_until(12.,false)
			await speak_to("ping")
		"ears/wen","ears/wen_back","teachers_box/ask","teachers_box/back":
			if game.missions.opens_in(here.get_slice("/",0))>0.:game.wait_until(19.,false)
			await speak_to("wen")
		"ears/order":game.read_paper("arrest_order")
		"reader/lin":
			await seconds(.55)
			var left: float=game.missions.time_left("reader")
			check(left>47. and left<=72., "two days, then the first hour", game.state.later)
			game.wait_until(12.5,false)
			await seconds(.65)
			await speak_to("lin",["Your seal","Did you ever","Wen sent","Yes. Ferryman"])
		"reader/hand": game.read_paper("steward_note")
		"thunder_master/in", "thunder_master/settle": await speak_to("pike", ["Owens is dead", "Give him Danny", "Keep it.", "Yes. Go"])
		"thunder_master/wet":
			await put(game.guide.goal().at + Vector3(0.3, 0.1, 0.6))
			await do_errand()
		"curtain/feng":
			game.wait_until(17.0, false)
			await speak_to("feng", [])
			check("silk" in game.state.clothes, "Sai Feng gives him the robe of a rich man", game.state.clothes)
		"curtain/seat":
			game.wait_until(19.5, false)
			game.story.apply(["wear silk"])
			await go_to({"place": "opera_east", "off": [0, 3, 0]})
		"curtain/ear": await overhear("guild_talk")
		"curtain/book": game.read_paper("guild_book")
		"curtain/feng_back": await speak_to("feng", [])
		"thunder_master/away":await go_to({"place":"reeds_square"})
		"long_step/begin","stage_lessons/begin":await do_errand()
		"long_step/flight":
			check(await until(func()->bool:return game.yard.live() and game.yard.topic=="flight",5.),"the actor leaves space")
			_beat("fire")
			await until(func()->bool:return game.yard.topic=="finale",3.)
		"long_step/finale":
			if await until(func()->bool:return game.fight.open()!=null,7.):_beat("use")
			await until(func()->bool:return game.missions.done("long_step"),3.)
			await until(func()->bool:return not game.yard.live(),4.)
		"stage_lessons/throw":await learn_part("throw","HL")
		"stage_lessons/spin":await learn_part("spin","LLLH")
		"stage_lessons/twin":
			await learn_part("twin","LLH")
			await until(func()->bool:return not game.yard.live(),4.)
		"stage_lessons/back","stage_part/ask","stage_part/back":
			if not game.state.between(game.state.hour,9.,23.9):game.wait_until(10.,false)
			await speak_to("feng")
		"stage_part/play":
			game.wait_until(19.7,false)
			game.equip("")
			await _fell("stage_part")
		_:return false
	return true



func _palace_step(now: String) -> bool:
	match now:
		"cold_tea/su", "last_cup/su": await speak_to("su")
		"cold_tea/cup","receipts/trace","receipts/print","witnesses/find","witnesses/keep","night_tea/bundle", \
		"first_cart/list","first_cart/seam","first_cart/claim","last_cup/fold","owens_letter/rubbing","owens_letter/letter", \
		"seed_return/mark","seed_return/share","supper/meal","empty_granary/witness","weather/signal":
			await do_errand()
		"night_tea/listen":
			game.wait_until(14.,false)
			await overhear("palace_guard")
		"night_tea/dress":
			await put(game.spot("palace_arch",[-5,0,3.2]))
			game.story.apply(["wear servant"])
		"night_tea/pass":
			game.equip("")
			await put(Vector3(0,0,-72))
			await seconds(.76)
		"empty_granary/count", "empty_granary/clans":
			var paper: String = "granary_count" if now.ends_with("count") else "clan_letters"
			await put(game.reach.paper_at(paper))
			check(use_named("Read: "+game.story.papers[paper].title), "read "+paper+" at the marked desk",game.reach.use.get("label",""))
		"chair/zhao":
			game.wait_until(22.4,false)
			game.court.settle()
			check(await speak_to("zhao", ["Your grain store", "You signed both", "Read the letters", "A woman", "Zhou", "All of them"]), "Zhao reads the count before he agrees")
		"chair/clear": await go_to({"spot":[0,0,-31]})
		"supper/tian":await speak_to("tian")
		"weather/wait":
			var choices:Array[Dictionary]=[]
			game.ui.page.pages._wait(choices,true)
			check(game.state.missions.has("call_day") and choices[0].label=="Sleep until the dawn call","a dated call at dawn")
			choices[0].act.call()
			await seconds(.22)
		_:return false
	return true


func _the_rest() -> void:
	part("Through to the storm")
	var before := ""
	var seen: Array = []
	for i in 435:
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
		if await _river_step(now) or await _frontier_step(now) or await _east_step(now) or await _palace_step(now):
			game.watch.forget_all()
			await seconds(.6)
			await turn_pages()
			await seconds(.3)
			continue
		match now:
			"barrow/road", "barrow/gate":
				game.story.apply(["fact tian.led", "fact did.blended", "fact did.listened"])
				await go_to({"spot": [150, 0, 0]} if now == "barrow/road" else {"spot": [122, 0, 0]})
			"barrow/crowd": await _at_queue()
			"barrow/listen":
				await until(func()->bool:return game.state.know("market.heard"), 35.)
			"barrow/ma":
				game.wait_until(10.0, false)
				await speak_to("ma", ["Show him Kou"])
			"teahouse/su": await speak_to("su", ["Both", "I'm looking", "Someone who's tired"])
			"second_column/ledger": game.read_paper("second_ledger")
			"second_column/wheel": await speak_to("su")
			"magistrate/decide": game.story.apply(["fate shen exposed"])
			"one_part/ear": await overhear("clerks_lime")
			"names/ear":
				game.wait_until(9.0, false)
				await overhear("bed_counters")
			"one_part/sample", "only_door/driver", "last_well/register": await do_errand()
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
			"border_road/ma":
				game.wait_until(10.0, false)
				await speak_to("ma")
			"border_road/stop": await go_to({"place": "south_road", "off": [1.2, 0, 3]})
			"last_well/inn":
				game.wait_until(10.0, false)
				await speak_to("bao")
			"last_well/ear": await overhear("march_talk")
			"last_well/poster", "the_cells/cell": await do_errand()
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
			_:
				if now.ends_with("/clear") or now.ends_with("/away"): await go_to({"spot": [38, 0, 0]} if game.state.place == game.Places.first() else {"place": {"border": "inn_yard", "capital": "reeds_square"}[game.state.place]})
		game.watch.forget_all()
		await seconds(0.6)
		await turn_pages()
		await seconds(0.3)
	check(step() == "weather/choose", "the campaign reaches the storm", step())
	check(seen.slice(0,25) == ["barrow","teahouse","mei_debt","borrowed_coat","old_master","turning_gate","back_way","second_column","magistrate","haws","ledge","still_water","river_tally","knot","names","one_part","stamp","third_spear","strings","canal_walk","hua_pin","little_fish","measure","only_door","butts"],"the whole levy investigation leads from the market into the salt case and the border",seen)
	check(seen.slice(24,40)==["butts","border_road","last_well","sand_school","pay_caravan","ning_chest","borrowed_steel","wolf_well","hu_lessons","toll_post","tax_wagon","held_letters","reed_step","the_cells","silver_key","nine_letters"],"every stage at Last Well precedes the decision on Wu",seen.slice(24,40))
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
		check(await until(func()->bool:return game.page=="crossing",2.),"the last choice is confirmed")
		game.missions.winter.confirm()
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
	# The horsekeeper works on a one-second tick. Wait for the loan,
	# then walk up to this animal's shoulder, including at a crowded gate.
	await seconds(1.1)
	var at: Variant = game.riding.mark()
	var mount: Node3D = game.riding.mission_horse()
	check(is_instance_valid(mount) and at != null, "%s: his horse is marked" % step(), at)
	if not is_instance_valid(mount) or at == null: return
	var ready := false
	for side: float in [1.3, -1.3]:
		await put(game.ways.nearest(mount.global_position + mount.global_basis.x * side))
		if use_named("Get on " + mount.title):
			ready = true
			break
	check(ready, "%s: his horse stands there" % step(), [mount.title, mount.mode, mount.away, mount.global_position, game.player.global_position, game.reach._offers().map(func(o: Dictionary) -> String: return o.label)])
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	await seconds(0.4)


## Where he is to ride, he comes on the horse. The road itself is ridden in game_act3.gd.
func _ride_to(mark: Dictionary) -> void:
	if not game.riding.mounted(): await _mount()
	if not game.riding.mounted(): return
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
	game.state.missions = {"at": {}, "done": [], "act": 3, "told": 5, "followed": ""}
	for r: Dictionary in game.missions.rows:
		if r.id=="haws": break
		if not r.get("side",false): game.state.missions.done.append(r.id)
	game.story.apply(["fact has.rifle", "fact zhou.met", "fact tian.met", "fact lan.met", "fact lan.shrine", "fact levy.over", "fact tian.after", "bond lan 3", "fear 40"])
	game.state.papers.append("owens_tag")
	game.missions.begin("haws")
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
	await seconds(1.0)
	await speak_to("lan", ["His hand", "Sit closer"])
	check(game.missions.done("ledge") and int(game.state.bonds.lan) >= 6 and not lan.with_me, "they sit on the ledge", game.state.bonds)
	await seconds(0.5)
	check(not game.missions.doing("new_year"), "no proposal just for sitting beside Lan")
	for i in 3: game.state.facts[game.regard.visits.key("lan",i)] = true
	game.regard.visits.mark("lan","visit")
	game.state.day += 1
	await seconds(0.5)
	check(not game.missions.doing("new_year"),"a night alone does not start the invitation")
	game.state.missions.done.append("names")
	await seconds(0.5)
	check(game.missions.doing("new_year"), "Auntie Zhou counts bowls on another visit")
	await speak_to("lan", ["Yes. I’d like"])
	check(game.state.know("love.lan") and game.missions.done("new_year"), "it is said")
	game.story.apply(["bond su 9"])
	game.state.missions.done.append_array(["strings", "canal_walk"])
	await seconds(0.6)
	check(not game.missions.doing("last_table"),"points and even the walk cannot skip Su Yin’s story")
	for i in 3: game.state.facts[game.regard.visits.key("su",i)] = true
	game.regard.visits.mark("su","visit")
	game.state.day += 1
	game.state.missions.done.append("border_road")
	await seconds(0.6)
	check(game.missions.doing("last_table"), "Su Yin has her own invitation")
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
	game.state.missions = {"at": {"thunder": 2}, "done": ["warm_room", "roll_call", "two_of_you", "first_horse", "red_thread", "open_hand", "mountain_kept"], "act": 1, "followed": "thunder"}
	game.scenes.set_up("levy")
	await seconds(0.3)
	game.knocked(game.scenes.actor("levy.one"), Vector3.FORWARD)
	var men: int = game.watch.guards.size()
	check(game.save("1") and game.load_save("1"), "saved and loaded")
	check(game.scenes.actor("levy.captain") != null and game.scenes.actor("levy.one") == null, "the stage stands again, without the one who was down")
	check(game.watch.guards.size() <= men, "and nobody stands there twice", [men, game.watch.guards.size()])
	check(step() == "thunder/stop", "at the same step", step())

func _ride_posts(negative: bool = false) -> void:
	var front:RefCounted=game.missions.frontier
	if not game.riding.mounted():await _mount()
	check(game.riding.mounted() and front.posts().size()>0,"Sand is ready and the course is marked",step())
	if not game.riding.mounted(): return
	game.equip("")
	var contacts:=0
	for i in 3:
		if front.posts().is_empty(): break
		var size_before:int=front.posts().size()
		var post:Node3D=front.posts().values()[0]
		var at:Vector3=post.global_position
		if negative and i==0:
			check(absf(at.z-6.3)<.2 and absf(at.x-191)<.2,"the row is clear of the gate and along the road",at)
			game.scenes._struck({},{"collider":post,"position":at})
			check(front.posts().size()==size_before,"a stray bolt cannot pass for a mounted kick")
		game.riding.on.put(game.ways.nearest(at+Vector3(0,0,-1.37)),PI*.5)
		await seconds(.35)
		_beat("fire")
		await seconds(.90)
		check(front.posts().size()==size_before-1,"a mounted strike brings down just one post",[at,game.player.global_position,step(),game.player.wields])
		if front.posts().size()==size_before:break
		contacts+=1
	check(contacts>0 and game.state.know("drill_posts.clear"),"Hu has seen the whole course",step())
	await _ride_to({"place":"horse_yard","off":[-5,0,-2]})


func _shoulder_lesson(negative:bool=false) -> void:
	var f:Node=game.fight
	var before:int=game.state.bag.get("coin",0)
	await speak_to("hu")
	check(f.drill.get("id","")=="shoulder" and int(f.drill.get("coin",-1))==0,"Hu offers an earned lesson",f.drill)
	if f.drill.is_empty():return
	if negative:
		await put(game.ways.nearest(game.player.global_position+Vector3(42,0,0)))
		await seconds(.5)
		check(f.drill.is_empty() and game.state.bag.get("coin",0)==before and not game.state.know("move.shoulder"),"leaving early cannot make money or teach the shoulder")
		await speak_to("hu")
		if f.drill.is_empty():return
	var p:Node3D=game.player
	for i in 3:
		# Begin each charge at one end of an open stretch inside Hu's yard.
		await put(game.spot("horse_yard",[-4,0,-3]),-PI*.5)
		p.wish=Vector2(0,-1)
		p.want_run=true
		await seconds(.43)
		_beat("reload")
		await seconds(.10)
		p.wish=Vector2.ZERO
		p.want_run=false
		await seconds(1.35)
		check(f.drill.get("left",0)==2-i,"Iron Shoulder, pass %d"%(i+1),[p.global_position,f.drill,p.wields,step()])
	check(game.state.know("move.shoulder") and game.state.bag.get("coin",0)==before,"only the three running heavies finish the lesson",step())



func _bandage_driver()->void:
	var driver:Node3D=game.court.who("driver_luo")
	if not is_instance_valid(driver):
		check(false,"Luo has arrived")
		return
	await put(game.ways.nearest(driver.global_position+Vector3(0,0,1.25)))
	check(game.healing.at_patient() and game.guide.goal().get("kind")=="go","the action prompt is for dressing, not another conversation",[game.guide.goal(),driver.global_position,game.player.global_position,step()])
	var before:Dictionary=game.state.bag.duplicate(true)
	_beat("heal")
	await seconds(.45)
	check(not game.state.know("luo.bound"),"the dressing takes time")
	await seconds(2.25)
	check(step()=="ning_chest/names" and game.state.bag==before,"Ning supplied the dressing",step())



func _border_errand(now:String)->bool:
	var id:=now.get_slice("/",0)
	match now:
		"sand_school/gan","sand_school/return","wolf_well/gan","wolf_well/back":
			game.wait_until(10.,false)
			await speak_to("gan")
		"sand_school/hu","hu_lessons/back":await speak_to("hu")
		"sand_school/mount","wolf_well/mount":await _mount()
		"sand_school/row":await _ride_posts()
		"ning_chest/ask","ning_chest/back":
			game.wait_until(10.,false)
			await speak_to("ning")
		"ning_chest/take","ning_chest/wash","wolf_well/seal","tax_wagon/chest","toll_post/book":
			await do_errand()
		"ning_chest/bind":await _bandage_driver()
		"ning_chest/names":await speak_to("driver_luo")
		"wolf_well/men":
			await speak_to("wolf.wolf",["The army","Give them 3"])
		"wolf_well/fight","tax_wagon/rob","toll_post/do":await _fell(id)
		"wolf_well/ride":await _ride_to(game.missions.step_of(id).mark)
		"hu_lessons/shoulder":
			game.wait_until(10.,false)
			await _shoulder_lesson()
		"toll_post/ask","toll_post/back":
			game.wait_until(9.,false)
			await speak_to("roshan")
		"tax_wagon/ask","tax_wagon/back":
			game.wait_until(8.,false)
			await speak_to("nara")
		_:return false
	return true

func _shoot_straw(red:bool,save_test:=false)->bool:
	var lane:RefCounted=game.missions.frontier
	var p:Node3D=game.player
	if p.wields!="crossbow":_beat("slot6")
	await seconds(.1)
	if save_test:
		await until(func()->bool:return game.state.wound,4.)
		_beat("scope")
		await seconds(.66)
		aim_at(p.eye()+Vector3(-10,0,20))
		await seconds(.46)
		_beat("fire")
		await seconds(1.24)
		check(lane.targets().size()==3 and not game.state.wound,"a miss spends the shot, never a target")
	for i in 3:
		if lane.targets().is_empty():return false
		var how_many:int=lane.targets().size()
		var target:Node3D=lane.targets().values()[0]
		var goal:Vector3=target.to_global(Vector3(.05 if red else .79,lane.FACE+.12,0))
		if p.wields!="crossbow":_beat("slot6")
		if not game.state.wound:_beat("reload")
		aim_at(goal)
		if not await until(func()->bool:return game.state.wound,3.4):
			check(false,"wound",[step(),p.doing,p.wields,game.page,game.bow.winding,lane.at_line()])
			return false
		if not p.drawn:_beat("scope")
		for j in 41:
			var d:Vector3=goal-game.view.global_position
			p.yaw=atan2(-d.x,-d.z)
			p.pitch=atan2(d.y,Vector2(d.x,d.z).length())
			await physics_frame
		var at:Vector3=game.view.aim.get("position", Vector3.ZERO)
		_beat("fire")
		await seconds(1.28)
		check(lane.targets().size()==how_many-1,"a live shot reaches disc %d"%(i+1),[step(),p.global_position,goal,at,game.bow.up,game.state.wound])
		if lane.targets().size()!=how_many-1:return false
		if i==0 and save_test:
			game.save("3")
			game.load_save("3")
			await seconds(.55)
			p=game.player
			lane=game.missions.frontier
			check(lane.targets().size()==2 and step()=="butts/shoot","save on the line keeps the hits",step())
	return true



func _workshop(topic:String) -> bool:
	var ok:=await until(func()->bool:return game.yard.live() and game.yard.topic==topic,5.0)
	check(ok, "on the line with Song, "+topic, [step(),game.page,game.yard.topic,game.player.global_position])
	return ok


func _take_spear() -> void:
	var s:RefCounted=game.state
	var f:Node=game.fight
	var y:RefCounted=game.yard
	var n:int=s.bag.get("spear",0)
	await do_errand()
	if not await _workshop("palm"):return
	var hp:float=s.health
	_beat("fire")
	await seconds(.20)
	_beat("fire")
	await seconds(.22)
	_beat("reload")
	if not await _workshop("catch"):return
	check(s.know("move.palm") and not y.teaching("palm"),"palm joins the repertoire")
	for i in 2:
		var ready:=await until(func()->bool:return not y.partner._bare and not f.busy() and y.partner.global_position.distance_to(game.player.global_position)<1.79,6.)
		check(ready,"Song brings his spear",[i,y.partner._bare,y.partner.person._prop, y.partner.global_position.distance_to(game.player.global_position)])
		if not ready:return
		_beat("takedown")
		var catchable:=await until(func()->bool: return f.snatch.ready(f),2.)
		check(catchable,"a real catch window after the grab",[f.form, f._keys, game.page, f._wait, f.snatch.left, y.partner.person._prop])
		if not catchable:return
		if i==0:
			await seconds(2.)
			check(not f.snatch.ready(f) and s.bag.get("spear",0)==n and y.topic=="catch","a missed catch grants no weapon")
		else:
			_beat("use")
			_beat("use")
	if not await _workshop("point"):return
	check(game.in_hand()=="spear" and int(s.bag.get("spear",0))==n+1 and y.partner.up(),"take one spear without hurting Song")
	await seconds(.35)
	_beat("fire")
	check(await until(func()->bool:return game.missions.done("borrowed_steel"),3.),"strike with the captured weapon",[step(),f.form,f.landed_form])
	await seconds(2.5)
	check(not y.live() and game.in_hand()=="spear" and s.health==hp and s.bag.get("spear",0)==n+1 and not game.watch.hunted(),"the gift remains, there is no assault or injury",[game.in_hand(),game.watch.hunted(),s.bag])



func _take_cover()->void:
	await do_errand()
	for i in 2:
		var signalled:=await until(func()->bool:return game.bolts.can_slip(),6.2)
		check(signalled,"Nara's shot "+str(i+1),[step(),game.page,game.bolts.eta,game.bolts.lesson._phase])
		if not signalled:return
		_beat("jump")
		await seconds(.85)
	check(game.bolts.learned(),"both padded bolts evaded",step())


func _frontier_step(now:String)->bool:
	if await _border_errand(now):return true
	match now:
		"butts/call","butts/ask":
			game.wait_until(5.1,false)
			await speak_to("qing")
		"butts/stand":
			var front:RefCounted=game.missions.frontier
			await put(game.spot(front.SHRINE,front.LINE))
		"butts/shoot":await _shoot_straw(true)
		"pay_caravan/hu":
			game.wait_until(8.,false)
			await speak_to("hu")
		"borrowed_steel/begin":await _take_spear()
		"reed_step/range":await _take_cover()
		"the_cells/voice","the_cells/told":await speak_to("meng")
		"the_cells/petition","silver_key/weigh","silver_key/sign":await do_errand()
		"silver_key/driver":
			game.wait_until(9.,false)
			await speak_to("roshan")
		"silver_key/inn":await speak_to("bao")
		_:return false
	return true


func _front_start(key:String,where_:String,hour:float,watch_steps:=Callable())->void:
	land=where_
	await fresh(hour)
	await empty_streets()
	game.state.missions={"done":[],"at":{},"act":3,"told":3,"closed":[1,2],"followed":""}
	for r:Dictionary in game.missions.rows:
		if r.id==key:break
		if not r.get("side",false):game.state.missions.done.append(r.id)
	game.story.apply(["fact has.knife","fact horse.first","fact qing.met","fact place.border.open","fact grain.receipt","fact lan.met","clothes watchman","fact move.elbow","fact move.sweep","fact move.counter"])
	if game.missions.done("pay_caravan"):game.story.apply(["fact gan.met","fact hu.met","fact roshan.met"])
	game.state.bag.coin=0
	if watch_steps.is_valid(): game.missions.stepped.connect(watch_steps)
	game.missions.begin(key)
	game.equip("")
	game.court.settle()
	game.watch.forget_all()
	await seconds(.6)
	await turn_pages()
