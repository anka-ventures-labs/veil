extends "res://tests/game_fight.gd"
## What the owner found wanting after playing: things used on the very spot,
## chests that can be carried, a safehouse, who sees what, somebody to help,
## breath, and a whistle that can be heard.

const Cues := preload("res://game/cues.gd")


func play() -> void:
	await _on_the_spot()
	await _overhead()
	await _boxes()
	await _safehouse()
	await _witnesses()
	await _helped()
	await _breath()
	await _small_things()
	await _the_way()
	await _map()
	await _master()


func _on_the_spot() -> void:
	part("On the very spot")
	await fresh(10.0)
	await empty_streets()
	var p: Node3D = game.player
	var l: Dictionary = game.marks.of("ladder")[0]
	var out := Vector3(sin(l.yaw), 0, cos(l.yaw))
	await put(game.ways.nearest(l.at + out * 1.8))
	p.take_ladder(l)
	await until(func() -> bool: return p.doing == "ladder", 3.0)
	var off := 0.0
	var jump := 0.0
	var was: Vector3 = p.global_position
	p.wish = Vector2(0, -1)
	for i in 700:
		await physics_frame
		jump = maxf(jump, p.global_position.distance_to(was))
		was = p.global_position
		if p.doing == "":
			break
		if p.doing != "ladder": continue
		var high: float = p.global_position.y - l.at.y
		# The rungs stand 0.34 before him all the way up, though the ladder leans.
		var rung: Vector3 = l.at - out * (0.34 + 0.035 * high)
		off = maxf(off, absf((p.global_position - rung).dot(out) - 0.34))
	p.wish = Vector2.ZERO
	check(p.doing == "" and p.global_position.y > l.height - 0.3, "he climbs up", p.global_position)
	check(off < 0.03, "as far from the rungs at the top as at the foot", off)
	check(jump < 0.25, "and nowhere does he leap", jump)
	if game.marks.of("seat").is_empty(): return
	var bad: Array = []
	for i in range(0, game.marks.of("seat").size(), maxi(1, game.marks.of("seat").size() / 8)):
		var m: Dictionary = game.marks.of("seat")[i]
		await put(game.ways.nearest(m.at + Vector3(sin(m.yaw), 0, cos(m.yaw)) * 1.3))
		game.reach._settle("sit", "sit", m)
		await seconds(1.4)
		if p.doing != "sit" or Vector2(p.global_position.x - m.at.x, p.global_position.z - m.at.z).length() > 0.05: bad.append([i, p.doing, p.global_position, m.at])
		p.jump()
		await seconds(0.6)
		if p.doing != "" or not p._room(p.global_position + Vector3(0, 0.05, 0), p.STAND): bad.append([i, "stuck", p.doing])
	check(bad.is_empty(), "he sits on the seat, and gets up beside it", bad)


## A gate with a vault: a street below, a walk above, and no way through.
func _overhead() -> void:
	part("Not through a ceiling")
	await fresh(10.0)
	await empty_streets()
	await put(YARD, 0.0)
	var p: Node3D = game.player
	game.state.bag.hook = 1
	var walls: Array[Node3D] = []
	var box := func(at: Vector3, size: Vector3) -> void:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		c.shape = s
		b.add_child(c)
		game.add_child(b)
		b.global_position = at
		walls.append(b)
	# Open to the sky first: a wall of four metres can be climbed.
	box.call(YARD + Vector3(0, 2.0, -3.0), Vector3(6, 4.0, 4.0))
	await seconds(0.2)
	check(not p.rope().is_empty(), "a wall under the sky takes the hook")
	box.call(YARD + Vector3(0, 3.6, 0.5), Vector3(6, 0.5, 3.0))
	await seconds(0.2)
	check(p.rope().is_empty(), "under a vault it is not offered", p.rope())
	for w in walls: w.free()
	walls.clear()
	box.call(YARD + Vector3(0, 0.9, -1.6), Vector3(4, 1.8, 2.0))
	box.call(YARD + Vector3(0, 2.6, 0.2), Vector3(4, 0.2, 1.4))
	await seconds(0.2)
	check(not p.try_mantle(), "nor does he climb a ledge with a board over his head")
	for w in walls: w.free()


