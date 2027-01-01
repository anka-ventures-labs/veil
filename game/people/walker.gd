extends Node3D
## Anybody but the player: a drawn person, something to hit, a way to follow
## and other people to step around. Knows nothing of what they want.

enum Life { UP, OUT, DEAD }

const Knockback := preload("res://game/people/knockback.gd")
const PersonScript := preload("res://people/person.gd")
const Mobile := preload("res://game/mobile.gd")
const LAYER := 2
const FAR := 90.0
## From this pace on it is running, for how many seconds, and the pace after it.
const RUNNING := 3.0
const RUNS := 11.0
const SPENT := 1.9
## Metres from the player within which bodies fall by themselves.
const TUMBLES := 90.0

static var _shared_capsule: CapsuleShape3D = null

var game: Node3D
var id := 0
var kind := "townsman"
var title := "Townsman"
var person: Node3D
var body := StaticBody3D.new()
var life := Life.UP
## Set while on a ladder, and which.
var climbing: Tween
var rungs := {}
## In somebody's grip, with an arm round his neck.
var held_by: Node3D
## The horse he sits on, and how much higher that has him. See riding.gd.
var steed: Node3D
var raised := 0.0
## Where the last blow or bullet went in.
var struck_on := Vector3.INF
## He has told what he knows. Nobody tells it twice.
var asked := false
var pace := 1.3
var velocity := Vector3.ZERO
var crouched := false
## Metres to the player, kept by the tick.
var away := 999.0
var held := "idle"
## Seconds in which nothing else can be done, during an act.
var busy := 0.0

var _path := PackedVector3Array()
var _leg := 0
var _track := Vector3.ZERO
var _aside := Vector3.ZERO
var _waiting := false
var _speed := 0.0
## Knocked back, metres a second, and soon over.
var _flight: Knockback
var _shove := Vector3.ZERO:
	set(value):
		_flight = null
		_shove = value
## Breath left, 0 to 1. Who has none walks until he has got some back.
var breath := 1.0
var winded := false
var _drop := 0.0
var _last_floor := Vector3.INF
var _placed_at := -1
var _blocked := 0.0
var _owed := 0.0
var _look: Variant = null
var _face: Variant = null
var _face_settled := false
var _sidestepping := false
var _room_slow := 1.0
var _room_frame := -999


func setup(of: Node3D, number: int, role: String, at: Vector3, seed_: int) -> void:
	game = of
	id = number
	kind = role
	name = "%s_%d" % [role, number]
	position = at
	_track = at
	if game.player != null:
		away = at.distance_to(game.player.global_position)
		if Mobile.on():
			PersonScript.initial_level = 0 if away < 11.0 else (1 if away < 36.0 else 2)
		else:
			PersonScript.initial_level = 0 if away < 22.0 else (1 if away < 70.0 else 2)
	person = game.make_person(role, seed_)
	add_child(person)
	body.collision_layer = LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	if _shared_capsule == null:
		_shared_capsule = CapsuleShape3D.new()
		_shared_capsule.radius = 0.3
		_shared_capsule.height = 1.74
	shape.shape = _shared_capsule
	shape.position.y = 0.87
	body.add_child(shape)
	body.set_meta("who", self)
	add_child(body)


func eye() -> Vector3:
	return global_position + Vector3(0, (1.0 if crouched else 1.55) + raised, 0)


func forward() -> Vector3:
	return -global_basis.z


func up() -> bool:
	return life == Life.UP


# ------------------------------------------------------------------ walking

func go(to: Vector3, at_pace := 1.3, urgent := false) -> void:
	pace = at_pace
	_waiting = true
	game.ways.ask(self, to, urgent)


func take_way(path: PackedVector3Array) -> void:
	_waiting = false
	_path = path
	_leg = 1
	_track = global_position
	_face_settled = false
	# The new track starts at the grounded actor. The cached drop was
	# measured from the old navigation path, which might be much higher.
	_drop = 0.0
	_last_floor = Vector3.INF
	_aside = Vector3.ZERO


func halt() -> void:
	if _waiting: game.ways.forget(self)
	_waiting = false
	_path.clear()


func speed_now() -> float:
	return _speed


## Pace along the path, independent of people making way and the height
## adjustments between the navigation grid and the ground underfoot.
func walking_velocity() -> Vector3:
	if _leg >= _path.size() or _speed <= .0: return Vector3.ZERO
	var direction := _path[_leg] - _track
	direction.y = 0.0
	return direction.normalized() * _speed


func walking() -> bool:
	return _waiting or _leg < _path.size()


## Where the way ends, which may be short of what was asked.
func bound_for() -> Vector3:
	return _path[-1] if not _path.is_empty() else global_position


