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
	"look_left": ["Look left", ["key:4194319"], []],
	"look_right": ["Look right", ["key:4194321"], []],
	"look_up": ["Look up", ["key:4194320"], []],
	"look_down": ["Look down", ["key:4194322"], []],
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
const AXIS_NAMES := {"0-": "Left stick", "0+": "Left stick", "1-": "Left stick", "1+": "Left stick", "4+": "LT", "5+": "RT"}

## action to [keyboard words, gamepad words] where they differ from ACTIONS.
static var changed := {}
## The last thing touched was a gamepad.
static var pad := false
static var touch := false
const TOUCH := {
	"forward":"Stick up", "back":"Stick down", "left":"Stick left", "right":"Stick right",
	"look_up":"Swipe up","look_down":"Swipe down","look_left":"Swipe left","look_right":"Swipe right",
	"run":"Run","jump":"Dodge","crouch":"Crouch","counter":"Guard","use":"Use","takedown":"Grab",
	"kill":"Cut","horse":"Horse","whistle":"Whistle","heal":"Heal","aim":"Aim","fire":"Strike",
	"scope":"Scope","zoom_in":"Zoom +","zoom_out":"Zoom −","reload":"Heavy","wheel":"Wheel",
	"slot1":"Fists","slot2":"Knife","slot3":"Pistol","slot4":"Rifle","slot5":"Blade","slot6":"Bow",
	"slot7":"Bombs","slot8":"Lures","glass":"Glass","goggles":"Night","draw":"Gun","swap":"Swap",
	"throw":"Throw","lean_left":"Lean L","lean_right":"Lean R","zero_up":"Zero +","zero_down":"Zero −",
	"bag":"Bag","map":"Map","missions":"Tasks","manual":"Lessons","dress":"Dress","craft":"Craft",
	"wait":"Wait","help":"Help","pause":"Pause","save":"Save","fullscreen":"Full screen"
}


static func install() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action): InputMap.erase_action(action)
		InputMap.add_action(action, 0.35)
		for word: String in words(action, 0) + words(action, 1): InputMap.action_add_event(action, event(word))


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
	if pad: return "Left stick"
	var keys := PackedStringArray()
	for action in ["forward", "left", "back", "right"]:
		var key := hint(action)
		if key.length() > 1 and key not in ["Up", "Left", "Down", "Right"]: return "Move"
		keys.append(key)
	if keys == PackedStringArray(["Up", "Left", "Down", "Right"]): return "Arrow keys"
	return "".join(keys)


## Shared bindings are resolved by context, including LT for melee or aiming.
const APART := [["counter", "aim"], ["use", "lean_right"], ["throw", "lean_right"], ["swap", "lean_left"], ["kill", "lean_left"], ["wheel", "lean_left"]]


## Other actions lose this binding unless the two are told apart by context.
static func rebind(action: String, e: InputEvent) -> bool:
	var word := word_of(e)
	if word == "": return false
	var device := 1 if e is InputEventJoypadButton or e is InputEventJoypadMotion else 0
	for other: String in ACTIONS:
		if other == action or [other, action] in APART or [action, other] in APART: continue
		if word in words(other, device):
			_own(other)
			changed[other][device] = words(other, device).filter(func(w: String) -> bool: return w != word)
	_own(action)
	changed[action][device] = [word]
	install()
	return true


static func _own(action: String) -> void:
	if not changed.has(action): changed[action] = [ACTIONS[action][1].duplicate(), ACTIONS[action][2].duplicate()]


static func restore() -> void:
	changed = {}
	install()


static func notice(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton: pad = false
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): pad = true


static func take(kept: Dictionary) -> void:
	changed = kept
	# Older profiles may already use C or Option. Preserve their bindings
	# and give each new default a free key, so the prompt stays playable.
	if changed.has("counter") or changed.is_empty(): return
	var used := {}
	for action: String in kept.keys():
		for word: String in words(action, 0): used[word] = true
		if action != "aim" and "axis:4+" in words(action, 1):
			_own("counter")
			changed.counter[1] = []
	for action: String in ["counter", "crouch"]:
		if action == "crouch" and kept.has("crouch"): continue
		if not used.has(words(action, 0)[0]): continue
		_own(action)
		changed[action][0] = []
		for key: int in [KEY_Y, KEY_U, KEY_K, KEY_P]:
			var word := "key:%d" % key
			if used.has(word): continue
			changed[action][0] = [word]
			used[word] = true
			break
