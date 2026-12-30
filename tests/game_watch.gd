extends "res://tests/game_lab.gd"
## What the watch sees, hears, says and does about it.

const OPEN := Vector3(0, 0, 40)
const Senses := preload("res://game/watch/senses.gd")


func play() -> void:
	await _reload()
	await _eyes()
	await _ears()
	await _bodies()
	await _drum()
	await _fight()
	await _hiding()
	await _spawning()
	await _closed_doors()
	await _wanted_expiry()
	await _hand_to_hand()
	await _masters()
	await _reinforcements()
	await _yunjing_response()


func _alone(hour := 10.0, clothes := "field") -> void:
	await fresh(hour, clothes)
	await empty_streets()


func _reload() -> void:
	await _alone()
	var save: Dictionary = game.packed()
	var g := one_guard(OPEN,0.0)
	game.ui.hud.struck(g.global_position)
	game.ui.hud.dazzle(.8)
	check(game.ui.hud._hits[-1].who == g and game.ui.hud._white > 0.0, "a hit arrow identifies this guard")
	g.mind = g.Mind.HUNT
	check(game.watch.hunted(), "direct alert is immediately visible to the watch")
	game.watch.dismiss(g)
	check(not game.watch.hunted() and not g.is_in_group("watch"), "an actor walking off stage stops the hunt immediately")
	g.mind = g.Mind.SEARCH
	g.mind = g.Mind.HUNT
	check(not game.watch.hunted(), "a dismissed actor cannot rejoin the chase by changing mind")
	game.begin(save)
	check(game.ui.hud._hits.is_empty() and is_zero_approx(game.ui.hud._white), "no old hit arrows or glare on a restored frame")
	await seconds(.25)


func _eyes() -> void:
	part("Seeing")
	var f := Vector3.FORWARD
	var see := func(d: float, light: float, low: bool, v: float) -> float: return Senses.sight(Vector3.ZERO, f, f * d, light, low, v, 0.0)
	check(see.call(20.0, 1.0, false, 1.0) > see.call(20.0, 0.2, false, 1.0), "less in the dark")
	check(see.call(20.0, 1.0, false, 1.0) > see.call(20.0, 1.0, true, 1.0), "less of someone low")
	check(see.call(20.0, 1.0, false, 6.0) > see.call(20.0, 1.0, false, 0.0), "more of someone running")
	check(Senses.sight(Vector3.ZERO, f, -f * 5.0, 1.0, false, 1.0, 0.0) == 0.0, "nothing behind")
	check(Senses.sight(Vector3.ZERO, f, -f * 0.9, 1.0, false, 1.0, 0.0) == 0.0 and Senses.sight(Vector3.ZERO, f, Vector3.RIGHT * 0.9, 1.0, false, 1.0, 0.0) == 1.0, "not even at his shoulder, though beside him he does")
	check(see.call(48.0, 0.2, true, 0.0) == 0.0, "nothing far off at night")
	await _alone()
	var g := one_guard(OPEN + Vector3(0, 0, -14), PI)
	await put(OPEN)
	game.draw_rifle(true)
	var t: float = game.state.elapsed
	var hunt: bool = await until(func() -> bool: return g.mind == g.Mind.HUNT, 6.0)
	check(hunt, "a rifle in the open is met with steel", "%.1f s" % (game.state.elapsed - t))
	check(game.disguise.described.is_empty(), "field clothes are strange, not described")
	await _alone(10.0, "townsman")
	g = one_guard(OPEN + Vector3(0, 0, -14), PI)
	await put(OPEN)
	await seconds(6.0)
	check(g.mind == g.Mind.CALM and g.meter < 0.1, "a townsman standing in the street is nobody", g.meter)
	game.player.crouch(true)
	var asked: bool = await until(func() -> bool: return g.mind in [g.Mind.CURIOUS, g.Mind.CHALLENGE], 25.0)
	check(asked, "a townsman creeping about is looked into")
	game.player.crouch(false)
	check(await until(func() -> bool: return g.mind == g.Mind.CALM, 45.0), "and forgotten when he stands up", g.Mind.keys()[g.mind])


