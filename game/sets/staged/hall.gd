extends "res://game/sets/stage.gd"
## The side hall of the palace, from the inside. Nobody hurries here. A clerk sits at the
## end of a long dark room, under a chair in which nobody sits; the whole realm stands
## before him as nine small tablets, and he lays down those that are finished with.
## Whoever comes walks the length of the room in a blade of light from the doors.
## Metres of the hall: the floor is at .95, the clerk at x = -8, the doors at x = 9.4.
const Writing := preload("res://game/sets/staged/hall_writing.gd")
const Goods := preload("res://props/props.gd")
const FLOOR := .952
const DOOR := 9.4
const TOP := FLOOR + .78
## Of the table: its middle, and where the sheet lies.
const TABLE := Vector3(-7.20, FLOOR, 0)
const SHEET := Vector3(-7.47, TOP, -.13)
const TABLET := Vector3(.013, .118, .052)
const RED := "7c1d14"
## How much day there is in the doorway.
const BEAM := 4.5
var _leaves: Array[Node3D] = []
var _tablets: Array[Node3D] = []
var _mark: MeshInstance3D
var _order: MeshInstance3D
var _folded: Node3D
var _seal: Node3D
var _beam: SpotLight3D
var _glow: MeshInstance3D
var _open := 0.0


func _init() -> void:
	room = "Room"


func begin() -> void:
	_build_room()
	_build_table()
	# One blade of day, and one lamp for whoever writes.
	_beam = SpotLight3D.new()
	_beam.light_color = Color("cfdcf2")
	_beam.light_energy = BEAM
	_beam.spot_range = 24.0
	_beam.spot_angle = 24.0
	_beam.spot_attenuation = .55
	_beam.spot_angle_attenuation = .4
	_beam.light_volumetric_fog_energy = .5
	_beam.shadow_enabled = _rich()
	_beam.shadow_bias = .03
	_beam.shadow_blur = 1.2
	add_child(_beam)
	_beam.look_at_from_position(at(DOOR + 1.0, 3.3, 0), at(-9.0, .9, 0), Vector3.UP)
	lamp(Vector3(-7.25, TOP + .42, -.86), "ffb066", 4.2, .85, .25, true)


## What the shut hall lacks: pillars, a way of red cloth, a seat above the clerk's, doors.
func _build_room() -> void:
	var p := Props.new()
	p.dusty = 0.0
	for x: float in [-4.7, -1.75, 1.75, 4.7, 7.7]:
		for s: float in [-1., 1.]:
			var foot := Vector3(x, FLOOR, 2.35 * s)
			p.of = "moulded"
			p.lathe([[.0, .0], [.33, .0], [.34, .05], [.30, .10], [.235, .14]], foot, "8a857b")
			p.of = "moulded"
			p.cone(foot + Vector3.UP * .12, foot + Vector3.UP * 3.75, .195, RED, .94, 24)
			p.of = "wood"
			p.box(Vector3(.34, .22, 1.5), foot + Vector3(0, 3.42, 0), "20342f")
	p.of = "cloth"
	p.box(Vector3(15.6, .012, 1.9), Vector3(1.6, FLOOR + .006, 0), "5c1511")
	for s: float in [-1., 1.]: p.box(Vector3(15.6, .014, .07), Vector3(1.6, FLOOR + .007, .86 * s), "a87b34")
	# Two steps up to the empty seat.
	p.of = "wood"
	p.box(Vector3(1.5, .20, 3.4), Vector3(-9.75, FLOOR + .10, 0), "3a1712")
	p.box(Vector3(1.15, .20, 2.8), Vector3(-9.95, FLOOR + .30, 0), "451a13")
	for s: float in [-1., 1.]: p.box(Vector3(.02, .03, 3.4 if s < 0 else 2.8), Vector3(-8.99 if s < 0 else -9.365, FLOOR + (.19 if s < 0 else .39), 0), "a87b34")
	# The end wall with its doorway.
	for s: float in [-1., 1.]: p.box(Vector3(.22, 7.0, 2.5), Vector3(DOOR + .1, FLOOR + 3.5, 2.48 * s), "2c0f0c")
	p.box(Vector3(.22, 3.85, 2.6), Vector3(DOOR + .1, FLOOR + 5.1, 0), "2c0f0c")
	p.box(Vector3(.30, .26, 2.9), Vector3(DOOR + .06, FLOOR + 3.28, 0), "8a6a2c")
	p.build(self)
	for s: float in [-1., 1.]:
		var hinge := Node3D.new()
		add_child(hinge)
		hinge.position = Vector3(DOOR, FLOOR, 1.24 * s)
		var d := Props.new()
		d.of = "paint"
		d.dusty = 0.0
		d.box(Vector3(.075, 3.17, 1.235), Vector3(0, 1.585, -.6175 * s), RED)
		for y: float in [.35, 1.25, 2.9]: d.box(Vector3(.10, .09, 1.2), Vector3(0, y, -.6175 * s), "511009")
		d.of = "bare"
		for i in 5:
			for j in 7: d.oval(Vector3(-.045, .55 + .36 * j, (-.14 - .24 * i) * s), Vector3(.022, .034, .034), "b08a3e", Vector3.ZERO, 8)
		d.build(hinge)
		_leaves.append(hinge)
	# The day outside, too bright to see anything in it.
	var sky := QuadMesh.new()
	sky.size = Vector2(3.0, 3.6)
	_glow = MeshInstance3D.new()
	_glow.mesh = sky
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(.95, 1.08, 1.28)
	white.disable_fog = true
	_glow.material_override = white
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_glow.position = Vector3(DOOR + 1.12, FLOOR + 1.7, 0)
	_glow.rotation.y = -PI * .5
	var chair := Goods.make("armchair")
	add_child(chair)
	chair.position = Vector3(-10.0, FLOOR + .40, 0)
	chair.rotation.y = PI * .5
	chair.scale = Vector3.ONE * 1.28
	var stool := Goods.make("stool")
	add_child(stool)
	stool.position = Vector3(-8.05, FLOOR, 0)


