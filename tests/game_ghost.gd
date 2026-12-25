extends "res://tests/game_lab.gd"
## The stealth of a hunter and a hunted man: who climbs after him, how a shot
## is searched for, what being taken costs, an arm round a neck, and what
## people do for him or against him.

const OPEN := Vector3(0, 0, 40)
const Climbs := preload("res://game/watch/climbs.gd")
const Stealth := preload("res://ui/stealth.gd")


class Tale:
	extends RefCounted
	var fear := 0.0
	var known := 0.0


func play() -> void:
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a != "world")
	for what: String in ["climb", "kick", "sweep", "memory", "taken", "hours", "grab", "hands", "crowd", "trust", "talk", "saves"]:
		if only.is_empty() or what in only: await call("_" + what)


func _alone(hour := 10.0, clothes := "townsman") -> void:
	await fresh(hour, clothes)
	await empty_streets()


## The lookout on the avenue in the south, away from everything.
func _tower() -> Dictionary:
	for l: Dictionary in game.marks.of("ladder"):
		if absf(l.at.x) < 1.0: return l
	return game.marks.of("ladder")[0]


func _men(n: int, at: Vector3, bow := false) -> Array:
	var out: Array = []
	for i in n: out.append(one_guard(game.ways.nearest(at + Vector3(i * 1.6 - n * 0.8, 0, 0)), 0.0, bow))
	return out


func _on(top: Vector3) -> Array:
	return game.watch.guards.filter(func(g: Node3D) -> bool: return g.up() and g.global_position.y > top.y - 1.5 and Vector2(g.global_position.x - top.x, g.global_position.z - top.z).length() < 6.0)


# ------------------------------------------------------------------ the hunt

func _climb() -> void:
	part("Up after him")
	await _alone(10.0, "field")
	var l := _tower()
	var top := Climbs.top(l)
	var out := Vector3(sin(l.yaw), 0, cos(l.yaw))
	check(game.watch.climbs.way_to(top).get("at", Vector3.INF) == l.at and game.watch.climbs.way_to(OPEN).is_empty(), "a lookout is reached by its ladder, a street on foot")
	var men := _men(5, l.at + out * 9.0)
	# The bowman is the nearest to it, and still not the one who goes.
	men.append(one_guard(game.ways.nearest(l.at + out * 3.0), 0.0, true))
	await put(top - out * 1.6)
	game.draw_rifle(true)
	game.watch._runner_wait[men[0].ward] = 999.0
	for g: Node3D in men: g.spot()
	var most := {"up": 0, "rungs": 0, "near": 0}
	for i in 200:
		await seconds(0.1)
		game.state.health = game.State.FULL
		most.up = maxi(most.up, _on(top).size())
		most.rungs = maxi(most.rungs, men.filter(func(g: Node3D) -> bool: return g.climbing != null).size())
		if _on(top).size() >= 2: break
	check(most.up >= 2, "two of the watch come up the ladder", most)
	check(most.rungs == 1, "one at a time")
	var below: Array = men.filter(func(g: Node3D) -> bool: return g.global_position.y < 2.0)
	check(below.size() == men.size() - 2, "the others stay under it", below.size())
	var foot: int = below.filter(func(g: Node3D) -> bool: return Vector2(g.global_position.x - l.at.x, g.global_position.z - l.at.z).length() < 2.0).size()
	check(foot <= 1, "and do not crowd its foot", foot)
	check(men[5].global_position.y < 2.0, "the bowman covers from the ground")
	await until(func() -> bool: return game.state.health < game.State.FULL, 8.0)
	check(game.state.health < game.State.FULL or game.player.gone, "a lookout is no refuge", game.state.health)
	# He goes, and they come down again.
	await put(game.ways.nearest(OPEN + Vector3(0, 0, -60)))
	game.draw_rifle(false)
	for g: Node3D in men:
		g.meter = 0.0
		g.known_at = -99.0
	check(await until(func() -> bool: return _on(top).is_empty(), 90.0), "and when he is gone they come down", _on(top).size())
	check(await until(func() -> bool: return men.all(func(g: Node3D) -> bool: return g.mind == g.Mind.CALM and g.global_position.distance_to(g.duty.at) < 2.0), 150.0), "to their places", men.map(func(g: Node3D) -> Array: return [g.Mind.keys()[g.mind], snappedf(g.global_position.distance_to(g.duty.at), 0.1)]))
	if game.greybox: return
	# A roof with no ladder.
	await _alone(10.0, "field")
	var roof := Vector3.INF
	for b: Dictionary in game.world.plan.buildings:
		if not (b.type as String).begins_with("house_wing"): continue
		var on: Vector3 = game.ways.nearest(Vector3(b.at[0], 4.0, b.at[2]))
		var way: Dictionary = game.watch.climbs.way_to(on)
		if on.y > 2.6 and way.has("at"):
			roof = on
			break
	check(roof != Vector3.INF, "some roofs can be got onto with a leg up", roof)
	if roof == Vector3.INF: return
	var foot_at: Vector3 = game.watch.climbs.way_to(roof).at
	men = _men(2, foot_at)
	await put(roof)
	game.draw_rifle(true)
	game.watch._runner_wait[men[0].ward] = 999.0
	for g: Node3D in men: g.spot()
	check(await until(func() -> bool: return men.any(func(g: Node3D) -> bool: return g.global_position.y > 2.2 and g.climbing == null), 40.0), "and they get onto it", men.map(func(g: Node3D) -> Vector3: return g.global_position))
	check(await until(func() -> bool: return game.state.health < game.State.FULL, 25.0), "and at him", game.state.health)


