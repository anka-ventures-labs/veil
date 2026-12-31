extends "res://tests/game_riding.gd"
## The third Act where a call does not show whether it can be done: the ride to
## the caravan and the fight for it from the saddle, the chase after Inspector
## Pei, the captain led out of his cell, straw men cut down at a gallop, and
## General Wu, man against man. With the keys, in the town itself.
##   tools/godot.sh --headless --fixed-fps 60 --script res://tests/game_act3.gd -- world [_caravan _chase _cell _duel _straw _ways_in]

var _mains := ["butts","border_road","last_well","sand_school","pay_caravan","ning_chest","borrowed_steel","wolf_well","hu_lessons","toll_post","tax_wagon","held_letters","reed_step","the_cells","silver_key","nine_letters"]


func play() -> void:
	land = "border"
	var some := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("_"))
	for name_: String in some if not some.is_empty() else ["_first_steps", "_caravan", "_chase", "_cell", "_duel", "_straw", "_friends_now"]: await call(name_)


## In the middle of a mission, with all that came before it done.
func _at(id: String, step: String, hour := 10.0) -> void:
	let_go()
	await fresh(hour)
	await empty_streets()
	game.gossip.rows.clear()
	var r: Dictionary = game.missions.row(id)
	var done: Array = game.missions.rows.filter(func(m: Dictionary) -> bool: return not m.get("side", false) and int(m.act) < 3).map(func(m: Dictionary) -> String: return m.id)
	if _mains.has(id): done += _mains.slice(0, _mains.find(id))
	else: done += _mains.slice(0, 5)
	game.state.missions = {"at": {id: 0}, "done": done, "act": 3, "told": 3, "followed": id, "closed": [1, 2]}
	game.state.facts.merge({"bao.room": id != "last_well", "hu.met": id != "pay_caravan", "has.knife": true}, true)
	game.court.settle()
	game.missions.go(id, step)
	game._second()
	await seconds(1.3)


func now(id: String) -> String:
	return game.missions.step_of(id).get("id", "")


## Scenes and pages are seen through while something goes on.
func see_through() -> void:
	for i in 30:
		if game.page == "scene": game.cinema.finish()
		elif game.page == "tale": game.turn_tale()
		elif game.page != "": game.open("")
		elif game.tales.is_empty(): return
		await seconds(0.1)


func _get_on() -> Node3D:
	var s: Node3D = game.riding.fav()
	await put(s.beside(-1.0, 1.0))
	game.player.puppet = false
	await seconds(0.3)
	await tap("use")
	await until(func() -> bool: return game.riding.mounted(), 6.0)
	return s


## A and D, as a hand on the keys would, and the eyes the same way.
func _toward(s: Node3D, to: Vector3) -> void:
	var off := wrapf(atan2(-to.x, -to.z) - s.yaw, -PI, PI)
	game.player.yaw = atan2(-to.x, -to.z)
	for row: Array in [["left", off > 0.1], ["right", off < -0.1]]:
		if Input.is_action_pressed(row[0]) != row[1]: key(row[0], row[1])
	var hard := absf(off) > 1.1
	if Input.is_action_pressed("run") == hard: key("run", not hard)
	if not Input.is_action_pressed("forward"): key("forward")


## Eight metres from `to` and facing past it, where a horse can stand.
func _ride_up(s: Node3D, to: Vector3) -> void:
	for i in 12:
		var way := Vector3(0, 0, 1).rotated(Vector3.UP, i * TAU / 12.0)
		var at: Vector3 = game.riding._ground(to - way * 8.0 + way.cross(Vector3.UP) * 1.1)
		var yaw := atan2(-way.x, -way.z)
		if absf(at.y - to.y) > 0.8 or not s._fits(at, yaw) or not game.clear(at + Vector3.UP, to + Vector3.UP): continue
		s.put(at, yaw)
		return