func jump_to(at: Vector3) -> void:
	_flight = null
	if climbing:
		climbing.kill()
		climbing = null
		rungs = {}
	halt()
	global_position = at
	_track = at
	_face_settled = false
	_placed_at = Engine.get_physics_frames()
	_drop = 0.0
	_last_floor = Vector3.INF
	_aside = Vector3.ZERO


func pose(to: String) -> void:
	if held == to: return
	held = to
	person.pose(to)


func act(what: String, quick := 1.0) -> float:
	busy = maxf(person.act(what, quick), 0.2)
	return busy


func watch_point(p: Variant) -> void:
	if p == null and _look == null: return
	_look = p
	person.look_at_point(p)


func face(p: Variant) -> void:
	if _face != p:
		_face = p
		_face_settled = false


## Moves along the way. Far off, several frames are taken in one.
func stride(dt: float) -> void:
	# The fallen lie where they are, or where they are carried.
	if life != Life.UP or climbing or held_by: return
	if busy > 0.0: busy = maxf(0.0, busy - dt)
	var path_size: int = _path.size()
	var has_steed: bool = is_instance_valid(steed)
	# Stationary fast-path: skip physics floor raycasts, avoidance, and trig for idle NPCs.
	if _leg >= path_size and _speed <= 0.0 and _flight == null and not has_steed and busy <= 0.0 and breath >= 1.0 and _shove.length_squared() <= 0.0025 and _aside == Vector3.ZERO:
		if _last_floor != Vector3.INF or away > 45.0:
			if velocity != Vector3.ZERO:
				velocity = Vector3.ZERO
				person.move(Vector3.ZERO, crouched)
			if _face == null or _face_settled:
				_owed = 0.0
				return
			var frame_f: int = Engine.get_physics_frames()
			_owed += dt
			if away > 35.0 and (frame_f + id) % 6 != 0: return
			var step_dt: float = _owed
			_owed = 0.0
			var pos_f: Vector3 = global_position
			var fp: Vector3 = _face as Vector3
			var hx_f: float = fp.x - pos_f.x
			var hz_f: float = fp.z - pos_f.z
			if hx_f * hx_f + hz_f * hz_f > 0.0625:
				var want_yaw: float = atan2(-hx_f, -hz_f)
				if absf(angle_difference(rotation.y, want_yaw)) < 0.015:
					rotation.y = want_yaw
					_face_settled = true
				else:
					rotation.y = lerp_angle(rotation.y, want_yaw, 1.0 - exp(-8.0 * step_dt))
			else:
				_face_settled = true
			return
	_owed += dt
	var frame: int = Engine.get_physics_frames()
	if Mobile.on():
		if away > 90.0:
			if (frame + id) % 20 != 0: return
		elif away > 50.0:
			if (frame + id) % 10 != 0: return
		elif away > 25.0 and not _sidestepping and _flight == null and _shove == Vector3.ZERO:
			if (frame + id) % 3 != 0: return
	elif away > 120.0:
		if (frame + id) % 12 != 0: return
	elif away > 65.0:
		if (frame + id) % 6 != 0: return
	elif away > 35.0 and not _sidestepping and _flight == null and _shove == Vector3.ZERO:
		if (frame + id) % 2 != 0: return
	dt = _owed
	_owed = 0.0
	var most: float = minf(pace, SPENT) if winded else pace
	# Four legs under him: as fast as that horse goes at such a pace.
	if has_steed: most = steed.paces(pace)
	elif _speed > RUNNING:
		breath = maxf(0.0, breath - dt / RUNS)
		if breath <= 0.0: winded = true
	elif breath < 1.0:
		breath = minf(1.0, breath + dt / 9.0)
		if breath > 0.45: winded = false
	var want: float = most if _leg < path_size and busy <= 0.0 else 0.0
	if want > 0.0 and away < 26.0:
		var room_every: int = 3 if away < 16.0 else 6
		if frame - _room_frame >= room_every:
			_room_frame = frame
			_room_slow = _room(dt * float(room_every))
		want *= _room_slow
	_speed = move_toward(_speed, want, dt * 5.0)
	var before: Vector3 = global_position
	var prev_leg: int = _leg
	if _flight:
		if not _flight.advance(self, dt): _flight = null
	elif _shove.length_squared() > 0.0025:
		# Not through a wall, and not off a roof.
		var to: Vector3 = _track + _shove * dt
		var chest: Vector3 = before + Vector3(0, 0.9, 0)
		if game.clear(chest, chest + _shove.normalized() * 0.45) and not game.ray(to + Vector3(0, 0.6, 0), to - Vector3(0, 0.9, 0), 1).is_empty(): _track = to
		_shove = _shove.move_toward(Vector3.ZERO, dt * 7.0)
	var left: float = _speed * dt
	while left > 0.0 and _leg < path_size:
		var to: Vector3 = _path[_leg]
		var diff: Vector3 = to - _track
		var gap2: float = diff.length_squared()
		if gap2 > left * left:
			_track += diff * (left / sqrt(gap2))
			break
		_track = to
		left -= sqrt(gap2)
		_leg += 1
	if _aside.length_squared() > 0.0004:
		var side_y: float = before.y + 1.0
		if not game.clear(Vector3(_track.x, side_y, _track.z), Vector3(_track.x + _aside.x, side_y, _track.z + _aside.z)):
			_aside = Vector3.ZERO
	var at: Vector3 = _track + _aside
	at.y = _track.y - _drop
	if _speed > 0.01 or _last_floor == Vector3.INF or (away < 28.0 and _flight != null): at.y = _floor(at)
	var step_h2: float = (at.x - before.x) * (at.x - before.x) + (at.z - before.z) * (at.z - before.z)
	var door_paused := false
	if step_h2 > 1e-6:
		var blocked_door: Dictionary = game.doors.closed_between(before, at) if game.doors != null else {}
		if not blocked_door.is_empty():
			if game.doors.try_npc_open(blocked_door, self):
				_track = before
				_leg = prev_leg
				_aside = Vector3.ZERO
				_speed = 0.0
				at = before
				door_paused = true
			else:
				_track = before
				_aside = Vector3.ZERO
				_speed = 0.0
				at = before
				halt()
		elif not has_steed and _flight == null and step_h2 > 0.0004 and away < 70.0:
			var hit: Dictionary = game.ray(before + Vector3(0, 1.0, 0), at + Vector3(0, 1.0, 0), 1)
			if not hit.is_empty() and absf(hit.normal.y) < 0.5 and not hit.collider.has_meta("prop"):
				if _aside != Vector3.ZERO:
					_aside = Vector3.ZERO
					at = Vector3(_track.x, at.y, _track.z)
					hit = game.ray(before + Vector3(0, 1.0, 0), at + Vector3(0, 1.0, 0), 1)
				if not hit.is_empty() and absf(hit.normal.y) < 0.5 and not hit.collider.has_meta("prop"):
					_track = before
					_aside = Vector3.ZERO
					_speed = 0.0
					at = before
					halt()
	if not door_paused and path_size > 0 and _leg >= path_size: _path.clear()
	if at != before: global_position = at
	velocity = (at - before) / dt
	var hx: float = velocity.x
	var hz: float = velocity.z
	if _face != null and (_speed < 0.4 or _sidestepping):
		var face_pos: Vector3 = _face as Vector3
		hx = face_pos.x - at.x
		hz = face_pos.z - at.z
	if hx * hx + hz * hz > 0.0625:
		rotation.y = lerp_angle(rotation.y, atan2(-hx, -hz), 1.0 - exp(-8.0 * dt))
	person.move(velocity, crouched)


