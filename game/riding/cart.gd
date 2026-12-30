extends Node3D
## What a horse draws: a farm cart full of hay, or a covered carriage. It
## follows the shafts, stops at a wall as the horse does, and what lies in it
## nobody sees. Two find room.

const Props := preload("res://props/props.gd")
## m/s, metres from the hip of the horse to the axle, how wide it is about the
## axle, where the driver's pelvis is, coin, what the inside is called.
const KINDS := {
	"cart": {"name": "Farm cart", "top": 5.0, "far": 2.55, "wide": 0.92, "bench": Vector3(0, 1.14, -0.66), "coin": 22, "in": "under the hay"},
	"carriage": {"name": "Covered carriage", "top": 7.0, "far": 2.35, "wide": 0.86, "bench": Vector3(0, 1.36, -0.93), "coin": 40, "in": "in the carriage"}}
const ROOM := 2
## The shafts give so much to the side, radians.
const BENDS := 0.62

var game: Node3D
var kind := "cart"
var yaw := 0.0
## Whoever lies or sits in it: walkers, out of sight.
var inside: Array[Node3D] = []
var _probe := PhysicsShapeQueryParameters3D.new()
var _wheels: Array[Node3D] = []
var _rolled := 0.0
var _stood_pos := Vector3.INF
var _stood_yaw := NAN


func setup(of: Node3D, what: String) -> void:
	game = of
	kind = what
	var r: float = KINDS[kind].wide
	var ball := CapsuleShape3D.new()
	ball.radius = r - 0.06
	ball.height = 1.75
	_probe.shape = ball
	_probe.collision_mask = 1
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	body.set_meta("stuff", "wood")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(r * 1.9, 1.3, 2.5)
	shape.shape = box
	shape.position = Vector3(0, 1.0, 0.1)
	body.add_child(shape)
	add_child(body)
	if DisplayServer.get_name() != "headless": _build()


func _build() -> void:
	if kind == "cart":
		var look: Node3D = Props.make("cart_hay")
		look.rotation.y = CART_TURN
		add_child(look)
		return
	var wood := _stain(Color("4b2d1c"))
	var lacquer := _stain(Color("5a1712"), 0.45)
	var cloth := _stain(Color("2d3a46"), 0.95)
	var iron := _stain(Color("2a2724"), 0.6)
	# Floor, walls to the elbow, posts, and a roof of cloth that hangs over.
	_box(Vector3(1.24, 0.09, 2.1), Vector3(0, 0.86, 0.15), wood)
	for x: float in [-0.59, 0.59]:
		_box(Vector3(0.05, 0.42, 1.5), Vector3(x, 1.11, 0.42), lacquer)
		for z: float in [-0.32, 1.16]: _box(Vector3(0.06, 1.22, 0.06), Vector3(x, 1.5, z), wood)
		_box(Vector3(0.03, 0.72, 1.44), Vector3(x, 1.68, 0.42), cloth)
		_box(Vector3(0.07, 0.07, 2.9), Vector3(x * 0.86, 0.82, -1.9), wood)
	_box(Vector3(1.2, 1.12, 0.03), Vector3(0, 1.48, 1.17), cloth)
	_box(Vector3(1.18, 0.95, 0.03), Vector3(0, 1.56, -0.33), cloth)
	for i in 7:
		var a := lerpf(-1.05, 1.05, i / 6.0)
		var slat := _box(Vector3(0.30, 0.04, 2.0), Vector3(sin(a) * 0.70, 1.92 + cos(a) * 0.34, 0.34), cloth)
		slat.rotation.z = -a
	_box(Vector3(1.1, 0.06, 0.36), Vector3(0, 1.24, -0.98), wood)
	_box(Vector3(1.1, 0.34, 0.05), Vector3(0, 1.05, -0.82), lacquer)
	for x: float in [-0.76, 0.76]:
		var wheel := Node3D.new()
		wheel.position = Vector3(x, 0.62, 0.2)
		add_child(wheel)
		var rim := TorusMesh.new()
		rim.inner_radius = 0.53
		rim.outer_radius = 0.62
		rim.ring_segments = 8
		rim.rings = 28
		var ring := MeshInstance3D.new()
		ring.mesh = rim
		ring.rotation.z = PI * 0.5
		ring.material_override = iron
		wheel.add_child(ring)
		for i in 9:
			var spoke := _box(Vector3(0.04, 0.54, 0.05), Vector3.ZERO, wood, wheel)
			spoke.rotation.x = TAU * i / 9.0
			spoke.position = Basis(Vector3.RIGHT, TAU * i / 9.0) * Vector3(0, 0.28, 0)
		_box(Vector3(0.16, 0.18, 0.18), Vector3.ZERO, wood, wheel)
		_wheels.append(wheel)


