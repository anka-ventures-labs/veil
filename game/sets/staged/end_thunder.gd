extends "res://game/sets/stage.gd"
## The evening of that day, at the door of the farmhouse. Two neighbours come
## out of the dusk with a lantern and with what the village says. Lan holds the
## captain's order before the light: it shines through, and there are her
## mother's three red stitches. Each of the six ways the day can have gone has
## its own words and faces here, and the same light; where nobody else is there
## to hear it, Eli reads the order alone. At the end the lantern goes away
## across the yard, and the paper is in his coat.
## Metres of the yard: the door and its lantern are at [-2.9, -5.4], the gate at [6, 13.5].
const Order := preload("res://game/sets/staged/end_order.gd")
## Where the lantern of the house hangs, to the eye and to the paper.
const HUNG := Vector3(-2.9, 1.86, -5.10)
var _order: Node3D
var _glow: StandardMaterial3D
var _plain: Material
var _sheet: MeshInstance3D
var _carried: OmniLight3D
var _alone := false


func _init() -> void:
	room = "Field"


func begin() -> void:
	_alone = not _cast.has("lan")
	_order = Order.new()
	add_child(_order)
	_sheet = _order.open.get_child(0)
	# A lantern behind a sheet of paper: the ink stays dark, the red and the paper burn.
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.vertex_color_use_as_albedo = true
	_glow.albedo_color = Color(.92, .52, .24)
	lamp(Vector3(HUNG.x, HUNG.y + .16, HUNG.z + .62), "ff9d4c", 6.5, 1.45, .25, true)
	if _cast.has("w"):
		person("w").hold("lantern")
		_carried = lamp(Vector3.ZERO, "ffa95e", 3.4, .9, .35)


func thing(name_: String) -> Vector3:
	match name_:
		"order": return _order.global_position
		"hung": return at(HUNG.x, HUNG.y, HUNG.z)
		"lantern": return Hands.palm(person("w"), "R") + Vector3.DOWN * .30 if _cast.has("w") else at(HUNG.x, HUNG.y, HUNG.z)
		"coat": return bone("me", "Spine2").origin + node("me").global_basis.orthonormalized() * Vector3(-.03, .05, -.15)
		"gate": return at(6, 1.4, 13)
		"arm": return bone("tian", "R Forearm").origin if _cast.has("tian") else global_position
	return global_position


## Who has the order: Lan till her father takes it, he till Eli does.
func _with() -> String:
	if _alone: return "me"
	match beat:
		"warrant": return "lan"
		"seal": return "tian"
		"go": return "me"
		"yard", "leave": return ""
	return "tian" if beat in ["blame", "search", "twice", "week", "wait"] else "me" if beat == "dawn" else ""


## How far it is put away in his coat.
func _put() -> float:
	if _alone: return smoothstep(when("trace") - .2, when("trace") + 1.0, t) if beat == "go" else 1.0 if beat == "leave" else 0.0
	return smoothstep(when("end") - .9, when("end") + .2, t) if beat == "go" else 1.0 if beat == "dawn" else 0.0


func tick(_dt: float) -> void:
	_order.visible = _with() != "" and _put() < .98
	_order.fold(_put() > .0)
	_sheet.material_override = _glow if _lit() > .5 else null
	# It comes before the lantern, and the light comes through it.
	_glow.albedo_color = Color(.34, .17, .075).lerp(Color(.92, .52, .24), smoothstep(-.35, .75, t - when("mother's"))) if beat == "warrant" else _glow.albedo_color
	if _carried: _carried.global_position = thing("lantern") + Vector3.DOWN * .02


