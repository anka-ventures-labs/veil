extends "res://game/sets/stage.gd"
## The east gate of Lingzhou on a winter morning. The sun stands behind everybody
## who wants to get in, and in the face of whoever keeps them out. What the gate
## has taken since dawn is heaped beside it, sack on sack; the woman's cart is next.
## A spear goes into a sack of hers, and her rice runs out into the dust.
## Metres of the gate: its face is at z = 7, the way through is x -2.5 to 2.5.
const Cart := preload("res://game/sets/staged/city_cart.gd")
const Goods := preload("res://props/props.gd")
const CART := Vector3(-3.15, 0, 13.2)
## Where the spear goes in, in metres of the cart.
const HOLE := Vector3(.60, 1.03, -.62)
## Metres a second it comes out with, and seconds until it is on the ground.
const OUT := Vector3(.92, -.22, 0)
const FALL := .43
const SACKS := [
	# The heap: x, y, z, turn. Three rows, each shorter than the one below.
	[-5.1, 0., 8.35, 8.], [-6.75, 0., 8.3, -6.], [-8.4, 0., 8.4, 4.], [-5.9, 0., 9.5, 96.], [-7.6, 0., 9.6, 84.],
	[-5.7, .66, 8.4, -9.], [-7.4, .68, 8.5, 12.], [-6.6, .64, 9.35, 88.], [-6.5, 1.3, 8.5, 20.]]

var _cart: Node3D
var _rice: MultiMesh
var _heap: Node3D
var _stream: Node3D
var _grains: MultiMeshInstance3D
var _paper: Node3D
var _palmful: Node3D
var _spilt := 0.0
var _limp := 0.0


func _init() -> void:
	room = "Field"
	frost = true


func ground(x: float, z: float) -> Vector3:
	return cinema._on_ground([x, z])


func begin() -> void:
	var place := ground(CART.x, CART.z)
	_cart = Cart.new()
	add_child(_cart)
	_cart.load_up(CART, deg_to_rad(14.0), "cart", false)
	_cart.global_position = place
	# Nobody bumps into it here, and no camera either.
	_cart.body.collision_layer = 0
	for row: Array in SACKS:
		var s := Goods.make("sacks")
		add_child(s)
		s.global_position = ground(row[0], row[2]) + Vector3.UP * (float(row[1]) - .03)
		s.rotation.y = deg_to_rad(row[3])
	# A cart that did not get in lies by the road.
	var lost := Goods.make("cart_hand")
	add_child(lost)
	lost.global_position = ground(-3.6, 45.5) + Vector3.UP * .5
	lost.rotation = Vector3(.10, .9, 1.32)
	for row: Array in [[-4.7, 44.2, .3, 1.45], [-3.1, 43.9, 2.2, 1.5]]:
		var s := Goods.make("sack")
		add_child(s)
		s.global_position = ground(row[0], row[1]) + Vector3.UP * .17
		s.rotation = Vector3(0, row[2], row[3])
	_build_rice()
	_build_paper()


func _grain_mesh(size: float) -> Mesh:
	var g := CapsuleMesh.new()
	g.radius = .0016 * size
	g.height = .0078 * size
	g.radial_segments = 6
	g.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f1e6c9")
	m.roughness = .55
	g.material = m
	return g


## What runs out, and what it makes on the ground.
func _build_rice() -> void:
	# Within the stream nothing can be told apart; round it there are single grains.
	_stream = Node3D.new()
	add_child(_stream)
	_stream.global_transform = _cart.global_transform * Transform3D(Basis.IDENTITY, HOLE)
	var run := Props.new()
	run.of = "paper"
	run.dusty = 0.0
	for i in 18: run.cone(_falls(FALL * i / 18.0), _falls(FALL * (i + 1) / 18.0), lerpf(.0080, .0022, i / 18.0), "eadcb8", .97, 8)
	run.build(_stream).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rice = MultiMesh.new()
	_rice.transform_format = MultiMesh.TRANSFORM_3D
	_rice.mesh = _grain_mesh(1.05)
	_rice.instance_count = 260 if Mobile.on() else 1100
	var grains := MultiMeshInstance3D.new()
	grains.multimesh = _rice
	grains.custom_aabb = AABB(Vector3(-.2, -1.3, -.3), Vector3(1, 1.5, .6))
	grains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stream.add_child(grains)
	_heap = Node3D.new()
	add_child(_heap)
	_heap.global_position = _below()
	var c := Props.new()
	c.of = "paper"
	c.dusty = 0.0
	c.lathe([[.0, .118], [.03, .108], [.10, .060], [.17, .022], [.25, .006], [.30, .0]], Vector3.ZERO, "e9dcb9")
	c.build(_heap)
	_grains = _scatter(_heap, 500 if Mobile.on() else 1500, func(r: float) -> float: return .118 * pow(1.0 - clampf(r / .28, 0., 1.), 1.5) + .003, .36, 1.1)
	_heap.scale = Vector3.ONE * .01


