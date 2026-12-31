extends "res://tests/game_lab.gd"
## Fighting with the hands and the knife, the kit he comes with, and every way
## to get well again. With real key presses where a key is meant.

const Controls := preload("res://game/controls.gd")
const YARD := Vector3(38, 0, 1)


func play() -> void:
	await _friends()
	await _fists()
	await _defence()
	await _two()
	await _freeflow()
	await _steel_endings()
	await _knife()
	await _kit()
	await _glass()
	await _grenades()
	await _armor()
	await _healing()
	await _gone()
	await _spoils()
	await _bow()
	await _silent()
	await _falls()
	await _caught()
	await _one_key()
	await _by_arrows()
	await _trouble()
	await _older()
	await _picture()
	await _campaign_edges()
	await _night_shots()


func key(action: String, down := true) -> void:
	var e: InputEvent = Controls.event(Controls.words(action, 0)[0])
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap(action: String) -> void:
	key(action)
	await seconds(0.05)
	key(action, false)
	await seconds(0.05)


## Alone on open ground with one guard before him, who is after him.
func ring(far := 2.6, hunting := true) -> Node3D:
	await fresh(10.0)
	await empty_streets()
	await put(YARD, PI * 0.5)
	game.state.facts.merge({"has.knife": true, "has.glass": true, "has.goggles": true, "has.vest": true}, true)
	game.player.puppet = false
	var g := one_guard(YARD + Vector3(-far, 0, 0), -PI * 0.5)
	await seconds(0.1)
	if hunting:
		g.meter = 1.0
		g._know(game.player.global_position)
		g.turn_to(g.Mind.HUNT)
	return g


func _friends() -> void:
	part("Friends")
	await fresh(8.0)
	var p: Node3D = game.player
	var asked: Array = []
	for id: String in ["lan", "tian", "zhou", "su", "ma", "an", "geng"]:
		var f: Node3D = game.court.who(id)
		f.visible = true
		await put(game.ways.nearest(f.global_position))
		p.global_position = f.global_position + f.global_basis.z * 1.0 + Vector3(0, 0.05, 0)
		p.crouch(true)
		game.reach.look()
		if game.reach.grip.has("who"): asked.append(id)
		p.crouch(false)
		p.yaw = atan2(-(f.global_position - p.global_position).x, -(f.global_position - p.global_position).z)
		game._strike()
		game._grapple()
		game.reach.take(true)
		await seconds(1.0)
		if not f.up(): asked.append(id + " is down")
	check(asked.is_empty(), "nobody at the farm or the teahouse can be struck, or is offered", asked)


func _fists() -> void:
	part("Fists")
	var g: Node3D = await ring()
	var p: Node3D = game.player
	check(game.fight.pick() == g, "whoever stands before him is meant")
	g.staggered = 30.0
	var had: float = g.grit
	await tap("fire")
	await seconds(0.5)
	check(g.grit < had and g.up(), "left mouse lands a blow from %.1f m off" % 2.6, g.grit)
	check(p.global_position.distance_to(g.global_position) < 2.0, "having stepped in", p.global_position.distance_to(g.global_position))
	var blows := 1
	while g.up() and blows < 12:
		await tap("fire")
		await seconds(0.5)
		blows += 1
	check(not g.up() and g.life == g.Life.OUT and blows in range(3, 9), "after %d he is out cold, not dead" % blows)
	g = await ring(1.5)
	p = game.player
	had = g.grit
	await tap("takedown")
	check(p.doing == "reach", "a standing F attempts a hold")
	await seconds(0.45)
	# A standing reach can succeed or be shaken off. Neither outcome
	# is the striking combination tested in game_flow.
	check(g.grit == had and g.up() and game.fight.flow == 0, "a standing grab never deals combo damage", g.grit)
	g = await ring(1.4, false)
	g.rotation.y = PI * 0.5
	game.reach.look()
	check(game.reach.grip.has("who"), "from behind he can still be taken")
	await tap("takedown")
	await seconds(0.4)
	check(game.player.holding == g, "F takes hold of him")
	await tap("fire")
	await seconds(1.6)
	check(g.life == g.Life.OUT, "and one move puts him to sleep", g.life)


func _defence() -> void:
	part("Blocking, stepping aside, turning a blow")
	var g: Node3D = await ring(1.8)
	var p: Node3D = game.player
	await until(func() -> bool: return game.state.health < game.State.FULL, 6.0)
	var full: float = game.State.FULL - game.state.health
	check(full > 15.0, "a spear that lands costs", full)
	g = await ring(1.8)
	p = game.player
	key("aim")
	await seconds(0.1)
	check(game.fight.locked and game.fight.foe == g and not p.armed, "right mouse keeps eyes on him, and draws no gun")
	await until(func() -> bool: return game.state.health < game.State.FULL, 6.0)
	check(game.State.FULL - game.state.health < full * 0.4, "with the hands up it costs a fifth", game.State.FULL - game.state.health)
	key("aim", false)
	await seconds(0.05)
	check(not game.fight.locked, "until it is let go")
	g = await ring(1.8)
	p = game.player
	game.lessons.rows.clear()
	await until(func() -> bool: return g.striking >= 0.0 and g.striking < 0.22, 6.0)
	var from: Vector3 = p.global_position
	await tap("counter")
	await seconds(0.5)
	check(game.state.health == game.State.FULL, "a timed guard counters without taking damage", [game.state.health, p.global_position.distance_to(from)])
	g = await ring(1.8)
	p = game.player
	await until(func() -> bool: return g.striking >= 0.0 and g.striking < 0.26 and not g.red, 6.0)
	check(game.reach.coming(), "a blow on its way is shown")
	await tap("counter")
	check(g.staggered > 1.0 and game.state.health == game.State.FULL, "a perfect counter breaks his balance", g.staggered)
	await seconds(0.3)
	check(game.fight.open() == g, "and he stands open")
	# The other keys go on doing what they always do.
	await tap("fire")
	await seconds(0.4)
	check(g.up() and game.player.holding == null and game.player.doing == "", "left mouse only hits him", game.player.doing)
	await tap("use")
	await seconds(0.9)
	check(not g.up() and game.player.holding == null, "E finishes him")


func _two() -> void:
	part("Several at once")
	await ring(1.8)
	var p: Node3D = game.player
	for i in 4:
		var g := one_guard(YARD + Vector3(-1.5, 0, 0).rotated(Vector3.UP, 0.7 * (i + 1)), 0.0)
		g.meter = 1.0
		g._know(p.global_position)
		g.turn_to(g.Mind.HUNT)
	p.puppet = true
	var most := 0
	for i in 240:
		most = maxi(most, game.watch.guards.filter(func(g: Node3D) -> bool: return g.striking >= 0.0).size())
		game.state.health = game.State.FULL
		await physics_frame
	check(most == 1, "on Marksman five guards share a single attack", most)