## Whether Lan has it before the lantern. Only the sheet is seen there, close:
## with her arm stretched up, her wide sleeve does not bear being looked at.
func _lit() -> float:
	return 1.0 if beat == "warrant" and close_up == "red" else 0.0


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == _with(): match tag:
		"lan":
			var up := _lit()
			var mid := (p.global_position + b * Vector3(-.10, 1.10, -.36)).lerp(_before(), up)
			Hands.sleeves(p)
			_hold(p, "L", mid, (b * Vector3(-.10, .45, -1)).lerp(global_basis * Vector3(.15, -.05, 1), up), Vector3.UP, lerpf(.09, .165, up))
			Hands.ease(p, "R")
		"tian":
			var low := .18 * smoothstep(.2, 1.2, t) if beat != "seal" else 0.0
			_hold(p, "L", p.global_position + b * Vector3(-.02, 1.13 - low, -.34), b * Vector3(.05, .85, .60), b * Vector3(0, .6, -1))
			_second(p, "R")
		"me":
			if _put() <= .0:
				var near := 1.0 if _alone else smoothstep(0.0, .8, t)
				_hold(p, "L", p.global_position + b * Vector3(-.02, lerpf(1.06, 1.15, near), -.35), b * Vector3(.05, .85, .60), b * Vector3(0, .6, -1))
				# Close to the paper, over his right arm: the cuff of it gapes.
				if _alone and beat == "seal" and close_up != "face": Hands.ease(p, "R")
				else: _second(p, "R")
			elif _put() < .98:
				var mid := (p.global_position + b * Vector3(.0, 1.12, -.34)).lerp(thing("coat"), _put())
				_order.stand(mid, b * Vector3(.1, .2, -1), Vector3.UP)
				var out: Vector3 = _order.global_basis.z
				contact["away"] = Hands.lay(p, "R", mid + out * .014, out, b * Vector3(-1, .25, .15), Hands.flat(mid, out), .5, Vector3(-.75, -.55, -.1), memo("me"))
				Hands.ease(p, "L")
			elif beat == "dawn" or beat == "leave" and _alone and t < 1.2:
				var on := thing("coat")
				var out := b * Vector3(0, .10, -1)
				contact["rest"] = Hands.lay(p, "R", on + out * .010, out, b * Vector3(-1, .25, .1), Hands.flat(on, out), .45, Vector3(-.75, -.55, -.1), memo("me"), 1.0 - smoothstep(.1, 1.0, t))
	elif tag == "tian" and beat == "dawn": Hands.ease(p, "L")
	# He still feels where they twisted it.
	if tag == "tian" and beat == "wait" and close_up == "arm": _rub(p)


## The place before the lantern, as far under it as her arm goes.
func _before() -> Vector3:
	return at(HUNG.x - .16, 1.60, HUNG.z + .34)


## `far`: how far from the middle of the sheet. Her sleeve is longer than her hand.
func _hold(p: Node3D, side: String, mid: Vector3, out: Vector3, up: Vector3, far := .090) -> void:
	var s := 1.0 if side == "R" else -1.0
	_order.stand(mid, out, up)
	var o: Basis = _order.global_basis
	var on := mid + o.x * far * s - o.y * .070
	contact[side] = Hands.lay(p, side, on - o.z * .027, -o.z, -o.x * s * .62 + o.y * .75, Hands.flat(on - o.z * .012, -o.z), .05, Vector3(-.55 * s, -.85, -.15), memo(p.name))
	Hands._thumb(p, side, .75)


func _second(p: Node3D, side: String) -> void:
	var s := 1.0 if side == "R" else -1.0
	var o: Basis = _order.global_basis
	var on := _order.global_position + o.x * .084 * s - o.y * .055
	contact[side + "2"] = Hands.lay(p, side, on - o.z * .027, -o.z, -o.x * s * .62 + o.y * .75, Hands.flat(on - o.z * .012, -o.z), .05, Vector3(-.55 * s, -.85, -.15), memo(p.name))
	Hands._thumb(p, side, .75)


func _rub(p: Node3D) -> void:
	var q := p.global_position + p.global_basis.orthonormalized() * Vector3(.06, 1.15, -.27)
	Hands.lay(p, "L", q, Vector3.UP, p.global_basis.orthonormalized() * Vector3(1, .05, -.25), {}, .8, Vector3(.7, -.7, -.1), memo("tian"))
	var f := bone("tian", "L Forearm").origin
	var h := bone("tian", "L Hand").origin
	var down := (h - f).normalized()
	var b := p.global_basis.orthonormalized()
	var on := f.lerp(h, .45 + .12 * sin(age * 2.0))
	var out := (-b.z + b.y * .5 + b.x * .3).slide(down).normalized()
	_order.hide()
	contact["rub"] = Hands.lay(p, "R", on + out * .046, out, down.cross(out) * -1.0, Hands.rod(on, down, .044), .7, Vector3(-.6, -.8, -.2), memo("tian"))