# How much of the pace there is room for, and which way to give.
func _room(dt: float) -> float:
	var pos: Vector3 = global_position
	var leg_pt: Vector3 = _path[_leg]
	var dir := Vector3(leg_pt.x - pos.x, 0.0, leg_pt.z - pos.z)
	var dir_l2: float = dir.x * dir.x + dir.z * dir.z
	if dir_l2 > 1e-12: dir /= sqrt(dir_l2)
	var right := Vector3(-dir.z, 0.0, dir.x)
	var want := Vector3.ZERO
	var slow := 1.0
	for other: Node3D in game.around(pos, 1.7):
		if other == self: continue
		var o_pos: Vector3 = other.global_position
		var gx: float = o_pos.x - pos.x
		var gz: float = o_pos.z - pos.z
		var ahead: float = gx * dir.x + gz * dir.z
		if ahead < -0.2: continue
		var side: float = gx * right.x + gz * right.z
		want += right * (-0.55 if side > 0.05 else 0.55)
		if ahead < 0.8 and absf(side) < 0.45: slow = minf(slow, 0.35)
	var me: Vector3 = game.player.global_position - pos
	if absf(me.y) < 1.5:
		var me_d2: float = me.length_squared()
		if me_d2 < 2.25 and (me.x * dir.x + me.z * dir.z) > 0.0:
			want += right * (-0.6 if (me.x * right.x + me.z * right.z) > 0.0 else 0.6)
			if me_d2 < 0.81: slow = 0.0
	_blocked = _blocked + dt if slow < 0.4 else 0.0
	if _blocked > 1.5: slow = 0.6
	_aside = _aside.move_toward(want.limit_length(0.6), dt * 1.1)
	return slow


