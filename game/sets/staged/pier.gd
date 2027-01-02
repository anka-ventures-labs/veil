extends "res://game/sets/stage.gd"
## The last evening in Yunjing, at the end of a pier. Pike's key clip comes back
## to him with the sand of a desert in its collar; while they speak he works at it,
## and when it gives, that sand runs out over the water. Then one boat goes west.
## Without Pike, Eli stands there with the clip alone.
## Metres of the harbour: the pier is at x = 40, from z = 12 to 36; the river is
## open to the west of it, where the sun goes down, and their boat lies to the east.
const Token := preload("res://game/sets/token.gd")
const Kit := preload("res://world/kit.gd")
const GLOW := 1.6
const DECK := Vector3(1.056, -.15, .3)
const Evening := preload("res://game/sets/staged/pier_water.gd")
var _clip: Node3D
var _compass: Node3D
var _needle: Node3D
var _boat: MeshInstance3D
var _sand: CPUParticles3D
var _collar: Node3D
var _still: Shader
var _last_spot := Vector3.ZERO


func _init() -> void:
	room = "Field"


func begin() -> void:
	_clip = Node3D.new()
	add_child(_clip)
	var g := Props.new()
	g.dusty = .2
	Token.clip(g, Transform3D.IDENTITY)
	g.build(_clip)
	_compass = _case()
	_boat = MeshInstance3D.new()
	_boat.mesh = Kit.piece("ship_river").mesh
	add_child(_boat)
	_boat.hide()
	_sand = CPUParticles3D.new()
	var grain := SphereMesh.new()
	grain.radius = .00045
	grain.height = .0009
	grain.radial_segments = 6
	grain.rings = 3
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("e0b070")
	paint.emission_enabled = true
	paint.emission = Color("b06a24")
	paint.emission_energy_multiplier = .35
	grain.material = paint
	_sand.mesh = grain
	_sand.amount = 350 if Mobile.on() else 2000
	_sand.lifetime = .34
	_sand.local_coords = false
	_sand.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sand.emission_sphere_radius = .0032
	_sand.direction = Vector3.DOWN
	_sand.spread = 9.0
	_sand.gravity = Vector3(.15, -6.0, .05)
	_sand.initial_velocity_min = .02
	_sand.initial_velocity_max = .14
	_sand.scale_amount_min = .5
	_sand.scale_amount_max = 1.3
	_sand.emitting = false
	add_child(_sand)
	# The collar again, a hair wider, so that it can be seen to turn.
	_collar = Node3D.new()
	_clip.add_child(_collar)
	_collar.position = Vector3(Token.ring(0.).x, .003, 0)
	var c := Props.new()
	c.of = "bare"
	c.lathe([[.0054, -.0217], [.0091, -.0196], [.0095, -.017], [.0095, .017], [.0091, .0196], [.0054, .0217]], Vector3.ZERO, Token.COLLAR, Basis.IDENTITY, 26)
	for i in 26:
		var out := Vector3(cos(TAU * i / 26), 0, sin(TAU * i / 26))
		c.bar(out * .0097 + Vector3.DOWN * .0135, out * .0097 + Vector3.UP * .0135, .0010, .0008, "a9a598", out)
	c.build(_collar)
	_evening()


## The sun's path on the river for this scene only: `end` gives the river back.
func _evening() -> void:
	# The grey world of the tests has no river.
	var ground: Variant = game.world.get("ground")
	if ground == null or ground.water == null: return
	# A phone would stand still while it is made ready, for the sake of one reflection.
	if Mobile.on(): return
	var water: ShaderMaterial = ground.water
	_still = water.shader
	var evening := Shader.new()
	evening.code = Evening.CODE
	water.shader = evening
	water.set_shader_parameter("path", Vector3(1.0, .62, .34) * GLOW)


func end() -> void:
	if _still: game.world.ground.water.shader = _still