func _knife() -> void:
	part("The knife")
	var g: Node3D = await ring(1.6)
	await tap("slot2")
	check(game.in_hand() == "knife" and game.player.person._blade != null, "2 takes it in the hand", game.in_hand())
	var blows := 0
	while g.up() and blows < 6:
		await tap("fire")
		await seconds(0.55)
		blows += 1
	check(g.life == g.Life.DEAD and blows <= 4, "%d blows kill" % blows, g.life)
	one_guard(game.player.global_position + Vector3(6, 0, 0), PI * 0.5)
	await seconds(0.3)
	check(game.disguise.why == "Weapon in hand", "drawn, it is noticed", game.disguise.why)
	await tap("slot4")
	await seconds(0.8)
	check(game.in_hand() == "rifle" and not game.player.knife and game.player.person._blade == null, "a gun puts it away")
	await tap("kill")
	await seconds(0.8)
	check(game.in_hand() == "" and not game.player.armed and game.player.person._blade == null, "Q cuts, whatever was in the hands, and the knife is gone again")
	g = await ring(1.5)
	g._reload = 30.0
	await tap("fire")
	await seconds(0.4)
	var had: float = g.grit
	await tap("kill")
	await seconds(0.15)
	check(game.player.person._blade != null and game.in_hand() == "", "in the middle of a string the knife is seen for the cut only")
	await seconds(0.4)
	check(g.grit < had - 30.0 and game.fight.flow == 2, "and counts in it", [g.grit, game.fight.flow])
	while g.up():
		await tap("kill")
		await seconds(0.5)
	check(g.life == g.Life.DEAD, "it kills")


func _kit() -> void:
	part("What he comes with")
	await fresh(9.0)
	game.state.facts.erase("has.rifle")
	game.state.facts.erase("has.pistol")
	for item: String in game.state.bag: game.state.bag[item] = 0
	var step: Dictionary = game.missions.row("mountain_kept").steps.filter(func(s: Dictionary) -> bool: return s.id == "case")[0]
	game.story.apply(step.use[0].do)
	await seconds(0.3)
	while game.page != "":
		if game.page == "tale": game.turn_tale()
		else: game.open("")
		await seconds(0.1)
	var b: Dictionary = game.state.bag
	check(b.rounds >= 40 and b.pistol >= 60, "%d rifle and %d pistol rounds" % [b.rounds, b.pistol])
	check(["rifle", "pistol", "knife", "flash", "smoke"].all(game.has_hand) and game.state.know("has.glass") and game.state.know("has.goggles") and game.state.armor == 100.0 and b.medkit == 2, "guns, knife, grenades, binoculars, night vision, armor and med kits")
	var each := func(i: String) -> float: return float(game.economy.price(i, true)) / float(game.story.goods.items[i].lot)
	check(each.call("pistol") * 3.0 < each.call("rounds"), "a pistol round is worth less than a third of a rifle's", [each.call("pistol"), each.call("rounds")])
	var old := {"version": 2, "state": {"facts": {"has.rifle": true}, "missions": {"done": []}, "bag": {"rounds": 2}}}
	game.Saves.bring_up(old, 3)
	check(old.state.facts.has("has.knife") and old.state.bag.rounds == 32, "a campaign begun before gets it too", old.state.bag)


func _glass() -> void:
	part("Binoculars and night vision")
	var g: Node3D = await ring(60.0, false)
	var p: Node3D = game.player
	await tap("glass")
	await seconds(0.2)
	check(game.glass_up == 1 and game.view.fov < 12.0, "V brings things near", game.view.fov)
	aim_at(g.global_position + Vector3(0, 1.1, 0))
	await seconds(1.2)
	check(game.marked.has(g), "looked at for a moment, a guard is marked", [game.marked.size(), g.global_position.distance_to(p.global_position)])
	await tap("glass")
	await seconds(0.1)
	check(game.glass_up == 2 and game.view.fov < 6.0, "again, nearer", game.view.fov)
	await tap("glass")
	check(game.glass_up == 0, "and away")
	await tap("goggles")
	await seconds(0.1)
	check(game.goggles.on and game.view.attributes != null, "N puts on the goggles")
	await tap("goggles")
	await seconds(0.1)
	check(not game.goggles.on and game.view.attributes == null, "and takes them off")


func _grenades() -> void:
	part("Flash and smoke")
	var g: Node3D = await ring(8.0)
	var away := one_guard(g.global_position + Vector3.RIGHT * 2.2, -PI * 0.5)
	away.striking = 0.4
	game._sort_near()
	game.throwing._flash(g.global_position + Vector3(1.0, 0.1, 0))
	check(g.staggered > 3.0, "a flash leaves him blind", g.staggered)
	check(away.staggered > 0.0 and away.staggered < g.staggered and away.striking < 0.0, "looking away shortens the stun but still interrupts the attack")
	check(g._shock_cd > game.state.elapsed and away._shock_cd < game.state.elapsed, "only the nearest stunned guard cries out")
	g = await ring(14.0, false)
	g.rotation.y = -PI * 0.5
	game.state.worn = "field"
	game.player.dress("field")
	game.throwing._smoke(YARD + Vector3(-7, 0, 0))
	await seconds(2.0)
	var before: float = g.meter
	var most := 0.0
	for i in 120:
		most = maxf(most, g.meter)
		await physics_frame
	check(most <= before + 0.001 and before < 0.3, "through smoke nobody is seen", [before, most])
	game.throwing.clouds.clear()
	await seconds(2.0)
	check(g.meter > 0.3 or g.active(), "without it he is", g.meter)


func _campaign_edges() -> void:
	part("Dawn, errands and evidence in more than one city")
	await fresh()
	var s: RefCounted = game.state
	var day: int = s.day
	s.hour = 5.0 - 2.0 / 60.0
	s.facts.lantern_pass = true
	game.wait_until(5.0, false)
	check(s.day == day and is_equal_approx(s.hour, 5.0) and not s.know("lantern_pass"), "two minutes to dawn do not cost a day")
	s.facts.lantern_pass = true
	game.wait_until(s.hour, false)
	check(s.day == day + 1 and not s.know("lantern_pass"), "detention still lasts one full day")
	s.hour = 4.8
	s.facts.lantern_pass = true
	game.sail("farm_house", [0.4, 0, -0.6])
	check(not s.know("lantern_pass"), "crossing dawn by boat expires a pass")
	game.missions.go("haws", "give")
	s.bag.haws = 2
	s.health = 50.0
	game.healing._used("haws")
	game.healing.use("haws")
	check(s.bag.haws == 1 and s.health == 65.0 and game.player.doing == "", "only the spare haws can be eaten")
	game.missions.go("passage", "pier")
	var task: Dictionary = game.missions.step_of("passage").use[0]
	var at: Vector3 = game.task_position(task)
	s.hour = 18.9
	var offered := func(o: Dictionary) -> bool: return o.label == task.label
	check(game.errands(at).any(offered), "a timed errand is offered before closing")
	s.hour = 23.0
	check(not game.errands(at).any(offered), "a closed errand offers no interaction")
	s.missions.at = {}
	game.watch.taken()
	game.missions.busted()
	game.missions.look()
	var home: String = s.place
	s.move_to("border", {})
	game.begin({"state": s.pack()})
	check(not game.rifle.have("rifle") and not game.rifle.have("pistol") and game.missions.now("taken_back").get("mark", {}).get("stop") == home, "a reload away from the evidence keeps both guns locked up and routes home")
	game.state.give("sword", 1)
	var second: Dictionary = game.watch.taken()
	check(not second.items.has("rifle") and not second.items.has("sidearm") and game.missions.here("taken_back"), "a second arrest opens a local chest without duplicating the guns")
	game.watch.recover()
	check(game.state.has("sword") and not game.rifle.have("pistol") and game.missions.now("taken_back").get("mark", {}).get("stop") == home, "the foreign chest returns only its own contents")
	game.state.move_to(home, {})
	game.begin({"state": game.state.pack()})
	game.watch.recover()
	check(game.rifle.have("pistol") and game.rifle.have("rifle") and not game.state.know("evidence.held"), "the original chest restores both firearms")


