extends RefCounted
## Reads game/story/*.json and answers two questions: does this hold, and what
## happens now. Both are written in the data as short lines of words.
##
## Conditions, all of a list must hold, "!" in front turns one round:
##   shen.ledger            the fact is known
##   hour 19-5              between these hours
##   day 3                  the third day or later
##   fate shen dead         how an office fell vacant: a fate, or `any`, or `living`
##   wears monk             clothes on
##   has coin 3             in the bag
##   trust South Ward 1     at least this
##   paper tax_roll         a paper has been read
##   calm                   nobody is looking for the player
##   mission storm          that mission is done; `doing storm` it is under way
##   act 2                  the second act or later
##   bond lan 3             somebody is at least this fond of the player
##   legend 2               the name the city has for him, 0 to 3
##   near farm_well 4       the player is within so many metres of a place
##   above roof_deck_1 4    the same, and he stands high over it, on a roof or a tower
##   aboard ship_7          he stands on that ship, or on whatever floats there
##   armed, scoped, alone, home   what the player is about; `alone`: nobody within 25 m
##   built                  he has a hideout in this place
##   down levy.captain      somebody on a stage is out or dead; see scenes.gd
## Results:
##   fact x, unfact x, give coin 3, take coin 3, clothes monk, trust South Ward -1,
##   fate shen exposed, paper tax_roll, note Some words, cue coin, hours 2, do name,
##   begin storm, bond lan 1, fear 5, known 5 (hundredths), wear townsman,
##   fame 2                 the city has at least this name for him
##   in 48 fate qiao taken  the rest of the line happens so many hours from now
##   once x: result         only the first time
##   if x: result           only if the one word, or !word, holds at that moment
##   scene, strike, with, lead, home, tell   see scenes.gd and main.gd

signal noted(text: String)
signal fated(noble: String, how: String)
signal deed(name: String)
signal grew(who: String, by: int)

const FOLDER := "res://game/story/"
const Places := preload("res://places/places.gd")

var state: RefCounted
var calm := true
var court: Array = []
var folk: Array = []
## Journal entries persist when their actors are in another province.
var people: Dictionary = {}
var papers: Dictionary = {}
var talks: Dictionary = {}
var gossip: Array = []
var goods: Dictionary = {}
var epilogue: Array = []
var tales: Dictionary = {}
var questions: Array = []
## Set by main.gd: answers what only the living game knows.
var ask: Callable
var missions: RefCounted
var legend: RefCounted


func _init() -> void:
	court = read("court")
	folk = read("folk")
	for person: Dictionary in folk: people[person.id] = person
	for p: Dictionary in read("papers"): papers[p.id] = p
	talks = read("talks")
	gossip = read("gossip")
	goods = read("goods")
	epilogue = read("epilogue")
	tales = read("tales")
	questions = read("questions")
	for id: String in Places.all():
		var more: Variant = Places.brings(id, "talks")
		if more: talks.merge(more)
		var local: Variant = Places.brings(id, "folk")
		if local: for person: Dictionary in local: people[person.id] = person


static func read(file: String) -> Variant:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + file + ".json"))
	assert(got != null, "Cannot read " + file)
	return got


## Who and what the place he is in brings with it, beside those of the first.
func settle() -> void:
	var people: Variant = Places.brings(state.place, "folk")
	# Whoever is at home in two places has a row in each. The one here counts.
	if people: folk = folk.filter(func(p: Dictionary) -> bool: return not people.any(func(o: Dictionary) -> bool: return o.id == p.id)) + people
	var words: Variant = Places.brings(state.place, "gossip")
	if words: gossip = gossip + words


## Of such a list, those who or which are where he is now.
func here(list: Array) -> Array:
	return list.filter(func(row: Dictionary) -> bool: return Places.of(row) == state.place)


func noble(id: String) -> Dictionary:
	for n: Dictionary in court:
		if n.id == id: return n
	return {}


func holds(list: Array) -> bool:
	for line: String in list:
		var no := line.begins_with("!")
		if _one(line.substr(1) if no else line) == no: return false
	return true


