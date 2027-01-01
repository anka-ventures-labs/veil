extends Control
## Decides what is on the screen: the view of play, a page of choices, the map
## or the closing words. Mouse, keys and gamepad all come through input().

const Hud := preload("res://ui/hud.gd")
const Page := preload("res://ui/page.gd")
const Book := preload("res://ui/book.gd")
const Bag := preload("res://ui/bag.gd")
const Roads := preload("res://ui/places.gd")
const Controls := preload("res://game/controls.gd")
const _BOOK_KEYS := {"map": 0, "missions": 1, "manual": 5}
const _BAG_KEYS := {"bag": [0, "bag"], "dress": [3, "clothes"], "craft": [4, "craft"]}

var game: Node3D
var lighting := ColorRect.new()
var hud: Control = Hud.new()
var page: Control = Page.new()
var book: Control = Book.new()
var bag: Control = Bag.new()
## Travel from one place to another.
var roads: Control = Roads.new()
## Who somebody is, the first time.
var intro: Control = preload("res://ui/intro.gd").new()

# Stable book indices are part of the tutorial and save progression.
const TABS := ["Map", "Missions", "Inventory", "People", "Papers", "Lessons", "Controls", "Settings", "System"]
const DEST := [0, 1, "bag", 2, 4, 5, "controls", "settings", "pause"]
var tab := -1
var last := 8
var tabs: Array[Rect2] = []
var close_box := Rect2()
var _selection := {}
var _category := 0
var _map_hid_world := false
var _return_paper := false
var travel_from_map := false
var _stick := Vector2i.ZERO
var _again := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	# Before every HUD layer, so buttons and damage indicators stay legible.
	lighting.mouse_filter = MOUSE_FILTER_IGNORE
	lighting.hide()
	lighting.material = ShaderMaterial.new()
	lighting.material.shader = preload("res://ui/fight_light.gdshader")
	add_child(lighting)
	lighting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for part: Control in [hud, book, bag, page, roads, intro]:
		part.game = game
		part.mouse_filter = MOUSE_FILTER_IGNORE
		# Visibility callbacks consult gameplay nodes created after the UI.
		part.hide()
		add_child(part)
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


func resume_hub() -> void:
	if game.sparring: game.open("pause")
	else: switch(last)


func switch(i: int) -> void:
	var dest: Variant = DEST[posmod(i, TABS.size())]
	if game.sparring: return
	if dest is int: game.open_book(dest)
	else: game.open(dest)
	game.cues.play("paper")


func cycle(by: int) -> void:
	if tab >= 0: switch(tab + by)
	elif game.sparring and current() == book:
		# The practice manual stays isolated. A map opened explicitly by a
		# scenario still has its paired journal even without campaign tabs.
		if book.leaf in [0, 1]: game.open_book(posmod(book.leaf + by, 2))
	else: current().turn_leaf(by)


func header_layout(f: Rect2) -> void:
	var h := 96. if Controls.touch else 80.
	var x := f.position.x if Controls.touch and f.size.x < 1550. else f.position.x + 82.
	var margin := 120. if Controls.touch else 94.
	var step := (f.end.x - x - margin) / TABS.size()
	tabs.clear()
	for i in TABS.size(): tabs.append(Rect2(x + i * step, f.position.y, step, h))
	close_box = Rect2(f.end.x - margin, f.position.y, margin, h)


func header_click(p: Vector2) -> bool:
	if tab < 0: return false
	# A resize and both tap events can arrive before the next draw. Use
	# the same geometry as the ink, never rectangles from the last frame.
	header_layout(current().hub_frame())
	if page.visible and page.catching != "":
		if close_box.has_point(p): page.back()
		return close_box.has_point(p)
	if close_box.has_point(p):
		current().back()
		return true
	for i in tabs.size():
		if tabs[i].has_point(p):
			switch(i)
			return true
	return false


func reset_hub() -> void:
	last = 8
	_selection.clear()
	_category = 0
	book.reset_view()


func put_away() -> void:
	if _return_paper: game.open_book(4)
	else: game.open("")


