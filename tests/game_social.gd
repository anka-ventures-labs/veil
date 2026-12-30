extends "res://tests/game_lab.gd"
## Clothes, ranks of ground, crowds, takedowns, bodies and townspeople.

const OPEN := Vector3(0, 0, 40)


func play() -> void:
	await _zones()
	await _blending()
	await _takedowns()
	await _town()


func _zones() -> void:
	part("Clothes and ground")
	await fresh(10.0)
	var tags := {}
	for d: Dictionary in game.world.plan.districts:
		var p := Vector3((d.box[0] + d.box[2]) * 0.5, 0, (d.box[1] + d.box[3]) * 0.5)
		tags[game.zones.at(p, 10.0).tag] = game.zones.at(p, 10.0).rank
	check(tags.size() >= 4, "the wards have different grounds", tags)
	var throne: Vector3 = game.world.place("throne").at
	check(game.zones.at(throne, 10.0).rank == 3, "the throne hall is forbidden")
	check(game.zones.at(OPEN, 10.0).rank == 0, "the avenue is anybody's")
	var yard: Vector3 = game.world.place("yamen_hall").at + Vector3(0, 0, 12)
	check(game.zones.at(yard, 15.0).rank == 0 and game.zones.at(yard, 10.0).rank > 0, "the yamen yard is open in petition hours only", [game.zones.at(yard, 15.0), game.zones.at(yard, 10.0).rank])
	await empty_streets()
	var wrong := {}
	for clothes: String in game.story.goods.clothes:
		game.state.worn = clothes
		await put(throne + Vector3(0, 0.6, 20))
		await seconds(0.2)
		wrong[clothes] = snappedf(game.disguise.offence, 0.01)
	check(wrong.field > 0.8 and wrong.townsman > 0.8, "nobody walks into the palace in a coat", wrong)
	game.state.facts["zhao.ill"] = true
	game.state.worn = "servant"
	await seconds(0.2)
	check(game.disguise.offence < 0.1, "but a servant who has heard about the tea does", game.disguise.why)
	game.state.worn = "townsman"
	await put(OPEN)
	await seconds(0.2)
	check(game.disguise.offence == 0.0, "a townsman in the street by day is fine")
	game.state.hour = 23.0
	await seconds(0.4)
	check(game.disguise.offence > 0.4 and game.disguise.why == "Out after curfew", "but not after the drum", game.disguise.why)
	game.state.facts["lantern_pass"] = true
	await seconds(0.2)
	check(game.disguise.offence == 0.0, "unless he has a lantern pass")
	game.state.hour = 10.0
	game.disguise.describe("townsman", game.state.elapsed)
	await seconds(0.2)
	check(game.disguise.offence > 0.4, "clothes that were described are no cover", game.disguise.why)
	game.state.clothes.append("monk")
	game.change_clothes("monk")
	check(game.state.worn=="townsman" and game.player.doing!="dress","a costume alone cannot skip Mei")
	game.state.missions.done.append("borrowed_coat")
	game.change_clothes("monk")
	await seconds(6.0)
	check(game.state.worn == "monk" and game.disguise.offence < 0.1, "others are", [game.state.worn, game.disguise.offence])


	game.state.clothes.append("servant")
	game.player.hide_in(OPEN)
	game.change_clothes("servant")
	await seconds(1.)
	check(game.state.worn=="monk" and game.player.hidden,"changing while hidden still takes time")
	game.player.stop_doing()
	await seconds(2.)
	check(game.state.worn=="monk" and not game.player.hidden,"leaving cover cancels the change")
	game.player.hide_in(OPEN)
	game.change_clothes("servant")
	await seconds(3.0)
	check(game.state.worn=="servant" and game.player.hidden and not game.player.person.visible,"changed without revealing a position")
	game.player.stop_doing()
	check(game.player.person.visible and game.state.worn=="servant","the new coat when he steps out")


func _blending() -> void:
	part("Blending in")
	await fresh(10.0)
	await empty_streets()
	await put(OPEN)
	check(not game.disguise.blended, "alone is not a crowd")
	for i in 3:
		var p: Node3D = game.crowd.add("townsman", OPEN + Vector3(1.5 * (i - 1), 0, -2))
		p.field = {"id": "", "what": "walk", "box": [-3, 35, 3, 45]}
		p.home = OPEN
		p.add_to_group("townsfolk")
		p.mood = p.Mood.BUSY
		p._rest = 60.0
	await seconds(0.3)
	check(game.disguise.blended, "three neighbours are")
	var burner: Dictionary = game.marks.of("pray").filter(func(m: Dictionary) -> bool: return game.zones.at(m.at, 10.0).tag == "temple")[0]
	await put(game.ways.nearest(burner.at))
	check(use_named("Pray"), "the burner can be prayed at", burner.at)
	await seconds(0.3)
	check(game.player.doing == "pray" and game.disguise.blended, "and a man who prays is left alone")
	game.player.wish = Vector2(0, -1)
	await seconds(0.3)
	check(game.player.doing == "", "walking gets up again")
	game.player.wish = Vector2.ZERO


