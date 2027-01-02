extends RefCounted
## Every action with its keys, buttons and sticks, and rebinding. An event is
## written as a word: key:87, mouse:1, pad:0, axis:5+.

const PAD_LOOK := [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
## name: [label, keyboard or mouse, gamepad]
## Laid out as in GTA where it has the same thing to do. No Ctrl: on a Mac,
## Ctrl and a click are a right click.
const ACTIONS := {
	"forward": ["Walk forward", ["key:87"], ["axis:1-"]],
	"back": ["Walk back", ["key:83"], ["axis:1+"]],
	"left": ["Step left", ["key:65"], ["axis:0-"]],
	"right": ["Step right", ["key:68"], ["axis:0+"]],
	"look_left": ["Look left", ["key:4194319"], ["axis:2-"]],
	"look_right": ["Look right", ["key:4194321"], ["axis:2+"]],
	"look_up": ["Look up", ["key:4194320"], ["axis:3-"]],
	"look_down": ["Look down", ["key:4194322"], ["axis:3+"]],
	"run": ["Run or hold breath while scoped", ["key:4194325"], ["pad:7"]],
	"jump": ["Jump, climb or dodge", ["key:32"], ["pad:0"]],
	"crouch": ["Crouch", ["key:4194328"], ["pad:1"]],
	"counter": ["Tap to counter, hold to guard", ["key:67"], ["axis:4+"]],
	"use": ["Interact or finish an opponent. Hold to carry a body.", ["key:69"], ["pad:2"]],
	"takedown": ["Grab, trap an arm or throw", ["key:70"], ["pad:8"]],
	"kill": ["Quick knife cut or lethal takedown", ["key:81"], ["pad:14"]],
	"horse": ["Call your horse", ["key:72"], ["pad:11"]],
	"whistle": ["Whistle to lure a guard", ["key:76"], []],
	"heal": ["Eat or use medicine", ["key:84"], []],
	"aim": ["Aim or hold to guard", ["mouse:2"], ["axis:4+"]],
	"fire": ["Fire, throw, strike or knock out a held opponent", ["mouse:1"], ["axis:5+"]],
	"scope": ["Scope: zoom in, then out", ["key:4194309", "key:4194310"], []],
	"zoom_in": ["Zoom in; previous weapon", ["mouse:4"], []],
	"zoom_out": ["Zoom out; next weapon", ["mouse:5"], []],
	"reload": ["Reload or use a heavy strike", ["key:82"], ["pad:12"]],
	"wheel": ["Weapon wheel (hold)", ["key:4194306"], ["pad:9"]],
	"slot1": ["Empty hands", ["key:49"], []],
	"slot2": ["Knife", ["key:50"], []],
	"slot3": ["Pistol", ["key:51"], []],
	"slot4": ["Rifle", ["key:52"], []],
	"slot5": ["Sword or spear", ["key:53"], []],
	"slot6": ["Crossbow", ["key:54"], []],
	"slot7": ["Grenades (again: next kind)", ["key:55"], []],
	"slot8": ["Stones, firecrackers", ["key:56"], []],
	"glass": ["Binoculars: closer, then away", ["key:86"], []],
	"goggles": ["Night vision", ["key:78"], []],
	"draw": ["Take out or put away the gun", ["key:88"], ["pad:3"]],
	"swap": ["Rifle or pistol", ["key:96"], []],
	"throw": ["Quick throw or throw knife. Hold to aim.", ["key:71"], ["pad:10"]],
	"lean_left": ["Lean left in the scope", ["key:81"], ["pad:9"]],
	"lean_right": ["Lean right in the scope", ["key:69"], ["pad:10"]],
	"zero_up": ["Scope: aim farther", ["key:46"], []],
	"zero_down": ["Scope: aim nearer", ["key:44"], []],
	"bag": ["Inventory", ["key:73"], ["pad:13"]],
	"map": ["Map", ["key:77"], ["pad:4"]],
	"missions": ["Missions", ["key:74"], []],
	"manual": ["Lessons", ["key:75"], []],
	"dress": ["Change clothes", ["key:79"], []],
	"craft": ["Crafting", ["key:66"], []],
	"wait": ["Let time pass", ["key:90"], []],
	"help": ["All controls", ["key:47", "key:4194332"], []],
	"pause": ["Pause", ["key:4194305"], ["pad:6"]],
	"save": ["Save", ["key:4194336"], []],
	"fullscreen": ["Full screen", ["key:4194342"], []],
}
## The same, as the page of all controls shows them.
const GROUPS := [
	["Move", ["forward", "back", "left", "right", "run", "jump", "crouch", "use", "horse", "whistle", "glass", "goggles", "heal"]],
	["Shoot", ["aim", "fire", "scope", "zoom_in", "zoom_out", "run", "reload", "lean_left", "lean_right", "zero_up", "zero_down", "throw"]],
	["Fight and weapons", ["fire", "reload", "counter", "jump", "takedown", "kill", "wheel", "slot1", "slot2", "slot3", "slot4", "slot5", "slot6", "slot7", "slot8"]],
	["Menus", ["bag", "map", "missions", "manual", "dress", "craft", "wait", "draw", "swap", "help", "pause", "save", "fullscreen"]]]
const PAD_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 11: "Up", 12: "Down", 13: "Left", 14: "Right"}
const AXIS_NAMES := {"0-": "LS left", "0+": "LS right", "1-": "LS up", "1+": "LS down",
	"2-": "RS left", "2+": "RS right", "3-": "RS up", "3+": "RS down", "4+": "LT", "5+": "RT"}

