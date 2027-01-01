extends "res://game/sets/stage.gd"
## The opening of act III. A cart of salt comes to the last well at sundown, and a
## starving soldier holds his bowl under it for grain. What he has then is salt. He
## lets the bowl fall when he is ordered off; Eli picks it up, and leaves it behind
## him, empty, when he walks toward the fort.
## Metres of the caravan stop: +z is west, to the town, the fort and the sun.
const Cart := preload("res://game/sets/staged/act3_cart.gd")
const Ranks := preload("res://game/sets/staged/act3_ranks.gd")
const Horse := preload("res://animals/horse.gd")
const Town := preload("res://props/props.gd")
const AXLE := Vector3(1.55, 0, -1.6)
## Where the bowl is held out, where it falls, and where he leaves it.
const HELD := Vector3(.03, 1.07, -1.02)
## Where the salt falls that he tips out.
const SPILT := Vector3(.03, 0, -1.17)
const LIES := Vector3(-.28, .0, -.95)
var _cart: Node3D
var _mule: Node3D
var _others: Array = []
var _bowl: Node3D
var _salt: MeshInstance3D
var _stream: MeshInstance3D
var _grains: CPUParticles3D
## What he poured out, on the ground.
var _heap: MeshInstance3D
var _ranks: Node3D
var _blow: CPUParticles3D
var _tilt := 0.0
## The last light in the bowl he leaves behind.
var _glow: OmniLight3D


func _init() -> void:
	room = "Field"
	bed = "desert"
	bed_db = -24.0


func begin() -> void:
	_cart = Cart.new()
	add_child(_cart)
	_cart.load_up()
	_mule = _beast("mule", 11)
	# Two more of the caravan, for the one picture they are seen in.
	for i in 2:
		var c := Cart.new()
		add_child(c)
		c.load_up()
		_others.append([c, _beast(["mule", "pony"][i], 23 + i)])
	_bowl = Node3D.new()
	add_child(_bowl)
	# As big as the farmhouse bowl, so that a hand knows it (Hands.BOWL).
	var b := Props.new()
	b.of = "wood"
	b.lathe([[.0, .0], [.046, -.002], [.053, .012], [.067, .022], [.091, .041], [.111, .066], [.1225, .092], [.1252, .105], [.1215, .107], [.1175, .092], [.105, .068], [.084, .045], [.058, .027], [.0, .017]], Vector3.ZERO, "6b472a", Basis.IDENTITY, 48)
	b.build(_bowl)
	var s := Props.new()
	s.oval(Vector3.ZERO, Vector3(1., .15, 1.), "e9e6df", Vector3.ZERO, 28)
	s.oval(Vector3(.12, .07, .05), Vector3(.52, .16, .48), "f3f1ec", Vector3.ZERO, 20)
	for i in 70: s.oval(Vector3(.8 * sin(i * 2.4) * sqrt(i / 70.), .135 - .09 * i / 70., .8 * cos(i * 2.4) * sqrt(i / 70.)), Vector3.ONE * (.014 + .008 * (i % 3)), "ffffff", Vector3.ZERO, 5)
	_salt = s.build(_bowl)
	var f := Props.new()
	f.cone(Vector3.ZERO, Vector3.DOWN, .0034, "f6f3ec", .7, 9)
	_stream = f.build(self)
	_grains = _falling()
	var h := Props.new()
	h.cone(Vector3(0, -.004, 0), Vector3(0, .034, 0), .085, "efece4", .12, 26)
	h.oval(Vector3.ZERO, Vector3(.10, .007, .088), "e9e6dd", Vector3.ZERO, 24)
	for i in 60: h.oval(Vector3(.16 * sin(i * 2.4) * sqrt(i / 60.), .002, .15 * cos(i * 2.4) * sqrt(i / 60.)), Vector3.ONE * (.0016 + .0009 * (i % 3)), "faf8f2", Vector3.ZERO, 5)
	_heap = h.build(self)
	_heap.global_position = _floor(SPILT.x, SPILT.z)
	_heap.hide()
	_blow = _dust()
	_glow = lamp(at(.72, 1.35, -3.15), "ffc88c", 1.3, .9)
	var far: Node3D = Ranks.new()
	add_child(far)
	_ranks = far
	# The fort's drill yard, four hundred metres off: they stand to the east.
	var yard := Transform3D(global_basis, at(20.0, 0, 436.0))
	_ranks.muster(game, [["guard", 401, "spear", "guard"], ["guard", 402, "spear", "guard"], ["guard", 403, "spear", "guard"], ["soldier", 404, "spear", "guard"]], Ranks.rows(yard, 24, 15, 1.35, 1.7, _ground), 2)


func _beast(kind: String, n: int) -> Node3D:
	var h := Horse.create(kind, n)
	add_child(h)
	h.tack(false)
	return h


func _ground(p: Vector3) -> float:
	var hit: Dictionary = game.ray(p + Vector3.UP * 3.0, p - Vector3.UP * 9.0, 1)
	return hit.position.y if hit else global_position.y


