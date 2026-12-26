extends "res://tests/game_capital.gd"
## The palace in Yunjing once it is open: every court on foot, five ways in that
## each ask for something else, the tower with the whole city under it, roofs
## that join, and a watch that is another by night.

const GATE := Vector3(0, 0, -106)
const COURTS := [["the great court", 0, 0, -172], ["the throne hall", 0, 4.66, -221], ["behind the throne", 20, 0, -246], ["the inner court", 24, 0, -282.6], ["the audience hall", 3, 1.5, -268], ["the Emperor's rooms", 0, 1.5, -293.6], ["the eunuchs' rooms", -53, 0.45, -292.6], ["the secretaries' rooms", 53, 0.45, -267],
	["the palace stores", -92, 0, -172], ["the kitchen yard", -84, 0, -224], ["the kitchens", -94.4, 0.45, -205], ["the ladies' court", -86, 0, -282], ["the ladies' rooms", -96, 0.45, -303.6], ["the lane in the west", -60.5, 0, -250], ["the lane in the east", 60.5, 0, -270],
	["the guards' yard", 90, 0, -168], ["the palace archive", 95, 0.6, -222], ["the treasury", 94, 1.1, -252.8], ["the garden", 0, 0, -318], ["the garden's west end", -100, 0, -324], ["under the tower", 74, 0, -292], ["the tower's top", 96, 24, -292]]


func play() -> void:
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("_"))
	await _come()
	for name_: String in only if not only.is_empty() else ["_courts", "_walks", "_clothes", "_water", "_along_the_walls", "_paid", "_by_night", "_rows", "_tower", "_hides", "_men"]: await call(name_)


func _come(hour := 10.0) -> void:
	await fresh(hour)
	game.state.reached["capital"] = true
	game.state.facts["place.palace.open"] = true
	if not await game.travel.go("capital"): check(false, "he gets there", game.travel.refuses("capital"))
	game.wait_until(hour, false)
	game.player.puppet = true
	await seconds(0.2)


func _courts() -> void: await _on_the_map(GATE, COURTS)


func _walks() -> void:
	part("On foot")
	await empty_streets()
	game.gossip.rows.clear()
	for d: Dictionary in game.doors.rows: if not game.doors.sealed(d): d.want = 1.0
	await seconds(1.5)
	await _in_and_out(GATE, COURTS)


func _clothes() -> void:
	part("In other clothes, by the west gate")
	await _come(10.0)
	await empty_streets()
	var gate: Dictionary = game.doors.rows.filter(func(d: Dictionary) -> bool: return d.id == "palace_west_gate")[0]
	await seconds(2.0)
	check(gate.open > 0.5, "it stands open by day", gate.open)
	await put(game.ways.nearest(Vector3(-149, 0, -174)))
	check(await walk_to(game.ways.nearest(Vector3(-92, 0, -172)), false, 0.8, 60.0), "and one walks in over its bridge", game.player.global_position.snappedf(0.1))
	game.disguise.weigh(game)
	check(game.disguise.zone.rank == 2 and game.disguise.offence > 0.5, "seen in his own clothes he is a stranger there", [game.disguise.zone, game.disguise.why])
	game.state.facts["zhao.ill"] = true
	if not "servant" in game.state.clothes: game.state.clothes.append("servant")
	game.state.worn = "servant"
	game.disguise.weigh(game)
	check(game.disguise.offence < 0.2, "in a servant's clothes nobody asks", [game.disguise.offence, game.disguise.why])


func _water() -> void:
	part("By water, through the kitchens' drain")
	await _come(23.0)
	await empty_streets()
	var p: Node3D = game.player
	await put(Vector3(-146.6, 0, -234))
	var stuck: Array = []
	for q: Vector2 in [Vector2(-138, -234), Vector2(-128, -233.5), Vector2(-118, -233.5), Vector2(-110, -234), Vector2(-86.4, -234), Vector2(-84.4, -235.6), Vector2(-84.4, -229.4)]:
		if not await _step_to(q, 24.0):
			stuck.append([q, p.global_position.snappedf(0.1)])
			break
		if q.x == -110.0: check(p.global_position.y < -1.5, "he wades under the wall and under the yard", p.global_position.snappedf(0.1))
	check(stuck.is_empty() and p.global_position.y > -0.2 and game.world.district(p.global_position) == "Palace Kitchens", "and comes up among the pots", [stuck, p.global_position.snappedf(0.1)])
	check(game.state.health == game.State.FULL, "unhurt", game.state.health)


