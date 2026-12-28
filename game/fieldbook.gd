extends RefCounted
## Tang's field notes are a reference. Reading a later lesson never
## grants the move or its equipment. The mission remains the authority.
const Controls := preload("res://game/controls.gd")
const GROUPS := ["Basics","Field","Fighting","Weapons","Travel","Training"]
const PAGE := 5
const INTRO := ["ford.chart", "ford.orders", "ford.paper", "ford.map"]
const LEAVES := [0, 1, 4, PAGE]
var game: Node3D
var all: Array
var by := {}
var last := ""


func _init(of: Node3D) -> void:
	game = of
	all = game.story.read("fieldbook")
	for r: Dictionary in all:
		by[r.id] = r


func learning_book() -> bool:
	return game.missions.step_of("roll_call").get("id","") == "map"


static func position(state: RefCounted) -> int:
	if state.know("ford.map"): return 4
	for i in INTRO.size():
		if not state.know(INTRO[i]): return i
	return 4


## The player may close the book, save or come back between pages.
## Count pages that were actually opened, regardless of the input device.
func view(leaf: int) -> void:
	if leaf == 0:
		game.state.facts["did.map"] = true
		game.lessons.did("map")
	elif leaf == 1: game.lessons.did("missions")
	elif leaf == PAGE: game.lessons.did("manual")
	if not learning_book(): return
	var n := position(game.state)
	if n >= LEAVES.size() or leaf != LEAVES[n]: return
	if leaf == 4 and "team_list" not in game.state.papers: return
	game.state.facts[INTRO[n]] = true
	game.cues.play("choose")


static func direction(state: RefCounted, inside := false) -> String:
	var pad := Controls.pad
	match position(state):
		0: return "Select Map. Find the farmhouse on the river bend." if inside else "Open {map} and find the Tians’ farm. The arrow is you."
		1: return "Select Missions to see your next task." if pad else "Press {missions} for Missions. Your current task is at the top."
		2:
			if not inside: return "Open Missions, then turn to Papers for your convoy card." if pad else "Press {missions} and select Papers. Find the convoy card."
			return "Turn to Papers with RB. Find the convoy card." if pad else "Click Papers or turn the pages with E. Find the convoy card."
		3: return "Turn to Lessons. You can look up any control here." if pad else "Press {manual} for Lessons. You can look up any control here."
		_: return "Close with B. Look for the tax receipt by the window." if pad else "Close with Escape. Look for the tax receipt by the window."


func rank(r: Dictionary) -> String:
	if game.sparring: return "Practice"
	if r.has("earned") and game.state.know(r.earned): return "Learned"
	var id: String = r.mission
	if game.missions.done(id): return "Reviewed" if game.state.know("read." + r.id) else "Past lesson"
	if game.missions.doing(id):
		if game.missions.step_of(id).id in r.get("steps", []): return "In progress"
		return "Available"
	var row: Dictionary = game.missions.row(id)
	return "Reference" if row.is_empty() else "Act %d" % int(row.act)


func focus() -> String:
	if learning_book(): return "notes"
	if game.sparring: return "rhythm"
	var id: String = game.missions.followed().get("id","")
	if id != "" and game.missions.doing(id):
		if id == "strings" and game.missions.step_of(id).id=="buy": return "account"
		if id == "third_spear" and game.missions.step_of(id).id=="roll": return "gate"
		for r: Dictionary in all:
			if r.mission == id and game.missions.step_of(id).id in r.get("steps",[]): return r.id
	if last != "": return last
	return "foot"


func chapters(section: int, query: String) -> Array:
	var out := []
	var needle := query.strip_edges().to_lower()
	for r: Dictionary in all:
		if needle == "":
			if r.group != GROUPS[section]: continue
		else:
			var line: String = " ".join([r.title, r.lead, r.where, r.tip, " ".join(r.lines), r.get("tags","")])
			if not needle in line.to_lower(): continue
		out.append(r)
	return out
