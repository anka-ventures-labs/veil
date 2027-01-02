extends "res://game/sets/stage.gd"
## The ruined shrine over the valley, at the end of the day: the stone Buddha who
## stayed, one oil lamp on his altar, and the sun going down where both trails go.
## Vega has carried a packet up here. Eli knows the stitches, and turns over what is in it.
## Metres of the hideout: the altar is at x 10.8 to 11.7, z .8 to 3.2, and its top at 1.16.
const Paper := preload("res://game/sets/staged/shrine_paper.gd")
const LAMP := Vector3(10.98, 1.16, 1.42)
var _paper: Node3D
var _flame: MeshInstance3D
var _wick: OmniLight3D
var _gone := false
var _crown: MeshInstance3D


func _init() -> void:
	room = "Field"


func begin() -> void:
	_paper = Paper.new()
	add_child(_paper)
	var p := Props.new()
	p.of = "glaze"
	p.lathe([[.0, .0], [.030, .0], [.034, .008], [.058, .026], [.062, .032], [.055, .031], [.030, .014], [.0, .012]], Vector3.ZERO, "6a4a33")
	p.cone(Vector3(.0, .018, 0), Vector3(.046, .040, 0), .0032, "2a211a", 1., 8)
	p.build(self, LAMP)
	var f := Props.new()
	f.lathe([[.0, .0], [.0062, .010], [.0074, .020], [.0050, .034], [.0, .052]], Vector3.ZERO, "ffffff", Basis.IDENTITY, 12)
	_flame = f.build(self, LAMP + Vector3(.046, .038, 0))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(5.2, 2.5, .85)
	_flame.material_override = glow
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wick = lamp(LAMP + Vector3(-.06, .16, 0), "ff9d4a", 4.6, 1.5, .5, true)

	# Her hair leaves the skin bare at the crown, which only a picture from behind shows.
	var h := Props.new()
	h.of = "cloth"
	h.dusty = 0.0
	h.oval(Vector3.ZERO, Vector3(.034, .046, .046), "17100e")
	_crown = h.build(self)
	_crown.hide()


func thing(name_: String) -> Vector3:
	match name_:
		"paper": return _paper.global_position
		"lamp": return _flame.global_position
		"buddha": return at(11.2, 1.95, 2.0)
	return global_position


func tick(_dt: float) -> void:
	if beat == "qing" and close_up == "over" and not _gone:
		# He is on his way by the time the picture is there.
		_gone = true
		node("me").global_position = cinema._on_ground([8.0, 2.3])
		node("me").rotation.y = global_rotation.y + deg_to_rad(-50.0) + PI
		_cast.me.to = cinema._on_ground([1.0, 8.4])
		node("vega").rotation.y = global_rotation.y + deg_to_rad(-52.0) + PI
		_cast.me.pace = 1.25
	_crown.visible = beat == "qing" and close_up == "over"
	if _crown.visible:
		var b := node("vega").global_basis.orthonormalized()
		_crown.global_transform = Transform3D(b, person("vega").head() + b * Vector3(.004, .082, .062))
	_flame.rotation.z = .10 * cos(age * 5.4) + .05 * sin(age * 19.1)
	_flame.scale.y = .96 + .09 * sin(age * 12.5)


## Which of the two lies in the hand: the packet, the face of the receipt, its back.
func _shows(what: String) -> void:
	_paper.visible = what != ""
	_paper.packet.visible = what == "packet"
	_paper.sheet.visible = what != "packet"


func on_cut() -> void:
	_gone = false
	match beat:
		"shrine": _shows("packet" if _cast.has("vega") else "face")
		"six": _shows("packet")
		"stitches", "seal": _shows("packet" if beat == "stitches" else "face")
		"empty": _shows("face")
		_: _shows("")
	# Until she takes it up, and while he is alone, the packet lies by the lamp.
	var lies := not _cast.has("vega")
	_paper.packet.top_level = lies
	if lies:
		_paper.packet.global_transform = Transform3D(global_basis * Basis(Vector3.UP, -1.25), at(10.93, 1.162, 1.72))
		_paper.packet.visible = beat != "leave"
		_paper.visible = true
		_paper.sheet.visible = beat in ["shrine", "seal", "starve"]
	elif beat == "shrine": _paper.global_transform = Transform3D(global_basis * Basis(Vector3.UP, -1.25), at(10.93, 1.162, 1.72))


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == "vega" and beat == "six":
		# She has it on her open hand, and holds it out to him when she comes to it.
		var w := smoothstep(when("parcel") - 1.0, when("parcel") - .1, t)
		_hold(tag, p, b, Vector3(-.02, lerpf(1.02, 1.11, w), lerpf(-.24, -.37, w)), 0.0)
	elif tag == "me":
		if beat == "stitches":
			# First the thread, then what it kept shut.
			var opened := t > when("receipt") - .55
			_shows("face" if opened else "packet")
			_hold(tag, p, b, Vector3(.0, 1.17, -.33), 0.0)
		elif beat == "empty" or beat == "seal":
			var word := "wrote"
			var turn := smoothstep(when(word) - .95, when(word) - .30, t)
			_hold(tag, p, b, Vector3(.0, 1.19, -.33), turn)
		elif not _cast.has("vega") and beat in ["shrine", "starve"]: _hold(tag, p, b, Vector3(.0, 1.10, -.32), 0.0 if beat == "shrine" else 1.0)


## A thing on the left hand, which is open under it, and the right hand at its edge.
## `turn` is how far the sheet has been turned over, along its long side.
func _hold(tag: String, p: Node3D, b: Basis, where: Vector3, turn: float) -> void:
	var on := p.global_position + b * where
	# Towards his eyes, by a third.
	var tilt := Basis(b.x, .56)
	var up := tilt * b.y
	var far := tilt * -b.z
	var lift := sin(turn * PI)
	# The palm is under its near end, and the fingers come up to it and no farther.
	var under := on + up * .010
	contact[tag + "L"] = Hands.lay(p, "L", on - up * .012 - far * .045 - b.x * .012, -up, (far + b.x * .30).normalized(), Hands.flat(under, -up), .45, b * Vector3(-.5, -.95, .1), memo(tag))
	var rest_ := under + up * (.011 + .055 * lift)
	_paper.global_transform = Transform3D(Basis(b.x, up, -far).orthonormalized().rotated(far, turn * PI), rest_ + far * .020)
	# The fingers of the other hand on the corner next to him. Alone he has it there only to turn the sheet.
	var w := 1.0 if _cast.has("vega") else smoothstep(.02, .25, turn) * (1.0 - smoothstep(.80, .98, turn))
	if w <= 0.0: return
	var edge := rest_ + b.x * (.070 - .02 * lift) - far * .065
	contact[tag + "R"] = Hands.lay(p, "R", edge + b.x * .070 - far * .030 + up * .016, (up + b.x * .20).normalized(), (far * .55 - b.x).normalized(), Hands.flat(rest_ + up * .005, up), .5, b * Vector3(.75, -.7, .1), memo(tag + "r"), w)
