extends "res://tests/game_lab.gd"
## Goes where the game says, for every step of every mission, and looks whether
## what is asked can be done there. A mark a few metres off is as bad as none.

var _wrong: Array = []
var _fine := 0


func play() -> void:
	part("Every step can be done where the marker leads")
	for r: Dictionary in game.missions.rows:
		for i in r.steps.size():
			game.state.missions = {"at": {r.id: i}, "done": [], "act": int(r.act), "told": int(r.act), "followed": r.id}
			var ways: Array = game.missions.options(r.id)
			if ways.is_empty(): await _step(r, i)
			for o: Dictionary in ways: for k in o.steps.size(): await _step(r, i, o, k)
	for w in _wrong: print("  WRONG ", w)
	check(_wrong.is_empty(), "%d steps can be done where they are marked" % _fine, _wrong.size())


func _step(r: Dictionary, i: int, way := {}, k := 0) -> void:
	var s: Dictionary = r.steps[i] if way.is_empty() else r.steps[i].merged(way.steps[k], true)
	var name_: String = "%s/%s" % [r.id, s.id] + ("" if way.is_empty() else "/%s/%d" % [way.id, k + 1])
	var mark: Dictionary = s.get("mark", {})
	if game.missions.row(r.id).is_empty(): return
	var hour: float = s.get("hour", s.open[0] + 0.3 if s.has("open") else 10.0)
	await fresh(hour)
	await empty_streets()
	game.crowd.shut = false
	if mark.has("group") or mark.has("talkers"):
		await put(Vector3(38, 0, 0))
		game.crowd.fill()
		await seconds(2.0)
	game.state.missions = {"at": {r.id: i}, "done": [], "act": int(r.act), "told": int(r.act), "followed": r.id}
	for f: String in _wants(r, i): game.story.apply(["fact " + f])
	_before(r)
	game.state.evidence = game.watch.strongroom(Vector3.ZERO)
	game.state.evidence.items = {"rounds": 1}
	game.state.facts["evidence.held"] = true
	game.missions._clock = 999.0
	game.tales.clear()
	game.story.apply(s.get("on", []).filter(func(l: String) -> bool: return not l.begins_with("tell")))
	if not way.is_empty():
		game.missions.choose(r.id, way.id)
		if s.id == "cao": game.state.facts["cao.out"] = true
	game.court.settle()
	await seconds(0.1)
	for j in k: for c: String in way.steps[j].done: await _bring(c)
	if not way.is_empty(): check(game.missions.wanting(way) == k, "%s: it is at this step" % name_, game.missions.wanting(way)) if game.missions.wanting(way) != k else null
	await seconds(0.5)
	var goal: Dictionary = game.guide.goal()
	if goal.is_empty():
		if not s.get("free", false): _wrong.append("%s: nothing is marked (%s)" % [name_, s.text])
		else: _fine += 1
		return
	var at: Vector3 = goal.at
	# As one comes: first some way off, then to the mark itself.
	if not mark.has("group") and not mark.has("talkers"): await put(game.ways.nearest(at + Vector3(24, 0, 0)))
	await seconds(1.6)
	goal = game.guide.goal()
	if goal.is_empty():
		_wrong.append("%s: the mark is gone on the way" % name_)
		return
	at = goal.at
	var stand: Vector3 = game.ways.nearest(at + Vector3(0.7, 0, 0)) if mark.has("who") or goal.get("who") else game.ways.nearest(at)
	if stand.distance_to(at) > 2.6: _wrong.append("%s: one cannot get nearer than %.1f m to the mark at %s" % [name_, stand.distance_to(at), at.snappedf(0.1)])
	await put(stand)
	await seconds(0.4)
	game.missions._clock = 999.0
	game.beacon._clock = 0.0
	game.beacon.tick(0.1)
	game.reach.look()
	var labels: Array = game.reach._offers().map(func(o: Dictionary) -> String: return o.label)
	var ok := false
	match goal.kind:
		"use": ok = labels.any(func(l: String) -> bool: return l == goal.does)
		"paper": ok = labels.any(func(l: String) -> bool: return l.begins_with("Read: "))
		"talk": ok = labels.any(func(l: String) -> bool: return l.begins_with("Speak to") or l.begins_with("Talk"))
		"body": ok = labels.any(func(l: String) -> bool: return "body" in l)
		"chest": ok = "Take back what is yours" in labels
		"board": ok = "Read the notice board" in labels
		"shelter": ok = labels.any(func(l: String) -> bool: return "hideout" in l or "place" in l or "shelter" in l)
		"listen": ok = await until(func() -> bool: return game.missions._met(s), 45.0)
		"go": ok = "Sleep" in labels if goal.has("sleep") else await until(func() -> bool:
			game._weigh()
			game._teach()
			# Where he then sees what he came for, it goes on from there. Friends come after.
			var on: Dictionary = game.guide.goal()
			var friends: bool = s.get("on", []).any(func(l: String) -> bool: return l.begins_with("lead ") or l.begins_with("with "))
			return (way.is_empty() and game.missions._met(s)) or on.is_empty() or on.at.distance_to(at) > 20.0 or friends and game.player.global_position.distance_to(at) < 4.0, 6.0)
		"shoot", "deal": ok = not game.guide.objects().is_empty() or game.guide.target().at.distance_to(at) < 3.0
	# And it is the one thing that the key does there, not the bench beside it.
	if ok and goal.kind in ["use", "paper", "talk", "body", "chest", "board", "shelter"] and (game.reach.use.is_empty() or not game.reach.wanted(game.reach.use)):
		ok = false
		labels = ["E does: %s" % game.reach.use.get("label", "nothing"), "inside %s" % game.beacon.inside]
	if ok: _fine += 1
	else: _wrong.append("%s: %s \"%s\" cannot be done at the mark %s; there is %s" % [name_, goal.kind, goal.does, at.snappedf(0.1), labels])


## What earlier steps would have brought.
func _wants(r: Dictionary, i: int) -> Array:
	var out: Array = ["has.rifle", "zhou.fed"]
	for j in i:
		for c: String in r.steps[j].get("done", []): if not " " in c and not c.begins_with("!"): out.append(c)
	return out


func _before(r: Dictionary) -> void:
	for c: String in r.get("needs", []):
		if not c.begins_with("mission ") or c.get_slice(" ", 1) in game.state.missions.done: continue
		game.state.missions.done.append(c.get_slice(" ", 1))
		_before(game.missions.row(c.get_slice(" ", 1)))


## Makes true what an earlier step of the same way would have.
func _bring(c: String) -> void:
	var w := c.split(" ")
	match w[0]:
		"paper": game.state.papers.append(w[1])
		"out": game.knocked(game.court.who(w[1]), Vector3.ZERO)
		"carrying":
			var who: Node3D = game.court.who(w[1])
			await put(game.ways.nearest(who.global_position))
			game.reach.carry(who)
		"vantage": await put(game.perch(w[1]).at)
		"near": pass
		"fate": pass
		_:
			if c == "captive.jin":
				game.reach.put_down()
				game.bodies.hide(game.bodies.row_of(game.court.who("jin")))
			game.state.facts[c] = true
			if c == "camp.1":
				game.state.base = 0
				game.state.tier = 1