func _kick() -> void:
	part("At the top of a ladder")
	for how: String in ["tap", "hold"]:
		await _alone(10.0, "field")
		var l := _tower()
		var top := Climbs.top(l)
		var g: Node3D = _men(1, l.at + Vector3(sin(l.yaw), 0, cos(l.yaw)) * 3.0)[0]
		await put(top)
		game.watch._runner_wait[g.ward] = 999.0
		g.search_at(top, 60.0)
		check(await until(func() -> bool: return g.climbing != null and g.global_position.y > top.y - 2.6, 25.0), "a man comes up", g.global_position)
		game.reach.look()
		check(game.reach.grip.get("how") == "ladder", "and can be got at from above", game.reach.grip.get("label"))
		# The left button kicks, F grabs.
		press("fire" if how == "tap" else "takedown")
		press("fire" if how == "tap" else "takedown", false)
		if how == "hold": await seconds(0.4)
		await seconds(0.2)
		if how == "hold":
			check(game.player.holding == g and g.up(), "hauled up and held")
			game.reach.grab.lost()
		else:
			await seconds(1.5)
			check(g.life == g.Life.DEAD and g.global_position.y < 1.0, "kicked, he falls two storeys, and dies of it", [g.life, g.global_position.y])
			check(not game.watch.climbs.clear_for(_men(1, l.at)[0], game.watch.climbs.way_to(top)), "and nobody is keen to be next")


func _sweep() -> void:
	part("After a shot")
	await _alone(10.0, "field")
	var men := _men(3, Vector3(0, 0, 0)) + _men(3, Vector3(2, 0, -30))
	var idle: Node3D = _men(1, Vector3(135, 0, -150))[0]
	var from := Vector3(0, 1.6, 150)
	await put(game.ways.nearest(Vector3(60, 0, 120)))
	game.watch.shot(from, Vector3(0, 1.0, -20))
	await seconds(3.0)
	var hunt: RefCounted = game.watch.hunt
	check(hunt.parties.size() == 2 and hunt.parties.all(func(p: Dictionary) -> bool: return p.men.size() in [2, 3]), "they form up in threes", hunt.parties.map(func(p: Dictionary) -> int: return p.men.size()))
	check(idle.mind == idle.Mind.CALM, "a man who heard nothing keeps his post")
	check(hunt.line.sectors.size() == 12 and hunt.line.sectors[-1].at.z > 350.0, "the line runs on for 450 metres", hunt.line.sectors[-1].at)
	var err := absf(rad_to_deg(Vector3(hunt.line.back).signed_angle_to(Vector3.BACK, Vector3.UP)))
	check(err > 3.0 and err < 15.0, "roughly the right way", err)
	game.watch.shot(from, Vector3(0, 1.0, -20))
	check(absf(rad_to_deg(Vector3(hunt.line.back).signed_angle_to(Vector3.BACK, Vector3.UP))) <= 7.1, "a second round from there shows it better")
	var far := 0.0
	var apart := 0
	for i in 160:
		await seconds(1.0)
		for g: Node3D in men: far = maxf(far, g.global_position.z)
		for p: Dictionary in hunt.parties:
			if p.men.size() > 1 and p.men.all(func(g: Node3D) -> bool: return g.global_position.distance_to(p.men[0].global_position) < 25.0): apart += 1
		if far > 130.0: break
	check(far > 130.0, "they work back along it", far)
	check(apart > 20, "side by side", apart)
	check(hunt.line.sectors.filter(func(s: Dictionary) -> bool: return s.done).size() >= 3, "one stretch after another")
	hunt.line.left = 0.1
	check(await until(func() -> bool: return hunt.parties.is_empty() and men.all(func(g: Node3D) -> bool: return g.party.is_empty() and g.mind != g.Mind.SEARCH), 10.0), "and it is called off")
	# From a lookout, with men near enough to hear where.
	await _alone(10.0, "field")
	var l := _tower()
	var top := Climbs.top(l)
	men = _men(4, l.at + Vector3(sin(l.yaw), 0, cos(l.yaw)) * 25.0)
	await put(top - Vector3(sin(l.yaw), 0, cos(l.yaw)))
	game.watch.shot(top + Vector3(0, 1.6, 0), Vector3(0, 1.0, -60))
	check(game.watch.hunt.likely(top + Vector3(10, 1.6, 4)).distance_to(top) < 3.0 and game.watch.hunt.likely(OPEN + Vector3(0, 1.6, 0)).y < 2.0, "a noise from high up beside a platform is put on the platform")
	check(await until(func() -> bool: return _on(top).size() > 0, 45.0), "a shot from a platform brings them up it, unseen as he is", men.map(func(g: Node3D) -> Vector3: return g.global_position.round()))


