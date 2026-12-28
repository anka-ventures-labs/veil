extends "res://tests/game_lab.gd"
## Last Well, the second place: that one can get into every yard and house of
## it and out again on foot, up every ladder and ledge, that nobody falls
## through the ground, and that its guards and people live there.

const STREET := Vector3(30, 0, 1)
## What a man must be able to walk to and back: [name, x, y, z].
const INSIDE := [["the headquarters, by its gate", -84, 0, -20], ["its kitchen, by the side door", -58, 0, -52], ["the command hall", -80, 0.6, -40.6], ["the prison yard", -131, 0, -24], ["the passage before the cells", -128, 0.2, -50.4],
	["the armoury yard", -36, 0, -47], ["the drill yard", -84, 0, 34], ["a barrack room", -132.6, 0.2, 24], ["the barbican", -168, 0, 0], ["the field army's camp", -78, 0, 170], ["the commander's tent", -77, 0, 194.6],
	["the shrine's court", 113, 0, -50], ["the inn's yard", 117, 0, 56], ["his room at the inn", 97.4, 0.2, 47.4], ["the inn's hall", 117, 0.4, 76.4], ["the stables", 34, 0, 38], ["the smithy", 5, 0, 30.6], ["the empty house", 29, 0.2, 80.6],
	["a yard in the north", 3, 0, -76], ["another", 41, 0, -78], ["a house there", 4.4, 0.2, -46], ["a yard in the south", 5, 0, 84], ["the teahouse", 35, 0.4, -14], ["a shop", 23.4, 0.2, 12.6]]
const LEDGES := ["red_bluff", "broken_tower", "camel_back", "dune_top"]


func play() -> void:
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("_"))
	await _come()
	for name_: String in only if not only.is_empty() else ["_map", "_legs", "_ground", "_ladders", "_walls", "_ledges", "_whose", "_life", "_sleep"]: await call(name_)


func _come(hour := 10.0) -> void:
	await fresh(hour)
	game.state.reached["border"] = true
	if not await game.travel.go("border"): check(false, "he gets there", game.travel.refuses("border"))
	game.wait_until(hour, false)
	game.player.puppet = true
	await seconds(0.2)


func _gap(from: Vector3, at: Vector3) -> float:
	var way: PackedVector3Array = game.ways.find(game.ways.nearest(from), at)
	return way[-1].distance_to(at) if way else 999.0


func _map() -> void: await _on_the_map(STREET, INSIDE)


func _on_the_map(from: Vector3, inside: Array) -> void:
	part("On the map of ways")
	var bad: Array = []
	for r: Array in inside:
		var at := Vector3(r[1], r[2], r[3])
		var there := _gap(from, at)
		var back := _gap(at, from)
		if there > 1.3 or back > 1.3: bad.append("%s, %.1f there, %.1f back" % [r[0], there, back])
	check(bad.is_empty(), "%d yards, halls and rooms can be walked into and out of" % inside.size(), bad)
	bad = []
	for r: Dictionary in game.world.plan.routes:
		# Round what is shut for now they walk on a wall that nobody gets to.
		if game.world.site.sealed.any(func(b: Dictionary) -> bool: return b.has("box") and not game.state.know(b.until) and game.zones.inside(b.box, Vector3(r.points[0][0], 0, r.points[0][2]), 8.0)): continue
		for p: Array in r.points:
			var at := Vector3(p[0], p[1], p[2])
			var on: float = game.ways.nearest(at).distance_to(at)
			# The wall's walk is reached by its ramps.
			if on > 1.2 or _gap(from, at) > 1.5: bad.append("%s %s: %.1f off, %.1f short" % [r.id, p, on, _gap(from, at)])
	check(bad.is_empty(), "every round can be walked, the walls' too", bad)
	bad = []
	var n := 0
	for kind: String in ["chest", "hide", "hideout", "post", "trader", "drum", "pray", "ladder", "notice", "stall", "horse", "cell", "door", "bed", "start"]:
		for m: Dictionary in game.marks.of(kind):
			if game.over(m.at) > 2.0 or game.world.site.sealed.any(func(b: Dictionary) -> bool: return b.has("box") and not game.state.know(b.until) and game.zones.inside(b.box, m.at, 6.0)): continue
			n += 1
			var gap := _gap(from, m.at)
			if gap > (2.4 if kind in ["bed", "horse", "cell"] else 2.0): bad.append("%s %s %s %.1f" % [kind, m.at.snappedf(0.1), m.get("place", ""), gap])
	check(bad.size() <= 3, "%d of %d marks can be reached" % [n - bad.size(), n], bad)
	bad = []
	for s: Dictionary in game.world.plan.spots:
		if s.tag != "perch" and _gap(from, Vector3(s.at[0], s.at[1], s.at[2])) > 3.0: bad.append(s.id)
	check(bad.is_empty(), "and every place with a name", bad)