func _takedowns() -> void:
	part("Takedowns and bodies")
	await fresh(10.0)
	await empty_streets()
	var g := one_guard(OPEN + Vector3(0, 0, -1.1), PI)
	g.staggered = 0.0
	await put(OPEN)
	g.rotation.y = PI # faces the player
	game.reach.look()
	check(not game.reach.can_take(g), "not from the front")
	for quiet: bool in [true]:
		await fresh(10.0)
		await empty_streets()
		g = one_guard(OPEN + Vector3(0, 0, -1.1), 0.0)
		var ear := one_guard(OPEN + Vector3(0, 0, -8 if quiet else -3.6), 0.0)
		await put(OPEN)
		game.reach.look()
		# F only gets an arm round him, and the left button then puts him to sleep.
		press("takedown")
		await seconds(0.4)
		press("fire")
		press("fire", false)
		var busy: bool = game.player.doing == "take"
		var t: float = game.state.elapsed
		await until(func() -> bool: return not g.up(), 5.0)
		await seconds(0.3)
		check(busy and g.life == g.Life.OUT, "from behind, %s" % ("held, then put to sleep" if quiet else "struck: quick"), "%.1f s" % (game.state.elapsed - t))
		check((ear.mind == ear.Mind.CALM) == quiet, "and %s" % ("unheard eight metres off" if quiet else "heard three metres off"), ear.Mind.keys()[ear.mind])
	game.watch.guards.filter(func(o: Node3D) -> bool: return o != g).map(func(o: Node3D) -> void: o.staggered = 99.0)
	game.Spoils.take(g, "uniform", game)
	check("watchman" in game.state.clothes, "a watchman's coat can be taken")
	# Not on to the next one, who stands five metres off.
	game.reach.next = null
	await empty_streets([g])
	await seconds(1.0)
	game.reach.look()
	press("use")
	await seconds(1.4)
	press("use", false)
	check(game.player.carrying == g, "the body can be lifted", [game.reach.grip.get("label"), g.name, game.player.carrying.name if game.player.carrying else "", game.player.global_position.distance_to(g.global_position), game.player.doing, game.reach.next])
	game.player.wish = Vector2(0, -1)
	await seconds(1.0)
	check(game.player.speed() < 1.6 and game.disguise.offence > 0.9, "carried slowly, and seen for what it is")
	check(g.global_position.distance_to(game.player.global_position + Vector3(0, 1.15, 0)) < 0.4, "the body on the shoulder goes along", g.global_position - game.player.global_position)
	game.reach.put_down()
	await seconds(0.3)
	check(g.global_position.distance_to(game.player.global_position) < 1.2, "and lies where it is put down", g.global_position - game.player.global_position)
	game.reach.lift(g)
	await seconds(1.1)
	game.player.wish = Vector2.ZERO
	var hay: Dictionary = game.marks.of("hide")[0]
	await put(game.ways.nearest(hay.at + Vector3(0, 0, 1.8)))
	game.reach.look()
	check(game.reach.use.get("label", "") == "Hide the body in the hay", "and put into a hay cart", game.reach.use.get("label"))
	press("use")
	press("use", false)
	check(game.player.carrying == null and game.bodies.row_of(g).hidden, "where it is out of sight")
	g = one_guard(OPEN, 0.0)
	await put(OPEN + Vector3(0, 0, 60))
	game.knocked(g, Vector3.FORWARD)
	game.bodies.row_of(g).wakes = game.state.elapsed + 1.0
	await seconds(3.0)
	check(g.up() and g.mind == g.Mind.SEARCH, "someone knocked out comes round and remembers")
	# Chain takedown only targets truly unaware guards and clears when conditions break.
	await fresh(10.0)
	await empty_streets()
	await put(OPEN)
	var first := one_guard(OPEN + Vector3(0, 0, -1.2), 0.0)
	var second := one_guard(OPEN + Vector3(2.5, 0, -1.2), 0.0)
	game._sort_near()
	second.mind = second.Mind.HUNT
	second.seen = false
	second.meter = 0.0
	game.reach._look_for_next(first)
	check(game.reach.next == null, "a hunting guard is not offered for chain takedown", game.reach.next)
	second.mind = second.Mind.CALM
	second.seen = true
	game.reach._look_for_next(first)
	check(game.reach.next == null, "a guard who already sees you is not offered for chain takedown")
	second.seen = false
	second.meter = 0.8
	game.reach._look_for_next(first)
	check(game.reach.next == null, "a nearly alerted guard is not offered for chain takedown")
	second.meter = 0.2
	game.reach._look_for_next(first)
	check(game.reach.next == second, "an unaware nearby guard is offered for chain takedown", game.reach.next)
	game.player.armed = true
	game.reach.tick(0.02)
	check(game.reach.next == null, "drawing a weapon clears chain takedown")
	game.player.armed = false
	game.reach._look_for_next(first)
	second.seen = true
	game.reach.tick(0.02)
	check(game.reach.next == null, "being spotted clears chain takedown")
	second.seen = false
	game.reach._look_for_next(first)
	second.mind = second.Mind.HUNT
	game.reach.tick(0.02)
	check(game.reach.next == null, "guard entering hunt clears chain takedown")
	second.mind = second.Mind.CALM
	game.reach._look_for_next(first)
	second.jump_to(OPEN + Vector3(10.0, 0, -1.2))
	game.reach.tick(0.02)
	check(game.reach.next == null, "moving out of range clears chain takedown")
	# Drop takedown requires clear horizontal, vertical, and diagonal paths.
	await empty_streets()
	var shelf := StaticBody3D.new()
	var s_col := CollisionShape3D.new()
	s_col.shape = BoxShape3D.new()
	s_col.shape.size = Vector3(2.0, 0.2, 2.0)
	shelf.add_child(s_col)
	game.add_child(shelf)
	shelf.global_position = OPEN + Vector3(0, 3.4, 0)
	var below := one_guard(OPEN + Vector3(0, 0, -1.5), 0.0)
	below.duty.at = below.global_position
	game.player.global_position = OPEN + Vector3(0, 3.55, -0.7)
	game.player.velocity = Vector3.ZERO
	await seconds(0.4)
	game.reach.look()
	check(game.reach.grip.get("how") == "ledge" and game.reach.grip.get("label") == "Drop takedown", "clear ledge offers Drop takedown", game.reach.grip)
	var wall := StaticBody3D.new()
	var w_col := CollisionShape3D.new()
	w_col.shape = BoxShape3D.new()
	w_col.shape.size = Vector3(2.5, 2.5, 0.2)
	wall.add_child(w_col)
	game.add_child(wall)
	wall.global_position = OPEN + Vector3(0, 4.6, -1.05)
	await seconds(0.2)
	game.reach.look()
	check(game.reach.grip.get("how") != "ledge", "solid wall blocks Drop takedown", game.reach.grip)
	wall.queue_free()
	shelf.queue_free()


