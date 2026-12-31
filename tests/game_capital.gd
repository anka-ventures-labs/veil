extends "res://tests/game_border.gd"
## Yunjing, the third place: that one can get into its yards, halls and stores
## and out again, over the roofs of the Reeds from one end to the other, onto
## the ships, the walls and the ledges; that the palace stays shut; and that
## its guards and people live there.

const FROM := Vector3(0, 0, 60)
const YARDS := [["Steward Cao's front court", -196, 0, -135], ["his hall", -192, 0.6, -143.6], ["his house", -196, 0.6, -176], ["his garden", -196, 0, -199.6], ["his library", -192, 0.6, -233], ["his treasury", -167, 0.3, -158], ["his kitchens, by the side door", -160, 0, -172],
	["the Secretariat's yard", -84, 0, -92], ["its hall", -76, 0.6, -74.4], ["the clerks' room", -100.6, 0.45, -57.6], ["the censors' yard", -186, 0, -80], ["the house of files", -176, 1.1, -92.7], ["the censors' hall", -172, 0.6, -63.6],
	["the guild's yard", 58, 0, -88], ["its vault", 58, 0.3, -57.6], ["the pagoda's court", 148, 0, -52], ["the temple", 155, 1.0, -92.4], ["the drill yard", 192, 0, -180], ["the prison", 212, 0.2, -240], ["the armoury", 161, 0.3, -200],
	["the theatre's yard", 58, 0, 61], ["its gallery upstairs", 37, 3.0, 65.4], ["its stage", 58, 1.15, 53], ["behind the stage", 57, 1.15, 48.9], ["the west market", -93, 0, 57], ["the canal market", 88, 0, 140], ["the inn", -18, 0.4, 194], ["the teahouse", -18, 0.4, 75],
	["the granary's yard", 190, 0, 172], ["a store of grain", 161, 0.3, 180], ["the square in the Reeds", -208, 0, 150], ["the temple of the Reeds", -57.7, 1.0, 134], ["the ferryman's store", -171.5, 0.2, 188.6], ["the customs house", 58, 0.6, 252.6], ["a store in the harbour", -150, 0.3, 263], ["the sailors' inn", -28, 0.4, 264.6],
	["the stables", 178, 0, 254], ["the end of a pier", -150, 0.06, 321], ["the ship's stop", -34, 0.06, 316], ["the south bank, over the bridge of boats", -236, 0, 402], ["the west gate's stop", -312, 0, 24], ["the east gate's stop", 312, 0, 24]]
const LANES := 160.0
const VIEWS := ["steward_view", "harbour_view", "market_view", "granary_view", "reed_hill", "west_hill"]


func play() -> void:
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("_"))
	await _come()
	for name_: String in only if not only.is_empty() else ["_map", "_legs", "_ground", "_over", "_ships", "_ladders", "_walls", "_manned", "_shut", "_ledges", "_whose", "_life", "_lively", "_sleep"]: await call(name_)


func _come(hour := 10.0) -> void:
	await fresh(hour)
	game.state.reached["capital"] = true
	if not await game.travel.go("capital"): check(false, "he gets there", game.travel.refuses("capital"))
	print("  the change of place took %d ms, %d of them to build" % [game.travel.took, game.travel.built])
	game.wait_until(hour, false)
	game.player.puppet = true
	await seconds(0.2)


func _map() -> void: await _on_the_map(FROM, YARDS)


## `_legs from=0 to=15`: a part of them, on a slow machine.
func _legs() -> void:
	part("On foot")
	await empty_streets()
	game.gossip.rows.clear()
	for d: Dictionary in game.doors.rows: if not game.doors.sealed(d): d.want = 1.0
	await seconds(1.5)
	var first := 0
	var last := YARDS.size()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("from="): first = a.trim_prefix("from=").to_int()
		if a.begins_with("to="): last = a.trim_prefix("to=").to_int()
	await _in_and_out(FROM, YARDS.slice(first, last))


func _ground() -> void:
	part("The land holds")
	await empty_streets()
	await _drop(90, [-376, 376, -376, 568], func(x: float, z: float) -> bool: return z > 292 and z < 388 or game.world.areas("water").any(func(a: Dictionary) -> bool: return game.zones.inside(a.box, Vector3(x, 0, z), 2.0)))


