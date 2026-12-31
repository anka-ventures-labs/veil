extends "res://tests/game_river.gd"
## Goes where the game says, for every step of every mission, and looks whether
## what is asked can be done there. A mark a few metres off is as bad as none.

var _wrong: Array = []
var _fine := 0


func play() -> void:
	# In three parts, which can be run beside one another: a, b, c.
	var args := OS.get_cmdline_user_args()
	var third: int = "abc".find(args[-1]) if not args.is_empty() and args[-1] in ["a", "b", "c"] else -1
	part("Every step can be done where the marker leads")
	# Place by place, or each would be put up again and again.
	var all: Array = game.missions.rows.duplicate()
	all = all.filter(func(r: Dictionary) -> bool: return land_of(r) == "") + all.filter(func(r: Dictionary) -> bool: return land_of(r) != "")
	for r: Dictionary in all:
		if third >= 0 and all.find(r) % 3 != third: continue
		if Array(args).any(func(a: String) -> bool: return a.begins_with("only=") and not r.id in a.trim_prefix("only=").split(",")): continue
		if land != land_of(r):
			land = land_of(r)
			await fresh(10.0)
		if r.id in FORD_PRACTICE:
			if not _took_lesson:await _ford_practice()
			continue
		if r.id in ["borrowed_coat","turning_gate","back_way","still_water","butts","sand_school","ning_chest","borrowed_steel","hu_lessons","reed_step","long_step","stage_lessons"]:
			await _in_sequence(r)
			continue
		for i in r.steps.size():
			game.state.missions = {"at": {r.id: i}, "done": [], "act": int(r.act), "told": int(r.act), "followed": r.id}
			var ways: Array = game.missions.options(r.id)
			if ways.is_empty(): await _step(r, i)
			for o: Dictionary in ways: for k in o.steps.size(): await _step(r, i, o, k)
	for w in _wrong: print("  WRONG ", w)
	check(_wrong.is_empty(), "%d steps can be done where they are marked" % _fine, _wrong.size())


## Putting a fresh player at the mark halfway through a lesson would
## leave him outside the cart, without a sparring partner or on the
## ground below the chest. Track every step while playing it from the
## first prompt through the last instead.

const FORD_PRACTICE:=["roll_call","first_horse","bread_money","red_thread","open_hand","night_shift","camp"]
var _took_lesson:=false
var _ford_marks:Dictionary={}


func campaign(hour:=6.4)->void:
	await super.campaign(hour)
	game.missions.stepped.connect(_watch_ford)


func _watch_ford(r:Dictionary,s:Dictionary)->void:
	if r.id not in FORD_PRACTICE:return
	if not r.id in _ford_marks:_ford_marks[r.id]=[]
	_ford_marks[r.id].append(s.id)
	_check_point.call_deferred(r,s)


func _check_point(r:Dictionary,s:Dictionary)->void:
	# The map exercise takes place in the book. Look for the prompt
	# on foot only for steps which guide Tang to a place or a person.
	if step()!=r.id+"/"+s.id or not s.has("mark") or s.get("free",false):return
	if game.guide.goal().is_empty() and game.guide.target().is_empty():
		_wrong.append("%s/%s: no guide to the action"%[r.id,s.id])


func _ford_practice()->void:
	_took_lesson=true
	await _first_act()
	if game.missions.stepped.is_connected(_watch_ford):
		game.missions.stepped.disconnect(_watch_ford)
	for name_:String in FORD_PRACTICE:
		var expected:Array=game.missions.row(name_).steps.map(func(s:Dictionary)->String:return s.id)
		var reached:Array=_ford_marks.get(name_,[])
		if game.missions.done(name_) and expected==reached:_fine+=reached.size()
		else:_wrong.append("%s: on foot %s, expected %s"%[name_,reached,expected])


