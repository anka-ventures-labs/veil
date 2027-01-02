extends Control
## Touch owns individual fingers until release, even over another button.
## The game still decides whether e.g. Use means interact, disarm or finish.
##
## What he does now sits round the right thumb: one large button that uses,
## strikes or fires, and a few beside it. A finger that holds any of them and
## moves also turns the view, so that one thumb can shoot and follow. The player
## can move every button (`arrange`) and choose their size, see Settings.
##
## Every activity has its own short set: walking, a fight, a gun, a gun at the
## eye, the saddle. What is of use only at times (Use, Cut, Put away, Reload at
## the eye) comes and goes with its use, always in the same place. What is rarely
## needed waits under More or, at the eye, under Adjust. In a scope two fingers
## zoom. One thumb walks and runs: over
## the rim of the stick he runs, and a tap on Run, or a push up to it, keeps him
## running. Every prompt on the screen can be pressed, and a quick swipe dodges.
const Keys := preload("res://game/controls.gd")
const Ink := preload("res://ui/ink.gd")
const Art := preload("res://ui/touch_icons.gd")
const LayerCache := preload("res://ui/layer_cache.gd")
const MOVES := ["left", "right", "forward", "back", "run"]
const TOOLS := [
	["slot1","slot2","slot3","slot4","slot5","slot6","slot7","slot8"],
	["horse","whistle","glass","goggles","heal","throw","swap","draw"],
	["map","missions","bag","craft","dress","manual","wait","help"]
]
const MENU := {"_back": KEY_ESCAPE, "_ok": KEY_ENTER, "_up": KEY_UP, "_down": KEY_DOWN,
	"_prev": KEY_Q, "_next": KEY_E, "_travel": KEY_T, "_again": KEY_ENTER, "_skip": KEY_ESCAPE, "_left": KEY_LEFT, "_right": KEY_RIGHT}
const LABELS := {"_back":"Back","_ok":"OK","_up":"Up","_down":"Down","_prev":"Previous",
	"_next":"Next","_travel":"Travel","_again":"Restart","_skip":"Skip","_left":"Left","_right":"Right","_more":"More","_close":"Close",
	"_done":"Done","_reset":"Reset","_fine":"Adjust"}
## Where the middle of each button stands from the lower corner on its side, and
## how large it is, at the size that suits a phone held in two hands.
const SPOTS := {
	"main": [1, Vector2(-100, -104), 84.0],
	"r1": [1, Vector2(-262, -104), 52.0], "r2": [1, Vector2(-215, -219), 52.0], "r3": [1, Vector2(-100, -266), 52.0],
	"s1": [1, Vector2(-384, -104), 52.0], "s2": [1, Vector2(-362, -213), 52.0], "s3": [1, Vector2(-301, -305), 52.0],
	"s4": [1, Vector2(-209, -366), 52.0], "s5": [1, Vector2(-100, -388), 52.0],
	"look": [1, Vector2(-530, -112), 66.0],
	"stick": [-1, Vector2(158, -168), 117.0],
	"run": [-1, Vector2(94, -348), 52.0], "crouch": [-1, Vector2(270, -375), 52.0],
}
## What those buttons do while his hands are empty or hold a blade, a gun, a
## gun at the eye, or the reins.
const CALM := {"main":"use", "r1":"jump", "r2":"crouch", "r3":"fire", "s5":"wheel"}
const FIGHT := {"main":"fire", "r1":"jump", "r2":"counter", "r3":"reload", "s1":"takedown", "s2":"kill", "s3":"use", "s5":"wheel", "crouch":"crouch"}
const SHOOT := {"main":"fire", "r1":"jump", "r2":"aim", "r3":"reload", "s1":"draw", "s3":"use", "s5":"wheel", "crouch":"crouch"}
const SIGHTS := {"main":"fire", "r1":"scope", "r2":"aim", "r3":"reload", "s5":"_fine", "run":"run"}
## What Adjust adds to the last.
const FINE := {"s1":"lean_left", "s2":"lean_right", "s3":"zero_down", "s4":"zero_up", "crouch":"crouch"}
const RIDE := {"main":"fire", "r1":"jump", "r2":"aim", "s3":"use", "s5":"wheel", "crouch":"crouch"}
## Past this from the middle of the stick he runs. Its ring has 117.
const RUN_AT := 122.0
## Where Run stands above the stick, and how large it is.
const RUN_UP := Vector2(0, -190)
const RUN_R := 42.0
## A swipe: so far within so many milliseconds.
const SWIPE := 62.0
const SWIPE_MS := 190
const PANEL := Color("0d191de0")
const EDGE := Color("dec69894")
var game: Node
var boxes := {}
## Round buttons: id to [middle, radius]. Their boxes are in `boxes` as well.
var rounds := {}
## The buttons can be dragged about instead of pressed.
var arranging := false
var fingers := {}
var stick := Vector2.ZERO
var knob := Vector2.ZERO
var more := false
var _last_tab := -1
var _last := -1
var _plain := StyleBoxFlat.new()
var _pressed := StyleBoxFlat.new()
var _home := Vector2.ZERO
var _look_at := Vector2.ZERO
var _look_knob := Vector2.ZERO
var _scale := 1.
var _safe := Vector2.ZERO
var _frame := ""
var _asked := 0.
var _said := -1
## The buttons, apart from the moving stick knobs, cached into one texture so
## resting play and walking do not re-submit dozens of draws every frame.
var _face: Control
var _cache: LayerCache
var _face_dirty := true
var _cache_sig := ""
static var _knob_tex: ImageTexture
var _since := 0.
## Nobody to fight: what only a fight needs steps back.
var _calm := false
## When the fight's buttons may go again, in milliseconds.
var _tense := 0
## The rarer controls of the scope are out.
var fine := false
## He runs on without a thumb on the stick.
var running := false
## The page says the phone stands upright, and covers the game meanwhile.
var upright := false
var _told_upright: JavaScriptObject
## A test says here what screen this is, and what lies under a finger.
var told := ""
var found := Callable()
var _foe: Node3D
var _foe_at := 0.
var _snap := 0.
var _shots := -1
var _health := -1.
var _blow := 0.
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
	_cache = LayerCache.new(_draw_buttons, 2048)
	if _cache.is_active():
		_cache.show_behind_parent = true
		add_child(_cache)
		_face = _cache.canvas
	else:
		_cache.free()
		_cache = null
		_face = Control.new()
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_face)
		_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_face.draw.connect(_draw_buttons)
	resized.connect(_resize)
	if OS.has_feature("web"):
		_told_upright = JavaScriptBridge.create_callback(func(args: Array) -> void:
			upright = bool(args[0])
			_asked = 10.)
		JavaScriptBridge.get_interface("window").veilUpright(_told_upright)
	_resize()