func _one(line: String) -> bool:
	var w := line.split(" ")
	match w[0]:
		"hour":
			var h := w[1].split("-")
			return state.between(state.hour, h[0].to_float(), h[1].to_float())
		"day": return state.day >= w[1].to_int()
		"fate":
			var how: String = state.fates.get(w[1], "")
			if w[2] == "any": return how != ""
			if w[2] == "living": return how != "" and how != "dead"
			return how == w[2]
		"wears": return state.worn == w[1]
		"has": return state.has(w[1], w[2].to_int() if w.size() > 2 else 1)
		"trust": return state.trust.get(" ".join(w.slice(1, -1)), 0) >= w[-1].to_int()
		"paper": return w[1] in state.papers
		"heard": return w[1] in state.heard
		"calm": return calm
		"built": return state.tier > 0
		"mission": return w[1] in state.missions.done
		"doing": return state.missions.at.has(w[1])
		"act": return int(state.missions.act) >= w[1].to_int()
		"bond": return int(state.bonds.get(w[1], 0)) >= w[2].to_int()
		"legend": return int(state.legend.stage) >= w[1].to_int()
		"invite", "in_saddle", "astride", "near", "above", "aboard", "vantage", "out", "carrying", "armed", "scoped", "alone", "home", "indoors", "low", "dark", "blackout": return bool(ask.call(w)) if ask.is_valid() else false
		"down": return state.know(w[1] + ".down")
	return state.know(line)


func apply(list: Array) -> void:
	for line: String in list:
		var w := line.split(" ")
		var rest := line.substr(w[0].length() + 1)
		match w[0]:
			"fact": state.facts[rest] = true
			"unfact": state.facts.erase(rest)
			"give": state.give(w[1], w[2].to_int())
			"take": state.give(w[1], -w[2].to_int())
			"clothes":
				if not w[1] in state.clothes: state.clothes.append(w[1])
			"trust": state.shift_trust(" ".join(w.slice(1, -1)), w[-1].to_int())
			"fate":
				if not state.fates.has(w[1]):
					state.fates[w[1]] = w[2]
					fated.emit(w[1], w[2])
			"paper": learn(w[1])
			"note": noted.emit(rest)
			"hours": state.pass_time(w[1].to_float())
			"health":
				var pct: float = clampf(w[1].to_float() / 100.0, 0.01, 1.0)
				state.health = pct * state.full()
				if pct >= 0.99: state.energy = 100.0
			"armor": state.armor = clampf(state.armor + w[1].to_float(), 0.0, 100.0)
			"begin": missions.lead_on(w[1])
			"bond":
				state.bonds[w[1]] = clampi(int(state.bonds.get(w[1], 0)) + w[2].to_int(), -5, 10)
				grew.emit(w[1], w[2].to_int())
			"fame": legend.at_least(w[1].to_int())
			"fear", "known": legend.add(w[0], w[1].to_float() * 0.01)
			"in": state.later.append([state.day * 24.0 + state.hour + w[1].to_float(), " ".join(w.slice(2))])
			"once":
				var name_ := "once." + w[1].trim_suffix(":")
				if not state.know(name_):
					state.facts[name_] = true
					apply([" ".join(w.slice(2))])
			"if": if holds([w[1].trim_suffix(":")]): apply([" ".join(w.slice(2))])
			"drop": state.later = state.later.filter(func(row: Array) -> bool: return row[1] != rest)
			"cue", "do", "scene", "strike", "with", "lead", "home", "tell", "wear", "until": deed.emit(line)
			_: push_error("Unknown result: " + line)


## What was set to happen by now, in the order it was due.
func run_late() -> void:
	var now: float = state.day * 24.0 + state.hour
	var due: Array = state.later.filter(func(row: Array) -> bool: return row[0] <= now)
	if due.is_empty(): return
	due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for row: Array in due:
		state.later.erase(row)
		apply([row[1]])


## A paper is read for the first time.
func learn(id: String) -> void:
	if id in state.papers: return
	state.papers.append(id)
	apply(papers[id].get("gives", []))


## What somebody who is held from behind says when he is asked. Each line that
## tells something is told once.
func question(who: Node3D) -> Dictionary:
	var kind := "watch" if who.is_in_group("watch") else "folk"
	var fit: Array = []
	for i in questions.size():
		var q: Dictionary = questions[i]
		if q.who != kind or state.know("asked.%d" % i) or not holds(q.when): continue
		fit.append(i)
	if fit.is_empty(): return {"line": "I don't know! I don't know anything, I stand at a door!", "gives": []}
	var n: int = fit[0]
	if not questions[n].gives.is_empty(): state.facts["asked.%d" % n] = true
	return questions[n]


## What the dossier may say about someone by now.
func known(noble_id: String) -> Array:
	return noble(noble_id).lines.filter(func(l: Dictionary) -> bool: return holds(l.when))


## Ways to deal with someone, as far as the player has worked them out.
func ways(noble_id: String) -> Array:
	return noble(noble_id).ways.filter(func(l: Dictionary) -> bool: return holds(l.when))
