extends "res://tests/game_lab.gd"
## Horses, played with the keys that a player presses: getting on and off,
## riding, stealing, whistling, stables, falling, fighting from the saddle, the
## cart, and what a save remembers.

const Controls := preload("res://game/controls.gd")
const YARD := Vector3(38, 0, 1)
## The west end of the market street, which runs straight on for a hundred metres.
const ROAD := Vector3(16, 0, 0)


func play() -> void:
	# Some of it by name: -- world _gaits _arms
	var some := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("_"))
	for name_: String in some: await call(name_)
	if not some.is_empty(): return
	await _on_and_off()
	await _gaits()
	await _gives_way()
	await _leaps()
	await _steals()
	await _drags()
	await _whistles()
	await _yard()
	await _frightened()
	await _arms()
	await _hunted()
	await _loads()
	await _carts()
	await _falls_dead()
	await _passers_by()
	await _retiring()
	await _remembers()
	await _by_road()
	await _first_horse()
	await _recall()
	await _yunjing()


func key(action: String, down := true) -> void:
	var e: InputEvent = Controls.event(Controls.words(action, 0)[0])
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap(action: String, long := 0.05) -> void:
	key(action)
	await seconds(long)
	key(action, false)
	await seconds(0.05)


func let_go() -> void:
	for a: String in ["forward", "back", "left", "right", "run", "use", "fire", "aim", "whistle", "horse", "jump"]: if Input.is_action_pressed(a): key(a, false)


## A horse of his own beside him on open ground, and nobody about.
func ground(at := YARD, yaw := PI * 0.5, kind := "pony", trust := 0.6) -> Node3D:
	let_go()
	await fresh(10.0)
	await empty_streets()
	game.missions.state.missions.at.clear()
	await put(at + Basis(Vector3.UP, yaw) * Vector3(-1.6, 0, 0.1), yaw)
	game.player.puppet = false
	var s: Node3D = game.riding.add(kind, 7)
	game.riding.adopt(s, "Tester")
	s.trust = trust
	s.put(at, yaw)
	s.mode = s.LOOSE
	await seconds(0.2)
	return s


func mounted(at := YARD, yaw := PI * 0.5, kind := "pony", trust := 0.6) -> Node3D:
	var s: Node3D = await ground(at, yaw, kind, trust)
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 5.0)
	return s


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _on_and_off() -> void:
	part("On and off")
	for way: float in [-1.0, 1.0]:
		var side := "left" if way < 0.0 else "right"
		var s: Node3D = await ground()
		var p: Node3D = game.player
		await put(s.global_position + s.side() * way * 1.7, PI * 0.5)
		game.reach.look()
		check(game.reach.use.get("label", "") == "Get on Tester", "from the %s E offers it" % side, game.reach.use.get("label", ""))
		var from: Vector3 = s.global_position
		await tap("use")
		await seconds(0.9)
		var off: float = (p.global_position - s.global_position).dot(s.side())
		check(p.doing == "ride" and signf(off) == way, "he goes up on the %s" % side, [p.doing, snappedf(off, 0.01)])
		check(await until(func() -> bool: return game.riding.mounted(), 3.0), "and sits")
		await seconds(0.2)
		var seat: Vector3 = s.body.saddle().origin
		check((p.global_position + Vector3(0, 0.93, 0)).distance_to(seat) < 0.08, "in the saddle itself", (p.global_position + Vector3(0, 0.93, 0)).distance_to(seat))
		check(s.global_position.distance_to(from) < 0.05, "and the horse has stood still", s.global_position.distance_to(from))
		p.person._process(0.05)
		p.person._process(0.05)
		var foot: float = p.person.limb("L Foot").distance_to(s.body.stirrup(-1))
		var hand: float = p.person.limb("R Hand").distance_to(s.body.rein(1))
		check(foot < 0.2 and hand < 0.2, "feet in the stirrups, hands on the reins", [snappedf(foot, 0.01), snappedf(hand, 0.01)])
		if way > 0.0: key("right")
		await tap("use")
		check(await until(func() -> bool: return p.doing == "", 4.0), "E gets him down")
		key("right", false)
		await seconds(0.2)
		var down: float = (p.global_position - s.global_position).dot(s.side())
		check(signf(down) == way and flat(p.global_position, s.global_position) < 1.3 and p.is_on_floor() and s.mode == s.LOOSE and not p.person.seat.is_valid(), "on the %s, on his feet, and it stays there" % side, [snappedf(down, 0.01), p.global_position.y])


func _gaits() -> void:
	part("Gaits and steering")
	var s: Node3D = await mounted(ROAD, -PI * 0.5, "courier")
	var p: Node3D = game.player
	check(game.riding.on == s, "he sits on it")
	key("forward")
	await seconds(1.4)
	check(s.speed > 3.0 and s.speed < 4.6, "W: a trot of 4 m/s", s.speed)
	await seconds(2.2)
	check(s.speed > 6.3 and s.speed < 7.3, "on an open street it goes over into a canter of 7", s.speed)
	key("run")
	await seconds(3.0)
	var top: float = s.speed
	check(top > 12.0 and top <= 14.5, "Shift: a gallop of 12 to 14", top)
	check(s.wind < 0.97, "which tires it", s.wind)
	key("run", false)
	key("forward", false)
	key("back")
	var at: Vector3 = s.global_position
	await until(func() -> bool: return s.speed <= 0.1, 5.0)
	check(flat(at, s.global_position) < 16.0, "S stops it within 16 m", flat(at, s.global_position))
	await seconds(1.4)
	check(s.speed < -0.8, "and then it walks back", s.speed)
	key("back", false)
	await seconds(0.8)
	var yaw: float = s.yaw
	key("left")
	await seconds(0.5)
	key("left", false)
	check(wrapf(s.yaw - yaw, -PI, PI) > 0.4, "A turns it to the left where it stands", wrapf(s.yaw - yaw, -PI, PI))
	await seconds(0.3)
	yaw = s.yaw
	key("right")
	await seconds(0.5)
	key("right", false)
	check(wrapf(s.yaw - yaw, -PI, PI) < -0.4, "D to the right", wrapf(s.yaw - yaw, -PI, PI))
	await tap("crouch")
	key("forward")
	await seconds(2.0)
	check(s.speed > 1.4 and s.speed < 2.0, "C keeps it at a walk of 1.8", s.speed)
	key("forward", false)
	var was: float = p.yaw
	game.view.turn(Vector2(0.5, 0.0))
	check(absf(wrapf(p.yaw - was, -PI, PI)) > 0.1 and absf(s.spin) < 0.5, "the view turns freely, and not the horse")
	var near: float = game.view.global_position.distance_to(p.global_position)
	check(near > 3.6, "and stands farther back than on foot", near)


