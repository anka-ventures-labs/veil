extends "res://tests/game_lab.gd"
## Both guns: having them, holding them, working them, who hears them, what
## they do, and what a save keeps of them.

const OPEN := Vector3(0, 0, 40) # the avenue, clear of everything
const Controls := preload("res://game/controls.gd")
const State := preload("res://game/state.gd")
const Saves := preload("res://game/saves.gd")


func play() -> void:
	await _absent()
	await _worked()
	await _breath()
	await _rested()
	await _dials()
	await _loads()
	await _kept()
	await _heard()
	await _harms()
	await _lantern()
	await _still()
	_keys()


func _alone() -> void:
	await fresh()
	await empty_streets()
	await put(OPEN)


## Up, at the eye, and pointing at something whatever the breath does.
func _aimed(id: String, at: Vector3) -> void:
	if game.rifle.which != id: game.rifle.swap()
	if not game.player.armed: game.draw_rifle(true)
	game.player.scoped = true
	await seconds(1.0)
	_point(at)


func _point(at: Vector3) -> void:
	aim_at(at)
	game.player.pitch -= game.view.sway.y
	game.player.yaw -= game.view.sway.x


func _absent() -> void:
	part("Having them")
	await _alone()
	var p: Node3D = game.player
	give_guns([])
	press("draw")
	check(not p.armed and game.notices.any(func(n: Dictionary) -> bool: return "no gun" in n.text), "nothing to draw without a gun")
	press("fire")
	press("aim")
	check(not p.armed and not p.scoped, "nor by firing or aiming")
	press("aim", false)
	give_guns(["pistol"])
	press("draw")
	await seconds(0.5)
	check(p.armed and game.rifle.which == "pistol", "with the pistol alone the pistol is drawn", game.rifle.which)
	press("swap")
	await seconds(0.6)
	check(game.rifle.which == "pistol", "and there is no rifle to change to")
	give_guns()
	press("swap")
	check(game.rifle.which == "pistol", "the pistol goes away first")
	await seconds(0.7)
	check(game.rifle.which == "rifle" and game.rifle.up == 1.0, "then the rifle comes up")
	check(game.rifle.shows() == INF, "which anybody sees")
	press("draw")
	check(not p.armed and game.rifle.shows() == 0.0, "put away, it is not seen")
	press("swap")
	check(not p.armed and game.rifle.which == "pistol", "empty hands only choose")
	press("draw")
	check(p.armed and game.rifle.shows() == 9.0, "a lowered pistol shows at 9 m", game.rifle.shows())
	p.scoped = true
	check(game.rifle.shows() == 25.0, "an aimed one at 25", game.rifle.shows())


func _worked() -> void:
	part("The bolt")
	await _alone()
	var rifle: Node3D = game.rifle
	await _aimed("rifle", OPEN + Vector3(0, 3, -80))
	var had: int = rifle.gun.count()
	press("fire")
	await seconds(1.5)
	check(rifle.gun.chamber == 2 and rifle.gun.doing == "" and rifle.gun.count() == had - 1, "stays shut while the trigger is held", rifle.gun.doing)
	check(game.player.scoped and rifle.glass() == 1.0, "and the eye stays at the glass")
	press("fire", false)
	await seconds(0.1)
	check(rifle.gun.doing == "", "the hand takes a moment")
	await seconds(0.3)
	check(rifle.gun.doing == "bolt", "then it is worked")
	await seconds(1.3)
	check(rifle.gun.ready() and game.fx._brass.rifle.multimesh.visible_instance_count == 1, "a case is out and a round is in")
	press("fire")
	press("fire", false)
	press("fire")
	await seconds(0.1)
	check(rifle.gun.doing == "bolt", "a second pull works it at once")
	press("fire", false)
	await _aimed("pistol", OPEN + Vector3(0, 3, -80))
	had = rifle.gun.count()
	for i in 3:
		press("fire")
		press("fire", false)
		await seconds(0.2)
	check(rifle.gun.count() == had - 3, "the pistol loads itself, one shot a pull", rifle.gun.count())