## action to [keyboard words, gamepad words] where they differ from ACTIONS.
static var changed := {}
static var custom_look := false
const LOOK := ["look_left", "look_right", "look_up", "look_down"]
const ESCAPE := "key:4194305"
## The last thing touched was a gamepad.
static var pad := false
static var touch := false
## How far from the left and right edge of the screen, in canvas units, a notch
## or a rounded corner reaches. 0 where the phone names none: some Androids have
## a camera there and do not say so, and get room by the shape of their screen.
static var notch := 0.0
const TOUCH := {
	"forward":"Stick up", "back":"Stick down", "left":"Stick left", "right":"Stick right",
	"look_up":"Swipe up","look_down":"Swipe down","look_left":"Swipe left","look_right":"Swipe right",
	"run":"Run","jump":"Dodge","crouch":"Crouch","counter":"Guard","use":"Use","takedown":"Grab",
	"kill":"Cut","horse":"Horse","whistle":"Whistle","heal":"Heal","aim":"Aim","fire":"Strike",
	"scope":"Zoom","zoom_in":"Zoom +","zoom_out":"Zoom –","reload":"Heavy","wheel":"Wheel",
	"slot1":"Fists","slot2":"Knife","slot3":"Pistol","slot4":"Rifle","slot5":"Blade","slot6":"Bow",
	"slot7":"Bombs","slot8":"Lures","glass":"Glass","goggles":"Night","draw":"Gun","swap":"Swap",
	"throw":"Throw","lean_left":"Lean left","lean_right":"Lean right","zero_up":"Farther","zero_down":"Nearer",
	"bag":"Bag","map":"Map","missions":"Tasks","manual":"Lessons","dress":"Dress","craft":"Craft",
	"wait":"Wait","help":"Help","pause":"Pause","save":"Save","fullscreen":"Full screen"
}


## Room to leave at the sides of a touch screen that is `wide`.
static func side(wide: float, least: float) -> float:
	return maxf(least, notch) if notch > 0.0 else clampf((wide - 1440.0) * 0.2, least, 112.0)


static func install() -> void:
	custom_look = LOOK.any(func(id: String) -> bool: return words(id, 1) != ACTIONS[id][2])
	for action: String in ACTIONS:
		if InputMap.has_action(action): InputMap.erase_action(action)
		InputMap.add_action(action, 0.35)
		for word: String in words(action, 0) + words(action, 1):
			# The original analogue response curve remains in View until edited.
			if action in LOOK and not custom_look and word.begins_with("axis:"): continue
			InputMap.action_add_event(action, event(word))
	if ESCAPE not in words("pause", 0): InputMap.action_add_event("pause", event(ESCAPE))


static func words(action: String, device: int) -> Array:
	return changed[action][device] if changed.has(action) else ACTIONS[action][1 + device]


static func event(word: String) -> InputEvent:
	var kind := word.get_slice(":", 0)
	var code := word.get_slice(":", 1)
	match kind:
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = code.to_int() as Key
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = code.to_int() as MouseButton
			return m
		"pad":
			var b := InputEventJoypadButton.new()
			b.button_index = code.to_int() as JoyButton
			return b
	var a := InputEventJoypadMotion.new()
	a.axis = code.left(-1).to_int() as JoyAxis
	a.axis_value = 1.0 if code.ends_with("+") else -1.0
	return a


