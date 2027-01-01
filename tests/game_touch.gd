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
	touch_tap("_right")
	check(game.ui.page.at == 1, "Navigate to Duel")
	touch_tap("_ok")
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
	give_guns()
	touch_tap("_more")
	touch_tap("slot4")
	check(game.player.armed and panel.boxes.has("scope"), "Equip rifle through Tools")
	touch_down("aim")
	panel._process(.01)
	check(game.player.scoped and panel.boxes.has("zoom_in"), "Hold Aim to see sight controls")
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
	await fresh()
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
	Keys.notch = -1.
	game.ui.settle()
	panel.free()
	check(not Keys.touch, "Desktop inputs restored")
	game.open("")
	_rapid_tabs()
	check(not Keys.touch, "No touch layer left behind")


## What one thumb can do with a gun, and what the player may change.
func _one_thumb() -> void:
	game.settings.change("aim_help", false)
	panel._process(.01)
	check(panel.boxes.has("fire2") and panel.boxes.has("fire"), "A second Fire under the left thumb")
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
	_tap_use()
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
	panel._find_foe(true)
	check(panel._foe == who, "Aim finds the one near the sights")
	for i in 12: panel._snap_to(.016)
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
		for guns in [0, 1, 2]:
			game.player.scoped = guns == 2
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
	pace.game = game
	var run := func(ms: float, frames: int) -> void:
		for i in frames: pace.frame(ms / 1000.)
	run.call(16., 1500)
	check(pace.share == 1., "A quick phone keeps every pixel")
	# Time that follows the number of pixels.
	for i in 1500: pace.frame((12. + 22. * pace.share * pace.share) / 1000.)
	check(pace.share < 1. and pace.share >= pace.LEAST, "A slow picture gets softer", pace.share)
	var low: float = pace.share
	run.call(10., 2500)
	check(pace.share > low, "And sharp again where there is room", pace.share)
	pace.share = 1.
	pace.arrived()
	run.call(33.4, 2000)
	check(pace.share > .99, "A phone that holds 30 by itself keeps its pixels", pace.share)
	pace.share = 1.
	pace.arrived()
	run.call(900., 400)
	check(pace.share == 1., "A hidden tab is not a slow picture")
	pace.free()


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
