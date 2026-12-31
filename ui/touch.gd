extends Control
## Touch owns individual fingers until release, even over another button.
## The game still decides whether e.g. Use means interact, disarm or finish.
const Keys := preload("res://game/controls.gd")
const Ink := preload("res://ui/ink.gd")
const MOVES := ["left", "right", "forward", "back", "run"]
const TOOLS := [
	["slot1","slot2","slot3","slot4","slot5","slot6","slot7","slot8"],
	["horse","whistle","glass","goggles","heal","throw","swap","draw"],
	["map","missions","bag","craft","dress","manual","wait","help"]
]
const MENU := {"_back": KEY_ESCAPE, "_ok": KEY_ENTER, "_up": KEY_UP, "_down": KEY_DOWN,
	"_prev": KEY_Q, "_next": KEY_E, "_travel": KEY_T, "_again": KEY_ENTER, "_skip": KEY_ESCAPE, "_left": KEY_LEFT, "_right": KEY_RIGHT}
const LABELS := {"_back":"Back","_ok":"OK","_up":"Up","_down":"Down","_prev":"Prev",
	"_next":"Next","_travel":"Travel","_again":"Again","_skip":"Skip","_left":"Left","_right":"Right","_more":"Tools","_close":"Close"}
const PANEL := Color("0d191de0")
const EDGE := Color("dec69894")
var game: Node
var boxes := {}
var fingers := {}
var stick := Vector2.ZERO
var knob := Vector2.ZERO
var more := false
var _last_tab := -1
var _last := -1
var _plain := StyleBoxFlat.new()
var _pressed := StyleBoxFlat.new()
var _safe := Vector2.ZERO
var _span := 102.0
var _page := ""
var _previous_mouse := true

static func wanted() -> bool:
	if "--touch" in OS.get_cmdline_user_args(): return true
	if OS.has_feature("web"):
		return JavaScriptBridge.get_interface("window").veilMobile == true
	return OS.has_feature("mobile")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_previous_mouse = Input.emulate_mouse_from_touch
	Input.emulate_mouse_from_touch = false
	Keys.touch = true
	Keys.pad = false
	for style in [_plain, _pressed]:
		style.set_corner_radius_all(35)
		style.set_border_width_all(2)
		style.border_color = EDGE
	_plain.bg_color = PANEL
	_pressed.bg_color = Ink.GOLD
	resized.connect(_resize)
	_resize()


func _exit_tree() -> void:
	reset()
	Keys.touch = false
	Input.emulate_mouse_from_touch = _previous_mouse


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_inside_tree():
		reset()


func reset() -> void:
	for id in fingers.keys(): _release(id, true)
	more = false
	_last = -1
	queue_redraw()


func _resize() -> void:
	reset()
	# Canvas coordinates are based on a height of 810. Leave space for a
	# camera cutout on either side, including after rotating the device.
	_safe = Vector2(clampf((size.x - 1440.) * .20, 20., 112.), 44.)
	_span = clampf(size.y / 8., 98., 106.)
	stick = Vector2(_safe.x + 158., size.y - _safe.y - 168.)
	knob = stick
	_layout()


func _process(_delta: float) -> void:
	if size.x < size.y and game.page == "" and game.player and not game.player.gone:
		game.open("pause")
	_layout()


func _button(id: String, centre: Vector2, w := 1.0) -> void:
	var extent := Vector2(w, 1.) * (_span - 6.)
	boxes[id] = Rect2(centre - extent / 2., extent)