func _night_shots() -> void:
	part("Rounds and reports have different paths")
	await fresh(23.0)
	await empty_streets()
	var lamp: Dictionary = game.world.lamps[0]
	var old: Vector3 = lamp.at
	var from := YARD + Vector3.UP * 2.0
	lamp.at = from + Vector3.LEFT * 3.0
	game.watch.report_shot(from, from + Vector3.LEFT * 8.0)
	game.watch.report_impact(lamp.at + Vector3.UP * 0.6, 10.0)
	check(lamp.lit, "neither a sound ray nor a nearby impact puts out a lamp")
	for gun: String in ["pistol", "rifle"]:
		game.set_lamp(0, true)
		var shot: Dictionary = game.rifle.flight.fire(from, Vector3.LEFT, game.rifle.arms[gun].sheet.load, 1)
		shot.arm = gun
		shot.muzzle = from
		game.rifle.flight.tick(1.0 / 60.0, game.get_world_3d().direct_space_state)
		check(not lamp.lit, gun + " douses an open-air lamp in flight")
		game.rifle.flight.shots.clear()
	lamp.at = old
	game.set_lamp(0, true)
	var victim := one_guard(YARD + Vector3.LEFT * 3.0)
	var witness := one_guard(YARD + Vector3.LEFT * 4.5)
	game._sort_near()
	game.rifle._hurt(victim, {"arm": "rifle", "from": YARD + Vector3.RIGHT * 24.0}, {"position": victim.eye(), "direction": Vector3.LEFT})
	check(game.watch._spoke.has("witchcraft"), "a witness sees a distant rifle kill")
	witness.react_shock("dark_demon")
	check(not game.watch._spoke.has("dark_demon"), "one guard cannot shout twice about the same shock")
	var other := one_guard(YARD + Vector3.LEFT * 5.5)
	other.react_shock("flash")
	check(not game.watch._spoke.has("flash"), "the watch shares a pause between startled cries")
	game.state.elapsed += other.SHOCK_GAP + 0.1
	game.rifle._hurt(witness, {"arm": "pistol"}, {"position": witness.person.head(), "direction": Vector3.LEFT})
	check(game.watch._spoke.has("iron_fire"), "a later pistol kill gets its own reaction")


func _armor() -> void:
	part("Armor")
	await ring(20.0, false)
	game.state.armor = 100.0
	game.player.hurt(40.0, Vector3.ZERO)
	check(game.state.health == 140.0 and game.state.armor == 70.0, "takes three quarters", [game.state.health, game.state.armor])
	game.state.bag.salvage = 3
	var mend: Dictionary = game.story.goods.recipes.filter(func(r: Dictionary) -> bool: return r.gives.has("armor"))[0]
	check(game.economy.make(mend) and game.state.armor == 100.0, "and is mended with salvage")


func _healing() -> void:
	part("Getting well")
	await fresh(10.0)
	await empty_streets()
	await put(YARD)
	var p: Node3D = game.player
	p.puppet = false
	game.state.bag.merge({"bun": 1, "ration": 1, "medicine": 1, "medkit": 1}, true)
	game.state.health = 125.0
	check(game.healing.best() == "bun", "for a scratch, a bun")
	await tap("heal")
	await seconds(2.0)
	check(game.state.health == game.State.FULL and game.state.bag.bun == 0, "T eats it", game.state.health)
	game.state.health = 10.0
	check(game.healing.best() == "medkit", "near death, the med kit")
	await tap("heal")
	await seconds(3.0)
	check(game.state.health == game.State.FULL, "which mends everything", game.state.health)
	game.state.health = 60.0
	p.begin("sit", -1.0)
	await seconds(5.0)
	check(game.state.health > 70.0, "sitting down does, slowly", game.state.health)
	p.stop_doing()
	game.state.health = 40.0
	game.state.hour = 10.0
	game.wait_until(12.0, false)
	check(game.state.health > 70.0 and game.state.health < 85.0, "so does waiting", game.state.health)
	game.state.facts["zhou.fed"] = true
	game.state.facts["zhou.met"] = true
	game.state.health = 10.0
	await put(game.ways.nearest(game.spot("farm_house", [0.8, 0, -0.2])))
	game.reach.look()
	check(use_named("Sleep") and game.page == "sleep", "there is a bed at the farm", game.reach._offers().map(func(o: Dictionary) -> String: return o.label))
	game.ui.page.at = 0
	game.wait_until(17.0, true)
	check(game.state.health == game.State.FULL, "where a sleep mends everything", game.state.health)
	game.state.facts["lan.met"] = true
	for id: String in ["lan", "zhou"]:
		game.state.health = 30.0
		var f: Node3D = game.court.who(id)
		game.talk_to(f) if game.has_method("talk_to") else null
		if game.page != "talk":
			await put(game.ways.nearest(f.global_position + Vector3(0, 0, 1.0)))
			game.reach.look()
			use_named("Speak to " + f.title)
		var ask: Array = game.choices().filter(func(c: Dictionary) -> bool: return c.say == game.healing.CARERS[id][0])
		check(ask.size() == 1, "%s can be asked for help" % f.title, [game.page, game.choices().map(func(c: Dictionary) -> String: return c.say)])
		if ask.is_empty(): continue
		game.choose(ask[0])
		await seconds(0.2)
		if game.page == "scene": game.cinema.finish()
		await seconds(0.1)
		check(game.state.health >= (150.0 if id == "lan" else 80.0) and game.page == "", "and gives it", [game.state.health, game.page])


## People are taken out of the world all the time: a stage is struck, a day
## goes by. Nothing may go on asking about them.
func _gone() -> void:
	part("Somebody who is no longer there")
	var g: Node3D = await ring(1.4, false)
	g.rotation.y = PI * 0.5
	game.reach.look()
	check(game.reach.grip.has("who"), "he can be taken hold of")
	game.watch.guards.erase(g)
	game.ways.forget(g)
	g.free()
	check(not game.reach.grip.has("who"), "gone, he cannot")
	game.ui.hud.queue_redraw()
	await tap("fire")
	await tap("takedown")
	g = await ring(1.8)
	key("aim")
	await seconds(0.1)
	await tap("fire")
	await seconds(0.3)
	check(game.fight.locked and game.fight.last == g, "one is locked on and hit")
	game.marked[g] = true
	game.watch.guards.erase(g)
	game.ways.forget(g)
	g.free()
	await seconds(0.3)
	await tap("fire")
	await tap("takedown")
	await seconds(0.3)
	key("aim", false)
	game.ui.hud.queue_redraw()
	await seconds(0.2)
	check(not game.fight.locked and not game.fight.on() and game.marked.is_empty(), "gone, the fight is over")