func _memory() -> void:
	part("Places remembered")
	await fresh(10.0)
	var l := _tower()
	var top := Climbs.top(l)
	for g: Node3D in game.watch.guards.duplicate():
		if g.duty.kind == "post" and g.duty.at.distance_to(top) < 9.0:
			game.watch.guards.erase(g)
			g.free()
	var hunt: RefCounted = game.watch.hunt
	check(game.watch.suspicion_of(top) == 0.0, "nobody thinks of it")
	await put(game.ways.nearest(Vector3(-100, 0, 132)))
	hunt._mind(top)
	hunt._mind(top + Vector3(1, 0, 0))
	check(hunt.minded.size() == 1 and hunt.minded[0].count == 1.0, "two rounds at once are one use")
	game.state.elapsed += 200.0
	hunt._mind(top)
	check(hunt.minded[0].count == 2.0 and game.watch.suspicion_of(top) > 0.7 and game.watch.suspicion_of(OPEN) < 0.2, "a second time is a habit", [game.watch.suspicion_of(top), game.watch.suspicion_of(OPEN)])
	var kept := func() -> Array: return game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.has("keeps"))
	check(await until(func() -> bool: return kept.call().size() == 2, 5.0), "two men are told off to watch it", kept.call().size())
	check(await until(func() -> bool: return _on(top).filter(func(g: Node3D) -> bool: return g.climbing == null).size() == 1, 200.0), "one goes up", kept.call().map(func(g: Node3D) -> Vector3: return g.global_position.round()))
	game.save("2")
	game.load_save("2")
	hunt = game.watch.hunt
	check(hunt.minded.size() == 1 and kept.call().size() == 2 and _on(top).any(func(g: Node3D) -> bool: return g.duty.has("keeps")), "a save keeps it", [hunt.minded, kept.call().size()])
	game.wait_until(game.state.hour, false)
	check(hunt.minded.size() == 1 and kept.call().is_empty(), "after a day they are sent back to their rounds", [hunt.minded, kept.call().size()])
	game.wait_until(game.state.hour, false)
	game.wait_until(game.state.hour, false)
	game.wait_until(game.state.hour, false)
	check(hunt.minded.is_empty(), "and in four it is forgotten")


# --------------------------------------------------------------- being taken

