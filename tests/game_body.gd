extends "res://tests/game_lab.gd"
## The player's own body: walking, running, climbing, falling, leaning, the
## rifle and what is thrown.

const OPEN := Vector3(0, 0, 40) # the avenue, clear of everything


func play() -> void:
	await fresh()
	await empty_streets()
	await _walks()
	await _climbs()
	await _shoots()
	await _throws()
	await _fallen()
	await _taken_away()
	await _keys()


func _walks() -> void:
	part("Walking")
	var p: Node3D = game.player
	await put(OPEN)
	p.wish = Vector2(0, -1)
	await seconds(0.12)
	var early: float = p.speed()
	await seconds(1.2)
	check(early < 2.2 and absf(p.speed() - 3.0) < 0.2, "gathers speed rather than starting at it", [early, p.speed()])
	p.want_run = true
	await seconds(1.5)
	check(p.speed() > 5.5 and p.running and p.stamina < 0.95, "runs, and it costs breath", [p.speed(), p.stamina])
	p.stamina = 0.01
	await seconds(0.5)
	check(not p.running or p.stamina < 0.1, "cannot run on nothing")
	p.want_run = false
	p.wish = Vector2.ZERO
	await seconds(0.6)
	check(p.speed() < 0.1, "stops")
	p.crouch(true)
	p.wish = Vector2(0, -1)
	await seconds(1.0)
	check(p.speed() < 2.0 and p.eye().y - p.global_position.y < 1.2, "creeps low and slow", p.speed())
	p.wish = Vector2.ZERO
	p.crouch(false)
	check(not p.crouched, "stands again")


func _climbs() -> void:
	part("Climbing and falling")
	var p: Node3D = game.player
	var l: Dictionary = game.marks.of("ladder").filter(func(m: Dictionary) -> bool: return m.at.distance_to(Vector3(74, 0, 0)) < 12.0)[0]
	var out := Vector3(sin(l.yaw), 0, cos(l.yaw))
	await put(l.at + out * 0.7)
	check(use_named("Climb the ladder"), "the ladder can be taken")
	p.wish = Vector2(0, -1)
	var up: bool = await until(func() -> bool: return p.doing == "", 14.0)
	p.wish = Vector2.ZERO
	await seconds(0.5)
	check(up and p.global_position.y > l.height - 0.5 and p.is_on_floor(), "climbs to the platform and stands on it", p.global_position)
	check(p.on_lookout(), "and is on the lookout")
	check(use_named("Climb down"), "the way down is offered")
	p.wish = Vector2(0, 1)
	await until(func() -> bool: return p.doing == "", 14.0)
	p.wish = Vector2.ZERO
	check(p.global_position.y < 0.3, "and comes down again", p.global_position.y)
	# A box to climb, beside nothing else.
	for rise: float in [1.1, 2.2, 2.7]:
		var box := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = Vector3(4, rise, 4)
		shape.shape = form
		box.add_child(shape)
		game.add_child(box)
		box.global_position = OPEN + Vector3(0, rise * 0.5, -3)
		await put(OPEN + Vector3(0, 0, -0.4))
		var got: bool = p.try_mantle()
		await seconds(1.6)
		check(got == (rise < 2.95), "%.1f m is %s" % [rise, "climbed" if rise < 2.95 else "too high"])
		if got: check(p.global_position.y > rise - 0.1, "and stood upon", p.global_position.y)
		box.free()
		await seconds(0.8)
	for drop: Array in [[2.4, 0.0], [6.0, 5.0], [14.0, 60.0]]:
		game.state.health = game.State.FULL
		await put(OPEN + Vector3(0, drop[0], 0))
		await seconds(2.5)
		var lost: float = game.State.FULL - game.state.health
		check(lost == 0.0 if drop[1] == 0.0 else lost > drop[1], "a drop of %.1f m costs %d" % [drop[0], int(lost)])
		p.gone = false
		game._taken = -1.0
	game.state.health = game.State.FULL