static func word_of(e: InputEvent) -> String:
	if e is InputEventKey: return "key:%d" % (e.physical_keycode if e.physical_keycode else e.keycode)
	if e is InputEventMouseButton: return "mouse:%d" % e.button_index
	if e is InputEventJoypadButton: return "pad:%d" % e.button_index
	if e is InputEventJoypadMotion and absf(e.axis_value) > 0.6: return "axis:%d%s" % [e.axis, "+" if e.axis_value > 0 else "-"]
	return ""


static func name_of(word: String) -> String:
	var code := word.get_slice(":", 1)
	match word.get_slice(":", 0):
		"key" when code.to_int() == KEY_ALT and OS.get_name() == "macOS": return "Option"
		"key" when code in ["44", "46", "47"]: return {"44": ",", "46": ".", "47": "?"}[code]
		"key":
			var key := code.to_int() as Key
			# Web has no keyboard layout lookup. Show the physical binding.
			if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
				key = DisplayServer.keyboard_get_keycode_from_physical(key)
			return OS.get_keycode_string(key)
		"mouse": return {"1": "Left mouse", "2": "Right mouse", "3": "Middle mouse", "4": "Wheel up", "5": "Wheel down"}.get(code, "Mouse " + code)
		"pad": return PAD_NAMES.get(code.to_int(), "Pad " + code)
	return AXIS_NAMES.get(code, "Axis " + code)


## What to press for an action, on the device in use.
static func hint(action: String) -> String:
	if touch and not pad: return TOUCH.get(action, action.capitalize())
	var list := words(action, 1 if pad else 0)
	if list.is_empty(): list = words(action, 0)
	return name_of(list[0]) if not list.is_empty() else "Unbound"


## Show the actual movement bindings on an aiming prompt.
static func movement() -> String:
	if touch and not pad: return "Stick"
	if pad and ["forward", "left", "back", "right"].all(func(id: String) -> bool: return words(id, 1) == ACTIONS[id][2]): return "Left stick"
	var keys := PackedStringArray()
	for action in ["forward", "left", "back", "right"]:
		var key := hint(action)
		keys.append(key)
	if keys == PackedStringArray(["Up", "Left", "Down", "Right"]): return "Arrow keys"
	return (" / " if keys.size() and " ".join(keys).length() > 7 else "").join(keys)


## Shared bindings are resolved by context, including LT for melee or aiming.
const APART := [["counter", "aim"], ["use", "lean_right"], ["throw", "lean_right"], ["swap", "lean_left"], ["kill", "lean_left"], ["wheel", "lean_left"]]


static func conflicts(action: String, word: String) -> Array[String]:
	var device := 1 if word.begins_with("pad:") or word.begins_with("axis:") else 0
	var other_actions: Array[String] = []
	for other: String in ACTIONS:
		if other == action or [other, action] in APART or [action, other] in APART: continue
		if word in words(other, device): other_actions.append(other)
	return other_actions


static func _claim(action: String, word: String, device: int) -> void:
	for other: String in conflicts(action, word):
		_own(other)
		changed[other][device].erase(word)


static func rebind(action: String, e: InputEvent) -> bool:
	var word := word_of(e)
	if not ACTIONS.has(action) or word == "" or (word == ESCAPE and action != "pause"): return false
	var device := 1 if e is InputEventJoypadButton or e is InputEventJoypadMotion else 0
	_claim(action, word, device)
	_own(action)
	changed[action][device] = [word]
	install()
	return true


static func reset_action(action: String) -> void:
	for device in 2:
		for word: String in ACTIONS[action][1 + device]: _claim(action, word, device)
	changed.erase(action)
	install()


## Plain text fields use the same tokens as rich keycaps.
static func expand(line: String) -> String:
	if not "{" in line: return line
	for id: String in ACTIONS:
		var token := "{" + id + "}"
		if token in line: line = line.replace(token, hint(id))
	return line


