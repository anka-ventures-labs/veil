extends "res://tests/game_lab.gd"
## The cards that say who somebody is (ui/intro.gd): each once, at the right
## face, beside it and not on it, in a scene and in a talk, and kept in a save.
##   sh tests/check.sh cards
const Saves := preload("res://game/saves.gd")
const FIRST := {"storm": ["Danny Owens", "Vega", "Eli Tang", "Captain Dolan", "Pike"], "found": ["Tian Lan", "Old Tian"], "wake": ["Auntie Zhou"]}
var card: Control


func play() -> void:
	card = game.ui.intro
	_book()
	await fresh()
	for shape: Array in [["16:9", 1440., false], ["ultrawide", 1935., false], ["a phone", 1753., true]]: await _opening(shape)
	await _talks()
	await _saves()


func _book() -> void:
	part("The book")
	var cards: Dictionary = game.Story.read("cards")
	var bad := []
	for name_: String in cards:
		var c: Dictionary = cards[name_]
		if str(c.get("role", "")).strip_edges() == "" and not c.has("age") or c.has("age") and (int(c.age) < 1 or int(c.age) > 110): bad.append(name_)
	check(bad.is_empty(), "every card says something", bad)
	check(card.FIRST.all(func(n: String) -> bool: return cards.has(n)), "all eight of the opening have one")
	var shown := _names()
	var nobody := cards.keys().filter(func(n: String) -> bool: return not shown.has(n.to_lower()))
	check(nobody.is_empty(), "every card belongs to a name the game shows", nobody)
	# Whoever is in a scene under a name of their own, not as "A soldier" or "The foreman".
	var without := {}
	for n: String in shown:
		var said: String = shown[n]
		if cards.has(card.ALSO.get(said, said)) or said == "" or said[0] == said[0].to_lower() or said.get_slice(" ", 0) in ["A", "An", "The", "One", "Toll", "Archer", "Townsfolk"] or "’s " in said or "'s " in said or "Radio" in said: continue
		if cards.keys().any(func(c: String) -> bool: return c.to_lower() == n): continue
		without[said] = true
	print("  named, without a card: ", without.keys())


## Every name that can stand on the screen beside somebody, small -> as written:
## the court and the folk of every place, talks, the people of scenes, of what
## happens in the street, and who keeps the stables.
func _names() -> Dictionary:
	var out := {}
	var put := func(n: Variant) -> void:
		var said := str(n).get_slice(",", 0)
		if said != "": out[said.to_lower()] = said
	var folders := ["res://game/story/"]
	for land: String in DirAccess.get_directories_at("res://places"):
		if DirAccess.dir_exists_absolute("res://places/%s/story" % land): folders.append("res://places/%s/story/" % land)
	for folder: String in folders:
		for file: String in ["court", "folk"]:
			for who: Dictionary in _read(folder + file, []): put.call(who.name)
		for talk: Dictionary in _read(folder + "talks", {}).values(): put.call(talk.get("name", ""))
		for file: String in ["cutscenes", "endings"]:
			for scene: Variant in _read(folder + file, {}).values():
				if scene is Dictionary:
					for c: Dictionary in scene.get("cast", {}).values(): put.call(c.get("name", ""))
		for scene: Variant in _read(folder + "scenes", {}).values():
			if scene is Dictionary:
				for a: Dictionary in scene.get("actors", []): put.call(a.get("title", ""))
	_keepers(JSON.parse_string(FileAccess.get_file_as_string("res://game/riding/places.json")), put)
	return out


func _read(path: String, none: Variant) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path + ".json")) if FileAccess.file_exists(path + ".json") else none


func _keepers(row: Variant, put: Callable) -> void:
	if row is Dictionary and row.has("keeper"): put.call(row.keeper.name)
	if row is Dictionary or row is Array:
		for v: Variant in (row.values() if row is Dictionary else row): _keepers(v, put)