func _boxes() -> void:
	part("Chests")
	await fresh(10.0)
	await empty_streets()
	var p: Node3D = game.player
	p.puppet = false
	var towers: Array = game.marks.of("ladder")
	check(towers.all(func(l: Dictionary) -> bool: return game.chests.rows.any(func(r: Dictionary) -> bool: return r.at.y > l.height - 1.0 and Vector2(r.at.x - l.at.x, r.at.z - l.at.z).length() < 9.0)), "there is one on every lookout", towers.size())
	var i := 0
	while game.chests.rows[i].at.y > 1.0 or game.zones.at(game.chests.rows[i].at, 10.0).rank > 0: i += 1
	var c: Dictionary = game.chests.rows[i]
	await put(game.ways.nearest(c.at + Vector3(0, 0, 1.3)))
	game.state.emptied[i] = 1e9
	game.reach.look()
	check(game.reach.use.get("hold", [""])[0] == "Carry the chest", "a chest can be carried", game.reach.use.get("label"))
	key("use")
	await seconds(0.5)
	key("use", false)
	await until(func() -> bool: return p.laden(), 3.0)
	check(p.laden(), "with the key held down")
	await put(YARD)
	await seconds(0.3)
	await tap("use")
	await seconds(0.2)
	check(not p.laden() and c.at.distance_to(YARD) < 1.2 and absf(c.at.y - YARD.y) < 0.2, "and put down somewhere else", c.at)
	var g := one_guard(YARD + Vector3(1.0, 0, 0.6), 0.0)
	game.knocked(g, Vector3.ZERO)
	await seconds(1.3)
	game.reach.carry(g)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Hide the body in the chest", "a body goes into it", game.reach.use.get("label"))
	game.reach.use.act.call()
	check(game.bodies.row_of(g).hidden and c.body == g and not g.visible, "and is out of sight")
	game.chests._put(c, YARD + Vector3(4, 0, 0), 0.0)
	check(g.global_position.distance_to(c.at) < 0.1, "it goes where the chest goes")
	game.save("1")
	game.load_save("1")
	await seconds(0.2)
	c = game.chests.rows[i]
	check(c.at.distance_to(YARD + Vector3(4, 0, 0)) < 0.1 and c.body != null, "and a save knows both", [c.at, c.body])
	await put(game.ways.nearest(c.at + Vector3(0, 0, 1.2)))
	game.reach.look()
	check(use_named("Take the body out") and game.player.carrying != null, "he can be taken out again")


func _safehouse() -> void:
	part("A safehouse")
	await fresh(10.0)
	await empty_streets()
	var c: Dictionary = game.chests.rows[0]
	check(not game.chests.found_house(c), "it costs something")
	game.state.bag.merge({"timber": 9, "salvage": 9, "bolt": 8, "sword": 1}, true)
	check(game.chests.found_house(c) and game.state.bag.timber == 5, "any chest will do")
	game.chests.move(c, "sword", true)
	game.chests.move(c, "bolt", true)
	game.equip("rifle")
	game.watch.taken("beaten")
	check(not game.state.has("sword") and game.state.stashes[0].sword == 1, "what lies there the guards do not get", game.state.stashes)
	game.save("1")
	game.load_save("1")
	c = game.chests.rows[0]
	game.chest_open = c
	check(game.ui.page.pages.rows("chest").any(func(r: Dictionary) -> bool: return r.label == "Sword"), "it is all listed there")
	game.chests.move(c, "sword", false)
	check(game.state.has("sword"), "and can be taken out")


func _witnesses() -> void:
	part("Who saw it")
	await fresh(12.0)
	await empty_streets()
	await put(YARD, 0.0)
	var p: Node3D = game.player
	var a := one_guard(YARD + Vector3(0, 0, -1.4), 0.0)
	await seconds(0.2)
	game.killed(a, Vector3.ZERO, "knife")
	await seconds(0.2)
	check(game.watch.heat().level == 0, "nobody saw it, and nobody looks for him", game.watch.heat())
	var c: Node3D = game.crowd.add("townswoman", YARD + Vector3(-6, 0, 0))
	c.add_to_group("townsfolk")
	c.home = YARD + Vector3(-40, 0, 0)
	c.rotation.y = -PI * 0.5
	game.state.trust[game.world.district(YARD)] = -3
	var far := one_guard(YARD + Vector3(-34, 0, 0), PI * 0.5)
	await seconds(0.3)
	game.watch.count_eyes()
	check(game.watch.eyes.people == 1 and game.watch.eyes.guards == 0, "the screen says who can see him", game.watch.eyes)
	var b := one_guard(YARD + Vector3(1.2, 0, 0), 0.0)
	game.killed(b, Vector3.ZERO, "knife")
	check(c.mood in [c.Mood.TELL, c.Mood.FLEE], "a woman who sees it runs", c.mood)
	c.mood = c.Mood.TELL
	c._left = 40.0
	check(game.watch.tellers() == [c] and game.watch.crime.stars == 0, "and until she has told a guard it is not known", game.watch.crime)
	check(await until(func() -> bool: return game.watch.crime.stars == 2, 25.0), "told, it is two stars", game.watch.crime)
	await fresh(12.0)
	await empty_streets()
	await put(YARD, 0.0)
	var d := one_guard(YARD + Vector3(0, 0, -1.4), 0.0)
	var e := one_guard(YARD + Vector3(-9, 0, 0), -PI * 0.5)
	await seconds(0.3)
	game.watch._runner_wait[e.ward] = 99.0
	game.killed(d, Vector3.ZERO, "knife")
	check(e.mind == e.Mind.HUNT and game.watch.heat().level >= 4, "a guard who sees a guard killed: four, at once", game.watch.heat())