func _in_sequence(r: Dictionary) -> void:
	var seen: Array = []
	var record := func(row: Dictionary,s: Dictionary)->void:
		if row.id == r.id: seen.append(s.id)
	# _start_city creates a new missions object. Attach the observer in
	# the fixture before the first step is entered.
	if int(r.act)==4:
		await fresh(14.)
		await empty_streets()
		game.state.missions={"at":{},"done":[],"act":4,"told":4,"closed":[1,2,3],"followed":""}
		for prev:Dictionary in game.missions.rows:
			if prev.id==r.id:break
			if not prev.get("side",false):game.state.missions.done.append(prev.id)
		game.story.apply(["fact feng.met","fact feng.told","fact move.elbow","fact move.sweep","fact move.palm"])
		game.missions.stepped.connect(record)
		game.missions.begin(r.id)
		await seconds(.7)
		await turn_pages()
	elif int(r.act)==3:
		await _front_start(r.id,land,5.2 if r.id=="butts" else 10.,record)
	else:
		await _start_city(r.id,record)
	for i in 16:
		var now := step()
		if not now.begins_with(r.id+"/"): break
		var goal: Dictionary = game.guide.goal()
		if goal.is_empty():
			_wrong.append("%s: no mark at the start of the action" % now)
			break
		if not (await _river_step(now) or await _frontier_step(now) or await _east_step(now)):
			_wrong.append("%s: no way through" % now)
			break
		await seconds(.72)
		await turn_pages()
		await seconds(.4)
		if step()==now:
			_wrong.append("%s: action did not move on" % now)
			break
	game.missions.stepped.disconnect(record)
	var expected: Array = r.steps.map(func(s: Dictionary)->String: return s.id)
	if not game.missions.done(r.id) or seen != expected:
		_wrong.append("%s: reached %s, expected %s" % [r.id,seen,expected])
	else: _fine += seen.size()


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
	_before(r)
	for f: String in _wants(r, i): game.story.apply(["fact " + f])
	if name_=="curtain/ear":game.story.apply(["fact gallery.seated","clothes silk","wear silk"])
	if name_=="steward/copies":game.missions.capital.entered("steward",s)
	game.state.evidence = game.watch.strongroom(Vector3.ZERO)
	game.state.evidence.items = {"rounds": 1}
	game.state.facts["evidence.held"] = true
	game.missions._clock = 999.0
	game.tales.clear()
	game.story.apply(s.get("on", []).filter(func(l: String) -> bool: return not l.begins_with("tell ") and not ": tell " in l))
	if not way.is_empty():
		game.missions.choose(r.id, way.id)
	game.court.settle()
	await seconds(0.1)
	for j in k: for c: String in way.steps[j].done: await _bring(c)
	# What an earlier mission has brought already need not be done again.
	if not way.is_empty() and game.missions.wanting(way) > k: return
	# Whom he has walked with stands where they went.
	if i > 0 and mark.has("who") and r.steps[i - 1].get("on", []).any(func(l: String) -> bool: return l.begins_with("with ") or l.ends_with(": with "+str(mark.who))):
		var to: Vector3 = game.find(r.steps[i - 1].mark)
		game.court.who(mark.who).jump_to(game.ways.nearest(to))
	if mark.has("stage"): game._second()
	await seconds(0.5)
	var goal: Dictionary = game.guide.goal()
	if goal.is_empty():
		if not s.get("free", false): _wrong.append("%s: nothing is marked (%s)" % [name_, s.text])
		else: _fine += 1
		return
	var at: Vector3 = goal.at
	# He takes his time. A day later everything still has to be there. Whoever says
	# how long he stays is gone by then, and the mission goes on without him: that
	# is played in game_acts.gd.
	if not s.has("late") and mark.has("stage") and game.scenes.stay(mark.stage).is_empty():
		game.scenes.stages.get(mark.stage, {}).time = 9000.0
		game.wait_until(fposmod(hour + 23.9, 24.0), false)
		game.open("")
		game.missions._clock = 999.0
		game._second()
		await seconds(0.3)
		goal = game.guide.goal()
		if goal.is_empty():
			_wrong.append("%s: a day later nothing is there" % name_)
			return
		at = goal.at
	# As one comes: first some way off, then to the mark itself.
	if not mark.has("group") and not mark.has("talkers"): await put(game.ways.nearest(at + Vector3(24, 0, 0)))
	await seconds(1.6)
	# From there he may see already whom he was to be led to.
	if not way.is_empty() and game.missions.wanting(way) > k:
		_fine += 1
		return
	goal = game.guide.goal()
	if goal.is_empty():
		_wrong.append("%s: the mark is gone on the way" % name_)
		return
	at = goal.at
	var stand: Vector3 = game.ways.nearest(at + Vector3(0.7, 0, 0)) if mark.has("who") or goal.get("who") else game.ways.nearest(at)
	# On a roof, a gallery or a ship there is no map of ways, but a floor.
	var floor_: Dictionary = game.ray(at + Vector3(0, 1.4, 0), at - Vector3(0, 1.2, 0), 1)
	if stand.distance_to(at) > 2.6 and floor_: stand = floor_.position + (Vector3(0.7, 0, 0) if mark.has("who") or goal.get("who") else Vector3.ZERO)
	if stand.distance_to(at) > 2.6: _wrong.append("%s: one cannot get nearer than %.1f m to the mark at %s" % [name_, stand.distance_to(at), at.snappedf(0.1)])
	# What is done from afar is done from where the step before has led him.
	if k > 0 and way.steps[k - 1].done[0].begins_with("vantage ") and goal.kind in ["deal", "shoot"]: stand = game.perch(way.steps[k - 1].done[0].get_slice(" ", 1)).at
	await put(stand)
	for c: String in s.get("done", []): if c.begins_with("wears "): game.story.apply(["wear " + c.get_slice(" ", 1)])
	await seconds(0.4)
	game.missions._clock = 999.0
	game.beacon._clock = 0.0
	game.beacon.tick(0.1)
	game.reach.look()
	if name_=="steward/copies":
		if game.state.missions.get("print_day",0)!=game.state.day+1 or game.state.know("copies.dry"):
			_wrong.append("the copyists need a full night")
			return
		game.wait_until(6.15,false)
	# On the spot it may already say what to do from there.
	if goal.kind == "go" and not game.guide.goal().is_empty() and game.guide.goal().kind != "go": goal = game.guide.goal()
	if goal.kind == "wait":
		game.bodies.rouse(game.bodies.row_of(goal.who))
		await seconds(0.5)
		goal = game.guide.goal()
		await put(game.ways.nearest(goal.at + Vector3(0.7, 0, 0)))
		game.beacon._clock = 0.0
		game.beacon.tick(0.1)
		game.reach.look()
	# For these three steps the first mark changes as soon as
	# you mount. Follow both guides with the same mission active.
	if name_ in ["held_letters/chase","the_cells/ride","wolf_well/ride"]:
		var who:Node3D=game.riding.mission_horse()
		if not is_instance_valid(who) or not goal.does.begins_with("Get on") or goal.at.distance_to(who.global_position)>2.5:
			_wrong.append(name_+": horse was not marked")
			return
		await _mount()
		var next:Dictionary=game.guide.goal()
		if not game.riding.mounted() or next.is_empty() or next.get("does","").begins_with("Get on"):
			_wrong.append(name_+": no ride destination")
			return
		if r.id=="held_letters":
			check(next.get("who")==game.scenes.actor("pei.pei") or next.at.distance_to(game.scenes.actor("pei.pei").global_position)<3.,"the guide tracks the rider")
			game.riding.deed(["off"])
			await _fell(r.id)
		else:
			game.riding.on.put(game.ways.nearest(next.at),game.riding.on.yaw)
			await seconds(.75)
		if _over(s,way) or game.missions.done(r.id) or game.missions.step_of(r.id).get("id","")!=s.id:_fine+=1
		else:_wrong.append(name_+": travel failed, "+str(next))
		return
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
			return (way.is_empty() and game.missions._met(s)) or on.is_empty() or on.at.distance_to(at) > 20.0 or "Put him down" in goal.does or friends and game.player.global_position.distance_to(at) < 4.0, 6.0)
		"look", "shoot", "deal": ok = not game.guide.objects().is_empty() or game.guide.target().at.distance_to(at) < 3.0
	# And it is the one thing that the key does there, not the bench beside it.
	if ok and goal.kind in ["use", "paper", "talk", "body", "chest", "board", "shelter"] and (game.reach.use.is_empty() or not game.reach.wanted(game.reach.use)):
		ok = false
		labels = ["E does: %s" % game.reach.use.get("label", "nothing"), "inside %s" % game.beacon.inside]
	if ok and not s.get("free", false):
		var how := await _do(s, goal, way)
		if how != "":
			_wrong.append("%s: %s \"%s\" was done, and the mission does not go on. %s" % [name_, goal.kind, goal.does, how])
			return
	if ok: _fine += 1
	else: _wrong.append("%s: %s \"%s\" cannot be done at the mark %s; there is %s" % [name_, goal.kind, goal.does, at.snappedf(0.1), labels])