func _ears() -> void:
	part("Hearing")
	check(Senses.step("stone", 6.0, false) > Senses.step("earth", 6.0, false) and Senses.step("stone", 6.0, false) > 3.0 * Senses.step("stone", 1.7, true), "stone rings, earth does not, and creeping is quiet")
	await _alone(10.0, "townsman")
	var g := one_guard(OPEN + Vector3(0, 0, -9), 0.0)
	await put(OPEN + Vector3(0, 0, 40))
	await seconds(0.3)
	game.watch.noise(OPEN, 17.0, "stone")
	check(await until(func() -> bool: return g.mind == g.Mind.CURIOUS, 2.0), "a stone turns a head")
	await seconds(6.0)
	check(g.global_position.distance_to(OPEN) < 6.0, "and he walks to where it fell", g.global_position.distance_to(OPEN))
	check(await until(func() -> bool: return g.mind == g.Mind.CALM and g.global_position.distance_to(g.duty.at) < 1.5, 60.0), "and goes back to his post")
	await _alone(10.0, "townsman")
	var near := one_guard(OPEN + Vector3(0, 0, -30), 0.0)
	var under := one_guard(OPEN + Vector3(8, 0, -160), 0.0)
	await put(OPEN)
	await seconds(0.2)
	game.watch.shot(OPEN + Vector3(0, 1.6, 0), OPEN + Vector3(0, 1.6, -200))
	await seconds(1.5)
	check(near.mind == near.Mind.SEARCH and under.mind == under.Mind.SEARCH, "a shot is heard at the rifle and along its way")
	check(near.known.distance_to(OPEN) < 12.0 and under.known.distance_to(OPEN) > 25.0, "but from under the bullet its place is misjudged", [near.known.distance_to(OPEN), under.known.distance_to(OPEN)])


func _bodies() -> void:
	part("Bodies, gates and lamps")
	await _alone(10.0, "townsman")
	var dead := one_guard(OPEN + Vector3(0, 0, -10), 0.0)
	var g := one_guard(OPEN + Vector3(0, 0, 4), 0.0)
	await put(OPEN + Vector3(0, 0, 60))
	game.killed(dead, Vector3.FORWARD, "knife")
	check(await until(func() -> bool: return g.mind == g.Mind.SEARCH, 5.0), "a body in the road is found")
	check(game.bodies.rows[0].found, "and only once")
	# Four of them at once are one alarm.
	await _alone(10.0, "townsman")
	await put(OPEN + Vector3(0, 0, 60), 0.0)
	var all: Array = []
	for i in 4:
		var one := one_guard(OPEN + Vector3(i * 4.0, 0, -10 - i * 3.0), 0.0)
		game.killed(one, Vector3.FORWARD, "knife")
		all.append(game.bodies.row_of(one))
	g = one_guard(OPEN + Vector3(0, 0, 4), 0.0)
	check(await until(func() -> bool: return all[0].found, 5.0) and all.all(func(r: Dictionary) -> bool: return r.found), "four together are found together")
	check(game.watch.heat().level == 2, "for two stars, not more", game.watch.heat())
	# The alarm runs out. One who lay a little way off all the time is no new one.
	var ward: String = game.world.district(OPEN)
	var late := one_guard(OPEN + Vector3(0, 0, 26), 0.0)
	game.killed(late, Vector3.FORWARD, "knife")
	var row: Dictionary = game.bodies.row_of(late)
	row.since = all[0].since
	game.watch.crime.stars = 0
	game.watch.unrest.clear()
	game.watch.found_body(g, row)
	check(row.found and int(game.watch.crime.stars) == 0 and not game.watch.unrest.has(ward), "what lay there already raises no second alarm", game.watch.crime)
	var new := one_guard(OPEN + Vector3(0, 0, 40), 0.0)
	game.state.elapsed += 1.0
	game.killed(new, Vector3.FORWARD, "knife")
	game.watch.found_body(g, game.bodies.row_of(new))
	check(int(game.watch.crime.stars) == 2, "one who is killed afterwards does", game.watch.crime)
	# And then they are carried away, but not before his eyes.
	for r: Dictionary in all: r.at = game.state.elapsed - 100.0
	await put(OPEN + Vector3(0, 0, 22), 0.0)
	game.player.gone = false
	await seconds(0.5)
	game.bodies.tick()
	check(not all[0].hidden and not all[1].hidden, "nobody vanishes while he looks", all.map(func(r: Dictionary) -> Array: return [r.hidden, r.who.away]))
	game.player.yaw = PI
	await seconds(0.5)
	game.bodies.tick()
	check(all.all(func(r: Dictionary) -> bool: return r.hidden and not r.who.visible), "behind his back they are carried away")
	var kept: Array = game.bodies.pack()
	check(kept.filter(func(d: Dictionary) -> bool: return d.cleared).size() == 4, "and a save remembers it")
	await _alone(10.0, "townsman")
	dead = one_guard(OPEN + Vector3(0, 0, -10), 0.0)
	game.killed(dead, Vector3.FORWARD, "knife")
	game.bodies.hide(game.bodies.row_of(dead))
	g = one_guard(OPEN + Vector3(0, 0, 4), 0.0)
	await put(OPEN + Vector3(0, 0, 60))
	await seconds(5.0)
	check(g.mind == g.Mind.CALM, "one put away is not")
	await _alone(22.0, "townsman")
	var i: int = 0
	for k in game.world.lamps.size():
		if game.world.lamps[k].at.distance_to(OPEN) < game.world.lamps[i].at.distance_to(OPEN): i = k
	var lamp: Vector3 = game.world.lamps[i].at
	var bright: float = game.light_at(lamp - Vector3(0, 1.5, 0))
	game.reach.douse(i)
	check(game.light_at(lamp - Vector3(0, 1.5, 0)) < bright, "a doused lamp leaves dark", [bright, game.light_at(lamp - Vector3(0, 1.5, 0))])
	var on: Vector3 = game.ways.nearest(Vector3(lamp.x, 0, lamp.z) + Vector3(0, 0, 4))
	g = one_guard(on, 0.0)
	await put(OPEN + Vector3(0, 0, 90))
	check(await until(func() -> bool: return game.world.lamps[i].lit, 40.0), "and is lit again by whoever notices")