## An olive soldier's compass, its lid folded back.
func _case() -> Node3D:
	var out := Node3D.new()
	add_child(out)
	var p := Props.new()
	p.of = "paint"
	p.lathe([[0, 0], [.0265, 0], [.0285, .002], [.0285, .011], [.0270, .0135], [.0245, .0135], [.0240, .0105], [0, .0105]], Vector3.ZERO, "4c5136", Basis.IDENTITY, 40)
	for i in 40: p.box(Vector3(.0012, .007, .0016), Vector3(cos(TAU * i / 40) * .0289, .0062, sin(TAU * i / 40) * .0289), "3b3f2a", Vector3(0, -TAU * i / 40, 0))
	p.lathe([[0, 0], [.0265, 0], [.0285, .002], [.0285, .006], [.0265, .0065], [.0255, .003], [0, .003]], Vector3(0, .010, -.0575), "4c5136", Basis(Vector3.RIGHT, .5), 40)
	p.cone(Vector3(-.011, .009, -.0295), Vector3(.011, .009, -.0295), .0028, "2e3122", 1., 10)
	p.of = "paper"
	p.cone(Vector3(0, .0100, 0), Vector3(0, .0108, 0), .0238, "d8d6c4", 1., 40)
	p.of = "moulded"
	for i in 36:
		var a := TAU * i / 36
		var long := .0046 if i % 9 == 0 else .0030 if i % 3 == 0 else .0018
		p.box(Vector3(.0006 if i % 9 else .0013, .0003, long), Vector3(sin(a) * (.0225 - long * .5), .0111, -cos(a) * (.0225 - long * .5)), "23241c", Vector3(0, -a, 0))
	p.build(out)
	_needle = Node3D.new()
	out.add_child(_needle)
	_needle.position.y = .0126
	var n := Props.new()
	n.of = "moulded"
	# The camera comes close: narrow enough steps to read as a straight edge.
	for k in 36:
		var w := .0052 * (1.0 - k / 36.0)
		n.box(Vector3(w, .0005, .0006), Vector3(0, 0, -.0011 - .00049 * k), "c22a18")
		n.box(Vector3(w, .0005, .0006), Vector3(0, 0, .0011 + .00049 * k), "20221c")
	n.of = "bare"
	n.cone(Vector3(0, -.001, 0), Vector3(0, .0012, 0), .0022, "c29140", .7, 14)
	n.build(_needle)
	return out


func thing(name_: String) -> Vector3:
	if _cast.has(name_): return eyes(name_)
	match name_:
		"zero": return global_position
		"clip": return _clip.global_position
		"compass": return _compass.global_position
		"boat": return _boat.global_position + Vector3.UP * 1.5
		"sun": return at(40 - 84.8, 6.5, 30 + 53)
		"hill": return at(40 - 60, 9, 30 - 10)
		"river": return at(-20, 1.2, 62)
		"up": return at(32, 2.6, 36)
	return global_position


func tick(_dt: float) -> void:
	if _still: game.world.ground.water.set_shader_parameter("sun", game.world.daylight.rig.sun_direction)
	_needle.rotation.y = age * 5.2 + 1.3 * sin(age * 2.3) + .7 * sin(age * 5.1)
	_compass.visible = beat == "compass"
	_clip.visible = not beat in ["act_five", "compass", "turn"]
	_sand.emitting = false
	if beat == "turn":
		# Away from the sun, to the sound of his own keys.
		node("pike").rotation.y = global_rotation.y + deg_to_rad(lerpf(-70., -190., smoothstep(.5, 1.5, t))) + PI
	var away := beat == "act_five"
	_boat.visible = away
	if away:
		# Out on the stream, under way, with the two of them before the mast.
		var along := Vector3(-.86, 0, .51)
		_boat.global_transform = Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), at(21.5, .02 * sin(age * .9), 45.0) + along * 1.5 * t)
		_boat.rotate_object_local(Vector3.BACK, .010 * sin(age * .8))
		for row: Array in [["me", 1.05, 6.9], ["pike", -.35, 6.5]]:
			if not _cast.has(row[0]): continue
			var n := node(row[0])
			n.global_position = _boat.global_transform * Vector3(row[1], _deck(), row[2])
			n.rotation.y = _boat.global_rotation.y + PI


func _deck() -> float:
	return -.13