## Straight on, as somebody would who holds the stick forward, and jumps where he must.
func _step_to(to: Vector2, most := 14.0) -> bool:
	var p: Node3D = game.player
	var left := most
	while Vector2(p.global_position.x, p.global_position.z).distance_to(to) > 0.45:
		var d := to - Vector2(p.global_position.x, p.global_position.z)
		p.yaw = atan2(-d.x, -d.y)
		p.wish = Vector2(0, -1)
		await physics_frame
		left -= 1.0 / 60.0
		if left < 0.0: break
	p.wish = Vector2.ZERO
	return left >= 0.0


func _over() -> void:
	part("Over the roofs of the Reeds")
	await empty_streets()
	var p: Node3D = game.player
	var way: Array = game.world.plan.over
	var decks: Array = game.marks.of("ladder").filter(func(m: Dictionary) -> bool: return m.place.begins_with("roof_deck"))
	check(decks.size() == 3, "three drying floors have ladders", decks.size())
	var l: Dictionary = decks[0]
	await put(l.at + Vector3(sin(l.yaw), 0, cos(l.yaw)) * 0.8)
	check(use_named("Climb the ladder"), "he is offered the first", p.global_position)
	await until(func() -> bool: return p.doing == "ladder", 4.0)
	p.wish = Vector2(0, -1)
	await until(func() -> bool: return p.doing == "", 20.0)
	p.wish = Vector2.ZERO
	await seconds(0.6)
	check(p.global_position.y > 5.3, "and stands as high as the roofs", p.global_position.snappedf(0.1))
	var low := 99.0
	var stuck: Array = []
	for q: Array in way.slice(1):
		if not await _step_to(Vector2(q[0], q[1])): stuck.append([q, p.global_position.snappedf(0.1)])
		low = minf(low, p.global_position.y)
		if stuck.size() > 2: break
	var long := 0.0
	for i in way.size() - 1: long += Vector2(way[i][0], way[i][1]).distance_to(Vector2(way[i + 1][0], way[i + 1][1]))
	check(stuck.is_empty() and low > 4.6, "%d m from roof to roof, and never down" % roundi(long), [stuck, "lowest", snappedf(low, 0.1), "health", game.state.health])
	game.disguise.weigh(game)
	check(not game.disguise.why.contains("roof"), "nobody minds him up there", game.disguise.why)
	await put(Vector3(-57, 9.6, -76))
	game.disguise.weigh(game)
	check(game.disguise.zone.tag == "yamen", "as they do over the Secretariat", [game.disguise.why, game.disguise.zone.tag])


func _ships() -> void:
	part("On board")
	await empty_streets()
	var p: Node3D = game.player
	var bad: Array = []
	var n := 0
	for s: Dictionary in game.world.places("harbour"):
		if not s.kind.begins_with("ship") or s.at.z > 330: continue
		n += 1
		# From the pier beside it, over its side.
		var pier := Vector3(s.at.x, 0.06, clampf(s.at.z + 1.5, 303, 322))
		var near := 1000.0
		for q: Dictionary in game.world.places("pier"): if absf(q.at.x - s.at.x) < absf(near - s.at.x): near = q.at.x
		pier.x = near + signf(s.at.x - near) * 1.2
		await put(pier)
		await _step_to(Vector2(s.at.x + signf(s.at.x - near) * 0.6, pier.z + 0.4), 5.0)
		await seconds(0.8)
		if absf(p.global_position.x - s.at.x) > 1.9 or p.global_position.y < -0.8 or p.global_position.y > 2.4: bad.append([s.id, p.global_position.snappedf(0.1)])
	# Running, one overshoots so small a landing and falls into the water, which is as it should be.
	var steps: Dictionary = {}
	for q: Dictionary in game.world.places("quay_steps"): if q.at.x < 95.0 and absf(q.at.z - 160.0) < 6.0: steps = q
	var low: Vector3 = steps.at + Vector3(0.9, -0.96, 0)
	await put(game.ways.nearest(low + Vector3(-7, 0.96, -8)))
	var down: bool = await walk_to(game.ways.nearest(low), false, 0.4, 30.0) and p.global_position.y < -0.5
	check(down and await walk_to(game.ways.nearest(low + Vector3(-7, 0.96, -8)), false, 0.8, 30.0) and p.global_position.y > -0.2, "a landing at the canal, down to the water and up again", [down, p.global_position.snappedf(0.1)])
	check(n >= 9 and bad.is_empty(), "%d ships can be stepped onto from their piers" % n, bad)


func _ladders() -> void:
	part("Ladders")
	await empty_streets()
	await _up_and_down(["lookout_1", "lookout_3", "harbour_lookout", "tenement_2_001"])


