extends "res://game/sets/stage.gd"
## The morning after, by the seed. The sun stands over the gate and shines on
## the sacks with Zhou's three red stitches, which is where Tian holds the
## order: what is drawn there is what is sewn here. Then it is folded, and he
## puts it away in the coat that was his son's, and sets the coat straight.
## Where the captain lives, the jar that the shot broke lies in the yard. Where
## he died there is none of that: Lan comes home with the lantern she went out with.
## Metres of the yard: the gate is at [6, 13.5], the store behind the sacks.
const Order := preload("res://game/sets/staged/end_order.gd")
const Seed := preload("res://game/sets/seed_cart.gd")
const PILE := Vector2(-5.0, 3.0)
const TURN := .94
const JAR := Vector2(-.9, 5.6)
var _order: Node3D
var _jar: Node3D
var _pile: Node3D
var _dead := false
var _had := ""


func _init() -> void:
	room = "Field"


func begin() -> void:
	_dead = cinema.id.ends_with("dead")
	_order = Order.new()
	add_child(_order)
	_pile = Seed.new()
	add_child(_pile)
	_pile.load_up(Vector3(PILE.x, _low(PILE), PILE.y), TURN, "yard", false)
	# Nothing of it may be in the way of the cameras, which feel for walls.
	_pile.body.free()
	if _dead:
		_had = person("lan")._prop
		person("lan").hold("lantern")
	else: _shards()


func end() -> void:
	if _dead: person("lan").hold(_had)


## She sets the lantern down when she has told them: nobody holds a light into a face by day.
func on_cut() -> void:
	if _dead and beat == "walk": person("lan").hold(_had)


func _low(p: Vector2) -> float:
	return cinema._on_ground([p.x, p.y]).y - global_position.y


## The wine jar: its foot still stands, the wine has gone into the ground.
func _shards() -> void:
	_jar = Node3D.new()
	add_child(_jar)
	_jar.position = Vector3(JAR.x, _low(JAR), JAR.y)
	var g := Props.new()
	g.dusty = .1
	g.of = "glaze"
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	# A wall with a broken edge: every upright of it ends where the break ran.
	var at_ := func(a: float, h: float) -> Vector3:
		var r := .085 + .075 * sin(clampf(h / .30, 0.0, 1.0) * 2.2)
		return Vector3(cos(a) * r, h, sin(a) * r)
	var n := 40
	for face: float in [1.0, -1.0]:
		var start: int = g._points.size()
		for i in n + 1:
			var a := TAU * i / n
			var top := .135 + .050 * sin(a + .4) + .020 * sin(a * 3.0 + 1.0) + .014 * sin(a * 7.0) + .007 * sin(a * 17.0 + 2.0)
			for j in 7:
				var h := top * j / 6.0
				var q: Vector3 = at_.call(a, h)
				g.point(q - Vector3(cos(a), 0, sin(a)) * (.0 if face > 0.0 else .015), Vector3(cos(a), .1, sin(a)) * face, Color("4a2c1a").lerp(Color("2e1b12"), .5 + .5 * sin(a * 3.0 + h * 20.0)) if face > 0.0 else Color("8a6a4c"))
				if i == n or j == 6: continue
				var k := start + i * 7 + j
				for m: int in ([k, k + 1, k + 7, k + 1, k + 8, k + 7] if face > 0.0 else [k, k + 7, k + 1, k + 1, k + 7, k + 8]): g._indices.append(m)
	# The rest of it, where the shot threw it: curved pieces, as they were in the wall.
	for s in 30:
		var out := dice.randf() * TAU
		var far := .16 + .95 * pow(dice.randf(), 1.6)
		var size := dice.randf_range(.018, .075) * (1.0 - .35 * far)
		var b := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randf_range(-.5, .5) + (PI if s % 3 == 0 else 0.0))
		var mid := Vector3(cos(out) * far, .010 + size * .10, sin(out) * far * .8)
		var corners := 5 + s % 3
		for face: float in [1.0, -1.0]:
			var k: int = g._points.size()
			var dye := Color("51301c") if (face > 0.0) else Color("94714f")
			g.point(mid + b * Vector3(0, size * .22 + .004 * face, 0), b * Vector3.UP * face, dye)
			for c in corners:
				var a := TAU * (c + .35 * sin(s * 7.0 + c * 3.0)) / corners
				var r := size * (.72 + .28 * sin(s * 3.0 + c * 5.0))
				g.point(mid + b * Vector3(cos(a) * r, .004 * face, sin(a) * r * .8), (b * Vector3(cos(a) * .35, 1.0, sin(a) * .35)).normalized() * face, dye)
			for c in corners:
				var one := k + 1 + c
				var two := k + 1 + (c + 1) % corners
				for m: int in ([k, one, two] if face > 0.0 else [k, two, one]): g._indices.append(m)
	g.build(_jar)
	# Wet earth is darker.
	var wet := SurfaceTool.new()
	wet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 73: for j in 7:
		var a := TAU * i / 72.0
		var r := (.34 + .07 * sin(a * 3.0) + .05 * sin(a * 7.0 + 1.0) + .02 * sin(a * 16.0)) * j / 6.0
		var q := Vector2(.06 + cos(a) * r * 1.35, .03 + sin(a) * r)
		wet.set_normal(Vector3.UP)
		wet.set_color(Color(.045, .026, .015, .80 * smoothstep(1.0, .62, j / 6.0)))
		wet.add_vertex(Vector3(q.x, _low(JAR + q) - _low(JAR) + .006, q.y))
		if i == 72 or j == 6: continue
		var k := i * 7 + j
		for m: int in [k, k + 7, k + 1, k + 1, k + 7, k + 8]: wet.add_index(m)
	var stain := StandardMaterial3D.new()
	stain.vertex_color_use_as_albedo = true
	stain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stain.cull_mode = BaseMaterial3D.CULL_DISABLED
	stain.roughness = .55
	var pool := MeshInstance3D.new()
	pool.mesh = wet.commit()
	pool.material_override = stain
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jar.add_child(pool)


