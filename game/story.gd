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
## Results:
##   fact x, unfact x, give coin 3, take coin 3, clothes monk, trust South Ward -1,
##   fate shen exposed, paper tax_roll, note Some words, cue coin, hours 2, do name

signal noted(text: String)
signal fated(noble: String, how: String)
signal deed(name: String)

const FOLDER := "res://game/story/"

var state: RefCounted
var calm := true
var court: Array = []
var folk: Array = []
var papers: Dictionary = {}
var talks: Dictionary = {}
var gossip: Array = []
var goods: Dictionary = {}
var opening: Array = []
var epilogue: Array = []


func _init() -> void:
	court = read("court")
	folk = read("folk")
	for p: Dictionary in read("papers"): papers[p.id] = p
	talks = read("talks")
	gossip = read("gossip")
	goods = read("goods")
	opening = read("opening")
	epilogue = read("epilogue")


static func read(file: String) -> Variant:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + file + ".json"))
	assert(got != null, "Cannot read " + file)
	return got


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
			"cue", "do": deed.emit(line)
			_: push_error("Unknown result: " + line)


## A paper is read for the first time.
func learn(id: String) -> void:
	if id in state.papers: return
	state.papers.append(id)
	apply(papers[id].get("gives", []))


## What the dossier may say about someone by now.
func known(noble_id: String) -> Array:
	return noble(noble_id).lines.filter(func(l: Dictionary) -> bool: return holds(l.when))


## Ways to deal with someone, as far as the player has worked them out.
func ways(noble_id: String) -> Array:
	return noble(noble_id).ways.filter(func(l: Dictionary) -> bool: return holds(l.when))