func _along_the_walls() -> void:
	part("Over the roofs of the wall")
	await _come(23.0)
	await empty_streets()
	var p: Node3D = game.player
	await put(Vector3(-200, 10.1, -272))
	var down: Vector3 = game.ways.nearest(Vector3(-88, 0, -219))
	var way: PackedVector3Array = game.ways.find(p.global_position, down)
	check(way.size() > 1 and way[-1].distance_to(down) < 1.2 and Array(way).any(func(q: Vector3) -> bool: return q.y > 9.0 and absf(q.x + 120.0) < 3.0), "from the city's wall one gets onto the palace's", [way.size()])
	check(await walk_to(down, false, 1.0, 90.0) and p.global_position.y < 1.0, "and down its ramp into the kitchens", p.global_position.snappedf(0.1))


func _paid() -> void:
	part("By the north gate, for money")
	await _come(23.0)
	var gate: Dictionary = game.doors.rows.filter(func(d: Dictionary) -> bool: return d.id == "palace_north_gate")[0]
	var out: Vector3 = gate.at + Vector3(0, 0, -3)
	await seconds(1.0)
	check(gate.open < 0.01 and not game.doors.can_open(gate, out), "nobody opens it for nothing", gate.open)
	game.state.facts["palace.north.paid"] = true
	check(game.doors.can_open(gate, out), "paid, they leave it off the bar, by night as well")
	game.doors.use(gate)
	await seconds(2.0)
	check(gate.open > 0.5, "and it opens", gate.open)
	await empty_streets()
	await put(game.ways.nearest(Vector3(0, 0, -366)))
	check(await walk_to(game.ways.nearest(Vector3(0, 0, -320)), false, 0.8, 60.0), "over the bridge into the garden", game.player.global_position.snappedf(0.1))


func _by_night() -> void:
	part("Up the east wall by night")
	await _come(12.0)
	var by := func() -> int: return game.watch.guards.filter(func(g: Node3D) -> bool: return g.visible and g.up() and g.global_position.y > 8.0 and absf(g.global_position.x - 120.0) < 6.0 and g.global_position.z < -225.0 and g.global_position.z > -326.0).size()
	await seconds(3.0)
	var day: int = by.call()
	await _come(23.0)
	await seconds(3.0)
	check(day > 0 and by.call() < day, "the garden's wall is walked by day and not by night", [day, by.call()])
	await empty_streets()
	game.state.give("hook", 1)
	var p: Node3D = game.player
	await put(Vector3(146.6, 0, -285))
	await _step_to(Vector2(132.7, -285), 12.0)
	check(p.global_position.y < -1.5, "he swims the moat", p.global_position.snappedf(0.1))
	p.stamina = 1.0
	p.yaw = PI * 0.5
	p.jump()
	await until(func() -> bool: return p.doing == "", 4.0)
	await _step_to(Vector2(124.3, -285), 6.0)
	check(p.global_position.y > -0.3, "climbs out on the other side", p.global_position.snappedf(0.1))
	await put(Vector3(124.3, 0, -285), PI * 0.5)
	check(use_named("Climb"), "a rope holds", p.global_position)
	p.wish = Vector2(0, -1)
	await until(func() -> bool: return p.doing == "", 25.0)
	p.wish = Vector2.ZERO
	await seconds(0.4)
	check(p.global_position.y > 8.5, "and he stands on the wall over the tower garden", p.global_position.snappedf(0.1))