## The whole opening, frame by frame, in three shapes of screen.
func _opening(shape: Array) -> void:
	part("The opening, " + shape[0])
	root.size = Vector2i(shape[1], 810)
	await seconds(.05)
	card.Keys.touch = shape[2]
	game.state.introduced = {}
	for id: String in FIRST:
		var seen := []
		var long := {}
		var wrong := {}
		game.open("scene")
		var c: Node3D = game.cinema
		c.play(id)
		var frames := 0
		while c.id == id and frames < 12000:
			var shot: int = c._shot
			await physics_frame
			await process_frame
			frames += 1
			# All have had theirs: the rest of the scene has nothing to show.
			if c.id == id and card.now.is_empty() and card._open.is_empty() and seen.size() == FIRST[id].size():
				c.abort()
				break
			if c.id != id or card.now.is_empty(): continue
			var n: String = card.now.name
			if not n in seen: seen.append(n)
			long[n] = long.get(n, 0) + 1
			var r: Rect2 = card.spot
			# On the very picture of a cut it has not been placed yet.
			if card.now.age > card.LONG - card.OUT or c._shot != shot or card.cut(card._camera()): continue
			if not Rect2(Vector2.ZERO, card.size).has_point(card.face(card.now.person).get_center()): wrong[n + " is not in the picture"] = [card.face(card.now.person), c._shot]
			if not card._room().grow(1.).encloses(r): wrong[n + " leaves the picture"] = [r, c._shot]
			for tag: String in c._cast:
				var f: Rect2 = card.face(c._cast[tag].person)
				if f.size.y > 24. and f.intersects(r.grow(-3.)): wrong["%s lies on the face of %s" % [n, tag]] = [r, f, c._shot]
			for o: Rect2 in game.ui.page.taken(): if o.intersects(r.grow(-3.)): wrong[n + " lies on the words"] = [r, o, c._shot]
		check(seen == FIRST[id], "%s: whom it introduces, in turn" % id, seen)
		check(wrong.is_empty(), "%s: beside them, inside the picture, clear of faces and words" % id, wrong)
		check(long.values().all(func(n: int) -> bool: return n > 100 and n < 175), "%s: long enough to be read" % id, long)
	game.open("scene")
	game.cinema.play("wake")
	var again := false
	for i in 400:
		await physics_frame
		await process_frame
		again = again or not card.now.is_empty()
	check(not again, "and nobody a second time")
	game.cinema.abort()
	game.open("")
	card.Keys.touch = false


func _talks() -> void:
	part("The open game")
	await fresh()
	card.cards = card.cards.duplicate()
	card.cards["Ma Kuan"] = {"age": 51, "role": "Trader"}
	check(card.known("Pike") == false, "a new game knows nobody")
	var who: Node3D = game.court.who("lan")
	game.talk_about("lan", who)
	await seconds(.2)
	check(game.page == "talk" and card.visible and card.now.get("name", "") == "Tian Lan", "the first talk brings her card", card.now.get("name", ""))
	check(card.now.get("line", "").begins_with("26"), "with her age and what she does", card.now.get("line", ""))
	game.speak("")
	await seconds(.1)
	check(card.now.is_empty() and not card.is_processing(), "it goes with the talk and costs nothing after it")
	game.talk_about("lan", who)
	await seconds(.1)
	check(card.now.is_empty(), "the second talk brings none")
	game.speak("")
	# Somebody without a card, and nobody at all.
	game.talk_about("qiao", game.court.who("qiao"))
	await seconds(.1)
	check(card.now.is_empty() and not game.state.introduced.has("Abbess Qiao") or card.cards.has("Abbess Qiao"), "whoever has no card gets none")
	game.speak("")
	game.talk_about("board", null)
	await seconds(.1)
	check(card.now.is_empty(), "nor does the notice board")
	game.speak("")
	check(card.called("Tang") == "Eli Tang" and card.called("A guard") == "", "Tang is Eli, a guard is nobody")


func _saves() -> void:
	part("Saves")
	var kept: Dictionary = game.state.pack()
	check(kept.introduced.has("Tian Lan") and not kept.introduced.has("Pike"), "a save keeps who has been introduced", kept.introduced.keys())
	var old: Dictionary = kept.duplicate(true)
	old.erase("introduced")
	old.facts["trader.receipt"] = true
	var was: RefCounted = game.state
	game.state = game.State.new()
	game.state.unpack(old)
	check(card.known("Pike") and card.known("Auntie Zhou"), "an older save knows the people of the opening")
	check(card.known("Ma Kuan"), "and whoever he had to do with")
	check(card.called("Vega") == "" and not game.state.introduced.has("before"), "so none of them gets a card")
	card.cards["Nobody Yet"] = {"age": 30, "role": "Baker"}
	check(card.called("Nobody Yet") == "Nobody Yet", "but somebody new does")
	game.state = game.State.new()
	game.state.unpack({})
	check(not card.known("Vega"), "and a new game shows them all again")
	game.state = was