func _helped() -> void:
	part("Somebody to help")
	await fresh(12.0)
	await empty_streets()
	await put(YARD, 0.0)
	var row: Dictionary = game.encounters.rows.filter(func(r: Dictionary) -> bool: return r.id == "thief")[0]
	game.encounters.begin(row, game.ways.nearest(YARD + Vector3(0, 0, -9)))
	await seconds(0.3)
	var m: Dictionary = game.encounters.marked()
	check(not m.is_empty() and m.name == "Catch the thief" and m.left > 10.0, "the thief is marked, with how long there is", m)
	check(game.fight.hostile(m.who), "and can be hit")
	var coin: int = game.state.bag.coin
	m.who.breath = 0.0
	await put(m.who.global_position + Vector3(0.8, 0, 0))
	check(await until(func() -> bool: return game.encounters.now.is_empty(), 5.0) and game.state.bag.coin > coin, "caught, there is something for it", [coin, game.state.bag.coin])
	await fresh(12.0)
	await empty_streets()
	await put(YARD, 0.0)
	game.encounters.begin(row, game.ways.nearest(YARD + Vector3(0, 0, -9)))
	await seconds(0.2)
	m = game.encounters.marked()
	await put(m.who.global_position + Vector3(2.4, 0, 0), PI * 0.5)
	p_hits(m.who)
	await seconds(0.8)
	check(not is_instance_valid(m.who) or not m.who.up() or game.encounters.now.is_empty(), "or struck down, with one blow")
	check(game.encounters.rows.all(func(r: Dictionary) -> bool: return not r.get("gives", {}).is_empty()), "as for every other help")


func _breath() -> void:
	part("Breath")
	await fresh(12.0)
	await empty_streets()
	await put(YARD, 0.0)
	var p: Node3D = game.player
	var g := one_guard(YARD + Vector3(4, 0, 0), 0.0)
	check(is_equal_approx(p.RUNS, g.RUNS * 2.0), "he has twice the breath of a guard", [p.RUNS, g.RUNS])
	p.stamina = 0.02
	p.want_run = true
	p.wish = Vector2(0, -1)
	await seconds(1.0)
	check(p.winded and p.speed() < 3.2, "out of it he walks", p.speed())
	await seconds(1.0)
	check(not p.running, "and does not run in fits and starts")
	p.wish = Vector2.ZERO
	p.want_run = false
	g.breath = 0.01
	g.go(game.ways.nearest(YARD + Vector3(4, 0, 40)), 4.7, true)
	await seconds(2.5)
	check(g.winded and g.speed_now() < 2.0, "so does a guard", g.speed_now())


