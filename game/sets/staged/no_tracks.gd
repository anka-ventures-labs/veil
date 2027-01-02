extends "res://game/sets/stage.gd"
## The rice he fell into, early in the day. The sun stands low at one end
## of the field, behind Lan; behind Eli there is the mountain. Between them the
## hollow he made, her prints, and nothing that a truck would have left.
## He takes up a handful of that earth. It runs out of his hand when he has to
## say aloud what it means, and when she names Grace he shuts the empty hand.
## Metres of the place: it is a level floor between two banks, along x.
const Shelter := preload("res://game/sets/shelter.gd")
## Where he came down, and half of how long and how wide that is.
const FELL := Vector2(.05, 1.25)
const LONG := Vector2(.86, .40)
## The earth that was made for the close pictures: from, size.
const PLOT := Rect2(-3.5, -1.9, 7.0, 4.9)
## Her prints in it: where, how they point, which foot.
const PRINTS := [[-1.06, .47, .02, -1.0], [-.72, .30, .10, 1.0], [-.38, .47, -.02, -1.0], [-.04, .31, .06, 1.0]]
const LIFT := .088
## The net of heights under it all: how many to the metre.
const NET := 4
var _floor := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var _sway: Array = []
var _heap: MeshInstance3D
var _fall: CPUParticles3D
var _turn := 0
var _low_sun: OmniLight3D


func _init() -> void:
	room = "Field"
	bed = "field"
	bed_db = -19.0


# ------------------------------------------------------------- the field

func begin() -> void:
	_noise.seed = 12
	_noise.frequency = 3.1
	for i in 15 * NET + 1: for j in 8 * NET + 1: _floor.append(cinema._on_ground([-7.5 + float(i) / NET, -4.0 + float(j) / NET]).y - global_position.y)
	_earth(PLOT, .05, 0.0, 1)
	_earth(Rect2(-1.0, .14, 1.16, .50), .0095, .006, 2)
	_litter()
	_rice()
	var h := Props.new()
	h.of = "soil"
	h.dusty = .1
	for i in 210:
		var a := i * 2.4
		var r := .027 * sqrt(i / 210.0)
		h.oval(Vector3(r * cos(a) * 1.3, .011 * (1.0 - i / 210.0), r * sin(a)), Vector3(.0045, .0035, .0042) * (.5 + .7 * absf(sin(i * 3.1))), ["54432f", "675139", "483a29"][i % 3], Vector3(a, a * .7, 0), 5)
	_heap = h.build(self)
	_fall = CPUParticles3D.new()
	var grain := SphereMesh.new()
	grain.radius = .0011
	grain.height = .0022
	grain.radial_segments = 5
	grain.rings = 3
	var dust := StandardMaterial3D.new()
	dust.albedo_color = Color("77603f")
	dust.roughness = 1.0
	grain.material = dust
	_fall.mesh = grain
	_fall.amount = 220 if Mobile.on() else 800
	_fall.lifetime = .55
	_fall.local_coords = false
	_fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_fall.emission_sphere_radius = .011
	_fall.direction = Vector3.DOWN
	_fall.spread = 14.0
	_fall.initial_velocity_min = .05
	_fall.initial_velocity_max = .25
	_fall.scale_amount_min = .4
	_fall.scale_amount_max = 1.5
	_fall.emitting = false
	add_child(_fall)
	# What the sun does along the ground, where the banks keep it out.
	_low_sun = lamp(Vector3(-1.75, .42, .55), "ffcb98", 2.6, .75)


## The ground there, over the height of the place, from the net.
func _low(x: float, z: float) -> float:
	var row := 8 * NET + 1
	var u := clampf((x + 7.5) * NET, 0.0, 15.0 * NET - .01)
	var v := clampf((z + 4.0) * NET, 0.0, 8.0 * NET - .01)
	var i := int(u) * row + int(v)
	return lerpf(lerpf(_floor[i], _floor[i + 1], fposmod(v, 1.0)), lerpf(_floor[i + row], _floor[i + row + 1], fposmod(v, 1.0)), fposmod(u, 1.0))