func _taken() -> void:
	part("Taken")
	await fresh(10.0)
	give_guns(["rifle"])
	await put(Vector3(-30, 0, 60))
	var s: RefCounted = game.state
	s.bag.coin = 21
	s.bag.rounds = 9
	s.bag.medicine = 2
	game.draw_rifle(true)
	var had: int = s.bag.rounds + game.rifle.gun.count()
	var lost: Dictionary = game.watch.taken("beaten")
	check(lost.items.get("rifle") == 1 and lost.items.get("rounds") == had and s.bag.rounds == 0 and game.rifle.gun.count() == 0, "the rifle and every round are gone", lost)
	check(lost.coin == 11 and s.bag.coin == 10 and s.bag.medicine == 2, "and half the coin, but not the bandages")
	check(s.evidence.place == "yamen" and game.zones.at(s.evidence.at, 0.0).tag == "yamen", "to the yamen, which is nearer", s.evidence.at)
	check(game.watch.strongroom(Vector3(90, 0, -60)).place == "barracks", "from the north-east it is the barracks")
	check(game.disguise.described.townsman > s.elapsed + 0.9 * 1440.0, "the coat is known for a day")
	game.player.armed = false
	game.draw_rifle(true)
	check(not game.player.armed and game.watch.seized("rifle"), "he has nothing to draw")
	s.bag.rounds = 2
	game.watch.taken("beaten")
	check(s.evidence.items.rounds == had + 2 and s.evidence.place == "yamen", "a second time it goes into the same chest", s.evidence.items)
	game.save("2")
	game.load_save("2")
	s = game.state
	check(s.evidence.get("items", {}).get("rounds") == had + 2, "a save knows where it is", s.evidence)
	await empty_streets()
	game.player.puppet = true
	await put(game.ways.nearest(s.evidence.at))
	check(use_named("Take back"), "the chest can be opened")
	await seconds(2.6)
	check(s.evidence.is_empty() and s.bag.rounds == had + 2 and not game.watch.seized("rifle"), "and all of it is his again", s.bag.rounds)
	game.draw_rifle(true)
	check(game.player.armed, "rifle and all")
	# The whole way round, through the fall.
	await _alone(10.0)
	game.draw_rifle(true)
	var day: int = game.state.day
	game.player.hurt(500.0, Vector3.ZERO)
	await seconds(4.0)
	check(not game.player.gone and game.state.day == day + 1 and game.watch.seized("rifle") and game.state.health > 0.0, "beaten down he wakes a day later without it", [game.state.day, game.state.evidence])


func _hours() -> void:
	part("Waiting it out")
	await _alone(10.0)
	game.watch.wards["Old Quarter"] = 90.0
	game.watch.city = 200.0
	game.watch.alert_ward("Old Quarter", "drum")
	game.disguise.describe("townsman", game.state.elapsed)
	game.wait_until(11.0, false)
	check(game.watch.alarmed("Old Quarter") and game.watch.city > 100.0, "an hour does not quiet the drum", [game.watch.wards, game.watch.city])
	await seconds(0.3)
	check(game.disguise.offence > 0.4, "nor is the coat forgotten", game.disguise.why)
	game.wait_until(16.0, false)
	check(not game.watch.alarmed_anywhere() and game.watch.wary("Old Quarter") > 0.2, "by the afternoon the drum is still and the ward is not at ease", game.watch.wary("Old Quarter"))
	game.wait_until(10.0, true)
	await seconds(0.3)
	check(game.watch.wary("Old Quarter") == 0.0 and game.disguise.offence < 0.1, "by the next day it is over", [game.watch.unrest, game.disguise.why])
	var lit := 0.0
	var dark := 0.0
	await fresh(23.0)
	var g := _nearest_beat()
	var road: Vector3 = g.duty.points[0]
	check(game.watch.chance_found(road) > game.watch.chance_found(game.ways.nearest(Vector3(-110, 0, 145))), "a body on a round is found before one in a yard", [game.watch.chance_found(road), game.watch.chance_found(game.ways.nearest(Vector3(-110, 0, 145)))])
	var lamps: Array = game.world.lamps.filter(func(m: Dictionary) -> bool: return m.lit and m.at.y < 4.0 and absf(m.at.x) < 60.0 and absf(m.at.z) < 60.0)
	var i: int = game.world.lamps.find(lamps[0])
	var under: Vector3 = game.ways.nearest(Vector3(lamps[0].at.x, 0, lamps[0].at.z))
	lit = game.watch.chance_found(under)
	game.set_lamp(i, false)
	dark = game.watch.chance_found(under)
	check(dark <= lit, "and in the dark later than in the light", [lit, dark])
	var dead := one_guard(road, 0.0)
	game.killed(dead, Vector3.ZERO, "knife")
	await put(game.ways.nearest(Vector3(100, 0, 150)))
	game.wait_until(12.0, false)
	check(game.bodies.row_of(dead).found, "one left in the road was found while he slept")


func _nearest_beat() -> Node3D:
	return game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "beat" and g.duty.id == "market_east")[0]


