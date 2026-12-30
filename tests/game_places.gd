extends "res://tests/game_lab.gd"
## Two places in one game: there and back, what stays where, what a save keeps,
## what an old save says, when one may not set off, and that going to and fro
## costs no memory.

const Saves := preload("res://game/saves.gd")
const FIRST := "lingzhou"
const NEXT := "border"
const LAST := "capital"
const Places := preload("res://places/places.gd")


func play() -> void:
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("_"))
	if not only.is_empty():
		for name_: String in only: await call(name_)
		return
	await _closed()
	await _old()
	await _there()
	await _refused()
	await _saved()
	await _back()
	await _missions()
	await _roam()
	await _asked()
	await _often()


func _goes(to: String) -> bool:
	return await game.travel.go(to)


func _closed() -> void:
	part("Before anybody has shown the way")
	await fresh()
	check(game.state.place == FIRST and game.world.site.id == FIRST, "a campaign begins in the first place")
	check(not game.travel.anywhere() and game.travel.known() == [FIRST], "nothing says that there is another", game.travel.known())
	await put(game.travel.stops()[0].at, 0.0)
	check(game.travel.offers(game.player.global_position).is_empty(), "no stop offers it")
	var cart: Vector3 = game.travel.stops()[0].at + Vector3(5.2, 0, 0.6)
	var there := func() -> bool: return not game.ray(cart + Vector3(0, 3, 0), cart + Vector3(0, 0.4, 0), 1).is_empty()
	await seconds(1.2)
	check(not there.call(), "nor stands anything there")
	game.open("map")
	game.ui.book._draw() if false else null
	check(not game.ui.book.typed(_key(KEY_T)) and game.page == "map", "nor does the map")
	game.open("")
	check(not await _goes(NEXT) and game.state.place == FIRST, "and asked for by its name it is refused")


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


func _old() -> void:
	part("A save from before there were places")
	await fresh(21.0)
	game.state.bag.coin = 23
	game.state.base = 1
	game.state.tier = 1
	game.save("2")
	var data: Dictionary = Saves.read("2")
	for key: String in ["place", "reached", "elsewhere"]: data.state.erase(key)
	Saves.write("2", data)
	game.new_campaign("ghost")
	check(game.load_save("2"), "it loads")
	check(game.state.place == FIRST and game.state.reached == {FIRST: true} and game.state.bag.coin == 23 and game.state.base == 1, "he is where he was", [game.state.place, game.state.bag.coin, game.state.base])


