extends "res://game/sets/stage.gd"
## Vega at the infirmary, at dusk. She is wringing out a cloth when he comes out
## of the dark; the lanterns of her house are behind her, and nothing but the
## evening behind him. What they have of Danny lies in Eli's hand.
## Metres of the house: it is behind z = 4, its bench at x = 3.
const Tags := preload("res://game/sets/staged/tags.gd")
const BENCH := Vector3(3.0, .0, 5.05)
var _cloth: MeshInstance3D
var _bowl: MeshInstance3D
var _tags: Node3D
var _still := 0.0


func _init() -> void:
	room = "Field"
	frost = true


func begin() -> void:
	# What the bench lacks for her work.
	var b := Props.new()
	b.lathe([[.0, .0], [.07, .0], [.085, .012], [.15, .075], [.165, .10], [.158, .102], [.142, .078], [.08, .02], [.0, .016]], Vector3.ZERO, "6d4a2c")
	b.disc(Vector3.UP * .072, .135, .004, "55646b")
	_bowl = b.build(self, BENCH + Vector3(.18, .56, -.42))
	var c := Props.new()
	for i in 9:
		var a := Vector3(0, (i - 4.5) * .034, 0)
		var twist := .012 * Vector3(sin(i * 1.9), 0, cos(i * 1.9))
		c.cone(a + twist, a + Vector3.UP * .036 - twist * .6, .019 + .003 * sin(i * 2.3), "cfc4ae" if i % 2 else "bdb29b", .95, 12)
	_cloth = c.build(self)
	_tags = Tags.new()
	add_child(_tags)
	_tags.hide()
	# The lanterns reach the two of them, and the windows.
	lamp(Vector3(1.2, 2.5, 5.4), "ff9d4e", 5.5, 1.5, .35, true)
	lamp(Vector3(3.3, 2.5, 5.4), "ffa65c", 5.0, 1.1, .35)


func thing(name_: String) -> Vector3:
	match name_:
		"tags": return _tags.global_position
		"cloth": return _cloth.global_position
	return global_position


## Her hands stop when she hears him.
func tick(dt: float) -> void:
	_still = move_toward(_still, 1.0 if beat == "turn" or beat == "enter" and t > 4.3 else 0.0, dt * 3.0)
	_cloth.visible = beat in ["enter", "turn"]
	_tags.visible = beat in ["buried", "cake"]


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == "vega":
		if beat in ["enter", "turn"]:
			# Both fists on the cloth, turned against one another.
			var wring := sin(age * 2.6) * (1.0 - _still)
			var mid := p.global_position + b * Vector3(0, 1.06 + .012 * wring, -.36)
			var way := (b * Vector3(1, .10 + .05 * wring, 0)).normalized()
			_cloth.global_transform = Transform3D(Basis(b.z, way, b.z.cross(way).normalized()).orthonormalized(), mid)
			for s: String in ["L", "R"]:
				var side := -1.0 if s == "L" else 1.0
				contact["vega" + s] = Hands.grip(p, s, mid + way * .085 * side, (-way * side).rotated(way, .25 * wring * side), .019, b * Vector3(side * .7, -.7, .2), memo(tag))
		elif beat == "cake":
			# She shuts her hand over his, and over what is in it.
			var w := smoothstep(when("end") - .7, when("end") + .2, t)
			var on := _tags.global_position
			contact["over"] = Hands.lay(p, "R", on + Vector3.UP * lerpf(.10, .022, w), Vector3.UP, b * Vector3(-.15, 0, -1), Hands.flat(on, Vector3.UP), .5, b * Vector3(.5, -.7, .1), memo(tag), w)
	elif beat in ["buried", "cake"]:
		# He brings it up, and opens his hand.
		var w := smoothstep(when("got") - 1.3, when("got") - .35, t) if beat == "buried" else 1.0
		var at_ := p.global_position + b * Vector3(.10, lerpf(.92, 1.13, w), -.40)
		Hands.lay(p, "R", at_, -Vector3.UP + b.z * .15, b * Vector3(-.35, .05, -1), {}, .55, b * Vector3(.45, -.9, .1), memo(tag), w)
		if beat == "cake": Hands.ease(p, "L")
		_tags.visible = w > .3
		_tags.rest(Hands.palm(p, "R") + Vector3.UP * .012, b)