func _spoils() -> void:
	part("What a body has on it")
	var kinds := {}
	for bow: bool in [false, true]:
		await fresh(10.0)
		await empty_streets()
		await put(YARD, PI * 0.5)
		var g := one_guard(YARD + Vector3(-1.2, 0, 0), 0.0, bow)
		game.disguise.described["watchman"] = 1e9
		game.knocked(g, Vector3.ZERO)
		await seconds(1.3)
		game.reach.look()
		check(use_named("Search the body"), "he can be searched")
		await seconds(1.8)
		check(game.Spoils.of(g).is_empty() and game.notices.any(func(n: Dictionary) -> bool: return n.text.begins_with("Took:")), "and all that he had is taken, and said", game.notices)
		kinds.merge(game.state.bag, true)
		check(game.page == "" and "watchman" in game.state.clothes and game.has_hand("crossbow" if bow else "spear") and not game.disguise.described.has("watchman"), "all of it can be taken")
	check(kinds.bolt >= 5, "bolts with the crossbow", kinds)
	game.state.worn = "watchman"
	game.disguise.describe("watchman", game.state.elapsed)
	check(not game.disguise.described.has("watchman"), "one guard's uniform is like another")
	var g: Node3D = await ring(2.6)
	game.state.bag.merge({"spear": 1, "sword": 1}, true)
	g.staggered = 60.0
	for id: String in ["spear", "sword"]:
		if not g.up(): g = await ring(2.6)
		game.state.bag.merge({"spear": 1, "sword": 1}, true)
		g.staggered = 60.0
		game.equip(id)
		await seconds(0.3)
		check(game.in_hand() == id and game.player.person._prop == id, "the %s is taken in the hands" % id, game.in_hand())
		var blows := 0
		while g.up() and blows < 6:
			await tap("fire")
			await seconds(0.8)
			blows += 1
		check(g.life == g.Life.DEAD and blows <= 3, "and kills in %d" % blows)


func _bow() -> void:
	part("The crossbow and the thrown knife")
	var g: Node3D = await ring(22.0, false)
	var p: Node3D = game.player
	game.state.bag.merge({"crossbow": 1, "bolt": 4}, true)
	game.state.missions.act = 2
	game.equip("crossbow")
	check(game.in_hand()!="crossbow", "finding a crossbow does not teach its use")
	game.state.missions.done.append("butts")
	game.equip("crossbow")
	check(game.in_hand() == "crossbow", "Wu Qing's lesson unlocks the found crossbow")
	await seconds(0.2)
	await tap("reload")
	await seconds(2.8)
	check(game.state.wound, "it is wound")
	key("aim")
	await seconds(0.6)
	check(p.drawn and game.view.fov < 45.0, "right mouse brings it to the shoulder", game.view.fov)
	for i in 30:
		var d: Vector3 = g.global_position + Vector3(0, 1.2, 0) - game.view.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await physics_frame
	await tap("fire")
	await seconds(1.2)
	check(g.life == g.Life.DEAD and game.state.bag.bolt == 3, "one who suspects nothing dies of it at 22 m", [g.life, game.state.bag.bolt])
	key("aim", false)
	g = await ring(9.0, false)
	p = game.player
	game.equip("knife")
	await seconds(0.3)
	for i in 30:
		var d: Vector3 = g.global_position + Vector3(0, 1.25, 0) - game.view.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await physics_frame
	await tap("throw")
	await seconds(1.2)
	check(g.life == g.Life.DEAD and not game.has_hand("knife"), "a thrown knife too, and it is gone", g.life)
	await put(g.global_position + Vector3(0.8, 0, 0))
	game.reach.look()
	check(game.bow.offers(p.global_position).size() == 1, "until it is picked up")
	game.bow.offers(p.global_position)[0].act.call()
	check(game.has_hand("knife"), "again")
	game.equip("knife")
	p.pitch = 1.2
	await seconds(0.2)
	await tap("throw")
	await seconds(4.0)
	check(game.has_hand("knife") or game.bow.drops.size() == 1, "one thrown at the sky is not lost for good")
	# The world stands still and runs slow only for a moment, on a real clock.
	game.testing = false
	game.stop_short(0.05)
	var held: float = Engine.time_scale
	game.hold_breath(true)
	await create_timer(0.4, true, false, true).timeout
	var after: float = Engine.time_scale
	game.hold_breath(true)
	var slow: float = Engine.time_scale
	await create_timer(1.0, true, false, true).timeout
	game.testing = true
	check(held < 0.1 and slow < 0.5 and Engine.time_scale == 1.0, "time stops for a blow, slows for the last one, and goes on", [held, after, slow, Engine.time_scale])


func _silent() -> void:
	part("From behind")
	for kill: bool in [false, true]:
		var g: Node3D = await ring(1.6, false)
		var p: Node3D = game.player
		# His post faces the player: he is turning round as the key goes down.
		g.rotation.y = PI * 0.5
		var other := one_guard(YARD + Vector3(-5.0, 0, 1.5), PI * 0.5)
		await seconds(0.1)
		game.reach.look()
		await tap("takedown")
		await seconds(0.4)
		await tap("kill" if kill else "fire")
		await seconds(1.9)
		check(g.life == (g.Life.DEAD if kill else g.Life.OUT), "with Q he dies" if kill else "with the left button he sleeps", g.life)
		check(game.reach.next == other, "and the next one can be reached at once", game.reach.next)
		await tap("takedown")
		await seconds(1.2)
		check(not other.up(), "in one rush", [other.life, p.global_position.distance_to(other.global_position), p.doing, game.reach.next])
	# Without a knife there is his neck.
	var g: Node3D = await ring(1.4, false)
	game.state.facts.erase("has.knife")
	g.rotation.y = PI * 0.5
	await seconds(0.1)
	game.reach.look()
	await tap("takedown")
	await seconds(0.4)
	await tap("kill")
	await seconds(1.2)
	check(g.life == g.Life.DEAD, "with bare hands too")
	# From in front he may throw the arm off.
	var held := 0
	var off := 0
	for i in 12:
		g = await ring(1.5)
		game.player.puppet = false
		g._reload = 9.0
		await tap("takedown")
		await seconds(0.45)
		if game.player.holding == g: held += 1
		elif g.up() and game.player.doing == "": off += 1
	check(held > 1 and off > 1 and held + off == 12, "in front of him it goes well sometimes", [held, off])
	g = await ring(1.5)
	g.staggered = 3.0
	await tap("takedown")
	await seconds(0.4)
	check(game.player.holding == g, "and always while he reels")
	# Into a wall with him.
	var wall := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 4, 6)
	c.shape = box
	wall.add_child(c)
	game.add_child(wall)
	var p: Node3D = game.player
	wall.global_position = p.global_position + p.forward() * 5.0 + Vector3(0, 2, 0)
	await seconds(0.2)
	await tap("takedown")
	await seconds(0.7)
	check(p.holding == null and g.life == g.Life.OUT, "thrown against a wall he stays down", g.life)
	wall.free()
	# Alive into a barrel, and nobody the wiser.
	var barrels: Array = game.marks.of("barrel").filter(func(m: Dictionary) -> bool: return m.at.y < 1.0 and game.zones.at(m.at, 10.0).rank == 0)
	check(barrels.size() > 5, "there are barrels", barrels.size())
	await fresh(10.0)
	await empty_streets()
	var at: Vector3 = game.ways.nearest(barrels[0].at + Vector3(1.2, 0, 0))
	await put(at)
	p = game.player
	g = one_guard(at + Vector3(0, 0, -0.9), 0.0)
	await seconds(0.1)
	game.reach.grab.hold(g)
	await seconds(0.2)
	game.reach.look()
	check(game.reach.use.get("label", "").begins_with("Stuff him into"), "he can be put into one", game.reach.use.get("label"))
	game.reach.use.act.call()
	await seconds(1.3)
	check(g.life == g.Life.OUT and game.bodies.row_of(g).hidden and game.watch.heat().level == 0, "alive, and nobody looks for him")
	game.bodies.row_of(g).wakes = game.state.elapsed - 1000.0
	game.bodies.tick()
	check(g.up() and g.visible, "much later he climbs out")