func _shoots() -> void:
	part("The rifle")
	var p: Node3D = game.player
	await put(OPEN)
	var g := one_guard(OPEN + Vector3(0, 0, -90), PI * 0.5)
	await seconds(0.3)
	game.draw_rifle(true)
	press("aim")
	p.crouch(true)
	await seconds(0.4)
	check(p.armed and p.scoped and game.view.fov < 20.0, "aiming looks through the scope", game.view.fov)
	var loaded: int = game.rifle.gun.count()
	p.want_run = true
	aim_at(g.global_position + Vector3(0, 1.1, 0))
	await seconds(0.2)
	check(p.holding_breath and p.breath < 1.0, "holds a breath")
	var target: Vector3 = g.global_position + Vector3(0, 1.1, 0)
	aim_at(target)
	p.pitch -= game.view.sway.y
	p.yaw -= game.view.sway.x
	game.view.tick(0.0)
	game.rifle.fire()
	var at_once: bool = g.up()
	await seconds(0.6)
	check(at_once and not g.up(), "the bullet takes its time and arrives")
	check(game.rifle.gun.count() == loaded - 1 and game.state.tally.shots == 1, "and one round is gone", game.rifle.gun.count())
	p.want_run = false
	p.want_lean = 1.0
	await seconds(0.5)
	check(p.lean > 0.9 and p.eye().distance_to(p.global_position + Vector3(0, 1.02, 0)) > 0.3, "leans out")
	p.want_lean = 0.0
	press("aim", false)
	for kind: Array in [["paper", true], ["wood", true], ["brick", false], ["stone", false]]:
		var wall := StaticBody3D.new()
		wall.set_meta("stuff", kind[0])
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = Vector3(4, 4, 0.05)
		shape.shape = form
		wall.add_child(shape)
		game.add_child(wall)
		wall.global_position = OPEN + Vector3(0, 2, -20)
		var man := one_guard(OPEN + Vector3(0, 0, -24), PI * 0.5)
		man.staggered = 99.0
		await put(OPEN)
		p.crouch(true)
		if game.rifle.gun.count() < 2: game.rifle.load_gun(5)
		await until(func() -> bool: return game.rifle.gun.doing == "", 4.0)
		game.draw_rifle(true)
		p.scoped = true
		await seconds(0.3)
		aim_at(man.global_position + Vector3(0, 1.1, 0))
		p.pitch -= game.view.sway.y
		p.yaw -= game.view.sway.x
		game.view.tick(0.0)
		game.rifle.fire()
		await seconds(0.5)
		check(man.up() != kind[1], "a bullet %s %s" % ["goes through" if kind[1] else "stops at", kind[0]])
		p.scoped = false
		wall.free()
		game.watch.guards.erase(man)
		man.free()
		game.bodies.rows.clear()
		await seconds(1.4)
	var dial: String = game.rifle.zero_text()
	game.rifle.turn_dial(2)
	check(game.rifle.zero_text() != dial and game.rifle.elevation() > 0.0, "the dial turns", game.rifle.zero_text())
	game.rifle.turn_dial(-2)
	game.state.bag.rounds = 7
	game.rifle.load_gun(1)
	game.rifle.reload()
	await seconds(4.0)
	check(game.rifle.gun.count() >= 5 and game.state.bag.rounds < 7, "reloads from the bag", [game.rifle.gun.count(), game.state.bag.rounds])
	p.crouch(false)
	game.draw_rifle(false)


func _throws() -> void:
	part("Throwing")
	var p: Node3D = game.player
	await put(OPEN)
	game.state.bag.stone = 2
	game.throwing.choose(0)
	press("throw")
	check(game.throwing.aiming, "the arm goes back")
	press("throw", false)
	await seconds(2.5)
	check(game.state.bag.stone == 1 and not game.throwing.aiming, "a stone is thrown and gone")
	var g := one_guard(OPEN + Vector3(3, 0, -20), PI)
	await seconds(0.2)
	game.throwing.blast(g.global_position + Vector3(1, 0.2, 0))
	check(not g.up(), "a thunder charge kills beside it")