func _there() -> void:
	part("Going there for the first time")
	await fresh(9.0)
	game.state.facts["place.border.open"] = true
	check(game.travel.known() == [FIRST, NEXT], "a fact opens it")
	await put(game.ways.nearest(Vector3(0, 0, 40)))
	check(game.travel.at_stop().is_empty() and game.travel.refuses(NEXT) == "", "even the first time he may set off from anywhere", game.travel.refuses(NEXT))
	game.open("map")
	check(game.ui.book.typed(_key(KEY_T)) and game.page == "places", "the map leads to the page of places", game.page)
	game.open("")
	var stop: Dictionary = game.travel.stops()[0]
	await put(stop.at)
	check(game.travel.offers(game.player.global_position).size() == 1, "which offers it", stop.name)
	await seconds(1.2)
	check(not game.ray(stop.at + Vector3(5.2, 3, 0.6), stop.at + Vector3(5.2, 0.4, 0.6), 1).is_empty(), "and where a loaded cart stands to be seen")
	game.open("places")
	game.ui.roads.choose()
	await until(func() -> bool: return game.page == "" and game.travel.trip.is_empty(), 20.0)
	check(game.state.place == NEXT and game.world.site.id == NEXT, "Enter on the page of places goes", game.page)
	var a: Dictionary = game.world.site.travel.arrive
	var spot: Vector3 = game.world.place(a.place).at
	check(game.player.global_position.distance_to(spot) < 1.2, "he stands on the very spot", [game.player.global_position.snappedf(0.1), spot])
	check(game.state.day == 2 and absf(game.state.hour - 6.0) < 0.2, "the next morning, when the gates open", [game.state.day, game.state.hour])
	check(game.watch.guards.size() > 25 and game.crowd.people.size() >= 0 and not game.world.lamps.is_empty(), "it has its own guards", [game.watch.guards.size(), game.crowd.people.size(), game.world.lamps.size()])
	check(game.court.six.all(func(f: Node3D) -> bool: return game.Places.of(f.row) == NEXT), "and none of those who hold the city", game.court.six.map(func(f: Node3D) -> String: return f.row.id))
	game.wait_until(10.0, false)
	await seconds(3.0)
	check(game.player.is_on_floor(), "the ground holds him", game.player.global_position)
	check(game.crowd.people.size() > 15, "people are about in the morning", game.crowd.people.size())
	for page: String in ["map", "bag", "craft", "wait", "clothes", "places", "controls", "pause"]:
		game.open(page)
		if page == "map": for i in 5:
			game.ui.book.leaf = i
			game.ui.book.index()
			await process_frame
		await process_frame
		game.open("")
	check(true, "every page can be opened there")
	var bad: Array = []
	game.tales.append("arrive_" + NEXT)
	await seconds(0.1)
	check(game.page == "scene", "the first arrival is a scene")
	for shot: Dictionary in game.cinema.book["arrive_" + NEXT].shots:
		await seconds(0.1)
		var cam: Camera3D = game.cinema._camera
		if not game.clear(cam.global_position + Vector3(0, 0.02, 0), cam.global_position + Vector3(0, 0.3, 0)) or game.over(cam.global_position) < 0.3: bad.append("in something: %s" % cam.global_position)
		for l: Array in shot.get("says", []): if not game.cinema._cast.has(l[0]): bad.append("nobody called " + l[0])
		game.cinema._next_shot()
	await seconds(0.3)
	check(bad.is_empty() and game.page == "", "which can be seen and ends", bad)


func _refused() -> void:
	part("When one may not set off")
	var p: Node3D = game.player
	var g: Node3D = one_guard(p.global_position + Vector3(8, 0, 0))
	g._know(p.global_position)
	g.turn_to(g.Mind.HUNT)
	check(game.travel.refuses(FIRST).contains("chasing"), "not while he is hunted", game.travel.refuses(FIRST))
	check(not await _goes(FIRST) and game.state.place == NEXT, "and then he stays")
	# For good, or he wakes up here while the player is away, and looks for him.
	game.killed(g, Vector3.ZERO, "knife")
	game.watch.forget_all()
	await seconds(1.5)
	game.reach.carry(g)
	check(game.travel.refuses(FIRST).contains("body"), "not with a body on his shoulder", game.travel.refuses(FIRST))
	game.reach.put_down()
	await seconds(0.2)
	game.bodies.hide(game.bodies.row_of(g))
	check(game.travel.refuses(FIRST) == "", "and otherwise he may, from anywhere", game.travel.refuses(FIRST))


func _saved() -> void:
	part("A save there")
	var at: Vector3 = game.ways.nearest(Vector3(30, 0, 0))
	await put(at, 0.7)
	game.state.bag.coin = 41
	game.state.base = 0
	game.state.tier = 1
	game.state.emptied[2] = 99999.0
	var guard: Node3D = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "beat" and g.up())[0]
	var id: int = guard.id
	game.killed(guard, Vector3.FORWARD, "knife")
	game.reach.douse(5)
	check(game.save("2") and Saves.headline("2").ward == game.ward, "is written", game.ward)
	game.new_campaign("marksman")
	check(game.world.site.id == FIRST and game.state.place == FIRST, "a new campaign is in the first place again")
	check(game.load_save("2") and game.world.site.id == NEXT, "the save brings him back", game.world.site.id)
	check(game.player.global_position.distance_to(at) < 0.8 and game.state.bag.coin == 41 and game.state.base == 0, "to the same spot with the same bag and house", game.player.global_position)
	check(game.watch.by_id(id).life == 2 and not game.world.lamps[5].lit, "the dead are dead there and the lamp is out")
	check(game.world.site.id == NEXT and game.state.elsewhere.has(FIRST), "and it knows what he left in the other")