## With the legs, through the real doors, there and back.
func _legs() -> void:
	part("On foot")
	await empty_streets()
	# Two guards are put by the granary to be overheard, and they beat whoever runs through the fort.
	game.gossip.rows.clear()
	for d: Dictionary in game.doors.rows: d.want = 1.0
	await seconds(1.5)
	await _in_and_out(STREET, INSIDE)


func _in_and_out(street: Vector3, inside: Array) -> void:
	var p: Node3D = game.player
	for r: Array in inside:
		var at: Vector3 = game.ways.nearest(Vector3(r[1], r[2], r[3]))
		# From a few steps before the last corner that is far enough off.
		var way: PackedVector3Array = game.ways.find(street, at)
		var from := street
		for i in range(way.size() - 1, 0, -1):
			from = way[i]
			if way[i].distance_to(at) > 24.0: break
		await put(from)
		var there: bool = await walk_to(at, true, 0.8, 60.0)
		var stood: Vector3 = p.global_position
		var back: bool = await walk_to(from, true, 0.8, 60.0)
		check(there and back and game.over(p.global_position) > -0.6, "%s, and out again" % r[0], [there, back, stood.snappedf(0.1), "from", from.snappedf(0.1), snappedf(p.stamina, 0.1), roundi(game.state.health)])


func _ground() -> void:
	part("The land holds")
	await empty_streets()
	await _drop(70, [-500, 565, -436, 436], func(_x: float, _z: float) -> bool: return false)


func _drop(many: int, within: Array, wet: Callable) -> void:
	var p: Node3D = game.player
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad: Array = []
	for i in many:
		var x := rng.randf_range(within[0], within[1])
		var z := rng.randf_range(within[2], within[3])
		if wet.call(x, z): continue
		var g: float = game.world.country.height(x, z)
		p.doing = ""
		p.velocity = Vector3.ZERO
		p.global_position = Vector3(x, maxf(g, 0.0) + 14.0, z) if game.zones.at(Vector3(x, 0, z), 10.0).tag == "country" else Vector3(x, g + 0.4, z)
		p._fall = 0.0
		game.state.health = game.State.FULL
		await seconds(1.9)
		if p.global_position.y < g - 0.4: bad.append([snappedf(x, 1), snappedf(z, 1), snappedf(p.global_position.y, 0.1), snappedf(g, 0.1)])
		p.gone = false
	check(bad.is_empty(), "%d places picked blindly hold him" % many, bad)
	game.state.health = game.State.FULL


func _ladders() -> void:
	part("Ladders")
	await empty_streets()
	await _up_and_down(["west_beacon", "north_beacon", "south_beacon", "far_beacon", "east_gate", "south_gate", "inn_gate", "barbican_gate"])


func _up_and_down(ids: Array) -> void:
	var p: Node3D = game.player
	for id: String in ids:
		var l: Dictionary = game.marks.of("ladder").filter(func(m: Dictionary) -> bool: return m.place == id)[0]
		await put(l.at + Vector3(sin(l.yaw), 0, cos(l.yaw)) * 0.8)
		check(use_named("Climb the ladder"), "%s: a ladder that is offered" % id, p.global_position)
		await until(func() -> bool: return p.doing == "ladder", 4.0)
		p.wish = Vector2(0, -1)
		await until(func() -> bool: return p.doing == "", 20.0)
		p.wish = Vector2.ZERO
		await seconds(0.8)
		var top: float = p.global_position.y
		check(absf(top - l.at.y - l.height) < 0.5 and p.is_on_floor(), "he stands on top", [snappedf(top, 0.1), snappedf(l.at.y + l.height, 0.1)])
		check(use_named("Climb down"), "and is offered the way down")
		await until(func() -> bool: return p.doing == "ladder", 4.0)
		p.wish = Vector2(0, 1)
		await until(func() -> bool: return p.doing == "", 25.0)
		p.wish = Vector2.ZERO
		await seconds(0.4)
		check(p.global_position.y < l.at.y + 0.6 and game.state.health == game.State.FULL, "which he takes unhurt", p.global_position.snappedf(0.1))