func _falling() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var g := SphereMesh.new()
	g.radius = .0013
	g.height = .0026
	g.radial_segments = 5
	g.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("faf8f2")
	m.roughness = .6
	g.material = m
	c.mesh = g
	c.amount = 260
	c.lifetime = .30
	c.local_coords = false
	c.direction = Vector3.DOWN
	c.spread = 5.0
	c.gravity = Vector3(.5, -9.8, 0)
	c.initial_velocity_min = .2
	c.initial_velocity_max = .6
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = .006
	c.emitting = false
	add_child(c)
	return c


## Dust that runs over the flats, knee high, in streamers.
func _dust() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(15.0, 3.4)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(.95, .68, .42, .24)
	paint.albedo_texture = cinema._film._soft() if cinema._film else null
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.proximity_fade_enabled = true
	paint.proximity_fade_distance = 1.6
	card.material = paint
	c.mesh = card
	c.amount = 22 if Mobile.on() else 64
	c.lifetime = 7.0
	c.preprocess = 7.0
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(34, .8, 40)
	c.direction = Vector3(1, .02, -.25)
	c.spread = 6.0
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = 5.0
	c.initial_velocity_max = 11.0
	c.scale_amount_min = .5
	c.scale_amount_max = 1.7
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, .25, .7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	c.color_ramp = fade
	c.emitting = false
	c.visible = false
	add_child(c)
	return c


func thing(name_: String) -> Vector3:
	match name_:
		"bowl": return _bowl.global_position + Vector3.UP * .035
		"held": return at(HELD.x, HELD.y, HELD.z)
		"spilt": return _floor(SPILT.x, SPILT.z)
		"lies": return at(LIES.x, LIES.y, LIES.z)
		"sack": return _cart.global_transform * Cart.MOUTH
		"fort": return at(-12, 9, 386)
		"flats": return at(40, 1.2, 60)
	return global_position


func on_cut() -> void:
	var far := beat in ["dust"]
	for o: Array in _others: for n: Node3D in o: n.visible = far
	_ranks.visible = beat == "fort"
	_blow.visible = beat in ["dust", "wind", "walk"]
	_blow.emitting = _blow.visible
	_blow.position = {"wind": Vector3(24, .8, 34), "walk": Vector3(-14, .6, 30)}.get(beat, Vector3(-16, .6, 6))
	_blow.restart()
	_glow.visible = beat == "walk"
	# Dark against the sun, where it is the picture itself.
	(_blow.mesh.material as StandardMaterial3D).albedo_color = Color(.70, .42, .23, .34) if beat == "wind" else Color(.95, .68, .42, .24)
	_tilt = 0.0


## The mule and its cart, the axle at `z` and its course `x`.
func _team(cart: Node3D, mule: Node3D, x: float, z: float, pace: float) -> void:
	mule.global_position = _floor(x, z + 2.45)
	mule.global_basis = global_basis * Basis(Vector3.UP, PI)
	mule.move(global_basis * Vector3(0, 0, pace))
	cart.global_position = _floor(x, z)
	cart.global_basis = global_basis * Basis(Vector3.UP, PI)
	cart.roll()


func _floor(x: float, z: float) -> Vector3:
	var q := at(x, 0, z)
	q.y = _ground(q)
	return q


func tick(_dt: float) -> void:
	match beat:
		"dust":
			_team(_cart, _mule, AXLE.x - 4., 2.0 + 1.25 * t, 1.25)
			for i in 2: _team(_others[i][0], _others[i][1], AXLE.x - 4. + .5 * i, 2.0 - 8.4 * (i + 1) + 1.25 * t, 1.25)
		"sacks":
			# It is pulled up a pace from his spear.
			var gone := minf(t, 2.4)
			var z := AXLE.z - 1.7 + 1.45 * (gone - gone * gone / 4.8)
			_team(_cart, _mule, AXLE.x, z, maxf(0., 1.45 * (1. - t / 2.4)))
		_: _team(_cart, _mule, AXLE.x, AXLE.z, 0.)
	_bowl_goes()