## Has the step been done?
func _over(s: Dictionary, way: Dictionary) -> bool:
	# A death can end the main mission, but cannot prove a persuasion route.
	if not way.is_empty(): return game.story.holds(s.done)
	return game.missions._met(s)


## Does what the screen says, with the hands that he has, and tells what is wrong.
func _do(s: Dictionary, goal: Dictionary, way: Dictionary) -> String:
	if _over(s, way): return ""
	# Friends walk along, or lead. That is played in game_campaign.gd.
	if s.get("on", []).any(func(l: String) -> bool: return l.begins_with("lead ") or l.begins_with("with ")): return ""
	match goal.kind:
		"use", "paper", "chest", "body":
			if goal.kind == "body" and ("carrying " + s.mark.who) in s.get("done", []): game.reach.carry(goal.who)
			else: game.reach.use.act.call()
			await _through(4.5)
		"board", "talk":
			if not await _talk(s, goal, way): return "Talked to the end, and none of the answers does it: %s" % [_heard]
		"look": game.scenes.looked_at(goal.who)
		"deal", "shoot":
			for i in 16:
				if game.page != "": await _through(0.3)
				var all: Array = game.guide.objects()
				if all.is_empty() or _over(s, way): break
				var o: Node3D = all[0]
				if o is StaticBody3D: game.scenes._struck({}, {"collider": o, "position": o.global_position})
				elif s.mark.has("who") and ("out " + s.mark.who) in s.get("done", []): game.knocked(o, Vector3.ZERO)
				else: game.killed(o, Vector3.ZERO, "shot")
				await seconds(0.3)
		"shelter":
			game.state.bag.merge({"timber": 40, "salvage": 40}, true)
			game.reach.use.act.call()
			game.build()
		"go":
			if goal.has("sleep"): return ""
			if game.player.carrying: game.reach.put_down()
	await until(func() -> bool: return _over(s, way), 4.0)
	return "" if _over(s, way) else "wanted: %s" % [s.get("done", s.get("any"))]