## Into walls, round corners and through people, from every side.
func _gives_way() -> void:
	part("It gives way, and is never stuck")
	var s: Node3D = await mounted(Vector3(38, 0, 0), 0.0)
	for turn: float in [0.0, 0.4, -0.5, 1.2, PI]:
		s.put(Vector3(38, 0, 0), turn)
		key("forward")
		key("run")
		await seconds(5.0)
		check(s._fits(s.global_position, s.yaw), "at a gallop into the houses at %.1f it stands outside of them" % turn, s.global_position.snappedf(0.1))
		key("run", false)
		key("forward", false)
		var from: Vector3 = s.global_position
		check(await steer(s, game.ways.find(s.global_position, Vector3(38, 0, 0)), 25.0), "and finds its way out again, with W, S, A and D", [from.snappedf(0.1), s.global_position.snappedf(0.1), s.speed, s.refuses])
	# Down a lane between two rows of houses, with nothing but W and small turns.
	var way: PackedVector3Array = game.ways.find(Vector3(66, 0, 20), Vector3(68, 0, 100))
	s.put(way[0], atan2(-(way[1] - way[0]).x, -(way[1] - way[0]).z))
	var ok: bool = await steer(s, way, 60.0)
	check(ok, "it can be ridden down a lane of the town with W, A and D", [s.global_position.snappedf(0.1), way[-1].snappedf(0.1)])
	s.put(Vector3(20, 0, 0), -PI * 0.5)
	await seconds(0.2)
	var man: Node3D = game.crowd.add("townsman", Vector3(34, 0, 0))
	man.add_to_group("townsfolk")
	man.mood = man.Mood.CHAT
	key("forward")
	await seconds(6.0)
	key("forward", false)
	check(man.up() and s.global_position.x > 36.0, "past a man in its way without hurting him", [man.up(), s.global_position.x])
	# At the canal.
	var quay := Vector3(20, 0, 79)
	s.put(game.ways.nearest(quay), PI)
	key("forward")
	key("run")
	await seconds(4.0)
	key("run", false)
	key("forward", false)
	check(s.global_position.y > -0.5, "it does not run into the canal", s.global_position.snappedf(0.1))
	s.global_position = game.world.place("yamen_gate").at + Vector3(3.4, 0, 0) if not game.world.place("yamen_gate").is_empty() else s.global_position
	s.reset()
	check(s._fits(s.global_position, s.yaw), "and a reset always puts it on free ground")


## Holds W and steers with A and D along a way. True if it got there.
func steer(s: Node3D, way: PackedVector3Array, most: float) -> bool:
	key("forward")
	var i := 1
	var left := most
	while i < way.size() and left > 0.0 and game.riding.on == s:
		if flat(way[i], s.global_position) < (2.6 if i < way.size() - 1 else 3.5):
			i += 1
			continue
		var d: Vector3 = way[i] - s.global_position
		var off := wrapf(atan2(-d.x, -d.z) - s.yaw, -PI, PI)
		for row: Array in [["left", off > 0.12], ["right", off < -0.12], ["back", absf(off) > 0.9 and s.speed > 2.0]]:
			if Input.is_action_pressed(row[0]) != row[1]: key(row[0], row[1])
		if Input.is_action_pressed("forward") == Input.is_action_pressed("back"): key("forward", not Input.is_action_pressed("back"))
		await physics_frame
		left -= 1.0 / 60.0
	let_go()
	return i >= way.size()


func _leaps() -> void:
	part("Over a fence")
	var bar := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 0.9, 12.0)
	shape.shape = box
	bar.add_child(shape)
	var s: Node3D = await mounted(ROAD, -PI * 0.5)
	game.stage.add_child(bar)
	bar.global_position = Vector3(42, 0.45, 0)
	await seconds(0.1)
	key("forward")
	await until(func() -> bool: return game.riding.jump_hint() != "", 12.0)
	check(game.riding.jump_hint() == "Jump over it", "before a fence Space is offered", [s.global_position.x, s.speed])
	await tap("jump")
	check(await until(func() -> bool: return s.flying, 3.0), "Space jumps, when it gets there", [s.global_position.x, s.speed, s.refuses, game.notices.map(func(n: Dictionary) -> String: return n.text)])
	await until(func() -> bool: return not s.flying, 3.0)
	key("forward", false)
	await seconds(0.3)
	check(s.global_position.x > 42.5 and absf(s.global_position.y) < 0.2, "over 90 cm, and down on the other side", s.global_position.snappedf(0.1))
	s.put(Vector3(30, 0, 0), -PI * 0.5)
	box.size.y = 2.2
	bar.global_position.y = 1.1
	key("forward")
	await seconds(4.0)
	await tap("jump")
	key("forward", false)
	await seconds(0.5)
	check(s.global_position.x < 42.0, "but not over two metres", s.global_position.x)
	bar.free()


