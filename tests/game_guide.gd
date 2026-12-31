extends "res://tests/game_lab.gd"
## What the owner missed when first playing: that a new player is led in, is
## taught each key, always knows what to do and where, and that every button
## does what it does in any such game. With real key presses.

const Controls := preload("res://game/controls.gd")


func play() -> void:
	await _opening()
	await _lessons()
	await _ways()
	await _footpath()
	await _mouse()
	await _hands()
	await _bag()
	await _health()
	await _pages()
	await _papers()


func key(action: String, down := true) -> void:
	var e: InputEvent = Controls.event(Controls.words(action, 0)[0])
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap(action: String) -> void:
	key(action)
	await seconds(0.05)
	key(action, false)
	await seconds(0.05)


func _opening() -> void:
	part("The opening")
	await fresh(6.2)
	game.testing = false
	game.new_campaign("marksman")
	game.testing = true
	var seen: Array = []
	var words := 0
	var long := 0.0
	await until(func() -> bool: return game.page == "scene", 2.0)
	for id: String in ["storm", "found", "wake"]:
		check(game.cinema.id == id, "it begins with %s" % id if id == "storm" else "then %s" % id, game.cinema.id)
		for s: Dictionary in game.cinema.book[id].shots:
			long += game.cinema._length(s)
			words += s.get("says", []).size()
		seen.append(game.cinema._set != null)
		game.cinema.skip()
		check(game.cinema.id == id, "one press does not lose it")
		game.cinema.skip()
		await seconds(0.2)
		if id == "wake":
			check(game.page == "tale" and game.telling.id == "act_1", "then the title of the first Act", [game.page, game.telling])
			game.turn_tale()
			await seconds(0.1)
	check(seen == [true, false, false], "the storm has a set of its own", seen)
	check(long > 75.0 and words >= 18, "%d s are watched and %d lines spoken" % [int(long), words])
	check(game.page == "" and game.missions.doing("warm_room"), "and then the game begins, with a mission")
	check(game.guide.cards.size() > 0 and game.guide.cards[0].kind == "begun", "which is announced")
	check(game.cinema._camera.environment == null and absf(game.world.hour - game.state.hour) < 0.1, "the storm leaves no weather behind")


func _lessons() -> void:
	part("Lessons")
	var story: RefCounted = game.story
	var bad: Array = []
	for r: Dictionary in game.lessons.rows:
		for m: RegExMatch in RegEx.create_from_string("\\{(\\w+)\\}").search_all(r.text):
			if not Controls.ACTIONS.has(m.get_string(1)): bad.append("%s asks for %s" % [r.id, m.get_string(1)])
		if not r.has("done") and not r.has("secs"): bad.append(r.id + " never ends")
	for row: Dictionary in game.missions.rows: for s: Dictionary in row.steps:
		for m: RegExMatch in RegEx.create_from_string("\\{(\\w+)\\}").search_all(s.get("help", "")):
			if not Controls.ACTIONS.has(m.get_string(1)): bad.append("%s asks for %s" % [row.id, m.get_string(1)])
	check(bad.is_empty(), "every key that is taught exists", bad)
	await fresh(7.0)
	game.missions.begin("warm_room")
	var p: Node3D = game.player
	await seconds(0.6)
	check(game.lessons.row.get("id", "") == "look", "first to look", game.lessons.row)
	for i in 60:
		p.yaw += 0.03
		await physics_frame
	await until(func() -> bool: return game.lessons.row.get("id", "") == "walk", 5.0)
	check(game.lessons.knows("look") and game.lessons.row.get("id", "") == "walk", "having looked, to walk", game.lessons.row.get("id"))
	await put(game.spot("farm_yard", [0, 0, 4]))
	p.wish = Vector2(0, -1)
	await seconds(2.5)
	p.wish = Vector2.ZERO
	check(game.lessons.knows("walk"), "having walked, on")
	game.settings.change("lessons", false)
	await seconds(1.0)
	check(game.lessons.row.is_empty(), "and it can be turned off")
	game.settings.change("lessons", true)