## The hay cart of props.json lies with its shafts towards +Z.
const CART_TURN := PI


static func _stain(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _box(size: Vector3, at: Vector3, of: Material, to: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = of
	(to if to else self).add_child(m)
	return m


func top() -> float:
	return KINDS[kind].top


## Behind that horse, as if it had stood there for a while.
func hitch(to: Node3D) -> void:
	yaw = to.yaw
	_stand(to, _hip(to) - to.forward() * float(KINDS[kind].far))
	_stood_pos = to.global_position
	_stood_yaw = to.yaw


func _hip(h: Node3D) -> Vector3:
	return h.global_position - h.forward() * (h._long + 0.15)


## Where the axle comes to if the horse is there.
func _axle(from: Vector3, ahead: float, hip: Vector3) -> Vector3:
	var to := Vector3(hip.x - from.x, 0, hip.z - from.z)
	var a := atan2(-to.x, -to.z) if to.length() > 0.1 else ahead
	a = ahead + clampf(wrapf(a - ahead, -PI, PI), -BENDS, BENDS)
	return hip - Basis(Vector3.UP, a) * Vector3.FORWARD * float(KINDS[kind].far)


func _free(at: Vector3) -> bool:
	_probe.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 1.5, 0))
	return get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()


## Before the horse moves: would the cart run into something? If it stands in
## something already it may go wherever it likes.
func allows(h: Node3D, dt: float) -> bool:
	var next := _axle(global_position, h.yaw, _hip(h) + h.forward() * h.speed * dt)
	next.y = global_position.y
	return _free(next) or not _free(global_position)


## After it has.
func follow(h: Node3D, dt: float) -> void:
	var h_pos: Vector3 = h.global_position
	if h.speed == 0.0 and h.spin == 0.0 and not h.flying and _stood_pos == h_pos and _stood_yaw == h.yaw:
		if not inside.is_empty():
			for i in range(inside.size() - 1, -1, -1):
				var who: Variant = inside[i]
				if not is_instance_valid(who) or who.up() and who.get("with_me") != true: inside.remove_at(i)
				else: who.global_position = global_position
		return
	var was := global_position
	_stand(h, _axle(global_position, h.yaw, _hip(h)))
	_stood_pos = h_pos
	_stood_yaw = h.yaw
	_rolled += (global_position - was).dot(-global_basis.z) / 0.62
	for w in _wheels: w.rotation.x = -_rolled
	if not inside.is_empty():
		for i in range(inside.size() - 1, -1, -1):
			var who: Variant = inside[i]
			if not is_instance_valid(who) or who.up() and who.get("with_me") != true: inside.remove_at(i)
			else: who.global_position = global_position
	if absf(h.speed) > 1.0 and Engine.get_physics_frames() % maxi(8, int(70.0 / absf(h.speed))) == 0: game.cues.play("creak_cart", global_position, 6.0)


func _stand(h: Node3D, at: Vector3) -> void:
	var hip := _hip(h)
	var to := Vector3(hip.x - at.x, 0, hip.z - at.z)
	yaw = atan2(-to.x, -to.z)
	var under: Dictionary = game.ray(Vector3(at.x, h.global_position.y + 1.6, at.z), Vector3(at.x, h.global_position.y - 2.4, at.z), 1)
	var y: float = under.position.y if under and under.normal.y > 0.5 else h.global_position.y
	global_position = Vector3(at.x, y, at.z)
	var rise := atan2(h.global_position.y - y, maxf(1.0, to.length())) * 0.8
	global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(rise, -0.4, 0.4))


func bench() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, KINDS[kind].bench)


## The back of it, where things are put in.
func tail() -> Vector3:
	return global_position + global_basis.z * 1.7


func room() -> bool:
	return inside.size() < ROOM


## Somebody in it who is down, the last one put in, or null.
func lying() -> Node3D:
	for i in range(inside.size() - 1, -1, -1): if is_instance_valid(inside[i]) and not inside[i].up(): return inside[i]
	return null


func take_in(who: Node3D) -> void:
	inside.append(who)
	who.visible = false
	who.global_position = global_position
	var r: Dictionary = game.bodies.row_of(who)
	if not r.is_empty(): game.bodies.hide(r)


func let_out(who: Node3D) -> void:
	inside.erase(who)
	if not is_instance_valid(who): return
	who.visible = true
	var r: Dictionary = game.bodies.row_of(who)
	if not r.is_empty(): r.hidden = false
	var at: Vector3 = game.ways.nearest(tail())
	if who.up(): who.jump_to(at)
	else: who.global_position = at
