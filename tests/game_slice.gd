extends "res://tests/game_lab.gd"
## The whole thing once, as somebody might play it: off the lookout, through
## the market, seen, hunted, away, a takedown, a shot, a save, and out by the
## south gate. Legs and keys only, in the city as it is, watch and crowd and all.


func play() -> void:
	part("The opening")
	game.new_campaign("traveller")
	var p: Node3D = game.player
	p.puppet = true
	await _step_to(p.global_position + Vector3(-3.0, 0, 0))
	press("aim")
	check(not await until(func() -> bool: return game.watch.guards.any(func(g: Node3D) -> bool: return g.seen or g.mind in [g.Mind.HUNT, g.Mind.CHALLENGE]), 60.0), "a minute at the rail with the scope up draws nobody")
	press("aim", false)
	game.new_campaign("traveller")
	p = game.player
	p.puppet = true
	var step := func() -> String: return game.opening.step().get("id", "done")
	await seconds(0.5)
	check(p.on_lookout() and step.call() == "look", "begins on the lookout", step.call())
	await _step_to(p.global_position + Vector3(-3.0, 0, 0))
	press("aim")
	var face: Node3D
	for who: Node3D in game.crowd.people + game.watch.guards:
		if who.visible and game.clear(p.eye(), who.eye()) and (face == null or who.away < face.away): face = who
	check(face != null, "there is a face to look at")
	for i in 40:
		if step.call() not in ["look", "name"]: break
		aim_at(face.global_position + Vector3(0, 1.1, 0))
		await seconds(0.1)
	check(step.call() == "coat", "the scope and the name are learnt by using them", step.call())
	press("aim", false)
	var chest: Dictionary = game.marks.of("chest").filter(func(m: Dictionary) -> bool: return m.at.y > 4.0)[0]
	await _step_to(chest.at)
	check(use_named("Search the chest"), "the coat is in the chest")
	game.change_clothes("townsman")
	await seconds(6.0)
	if p.armed: press("draw")
	await seconds(0.5)
	check(step.call() == "down", "changed, and the rifle away", step.call())
	var ladder: Dictionary = game.marks.of("ladder").filter(func(m: Dictionary) -> bool: return m.at.distance_to(p.global_position) < 14.0)[0]
	await _step_to(ladder.at - Vector3(sin(ladder.yaw), 0, cos(ladder.yaw)) * 1.3)
	check(use_named("Climb down"), "the ladder is taken")
	p.wish = Vector2(0, 1)
	await until(func() -> bool: return p.doing != "ladder", 12.0)
	p.wish = Vector2.ZERO
	await seconds(0.3)
	check(step.call() == "crowd", "and the street is reached", step.call())
	part("The market")
	var most := 0.0
	var ok := await walk_to(Vector3(30, 0, 0), false, 1.5)
	check(ok and game.state.health == 100.0 and not game.watch.hunted(), "a stranger in a coat walks the market unharmed", p.global_position)
	for i in 10:
		var crowd_at: Vector3 = _thick()
		await walk_to(crowd_at, false, 1.2, 20.0)
		await seconds(1.0)
		if game.disguise.blended: break
	check(game.state.know("did.blended"), "and gets lost in a crowd", game.disguise.blended)
	part("Seen")
	var g := _nearest_guard()
	await walk_to(g.global_position, false, 7.0, 60.0)
	p.yaw = 0.0
	# In plain sight, wherever his beat was taking him.
	g.halt()
	g.turn_to(g.Mind.CALM)
	g.rotation.y = atan2(g.global_position.x - p.global_position.x, g.global_position.z - p.global_position.z)
	game.draw_rifle(true)
	check(await until(func() -> bool: return game.watch.hunted(), 12.0), "a drawn rifle brings the watch", g.Mind.keys()[g.mind])
	game.save("1")
	game.draw_rifle(false)
	for g2: Node3D in game.watch.guards: most = maxf(most, g2.meter)
	part("Away")
	var hay: Array = game.marks.of("hide").duplicate()
	hay.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_to(p.global_position) > b.at.distance_to(p.global_position))
	var far: Dictionary = hay.filter(func(m: Dictionary) -> bool: return m.at.distance_to(p.global_position) < 110.0 and game.ways.nearest(m.at).distance_to(m.at) < 3.0)[0]
	p.puppet = true
	await walk_to(game.ways.nearest(far.at), true, 1.0, 60.0)
	if use_named("Hide in the hay"): await seconds(1.0)
	check(p.hidden or p.gone, "runs for a hay cart", [p.global_position, game.state.health])
	var free: bool = await until(func() -> bool: return not game.watch.hunted() and not p.gone, 90.0)
	check(free, "and the hunt loses its way", game.state.health)
	part("Loading back into the chase")
	check(game.load_save("1") and game.watch.hunted(), "the hunt is still on after loading")
	p = game.player
	p.puppet = true
	game.watch.forget_all()
	part("A takedown and a shot")
	game.state.health = 100.0
	# The save was made with the rifle out, and others would see it.
	game.draw_rifle(false)
	g = _lonely()
	await empty_streets([g])
	g.halt()
	g.turn_to(g.Mind.CALM)
	g.duty = {"kind": "post", "at": g.global_position, "yaw": g.rotation.y + PI}
	await put(game.ways.nearest(g.global_position - g.forward() * 1.0))
	aim_at(g.eye())
	game.reach.look()
	press("takedown")
	await seconds(0.4)
	press("takedown", false)
	check(await until(func() -> bool: return g.life == g.Life.OUT, 5.0), "a guard is put to sleep", [game.reach.grip.get("label"), g.global_position.distance_to(p.global_position), p.doing, g.Mind.keys()[g.mind]])
	check(use_named("Search the body") and "watchman" in game.state.clothes, "and lends his coat")
	var jin: Node3D = game.court.who("jin")
	game.state.hour = 9.0
	game.watch.forget_all()
	game.court.settle()
	await seconds(0.3)
	var from: Vector3 = Vector3.INF
	for i in 24:
		var q: Vector3 = game.ways.nearest(jin.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * 11.0)
		if game.clear(q + Vector3(0, 1.62, 0), jin.global_position + Vector3(0, 1.1, 0)): from = q
	check(from != Vector3.INF, "Jin Luo can be seen from somewhere", jin.global_position)
	if from != Vector3.INF:
		await put(from)
		game.draw_rifle(true)
		p.scoped = true
		await until(func() -> bool: return p.doing == "", 3.0)
		for i in 4:
			aim_at(jin.global_position + Vector3(0, 1.1, 0))
			p.pitch -= game.view.sway.y
			p.yaw -= game.view.sway.x
			game.view.tick(0.0)
			game.rifle.fire()
			await seconds(2.0)
			if not jin.up(): break
		check(game.state.fates.get("jin") == "dead", "and shot", game.state.fates)
	part("Leaving")
	game.watch.forget_all()
	await put(game.ways.nearest(Vector3(0, 0, 164)))
	check(use_named("Leave Lingzhou") and game.page == "leave", "the south gate lets him out")
	var told: Array[String] = game.finish()
	check(told.size() > 5, "and the city is told on the way", told.size())
	game.to_title()
	check(game.page == "title" and p != game.player, "back to the title")