func _steals() -> void:
	part("Stealing")
	await ground(Vector3(30, 0, 0))
	game.riding.remove(game.riding.own()[0])
	var s: Node3D = game.riding.add("courier", 5)
	s.owner_of = "somebody"
	s.put(YARD, PI * 0.5)
	await put(YARD + Vector3(0, 0, 1.6), 0.0)
	var g := one_guard(YARD + Vector3(-9, 0, 0), -PI * 0.5)
	await seconds(0.3)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Untie and steal the horse", "a tied horse can be stolen", game.reach.use.get("label", ""))
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	check(game.riding.on == s and s.stolen, "untied, and off with it")
	check(g.mind == g.Mind.HUNT and game.watch.heat().level >= 2 and "steal a horse" in game.watch.crime.words, "a guard who sees it is after him, with two stars", [g.mind, game.watch.heat().level, game.watch.crime.words])
	await seconds(0.3)
	check(game.disguise.reasons.any(func(r: Array) -> bool: return "Stolen horse" in r[1]), "and the panel says that they know the brand", game.disguise.reasons)
	game.watch.guards.clear()
	g.free()
	game._near.clear()
	game.watch.crime.until = -1.0
	s.known_at = INF
	await seconds(0.3)
	check(not game.disguise.reasons.any(func(r: Array) -> bool: return "Stolen horse" in r[1]), "as long as nobody misses it, it is a horse like any other")
	# Mounting a robber's unowned horse (owner_of == "nobody") is not theft, even before a guard.
	game.riding.deed(["off"])
	game.riding.remove(s)
	game.watch.forget_all()
	game.disguise.described.clear()
	game.disguise.clear_wanted()
	var outlaw_mount: Node3D = game.riding.add("courier", 6)
	outlaw_mount.owner_of = "nobody"
	outlaw_mount.set_meta("staged", true)
	outlaw_mount.put(YARD, PI * 0.5)
	outlaw_mount.mode = outlaw_mount.LOOSE
	await put(YARD + Vector3(0, 0, 1.6), 0.0)
	var wg := one_guard(YARD + Vector3(-9, 0, 0), -PI * 0.5)
	await seconds(0.3)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Get on the horse", "a robber's unowned horse is not called stolen", game.reach.use.get("label", ""))
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	check(game.riding.on == outlaw_mount and not outlaw_mount.stolen and wg.mind == wg.Mind.CALM and game.watch.crime.until < game.state.elapsed, "mounting a robber's horse leaves no crime with the watch", [outlaw_mount.stolen, wg.mind, game.watch.crime])
	game.riding.deed(["off"])
	game.riding.remove(outlaw_mount)
	game.watch.guards.erase(wg)
	wg.free()
	# A lone outlaw (alone == true) never accuses the player to the city watch.
	var other: Node3D = game.riding.add("courier", 8)
	other.owner_of = "somebody"
	other.put(YARD, PI * 0.5)
	other.mode = other.LOOSE
	await put(YARD + Vector3(0, 0, 1.6), 0.0)
	var robber := one_guard(YARD + Vector3(-9, 0, 0), -PI * 0.5)
	robber.alone = true
	await seconds(0.3)
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	check(other.stolen and game.watch.crime.until < game.state.elapsed and game.watch.heat().level == 0, "a lone outlaw does not report horse theft to the watch", [other.stolen, game.watch.crime, game.watch.heat()])
	game.riding.deed(["off"])
	game.riding.remove(other)
	game.watch.guards.erase(robber)
	robber.free()


func _drags() -> void:
	part("Out of the saddle")
	await ground(Vector3(20, 0, 3))
	game.riding.remove(game.riding.own()[0])
	var who: Node3D = game.riding._person("farmer", 3, YARD)
	who.take_up("rider", "a farmer", YARD, PI * 0.5)
	who.to = YARD + Vector3(-30, 0, 0)
	var s: Node3D = game.riding.add("pony", 9)
	s.owner_of = "a farmer"
	game.riding.seat(who, s)
	who.go(who.to, 1.9)
	await seconds(1.5)
	check(who.velocity.length() > 1.2 and s.global_position.distance_to(who.global_position) < 0.1, "he rides at a walk", who.velocity.length())
	check(who.eye().y > 1.8, "and looks down on the street", who.eye().y)
	await put(s.global_position + Vector3(-1.0, 0, 1.5), 0.0)
	game.reach.look()
	check(game.reach.grip.get("how", "") == "saddle", "beside him F is offered", game.reach.grip)
	await tap("takedown")
	await seconds(1.0)
	check(not who.up() and who.life == who.Life.OUT and s.rider == null, "F pulls him down, alive", who.life)
	check(await until(func() -> bool: return game.riding.mounted(), 5.0) and game.riding.on == s and s.stolen, "and he is on the horse, which is stolen now")
	check(await until(func() -> bool: return who.up(), 8.0), "the owner gets up again")


func _whistles() -> void:
	part("The whistle")
	var s: Node3D = await ground(Vector3(38, 0, 0))
	var g := one_guard(Vector3(47, 0, 3), 0.0)
	var p: Node3D = game.player
	s.put(Vector3(100, 0, 2), PI * 0.5)
	s.mode = s.LOOSE
	await seconds(0.3)
	await tap("whistle")
	await seconds(0.8)
	check(g.mind != g.Mind.CALM and s.mode == s.LOOSE, "L brings a guard and no horse", [g.mind, s.mode])
	game.watch.forget_all()
	await seconds(0.3)
	await tap("horse")
	await seconds(0.6)
	check(s.mode == s.COMING and g.mind == g.Mind.CALM, "H, just pressed, calls his own, and no guard minds", [s.mode, g.mind])
	game.watch.guards.erase(g)
	g.free()
	check(await until(func() -> bool: return s.away < 4.0 and s.mode == s.LOOSE, 20.0), "which comes along the street by itself", s.away)
	check(s.away > 1.0, "and stops beside him and not on him", s.away)
	game.state.found["stable stable_market"] = true
	game.riding.put_up(s, game.riding.yard("stable_market"))
	check(game.riding.in_stall(s) and s.mode == s.TIED, "in a stable it stands at the rail")
	await seconds(2.1)
	await tap("horse")
	check(await until(func() -> bool: return s.away < 4.5 and s.mode == s.LOOSE, 40.0), "and is let out when he calls", s.away)
	await put(Vector3(75, 8.05, 0))
	p.global_position = Vector3(74.9, 8.1, 0)


func _yard() -> void:
	part("The stable")
	await ground()
	var r: Node3D = game.riding
	game.state.bag.coin = 200
	var y: Dictionary = r.yard("stable_ford")
	await put(game.ways.nearest(y.post.at + Vector3(0, 0, 1.2)))
	await seconds(2.2)
	check(game.state.found.has("stable stable_ford"), "near it, it is found")
	check(is_instance_valid(y.keeper) or game.crowd.shut, "somebody keeps it")
	r.open_yard(y)
	var rows: Array = game.ui.page.words.rows("stable") if game.ui.page.get("words") else []
	var out: Array[Dictionary] = []
	r.page(out)
	check(out.any(func(o: Dictionary) -> bool: return o.label == "Stable Tester here"), "his horse can be left there", out.map(func(o: Dictionary) -> String: return o.label))
	for o: Dictionary in out: if o.label == "Pony" and o.has("act"): o.act.call()
	check(r.own().size() == 2 and game.state.bag.coin == 180, "a pony is bought for 20", [r.own().size(), game.state.bag.coin])
	out.clear()
	r.page(out)
	var name_: String = r.own()[1].title
	for o: Dictionary in out: if o.label == "Make %s your favourite" % name_: o.act.call()
	check(r.fav().title == name_, "and made the favourite", r.fav().title)
	var was: float = r.fav().trust
	for o: Dictionary in out: if o.label in ["Feed " + name_, "Groom " + name_]: o.act.call()
	check(r.fav().trust > was + 0.1, "fed and groomed it trusts him more", [was, r.fav().trust])
	for i in 4:
		out.clear()
		r.page(out)
		for o: Dictionary in out: if o.label == "Pony" and o.has("act") and not o.get("off", false): o.act.call()
	check(r.own().size() == 4, "four are the most", r.own().size())
	var s: Node3D = r.own()[0]
	s.stolen = true
	s.known_at = 0.0
	out.clear()
	r.page(out)
	for o: Dictionary in out: if o.label == "New brand for Tester": o.act.call()
	check(not s.stolen and not s.branded(), "the smith changes a brand")
	check(r.stables().size() == 3 and r.stables().filter(func(o: Dictionary) -> bool: return o.found).size() == 1, "the map is told of three stables, one found", r.stables())
	check(not r.travel("stable_east"), "nobody travels to one he has not found")
	game.state.found["stable stable_east"] = true
	var hour: float = game.state.hour
	game.open("")
	check(r.travel("stable_east"), "to one he has found he does")
	await seconds(0.3)
	check(flat(game.player.global_position, r.yard("stable_east").at) < 6.0 and game.state.hour != hour and r.fav().away < 12.0, "it takes a while, and the horse comes along", [game.player.global_position.snappedf(0.1), game.state.hour - hour, r.fav().away])


