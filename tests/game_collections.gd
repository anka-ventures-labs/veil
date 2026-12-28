extends "res://tests/game_act4.gd"
## Both ordinary time and a night's rest used to put the same two
## collectors back on the street, armed with police authority.
func play() -> void:
	land = "capital"
	for overnight: bool in [false, true]:
		await _at("ear_qi", "men")
		var a: Node3D = game.scenes.actor("collectors.one")
		var b: Node3D = game.scenes.actor("collectors.two")
		await put(game.ways.nearest(game.scenes.middle("collectors") + Vector3(3, 0, -4)))
		check(await _beat("collectors", 70.), "win the street fight with unarmed strikes")
		await seconds(.8)
		check(now("ear_qi") == "qi_back", "take the good news to Qi", now("ear_qi"))
		if not (is_instance_valid(a) and is_instance_valid(b)): return
		for who: Node3D in [a,b]:
			var body: Dictionary = game.bodies.row_of(who)
			check(not body.is_empty() and game.bodies.unreported(body), "knocked out, no warrant")
			if body.is_empty(): return
			if not overnight: body.wakes = game.state.elapsed + .3
		if overnight:
			game.reach.carry(a)
			game.scenes.strike("collectors")
			game.wait_until(8., false)
			await seconds(.4)
			check(game.player.carrying == a and not a.up(), "already carrying one when the stage closes")
			game.reach.put_down()
		await seconds(1.2)
		for actor: Variant in [a, b]:
			if is_instance_valid(actor):
				check(not actor in game.watch.guards and not actor.active() and actor.attacks == 0., "recover and leave, no second hunt")
				check(game.bodies.row_of(actor).is_empty(),"no duplicate body after recovery")
			else: check(true,"has left the city")
		check(game.scenes.actor("collectors.one") == null and game.scenes.actor("collectors.two") == null, "neither keeps a post")
		check(game.watch.heat().level == 0, "no warrant for defending Qi", game.watch.heat())
		game.scenes.strike("collectors")
		await seconds(.25)