func _exit_tree() -> void:
	reset()
	Keys.touch = false
	Keys.notch = 0.
	Input.emulate_mouse_from_touch = _previous_mouse


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_inside_tree():
		reset()


func reset() -> void:
	_stop_running()
	for id in fingers.keys(): _release(id, true)
	more = false
	_last = -1
	_snap = 0.
	_again()


func _again() -> void:
	_face_dirty = true
	queue_redraw()
	if _cache == null: _face.queue_redraw()


func _resize() -> void:
	reset()
	_since = 0.
	_frame = _screen()
	# Top, right, bottom and left of what a notch, a rounded corner or the bar
	# along the bottom takes, then the size of the page, all in points.
	var points := _frame.split_floats(",")
	var unit := 2.08
	Keys.notch = 0.
	var foot := 44.
	if points.size() == 6 and points[5] > 0.:
		unit = size.y / points[5]
		Keys.notch = maxf(points[1], points[3]) * unit
		foot = maxf(28., points[2] * unit + 6.)
	_safe = Vector2(Keys.side(size.x, 20.), foot)
	_span = clampf(size.y / 8., 98., 106.)
	# A thumb is as long on a tablet as on a phone: count in points there.
	_scale = minf(clampf(unit / 2.08, .72, 1.12), (size.y * .6 - foot) / 440.) * float(game.settings.of("touch_size"))
	_home = _spot("stick")
	stick = _home
	knob = stick
	_look_at = _spot("look")
	_look_knob = _look_at
	_layout()
	if game.ui and game.ui.hud:
		game.ui.settle()
		game.ui.hud._thumbs = (size.x - _safe.x - _look_at.x + SPOTS.look[2] * _scale + 20.) if game.settings.of("look_stick") else -SPOTS.s1[1].x * _scale + 72.
		game.ui.hud._layout()


## What the page knows about this screen, or "" outside a browser.
func _screen() -> String:
	if not OS.has_feature("web"): return told
	var page: Variant = JavaScriptBridge.get_interface("window").veilScreen()
	return page if page is String else ""


func _spot(id: String) -> Vector2:
	var row: Array = SPOTS[id]
	var moved: Variant = (game.settings.of("touch_places") as Dictionary).get(id)
	var corner := Vector2(_safe.x if row[0] < 0 else size.x - _safe.x, size.y - _safe.y)
	var at: Vector2 = corner + (moved if moved is Vector2 else row[1]) * _scale
	var r: float = row[2] * _scale + 6.
	return at.clamp(Vector2(r, r), (size - Vector2(r, r)).max(Vector2(r, r)))


func _process(delta: float) -> void:
	_asked += delta
	_since += delta
	if _asked > (1. if _since < 6. else 5.):
		# Safari tells about the notch a little after the phone has turned.
		_asked = 0.
		if _frame != _screen(): _resize()
	if (upright or size.x < size.y) and game.page == "" and game.player and not game.player.gone:
		game.open("pause")
	_layout()
	_watch()
	_sync_cache()
	_feel()
	if game.page != "" or game.player == null or arranging: return
	# Slow motion holds the world back, not the hand.
	var dt := minf(delta / maxf(Engine.time_scale, .05), .05)
	if _owns("_turn") and not more and not game.player.puppet:
		var v := (_look_knob - _look_at) / (40. * _scale)
		if v.length() > .12: _turn(v * v.length() * Vector2(3., 1.9) * dt)
	_snap_to(dt)


func _button(id: String, centre: Vector2, w := 1.0) -> void:
	var extent := Vector2(w, 1.) * (_span - 6.)
	boxes[id] = Rect2(centre - extent / 2., extent)


func _round(id: String, spot: String) -> void:
	var r: float = SPOTS[spot][2] * _scale
	var at := _spot(spot)
	rounds[id] = [at, r]
	boxes[id] = Rect2(at - Vector2(r, r), Vector2(r, r) * 2.)