func thing(name_: String) -> Vector3:
	match name_:
		"jar": return _jar.global_position + Vector3.UP * .08 if _jar else at(JAR.x, .1, JAR.y)
		"order": return _order.global_position
		"seam": return _pile.to_global(Vector3(-.235, .905, .44))
		"lantern": return Hands.palm(person("lan"), "R") - Vector3.UP * .30
		"coat": return bone("me", "Spine2").origin + node("me").global_basis.orthonormalized() * Vector3(-.03, .06, -.15)
	return global_position


## Who has the order now, and how.
func _with() -> String:
	match beat:
		"ghost": return "lan"
		"stitches": return "sack" if t > when("right") - .55 else "tian"
		"debt", "kill", "answer", "trail": return "tian"
		"carts", "side": return "folded"
		"stubborn", "guards": return "folded" if t < when("side") + .55 else ""
	return ""


func tick(_dt: float) -> void:
	_order.visible = _with() != ""
	_order.fold(_with() == "folded")


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	var who := _with()
	match tag:
		"lan":
			if who == "lan":
				# Out of her sleeve, and held out to her father.
				var w := smoothstep(when("kou") - .35, when("dropped") + .15, t)
				var mid := p.global_position + b * Vector3(.10, lerpf(.96, 1.16, w), lerpf(-.20, -.40, w))
				Hands.sleeves(p)
				_hold(p, "R", mid, eyes("tian") - mid, b * Vector3(.10, 1, .1), w)
				_order.visible = w > .12
				Hands.ease(p, "L")
		"tian":
			if who == "tian":
				var low := .04 * sin(age * .6)
				var mid := p.global_position + b * Vector3(.02, 1.13 + low * .2, -.35)
				_hold(p, "R", mid, b * Vector3(-.05, .85, .60), b * Vector3(0, .6, -1), 1.0)
				_other(p, b)
			elif who == "sack":
				# Against the sack, over the seam, with the flat of the hand.
				var x := _pile.global_basis.orthonormalized()
				var out := (x * Vector3(-.10, .36, 1)).normalized()
				_order.stand(_pile.to_global(Vector3(-.235, 1.062, .405)), out, Vector3.UP)
				var on: Vector3 = _order.global_transform * Vector3(.066, .055, .014)
				contact["sack"] = Hands.lay(p, "R", on + out * .006, out, _order.global_basis * Vector3(-.75, .25, 0), Hands.flat(on, out), .35, Vector3(-.6, -.5, .1), memo("tian"))
				Hands.ease(p, "L")
			elif who == "folded":
				var give := smoothstep(.1, .8, t) if beat in ["stubborn", "guards"] else 0.0
				var mid := p.global_position + b * Vector3(.06, 1.10, -.34)
				if give > 0.0: mid = mid.lerp(thing("coat"), give)
				var sink := smoothstep(when("side") - .1, when("side") + .5, t) if beat in ["stubborn", "guards"] else 0.0
				mid += Vector3.DOWN * .09 * sink
				_order.stand(mid, b * Vector3(.1, .4 * (1.0 - give), 1), Vector3.UP)
				contact["packet"] = Hands.lay(p, "R", mid + _order.global_basis.z * .016 + Vector3.DOWN * .03, _order.global_basis.z, b * Vector3(-.5, .55 + .3 * give, -.4), Hands.flat(mid, _order.global_basis.z), .5, Vector3(-.6, -.6, .2), memo("tian"))
				if beat in ["stubborn", "guards"]: _collar(p, b)
				else: Hands.ease(p, "L")
			elif beat in ["stubborn", "guards"]:
				# The flat of his hand, twice, where it lies now.
				var on := thing("coat") + Vector3.DOWN * .03
				var pat := .030 * maxf(0.0, sin((t - when("side") - .55) * 7.5)) * (1.0 if t < when("side") + 1.45 else 0.0)
				var out := node("me").global_basis.orthonormalized() * Vector3(0, .12, -1)
				contact["pat"] = Hands.lay(p, "R", on + out * (.012 + pat), out, b * Vector3(-.45, .9, -.2), Hands.flat(on, out), .4, Vector3(-.6, -.6, .2), memo("tian"))
				_collar(p, b)


