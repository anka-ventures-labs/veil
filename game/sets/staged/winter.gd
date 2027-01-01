extends "res://game/sets/stage.gd"
## The landing at Lingzhou on the first morning of the last act. Ice on the
## moat, the wall of the winter court over it, and in the east the copper of
## the storm. A woman holds an empty bowl up to a guard; when he has done with
## her she leaves it on the mooring post, and it stands there to the end.
##
## Metres of the landing: the water and the wall are at z, the pier goes out
## from z = 3.3, the post is at [1.9, 3.5]. Serves all four openings of the act:
## whoever is not in the cast is not asked for.
const Bowl := preload("res://game/sets/staged/bowl.gd")
const POST := Vector3(1.88, .735, 3.5)
const WATER := -1.1
var _bowl: Node3D
var _left := false
var _sent := {}
var _faced := {}   # how they stood before they turned to the storm
var _bank: ShaderMaterial
var _blown: CPUParticles3D


func _init() -> void:
	room = "Field"
	frost = true
	bed = "field"
	bed_db = -21.0


func begin() -> void:
	_bowl = Bowl.make(self, "4b3a2c", false)[0]
	_ice()
	_rime()
	if DisplayServer.get_name() != "headless": _storm()


## The copper bank behind the last hills of the east. Farther off than the one in
## film.gd: the mountain has to stand before it.
func _storm() -> void:
	_bank = ShaderMaterial.new()
	_bank.shader = preload("res://game/sets/wall_far.gdshader")
	for row: Array in [["span", 2000.0], ["tall", 577.0], ["near", .0], ["lit", Color("b9744a")], ["deep", Color("553024")], ["air", Color("b39a88")]]: _bank.set_shader_parameter(row[0], row[1])
	var card := QuadMesh.new()
	card.size = Vector2(5200, 1500)
	card.center_offset = Vector3(0, 690, 0)
	var far := MeshInstance3D.new()
	far.mesh = card
	far.material_override = _bank
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	far.ignore_occlusion_culling = true
	add_child(far)
	far.position = Vector3(-120, -40, -2400)
	# What it sends ahead: dry dust over the planks, only in the shot that looks there.
	_blown = CPUParticles3D.new()
	var bit := QuadMesh.new()
	bit.size = Vector2(.018, .018)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(1.0, .66, .36, .6)
	paint.albedo_texture = cinema._film._soft() if cinema._film else null
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	bit.material = paint
	_blown.mesh = bit
	_blown.amount = 90 if Mobile.on() else 220
	_blown.lifetime = 3.0
	_blown.preprocess = 3.0
	_blown.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_blown.emission_box_extents = Vector3(5, 1.6, 5)
	_blown.direction = Vector3(.5, .05, 1)
	_blown.spread = 14.0
	_blown.gravity = Vector3.ZERO
	_blown.initial_velocity_min = 1.6
	_blown.initial_velocity_max = 3.4
	_blown.scale_amount_min = .3
	_blown.scale_amount_max = 1.3
	add_child(_blown)
	_blown.position = Vector3(0, 1.7, -1)
	_blown.hide()


