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
	await _rest_and_su_closet()
	await _beds()
	await _hit_from()
	await _ridge()
	await _lying_low()
	await _overheard()
	await _towers()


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
	# Under the eyes of a guard. To stop a thief is no crime, to kill him is.
	for how: String in ["hit", "found", "killed"]:
		await fresh(12.0)
		await empty_streets()
		await put(YARD, 0.0)
		game.encounters.begin(row, game.ways.nearest(YARD + Vector3(0, 0, -9)))
		await seconds(0.2)
		var thief: Node3D = game.encounters.marked().who
		var g := one_guard(game.player.global_position + Vector3(6, 0, 0), PI * 0.5)
		await put(thief.global_position + Vector3(1.4, 0, 0), PI * 0.5)
		g.jump_to(game.player.global_position + Vector3(6, 0, 0))
		g.rotation.y = PI * 0.5
		game.player.want_run = true
		if how == "killed": game.killed(thief, Vector3.ZERO, "knife")
		else: game.knocked(thief, Vector3.ZERO)
		if how == "found" and not game.bodies.row_of(thief).is_empty(): game.watch.found_body(g, game.bodies.row_of(thief))
		await seconds(1.0)
		var wanted: bool = game.watch.crime.stars > 0 or g.mind == g.Mind.HUNT
		check(wanted == (how == "killed"), {"hit": "a guard who sees a thief stopped lets it be", "found": "one who finds him lying there raises no alarm", "killed": "but not a thief killed"}[how], [game.watch.crime, g.Mind.keys()[g.mind]])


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
	await tap("slot2")
	await tap("fire")
	await until(func() -> bool: return not g.up(), 3.0)
	check(g.life == g.Life.DEAD, "killed with the knife")
	await seconds(2.4)
	check(game.in_hand() == "", "which then goes away by itself", game.in_hand())
	game.state.clothes = ["field", "townsman", "watchman"]
	game.state.worn = "watchman"
	var lost: Dictionary = game.watch.taken("beaten")
	check(lost.uniform and not "watchman" in game.state.clothes and game.state.worn == "townsman", "caught in a uniform, he loses it")
	game.state.clothes.append("watchman")
	game.state.worn = "townsman"
	check(game.watch.taken().uniform and not "watchman" in game.state.clothes and game.state.worn == "townsman", "and with one in his bag as well")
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
		# Whoever lives elsewhere is dealt with there: game_ways.gd goes to him.
		if land_of(game.story.noble(who)) != "": continue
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
	# Only previously visited lookouts and districts are searchable.
	game.state.found["perch kiln_knoll"] = true
	game.state.found["Silk Market"] = true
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
		# Some are done with a blade in the hand.
		if m.has("with"):
			game.state.bag[m.with] = int(m.get("many", 1))
			game.equip(m.with)
			await seconds(1.0)
		elif p.wields != "": game.equip("")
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
	var flank := one_guard(YARD + Vector3(.5, 0, 1.45), PI * .5)
	flank.spot()
	var untouched: float = flank.grit
	for n: Dictionary in game.fight.moves: game.state.facts["move." + n.id] = true
	await press_.call("H")
	await tap("reload")
	# One shin is in the moving boot's path. The original flank is
	# inside the radius but outside the arc. No invisible splash damage.
	for i in 14:
		h.jump_to(game.player.global_position + Vector3(-.548, 0, .713))
		flank.jump_to(game.player.global_position + Vector3(.4, 0, 1.3))
		await seconds(.05)
	check(g.staggered > 0.0 and h.staggered > 0.0, "the sweep takes both legs it reaches", [g.staggered, h.staggered])
	check(flank.staggered <= 0.0 and flank.grit == untouched, "the bystander beyond the boot is unharmed", flank.grit)


