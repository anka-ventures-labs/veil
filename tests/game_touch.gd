extends "res://tests/game_lab.gd"
const Touch := preload("res://ui/touch.gd")
const Settings := preload("res://game/settings.gd")
const Keys := preload("res://game/controls.gd")
var panel: Touch

func finger(id: int, at: Vector2, down := true, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = at
	event.pressed = down
	event.canceled = canceled
	panel._input(event)


func drag(id: int, at: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = at
	event.relative = delta
	panel._input(event)


func touch_down(action: String, id := 1) -> void:
	finger(id, panel.boxes[action].get_center())


func touch_tap(action: String, id := 1) -> void:
	var at: Vector2 = panel.boxes[action].get_center()
	finger(id, at)
	finger(id, at, false)


func play() -> void:
	var parent := CanvasLayer.new()
	game.add_child(parent)
	panel = Touch.new()
	panel.game = game
	parent.add_child(panel)
	check(Keys.touch and Keys.hint("fire") == "Strike", "Touch prompts")
	check(Settings.mobile_scale(Vector2i(1280, 720)) == 1., "No scaling on small screens")
	check(is_equal_approx(Settings.mobile_scale(Vector2i(2560, 1440)), .5625), "Dense panel 3D pixel budget")
	game.open("practice")
	panel._layout()
	game.ui.page.size = Vector2(1758, 810)
	panel.size = Vector2(1758, 810)
	panel._resize()
	panel._layout()
	await _draw_page()
	var duel: Vector2 = game.ui.page.position + game.ui.page._boxes[1].get_center()
	finger(0, duel)
	finger(0, duel, false)
	check(game.sparring and game._duel, "Enter Duel from practice")
	await seconds(.12)
	for resolution in [Vector2(1440,810),Vector2(1872,810),Vector2(1440,1080)]:
		panel.size = resolution
		panel._resize()
		for state in [false,true]:
			panel.more = state
			panel._layout()
			var good := true
			for id in panel.boxes:
				var rect: Rect2 = panel.boxes[id]
				if not Rect2(Vector2.ZERO, resolution).encloses(rect): good = false
				for other in panel.boxes:
					if other == id: continue
					if panel.rounds.has(id) and panel.rounds.has(other):
						if panel.rounds[id][0].distance_to(panel.rounds[other][0]) < panel.rounds[id][1] + panel.rounds[other][1]: good = false
					elif rect.intersects(panel.boxes[other]): good = false
			check(good, "All touch targets fit without overlap", [resolution, state])
	panel.size = Vector2(1440,810)
	panel._resize()
	finger(0, panel.stick + Vector2.UP * 108.)
	check(Input.get_vector("left","right","forward","back").y < -.8, "Walk with the left thumb")
	var yaw: float = game.player.yaw
	finger(2, Vector2(810, 340))
	panel.fingers[2].since -= 400
	drag(2, Vector2(910, 340), Vector2(100, 0))
	finger(2, Vector2(910, 340), false)
	check(game.player.yaw != yaw and Input.is_action_pressed("forward"), "Pan while moving")
	touch_down("counter")
	check(Input.is_action_pressed("counter") and game.fight.locked, "Guard during movement")
	drag(0, panel.stick + Vector2.RIGHT * 165., Vector2(165,108))
	check(Input.is_action_pressed("right") and Input.is_action_pressed("run") and not Input.is_action_pressed("forward"), "Sprint and turn")
	finger(1, panel.stick, false)
	check(not game.fight.locked and Input.is_action_pressed("right"), "Release guard independently")
	finger(0, panel.stick, false, true)
	check(not Input.is_action_pressed("right") and not Input.is_action_pressed("run"), "Interrupted touch releases the stick")
	_feet()
	await _prompts_and_swipes()
	touch_down("wheel")
	drag(1, Vector2.ZERO, Vector2(98., 10.))
	check(game.wheel_up and game.wheel_at.x > 50., "Choose equipment with a drag")
	panel.reset()
	check(not game.wheel_up and not Input.is_action_pressed("wheel"), "No stuck wheel")
	touch_tap("_more")
	check(panel.boxes.has("slot1") and panel.boxes.has("manual"), "Tools and lessons available")
	touch_tap("slot1")
	check(panel.boxes.has("fire"), "Return to the fight")
	finger(0, panel.stick + Vector2.UP * 108.)
	touch_tap("pause")
	await seconds(.05)
	check(game.page == "pause" and not Input.is_action_pressed("forward"), "Pause releases movement")
	touch_tap("_back")
	await seconds(.05)
	check(game.page == "", "Return from pause")
	panel._layout()
	var look: Vector2 = panel._look_at
	check(panel.clear_to(look.y - 20., look.y + 20.) <= look.x - 60. * panel._scale and panel.clear_to(-90., -60.) == panel.size.x, "What is written in the middle knows where the buttons begin")
	give_guns()
	touch_tap("_more")
	touch_tap("slot4")
	check(game.player.armed and panel.boxes.has("aim") and panel.boxes.has("reload") and not panel.boxes.has("takedown"), "Equip rifle through Tools", panel.boxes.keys())
	touch_down("aim")
	panel._process(.01)
	check(game.player.scoped and panel.boxes.has("scope") and panel.boxes.has("run"), "Hold Aim to see sight controls")
	finger(1, Vector2.ZERO, false, true)
	check(not game.player.scoped and not Input.is_action_pressed("aim"), "Canceled aim returns to normal view")
	await _one_thumb()
	# Keep the original regression: an explicit map during a practice
	# scenario uses its own page controls, with no campaign header.
	game.open_book(0)
	panel._layout()
	touch_tap("_next")
	check(game.ui.book.leaf == 1, "Practice map turns to journal")
	touch_tap("_back")
	game.to_title()
	await _fingertips()
	for page: String in ["tale", "read", "epilogue"]:
		game.telling = {"id": "act_1", "at": 0} if page == "tale" else {}
		game.reading = game.story.papers.keys()[0]
		if page == "epilogue": game.ui.page.pages.show_epilogue()
		else: game.open(page)
		panel._last = -1
		panel._layout()
		await _draw_page()
		var leaf: int = game.ui.page.pages.leaf
		var clear: bool = panel.boxes.is_empty()
		finger(0, game.ui.page.size * Vector2(.5, .6))
		finger(0, game.ui.page.size * Vector2(.5, .6), false)
		check(clear and (game.page != page or game.ui.page.pages.leaf > leaf), "A tap anywhere turns " + page, game.page)
	game.to_title()
	await fresh()
	panel._process(.01)
	_calm_and_fight()
	_tap_use()
	_review()
	game.open_book(0)
	panel._process(.01)
	check(panel.boxes.is_empty(), "Hub uses direct taps without a bottom rail")
	var next: Vector2 = game.ui.tabs[1].get_center()
	check(game.ui.tabs.all(func(r: Rect2) -> bool: return minf(r.size.x, r.size.y) >= 92.), "Phone tabs are at least 44 physical pixels")
	finger(1, next)
	finger(1, next, false)
	check(game.ui.book.leaf == 1, "Turn from map to journal")
	var back: Vector2 = game.ui.close_box.get_center()
	finger(1, back)
	finger(1, back, false)
	panel._process(.01)
	check(game.page == "", "Close journal")
	touch_down("fire")
	panel._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not Input.is_action_pressed("fire") and panel.fingers.is_empty(), "Focus loss cancels attacks")
	panel.size = Vector2(1440, 2200)
	panel._resize()
	panel._process(.01)
	check(game.page == "pause" and panel.boxes.is_empty(), "Rotating pauses the fight")
	# A menu beside a notch: the finger and the picture agree.
	panel.told = "0,62,21,62,874,402"
	panel.size = Vector2(874. * 810. / 402., 810.)
	panel._resize()
	game.to_title()
	await fresh()
	game.open_book(0)
	panel._process(.01)
	check(game.ui.book.position.x > 120. and game.ui.book.size.x < game.ui.size.x - 240., "The map leaves the notch alone", game.ui.book.get_rect())
	var on_screen: Vector2 = game.ui.tabs[1].get_center() + game.ui.book.position
	finger(1, on_screen)
	finger(1, on_screen, false)
	check(game.ui.book.leaf == 1, "Tabs answer where they are drawn")
	on_screen = game.ui.close_box.get_center() + game.ui.book.position
	finger(1, on_screen)
	finger(1, on_screen, false)
	check(game.page == "", "And so does Back")
	Keys.notch = 0.
	game.ui.settle()
	panel.free()
	check(not Keys.touch, "Desktop inputs restored")
	game.open("")
	_rapid_tabs()
	check(not Keys.touch, "No touch layer left behind")


## One thumb walks, runs, and keeps him running without staying there.
func _feet() -> void:
	var rim: float = panel.RUN_AT * panel._scale
	finger(0, panel.stick)
	drag(0, panel.stick + Vector2.UP * (rim - 6.), Vector2.UP)
	check(Input.is_action_pressed("forward") and not Input.is_action_pressed("run"), "Inside the ring he walks")
	drag(0, panel.stick + Vector2.UP * (rim + 4.), Vector2.UP)
	check(Input.is_action_pressed("run"), "Over its rim he runs")
	finger(0, panel.stick, false)
	check(not Input.is_action_pressed("run") and not Input.is_action_pressed("forward"), "And stops with the thumb")
	finger(0, panel.stick)
	drag(0, panel.stick + panel.RUN_UP * panel._scale, Vector2.UP)
	finger(0, panel.stick, false)
	check(panel.running and Input.is_action_pressed("run") and Input.is_action_pressed("forward"), "Pushed up to Run he runs on by himself")
	finger(0, panel.stick)
	check(not panel.running and not Input.is_action_pressed("run"), "Until the stick is touched")
	finger(0, panel.stick, false)
	finger(0, panel._home + panel.RUN_UP * panel._scale)
	finger(0, panel._home + panel.RUN_UP * panel._scale, false)
	check(panel.running and Input.is_action_pressed("run"), "A tap on Run does the same")
	var yaw: float = game.player.yaw
	finger(2, Vector2(810, 340))
	drag(2, Vector2(850, 340), Vector2(40, 0))
	panel.fingers[2].since -= 400
	drag(2, Vector2(900, 340), Vector2(50, 0))
	finger(2, Vector2(900, 340), false)
	check(game.player.yaw != yaw and panel.running, "The other thumb steers")
	panel.reset()
	check(not panel.running and not Input.is_action_pressed("run") and not Input.is_action_pressed("forward"), "A page or a lost finger ends it")


## Every prompt is a button, and a swipe is a dodge that way.
func _prompts_and_swipes() -> void:
	var was: Array = game.ui.hud.prompts
	game.ui.hud.prompts = [[Rect2(600, 300, 200, 80), "counter"]] as Array
	finger(3, Vector2(700, 340))
	check(Input.is_action_pressed("counter") and game.fight.locked, "A prompt in practice works like its button")
	finger(3, Vector2(700, 340), false)
	check(not Input.is_action_pressed("counter") and not game.fight.locked, "And lets go like it")
	game.ui.hud.prompts = was
	game.fight.locked = true
	game.player.stamina = 1.
	game.fight._step_left = 0.
	var yaw: float = game.player.yaw
	finger(3, Vector2(700, 200))
	drag(3, Vector2(740, 200), Vector2(40, 0))
	drag(3, Vector2(790, 200), Vector2(50, 0))
	check(game.player.stamina < 1. and is_equal_approx(game.player.yaw, yaw), "A quick swipe dodges and turns nothing", [game.player.stamina, game.player.yaw - yaw])
	check(not Input.is_action_pressed("right") and not Input.is_action_pressed("jump"), "And leaves nothing pressed")
	finger(3, Vector2(790, 200), false)
	await seconds(.6)
	var left: float = game.player.stamina
	finger(3, Vector2(700, 200))
	panel.fingers[3].since -= 400
	drag(3, Vector2(790, 200), Vector2(90, 0))
	finger(3, Vector2(790, 200), false)
	check(not is_equal_approx(game.player.yaw, yaw) and game.player.stamina >= left, "A slow one looks about")
	game.fight.locked = false


## Few buttons in the street, the fight's own in a fight.
func _calm_and_fight() -> void:
	panel._tense = 0
	panel._last = -1
	panel._layout()
	check(panel._calm and panel.boxes.has("use") and not panel.boxes.has("counter") and not panel.boxes.has("reload"), "Few buttons while there is nobody to fight", panel.boxes.keys())
	check(panel.rounds.use[1] > panel.rounds.fire[1], "The large one uses things")
	panel._tense = Time.get_ticks_msec() + 9000
	panel._layout()
	check(not panel._calm and panel.boxes.has("counter") and panel.rounds.fire[1] > panel.rounds.use[1], "A fight brings its own")
	# What has no use now is not there.
	check(panel.boxes.has("use") == panel._calls("use") and panel.boxes.has("kill") == game.has_hand("knife"), "Use and Cut only when they do something", panel.boxes.keys())
	panel._tense = 0
	panel._layout()


## Each activity has a short set of its own.
func _sets() -> void:
	var p: Node3D = game.player
	panel._tense = 0
	p.armed = true
	p.scoped = false
	panel._layout()
	var gun: Array = panel.rounds.keys()
	check(gun.size() - int(gun.has("use")) <= 7 and gun.has("fire") and gun.has("aim") and gun.has("reload") and not gun.has("scope"), "A gun brings few buttons", gun)
	p.scoped = true
	panel._layout()
	var eye: Array = panel.rounds.keys()
	check(eye.size() <= 6 and eye.has("fire") and eye.has("run") and eye.has("scope") and eye.has("aim") and not eye.has("lean_left") and not eye.has("zero_up"), "The scope brings fewer still", eye)
	check(not panel._looks(), "No look stick over the picture")
	touch_tap("_fine")
	check(["lean_left", "lean_right", "zero_up", "zero_down", "crouch"].all(func(id: String) -> bool: return panel.rounds.has(id)), "Adjust brings the rest", panel.rounds.keys())
	touch_tap("_fine")
	check(not panel.rounds.has("lean_left"), "And takes it away")
	# Zoom goes round instead of putting the gun down.
	var scope: Node = game.rifle.arm.scope
	game.rifle.zoom_to(0)
	var widest: float = scope.power
	touch_tap("scope")
	check(scope.power > widest and p.scoped, "Zoom comes closer")
	for i in 2: touch_tap("scope")
	check(is_equal_approx(scope.power, widest) and p.scoped, "Then starts again", scope.power)
	# Two fingers on the picture.
	var mid := panel.size * .5
	var yaw: float = p.yaw
	finger(5, mid + Vector2(-60, 0))
	finger(6, mid + Vector2(60, 0))
	check(panel.fingers.has(5) and panel.fingers.has(6), "Two fingers on the picture")
	drag(6, mid + Vector2(120, 0), Vector2(60, 0))
	check(is_equal_approx(scope.power, widest * 1.5) and is_equal_approx(p.yaw, yaw), "Spread to zoom, and the view stands still", scope.power)
	drag(6, mid + Vector2(-58, 0), Vector2(-178, 0))
	check(scope.power >= scope.least, "Never wider than it goes", scope.power)
	finger(6, mid, false)
	drag(5, mid + Vector2(-10, 0), Vector2(50, 0))
	check(not is_equal_approx(p.yaw, yaw), "One finger looks about again")
	finger(5, mid, false)
	p.scoped = false
	p.armed = false
	panel._layout()


## What one thumb can do with a gun, and what the player may change.
func _one_thumb() -> void:
	game.settings.change("aim_help", false)
	panel._process(.01)
	check(panel.boxes.has("aim") and panel.boxes.has("fire"), "Aim and Fire side by side")
	var yaw: float = game.player.yaw
	touch_down("aim")
	var at: Vector2 = panel.boxes.aim.get_center()
	drag(1, at + Vector2(6, 0), Vector2(6, 0))
	check(is_equal_approx(game.player.yaw, yaw), "A thumb that only rests on Aim turns nothing")
	drag(1, at + Vector2(60, 0), Vector2(54, 0))
	check(game.player.yaw < yaw - .005 and Input.is_action_pressed("aim"), "Turn with the thumb that holds Aim")
	finger(1, at, false, true)
	game.player.scoped = false
	panel._process(.01)
	yaw = game.player.yaw
	touch_down("fire", 3)
	at = panel.boxes.fire.get_center()
	drag(3, at + Vector2(-60, 0), Vector2(-60, 0))
	check(game.player.yaw > yaw + .05 and Input.is_action_pressed("fire"), "Turn with the thumb that holds Fire")
	finger(3, at, false)
	check(not Input.is_action_pressed("fire"), "Fire ends with the finger")
	# The look stick goes on turning while it is held.
	yaw = game.player.yaw
	finger(4, panel._look_at + Vector2(30, 0))
	for i in 10: panel._process(.016)
	check(game.player.yaw < yaw - .05, "Hold the look stick to keep turning")
	finger(4, panel._look_at, false)
	yaw = game.player.yaw
	panel._process(.016)
	check(is_equal_approx(game.player.yaw, yaw), "Let go and the view stands still")
	game.settings.change("look_stick", false)
	finger(4, panel._look_at)
	check(panel.fingers[4].action == "_look", "No look stick when it is off")
	finger(4, panel._look_at, false)
	game.settings.change("look_stick", true)
	# A thumb that lands beside the ring is the middle of the stick, not a sprint.
	finger(0, panel._home + Vector2(150, 20))
	check(not Input.is_action_pressed("run") and not Input.is_action_pressed("right"), "The stick comes to the thumb")
	drag(0, panel.stick + Vector2(0, -100), Vector2(0, -100))
	check(Input.is_action_pressed("forward"), "And walks from there")
	finger(0, panel.stick, false)
	check(panel.stick == panel._home, "Then it goes home")
	_aim_help()
	# Moving the buttons.
	var was: Vector2 = panel._spot("r1")
	panel.arrange()
	finger(1, was)
	drag(1, was + Vector2(-80, -40), Vector2(-80, -40))
	finger(1, was, false)
	check(not Input.is_action_pressed("jump") and not game.player.crouched, "Nothing is pressed while buttons move")
	touch_tap("_done")
	check(not panel.arranging and panel._spot("r1").distance_to(was + Vector2(-80, -40)) < 1., "A moved button stays there")
	var kept := Settings.new()
	kept.read(Keys)
	check(kept.of("touch_places").has("r1"), "And is saved")
	panel.arrange()
	finger(1, was + Vector2(-80, -40))
	drag(1, Vector2(-900, 4000), Vector2(-9000, 4000))
	finger(1, was, false)
	check(Rect2(Vector2.ZERO, panel.size).has_point(panel._spot("r1")), "No button can leave the screen")
	touch_tap("_reset")
	touch_tap("_done")
	check(panel._spot("r1").is_equal_approx(was), "Reset brings all of them back")
	_sizes()
	_pace()


func _aim_help() -> void:
	game.settings.change("aim_help", true)
	var who: Node3D = game.watch.guards[0] if not game.watch.guards.is_empty() else null
	if who == null: who = game.brawls.fighters[0] if not game.brawls.fighters.is_empty() else null
	check(who != null, "Somebody to aim at")
	if who == null: return
	var p: Node3D = game.player
	var from: Vector3 = who.global_position
	who.global_position = p.global_position + Vector3.FORWARD.rotated(Vector3.UP, p.yaw) * 6.
	var to: Vector3 = (panel._chest(who) - p.eye()).normalized()
	var ahead := Vector2(atan2(-to.x, -to.z), asin(to.y))
	p.yaw = ahead.x + .1
	p.pitch = ahead.y
	p.scoped = true
	p.puppet = false
	panel._find_foe(true)
	check(panel._foe == who, "Aim finds the one near the sights")
	for i in 12: panel._snap_to(.016)
	p.scoped = false
	check(absf(wrapf(p.yaw - ahead.x, -PI, PI)) < .03, "And brings the sights to him", p.yaw - ahead.x)
	panel._foe_at = -1.
	check(panel._held_back(Vector2(1, 0)).x < .7, "The view turns slower across him")
	p.yaw = ahead.x + 1.
	panel._foe_at = -1.
	check(panel._held_back(Vector2(1, 0)).x == 1., "And as fast as ever beside him")
	panel._find_foe(true)
	check(panel._foe == null, "Nobody behind is found")
	game.settings.change("aim_help", false)
	p.yaw = ahead.x
	panel._find_foe(true)
	check(panel._foe == null, "No help when it is off")
	game.settings.change("aim_help", true)
	p.yaw = ahead.x + .1
	panel._find_foe(true)
	panel._turn(Vector2(.01, 0))
	check(panel._snap == 0., "The player's own hand ends the help")
	game.throwing.clouds.append({"at": p.eye() + to * 3., "left": 9.})
	panel._find_foe(true)
	check(panel._foe == null, "No help through smoke")
	game.throwing.clouds.pop_back()
	game.settings.change("aim_help", false)
	panel._snap = 0.
	who.global_position = from


## Phones, small phones and tablets, with and without a notch.
func _sizes() -> void:
	for row: Array in [["iPhone 17", 874, 402, 62, 21], ["iPhone SE", 667, 375, 0, 0], ["iPhone 17 with Safari's bars", 874, 340, 62, 21], ["Pixel", 915, 412, 0, 0], ["iPad Pro 11", 1210, 834, 0, 20], ["iPad mini", 1133, 744, 0, 20], ["Wide phone", 960, 384, 48, 21]]:
		var high := maxf(810., 1440. * row[2] / row[1])
		var unit: float = high / row[2]
		panel.size = Vector2(row[1] * unit, high)
		panel.told = "0,%d,%d,%d,%d,%d" % [row[3], row[4], row[3], row[1], row[2]]
		panel._resize()
		for guns in [0, 1, 2, 3]:
			game.player.scoped = guns >= 2
			panel.fine = guns == 3
			game.player.armed = guns > 0
			panel._layout()
			var good := true
			var least := INF
			for id: String in panel.rounds:
				var at: Vector2 = panel.rounds[id][0]
				var r: float = panel.rounds[id][1]
				least = minf(least, r * 2. / unit)
				if at.x - r < row[3] * unit or at.x + r > panel.size.x - row[3] * unit or at.y + r > panel.size.y - row[4] * unit: good = false
				for other: String in panel.rounds:
					if other != id and at.distance_to(panel.rounds[other][0]) < r + panel.rounds[other][1]: good = false
				if at.distance_to(panel._home) < r + 117. * panel._scale or at.distance_to(panel._look_at) < r + 66. * panel._scale: good = false
			check(good and least >= 40., "%s: buttons clear of each other and the notch" % row[0], [guns, snappedf(least, .1)])
	game.player.scoped = false
	game.player.armed = true
	panel.told = ""
	panel.size = Vector2(1440, 810)
	panel._resize()


func _tap_use() -> void:
	# In the middle of a fight only ways out of it are offered: ask the same
	# question of a thing that stands before him.
	var p: Node3D = game.player
	var ahead: Vector3 = p.global_position + Vector3.FORWARD.rotated(Vector3.UP, p.yaw) * 1.5 + Vector3.UP * .8
	var got := [0]
	var thing := {"label": "Climb out of the test", "act": func() -> void: got[0] += 1, "at": ahead, "away": true}
	panel.found = func(_at: Vector2, _near: float) -> Dictionary: return thing
	finger(5, Vector2(760, 300))
	finger(5, Vector2(760, 300), false)
	check(got[0] == 1, "A tap uses what is under it", got[0])
	finger(5, Vector2(760, 300))
	drag(5, Vector2(860, 300), Vector2(100, 0))
	finger(5, Vector2(860, 300), false)
	check(got[0] == 1, "A swipe uses nothing")
	panel.found = Callable()


func _pace() -> void:
	var pace: Node = preload("res://game/pace.gd").new()
	var run := func(ms: Callable, seconds_: float) -> Array:
		var shares := []
		var left := seconds_
		while left > 0.:
			var took: float = ms.call() / 1000.
			left -= took
			if pace.frame(took): shares.append(snappedf(pace.share, .001))
		return shares
	run.call(func() -> float: return 16.7, 120.)
	check(pace.share == 1., "A quick phone keeps every pixel")
	# Time that follows the number of pixels, on a screen that shows 60 a second.
	var heavy := func() -> float: return maxf(16.7, 12. + 22. * pace.share * pace.share)
	run.call(heavy, 30.)
	check(pace.share < 1. and pace.share >= pace.LEAST, "A slow picture gets softer", pace.share)
	var low: float = pace.share
	run.call(func() -> float: return 16.7, 200.)
	check(pace.share > low, "And sharp again where there is room", pace.share)
	# Where it holds 60 only when softer, it must not go up and down all the time.
	for hertz: float in [60., 120.]:
		pace.arrived()
		var changes: Array = run.call(func() -> float: return 33.3 if pace.share > .9 else 1000. / hertz, 1200.)
		check(changes.size() <= 14, "Ten tries in twenty minutes at most, at %d Hz" % hertz, changes.size())
	# A phone that holds 30 by itself, with some unrest.
	pace.arrived()
	var beat := [0]
	var changes: Array = run.call(func() -> float:
		beat[0] += 1
		return 33.3 + (4. if beat[0] % 400 < 60 else 0.), 1200.)
	check(pace.share == 1. and changes.size() <= 16, "A phone that holds 30 by itself keeps its pixels", [pace.share, changes.size()])
	pace.arrived()
	run.call(func() -> float: return 900., 400.)
	check(pace.share == 1., "A hidden tab is not a slow picture")
	run.call(heavy, 30.)
	pace.arrived()
	check(pace.share == 1., "A new place starts sharp")
	# Geometry-bound phone: fewer pixels do not help, so the ladder cuts shadows/crowd/LOD instead.
	pace.arrived()
	var geom := func() -> float: return maxf(16.7, 14. + 22. * (1. - pace.detail * .22))
	run.call(geom, 20.)
	check(pace.detail >= 2 and pace.bound == "geometry" and pace.share == 1., "Geometry-bound phone trims detail without wasting pixels", [pace.detail, pace.bound, pace.share])
	# Overloaded phone that cannot hold 60 even at level 5 settles onto steady 30, then tries 60 again later.
	pace.arrived()
	var hot := func() -> float:
		var base: float = 48. - float(pace.level) * 4.
		return maxf(1000. / float(pace.goal), base)
	run.call(hot, 25.)
	check(pace.goal == 30 and pace.level <= 3, "Phone that cannot hold 60 settles onto steady 30", [pace.goal, pace.level])
	var tried_60 := [false]
	run.call(func() -> float:
		if pace.goal == 60: tried_60[0] = true
		return 16.7 if pace.goal == 60 else 33.3, 180.)
	check(tried_60[0] and pace.goal == 60, "Steady 30 retries 60 after cooldown and stays at 60 when cool", [tried_60[0], pace.goal])
	# Thermal slide: slowly gets worse over a minute at the same level, steps down before hitting 15 FPS.
	pace.arrived()
	var elapsed := [0.0]
	run.call(func() -> float:
		elapsed[0] += 0.018
		if pace.level > 0: return 16.7
		return 16.7 if elapsed[0] < 18.0 else minf(21.5, 16.7 + (elapsed[0] - 18.0) * 0.14), 70.)
	check(pace.level >= 1, "Heat watch steps down on a slow thermal slide before hitting 15 FPS", [pace.level, pace.share])
	# Remembered device level persists and reloads cleanly; status_text matches window.veilPace format.
	var cfg_path := "user://pace_test.cfg"
	pace.save_remembered(cfg_path)
	var pace2: Node = preload("res://game/pace.gd").new()
	check(pace2.load_remembered(cfg_path) and pace2.level == pace.level, "Remembered level reloads on next boot", [pace2.level, pace.level])
	pace2.game = game
	pace2._play_sec = 42.3
	var status: String = pace2.status_text()
	check(status.begins_with("level=") and "scale=" in status and "goal=" in status and "tris=" in status and "draws=" in status and "people=" in status and "at=" in status and "where=" in status and "play=42s" in status and status.length() < 160,
		"Pace state formats extended window.veilPace under 160 chars", [status.length(), status])
	pace2.game = null
	pace2.reset_saved(cfg_path)
	pace2.free()
	# Real iPhone 16 Pro curve (phone.log uvlt: 30 -> 33 -> 28 -> 15.5 -> 13.6 -> 16 over 75 s, in a fight).
	var run_applied := func(p: Node, ms: Callable, seconds_: float) -> Dictionary:
		var left := seconds_
		var t := 0.0
		var unapplied_probe := false
		var reached_bottom := -1.0
		var last_rung: int = p.LADDER.size() - 1
		while left > 0.:
			var took: float = ms.call(t) / 1000.
			left -= took
			t += took
			if p.frame(took): p._apply(false)
			if p._probing == "pixels" and p._pending_scale: unapplied_probe = true
			if reached_bottom < 0. and p.level >= last_rung and p.detail >= last_rung:
				reached_bottom = t
		return {"unapplied_probe": unapplied_probe, "reached_bottom": reached_bottom}
	var saved_step: float = game.fight._step_left
	var saved_scale: float = game.settings._pace
	pace.game = game
	game.fight._step_left = 1.0
	pace.arrived()
	var uvlt_pts := [[0.0, 29.9], [15.0, 32.8], [30.0, 28.3], [46.0, 15.5], [61.0, 13.6], [76.0, 16.0]]
	var uvlt_ms := func(t: float) -> float:
		var fps := 16.0
		for i in uvlt_pts.size() - 1:
			if t <= uvlt_pts[i + 1][0]:
				var u := inverse_lerp(uvlt_pts[i][0], uvlt_pts[i + 1][0], t)
				fps = lerpf(uvlt_pts[i][1], uvlt_pts[i + 1][1], u)
				break
		return 1000.0 / fps
	var res_uvlt: Dictionary = run_applied.call(pace, uvlt_ms, 76.0)
	check(not res_uvlt.unapplied_probe, "Fight never judges an unapplied pixel probe")
	check(pace.LADDER.size() >= 7 and pace.level == pace.LADDER.size() - 1 and pace.detail == pace.LADDER.size() - 1 and pace.goal == 30 and pace.share >= pace.LADDER[1].scale,
		"Real phone curve uvlt (30->14 fps in fight) cuts geometry without blurring pixels", [pace.level, pace.detail, pace.goal, pace.share])
	# Real iPhone 16 Pro trace hivy (35-43 fps for 20 s, then 13-23 fps for 125 s, non-pixel-bound).
	game.fight._step_left = 0.0
	pace.arrived()
	var hivy_fps := [
		36.6, 37.8, 34.9, 42.6, 35.6, 36.7, 42.9,
		15.8, 23.3, 22.9, 17.2, 17.8, 15.8, 26.2,
		16.4, 17.9, 14.6, 13.1, 12.8, 21.2, 22.2,
		14.6, 19.5, 16.5, 18.2, 19.2, 16.9, 17.1,
		18.1, 19.4, 13.6, 14.6, 15.6, 22.7, 14.7,
		15.9, 14.9, 20.2, 20.6, 18.0, 14.0, 14.6,
		13.8, 15.5, 15.9, 23.3, 19.8, 16.2, 15.6,
	]
	var hivy_ms := func(t: float) -> float:
		var idx := clampi(int(t / 3.0), 0, hivy_fps.size() - 1)
		return 1000.0 / float(hivy_fps[idx])
	var hivy_min_share := 1.0
	var hivy_t := 0.0
	while hivy_t < 144.0:
		var took: float = hivy_ms.call(hivy_t) / 1000.0
		hivy_t += took
		if pace.frame(took): pace._apply(false)
		hivy_min_share = minf(hivy_min_share, pace.share)
	check(pace.detail == pace.LADDER.size() - 1 and pace.goal == 30 and pace.pixels_help == -1 and pace.share >= pace.LADDER[1].scale,
		"Real phone curve hivy learns pixels do not help and keeps sharpness", [pace.level, pace.detail, pace.goal, pace.share, pace.pixels_help, hivy_min_share])
	# One slow second (loading / new place) cuts geometry moderately without blurring to the lowest rung.
	pace.arrived()
	run_applied.call(pace, func(_t: float) -> float: return 16.7, 5.0)
	run_applied.call(pace, func(_t: float) -> float: return 1000.0 / 14.0, 0.9)
	var after_spike_share: float = pace.share
	var after_spike_detail: int = pace.detail
	run_applied.call(pace, func(_t: float) -> float: return 16.7, 4.0)
	check(after_spike_share >= pace.LADDER[1].scale and after_spike_detail < pace.LADDER.size() - 1,
		"Single slow second never plunges to blurriest picture", [after_spike_share, after_spike_detail])
	# If lower rungs bring < 7% after resolution was cut, pace learns pixels do not help and gives sharpness back.
	pace.arrived()
	pace.pixels_help = 1
	pace.bound = "pixels"
	pace._set_state(4, 4, float(pace.LADDER[4].scale))
	pace._scale_cut_from = 1.0
	pace._scale_cut_mean = 0.036
	run_applied.call(pace, func(_t: float) -> float: return 36.0, 8.0)
	check(pace.pixels_help == -1 and pace.bound == "geometry" and pace.share >= pace.LADDER[1].scale,
		"Unhelpful lower-rung pixel cut restores sharpness near level 0-1", [pace.pixels_help, pace.bound, pace.share, pace.detail])
	# pixels_help persists in pace.cfg and governs emergency resolution cuts.
	var px_cfg := "user://pace_px_test.cfg"
	var saved_testing: bool = game.testing
	game.testing = false
	pace.pixels_help = -1
	pace.save_remembered(px_cfg)
	var pace_no_px: Node = preload("res://game/pace.gd").new()
	pace_no_px.game = game
	check(pace_no_px.load_remembered(px_cfg) and pace_no_px.pixels_help == -1, "pixels_help=-1 reloads from pace.cfg", pace_no_px.pixels_help)
	run_applied.call(pace_no_px, func(_t: float) -> float: return 1000.0 / 14.0, 6.0)
	check(pace_no_px.detail == pace_no_px.LADDER.size() - 1 and pace_no_px.share >= pace_no_px.LADDER[1].scale,
		"Remembered pixels_help=-1 keeps sharpness even in emergency", [pace_no_px.detail, pace_no_px.share])
	pace_no_px.pixels_help = 1
	pace_no_px.level = 0
	pace_no_px.detail = 0
	pace_no_px.share = 1.0
	pace_no_px.bound = "pixels"
	pace_no_px.save_remembered(px_cfg)
	var pace_with_px: Node = preload("res://game/pace.gd").new()
	pace_with_px.game = game
	check(pace_with_px.load_remembered(px_cfg) and pace_with_px.pixels_help == 1, "pixels_help=1 reloads from pace.cfg", pace_with_px.pixels_help)
	run_applied.call(pace_with_px, func(_t: float) -> float: return maxf(33.3, 18.0 + 55.0 * pace_with_px.share * pace_with_px.share), 6.0)
	check(pace_with_px.detail >= 4 and pace_with_px.share < pace_with_px.LADDER[1].scale,
		"Remembered pixels_help=1 allows emergency resolution cut when pixels help", [pace_with_px.detail, pace_with_px.share])
	pace_with_px.reset_saved(px_cfg)
	pace_no_px.game = null
	pace_no_px.free()
	pace_with_px.game = null
	pace_with_px.free()
	game.testing = saved_testing
	game.fight._step_left = 1.0
	# Sudden drop to 14 fps right after a 30 Hz hold reaches the lowest rung within 3 s.
	pace.arrived()
	run_applied.call(pace, func(_t: float) -> float: return 33.3, 10.0)
	var res_14: Dictionary = run_applied.call(pace, func(_t: float) -> float: return 1000.0 / 14.0, 6.0)
	check(res_14.reached_bottom >= 0.0 and res_14.reached_bottom <= 3.0 and pace.level == pace.LADDER.size() - 1 and pace.goal == 30 and pace.share >= pace.LADDER[1].scale,
		"14 fps breaks hold and reaches lowest geometry rung within 3 s without blurring", [res_14.reached_bottom, pace.level, pace.detail, pace.goal, pace.share])
	# In a fight, geometry-bound phone probes geometry first without deferring scale.
	pace.arrived()
	var res_fight_geo: Dictionary = run_applied.call(pace, func(_t: float) -> float: return maxf(16.7, 14.0 + 22.0 * (1.0 - pace.detail * 0.20)), 15.0)
	check(not res_fight_geo.unapplied_probe and pace.detail >= 2 and pace.bound == "geometry",
		"Fight probes geometry first without unapplied scale probe", [pace.detail, pace.bound, res_fight_geo.unapplied_probe])
	# 30 Hz display / Low Power Mode cap: stays at even 30 at highest level that holds it,
	# still steps down when overloaded, and recovers level when load eases.
	game.fight._step_left = 0.0
	pace.arrived()
	run_applied.call(pace, func(_t: float) -> float: return 33.3, 20.0)
	check(pace.goal == 30 and pace.level == 0 and pace.share == 1.0,
		"30 Hz cap holds steady 30 at level 0", [pace.goal, pace.level, pace.share])
	run_applied.call(pace, func(_t: float) -> float: return maxf(33.3, 49.0 - float(pace.detail) * 4.0), 20.0)
	check(pace.goal == 30 and pace.detail >= 3,
		"30 Hz cap breaks hold and steps down when 30 cannot hold", [pace.goal, pace.level, pace.detail])
	var stepped_lvl: int = pace.level
	run_applied.call(pace, func(_t: float) -> float: return 33.3, 90.0)
	check(pace.goal == 30 and pace.level < stepped_lvl,
		"30 Hz cap climbs back toward highest level that holds 30", [pace.goal, pace.level, stepped_lvl])
	game.fight._step_left = saved_step
	game.settings.pace(game.get_viewport(), saved_scale)
	pace.game = null
	pace.free()


## What a review of 1 January found.
func _review() -> void:
	# A finger whose end got lost comes back with the same number.
	finger(0, panel.stick + Vector2.UP * 100.)
	check(Input.is_action_pressed("forward"), "Walking")
	finger(0, Vector2(760, 300))
	check(not Input.is_action_pressed("forward"), "A lost finger lets go of the stick")
	finger(0, Vector2(760, 300), false)
	# Tools over a held look stick.
	finger(4, panel._look_at + Vector2(30, 0))
	touch_tap("_more")
	var yaw: float = game.player.yaw
	for i in 5: panel._process(.016)
	check(panel.more and is_equal_approx(game.player.yaw, yaw), "The view rests while the list is open")
	finger(4, panel._look_at, false)
	check(panel.more, "And the list stays open")
	touch_tap("_close")
	# Sliding from Done to Reset means neither.
	game.settings.of("touch_places")["r1"] = Vector2(-300, -140)
	panel.arrange()
	finger(1, panel.boxes._done.get_center())
	finger(1, panel.boxes._reset.get_center(), false)
	check(game.settings.of("touch_places").has("r1") and panel.arranging, "Sliding onto Reset resets nothing")
	touch_tap("_reset")
	touch_tap("_done")
	# A canceled Aim with empty hands was a guard.
	panel._tense = Time.get_ticks_msec() + 60000
	panel._layout()
	touch_down("counter")
	finger(1, Vector2.ZERO, false, true)
	check(not game.fight.locked, "A lost Guard lets the guard down")
	# Breath, whatever Running is set to.
	var p: Node3D = game.player
	give_guns()
	game.draw_rifle(true)
	p.scoped = true
	p.puppet = false
	panel._process(.01)
	for way: bool in [true, false]:
		game.settings.change("hold_run", way)
		touch_down("run")
		p.read_input()
		p.read_input()
		check(p.want_run, "Hold the breath at rest", way)
		finger(1, Vector2.ZERO, false)
		p.read_input()
		check(not p.want_run, "And let it go")
	game.settings.change("hold_run", true)
	finger(0, panel.stick + Vector2.UP * 100.)
	drag(0, panel.stick + Vector2.UP * 190., Vector2(0, -90))
	check(not Input.is_action_pressed("run"), "Walking in the scope costs no breath")
	finger(0, panel.stick, false)
	game.rifle.which = "pistol"
	panel._process(.01)
	check(not panel.boxes.has("scope") and not panel.boxes.has("_fine") and panel.boxes.has("fire"), "A pistol offers no zoom")
	game.rifle.which = "rifle"
	p.scoped = false
	game.draw_rifle(false)
	panel._process(.01)
	_sets()


func _tap_pixel(screen: SubViewport, p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 2
		e.position = p
		e.pressed = down
		screen.push_input(e, false)


func _rapid_tabs() -> void:
	# A real stretched viewport converts physical pixel taps. Alternate
	# sizes *after* opening the map. No draw, idle or physics step between
	# the resize, the journal tap and Back.
	var screen := SubViewport.new()
	screen.size_2d_override_stretch = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	var canvas: Node = game.ui.get_parent()
	canvas.reparent(screen)
	var fingers := Touch.new()
	fingers.game = game
	canvas.add_child(fingers)
	for attempt in 5:
		for pixels: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720)]:
			game.open_book(0)
			screen.size = pixels
			screen.size_2d_override = Vector2i(roundi(pixels.x * 810. / pixels.y), 810)
			# Physical centers of the visible Missions tab in the two
			# layouts. A stale header would miss both of these.
			var tap := Vector2(164, 23) if pixels.x == 844 else Vector2(195, 43)
			_tap_pixel(screen, tap)
			check(game.ui.tab == 1 and game.ui.book.leaf == 1, "Immediate Map to Missions", [pixels, attempt + 1])
			_tap_pixel(screen, Vector2(pixels.x - 25, tap.y))
			check(game.page == "", "Immediate Back", [pixels, attempt + 1])
	fingers.free()
	canvas.reparent(game)
	screen.free()