static func _falls(s: float) -> Vector3:
	return OUT * s + Vector3.DOWN * 4.9 * s * s


## Each grain has its own time and its own way down.
func _pour() -> void:
	for i in _rice.instance_count:
		var own := fposmod(i * .6180340, 1.0)
		var s := fposmod(age + own * FALL, FALL)
		var a := fposmod(i * .5698403, 1.0) * TAU
		var off := Vector3(.5 * sin(a), .5 * sin(a), cos(a)) * (.0062 + (.002 + .030 * fposmod(i * .7548777, 1.0) ** 2.5) * s / FALL)
		_rice.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(.5 * sin(a), a, .5 * cos(a * 3.0))), _falls(s) + off))


## Single grains over a heap, so that it is rice and not plaster.
func _scatter(on: Node3D, count: int, high: Callable, wide: float, size: float) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _grain_mesh(size)
	mm.instance_count = count
	for i in count:
		var r := wide * pow(rng.randf(), .8)
		var a := rng.randf() * TAU
		var b := Basis(Vector3(0, 1, 0), rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * .5 + rng.randf_range(-.4, .4))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, high.call(r), sin(a) * r)))
	var node_ := MultiMeshInstance3D.new()
	node_.multimesh = mm
	node_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(node_)
	return node_


func _below() -> Vector3:
	var h: Vector3 = _cart.global_transform * (HOLE + Vector3(OUT.x * FALL, 0, 0))
	var l: Vector3 = global_transform.affine_inverse() * h
	return ground(l.x, l.z)


## Kou's order, folded small, and two hands full of rice.
func _build_paper() -> void:
	_paper = Node3D.new()
	add_child(_paper)
	var p := Props.new()
	p.of = "paper"
	p.dusty = .05
	for i in 3: p.box(Vector3(.112, .0014, .146), Vector3(.0012 * i, .0019 * i, -.0015 * i), "d9c292" if i % 2 else "e6d2a4", Vector3(0, .012 * (i - 1), 0))
	p.build(_paper)
	# The levy on Stone Ford, as it lay on the Tians' table.
	var ink := Sprite3D.new()
	ink.texture = preload("res://game/sets/same_seal.svg")
	ink.pixel_size = .104 / 786.0
	ink.shaded = true
	ink.position = Vector3(.0024, .0052, -.003)
	ink.rotation.x = -PI * .5
	_paper.add_child(ink)
	_paper.hide()
	_palmful = Node3D.new()
	add_child(_palmful)
	var h := Props.new()
	h.of = "paper"
	h.dusty = 0.0
	h.lathe([[.0, .030], [.02, .027], [.045, .012], [.058, .0], [.03, -.012], [.0, -.016]], Vector3.ZERO, "e9dcb9")
	h.build(_palmful)
	_scatter(_palmful, 420, func(r: float) -> float: return .031 * (1.0 - pow(r / .060, 2.0)) + .001, .056, 1.0)
	_palmful.hide()


func thing(name_: String) -> Vector3:
	match name_:
		"hole": return _cart.global_transform * HOLE
		"rice": return _heap.global_position
		"paper": return _paper.global_position
		"palms": return _palmful.global_position
		"spear":
			var p := person("g")
			return p._world() * p._hand("R").origin
	return global_position


func on_cut() -> void:
	_paper.hide()
	_palmful.visible = beat == "gather"