func _layout() -> void:
	if _page != game.page or _last_tab != game.ui.tab:
		_last_tab = game.ui.tab
		arranging = false
		reset()
		_page = game.page
		# Sizes and sides may have been changed on the page that was left.
		if _page == "" and not arranging:
			_resize()
			return
	var p: Node3D = game.player
	var scoped: bool = p != null and p.scoped
	var ranged: bool = p != null and (p.armed or p.wields == "crossbow")
	var rides: bool = p != null and game.riding != null and game.riding.on != null
	var glass: bool = game.rifle != null and game.rifle.which == "rifle"
	_calm = _at_ease(p, ranged or scoped or rides)
	if not (scoped and glass): fine = false
	var grips: bool = p != null and not scoped and (p.holding != null or _calls("takedown"))
	var uses: bool = _calls("use")
	var cuts: bool = p != null and (p.holding != null or not _calm and game.has_hand("knife"))
	var safe: bool = Time.get_ticks_msec() >= _tense
	var fights: bool = game.sparring or game.fight.on()
	var spent: bool = scoped and game.rifle.gun.magazine < game.rifle.sheet.feed.rounds
	var drawn: bool = p != null and p.drawn
	var mode := 1024 * int(uses) + 2048 * int(cuts) + 4096 * int(safe) + 8192 * int(fights) + 16384 * int(spent) + 32768 * int(drawn) + 65536 * int(fine) + 512 * int(grips) + 256 * int(p != null and p.holding != null) + 128 * int(_calm) + 64 * int(glass) + int(more) + 2 * int(scoped) + 4 * int(ranged) + 8 * int(game.sparring) + 16 * int(rides) + 32 * int(arranging)
	if mode == _last: return
	_last = mode
	boxes.clear()
	rounds.clear()
	_again()
	if size.x < size.y: return
	var middle := size.x / 2.
	if arranging:
		for spot: String in SPOTS: _round(spot, spot)
		_button("_done", Vector2(middle + 90., 66.), 1.6)
		_button("_reset", Vector2(middle - 90., 66.), 1.6)
		return
	var right := size.x - _safe.x - _span / 2.
	var bottom := size.y - _safe.y - _span / 2.
	if _page != "":
		if game.ui.tab >= 0: return
		# Leave the picture and subtitles clear in cinematics.
		if _page == "scene":
			_button("_skip", Vector2(right, 59.), 1.24)
			return
		# Rows are as big as a fingertip, and a sheet turns where it is tapped.
		# Only a book without its tabs needs more than Back.
		if _page in ["title", "read", "epilogue", "tale"]: return
		_button("_back", Vector2(_safe.x + 56., bottom), 1.2)
		if game.ui.current() == game.ui.page: return
		_button("_ok", Vector2(right, bottom))
		_button("_down", Vector2(right, bottom - _span))
		_button("_up", Vector2(right, bottom - 2. * _span))
		if _page in ["map", "bag", "craft", "clothes"]:
			_button("_left", Vector2(right, bottom - 4. * _span))
			_button("_right", Vector2(right, bottom - 3. * _span))
			_button("_prev", Vector2(_safe.x + 56., bottom - 2. * _span), 1.2)
			_button("_next", Vector2(_safe.x + 56., bottom - _span), 1.2)
		if _page == "map" and game.travel.anywhere(): _button("_travel", Vector2(_safe.x + 56., bottom - 3. * _span), 1.2)
		return
	_button("pause", Vector2(middle - 76., 66.), 1.35)
	_button("_close" if more else "_more", Vector2(middle + 76., 66.), 1.35)
	if more:
		for row in TOOLS.size():
			for col in TOOLS[row].size():
				_button(TOOLS[row][col], Vector2(middle + (col - 3.5) * 149., size.y * .5 + (row - 1) * _span), 1.48)
		if game.sparring: _button("_again", Vector2(middle, bottom), 1.5)
		else: _button("save", Vector2(middle, bottom), 1.5)
		return
	# A pistol has sights and no glass: nothing to zoom or to turn.
	var now: Dictionary = (SIGHTS if scoped and glass else (SHOOT if ranged or scoped else (RIDE if rides else (CALM if _calm else FIGHT)))).duplicate()
	var eye: bool = scoped and glass
	if eye:
		if fine: now.merge(FINE)
		if not spent: now.erase("r3")
	elif not rides:
		if not _calm and not uses: now.erase("s3")
		if ranged and not (safe and p.armed): now.erase("s1")
		# Getting low is for hiding, not for when he is found.
		if not _calm and not ranged and fights: now.erase("crouch")
		if not _calm and not ranged and not cuts: now.erase("s2")
		if grips:
			now.s1 = "takedown"
			if p.holding: now.s2 = "kill"
	elif ranged: now.erase("s1")
	# A crossbow at the cheek has a closer look too.
	if drawn and not rides: now.r1 = "scope"
	if not game.settings.of("hold_run"): now.run = "run"
	for spot: String in now:
		_round(now[spot], spot)


## How far to the right there is room between two heights, for what is written
## in the middle of the screen.
func clear_to(from: float, to: float) -> float:
	var room := size.x
	var about: Array = rounds.values()
	if _looks(): about.append([_look_at, SPOTS.look[2] * _scale])
	for row: Array in about:
		if row[0].x > size.x * .5 and row[0].y + row[1] > from and row[0].y - row[1] < to: room = minf(room, row[0].x - row[1])
	return room