func _ways() -> void:
	part("What to do and where")
	await fresh(10.0)
	var bad: Array = []
	var n := 0
	var all: Array = game.missions.rows.duplicate()
	all = all.filter(func(r: Dictionary) -> bool: return land_of(r) == "") + all.filter(func(r: Dictionary) -> bool: return land_of(r) != "")
	for row: Dictionary in all:
		if land != land_of(row):
			land = land_of(row)
			await fresh(10.0)
		if row.why.length() < 30: bad.append(row.id + " is not explained")
		for i in row.steps.size():
			var s: Dictionary = row.steps[i]
			if not s.has("mark") or s.mark.has("stage") or s.mark.has("evidence"): continue
			if s.mark.has("horse") or s.mark.has("who") and (game.court.who(s.mark.who) == null or game.court.who(s.mark.who).gone_away): continue
			game.state.missions.at = {row.id: i}
			game.state.missions.followed = row.id
			game.state.tracked = ""
			# Outside its hours nothing leads there: game_hours.gd.
			game.state.hour = float(s.open[0]) + 0.3 if s.has("open") else 10.0
			game.court.settle()
			var roads: Array = [""]
			if game.missions.two_roads():
				# The two destinations are available on foot. No route
				# should be selected until the player has chosen one.
				check(game.guide.target().is_empty(),"neither ending is preferred")
				roads = ["home","stay"]
			for way: String in roads:
				if way != "": game.missions.choose(row.id, way)
				n += 1
				if game.guide.target().is_empty():
					bad.append("%s %s has no mark" % [row.id, s.id])
					continue
				await put(game.ways.nearest(Vector3(30, 0, 0)) if row.act > 1 else game.ways.nearest(game.spot("farm_yard", [0, 0, 4])))
				game.guide.look()
				if game.guide.metres > 6.0 and game.guide.route.is_empty(): bad.append("%s %s: no way there" % [row.id, s.id])
			if roads.size()>1: game.state.missions.ways.erase("weather")
	check(bad.is_empty(), "%d routes have a mark and a way to it" % n, bad)
	land = ""
	await fresh(10.0)
	game.state.missions.at = {}
	game.guide.pin(60.0, 2.0)
	check(game.guide.target().get("kind", "") == "pin" and game.guide.route.size() > 1, "a point on the map can be set")
	game.guide.pin(61.0, 3.0)
	check(game.state.tracked == "", "and taken away")


## With nothing but the line on the map and the arrows on the ground.
func _footpath() -> void:
	part("The path up the mountain")
	await fresh(9.0)
	game.state.missions.at = {}
	game.missions.begin("mountain_kept")
	await put(game.ways.nearest(game.spot("farm_yard", [0, 0, 4])))
	await seconds(1.5)
	var p: Node3D = game.player
	var from: float = game.guide.metres
	check(from > 40.0 and game.guide.route.size() > 2, "there is a line to follow", int(from))
	await seconds(0.3)
	check(game.trail._marks.multimesh.visible_instance_count > 8, "and arrows on the ground", game.trail._marks.multimesh.visible_instance_count)
	var stuck := 0
	for i in 400:
		var way: PackedVector3Array = game.guide.route
		if not game.missions.step_of("mountain_kept").id == "climb": break
		# Walks to where the arrows point, some four metres on.
		var to := Vector3.INF
		for k in range(1, way.size()):
			to = way[k]
			if Vector2(to.x - p.global_position.x, to.z - p.global_position.z).length() > 3.0: break
		if to == Vector3.INF: break
		var was: Vector3 = p.global_position
		p.yaw = atan2(-(to.x - was.x), -(to.z - was.z))
		p.wish = Vector2(0, -1)
		p.want_run = true
		await seconds(0.5)
		if p.global_position.distance_to(was) < 0.2:
			stuck += 1
			p.jump()
	p.wish = Vector2.ZERO
	check(game.missions.step_of("mountain_kept").id != "climb", "following them leads to the shrine", "%d m of %d left, stuck %d times" % [int(game.guide.metres), int(from), stuck])


func _mouse() -> void:
	part("The mouse and the scope")
	await fresh(10.0, "field")
	await put(game.marks.of("start")[0].at)
	var p: Node3D = game.player
	p.puppet = false
	game.open("")
	await tap("fire")
	check(not p.armed and game.state.tally.shots == 0, "left with empty hands neither draws nor fires")
	key("aim")
	await seconds(1.2)
	check(p.armed and p.scoped and game.state.tally.shots == 0, "right aims, and does not fire")
	await create_timer(0.3).timeout
	key("aim", false)
	await seconds(0.1)
	check(not p.scoped, "let go after holding, it comes down")
	await tap("aim")
	await seconds(0.5)
	check(p.scoped, "tapped, it stays up")
	await tap("aim")
	check(not p.scoped and game.state.tally.shots == 0, "until tapped again")
	var seen: Array = []
	for i in 3:
		await tap("scope")
		seen.append([p.scoped, roundi(game.rifle.power())])
		await seconds(0.3)
	check(seen == [[true, 6], [true, 12], [true, 20]], "Enter goes through three levels of the scope", seen)
	await seconds(0.6)
	key("fire")
	await seconds(0.1)
	key("fire", false)
	check(game.state.tally.shots == 1, "left fires", game.state.tally.shots)
	await seconds(2.5)
	await tap("scope")
	check(not p.scoped, "and Enter once more puts it down")
	var twice: Array = []
	for a: String in Controls.ACTIONS: for b: String in Controls.ACTIONS:
		if a < b and not [a, b] in Controls.APART and not [b, a] in Controls.APART:
			for d in 2: for w: String in Controls.words(a, d): if w in Controls.words(b, d): twice.append([a, b, w])
	check(twice.is_empty(), "no key does two things at once", twice)
	var shown: Array = []
	for g: Array in Controls.GROUPS: shown.append_array(g[1])
	# The arrow keys stand in the head of the page, with the mouse.
	shown.append_array(["look_left", "look_right", "look_up", "look_down"])
	check(Controls.ACTIONS.keys().all(func(a: String) -> bool: return a in shown), "and every one is on the page of controls", Controls.ACTIONS.keys().filter(func(a: String) -> bool: return not a in shown))


