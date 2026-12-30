extends RefCounted
## The campaign: which missions are open, what the next step of each is, and
## what follows when it is done. All of it is in game/story/missions.json, in
## the words of story.gd. A mission begins by itself when its `needs` hold, or
## by the result `begin <id>`; it is never failed for good. A step that can be
## lost has `lost` and `else`, and the story goes on from there.
##
## A step: id, text, and any of
##   help   one line on how, with {action} for a key. Shown until it is done
##   mark   where: {place, off} {who} {perch} {paper} {spot: [x, y, z]}
##   on     results when it begins        done   conditions, all of them
##   any    lists of conditions, one of which will do
##   lost, else   conditions that take the chance away, and what then happens
##   stand  {perch}: where it is done from. He is led there first
##   look   it is done by looking: with the binoculars or through the scope
##   deal   attack, search or carry the marked person. Otherwise speak to them.
##   then   results when it is done

const Places := preload("res://places/places.gd")

signal began(row: Dictionary)
signal stepped(row: Dictionary, step: Dictionary)
signal ended(row: Dictionary)

var story: RefCounted
var state: RefCounted
var rows: Array = []
var acts: Array = []
var _by := {}
var _clock := 0.0
## Set by main.gd: how long whoever stands on a stage stays there, [words, seconds].
var stays: Callable
## Who is to be dealt with -> the ways to do it, step by step: story/options.json.
var _ways := {}
var earlier: Array[Dictionary] = []
var city_lesson: RefCounted
var frontier: RefCounted
var capital: RefCounted
var winter: RefCounted


func _init(of: RefCounted) -> void:
	story = of
	state = of.state
	var data: Dictionary = of.read("missions")
	rows = data.missions
	acts = data.acts
	_ways = of.read("options")
	var shared: Dictionary = story.talks.duplicate()
	for book: String in ["palace","capital","frontier","river"]:
		if not state.missions.get("original_" + book,false): continue
		var previous: Dictionary = of.read(book + "_legacy")
		earlier.append(previous)
		var act_id: int = previous.act.id
		acts[act_id-1] = previous.act
		var parts: Array = []
		for r: Dictionary in rows:
			if int(r.act) != act_id: parts.append(r)
			elif r.id == previous.first:
				# Qing's optional report used to be in Act III. A playthrough
				# crossing into the new capital must see it exactly once.
				if book == "capital" and not state.missions.get("original_frontier", false):
					parts.append(previous.prelude)
				if book == "palace" and not state.missions.get("original_capital",false):
					parts.append_array(previous.returns)
				for saved_row: Dictionary in previous.rows:
					if book == "capital" and saved_row.id in ["witnesses","receipts"] and not state.missions.get("original_palace", false): continue
					if saved_row.id == "string" and not state.missions.get("original_capital", false): continue
					parts.append(saved_row)
		rows = parts
		for key: String in previous.talks: story.talks[key] = previous.talks[key]
		_ways.merge(previous.get("options", {}), true)
	# An old Lingzhou case can still precede the new crossbow lesson.
	# Keep Qing's original introduction, but teach the new range.
	if state.missions.get("original_river",false) and not state.missions.get("original_frontier",false):
		var master: Dictionary = shared.qing.duplicate(true)
		for node: String in ["first","simple","carpenter","nail","people"]:
			if story.talks.qing.nodes.has(node): master.nodes[node] = story.talks.qing.nodes[node]
		master.nodes.first.when = ["!qing.met","!doing butts"]
		master.open.erase("passing")
		story.talks.qing = master
	if not state.missions.get("original_capital", false):
		# The city versions of these three people have their own
		# introductions. Bring only their new return conversations forward.
		for id: String in ["qing", "su", "yun"]:
			var prior: Dictionary = story.talks[id]
			var current: Dictionary = shared[id]
			if is_same(prior, current): continue
			if id == "yun": prior.open.erase("ship")
			for node: String in current.nodes:
				if node.begins_with("return_") or (id == "su" and node in ["reunion", "back_friend", "hand", "back_late"]):
					prior.nodes[node] = current.nodes[node]
			var head: Array = current.open.filter(func(key: String) -> bool: return key.begins_with("return_"))
			prior.open = head + prior.open
	if not state.missions.get("original_palace", false):
		# Someone who met Su in an earlier version can come back to the
		# new finale. Only add her new conversations to that old history.
		for id: String in ["su", "tian", "lan", "zhou", "novice", "pike"]:
			var prior: Dictionary = story.talks[id]
			var current: Dictionary = shared[id]
			if is_same(prior, current): continue
			for node: String in current.nodes:
				if node.begins_with("winter_"): prior.nodes[node] = current.nodes[node]
			var head: Array = current.open.filter(func(key: String) -> bool: return key.begins_with("winter_"))
			prior.open = head + prior.open
	if state.missions.get("original_levy",false) or state.missions.get("before_field_ride",false):
		var saved: Dictionary = of.read("ford_legacy")
		# A separate list keeps numerical step indices stable, even across
		# a second save and reload. New games always use the current order.
		var later: Array = rows.filter(func(m: Dictionary)->bool: return m.act > 1 and m.id != "barrow")
		acts[0] = saved.act
		rows = saved.first + [saved.barrow,saved.camp] + later
		_ways["thunder/stop"] = saved.options
	for r: Dictionary in rows: _by[r.id] = r
	# Reconnect the next chapter across the boundary of a migrated save.
	# A running case always keeps its own step numbers.
	if state.missions.get("original_frontier",false):
		_by.only_door.then[-1] = "begin border_road"
	elif state.missions.get("original_river",false):
		_by.only_door.then[-1] = "begin butts"
	_by.steward.then[-1] = "begin empty_granary" if state.missions.get("original_palace",false) else "begin cold_tea"
	_by.nine_letters.then[-1] = "begin river_road" if state.missions.get("original_capital", false) else "begin string"
	# Each read owns its rows. Only the older campaign keeps Cloud as a
	# side mission, without sending the player back to the siege.
	if state.missions.get("before_roll_call", false): rows.erase(_by.roll_call)
	if state.missions.get("before_field_ride", false):
		for id in ["red_thread", "open_hand"]: rows.erase(_by[id])
		var ride: Dictionary = _by.first_horse
		ride.side = true
		ride.act = 2
		ride.needs = ["mission barrow","!lan.dead"]
		ride.then.erase("begin red_thread")