func _hit(at: Vector2) -> String:
	var best := ""
	var least := INF
	for id: String in boxes:
		if rounds.has(id):
			# A little beyond the rim still counts, for the nearest of them.
			var d: float = at.distance_to(rounds[id][0]) - rounds[id][1]
			if d < minf(10., least):
				least = d
				best = id
		elif boxes[id].has_point(at): return id
	return best


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return
	get_viewport().set_input_as_handled()
	var id: int = event.index
	var at: Vector2 = event.position
	# A finger always gets up, also while the screen turns or a journey loads.
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			_release(id, event.canceled, at)
			return
		# The browser lost the end of the last touch with this number.
		if fingers.has(id): _release(id, true)
	if size.x < size.y or game.downloading: return
	Keys.pad = false
	_layout()
	if event is InputEventScreenTouch:
		var hit := _hit(at)
		if arranging:
			fingers[id] = {"action": "_drag" if rounds.has(hit) else hit, "id": hit, "start": at, "at": at, "drag": false, "scroll": 0.}
			_again()
			return
		var action := hit
		if action.is_empty():
			if _page != "": action = "_page"
			elif more: action = "_close"
			elif _looks() and at.distance_to(_look_at) < SPOTS.look[2] * _scale + 14.: action = "_turn"
			elif _offers_run() and at.distance_to(_home + RUN_UP * _scale) < (RUN_R + 12.) * _scale: action = "_run"
			else:
				action = _prompt(at)
				if action.is_empty(): action = "_move" if at.distance_to(_home) < 170. * _scale or (at.x < size.x * .4 and at.y > size.y * .44 and not _zooms()) else "_look"
		if _owns(action) and action != "_page" and not (action == "_look" and _zooms()): return
		if action == "_page": at -= game.ui.current().position
		fingers[id] = {"action":action, "start":at, "at":at, "drag":false, "scroll":0., "since":Time.get_ticks_msec(), "prompt":hit.is_empty()}
		if action == "_move":
			# Beside the ring the stick comes to the thumb.
			_stop_running()
			if at.distance_to(_home) > 117. * _scale: stick = at
			_move(at)
		elif action == "_run":
			if running: _stop_running()
			else: _run_on()
		elif action == "_turn": _look_knob = _look_at + (at - _look_at).limit_length(40. * _scale)
		if not action.begins_with("_"):
			var aimed := _aims()
			_send(action, true)
			if action == "aim" and not aimed and _aims(): _find_foe(true)
		_again()
	elif fingers.has(id):
		var finger: Dictionary = fingers[id]
		if finger.action == "_page": at -= game.ui.current().position
		if finger.start.distance_to(at) > 16.: finger.drag = true
		match finger.action:
			"_move":
				finger.at = at
				_move(at)
			"_turn":
				_look_knob = _look_at + (at - _look_at).limit_length(40. * _scale)
				queue_redraw()
			"_drag":
				var row: Array = SPOTS[finger.id]
				var corner := Vector2(_safe.x if row[0] < 0 else size.x - _safe.x, size.y - _safe.y)
				var r: float = row[2] * _scale + 6.
				var to: Vector2 = (rounds[finger.id][0] + event.relative).clamp(Vector2(r, r), size - Vector2(r, r))
				(game.settings.of("touch_places") as Dictionary)[finger.id] = (to - corner) / _scale
				_last = -1
			"_look", "wheel":
				if finger.action == "_look" and _pinch(finger, at): return
				if game.wheel_up: game.wheel_at = (game.wheel_at + event.relative).limit_length(120.)
				elif finger.action == "_look": _swipe(finger, at, event.relative)
				elif finger.drag: _turn(event.relative * .0021)
			"_page":
				var screen: Control = game.ui.current()
				if screen == game.ui.book and screen.leaf == 0 and screen._chart().has_point(finger.start) and not screen.panel_at(finger.start):
					for other: Dictionary in fingers.values():
						if is_same(other, finger) or other.action != "_page": continue
						other.drag = true
						finger.drag = true
						screen.pinch(at.distance_to(other.at) / maxf(1., finger.at.distance_to(other.at)), (at + other.at) * .5)
						finger.at = at
						return
					finger.at = at
					screen.point(at, event.relative, true)
				elif screen == game.ui.book and screen.detail_at(finger.start):
					screen.scroll_detail(-event.relative.y)
				elif _page in ["settings", "sound"] and absf(at.x - finger.start.x) > absf(at.y - finger.start.y):
					screen.point(at, event.relative, true)
				else:
					finger.scroll += event.relative.y
					if absf(finger.scroll) > 68.:
						if game.ui.tab == 0: screen.move(Vector2i(0, -int(signf(finger.scroll))))
						else: screen.wheel(-int(signf(finger.scroll)))
						finger.scroll = 0.
			_:
				# The thumb that holds a button also turns the view.
				if not finger.action.begins_with("_") and finger.drag and _page == "" and not more: _turn(event.relative * .0021)


## Two fingers on the picture of a scope bring it closer or farther.
func _pinch(finger: Dictionary, at: Vector2) -> bool:
	var was: Vector2 = finger.at
	finger.at = at
	if not _zooms(): return false
	for other: Dictionary in fingers.values():
		if is_same(other, finger) or other.action != "_look": continue
		other.drag = true
		finger.drag = true
		game.rifle.zoom_by(at.distance_to(other.at) / maxf(1., was.distance_to(other.at)))
		return true
	return false


func _zooms() -> bool:
	return _page == "" and not more and game.player != null and game.player.scoped and game.rifle.arm.scope != null


## The player's own hand comes before any help.
func _turn(by: Vector2) -> void:
	_snap = 0.
	game.view.turn(_held_back(by))


func _aims() -> bool:
	return game.player.scoped or game.player.drawn


func _owns(action: String) -> bool:
	for f: Dictionary in fingers.values():
		if f.action == action: return true
	return false


func _move(at: Vector2) -> void:
	var v := ((at - stick) / (110. * _scale)).limit_length()
	knob = stick + v * 92. * _scale
	var strengths := [-v.x, v.x, -v.y, v.y]
	for i in 4:
		if strengths[i] > .08: Input.action_press(MOVES[i], strengths[i])
		else: Input.action_release(MOVES[i])
	# In the scope the same action holds his breath: only its own button does that.
	if game.player.scoped:
		if not _owns("run"): Input.action_release("run")
	elif game.settings.of("hold_run") and not _owns("run"):
		var far := at.distance_to(stick) > RUN_AT * _scale
		if far: Input.action_press("run")
		else: Input.action_release("run")
		# Pushed up onto Run he goes on by himself when the thumb leaves.
		var was := running
		running = far and _offers_run() and at.distance_to(stick + RUN_UP * _scale) < (RUN_R + 16.) * _scale
		if running and not was and game.settings.of("buzz"): Input.vibrate_handheld(15)
	queue_redraw()