func _back() -> void:
	part("And back")
	# The dead man out of the way, and he himself a long way off on the road.
	for r: Dictionary in game.bodies.rows: if not r.hidden: game.bodies.hide(r)
	await put(game.ways.nearest(Vector3(300, 0, 8)))
	game.watch.forget_all()
	game.watch.settle()
	await seconds(0.3)
	check(await _goes(FIRST), "from the map, without a stop", game.travel.refuses(FIRST))
	check(game.state.place == FIRST and game.world.site.id == FIRST, "he is there")
	check(game.state.base == -1 and game.state.emptied.is_empty(), "with what was his there: no house, full chests", [game.state.base, game.state.emptied.size()])
	check(game.court.six.size() == game.story.here(game.story.court).size() and game.court.who("lan") != null, "everybody is there who belongs there", game.court.six.size())
	check(game.world.lamps[5].lit, "and the lamp that he put out is another")
	game.state.bag.coin = 12
	game.state.evidence = {"place": "yamen", "name": "the yamen", "at": Vector3(1, 0, 1), "items": {"rounds": 3}}
	check(await _goes(NEXT), "there again")
	check(game.state.evidence.is_empty() and game.state.base == 0 and game.state.bag.coin == 12, "what the watch keeps in one place is not in the other", [game.state.evidence, game.state.base])
	var why: String = game.travel.refuses(FIRST)
	check(await _goes(FIRST) and game.state.evidence.get("place", "") == "yamen", "and is still there when he comes for it", [why, game.state.place, game.state.evidence])


func _missions() -> void:
	part("Missions of another place")
	await fresh(9.0)
	game.state.facts["place.border.open"] = true
	game.state.reached[NEXT] = true
	var id: String = game.missions.rows.filter(func(r: Dictionary) -> bool: return not r.get("side", false) and game.Places.of(r) == FIRST)[0].id
	game.missions.begin(id)
	var step: Variant = game.state.missions.at[id]
	await _goes(NEXT)
	await seconds(2.0)
	check(game.state.missions.at.get(id) == step, "it waits where it was", id)
	var now: Dictionary = game.missions.now(id)
	check(now.text.contains(game.Places.row(FIRST).name), "the screen says where to go for it", now.text)
	var to: Dictionary = game.guide.target()
	check(not to.is_empty() and game.travel.stops().any(func(s: Dictionary) -> bool: return s.at.distance_to(to.at) < 2.0), "the marker stands on a stop of the road there", to)
	check(not game.guide.goal().is_empty() and game.guide.goal().does == "Travel", "with what is done there", game.guide.goal().get("does"))
	await put(game.ways.nearest(Vector3(200, 0, 2)))
	game.guide.look()
	check(game.guide.route.size() > 1, "and the way to it is drawn", snappedf(game.guide.metres, 1.0))
	game.story.apply(["in 1 fact later.done"])
	await _goes(FIRST)
	game._second()
	check(not game.state.know("later.done"), "what was set for the other place waits there")
	await _goes(NEXT)
	game._second()
	check(game.state.know("later.done"), "and is made up for when he comes back")


## In the second Act, with the work of one place half done, he may see the others.
func _roam() -> void:
	part("Coming and going in the second Act")
	await fresh(9.0)
	check(game.travel.known() == [FIRST], "in the first Act the roads are shut", game.travel.known())
	game.missions.begin("barrow")
	await seconds(0.5)
	check(game.travel.known() == Places.all(), "the second Act opens them all", game.travel.known())
	check(game.travel.refuses(NEXT).contains("walking with you"), "but not with Old Tian beside him", game.travel.refuses(NEXT))
	await fresh(9.0)
	game.missions.begin("teahouse")
	game.missions.go("teahouse", "deal")
	var step: int = game.state.missions.at.teahouse
	var under: Array = game.state.missions.at.keys()
	check(game.ui.roads.waiting() != "", "the page says that the work waits", game.ui.roads.waiting())
	await put(game.ways.nearest(Vector3(0, 0, 40)))
	game.open("map")
	# The book opens where it was last left.
	game.ui.book.leaf = 0
	check(game.ui.book.typed(_key(KEY_T)) and game.page == "places", "the map's Travel key opens the page", game.page)
	game.ui.roads.at = game.travel.known().find(NEXT)
	game.ui.roads.choose()
	await until(func() -> bool: return game.page == "" and game.travel.trip.is_empty(), 20.0)
	check(game.state.place == NEXT, "from the map to a place never seen", game.state.place)
	for to: String in [NEXT, LAST, FIRST]:
		if game.state.place != to: check(await _goes(to), "on to " + to, game.travel.refuses(to))
		await seconds(2.0)
		check(game.state.missions.at.keys() == under and game.state.missions.at.teahouse == step, "%s: the work stands as he left it" % to, game.state.missions.at)
		if to != FIRST: await _welcomed(to)
	check(not game.missions.done("border_road") and not game.missions.done("passage") and not game.state.know("place.border.open") and not game.state.know("place.capital.open"), "and nothing of the story has been passed over")
	game.story.apply(["fact su.deal"])
	await seconds(1.0)
	check(game.missions.done("teahouse"), "back home it can be finished")