# ------------------------------------------------------------------ the hands

func _grab() -> void:
	part("An arm round his neck")
	await _alone()
	var g := one_guard(OPEN + Vector3(0, 0, -1.1), 0.0)
	var ear := one_guard(OPEN + Vector3(0, 0, -9), 0.0)
	await put(OPEN)
	var hold := func() -> void:
		game.reach.look()
		press("takedown")
		press("takedown", false)
		await seconds(0.4)
	await hold.call()
	var p: Node3D = game.player
	check(p.holding == g and g.up() and ear.mind == ear.Mind.CALM, "held, and unheard nine metres off", ear.Mind.keys()[ear.mind])
	check(game.disguise.offence > 0.9 or await until(func() -> bool: return game.disguise.offence > 0.9, 0.3), "it looks like what it is")
	var from: Vector3 = p.global_position
	p.wish = Vector2(0, 1)
	await seconds(3.0)
	p.wish = Vector2.ZERO
	var went: Vector3 = p.global_position - from
	check(went.z > 1.8 and went.z < 3.2 and g.global_position.distance_to(p.global_position) < 0.6, "he is walked backwards, slowly", [went.z, g.global_position.distance_to(p.global_position)])
	check(g.forward().dot(p.forward()) > 0.95, "facing the same way")
	game.reach.look()
	check(game.reach.use.get("label", "").begins_with("Make him talk"), "he can be asked", game.reach.use.get("label"))
	use()
	await seconds(1.8)
	check(g.asked and game.spoken.any(func(s: Dictionary) -> bool: return s.who == g), "and says something", game.spoken.map(func(s: Dictionary) -> String: return s.text))
	game.reach.look()
	check(game.reach.use.is_empty() and p.holding == g, "once")
	# A bolt from in front goes into him, and his friends would rather not.
	var bow := one_guard(p.global_position + Vector3(0, 0, -16), PI, true)
	var shots: int = game.cues.played.get("twang", 0)
	bow.spot()
	game.watch._runner_wait[bow.ward] = 99.0
	game.reach.grab.left = 20.0
	await seconds(4.0)
	check(bow.mind == bow.Mind.HUNT and game.cues.played.get("twang", 0) == shots and p.holding == g, "a bowman holds his shot while there is a man in the way")
	game.watch.guards.erase(bow)
	bow.free()
	var health: float = game.state.health
	game.bolts.loose(ear, p.chest() + Vector3(0, 0.1, -8), p.chest(), Vector3.ZERO)
	await seconds(0.6)
	check(g.life == g.Life.DEAD and game.state.health == health and p.holding == null, "a bolt from the front hits the shield", [g.life, game.state.health])
	for what: String in ["sleep", "knife", "go", "slips"]:
		await _alone()
		g = one_guard(OPEN + Vector3(0, 0, -1.1), 0.0)
		p = game.player
		await put(OPEN)
		await hold.call()
		match what:
			"sleep":
				press("fire")
				press("fire", false)
				await seconds(2.2)
				check(g.life == g.Life.OUT and p.holding == null and not p.taking, "put to sleep")
			"knife":
				game.state.facts["has.knife"] = true
				press("kill")
				press("kill", false)
				check(p.holding == g and p.knife, "the knife comes out while he is held")
				press("fire")
				press("fire", false)
				await seconds(1.0)
				check(g.life == g.Life.DEAD and game.state.tally.killed == 1, "or killed")
			"go":
				press("jump")
				check(g.up() and p.holding == null and g.held_by == null, "or let go")
				check(await until(func() -> bool: return g.active(), 3.0), "and then he remembers it", g.Mind.keys()[g.mind])
			"slips":
				game.reach.grab.left = 0.2
				await seconds(0.5)
				check(p.holding == null and g.up(), "held too long he twists loose")