func _small_things() -> void:
	part("Small things")
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://sound/cues.json")).cues
	var made := ["whistle", "whistle_call", "hoof_stone", "hoof_earth", "neigh", "snort", "saddle", "creak_cart"]
	var mute: Array = Cues.CUES.keys().filter(func(c: String) -> bool: return not table.has(c) and not c in made)
	check(mute.is_empty(), "nothing the game plays is missing among the sounds", mute)
	var wave: AudioStreamWAV = game.cues._stand_in("whistle")
	var loud := 0
	for i in range(0, wave.data.size() - 1, 2): loud = maxi(loud, absi(wave.data.decode_s16(i)))
	check(loud > 9000, "the whistle can be heard", loud)
	await fresh(10.0)
	await empty_streets()
	await put(YARD, 0.0)
	var p: Node3D = game.player
	p.puppet = false
	game.state.facts.merge({"has.knife": true, "has.rifle": true}, true)
	await tap("whistle")
	check(game.notices.any(func(n: Dictionary) -> bool: return "whistle" in n.text), "and it says whether anybody heard", game.notices)
	game.state.worn = "townsman"
	p.take_ladder(game.marks.of("ladder")[0])
	await until(func() -> bool: return p.doing == "ladder", 3.0)
	game._weigh()
	check(game.disguise.reasons.any(func(r: Array) -> bool: return r[1] == "Climbing") and game.disguise.verdict() == 2, "climbing is noticed", game.disguise.reasons)
	p.stop_doing()
	await put(YARD, 0.0)
	var g := one_guard(YARD + Vector3(0, 0, -1.3), 0.0)
	await seconds(0.2)
	await tap("kill")
	await tap("fire")
	await until(func() -> bool: return not g.up(), 3.0)
	check(g.life == g.Life.DEAD, "killed with the knife")
	await seconds(2.4)
	check(game.in_hand() == "", "which then goes away by itself", game.in_hand())
	game.state.clothes = ["field", "townsman", "watchman"]
	game.state.worn = "watchman"
	var lost: Dictionary = game.watch.taken("beaten")
	check(lost.uniform and not "watchman" in game.state.clothes and game.state.worn == "townsman", "caught in a uniform, he loses it")
	check(not ["pistol", "rounds", "flash", "smoke", "thunder", "medkit"].any(func(i: String) -> bool: return i in game.story.goods.trade) and ["spear", "sword", "crossbow", "salvage"].all(func(i: String) -> bool: return i in game.story.goods.trade), "Ma Kuan sells what there is in his day", game.story.goods.trade)
	var r: Dictionary = game.story.goods.recipes.filter(func(x: Dictionary) -> bool: return x.gives.has("thunder"))[0]
	var full: int = game.economy.cost(r).salvage
	game.economy.at_home = func() -> bool: return true
	check(game.economy.cost(r).salvage < full, "in the hideout everything takes less", [full, game.economy.cost(r)])
	check(game.doors.rows.filter(func(d: Dictionary) -> bool: return d.tag in ["farm", "hamlet"]).all(func(d: Dictionary) -> bool: return game.doors.can_open(d, d.at + Vector3(sin(d.yaw), 0, cos(d.yaw)))), "nobody picks the lock of the Tians")
	game.state.bag.merge({"crossbow": 1, "bolt": 3}, true)
	game.equip("crossbow")
	await seconds(2.8)
	await tap("scope")
	await seconds(0.8)
	check(p.drawn and game.view.fov < 20.0, "Enter brings the crossbow closer", game.view.fov)
	await tap("scope")
	await seconds(0.5)
	check(p.drawn and game.view.fov > 30.0, "and back", game.view.fov)


func p_hits(who: Node3D) -> void:
	game.player.puppet = true
	game.fight._whom = who
	game.fight.strike()


func _the_way() -> void:
	part("Shown where, and how")
	await fresh(9.5)
	await empty_streets()
	var m: RefCounted = game.missions
	var bad: Array = []
	for who: String in m._ways: for o: Dictionary in m._ways[who]: for s: Dictionary in o.steps:
		if game.find(s.get("mark", {})) == null and not who in ["cao"]: bad.append([who, o.id, s.text])
		if s.get("done", []).is_empty(): bad.append([who, o.id, "never done"])
	check(bad.is_empty(), "every step of every way leads somewhere", bad)
	game.state.missions.told = 3
	game.state.missions.at = {"only_door": 0, "magistrate": 0}
	game.state.missions.followed = "only_door"
	game.state.tracked = ""
	check(m.options("only_door").size() == 4 and m.now("only_door").way == "Shoot him from Kiln Knoll", "all ways to deal with Jin Luo are listed")
	var knoll: Dictionary = game.perch("kiln_knoll")
	if not knoll.is_empty():
		check(game.guide.target().at.distance_to(knoll.at) < 1.0, "to shoot him he is led to Kiln Knoll", game.guide.target())
		await put(knoll.at)
		check(m.now("only_door").text == "Shoot Jin Luo.", "and there he is told to shoot", m.now("only_door").text)
	m.choose("only_door", "expose")
	check(game.guide.target().at.distance_to(game.find({"paper": "salt_sample"})) < 1.0, "another way leads elsewhere", game.guide.target())
	game.state.papers.append("salt_sample")
	game.state.papers.append("porter_tally")
	check(m.now("only_door").n == 3 and game.guide.target().name == "Notice board", "and goes on to its next step by itself", m.now("only_door"))
	m.follow("magistrate")
	check(m.options("magistrate").map(func(o: Dictionary) -> String: return o.name) == ["Kill him", "Expose him in public", "Force him to change"], "so does Shen Wei's")
	game.state.missions.at = {"false_scale": 0}
	game.state.missions.followed = "false_scale"
	game.story.apply(["scene scale"])
	await seconds(0.3)
	check(game.guide.objects().size() == 1, "what is to be shot has an edge of its own", game.guide.objects())
	if knoll.is_empty(): return
	await put(YARD)
	check(game.guide.target().name == "Kiln Knoll", "and he is led to where it is shot from", game.guide.target())
	await put(knoll.at)
	check(game.guide.target().at.distance_to(knoll.at) > 100.0, "and shown it from there")


