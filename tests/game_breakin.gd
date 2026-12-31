extends "res://tests/game_lab.gd"
## That one can get in. Everybody and everything the story sends the player to
## is walked to, climbed to and unlocked with the legs and hands he has, and in
## the real city past the watch as it stands. Reading a paper by a call proves
## nothing about the wall round it.

const MARKET := Vector3(30, 0, 0)
## Asleep behind a shut door, and meant to be.
const INDOORS := ["lin censor_house"]


func play() -> void:
	await _within_reach()
	await _sills()
	await _walls()
	await _ropes()
	await _locks()
	if not game.greybox: await _palace()


func _walk_gap(at: Vector3) -> float:
	var way: PackedVector3Array = game.ways.find(game.ways.nearest(MARKET), at)
	return way[-1].distance_to(at) if way else 999.0


func _within_reach() -> void:
	part("Within reach")
	await fresh(10.0)
	var bad: Array = []
	for f: Dictionary in game.story.here(game.story.court + game.story.folk):
		for s: Dictionary in f.day + [f.refuge]:
			if s.get("away", false) or "%s %s" % [f.id, s.place] in INDOORS: continue
			var gap := _walk_gap(game.spot(s.place, s.get("off", [0, 0, 0])))
			if gap > 1.6: bad.append("%s at %s, %.1f m short" % [f.id, s.place, gap])
	check(bad.is_empty(), "everybody can be walked up to at every hour", bad)
	bad = []
	for m: Dictionary in game.story.here(game.missions.rows):
		for step: Dictionary in m.steps:
			for u: Dictionary in step.get("use", []):
				var dest: Vector3 = game.task_position(u)
				var gap: float
				if m.id == "back_way" and step.id == "box":
					# The lock sits on a roof, outside the street mesh.
					# Reach the wall, then measure from the hook landing.
					var foot: Vector3 = game.missions.city_lesson.HOOK
					check(_walk_gap(foot)<1.25,"the marked wall can be reached")
					await put(foot,PI)
					await seconds(.36)
					var rope: Dictionary = game.player.rope()
					gap = rope.get("land",Vector3.INF).distance_to(dest)
					if not rope.is_empty():
						check(absf(rope.land.y-dest.y)<1.15 and game.clear(rope.land+Vector3.UP,dest+Vector3.UP), "the lock is on the same stretch of roof", [rope.land,dest,gap])
						# Walk the last two steps along the roof.
						if gap>float(u.reach):
							await put(rope.land,PI)
							game.player.wish = Vector2.UP
							await seconds(.69)
							game.player.wish = Vector2.ZERO
							gap = game.player.global_position.distance_to(dest)
					print("Lock at ",dest," from ",rope," gap ",gap)
				else: gap = _walk_gap(dest)
				if gap > float(u.get("reach",3.0)): bad.append(m.id + " " + u.label)
	for x: Dictionary in game.story.here(game.story.gossip):
		if x.has("must") and _walk_gap(game.spot(x.place, x.off)) > 6.0: bad.append("overhearing " + x.id)
	check(bad.is_empty(), "and everything the hands are asked to do", bad)