func _build_table() -> void:
	var p := Props.new()
	p.of = "moulded"
	p.dusty = 0.0
	p.box(Vector3(.78, .05, 2.3), TABLE + Vector3(0, .755, 0), "1a0c0a")
	p.box(Vector3(.70, .11, 2.2), TABLE + Vector3(0, .675, 0), "3a120d")
	for x: float in [-.33, .33]:
		for z: float in [-1.05, 1.05]: p.box(Vector3(.075, .64, .075), TABLE + Vector3(x, .32, z), "2a0e0b")
	p.box(Vector3(.03, .52, 2.1), TABLE + Vector3(.33, .36, 0), "3a120d")
	p.of = "bare"
	p.box(Vector3(.79, .012, 2.31), TABLE + Vector3(0, .727, 0), "9a7433")
	# The lamp, the ink stone, a brush at rest, the red paste in its dish.
	var l := Vector3(-7.25, TOP, -.86)
	p.lathe([[.0, .0], [.060, .0], [.064, .012], [.016, .03], [.012, .18], [.018, .20], [.050, .215], [.056, .235], [.050, .234], [.0, .222]], l, "8f6a2e")
	p.of = "moulded"
	p.box(Vector3(.17, .022, .105), Vector3(-7.22, TOP + .011, -.47), "1c1b1e")
	p.box(Vector3(.11, .004, .07), Vector3(-7.24, TOP + .0225, -.47), "08080a")
	p.cone(Vector3(-7.33, TOP + .030, -.40), Vector3(-7.12, TOP + .030, -.37), .0052, "8a5a30", 1., 10)
	p.cone(Vector3(-7.33, TOP + .030, -.40), Vector3(-7.375, TOP + .026, -.406), .0060, "171113", .1, 10)
	p.of = "glaze"
	p.lathe([[.0, .0], [.046, .0], [.050, .012], [.050, .022], [.044, .022], [.042, .014], [.0, .014]], Vector3(-7.17, TOP, .07), "d8dcd6")
	p.lathe([[.0, .020], [.041, .0165], [.042, .0145]], Vector3(-7.17, TOP, .07), "a81c13")
	# A rack for the tablets.
	p.of = "wood"
	p.box(Vector3(.035, .010, .80), Vector3(-7.318, TOP + .005, .56), "20100c")
	p.build(self)
	var f := Props.new()
	f.lathe([[.0, .0], [.0062, .010], [.0074, .020], [.0050, .034], [.0, .052]], Vector3.ZERO, "ffffff", Basis.IDENTITY, 12)
	var flame := f.build(self, l + Vector3.UP * .232)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(5.2, 2.5, .85)
	flame.material_override = glow
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 9: _tablets.append(_tablet(i))
	# The order, a little turned, and the mark that is not on it yet.
	_order = _sheet("order", Vector2(.215, .282), SHEET + Vector3.UP * .0015, .03)
	_mark = _sheet("mark", Vector2(.062, .062), SHEET + Vector3(-.082, .0024, .046), .05)
	# As the rider has it: folded, with the seal outside.
	_folded = Node3D.new()
	add_child(_folded)
	var fold := Props.new()
	fold.of = "paper"
	fold.dusty = 0.0
	for i in 3: fold.box(Vector3(.086, .0015, .128), Vector3(.001 * i, .0018 * i, 0), "cdb98c" if i % 2 else "e2d3aa", Vector3(0, .01 * (i - 1), 0))
	fold.build(_folded)
	var red := _sheet("mark", Vector2(.046, .046), Vector3.ZERO, 0.0)
	red.reparent(_folded, false)
	red.transform = Transform3D(Basis.IDENTITY, Vector3(.0, .0052, -.030))
	_seal = Node3D.new()
	add_child(_seal)
	var s := Props.new()
	s.of = "glaze"
	s.dusty = 0.0
	s.box(Vector3(.062, .040, .062), Vector3(0, .020, 0), "b9c4a6")
	s.box(Vector3(.0615, .003, .0615), Vector3(0, .0015, 0), "a81c13")
	s.lathe([[.024, .040], [.019, .052], [.023, .064], [.021, .078], [.0, .086]], Vector3.ZERO, "aab894")
	s.build(_seal)