func _map() -> void:
	part("The map")
	await fresh(10.0)
	game.open("map")
	var b: Control = game.ui.book
	b.leaf = 0
	b.seek()
	for c: String in "kiln":
		var e := InputEventKey.new()
		e.pressed = true
		e.unicode = c.unicode_at(0)
		e.physical_keycode = KEY_K
		game.ui.input(e)
	var there: bool = not game.perch("kiln_knoll").is_empty()
	check(b.words == "kiln" and (not there or b._finds[0][0] == "Kiln Knoll"), "it can be searched", [b.words, b._finds.map(func(f: Array) -> String: return f[0])])
	b.words = "market"
	b._look_up()
	check(b._finds.size() > 0, "for places")
	b._go_to(0)
	check(game.state.tracked.begins_with("@") and b.zoom > 2.0, "what is found gets a waypoint", [game.state.tracked, b.zoom])
	var was: float = b.zoom
	var e := InputEventMagnifyGesture.new()
	e.factor = 1.3
	e.position = b._chart().get_center()
	game.ui.input(e)
	check(b.zoom > was, "two fingers apart bring it nearer", b.zoom)
	var mid: Vector2 = b.middle
	var q := InputEventPanGesture.new()
	q.delta = Vector2(4, 0)
	game.ui.input(q)
	check(b.middle.x > mid.x, "together they move it")
	game.open("")


func _master() -> void:
	part("What the master teaches")
	var g: Node3D = await ring(1.6)
	var p: Node3D = game.player
	g.grit = 1e6
	g.captain = false
	var press_ := func(keys: String) -> void:
		for c: String in keys:
			await tap("fire" if c == "L" else "reload")
			await seconds(0.3)
	await press_.call("LH")
	check(not game.ui.hud._was.get("tell", "") == "Mantis Elbow", "a move that he has not learnt is only two blows")
	await seconds(1.2)
	game.fight.practise("elbow")
	for i in 3:
		await press_.call("LH")
		await seconds(1.1)
	check(game.state.know("move.elbow") and game.fight.drill.is_empty(), "shown three times it is his", game.fight.drill)
	var bad: Array = []
	for m: Dictionary in game.fight.moves:
		for n: Dictionary in game.fight.moves: game.state.facts["move." + n.id] = true
		g = await ring(1.6)
		for n: Dictionary in game.fight.moves: game.state.facts["move." + n.id] = true
		p = game.player
		g.grit = 1e6
		game.ui.hud._was.tell = ""
		if m.get("run", false): game.fight._ran = 5.0
		await press_.call(m.keys)
		await seconds(0.7)
		if game.ui.hud._was.tell != m.name: bad.append([m.id, "was not done", game.ui.hud._was.tell])
		if g.staggered <= 0.0 and g.grit > 999990.0: bad.append([m.id, "did nothing"])
		if not p.person.ACTS.has(m.move): bad.append([m.id, "has no motion"])
	for blow: String in game.fight.FEEL: if not game.player.person._id.has(game.fight.FEEL[blow][2]): bad.append([blow, "has no such limb"])
	check(bad.is_empty(), "every one of them can be done, and does something", bad)
	g = await ring(1.5)
	var h := one_guard(YARD + Vector3(1.4, 0, 0.6), PI * 0.5)
	h.spot()
	for n: Dictionary in game.fight.moves: game.state.facts["move." + n.id] = true
	await press_.call("H")
	await tap("reload")
	# He would step back meanwhile, as the second of two does.
	for i in 14:
		h.global_position = game.player.global_position + Vector3(0.4, 0, 1.3)
		await seconds(0.05)
	check(g.staggered > 0.0 and h.staggered > 0.0, "the sweep takes all who stand about", [g.staggered, h.staggered])