static func instructions(line: String) -> String:
	if "the wheel on your mouse" in line: line = line.replace("the wheel on your mouse cycles weapons", "{zoom_in} and {zoom_out} cycle weapons")
	if "Use Settings to rebind them." in line: line = line.replace("Use Settings to rebind them.", "Choose an action to change it.")
	if "number keys" in line: line = line.replace("number keys", "quick slots")
	if "arrow keys" in line:
		line = line.replace("the arrow keys", "{look_left} {look_right} {look_up} {look_down}")
	if touch and not pad:
		line = line.replace("Move the mouse or use {look_left} {look_right} {look_up} {look_down}", "Swipe").replace("Look around with the mouse or {look_left} {look_right} {look_up} {look_down}.", "Swipe to look around.")
		line = line.replace("Pick a reply with the arrows and Enter, or click it.", "Tap a reply.")
		line = line.replace("Click Papers or turn the pages with Q and E", "Tap Papers").replace("Click Papers or turn the pages with E", "Tap Papers")
		line = line.replace("Close with Escape", "Tap Back").replace("Escape returns to play", "Back returns to play")
		line = line.replace("Press Enter or click", "Tap").replace("with Enter or click it", "by tapping it").replace("Confirm with Enter or a click", "Tap to confirm")
		line = line.replace("Select it with Enter, then close the bag.", "Tap Wear.").replace("Press Enter once.", "Tap OK once.").replace("then press Enter", "then tap Check materials")
		line = line.replace("Select an active mission with Enter to follow it.", "Tap Track mission to follow it.").replace("Select a route with 1 or 2", "Tap a route")
		# A phone has one button for the sights: it raises them and lowers them.
		line = line.replace("Press again for a closer view.", "Spread two fingers for a closer view.").replace("Press again to zoom.", "Spread two fingers to zoom.")
		line = line.replace("Press it again to zoom in. You can also use {aim} to aim.", "Spread two fingers to zoom in.")
		line = line.replace("Use {zoom_in} or {zoom_out} to change magnification. On a laptop tap {scope} to cycle.", "Spread two fingers to zoom in, or tap Zoom.")
		line = line.replace("Use {zero_up} to set the sight farther", "Tap Adjust for more buttons. Use {zero_up} to set the sight farther")
		line = line.replace(" Use {scope} on a trackpad.", "").replace(" On a trackpad you can use the scope key throughout.", "")
		line = line.replace("{scope}", "{aim}").replace("Put the rifle away with {draw}.", "Tap Put away to put the rifle away.")
		line = line.replace("click a spot", "tap a spot").replace("Pinch or use the wheel to zoom", "Pinch to zoom")
	elif pad:
		line = line.replace("Pick a reply with the arrows and Enter, or click it.", "Use the D-pad and A to reply.")
		line = line.replace("Click Papers or turn the pages with Q and E", "Turn to Papers with RB").replace("Escape returns to play", "B returns to play")
		line = line.replace("with Enter or click it", "with A").replace("with Enter or a click", "with A").replace("Enter or click", "A to choose")
		line = line.replace("with Enter", "with A").replace("Press Enter", "Press A").replace("press Enter", "press A").replace("with 1 or 2", "with Y")
		line = line.replace("click a spot to set a waypoint. Drag the map to look around. Pinch or use the wheel to zoom.", "press R3 to set a waypoint. Move the left stick to pan. Zoom with the triggers.")
	return line


static func _own(action: String) -> void:
	if not changed.has(action): changed[action] = [ACTIONS[action][1].duplicate(), ACTIONS[action][2].duplicate()]


static func restore() -> void:
	changed = {}
	install()


static func notice(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton: pad = false
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): pad = true


static func saved_keys() -> Dictionary:
	return changed


static func take(kept: Dictionary, look_saved := false) -> void:
	changed = kept.duplicate(true)
	# Pre-hub profiles did not record the built-in right stick.
	for id: String in LOOK:
		if changed.has(id) and changed[id][1].is_empty() and not look_saved:
			if conflicts(id, ACTIONS[id][2][0]).is_empty(): changed[id][1] = ACTIONS[id][2].duplicate()
	# Older profiles may already use C or Option. Preserve their bindings
	# and give each new default a free key, so the prompt stays playable.
	if changed.has("counter") or changed.is_empty(): return
	var used := {}
	for action: String in changed.keys():
		for word: String in words(action, 0): used[word] = true
		if action != "aim" and "axis:4+" in words(action, 1):
			_own("counter")
			changed.counter[1] = []
	for action: String in ["counter", "crouch"]:
		if action == "crouch" and kept.has("crouch"): continue
		if words(action, 0).is_empty() or not used.has(words(action, 0)[0]): continue
		_own(action)
		changed[action][0] = []
		for key: int in [KEY_Y, KEY_U, KEY_K, KEY_P]:
			var word := "key:%d" % key
			if used.has(word): continue
			changed[action][0] = [word]
			used[word] = true
			break