func _hands() -> void:
	part("Other ways to a man")
	await _alone()
	# From the hay.
	var hay: Dictionary = game.marks.of("hide")[0]
	var g := one_guard(game.ways.nearest(hay.at + Vector3(0, 0, 1.5)), 0.0)
	game.player.hide_in(hay.at)
	await seconds(0.3)
	game.reach.look()
	check(game.reach.grip.get("how") == "hay", "a man by the hay is in reach", g.global_position.distance_to(hay.at))
	press("fire")
	press("fire", false)
	check(g.life == g.Life.OUT and game.bodies.row_of(g).hidden and game.player.hidden, "and goes into it")
	# From a ledge: the first step of a platform stands in for a low roof.
	await _alone()
	var l := _tower()
	var top := Climbs.top(l)
	if game.greybox or true:
		g = one_guard(game.ways.nearest(l.at + Vector3(sin(l.yaw), 0, cos(l.yaw)) * 0.3), l.yaw + PI)
		await put(top)
		var p: Node3D = game.player
		# Lowered to four metres, on a shelf put there for it.
		var shelf := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(2, 0.2, 2)
		shelf.add_child(shape)
		game.add_child(shelf)
		shelf.global_position = OPEN + Vector3(0, 3.4, 0)
		g.jump_to(OPEN + Vector3(0, 0, -1.5))
		g.duty.at = g.global_position
		g.rotation.y = 0.0
		p.global_position = OPEN + Vector3(0, 3.55, -0.7)
		p.velocity = Vector3.ZERO
		await seconds(0.4)
		game.reach.look()
		check(game.reach.grip.get("how") == "ledge", "a man under a ledge can be dropped on", [game.reach.grip.get("label"), p.global_position])
		var health: float = game.state.health
		press("fire")
		press("fire", false)
		await seconds(1.0)
		check(g.life == g.Life.OUT and p.global_position.y < 0.6 and game.state.health == health, "and breaks the fall", [g.life, p.global_position.y, game.state.health])
		shelf.queue_free()
	# Whistling.
	await _alone()
	var near := one_guard(OPEN + Vector3(0, 0, -10), 0.0)
	var pal := one_guard(OPEN + Vector3(3, 0, -11), 0.0)
	var far := one_guard(OPEN + Vector3(0, 0, -20), 0.0)
	await put(OPEN)
	press("whistle")
	await seconds(1.0)
	check(near.mind == near.Mind.CURIOUS and pal.mind == pal.Mind.CALM and far.mind == far.Mind.CALM, "a whistle brings one of three", [near.mind, pal.mind, far.mind])
	# Lamps.
	await _alone(22.0)
	var lit: Array = game.world.lamps.filter(func(m: Dictionary) -> bool: return m.lit)
	var lamp: Dictionary = lit[0]
	game.watch.shot(lamp.at + Vector3(20, 0, 0), lamp.at - Vector3(20, 0, 0))
	check(not lamp.lit, "a bullet puts out a lamp")
	lamp = lit[5]
	game.throwing.launch("stone", lamp.at + Vector3(0, 0.3, 1.5), Vector3(0, 0.5, -12))
	await seconds(0.3)
	check(not lamp.lit, "and so does a stone")
	check(Stealth.step(0.1) == 0 and Stealth.step(0.35) == 1 and Stealth.step(0.8) == 2, "light is read in three steps")
	check(Stealth.seen_from(0.1, false, 0.0) < 0.5 * Stealth.seen_from(0.9, false, 0.0), "and they mean something", [Stealth.seen_from(0.1, false, 0.0), Stealth.seen_from(0.9, false, 0.0)])


# ---------------------------------------------------------------- the people

