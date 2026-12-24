extends RefCounted
## Every action with its keys, buttons and sticks, and rebinding. An event is
## written as a word: key:87, mouse:1, pad:0, axis:5+.

const PAD_LOOK := [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
## name: [label, keyboard or mouse, gamepad]
const ACTIONS := {
	"forward": ["Walk forward", ["key:87"], ["axis:1-"]],
	"back": ["Walk back", ["key:83"], ["axis:1+"]],
	"left": ["Step left", ["key:65"], ["axis:0-"]],
	"right": ["Step right", ["key:68"], ["axis:0+"]],
	"run": ["Run, hold breath", ["key:4194325"], ["pad:7"]],
	"crouch": ["Crouch", ["key:67", "key:4194326"], ["pad:1"]],
	"jump": ["Jump, climb over", ["key:32"], ["pad:0"]],
	"use": ["Use, talk, take", ["key:69"], ["pad:2"]],
	"takedown": ["Knock out, take hold, lift a body, parry", ["key:86"], ["pad:8"]],
	"whistle": ["Whistle", ["key:72"], ["pad:11"]],
	"kill": ["Use the knife", ["key:75"], ["pad:14"]],
	"draw": ["Draw or put away the gun", ["key:70"], ["pad:3"]],
	"swap": ["Other gun", ["key:81"], ["pad:9"]],
	"aim": ["Aim", ["mouse:2"], ["axis:4+"]],
	"fire": ["Fire", ["mouse:1"], ["axis:5+"]],
	"reload": ["Reload", ["key:82"], ["pad:12"]],
	"lean_left": ["Lean left while aiming", ["key:81"], ["pad:9"]],
	"lean_right": ["Lean right while aiming", ["key:69"], ["pad:10"]],
	"zoom_in": ["More magnification", ["mouse:4"], ["pad:11"]],
	"zoom_out": ["Less magnification", ["mouse:5"], []],
	"zero_up": ["Zero the scope farther", ["key:46"], []],
	"zero_down": ["Zero the scope nearer", ["key:44"], []],
	"throw": ["Throw, hold to aim", ["key:84"], ["pad:10"]],
	"thunder": ["Ready a thunder charge", ["key:71"], []],
	"slot1": ["Choose stones", ["key:49"], []],
	"slot2": ["Choose firecrackers", ["key:50"], []],
	"slot3": ["Choose thunder charges", ["key:51"], []],
	"dress": ["Change clothes", ["key:88"], ["pad:13"]],
	"wait": ["Wait", ["key:90"], []],
	"map": ["Map and papers", ["key:4194306", "key:77", "key:74"], ["pad:4"]],
	"craft": ["Field kit", ["key:66"], []],
	"pause": ["Pause", ["key:4194305"], ["pad:6"]],
	"save": ["Save", ["key:4194336"], []],
	"fullscreen": ["Full screen", ["key:4194342"], []],
}
const PAD_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 11: "Up", 12: "Down", 13: "Left", 14: "Right"}
const AXIS_NAMES := {"0-": "Left stick", "0+": "Left stick", "1-": "Left stick", "1+": "Left stick", "4+": "LT", "5+": "RT"}

## action to [keyboard words, gamepad words] where they differ from ACTIONS.
static var changed := {}
## The last thing touched was a gamepad.
static var pad := false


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
		"key": return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code.to_int() as Key) if DisplayServer.get_name() != "headless" else code.to_int() as Key)
		"mouse": return {"1": "Left mouse", "2": "Right mouse", "3": "Middle mouse", "4": "Wheel up", "5": "Wheel down"}.get(code, "Mouse " + code)
		"pad": return PAD_NAMES.get(code.to_int(), "Pad " + code)
	return AXIS_NAMES.get(code, "Axis " + code)


## What to press for an action, on the device in use.
static func hint(action: String) -> String:
	var list := words(action, 1 if pad else 0)
	if list.is_empty(): list = words(action, 0)
	return name_of(list[0]) if not list.is_empty() else "Unbound"


## Pairs that may share a key: leaning is only for aiming, the other never is.
const APART := [["use", "lean_right"], ["throw", "lean_right"], ["swap", "lean_left"], ["whistle", "zoom_in"]]


## Binds one key or button. Whoever had it on that device loses it, except a
## pair that is told apart by aiming.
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