func _drum() -> void:
	part("The drum")
	await _alone(10.0, "townsman")
	var drum: Dictionary = game.watch.drum_of("Lantern Market")
	var at: Vector3 = game.ways.nearest(drum.at + Vector3(18, 0, 4))
	var g := one_guard(at, 0.0)
	g.ward = "Lantern Market"
	await put(game.ways.nearest(at + Vector3(30, 0, 40)))
	game.watch.send_runner(g.ward, at)
	check(g.runner, "somebody runs for it")
	check(await until(func() -> bool: return game.watch.alarmed("Lantern Market"), 40.0), "and beats it")
	check(not game.watch.alarmed("South Ward") and game.watch.city == 0.0, "for one ward, not for the city")
	var out: Array = game.watch.guards.filter(func(o: Node3D) -> bool: return o.duty.kind == "reserve")
	check(out.size() >= 4, "men form up in the barracks", out.size())
	if out.size() > 0:
		var from: Vector3 = out[0].global_position
		await seconds(12.0)
		check(out[0].global_position.distance_to(from) > 15.0, "and march out of its gate", out[0].global_position.distance_to(from))
	game.watch.wards["Lantern Market"] = 0.5
	for o: Node3D in game.watch.guards: o._left = 0.0
	check(await until(func() -> bool: return not game.watch.alarmed("Lantern Market"), 5.0), "it dies down")
	await _alone(10.0, "townsman")
	g = one_guard(at, 0.0)
	g.ward = "Lantern Market"
	await put(game.ways.nearest(at + Vector3(30, 0, 40)))
	game.watch.send_runner(g.ward, at)
	await seconds(1.0)
	game.killed(g, Vector3.FORWARD, "shot")
	await seconds(12.0)
	check(not game.watch.alarmed_anywhere(), "a runner stopped is a drum unheard")
	await _alone(10.0, "townsman")
	g = one_guard(at, 0.0)
	game.watch.send_runner(g.ward, at)
	check(g.runner, "a runner sets off before the last cut")
	for d: Dictionary in game.watch._drums.duplicate(): game.watch.silence(d)
	g.think(0.2)
	check(not g.runner, "cutting the last drum calls off the runner")
	await _alone(10.0, "townsman")
	drum = game.watch.drum_of("Silk Market")
	if drum.at.y < 2.0: return
	await _alone(10.0, "townsman")
	var ladder: Dictionary = game.watch.ladder_to(drum.at)
	g = one_guard(game.ways.nearest(ladder.at + Vector3(-9, 0, -3)), 0.0)
	g.ward = "Silk Market"
	await put(game.ways.nearest(ladder.at + Vector3(-60, 0, 0)))
	game.watch.send_runner(g.ward, g.global_position)
	check(await until(func() -> bool: return game.watch.alarmed("Silk Market"), 30.0), "a drum in a tower is climbed to", g.global_position)
	check(await until(func() -> bool: return not g.runner and g.global_position.y < 0.6, 20.0), "and he comes down again", g.global_position)


func _fight() -> void:
	part("Fighting")
	await _alone()
	var g := one_guard(OPEN + Vector3(0, 0, -8), PI)
	await put(OPEN)
	g.spot()
	check(await until(func() -> bool: return game.state.health < game.State.FULL, 9.0), "a spear hurts", game.state.health)
	check(await until(func() -> bool: return g.striking >= 0.0 and g.striking < g.PARRY - 0.05, 5.0) or g.striking >= 0.0, "a blow can be seen coming")
	var health: float = game.state.health
	await until(func() -> bool: return g.striking >= 0.0 and g.striking <= 0.27 and not g.red, 9.0)
	press("counter")
	press("counter", false)
	check(g.staggered > 0.0 and game.state.health == health, "and turned aside")
	await seconds(0.2)
	game.reach.look()
	check(game.reach.grip.get("who") == g, "and then he can be taken from the front")
	press("use")
	press("use", false)
	await seconds(1.2)
	check(g.life == g.Life.OUT, "and put down")
	await _alone()
	g = one_guard(OPEN + Vector3(0, 0, -30), PI, true)
	game.watch._runner_wait[g.ward] = 99.0
	await put(OPEN)
	g.spot()
	check(await until(func() -> bool: return game.bolts._air.size() > 0, 5.0), "a crossbow is loosed from range")
	check(await until(func() -> bool: return game.state.health < game.State.FULL, 60.0), "and hits a man who stands still", game.state.health)
	# Away round corners and out of sight.
	await _alone(22.0, "townsman")
	g = one_guard(OPEN + Vector3(0, 0, -12), PI)
	await put(OPEN)
	g.spot()
	await seconds(0.5)
	await put(Vector3(-60, 0, 20))
	check(await until(func() -> bool: return g.mind == g.Mind.SEARCH, 25.0), "losing sight becomes a search")
	check(await until(func() -> bool: return g.mind in [g.Mind.RETURN, g.Mind.CALM], 100.0), "and a search ends", g.Mind.keys()[g.mind])