func _send(action: String, down: bool) -> void:
	# After the closest comes the widest again. Lower puts the gun down.
	if action == "scope" and _zooms():
		if down and not game.rifle.zoom_on(): game.rifle.zoom_to(0)
		return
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
	_again()
	if finger.has("id"):
		if canceled or finger.action == "_drag": return
		if _hit(at) != finger.id: return
		if finger.id == "_done": _arranged()
		elif finger.id == "_reset":
			(game.settings.of("touch_places") as Dictionary).clear()
			_last = -1
			_layout()
		return
	if action == "_move":
		stick = _home
		knob = stick
		for key in MOVES:
			if not _owns(key): Input.action_release(key)
		if running and not canceled: _run_on()
		else: running = false
	elif not action.begins_with("_"):
		if canceled or game.page != _page:
			Input.action_release(action)
			if action == "wheel" and game.wheel_up:
				game.wheel_at = Vector2.ZERO
				game._wheel(false)
			if action in ["counter", "aim"] and game.fight: game.fight.lock(false)
			if action == "counter" and game.brawls: game.brawls.marked = null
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
	elif action == "_turn": _look_knob = _look_at
	elif canceled or game.page != _page: return
	elif action == "_hold":
		if not finger.drag and game.reach.use.has("hold"): game.use_this(game.reach.use.hold[1])
	elif action == "_look":
		if not finger.drag and Time.get_ticks_msec() - finger.since < 350: _tap(at)
	elif action == "_page":
		var screen: Control = game.ui.current()
		at -= screen.position
		if not finger.drag:
			if game.ui.header_click(at): return
			if _page == "scene": screen.choose()
			else:
				screen.point(at, Vector2.ZERO, false)
				screen.click(at)
		screen.let_go()
	elif action == "_more":
		# Whatever the other thumb holds ends before the list covers it.
		reset()
		more = true
	elif action == "_close": more = false
	elif action == "_fine":
		if _hit(at) == action: fine = not fine
	elif MENU.has(action) and (_hit(at) == action or finger.get("prompt", false)):
		var e := InputEventKey.new()
		e.keycode = MENU[action]
		e.physical_keycode = e.keycode
		e.pressed = true
		game._unhandled_input(e)
	_layout()


## The look stick would cover the picture of a scope. There he aims by swiping.
func _looks() -> bool:
	return game.settings.of("look_stick") and _page == "" and not more and not _zooms()


## A prompt in the middle of the screen can be pressed like its button.
func _prompt(at: Vector2) -> String:
	if _page != "" or more or game.player.scoped or game.wheel_up or game.glass_up > 0 or not game.ui.hud.visible: return ""
	# The one drawn last lies on top.
	for i in range(game.ui.hud.prompts.size() - 1, -1, -1):
		if game.ui.hud.prompts[i][0].has_point(at): return game.ui.hud.prompts[i][1]
	return ""


## Nobody to fight, for a while already, and nothing in his hands to shoot with.
func _at_ease(p: Node3D, busy: bool) -> bool:
	if p == null: return false
	if game.sparring or game.fight.on() or is_instance_valid(game.brawls.marked) or game.watch.hunted(): _tense = Time.get_ticks_msec() + 2500
	return not busy and Time.get_ticks_msec() >= _tense


func _offers_run() -> bool:
	return game.settings.of("hold_run") and _page == "" and not more and not arranging and game.player != null and not game.player.scoped


## Straight on, and the other thumb steers, until the stick is touched.
func _run_on() -> void:
	running = true
	Input.action_press("forward", 1.)
	Input.action_press("run")
	_again()


func _stop_running() -> void:
	if not running: return
	running = false
	for key in MOVES: if not _owns(key): Input.action_release(key)
	_again()


## A quick swipe dodges that way. A slow one turns the view, as everywhere else.
func _swipe(finger: Dictionary, at: Vector2, by: Vector2) -> void:
	if finger.get("spent", false): return
	if not finger.has("held"): finger.held = Vector2.ZERO
	var young: bool = Time.get_ticks_msec() - finger.since < SWIPE_MS
	if not young or not game.settings.of("swipe") or _calm or game.player.armed or not (game.fight.in_exchange() or game.bolts.can_slip()):
		_turn((finger.held + by) * .0021)
		finger.held = Vector2.ZERO
		return
	finger.held += by
	var way: Vector2 = at - finger.start
	if way.length() < SWIPE * _scale: return
	finger.spent = true
	_press_ways(way.normalized())
	_send("jump", true)
	_send("jump", false)
	_press_ways(Vector2.ZERO)
	for f: Dictionary in fingers.values(): if f.action == "_move": _move(f.at)


func _press_ways(v: Vector2) -> void:
	var strengths := [-v.x, v.x, -v.y, v.y]
	for i in 4:
		if strengths[i] > .08: Input.action_press(MOVES[i], strengths[i])
		else: Input.action_release(MOVES[i])


## A short touch on a door, a chest or somebody near does what Use would.
func _tap(at: Vector2) -> void:
	if not game.settings.of("tap_use") or game.wheel_up: return
	var thing: Dictionary = found.call(at, 95.) if found.is_valid() else game.reach.under(at, 95. * minf(1., _scale))
	if not thing.is_empty(): game.use_this(thing.act)