func _frightened() -> void:
	part("Fright")
	var s: Node3D = await mounted(ROAD, -PI * 0.5, "pony", 0.0)
	game.watch.noise(s.global_position + Vector3(4, 0, 2), 80.0, "boom")
	await seconds(1.0)
	check(game.riding.on == null and game.state.health < game.State.FULL, "a strange pony throws him at a thunder charge", [game.riding.on, game.state.health])
	check(await until(func() -> bool: return game.player.doing == "", 4.0), "and he gets up")
	s = await mounted(ROAD, -PI * 0.5, "war", 1.0)
	game.watch.noise(s.global_position + Vector3(4, 0, 2), 80.0, "boom")
	await seconds(1.0)
	check(game.riding.on == s and s.wild <= 0.0, "a war horse that trusts him does not even start")
	s = await mounted(ROAD, -PI * 0.5, "pony", 0.45)
	game.watch.shot(s.global_position + Vector3(6, 1, 0), s.global_position + Vector3(60, 1, 0))
	await seconds(0.4)
	check(game.riding.on == s and s.speed > 1.0, "a pony that knows him bolts for a moment", [s.speed, s.wild])
	await until(func() -> bool: return s.wild <= 0.0, 5.0)
	key("back")
	check(await until(func() -> bool: return s.speed < 0.2, 5.0), "and can be stopped")
	key("back", false)


func _arms() -> void:
	part("Weapons in the saddle")
	var s: Node3D = await mounted(Vector3(20, 0, 0), -PI * 0.5, "war", 1.0)
	var p: Node3D = game.player
	game.state.bag.merge({"pistol": 30, "sword": 1, "crossbow": 1, "bolt": 5}, true)
	game.rifle.arms.pistol.gun.magazine = 10
	await tap("slot4")
	check(not p.armed, "no rifle on a horse")
	await tap("slot3")
	await seconds(0.6)
	check(p.armed and game.rifle.which == "pistol", "3 draws the pistol", game.in_hand())
	var g := one_guard(Vector3(30, 0, 0.6), PI * 0.5)
	await seconds(0.2)
	key("aim")
	await seconds(0.6)
	check(p.scoped and game.riding.on == s, "right mouse aims it")
	aim_at(g.global_position + Vector3(0, 1.5, 0))
	await seconds(0.3)
	aim_at(g.global_position + Vector3(0, 1.5, 0))
	var had: int = game.rifle.gun.count()
	for i in 4:
		aim_at(g.global_position + Vector3(0, 1.45, 0))
		await tap("fire")
		await seconds(0.5)
	key("aim", false)
	check(game.rifle.gun.count() < had, "left mouse fires", [had, game.rifle.gun.count()])
	check(not g.up() or g.has_meta("winged"), "and hits", g.life)
	p.yaw = wrapf(s.yaw + PI, -PI, PI)
	had = game.rifle.gun.count()
	await tap("fire")
	check(game.rifle.gun.count() == had, "but not backwards")
	if g.up(): game.knocked(g, Vector3.ZERO)
	s.put(ROAD, -PI * 0.5)
	g = one_guard(ROAD + Vector3(14, 0, 1.5), PI * 0.5)
	await tap("slot5")
	await seconds(0.3)
	check(p.wields == "sword", "5 draws the sword", p.wields)
	g.staggered = 30.0
	g.halt()
	p.yaw = s.yaw
	key("forward")
	key("run")
	await until(func() -> bool: return g.global_position.x - s.global_position.x < 2.6, 9.0)
	await tap("fire")
	await seconds(0.6)
	key("run", false)
	key("forward", false)
	check(not g.up(), "in passing it cuts him down", [g.life, g.grit, g.global_position.snappedf(0.1), s.global_position.snappedf(0.1), s.speed, s.refuses, s._ahead])
	key("back")
	await seconds(2.0)
	key("back", false)
	await tap("slot6")
	await seconds(0.4)
	game.state.wound = false
	await tap("reload")
	await seconds(2.8)
	check(game.state.wound, "the crossbow is wound in the saddle")
	key("aim")
	await seconds(0.5)
	await tap("fire")
	key("aim", false)
	check(not game.state.wound, "and shot")
	g = one_guard(s.global_position + s.side() * 1.5, 0.0)
	await tap("slot1")
	g._know(p.global_position)
	await seconds(0.2)
	had = int(g.grit)
	await tap("fire")
	await seconds(0.6)
	check(not g.up() or g.grit < had, "with empty hands he kicks", g.grit)