## A few steps over a platform with no walkable map on it.
func _step_to(at: Vector3) -> void:
	var p: Node3D = game.player
	for i in 240:
		var d := at - p.global_position
		d.y = 0.0
		if d.length() < 0.9: break
		p.yaw = atan2(-d.x, -d.z)
		p.wish = Vector2(0, -1)
		await physics_frame
	p.wish = Vector2.ZERO
	await seconds(0.3)


func _thick() -> Vector3:
	var best := Vector3.ZERO
	var most := -1
	for who: Node3D in game.crowd.people:
		if who.away > 60.0: continue
		var n: int = game.around(who.global_position, 4.0).size()
		if n > most:
			most = n
			best = who.global_position
	return best


func _nearest_guard() -> Node3D:
	var best: Node3D
	for g: Node3D in game.watch.guards:
		if g.up() and g.visible and g.global_position.y < 3.0 and (best == null or g.away < best.away): best = g
	return best


## Somebody on the ground with as few of the watch about as can be.
func _lonely() -> Node3D:
	var best: Node3D
	var least := 99
	for g: Node3D in game.watch.guards:
		if not g.up() or not g.visible or g.global_position.y > 2.0 or g.duty.kind == "escort": continue
		var n: int = game.around(g.global_position, 20.0).filter(func(o: Node3D) -> bool: return o.is_in_group("watch")).size()
		if n < least:
			least = n
			best = g
	return best