## Whom the gun points at, or nearly. Only those it is meant for.
func _find_foe(snap := false) -> void:
	_foe = null
	if not game.settings.of("aim_help"): return
	var p: Node3D = game.player
	if not p.armed and p.wields != "crossbow" and not p.scoped: return
	var eye: Vector3 = p.eye()
	var ahead := Vector3.FORWARD.rotated(Vector3.RIGHT, p.pitch).rotated(Vector3.UP, p.yaw)
	var least := INF
	for them: Array in [game.watch.guards, game.brawls.fighters]:
		for who: Variant in them:
			if not is_instance_valid(who) or not who.visible or not who.up() or game.friendly(who): continue
			var to: Vector3 = _chest(who) - eye
			var far := to.length()
			if far < 1. or far > (60. if snap else 400.): continue
			var off := ahead.angle_to(to / far)
			var cone := (.16 if snap else _cone(far))
			if off > cone or off >= least or not _in_view(eye, who): continue
			least = off
			_foe = who
	if snap and _foe: _snap = .18


## Nothing between them, smoke included.
func _in_view(eye: Vector3, who: Node3D) -> bool:
	return game.clear(eye, _chest(who)) and not game.throwing.veiled(eye, _chest(who))


func _cone(far: float) -> float:
	return atan(.75 / far) + deg_to_rad(float(game.view.fov)) * .022


static func _chest(who: Node3D) -> Vector3:
	return who.global_position + Vector3.UP * 1.25


## The view turns slower across an enemy, as a thumb is less steady than a mouse.
func _held_back(by: Vector2) -> Vector2:
	var now := Time.get_ticks_msec() / 1000.
	if now - _foe_at > .1:
		_foe_at = now
		if _snap <= 0.: _find_foe()
	if _foe == null or not is_instance_valid(_foe) or not _foe.up(): return by
	var p: Node3D = game.player
	var to: Vector3 = _chest(_foe) - p.eye()
	var ahead := Vector3.FORWARD.rotated(Vector3.RIGHT, p.pitch).rotated(Vector3.UP, p.yaw)
	return by * lerpf(.5, 1., smoothstep(.35, 1., ahead.angle_to(to) / _cone(to.length())))


## Aim brings the sights most of the way to whoever stood near them.
func _snap_to(dt: float) -> void:
	if _snap <= 0.: return
	_snap -= dt
	var p: Node3D = game.player
	if _foe == null or not is_instance_valid(_foe) or not _foe.up() or p.puppet or not _aims():
		_snap = 0.
		return
	var to: Vector3 = (_chest(_foe) - p.eye()).normalized()
	var k := 1. - exp(-14. * dt)
	p.yaw = wrapf(p.yaw + wrapf(atan2(-to.x, -to.z) - p.yaw, -PI, PI) * k, -PI, PI)
	p.pitch = clampf(p.pitch + (asin(clampf(to.y, -1., 1.)) - p.pitch) * k, -1.4, 1.35)


## A phone that can shakes a little: a shot, a blow that lands, a wound.
func _feel() -> void:
	if game.state == null or game.player == null or game.view == null: return
	var shots := int(game.state.tally.shots)
	var health := float(game.state.health)
	var blow := float(game.view._punch)
	var much := 0
	if _page == "" and not game.player.gone:
		if _shots >= 0 and shots > _shots: much = 40 if game.rifle.which == "rifle" else 22
		if blow > _blow + .02: much = maxi(much, roundi(lerpf(12., 45., clampf(blow, 0., 1.))))
		if _health >= 0. and health < _health - 1.: much = 70
	_shots = shots
	_health = health
	_blow = blow
	if much > 0 and game.settings.of("buzz"): Input.vibrate_handheld(much)


static func can_buzz() -> bool:
	if not OS.has_feature("web"): return OS.has_feature("mobile")
	return JavaScriptBridge.get_interface("window").veilCanShake == true


## Called from Settings. Everything else waits under it.
func arrange() -> void:
	reset()
	arranging = true
	_layout()


func _arranged() -> void:
	arranging = false
	game.settings.write(Keys)
	_resize()


static func _knob_atlas() -> ImageTexture:
	if _knob_tex != null: return _knob_tex
	var img := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Left half (0..127): crisp antialiased white disc (radius 60 px at 64, 64).
	for y in 128:
		var dy := float(y) + 0.5 - 64.0
		for x in 128:
			var dx := float(x) + 0.5 - 64.0
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(60.75 - d, 0.0, 1.5) / 1.5
			if a > 0.0: img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	# Right half (128..255): "look" eye icon matching ui/touch_icons.gd, centered at (192, 64), R = 52 px.
	const EYE := [
		Vector2(-1.0, 0.0), Vector2(-0.5, -0.48), Vector2(0.0, -0.62), Vector2(0.5, -0.48),
		Vector2(1.0, 0.0), Vector2(0.5, 0.48), Vector2(0.0, 0.62), Vector2(-0.5, 0.48), Vector2(-1.0, 0.0)
	]
	const R := 52.0
	var hw := R * 0.095
	var pupil_r := R * 0.26
	for y in 128:
		var py := float(y) + 0.5 - 64.0
		for x in 128:
			var px := float(x) + 0.5 - 64.0
			var p := Vector2(px, py)
			var best := p.length() - pupil_r
			for i in EYE.size() - 1:
				var a_pt: Vector2 = EYE[i] * R
				var b_pt: Vector2 = EYE[i + 1] * R
				var ab := b_pt - a_pt
				var t := clampf((p - a_pt).dot(ab) / ab.length_squared(), 0.0, 1.0)
				best = minf(best, p.distance_to(a_pt + ab * t) - hw)
			var alpha := clampf(0.75 - best, 0.0, 1.5) / 1.5
			if alpha > 0.0: img.set_pixel(128 + x, y, Color(1.0, 1.0, 1.0, alpha))
	_knob_tex = ImageTexture.create_from_image(img)
	return _knob_tex