func _first_steps() -> void:
	part("A stranger in the town finds his way by what the screen says")
	await _at("last_well", "inn")
	var stop: Vector3 = game.spot("caravan_stop", [0, 0, 0])
	await put(stop)
	game.guide.look()
	check(game.guide.route.size() > 2 and game.guide.goal().kind == "talk", "from where he arrives a line leads to the inn", [game.guide.metres, game.guide.goal().get("does")])
	game.player.puppet = true
	check(await walk_to(game.ways.nearest(game.guide.goal().at), true, 1.4, 160.0), "and it can be walked", game.player.global_position.snappedf(0.1))
	await seconds(0.4)
	check(game.beacon.inside and game.reach.wanted(game.reach.use), "at its end E talks to Bao Lin", game.reach.use.get("label", ""))
	for y: Dictionary in game.riding.yards:
		var gap: PackedVector3Array = game.ways.find(game.ways.nearest(stop), y.at + Basis(Vector3.UP, y.yaw) * Vector3(0, 0, 3))
		check(not gap.is_empty() and gap[-1].distance_to(y.at) < 5.0, "%s can be walked up to" % y.name)


func _caravan() -> void:
	part("The pay caravan")
	await _at("pay_caravan", "mount")
	var hu: Node3D = game.court.who("hu")
	var sand: Node3D = game.riding.by_name("Sand")
	check(sand != null and game.guide.goal().at.distance_to(sand.global_position) < 0.5, "Sand stands in the yard, and the marker on her")
	await _get_on()
	check(await until(func() -> bool: return now("pay_caravan") == "ride", 4.0) and await until(func() -> bool: return hu.steed != null, 24.0), "Sergeant Hu gets on a horse too", now("pay_caravan"))
	key("run")
	var way: PackedVector3Array = game.ways.find(sand.global_position, game.guide.goal().at)
	var riding := func() -> void: await steer(sand, way, 170.0)
	riding.call()
	var beside := [0, 0]
	while beside[1] < 340 and now("pay_caravan") == "ride":
		await seconds(0.5)
		beside[1] += 1
		if hu.away < 20.0: beside[0] += 1
	let_go()
	check(now("pay_caravan") == "raid", "ridden out of the gate and along the road", [sand.global_position.snappedf(1.0), beside])
	check(beside[0] > beside[1] * 0.5, "he catches up, and rides beside", beside)
	await see_through()
	var men: Array = game.scenes._meant("raid")
	check(men.size() == 4 and men.filter(func(m: Node3D) -> bool: return is_instance_valid(m.steed)).size() == 2 and game.scenes.standing("raid") == [4, 4], "four robbers, two of them on horses", game.scenes.standing("raid"))
	var p: Node3D = game.player
	game.state.bag.sword = 1
	game.equip("sword")
	var blows := 0
	var past := 0
	var from: float = game.state.elapsed
	var struck := false
	while game.state.elapsed - from < 150.0 and now("pay_caravan") == "raid" and not p.gone:
		game.state.health = maxf(game.state.health, 60.0)
		# Four men can kill a horse that stands among them. A dead one is cleared
		# away behind his back, and a call on what is freed ends the engine.
		if not is_instance_valid(sand) or not sand.alive(): break
		sand.health = maxf(sand.health, 60.0)
		if game.page != "": await see_through()
		var left: Array = game.scenes._meant("raid").filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.up())
		if left.is_empty():
			await seconds(0.3)
			continue
		left.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.away < b.away)
		struck = struck or left[0].mind == left[0].Mind.HUNT
		if not game.riding.mounted():
			if p.doing == "": await _get_on()
			await seconds(0.2)
			continue
		# Past him, a little to the side, and the blade as he comes level.
		var to: Vector3 = left[0].global_position - sand.global_position
		p.yaw = atan2(-to.x, -to.z)
		# A pass that is over, or that a cart stopped, is ridden again from a
		# little way off. Left to luck, he rides out into the desert with one of
		# them behind him, or stands at a cart until the horse is killed.
		past = past + 1 if sand.speed < 0.5 or to.normalized().dot(sand.forward()) < 0.2 else 0
		if past > 8 or to.length() > 14.0:
			past = 0
			_ride_up(sand, left[0].global_position)
		if not Input.is_action_pressed("forward"): key("forward")
		if to.length() < 4.2:
			await tap("fire")
			blows += 1
		await seconds(0.12)
	let_go()
	check(struck, "they come at him by themselves")
	check(is_instance_valid(sand) and sand.alive(), "Sand is alive after it")
	check(now("pay_caravan") == "roshan", "beaten from the saddle with W and the left button", "%d blows, %d s, health %d" % [blows, game.state.elapsed - from, game.state.health])
	check(game.watch.crime.until < game.state.elapsed and not game.watch.alarmed_anywhere(), "and the watch has nothing against him", game.watch.crime)
	var roshan: Node3D = game.court.who("roshan")
	check(roshan.visible and roshan.global_position.distance_to(game.spot("caravan_stop", [0,0,0])) < 12.0 and game.guide.goal().get("who") == roshan, "Roshan stands by her carts, and the marker on her")
	game.riding.deed(["off"])
	await put(game.ways.nearest(roshan.global_position + Vector3(1.2, 0, 0)))
	await seconds(0.5)
	check(game.reach.wanted(game.reach.use), "E talks to her", game.reach.use.get("label", ""))