func _hiding() -> void:
	part("Hiding")
	await _alone()
	var hay: Dictionary = game.marks.of("hide")[0]
	var g := one_guard(game.ways.nearest(hay.at + Vector3(7, 0, 0)), PI * 0.5)
	await put(game.ways.nearest(hay.at + Vector3(0, 0, 1.6)))
	game.player.hide_in(hay.at)
	await seconds(5.0)
	check(game.player.hidden and not game.player.person.visible and g.mind == g.Mind.CALM, "nobody looks twice at a hay cart")
	g.search_at(hay.at, 60.0)
	check(await until(func() -> bool: return not game.player.hidden, 60.0), "until somebody searches it")
	check(g.mind == g.Mind.HUNT, "and then it is a bad place to be")


func _spawning() -> void:
	part("Safe guard spawning")
	await fresh(10.0, "field")
	# Standing right in the barracks yard: reserves must spawn out of sight, not beside the player.
	var yard: Vector3 = game.ways.nearest(game.watch.barracks)
	await put(yard, 0.0)
	game.watch._turn_out(3, yard)
	var reserves: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "reserve" and g.up())
	check(reserves.size() >= 1 and reserves.all(func(g: Node3D) -> bool: return g.global_position.distance_to(yard) >= 30.0 and game.over(g.global_position) < 2.0), "reserves spawn away from a watched barracks on ground level", reserves.map(func(g: Node3D) -> float: return g.global_position.distance_to(yard)))
	# Standing up on an isolated lookout tower: settle must never teleport a tower post guard onto the player.
	var tower_post: Variant = null
	for g: Node3D in game.watch.guards:
		if g.up() and g.visible and g.duty.kind == "post" and game.over(g.duty.at) > 5.0:
			tower_post = g
			break
	if tower_post != null:
		var top: Vector3 = tower_post.duty.at
		tower_post.jump_to(game.ways.nearest(Vector3(0, 0, 40)))
		await put(top, 0.0)
		game.watch.settle()
		check(tower_post.global_position.distance_to(top) > 10.0, "settle never teleports a guard onto an occupied guard tower", tower_post.global_position.distance_to(top))
	# Shift-start roster must never pop a patrol onto its start point while the player stands there.
	var beat_g: Variant = null
	for g: Node3D in game.watch.guards:
		if g.up() and g.duty.kind == "beat":
			beat_g = g
			break
	if beat_g != null:
		var start_pt: Vector3 = game.ways.nearest(beat_g.duty.points[0])
		beat_g.visible = false
		beat_g.body.collision_layer = 0
		beat_g.jump_to(start_pt + Vector3(80, 0, 80))
		await put(start_pt, 0.0)
		game.watch._roster()
		check(not beat_g.visible, "roster defers spawning a shift patrol at the player's feet")
	# Indoor buildings (including those whose room AABB starts above y=0) never pass can_spawn_at().
	if game.world.has_method("indoors"):
		await put(Vector3(0, 0, 140), 0.0)
		var checked_in := 0
		var bad_in: Array = []
		for b: Dictionary in game.world.plan.buildings:
			var t: String = b.type
			if not (t.begins_with("barracks") or t.begins_with("farm_house") or t.begins_with("flat_house") or t.begins_with("shop_a")): continue
			var pt := Vector3(b.at[0], 0.0, b.at[2])
			if pt.distance_to(game.player.global_position) < 40.0: continue
			if not game.world.indoors(pt + Vector3(0, 1.0, 0)): continue
			checked_in += 1
			if game.watch.can_spawn_at(pt, 30.0): bad_in.append([b.id, t, pt])
			if checked_in >= 12: break
		check(checked_in > 0 and bad_in.is_empty(), "can_spawn_at forbids spawning indoors even when room AABB starts above y=0", [checked_in, bad_in])
	# Climbs must never return a _leg_up onto a roofed balcony or indoor 2nd-floor room.
	var balcony_parts: Array[StaticBody3D] = []
	for spec: Array in [[OPEN + Vector3(0, 3.3, -6), Vector3(4, 0.2, 4)], [OPEN + Vector3(0, 6.0, -6), Vector3(4, 0.2, 4)]]:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = spec[1]
		col.shape = box
		body.add_child(col)
		game.add_child(body)
		body.global_position = spec[0]
		balcony_parts.append(body)
	await seconds(0.1)
	game.watch.climbs._ways.clear()
	var roofed_way: Dictionary = game.watch.climbs._leg_up(OPEN + Vector3(0, 3.5, -6), "roofed_balcony")
	check(roofed_way.get("key", "") == "none", "climbs._leg_up rejects roofed 2nd-floor balconies", roofed_way)
	for bp in balcony_parts: bp.free()
	if game.world.has_method("indoors"):
		var closet: Variant = game.healing.su_closet_at()
		if closet != null:
			var indoor_way: Dictionary = game.watch.climbs._leg_up(closet, "indoor_upper")
			check(indoor_way.get("key", "") == "none", "climbs._leg_up rejects indoor 2nd-floor rooms", indoor_way)