func _beds() -> void:
	part("Where he wakes when he was taken")
	await fresh(10.0)
	var far: Vector3 = game.wake_at().at
	check(game._nearest_bed(Vector3(0, 0, 0)).farm, "at the farm, if there is nothing else")
	game.state.base = 0
	game.state.tier = 1
	var market: Dictionary = game._nearest_bed(Vector3(0, 0, 0))
	check(market.at.distance_to(Vector3.ZERO) <= far.distance_to(Vector3.ZERO) and market.at.distance_to(Vector3.ZERO) <= game.home_at().distance_to(Vector3.ZERO) + 3.0, "at whichever of farm and hideout is nearer", market)
	var chest: Dictionary = {}
	for r: Dictionary in game.chests.rows: if r.body == null and not game.chests.fixed(r) and (chest.is_empty() or r.at.length() < chest.at.length()): chest = r
	game.state.bag.merge({"timber": 9, "salvage": 9}, true)
	check(game.chests.found_house(chest), "he makes a safehouse in the city")
	await empty_streets()
	await put(game.ways.nearest(chest.at + Vector3(12, 0, 6)))
	game._captured()
	game._wake_up()
	await seconds(0.5)
	check(game.player.global_position.distance_to(chest.at) < 2.5 and game.player.is_on_floor(), "and wakes there when he is taken near it", [game.player.global_position, chest.at])


func _hit_from() -> void:
	part("Where a hit comes from")
	await fresh(10.0)
	await empty_streets()
	await put(YARD, 0.7)
	await seconds(0.3)
	var hud: Control = game.ui.hud
	var bad: Array = []
	# Ahead is up on the screen, and so on round. Whichever way he looks.
	for look: float in [0.7, 2.6, -1.9]:
		game.player.yaw = look
		await seconds(0.3)
		for row: Array in [["ahead", 0.0, -PI * 0.5], ["left", PI * 0.5, PI], ["behind", PI, PI * 0.5], ["right", -PI * 0.5, 0.0]]:
			var from: Vector3 = game.player.global_position + Basis(Vector3.UP, look + row[1]) * Vector3(0, 0, -6)
			if absf(wrapf(hud.way_to(from) - row[2], -PI, PI)) > 0.1: bad.append([look, row[0], hud.way_to(from)])
	check(bad.is_empty(), "is where the screen says", bad)
	hud._hits.clear()
	game.player.yaw = 0.0
	await seconds(0.3)
	var g := one_guard(YARD + Vector3(4, 0, 0), 0.0)
	game.player.hurt(20.0, g.global_position)
	check(hud._hits.size() == 1 and hud._hits[0].who == g and hud._hits[0].much > 1.0, "and it knows who it was", hud._hits)
	check(game.view._knock.x < -0.3, "the picture is thrown the other way", game.view._knock)
	await seconds(1.0)
	check(hud._hits.size() == 1, "it stays long enough to turn round")


## He took hold of somebody over the ridge of a roof, and went through it.
func _ridge() -> void:
	part("On the ridge of a roof")
	await fresh(10.0)
	await empty_streets()
	var top: Vector3 = game.player.global_position + Vector3(0, 40, 0)
	var roof := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	# Two slopes, each one face thick, as the roofs of the city are.
	var a := Vector3(-6, -3.5, -6)
	var b := Vector3(6, -3.5, -6)
	var d := Vector3(-6, 0, 0)
	var e := Vector3(6, 0, 0)
	var f := Vector3(-6, -3.5, 6)
	var g_ := Vector3(6, -3.5, 6)
	shape.set_faces(PackedVector3Array([a, b, e, a, e, d, d, e, g_, d, g_, f]))
	c.shape = shape
	roof.add_child(c)
	game.add_child(roof)
	roof.global_position = top
	await seconds(0.1)
	var under := func(at: Vector3) -> float: return top.y - absf(at.z - top.z) * 3.5 / 6.0
	var least := 9.0
	for i in 6:
		var p: Node3D = game.player
		p.puppet = false
		p.stop_doing()
		p._above = Vector3.INF
		p.global_position = top + Vector3(0, -0.45, 0.8)
		p.yaw = 0.0
		p.velocity = Vector3.ZERO
		var g := one_guard(top + Vector3(0.1 * i, -0.45, -0.8), PI)
		g.spot()
		g._reload = 30.0
		g.staggered = 4.0
		await seconds(0.15)
		game._grapple()
		for k in 14:
			await seconds(0.07)
			least = minf(least, p.global_position.y - under.call(p.global_position))
			if k == 9: game._grapple()
	check(least > -0.2, "he stays on it, whatever he does with his hands", least)
	# And whatever else may push him in: it puts him back.
	var p: Node3D = game.player
	p.stop_doing()
	p.global_position = top + Vector3(0, -0.55, 1.0)
	p._above = p.global_position
	p.global_position.y -= 0.7
	await seconds(0.2)
	check(p.global_position.y > under.call(p.global_position) - 0.15, "once in it he is put back on it", p.global_position.y - under.call(p.global_position))
	roof.free()