func _town() -> void:
	part("Townspeople")
	await fresh(10.0)
	var day: int = game.crowd.people.size()
	game.state.hour = 23.5
	game._set_clock()
	game.crowd.fill()
	check(day >= 35 and day <= game.crowd.EVER and game.crowd.people.size() < day / 2.0, "many by day, few by night", [day, game.crowd.people.size()])
	await fresh(10.0)
	await seconds(20.0)
	var moving: int = game.crowd.people.filter(func(p: Node3D) -> bool: return p.velocity.length() > 0.3).size()
	check(moving >= 4, "they have errands", moving)
	await empty_streets()
	var p: Node3D = game.crowd.add("townsman", OPEN + Vector3(0, 0, -6))
	p.field = {"id": "", "what": "walk", "box": [-3, 35, 3, 45]}
	p.home = OPEN + Vector3(0, 0, -60)
	p.add_to_group("townsfolk")
	p.mood = p.Mood.BUSY
	p._rest = 99.0
	await put(OPEN)
	await seconds(0.3)
	game.crowd.shot(OPEN + Vector3(0, 1.6, 0), OPEN + Vector3(0, 1.6, -90))
	await seconds(1.5)
	check(p.mood in [p.Mood.FLEE, p.Mood.TELL], "a shot scatters them", p.Mood.keys()[p.mood])
	var g := one_guard(game.ways.nearest(OPEN + Vector3(4, 0, -20)), 0.0)
	g.staggered = 0.0
	p.halt()
	p.saw_at = OPEN + Vector3(0, 0, 30)
	p.mood = p.Mood.TELL
	p._left = 40.0
	check(await until(func() -> bool: return g.mind == g.Mind.SEARCH, 30.0), "one who saw tells a guard")
	var ward: String = game.world.district(OPEN)
	var before: int = game.state.trust.get(ward, 0)
	game.killed(p, Vector3.FORWARD, "shot")
	check(game.state.trust[ward] < before and game.state.trust.values().count(0) >= 3, "a neighbour's death is held against you in that ward", game.state.trust)
	await fresh()
	await empty_streets()
	await put(OPEN)
	p = game.crowd.add("townsman", OPEN + Vector3.FORWARD)
	p.add_to_group("townsfolk")
	p.mood = p.Mood.HOME
	p.home = OPEN + Vector3.FORWARD * 20.0
	p.go(p.home, 1.0)
	game._sort_near()
	game.reach.look()
	press("takedown")
	await seconds(0.4)
	press("fire")
	press("fire", false)
	await seconds(1.8)
	check(is_instance_valid(p) and not p.up(), "a townsman on his way home stays for the takedown")
	var a: Node3D = game.crowd.add("townsman", OPEN)
	var scene := {"who": [a, p], "own": false}
	game.crowd.dismiss(a)
	await seconds(0.1)
	game.gossip._scenes.append(scene)
	await seconds(0.1)
	check(not game.gossip._scenes.has(scene), "a conversation ends when a speaker is dismissed")
