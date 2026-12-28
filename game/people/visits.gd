extends RefCounted
## Personal scenes are chosen, never queued by how many times someone has
## been spoken to. Each follows a specific piece of shared history. Keep the
## previous visits on the person so leaving a province or loading is harmless.
var game: Node3D
var paths: Dictionary


func _init(of: Node3D) -> void:
	game = of
	paths = game.story.read("visits")
	for old: Dictionary in game.missions.earlier: paths.merge(old.visits, true)


static func key(id: String, index: int) -> String:
	return "confidence_%s_%d" % [id, 2 * (index + 1)]


func chapter(id: String) -> int:
	if not paths.has(id): return 0
	for i in 4:
		if not game.state.know(key(id,i)): return i
	return 4


func _beyond(id: String, action: String) -> bool:
	var last: Dictionary = game.state.regards.get(id, {}).get(action, {})
	if last.is_empty(): return true
	if game.state.day <= int(last.day): return false
	# Replaying jobs and buying gifts cannot move the story forward.
	for m: String in game.state.missions.done:
		if m not in last.done: return true
	# People who missed a conversation can still visit after the credits.
	return game.missions.done("weather") and game.state.day > int(last.day) + 1


func mark(id: String, action: String) -> void:
	if not game.state.regards.has(id): game.state.regards[id] = {}
	game.state.regards[id][action] = {"day": game.state.day, "done": game.state.missions.done.duplicate()}


func completed(id: String, index: int) -> bool:
	var gate: String = paths[id].after[index]
	if game.missions.done(gate): return true
	if game.ford.modern(): return false
	# These jobs replaced the original levy route. Old saves retain that
	# story and never have to replay Act I to meet the family.
	return gate in ["bread_money","four_bowls","the_threshold","night_shift","open_hand","first_horse"] and game.missions.done("thunder")


func ready(id: String) -> bool:
	if id == "wen" and game.state.know("wen.angry"): return false
	if not paths.has(id) or game.state.know(id + ".dead"): return false
	if game.state.bonds.get(id, 0) < 0 or not game.story.calm: return false
	if id == "qing" and game.state.know("qing.against"): return false
	var i := chapter(id)
	return i < 4 and completed(id, i) and _beyond(id, "visit") and _beyond(id, "commitment")


func invitation(id: String) -> bool:
	if id == "wen" and game.state.know("wen.angry"): return false
	if not paths.has(id) or game.state.know(id + ".dead") or game.state.know(id + ".friend") or game.state.know("love." + id): return false
	if id == "qing" and (not game.state.know("qing.with") or game.state.know("qing.against") or game.state.fates.get("wu") == "dead"): return false
	return chapter(id) >= 3 and int(game.state.bonds.get(id,0)) >= 6 and _beyond(id,"visit")


func propose(id: String) -> bool:
	if id == "wen" and game.state.know("wen.angry"): return false
	return game.state.know("love." + id) and not game.state.know("wed." + id) and chapter(id) == 4 and _beyond(id, "visit") and _beyond(id, "commitment") and int(game.state.bonds.get(id,0)) >= 8


func topic(id: String, i: int) -> String:
	return paths[id].topics[i]


func offer(id: String) -> Dictionary:
	return {"say": topic(id, chapter(id)), "act": ask.bind(id)}


func ask(id: String) -> void:
	if not ready(id): return
	if chapter(id) != 1:
		share(id)
		return
	var choices: Array = []
	for pick in 2:
		choices.append({"say": paths[id].reply[pick][0], "act": answer.bind(id, pick)})
	choices.append({"say":"Let’s talk later.", "act": game.speak.bind("")})
	game.say_own(game.regard.confidences[id][1][0], choices)


func answer(id: String, pick: int) -> void:
	if not ready(id) or chapter(id) != 1: return
	if not game.state.regards.has(id): game.state.regards[id] = {}
	game.state.regards[id].reply = pick
	share(id)


## Construct the reverse shot only when the player has chosen a line.
## For earlier saves without a choice, keep the original exchange.
func prepare(row: Dictionary) -> void:
	var id: String = row.visit[0]
	var choice := int(game.state.regards.get(id, {}).get("reply", -1))
	if choice not in [0, 1]: return
	var pair: Array = paths[id].reply[choice]
	var shots: Array = row.shots
	match int(row.visit[1]):
		2:
			# The question was just asked in conversation. Cut to
			# Tang's reply, then hold on their reaction.
			if shots[1].says[0][0] != "me":
				var other: Dictionary = shots[1]
				shots[1] = shots[2]
				shots[2] = other
			shots[1].says = [["me", pair[0]]]
			shots[2].says = [[id, pair[1]]]
		4:
			if shots.size() == 4:
				var reverse: Dictionary = shots[1].duplicate(true)
				reverse.cam.fov = 29
				reverse.lead = .56
				shots.insert(3,reverse)
			shots[3].says = [[id,pair[2]]]


func share(id: String) -> void:
	if not ready(id): return
	var scene := key(id, chapter(id))
	if not game.cinema.has(scene) or scene in game.endings or scene in game.tales: return
	game.endings.append(scene)
	game.speak("")


## Called from the scene's actual ending, including a deliberate skip.
func remember(id: String, stage: int) -> void:
	mark(id, "visit")
	game.state.bonds[id] = maxi(int(game.state.bonds.get(id,0)), stage * 2)
	game.note("%s   ·   %s" % [game.court.who(id).title, topic(id, stage - 1)])


func clue(id: String) -> String:
	var stage := chapter(id)
	if stage == 4: return "You’ve shared a great deal. Stop by when you’re in town."
	if not completed(id,stage):
		var mission: Dictionary = game.missions.row(paths[id].after[stage])
		if mission.is_empty(): return "Keep following the story."
		if mission.act > game.missions.act(): return "There’ll be more to talk about in Act " + ["", "I", "II", "III", "IV", "V"][int(mission.act)] + "."
		return "There’s more to share after “%s”." % mission.title
	if not _beyond(id, "visit") or not _beyond(id, "commitment"): return later()
	if not game.story.calm: return "Come back when the streets are quiet."
	return "Ask about “%s” on your next visit." % topic(id, stage)


func later() -> String:
	if game.missions.done("weather"): return "Let two mornings pass before your next visit."
	return "Return on a later day, with news from another mission."

