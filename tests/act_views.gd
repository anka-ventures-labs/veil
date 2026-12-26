extends "res://tests/guide_views.gd"
## Draws what an Act shows on the screen: its title, the search for its boss and
## the ways to deal with him, the fight, the cards, and the journal.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/act_views.gd -- OUT world Low [title farm fight end book]

func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_names = Array(args.slice(1)).filter(func(a: String) -> bool: return a not in ["world", "Low", "big"])
	RenderingServer.render_loop_enabled = false
	_screen = SubViewport.new()
	_screen.size = Vector2i(1280, 720)
	_screen.size_2d_override = Vector2i(1440, 810)
	_screen.size_2d_override_stretch = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_screen)
	game = load("res://main.tscn").instantiate()
	game.greybox = not "world" in args
	game.testing = true
	_screen.add_child(game)
	if "Low" in args:
		game.settings.change("quality", "Low")
		game.settings.apply(_screen, game.world)
	if "big" in args: game.settings.change("text", 1.3)
	await seconds(0.1)
	if _on("title"):
		await fresh(10.0)
		for n in [1, 2]:
			game.tales.append("act_%d" % n)
			await seconds(1.5)
			game.ui.page._age = 3.0
			await shot("title_%d" % n)
			game.turn_tale()
	if _on("farm") or _on("fight"):
		await fresh(9.0)
		game.state.facts["has.glass"] = true
		game.state.missions = {"at": {"thunder": 1}, "done": ["warm_room", "two_of_you", "mountain_kept"], "act": 1, "told": 1, "followed": "thunder"}
		game.scenes.set_up("levy")
		await put(game.perch("farm_ledge").at)
		game.guide.cards.clear()
		await seconds(1.2)
	if _on("farm"):
		aim_at(game.scenes.actor("levy.captain").global_position + Vector3(0, 1.1, 0))
		await seconds(0.5)
		await shot("scout")
		game._raise_glass()
		for i in 20:
			aim_at(game.scenes.actor("levy.captain").global_position + Vector3(0, 1.1, 0))
			await physics_frame
		await shot("scout_glass")
		await seconds(1.0)
		game._lower_glass()
		game.scenes.looked_at(game.scenes.actor("levy.captain"))
		await seconds(1.0)
		await shot("stop")
		game.open("map")
		game.ui.book.leaf = 1
		game.ui.book.at = 0
		await shot("ways")
		game.open("")
	if _on("fight"):
		var c: Node3D = game.scenes.actor("levy.captain")
		await put(game.ways.nearest(c.global_position + Vector3(0, 0, 1.6)))
		c.spot()
		aim_at(c.global_position + Vector3(0, 1.2, 0))
		await seconds(0.4)
		for i in 2:
			game.fight.strike(true)
			await seconds(0.7)
		await shot("fight")
		for t: String in ["captain", "one", "two"]: game.knocked(game.scenes.actor("levy." + t), Vector3.FORWARD)
		await seconds(1.5)
		game.watch.forget_all()
		while not game.guide.cards.is_empty() and game.guide.cards[0].kind != "won": game.guide.cards.pop_front()
		await seconds(1.0)
		await shot("won")
	# The third Act: robbers on horses, and General Wu with his strength over him.
	if "border" in _names:
		land = "border"
		await fresh(10.0)
		game.state.facts.merge({"has.knife": true, "wu.challenged": true, "wu_duel.told": true, "raid.told": true}, true)
		game.state.missions = {"at": {"pay_caravan": 3}, "done": ["border_road", "last_well"], "act": 3, "told": 3, "followed": "pay_caravan"}
		game.scenes.set_up("raid")
		var s: Node3D = game.riding.add("war", 7)
		game.riding.adopt(s, "Sand")
		await put(game.ways.nearest(game.spot("caravan_stop", [2, 0, 9])))
		s.put(game.player.global_position + Vector3(0, 0, 1.4), -PI * 0.5)
		game.riding.mount(s)
		await seconds(3.4)
		game.guide.cards.clear()
		await shot("raid")
		await fresh(7.6)
		game.state.facts.merge({"has.knife": true, "wu.challenged": true, "wu_duel.told": true}, true)
		game.state.missions = {"at": {"nine_letters": 1}, "done": ["border_road", "last_well", "pay_caravan", "held_letters", "the_cells"], "act": 3, "told": 3, "followed": "nine_letters"}
		game.missions.choose("nine_letters", "duel")
		game.scenes.set_up("wu_duel")
		var w: Node3D = game.scenes.actor("wu_duel.wu")
		await put(game.ways.nearest(w.global_position + Vector3(0, 0, 1.7)))
		aim_at(w.global_position + Vector3(0, 1.2, 0))
		w.spot()
		for i in 3:
			game.fight.strike(i == 2)
			await seconds(0.45)
		game.guide.cards.clear()
		await shot("duel")
		await fresh(10.0)
		game.state.missions = {"at": {"nine_letters": 1, "hu_lessons": 0}, "done": ["border_road", "last_well", "pay_caravan", "held_letters", "the_cells"], "act": 3, "told": 3, "followed": "nine_letters"}
		game.state.facts["meng.told"] = true
		game.open("map")
		game.ui.book.leaf = 1
		await shot("wu_ways")
		game.open("")
		land = ""
	# The fourth: a runner on the roofs, three men in one robe, two swords, the ways.
	if "capital" in _names:
		land = "capital"
		var before := ["river_road", "green_flag", "roof_runner", "ears", "reader", "thunder_master", "curtain"]
		await fresh(9.0)
		await empty_streets()
		game.state.missions = {"at": {"roof_runner": 1}, "done": before.slice(0, 2), "act": 4, "told": 4, "followed": "roof_runner"}
		game.scenes.set_up("runner")
		await seconds(0.2)
		await put(Vector3(-184, 5.8, 137.1))
		aim_at(game.scenes.actor("runner.yan").global_position + Vector3(0, 0.9, 0))
		game._second()
		game.guide.cards.clear()
		await seconds(0.6)
		await shot("roofs")
		await fresh(20.5)
		await empty_streets()
		game.state.facts.merge({"has.knife": true, "seen.cao": true, "cao.called": true, "cao_stage.told": true, "move.twin": true}, true)
		game.state.missions = {"at": {"steward": 1}, "done": before, "act": 4, "told": 4, "followed": "steward"}
		game.missions.choose("steward", "stage")
		game.scenes.set_up("cao_stage")
		var c: Node3D = game.scenes.actor("cao_stage.cao")
		await put(game.ways.nearest(c.global_position + Vector3(0, 0, 1.7)))
		aim_at(c.global_position + Vector3(0, 1.2, 0))
		c.spot()
		game.guide.cards.clear()
		await seconds(0.5)
		await shot("three")
		c.grit = c.full_grit() * 0.7
		await seconds(1.1)
		await shot("smoke")
		await seconds(4.0)
		game.state.bag.sword = 2
		game.equip("sword")
		await seconds(1.0)
		aim_at(c.global_position + Vector3(0, 1.2, 0))
		game.fight._keys = "LL"
		game.fight._since = 0.0
		game.fight._go("H", false)
		await seconds(0.34)
		await shot("twin")
		await fresh(10.0)
		game.state.missions = {"at": {"steward": 1, "stage_part": 0}, "done": before, "act": 4, "told": 4, "followed": "steward"}
		game.open("map")
		game.ui.book.leaf = 1
		await shot("cao_ways")
		game.open("")
		land = ""
	if _on("end"):
		for row: Array in [[1, "levy.spared"], [1, "levy.left"], [2, ""]]:
			await fresh(10.0)
			game.state.bag.coin = 21
			for f: String in ["has.rifle", "has.pistol", "has.knife", "has.glass", "has.goggles", "has.vest", row[1]]: game.state.facts[f] = true
			game.state.bonds = {"lan": 2, "tian": 1}
			game.state.trust["Stone Ford"] = 2 if row[1] == "levy.spared" else -1
			var mains: Array = game.missions.rows.filter(func(r: Dictionary) -> bool: return not r.get("side", false) and int(r.act) <= row[0]).map(func(r: Dictionary) -> String: return r.id)
			game.state.missions = {"at": {"short_iron": 0}, "done": mains, "act": row[0], "told": row[0], "followed": ""}
			if row[0] == 2:
				game.state.missions.from = {2: {"bonds": {"lan": 2, "tian": 1}, "trust": {"Stone Ford": 2}, "coin": 12, "fame": 0, "has": ["has.rifle", "has.pistol", "has.knife", "has.glass", "has.goggles", "has.vest"]}}
				game.state.fates = {"jin": "exposed", "shen": "persuaded", "qiao": "warned"}
				game.state.bonds = {"lan": 5, "tian": 1, "su": 4, "vega": 2, "an": -1, "ma": 1, "hong": 1}
				game.state.trust.merge({"South Ward": 3, "Silk Market": 1, "Bell Temple": 2, "The Yamen": -1}, true)
				game.state.facts["camp.1"] = true
				game.state.facts["move.elbow"] = true
				game.state.legend.stage = 2
				game.state.missions.at = {"stamp": 0, "strings": 0, "measure": 0, "old_master": 1}
				game.state.missions.done.append_array(["camp", "haws", "short_iron"])
			game.tales.append("act_%d_closed" % row[0])
			await seconds(0.5)
			game.ui.page._age = 3.0
			await shot("end_%d%s" % [row[0], row[1].replace(".", "_")])
			game.turn_tale()
	if _on("book"):
		await fresh(10.0)
		game.state.facts["levy.spared"] = true
		game.state.missions = {"at": {"knot": 1, "stamp": 0, "strings": 0, "old_master": 0, "short_iron": 0}, "done": ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow", "teahouse", "second_column", "magistrate"], "act": 2, "told": 2, "followed": "knot"}
		game.state.fates["shen"] = "persuaded"
		game.open("map")
		game.ui.book.leaf = 1
		await shot("journal")
		game.ui.book.at = 10
		await shot("journal_down")
		game.ui.book.leaf = 3
		game.ui.book.at = 0
		await shot("targets")
		game.ui.book.leaf = 0
		await shot("map")
	quit()