func _falls() -> void:
	part("Bodies")
	var bad: Array = []
	for i in 6:
		await fresh(10.0)
		await empty_streets()
		await put(YARD, PI * 0.5)
		var g := one_guard(YARD + Vector3(-4, 0, 0), randf() * TAU)
		await seconds(0.3)
		var way := Vector3(-1, 0, randf_range(-1, 1)).normalized()
		game.killed(g, way * [0.9, 1.6, 2.4, 2.4, 5.0, 5.0][i], "shot")
		check(g.person._tumble != null, "a force throws him") if i == 0 else null
		await seconds(4.5)
		var b: Skeleton3D = g.person._bones
		var low := INF
		var high := -INF
		for n: String in ["Head", "Pelvis", "L Foot", "R Foot", "L Hand", "R Hand"]:
			var y: float = (g.person._world() * b.get_bone_global_pose(b.find_bone(n)).origin).y - g.global_position.y
			low = minf(low, y)
			high = maxf(high, y)
		if g.person._tumble != null: bad.append("never still")
		if not is_finite(low) or low < -0.25 or high > 0.75: bad.append([low, high])
		if g.global_position.distance_to(YARD) > 14.0 or absf(g.global_position.y) > 0.4: bad.append(g.global_position)
	check(bad.is_empty(), "and he comes to rest on the ground, where the game says that he is", bad)


func _caught() -> void:
	part("Beaten, and what then")
	await fresh(10.0)
	await empty_streets()
	await put(YARD)
	game.state.facts.merge({"has.knife": true, "has.glass": true}, true)
	game.state.missions.told = 2
	game.missions.begin("teahouse")
	game.state.bag.merge({"sword": 1}, true)
	game.equip("sword")
	await seconds(0.6)
	game.player.hurt(500.0, Vector3.ZERO)
	await until(func() -> bool: return not game.player.gone, 10.0)
	await seconds(1.0)
	while game.page != "":
		if game.page == "scene": game.cinema.finish()
		elif game.page == "tale": game.turn_tale()
		else: game.open("")
		await seconds(0.1)
	await seconds(0.6)
	check(game.missions.followed().get("id", "") == "taken_back", "getting it back is the mission at hand", game.missions.followed().get("id"))
	check(game.has_hand("knife") and game.state.know("has.glass"), "he keeps the knife and the binoculars")
	check(game.in_hand() == "" and not game.has_hand("sword") and game.state.evidence.items.get("sword") == 1, "and not the sword that was in his hand", game.in_hand())
	game.wait_until(7.0, true)
	check(game.disguise.described.is_empty(), "a night's sleep, and no clothes are looked for")
	var to: Dictionary = game.guide.target()
	check(not to.is_empty() and to.at.distance_to(game.state.evidence.at) < 1.0, "the marker leads to the chest")
	check(not "[" in game.missions.said(game.missions.step_of("taken_back").text), "which is named", game.missions.said(game.missions.step_of("taken_back").text))
	await put(game.ways.nearest(game.state.evidence.at))
	await seconds(0.6)
	check(game.missions.step_of("taken_back").get("id", "") == "chest", "there, it says what to do next", game.missions.step_of("taken_back"))
	# The two guns can be taken, and never be lost.
	game.watch.recover()
	check(game.rifle.have("pistol") and game.rifle.have("rifle") and game.rifle.arms.pistol.gun.count() == 15 and game.rifle.arms.rifle.gun.count() == 5, "both guns come back, and loaded", [game.rifle.arms.pistol.gun.count(), game.rifle.arms.rifle.gun.count()])
	game.state.facts.erase("has.pistol")
	game.rifle.never_lost()
	check(game.rifle.have("pistol") and game.state.bag.pistol >= 30, "and one that is missing from a save is put back")
	# Caught again on the way out: that is not getting away.
	game.missions.look()
	check(game.missions.step_of("taken_back").get("id", "") == "out", "then to get away", game.missions.step_of("taken_back").get("id"))
	game.guide.cards.clear()
	game._captured()
	await seconds(5.0)
	check(game.missions.doing("taken_back") and game.missions.step_of("taken_back").id in ["go", "chest"] and not game.guide.cards.any(func(c: Dictionary) -> bool: return c.kind == "done"), "caught on the way out, it has to be done again, and nothing is called complete", [game.missions.step_of("taken_back").get("id"), game.guide.cards, game.state.evidence.is_empty()])
	game.tales.clear()
	if game.page != "": game.cinema.finish()
	game.open("")
	await put(game.ways.nearest(game.state.evidence.at))
	await seconds(0.6)
	game.watch.recover()
	await until(func() -> bool: return not game.missions.doing("taken_back"), 5.0)
	check(game.rifle.have("rifle") and game.missions.followed().get("id", "") == "teahouse", "done, the one before is taken up again", game.missions.followed().get("id"))
	game.state.missions.at = {"names": 0, "only_door": 0}
	game.state.later = [[game.state.day * 24.0 + game.state.hour + 30.0, "fate qiao taken"]]
	check(game.missions.clock("names")[0][0] == "Time left: 1 d 6 h", "a mission that runs out says when", game.missions.clock("names"))
	game.state.hour = 14.0
	check("in 19 h" in game.missions.clock("only_door")[0][0], "and one for certain hours, in how long", game.missions.clock("only_door"))
	game.open("map")
	game.ui.book.leaf = 1
	var ids: Array = game.ui.book._journal().map(func(r: Dictionary) -> String: return r.id)
	game.ui.book.at = ids.find("only_door")
	game.ui.book.choose()
	check(game.missions.followed().id == "only_door", "any can be picked from the list", ids)
	game.open("")