func _lying_low() -> void:
	part("Lying low")
	await fresh(10.0)
	await empty_streets()
	var chest: Dictionary = {}
	for r: Dictionary in game.chests.rows: if r.body == null and not game.chests.fixed(r) and (chest.is_empty() or r.at.distance_to(YARD) < chest.at.distance_to(YARD)): chest = r
	game.state.bag.merge({"timber": 9, "salvage": 9}, true)
	var small: Vector3 = chest.solid.shape.size
	game.chests.found_house(chest)
	await seconds(0.5)
	check(chest.solid.shape.size.x > 1.35 and chest.solid.shape.size.y > 0.85 and chest.solid.shape.size.z > 0.8 and small.x < 1.1, "a safehouse is a trunk that a man fits into", chest.solid.shape.size)
	# Across the yard wall: must not reach the chest through the masonry.
	# Snapping to navigation can return the player to the trunk's side.
	await put(chest.at + Vector3(2.2, 0, 0))
	await seconds(0.2)
	var player_at: Vector3 = game.player.global_position
	var wall: Dictionary = game.ray(game.player.eye(), chest.at + Vector3.UP * 1.05, 1)
	check(game.reach._close(chest.at, player_at) and not wall.is_empty() and wall.collider != chest.node, "wall separates player and trunk within use range", [player_at, chest.at, wall.get("position")])
	game.reach.look()
	check(game.reach.use.get("label", "") != "Open your safehouse", "cannot reach the safehouse chest through a wall", game.reach.use.get("label"))
	# Standing on the same side of the wall in the lane: open and hide work normally.
	await put(game.ways.nearest(chest.at + Vector3(0, 0, 1.6)))
	await seconds(0.2)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Open your safehouse" and game.reach.use.hold[0] == "Hide inside", "and it can be hidden in", game.reach.use.get("label"))
	game.watch.city = 200.0
	await seconds(1.0)
	var slow: float = 200.0 - game.watch.city
	game.chests.climb_in(chest)
	await seconds(0.2)
	check(game.player.hidden and game.watch.sheltered(), "nobody saw him go in")
	var from: float = game.watch.city
	await seconds(1.0)
	check(slow < 2.2 and absf(from - game.watch.city - 4.0) < 0.3, "and the alarm runs out four times as fast", [slow, from - game.watch.city])
	var g := one_guard(game.ways.nearest(chest.at + Vector3(0, 0, 3.0)), 0.0)
	g._know(chest.at)
	g.turn_to(g.Mind.HUNT)
	check(not game.watch.sheltered(), "not if somebody saw him climb in")
	check(await until(func() -> bool: return not game.player.hidden, 30.0), "who comes and pulls him out")
	await put(game.wake_at().at)
	await empty_streets()
	check(game.watch.sheltered(), "with the Tians it is the same")