func show_page(to: String, was: String) -> void:
	if was in ["settings", "sound"]: game.settings.write(Controls)
	if tab >= 0:
		_selection[tab] = current().at
		if tab == 2: _category = bag.leaf
	travel_from_map = to == "places" and tab == 0
	_return_paper = to == "read" and tab == 4
	tab = -1
	tabs.clear()
	if not game.sparring and not game.player.gone:
		if to == "map": tab = [0, 1, 3, 3, 4, 5][book.leaf]
		elif to in ["clothes", "craft"]: tab = 2
		else: tab = DEST.find(to)
		if tab >= 0: last = tab
		if to in ["bag", "craft", "controls"]: game.lessons.did("help" if to == "controls" else to)
	settle()
	# The map is opaque across the entire viewport. Skip drawing the paused
	# city underneath it, restoring only a view we disabled ourselves.
	if tab == 0 and not get_viewport().disable_3d:
		get_viewport().disable_3d = true
		_map_hid_world = true
	elif tab != 0 and _map_hid_world:
		get_viewport().disable_3d = false
		_map_hid_world = false
	_stick = Vector2i.ZERO
	set_process(false)
	var show_hud := to == ""
	var show_book := to == "map"
	var show_bag := to == "bag" or to == "craft" or to == "clothes"
	var show_roads := to == "places" or to == "journey"
	var show_page_ := not (show_hud or show_book or show_bag or show_roads)
	if hud.visible != show_hud: hud.visible = show_hud
	if book.visible != show_book: book.visible = show_book
	if bag.visible != show_bag: bag.visible = show_bag
	if roads.visible != show_roads: roads.visible = show_roads
	if page.visible != show_page_: page.visible = show_page_
	intro.turn(to)
	if show_roads:
		roads.open(to)
		return
	if show_bag:
		bag.open(_category if to == "bag" and was not in ["bag", "craft", "clothes"] else (4 if to == "craft" else (3 if to == "clothes" else 0)))
		if bag.leaf == _category: bag.at = _selection.get(2, 0)
	if show_book:
		book.open()
		if tab in [1, 3, 4] and book.leaf != 3 and not game.lessons.notes.learning_book():
			book.at = clampi(_selection.get(tab, 0), 0, book._count() - 1)
	elif not show_hud and not show_bag: page.open(to, was)
	if tab >= 0: header_layout(current().hub_frame())


## The menus stand beside the notch of a phone, on ground of their own colour.
func settle() -> void:
	var rim := maxf(0., Controls.notch) if Controls.touch and tab >= 0 else 0.
	for part: Control in [book, bag, page, roads]:
		if part.offset_left == rim: continue
		part.offset_left = rim
		part.offset_right = -rim
	if tab >= 0: header_layout(current().hub_frame())
	queue_redraw()


func _draw() -> void:
	if Controls.touch and tab >= 0 and Controls.notch > 0.: draw_rect(Rect2(Vector2.ZERO, size), Color("101d23"))


func struck(from: Vector3) -> void:
	hud.struck(from)


func fall() -> void:
	hud.fall()


func enter_ward(ward: String) -> void:
	hud.enter(ward)


## The next thing to do has changed.
func objective() -> void:
	hud.objective()


func current() -> Control:
	return book if book.visible else (bag if bag.visible else (roads if roads.visible else page))


