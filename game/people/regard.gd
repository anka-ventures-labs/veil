extends RefCounted
## What everybody with a name thinks of him, and what can be done about it:
## talk, presents, courting, saying sorry. -5 hates him, 0 does not know him,
## 10 would do anything for him. It is kept in state.bonds, and story lines of
## the form `bond lan 1` change it as well.
##
## game/story/regards.json, a row for each: `likes` presents, `flirt` lines by
## how well she knows him, `court` whether she can be courted, `yes` when asked,
## `perk` what she does for him once a day, and `other` how she takes it that
## there is another. With `after`, a mission, she is not courted before that is
## done. He may love more than one, as people did there and then, but each of
## them wants to hear of it from him.

const LEAST := -5
const MOST := 10
## Seconds of the game's clock until a person can be courted, or given to, again.
const AGAIN := 480.0
const PRESENTS := ["haws", "ribbon", "strings", "bun", "medicine", "hairpin"]

var game: Node3D
var book: Dictionary
var confidences: Dictionary
var visits: RefCounted


func setup(of: Node3D) -> void:
	game = of
	book = game.story.read("regards")
	confidences = game.story.read("confidences")
	visits = preload("res://game/people/visits.gd").new(game)


func much(id: String) -> int:
	var standing := int(game.state.bonds.get(id, 0))
	# Help can buy goodwill quickly. Only personal history makes people close.
	if loved(id) or not visits.paths.has(id): return standing
	return mini(standing, 1 + 2 * visits.chapter(id))


func loved(id: String) -> bool:
	return game.state.know("love." + id)


func loves() -> Array:
	return book.keys().filter(func(id: String) -> bool: return loved(id) and not game.state.know(id + ".dead"))


func wed(id: String) -> bool:
	return game.state.know("wed." + id)


## One word for it.
func word(id: String) -> String:
	if game.state.know(id + ".dead"): return "dead"
	if wed(id): return "wife" if game.state.know("wife." + id) else "concubine"
	if loved(id): return "together"
	var n := much(id)
	if n < 0: return "hates you" if n <= -4 else ("angry with you" if n <= -2 else "wary of you")
	return ["knows you", "knows you", "likes you", "likes you", "trusts you", "trusts you", "close", "close", "very close", "very close", "very close"][n]


func next(id: String) -> String:
	if id == "wen" and game.state.know("wen.angry"): return "Wen asked for space after Lin’s death."
	if not book.has(id) or game.state.know(id + ".dead"): return ""
	if much(id) < 0: return "Make amends in person. It may take more than one visit."
	var row: Dictionary = book[id]
	if id == "qing" and game.state.know("qing.against"): return "Her report names you. Give her space."
	if visits.ready(id): return visits.clue(id)
	if row.has("after") and not open(id) and row.after == visits.paths[id].after[0]: return "Help first in “%s”." % game.missions.row(row.after).title
	if wed(id): return "You are married."
	if loved(id):
		if visits.chapter(id) < 4: return visits.clue(id)
		if not visits.propose(id): return visits.later()
		return "You can propose. Bring a jade hairpin and have a workshop ready at home."
	if visits.invitation(id):
		if row.has("mission"):
			var job: Dictionary = game.missions.row(row.mission)
			if game.missions.act() < job.act: return "There’ll be time to talk in Act III."
			if game.missions.doing(row.mission):
				if id == "su": return "Come by the teahouse after 19:00, before midnight."
				return "There’s something she wants to ask you. See “%s”." % job.title
			return "Look for an invitation in “%s”." % job.title
		if open(id): return "Visit in person. Under Personal you can talk about a future together."
	if row.get("court", false) and visits.chapter(id) >= 3 and not game.state.know(id + ".friend"): return visits.later()
	return visits.clue(id)


## Has she got to know him well enough for that? See `after`.
func open(id: String) -> bool:
	var row: Dictionary = book.get(id, {})
	return row.get("court", false) and (not row.has("after") or loved(id) or game.missions.done(row.after))


func _row(id: String) -> Dictionary:
	if not game.state.regards.has(id): game.state.regards[id] = {}
	return game.state.regards[id]


func _may(id: String, what: String) -> bool:
	if what in ["chat", "gift"]: return visits._beyond(id, "gesture")
	if what in ["flirt", "perk", "sorry"]: return int(_row(id).get(what + "_day", -1)) != game.state.day
	return game.state.elapsed - float(_row(id).get(what, -1e9)) > AGAIN