## To hear them he has to stand by them, and a famous man is looked over by every guard that he stands by.
func _overheard() -> void:
	part("Listening to guards")
	await fresh(10.0)
	await empty_streets()
	game.legend.known = 1.0
	game.legend.fear = 1.0
	game.state.missions = {"at": {"names": 0}, "done": [], "act": 3, "told": 3, "followed": "names"}
	var at: Vector3 = game.gossip.place_of("bed_counters")
	await put(game.ways.nearest(at + Vector3(0, 0, 5.0)))
	var by := one_guard(game.player.global_position + Vector3(4, 0, 2), PI * 0.5)
	await seconds(2.0)
	var most := 0
	var broke := 0
	var last := -1
	var left := 60.0
	while not "bed_counters" in game.state.heard and left > 0.0:
		await seconds(0.25)
		left -= 0.25
		most = maxi(most, int(game.watch.heat().level))
		# He shifts from foot to foot.
		game.watch.noise(game.player.global_position, 4.0, "step")
		var now: int = game.gossip.hearing().get("line", -1)
		if now < last and not "bed_counters" in game.state.heard: broke += 1
		last = now
	check("bed_counters" in game.state.heard and most == 0 and broke == 0, "he hears them out, and nobody minds", [left, most, broke, by.Mind.keys()[by.mind]])

	part("A guard whose partner is gone")
	await fresh(10.0)
	var a: Node3D = null
	for g: Node3D in game.watch.guards:
		if g.duty.kind == "beat" and g.mate != null and g.mate.up() and g.up() and g.mind == g.Mind.CALM: a = g
	var gone: Node3D = a.mate
	gone.life = gone.Life.DEAD
	gone.global_position.y -= 60.0
	await put(game.ways.nearest(a.global_position + Vector3(30, 0, 0)))
	# It is not about him, so he is not to be seen.
	game.player.hidden = true
	var looked := 0
	var was := false
	var blamed := false
	for i in 400:
		await seconds(0.25)
		var now: bool = a.mind == a.Mind.SEARCH and a.cause == "A guard misses his partner"
		if now and not was: looked += 1
		was = now
		blamed = blamed or now and a.about_him
		if looked > 0 and not now and a.mind in [a.Mind.CALM, a.Mind.RETURN]: break
	check(looked == 1 and not blamed and a.mate == null, "he looks for him once, and it is no suspicion of anybody", [looked, blamed, a.mate])


## The ladder is the only way up a watchtower.
func _towers() -> void:
	part("A tower has one way up")
	await empty_streets()
	var p: Node3D = game.player
	game.state.bag.hook = 1
	var up: Array = []
	var tried := 0
	var near: Array = []
	var towers: Array = game.world.places("lookout")
	for t: Dictionary in towers:
		for i in 24:
			var way := Vector3(0, 0, 1).rotated(Vector3.UP, i * TAU / 24.0)
			for far: float in [2.0, 3.0, 3.6, 4.4, 5.4, 7.0]:
				var at: Vector3 = t.at + way * far
				var hit: Dictionary = game.ray(at + Vector3(0, 7.4, 0), at - Vector3(0, 1.0, 0), 1)
				if hit.is_empty() or hit.normal.y < 0.7: continue
				if game.over(hit.position) > 4.0 and not hit.position.y > 7.5: near.append([t.id, hit.position.snappedf(0.1)])
				p.global_position = hit.position + Vector3(0, 0.04, 0)
				p.yaw = atan2(way.x, way.z)
				p.velocity = Vector3(0, -0.5, 0)
				p.stamina = 1.0
				p.doing = ""
				p.move_and_slide()
				tried += 1
				if p.try_mantle():
					if p._by_tower(p._mantle.to) and game.over(p._mantle.to) > 1.0: up.append([t.id, "hands", at.snappedf(0.1), p._mantle.to.snappedf(0.1)])
					p.doing = ""
	check(up.is_empty() and tried > 300, "%d towers, from %d places round them: bare hands still need the ladder or hook" % [towers.size(), tried], up.slice(0, 6))
	print("  roofs beside a tower: ", near.slice(0, 8))
	for l: Dictionary in game.marks.of("ladder"):
		await put(l.at)
		p.stop_doing()
		p.take_ladder(l)
		p.wish = Vector2(0, -1)
		await until(func() -> bool: return p.doing == "" and game.over(p.global_position) > 7.0, 20.0)
		p.wish = Vector2.ZERO
		if game.over(p.global_position) < 7.0: up.append(l.at.snappedf(0.1))
	check(up.is_empty(), "and the ladder goes up each of them", up)