func _hands() -> void:
	part("The weapon wheel")
	var p: Node3D = game.player
	await tap("slot3")
	await seconds(1.0)
	check(p.armed and game.in_hand() == "pistol", "3 takes the pistol", game.in_hand())
	await tap("slot1")
	check(game.in_hand() == "", "1 empties the hands")
	key("wheel")
	await seconds(0.1)
	check(game.wheel_up, "Tab opens it")
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(60, 60)
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	await seconds(0.05)
	check(game.wheel_choice() == 3, "the mouse points at the rifle", game.wheel_choice())
	key("wheel", false)
	await seconds(1.0)
	check(not game.wheel_up and game.in_hand() == "rifle", "and letting go takes it", game.in_hand())
	await tap("slot8")
	await seconds(0.3)
	var had: int = game.state.bag.stone
	key("fire")
	await seconds(0.3)
	check(game.throwing.aiming, "with a stone in the hand, left aims it")
	key("fire", false)
	await seconds(0.1)
	check(game.state.bag.stone == had - 1, "and throws it")
	await tap("zoom_out")
	check(game.in_hand() == "cracker", "the mouse wheel goes on to the next thing", game.in_hand())
	await tap("slot1")


func _bag() -> void:
	part("The inventory")
	await fresh(10.0)
	game.player.puppet = false
	game.state.clothes.append("servant")
	await tap("bag")
	var bag: Control = game.ui.bag
	check(game.page == "bag" and bag.visible, "I opens it")
	var names: Array = bag.things().map(func(t: Dictionary) -> String: return t.name)
	check(names.size() >= 12 and names.has("Rifle") and names.has("Medicine") and names.has("Servant's clothes"), "%d things in it" % names.size(), names)
	check(bag.things().all(func(t: Dictionary) -> bool: return t.line.length() > 10), "each is explained")
	bag.turn_leaf(3)
	bag.at = bag.things().map(func(t: Dictionary) -> String: return t.name).find("Servant's clothes")
	bag.choose()
	check(game.page == "bag" and game.state.worn=="townsman" and bag.things()[bag.at].off, "the bag waits for Mei’s lesson")
	game.state.missions.done.append("borrowed_coat")
	bag.choose()
	await seconds(3.5)
	check(game.state.worn == "servant" and game.page == "", "clothes are changed from it", game.state.worn)
	await tap("craft")
	check(bag.leaf == 4, "B opens crafting")
	bag.at = 0
	var had: int = game.state.bag.rounds
	bag.choose()
	check(game.state.bag.rounds == had + 5 and game.page == "craft", "and things are made there")
	await tap("bag")
	check(game.page == "bag" and bag.leaf == 0, "I switches to all items while crafting")
	await tap("bag")
	check(game.page == "", "and closed again")


func _health() -> void:
	part("Health")
	await empty_streets()
	game.state.health = 30.0
	game._hurt_at = game.state.elapsed
	await seconds(2.0)
	check(game.state.health == 30.0, "just hurt, nothing mends")
	await seconds(10.0)
	check(game.state.health > 40.0 and game.state.health < 100.0, "left alone, it comes back", game.state.health)
	await seconds(12.0)
	check(game.state.health == 100.0, "to two thirds", game.state.health)
	await tap("heal")
	await seconds(2.2)
	check(game.state.health == game.State.FULL and not game.state.has("medicine"), "medicine does the rest", game.state.health)
	game.player.puppet = true