## Acquiring an item early cannot bypass a first lesson. A campaign
## saved past the old sequence retains its equipment and routes.
func needs_lesson(item: String) -> String:
	if item == "crossbow":
		if state.missions.get("original_frontier", false) or act() == 0 or act() > 3 or done("butts") or state.know("qing.line"): return ""
		return "Wu Qing teaches the crossbow in Sixty Paces at the start of Act III."
	if item in ["spear", "sword"]:
		if state.missions.get("original_frontier", false) or act() == 0 or act() > 3 or doing("borrowed_steel") or done("borrowed_steel") or state.know("school.caught"): return ""
		return "Sergeant Hu and Corporal Song teach you to disarm and fight with a spear or sword in Act III."
	if state.missions.get("original_river",false) or int(state.missions.get("act",1)) > 2: return ""
	match item:
		"watchman", "servant", "monk":
			if not (doing("borrowed_coat") or done("borrowed_coat")): return "Mei shows you how to pass for a guard in A Coat Cut for Bao."
		"hook":
			if not (doing("back_way") or done("back_way")): return "Hong gives you a climbing hook after Before His Feet Set."
		"lock":
			if not (state.know("line.lock") or done("back_way")): return "Learn to pick a lock on the teahouse roof in The Clerk’s Hiding Place."
	return ""


func row(id: String) -> Dictionary:
	return _by.get(id, {})


## Is it a mission of the place where he is? The others wait until he is back.
func here(id: String) -> bool:
	return Places.of(_by[id]) == state.place


func done(id: String) -> bool:
	return id in state.missions.done


func doing(id: String) -> bool:
	return state.missions.at.has(id)


func step_of(id: String) -> Dictionary:
	if not doing(id): return {}
	var steps: Array = _by[id].steps
	return steps[clampi(int(state.missions.at[id]), 0, steps.size() - 1)]


## The ways there are to do what this step asks: [{id, name, steps}]. Only for
## those who are to be dealt with. All of them are told from the beginning, with
## what is still wanting for each.
func options(id: String) -> Array:
	if not here(id): return []
	var named: String = "%s/%s" % [id, step_of(id).get("id", "")]
	if _ways.has(named): return _ways[named]
	return _ways.get(step_of(id).get("mark", {}).get("who", ""), []) if step_of(id).get("id", "") in ["decide", "qiao", "lin", "wu", "zhao", "cao"] else []