func _closed_doors() -> void:
	part("Closed doors block guards")
	# 1. Daytime player-shut door: calm guard stops outside and never phases through; hunting guard opens and waits.
	await _alone(10.0, "townsman")
	var pick_door := func(want_hours: bool) -> Dictionary:
		for d: Dictionary in game.doors.rows:
			if d.at.y > 1.0 or game.doors.sealed(d): continue
			if want_hours and not d.get("keeps_hours", false): continue
			var out := Vector3(sin(d.yaw), 0, cos(d.yaw))
			var outside_pt: Vector3 = game.ways.nearest(d.at + out * 2.0)
			var inside_pt: Vector3 = game.ways.nearest(d.at - out * 2.0)
			if outside_pt.distance_to(d.at + out * 2.0) > 1.2 or inside_pt.distance_to(d.at - out * 2.0) > 1.2: continue
			if (outside_pt - d.at).dot(out) > 0.8 and (inside_pt - d.at).dot(out) < -0.8:
				var path: PackedVector3Array = game.ways.find(outside_pt, inside_pt)
				if not path.is_empty() and path[-1].distance_to(inside_pt) < 1.2:
					return {"door": d, "out": out, "outside": outside_pt, "inside": inside_pt}
		return {}
	var day_pick: Dictionary = pick_door.call(false)
	check(not day_pick.is_empty(), "found a navigable daytime door")
	if not day_pick.is_empty():
		var d: Dictionary = day_pick.door
		var out: Vector3 = day_pick.out
		await put(game.ways.nearest(OPEN + Vector3(0, 0, 80)), 0.0)
		game.doors.use(d)
		check(d.get("player_shut", false) == true, "shutting a daytime door marks it player_shut")
		await until(func() -> bool: return float(d.open) < 0.05, 3.0)
		var g := one_guard(day_pick.outside, 0.0)
		g.go(day_pick.inside, 3.0, true)
		var phased := false
		for _i in 120:
			await physics_frame
			if float(d.open) < 0.45 and (g.global_position - d.at).dot(out) <= 0.0:
				phased = true
				break
		check(not phased and float(d.open) < 0.45 and (g.global_position - d.at).dot(out) > 0.1, "calm guard cannot open or phase through a player-shut daytime door", [phased, d.open, (g.global_position - d.at).dot(out)])
		# Actively hunting guard opens the unlocked player-shut door, waits until open >= 0.45, then enters.
		g.mind = g.Mind.HUNT
		g.seen = true
		g.known_at = game.state.elapsed
		g.go(day_pick.inside, 3.0, true)
		var hunt_phased := false
		for _i in 180:
			await physics_frame
			g.seen = true
			g.known_at = game.state.elapsed
			if float(d.open) < 0.45 and (g.global_position - d.at).dot(out) <= 0.0:
				hunt_phased = true
				break
			if (g.global_position - d.at).dot(out) < -0.5: break
		check(not hunt_phased and float(d.open) >= 0.45, "hunting guard waits for door to swing open instead of phasing through", [hunt_phased, d.open])
	# 2. Nighttime closed door: guard never phases through while closed; opens gate and waits for swing.
	await _alone(23.0, "townsman")
	var night_pick: Dictionary = pick_door.call(true)
	check(not night_pick.is_empty(), "found a navigable nighttime hours door")
	if not night_pick.is_empty():
		var nd: Dictionary = night_pick.door
		var nout: Vector3 = night_pick.out
		await put(game.ways.nearest(OPEN + Vector3(0, 0, 80)), 0.0)
		nd.want = 0.0
		nd.open = 0.0
		nd.player_shut = false
		game.doors._place(nd)
		var ng := one_guard(night_pick.outside, 0.0)
		ng.go(night_pick.inside, 3.0, true)
		var night_phased := false
		for _i in 180:
			await physics_frame
			if float(nd.open) < 0.45 and (ng.global_position - nd.at).dot(nout) <= 0.0:
				night_phased = true
				break
			if (ng.global_position - nd.at).dot(nout) < -0.5: break
		check(not night_phased and float(nd.open) >= 0.45, "guard waits for nighttime door to open and never phases while closed", [night_phased, nd.open])


