extends "res://tests/game_lab.gd"
## The four tall watchtowers in the corners of the town wall: found on foot,
## climbed by their ladder and left again, nobody's post, and good to shoot from.
##   sh tests/check.sh perches      and with PLACE=world in the city itself

const HIGH := 18.0


func play() -> void:
	await fresh(10.0)
	var towers: Array = game.world.places("lookout").filter(func(t: Dictionary) -> bool: return t.kind == "watchtower")
	part("Four corners")
	var corners := {}
	for t: Dictionary in towers: corners[Vector2(signf(t.at.x), signf(t.at.z))] = absf(t.at.x) > 130.0 and absf(t.at.z) > 155.0
	check(towers.size() == 4 and corners.size() == 4 and not false in corners.values(), "one in each corner of the wall", towers.map(func(t: Dictionary) -> Vector3: return t.at))
	for kind: String in ["post", "drum"]:
		check(game.world.marks(kind).all(func(m: Dictionary) -> bool: return not m.get("place", "").begins_with("watchtower")), "no %s on any" % kind)
	check(game.watch.guards.all(func(g: Node3D) -> bool: return towers.all(func(t: Dictionary) -> bool: return Vector2(g.global_position.x - t.at.x, g.global_position.z - t.at.z).length() > 3.5)), "and nobody of the watch stands there")
	await empty_streets()
	for t: Dictionary in towers: await _one(t)


func _one(t: Dictionary) -> void:
	part(t.id)
	var p: Node3D = game.player
	var l: Dictionary = game.marks.of("ladder").filter(func(m: Dictionary) -> bool: return m.place == t.id)[0]
	var out := Vector3(sin(l.yaw), 0, cos(l.yaw))
	check(is_equal_approx(l.height, HIGH), "its ladder is as high as its deck", l.height)
	var foot: Vector3 = l.at + out * 0.8
	var path: PackedVector3Array = game.ways.find(Vector3(40, 0, 0), foot)
	check(not path.is_empty() and path[-1].distance_to(foot) < 1.2, "a way leads to its foot", path[-1] if not path.is_empty() else null)
	await put(foot)
	check(use_named("Climb the ladder"), "the ladder is offered")
	await until(func() -> bool: return p.doing == "ladder", 4.0)
	# Each step looked at: no leap, no fall, and nothing in the way of the body.
	var was: Vector3 = p.global_position
	var leap := 0.0
	var sunk := 0.0
	p.wish = Vector2(0, -1)
	for i in 1200:
		await physics_frame
		leap = maxf(leap, p.global_position.distance_to(was))
		sunk = maxf(sunk, was.y - p.global_position.y)
		was = p.global_position
		if p.doing == "": break
	p.wish = Vector2.ZERO
	await seconds(0.6)
	check(absf(p.global_position.y - HIGH) < 0.15 and p.is_on_floor() and p.doing == "", "he stands on the deck", p.global_position)
	check(leap < 0.25 and sunk < 0.1, "without a leap or a slip on the way", [leap, sunk])
	check(p.on_lookout() and game.state.health == game.State.FULL, "unhurt, on a lookout")
	check(p._room(p.global_position + Vector3(0, 0.05, 0), p.STAND), "with room to stand")
	check(game.zones.at(p.global_position, 10.0).rank == 0, "on ground that nobody forbids", game.zones.at(p.global_position, 10.0))
	check(game.chests.rows.any(func(r: Dictionary) -> bool: return absf(r.at.y - HIGH) < 0.1 and Vector2(r.at.x - t.at.x, r.at.z - t.at.z).length() < 3.3), "where a chest waits")
	# Round the whole deck along the rail; it holds him.
	var turn := Basis(Vector3.UP, l.yaw)
	var fell := false
	for c: Vector3 in [Vector3(2.6, 0, 2.6), Vector3(2.6, 0, -2.7), Vector3(-1.2, 0, -2.8), Vector3(-2.5, 0, 2.6)]:
		var at: Vector3 = t.at + turn * c + Vector3(0, HIGH + 0.05, 0)
		await put(at)
		p.yaw = atan2(-(turn * c).x, -(turn * c).z)
		p.wish = Vector2(0, -1)
		await seconds(0.8)
		p.wish = Vector2.ZERO
		if p.global_position.y < HIGH - 0.3: fell = true
	check(not fell, "the parapet keeps him in at every corner", p.global_position)
	# From the corner toward the town, over the parapet, what can be hit?
	var inward := Vector3(-signf(t.at.x), 0, -signf(t.at.z))
	var eye: Vector3 = t.at + inward * 2.75 + Vector3(0, HIGH + 1.62, 0)
	var seen := 0
	var asked := 0
	for x in 12:
		for z in 12:
			var on: Vector3 = t.at + Vector3(inward.x * (4.0 + 9.0 * x), 1.4, inward.z * (4.0 + 9.0 * z))
			if game.ray(on + Vector3(0, 3.0, 0), on - Vector3(0, 1.3, 0), 1): continue
			asked += 1
			if game.clear(eye, on): seen += 1
	check(seen > asked * 0.3, "of open places within 110 m it commands a good part", "%d of %d" % [seen, asked])
	var back := t.at + inward * 2.6 + Vector3(0, HIGH + 0.05, 0) as Vector3
	await put(back)
	p.crouch(true)
	await seconds(0.5)
	var low: Vector3 = p.eye()
	check(low.y < HIGH + 1.06 and not game.clear(low, low + inward * 12.0 - Vector3(0, 6.0, 0)), "and crouched he is behind boards", low.y - HIGH)
	p.crouch(false)
	# The watch knows that it is reached by the ladder, not on foot.
	var way: Dictionary = game.watch.climbs.way_to(l.at - out * 1.45 + Vector3(0, HIGH, 0))
	check(way.get("at", Vector3.INF) == l.at, "whoever hunts him has to take the ladder", way)
	await put(l.at - out * 1.45 + Vector3(0, HIGH + 0.05, 0))
	check(use_named("Climb down"), "the way down is offered")
	await until(func() -> bool: return p.doing == "ladder", 4.0)
	p.wish = Vector2(0, 1)
	await until(func() -> bool: return p.doing == "", 25.0)
	p.wish = Vector2.ZERO
	await seconds(0.4)
	check(p.global_position.y < 0.3 and game.state.health == game.State.FULL, "and he comes down unhurt", p.global_position)