func _did(id: String, what: String) -> void:
	_row(id)[what] = game.state.elapsed
	if what in ["chat", "gift"]: visits.mark(id, "gesture")
	if what in ["flirt", "perk", "sorry"]: _row(id)[what + "_day"] = game.state.day


func move(id: String, by: int) -> void:
	game.story.apply(["bond %s %d" % [id, by]])


# ------------------------------------------------------------------ the talk

## What he can say beside the story, as one choice more.
func offers(id: String) -> Array:
	if id == "wen" and game.state.know("wen.angry"): return []
	if not book.has(id) or not (game.state.know(id + ".met") or game.state.bonds.has(id)): return []
	var out: Array = [{"say": "(Personal)", "act": menu.bind(id, "")}]
	if visits.ready(id): out.push_front(visits.offer(id))
	return out


## If she has heard of another from somebody else, that comes first.
func opening(id: String) -> bool:
	if not loved(id): return false
	for other: String in loves():
		if other == id or game.state.know("told.%s.%s" % [id, other]): continue
		if game.state.elapsed - float(_row(other).get("since", game.state.elapsed)) < AGAIN * 2.0: continue
		game.state.facts["told.%s.%s" % [id, other]] = true
		move(id, -3)
		game.say_own("I hear that you're with %s too. I had to hear it at the well. I don't mind that there's somebody else. I mind that you didn't tell me." % _name(other), [
			{"say": "You're right. I'm sorry", "act": func() -> void:
				move(id, 1)
				menu(id, "Good. Next time, you tell me first.")},
			{"say": "It isn't your business", "act": func() -> void:
				move(id, -2)
				game.speak("")}])
		return true
	return false


func _name(id: String) -> String:
	var f: Node3D = game.court.who(id)
	return f.title if f else id


func menu(id: String, line: String) -> void:
	var row: Dictionary = book[id]
	var out: Array = []
	var n := much(id)
	if n < 0:
		if not _may(id, "sorry"):
			game.say_own("I heard you. Give me a little time.", [{"say": "Go", "act": game.speak.bind("")}])
			return
		out.append({"say": "Say sorry", "act": _sorry.bind(id)})
		if game.state.has("coin", 5): out.append({"say": "Say sorry, and give 5 coins", "act": _sorry.bind(id, 5)})
	else:
		if visits.ready(id): out.append(visits.offer(id))
		if loved(id): out.append({"say": "Kiss her", "act": _kiss.bind(id)})
		if loved(id) and may_stay(): out.append({"say": "Stay the night", "act": _stay.bind(id)})
		if _may(id, "chat"): out.append({"say": "Talk for a while", "act": _chat.bind(id)})
		if open(id) and not loved(id) and not game.state.know(id + ".friend") and _may(id, "flirt") and not (id == "qing" and not game.state.know("qing.with")): out.append({"say": "Flirt", "act": _flirt.bind(id)})
		if row.has("perk") and (open(id) or not row.has("after")) and (loved(id) or n >= int(row.perk.get("from", 99))) and _may(id, "perk"): out.append({"say": row.perk.say, "act": _perk.bind(id)})
		for other: String in loves():
			if loved(id) and other != id and not game.state.know("told.%s.%s" % [id, other]): out.append({"say": "Tell her about %s" % _name(other), "act": _tell.bind(id, other)})
		if open(id) and not row.has("mission") and visits.invitation(id): out.append({"say": "Talk about the two of you", "act": _invite.bind(id)})
		if visits.propose(id): out.append({"say": "Ask her to marry you", "act": _marry.bind(id)})
		if row.has("boat") and (n >= 2 or game.missions.done("magistrate")): for place: Array in row.boat: out.append({"say": place[0], "act": _sail.bind(place)})
	if n >= 0 and _may(id, "gift"): for item: String in PRESENTS:
		if item == "haws" and game.missions.doing("haws") and not game.state.has(item,2): continue
		if item == "strings" and game.missions.doing("strings") and not game.state.has(item,2): continue
		if game.state.has(item, 1): out.append({"say": "Give a present · %s" % game.story.goods.items[item].name.to_lower(), "act": _give.bind(id, item)})
	out.append({"say": "Go", "act": game.speak.bind("")})
	game.say_own(line if line != "" else _greets(id), out)


func _greets(id: String) -> String:
	var n := much(id)
	if n < 0: return "I have nothing to say to you."
	if loved(id): return book[id].get("love", "There you are.")
	var hello: Array = book[id].hello
	return hello[mini(hello.size() - 1, 0 if n < 3 else (1 if n < 6 else 2))]