func two_roads() -> bool:
	return step_of("weather").get("id", "") == "choose" and here("weather") and not state.missions.get("original_palace",false)


func chosen(id: String) -> Dictionary:
	if id == "weather" and two_roads() and not state.missions.get("ways", {}).has("weather"): return {}
	var all := options(id)
	if all.is_empty(): return {}
	var want: String = state.missions.get("ways", {}).get(id, "")
	for o: Dictionary in all: if o.id == want: return o
	# Evidence can suggest a lead. Never replace the player's own choice.
	for o: Dictionary in all:
		if o.has("suggest") and story.holds(o.suggest): return o
	return all[0]


func choose(id: String, way: String) -> void:
	if not state.missions.has("ways"): state.missions.ways = {}
	state.missions.ways[id] = way


## How far along a way he is: the first of its steps that is still to do. One
## with `past` need not be done any more once that holds.
func wanting(o: Dictionary) -> int:
	for i in o.steps.size(): if not story.holds(o.steps[i].done) and not (o.steps[i].has("past") and story.holds(o.steps[i].past)): return i
	return o.steps.size() - 1


## What there is to do at this moment, and where: {text, help, mark, way, n, of}.
## Everything that shows the way asks this and not step_of. Where a step has
## `stand`, that is where it is done from, and he is led there first.
func now(id: String) -> Dictionary:
	if not doing(id): return {}
	if not here(id):
		var there: Dictionary = Places.row(Places.of(_by[id]))
		return {"id": "away", "text": "Travel to %s." % there.name, "help": "Open the map with {map} and press Travel, or set off from a stop.", "mark": {"stop": there.id}}
	var s := step_of(id)
	if frontier:
		if id=="butts": s=frontier.instructions(s)
		elif act()==3 and not state.missions.get("original_frontier",false):
			s=frontier.guide(id,s)
	if capital and int(_by[id].act)==4: s=capital.guide(id,s)
	if winter and int(_by[id].act) == 5: s = winter.guide(id, s)
	if city_lesson and id in ["borrowed_coat","back_way","strings","haws","third_spear"]:
		s = city_lesson.instructions(id, s)
	if id == "first_horse" and s.id == "lan":
		if not story.holds(["near stable_ford 12"]):
			return s.merged({"mark":{"stable":"stable_ford"}},true)
		return s.merged({"text":"Talk to Lan beside the stable rail.","help":"Let Lan catch up. Press {use} when her name appears."},true)
	if id == "mountain_kept" and s.id == "zero" and not story.holds(["near 486 -151 2.1"]):
		return {"id":"firing_line","text":"Find a clear view of the three jars.","help":"Follow the line across the shrine courtyard. Stay on the flat stone.","mark":{"spot":[486,64,-151]},"radius":2.1}
	if id=="first_horse" and s.id=="stable" and not story.holds(["in_saddle"]):
		return s.merged({"help":"Stand by the rail at Lan’s stable. Press {use} when you see the prompt to stable Cloud."},true)
	if id == "roll_call" and s.id == "map":
		return s.merged({"help": preload("res://game/fieldbook.gd").direction(state)},true)
	var o := chosen(id)
	if not o.is_empty():
		var i := wanting(o)
		return o.steps[i].merged({"way": o.name, "n": i + 1, "of": o.steps.size()})
	if s.has("stand") and not story.holds(["vantage %s %s" % [s.stand.perch, s.mark.get("stage", s.mark.get("who", ""))]]): return s.merged({"mark": s.stand}, true)
	return s


## The act the campaign has reached: the highest of a main mission begun.
func act() -> int:
	return int(state.missions.act)


## Missions under way, the one that is followed first, then the main ones.
func under_way() -> Array:
	var out: Array = rows.filter(func(r: Dictionary) -> bool: return doing(r.id))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(a) < _rank(b))
	return out


func _rank(r: Dictionary) -> int:
	return (0 if r.id == state.missions.followed else 1000) + (500 if r.get("side", false) else 0) + rows.find(r)


func followed() -> Dictionary:
	var all := under_way()
	return all[0] if not all.is_empty() else {}


func follow(id: String) -> void:
	state.missions.followed = id


func begin(id: String) -> void:
	var r := row(id)
	if r.is_empty():
		push_error("No mission called " + id)
		return
	if doing(id) or (done(id) and not r.get("again", false)): return
	state.missions.done.erase(id)
	state.missions.at[id] = 0
	if not r.get("side", false):
		state.missions.act = maxi(act(), int(r.act))
		state.missions.followed = id
	elif state.missions.followed == "": state.missions.followed = id
	began.emit(r)
	_enter(r, r.steps[0])