## How high the earth of the plot is over that: clods, the hollow, a rut, the prints.
func _soil(x: float, z: float, fine := false) -> float:
	var edge := minf(minf(x - PLOT.position.x, PLOT.end.x - x), minf(z - PLOT.position.y, PLOT.end.y - z))
	var out := LIFT + .016 * _noise.get_noise_2d(x, z) + .007 * _noise.get_noise_2d(x * 4.3, z * 4.3)
	if fine: out += .0035 * _noise.get_noise_2d(x * 14.0, z * 14.0)
	# Shoulders, hips and one arm flung out: no oval has a man's shape.
	var q := Vector2((x - FELL.x) / LONG.x, (z - FELL.y - .05 * sin(x * 4.0)) / (LONG.y * (1.0 + .18 * cos(x * 5.2))))
	var d := q.length()
	out += -.066 * smoothstep(1.0, .55, d) + .030 * exp(-pow((d - 1.08) * 5.5, 2.0))
	# The wheel of the handcart that took him away.
	var rut := absf(z - .78 - .03 * sin(x * 2.1)) if x < -.45 else 9.0
	if rut < .09: out += -.016 * smoothstep(.030, .016, rut) + .006 * exp(-pow((rut - .042) / .013, 2.0))
	for p: Array in PRINTS:
		var dx: float = x - p[0]
		var dz: float = z - p[1]
		if absf(dx) > .2 or absf(dz) > .1: continue
		# She walked towards -x. A cloth sole: ball and heel in one, waisted.
		var a := -(dx * cos(p[2]) + dz * sin(p[2]))
		var b := -dx * sin(p[2]) + dz * cos(p[2])
		var wide := .040 + .007 * sin((a + .02) * 16.0) - .006 * float(p[3]) * signf(b) * smoothstep(.0, .1, a)
		var e := Vector2(a / .118, b / wide).length()
		out += -.023 * smoothstep(1.0, .74, e) + .011 * exp(-pow((e - 1.12) * 6.0, 2.0)) - .006 * smoothstep(.9, .5, e) * smoothstep(.02, .09, a)
	return lerpf(-.05, out, smoothstep(.0, 1.1, edge + .25 * _noise.get_noise_2d(x * .5, z * .5)))


func _earth(r: Rect2, step_: float, over: float, kind: int) -> void:
	var g := Props.new()
	g.of = "soil"
	g.dusty = .08
	var nx := int(r.size.x / step_)
	var nz := int(r.size.y / step_)
	var high := PackedFloat32Array()
	for i in nx + 1: for j in nz + 1:
		var x := r.position.x + i * step_
		var z := r.position.y + j * step_
		var feather := 1.0
		if kind == 2: feather = smoothstep(.0, .07, minf(minf(i, nx - i), minf(j, nz - j)) * step_)
		high.append(_low(x, z) + _soil(x, z, kind == 2) + lerpf(-.03, over, feather))
	for i in nx + 1: for j in nz + 1:
		var n := i * (nz + 1) + j
		var x := r.position.x + i * step_
		var z := r.position.y + j * step_
		var sx := (high[mini(i + 1, nx) * (nz + 1) + j] - high[maxi(i - 1, 0) * (nz + 1) + j]) / (2.0 * step_)
		var sz := (high[i * (nz + 1) + mini(j + 1, nz)] - high[i * (nz + 1) + maxi(j - 1, 0)]) / (2.0 * step_)
		var shade := .5 + .5 * _noise.get_noise_2d(x * 2.2 + 9.0, z * 2.2)
		g.point(Vector3(x, high[n], z), Vector3(-sx, 1.0, -sz).normalized(), _tone(x, z, shade, high[n] - _low(x, z) - LIFT))
		if i == nx or j == nz: continue
		for k: int in [n, n + nz + 1, n + 1, n + 1, n + nz + 1, n + nz + 2]: g._indices.append(k)
	g.build(self)