func _walls() -> void:
	part("Over the walls")
	await empty_streets()
	await _over_walls([["Cao's house, from the lane by the moat", Vector3(-153.1, 0, -220), PI * 0.5, 1.0], ["the archive, from behind", Vector3(-190, 0, -106.9), PI, 1.0], ["the Secretariat, from the avenue's back lane", Vector3(-29.1, 0, -60), PI * 0.5, 1.0], ["the guild", Vector3(27.1, 0, -80), -PI * 0.5, 1.0]])
	game.state.missions.done.append("back_way")
	game.state.give("hook", 1)
	await _by_rope([["the city's wall, from the harbour", Vector3(-85, 0, 232.3), 0.0, 8.5], ["and from the west road", Vector3(-244.3, 0, -40), -PI * 0.5, 8.5]])
	part("On the city's wall")
	for row: Array in [["south", Vector3(20, 0, 220), Vector3(20, 10, 228)], ["east", Vector3(228, 0, 60), Vector3(240, 10, 90)], ["west", Vector3(-230, 0, -54), Vector3(-240, 10, -100)]]:
		await put(game.ways.nearest(row[1]))
		check(await walk_to(game.ways.nearest(row[2]), false, 1.0, 60.0) and game.player.global_position.y > 8.6, "the %s ramp leads up to the walk" % row[0], game.player.global_position.snappedf(0.1))


## The capital is the best guarded of the three, and by hand.
func _manned() -> void:
	part("Its watch")
	await _come()
	var all: Array = game.watch.guards
	# The plain model has the rounds and the plan's own posts, and few of the buildings'.
	var plain: bool = game.greybox
	check(all.size() >= (115 if plain else 160) and all.size() <= 195, "some hundred and seventy-five keep the city while the palace is shut", all.size())
	check(all.filter(func(g: Node3D) -> bool: return g.ranged).size() * 4 <= all.size(), "not one in four has a crossbow", all.filter(func(g: Node3D) -> bool: return g.ranged).size())
	var masters := func() -> int: return game.watch.guards.filter(func(g: Node3D) -> bool: return g.master).size()
	check(masters.call() >= (3 if plain else 6), "masters lead a few of the rounds and stand with the steward", masters.call())
	game.state.facts["place.palace.open"] = true
	await seconds(3.0)
	check(masters.call() >= (6 if plain else 15) and game.watch._behind.is_empty(), "and most of them are in the palace, inside its halls too", [masters.call(), game.watch._behind.size()])
	game.state.facts.erase("place.palace.open")
	await _come()


func _shut() -> void:
	part("The palace is shut")
	# By day, or its gates are shut for another reason: a whole run of this takes till evening.
	game.wait_until(10.0, false)
	await empty_streets()
	var p: Node3D = game.player
	var gate: Dictionary = game.doors.rows.filter(func(d: Dictionary) -> bool: return d.id == "palace_gate")[0]
	await seconds(2.0)
	check(gate.open < 0.01 and not game.doors.can_open(gate, gate.at + Vector3(0, 0, 3)), "its gate does not open by day", gate.open)
	await put(Vector3(-40, 10.4, -142))
	check(p.global_position.y > 9.0, "he can stand on its wall", p.global_position.snappedf(0.1))
	await _step_to(Vector2(-40, -160), 3.0)
	check(p.global_position.z > -147 and p.global_position.y > 8.0, "and gets no farther", p.global_position.snappedf(0.1))
	check(game.watch.guards.all(func(g: Node3D) -> bool: return not game.zones.inside([-116, -330, 116, -146], g.global_position)), "and no men are spent on it")
	var men: int = game.watch.guards.size()
	game.state.facts["place.palace.open"] = true
	await seconds(2.0)
	check(not game.doors.sealed(gate) and game.doors._barred.is_empty() and gate.open > 0.5, "a fact of the story opens it", gate.open)
	check(game.watch.guards.size() > men + 20, "and its guards are there", [men, game.watch.guards.size()])


