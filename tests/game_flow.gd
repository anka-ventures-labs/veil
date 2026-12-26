extends "res://tests/game_fight.gd"
## Exercise the real character controller, rig and guard on the physics frame
## on which damage is applied, including when rendering at a lower rate.


func play() -> void:
	await _contacts()
	await _strings()
	await _turnaround()
	await _cancelled()
	await _practice()
	_camera()


func _contacts() -> void:
	part("Footwork and contact")
	for sample: Array in [[1.5, "jab", false], [2.7, "drive", false], [5.2, "flying", false], [2.3, "drive", true]]:
		var g := await ring(sample[0])
		var p: Node3D = game.player
		var f: Node = game.fight
		g._reload = 30.0
		p.puppet = true
		p.wish = Vector2.UP
		if sample[0] > 4.0: f._scored(3)
		var start: float = g.grit
		f.strike(sample[2])
		p.wish = Vector2.ZERO
		var clip: String = sample[1]
		check(f.approaching(g) and f._blow[0] == clip, "select " + clip, f._blow)
		check(f._heavy == sample[2], "crossing distance preserves light and heavy inputs")
		var early := false
		for frame in 50:
			if not f.striking(): break
			if g.grit != start or g.struck_on != Vector3.INF: early = true
			await physics_frame
		check(not early and g.grit < start, clip + " deals damage only at contact")
		var tip: Vector3 = p.person.limb(f.FEEL[clip][2])
		var off := tip - g.global_position
		var gap := Vector2(off.x, off.z).length()
		check(gap < 0.34 and off.y > 1.0 and off.y < 1.8, clip + " reaches the opponent at shoulder or chest height", off)
		check(g.struck_on.distance_to(tip) < 0.19, "the impact follows the attacking limb")
		var grit: float = g.grit
		await seconds(0.23)
		check(g.grit == grit, "recovery does no further damage")


func _strings() -> void:
	part("Unarmed strings without training")
	var g := await ring(1.4)
	var f: Node = game.fight
	g.grit = 1000.0
	g._reload = 30.0
	for clip: String in ["jab", "cross", "kick", "hook", "rib", "rising", "smash", "rising"]:
		f.strike(clip == "smash")
		check(f.striking() and f._blow[0] == clip, "chain into " + clip, f._blow)
		await until(func() -> bool: return not f.busy() and f._wait <= 0.0, 1.0)
	check(f.flow >= 8, "a complete string stays in rhythm", f.flow)


func _turnaround() -> void:
	part("Counter out of an attack")
	var g := await ring(1.45)
	var p: Node3D = game.player
	var f: Node = game.fight
	var h := one_guard(YARD + Vector3(1.8, 0, 0), PI * 0.5)
	h.spot()
	g._reload = 30.0
	h._reload = 30.0
	await seconds(0.08)
	var before: float = h.grit
	f.strike()
	f.strike()
	h.striking = 0.18
	h.red = false
	check(f.dodge() and h.striking < 0.0 and h.grit == before, "deflect before the returning fist lands")
	check(f.approaching(h) and not f._next, "counter replaces the old attack and queued input")
	await seconds(0.24)
	game.reach.look()
	check(game.reach.grip.get("who") == h, "the returning strike opens a grab")
	check(h.grit == before - 26.0 and g.grit == g.full_grit(), "only the attacker takes the counter")
	check((-p.person.global_basis.z).dot((h.global_position - p.global_position).normalized()) > 0.9, "the body turns into the reply")
	await seconds(0.52)
	check(f.flow == 1 and g.grit == g.full_grit(), "no phantom follow-up or extra score")


func _cancelled() -> void:
	part("Commitment")
	var g := await ring(3.6)
	var f: Node = game.fight
	g._reload = 30.0
	f._scored(3)
	f.strike()
	await seconds(0.08)
	g.jump_to(YARD + Vector3(-13, 0, 0))
	var h := one_guard(YARD + Vector3(-1.9, 0, 0), -PI * 0.5)
	await seconds(0.65)
	check(f.flow == 0 and g.grit == g.full_grit() and h.grit == h.full_grit(), "a lost target makes the committed strike miss")


func _practice() -> void:
	part("Market practice")
	game.sparring = true
	game._market_fight()
	await seconds(0.35)
	check(game.page.is_empty() and game.watch.guards.size() == 4 and game.player.is_on_floor(), "four guards in a playable round")
	check(game.player.wields == "" and game.fight.knows(game.fight.moves[0].id), "empty hands and techniques ready")
	var prior: Node = game.fight
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	game._unhandled_input(enter)
	check(game.fight != prior and game.watch.guards.size() == 4 and game.fight.flow == 0, "Enter starts a fresh fight")
	game.sparring = false
	await seconds(0.1)


func _camera() -> void:
	part("Impact zoom")
	var view: Camera3D = game.view
	var base: float = game.settings.of("fov")
	view._fov = base
	view.punch(1.0)
	for frame in 25: view.tick(0.001)
	check(view.fov > base - 6.0 and view.fov < base, "slow motion keeps the last hit in frame", view.fov)