func _rows() -> void:
	part("Roofs that join")
	await empty_streets()
	var p: Node3D = game.player
	# From the side rooms of the great court over a door's roof, along the red wall, to those of the inner court.
	await put(Vector3(53.8, 7.0, -152))
	var low := 99.0
	var stuck: Array = []
	for q: Vector2 in [Vector2(53.8, -166), Vector2(55.8, -170.8), Vector2(57.6, -174), Vector2(57.6, -180), Vector2(55.8, -183.4), Vector2(54.2, -186), Vector2(56.6, -198), Vector2(58, -198), Vector2(58, -230), Vector2(58, -256), Vector2(58, -288), Vector2(55.8, -290), Vector2(54.2, -302)]:
		var there := await _roof_to(q)
		low = minf(low, p.global_position.y)
		if not there:
			stuck.append([q, p.global_position.snappedf(0.1)])
			break
	check(stuck.is_empty() and low > 3.0, "130 m from the great court to the Emperor's side rooms, and never down", [stuck, snappedf(low, 0.1)])


## As _step_to, but he climbs what is in his way.
func _roof_to(to: Vector2) -> bool:
	var p: Node3D = game.player
	for i in 6:
		if await _step_to(to, 3.0 if i < 5 else 8.0): return true
		p.stamina = 1.0
		p.jump()
		await until(func() -> bool: return p.doing == "" and p.is_on_floor(), 3.0)
	return false


func _tower() -> void:
	part("The high tower")
	await empty_streets()
	var p: Node3D = game.player
	await put(game.ways.nearest(Vector3(74, 0, -292)))
	check(await walk_to(game.ways.nearest(Vector3(96, 24, -292)), false, 1.0, 120.0) and p.global_position.y > 23.5, "three stairs lead up it", p.global_position.snappedf(0.1))
	_see("sky_view", "the whole city", [Vector3(0, 20, 8), Vector3(155, 30, -72), Vector3(-196, 9, -146), Vector3(0, 18, 228), Vector3(-120, 12, 150), Vector3(-34, 12, 320), Vector3(0, 22, -222), Vector3(200, 8, 150)])


func _hides() -> void:
	part("Places to hide")
	var inside := func(kind: String) -> int: return game.marks.of(kind).filter(func(m: Dictionary) -> bool: return game.zones.inside([-117, -331, 117, -145], m.at)).size()
	check(inside.call("hide") >= 4 and inside.call("barrel") >= 14, "carts and barrels", [inside.call("hide"), inside.call("barrel")])
	check(inside.call("drum") >= 5 and inside.call("chest") >= 12, "drums and chests", [inside.call("drum"), inside.call("chest")])
	var far := 0.0
	var worst := ""
	for r: Array in COURTS:
		var least := 999.0
		for kind: String in ["hide", "barrel"]:
			for m: Dictionary in game.marks.of(kind): least = minf(least, m.at.distance_to(Vector3(r[1], r[2], r[3])))
		if least > far:
			far = least
			worst = r[0]
	check(far < 45.0, "none farther than 45 m from any court", [worst, snappedf(far, 0.1)])


func _men() -> void:
	part("The watch by day and by night")
	var count := func() -> Array:
		var out := [0, 0, 0]
		for g: Node3D in game.watch.guards:
			if not g.visible or not g.up(): continue
			var at: Vector3 = g.global_position
			if game.zones.inside([-58, -309, 58, -250], at): out[2] += 1
			elif game.zones.inside([-58, -250, 58, -146], at): out[1] += 1
			elif game.zones.inside([-117, -331, 117, -146], at): out[0] += 1
		return out
	await _come(12.0)
	await seconds(4.0)
	var day: Array = count.call()
	await _come(23.0)
	await seconds(4.0)
	var night: Array = count.call()
	check(day[0] >= 6 and day[1] >= 4 and day[2] >= 4, "men in every part by day: yards, great court, inner court", day)
	check(night[2] > day[2] and night[0] > day[0], "and more by night, most of all in the middle", night)
	var at := func(x: float, z: float) -> int: return game.zones.at(Vector3(x, 0, z), 12.0).rank
	check(at.call(-90, -172) == 2 and at.call(0, -172) == 2 and at.call(0, -222) == 3 and at.call(0, -282) == 3 and at.call(90, -240) == 3, "restricted in front, forbidden behind")
	check("The Emperor's Rooms" in game.world.site.strict and game.world.district(Vector3(0, 0, -295)) == "The Emperor's Rooms", "one drum in the middle wakes the city")