func input(e: InputEvent) -> void:
	var on := current()
	if page.visible and page.catching != "":
		page.catch(e)
		return
	if on == page and page.kind in ["keys", "controls"] and e.is_pressed() and not e.is_echo():
		if Controls.word_of(e) in ["pad:2", "key:%d" % KEY_DELETE]:
			page.reset_key(false)
			return
		if Controls.word_of(e) in ["pad:3", "key:%d" % KEY_HOME]:
			page.reset_key(true)
			return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT and header_click(e.position): return
		if e.button_index == MOUSE_BUTTON_RIGHT:
			on.back()
			return
	if e is InputEventMouseMotion: on.point(e.position, e.relative, bool(e.button_mask & MOUSE_BUTTON_MASK_LEFT))
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT: on.click(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: on.wheel(-1)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: on.wheel(1)
		elif not e.pressed: on.let_go()
	elif e is InputEventMagnifyGesture and on.has_method("pinch"): on.pinch(e.factor, e.position)
	elif e is InputEventPanGesture:
		if on.has_method("swipe"): on.swipe(e.delta)
		elif absf(e.delta.y) > 0.35: on.wheel(int(signf(e.delta.y)))
	elif e is InputEventJoypadMotion:
		if on == book and e.axis == JOY_AXIS_RIGHT_Y and book.leaf != 0:
			book.scroll_axis = e.axis_value if absf(e.axis_value) > .2 else 0.
		elif tab == 0 and not book.keyboard():
			var amount: float = e.axis_value if absf(e.axis_value) > .18 else 0.
			match e.axis:
				JOY_AXIS_LEFT_X: book._stick_pan.x = amount
				JOY_AXIS_LEFT_Y: book._stick_pan.y = amount
				JOY_AXIS_TRIGGER_LEFT: book._trigger.x = amount
				JOY_AXIS_TRIGGER_RIGHT: book._trigger.y = amount
		else: _lean(e)
	elif e is InputEventKey and not e.pressed: book._pan_keys.erase(e.physical_keycode if e.physical_keycode else e.keycode)
	elif e is InputEventKey and e.pressed: _key(e, on)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_X when tab in [1, 3]: book.show_on_map()
			JOY_BUTTON_Y when tab == 1: book.next_way()
			JOY_BUTTON_X when on == book and book.leaf == 0:
				if book.seeking: book.seeking = false
				else: book.seek()
			JOY_BUTTON_X when on == book and book.leaf == 5: book.field.search(not book.field.typing)
			JOY_BUTTON_RIGHT_STICK when tab == 0: book.mark_centre()
			JOY_BUTTON_LEFT_STICK when tab == 0: book.toggle_panel()
			JOY_BUTTON_DPAD_DOWN when tab == 0 and not book.panel_open and not book.legend_open: book.clear_pin()
			JOY_BUTTON_DPAD_UP when tab == 0 and not book.panel_open: book.toggle_legend()
			JOY_BUTTON_X when on == bag: on.turn_leaf(1)
			JOY_BUTTON_RIGHT_STICK when on == bag: bag.prefer()
			JOY_BUTTON_Y when on == bag: on.drop_selected()
			JOY_BUTTON_A: on.choose()
			JOY_BUTTON_B, JOY_BUTTON_START: on.back()
			JOY_BUTTON_BACK: on.back()
			JOY_BUTTON_Y when tab == 0 and game.travel.anywhere(): game.open("places")
			JOY_BUTTON_DPAD_UP: on.move(Vector2i(0, -1))
			JOY_BUTTON_DPAD_DOWN: on.move(Vector2i(0, 1))
			JOY_BUTTON_DPAD_LEFT: on.move(Vector2i(-1, 0))
			JOY_BUTTON_DPAD_RIGHT: on.move(Vector2i(1, 0))
			JOY_BUTTON_LEFT_SHOULDER: cycle(-1)
			JOY_BUTTON_RIGHT_SHOULDER: cycle(1)


func _key(e: InputEventKey, on: Control) -> void:
	if on == book and book.typed(e): return
	if not e.echo and (tab >= 0 or (game.sparring and on in [book, bag])):
		if e.is_action_pressed("help") and not game.sparring:
			if tab == 6: on.back()
			else: switch(6)
			return
		for action: String in _BOOK_KEYS:
			if game.sparring and action != "manual": continue
			if not e.is_action_pressed(action): continue
			var i: int = _BOOK_KEYS[action]
			if on == book:
				if book.leaf == i: book.back()
				else: game.open_book(i)
			else: game.open_book(i)
			return
		for action: String in _BAG_KEYS:
			if game.sparring and action != "bag": continue
			if not e.is_action_pressed(action): continue
			var row: Array = _BAG_KEYS[action]
			if on == bag and bag.leaf == int(row[0]): bag.back()
			else: game.open(row[1])
			return
	var key := e.physical_keycode if e.physical_keycode else e.keycode
	match key:
		KEY_PAGEUP, KEY_PAGEDOWN when on == book: book.scroll_detail(-240. if key == KEY_PAGEUP else 240.)
		KEY_UP, KEY_W: on.move(Vector2i(0, -1))
		KEY_DOWN, KEY_S: on.move(Vector2i(0, 1))
		KEY_LEFT, KEY_A: on.move(Vector2i(-1, 0))
		KEY_RIGHT, KEY_D: on.move(Vector2i(1, 0))
		KEY_P when on == bag: bag.prefer()
		KEY_DELETE when on == bag: bag.drop_selected()
		KEY_TAB when on == bag: bag.turn_leaf(-1 if e.shift_pressed else 1)
		KEY_Q: cycle(-1)
		KEY_E:
			if not e.echo: cycle(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not e.echo: on.choose()
		KEY_ESCAPE:
			if not e.echo: on.back()
		_:
			if e.echo: return
			if key >= KEY_1 and key <= KEY_9: on.number(key - KEY_1)


## A stick moves the choice once, and again while it is held over.
func _lean(e: InputEventJoypadMotion) -> void:
	if e.axis > JOY_AXIS_LEFT_Y: return
	var way := Vector2i(roundi(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X) * 0.8), roundi(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y) * 0.8))
	if way == _stick: return
	_stick = way
	_again = 0.38
	set_process(way != Vector2i.ZERO)
	if way != Vector2i.ZERO: current().move(way)


func _process(dt: float) -> void:
	if _stick == Vector2i.ZERO:
		set_process(false)
		return
	if game.page == "" or (page.visible and page.catching != ""): return
	_again -= dt
	if _again <= 0.0:
		_again = 0.13
		current().move(_stick)


func _exit_tree() -> void:
	if _map_hid_world: get_viewport().disable_3d = false