func _chase() -> void:
	part("Inspector Pei rides away")
	await _at("held_letters", "chase", 13.0)
	await see_through()
	var pei: Node3D = game.scenes.actor("pei.pei")
	var sand: Node3D = game.riding.by_name("Sand")
	check(pei != null and is_instance_valid(pei.steed), "he sits on a horse")
	check(sand != null and sand.global_position.distance_to(game.spot("camp", [7, 0, 36])) < 6.0, "and Sand waits at the entrance of the camp", sand.global_position.snappedf(0.1) if sand else null)
	await put(game.ways.nearest(game.spot("camp", [2, 0, 30])))
	await seconds(2.0)
	check(not pei.walking(), "on foot he need not hurry: Pei looks about first", pei.away)
	await _get_on()
	var from: float = game.state.elapsed
	var far := 0.0
	key("run")
	key("forward")
	while game.state.elapsed - from < 160.0 and pei.up():
		if game.page != "": break
		far = maxf(far, pei.away)
		var way: PackedVector3Array = game.ways.find(sand.global_position, pei.global_position)
		var to: Vector3 = (way[1] if way.size() > 1 and pei.away > 14.0 else pei.global_position + pei.velocity * 0.25) - sand.global_position
		_toward(sand, to)
		if pei.away < 4.0: await tap("fire")
		await seconds(0.12)
	let_go()
	check(not pei.up(), "ridden down and struck out of the saddle", "%d s, never farther than %d m" % [game.state.elapsed - from, far])
	await until(func() -> bool: return game.page == "read", 3.0)
	check(game.page == "read" and game.reading == "pei_order", "his orders are read", [game.page, game.reading])
	game.open("")
	await seconds(0.6)
	check(game.missions.done("held_letters") and game.missions.doing("reed_step"), "the herders teach cover before the rescue", game.state.missions.at)
	check(game.watch.crime.until < game.state.elapsed, "nobody calls it a crime")