func _chat(id: String) -> void:
	_did(id, "chat")
	menu(id, book[id].chat[int(_row(id).get("chats", 0)) % book[id].chat.size()])
	_row(id).chats = int(_row(id).get("chats", 0)) + 1


func _flirt(id: String) -> void:
	_did(id, "flirt")
	var ch: int = visits.chapter(id)
	if much(id) < 1 + 2 * ch: move(id, 1)
	var lines: Array = book[id].flirt
	var tier: int = 0 if ch == 0 else (2 if ch >= 3 else 1)
	menu(id, lines[mini(tier, lines.size() - 1)])


func _give(id: String, item: String) -> void:
	if not _may(id,"gift") or not game.state.has(item): return
	_did(id, "gift")
	game.state.give(item, -1)
	game.cues.play("cloth")
	var likes: Dictionary = book[id].get("likes", {})
	if likes.has(item): _row(id)["knows_" + item] = true
	if item == "ribbon" and id in ["su","lan"]:
		menu(id, game.story.talks[id].nodes.ribbon.say)
	else: menu(id, book[id].gift[0 if likes.has(item) else 1])


func _sorry(id: String, coins := 0) -> void:
	if coins > 0: game.state.give("coin", -coins)
	elif not _may(id, "sorry"):
		menu(id, "You said that already. Show me.")
		return
	_did(id, "sorry")
	move(id, mini(-much(id), 2 if coins > 0 else 1))
	menu(id, "Fine. I heard you." if much(id) >= 0 else "I heard you. It isn't enough yet.")


func _tell(id: String, other: String) -> void:
	game.state.facts["told.%s.%s" % [id, other]] = true
	menu(id, book[id].other)


func _invite(id: String) -> void:
	if not visits.invitation(id): return
	var words: Array = visits.paths[id].invite
	game.say_own(words[0], [
		{"say": words[1], "act": _ask.bind(id)},
		{"say": "I want us to stay friends.", "act": _friends.bind(id)},
		{"say": "Give me a little time.", "act": game.speak.bind("")}])


func _friends(id: String) -> void:
	game.state.facts[id + ".friend"] = true
	menu(id, "I’m glad you told me. Come back soon.")


func _ask(id: String) -> void:
	if not visits.invitation(id) or not open(id) or not visits.paths[id].has("invite"): return
	game.state.facts["love." + id] = true
	visits.mark(id, "commitment")
	_did(id, "since")
	move(id, 2)
	game.tales.append("qing_yes" if id=="qing" else "kiss_" + id)
	menu(id, visits.paths[id].invite[2])


## She kisses him, and he feels better for it: the better she knows him, the more.
func _kiss(id: String) -> void:
	game.healing.add(game.state.full() * (0.25 + 0.05 * much(id)))
	game.tales.append("kiss_" + id)
	game.speak("")


## From dusk on, with nobody after him.
func may_stay() -> bool:
	return (game.state.hour >= 19.0 or game.state.hour < 4.5) and not game.watch.hunted()


func _stay(id: String) -> void:
	game.tales.append("night_" + id)
	game.speak("")


func _marry(id: String) -> void:
	if not visits.propose(id): return
	if game.state.tier < 2:
		menu(id, "Where would we live? Build us something with a proper roof first.")
		return
	if not game.state.has("hairpin", 1):
		menu(id, "You're asking me with empty hands? It's a jade hairpin. Everybody knows that it's a jade hairpin.")
		return
	for other: String in loves():
		if not game.state.know("wife." + other): continue
		if not game.state.know("told.%s.%s" % [other, id]):
			menu(id, "You have a wife. Go and tell %s first. I won't come into a house by the back door." % _name(other))
			return
		if much(other) < 5:
			menu(id, "%s isn't happy with you. Put that right first, or I'll be moving into a war." % _name(other))
			return
	game.state.give("hairpin", -1)
	if not loves().any(func(o: String) -> bool: return game.state.know("wife." + o)): game.state.facts["wife." + id] = true
	game.state.facts["wed." + id] = true
	move(id, 2)
	game.tales.append("wed_" + id)
	game.speak("")


func _perk(id: String) -> void:
	var help: Dictionary = book[id].perk
	if help.has("hours") and (not game.story.calm or game.watch.hunted()):
		menu(id, "The guards are here. Come back later.")
		return
	_did(id, "perk")
	game.story.apply(help["do"])
	if help.has("hours"):
		game.speak("")
		game.wait_until(game.state.hour + float(help.hours), false)
		game.note(help.line)
		return
	menu(id, help.line)


