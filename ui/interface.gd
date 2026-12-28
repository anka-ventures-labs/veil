extends Control
## Decides what is on the screen: the view of play, a page of choices, the map
## or the closing words. Mouse, keys and gamepad all come through input().

const Hud := preload("res://ui/hud.gd")
const Page := preload("res://ui/page.gd")
const Book := preload("res://ui/book.gd")
const Bag := preload("res://ui/bag.gd")
const Roads := preload("res://ui/places.gd")
const Controls := preload("res://game/controls.gd")

var game: Node3D
var lighting := ColorRect.new()
var hud: Control = Hud.new()
var page: Control = Page.new()
var book: Control = Book.new()
var bag: Control = Bag.new()
## Travel from one place to another.
var roads: Control = Roads.new()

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
	for part: Control in [hud, book, bag, page, roads]:
		part.game = game
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		part.visible = false


func show_page(to: String, was: String) -> void:
	hud.visible = to == ""
	book.visible = to == "map"
	bag.visible = to in ["bag", "craft", "clothes"]
	roads.visible = to in ["places", "journey"]
	page.visible = to not in ["", "map", "bag", "craft", "clothes", "places", "journey"]
	if roads.visible:
		roads.open(to)
		return
	if bag.visible: bag.open({"bag": 0, "craft": 4, "clothes": 3}[to])
	if to == "map":
		book.open()
	elif to != "": page.open(to, was)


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
	elif e is InputEventJoypadMotion: _lean(e)
	elif e is InputEventKey and e.pressed: _key(e, on)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A: on.choose()
			JOY_BUTTON_B, JOY_BUTTON_START: on.back()
			JOY_BUTTON_BACK: on.back()
			JOY_BUTTON_Y when on == book and game.travel.anywhere(): game.open("places")
			JOY_BUTTON_DPAD_UP: on.move(Vector2i(0, -1))
			JOY_BUTTON_DPAD_DOWN: on.move(Vector2i(0, 1))
			JOY_BUTTON_DPAD_LEFT: on.move(Vector2i(-1, 0))
			JOY_BUTTON_DPAD_RIGHT: on.move(Vector2i(1, 0))
			JOY_BUTTON_LEFT_SHOULDER: on.turn_leaf(-1)
			JOY_BUTTON_RIGHT_SHOULDER: on.turn_leaf(1)


func _key(e: InputEventKey, on: Control) -> void:
	if on == book and book.typed(e): return
	if not e.echo and (on == book or on == bag):
		for action: String in ["map","missions","manual"]:
			if not e.is_action_pressed(action): continue
			var i: int = {"map":0,"missions":1,"manual":5}[action]
			if on == book:
				if book.leaf == i: book.back()
				else: book.turn_leaf(i-book.leaf)
			else: game.open_book(i)
			return
		for action: String in ["bag","dress","craft"]:
			if not e.is_action_pressed(action): continue
			var i: int = {"bag":0,"dress":3,"craft":4}[action]
			if on == bag and bag.leaf == i: bag.back()
			else: game.open({"bag":"bag","dress":"clothes","craft":"craft"}[action])
			return
	var key := e.physical_keycode if e.physical_keycode else e.keycode
	match key:
		KEY_UP, KEY_W: on.move(Vector2i(0, -1))
		KEY_DOWN, KEY_S: on.move(Vector2i(0, 1))
		KEY_LEFT, KEY_A: on.move(Vector2i(-1, 0))
		KEY_RIGHT, KEY_D: on.move(Vector2i(1, 0))
		KEY_Q: on.turn_leaf(-1)
		KEY_E:
			if not e.echo: on.turn_leaf(1)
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
	if way != Vector2i.ZERO: current().move(way)


func _process(dt: float) -> void:
	if _stick == Vector2i.ZERO or game.page == "": return
	_again -= dt
	if _again <= 0.0:
		_again = 0.13
		current().move(_stick)