## Every paper is a thing of its own, and Eli's words are not on it.
func _papers() -> void:
	part("Papers")
	const Artifact := preload("res://ui/artifact.gd")
	var page: Control = game.ui.page
	var bad: Array = []
	var kinds := {}
	for id: String in game.story.papers:
		var doc: Dictionary = game.story.papers[id]
		var v := Artifact.view(doc)
		kinds[v.kind] = true
		if not (doc.has("kind") or Artifact.GUESS.has(id)): bad.append(id + " has no kind")
		if doc.has("kind") and not (Artifact.KINDS.has(doc.kind) or Artifact.ALSO.has(doc.kind)): bad.append("%s is a %s" % [id, doc.kind])
		if doc.get("visual", "") != "" and v.visual == "": bad.append("%s shows %s" % [id, doc.visual])
		if doc.get("seal", "") is String and doc.get("seal", "") != "" and v.seal != doc.seal: bad.append("%s is sealed %s" % [id, doc.seal])
		if v.text == "" and v.rows.is_empty() and v.visual == "": bad.append(id + " is blank")
		if v.text.contains("What this proves") or v.text.contains("Note (Eli)"): bad.append(id + " has Eli's words on it")
		for r: Variant in v.rows:
			var cells: Array = r.get("cells", []) if r is Dictionary else (r if r is Array else [r])
			if not v.columns.is_empty() and cells.size() != v.columns.size(): bad.append("%s: %d cells under %d heads" % [id, cells.size(), v.columns.size()])
		game.reading = id
		game.open("read")
		await process_frame
		await process_frame
		if not page.art.visible or page.art._v.get("id", "") != id or page.art._card.size.y < 100.0: bad.append(id + " is not drawn")
	check(bad.is_empty(), "%d papers, each drawn as what it is" % game.story.papers.size(), bad)
	check(kinds.size() == Artifact.KINDS.size(), "of all six kinds", kinds.keys())
	var v := Artifact.view({"id": "old", "text": "Kept in a drawer:\n\nTen sacks.\n\nWhat this proves: Two books."})
	check([v.about, v.text, v.eli] == ["Kept in a drawer.", "Ten sacks.", "Two books."], "what Eli thinks and where it lay are apart from the page", v)
	check(Artifact.view({"id": "x", "kind": "note", "text": "a", "eli": "b"}).eli == "b" and Artifact.view({"id": "x", "title": "Notice"}).kind == "edict", "a paper can say what it is, or its title does")
	# Everything that can be on one, and a table longer than the page.
	for id: String in Artifact.VISUALS:
		page.art.show_in(Artifact.view({"id": id, "kind": "diagram", "visual": id, "text": "a"}), Rect2(0, 0, 700, 400))
		await process_frame
	for seal: String in Artifact.SEALS:
		page.art.show_in(Artifact.view({"id": seal, "kind": "contract", "seal": seal, "thumbprint": true, "sign": "a", "burnt": true, "text": "a"}), Rect2(0, 0, 700, 400))
		await process_frame
	var rows: Array = [["a", "1"], {"cells": ["b", "2"], "struck": true, "mark": true}]
	for i in 30: rows.append(["c", "3"])
	page.art.show_in(Artifact.view({"id": "long", "kind": "ledger", "columns": ["A", "B"], "rows": rows}), Rect2(0, 0, 700, 400))
	await process_frame
	check(page.art.most > 0.0 and page.art.scroll(1) and page.art.top > 0.0 and page.art.scroll(-1) and not page.art.scroll(-1), "a long one scrolls and stops at its ends", [page.art.most, page.art.top])
	game.open("")
	check(not page.is_visible_in_tree(), "and it is put away")


func _pages() -> void:
	part("Pages")
	game.player.puppet = false
	await tap("help")
	check(game.page == "controls", "? shows all the controls", game.page)
	game.ui.page.back()
	check(game.page == "", "and goes back to the game")
	await tap("missions")
	check(game.page == "map" and game.ui.book.leaf == 1, "J shows the missions")
	game.open("")
	await tap("map")
	var c: Rect2 = game.ui.book._chart()
	# Measure in metres. At the new street zoom a fixed 40-point offset
	# can snap to the same doorway, inside Guide's arrival radius.
	var book: Control = game.ui.book
	var east: Vector2 = book.middle + Vector2(25, 0)
	var click: Vector2 = book._to(east, c)
	check(c.has_point(click) and not book.panel_at(click), "Waypoint is on exposed ground", click)
	book.click(click)
	book.let_go()
	check(game.state.tracked == "@%.1f,%.1f" % [east.x, east.y], "a click on the map sets the selected waypoint", game.state.tracked)
	book.click(click)
	book.let_go()
	check(game.state.tracked == "", "a second click clears the marker")
	game.open("")
	game.player.puppet = true