## Whoever goes down lies on what is there, his weapon with him and only once,
## and he can be searched from any side.
func _fallen() -> void:
	part("The fallen")
	for row: Array in [["master", "finish", false], ["master", "knock", true], ["master", "choke", false], ["master", "choke", true], ["guard", "kill", false], ["guard", "kill", true], ["captain", "knock", false], ["bow", "kill", true]]:
		var name_ := "%s, %s, %s" % [row[0], row[1], "on steps" if row[2] else "on the level"]
		var steps := _steps() if row[2] else null
		await seconds(0.1)
		var g: Node3D = game.watch._enlist({"kind": "post", "at": OPEN, "yaw": 0.0}, OPEN, row[0] == "bow", row[0] == "captain", row[0] == "master")
		g.away = 2.0
		var close_by: bool = row[1] == "choke"
		await put(OPEN + Vector3(0, 0, 0.6 if close_by else 1.5))
		g.rotation.y = 0.0 if close_by else PI
		if not close_by: g.spot()
		await seconds(0.4)
		g._reload = 60.0
		var push := Vector3(0, 0.3, -3)
		match row[1]:
			"kill": game.killed(g, push, "sword")
			"knock": game.knocked(g, push)
			"finish":
				g.staggered = 2.0
				game.fight.finish(g, false)
			"choke":
				game.reach.grab.hold(g)
				await seconds(1.0)
				game.reach.grab.finish(false)
		await until(func() -> bool: return not g.up(), 4.0)
		var p: Node3D = g.person
		check(await until(func() -> bool: return p._still, 7.0), name_ + ": comes to lie still")
		await seconds(1.5)
		var over := {}
		for b: String in ["Head", "Spine2", "Pelvis", "L Hand", "R Hand", "L Foot", "R Foot"]: over[b] = _over(p.limb(b))
		check(over.values().min() > -0.02 and over.values().max() < 0.5, name_ + ": lies on the ground, not in it or over it", over)
		var bent := [p.limb("Neck").distance_to(p.limb("L Foot").lerp(p.limb("R Foot"), 0.5)), p.limb("L Foot").distance_to(p.limb("R Foot"))]
		check(bent[0] > 0.55 and bent[1] < 0.95, name_ + ": neither folded in half nor in the splits", bent)
		var fell: Node3D = p.dropped if is_instance_valid(p.dropped) else null
		if fell:
			var ends: Array = _ends(fell)
			check(ends.min() > -0.03 and ends.max() < 0.4 and (ends.min() < 0.12), name_ + ": what he dropped is at rest on the ground", ends)
		if p._sheath:
			var ends: Array = _ends(p._sheath)
			var hip: float = p._sheath.global_position.distance_to(p.limb("Pelvis"))
			check(hip < 0.4 and ends.min() > -0.06 and ends.max() < 0.6, name_ + ": the scabbard is at his hip", [hip, ends])
		var arms := int(fell != null) + int(p._prop_node != null and p._prop_name != "") + int(p._sheath != null and p._sheath.get_child(0).visible)
		check(arms == 1, name_ + ": one weapon and no second", arms)
		var mid: Vector3 = p.limb("Pelvis").lerp(p.limb("Spine2"), 0.6)
		var sides := ""
		for i in 8:
			var off := Vector3(0, 0, 1).rotated(Vector3.UP, i * TAU / 8.0)
			var hit: Dictionary = game.ray(mid + off + Vector3(0, 1.6, 0), mid + off - Vector3(0, 2.5, 0), 1)
			if hit.is_empty() or not game.player._room(hit.position + Vector3(0, 0.08, 0), game.player.STAND): continue
			await put(hit.position, atan2(off.x, off.z))
			game.reach.look()
			sides += "S" if game.reach.use.get("label", "") == "Search the body" else "."
		check(sides.length() >= 6 and not "." in sides, name_ + ": can be searched from every side", sides)
		if row[0] != "bow":
			preload("res://game/people/spoils.gd").take(g, "spear" if row[0] == "guard" else "sword", game)
			await seconds(0.1)
			check(not is_instance_valid(fell) and (p._sheath == null or not p._sheath.get_child(0).visible), name_ + ": what is taken off him is gone")
		if steps: steps.free()
		await fresh()
		await empty_streets()