func _hunted() -> void:
	part("Hunted on a horse")
	var s: Node3D = await mounted(Vector3(20, 0, 0), -PI * 0.5, "pony", 0.4)
	var p: Node3D = game.player
	var g := one_guard(s.global_position + Vector3(1.0, 0, 1.6), 0.0)
	g.meter = 1.0
	g._know(p.global_position)
	g.turn_to(g.Mind.HUNT)
	check(await until(func() -> bool: return game.riding.on == null, 14.0), "one who stands still is pulled down by a man on foot", game.state.health)
	await until(func() -> bool: return p.doing == "", 4.0)
	s = await mounted(Vector3(20, 0, 0), -PI * 0.5, "pony", 0.4)
	p = game.player
	g = one_guard(s.global_position + Vector3(-6.0, 0, 1.6), -PI * 0.5)
	g.meter = 1.0
	g._know(p.global_position)
	g.turn_to(g.Mind.HUNT)
	key("forward")
	key("run")
	await seconds(4.0)
	key("run", false)
	key("forward", false)
	check(g.away > 14.0 and game.riding.on == s, "at a gallop he leaves him behind", g.away)
	# And a line of spears that will not give way.
	s = await mounted(ROAD, -PI * 0.5, "pony", 0.3)
	p = game.player
	s.gear["saddle"] = true
	g = one_guard(Vector3(40, 0, 0), PI * 0.5)
	g.meter = 1.0
	g._know(p.global_position)
	g.mind = g.Mind.HUNT
	g.staggered = 0.0
	g.held_by = p
	s.trust = 0.2
	g.held_by = null
	key("forward")
	var stood := false
	for i in 400:
		g.halt()
		g.rotation.y = PI * 0.5
		g.velocity = Vector3.ZERO
		stood = stood or s.refuses == "spears"
		game.state.health = game.State.FULL
		await physics_frame
		if stood or game.riding.on == null: break
	key("forward", false)
	check(stood or game.riding.on == null, "a pony does not run into a levelled spear", s.refuses)
	s = await mounted(ROAD, -PI * 0.5, "courier", 0.9)
	game.riding.road.hunted = 20.0
	g = one_guard(Vector3(9, 0, 5), -PI * 0.5)
	g.meter = 1.0
	g._know(game.player.global_position)
	g.turn_to(g.Mind.HUNT)
	game.watch.crime = {"stars": 3, "until": game.state.elapsed + 60.0, "words": ""}
	key("forward")
	key("run")
	var came := await until(func() -> bool:
		game.state.health = game.State.FULL
		game.riding.road.hunted = 20.0
		return game.watch.guards.any(func(o: Node3D) -> bool: return is_instance_valid(o) and o.steed != null), 8.0)
	key("run", false)
	key("forward", false)
	check(came, "mounted guards come after a rider")
	if came:
		var m: Node3D = game.watch.guards.filter(func(o: Node3D) -> bool: return o.steed != null)[0]
		var before: float = m.away
		var fast := 0.0
		for i in 50:
			await seconds(0.1)
			if is_instance_valid(m): fast = maxf(fast, Vector2(m.velocity.x, m.velocity.z).length())
		check(is_instance_valid(m) and fast > 8.0 and fast < 11.5, "and are fast, though not as fast as a good horse", [before, m.away, fast])


func _loads() -> void:
	part("Somebody across the horse")
	var s: Node3D = await ground(YARD, PI * 0.5, "war")
	var p: Node3D = game.player
	var g := one_guard(YARD + Vector3(-6, 0, 3), 0.0)
	await seconds(0.1)
	game.knocked(g, Vector3.ZERO)
	await seconds(1.0)
	game.reach.carry(g)
	await put(s.global_position + s.side() * -1.2 + s.forward() * -0.4, PI * 0.5)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Lay the body across the horse", "a body on the shoulder can go over its back", game.reach.use.get("label", ""))
	await tap("use")
	await seconds(1.6)
	check(p.carrying == null and s.load_on == g and g.global_position.distance_to(s.global_position) < 2.0, "and lies there")
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 5.0)
	key("forward")
	await seconds(2.0)
	key("forward", false)
	check(g.global_position.distance_to(s.global_position) < 2.0 and s.speed > 1.0, "wherever it goes", g.global_position.distance_to(s.global_position))
	check(game.disguise.reasons.any(func(r: Array) -> bool: return "body" in r[1].to_lower()), "which anybody can see", game.disguise.reasons)
	await tap("use")
	await until(func() -> bool: return p.doing == "", 6.0)
	await seconds(0.2)
	key("use")
	await seconds(0.5)
	key("use", false)
	await seconds(0.2)
	check(p.carrying == g and s.load_on == null, "held, E takes him down again", [p.carrying, game.reach.use.get("label", "")])


func _carts() -> void:
	part("The cart")
	var s: Node3D = await ground(ROAD, -PI * 0.5, "mule")
	var p: Node3D = game.player
	game.riding._harness(s, "carriage")
	await seconds(0.2)
	check(flat(s.cart.global_position, s.global_position) > 2.0 and s.cart._free(s.cart.global_position), "it stands behind the mule", flat(s.cart.global_position, s.global_position))
	var g := one_guard(Vector3(28, 0, 3), 0.0)
	await seconds(0.1)
	game.knocked(g, Vector3.ZERO)
	await seconds(1.0)
	game.reach.carry(g)
	await put(s.cart.tail() + s.forward() * -0.9, -PI * 0.5)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Hide the body in the carriage", "a body goes in at the back", game.reach.use.get("label", ""))
	await tap("use")
	await seconds(0.3)
	check(s.cart.inside == [g] and not g.visible and p.carrying == null, "and is out of sight")
	await put(game.riding._foot(s, 1.0) + s.side() * 0.8, -PI * 0.5)
	game.reach.look()
	check(game.reach.use.get("label", "") == "Drive the covered carriage", "at the bench he can drive it", game.reach.use.get("label", ""))
	await tap("use")
	check(await until(func() -> bool: return game.riding.mounted(), 5.0), "he sits on the bench")
	key("forward")
	await seconds(4.0)
	key("right")
	await seconds(1.2)
	key("right", false)
	await seconds(1.0)
	key("forward", false)
	check(s.global_position.distance_to(ROAD) > 9.0 and flat(s.cart.global_position, s.global_position) < 4.5, "and it goes where he steers", [s.global_position.snappedf(0.1), flat(s.cart.global_position, s.global_position)])
	check(s.speed <= 7.05, "no faster than its wheels", s.speed)
	game._weigh()
	check(not game.disguise.reasons.any(func(r: Array) -> bool: return "body" in r[1].to_lower()), "nobody sees what is in it", game.disguise.reasons)
	await tap("use")
	check(await until(func() -> bool: return p.doing == "", 8.0), "and down again")
	await put(s.cart.tail() - Basis(Vector3.UP, s.cart.yaw) * Vector3(0, 0, -0.8), s.cart.yaw)
	check(use_named("Take the body out"), "the body can be taken out", game.reach._offers().map(func(o: Dictionary) -> String: return o.label))
	await seconds(1.8)
	check(p.carrying == g and g.visible, "and is on his shoulder again")