## The key that lifted a body was the key of the fight.
func _one_key() -> void:
	part("Bodies and fighting do not share a key")
	var g: Node3D = await ring(1.4)
	var p: Node3D = game.player
	var dead := one_guard(YARD + Vector3(0.4, 0, 0.7), 0.0)
	game.killed(dead, Vector3.ZERO, "knife")
	await seconds(0.5)
	game.reach.look()
	check(not "body" in game.reach.use.get("label", "") and not game.reach.grip.has("act"), "with an enemy near no body is offered", [game.reach.use.get("label"), game.reach.grip])
	g.staggered = 0.0
	await tap("takedown")
	await seconds(0.5)
	check(p.carrying == null, "F over a body is about the man, not the body", p.doing)
	g = await ring(1.4)
	p = game.player
	dead = one_guard(YARD + Vector3(0.4, 0, 0.7), 0.0)
	game.killed(dead, Vector3.ZERO, "knife")
	await tap("kill")
	await seconds(0.6)
	check(g.grit < g.full_grit() or not g.up(), "Q cuts him", g.grit)
	game.knocked(g, Vector3.ZERO)
	await seconds(5.0)
	await put(dead.global_position + Vector3(0.5, 0, 0))
	game.reach.look()
	check(game.reach.use.get("label", "") == "Search the body" and game.reach.use.hold[0] == "Carry the body", "when it is over, both are there", game.reach.use.get("label"))
	await tap("use")
	await seconds(1.2)
	await seconds(0.6)
	check(game.bodies.row_of(dead).stripped, "a tap searches")
	await put(dead.global_position + Vector3(0.5, 0, 0))
	game.reach.look()
	key("use")
	await seconds(0.5)
	key("use", false)
	await seconds(1.2)
	check(p.carrying != null and game.page == "", "held down it carries", [p.doing, game.page])
	var next := one_guard(p.global_position + p.forward() * 1.6, p.yaw + PI)
	next.spot()
	await tap("fire")
	check(p.carrying == null, "to strike he lets it fall")
	next.busy = 0.0


func _by_arrows() -> void:
	part("Arrow keys")
	await fresh(10.0)
	await empty_streets()
	await put(YARD, 0.0)
	var p: Node3D = game.player
	p.puppet = false
	for row: Array in [["look_right", -1.0, 0.0], ["look_left", 1.0, 0.0], ["look_up", 0.0, 1.0], ["look_down", 0.0, -1.0]]:
		p.yaw = 0.0
		p.pitch = 0.0
		key(row[0])
		await seconds(0.5)
		key(row[0], false)
		await seconds(0.1)
		check(signf(snappedf(p.yaw, 0.05)) == row[1] and signf(snappedf(p.pitch, 0.05)) == row[2] and absf(p.yaw) + absf(p.pitch) > 0.25, "%s turns the view" % row[0], [p.yaw, p.pitch])
	check(p.global_position.distance_to(YARD) < 0.3, "and he stays where he is")


func _trouble() -> void:
	part("How much trouble he is in")
	await fresh(10.0)
	await empty_streets()
	await put(YARD)
	var p: Node3D = game.player
	var d: RefCounted = game.disguise
	p.puppet = false
	game.state.facts.merge({"has.knife": true, "has.rifle": true}, true)
	game.state.worn = "townsman"
	d.described.clear()
	game._weigh()
	check(d.verdict() == 0 and game.watch.heat().level == 0, "a farmer in the street: none", [d.verdict(), d.reasons, game.watch.heat()])
	game.equip("rifle")
	game._weigh()
	check(d.verdict() == 3 and "in hand" in d.reasons[0][1] and "slot1" in d.reasons[0][2], "a gun out: they would attack, though nobody is there", d.reasons)
	game.equip("")
	game.state.worn = "field"
	game._weigh()
	check(d.verdict() == 2, "army uniform: they would stop him", [d.verdict(), d.reasons])
	game.state.worn = "townsman"
	var g := one_guard(YARD + Vector3(-9, 0, 0), -PI * 0.5)
	await seconds(0.2)
	g.search_at(YARD, 20.0)
	check(game.watch.heat().level == 1, "one who looks for him: one star", game.watch.heat())
	g.spot()
	g.seen = true
	var h: Dictionary = game.watch.heat()
	check(h.level == 2 and h.seen, "one who hunts him: two", h)
	g.seen = false
	g.known_at = game.state.elapsed - 3.0
	h = game.watch.heat()
	check(h.level == 2 and not h.seen and h.left > 10.0 and h.left < h.most, "out of sight they say how long", h)
	game.watch.wards[game.ward] = 50.0
	check(game.watch.heat().level == 4, "with the drum, four")
	game.watch.city = 50.0
	check(game.watch.heat().level == 5, "the whole city, five")
	game.watch.city = 0.0
	game.watch.wards.clear()

	part("The stars go out one by one")
	# Nobody sees him and nobody comes near: only the clock runs.
	var w: Node3D = game.watch
	await empty_streets()
	w.count_eyes()
	w.wards[game.ward] = 40.0
	await seconds(0.05)
	var seen: Array = []
	var bars: Array = []
	var took := 0.0
	while w.heat().level > 0 and took < 60.0:
		var now: Dictionary = w.heat()
		if seen.is_empty() or seen[-1] != now.level: seen.append(now.level)
		bars.append(now.left / now.most)
		await seconds(0.5)
		took += 0.5
	check(seen == [3, 2, 1], "three, two, one, as the bar runs out", seen)
	check(bars[0] > 0.95 and bars[-1] < 0.06, "one bar for all of them", [bars[0], bars[-1]])
	check(took > 17.0 and took < 24.0, "with nobody's eyes on him twice as fast: 40 s are over in 20", took)
	p.hide_in(game.marks.of("hide")[0].at)
	await seconds(1.0)
	w.wards[game.ward] = 40.0
	await seconds(3.0)
	check(p.hidden and w.cooling() == w.HIDDEN and absf(40.0 - w.wards.get(game.ward, 0.0) - 9.0) < 0.8, "in the hay three times", [p.hidden, w.cooling(), w.wards])
	g = one_guard(p.global_position + Vector3(20, 0, 0), 0.0)
	await seconds(0.2)
	g.known_at = game.state.elapsed - 5.0
	g.known = p.global_position + Vector3(30, 0, 0)
	g.turn_to(g.Mind.HUNT)
	game._unhandled_input(_press("wait"))
	check(game.page == "wait", "hidden, Z works even now", [game.page, w.cooling()])
	var rows: Array = game.ui.page.pages.rows("wait")
	check(not rows.is_empty() and rows[0].label.begins_with("Wait until they stop") and not rows[0].get("off", false), "and first of all until they give up", rows.slice(0, 1))
	if not rows.is_empty(): rows[0].act.call()
	check(w.heat().level == 0 and w.calm() and game.page == "", "which they then have", w.heat())
	p.stop_doing()