## Whatever opens on the way is seen through.
func _through(long: float) -> void:
	var left := long
	while left > 0.0:
		if game.page == "scene": game.cinema.finish()
		elif game.page == "tale": game.turn_tale()
		elif game.page == "crossing": game.missions.winter.confirm()
		elif game.page != "": game.open("")
		await seconds(0.1)
		left -= 0.1


var _heard: Array = []


## Tries every answer there is, one talk after another.
## Beside somebody, on whatever floor he stands on.
func _beside(who: Node3D) -> Vector3:
	var at: Vector3 = game.ways.nearest(who.global_position + Vector3(0.7, 0, 0))
	return at if at.distance_to(who.global_position) < 2.6 else who.global_position + Vector3(0.7, 0.2, 0)


func _talk(s: Dictionary, goal: Dictionary, way: Dictionary) -> bool:
	_heard = []
	var tried := {}
	for round_ in 14:
		if _over(s, way): return true
		if goal.get("who") and is_instance_valid(goal.who) and goal.who.up(): await put(_beside(goal.who))
		game.beacon._clock = 0.0
		game.beacon.tick(0.1)
		game.reach.look()
		if game.reach.use.is_empty(): return false
		game.reach.use.act.call()
		await seconds(0.15)
		for k in 14:
			if game.page == "scene":
				game.cinema.finish()
				await seconds(0.1)
				continue
			if game.page == "tale":
				game.turn_tale()
				await seconds(0.05)
				continue
			if game.page == "trade":
				game.state.bag.coin = 200
				for item: String in game.story.goods.trade: game.economy.buy(item)
				game.open("")
				break
			if game.page != "talk": break
			var all: Array = game.choices()
			if all.is_empty(): break
			all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(tried.get(a.say, 0)) < int(tried.get(b.say, 0)))
			tried[all[0].say] = int(tried.get(all[0].say, 0)) + 1
			if not all[0].say in _heard: _heard.append(all[0].say)
			game.choose(all[0])
			await seconds(0.05)
			if _over(s, way): break
		if game.page != "": game.open("")
		# What the master shows is done until it sits.
		while not game.fight.drill.is_empty(): game.fight._practised(game.fight.drill.id)
		game.missions._clock = 999.0
	return _over(s, way)