func _sync_cache() -> void:
	if _cache == null or game == null: return
	if size.x < size.y:
		_cache.set_shown(false)
		return
	var has_content := arranging or more or _page.is_empty() or not boxes.is_empty()
	if not has_content:
		_cache.set_shown(false)
		return
	_cache.set_shown(true)
	var resized_vp := _cache.sync_size(size)
	var held_mask := 0
	var bit := 1
	for id: String in boxes:
		var held := _owns(id) if not arranging else fingers.values().any(func(f: Dictionary) -> bool: return f.get("id") == id)
		if held: held_mask |= bit
		bit <<= 1
	var solid_i := roundi((1.0 if arranging else 1.0 - float(game.settings.of("touch_clear"))) * 100.0)
	var runs := _offers_run() and (running or Input.is_action_pressed("run"))
	var riding := game.riding != null and game.riding.on != null
	var sig := "%d|%d|%d|%d|%d|%d|%d|%d|%d|%.2f|%.1f,%.1f" % [
		_last, _said, held_mask, solid_i, int(runs), int(running), int(riding),
		int(_looks()) + 2 * int(_offers_run()), int(arranging) + 2 * int(more) + 4 * int(fine),
		_scale, stick.x, stick.y
	]
	if _face_dirty or resized_vp or sig != _cache_sig:
		_cache_sig = sig
		_face_dirty = false
		_cache.mark_dirty(size)


func _draw() -> void:
	if size.x < size.y:
		if _cache: _cache.set_shown(false)
		draw_rect(Rect2(Vector2.ZERO, size), Color("101718f5"))
		draw_string(Ink.SERIF, Vector2(0., size.y / 2.), "Rotate to landscape to play", HORIZONTAL_ALIGNMENT_CENTER, size.x, 54, Ink.PAPER)
		return
	_sync_cache()
	var solid := 1. - float(game.settings.of("touch_clear"))
	if _cache != null:
		# Moving stick knobs only (all static rings, Run button, pills & round
		# buttons are blitted behind us by _cache in 1 draw call).
		if not arranging and not more and _page.is_empty():
			var tex := _knob_atlas()
			var kr := 47.0 * _scale * (64.0 / 60.0)
			draw_texture_rect_region(tex, Rect2(knob - Vector2(kr, kr), Vector2(kr, kr) * 2.0), Rect2(0, 0, 128, 128), Color(Color("f4d7a9"), 0.62 * solid))
			if _looks():
				var lkr := 30.0 * _scale * (64.0 / 60.0)
				draw_texture_rect_region(tex, Rect2(_look_knob - Vector2(lkr, lkr), Vector2(lkr, lkr) * 2.0), Rect2(0, 0, 128, 128), Color(Color("f4d7a9"), 0.62 * solid * 0.8))
				var er := 17.0 * _scale * (64.0 / 52.0)
				draw_texture_rect_region(tex, Rect2(_look_knob - Vector2(er, er), Vector2(er, er) * 2.0), Rect2(128, 0, 128, 128), Color(Ink.INK, solid))
		return
	if arranging:
		draw_rect(Rect2(Vector2.ZERO, size), Color("101718fa"))
		draw_string(Ink.SERIF, Vector2(0., 176.), "Drag any button to move it", HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, Ink.PAPER)
		solid = 1.
	elif more: draw_rect(Rect2(Vector2.ZERO, size), Color("08141980"))
	elif _page.is_empty():
		_ring(stick, 117. * _scale, knob, 47. * _scale, solid)
		if _offers_run(): _draw_run(self, solid)
		if _looks():
			_ring(_look_at, SPOTS.look[2] * _scale, _look_knob, 30. * _scale, solid * .8)
			Art.draw(self, "look", _look_knob, 17. * _scale, Color(Ink.INK, solid))


func _draw_run(on: CanvasItem, solid: float) -> void:
	var at := stick + RUN_UP * _scale
	var runs := running or Input.is_action_pressed("run")
	if runs: on.draw_arc(stick, 117. * _scale, 0., TAU, 64, Color(Ink.GOLD, solid), 5., true)
	on.draw_circle(at, RUN_R * _scale, Color(Ink.GOLD if running else PANEL, (1. if running else .5) * solid))
	on.draw_arc(at, RUN_R * _scale - 1.5, 0., TAU, 40, Color(Ink.GOLD if runs else EDGE, solid * (1. if runs else .7)), 2.5, true)
	var c := Color(Ink.INK if running else (Ink.GOLD if runs else Ink.PAPER), solid * (1. if runs else .8))
	Art.draw(on, "run", at - Vector2(0., 8.) * _scale, 17. * _scale, c)
	var word := "Gallop" if game.riding != null and game.riding.on != null else "Run"
	on.draw_string(Ink.BOLD, at + Vector2(-60., 29.) * _scale, word, HORIZONTAL_ALIGNMENT_CENTER, 120. * _scale, roundi(17. * _scale), c)


func _draw_buttons() -> void:
	if size.x < size.y: return
	var solid := 1. if arranging else 1. - float(game.settings.of("touch_clear"))
	if _cache != null:
		if arranging:
			_face.draw_rect(Rect2(Vector2.ZERO, size), Color("101718fa"))
			_face.draw_string(Ink.SERIF, Vector2(0., 176.), "Drag any button to move it", HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, Ink.PAPER)
		elif more:
			_face.draw_rect(Rect2(Vector2.ZERO, size), Color("08141980"))
		elif _page.is_empty():
			_ring_base(_face, stick, 117. * _scale, solid)
			if _offers_run(): _draw_run(_face, solid)
			if _looks(): _ring_base(_face, _look_at, SPOTS.look[2] * _scale, solid * .8)
	for id: String in boxes:
		if rounds.has(id):
			_draw_round(id, solid)
			continue
		var box: Rect2 = boxes[id]
		var held := _owns(id)
		var label: String = LABELS.get(id, Keys.TOUCH.get(id, id.capitalize()))
		_face.draw_style_box(_pressed if held else _plain, box.grow(-2.))
		var pt := 26
		while pt > 16 and Ink.BOLD.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > box.size.x - 13.: pt -= 1
		_face.draw_string(Ink.BOLD, Vector2(box.position.x, box.get_center().y + pt * .34), label, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, pt, Ink.INK if held else Ink.PAPER)