func _breath() -> void:
	part("Breath")
	await _alone()
	var p: Node3D = game.player
	await _aimed("rifle", OPEN + Vector3(0, 2, -80))
	var loose := await _wanders(3.0)
	p.want_run = true
	await seconds(0.6)
	check(p.holding_breath, "is held")
	var tight := await _wanders(3.0)
	check(tight < loose * 0.45, "and the cross calms down", [loose, tight])
	check(await until(func() -> bool: return not p.holding_breath, 5.0) and p.breath < 0.05, "it runs out", p.breath)
	await seconds(2.5)
	check(not p.holding_breath, "and is not held again by itself")
	p.want_run = false
	await seconds(4.0)
	p.want_run = true
	await seconds(0.2)
	check(p.holding_breath, "until the key was let go")
	p.want_run = false
	game.draw_rifle(false)
	await seconds(6.0)
	check(p.breath > 0.95, "it comes back with the gun away", p.breath)


## How far the gun strays from the look, radians.
func _wanders(time: float) -> float:
	var most := 0.0
	for i in roundi(time * 60.0):
		await physics_frame
		most = maxf(most, game.view.sway.length())
	return most


func _rested() -> void:
	part("Something to lean on")
	await _alone()
	var p: Node3D = game.player
	await _aimed("rifle", OPEN + Vector3(0, 2, -80))
	await seconds(1.0)
	var standing := await _wanders(5.0)
	p.crouch(true)
	await seconds(1.0)
	var low := await _wanders(5.0)
	check(low < standing * 0.75 and not game.rifle.rested(), "crouched is steadier", [standing, low])
	var rail := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2, 0.1, 0.1)
	rail.add_child(shape)
	game.add_child(rail)
	rail.global_position = p.global_position + Vector3(0, 0.85, -0.55)
	await seconds(1.5)
	var lying := await _wanders(5.0)
	check(game.rifle.rested() and lying < low * 0.6, "on a rail steadier still", [low, lying])
	rail.global_position.y += 0.2
	await seconds(0.3)
	check(not game.rifle.rested(), "but not with it before the muzzle")
	rail.free()


func _dials() -> void:
	part("The scope")
	await _alone()
	var rifle: Node3D = game.rifle
	for i in 5: press("zero_up")
	check(rifle.zero_text() == "400 m" and rifle.arm.scope.up > 1.0 and is_equal_approx(rifle.arm.scope.up, snappedf(rifle.arm.scope.up, 0.1)), "the turret turns by whole clicks", rifle.arm.scope.up)
	var fall: float = rifle.flight.solve(rifle.sheet.load, 400.0, rifle.elevation()).height - rifle.sheet.body.sight
	check(absf(fall) < 0.03, "and the bullet meets the cross at 400 m", "%.3f m" % fall)
	await _aimed("rifle", OPEN + Vector3(0, 2, -80))
	var wide: float = game.view.fov
	for i in 12: press("zoom_in")
	await seconds(1.0)
	check(is_equal_approx(rifle.power(), 25.0) and game.view.fov < wide * 0.6, "up to 25 power", [rifle.power(), game.view.fov])
	for i in 12: press("zoom_out")
	await seconds(1.0)
	check(is_equal_approx(rifle.power(), 5.0) and game.view.fov > wide * 1.8, "down to 5", [rifle.power(), game.view.fov])