func _walls() -> void:
	part("Over the walls")
	await empty_streets()
	await _over_walls([["the headquarters, from behind", Vector3(-84, 0, -68.2), PI, 1.0], ["the headquarters, from the armoury", Vector3(-50.8, 0, -30), PI * 0.5, 1.0], ["the prison", Vector3(-119.9, 0, -30), PI * 0.5, 1.0]])
	game.state.missions.done.append("back_way")
	game.state.give("hook", 1)
	await _by_rope([["the fort's wall, from the north", Vector3(-90, 0, -82.4), PI, 8.5], ["the town's wall, from the road", Vector3(151.6, 0, 50), PI * 0.5, 4.0]])
	part("On the fort's wall")
	var p: Node3D = game.player
	for row: Array in [["north", Vector3(-46, 0, -73), Vector3(-90, 9, -78)], ["south", Vector3(-124, 0, 73), Vector3(-60, 9, 78)], ["east", Vector3(-19, 0, 26), Vector3(-14, 9, 60)], ["west", Vector3(-145, 0, 64), Vector3(-150, 9, 30)]]:
		await put(game.ways.nearest(row[1]))
		check(await walk_to(game.ways.nearest(row[2]), false, 1.0, 60.0) and p.global_position.y > 8.6, "the %s ramp leads up to the walk" % row[0], p.global_position.snappedf(0.1))


func _over_walls(rows: Array) -> void:
	var p: Node3D = game.player
	for row: Array in rows:
		await put(row[1], row[2])
		p.stamina = 1.0
		p.jump()
		check(p.doing == "mantle", "%s: the wall can be climbed" % row[0], p.global_position)
		await until(func() -> bool: return p.doing == "", 4.0)
		p.wish = Vector2(0, -1)
		await seconds(0.6)
		p.wish = Vector2.ZERO
		await seconds(0.8)
		check(p.global_position.y < 1.2 and p.global_position.distance_to(row[1]) > 1.4, "and he comes down inside", p.global_position.snappedf(0.1))
	game.state.health = game.State.FULL


func _by_rope(rows: Array) -> void:
	var p: Node3D = game.player
	for row: Array in rows:
		await put(row[1], row[2])
		check(use_named("Climb"), "%s: a rope holds" % row[0], p.global_position)
		p.wish = Vector2(0, -1)
		await until(func() -> bool: return p.doing == "", 25.0)
		p.wish = Vector2.ZERO
		await seconds(0.4)
		check(p.global_position.y > row[3], "up it", p.global_position.snappedf(0.1))


func _ledges() -> void:
	part("High ground")
	await empty_streets()
	await _stand_on(STREET, LEDGES)
	_see("red_bluff", "the headquarters", [Vector3(-84, 1.5, -20), Vector3(-104, 1.5, -22), Vector3(-64, 1.5, -22), Vector3(-84, 1.5, -13)])
	_see("red_bluff", "the drill yard", [Vector3(-106, 1.5, 34), Vector3(-84, 1.5, 34), Vector3(-62, 1.5, 34), Vector3(-84, 1.5, 48)])
	_see("broken_tower", "the east gate and the road", [Vector3(156, 1.5, 0), Vector3(172, 1.5, 4), Vector3(230, 0, 2), Vector3(190, 1.5, 2)])
	_see("camel_back", "the camp", [Vector3(-78, 1.5, 180), Vector3(-120, 1.5, 162), Vector3(-40, 1.5, 162), Vector3(-78, 1.5, 200)])
	_see("beacon_top", "the west wall and the road below it", [Vector3(-150, 10.6, -50), Vector3(-150, 10.6, 50), Vector3(-212, 1.5, 60), Vector3(-196, 1.5, 84)])


func _stand_on(street: Vector3, ids: Array) -> void:
	var p: Node3D = game.player
	for id: String in ids:
		var m: Dictionary = game.perch(id)
		# One on a tower or a wall has a ladder or a ramp, which have tests of their own.
		check(not m.is_empty() and (m.at.y > game.world.country.height(m.at.x, m.at.z) + 3.0 or _gap(street, m.at) < 2.0), "%s can be walked up to" % m.get("name", id), snappedf(_gap(street, m.at), 0.1))
		await put(m.at)
		check(p.global_position.y > m.at.y - 0.8, "and stood on", p.global_position.snappedf(0.1))