func _falls_dead() -> void:
	part("A dead horse")
	var loose := await ground()
	loose.speed = -0.5
	for i in 8: loose.tick(1.0 / 60.0)
	check(is_zero_approx(loose.speed), "a horse backing up comes to rest after dismount")
	loose.away = 120.0
	loose.tick(1.0 / 60.0)
	check(not loose.body.is_processing(), "a distant stationary horse rests")
	loose.hurt(500.0, Vector3.INF)
	loose.tick(1.0 / 60.0)
	check(loose.body.is_processing(), "even a distant horse finishes falling")
	await seconds(3.0)
	check(loose.body._fallen and not loose.body.is_processing(), "the fallen horse sleeps once down")
	var s: Node3D = await mounted(ROAD, -PI * 0.5)
	key("forward")
	await seconds(1.5)
	s.hurt(500.0, s.global_position + Vector3(3, 1, 0))
	key("forward", false)
	await seconds(3.0)
	check(s.mode == s.DEAD and game.riding.on == null and game.player.doing == "" and game.player.is_on_floor(), "throws him, and the game goes on", [s.mode, game.player.doing])
	check(game.riding.fav() == null and game.riding.own().is_empty(), "and is nobody's favourite any more")
	# Cloud is meta-persistent: felled on the road, Cloud recovers back at a stable with trust and gear intact.
	var cloud: Node3D = await mounted(ROAD, -PI * 0.5)
	cloud.title = "Cloud"
	cloud.trust = 0.72
	cloud.gear["shoes"] = true
	cloud.hurt(500.0, cloud.global_position + Vector3(3, 1, 0))
	await seconds(2.5)
	var recovered: Node3D = game.riding.by_name("Cloud")
	check(cloud.mode == cloud.DEAD and recovered != null and recovered != cloud and recovered.alive() and game.riding.in_stall(recovered) and recovered.gear.has("shoes") and absf(recovered.trust - 0.72) < 0.01, "Cloud recovers at a stable with trust and gear intact", [recovered, recovered.get_meta("stall", "") if recovered else ""])
	# Returning Cloud to a stable after capture / transition resets a loose Cloud cleanly to the rail.
	game.riding.bring_out(recovered, game.riding.yards[0])
	recovered.put(ROAD, 0.0)
	check(not game.riding.in_stall(recovered) and game.riding.return_cloud_to_stable(true) and game.riding.in_stall(recovered), "Cloud returns cleanly to a stable on reset")
	await tap("horse")
	var from: Vector3 = game.player.global_position
	key("forward")
	await seconds(1.0)
	key("forward", false)
	check(flat(from, game.player.global_position) > 1.0, "he walks as before")
	s = await mounted(ROAD, -PI * 0.5)
	game.player.hurt(9999.0, s.global_position + Vector3(1, 0, 0))
	await seconds(0.3)
	check(game.player.gone and game.riding.on == null, "beaten in the saddle he is taken out of it")
	await until(func() -> bool: return not game.player.gone, 8.0)
	check(game.player.doing == "" and not game.player.person.seat.is_valid(), "and wakes up on his feet")


func _passers_by() -> void:
	part("Those who ride past")
	await fresh(10.0)
	await put(game.ways.nearest(Vector3(262, 5, 8)))
	game.crowd.shut = false
	var riders := func() -> Array: return game.riding.folk.filter(func(f: Node3D) -> bool: return is_instance_valid(f) and f.job == "rider" and f.up())
	check(await until(func() -> bool: return riders.call().size() >= 2, 25.0), "on the country road there are riders", riders.call().size())
	var least := INF
	for i in 80:
		for f: Node3D in riders.call(): least = minf(least, f.away)
		if least < 9.0: break
		await seconds(1.0)
	check(least < 9.0, "and they come past", least)
	var any: Array = riders.call().filter(func(f: Node3D) -> bool: return f.steed != null and absf(f.global_position.y - game.ways.nearest(f.global_position).y) < 1.0)
	check(any.size() == riders.call().size(), "all in the saddle and on the ground", [any.size(), riders.call().size()])


func _retiring() -> void:
	part("A rider can leave without going through Road")
	await mounted(ROAD, 0.0)
	var riders: Array = game.riding.folk
	var count := riders.size()
	var f: Node3D = game.riding._person("farmer", 5, game.player.global_position + Vector3.RIGHT * 2.0)
	f.take_up("rider", "A rider", f.global_position, 0.0)
	game._sort_near()
	check(f in riders, "rider in the world")
	f.queue_free()
	game._sort_near()
	game.watch.tellers()
	check(not f in game.around(game.player.global_position, 6.0), "a departing rider cannot be hit")
	await process_frame
	await process_frame
	check(not is_instance_valid(f) and riders.size() == count, "the registry retires an actor even if another system freed it", [count, riders.size()])
	var gone := Node3D.new()
	riders.append(gone)
	gone.free()
	game._sort_near()
	game.watch.tellers()
	game.riding.tick(0.001)
	check(riders.all(func(w: Variant) -> bool: return is_instance_valid(w)), "the road also prunes stale references")
	check(not game.riding.lesson_allows("fight") and not game.riding.lesson_allows("finish") and game.riding.lesson_allows("saddle_fight"), "mounted controls stay in the saddle")


func _remembers() -> void:
	part("Saves")
	var s: Node3D = await mounted(ROAD, -PI * 0.5, "courier", 0.7)
	s.fed_on = 3
	var second: Node3D = game.riding.add("war", 4)
	game.riding.adopt(second, "Other")
	game.riding.put_up(second, game.riding.yard("stable_east"))
	key("forward")
	await seconds(1.0)
	key("forward", false)
	var at: Vector3 = s.global_position
	check(game.save("2"), "saved in the saddle")
	check(game.load_save("2"), "and loaded")
	await seconds(0.3)
	var r: Node3D = game.riding
	check(r.own().size() == 2 and r.mounted() and r.on.title == "Tester" and flat(r.on.global_position, at) < 2.0, "he sits where he sat", [r.own().size(), r.on])
	check(absf(r.on.trust - 0.7) < 0.02 and r.on.fed_on == 3 and r.fav() == r.on, "it trusts him as before", r.on.trust if r.on else -1.0)
	check(r.by_name("Other") != null and r.in_stall(r.by_name("Other")), "and the other is in its stable")
	var old: Dictionary = game.Saves.read("2")
	old.erase("riding")
	old.state.found.erase("stable stable_east")
	game.begin(old)
	game.open("")
	await seconds(0.2)
	check(game.riding.own().is_empty() and game.player.doing == "", "a save from before there were horses still loads")


## From the farm's village to the city, with the keys: the way that horses are for.
func _by_road() -> void:
	part("From Stone Ford to the east gate")
	var y: Dictionary = game.riding.yard("stable_ford")
	var to: Dictionary = game.riding.yard("stable_east")
	var from: Vector3 = game.ways.nearest(y.at + Vector3(0, 0, 6))
	var s: Node3D = await mounted(from, 0.0, "courier", 0.8)
	var way: PackedVector3Array = game.ways.find(s.global_position, to.at + Basis(Vector3.UP, to.yaw) * Vector3(0, 0, 5))
	var t: float = game.state.elapsed
	check(await steer(s, way, 120.0), "ridden with W, A and D, without a stop", [s.global_position.snappedf(0.1), way.size()])
	print("  took %.0f s for %.0f m" % [game.state.elapsed - t, game.riding._long(way)])