## Something written that lies on the table, its top away from him.
func _sheet(what: String, size: Vector2, where: Vector3, turn: float) -> MeshInstance3D:
	var card := PlaneMesh.new()
	card.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = Writing.drawn(what)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = .9
	m.metallic_specular = .15
	var out := MeshInstance3D.new()
	out.mesh = card
	out.material_override = m
	add_child(out)
	out.position = where
	# The writing is read from his side: its foot is towards -x.
	out.rotation.y = -PI * .5 + turn
	return out


func _tablet(i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(-7.318, TOP + .010, .235 + .078 * i)
	var p := Props.new()
	p.of = "moulded"
	p.dusty = 0.0
	p.box(TABLET, Vector3(0, TABLET.y * .5, 0), "1b0f0d")
	p.box(Vector3(TABLET.x * .9, .010, TABLET.z * .7), Vector3(0, TABLET.y + .003, 0), "2b1512")
	p.build(n)
	for side: float in [-1., 1.]:
		var face := QuadMesh.new()
		face.size = Vector2(.040, .096)
		var m := StandardMaterial3D.new()
		m.albedo_texture = Writing.drawn("names")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = .4
		m.uv1_scale = Vector3(1. / 9., 1., 1.)
		m.uv1_offset = Vector3(i / 9., 0., 0.)
		m.roughness = .35
		m.metallic = .6
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var q := MeshInstance3D.new()
		q.mesh = face
		q.material_override = m
		n.add_child(q)
		q.position = Vector3((TABLET.x * .5 + .0006) * side, TABLET.y * .5, 0)
		q.rotation.y = PI * .5 * side
	return n


func thing(name_: String) -> Vector3:
	match name_:
		"tablet": return at(-7.33, TOP + .06, .30)
		"tablets": return at(-7.32, TOP + .05, .50)
		"pay": return at(-7.32, TOP + .09, .235 + .078 * 2)
		"west": return at(-7.318, TOP + .07, .235 + .078 * 3)
		"order": return at(SHEET.x, SHEET.y, SHEET.z)
		"mark": return _mark.global_position
		"doors": return at(DOOR, FLOOR + 1.5, 0)
		"chair": return at(-10.0, FLOOR + 1.4, 0)
	return global_position


func sit(tag: String) -> Dictionary:
	if tag != "clerk": return {}
	var b := global_basis.orthonormalized()
	# He sits upright, and only his head goes down to what he reads.
	return {"w": 1.0, "ahead": b.get_euler().y - PI * .5, "hip": at(-7.98, FLOOR + .56, 0), "lean": .07 + .05 * _reach, "turn": 0.0, "twist": -.10 * _reach, "fist": .12,
		"tilt": .008 * sin(age * .5), "nod": .02 + .006 * sin(age * .8),
		"L": at(-7.56, TOP + .03, -.30), "R": at(-7.56, TOP + .03, .17),
		"lf": at(-7.62, FLOOR + .10, -.17), "rf": at(-7.62, FLOOR + .10, .17), "le": Vector3(.55, -.8, -.1), "re": Vector3(-.55, -.8, -.1), "lk": Vector3(.2, .35, 1.), "rk": Vector3(-.2, .35, 1.)}


var _reach := 0.0


func on_cut() -> void:
	if beat == "doors": _open = 0.0
	elif beat != "act_three": _open = 1.0
	_mark.hide()
	_order.visible = not beat in ["dark", "act_three"]
	_folded.visible = beat == "dark"


## How far the second tablet has gone over.
func _down() -> float:
	if beat == "doors": return 0.0
	if beat != "noon": return 1.0
	return pow(smoothstep(when("noon") - .10, when("noon") + .32, t), 1.6)


func tick(_dt: float) -> void:
	if beat == "doors": _open = smoothstep(.5, 4.6, t)
	elif beat == "act_three": _open = 1.0 - smoothstep(shot.time - 3.6, shot.time - .9, t)
	for i in 2: _leaves[i].rotation.y = 1.28 * _open * (-1.0 if i == 0 else 1.0)
	_beam.light_energy = BEAM * smoothstep(.0, .06, _open)
	_tablets[0].rotation.z = PI * .5
	_tablets[1].rotation.z = PI * .5 * _down()
	# The army's pay stands next in the row. He has his finger on it already.
	_tablets[2].rotation.z = .36 * smoothstep(1.2, 3.2, t) if beat == "act_three" else 0.0
	for i in 3: _tablets[i].position.x = -7.318 + .006 * sin(_tablets[i].rotation.z)
	_seal.visible = true
	var press := 0.0
	if beat == "move":
		# He presses it down on "order", looking at the rider; what it left is the picture after.
		press = smoothstep(when("name") - .5, when("order") - .02, t)
		_mark.visible = t > when("order")
	var rest_ := at(-7.40, TOP, .085)
	var on := _mark.global_position - global_basis.y * .0008
	var high := maxf(0.0, 1.0 - press)
	_seal.global_position = rest_ if beat != "move" or close_up == "seal" or t < when("name") - .9 else on + global_basis.y * .11 * high
	_seal.global_basis = global_basis * Basis(Vector3.UP, .05)
	_reach = move_toward(_reach, 1.0 if beat == "noon" and t > when("noon") - 1.0 or beat == "act_three" else 0.0, _dt * 2.0)


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == "rider" and beat == "dark":
		# It goes under his breastplate, against the chest.
		var chest: Vector3 = bone(tag, "Spine2").origin + b * Vector3(.02, .03, -.205)
		var up := (b * Vector3(.05, .18, -1)).normalized()
		var way := (b * Vector3(-.75, .45, 0)).slide(up).normalized()
		_folded.global_transform = Transform3D(Basis(up.cross(-way), up, -way).orthonormalized(), chest)
		contact["order"] = Hands.lay(p, "R", chest + up * .012 - way * .055, up, way, Hands.flat(chest + up * .007, up), .5, b * Vector3(.8, -.7, .1), memo(tag))
	if tag != "clerk": return
	var fwd := global_basis.x
	var right := global_basis.z
	# The left hand lies on the sheet and keeps it where it is.
	var l := at(SHEET.x - .055, TOP + .004, SHEET.z - .115)
	contact["clerkL"] = Hands.lay(p, "L", l, Vector3.UP, fwd + right * .35, Hands.flat(at(0, TOP + .002, 0), Vector3.UP), .5, b * Vector3(-.8, -.6, .2), memo(tag))
	if beat == "move" and close_up != "seal" and t > when("name") - .9:
		var g := _seal.global_position + Vector3.UP * .064
		contact["seal"] = Hands.grip(p, "R", g, (fwd * .9 - right * .45 + Vector3.UP * .1).normalized(), .021, b * Vector3(.8, -.5, .2), memo(tag))
		return
	if beat in ["noon", "act_three"]:
		# One finger on the head of it, and it comes down towards him.
		var w := smoothstep(.2, 1.2, t) if beat == "act_three" else smoothstep(when("noon") - 1.1, when("noon") - .25, t) * (1.0 - smoothstep(when("noon") + .9, when("noon") + 1.6, t))
		var which := _tablets[1 if beat == "noon" else 2]
		var a: float = which.rotation.z
		var head_: Vector3 = which.global_position + fwd * (-.126 * sin(a) - .004) + Vector3.UP * (.128 * cos(a) + .010)
		if w > 0.0:
			_rest_right(p, tag, b, fwd, right)
			contact["tablet"] = Hands.lay(p, "R", head_ - fwd * .100 + Vector3.UP * .010, Vector3.UP, fwd - right * .12, Hands.flat(head_, Vector3.UP), .5, b * Vector3(.8, -.5, .2), memo(tag + "t"), w)
			return
	_rest_right(p, tag, b, fwd, right)


func _rest_right(p: Node3D, tag: String, b: Basis, fwd: Vector3, right: Vector3) -> void:
	contact["clerkR"] = Hands.lay(p, "R", at(-7.545, TOP + .004, .085), Vector3.UP, fwd - right * .30, Hands.flat(at(0, TOP, 0), Vector3.UP), .5, b * Vector3(.8, -.6, .2), memo(tag))