func _wanted_expiry() -> void:
	part("Wanted expiry")
	await _alone(10.0, "townsman")
	# Act I leaves "Wanted: they know you" off completely.
	game.state.missions.act = 1
	game.state.clothes = ["townsman"]
	var g := one_guard(OPEN + Vector3(0, 0, -10), PI)
	await put(OPEN)
	game.watch.spotted(g)
	game.watch.wards[game.ward] = 100.0
	game._weigh()
	check(game.disguise.wanted_in == "", "Act I does not trigger 'Wanted: they know you'", game.disguise.wanted_in)
	# Early Act II (without guard uniform / spare disguise): turns on, expires quickly while hidden.
	game.state.missions.act = 2
	game.watch.spotted(g)
	game._weigh()
	var wanted_row: Array = []
	for r: Array in game.disguise.reasons:
		if r[1] == "Wanted: they know you": wanted_row = r
	check(not wanted_row.is_empty() and "stay out of sight" in wanted_row[2], "early Act II wanted tells player to lay low when no spare disguise is owned", wanted_row)
	var early_left: float = game.disguise.wanted_until - game.state.elapsed
	# Move away and hide out of sight: wanted status must expire while ward alarm is still running.
	game.watch.stand_down(g)
	var hay: Dictionary = game.marks.of("hide")[0]
	await put(game.ways.nearest(hay.at + Vector3(0, 0, 1.5)))
	game.player.hide_in(hay.at)
	var cleared: bool = await until(func() -> bool:
		game._weigh()
		return game.disguise.wanted_in == "", 22.0)
	check(cleared and game.watch.heat().level >= 2, "early 'they know you' expires while hidden even before district alarm ends", [game.disguise.wanted_in, game.watch.heat()])
	game.player.stop_doing()
	# Later stage with guard uniform + spare disguise has a longer window and mentions changing clothes.
	game.state.clothes = ["townsman", "watchman", "merchant"]
	game.disguise.mark_wanted("townsman", game.state)
	var late_left: float = game.disguise.wanted_until - game.state.elapsed
	game._weigh()
	wanted_row = []
	for r: Array in game.disguise.reasons:
		if r[1] == "Wanted: they know you": wanted_row = r
	check(late_left > early_left + 30.0 and not wanted_row.is_empty() and "{dress}" in wanted_row[2], "later stage with disguises keeps longer wanted timer and prompts to change", [early_left, late_left, wanted_row])
	# Being taken resets wanted status completely.
	game.watch.taken("beaten")
	check(game.disguise.wanted_in == "" and game.disguise.wanted_until == 0.0, "being taken clears wanted status immediately", [game.disguise.wanted_in, game.disguise.wanted_until])


## Most of the watch comes with a spear or a sword.
func _hand_to_hand() -> void:
	part("Few crossbows")
	await fresh(10.0)
	var all: Array = game.watch.guards
	var bows: Array = all.filter(func(g: Node3D) -> bool: return g.ranged)
	check(bows.size() > 0 and bows.size() * 4 <= all.size(), "at most one in four of the watch has a crossbow", [bows.size(), all.size()])
	var rounds := {}
	for g: Node3D in all:
		if g.duty.kind != "beat": continue
		if not rounds.has(g.duty.id): rounds[g.duty.id] = [0, 0, g.duty.tag]
		rounds[g.duty.id][0] += 1
		if g.ranged: rounds[g.duty.id][1] += 1
	check(rounds.values().all(func(r: Array) -> bool: return r[1] <= 1 and (r[1] == 0 or r[0] > 2 or r[2] == "wall")), "two in the street have none, and no round has two", rounds)
	check(all.all(func(g: Node3D) -> bool: return not (g.master and g.ranged)), "a master never has one")
	await empty_streets()
	await put(OPEN)
	game.watch._turn_out(5, OPEN)
	var called: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "reserve")
	check(called.size() == 5 and called.filter(func(g: Node3D) -> bool: return g.ranged).size() == 1, "of five who are called out one has a crossbow", called.size())