## Dry and pale on top, dark where it was pressed or is out of the sun. Towards the
## edge it takes the colour of the field, so that nobody sees where it ends.
func _tone(x: float, z: float, shade: float, over: float) -> Color:
	var edge := minf(minf(x - PLOT.position.x, PLOT.end.x - x), minf(z - PLOT.position.y, PLOT.end.y - z))
	var c := Color("5f4c3a").lerp(Color("8d745a"), clampf(shade * .8 + .1 + over * 7.0, 0.0, 1.0)).lerp(Color("3a2d21"), clampf(-over * 17.0 - .15, 0.0, .8))
	return Color("6d5c50").lerp(c, smoothstep(.15, 1.3, edge))


## Where the earth is, in the world.
func ground(x: float, z: float, more := 0.0) -> Vector3:
	return at(x, _low(x, z) + (_soil(x, z) if PLOT.has_point(Vector2(x, z)) else 0.0) + more, z)


## What lies about: clods, and straw pressed flat where he came down.
func _litter() -> void:
	var g := Props.new()
	g.dusty = .1
	var dice := RandomNumberGenerator.new()
	dice.seed = 774
	g.of = "soil"
	for i in 260:
		var p := Vector2(dice.randf_range(-2.1, 2.1), dice.randf_range(-.9, 2.0))
		var r := dice.randf_range(.004, .014) * (.5 + .6 * dice.randf())
		if PRINTS.any(func(q: Array) -> bool: return Vector2(q[0], q[1]).distance_to(p) < .17): r = minf(r, .005)
		g.oval(Vector3(p.x, _low(p.x, p.y) + _soil(p.x, p.y) + r * .25, p.y), Vector3(r * dice.randf_range(.8, 1.4), r * .7, r), ["66503a", "735b41", "584531", "7d6448"][i % 4], Vector3(dice.randf() * TAU, dice.randf() * TAU, 0), 6)
	g.of = "straw"
	for i in 520 if Mobile.on() else 900:
		var far := i % 3 == 0
		var p := Vector2(dice.randf_range(-2.1, 2.1), dice.randf_range(-.9, 2.0)) if far else FELL + Vector2(dice.randfn(0, .55), dice.randfn(0, .27))
		if not PLOT.grow(-.25).has_point(p): continue
		if p.x < .25 and p.y > .1 and p.y < .85: continue
		var a := dice.randf() * TAU if far else dice.randfn(.25, .5) + (PI if i % 2 else 0.0)
		var long := dice.randf_range(.04, .12) if far else dice.randf_range(.09, .26)
		var way := Vector2(cos(a), sin(a)) * long * .5
		var one := Vector3(p.x - way.x, 0, p.y - way.y)
		var two := Vector3(p.x + way.x, 0, p.y + way.y)
		one.y = _low(one.x, one.z) + _soil(one.x, one.z) + dice.randf_range(.001, .006)
		two.y = _low(two.x, two.z) + _soil(two.x, two.z) + dice.randf_range(.001, .009)
		g.cone(one, two, dice.randf_range(.0007, .0017), ["b8a05a", "a28d4d", "c6af68", "8f7c43"][i % 4], .8, 5)
	g.build(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The rice of the opening, all round him and unbroken, but for the way the cart went.
func _rice() -> void:
	var made: Node3D = Shelter.new()
	var near: Mesh = made._rice(0, true)
	var far: Array = [made._rice(1, false), made._rice(5, false)]
	made.free()
	var dice := RandomNumberGenerator.new()
	dice.seed = 31
	var lists: Array = [[], [], []]
	var close: Array = []
	for i in 1000 if Mobile.on() else 1900:
		var x := dice.randf_range(-7.0, 7.0)
		var z := dice.randf_range(-2.9, 3.4)
		if absf(x) < 1.72 + .2 * sin(z * 5.0) and z > -.95 + .1 * sin(x * 7.0) and z < 1.92 + .12 * sin(x * 6.0): continue
		if x < -1.0 and absf(z - .42) < .66: continue
		# The cameras of the first and of the last picture look through here.
		if x > 1.5 and x < 3.0 and (z > -.24 and z < .62 or z > .75 and z < 2.1): continue
		if _low(x, z) > _low(0, .5) + .42: continue
		var b := (Basis(Vector3(cos(x * 9.0), 0, sin(x * 9.0)), dice.randf_range(-.16, .16)) * Basis(Vector3.UP, dice.randf() * TAU)).scaled(Vector3.ONE * dice.randf_range(.70, 1.18))
		var t3 := Transform3D(b, Vector3(x, _low(x, z) + (_soil(x, z) if PLOT.has_point(Vector2(x, z)) else 0.0) - .015, z))
		if absf(x) < 3.0 and lists[0].size() < 110: lists[0].append(t3)
		else: lists[1 + i % 2].append(t3)
	for p: Vector2 in [Vector2(1.98, -.44), Vector2(2.07, -.52), Vector2(1.9, .72)]: lists[0].append(Transform3D(Basis(Vector3.UP, p.x * 9.0), Vector3(p.x, _low(p.x, p.y) - .015, p.y)))
	for i in 3:
		if lists[i].is_empty(): continue
		var m := MultiMeshInstance3D.new()
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.multimesh = MultiMesh.new()
		m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		m.multimesh.mesh = near if i == 0 else far[i - 1]
		m.multimesh.instance_count = lists[i].size()
		for j in lists[i].size(): m.multimesh.set_instance_transform(j, lists[i][j])
		add_child(m)
		_sway.append([m.multimesh, lists[i]])


# ------------------------------------------------------------- what moves

func thing(name_: String) -> Vector3:
	match name_:
		"prints": return ground(-.40, .40)
		"lan", "me": return eyes(name_)
		"hollow": return ground(FELL.x, FELL.y)
		"air": return ground(FELL.x, FELL.y, 2.6)
		"ground": return ground(.17, .70)
		"palm": return Hands.palm(person("me"), "R")
		"ear": return ground(1.98, -.44, .62)
	return global_position


func tick(_dt: float) -> void:
	# A breath of wind goes along the field: a third of the stalks at every step.
	_turn = (_turn + 1) % (6 if Mobile.on() else 3)
	for s: Array in _sway:
		var list: Array = s[1]
		for i in range(_turn, list.size(), 6 if Mobile.on() else 3):
			var t3: Transform3D = list[i]
			var gust := .5 + .5 * sin(age * .7 - t3.origin.x * .55)
			var lean := (.022 + .050 * gust) * sin(age * 2.3 - t3.origin.x * 1.7 + t3.origin.z * .9) + .045 * gust
			s[0].set_instance_transform(i, Transform3D(Basis(Vector3(.2, 0, -1).normalized(), lean) * t3.basis, t3.origin))
	_low_sun.visible = close_up in ["sole", "hand"]
	_low_sun.position = Vector3(-1.75, .42, .55) if close_up == "sole" else Vector3(-.75, .5, 1.0)
	# They stand on that earth, not in it.
	for tag: String in _cast:
		var n := node(tag)
		var q := global_transform.affine_inverse() * n.global_position
		n.global_position.y = ground(q.x, q.z, -.012).y


## On one knee at the edge of the hollow; he gets up when he has seen enough.
func _down() -> float:
	if beat in ["field", "rain", "prints"]: return 1.0
	if beat == "tires": return 1.0 - smoothstep(when("six") - .5, when("truck") + .1, t)
	return 0.0


func sit(tag: String) -> Dictionary:
	if tag != "me" or not beat in ["field", "rain", "prints", "tires"]: return {}
	var n := node("me")
	var b := n.global_basis.orthonormalized()
	var low := _down()
	# The arm is not long enough to reach the ground from where he looks up at her.
	var deep := 1.0 - smoothstep(1.2, 1.75, t) if beat == "rain" else 0.0
	var o := n.global_position
	var q := func(x: float, y: float, z: float) -> Vector3: return o + b * Vector3(x, y, z)
	return {"w": low, "ahead": n.global_rotation.y, "hip": q.call(0, lerpf(.92, .47, low) - .17 * deep, .02),
		"lean": .50 * low + .86 * deep + .012 * sin(age * 1.1), "turn": 0.0, "twist": -.10 * low, "fist": .3, "tilt": .02 * sin(age * .8), "nod": .05 * low,
		"L": q.call(-.15, .57, -.36), "R": q.call(.20, .22, -.50),
		"lf": q.call(-.13, .09, -.36), "rf": q.call(.12, .11, .40),
		"le": Vector3(.6, -.6, -.5), "re": Vector3(-.6, -.5, -.5), "lk": Vector3(.15, .6, 1), "rk": Vector3(-.12, -.3, 1)}


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == "me": _eli(p, b)


func _eli(p: Node3D, b: Basis) -> void:
	_heap.hide()
	_fall.emitting = false
	if beat in ["field", "rain", "prints"]:
		# The flat of his hand goes over the earth, and stays; then it shuts on some of it.
		var go := .05 * sin(age * .9)
		var o := p.global_position + b * Vector3(.17 + go, 0, -.56 + .03 * cos(age * .9))
		var q := global_transform.affine_inverse() * o
		var g := ground(q.x, q.z)
		var shut := smoothstep(when("end"), when("end") + .5, t) if beat == "rain" else 1.0 if beat == "prints" else 0.0
		contact["earth"] = Hands.lay(p, "R", g + Vector3.UP * (.010 + .030 * shut), Vector3.UP, b * Vector3(-.25, 0, -1), Hands.flat(g, Vector3.UP) if shut < .5 else Hands.rod(g + Vector3.UP * .018, b.x, .016), .42 if shut < .5 else .9, Vector3(-.7, .25, -.5), memo("me"))
		Hands.lap(p, "L", memo("me"), .86, .075)
		return
	if beat in ["tires", "air", "empty", "highway", "knock"]:
		_fist(p, 1.0 if beat != "tires" else 1.0 - _down())
		Hands.ease(p, "L")
		return
	if beat == "dirt" or beat == "grace" or beat == "promise" or beat == "shook":
		var up := 1.0
		var spill := 1.0
		var shut := 0.0
		if beat == "dirt":
			up = smoothstep(when("look") - .75, when("look") + .05, t)
			spill = smoothstep(when("no") - .1, when("truck") + .9, t)
		elif beat == "promise": shut = smoothstep(.15, .85, t)
		var tip := .95 * spill * (1.0 if beat == "dirt" else 0.0)
		var where := p.global_position + b * Vector3(.10, lerpf(.86, 1.10, up), -.36 - .05 * up)
		var out := (-Vector3.UP).rotated(b.z, tip * .8).rotated(b.x, -.10 - .25 * tip)
		var along := (b * Vector3(-.45, .06 - .35 * tip, -1)).normalized()
		Hands.lay(p, "R", where, out, along, {}, lerpf(.55, .2, tip), Vector3(-.45, -.9, -.1), memo("me"), maxf(up, .02))
		if beat == "dirt" and up < .75 or shut > 0.0: _fist(p, 1.0 - smoothstep(.45, .75, up) if beat == "dirt" else shut, beat == "dirt")
		var palm := Hands.palm(p, "R")
		if beat == "dirt":
			_heap.visible = up > .5 and spill < .97
			var size := 1.0 - .85 * spill
			_heap.global_transform = Transform3D(Basis(along, -out, along.cross(-out)).orthonormalized().scaled(Vector3(size, size, size) * 1.05), palm + out * .006 + along * (.014 + .018 * spill))
			_fall.global_position = palm + along * (.045 + .035 * spill) + Vector3.DOWN * .008
			_fall.emitting = spill > .02 and spill < .96
		Hands.ease(p, "L")


## His right hand shut, wherever it is.
func _fist(p: Node3D, w: float, _up := false) -> void:
	if w <= .01: return
	var h: Transform3D = p._world() * p._hand("R")
	Hands.close(p, "R", Hands.rod(h.origin, h.basis.y, .008), 1.0, memo("fist"), w)
	Hands._thumb(p, "R", .8 * w)