func _loads() -> void:
	part("Loading")
	await _alone()
	var rifle: Node3D = game.rifle
	for id: String in ["rifle", "pistol"]:
		if rifle.which != id: rifle.swap()
		if not game.player.armed: game.draw_rifle(true)
		await seconds(0.7)
		var full: int = rifle.sheet.feed.rounds
		game.state.bag[rifle.arm.row.bag] = 4
		rifle.load_gun(2)
		var all: int = rifle.gun.count() + rifle.spare()
		press("reload")
		var least := all
		for i in 30:
			await physics_frame
			least = mini(least, rifle.gun.count() + rifle.spare())
		check(rifle.gun.doing == "reload" and least == all, "%s: none is lost on the way" % id, [least, all])
		# Put away for the other one in the middle of it.
		press("swap")
		await seconds(1.0)
		check(rifle.which != id and rifle.arms[id].gun.doing == "reload", "broken off, it waits")
		press("swap")
		await seconds(3.5)
		check(rifle.which == id and rifle.gun.count() == mini(all, full + 1) and rifle.gun.count() + rifle.spare() == all, "and is finished later", [rifle.gun.count(), rifle.spare()])
	game.state.bag.pistol = 0
	rifle.load_gun(1)
	press("reload")
	check(rifle.gun.doing == "" and rifle.gun.count() == 1, "nothing to load, nothing done")


func _kept() -> void:
	part("Kept")
	await _alone()
	game.state.bag.pistol = 6
	game.rifle.load_gun(3)
	game.rifle.swap()
	game.rifle.load_gun(9)
	game.draw_rifle(true)
	await seconds(0.4)
	press("reload")
	await seconds(0.3)
	var all: int = game.rifle.gun.count() + game.rifle.spare()
	check(game.save("2") and game.load_save("2"), "saved in the middle of loading")
	var rifle: Node3D = game.rifle
	check(rifle.which == "pistol" and rifle.gun.count() + rifle.spare() == all and all == 15, "the pistol has all its rounds", [rifle.gun.count(), rifle.spare()])
	check(rifle.arms.rifle.gun.count() == 3 and game.state.loaded == 3, "and the rifle its three", rifle.arms.rifle.gun.count())
	# As a campaign was written before there was a story or a pistol.
	var old: Dictionary = game.state.pack()
	for key: String in ["sidearm", "weapon", "missions", "bonds", "legend", "later", "met_with"]: old.erase(key)
	old.facts = {}
	old.bag.erase("pistol")
	old.loaded = 4
	var s := State.new()
	s.unpack(Saves.bring_up({"version": 1, "state": old}, State.VERSION).state)
	check(s.know("has.rifle") and s.know("has.pistol") and s.bag.pistol >= 60 and s.loaded == 4 and s.sidearm == 15, "an older campaign keeps its rifle and gets the pistol and the rest")
	game.begin({})
	check(not game.rifle.have("rifle") and not game.rifle.have("pistol") and not game.state.has("pistol"), "a new one begins with neither")


func _heard() -> void:
	part("Who hears it")
	for far: Array in [[15.0, true, false], [21.0, false, false], [15.0, false, true]]:
		await _alone()
		var at := OPEN + Vector3(0, 0, far[0])
		var g := one_guard(at, PI)
		if far[2]:
			var wall := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3(20, 6, 0.4)
			wall.add_child(shape)
			game.stage.add_child(wall)
			wall.global_position = OPEN + Vector3(0, 3, 7)
		game.player.yaw = 0.0
		await _aimed("pistol", OPEN + Vector3(0, 60, -40))
		var before: int = g.mind
		game.rifle.fire()
		await seconds(0.6)
		check(before == g.Mind.CALM and (g.mind == g.Mind.SEARCH) == far[1], "the pistol at %d m%s is %s" % [far[0], " behind a wall" if far[2] else "", "heard" if far[1] else "not"], g.Mind.keys()[g.mind])
	await _alone()
	var g := one_guard(OPEN + Vector3(0, 0, 60), PI)
	await _aimed("rifle", OPEN + Vector3(0, 60, -40))
	game.rifle.fire()
	await seconds(0.8)
	check(g.mind == g.Mind.SEARCH, "the rifle is, at 60 m", g.Mind.keys()[g.mind])