## Where the story goes next. The order of the missions has changed once and may
## again: whoever comes from a save where some were done early, or left out, is
## sent to the first main mission that is still to do.
func lead_on(id: String) -> void:
	var r := row(id)
	if not r.get("side", false) and (done(id) or rows.any(func(o: Dictionary) -> bool: return not o.get("side", false) and int(o.act) < int(r.act) and not done(o.id))):
		var left: Array = rows.filter(func(o: Dictionary) -> bool: return not o.get("side", false) and not done(o.id))
		if left.is_empty(): return
		id = left[0].id
	begin(id)


func _enter(r: Dictionary, s: Dictionary) -> void:
	stepped.emit(r, s)
	# In another place nobody can be put on a stage, and its clock does not run.
	# It begins there when he arrives.
	if not here(r.id):
		if not state.missions.has("waits"): state.missions.waits = {}
		state.missions.waits[r.id] = true
		return
	story.apply(s.get("on", []))
	if capital: capital.entered(r.id, s)
	if winter: winter.entered(r.id, s)


## Missions in whose last step, the getting away, he was caught.
var caught := {}


## He was taken. To wake up far from the guards is not to have got away from
## them: what they have taken again has to be fetched again. Where the work was
## done before, it stays done, but he is told how it went.
func busted() -> void:
	if not state.evidence.is_empty(): state.facts["evidence.held"] = true
	for id: String in state.missions.at.keys():
		var r := row(id)
		var s: Dictionary = r.steps[int(state.missions.at[id])]
		if not s.get("free", false): continue
		if r.get("again", false):
			if state.evidence.is_empty(): state.missions.at.erase(id)
			else:
				state.missions.at[id] = 0
				_enter(r, r.steps[0])
		else: caught[id] = true


## Looks four times a second whether anything has moved on.
func tick(dt: float) -> void:
	_clock -= dt
	if _clock > 0.0: return
	_clock = 0.25
	look()


func look() -> void:
	for id: String in state.missions.get("waits", {}).keys():
		if not here(id): continue
		state.missions.waits.erase(id)
		if doing(id):
			var entered := step_of(id)
			story.apply(entered.get("on", []))
			if capital: capital.entered(id, entered)
			if winter: winter.entered(id, entered)
	for r: Dictionary in rows:
		if not here(r.id): continue
		if not doing(r.id) and (not done(r.id) or r.get("again", false)) and r.has("needs") and story.holds(r.needs): begin(r.id)
	for id: String in state.missions.at.keys():
		# A result may have ended or moved it meanwhile.
		if not doing(id) or not here(id): continue
		var s := step_of(id)
		if s.has("lost") and story.holds(s.lost) and not _met(s): _move(id, s.get("else", []))
		elif _met(s): _move(id, s.get("then", []))


func _met(s: Dictionary) -> bool:
	# Whoever the step is about may be dead. The story does not wait for them.
	if s.has("mark") and s.mark.has("who") and (state.know(s.mark.who + ".dead") or state.fates.get(s.mark.who, "") == "dead"): return true
	if s.has("done"): return story.holds(s.done)
	for way: Array in s.get("any", []):
		if story.holds(way): return true
	return false


func _move(id: String, results: Array) -> void:
	var r := row(id)
	var next := int(state.missions.at[id]) + 1
	# An alternative route is absent, including its prompts and actors.
	# Resolve this before signalling a step or writing a checkpoint.
	while next < r.steps.size() and r.steps[next].has("skip_if") and story.holds(r.steps[next].skip_if):
		next += 1
	# Moved on first, so that a save made by a result holds the new step.
	if next >= r.steps.size():
		state.missions.at.erase(id)
		state.missions.done.append(id)
		if state.missions.followed == id: state.missions.followed = ""
		story.apply(results)
		story.apply(r.get("then", []))
		ended.emit(r)
		return
	state.missions.at[id] = next
	story.apply(results)
	if doing(id) and int(state.missions.at[id]) == next: _enter(r, r.steps[next])


## Jumps to a step by name, for a story that turns back or branches.
func go(id: String, step: String) -> void:
	var steps: Array = _by[id].steps
	for i in steps.size():
		if steps[i].id == step:
			state.missions.at[id] = i
			_enter(_by[id], steps[i])
			return
	push_error("No step %s in %s" % [step, id])