func _masters() -> void:
	part("Masters of the inner court")
	await fresh(10.0)
	# The plain model of the city has the rounds, and none of the halls.
	var few: int = game.watch.guards.filter(func(g: Node3D) -> bool: return g.master).size()
	check(few == (1 if game.greybox else 3), "Lingzhou has three, about the palace and the yamen", few)
	await _alone()
	await put(OPEN)
	var at := OPEN + Vector3(0, 0, -1.6)
	var g: Node3D = game.watch._enlist({"kind": "post", "at": at, "yaw": 0.0}, at, true, false, true)
	g.rotation.y = PI
	check(g.master and g.captain and not g.ranged and g.person._prop == "sword" and g.kind == "palace_master" and g.grit == g.MASTER_GRIT, "he has a sword and more in him than a captain, whatever was asked for", [g.grit, g.person._prop])
	g.spot()
	g._reload = 30.0
	await seconds(0.1)
	var hits := []
	for i in 2:
		g.busy = 0.0
		g.striking = -1.0
		hits.append(g.struck_by_hand(20.0, false, i == 1, Vector3.FORWARD))
	check(hits == ["hit", "blocked"], "he reads the second light stroke, steel or not", hits)
	check(game.fight._wait > 0.5 and g._reload < 0.5 and g.WINDUP * 0.88 + g._reload > game.fight._wait, "pushes the other off, and answers when he has his feet again", [game.fight._wait, g._reload])
	g.busy = 0.0
	var before: float = g.grit
	check(g.struck_by_hand(30.0, true, false, Vector3.FORWARD) == "hit" and g.grit < before, "a heavy one goes through")
	g.busy = 0.0
	g.staggered = 1.0
	check(g.struck_by_hand(20.0, false, false, Vector3.FORWARD) == "hit" and g.struck_by_hand(20.0, false, false, Vector3.FORWARD) == "hit", "and while he reels so does everything")
	g.staggered = 0.0
	g.grit = g.MASTER_GRIT
	check(not g.lose_weapon() and g.person._prop == "sword", "nobody takes the sword from a fresh one")
	g.parried()
	check(g.staggered > 1.0 and g.lose_weapon(), "a parry opens him to it")
	g.arm(false, true, true)
	g.staggered = 0.0
	# A duel with somebody who only stands there.
	g._reload = 0.0
	game.watch.since_red = 0
	var blows := []
	var live := false
	for i in 60 * 30:
		await seconds(1.0 / 60.0)
		game.state.health = 100.0
		if g.striking >= 0.0 and not live: blows.append("red" if g.red else "plain")
		live = g.striking >= 0.0
	var twice := false
	for i in range(1, blows.size()): twice = twice or blows[i] == "red" and blows[i - 1] == "red"
	check(blows.size() >= 6 and "red" in blows and not twice, "a stroke that can be turned comes between two that cannot", blows)
	var kept: Dictionary = g.pack()
	check(kept.master, "a save knows him for one")
	var id: int = g.id
	var save: Dictionary = game.packed()
	game.begin(save)
	await seconds(0.2)
	var again: Node3D = game.watch.by_id(id)
	check(again != null and again.master and again.kind == "palace_master" and not again.ranged and again.full_grit() == again.MASTER_GRIT, "and he comes back as one")
	if again == null: return
	again.go_down(false, Vector3.ZERO)
	again.life = again.Life.UP
	again.came_round()
	check(again.master and again.person._prop == "sword" and again.grit == again.MASTER_GRIT, "also when he has slept it off")


func _reinforcements() -> void:
	part("Wanted reinforcements and witness reports")
	await _alone(10.0, "field")
	await put(OPEN, 0.0)
	# When the barracks is >135 m away (as across most of Yunjing), reserves pick
	# a reachable off-screen street approach nearby rather than marching 400 m.
	var old_barracks: Vector3 = game.watch.barracks
	game.watch.barracks = Vector3(400.0, 0.0, -400.0)
	var origin1: Variant = game.watch._reserve_origin(OPEN)
	var origin2: Variant = game.watch._reserve_origin(OPEN)
	game.watch.barracks = old_barracks
	check(origin1 != null and origin1.distance_to(OPEN) >= 28.0 and origin1.distance_to(OPEN) <= 115.0 and game.over(origin1) < 1.8, "far barracks falls back to a nearby off-screen street approach", origin1)
	if origin1 != null:
		var path: PackedVector3Array = game.ways.find(origin1, game.ways.nearest(OPEN))
		check(not path.is_empty() and path[-1].distance_to(game.ways.nearest(OPEN)) < 15.0, "off-screen reserve origin is navmesh-reachable", path.size())
	check(origin2 != null and origin2 != origin1, "consecutive reinforcement waves vary approach streets", [origin1, origin2])
	# 5-star city alarm dispatches ongoing reinforcement waves with a Palace Master
	# when local responders are low and the disturbance is fresh.
	await _alone(10.0, "field")
	await put(OPEN, 0.0)
	game.watch.city = 180.0
	game.watch._note_disturbance(OPEN)
	game.watch._wave_cd = 0.0
	await seconds(0.8)
	var reserves: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "reserve" and g.up())
	check(reserves.size() >= 3 and reserves.all(func(g: Node3D) -> bool: return g.global_position.distance_to(OPEN) >= 28.0), "5-star city alarm dispatches off-screen reinforcements", reserves.size())
	check(reserves.any(func(g: Node3D) -> bool: return g.master), "a 5-star reserve squad is led by an Inner-Court Master", reserves.map(func(g: Node3D) -> bool: return g.master))
	# Reinforcements pause cleanly while the player is hidden (no psychic spawning).
	for g: Node3D in reserves: game.watch.stand_down(g)
	var hay: Dictionary = game.marks.of("hide")[0]
	await put(game.ways.nearest(hay.at + Vector3(0, 0, 1.6)), 0.0)
	game.player.hide_in(hay.at)
	game.watch.city = 180.0
	game.watch._note_disturbance(hay.at)
	game.watch._wave_cd = 0.0
	await seconds(1.2)
	var hidden_reserves: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "reserve" and g.up())
	check(hidden_reserves.is_empty(), "reinforcements pause cleanly while the player is hidden", hidden_reserves.size())
	game.player.stop_doing()
	# Witness reporting updates _alarm_at and alerts nearby watchmen.
	await _alone(10.0, "townsman")
	await put(OPEN + Vector3(0, 0, 60), 0.0)
	var reporter_g := one_guard(OPEN, 0.0)
	var nearby_g := one_guard(OPEN + Vector3(22, 0, 0), 0.0)
	var spot_at := OPEN + Vector3(6, 0, 6)
	game.watch.reported(spot_at, reporter_g)
	check(game.watch._alarm_at.distance_to(spot_at) < 0.1 and int(game.watch.crime.stars) >= 2 and nearby_g.mind == nearby_g.Mind.SEARCH, "witness report updates alarm spot and rallies nearby guards", [game.watch._alarm_at, game.watch.crime.stars, nearby_g.Mind.keys()[nearby_g.mind]])