func _draw_page() -> void:
	game.ui.page._dirty = true
	game.ui.page.queue_redraw()
	for i in 3: await process_frame


## Every list a thumb may meet outside the book: rows of a fingertip, all on the
## screen, and nothing laid over them.
func _fingertips() -> void:
	for screen: Array in [[Vector2(1758, 810), 2.015, 125.], [Vector2(1440, 810), 2.16, 0.], [Vector2(1440, 992), 1.19, 0.]]:
		for page: String in ["title", "practice", "forms", "settings", "controls", "level", "slots", "credits"]:
			game.open(page)
			panel.size = screen[0]
			panel._resize()
			panel._safe.x = maxf(panel._safe.x, screen[2])
			Keys.notch = screen[2]
			panel._last = -1
			panel._layout()
			game.ui.page.size = screen[0]
			await _draw_page()
			var small := ""
			var boxes: Array = game.ui.page._boxes
			for row: Rect2 in boxes:
				if row.size.y < 40. * screen[1]: small = "a row is %d high" % row.size.y
				if not Rect2(Vector2.ZERO, screen[0]).encloses(row): small = "a row is off the screen"
				for id: String in panel.boxes:
					if (panel.boxes[id] as Rect2).intersects(row): small = id + " lies over a row"
				for other: Rect2 in boxes:
					if other != row and other.intersects(row): small = "two rows overlap"
			check(not boxes.is_empty() and small == "", "Fingertip rows on %s at %s" % [page, screen[0]], small)
	Keys.notch = 0.