func tick(dt: float) -> void:
	# Once it runs, it runs until the sack is half empty.
	if beat == "shen" and t > when("leave") + .05 or beat == "watch": _spilt += dt
	elif beat in ["order", "cost", "friends"]: _spilt = maxf(_spilt, 9.0)
	elif beat in ["limp", "big", "nephew", "wages", "noon", "market", "gather"]: _spilt = 30.0
	_stream.visible = _spilt > .06 and _spilt < 20.0
	_stream.scale.y = clampf(_spilt / .42, .05, 1.0)
	if _stream.visible: _pour()
	_heap.visible = _spilt > .25
	_heap.scale = Vector3.ONE * clampf(pow(maxf(_spilt - .2, 0.) / 9.0, .38), .05, 1.0)
	_limp = move_toward(_limp, 1.0 if beat in ["big", "nephew", "wages", "noon", "market"] or beat == "limp" and t > when("walk") else 0.0, dt * 1.6)


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == "g" and beat == "shen":
		# From her to the cart, and the point goes where he looks.
		var to := thing("hole") - node("g").global_position
		node("g").rotation.y = lerp_angle(global_rotation.y + deg_to_rad(4.0) + PI, atan2(-to.x, -to.z), smoothstep(when("again"), when("leave") - .35, t))
	if tag == "w" and beat == "watch":
		# She tries to hold it with her hands, and it runs through between them.
		var run: Vector3 = _stream.global_transform.translated_local(_falls(.315)).origin
		for s: String in ["L", "R"]:
			var side := -1.0 if s == "L" else 1.0
			var under := run + Vector3.UP * (.03 if s == "L" else -.02) + b * Vector3(.045 * side, 0, .03)
			Hands.lay(p, s, under, -Vector3.UP - b.x * side * .55, b * Vector3(-.35 * side, 0, -1), {}, .8, b * Vector3(side * .7, -.4, .3), memo(tag))
	if tag == "me":
		if beat == "order": _hide_order(p, b)
		elif _limp > 0.0: _drag(p)
	elif tag == "w" and beat == "gather":
		# What can be picked up again goes back by the handful.
		var on: Vector3 = p.global_position + b * Vector3(0, .50 + .10 * smoothstep(.15, .7, k), -.44)
		_palmful.global_position = on + Vector3.UP * .012
		_palmful.scale = Vector3(.74, .9, .84)
		for s: String in ["L", "R"]:
			var side := -1.0 if s == "L" else 1.0
			Hands.lay(p, s, on + b * Vector3(.038 * side, 0, .01), -Vector3.UP * .8 - b.x * side * .45, b * Vector3(-.35 * side, .05, -1), {}, .8, b * Vector3(side * .8, -.6, .2), memo(tag))


## It goes into the coat, where the collar crosses, seal inwards.
func _hide_order(p: Node3D, b: Basis) -> void:
	_paper.visible = close_up == "paper"
	var w := smoothstep(when("tucked") - .55, when("tucked") + .25, t)
	var in_ := smoothstep(when("inside") - .1, when("coat") + .35, t)
	var chest := bone("me", "Spine2")
	var breast: Vector3 = chest.origin + b * Vector3(.015, .035, -.185)
	var way := (b * Vector3(-.50, -.86, .10)).normalized()
	var out := (b * Vector3(.10, .22, -1)).normalized()
	var at_ := breast - way * lerpf(.115, .01, in_) + out * lerpf(.030, .004, in_)
	_paper.global_transform = Transform3D(Basis(way.cross(out).normalized() * -1.0, out, way).orthonormalized(), at_ + way * .035)
	contact["paper"] = Hands.lay(p, "R", at_ + out * .012 - way * .05, out, way, Hands.flat(at_ + out * .006, out), .5, b * Vector3(.8, -.7, .1), memo("me"), w)


## A bad leg, as somebody does it who has been told to a moment ago: he goes
## down on it, and the shoulder comes round after.
func _drag(p: Node3D) -> void:
	var pace: float = clampf(p._velocity.length(), 0.0, 1.0)
	var foot: Vector3 = p._bones.get_bone_global_pose(p._id["L Foot"]).origin - p._bones.get_bone_global_pose(p._id["R Foot"]).origin
	var down := (.045 + .10 * pace * clampf(.5 + foot.z * 1.6, 0.0, 1.0)) * _limp
	for row: Array in [["Spine", Vector3.BACK, down], ["Spine1", Vector3.BACK, -.45 * down], ["Spine1", Vector3.RIGHT, .09 * _limp], ["Neck", Vector3.RIGHT, .05 * _limp]]:
		var i: int = p._id[row[0]]
		p._bones.set_bone_pose_rotation(i, p._bones.get_bone_pose_rotation(i) * Quaternion(row[1], row[2]))
