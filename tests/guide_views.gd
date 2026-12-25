extends "res://tests/scene_views.gd"
## Draws what guides the player: lessons, tracker, marker, small map, cards,
## the controls and the map.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/guide_views.gd -- OUT world Low [name ...]

var _screen: SubViewport
var _names: Array = []
var _dir := ""


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_names = Array(args.slice(1)).filter(func(a: String) -> bool: return a not in ["world", "Low"])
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
	await seconds(0.1)
	if _on("title"):
		await shot("title")
	if _on("farm"):
		await fresh(7.0)
		game.missions.begin("warm_room")
		await seconds(3.0)
		await shot("farm_start")
		game.story.apply(["fact zhou.met", "fact lesson.look", "fact lesson.walk", "fact lesson.marker"])
		var yard: Vector3 = game.spot("farm_yard", [0, 0, 6])
		await put(yard, 0.6)
		await seconds(10.0)
		await shot("farm_yard")
		game.player.yaw += PI
		await seconds(5.0)
		await shot("farm_behind")
	if _on("path"):
		await fresh(9.0)
		game.state.missions.at = {}
		game.missions.begin("mountain_kept")
		game.guide.cards.clear()
		await put(game.ways.nearest(game.spot("farm_yard", [0, 0, 4])))
		await seconds(1.5)
		for i in 26:
			var way: PackedVector3Array = game.guide.route
			var to: Vector3 = way[mini(2, way.size() - 1)]
			for k in range(1, way.size()):
				to = way[k]
				if Vector2(to.x - game.player.global_position.x, to.z - game.player.global_position.z).length() > 3.0: break
			game.player.yaw = atan2(-(to.x - game.player.global_position.x), -(to.z - game.player.global_position.z))
			game.player.wish = Vector2(0, -1)
			await seconds(0.5)
		game.player.wish = Vector2.ZERO
		await seconds(0.4)
		await shot("path")
	if _on("city"):
		await fresh(10.0)
		game.state.missions.act = 2
		game.state.missions.told = 2
		game.missions.begin("teahouse")
		await put(Vector3(38, 0, 1), PI * 0.5)
		await seconds(9.0)
		await shot("city")
		game.open("map")
		await shot("map")
		game.open("controls")
		await shot("controls")
		game.open("bag")
		await shot("bag")
		game.open("")
		game.state.health = 45.0
		game.equip("rifle")
		await seconds(1.0)
		await shot("armed")
		game._wheel(true)
		game.wheel_at = Vector2(60, 34)
		await shot("wheel")
		game._wheel(false)
	if _on("fight"):
		await fresh(10.0)
		await empty_streets()
		game.state.facts.merge({"has.knife": true, "has.glass": true, "has.goggles": true, "has.vest": true}, true)
		game.state.armor = 70.0
		game.state.health = 62.0
		game.state.bag.merge({"flash": 3, "smoke": 3, "medkit": 2, "ration": 3, "bun": 2, "pistol": 60, "rounds": 40}, true)
		await put(Vector3(38, 0, 1), PI * 0.5)
		var men: Array = []
		for i in 3:
			var g := one_guard(Vector3(36.2 - i * 0.5, 0, 1.0 + [0.0, -2.2, 2.0][i]), -PI * 0.5)
			g.meter = 1.0
			g._know(game.player.global_position)
			g.turn_to(g.Mind.HUNT)
			men.append(g)
		await seconds(0.5)
		game.fight.lock(true)
		await seconds(0.3)
		game.fight.strike()
		await seconds(0.55)
		game.fight.strike()
		await seconds(0.24)
		await shot("fight_punch")
		await seconds(0.5)
		game.fight.kick()
		await seconds(0.32)
		await shot("fight_kick")
		game.fight.lock(false)
		game.open("bag")
		game.ui.bag.leaf = 5
		await shot("health")
		game.ui.bag.leaf = 0
		await shot("bag_all")
		game.open("")
		for g: Node3D in men: if g.up(): game.knocked(g, Vector3.ZERO)
		var far := one_guard(Vector3(-20, 0, 1), -PI * 0.5)
		game._raise_glass()
		aim_at(far.global_position + Vector3(0, 1.2, 0))
		await seconds(0.4)
		await shot("binoculars")
		game._lower_glass()
		game.throwing._smoke(Vector3(27, 0, 1))
		await seconds(3.0)
		game.player.pitch = -0.05
		await shot("smoke")
	if _on("kill"):
		for kill: bool in [true, false]:
			await fresh(10.0)
			await empty_streets()
			game.state.facts.merge({"has.knife": true}, true)
			await put(Vector3(38, 0, 1), PI * 0.5)
			var g := one_guard(Vector3(36.6, 0, 1), PI * 0.5)
			g.staggered = 30.0
			await seconds(0.4)
			game.reach.look()
			if kill: game.equip("knife")
			game.reach.take(kill)
			for k in 3:
				await seconds([0.34, 0.34, 0.4][k])
				await shot("take_%s_%d" % ["knife" if kill else "arm", k])
	# A fight as it goes, ten pictures a second, by the real keys: what is pressed, and when.
	if _on("strip"):
		for row: Array in [["fists", "", {2: "fire", 5: "fire", 9: "fire", 13: "fire", 17: "fire", 21: "fire"}], ["knife", "knife", {5: "jump", 8: "fire", 12: "fire", 16: "fire"}]]:
			await fresh(10.0)
			await empty_streets()
			game.state.facts.merge({"has.knife": true, "has.vest": true}, true)
			for l: Dictionary in game.lessons.rows: game.state.facts["lesson." + l.id] = true
			game.guide.cards.clear()
			await put(Vector3(38, 0, 1), PI * 0.5)
			game.player.puppet = false
			if row[1] != "": game.equip(row[1])
			var g := one_guard(Vector3(35.2, 0, 1.2), -PI * 0.5)
			await seconds(0.3)
			g.spot()
			for i in 24:
				if row[2].has(i): await tap(row[2][i])
				await seconds(0.1)
				await shot("strip_%s_%02d" % [row[0], i])
			game.player.puppet = true
	if _on("trouble"):
		await fresh(10.0)
		await empty_streets()
		game.state.facts.merge({"has.knife": true, "has.vest": true, "has.rifle": true}, true)
		game.state.missions.told = 3
		game.state.missions.at = {"teahouse": 0, "camp": 0}
		game.state.missions.done = ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow"]
		game.state.missions.followed = "teahouse"
		game.guide.cards.clear()
		for l: Dictionary in game.lessons.rows: game.state.facts["lesson." + l.id] = true
		game.state.worn = "townsman"
		await put(Vector3(38, 0, 1), PI * 0.5)
		await seconds(1.5)
		await shot("trouble_none")
		game.equip("rifle")
		game.player.wish = Vector2.ZERO
		await seconds(0.4)
		await shot("trouble_gun")
		game.equip("")
		game.state.hour = 21.0
		game.state.clothes.append("watchman")
		game.disguise.describe("townsman", game.state.elapsed)
		game.player.crouch(true)
		await seconds(0.5)
		await shot("trouble_night")
		game.player.crouch(false)
		game.state.hour = 10.0
		var a := one_guard(Vector3(31, 0, 0.4), -PI * 0.5)
		var b := one_guard(Vector3(28, 0, 2.4), -PI * 0.5, true)
		await seconds(0.3)
		a.search_at(Vector3(38, 0, 1), 30.0)
		await seconds(0.1)
		await shot("trouble_one")
		game.equip("knife")
		a.spot()
		b.spot()
		game.watch.wards[game.ward] = 80.0
		await seconds(0.9)
		await shot("trouble_four")
		game.open("controls")
		await shot("controls")
		game.open("")
		game.watch.wards.clear()
		game.knocked(b, Vector3.ZERO)
		game.knocked(a, Vector3.ZERO)
		await put(a.global_position + Vector3(0.7, 0, 0), PI * 0.5)
		await seconds(5.0)
		game.reach.look()
		await shot("trouble_body")
		var c := one_guard(a.global_position + Vector3(-1.4, 0, 0.2), -PI * 0.5)
		c.spot()
		await seconds(0.5)
		game.reach.look()
		await shot("trouble_fight")
	if _on("loot"):
		await fresh(10.0)
		await empty_streets()
		game.state.facts.merge({"has.knife": true, "has.vest": true}, true)
		game.state.bag.merge({"sword": 1, "crossbow": 1, "bolt": 7, "flash": 3, "smoke": 2}, true)
		await put(Vector3(38, 0, 1), PI * 0.5)
		var g := one_guard(Vector3(35.6, 0, 0.6), 0.6)
		await seconds(0.4)
		game.killed(g, Vector3(-2.4, 0, -0.4), "shot")
		await seconds(0.45)
		await shot("shot_1")
		await seconds(3.0)
		await shot("shot_2")
		game.looting = g
		game.open("loot")
		game.ui.page.at = 2
		await shot("loot")
		game.open("")
		game.equip("sword")
		var h := one_guard(Vector3(36.3, 0, 1.0), -PI * 0.5)
		h.meter = 1.0
		h._know(game.player.global_position)
		h.turn_to(h.Mind.HUNT)
		await seconds(0.3)
		game.fight.lock(true)
		game.fight.strike()
		await seconds(0.36)
		await shot("sword")
		game.fight.lock(false)
		game.knocked(h, Vector3.ZERO)
		game.equip("crossbow")
		game.state.wound = true
		one_guard(Vector3(22, 0, 2), -PI * 0.5).staggered = 60.0
		game.bow.raise(true)
		await seconds(0.8)
		await shot("crossbow")
		game.bow.raise(false)
		game._wheel(true)
		game.wheel_at = Vector2(0, 60)
		await shot("rack")
		game._wheel(false)
		game.state.missions.told = 3
		game.state.missions.at = {"names": 1, "taken_back": 0, "teahouse": 0, "camp": 0, "stamp": 0}
		game.state.missions.done = ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow"]
		game.state.missions.followed = "taken_back"
		game.state.evidence = game.watch.strongroom(game.player.global_position)
		game.state.later = [[game.state.day * 24.0 + game.state.hour + 41.0, "fate qiao taken"]]
		game.guide.cards.clear()
		await seconds(1.5)
		game.player.yaw = PI * 0.5
		await shot("tracker")
		game.open("map")
		game.ui.book.leaf = 1
		game.ui.book.at = 0
		await shot("log")
		game.open("")
	if _on("night"):
		await fresh(22.5)
		game.state.facts["has.goggles"] = true
		await put(Vector3(38, 0, 1), PI * 0.5)
		await seconds(1.0)
		await shot("night_bare")
		game.goggles.on = true
		await seconds(0.2)
		await shot("night_goggles")
	quit()


func _on(name_: String) -> bool:
	return _names.is_empty() or name_ in _names


func shot(name_: String) -> void:
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in 2:
		await process_frame
		RenderingServer.force_draw(false)
	_screen.get_texture().get_image().save_png("%s/%s.png" % [_dir, name_])
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("drew ", name_)


func key(action: String, down := true) -> void:
	var controls := preload("res://game/controls.gd")
	var e: InputEvent = controls.event(controls.words(action, 0)[0])
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## The picture stands in a window of its own, which hears no keys: the game is told.
func tap(action: String) -> void:
	for down: bool in [true, false]:
		key(action, down)
		var controls := preload("res://game/controls.gd")
		var e: InputEvent = controls.event(controls.words(action, 0)[0])
		e.pressed = down
		game._play_key(e)
		await seconds(0.03)