# Riders and men on foot who are taken away while they still fall, at every
# stage of it, with the horse gone before them, with them or after them. And
# the rider's own horse, dead under him and cleared away.
func _taken_away() -> void:
	part("Taken away in the middle of a fall")
	await fresh()
	await empty_streets()
	var said := 0
	var left := []
	var turn := 0
	for wait: int in [0, 1, 2, 5, 12, 30, 75, 170]:
		var men: Array[Node3D] = []
		var horses: Array = []
		for i in 4:
			var at := OPEN + Vector3(i * 3.0 - 4.5, 0, -3)
			var g: Node3D = game.watch._enlist({"kind": "post", "at": at, "yaw": 0.0}, at, false, i == 1, false)
			men.append(g)
			horses.append(null)
			if i % 2 == 0:
				horses[i] = game.riding.add("war", i)
				game.riding.seat(g, horses[i])
		await put(OPEN)
		await seconds(0.1)
		for i in 4:
			men[i].away = 3.0
			men[i].struck_on = men[i].global_position + Vector3(0, 1.45, 0)
			men[i].person.reel(Vector3(1, 0, 0), 1.8, "side")
			if i < 2: game.killed(men[i], Vector3(2.6, 0, 0), "sword")
			else: game.knocked(men[i], Vector3(2.2, 0, 0))
		said += int(men.all(func(m: Node3D) -> bool: return not m.up() and m.steed == null))
		for i in wait: await physics_frame
		for i in 4:
			if horses[i] and turn % 3 == 0: game.riding.remove(horses[i])
			if turn % 3 == 1: await physics_frame
			var things: Array = [weakref(men[i]), weakref(men[i].person)]
			if is_instance_valid(men[i].person.dropped): things.append(weakref(men[i].person.dropped))
			left.append_array(things)
			game.bodies.rows.erase(game.bodies.row_of(men[i]))
			game.watch.stand_down(men[i])
			if horses[i] and turn % 3 != 0: game.riding.remove(horses[i])
		turn += 1
		await seconds(0.3)
	check(said == 8, "mounted or not, they are out of the saddle and down", said)
	left = left.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	check(left.is_empty(), "nothing of them is left behind, no weapon either", left.size())
	var mine: Node3D = game.riding.add("war", 7)
	mine.put(OPEN + Vector3(1.2, 0, 0), 0.0)
	game.riding.adopt(mine)
	await put(mine.beside(-1.0, 1.0))
	game.player.puppet = false
	game.riding.mount(mine)
	await until(func() -> bool: return game.riding.mounted(), 4.0)
	mine.hurt(1000.0, mine.global_position)
	check(await until(func() -> bool: return game.riding.on == null and game.player.doing == "", 6.0), "his horse dies under him, and he gets up beside it", game.player.doing)
	game.player.puppet = true
	await put(OPEN + Vector3(0, 0, 90))
	var gone: WeakRef = weakref(mine)
	mine = null
	check(await until(func() -> bool: return gone.get_ref() == null, 6.0) and game.riding.steeds.all(func(s: Variant) -> bool: return is_instance_valid(s)), "it is cleared away behind his back, and nobody holds on to it")
	# And all at once, with the world.
	for i in 3:
		var at := OPEN + Vector3(i * 2.0 - 2.0, 0, -3)
		var g: Node3D = game.watch._enlist({"kind": "post", "at": at, "yaw": 0.0}, at, false, false, false)
		game.riding.seat(g, game.riding.add("war", i))
		g.away = 3.0
		game.killed(g, Vector3(0, 0, -3), "sword")
	await seconds(0.2)
	await fresh()
	await empty_streets()
	check(game.bodies.rows.is_empty(), "begun again while they fall", game.bodies.rows.size())


# Seven steps up behind whoever stands at OPEN.
func _steps() -> Node3D:
	var all := Node3D.new()
	game.add_child(all)
	for i in 7:
		var high := 0.17 * (i + 1)
		var step := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = Vector3(6, high, 0.33)
		shape.shape = form
		step.add_child(shape)
		all.add_child(step)
		step.global_position = OPEN + Vector3(0, high * 0.5, -0.75 - 0.33 * i)
	return all


func _over(q: Vector3) -> float:
	var hit: Dictionary = game.ray(q + Vector3(0, 0.5, 0), q - Vector3(0, 12, 0), 1)
	return snappedf(q.y - hit.position.y, 0.01) if hit else 9.0


# How high both ends and the middle of a long thing are over what is under them.
func _ends(thing: Node3D) -> Array:
	var m: MeshInstance3D = thing if thing is MeshInstance3D else thing.find_children("*", "MeshInstance3D", true, false)[0]
	var box: AABB = m.mesh.get_aabb()
	var long := box.get_longest_axis()
	return [0.02, 0.5, 0.98].map(func(t: float) -> float: return _over(m.global_transform * (box.get_center() + long * (t - 0.5) * box.get_longest_axis_size())))


func _keys() -> void:
	part("Keys")
	var c := preload("res://game/controls.gd")
	var before: String = c.hint("reload")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_P
	c.rebind("reload", e)
	check(c.hint("reload") != before and InputMap.event_is_action(e, "reload"), "a key can be changed", [before, c.hint("reload")])
	c.restore()
	check(c.hint("reload") == before, "and put back")
	e.physical_keycode = KEY_E
	c.rebind("reload", e)
	check(not c.hint("use").is_empty(), "taking the use key leaves a readable hint")
	c.restore()
	for action: String in c.ACTIONS:
		if c.words(action, 0).is_empty(): check(false, action + " has no key")
	check(c.ACTIONS.size() > 20, "every action has a key", c.ACTIONS.size())