## The moat is frozen but for the way the ferry keeps open.
func _ice() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 12
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step_ := 1.55
	for i in range(-22, 23):
		for j in range(0, 17):
			var x := (i + .5 * (j % 2)) * step_ + chance.randf_range(-.22, .22)
			var z := 5.6 + j * step_ * .87 + chance.randf_range(-.2, .2)
			var lane := .55 + .10 * z + .45 * sin(z * .7)
			if absf(x) < 1.75 and z < 10.6: continue
			if absf(x - .6 * sin(z * .16)) < lane and z > 9.0: continue
			if Vector2(x + 2.6, z - 9.4).length() < 2.1 or Vector2(x - 7.5, z - 8.6).length() < 2.3: continue
			var r := step_ * chance.randf_range(.50, .585)
			var high := WATER + .035 + chance.randf_range(0., .03)
			var tip := Vector3(chance.randf_range(-.012, .012), 1, chance.randf_range(-.012, .012)).normalized()
			var n := 6 + chance.randi() % 2
			var turn := chance.randf() * .5
			var pale := chance.randf_range(.72, 1.)
			var rim: Array[Vector3] = []
			for k in n:
				var a := turn + TAU * k / n
				var out := r * chance.randf_range(.90, 1.10)
				rim.append(Vector3(x + cos(a) * out, high - (tip.x * cos(a) + tip.z * sin(a)) * out, z + sin(a) * out))
			for k in n:
				var a := rim[k]
				var b := rim[(k + 1) % n]
				# White at the edge, where it was ground on the next one; dark and clear within.
				for row: Array in [[Vector3(x, high, z), Color(.40, .50, .58) * pale], [a, Color(.80, .87, .93) * pale], [b, Color(.80, .87, .93) * pale]]:
					s.set_normal(tip)
					s.set_color(Color(row[1].r, row[1].g, row[1].b))
					s.add_vertex(row[0])
				var out := ((a + b) * .5 - Vector3(x, high, z)).normalized()
				for q: Vector3 in [a, a - Vector3.UP * .09, b, b, a - Vector3.UP * .09, b - Vector3.UP * .09]:
					s.set_normal(out)
					s.set_color(Color(.62, .74, .84))
					s.add_vertex(q)
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .34
	paint.metallic_specular = .55
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = paint
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Old snow where nobody treads: along the edge of the planks, on the post, on the bank.
func _rime() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 41
	var p := Props.new()
	p.dusty = .0
	p.of = "paper"
	var high := func(z: float) -> float:
		for row: Array in [[3.2, .03, 4.6, .05], [4.6, .05, 7.6, -.72], [7.6, -.72, 9.7, -.74]]:
			if z <= row[2]: return lerpf(row[1], row[3], clampf((z - row[0]) / (row[2] - row[0]), 0., 1.))
		return -.74
	for s: float in [-1., 1.]:
		for i in 46:
			var z := 3.35 + i * .137
			p.oval(Vector3(s * (1.15 + chance.randf_range(-.05, .05)), high.call(z) + .008, z), Vector3(chance.randf_range(.05, .11), chance.randf_range(.010, .020), chance.randf_range(.07, .12)), "d5dde6", Vector3(0, chance.randf(), 0), 8)
	p.oval(POST - Vector3.UP * .012, Vector3(.108, .020, .108), "dbe2ea", Vector3.ZERO, 14)
	p.build(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func thing(name_: String) -> Vector3:
	match name_:
		"bowl": return _bowl.global_position + Vector3.UP * .05
		"wall": return at(1.0, 7.5, 38.0)
		"gate": return at(0, 4.5, 38.0)
		"post": return at(POST.x, POST.y, POST.z)
		"storm": return at(-20.0, 16.0, -90.0)
	return global_position


func on_cut() -> void:
	_sent.clear()
	_faced.clear()
	if shot.has("put") and beat == "dock": _left = false
	if beat in ["hair", "nopike", "novega", "walls", "city"]: _left = true


## Somebody sets out in the middle of a shot.
func _go(tag: String, second: float, x: float, z: float, pace_: float) -> void:
	if _sent.has(tag) or t < second or not _cast.has(tag): return
	_sent[tag] = true
	cinema._cast[tag].to = cinema._on_ground([x, z])
	cinema._cast[tag].pace = pace_


## He turns where he stands, from a second on.
func _turn(tag: String, second: float, yaw: float, long := .9) -> void:
	if t < second or not _cast.has(tag): return
	var n := node(tag)
	var goal := global_rotation.y + deg_to_rad(yaw) + PI
	if not _sent.has(tag + "turn"): _sent[tag + "turn"] = n.rotation.y
	n.rotation.y = lerp_angle(_sent[tag + "turn"], goal, smoothstep(0., 1., (t - second) / long))


func tick(_dt: float) -> void:
	if _bank:
		_bank.set_shader_parameter("clock", age * 1.3)
		_blown.visible = beat in ["wind", "wind_v", "cost"] and (close_up == "east" or beat == "cost")
	# Seen from behind, they all stand turned to what comes.
	for tag: String in ["me", "vega", "pike"]:
		if not _cast.has(tag): continue
		if close_up == "east":
			if not _faced.has(tag): _faced[tag] = node(tag).transform
			if tag == "vega": node(tag).global_position = cinema._on_ground([.27, 4.92])
			node(tag).rotation.y = global_rotation.y + deg_to_rad({"me": 176., "vega": 168., "pike": 186.}[tag]) + PI
		elif _faced.has(tag):
			node(tag).transform = _faced[tag]
			_faced.erase(tag)
	if beat == "walls":
		_turn("me", when("emperor") - .75, 14.0)
		_turn("pike", when("emperor") - .1, -24.0)
	if beat == "turn":
		_left = t > 1.05
		_go("w", 1.9, 7.5, 1.2, 1.15)
		_go("g", .7, -7.0, 2.6, 1.0)
	if _left or not _cast.has("w"): _bowl.global_transform = global_transform * Transform3D(Basis(Vector3.UP, .6), POST + Vector3.UP * .004)


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == "w" and not _left and beat in ["dock", "empty", "sealed", "turn"]:
		# Out to him at first; then it goes down.
		var up := 1.0
		if beat == "empty": up = smoothstep(.2, .9, t)
		elif beat == "sealed": up = 1. - smoothstep(when("empty") - .2, when("empty") + 1.1, t)
		var spot := p.global_position + b * Vector3(0, lerpf(.97, 1.16, up), lerpf(-.30, -.42, up))
		var axes := Bowl.axes(b) * Basis(Vector3.BACK, .34 * up)
		if beat == "turn":
			var w := smoothstep(.1, 1.0, t)
			spot = spot.lerp(at(POST.x, POST.y + .004, POST.z), w)
			axes = Bowl.axes(b)
		_bowl.global_transform = Transform3D(axes, spot + Vector3.UP * .002 * sin(age * 2.3))
		Hands.sleeves(p)
		Bowl.turn_back(p)
		for s: String in ["L", "R"]: contact[tag + s] = Bowl.hold(p, s, _bowl, memo(tag))
	elif tag == "w" and beat == "turn": for s: String in ["L", "R"]: Hands.ease(p, s)
	elif tag == "vega" and beat == "doc":
		# She has him by the arm, to feel that he is there.
		var w := smoothstep(when("end") - .1, when("end") + .55, t)
		if w > 0.:
			var arm := bone("pike", "R UpperArm")
			var low := bone("pike", "R Forearm")
			var way := (low.origin - arm.origin).normalized()
			var on := arm.origin.lerp(low.origin, .48)
			var out: Vector3 = (p.head() - on).slide(way).normalized()
			contact["arm"] = Hands.lay(p, "L", on + out * .062, out, (way * -.35 + out.cross(way)).normalized(), Hands.rod(on, way, .056), .7, Vector3(.5, -.75, -.3), memo(tag), w)
		Hands.ease(p, "R")
	elif tag in ["me", "pike", "vega"]:
		for s: String in ["L", "R"]: if not shot.get("hands", {}).get(tag, {}).has(s): Hands.ease(p, s)
