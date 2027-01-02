extends "res://tests/game_lab.gd"
## The touch buttons on a phone and on a tablet, in each of their states.
## tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/touch_views.gd -- OUT [world] [LABEL ...]
const Touch := preload("res://ui/touch.gd")
## Points wide and high, and what the notch and the bar below take of them.
const SCREENS := {"phone": [874, 402, 62, 21, 1.5], "tablet": [1210, 834, 0, 20, 1.]}
var screen := SubViewport.new()
var touch: Control
var out := ""
var only: Array = []


func _begin() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	only = Array(args.slice(1)).filter(func(a: String) -> bool: return a != "world")
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	seed(821)
	screen.size_2d_override_stretch = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	_fit("phone")
	game = load("res://main.tscn").instantiate()
	game.testing = true
	game.greybox = not "world" in args
	screen.add_child(game)
	game.settings.change("quality", "Low")
	game.settings.apply(screen, game.world)
	await seconds(.15)
	await fresh(15.4)
	touch = Touch.new()
	touch.game = game
	game.ui.get_parent().add_child(touch)
	game.fingers = touch
	await put(game.ways.nearest(Vector3(38, 0, 1)), PI * .5)
	game.player.pitch = -.08
	await seconds(1.3)
	game.notices.clear()
	game.guide.cards.clear()
	game.lessons.row = {}
	await capture("calm")
	touch.more = true
	await capture("tools")
	touch.more = false
	touch.arrange()
	await capture("arrange")
	touch.arranging = false
	game.open_book(0)
	await capture("map")
	game.open("settings")
	for i in game.ui.page.rows.size():
		if game.ui.page.rows[i].label == "Move the buttons": game.ui.page.at = i
	await capture("settings")
	game.open("")
	var guard := one_guard(game.ways.nearest(game.player.global_position + Vector3(-3, 0, .3)))
	guard.spot()
	await seconds(.5)
	await capture("fight")
	give_guns()
	game.draw_rifle(true)
	await seconds(.9)
	await capture("gun")
	game.player.scoped = true
	await seconds(.5)
	await capture("scope")
	touch.fine = true
	await capture("adjust")
	touch.fine = false
	game.player.scoped = false
	# As full as the card of an Act gets.
	game.state.facts.merge({"has.rifle": true, "has.pistol": true, "has.knife": true, "has.glass": true, "has.goggles": true, "has.vest": true, "camp.1": true, "move.elbow": true}, true)
	game.state.bonds = {"lan": 5, "tian": 1, "su": 4, "vega": 2, "an": -1, "ma": 1, "hong": 1}
	game.state.trust.merge({"Stone Ford": 2, "South Ward": 3, "Silk Market": 1, "Bell Temple": 2, "The Yamen": -1}, true)
	game.state.fates = {"jin": "exposed", "shen": "persuaded", "qiao": "warned"}
	game.state.legend.stage = 2
	var mains: Array = game.missions.rows.filter(func(r: Dictionary) -> bool: return not r.get("side", false) and int(r.act) <= 2).map(func(r: Dictionary) -> String: return r.id)
	game.state.missions = {"at": {"stamp": 0, "strings": 0, "measure": 0, "old_master": 1}, "done": mains, "act": 2, "told": 2, "followed": "", "from": {2: {"bonds": {}, "trust": {}, "coin": 1, "fame": 0, "has": []}}}
	for id: String in ["act_1", "act_3", "act_2_closed"]:
		game.telling = {"id": id, "at": 0}
		game.open("tale")
		await seconds(1.)
		await capture(id)
	game.telling = {}
	game.reading = game.story.papers.keys()[0]
	game.open("read")
	await capture("read")
	game.ui.page.pages.show_epilogue()
	await seconds(1.3)
	await capture("epilogue")
	game.open("")
	for page: String in ["level", "trade", "food", "wait", "slots"]:
		game.open(page)
		await capture(page)
	game.to_title()
	for page: String in ["title", "practice", "forms", "settings", "controls", "credits"]:
		game.open(page)
		await capture("title_" + page)
	game.practice("duel")
	await seconds(.3)
	game.open("pause")
	await capture("practice_pause")
	screen.queue_free()
	for i in 4: await process_frame
	quit()


func _fit(id: String) -> void:
	var s: Array = SCREENS[id]
	var high := maxf(810., 1440. * s[1] / s[0])
	screen.size = Vector2i(Vector2(s[0], s[1]) * s[4])
	screen.size_2d_override = Vector2i(roundi(high * s[0] / s[1]), roundi(high))


func capture(label: String) -> void:
	if not only.is_empty() and not label in only: return
	for id: String in SCREENS:
		_fit(id)
		var s: Array = SCREENS[id]
		touch.told = "0,%d,%d,%d,%d,%d" % [s[2], s[3], s[2], s[0], s[1]]
		touch.size = Vector2(screen.size_2d_override)
		var more: bool = touch.more
		touch._resize()
		touch.more = more
		touch._layout()
		game.ui.current().queue_redraw()
		game.ui.hud.queue_redraw()
		touch.queue_redraw()
		screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 5:
			await process_frame
			RenderingServer.force_draw(false)
		screen.get_texture().get_image().save_jpg("%s/%s-%s.jpg" % [out, id, label], .7)
		print(id, " ", label)
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