## What earlier steps would have brought.
func _wants(r: Dictionary, i: int) -> Array:
	for j in i:
		var prev: Dictionary = r.steps[j]
		_had(prev)
		for l: String in prev.get("then", []): if l.begins_with("fact ") or l.begins_with("clothes "): game.story.apply([l])
		if prev.get("use", []).size() == 1:
			for l: String in prev.use[0].get("do", []): if l.begins_with("fact ") or l.begins_with("clothes "): game.story.apply([l])
		for c: String in prev.get("done", []):
			if c.begins_with("wears "):
				var coat := c.get_slice(" ", 1)
				game.story.apply(["clothes " + coat, "wear " + coat])
	return ["has.rifle", "zhou.fed"]


## The story so far: all that the missions before this one brought with them.
func _before(r: Dictionary) -> void:
	for other: Dictionary in game.missions.rows:
		if other.id == r.id: break
		var first: bool = not other.get("side", false) and int(other.act) <= int(r.act) and not r.get("side", false)
		if first or _needs(r, other.id): _past_one(other)
	if r.get("side", false):
		for other: Dictionary in game.missions.rows:
			if not other.get("side", false) and int(other.act) <= int(r.act) and other.id in ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow", "teahouse", "second_column", "knot"]: _past_one(other)
		for c: String in r.get("needs", []): if not " " in c and not c.begins_with("!"): game.state.facts[c] = true
		if "bond lan 6" in r.get("needs", []): game.state.bonds.lan = 9
		if "bond su 6" in r.get("needs", []): game.state.bonds.su = 9


func _needs(r: Dictionary, id: String) -> bool:
	for c: String in r.get("needs", []):
		if c == "mission " + id: return true
		if c.begins_with("mission ") and _needs(game.missions.row(c.get_slice(" ", 1)), id): return true
	return false


func _past_one(m: Dictionary) -> void:
	if m.id in game.state.missions.done: return
	game.state.missions.done.append(m.id)
	for s: Dictionary in m.steps:
		_had(s)
		if s.get("use", []).size() == 1:
			for l: String in s.use[0].get("do", []): if l.begins_with("clothes "): game.story.apply([l])
	for l: String in m.get("then", []): if l.begins_with("clothes "): game.story.apply([l])


func _had(s: Dictionary) -> void:
	for c: String in s.get("done", []) + (s.any[0] if s.has("any") else []):
		var w := c.split(" ")
		if c.begins_with("!") or w[0] in ["near", "calm", "fate"]: continue
		match w[0]:
			"has": game.state.give(w[1], int(w[2]))
			"paper":
				if not w[1] in game.state.papers: game.state.papers.append(w[1])
				for l: String in game.story.papers[w[1]].get("gives", []): if l.begins_with("fact "): game.story.apply([l])
			_:
				if w.size() == 1: game.state.facts[c] = true
				if c.begins_with("levy."): game.state.facts["levy.over"] = true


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