## The mission in which Lan teaches it, from the first word to the last, as the
## screen says it.
func _first_horse() -> void:
	part("The First Horse")
	let_go()
	await fresh(9.0)
	await empty_streets()
	game.missions.state.missions.at.clear()
	game.state.facts.merge({"lan.met": true, "zhou.fed": true, "lan.shrine": true}, true)
	game.state.missions.done = ["warm_room", "roll_call", "two_of_you"]
	game.story.learn("owens_tag")
	game.endings_too = true
	game.missions.begin("first_horse")
	game.missions.follow("first_horse")
	game.court.settle()
	var p: Node3D = game.player
	var lan: Node3D = game.court.who("lan")
	var fond: int = int(game.state.bonds.get("lan", 0))
	var step := func() -> String: return game.missions.step_of("first_horse").get("id", "")
	await put(game.ways.nearest(game.guide.goal().at + Vector3(0.8, 0, 0.8)))
	p.puppet = false
	await seconds(1.0)
	check(game.beacon.inside and game.reach.wanted(game.reach.use), "Lan waits at the stable, and the marker says what to press", game.reach.use.get("label", ""))
	await tap("use")
	for i in 4:
		await seconds(0.2)
		if game.page == "talk": game.choose(game.choices()[0])
	await seconds(1.3)
	var s: Node3D = game.riding.by_name("Cloud")
	check(step.call() == "mount" and s != null, "Cloud is at the rail", step.call())
	check(game.guide.goal().at.distance_to(s.global_position) < 0.5, "and the marker stands on her", game.guide.goal())
	await put(s.beside(-1.0, 1.0))
	await seconds(0.3)
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	check(await until(func() -> bool: return lan.steed != null, 14.0), "Lan gets on a horse too")
	check(step.call() == "ride", "in the saddle it goes on", step.call())
	var way: PackedVector3Array = game.ways.find(s.global_position, game.guide.goal().at)
	var beside := [0, 0]
	var there := [false]
	var ride := func() -> void: there[0] = await steer(s, way, 150.0)
	ride.call()
	while beside[1] < 260 and step.call() == "ride":
		await seconds(0.5)
		beside[1] += 1
		if lan.away < 14.0: beside[0] += 1
	let_go()
	check(game.state.know("said.ride_1"), "they talk on the way", [game.state.know("said.ride_1"), game.state.know("said.ride_2"), game.state.know("said.ride_3")])
	check(beside[0] > beside[1] * 0.7, "and she keeps beside him", beside)
	check(await until(func() -> bool: return game.page == "scene", 5.0) and p.doing == "" and lan.steed == null, "where she found him both get off for a scene", [game.page, p.doing, p.global_position.snappedf(0.1), way[-1].snappedf(0.1)])
	game.cinema.finish()
	await seconds(0.5)
	for stop in ["search", "trace"]:
		check(step.call() == stop, "the ride stops for " + stop, step.call())
		if step.call() != stop: return
		var mark: Dictionary = game.missions.step_of("first_horse").use[0]
		await put(game.spot(mark.place, mark.off))
		p.puppet = false
		await seconds(.32)
		check(game.riding.hint() == "" and not game.riding.can_ride(s), "the clue comes before remounting")
		check(use_named(mark.label), "interact at the furrow")
		await seconds(mark.seconds + .6)
		if stop == "search":
			check(game.page == "read" and "torn_webbing" in game.state.papers, "a physical clue in his notes")
			game.open("")
		else:
			check(game.page == "scene" and game.cinema.id == "no_tracks", "they compare what they saw")
			if game.page == "scene": game.cinema.finish()
		await seconds(.65)
	check(step.call() == "call", "he is told to walk away and call", step.call())
	p.puppet = true
	await walk_to(game.ways.nearest(p.global_position + (p.global_position - s.global_position).normalized() * 9.0), false, 1.2, 14.0)
	p.puppet = false
	await seconds(0.3)
	check("Cloud" in game.riding.hint(), "a prompt says which key", [game.riding.hint(), s.away])
	await tap("horse")
	check(await until(func() -> bool: return step.call() == "race", 40.0), "she comes", [step.call(), s.away])
	await seconds(0.5)
	await put(s.beside(1.0, 1.0))
	await seconds(0.3)
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	key("run")
	await steer(s, game.ways.find(s.global_position, game.guide.goal().at), 120.0)
	await seconds(0.6)
	check(step.call() == "stable", "a race back", [step.call(), s.global_position.snappedf(0.1)])
	await tap("use")
	await until(func() -> bool: return p.doing == "", 6.0)
	await put(game.ways.nearest(game.guide.goal().at))
	await seconds(1.0)
	check(game.reach.wanted(game.reach.use), "at the rail E puts her in the stable", game.reach.use.get("label", ""))
	await tap("use")
	check(await until(func() -> bool: return game.page == "scene", 8.0) and game.missions.done("first_horse"), "and a scene ends it", game.page)
	check(int(game.state.bonds.get("lan", 0)) > fond, "Lan thinks more of him", [fond, game.state.bonds.get("lan", 0)])
	check(game.riding.in_stall(s) and game.riding.fav() == s, "and Cloud is his, in the stable of Stone Ford")
	game.cinema.finish()
	await seconds(3.0)
	check(lan.steed == null and not lan.with_me and not lan.person.seat.is_valid(), "Lan goes back to her day")
	game.endings_too = false