func _crowd() -> void:
	part("Company")
	await fresh(16.5)
	var most := 0
	var line := {}
	for id: String in ["market_e", "temple", "east", "quay"]:
		var f: Dictionary = game.crowd.fields.filter(func(o: Dictionary) -> bool: return o.id == id)[0]
		var b: Array = f.box
		game.state.hour = 16.5
		await put(game.ways.nearest(Vector3((b[0] + b[2]) * 0.5, 0, (b[1] + b[3]) * 0.5)))
		game.crowd.fill()
		await seconds(12.0)
		var hit := 0
		for i in 500:
			var at := Vector3(randf_range(b[0], b[2]), 0, randf_range(b[1], b[3]))
			if game.crowd.people.filter(func(p: Node3D) -> bool: return p.up() and p.global_position.distance_to(at) <= 4.5).size() >= 3: hit += 1
		line[id] = hit / 5
		most = maxi(most, game.crowd.people.size())
	check(line.market_e >= 30 and line.market_e <= 65, "a third to half of the market hides a man", line)
	check(line.temple >= 15 and line.east >= 15 and line.quay >= 15, "and the temple, the east street and the quay are of use")
	check(most <= game.crowd.EVER, "with no more than seventy people", most)
	await put(game.ways.nearest(Vector3(100, 0, 0)))
	var before: int = game.crowd._count(game.crowd.fields.filter(func(o: Dictionary) -> bool: return o.id == "quay_s")[0])
	await seconds(45.0)
	var east: Dictionary = game.crowd.fields.filter(func(o: Dictionary) -> bool: return o.id == "east")[0]
	check(game.crowd._count(east) >= 8, "they are where he goes, without a new hour", [game.crowd._count(east), before])
	await _alone()
	await put(OPEN)
	check(game.disguise.degree == 0.0, "alone is alone")
	var folk: Array = []
	for i in 3:
		var p: Node3D = game.crowd.add("townsman", OPEN + Vector3(1.2 * i - 1.2, 0, -5.6))
		p.field = {"id": "", "what": "walk", "box": [-3, 35, 3, 45]}
		p.home = OPEN
		p.add_to_group("townsfolk")
		p.mood = p.Mood.BUSY
		p._rest = 60.0
		folk.append(p)
	await seconds(0.4)
	check(game.disguise.degree > 0.35 and not game.disguise.blended, "at the edge of a crowd he is half hidden", game.disguise.degree)
	game.crowd.dismiss(folk[2])
	await put(OPEN + Vector3(0, 0, -4.0))
	await seconds(0.3)
	check(not game.disguise.blended, "two are not enough to stand among", game.disguise.degree)
	for i in 2: folk[i].go(OPEN + Vector3(0, 0, -34), 1.2)
	game.player.wish = Vector2(0, -1)
	await seconds(2.5)
	check(game.disguise.blended and game.player.speed() < 1.8, "but enough to walk with, in step", [game.disguise.degree, game.player.speed()])
	game.player.wish = Vector2.ZERO


func _trust() -> void:
	part("How a ward stands to him")
	var ward: String = game.world.district(OPEN)
	var tells := {}
	for level in range(-3, 4):
		await _alone()
		game.state.trust[ward] = level
		one_guard(OPEN + Vector3(0, 0, -45), 0.0)
		await put(OPEN)
		tells[level] = 0
		for i in 160:
			var p: Node3D = game.crowd.add("townsman", OPEN + Vector3(0, 0, -6))
			p.home = OPEN
			p.add_to_group("townsfolk")
			p.mood = p.Mood.BUSY
			p.fright(OPEN, true)
			tells[level] += int(p.mood == p.Mood.TELL)
			game.crowd.dismiss(p)
	check(tells[-3] == 160 and tells[-1] > tells[0] and tells[0] > tells[1] and tells[2] == 0 and tells[3] == 0, "the better it stands the fewer tell", tells)
	var by := func(level: int) -> Node3D:
		game.state.trust[ward] = level
		var p: Node3D = game.crowd.add("townsman", OPEN + Vector3(0, 0, -4))
		p.home = OPEN
		p.field = {"id": "", "what": "walk", "box": [-3, 35, 3, 45]}
		p.add_to_group("townsfolk")
		p.mood = p.Mood.BUSY
		p._rest = 60.0
		p.rotation.y = PI
		p.face(OPEN)
		return p
	await _alone()
	await put(OPEN)
	game.disguise.described.townsman = 0.0
	one_guard(OPEN + Vector3(0, 0, -45), 0.0)
	var foe: Node3D = by.call(-3)
	check(await until(func() -> bool: return foe.mood == foe.Mood.TELL, 3.0), "at the worst they fetch the watch at sight of him")
	await _alone()
	await put(OPEN)
	var friend: Node3D = by.call(2)
	await seconds(0.3)
	game.draw_rifle(true)
	await seconds(1.2)
	check(friend.mood == friend.Mood.BUSY and friend.forward().z < 0.0, "at two they look away from a rifle", [friend.mood, friend.forward()])
	await _alone()
	await put(OPEN)
	friend = by.call(3)
	var g := one_guard(OPEN + Vector3(3, 0, -7), 0.0)
	g.search_at(OPEN + Vector3(2, 0, -7), 40.0)
	check(await until(func() -> bool: return g.known.distance_to(OPEN) > 25.0, 5.0), "at three the watch is sent the wrong way", g.known)
	for t: String in ["trader", "street"]:
		for level in [-3, -2, -1, 0]:
			game.state.trust["Silk Market"] = level
			var node: Dictionary = game.story.talks[t].nodes["distrusts" if t == "trader" else "distrust"]
			check(game.story.holds(node.when) == (level <= -2), "%s at %d %s" % [t, level, "will not talk" if level <= -2 else "talks"])