func _layout() -> void:
	if _page != game.page or _last_tab != game.ui.tab:
		_last_tab = game.ui.tab
		reset()
		_page = game.page
	var scoped: bool = game.player != null and game.player.scoped
	var ranged: bool = game.player != null and (game.player.armed or game.player.wields == "crossbow")
	var mode := int(more) + 2 * int(scoped) + 4 * int(ranged) + 8 * int(game.sparring)
	if mode == _last: return
	_last = mode
	boxes.clear()
	queue_redraw()
	if size.x < size.y: return
	var right := size.x - _safe.x - _span / 2.
	var bottom := size.y - _safe.y - _span / 2.
	if _page != "":
		if game.ui.tab >= 0:
			var y := size.y - 46.
			for i in 5:
				var x := size.x * .5 + (i - 2) * 158.
				boxes[["_back", "_prev", "_next", "_up", "_down"][i]] = Rect2(x - 74, y - 38, 148, 76)
			return
		# Leave the picture and subtitles clear in cinematics.
		if _page == "scene":
			_button("_skip", Vector2(right, 59.), 1.24)
			return
		_button("_back", Vector2(_safe.x + 56., bottom), 1.2)
		_button("_ok", Vector2(right, bottom))
		_button("_down", Vector2(right, bottom - _span))
		_button("_up", Vector2(right, bottom - 2. * _span))
		if _page in ["settings", "sound", "map", "practice", "bag", "craft", "clothes", "forms"]:
			_button("_left", Vector2(right, bottom - 4. * _span))
			_button("_right", Vector2(right, bottom - 3. * _span))
		if _page in ["map", "bag", "craft", "clothes"]:
			_button("_prev", Vector2(_safe.x + 56., bottom - 2. * _span), 1.2)
			_button("_next", Vector2(_safe.x + 56., bottom - _span), 1.2)
		if _page == "map" and game.travel.anywhere(): _button("_travel", Vector2(_safe.x + 56., bottom - 3. * _span), 1.2)
		return
	var middle := size.x / 2.
	_button("pause", Vector2(middle - 76., 66.), 1.35)
	_button("_close" if more else "_more", Vector2(middle + 76., 66.), 1.35)
	if more:
		for row in TOOLS.size():
			for col in TOOLS[row].size():
				_button(TOOLS[row][col], Vector2(middle + (col - 3.5) * 149., size.y * .5 + (row - 1) * _span), 1.48)
		if game.sparring: _button("_again", Vector2(middle, bottom), 1.5)
		else: _button("save", Vector2(middle, bottom), 1.5)
		return
	_button("run", Vector2(stick.x - 90., bottom - 2.75 * _span))
	_button("crouch", Vector2(stick.x + 46., bottom - 2.75 * _span), 1.45)
	var rows := [["jump","fire","use"], ["counter","reload","takedown"], ["kill","aim","wheel"]]
	if ranged: rows = [["jump","fire","use"], ["aim","reload","scope"], ["draw","swap","wheel"]]
	if scoped:
		rows = [["lean_left","fire","lean_right"], ["aim","reload","scope"], ["zero_down","zero_up","draw"]]
		_button("zoom_in", Vector2(stick.x + 46., bottom - 3.8 * _span), 1.45)
		_button("zoom_out", Vector2(stick.x - 90., bottom - 3.8 * _span))
	for row in rows.size():
		for col in 3:
			_button(rows[row][col], Vector2(right - (2 - col) * _span * 1.23, bottom - row * _span), 1.22)


func _hit(at: Vector2) -> String:
	for id: String in boxes:
		if boxes[id].has_point(at): return id
	return ""


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return
	get_viewport().set_input_as_handled()
	if size.x < size.y or game.downloading: return
	Keys.pad = false
	_layout()
	var id: int = event.index
	var at: Vector2 = event.position
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			_release(id, event.canceled, at)
			return
		var action := _hit(at)
		if action.is_empty():
			if _page != "": action = "_page"
			elif more: action = "_close"
			elif at.x < size.x * .4 and at.y > size.y * .44: action = "_move"
			else: action = "_look"
		if _owns(action) and action != "_page": return
		fingers[id] = {"action":action, "start":at, "at":at, "drag":false, "scroll":0.}
		if action == "_move": _move(at)
		elif not action.begins_with("_"): _send(action, true)
		queue_redraw()
	elif fingers.has(id):
		var finger: Dictionary = fingers[id]
		if finger.start.distance_to(at) > 16.: finger.drag = true
		match finger.action:
			"_move": _move(at)
			"_look", "wheel":
				if game.wheel_up: game.wheel_at = (game.wheel_at + event.relative).limit_length(120.)
				else: game.view.turn(event.relative * .0021)
			"_page":
				var screen: Control = game.ui.current()
				if screen == game.ui.book and screen.leaf == 0 and screen._chart().has_point(finger.start):
					for other: Dictionary in fingers.values():
						if is_same(other, finger) or other.action != "_page": continue
						other.drag = true
						finger.drag = true
						screen.pinch(at.distance_to(other.at) / maxf(1., finger.at.distance_to(other.at)), (at + other.at) * .5)
						finger.at = at
						return
					finger.at = at
					screen.point(at, event.relative, true)
				elif _page in ["settings", "sound"] and absf(at.x - finger.start.x) > absf(at.y - finger.start.y):
					screen.point(at, event.relative, true)
				else:
					finger.scroll += event.relative.y
					if absf(finger.scroll) > 68.:
						if game.ui.tab == 0: screen.move(Vector2i(0, -int(signf(finger.scroll))))
						else: screen.wheel(-int(signf(finger.scroll)))
						finger.scroll = 0.