func _recall() -> void:
	part("Cross-city horse recall")
	var cloud: Node3D = await ground(YARD, PI * 0.5, "pony", 0.78)
	cloud.title = "Cloud"
	cloud.gear["shoes"] = true
	cloud.gear["saddle"] = true
	game.state.facts["horse.trained"] = true
	game.riding.put_up(cloud, game.riding.yard("stable_ford"))
	await put(game.ways.nearest(ROAD))
	game.state.reached["capital"] = true
	check(await game.travel.go("capital"), "travels to Yunjing without Cloud", game.travel.refuses("capital"))
	game.wait_until(10.0, false)
	await seconds(0.3)
	var r: Node3D = game.riding
	check(r.by_name("Cloud") == null and r.away_horses().size() == 1 and r.away_horses()[0].title == "Cloud", "Cloud stayed behind in Lingzhou", [r.by_name("Cloud"), r.away_horses()])
	var y: Dictionary = r.yard("stable_avenue")
	check(not y.is_empty(), "Grand Avenue stable exists in Yunjing")
	r.open_yard(y)
	var out: Array[Dictionary] = []
	r.page(out)
	var row: Array = out.filter(func(o: Dictionary) -> bool: return o.label == "Send for Cloud (from Lingzhou)")
	check(row.size() == 1 and not row[0].get("off", false), "stable offers to send for Cloud from Lingzhou", out.map(func(o: Dictionary) -> String: return o.label))
	if not row.is_empty(): row[0].act.call()
	game.open("")
	await seconds(0.2)
	var back: Node3D = r.by_name("Cloud")
	var ling_own: Array = game.state.elsewhere.get("lingzhou", {}).get("riding", {}).get("own", [])
	check(back != null and r.in_stall(back) and r.fav() == back, "Cloud arrives at the rail as favourite", [back, r.fav()])
	check(back != null and absf(back.trust - 0.78) < 0.01 and back.gear.has("shoes") and back.gear.has("saddle"), "Cloud keeps trust and gear intact")
	check(ling_own.is_empty() and r.away_horses().is_empty(), "removed from Lingzhou with zero duplication", [ling_own, r.away_horses()])
	# Travel back to Lingzhou without Cloud: Lingzhou must not duplicate Cloud.
	await put(game.ways.nearest(Vector3(0, 0, 60)))
	check(await game.travel.go("lingzhou"), "returns to Lingzhou without Cloud", game.travel.refuses("lingzhou"))
	game.wait_until(10.0, false)
	await seconds(0.3)
	check(game.riding.by_name("Cloud") == null and game.riding.away_horses().size() == 1 and game.riding.away_horses()[0].place == "capital", "no duplicate Cloud spawns in Lingzhou", [game.riding.by_name("Cloud"), game.riding.away_horses()])


func _yunjing() -> void:
	part("Yunjing stables, street tethers and riders")
	if game.state.place != "capital":
		await fresh(10.0)
		game.state.reached["capital"] = true
		check(await game.travel.go("capital"), "arrives in Yunjing", game.travel.refuses("capital"))
	game.wait_until(10.0, false)
	await seconds(0.5)
	var r: Node3D = game.riding
	check(r.yards.size() >= 3, "Yunjing has at least 3 stables", r.yards.size())
	var known: Array = r.stables().filter(func(o: Dictionary) -> bool: return o.found).map(func(o: Dictionary) -> String: return o.id)
	check("stable_harbour" in known and "stable_avenue" in known, "Harbour and Grand Avenue stables are immediately known on the map", known)
	var bad_stables: Array = []
	for y: Dictionary in r.yards:
		for pair: Array in [["yard", y.at], ["keeper", y.post.at]]:
			var pt: Vector3 = pair[1]
			var near: Vector3 = game.ways.nearest(pt)
			if near.distance_to(pt) > 0.8 or pt.y < -0.2:
				bad_stables.append([y.id, pair[0], pt.snappedf(0.1), near.distance_to(pt)])
		for i in y.rail.size():
			var pt: Vector3 = y.rail[i].at
			var near: Vector3 = game.ways.nearest(pt)
			if near.distance_to(pt) > 0.8 or pt.y < -0.2:
				bad_stables.append([y.id, "rail_%d" % i, pt.snappedf(0.1), near.distance_to(pt)])
		var rail_horses: Array = r.steeds.filter(func(s: Node3D) -> bool: return s.alive() and s.global_position.distance_to(y.at) < 8.0)
		if rail_horses.is_empty():
			bad_stables.append([y.id, "no_rail_horses"])
		for s: Node3D in rail_horses:
			if not s._fits(s.global_position, s.yaw):
				bad_stables.append([y.id, "horse_blocked", s.kind, s.global_position.snappedf(0.1)])
	check(bad_stables.is_empty(), "all Yunjing stables, keepers and rails sit cleanly on walkable ground", bad_stables)
	var tethers: Array = r.steeds.filter(func(s: Node3D) -> bool:
		if not s.alive() or s.mine or not s.has_meta("stands"): return false
		return not r.yards.any(func(y: Dictionary) -> bool: return y.at.distance_to(s.global_position) < 8.0))
	check(tethers.size() >= 6, "Yunjing has at least 6 tethered street horses/carriages", tethers.size())
	var bad_tethers: Array = []
	for s: Node3D in tethers:
		var pt: Vector3 = s.global_position
		var near: Vector3 = game.ways.nearest(pt)
		if near.distance_to(pt) > 0.8 or pt.y < -0.2 or not s._fits(pt, s.yaw):
			bad_tethers.append([s.owner_of, s.kind, pt.snappedf(0.1), snappedf(near.distance_to(pt), 0.02), s._fits(pt, s.yaw)])
		if s.cart and not s.cart._free(s.cart.global_position):
			bad_tethers.append([s.owner_of, s.cart.kind, "cart_blocked", s.cart.global_position.snappedf(0.1)])
	check(bad_tethers.is_empty(), "all Yunjing street tethers and carts sit cleanly on walkable streets", bad_tethers)
	# Passing riders on Yunjing's avenues.
	await put(game.ways.nearest(Vector3(0, 0, 60)))
	game.crowd.shut = false
	var riders := func() -> Array: return r.folk.filter(func(f: Node3D) -> bool: return is_instance_valid(f) and f.job == "rider" and f.up())
	check(await until(func() -> bool: return riders.call().size() >= 2, 22.0), "passing riders spawn cleanly on Yunjing's Grand Avenue", riders.call().size())
	await seconds(2.0)
	var live: Array = riders.call()
	var grounded: Array = live.filter(func(f: Node3D) -> bool: return f.steed != null and absf(f.global_position.y - game.ways.nearest(f.global_position).y) < 1.0 and f.velocity.length() > 0.4)
	check(not live.is_empty() and grounded.size() == live.size(), "Yunjing riders sit in the saddle and ride cleanly", [grounded.size(), live.size()])
	# Verify every configured Yunjing road route has an unbroken navigable path end-to-end.
	var bad_roads: Array = []
	for i in r.road.ways.size():
		var w: PackedVector3Array = r.road.ways[i]
		var a: Vector3 = game.ways.nearest(w[2])
		var b: Vector3 = game.ways.nearest(w[w.size() - 3])
		var path: PackedVector3Array = game.ways.find(a, b)
		if path.size() < 2 or path[-1].distance_to(b) > 8.0:
			bad_roads.append([i, a.snappedf(0.1), b.snappedf(0.1), path.size()])
	check(r.road.ways.size() >= 3 and bad_roads.is_empty(), "all Yunjing riding roads are navigable end-to-end", bad_roads)
