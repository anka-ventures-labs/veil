extends Camera3D
## Over the shoulder with the rifle away, through the eye with it drawn, and
## through the scope. The scope moves with breath and pulse, and what it points
## at is what gets hit.

const Boom := preload("res://addons/anka_world/camera/boom.gd")
const ZOOMS := [4.0, 8.0, 12.0]

var game: Node3D
var zoom := 0
## Where the sway has carried the view, radians.
var sway := Vector2.ZERO
## What the middle of the view rests on.
var aim: Dictionary = {}
var _boom := Boom.new()
var _time := 0.0
var _probe := PhysicsShapeQueryParameters3D.new()
var _fov := 64.0
var _shake := 0.0
var _third := true
## How far to the side of the player's head the talk is seen from.
var _beside := 0.56


func setup(of: Node3D) -> void:
	game = of
	near = 0.05
	far = 6000.0
	var ball := SphereShape3D.new()
	ball.radius = 0.19
	_probe.shape = ball
	_probe.collision_mask = 1
	current = true


func jolt(much: float) -> void:
	_shake = maxf(_shake, much * float(game.settings.of("shake")))


func turn(by: Vector2) -> void:
	var p: Node3D = game.player
	var ease_ := 1.0
	if p.scoped: ease_ = float(game.settings.of("scope_sensitivity")) / ZOOMS[zoom]
	by *= ease_ * float(game.settings.of("sensitivity"))
	if game.settings.of("invert"): by.y = -by.y
	p.yaw = wrapf(p.yaw - by.x, -PI, PI)
	p.pitch = clampf(p.pitch - by.y, -1.4, 1.35)


func _fits(at: Vector3) -> bool:
	_probe.transform.origin = at
	return get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()


func tick(dt: float) -> void:
	_time += dt
	if game.page == "title":
		_overlook()
		return
	var p: Node3D = game.player
	if game.page == "talk" and game.talking.get("who") and is_instance_valid(game.talking.who):
		_converse(p, game.talking.who, dt)
		return
	var kick: RefCounted = game.rifle.kick
	if p.puppet == false:
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if stick.length() > 0.14: turn(stick * stick.length() * 3.0 * dt)
	_breathe(dt)
	_shake = maxf(0.0, _shake - dt * 1.6)
	var rattle := Vector2(sin(_time * 61.0), sin(_time * 47.0 + 1.0)) * _shake * 0.012
	var look := Basis.from_euler(Vector3(p.pitch, p.yaw, 0))
	var base: float = game.settings.of("fov")
	if p.armed:
		_third = false
		global_position = p.eye()
		if p.speed() > 0.5 and not p.scoped: global_position.y += sin(_time * 9.0) * 0.008 * p.speed()
		rotation = Vector3(p.pitch + sway.y + kick.rise + rattle.y, p.yaw + sway.x - kick.turn + rattle.x, -p.lean * 0.16)
		_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(32.0)) / ZOOMS[zoom])) if p.scoped else lerpf(_fov, base, 1.0 - exp(-14.0 * dt))
	else:
		if not _third: _boom.reset()
		_third = true
		var focus: Vector3 = p.global_position + Vector3(0, 1.08 if p.low() else 1.52, 0)
		var most := 2.6 if p.low() else 3.1
		var eye: Vector3 = _boom.place(_fits, focus, look.z, most, look.x, 0.68, dt)
		global_position = eye + Vector3(0, 0.12, 0)
		rotation = Vector3(p.pitch + rattle.y, p.yaw + rattle.x, 0)
		_fov = lerpf(_fov, base + (5.0 if p.running else 0.0), 1.0 - exp(-7.0 * dt))
	fov = clampf(_fov, 1.0, 110.0)
	if game.world.has_method("part_trunks"): game.world.part_trunks(1.1 if _third else 0.0)
	p.person.visible = _third and _boom.length > 0.7 and not p.hidden
	var from := global_position
	aim = game.ray(from, from - global_basis.z * 700.0, 1 | 2)


## Behind the title: the market from the lookout, breathing a little.
func _overlook() -> void:
	global_position = Vector3(70.5, 9.4, 3.2)
	rotation = Vector3(-0.07 + sin(_time * 0.21) * 0.004, PI * 0.5 + 0.02 + sin(_time * 0.13) * 0.012, 0)
	fov = 46.0
	game.player.person.visible = false


## Past the player's shoulder at who is speaking, face in the upper third,
## clear of the words.
func _converse(p: Node3D, who: Node3D, dt: float) -> void:
	var to: Vector3 = who.eye() - p.eye()
	to.y = 0.0
	var ahead := to.normalized() if to.length() > 0.1 else -global_basis.z
	var side := ahead.cross(Vector3.UP)
	p.yaw = atan2(-ahead.x, -ahead.z)
	if not _clear(p.eye() + side * _beside - ahead * 0.95, who):
		for s: float in [0.56, 0.95, -0.56, -0.95]:
			if _clear(p.eye() + side * s - ahead * 0.95, who): _beside = s; break
	var from: Vector3 = p.eye()
	for back in [0.95, 0.6, 0.2]:
		from = p.eye() + side * _beside - ahead * back
		if _fits(from): break
	var mark: Vector3 = who.eye() - Vector3(0, 0.2, 0)
	var ease_ := 1.0 - exp(-7.0 * dt)
	global_position = global_position.lerp(from, ease_)
	global_basis = global_basis.orthonormalized().slerp(Basis.looking_at(mark - from), ease_)
	_fov = lerpf(_fov, 34.0, ease_)
	fov = _fov
	p.person.visible = true
	_boom.reset()


## Nobody passing by stands between here and the face.
func _clear(from: Vector3, who: Node3D) -> bool:
	var face: Vector3 = who.eye()
	for list: Array in [game.watch.guards, game.crowd.people, game.court.six, game.court.folk]:
		for w in list:
			if not is_instance_valid(w) or w == who or w.global_position.distance_squared_to(face) > 64.0: continue
			var head: Vector3 = w.eye()
			if Geometry3D.get_closest_point_to_segment(head, from, face).distance_to(head) < 0.3: return false
	return true


## Standing, a marksman's cross-hairs wander about a milliradian. Crouched, half
## that. A held breath stills it for some seconds and is paid for after.
func _breathe(_dt: float) -> void:
	var p: Node3D = game.player
	var much := 0.0011
	if p.crouched: much = 0.00055
	much *= 1.0 + p.speed() * 1.6 + (1.0 - p.stamina) * 2.2 + (1.0 - game.state.health / 100.0) * 0.8
	if p.holding_breath: much *= 0.16
	elif p.breath < 0.35: much *= 2.0
	var t := _time
	sway = Vector2(sin(t * 0.83) + 0.5 * sin(t * 1.7 + 1.3) + 0.16 * sin(t * 7.4), sin(t * 1.21 + 0.6) + 0.4 * sin(t * 2.3) + 0.2 * sin(t * 7.4 + 0.8)) * much


func who_in_sight() -> Node3D:
	return aim.collider.get_meta("who") if aim and aim.collider.has_meta("who") else null