func _press(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


## A save from before there were crossbows.
func _older() -> void:
	part("An older save")
	await fresh(10.0)
	game.state.health = 100.0
	game.save("1")
	var data: Dictionary = game.Saves.read("1")
	data.version = 3
	for item: String in ["spear", "sword", "crossbow", "bolt"]: data.state.bag.erase(item)
	game.begin(game.Saves.bring_up(data, game.State.VERSION))
	game.open("")
	check(game.state.health == game.State.FULL, "who was whole is whole", game.state.health)
	check(game.state.bag.get("bolt", -1) == 0, "what it did not know of is there, and none of it", game.state.bag)
	game.state.give("crossbow", 1)
	game.equip("crossbow")
	await seconds(0.3)
	check(game.in_hand() == "crossbow", "a crossbow without bolts can be held")
	game.watch.taken("beaten")
	game.notices.clear()
	await tap("slot6")
	check(not game.notices.is_empty() and "Locked up" in game.notices[0].text, "and when it is taken, he is told where it is", game.notices)


## What was wrong with it on the screen: one stood before the other, chest to
## chest, struck past him, and "Kill" came and went.
func _picture() -> void:
	part("What a fight looks like")
	for from: float in [PI * 0.5, 0.0]:
		var g: Node3D = await ring(2.4)
		var p: Node3D = game.player
		p.yaw = from
		var close := 9.0
		var wrong := 0.0
		var offered := 0
		var open := 0.0
		var n := 0
		for i in 90:
			g.grit = 100.0
			g.staggered = 0.0
			game.state.health = game.State.FULL
			if i % 9 == 2: await tap("fire")
			else: await seconds(0.05)
			if game.reach.grip.has("who"): offered += 1
			if i < 30: continue
			var to: Vector3 = g.global_position - p.global_position
			close = minf(close, to.length())
			wrong = maxf(wrong, absf(wrapf(p.person.global_rotation.y - atan2(-to.x, -to.z), -PI, PI)))
			var eye: Vector3 = game.view.global_position
			var a: Vector3 = (g.eye() - eye) * Vector3(1, 0, 1)
			var b: Vector3 = (p.eye() - eye) * Vector3(1, 0, 1)
			open += rad_to_deg(a.angle_to(b))
			n += 1
		check(close > 0.8, "nobody stands in the other's chest", close)
		check(rad_to_deg(wrong) < 25.0, "every blow goes towards him", rad_to_deg(wrong))
		check(offered == 0, "a man who fights is not offered for a kill now and then", offered)
		check(open / n > 9.0, "and both can be seen", open / n)


## The freeflow of Arkham and the balance of Sifu.
func _freeflow() -> void:
	part("One key, one thing")
	var g: Node3D = await ring(1.5)
	var p: Node3D = game.player
	p.puppet = false
	g.grit = 1e6
	for n: Dictionary in game.fight.moves: game.state.facts["move." + n.id] = true
	var odd: Array = []
	for i in 24:
		g.striking = -1.0
		g._reload = 9.0
		await tap("fire" if i % 2 == 0 else "reload")
		await seconds(0.17)
		if p.holding or p.doing != "" or not g.up(): odd.append([i, p.doing, g.up()])
	check(odd.is_empty() and g.up(), "hammering left mouse and R only ever hits, however he reels", odd)

	part("From man to man")
	g = await ring(1.5)
	p = game.player
	p.puppet = false
	var f: Node = game.fight
	var far := one_guard(YARD + Vector3(5.2, 0, 0), PI * 0.5)
	far.spot()
	for o: Node3D in [g, far]:
		o.grit = 1e6
		o._reload = 30.0
	p.yaw = 0.0
	f.flow = 0
	var out := func(at: Vector3) -> Vector2:
		var d: Vector3 = (at - p.global_position).normalized()
		return Vector2(d.x, d.z).rotated(p.yaw)
	p.puppet = true
	await seconds(0.2)
	p.wish = out.call(far.global_position)
	check(f.pick(4.1) != far, "at first he is out of reach")
	f.flow = 3
	f.flow_at = game.state.elapsed
	check(f.pick(1.5 + f.LEAP) == far, "from the third hit on he goes to whom he points at", f.pick(7.5))
	p.wish = out.call(far.global_position)
	f.strike()
	await seconds(0.7)
	check(p.global_position.distance_to(far.global_position) < 1.9 and p.global_position.distance_to(far.global_position) > 0.7 and f.last == far and f.flow == 4, "over five metres, and hits", [p.global_position.distance_to(far.global_position), f.flow])
	p.wish = Vector2.ZERO

	part("On the beat, and in the air")
	g = await ring(1.4)
	p = game.player
	f = game.fight
	g.grit = 1e6
	g._reload = 30.0
	for i in 3:
		f.strike()
		await until(func() -> bool: return not f.busy() and f._wait <= 0.0, 1.5)
		await seconds(0.03)
	check(f.flow == 4, "the third press on the beat counts double", f.flow)
	f.strike()
	f.strike()
	f.strike()
	await seconds(1.0)
	check(f.flow == 6 or f.flow == 7, "hammering does not", f.flow)
	f.flow = 5
	f.flow_at = game.state.elapsed
	g.jump_to(YARD + Vector3(0, 0, -4.4))
	f._whom = null
	f._blow = ["jab", 0.0, 0.2, 10.0, 1.0]
	f._land()
	f._blow = []
	check(f.flow == 0, "a hit in the empty air ends the string", f.flow)

	part("Defending")
	g = await ring(1.6)
	var h := one_guard(YARD + Vector3(1.3, 0, 0.3), PI * 0.5)
	h.spot()
	await seconds(0.2)
	p = game.player
	f = game.fight
	for o: Node3D in [g, h]:
		o.red = false
		o.ranged = false
		o.striking = 0.4
		o.grit = 90.0
	await tap("counter")
	check(g.striking < 0.0 and h.striking < 0.0 and f.flow == 2 and p.stamina > 0.95, "one press turns two blows", [g.striking, h.striking, f.flow])
	check(g.staggered <= 0.0 and g.sway > 0.4, "early, it only shakes their balance", [g.staggered, g.sway])
	await seconds(0.8)
	g.staggered = 0.0
	g.sway = 0.0
	g.busy = 0.0
	h.global_position.y -= 60.0
	g.red = true
	g.striking = 0.3
	var health: float = game.state.health
	await tap("jump")
	await seconds(0.6)
	check(g.staggered <= 0.0 and game.state.health == health, "a red blow is not turned, but it can be stepped out of", [g.staggered, game.state.health, health])
	g = await ring(1.6)
	p = game.player
	f = game.fight
	g._reload = 30.0
	p.puppet = true
	p.wish = Vector2((g.global_position - p.global_position).normalized().x, (g.global_position - p.global_position).normalized().z).rotated(p.yaw)
	f.dodge()
	await seconds(0.45)
	p.wish = Vector2.ZERO
	game.reach.look()
	check((p.global_position - g.global_position).dot(g.forward()) < 0.0 and game.reach.grip.has("who"), "towards a man he goes past him, and can take hold of him from behind", [(p.global_position - g.global_position).dot(g.forward()), game.reach.grip])

	part("Balance")
	g = await ring(1.6)
	p = game.player
	f = game.fight
	key("aim")
	await seconds(0.1)
	var through: Array = []
	for i in 3: through.append(f.takes(g.global_position))
	check(through[0] == 0.2 and through[1] == 0.2 and through[2] > 0.5, "hands held up give way at the third blow", through)
	key("aim", false)
	g = await ring(1.4)
	f = game.fight
	g._reload = 30.0
	g.grit = 1e6
	f.flow = 0
	f.charge = 0
	var blows := 0
	# Isolate each kick beyond the string window, before sway starts to decay.
	while g.staggered <= 0.0 and blows < 8:
		f.strike(true)
		await seconds(f.STRING + 0.15)
		blows += 1
	check(g.staggered > 2.0 and g.sway == 0.0 and blows in range(3, 9), "blows alone wear his balance down", blows)

	part("Eight hits")
	g = await ring(1.5)
	f = game.fight
	p = game.player
	g._reload = 30.0
	f.charge = f.FULL
	f.flow = 8
	f.flow_at = game.state.elapsed
	game.state.health = 60.0
	check(f.open() == g, "then E ends it with anybody")
	await tap("use")
	await seconds(0.9)
	check(not g.up() and f.charge < f.FULL and game.state.health > 65.0, "once, and it does him good", [g.up(), f.charge, game.state.health])

	part("Hip Throw solo drill")
	await fresh(10.0)
	await empty_streets()
	await put(YARD)
	game.state.bag.coin = 20
	game.state.facts.erase("move.throw")
	game.fight.practise("throw")
	check(game.fight.drill.get("id", "") == "throw" and game.fight.drill.left == 3, "Master Hong starts the Hip Throw drill", game.fight.drill)
	for i in 3:
		game.fight.strike(true)
		await seconds(0.35)
		game.fight.strike(false)
		await seconds(1.0)
	check(game.fight.drill.is_empty() and game.state.know("move.throw"), "Hip Throw drill completes solo in three H->L reps", [game.fight.drill, game.state.know("move.throw")])


## One long weapon in the hand and a staggered man on open ground.
func _before_steel(arm: String, far := 2.2) -> Node3D:
	var g := await ring(far)
	game.state.bag.merge({"sword": 1, "spear": 1}, true)
	game.equip(arm)
	g.staggered = 60.0
	await seconds(0.3)
	return g


## A slab for the test to stand under or beside.
func _slab(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	game.add_child(body)
	body.global_position = at
	return body


func _steel_endings() -> void:
	part("Sword and spear finishers")
	var f: Node = game.fight
	var book: GDScript = f.Book
	for arm: String in ["sword", "spear"]:
		var seen := []
		f.last_finish = ""
		for turn in 4:
			var g := await _before_steel(arm)
			f = game.fight
			if turn > 0: f.last_finish = seen[-1]
			check(game.ui.hud._ending(g) == arm.capitalize() + " finish", "the prompt names the %s" % arm, game.ui.hud._ending(g))
			var start: float = game.player.global_position.y
			var life: float = game.state.health
			f.finish(g, true)
			var form: String = f.form
			seen.append(form)
			var top := 0.0
			var low := 9.0
			var safe := true
			while f._lands > 0.0 and not f._blow.is_empty():
				await physics_frame
				top = maxf(top, game.player.person.limb("Pelvis").y - start)
				low = minf(low, game.player.person._flow.contact("R Hand").y - start)
				safe = safe and f.safe()
			check(form in book.ARMED[arm] and not g.up(), "%s lands and ends it" % form, [form, g.up()])
			check(safe and game.state.health >= life, "%s cannot be broken into" % form)
			var jump: bool = form in book.LEAP
			check(top > 1.5 if jump else top < 1.1, "%s %s the ground" % [form, "leaves" if jump else "keeps to"], top)
			# The steel stays above the paving and he comes down on his feet.
			for i in 70:
				await physics_frame
				if f.form == form: low = minf(low, game.player.person._flow.contact("R Hand").y - start)
			check(low > -0.06, "%s keeps the point out of the paving" % form, low)
			check(absf(game.player.global_position.y - start) < 0.1 and not f.busy(), "%s ends on the ground, ready again" % form, game.player.global_position.y - start)
		check(seen[0] != seen[1] and seen[1] != seen[2] and seen[0] != seen[2] and seen[3] == seen[0], "three %s finishers take turns" % arm, seen)
	# Too close and across the street.
	for arm: String in ["sword", "spear"]:
		for far: float in [1.2, 3.2]:
			for last: String in book.ARMED[arm]:
				var g := await _before_steel(arm, far)
				game.fight.last_finish = last
				game.fight.finish(g, true)
				var form: String = game.fight.form
				await seconds(1.3)
				check(form != last and form in book.ARMED[arm] and not g.up(), "%s reaches from %.1f m" % [form, far], [last, g.up()])
	# A beam overhead takes the leaps away, a passage all of them.
	for arm: String in ["sword", "spear"]:
		for last: String in book.ARMED[arm]:
			var g := await _before_steel(arm)
			var beam := _slab(Vector3(9, 0.2, 9), YARD + Vector3(-1, 3.2, 0))
			await physics_frame
			await physics_frame
			game.fight.last_finish = last
			game.fight.finish(g, true)
			var form: String = game.fight.form
			var top := 0.0
			for i in 80:
				await physics_frame
				top = maxf(top, game.player.person.limb("Head").y)
				if game.player.wields == arm and game.fight.form == form: top = maxf(top, game.player.person._flow.contact("R Hand").y)
			check(not form in book.LEAP and not g.up(), "no leap under a beam: %s after %s" % [form, last], [form, g.up()])
			check(top < YARD.y + 3.1, "%s stays clear of the beam" % form, top)
			beam.free()
		var g := await _before_steel(arm)
		var walls := [_slab(Vector3(9, 4, 0.2), YARD + Vector3(-1, 2, 0.62)), _slab(Vector3(9, 4, 0.2), YARD + Vector3(-1, 2, -0.62)), _slab(Vector3(9, 0.2, 9), YARD + Vector3(-1, 2.3, 0))]
		await physics_frame
		await physics_frame
		game.fight.finish(g, true)
		var plain: String = game.fight.form
		await seconds(1.4)
		check(not book.is_armed(plain) and not g.up(), "in a low passage the %s ends it with a plain blow" % arm, [plain, g.up()])
		for wall: Node in walls: wall.free()
	# A pass by the shoulder stops for a wall behind him.
	var back := await _before_steel("sword")
	check(game.fight.room_for("swallow_cut", back), "open ground has room to run past him")
	var stop := _slab(Vector3(0.2, 4, 9), YARD + Vector3(-3.3, 2, 0))
	await physics_frame
	await physics_frame
	check(not game.fight.room_for("swallow_cut", back), "a wall behind him does not")
	stop.free()
	# The knife keeps its own words.
	back = await _before_steel("sword")
	game.equip("knife")
	check(game.ui.hud._ending(back) == "Kill him", "the knife still says what it does", game.ui.hud._ending(back))