func _rest_and_su_closet() -> void:
	part("Energy, tea, food, sleep, and Su Yin's safehouse")
	await fresh(10.0)
	await empty_streets()
	var s: RefCounted = game.state
	var h: RefCounted = game.healing
	# 1. Su Yin's upstairs closet unlocks when relationship reaches trust (bond >= 4) or love.
	s.bonds["su"] = 2
	s.facts.erase("su.closet")
	check(not h.su_closet_open(), "Su Yin's closet stays locked before she trusts you")
	var closet: Vector3 = h.su_closet_at()
	check(h.bed(closet) == null, "knowing the room does not open the bed")
	s.facts["confidence_su_2"] = true
	s.facts["confidence_su_4"] = true
	s.bonds["su"] = 4
	check(h.bed(closet) == closet, "bond four opens the cached room immediately")
	s.bonds["su"] = 2
	s.facts["love.su"] = true
	check(h.bed(closet) == closet, "love also opens it before the next tick")
	game.regard.tick()
	check(h.su_closet_open() and s.know("su.closet"), "Su Yin's closet unlocks once close")
	# Walk up from inside the room in the teahouse's local coordinates.
	await put(closet + Vector3.BACK.rotated(Vector3.UP, game.world.place("teahouse").yaw))
	await seconds(0.2)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Su Yin's closet", "Su Yin's closet is interactive upstairs at her teahouse", game.reach.use)
	s.bag.coin = 12
	h.su_closet_move("coin", true)
	check(s.bag.coin == 0 and int(s.su_stash.get("coin", 0)) == 12, "items can be stashed in Su Yin's closet")
	h.su_closet_move("coin", false)
	check(s.bag.coin == 12 and s.su_stash.is_empty(), "and taken back out")
	game.reach._hide(closet)
	await seconds(0.1)
	check(game.player.hidden and game.watch.sheltered(), "hiding in Su Yin's closet counts as sheltered")
	game.player.stop_doing()
	# 2. Energy drains and tea at Su Yin's restores energy (free once close).
	s.energy = 20.0
	check(h.tired() and h.stamina_rate() < 0.7, "low energy makes you tired and slows stamina recovery")
	var coins_before: int = s.bag.coin
	check(h.drink_tea(true) and s.energy > 60.0 and s.bag.coin == coins_before, "Su Yin pours tea on the house and restores energy", [s.energy, s.bag.coin])
	# 3. Buying food at the food store recovers health and boosts energy.
	s.health = 50.0
	s.energy = 40.0
	var food_at: Vector3 = h.food_store_at()
	await put(food_at + Vector3(0, 0, 1.0))
	await seconds(0.2)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Buy food", "food store counter offers Buy food", game.reach.use)
	check(h.buy_meal() and s.health >= 110.0 and s.energy >= 58.0, "buying a meal recovers health and energy", [s.health, s.energy])
	# 4. Inn room rental opens sleep and restores full energy.
	s.energy = 30.0
	s.bag.coin = 10
	h.rent_inn()
	check(game.page == "sleep" and s.bag.coin == 8, "renting an inn room takes 2 coins and opens sleep", [game.page, s.bag.coin])
	game.wait_until(fmod(s.hour + 4.0, 24.0), true)
	check(s.energy >= 99.0, "sleeping 4 hours at the inn restores full energy", s.energy)
	# 5. Sleeping in a hiding place restores energy safely with zero items lost.
	var hay: Dictionary = game.marks.of("hide")[0]
	await put(game.ways.nearest(hay.at + Vector3(0, 0, 1.5)))
	await seconds(0.2)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Hide in the hay", "haystack/hay cart offers Hide in the hay", game.reach.use)
	game.player.hide_in(hay.at)
	s.energy = 15.0
	s.bag.coin = 10
	s.bag.bun = 3
	h.sleep_in_hiding()
	check(s.energy >= 75.0 and s.bag.coin == 10 and s.bag.bun == 3, "sleeping in a hiding place is safe and restores energy", [s.energy, s.bag.coin, s.bag.bun])
	game.player.stop_doing()
	# 6. Falling asleep on the street loses some coin/supplies, NEVER weapons.
	await put(YARD)
	s.energy = 10.0
	s.bag.coin = 10
	s.bag.bun = 3
	s.bag.timber = 4
	s.bag.sword = 1
	s.bag.spear = 1
	s.bag.crossbow = 1
	s.bag.rounds = 12
	s.facts["has.rifle"] = true
	s.facts["has.knife"] = true
	var lost: Dictionary = h.sleep_on_street(true)
	check(not lost.is_empty() and s.energy >= 60.0, "street sleep restores energy and loses some non-weapon items", [lost, s.energy])
	check(s.bag.sword == 1 and s.bag.spear == 1 and s.bag.crossbow == 1 and s.bag.rounds == 12 and s.know("has.rifle") and s.know("has.knife"), "street sleep never loses weapons or ammo", lost)
	# 7. Map search includes Teahouse, Inn, Food store, and Su Yin's safehouse, and minimap service markers render cleanly.
	check(h.tea_at() != null and h.inn_at() != null and h.food_store_at() != null, "Teahouse, Inn, and Food store positions are present in Lingzhou", [h.tea_at(), h.inn_at(), h.food_store_at()])
	var mm: Control = game.ui.hud._chart
	mm.visible = true
	mm.size = Vector2(248, 168)
	mm._dirty = true
	mm._process(0.1)
	mm.queue_redraw()
	await seconds(0.15)
	check(mm._dynamic_sig() != 0, "minimap service markers update and render cleanly", mm._dynamic_sig())
	var names: Array = game.ui.book.index().map(func(r: Array) -> String: return r[0])
	check("Teahouse" in names and "Inn" in names and "Food store" in names and "Su Yin's safehouse" in names, "all rest/food/tea/safehouse spots are indexed on the map", names.filter(func(n: String) -> bool: return n in ["Teahouse", "Inn", "Food store", "Su Yin's safehouse"]))
	# 8. Ordinary (non-safehouse) empty chests can be hidden in, both from the chest menu and directly during an alert.
	var plain: Dictionary = {}
	for r: Dictionary in game.chests.rows:
		if r.body == null and not game.chests.fixed(r) and not game.chests.is_stash(r) and r.at.y < 1.0:
			plain = r
			break
	check(not plain.is_empty(), "found an ordinary empty chest")
	if not plain.is_empty():
		game.chest_open = plain
		var menu_rows: Array = game.ui.page.pages.rows("chest")
		check(menu_rows.any(func(r: Dictionary) -> bool: return r.label == "Hide inside"), "ordinary chest menu offers Hide inside without being a safehouse", menu_rows.map(func(r: Dictionary) -> String: return r.label))
		game.chests.climb_in(plain)
		await seconds(0.1)
		game.reach.look()
		check(game.player.hidden and not game.chests.is_stash(plain), "can hide inside an ordinary chest")
		# Hold E while hidden in a chest must sleep safely via the real use-hold handler.
		s.energy = 20.0
		key("use")
		await seconds(0.45)
		key("use", false)
		check(s.energy >= 75.0 and game.player.hidden, "holding E while hidden in a chest sleeps and restores energy", [s.energy, game.player.hidden])
		# Tap E while hidden in a chest must climb out via the real use-tap handler.
		key("use")
		await seconds(0.08)
		key("use", false)
		await seconds(0.1)
		check(not game.player.hidden and game.player.doing == "", "tapping E while hidden in a chest climbs out", [game.player.hidden, game.player.doing])
		# Under alert, approaching an ordinary chest offers Hide in the chest directly.
		var chest_pos: Vector3 = game.ways.nearest(plain.at + Vector3(0, 0, 1.3))
		await put(chest_pos)
		game.watch.wards[game.ward] = 30.0
		game.reach.look()
		check(game.reach.use.get("label", "") == "Hide in the chest" or game.reach.can_reach(plain.at, 0.28, plain.get("node")) == false, "under alert, an ordinary chest offers Hide in the chest directly", game.reach.use)
		game.watch.wards.clear()
	# 9. Stealth takedown lesson triggers near an unaware guard in Act II.
	s.missions.act = 2
	s.facts.erase("lesson.stealth_takedown")
	var ug := one_guard(YARD + Vector3(6, 0, 0), 0.0)
	await put(YARD)
	check(game.lessons._now("unaware_guard") and game.lessons.rows.any(func(r: Dictionary) -> bool: return r.id == "stealth_takedown"), "stealth knockout / grab-kill lesson is registered and detects unaware guards")
	game.watch.stand_down(ug)
	# 10. Spear/sword catching & equipping are gated until Act III (borrowed_steel), and grabbed weapons can be dropped.
	s.missions.act = 2
	s.missions.done.erase("borrowed_steel")
	s.facts.erase("school.caught")
	check(not game.missions.needs_lesson("spear").is_empty() and not game.missions.needs_lesson("sword").is_empty(), "spear and sword require the Act III lesson before Act III")
	s.missions.act = 0
	s.bag.spear = 1
	game.equip("spear")
	check(game.in_hand() == "spear", "spear can be equipped once allowed")
	game.drop_weapon("spear")
	check(game.in_hand() == "" and not s.has("spear"), "drop_weapon unequips and removes spear from bag", [game.in_hand(), s.bag.spear])