## The buttons change their words and their light with what goes on.
func _watch() -> void:
	var p: Node3D = game.player
	if _page != "" or p == null or more or arranging: return
	var fights: bool = game.fight.on()
	var now := int(_calm) + 2 * int(fights) + 4 * int(_calls("use")) + 8 * int(_calls("takedown")) + 16 * int(p.scoped) + 32 * int(p.crouched) + 64 * int(game.throwing.held) + 128 * int(p.armed) + 256 * int(_calls("counter")) + 512 * int(_calls("jump")) + 1024 * int(_calls("fire")) + 2048 * int(p.drawn)
	if now == _said: return
	_said = now
	_face_dirty = true
	if _cache == null: _face.queue_redraw()


func _ring_base(on: CanvasItem, at: Vector2, r: float, solid: float) -> void:
	on.draw_circle(at, r, Color(Color("0e161b"), .38 * solid))
	on.draw_arc(at, r, 0., TAU, 64, Color(EDGE, EDGE.a * solid), 3., true)


func _ring(at: Vector2, r: float, tip: Vector2, tip_r: float, solid: float) -> void:
	_ring_base(self, at, r, solid)
	draw_circle(tip, tip_r, Color(Color("f4d7a9"), .62 * solid))


## The picture and the words of a button now: [picture, words].
func _shows(id: String) -> Array:
	var p: Node3D = game.player
	var act := id
	if arranging:
		if id == "stick": return ["", "Move"]
		if id == "look": return ["look", "Look"]
		act = "zero_up" if id == "s4" else FIGHT.get(id, id)
		return [{"fire": "strike", "jump": "dodge", "reload": "heavy"}.get(act, act), Keys.TOUCH.get(act, act.capitalize())]
	var guns: bool = p != null and (p.armed or p.wields == "crossbow")
	var rides: bool = p != null and game.riding != null and game.riding.on != null
	match act:
		"jump": return ["jump", "Jump"] if guns or rides or not (game.sparring or game.fight.on()) else ["dodge", "Dodge"]
		"fire":
			if guns: return ["fire", "Fire"]
			if game.throwing and game.throwing.held: return ["throw", "Throw"]
			return ["strike", "Strike"]
		"reload": return ["reload", "Reload"] if guns else ["heavy", "Heavy"]
		"run": return ["breath", "Breath"] if p != null and p.scoped else ["run", "Gallop" if rides else "Run"]
		"draw": return ["draw", "Put away"]
		"aim": if p != null and (p.scoped or p.drawn): return ["aim", "Lower"]
		"crouch": if rides and not guns: return ["run", "Trot" if game.riding.walks else "Walk"]
		"_fine": return ["adjust", "Close" if fine else "Adjust"]
		"use": return ["use", "Get off" if rides else "Use"]
		"takedown": return ["takedown", "Throw"] if p != null and p.holding else ["takedown", Keys.TOUCH.takedown]
	return [act, Keys.TOUCH.get(act, act.capitalize())]


## What the large button does.
func _main() -> String:
	return "main" if arranging else ("use" if _calm else "fire")


## Something waits for this one.
func _calls(id: String) -> bool:
	if arranging or _page != "" or game.reach == null or game.player == null or game.player.gone: return false
	match id:
		"use": return not game.reach.use.is_empty() or game.fight.open() != null
		"counter": return is_instance_valid(game.fight.cue) and not game.fight.cue.red
		"jump": return is_instance_valid(game.fight.cue) and game.fight.cue.red or game.bolts.can_slip()
		"fire": return not _calm and game.fight.reply_to() != null
		"takedown": return game.reach.grip.has("who")
		"aim": return game.player.scoped
		"crouch": return game.player.crouched
		"_fine": return fine
	return false


func _draw_round(id: String, solid: float) -> void:
	var at: Vector2 = rounds[id][0]
	var r: float = rounds[id][1]
	var held := _owns(id) if not arranging else fingers.values().any(func(f: Dictionary) -> bool: return f.get("id") == id)
	var calls := _calls(id)
	if _calm and id in ["counter", "reload", "kill", "takedown"] and not calls and not held: solid *= .5
	if _calm and id == "use" and not calls and not held: solid *= .55
	var big := id == _main()
	var now := calls and id in ["counter", "jump", "fire"]
	_face.draw_circle(at, r, Color(Ink.GOLD if held else (Color("7a5a24") if now else PANEL), (1. if held or now else .62) * solid))
	_face.draw_arc(at, r - 1.5, 0., TAU, 48, Color(Ink.GOLD if calls else EDGE, (1. if calls else EDGE.a) * solid), 5. if calls else 2.5, true)
	var row := _shows(id)
	var c := Color(Ink.INK if held else (Ink.GOLD if calls else Ink.PAPER), maxf(.45, solid))
	var pt := roundi((26. if big else 20.) * _scale)
	while pt > 12 and Ink.BOLD.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > r * 1.72: pt -= 1
	if row[0] != "": Art.draw(_face, row[0], at - Vector2(0., r * .20), r * (.40 if big else .36), c)
	var wide := Ink.BOLD.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	_face.draw_string(Ink.BOLD, Vector2(at.x - wide * .5, at.y + (r * .58 if row[0] != "" else pt * .34)), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, pt, c)