func _cell() -> void:
	part("Captain Meng")
	await _at("the_cells", "cell", 22.0)
	game.story.apply(["clothes watchman"])
	var meng: Node3D = game.court.who("meng")
	check(meng.visible and meng.global_position.distance_to(game.spot("prison", [2.3, 0, -1.5])) < 1.5, "he sits in his cell", meng.global_position.snappedf(0.1))
	await put(game.ways.nearest(game.guide.goal().at))
	await seconds(0.5)
	check(game.reach.wanted(game.reach.use), "E opens it", game.reach.use.get("label", ""))
	game.reach.use.act.call()
	check(await until(func()->bool:return now("the_cells")=="voice",6.),"the lock is open but he needs to know who sent you")
	var cell_doors: Array = game.doors.rows.filter(func(d: Dictionary) -> bool: return d.id == "prison_2")
	if not cell_doors.is_empty():
		var cd: Dictionary = cell_doors[0]
		check(cd.want > 0.5 and cd.open > 0.35 and cd.shape.disabled and game.doors.can_open(cd, game.player.global_position), "opening the cell opens its real door", [cd.want, cd.open, cd.shape.disabled])
		check(not game.reach._offers().any(func(o: Dictionary) -> bool: return o.label == "Pick the lock"), "and the door is no longer locked", game.reach._offers().map(func(o: Dictionary) -> String: return o.label))
		check(game.save("2") and game.load_save("2"), "saved and loaded mid-mission")
		await empty_streets()
		game.gossip.rows.clear()
		await seconds(0.2)
		meng = game.court.who("meng")
		cd = game.doors.rows.filter(func(d: Dictionary) -> bool: return d.id == "prison_2")[0]
		check(cd.open > 0.9 and cd.shape.disabled, "and the cell door stays open after reload", [cd.open, cd.shape.disabled])
	await put(game.ways.nearest(meng.global_position+Vector3(0,0,1.2)))
	check(use_named("Speak to Captain Meng"),"E reaches the captain")
	for answer in ["Nara","I’ll keep"]:
		if game.page!="talk":break
		for choice:Dictionary in game.choices():
			if choice.say.begins_with(answer):
				game.choose(choice)
				break
	check(await until(func() -> bool: return now("the_cells") == "out", 6.0),"Meng knows who sent us")
	game.player.puppet = true
	var to: Vector3 = game.ways.nearest(game.guide.goal().at)
	var gone := false
	for i in 8:
		gone = await walk_to(to, false, 1.6, 90.0 if i < 1 else 60.0)
		if gone: break
		# A gate that is shut at night opens from within, with E.
		game.reach.look()
		var words: String = game.reach.use.get("label", "")
		if not "Open" in words and not "Pick" in words:
			await put(game.ways.nearest(game.player.global_position + (to - game.player.global_position).normalized() * 0.5))
			game.reach.look()
			words = game.reach.use.get("label", "")
		print("  at ", game.player.global_position.snappedf(0.1), " E: ", words)
		if words != "": game.reach.use.act.call()
		await seconds(2.0)
	await until(func() -> bool: return meng.away < 13.0, 25.0)
	await seconds(0.8)
	check(gone and now("the_cells") == "ride", "on foot through the west gate at night, and he keeps up", [game.player.global_position.snappedf(0.1), meng.away, now("the_cells")])
	var nara: Node3D = game.court.who("nara")
	var sand: Node3D = game.riding.by_name("Sand")
	check(nara.visible and nara.away < 25.0 and sand and sand.away < 25.0, "Nara stands there with the horses", [nara.away, sand.away if sand else null])
	await _get_on()
	check(await until(func() -> bool: return meng.steed != null, 16.0), "he gets up as well")
	await steer(sand, game.ways.find(sand.global_position, game.guide.goal().at), 150.0)
	let_go()
	await seconds(0.8)
	check(now("the_cells") == "told", "and they come to the old fort", [now("the_cells"), sand.global_position.snappedf(1.0)])
	await tap("use")
	await until(func() -> bool: return game.player.doing == "", 6.0)
	await until(func() -> bool: return meng.away < 12.0, 20.0)
	check(meng.away < 30.0, "he is there to be talked to", meng.away)