## Words with what is only known now put in for [evidence].
func said(text: String) -> String:
	return text.replace("[evidence]", state.evidence.get("name", "the barracks"))


## What the clock has to do with it: [words, whether it presses], for a mission
## that runs out and for a step that only goes at certain hours.
func clock(id: String) -> Array:
	var out: Array = []
	var left := time_left(id)
	if left >= 0.0: out.append(["Time left: %s" % span(left), left < 12.0])
	var s := now(id)
	# Whoever a step so far has put on a stage may not stay there for ever.
	for i in int(state.missions.at.get(id, -1)) + 1: for l: String in _by[id].steps[i].get("on", []):
		var stay: Array = stays.call(l.substr(6)) if l.begins_with("scene ") and stays.is_valid() else []
		if not stay.is_empty(): out.append(["%s %d:%02d" % [stay[0], int(stay[1]) / 60, int(stay[1]) % 60], stay[1] < 60.0])
	if s.has("open"):
		var from: float = s.open[0]
		var to: float = s.open[1]
		var words := "%s to %s" % [_hour(from), _hour(to)]
		out.append(["Possible now, until %s" % _hour(to), false] if state.between(state.hour, from, to) else ["Only from %s: in %s" % [words, span(state.until(from))], false])
	return out


## So many hours before it opens he is led there already, to be in time.
const EARLY := 1.5


## Hours until what is to be done now can be done, or 0 if it can be.
func opens_in(id: String) -> float:
	var s := now(id)
	if not s.has("open") or state.between(state.hour, s.open[0], s.open[1]): return 0.0
	return state.until(s.open[0])


## Not now, and not soon: then nothing on the screen leads there.
func shut(id: String) -> bool:
	return opens_in(id) > EARLY


## Hours until it is too late, or -1 if there is no hurry.
func time_left(id: String) -> float:
	var end: String = row(id).get("limit", "")
	if end == "" or not doing(id): return -1.0
	for l: Array in state.later:
		if l[1] == end: return maxf(0.0, float(l[0]) - state.day * 24.0 - state.hour)
	return -1.0


static func span(hours: float) -> String:
	# A deadline minus the current time can fall a few ulps below a whole hour.
	hours = snappedf(hours, 0.0000001)
	if hours < 1.0: return "%d min" % maxi(1, int(hours * 60.0))
	if hours < 24.0: return "%d h" % int(hours)
	return "%d d %d h" % [int(hours / 24.0), int(fmod(hours, 24.0))]


static func _hour(h: float) -> String:
	var minutes := roundi(h * 60.0)
	return "%d:%02d" % [minutes / 60, minutes % 60]


## After loading: whoever the steps so far have put on a stage, or set walking,
## and no step has sent home since.
func resume() -> void:
	# Older saves used unrelated street activity for the gate. Keep the
	# furthest checkpoint reached without granting credit for later work.
	var market: String = step_of("barrow").get("id","")
	if market in ["listen","ma"]: state.facts["market.hidden"] = true
	if market == "ma":
		state.facts["market.heard"] = true
		if not "market_queue" in state.heard: state.heard.append("market_queue")
	# Before the radio scene, step 1 already meant the final choice.
	if int(state.missions.at.get("weather", -1)) == 1 and not state.know("storm.listen"):
		go("weather", "choose")
	# An older save may say only what comes next.
	if state.missions.has("next"):
		var next: String = state.missions.next
		state.missions.erase("next")
		lead_on(next)
	for id: String in state.missions.at:
		if not here(id): continue
		var standing: Array = []
		var steps: Array = _by[id].steps
		for i in int(state.missions.at[id]) + 1:
			var lines: Array = steps[i].get("on", []) + (steps[i].get("then", []) if i < int(state.missions.at[id]) else [])
			for line: String in lines:
				var w := line.split(" ")
				if w[0] in ["scene", "lead", "with"]: standing.append(line)
				elif w[0] in ["strike", "home"]: standing = standing.filter(func(l: String) -> bool: return l.split(" ")[1] != w[1])
		for line: String in standing:
			var who: String = line.split(" ")[1]
			if not state.know(who + ".over") and not (line.begins_with("lead ") and state.know(who + ".led") and _past(id, line)): story.apply([line])


## Whether the step that gave this line is behind.
func _past(id: String, line: String) -> bool:
	return not line in step_of(id).get("on", [])