func _see(id: String, what: String, all: Array) -> void:
	var eye: Vector3 = game.perch(id).at + Vector3(0, 1.6, 0)
	var n := 0
	for t: Vector3 in all: if game.clear(eye, t): n += 1
	check(n >= ceili(all.size() * 0.5), "from %s one sees %s" % [game.perch(id).name, what], "%d of %d" % [n, all.size()])


func _whose() -> void:
	part("Whose ground it is")
	var at := func(x: float, y: float, z: float, hour: float) -> int: return game.zones.at(Vector3(x, y, z), hour).rank
	check(at.call(40, 0, 0, 12.0) == 0 and at.call(40, 0, 0, 23.0) == 0, "the street is anybody's")
	check(at.call(-80, 0, 0, 12.0) == 0 and at.call(-80, 0, 0, 22.0) == 2, "the fort's street by day only", [at.call(-80, 0, 0, 12.0), at.call(-80, 0, 0, 22.0)])
	check(at.call(-84, 0, -30, 12.0) == 3 and at.call(-131, 0, -30, 12.0) == 3, "headquarters and prison are forbidden", [at.call(-84, 0, -30, 12.0), at.call(-131, 0, -30, 12.0)])
	check(at.call(-84, 0, 34, 12.0) == 2 and at.call(-78, 0, 176, 12.0) == 2, "drill yard and camp are the army's")
	check(at.call(-90, 9, -78, 12.0) == 3 and at.call(117, 0, 56, 23.0) == 0, "the wall is forbidden, the inn is open all night")
	check(at.call(113, 0, -50, 12.0) == 0 and at.call(113, 0, -50, 23.0) == 2, "the shrine is open by day")
	check(at.call(300, 0, 60, 12.0) == 0, "and the desert is nobody's")


func _life() -> void: await _lives(Vector3(44, 0, 0), 45, 14, "Market Street", "the fort")


func _lives(street: Vector3, men: int, at_posts: int, ward: String, from_where: String) -> void:
	part("Who lives there")
	await _come(10.0)
	var posts: int = game.watch.guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "post").size()
	check(game.watch.guards.size() >= men and posts >= at_posts, "a garrison", "%d men, %d of them on posts" % [game.watch.guards.size(), posts])
	await put(game.ways.nearest(street))
	var from := {}
	for g: Node3D in game.watch.guards: from[g] = g.global_position
	await seconds(40.0)
	var walked := 0
	var low: Array = []
	for g: Node3D in from:
		if not is_instance_valid(g): continue
		if g.duty.kind == "beat" and g.visible and g.global_position.distance_to(from[g]) > 2.0: walked += 1
		if game.over(g.global_position) < -0.7: low.append(g.global_position.snappedf(0.1))
	check(walked >= 14, "who walk their rounds", walked)
	for p: Node3D in game.crowd.people: if game.over(p.global_position) < -0.7: low.append(p.global_position.snappedf(0.1))
	check(low.is_empty(), "nobody has fallen through the ground", low)
	var near: int = game.crowd.people.filter(func(p: Node3D) -> bool: return p.up() and p.away < 45.0).size()
	check(near >= 9, "the street has people in it at ten in the morning", [near, game.crowd.people.size()])
	check(game.crowd.people.any(func(p: Node3D) -> bool: return not p.stall.is_empty()), "somebody stands behind a counter")
	check(game.watch.calm(), "and nobody minds him")
	game.watch.raise(ward, game.player.global_position)
	await seconds(1.0)
	check(game.watch.guards.any(func(g: Node3D) -> bool: return g.duty.kind == "reserve"), "the drum brings men out of %s" % from_where)


func _sleep() -> void:
	part("A bed, and a beating")
	await _come(20.0)
	var bed: Dictionary = game.world.site.bed
	var at: Vector3 = game.spot(bed.place, bed.off)
	await put(at)
	check(use_named("Sleep"), "his room at the inn has a bed", game.player.global_position.snappedf(0.1))
	game.open("")
	game.state.bag.rounds = 9
	game._captured()
	await until(func() -> bool: return not game.player.gone, 8.0)
	check(game.player.global_position.distance_to(game.marks.of("start")[0].at) < 1.5, "beaten down, he wakes there", game.player.global_position.snappedf(0.1))
	check(game.state.evidence.get("name", "") == "the fort" and game.zones.at(game.state.evidence.at, 12.0).tag == "barracks", "and his things lie in the fort", game.state.evidence)