## One holds a sheet at its side, the thumb before it.
func _hold(p: Node3D, side: String, mid: Vector3, out: Vector3, up: Vector3, w: float) -> void:
	var s := 1.0 if side == "R" else -1.0
	_order.stand(mid, out, up)
	var o: Basis = _order.global_basis
	var on := mid + o.x * .088 * s - o.y * .065
	contact[side] = Hands.lay(p, side, on - o.z * .020, -o.z, -o.x * s * .62 + o.y * .75, Hands.flat(on - o.z * .008, -o.z), .14, Vector3(-.55 * s, -.85, -.15), memo(p.name), maxf(w, .02))
	Hands._thumb(p, side, .75)


func _other(p: Node3D, b: Basis) -> void:
	var o: Basis = _order.global_basis
	var on := _order.global_position - o.x * .090 - o.y * .05
	contact["other"] = Hands.lay(p, "L", on - o.z * .020, -o.z, o.x * .6 + o.y * .75, Hands.flat(on - o.z * .008, -o.z), .14, Vector3(.55, -.85, -.15), memo("tian"))
	Hands._thumb(p, "L", .75)


## His left takes the edge of the coat.
func _collar(p: Node3D, b: Basis) -> void:
	var c := node("me").global_basis.orthonormalized()
	var w := smoothstep(.2, .9, t)
	var on := bone("me", "Spine2").origin + c * Vector3(.125, .115, -.115)
	var out := c * Vector3(.25, .25, -1)
	contact["collar"] = Hands.lay(p, "L", on + out.normalized() * .016, out, b * Vector3(.35, .9, -.35), Hands.flat(on, out), .55, Vector3(.6, -.6, .2), memo("tian"), w)
