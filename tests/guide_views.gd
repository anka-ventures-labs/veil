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
		game.fight.strike(true)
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
	# What this change added: the page of people, combos as they go, and a grab.
	if _on("new"):
		await fresh(10.0)
		await empty_streets()
		for id: String in ["lan", "su", "tian", "zhou", "mei", "hua", "yun", "geng", "ma"]: game.state.facts[id + ".met"] = true
		game.state.bonds.merge({"lan": 8, "su": 4, "mei": 6, "tian": 3, "geng": -2, "hua": 2}, true)
		game.state.facts["love.lan"] = true
		game.state.regards["lan"] = {"knows_haws": true}
		game.ui.book.leaf = 2
		game.open("map")
		game.ui.book.at = 4
		await shot("people")
		game.open("bag")
		game.ui.bag.leaf = 6
		game.state.facts["move.elbow"] = true
		await shot("moves")
		game.open("")
		# A bolt from the right, and one behind him who is about to strike.
		await put(Vector3(38, 0, 1), PI * 0.5)
		await empty_streets()
		var bow_ := one_guard(Vector3(41, 0, -14), 0.0)
		var spear := one_guard(Vector3(40.2, 0, 2.6), PI * 0.5)
		game.player.hurt(24.0, bow_.global_position)
		await seconds(0.12)
		spear.striking = 0.3
		await shot("hit_right")
		game.player.hurt(24.0, spear.global_position)
		await seconds(0.3)
		await shot("hit_behind")
		game.training.now = {"row": game.training.book[1], "done": 2, "time": 2.7, "phase": "in", "says": ""}
		game.player.begin("busy", 1e6, Callable())
		game.player.person.pose("qi")
		await seconds(0.12)
		await shot("qigong")
		game.training.stop("")
		game.state.health = game.state.full()
		# The kick and the low walk, from the side.
		await put(Vector3(38, 0, 1), PI * 0.5)
		game.player.puppet = false
		for bow: bool in [false, true]:
			if bow:
				game.state.give("crossbow", 1)
				game.state.give("bolt", 5)
				game.equip("crossbow")
			game.player.crouch(true)
			await seconds(0.6)
			await shot("low_%s_0" % ("bow" if bow else "bare"))
			key("left")
			await seconds(0.9)
			for k in 3:
				await seconds(0.13)
				await shot("low_%s_%d" % ["bow" if bow else "bare", k + 1])
			key("left", false)
			game.player.crouch(false)
		game.equip("")
		await put(Vector3(38, 0, 1), PI * 0.5)
		var foe := one_guard(Vector3(38, 0, -0.6), 0.0)
		foe.spot()
		foe._reload = 30.0
		foe.grit = 1e6
		game.settings.change("fight_view", false)
		game.fight._swing(game.fight.HEAVY)
		for k in 4:
			await seconds(0.1)
			await shot("kick_%d" % k)
		game.open("")
		for m: Dictionary in game.fight.moves: game.state.facts["move." + m.id] = true
		for m: Dictionary in game.fight.moves:
			await fresh(10.0)
			await empty_streets()
			for n: Dictionary in game.fight.moves: game.state.facts["move." + n.id] = true
			await put(Vector3(38, 0, 1), PI * 0.5)
			# Beside him, so that the picture is from the side.
			var g := one_guard(Vector3(38, 0, -0.5), 0.0)
			g.spot()
			g._reload = 30.0
			g.grit = 1e6
			game.settings.change("fight_view", false)
			game.fight._does = game.fight.TAUGHT[m.move][1]
			game.fight._swing(game.fight.TAUGHT[m.move][0])
			var at: float = game.fight.TAUGHT[m.move][0][1]
			await seconds(at * 0.5)
			await shot("move_%s_0" % m.id)
			await seconds(at * 0.5 + 0.03)
			await shot("move_%s_1" % m.id)
			await seconds(0.2)
			await shot("move_%s_2" % m.id)
	# The climbing hook at the city wall, from the side.
	if _on("hook"):
		await fresh(10.0)
		await empty_streets()
		game.state.give("hook", 1)
		await put(Vector3(154.3, 0, 40), PI * 0.5)
		await seconds(0.3)
		var line: Dictionary = game.player.rope()
		print("rope ", line)
		if not line.is_empty():
			game.player.take_rope(line)
			game.player.yaw = PI * 0.5 + 1.0
			game.player.pitch = 0.25
			for k in 7:
				await seconds(0.22)
				await shot("hook_%d" % k)
			game.player.wish = Vector2(0, -1)
			await seconds(1.4)
			await shot("hook_7")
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
	# Is he on the things that he uses? Seen from the side.
	if _on("places"):
		var eye := Camera3D.new()
		eye.fov = 34
		game.add_child(eye)
		await fresh(10.0)
		await empty_streets()
		game.ui.hud.visible = false
		var p: Node3D = game.player
		var side := func(name_: String, at: Vector3, from: Vector3) -> void:
			eye.global_position = at + from
			eye.look_at(at)
			eye.make_current()
			await shot("place_" + name_)
		var l: Dictionary = game.marks.of("ladder")[0]
		var out := Vector3(sin(l.yaw), 0, cos(l.yaw))
		await put(l.at + out * 1.6 + Vector3(0.8, 0, 0))
		p.take_ladder(l)
		await until(func() -> bool: return p.doing == "ladder", 3.0)
		p.wish = Vector2(0, -1)
		for high: float in [1.0, 4.3, 7.4]:
			await until(func() -> bool: return p.global_position.y > high, 9.0)
			p.wish = Vector2.ZERO
			await seconds(0.5)
			await side.call("ladder_%d" % high, p.global_position + Vector3(0, 0.95, 0), Vector3(3.6 * cos(l.yaw), 0.3, -3.6 * sin(l.yaw)) + out * 0.8)
			p.wish = Vector2(0, -1)
		await seconds(1.0)
		await side.call("ladder_over", p.global_position + Vector3(0, 0.6, 0), Vector3(4.6 * cos(l.yaw), 0.6, -4.6 * sin(l.yaw)) + out * 1.0)
		p.wish = Vector2.ZERO
		var n := 0
		for kind: String in ["seat", "pray"]:
			var all: Array = game.marks.of(kind).filter(func(m: Dictionary) -> bool: return m.at.y < 2.0)
			for i: int in [0, all.size() / 3, all.size() / 2, all.size() - 1]:
				var m: Dictionary = all[i]
				await fresh(10.0)
				await empty_streets()
				game.ui.hud.visible = false
				p = game.player
				await put(m.at + Vector3(sin(m.yaw), 0, cos(m.yaw)) * 1.1)
				game.reach._settle("sit" if kind == "seat" else "pray", "sit" if kind == "seat" else "kneel", m)
				await seconds(2.2)
				var a: float = p.heading if p.heading != INF else 0.0
				var from: Vector3 = Basis(Vector3.UP, a) * Vector3(2.4, 0.8, -1.7)
				if not game.clear(m.at + Vector3(0, 0.9, 0), m.at + from): from = Basis(Vector3.UP, a) * Vector3(-2.4, 0.8, -1.7)
				await side.call("%s_%d" % [kind, n], p.global_position + Vector3(0, 0.6, 0), from)
				n += 1
		eye.free()
	if _on("light"):
		for row: Array in [["one_part", 0, 26.0], ["one_part", 0, 6.0], ["one_part", 1, 1.2], ["thunder", 3, 14.0], ["teahouse", 0, 16.0], ["ransom", 3, 9.0]]:
			await fresh(10.5)
			await empty_streets()
			for l: Dictionary in game.lessons.rows: game.state.facts["lesson." + l.id] = true
			var kidnap: bool = row[0] == "ransom"
			game.state.missions = {"at": {"only_door" if kidnap else row[0]: 0 if kidnap else row[1]}, "done": ["barrow"], "act": 2, "told": 3, "followed": "only_door" if kidnap else row[0]}
			game.state.worn = "townsman"
			if kidnap:
				game.missions.choose("only_door", "ransom")
				game.state.facts["camp.1"] = true
				game.state.base = 0
				game.state.tier = 1
				game.knocked(game.court.who("jin"), Vector3.ZERO)
				game.reach.carry(game.court.who("jin"))
			await seconds(0.3)
			var g: Dictionary = game.guide.goal()
			await put(game.ways.nearest(g.at + Vector3(0.4, 0, 1).normalized() * row[2]))
			var off: Vector3 = g.at - game.player.global_position
			game.player.yaw = atan2(-off.x, -off.z)
			game.player.pitch = -0.08
			await seconds(2.6)
			game.guide.cards.clear()
			await shot("light_%s_%d_%d" % [row[0], row[1], int(row[2])])
	if _on("ways"):
		await fresh(10.0)
		await empty_streets()
		for l: Dictionary in game.lessons.rows: game.state.facts["lesson." + l.id] = true
		game.state.facts.merge({"has.rifle": true, "has.vest": true, "has.knife": true, "has.glass": true}, true)
		game.state.missions.told = 3
		game.state.missions.at = {"magistrate": 0, "false_scale": 0}
		game.state.missions.done = ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow"]
		game.state.missions.followed = "magistrate"
		game.state.papers.append("second_ledger")
		game.state.facts["shen.ledger"] = true
		game.state.stashes = {20: {}}
		game.missions.choose("magistrate", "persuade")
		await put(Vector3(38, 0, 1), PI * 0.5)
		await seconds(1.2)
		game.guide.cards.clear()
		game.open("map")
		game.ui.book.leaf = 1
		game.ui.book.at = 0
		await shot("ways_missions")
		game.ui.book.leaf = 0
		game.ui.book.seek()
		game.ui.book.words = "sal"
		game.ui.book._look_up()
		await shot("ways_map")
		game.open("")
		game.missions.follow("false_scale")
		game.story.apply(["scene scale"])
		var knoll: Dictionary = game.perch("kiln_knoll")
		await put(knoll.at)
		game.equip("rifle")
		await seconds(0.8)
		game.guide.cards.clear()
		var t: Node3D = game.guide.objects()[0]
		var aim := func() -> void:
			for i in 50:
				var d: Vector3 = t.global_position + Vector3(0, 0.2, 0) - game.player.eye()
				game.player.yaw = atan2(-d.x, -d.z)
				game.player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
				await physics_frame
		await aim.call()
		await shot("ways_knoll")
		game._scope_step()
		await seconds(0.8)
		await aim.call()
		await shot("ways_scope")
		game._scope_step()
		game._scope_step()
		await seconds(0.5)
		await aim.call()
		await shot("ways_scope_near")
		game.player.scoped = false
		game.draw_rifle(false)
		game._raise_glass()
		await seconds(0.6)
		game.player.yaw += 0.5
		await seconds(0.2)
		await shot("ways_glass")
	if _on("street"):
		await fresh(12.0)
		await empty_streets()
		for l: Dictionary in game.lessons.rows: game.state.facts["lesson." + l.id] = true
		await put(Vector3(38, 0, 1), PI * 0.5)
		game.player.puppet = false
		one_guard(Vector3(30, 0, 3), -PI * 0.5)
		game.encounters.begin(game.encounters.rows.filter(func(r: Dictionary) -> bool: return r.id == "thief")[0], game.ways.nearest(Vector3(29, 0, 0)))
		await seconds(0.5)
		game.reach._whistled = -9.0
		game.reach.whistle()
		await seconds(0.35)
		await shot("street_thief")
		var c: Dictionary = game.chests.rows[0]
		game.chests._put(c, Vector3(36.8, 0, 1), 0.0)
		await seconds(0.3)
		game.chests.lift(c)
		await seconds(1.8)
		game.player.yaw += 0.7
		await seconds(0.4)
		await shot("street_chest")
	if _on("strip"):
		for row: Array in [["fists", "", {1: "fire", 4: "fire", 7: "fire", 12: "fire", 18: "fire"}], ["knife", "knife", {5: "jump", 8: "fire", 12: "fire", 16: "fire"}]]:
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
				await seconds(0.05)
				await shot("strip_%s_%02d" % [row[0], i])
			game.player.puppet = true
	if _on("hiding"):
		await fresh(10.0)
		await empty_streets()
		for l: Dictionary in game.lessons.rows: game.state.facts["lesson." + l.id] = true
		game.state.worn = "townsman"
		game.guide.cards.clear()
		await put(game.ways.nearest(Vector3(30, 0, -30)), PI * 0.5)
		game.watch.wards[game.ward] = 80.0
		await seconds(16.0)
		await shot("hiding_street")
		game.player.hide_in(game.marks.of("hide")[0].at)
		await seconds(1.0)
		await shot("hiding_hay")
		for i in game.marks.of("hide").size(): game.state.found["hide %d" % i] = true
		for i in game.marks.of("barrel").size(): game.state.found["barrel %d" % i] = true
		game.open("map")
		game.ui.book.leaf = 0
		await shot("hiding_map")
		game.open("")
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