func _harms() -> void:
	part("What it does")
	await _alone()
	var g := one_guard(OPEN + Vector3(0, 0, -10), 0.0)
	await _aimed("pistol", g.global_position + Vector3(0, 1.1, 0))
	game.rifle.fire()
	await seconds(0.2)
	check(g.up() and g.staggered > 0.5, "a round in the body staggers a guard", g.staggered)
	_point(g.global_position + Vector3(0, 1.1, 0))
	game.rifle.fire()
	await seconds(0.2)
	check(not g.up(), "the second kills him")
	await _alone()
	g = one_guard(OPEN + Vector3(0, 0, -10), 0.0)
	await _aimed("pistol", g.person.head())
	game.rifle.sheet.body.group = 0.0
	game.rifle.fire()
	await seconds(0.2)
	check(not g.up(), "one in the head is enough")
	await _alone()
	var jin: Node3D = game.court.who("jin")
	jin.jump_to(OPEN + Vector3(0, 0, -10))
	jin.halt()
	jin.set_physics_process(false)
	await _aimed("pistol", jin.global_position + Vector3(0, 1.1, 0))
	_point(jin.global_position + Vector3(0, 1.1, 0))
	game.rifle.fire()
	await seconds(0.2)
	check(not jin.up() and not game.state.know("cracked"), "so is one in the body of a man without iron", jin.life)


func _lantern() -> void:
	await fresh(22.0)
	await empty_streets()
	var yard: Vector3 = game.world.place("salt_store_111").at
	var lamp: Dictionary = game.world.lamps.filter(func(l: Dictionary) -> bool: return l.at.distance_to(yard) < 8.0 and l.at.z > yard.z + 5.0)[0]
	await put(yard + Vector3(1.95, 0, 11))
	await _aimed("pistol", lamp.at)
	game.rifle.fire()
	await seconds(0.2)
	check(not lamp.lit, "a pistol round through a hanging lantern puts it out")


func _still() -> void:
	part("Shaking")
	await _alone()
	var moved := {}
	for much: float in [1.0, 0.0]:
		game.settings.change("shake", much)
		await _aimed("rifle", OPEN + Vector3(0, 6, -80))
		game.rifle.pull()
		game.throwing.blast(OPEN + Vector3(0, 0.2, -9))
		game.state.health = game.State.FULL
		var worst := 0.0
		for i in 30:
			await physics_frame
			var straight: Vector3 = game.view.head() * Vector3.FORWARD * 1.0 - game.view.head().origin
			worst = maxf(worst, straight.angle_to(-game.view.global_basis.z))
		moved[much] = worst
		game.rifle.let_go()
		await seconds(1.6)
	check(moved[1.0] > 0.015, "a shot and a blast shake the head", moved[1.0])
	check(moved[0.0] < 0.006, "and with the setting at 0 only the breath is left", moved[0.0])
	game.settings.change("shake", 1.0)
	game.page = "scene"
	await process_frame
	await process_frame
	check(not game.rifle.held.is_visible_in_tree() and not game.rifle.held._glass.visible, "a scene shows neither gun nor glass")
	game.page = ""


func _keys() -> void:
	part("Keys")
	for device in 2:
		var owner := {}
		for action: String in Controls.ACTIONS:
			for word: String in Controls.words(action, device):
				for other: String in owner.get(word, []):
					if not ([other, action] in Controls.APART or [action, other] in Controls.APART): check(false, "%s and %s share %s" % [other, action, word])
				owner[word] = owner.get(word, []) + [action]
		check(owner.size() > 15, "no key does two things at once", owner.size())
	var e := InputEventKey.new()
	e.physical_keycode = KEY_Y
	Controls.rebind("swap", e)
	check(InputMap.event_is_action(e, "swap") and Controls.hint("lean_left") != "Unbound", "the other gun can have another key")
	Controls.restore()