## By boat, for whoever has a friend with one.
func _sail(place: Array) -> void:
	game.speak("")
	if game.watch.hunted():
		game.note("Not while guards are chasing you.")
		return
	game.sail(place[1], place[2])


# ------------------------------------------------------------- what he does

## He killed somebody who had done nothing. That goes round.
func shame() -> void:
	var some := false
	for id: String in book:
		if not game.state.know(id + ".met") or game.state.know(id + ".dead"): continue
		game.state.bonds[id] = clampi(much(id) - 1, LEAST, MOST)
		some = true
	if some: game.note("You killed somebody innocent. Everybody who knows you thinks less of you.")


## Since when they are together, for those who have not heard of it.
func tick() -> void:
	for id: String in loves():
		if _row(id).has("since"): continue
		_did(id, "since")
		visits.mark(id, "commitment")
	if not game.state.know("su.dead") and not game.state.know("su.closet") and (much("su") >= game.healing.SU_CLOSET_BOND or loved("su")):
		game.state.facts["su.closet"] = true
		game.note("Su Yin trusts you with the upstairs linen closet at her teahouse. You can hide, stash gear, or sleep there — marked on your map.")


# ----------------------------------------------------------------- the scenes

## Topic chosen by the player. The fact is written only at the end of the scene.


func _confidences(scenes: Dictionary, id: String) -> void:
	if not confidences.has(id) or not game.court.who(id): return
	for i in confidences[id].size():
		var key := "confidence_%s_%d" % [id, (i + 1) * 2]
		var lines: Array = confidences[id][i]
		var side := 1.0 if i % 2 == 0 else -1.0
		# Keep the camera on the same side of the eyeline across the reverse.
		scenes[key] = {"place": "", "quiet": true, "cast": {"me": {"me": true}, id: {"who": id}},
			"only": ["!" + id + ".dead", "!" + key], "then": ["fact " + key], "visit": [id, i + 1], "shots": [
			{"time": 1.6, "fade": "in", "put": [["me", [0, 1.2], 180, "idle"], [id, [0, 0], 0, "idle"]],
				"eyes": [["me", id], [id, "me"]], "cam": {"from": [side * 2.2, 1.6, 1.2], "to": [side * 1.9, 1.5, 1.1], "look": [0, 1.38, 0.6], "fov": 42}},
			{"cam": {"from": [side * 0.64, 1.56, 1.49], "look": id, "fov": 32}, "says": [[id, lines[0]]]},
			{"cam": {"from": [side * 0.7, 1.57, -0.28], "look": "me", "fov": 30}, "says": [["me", lines[1]]]},
			{"time": 2.0, "fade": "out", "cam": {"from": [side * 1.9, 1.6, 0.5], "to": [side * 2.35, 1.65, 0.9], "look": [0, 1.32, 0.6], "fov": 42}}]}