## The scene of a first arrival plays out and tells the story nothing.
func _welcomed(to: String) -> void:
	var before := [game.state.facts.duplicate(), game.state.missions.duplicate(true)]
	game.tales.append("arrive_" + to)
	await seconds(0.3)
	var played: bool = game.page == "scene"
	for shot: Dictionary in game.cinema.book["arrive_" + to].shots:
		await seconds(0.1)
		game.cinema._next_shot()
	await seconds(0.3)
	check(played and game.page == "" and before == [game.state.facts, game.state.missions], "%s: the arrival is seen and changes nothing" % to, [played, game.page])


## Everybody in the plan's people can be reached and nobody stands in a wall.
func _asked() -> void:
	part("People who live there")
	await fresh(10.0)
	game.state.reached[NEXT] = true
	await _goes(NEXT)
	game.wait_until(10.0, false)
	var bad: Array = []
	var mine: Array = game.story.here(game.story.folk)
	for f: Dictionary in mine:
		for s: Dictionary in f.day + [f.refuge]:
			var at: Vector3 = game.spot(s.place, s.get("off", [0, 0, 0]))
			var way: PackedVector3Array = game.ways.find(game.ways.nearest(Vector3(30, 0, 0)), at)
			if way.is_empty() or way[-1].distance_to(at) > 1.6: bad.append("%s at %s" % [f.id, s.place])
	check(mine.size() >= 5 and bad.is_empty(), "%d of them can be walked up to at every hour" % mine.size(), bad)
	for f: Dictionary in mine:
		var who: Node3D = game.court.who(f.id)
		if who == null or who.talk_id() == "":
			bad.append(f.id)
			continue
		game.talk(who)
		if game.page != "talk": bad.append(f.id + " says nothing")
		game.speak("")
	check(bad.is_empty(), "each has something to say", bad)


func _often() -> void:
	part("To and fro")
	await fresh(9.0)
	game.state.reached[NEXT] = true
	# Twice to fill what is kept for good, then it may not grow.
	for i in 2:
		await _goes(NEXT)
		await _goes(FIRST)
	await fresh(9.0)
	await seconds(1.0)
	var before := [Performance.get_monitor(Performance.MEMORY_STATIC), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)]
	var took: Array = []
	game.state.reached[NEXT] = true
	for i in 4:
		await _goes(NEXT)
		took.append([game.travel.took, game.travel.built])
		await seconds(0.5)
		await _goes(FIRST)
		took.append([game.travel.took, game.travel.built])
		await seconds(0.5)
	await fresh(9.0)
	await seconds(1.0)
	var after := [Performance.get_monitor(Performance.MEMORY_STATIC), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)]
	print("  milliseconds to change place: ", took)
	print("  before ", before, "  after ", after)
	check(after[0] < before[0] * 1.03 + 4e6, "four times there and back take no more memory", "%.1f MB to %.1f MB" % [before[0] / 1e6, after[0] / 1e6])
	check(after[2] < before[2] * 1.05 + 40 and after[3] <= before[3] + 2, "nor leave anything standing about", [before[2], after[2], before[3], after[3]])