func act(tag: String, p: Node3D, _dt: float) -> void:
	if beat == "act_five": return
	Hands.sleeves(p)
	var b := p.global_basis.orthonormalized()
	var alone := not _cast.has("pike")
	if close_up in ["work", "gives", "clip"] or (beat == "pier" and not alone):
		# The metal by itself: who holds it holds it above the picture.
		Hands.ease(p, "R")
		Hands.ease(p, "L")
		if tag == ("me" if alone or beat == "pier" else "pike"): _hang(p, b)
		return
	if tag == "me":
		if alone:
			var w := smoothstep(.4, 1.8, t) if beat == "pier" else 1.0
			if beat == "sail": w = 1.0 - .45 * smoothstep(when("until") - .5, when("until") + .3, t)
			_in_palm(p, tag, "R", b, w, 1.0 if beat == "sail" and t > when("until") - .4 else .0)
			Hands.ease(p, "L")
	elif tag == "pike":
		if beat in ["pier", "turn"]: return
		if beat == "compass":
			var on := p.global_position + b * Vector3(-.06, 1.17, -.36)
			contact["pikeL"] = Hands.lay(p, "L", on, -Vector3.UP + b.z * .1, b * Vector3(.30, 0, -1), {}, .6, b * Vector3(-.5, -.9, .1), memo(tag))
			_compass.global_transform = Transform3D(b, Hands.palm(p, "L") + Vector3.UP * .013 - b.z * .01)
			Hands.ease(p, "R")
		else:
			_work(p, b)


## Flat in the hand, the keys toward his wrist.
func _in_palm(p: Node3D, tag: String, side: String, b: Basis, w: float, shut: float) -> void:
	var x := 1.0 if side == "R" else -1.0
	var on := p.global_position + b * Vector3(.07 * x, lerpf(.92, 1.15, w), -.38)
	contact[tag + side] = Hands.lay(p, side, on, -Vector3.UP + b.z * .12, b * Vector3(-.32 * x, .04, -1), {}, .55 + .45 * shut, b * Vector3(.5 * x, -.9, .1), memo(tag), smoothstep(.0, .35, w))
	_clip.global_transform = Transform3D(Basis(b.x, -b.z, Vector3.UP).rotated(Vector3.UP, .5 * x), Hands.palm(p, side) + Vector3.UP * .014)


## The ring hangs from a hand that is over the edge of the picture, and swings a
## little. It does not turn, and does not, and then the collar gives, and what was
## in it since the storm runs out.
func _hang(p: Node3D, b: Basis) -> void:
	var free := when("together") if beat == "boat" else INF
	var high := Vector3(.20, 1.57, -.40) if beat == "pier" else Vector3(.0, 1.26, -.30)
	var jerk := exp(-maxf(t - free, 0.0) * 5.0) * sin((t - free) * 38.0) * .05 if t > free else 0.0
	var swing := Basis(b.z, .035 * sin(age * 2.1) + jerk) * Basis(Vector3.UP, .10 * sin(age * 1.3) + (.25 if beat != "pier" else -PI * .5))
	_clip.global_transform = Transform3D(swing * b, p.global_position + b * high)
	_collar.rotation.y = .06 * sin(age * 7.0) * maxf(0.0, sin(age * 1.7)) if t < free else 2.6 * smoothstep(free, free + .5, t)
	_sand.global_position = _clip.global_transform * Vector3(Token.ring(0.).x, -.0205, 0)
	_sand.emitting = t > free + .08 and t < free + 2.6


## At it with both hands, when he is seen from farther off.
func _work(p: Node3D, b: Basis) -> void:
	var mid := p.global_position + b * Vector3(-.01, 1.215, -.345)
	var twist := .10 * sin(age * 3.1) * maxf(0.0, sin(age * .9))
	var face := (b.z + Vector3.UP * .45).normalized()
	var up := (Vector3.UP - face * Vector3.UP.dot(face)).normalized()
	_clip.global_transform = Transform3D(Basis(up.cross(face), up, face).rotated(face, .16), mid)
	var g := _clip.global_transform
	contact["pikeR"] = Hands.grip(p, "R", g * Vector3(.030, .003, 0), g.basis.y.rotated(face, twist * .5), .011, b * Vector3(.7, -.6, .1), memo("pike"))
	var under := p.global_position + b * Vector3(-.005, 1.085, -.355)
	contact["pikeL"] = Hands.lay(p, "L", under, -Vector3.UP + b.z * .12, b * Vector3(.55, .02, -1), {}, .85, b * Vector3(-.5, -.9, .1), memo("pike"))