func _ledges() -> void:
	part("High ground")
	await empty_streets()
	await _stand_on(FROM, VIEWS)
	_see("steward_view", "the steward's front court", [Vector3(-196, 1.5, -130), Vector3(-204, 1.5, -128), Vector3(-187, 1.5, -128), Vector3(-196, 1.5, -118)])
	_see("west_wall", "the censors' yard", [Vector3(-186, 1.5, -80), Vector3(-160, 1.5, -80), Vector3(-196, 1.5, -80), Vector3(-170, 1.5, -79)])
	_see("harbour_view", "the quay", [Vector3(200, 1.5, 290), Vector3(150, 1.5, 290), Vector3(214, 1.5, 318), Vector3(110, 1.5, 290)])
	_see("market_view", "the west market", [Vector3(-93, 1.5, 80), Vector3(-93, 1.5, 48), Vector3(-104, 1.5, 78), Vector3(-76, 1.5, 78)])
	_see("granary_view", "the granary's yard", [Vector3(174, 1.5, 150), Vector3(176, 1.5, 172), Vector3(172, 1.5, 196), Vector3(176, 1.5, 132)])
	_see("south_wall", "the harbour", [Vector3(-99, 1.5, 290), Vector3(-104, 1.5, 298), Vector3(-90, 1.5, 318), Vector3(-108, 1.5, 290)])
	_see("reed_hill", "the harbour road and the piers", [Vector3(0, 1.5, 290), Vector3(-34, 1.5, 320), Vector3(40, 1.5, 320), Vector3(58, 1.5, 285)])


func _whose() -> void:
	part("Whose ground it is")
	var at := func(x: float, y: float, z: float, hour: float) -> int: return game.zones.at(Vector3(x, y, z), hour).rank
	check(at.call(0, 0, 60, 12.0) == 0 and at.call(-93, 0, 60, 23.0) == 0, "avenue and market are anybody's")
	check(at.call(-196, 0, -135, 12.0) == 3 and at.call(-196, 0, -210, 12.0) == 3, "Cao's house and garden are forbidden", [at.call(-196, 0, -135, 12.0), at.call(-196, 0, -210, 12.0)])
	check(at.call(-78, 0, -92, 12.0) == 2 and at.call(-176, 0, -80, 12.0) == 2 and at.call(190, 0, 172, 12.0) == 2, "Secretariat, archive and granary are restricted")
	check(at.call(56, 0, 262, 12.0) == 0 and at.call(56, 0, 262, 22.0) == 2, "the customs house is open by day")
	check(at.call(58, 0, 70, 22.0) == 0 and at.call(155, 0, -52, 12.0) == 0 and at.call(155, 0, -52, 23.0) == 2, "the theatre always, the temple by day")
	check(at.call(192, 0, -180, 12.0) == 3 and at.call(-60, 10, 228, 12.0) == 3 and at.call(0, 0, 288, 23.0) == 0, "barracks and walls are the guards', the harbour is not")
	check(at.call(330, 0, 60, 12.0) == 0, "and the fields are nobody's")
	check(game.world.district(Vector3(-150, 0, 180)) == "The Reeds" and game.world.district(Vector3(0, 0, 288)) == "Harbour" and game.world.district(Vector3(0, 0, 60)) == "Grand Avenue", "the wards have their names")


func _life() -> void: await _lives(Vector3(0, 0, 60), 50, 14, "Grand Avenue", "barracks")


## A large city must not be an empty one: who is about him a minute after he came to each quarter.
func _lively() -> void:
	part("Company in every quarter")
	await _come(10.0)
	for row: Array in [["the avenue", Vector3(0, 0, 60), 18], ["the west market", Vector3(-93, 0, 62), 18], ["the cross street", Vector3(-80, 0, 8), 18], ["the quay", Vector3(-70, 0, 290), 14], ["the canal market", Vector3(88, 0, 150), 14], ["the Reeds", Vector3(-140, 0, LANES), 6], ["the theatre", Vector3(58, 0, 72), 6]]:
		await put(game.ways.nearest(row[1]))
		await seconds(45.0)
		var near: int = game.crowd.people.filter(func(p: Node3D) -> bool: return p.up() and p.global_position.distance_to(game.player.global_position) < 45.0).size()
		check(near >= row[2], "%s has people in it" % row[0], [near, "of", game.crowd.people.size()])


func _sleep() -> void:
	part("A bed, and a beating")
	await _come(20.0)
	await put(game.spot(game.world.site.bed.place, game.world.site.bed.off))
	check(use_named("Sleep"), "the ferryman's store has a bed for him", game.player.global_position.snappedf(0.1))
	game.open("")
	game.state.bag.rounds = 9
	game._captured()
	await until(func() -> bool: return not game.player.gone, 8.0)
	check(game.player.global_position.distance_to(game.marks.of("start")[0].at) < 1.5, "beaten down, he wakes by the ferryman's store", game.player.global_position.snappedf(0.1))
	check(game.zones.at(game.state.evidence.at, 12.0).tag in ["barracks", "yamen"], "and his things are locked up", game.state.evidence)
