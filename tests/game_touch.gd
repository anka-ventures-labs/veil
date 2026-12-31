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
					if other != id and rect.intersects(panel.boxes[other]): good = false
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
	panel.free()
	check(not Keys.touch, "Desktop inputs restored")
