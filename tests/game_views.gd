extends "res://tests/game_lab.gd"
## Draws what the player sees, at 1280 by 720 and without a window: the play
## view, the scope, and every page.
##   tools/godot.sh --fixed-fps 60 --script res://tests/game_views.gd -- OUT [world] [name ...]

const PAGES := ["title", "level", "pause", "slots", "settings", "sound", "keys", "credits", "trade", "craft", "hideout", "wait", "clothes", "talk", "read", "leave", "city", "six", "papers", "epilogue"]
var _screen := SubViewport.new()
var _out := ""
var _only: Array = []


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_only = Array(args.slice(1)).filter(func(a: String) -> bool: return a not in ["world", "big"])
	RenderingServer.render_loop_enabled = false
	_screen.size = Vector2i(1280, 720)
	_screen.size_2d_override = Vector2i(1440, 810)
	_screen.size_2d_override_stretch = true
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_screen)
	game = load("res://main.tscn").instantiate()
	game.greybox = not "world" in args
	game.testing = true
	_screen.add_child(game)
	await seconds(0.2)
	await _play_views()
	await _pages()
	quit()


func _wants(name_: String) -> bool:
	return _only.is_empty() or name_ in _only


func shoot(name_: String, frames := 6) -> void:
	for i in frames:
		await process_frame
		RenderingServer.force_draw(false)
	_screen.get_texture().get_image().save_png("%s/%s.png" % [_out, name_])
	print(name_, "  ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draws")


func _play_views() -> void:
	if _wants("start"):
		game.new_campaign("marksman")
		game.player.puppet = true
		await seconds(1.0)
		await shoot("start", 20)
	if _wants("street"):
		await fresh(16.6)
		await put(Vector3(38, 0, 1), PI * 0.5)
		game.player.pitch = -0.08
		await seconds(3.0)
		await shoot("street", 20)
	if _wants("scope"):
		await fresh(10.0)
		await put(game.marks.of("start")[0].at + Vector3(-1.5, 0, 0), PI * 0.5)
		game.draw_rifle(true)
		await seconds(1.0)
		await shoot("rifle", 10)
		var seen: Array = (game.crowd.people + game.watch.guards).filter(func(o: Node3D) -> bool: return o.visible and game.clear(game.player.eye(), o.global_position + Vector3(0, 1.0, 0)))
		seen.sort_custom(func(a: Node3D, b: Node3D) -> bool: return absf(a.away - 60.0) < absf(b.away - 60.0))
		var g: Node3D = seen[0]
		game.player.scoped = true
		for i in 12:
			aim_at(g.global_position + Vector3(0, 1.2, 0))
			await seconds(0.1)
		await shoot("scope")
	if _wants("hunt"):
		await fresh(20.5, "field")
		await put(game.ways.nearest(Vector3(20, 0, 2)), PI * 0.5)
		var near: Array = game.watch.guards.filter(func(o: Node3D) -> bool: return o.visible and o.duty.kind != "escort" and o.global_position.y < 2.0)
		near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.away < b.away)
		for i in 3:
			near[i].jump_to(game.ways.nearest(game.player.global_position + Vector3(-9 - i * 3, 0, i * 3 - 3)))
			near[i].spot()
		game.player.hurt(20.0, near[0].global_position)
		await seconds(0.7)
		await shoot("hunt")
		game.player.gone = false
	if _wants("reload"):
		await fresh(10.0, "field")
		await put(game.marks.of("start")[0].at + Vector3(-1.5, 0, 0), PI * 0.5)
		game.draw_rifle(true)
		await seconds(0.8)
		game.rifle.gun.magazine = 1
		game.rifle.reload()
		for k in 3:
			await until(func() -> bool: return game.rifle.gun.phase() > 0.25 + 0.25 * k, 4.0)
			await shoot("reload_%d" % k, 2)
		await seconds(3.0)
		game.rifle.fire()
		await until(func() -> bool: return game.rifle.gun.doing == "bolt" and game.rifle.gun.phase() > 0.4, 2.0)
		await shoot("bolt", 2)
	if _wants("take"):
		await fresh(10.0, "field")
		await put(Vector3(1, 0, 40), 0.0)
		await empty_streets()
		var g := one_guard(Vector3(1, 0, 38.8))
		await seconds(0.4)
		game.player.pitch = -0.1
		game.reach.look()
		game.reach.press(false)
		await seconds(0.6)
		for k in 3:
			await seconds(0.55)
			await shoot("take_%d" % k, 2)
		game.reach.let_go()
		await seconds(2.5)
		await shoot("down", 2)
		game.reach.lift(g)
		await seconds(1.6)
		await shoot("carry", 2)
	if _wants("rain"):
		await fresh(15.0)
		await put(Vector3(-30, 0, 98), -PI * 0.4)
		# The first hour of the campaign that is wet through.
		for h in range(24, 24 * 30):
			if h % 24 < 9 or h % 24 > 15 or game.world.daylight.forecast(h / 24.0).y < 0.8: continue
			game.state.day = h / 24
			game.state.hour = h % 24
			break
		game._set_clock()
		await seconds(4.0)
		await shoot("rain", 20)
		await put(Vector3(38, 0, 1), PI * 0.5)
		await seconds(2.0)
		await shoot("rain_market", 20)


func _pages() -> void:
	await fresh(15.4)
	var state: RefCounted = game.state
	state.facts.erase("taught")
	for id: String in ["field_note", "second_ledger", "debt_note", "petition_form", "muster", "tax_roll"]: game.story.learn(id)
	game.story.apply(["fate qiao dead"])
	for w: String in ["Silk Market", "Old Quarter", "South Ward", "Grand Canal", "The Yamen"]: state.found[w] = true
	for id: String in ["shen", "jin", "wu"]: state.facts["seen." + id] = true
	state.tracked = "shen"
	# The worst case for room: the largest text, everything known, a gamepad.
	if "big" in OS.get_cmdline_user_args():
		game.settings.change("text", 1.35)
		preload("res://game/controls.gd").pad = true
		for id: String in game.story.papers: game.story.learn(id)
		for x: Dictionary in game.story.gossip:
			state.heard.append(x.id)
			game.story.apply(x.get("gives", []))
		game.notices.clear()
	state.clothes = ["field", "townsman", "servant", "monk"]
	state.bag.merge({"coin": 21, "timber": 9, "salvage": 6, "rounds": 11, "medicine": 1, "stone": 3, "cracker": 1, "thunder": 1}, true)
	game.notices.clear()
	game.save("1")
	for page: String in PAGES:
		if not _wants(page): continue
		game.reading = "second_ledger"
		if page == "talk":
			game.open("")
			var ma: Node3D = game.court.who("ma")
			await put(game.ways.nearest(ma.global_position + Vector3(-1.4, 0, 1.0)))
			aim_at(ma.eye())
			await seconds(1.0)
			game.talk(ma)
			await seconds(1.5)
		elif page in ["city", "six", "papers"]:
			game.open("map")
			game.ui.book.leaf = ["city", "six", "papers"].find(page)
			if page == "six" and game.settings.of("text") > 1.0: game.ui.book.at = 5
		elif page == "epilogue":
			game.open("leave")
			game.ui.page.pages.closing = game.finish()
			game.open("epilogue")
			await seconds(1.4)
		else:
			game.talking = {"site": 0}
			game.open(page)
		if page == "title": await seconds(0.5)
		await shoot(page)
		game.talking = {}