## A shelf in the open to step up, for either city.
func _block(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	game.stage.add_child(body)
	body.global_position = at + Vector3(0, size.y * 0.5, 0)
	return body


func _sills() -> void:
	part("Sills and steps")
	await fresh(10.0)
	await empty_streets()
	var p: Node3D = game.player
	for tall: float in [0.12, 0.23, 0.32, 0.55, 0.75]:
		var block := _block(Vector3(0, 0, 40), Vector3(3, tall, 2))
		await put(Vector3(0, 0, 43))
		p.wish = Vector2(0, -1)
		var low := 9.0
		for i in 75:
			await physics_frame
			low = minf(low, p.eye().y)
		p.wish = Vector2.ZERO
		var up: bool = p.global_position.z < 41.2 and p.global_position.y > tall - 0.1
		check(up == (tall < 0.6), "%.2f m is %s" % [tall, "walked up" if tall < 0.6 else "a wall"], p.global_position.snappedf(0.01))
		check(low > 1.4, "and the eye does not drop", snappedf(low, 0.01))
		block.free()
		await seconds(0.1)


func _walls() -> void:
	part("Over a yard wall")
	await fresh(23.0)
	await empty_streets()
	var p: Node3D = game.player
	for row: Array in [["the yamen", Vector3(-44, 0, 18.8)], ["the archive", Vector3(-120, 0, -155.2)], ["the barracks", Vector3(84, 0, -155.2)], ["the exchange", Vector3(84, 0, 45.8)]]:
		await put(row[1], PI)
		p.stamina = 1.0
		p.jump()
		check(p.doing == "mantle", "%s: the wall can be climbed" % row[0], p.global_position)
		await until(func() -> bool: return p.doing == "", 4.0)
		p.wish = Vector2(0, -1)
		await seconds(0.5)
		p.wish = Vector2.ZERO
		await seconds(0.8)
		check(p.global_position.z > row[1].z + 1.6 and p.global_position.y < 1.0 and game.state.health == game.State.FULL, "and he comes down inside unhurt", p.global_position.snappedf(0.1))
	await put(Vector3(-44, 0, 18.8), PI)
	p.stamina = 0.1
	p.jump()
	check(p.doing != "mantle", "out of breath he cannot")


func _ropes() -> void:
	part("A rope and a hook")
	await fresh(23.0)
	await empty_streets()
	var p: Node3D = game.player
	for row: Array in [["the palace wall", Vector3(-59.8, 0, -130), -PI * 0.5, 4.0], ["the city wall, from outside", Vector3(154.3, 0, 40), PI * 0.5, 8.0]]:
		game.state.bag.erase("hook")
		await put(row[1], row[2])
		check(not use_named("Climb"), "%s: not without one" % row[0])
		game.state.give("hook", 1)
		if not game.missions.done("back_way"):
			check(not use_named("Climb"), "a found hook doesn't skip the lesson")
			game.state.missions.done.append("back_way")
		var from: Vector3 = p.global_position
		check(use_named("Climb"), "with it", [from, p.rope()])
		p.wish = Vector2(0, -1)
		await until(func() -> bool: return p.doing == "", 25.0)
		p.wish = Vector2.ZERO
		await seconds(0.4)
		check(p.global_position.y > row[3], "up it", p.global_position.snappedf(0.1))
		var top: float = p.global_position.y
		var down := false
		for i in 16:
			p.yaw = row[2] + TAU * i / 16.0
			if p.rope().get("up", true): continue
			down = use_named("Climb down")
			break
		p.wish = Vector2(0, 1)
		await until(func() -> bool: return p.doing == "", 25.0)
		p.wish = Vector2.ZERO
		await seconds(0.4)
		check(down and p.global_position.y < top - 2.0 and game.state.health == game.State.FULL, "and down again unhurt", p.global_position.snappedf(0.1))


func _locks() -> void:
	part("Locks")
	await fresh(23.0)
	await empty_streets()
	var p: Node3D = game.player
	var rows: Array = game.doors.rows
	var gate: Dictionary = rows.filter(func(d: Dictionary) -> bool: return d.id == "yamen_gate")[0]
	await put(game.ways.nearest(gate.at + Vector3(sin(gate.yaw), 0, cos(gate.yaw)) * 1.6))
	check(not use_named("Pick the lock") and use_named("Barred from inside"), "a gate has a beam, not a lock")
	var shut: Array = rows.filter(func(d: Dictionary) -> bool: return d.tag in ["yamen", "barracks", "archive"] and game.doors.has_lock(d) and not game.doors.can_open(d, d.at + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 2.0))
	if shut.is_empty(): return
	var d: Dictionary = shut[0]
	await put(game.ways.nearest(d.at + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 1.4))
	check(not use_named("Pick the lock") and use_named("Locked"), "the roof box teaches the first lock")
	game.state.missions.done.append("back_way")
	check(use_named("Pick the lock"), "a door has", d.id)
	await seconds(2.0)
	check(d.want < 0.5, "it takes a while")
	await seconds(4.0)
	check(d.open > 0.9 and d.mine, "and then it is open, and somebody may notice")
	var lin: Array = rows.filter(func(o: Dictionary) -> bool: return o.id == "library_1")
	# The censor, who used to leave it unbarred, lives in the capital now. The arrest list is still in there.
	if not lin.is_empty():
		var before: Vector3 = lin[0].at + Vector3(sin(lin[0].yaw), 0, cos(lin[0].yaw))
		await put(game.ways.nearest(before + (before - lin[0].at) * 0.4))
		check(use_named("Open the door") or use_named("Pick the lock"), "the south door of the library can be opened, or picked", game.reach._offers().map(func(o: Dictionary) -> String: return o.label))
		await seconds(7.0)
		check(await walk_to(game.ways.nearest(game.reach.paper_at("arrest_list")), false, 1.2, 60.0) and use_named("Read: "), "and the arrest list read", [game.player.global_position.snappedf(0.1), game.reach.paper_at("arrest_list")])
		if game.page == "read": game.open("")


## The way the story means: in by the gate before the drum with a tray, and
## then to wait. With the whole watch in its places.
func _palace() -> void:
	part("The palace, as a servant")
	seed(1)
	await fresh(18.2, "servant")
	game.state.missions.done.append("back_way")
	game.state.missions.done.append("night_tea")
	game.story.apply(["fact zhao.ill"])
	game.state.missions.act = 5
	game.court.settle()
	var p: Node3D = game.player
	await put(game.ways.nearest(game.world.place("palace_gate").at + Vector3(0, 0, 9)))
	var most := [0.0]
	var look := func() -> void:
		for g: Node3D in game.watch.watchers: most[0] = maxf(most[0], g.meter)
	physics_frame.connect(look)
	check(await walk_to(game.ways.nearest(Vector3(-30, 0, -76)), false, 1.2, 40.0), "in by the gate", p.global_position.round())
	game.wait_until(23.0, false)
	await seconds(1.0)
	for id: String in ["zhao"]:
		var f: Node3D = game.court.who(id)
		var goal: Vector3 = game.ways.nearest(f.global_position + Basis(Vector3.UP, f.rotation.y) * Vector3(0, 0, -1.0))
		# By night doors are shut on the way through the halls. E opens them.
		for i in 6:
			if await walk_to(goal, false, 1.2, 45.0): break
			if use_named("Open the") or use_named("Pick the lock"): await seconds(6.0)
		check(use_named("Speak to " + f.title), "%s can be spoken to" % f.title, snappedf(p.global_position.distance_to(f.global_position), 0.1))
		while game.page != "":
			if game.page == "scene": game.cinema.finish()
			elif game.page == "tale": game.turn_tale()
			else: game.speak("")
	await walk_to(game.ways.nearest(game.reach.paper_at("clan_letters")), false, 1.0, 40.0)
	check(use_named("Read: Four letters"), "and what lies on his table read")
	if game.page == "read": game.open("")
	physics_frame.disconnect(look)
	check(most[0] < 1.0 and game.state.health == game.State.FULL, "and nobody is sure of him", snappedf(most[0], 0.01))