func _duel() -> void:
	part("General Wu, man against man")
	await _at("nine_letters", "wu", 8.0)
	game.missions.choose("nine_letters", "duel")
	game.state.facts["wu.challenged"] = true
	var wu: Node3D = game.court.who("wu")
	game._second()
	await seconds(0.3)
	var foe: Node3D = game.scenes.actor("wu_duel.wu")
	check(foe != null and foe.has_meta("boss") and foe.full_grit() > 300.0 and not wu.visible, "he waits at the old fort, and is nowhere else", [foe != null, wu.visible])
	check(game.guide.goal().at.distance_to(foe.global_position) < 1.0, "the marker is on him", game.guide.goal().get("does"))
	for how: String in ["out", "dead"]:
		if how == "dead":
			await _at("nine_letters", "wu", 8.0)
			game.missions.choose("nine_letters", "duel")
			game.state.facts["wu.challenged"] = true
			game._second()
			await seconds(0.3)
			foe = game.scenes.actor("wu_duel.wu")
		await put(game.ways.nearest(foe.global_position + Vector3(0, 0, 6.0)))
		await until(func() -> bool: return game.page == "scene", 3.0)
		check(game.cinema.id == "duel_begins", "they speak first", game.cinema.id)
		await see_through()
		check(await until(func() -> bool: return foe.mind == foe.Mind.HUNT, 6.0), "then he comes")
		check(game.watch.hunted() and not game.watch.wanted() and game.watch.heat().level == 0, "and no star for it: the law has no part in this", game.watch.heat())
		var p: Node3D = game.player
		p.puppet = false
		var from: float = game.state.elapsed
		var hits := 0
		while foe.up() and game.state.elapsed - from < 120.0:
			game.state.health = game.State.FULL
			var to: Vector3 = foe.global_position - p.global_position
			p.yaw = atan2(-to.x, -to.z)
			await tap("kill" if how == "dead" else ("reload" if hits % 3 == 2 else "fire"))
			hits += 1
			await seconds(0.25)
		let_go()
		check(not foe.up() and foe.rallied, "%s: with blows alone it takes a while, and half beaten he gets up again" % how, "%d keys, %d s" % [hits, game.state.elapsed - from])
		await seconds(0.8)
		var fate: String = game.state.fates.get("wu", "")
		check(fate == ("beaten" if how == "out" else "dead"), "%s: his fate is told" % how, fate)
		check(game.court.who("wu").gone_away and game.guide.cards.any(func(c: Dictionary) -> bool: return c.kind == "won"), "%s: a card says so, and he is not in his hall any more" % how, game.guide.cards.map(func(c: Dictionary) -> String: return c.title))
		check(game.watch.crime.until < game.state.elapsed and not game.watch.alarmed_anywhere() or how == "dead", "%s: no drum for a fight that was agreed" % how)
	part("The way he ended is the way it is told")
	for how: String in ["dead", "beaten", "arrested", "persuaded"]:
		await _at("nine_letters", "wu", 12.0)
		game.endings_too = true
		game.story.apply(["fate wu " + how])
		await seconds(0.6)
		game.watch.forget_all()
		await seconds(0.8)
		game.watch.forget_all()
		var told: Array = []
		for i in 200:
			await seconds(0.1)
			if game.page == "scene":
				told.append(game.cinema.id)
				game.cinema.finish()
			elif game.page == "tale":
				if told.is_empty() or told[-1] != game.telling.id: told.append(game.telling.id)
				game.turn_tale()
			elif game.tales.is_empty() and game.endings.is_empty(): break
		check(told == ["end_nine_letters_" + how, "end_act_3_broken" if how == "dead" else "end_act_3", "act_3_closed", "act_4"], "%s: the camp, the road, the card, the next Act" % how, told)
		check(game.missions.doing("string") and game.missions.now("string").text == "Travel to Lingzhou.", "%s: and the marker leads back" % how, game.missions.now("string").get("text"))
		var weighed: float = 0.0
		await put(game.ways.nearest(game.spot("headquarters", [0, 0, 0])))
		game._weigh()
		weighed = game.disguise.offence
		check((weighed < 0.4) == (how != "dead"), "%s: %s" % [how, "nobody minds him in the fort now" if how != "dead" else "the fort is as shut as before"], weighed)
	game.endings_too = false


func _straw() -> void:
	part("Straw men")
	await _at("sand_school","row")
	check(game.scenes.standing("drill_posts") == [3, 3] and game.riding.by_name("Sand") != null, "three stand by the road, and he has a horse", game.scenes.standing("drill_posts"))
	var s: Node3D = game.riding.by_name("Sand")
	s.put(game.ways.nearest(game.spot("toll", [-5, 0, 8])), -PI * 0.5)
	game.state.bag.sword = 1
	await _get_on()
	game.equip("sword")
	key("forward")
	key("run")
	var from: float = game.state.elapsed
	while game.state.elapsed - from < 90.0 and now("sand_school") == "row":
		var goal: Dictionary = game.guide.goal()
		if goal.is_empty(): break
		var to: Vector3 = goal.at - s.global_position
		game.player.yaw = atan2(-to.x, -to.z) + (0.16 if to.length() > 6.0 else 0.0)
		if to.length() < 4.0: await tap("fire")
		await seconds(0.08)
	let_go()
	check(now("sand_school") == "return", "cut down in riding past", "%d s" % (game.state.elapsed - from))


func _friends_now() -> void:
	part("No charge for Iron Shoulder")
	await _at("hu_lessons","shoulder")
	game.state.bag.coin=0
	await put(game.ways.nearest(game.court.who("hu").global_position+Vector3(1.1,0,0)))
	game.talk(game.court.who("hu"))
	for words in ["Show me","Start lesson"]:
		for c:Dictionary in game.choices():
			if c.say.begins_with(words):
				game.choose(c)
				break
	check(game.fight.drill.get("id","")=="shoulder","Hu teaches the running strike for free",game.fight.drill)
	for i in 3:game.fight._practised("shoulder")
	await seconds(.6)
	check(now("hu_lessons")=="back" and game.state.bag.get("coin",0)==0,"an earned lesson leaves his purse alone")