func _talk() -> void:
	part("What is told of the ghost")
	await _alone(23.0)
	check(game.watch.legend("fear") == 0.0 and game.watch.legend("known") == 0.0, "nothing, where nothing is told")
	var dark: Vector3 = game.ways.nearest(Vector3(-110, 0, 140))
	var tale := Tale.new()
	var runs := func(fear: float) -> int:
		tale.fear = fear
		var n := 0
		for i in 30:
			var g := one_guard(game.ways.nearest(OPEN), 0.0)
			n += int(g._bolts())
			game.watch.guards.erase(g)
			g.free()
		return n
	game.watch.told = tale
	check(runs.call(0.0) == 0 and runs.call(1.0) > 4, "in fear some run from a shot at night", [runs.call(0.0), runs.call(1.0)])
	tale.fear = 1.0
	var shy := one_guard(dark, 0.0)
	await put(game.ways.nearest(OPEN + Vector3(0, 0, 60)))
	shy.duty.at = dark
	shy._know(game.ways.nearest(dark + Vector3(12, 0, 0)))
	var spot: Vector3 = shy.global_position
	shy.turn_to(shy.Mind.CURIOUS)
	await seconds(5.0)
	check(shy.global_position.distance_to(spot) < 1.5, "one alone does not go into the dark", [shy.global_position.distance_to(spot), game.light_at(shy.known + Vector3(0, 1, 0))])
	tale.fear = 0.0
	shy.turn_to(shy.Mind.CALM)
	shy._know(game.ways.nearest(dark + Vector3(12, 0, 0)))
	shy.turn_to(shy.Mind.CURIOUS)
	await seconds(5.0)
	check(shy.global_position.distance_to(spot) > 3.0, "without the tale he does", shy.global_position.distance_to(spot))
	# Known, he is stopped and looked over, and let go.
	await _alone()
	game.watch.told = tale
	tale.known = 1.0
	var g := one_guard(OPEN + Vector3(0, 0, -6), PI)
	await put(OPEN)
	check(await until(func() -> bool: return g.mind == g.Mind.CHALLENGE, 30.0), "a stranger alone is stopped", [g.meter, g.Mind.keys()[g.mind]])
	check(await until(func() -> bool: return g.mind in [g.Mind.RETURN, g.Mind.CALM], 10.0) and game.state.health == game.State.FULL, "and sent on")
	await fresh(23.0)
	game.watch.told = tale
	tale.fear = 1.0
	var men: int = game.watch.guards.size()
	await seconds(25.0)
	var extra: Array = game.watch.guards.filter(func(o: Node3D) -> bool: return o.duty.has("extra"))
	# The boxes have no spare places to stand at.
	check(extra.size() >= 6 and (game.greybox or extra.any(func(o: Node3D) -> bool: return o.duty.kind == "post")) and extra.any(func(o: Node3D) -> bool: return o.duty.kind == "beat"), "more men stand about, and walk in threes", [men, extra.size()])


func _saves() -> void:
	part("Kept and brought up")
	await fresh(10.0)
	game.watch.alert_ward("Silk Market", "body")
	var g: Node3D = game.watch.guards[0]
	g.asked = true
	var dead: int = game.watch.guards[1].id
	game.killed(game.watch.guards[1], Vector3.ZERO, "knife")
	game.save("2")
	var data: Dictionary = game.Saves.read("2")
	game.load_save("2")
	check(game.watch.unrest.has("Silk Market") and game.watch.guards[0].asked, "wariness, and who has talked")
	# As a save looked before there was any of this.
	data.watch.erase("unrest")
	data.watch.erase("hunt")
	data.state.erase("evidence")
	for d: Dictionary in data.watch.guards:
		d.erase("asked")
		d.erase("passed")
	game.begin(data)
	await seconds(1.0)
	check(game.state.evidence.is_empty() and game.watch.hunt.minded.is_empty() and game.watch.unrest.is_empty() and not game.watch.by_id(dead).up(), "an older save has none of it and loads")
	# Half way up a ladder is no place to come back to.
	await _alone()
	var l := _tower()
	g = _men(1, l.at + Vector3(sin(l.yaw), 0, cos(l.yaw)) * 2.0)[0]
	g.search_at(Climbs.top(l), 60.0)
	await until(func() -> bool: return g.climbing != null and g.global_position.y > 3.0, 20.0)
	check(g.pack().at.y < 0.5, "a man on a ladder is saved at its foot", g.pack().at)