func _floor(at: Vector3) -> float:
	# Keep an explicit placement for this physics tick. A newly
	# placed support may be absent from the previous floor query.
	var frame: int = Engine.get_physics_frames()
	if away > 28.0 or frame == _placed_at: return at.y
	var origin := Vector3(at.x, _track.y, at.z)
	var moved: bool = origin != _last_floor
	var flow_on: bool = person._flow != null and person._flow.active(person)
	if not moved and _last_floor != Vector3.INF and not flow_on:
		return _track.y - _drop
	var every: int = 3 if away < 16.0 else 8
	var refresh: bool = flow_on or _last_floor == Vector3.INF or (_drop == 0.0 and moved) or ((frame + id) % every == 0)
	# Keep full-rate ground contact for Freeflow. Stationary walkers reuse
	# their settled ground height without per-frame physics raycasts.
	if refresh:
		_last_floor = origin
		var hit: Dictionary = game.ray(Vector3(at.x, _track.y + 0.7, at.z), Vector3(at.x, _track.y - 1.4, at.z), 1)
		if hit: _drop = clampf(_track.y - hit.position.y, -0.5, 1.2)
	return _track.y - _drop


# --------------------------------------------------------------------- harm

## Up a ladder, or down it, and then what follows.
func climb(ladder: Dictionary, up: bool, after: Callable) -> void:
	halt()
	face(null)
	rungs = ladder
	var out := Vector3(sin(ladder.yaw), 0, cos(ladder.yaw))
	var top: Vector3 = ladder.at + Vector3(0, ladder.height, 0)
	rotation.y = ladder.yaw
	pose("ladder")
	person.rung_from = ladder.at.y if ladder.get("lean", 0.0) > 0.0 else INF
	# On the rungs all the way, which lean.
	top -= out * float(ladder.get("lean", 0.0)) * float(ladder.height)
	climbing = create_tween()
	if not up: climbing.tween_property(self, "global_position", top, maxf(0.4, global_position.distance_to(top) / 2.5))
	else: climbing.tween_property(self, "global_position", ladder.at, 0.3)
	climbing.tween_property(self, "global_position", top if up else ladder.at, absf(ladder.height) / 1.6)
	if up: climbing.tween_property(self, "global_position", top - out * 1.45, 0.7)
	climbing.tween_callback(func() -> void:
		climbing = null
		rungs = {}
		person.rung_from = INF
		jump_to(global_position)
		after.call())


## Struck down for good or for a while. The body stays where it fell.
func go_down(dead: bool, push: Vector3) -> void:
	if life == Life.DEAD or (life == Life.OUT and not dead): return
	if is_instance_valid(steed): game.riding.unseat(self)
	_flight = null
	life = Life.DEAD if dead else Life.OUT
	held_by = null
	if climbing:
		climbing.kill()
		climbing = null
		rungs = {}
		var foot: Dictionary = game.ray(global_position, global_position - Vector3(0, 12, 0), 1)
		if foot: create_tween().tween_property(self, "global_position", foot.position, sqrt(2.0 * global_position.distance_to(foot.position) / 9.8)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var carry:Vector3 = velocity.limit_length(4.)*.405 if person._flow else Vector3.ZERO
	halt()
	velocity = Vector3.ZERO
	body.collision_layer = 0
	watch_point(null)
	# A blow with a force behind it throws him; one laid down sinks. The
	# recorded falls end stiff, as they were caught: near by he is let down.
	var thrown := push.length_squared() > 0.49
	var let_down := false
	if not thrown and is_inside_tree() and away < TUMBLES:
		# Whoever let him down is not in his way.
		thrown = true
		let_down = true
		var off: Vector3 = (global_position - game.player.global_position) * Vector3(1, 0, 1)
		push = person.way_down(off if off.length() < 1.2 and off.length() > 0.01 else push)
	if thrown and is_inside_tree() and away < TUMBLES: person.tumble(push * (2.4 if let_down else 1.5), struck_on if struck_on != Vector3.INF else global_position + Vector3(0, 1.25, 0), carry)
	else: person.fall(push)
	if let_down and person._tumble:
		person._tumble.beside = game.player.global_position
		person._tumble.slack = true
	struck_on = Vector3.INF
	game.bodies.add(self)


## The body has come to rest somewhere else than where it was hit.
func laid(at: Vector3) -> void:
	if game.player.carrying == self or not visible: return
	global_position = at
	_track = at


func wake() -> void:
	life = Life.UP
	jump_to(global_position)
	body.collision_layer = LAYER
	var fresh: Node3D = game.make_person(kind, person.seed)
	person.queue_free()
	person = fresh
	add_child(person)
	held = "idle"


func pack() -> Dictionary:
	return {"id": id, "at": global_position, "turn": rotation.y, "life": life, "asked": asked}


func unpack(data: Dictionary) -> void:
	jump_to(data.at)
	rotation.y = data.turn
	asked = data.get("asked", false)
	if data.life != Life.UP: go_down(data.life == Life.DEAD, forward())