func _bowl_goes() -> void:
	var b := global_basis.orthonormalized()
	_salt.visible = beat in ["driver", "collect"]
	_stream.visible = false
	_grains.emitting = false
	_grains.lifetime = .17 if beat == "driver" else .41
	_bowl.visible = not beat in ["dust", "sacks", "fort", "wind"]
	_heap.visible = beat in ["seal", "glare", "forged", "burn", "inn", "walk"]
	if _heap.visible: _heap.scale = Vector3.ONE
	match beat:
		"driver":
			var from := when("salt") - .15
			var till := when("friend") + .9
			var w := smoothstep(from, till, t)
			_salt.visible = w > .03
			_fill(w)
			_rest(HELD, b)
			if t > from and t < till: _pour(at(HELD.x, HELD.y + .285, HELD.z), .285 - _salt.position.y)
		"collect":
			# He tips it away from himself, and what he was given runs out of it.
			_tilt = smoothstep(when("one") - .2, when("day") + .2, t)
			var b2 := b * Basis(Vector3.RIGHT, -1.3 * _tilt)
			_rest(HELD + Vector3(0, .03, -.02) * _tilt, b2)
			var run := smoothstep(.6, .8, _tilt) * (1. - smoothstep(when("day") + .5, when("day") + .9, t))
			_fill(1. - .9 * smoothstep(when("day") - .3, when("day") + .9, t))
			_salt.visible = t < when("day") + .8
			var fell := smoothstep(.0, 1.3, t - when("one") - .55)
			_heap.visible = fell > .01
			_heap.scale = Vector3(.35 + .65 * fell, maxf(.02, fell), .35 + .65 * fell)
			var lip := at(SPILT.x, HELD.y - .06, SPILT.z)
			if run > .05: _pour(lip, lip.y - _heap.global_position.y)
		"seal":
			var gone := t - when("soldier") - .12
			if gone < 0.: _rest(HELD + Vector3(0, -.13, .12), b)
			else:
				# Half a second of falling, one hop, and it rolls on its rim till it lies.
				var high := HELD.y - .13
				var y := maxf(0., high - 4.9 * gone * gone)
				var land := sqrt(high / 4.9)
				if gone > land: y = maxf(0., .55 * (gone - land) - 4.9 * (gone - land) * (gone - land))
				var w := clampf(gone / (land + .5), 0., 1.)
				var q := Vector3(HELD.x, y, HELD.z + .12).lerp(Vector3(LIES.x, y, LIES.z), w)
				var roll_ := lerpf(0., 1.0, smoothstep(0., land, gone)) * (1. - .0 * w)
				var wob := .25 * exp(-3. * maxf(0., gone - land)) * sin(22. * maxf(0., gone - land))
				_rest(q + Vector3.UP * (.085 * sin(roll_) + .004), b * Basis(Vector3(.5, 0, .86).normalized(), roll_ + wob) * Basis(Vector3.UP, gone * 1.2))
		"walk":
			_bowl.global_transform = Transform3D(_cart.global_basis.orthonormalized(), _cart.global_transform * Vector3(.40, .885, 1.13))


func _fill(w: float) -> void:
	var r := lerpf(.050, .088, w)
	_salt.position.y = lerpf(.024, .050, w)
	_salt.scale = Vector3(r, .075, r)


## One hand under the side of it, as it is held by whoever faces along `f`.
func _hold(p: Node3D, side: String, f: Basis, m: Dictionary) -> float:
	var out := (f.z * .25 + f.x * (.968 if side == "R" else -.968)).normalized()
	var up := _bowl.global_basis.y.normalized()
	var turned := Basis(Quaternion(Vector3.UP, up)) if up.dot(Vector3.UP) > -.99 else Basis.IDENTITY
	out = turned * out
	var along := turned * (-f.z * .66 - f.x * (.62 if side == "R" else -.62)) - up * .05
	return Hands.lay(p, side, _bowl.global_position + out * .082 + up * .028, out * .46 - up * .89, along, Hands.bowl(_bowl.global_transform), 1., Vector3(-.62 if side == "R" else .62, -.7, -.45), m)


func _rest(p: Vector3, axes: Basis) -> void:
	_bowl.global_transform = Transform3D(axes, at(p.x, p.y, p.z))


func _pour(from: Vector3, long: float) -> void:
	_stream.visible = true
	_stream.global_transform = Transform3D(Basis(Vector3.UP, age * 9.).scaled(Vector3(1. + .25 * sin(age * 31.), long, 1. + .25 * cos(age * 27.))), from)
	_grains.global_position = from
	_grains.emitting = true


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := global_basis.orthonormalized()
	if tag == "s" and (beat in ["driver", "collect"] or beat == "seal" and t < when("soldier") + .1):
		# In his left hand; the right one has the spear.
		contact["s_bowl"] = _hold(p, "L", p.global_basis.orthonormalized(), memo(tag))
	elif tag == "s" and beat == "seal": Hands.ease(p, "L")
	elif tag == "c" and beat == "driver":
		# A fist of salt, run out at the bottom of it.
		var w := 1. - smoothstep(when("palace") - .4, when("palace") + .3, t)
		if w > .01:
			var on := at(HELD.x, HELD.y + .33, HELD.z - .005)
			if w > .98: contact["c_salt"] = Hands.grip(p, "R", on, Vector3.UP, .012, Vector3(-.8, -.4, -.2), memo(tag))
			else: Hands.lay(p, "R", on, b * Vector3(1, 0, 0), b * Vector3(0, 0, 1), {}, .9, Vector3(-.8, -.4, -.2), memo(tag), w)
	elif tag == "me" and beat in ["glare", "forged", "burn", "inn"]:
		var f := p.global_basis.orthonormalized()
		var hold := p.global_position + f * (Vector3(.04, .68, -.40) if beat == "glare" else Vector3(.05, 1.02, -.36))
		_bowl.global_transform = Transform3D(f * Basis(Vector3.BACK, .10) * Basis(Vector3.RIGHT, .22 if beat != "burn" else .1), hold)
		contact["me_bowl"] = _hold(p, "R", f, memo(tag))
		if beat == "glare": contact["me_bowl_l"] = _hold(p, "L", f, memo("me_left"))