func _owns(action: String) -> bool:
	for f: Dictionary in fingers.values():
		if f.action == action: return true
	return false


func _move(at: Vector2) -> void:
	var v := ((at - stick) / 110.).limit_length()
	knob = stick + v * 92.
	var strengths := [-v.x, v.x, -v.y, v.y]
	for i in 4:
		if strengths[i] > .08: Input.action_press(MOVES[i], strengths[i])
		else: Input.action_release(MOVES[i])
	if game.settings.of("hold_run") and not _owns("run"):
		if at.distance_to(stick) > 138.: Input.action_press("run")
		else: Input.action_release("run")
	queue_redraw()


func _send(action: String, down: bool) -> void:
	if down: Input.action_press(action)
	else: Input.action_release(action)
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	e.strength = 1. if down else 0.
	game._unhandled_input(e)


func _release(id: int, canceled: bool, at := Vector2.ZERO) -> void:
	if not fingers.has(id): return
	var finger: Dictionary = fingers[id]
	fingers.erase(id)
	var action: String = finger.action
	queue_redraw()
	if action == "_move":
		knob = stick
		for key in MOVES:
			if not _owns(key): Input.action_release(key)
	elif not action.begins_with("_"):
		if canceled or game.page != _page:
			Input.action_release(action)
			if action == "wheel" and game.wheel_up:
				game.wheel_at = Vector2.ZERO
				game._wheel(false)
			if action == "counter" and game.fight: game.fight.lock(false)
			if action == "use": game._using = {}
			if action == "throw" and game.throwing: game.throwing.cancel()
			if action == "fire" and game.rifle:
				game.rifle.let_go()
				game.throwing.cancel()
			if action == "aim" and game.player:
				game.player.scoped = false
				game.bow.raise(false)
			if action == "takedown" and game.fight: game.fight.release_grab()
		else: _send(action, false)
		if more: more = false
	elif canceled or game.page != _page: return
	elif action == "_page":
		var screen: Control = game.ui.current()
		if not finger.drag:
			if game.ui.header_click(at): return
			if _page == "scene": screen.choose()
			else:
				screen.point(at, Vector2.ZERO, false)
				screen.click(at)
		screen.let_go()
	elif action == "_more" or action == "_close": more = action == "_more"
	elif MENU.has(action) and _hit(at) == action:
		if game.ui.tab >= 0:
			if game.ui.page.visible and game.ui.page.catching != "" and action != "_back": return
			match action:
				"_back": game.ui.current().back()
				"_prev": game.ui.cycle(-1)
				"_next": game.ui.cycle(1)
				"_up", "_down": game.ui.current().move(Vector2i(0, -1 if action == "_up" else 1))
			_layout()
			return
		var e := InputEventKey.new()
		e.keycode = MENU[action]
		e.physical_keycode = e.keycode
		e.pressed = true
		game._unhandled_input(e)
	_layout()


func _draw() -> void:
	if size.x < size.y:
		draw_rect(Rect2(Vector2.ZERO, size), Color("101718f5"))
		draw_string(Ink.SERIF, Vector2(0., size.y / 2.), "Rotate to landscape to play", HORIZONTAL_ALIGNMENT_CENTER, size.x, 54, Ink.PAPER)
		return
	if more: draw_rect(Rect2(Vector2.ZERO, size), Color("08141980"))
	elif _page.is_empty():
		draw_circle(stick, 117., Color("0e161b61"))
		draw_arc(stick, 117., 0., TAU, 64, EDGE, 3., true)
		draw_circle(knob, 47., Color("f4d7a99e"))
	for id: String in boxes:
		var box: Rect2 = boxes[id]
		var held := _owns(id)
		var label: String = LABELS.get(id, Keys.TOUCH.get(id, id.capitalize()))
		if id == "jump" and game.player and not game.sparring and not game.fight.in_exchange(): label = "Jump"
		if id == "fire" and game.player and (game.player.armed or game.player.wields == "crossbow"): label = "Fire"
		if id == "reload" and game.player and (game.player.armed or game.player.wields == "crossbow"): label = "Reload"
		draw_style_box(_pressed if held else _plain, box.grow(-2.))
		var pt := 26
		while pt > 16 and Ink.BOLD.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > box.size.x - 13.: pt -= 1
		draw_string(Ink.BOLD, Vector2(box.position.x, box.get_center().y + pt * .34), label, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, pt, Ink.INK if held else Ink.PAPER)