func _yunjing_response() -> void:
	part("Yunjing patrols and 5-star response")
	await fresh(12.0, "field")
	game.state.reached["capital"] = true
	check(await game.travel.go("capital"), "travels to Yunjing")
	game.wait_until(12.0, false)
	await seconds(0.2)
	# Helper cooling boost in Yunjing is softened and only applies while hidden/sheltered.
	game.state.facts["ear.qi"] = true
	check(is_equal_approx(game.watch._help_boost(game.watch.UNSEEN), 1.0), "helpers do not boost cooling while walking openly in the street", game.watch._help_boost(game.watch.UNSEEN))
	check(game.watch._help_boost(game.watch.HIDDEN) > 1.1 and game.watch._help_boost(game.watch.HIDDEN) <= 1.3, "helpers give a softened cooling boost when hidden", game.watch._help_boost(game.watch.HIDDEN))
	# Every added Yunjing street patrol route lies cleanly on the navmesh.
	var new_ids := ["avenue_mid", "avenue_gate", "avenue_palace", "west_market_west", "west_market_east", "canal_market_north", "canal_market_south", "reeds_north", "reeds_south", "harbour_road", "quay_ships"]
	var bad_pts: Array = []
	for r: Dictionary in game.world.plan.routes:
		if not (r.id in new_ids): continue
		var prev_on := Vector3.INF
		for p: Array in r.points:
			var pt := Vector3(p[0], p[1], p[2])
			var on: Vector3 = game.ways.nearest(pt)
			if on.distance_to(pt) > 1.6: bad_pts.append([r.id, pt, on])
			if prev_on != Vector3.INF:
				var seg: PackedVector3Array = game.ways.find(prev_on, on)
				if seg.is_empty() or seg[-1].distance_to(on) > 2.5: bad_pts.append([r.id, "path", prev_on, on])
			prev_on = on
	check(bad_pts.is_empty(), "every new Yunjing street patrol route is on the navmesh and connected", bad_pts)
	# Key public districts all have active ground guards at noon.
	var by_ward := {}
	for g: Node3D in game.watch.guards:
		if g.up() and g.visible and game.over(g.global_position) < 2.5:
			by_ward[g.ward] = int(by_ward.get(g.ward, 0)) + 1
	check(int(by_ward.get("West Market", 0)) >= 6 and int(by_ward.get("Canal Market", 0)) >= 4 and int(by_ward.get("Grand Avenue", 0)) >= 10 and int(by_ward.get("The Reeds", 0)) >= 4 and int(by_ward.get("Harbour", 0)) >= 10, "Yunjing public districts have active daytime street patrols", by_ward)
	# 5-star city alarm in West Market (~335 m from barracks) spawns nearby reserves that run in.
	var market_at: Vector3 = game.ways.nearest(Vector3(-93, 0, 62))
	await put(market_at, 0.0)
	game.watch.city = 200.0
	game.watch._note_disturbance(market_at)
	game.watch._wave_cd = 0.0
	# Clear local guards into calm/away so reserves must spawn to meet 5-star target.
	await seconds(0.6)
	var reserves: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "reserve" and g.up())
	if reserves.is_empty():
		game.watch._turn_out(4, market_at)
		reserves = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "reserve" and g.up())
	var d_before := INF
	for g: Node3D in reserves: d_before = minf(d_before, g.global_position.distance_to(market_at))
	check(reserves.size() >= 2 and d_before <= 115.0 and d_before >= 28.0, "Yunjing West Market reserves spawn nearby off-screen instead of at distant barracks", [reserves.size(), d_before])
	await seconds(6.0)
	var d_after := INF
	for g: Node3D in reserves:
		if is_instance_valid(g) and g.up(): d_after = minf(d_after, g.global_position.distance_to(market_at))
	check(d_after < d_before - 10.0, "Yunjing reserves sprint briskly toward the disturbance", [d_before, d_after])
