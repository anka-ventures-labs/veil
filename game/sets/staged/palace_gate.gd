extends "res://game/sets/stage.gd"
## The morning after: the palace gate is opened from within, and there is nobody
## in there. The scene begins in the dark behind the leaves and ends in the court,
## with one old man in it. Eli has brought the papers for a man who is not at home.
## Metres of the square: the gate is at z = -36, its leaves at -33.8, the throne
## hall at -116. x is to the east.
const Papers := preload("res://game/sets/staged/ink_papers.gd")
const LEAVES := Vector3(0, 0, -33.8)
var _door := {}
var _sheet: Node3D
var _bundle: MeshInstance3D
var _dry: CPUParticles3D


func _init() -> void:
	room = "Field"
	frost = true


func begin() -> void:
	for row: Dictionary in game.doors.rows:
		if row.id == "palace_gate": _door = row
	if _door: _door.shape.disabled = true
	_sheet = Papers.new()
	add_child(_sheet)
	_sheet.setup(Papers.FORD, null, "dcc293", .005, 4)
	var b := Props.new()
	for i in 7: b.box(Vector3(.262, .0022, .342), Vector3(.001 * sin(i * 2.7), -.0045 - .0024 * i, .0015 * sin(i * 1.3)), "d9bd8e" if i % 2 else "b99562", Vector3(0, .010 * sin(i * 3.1), 0))
	_bundle = b.build(_sheet)
	_dry = _leaves()


## What the wind has brought into the court since the first frost.
func _leaves() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(.13, .08)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("b5793a")
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = .9
	card.material = paint
	c.mesh = card
	c.amount = 90
	c.lifetime = 6.0
	c.preprocess = 6.0
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(13, .25, 12)
	c.direction = Vector3(1, .22, .15)
	c.spread = 24.0
	c.gravity = Vector3(.1, -.28, 0)
	c.initial_velocity_min = .5
	c.initial_velocity_max = 2.2
	c.angular_velocity_min = -260.0
	c.angular_velocity_max = 260.0
	c.particle_flag_rotate_y = true
	c.angle_min = -180.0
	c.angle_max = 180.0
	c.scale_amount_min = .6
	c.scale_amount_max = 1.3
	var tones := Gradient.new()
	tones.colors = PackedColorArray([Color(1, .9, .7), Color(.62, .42, .3)])
	c.color_initial_ramp = tones
	add_child(c)
	c.position = Vector3(-4, .35, -58)
	return c


func thing(name_: String) -> Vector3:
	if _cast.has(name_): return eyes(name_)
	match name_:
		"zero": return global_position
		"papers": return _sheet.global_position
		"stroke": return _sheet.spot(.33, .45)
		"court": return at(0, 3.0, -75)
		"gate": return at(0, 3.0, -36)
		"west": return at(-60, 3.0, 12)
	return global_position


## How far the leaves have come round, 0 to 1.
func _open() -> float:
	if beat == "dark": return .82 * smoothstep(.9, 6.4, t)
	return 1.0


func tick(_dt: float) -> void:
	if _door:
		var o := _open()
		for i in _door.leaves.size():
			_door.leaves[i].basis = _door.rest[i] * Basis(Vector3.UP, -(-1.0 if i == 0 else 1.0) * 1.65 * o)
	_dry.emitting = true


func act(tag: String, p: Node3D, _dt: float) -> void:
	if tag != "me": return
	Hands.sleeves(p)
	# The papers in both hands, at his belt; they sink as he understands.
	var b := p.global_basis.orthonormalized()
	var low := 0.0
	if beat == "shock": low = smoothstep(.4, 2.2, t)
	elif beat in ["lingzhou", "winter"]: low = 1.0
	if beat == "winter": low = 1.0 - .5 * smoothstep(when("let's") - .3, when("let's") + .6, t)
	var mid := p.global_position + b * Vector3(.02, lerpf(1.14, 1.03, low), lerpf(-.34, -.31, low))
	_sheet.rest(mid, (b * Vector3(0, .84, .55)).normalized(), b * Vector3(0, -.3, 1))
	var g := _sheet.global_transform
	for s: String in ["L", "R"]:
		var x := -1.0 if s == "L" else 1.0
		contact["me" + s] = Hands.lay(p, s, g * Vector3(.095 * x, -.020, .06), -g.basis.y, g.basis * Vector3(-.72 * x, 0, -.69), Hands.flat(g * Vector3(0, -.020, 0), -g.basis.y), .45, b * Vector3(.55 * x, -.8, .25), memo("me"))


func end() -> void:
	if not _door: return
	for i in _door.leaves.size(): _door.leaves[i].basis = _door.rest[i] * Basis(Vector3.UP, -(-1.0 if i == 0 else 1.0) * 1.65 * _door.open)
	_door.shape.disabled = _door.open > .35