## A kiss where they stand, and a wedding in front of the temple.
func scenes_for(book_: Dictionary) -> void:
	for id: String in book:
		_confidences(book_, id)
		if not book[id].get("court", false): continue
		var cast := {"me": {"me": true}, id: {"who": id}}
		book_["kiss_" + id] = {"place": "", "quiet": true, "cast": cast, "shots": [
			{"time": 4.2, "put": [["me", [0, 0.40], 180, "hold_her"], [id, [0, 0], 0, "hold_him"]], "cam": {"from": [1.35, 1.56, 0.75], "to": [1.05, 1.56, 0.35], "look": [0, 1.52, 0.2], "fov": 27}, "lamp": 1.6},
			{"time": 2.6, "fade": "out", "put": [["me", [0, 0.62], 180, "idle"], [id, [0, 0], 0, "idle"]], "eyes": [["me", id], [id, "me"]], "cam": {"from": [-1.5, 1.6, 1.6], "to": [-1.9, 1.7, 2.1], "look": [0, 1.4, 0.2], "fov": 32}}]}
		# The evening ends when the lamp goes out, and goes on in the morning.
		book_["night_" + id] = {"place": "", "quiet": true, "cast": cast, "then": ["until 5.6", "health 100", "tell morning_" + id], "shots": [
			{"put": [["me", [0, 1.0], 180, "idle"], [id, [0, 0], 0, "idle"]], "eyes": [["me", id], [id, "me"]], "go": [["me", [0, 0.62], 0.25]], "cam": {"from": [0.75, 1.62, 1.75], "to": [0.62, 1.60, 1.5], "look": [0, 1.48, 0], "fov": 30}, "lamp": 4.6, "says": [[id, book[id].night]]},
			{"time": 4.6, "put": [["me", [0, 0.40], 180, "hold_her"], [id, [0, 0], 0, "hold_him"]], "cam": {"from": [-1.35, 1.56, 0.75], "to": [-1.0, 1.55, 0.35], "look": [0, 1.52, 0.2], "fov": 26}, "lamp": 4.6},
			{"time": 3.4, "fade": "out", "cue": [[1.1, "lamp_out"], [2.0, "door_shut"]], "cam": {"from": [2.2, 1.6, 2.6], "to": [2.5, 2.0, 3.2], "look": [0, 1.5, 0.2], "fov": 34}, "lamp": 2.2}]}
		book_["morning_" + id] = {"place": "", "quiet": true, "hour": 6.3, "cast": cast, "shots": [
			{"time": 3.4, "fade": "in", "put": [["me", [0.34, 0.1], 200, "idle"], [id, [-0.34, 0], 165, "idle"]], "cam": {"from": [0.92, 1.56, 1.67], "to": [0.86, 1.55, 1.54], "look": [0, 1.41, 0], "fov": 46}},
			{"put": [["me", [0, 0.62], 180, "idle"], [id, [0, 0], 0, "idle"]], "eyes": [["me", id], [id, "me"]], "cam": {"from": [0.8, 1.6, 1.4], "to": [0.7, 1.58, 1.2], "look": [0, 1.5, 0], "fov": 30}, "says": [[id, book[id].morning]]},
			{"time": 3.8, "fade": "out", "put": [["me", [0, 0.40], 180, "hold_her"], [id, [0, 0], 0, "hold_him"]], "cam": {"from": [1.35, 1.56, 0.75], "to": [1.7, 1.62, 1.3], "look": [0, 1.5, 0.2], "fov": 30}}]}
		var guests := {"me": {"me": true}, id: {"who": id}, "m": {"role": "elder", "seed": 201, "name": "The matchmaker"}}
		var put: Array = [["me", [-0.55, 5.4], 180, "idle"], [id, [0.55, 5.4], 180, "idle"], ["m", [0, 3.4], 0, "idle"]]
		for i in 6:
			guests["g%d" % i] = {"role": ["townswoman", "townsman", "farmer", "elder", "townswoman", "servant"][i], "seed": 210 + i, "name": ""}
			put.append(["g%d" % i, [(-1.0 if i % 2 else 1.0) * (2.0 + 0.35 * (i % 3)), 3.9 + 1.0 * int(i / 2.0)], 90 if i % 2 else 270, "listen"])
		book_["wed_" + id] = {"place": "temple_gate", "hour": 16.5, "cast": guests, "shots": [
			{"fade": "in", "time": 4.5, "put": put, "cue": [[0.4, "drum"]], "cam": {"from": [3.6, 2.4, 10.4], "to": [2.4, 2.0, 9.4], "look": [0, 1.2, 4.8], "fov": 40}},
			{"cam": {"from": [0.9, 1.55, 5.0], "look": "m", "fov": 30}, "says": [["m", "Bow to heaven and earth."]], "act": [[0.9, "me", "bow"], [0.9, id, "bow"]], "time": 3.2},
			{"cam": {"from": [-3.2, 1.5, 5.2], "to": [-2.9, 1.5, 5.0], "look": [0, 1.3, 5.2], "fov": 34}, "says": [["m", "Bow to your families, and to those who are not here."]], "act": [[0.9, "me", "bow"], [0.9, id, "bow"]], "time": 3.6},
			{"put": [["me", [-0.5, 5.4], 90, "idle"], [id, [0.5, 5.4], 270, "idle"]], "cam": {"from": [0.2, 1.5, 7.9], "to": [0.1, 1.5, 7.5], "look": [0, 1.35, 5.4], "fov": 32}, "says": [["m", "And bow to each other. That's it. You're married."]], "act": [[0.9, "me", "bow"], [0.9, id, "bow"]], "time": 4.4},
			{"fade": "out", "time": 4.4, "put": [["me", [-0.20, 5.4], 90, "hold_her"], [id, [0.20, 5.4], 270, "hold_him"]], "cue": [[0.3, "drum"], [1.1, "drum"], [1.9, "drum"]], "cam": {"from": [0.9, 1.7, 8.2], "to": [2.4, 3.6, 11.4], "look": [0, 1.4, 5.4], "fov": 38}}]}
