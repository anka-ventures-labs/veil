extends RefCounted
## Somebody of the story who rides beside him. A step of a mission says so:
##   "rides": {"who": "lan", "kind": "pony", "from": "stable_ford", "to": "storm_field", "race": true}
##   "rides": {"who": "lan", "stand": true}      on foot, where they have got to
## Whoever it is walks to a horse, gets on, keeps level with him, waits when he
## falls behind, and gets off again. Looked at once a second, so that a loaded
## game or a day's delay changes nothing.

const Ride := preload("res://people/ride.gd")

var game: Node3D
var row := {}
var who: Node3D
var steed: Node3D
## "", walk (to the horse), up, ride, down, stand.
var state := ""
var _t := 0.0
var _clock := 0.0
var _abreast := Vector3.INF
var _side := 0.0


func _init(of: Node3D) -> void:
	game = of


func want(next: Dictionary) -> void:
	if next == row and (next.is_empty() or is_instance_valid(who) and who.up()): return
	if next.is_empty():
		_end()
		return
	var f: Node3D = game.court.who(next.who)
	if f == null or not f.up(): return
	row = next
	_abreast = Vector3.INF
	_side = 0.0
	who = f
	who.with_me = true
	who.visible = true
	who.body.collision_layer = who.LAYER
	who.pose("idle")
	game.scenes.along[row.who] = {"ride": true}
	if row.get("stand", false):
		if state in ["ride", "up"]: _off()
		elif state != "down": state = "stand"
		return
	game.state.facts.erase(row.who + ".rode")
	if state != "ride":
		_horse()
		state = "walk"
		_t = 0.0
		who.halt()


## The horse for it: the one there was, or one from the rail he starts at.
func _horse() -> void:
	if is_instance_valid(steed) and steed.alive() and steed.away < 60.0: return
	var r: Node3D = game.riding
	steed = r.add(row.get("kind", "pony"), hash(row.who) % 900)
	steed.owner_of = "the stable"
	steed.set_meta("keeps", true)
	var y: Dictionary = r.yard(row.get("from", ""))
	if not y.is_empty() and y.at.distance_to(who.global_position) < 40.0: r._to_rail(steed, y)
	else: steed.put(game.ways.nearest(who.global_position + who.global_basis.x * 1.8), who.rotation.y)
	steed.remove_meta("stall")


func tick(dt: float) -> void:
	if state == "": return
	if not is_instance_valid(who) or not who.up():
		state = ""
		row = {}
		return
	_t += dt
	match state:
		"walk":
			if not is_instance_valid(steed) or not steed.alive(): _horse()
			var at: Vector3 = steed.beside(-1.0, 0.72)
			var near: bool = who.global_position.distance_to(at) < 0.8
			if near or _t > 9.0 or who.away > 60.0:
				who.jump_to(at)
				who.rotation.y = steed.yaw - 0.95
				steed.mode = steed.LED
				steed.body.act("mount_dip")
				who.person.seat = _pose
				state = "up"
				_t = 0.0
			elif not who.walking(): who.go(at, 1.8, true)
		"up": if _t >= Ride.UP:
			state = "ride"
			game.riding.seat(who, steed)
			who.visible = true
		"down": if _t >= Ride.DOWN: _stands()
		"ride": _along(dt)
		"stand":
			_clock -= dt
			if _clock > 0.0: return
			_clock = 0.5
			if who.away > 60.0 and not game.crowd.in_view(who.global_position): who.jump_to(game.ways.nearest(game.player.global_position - game.player.forward() * 4.0))
			elif who.away > 9.0 and not game.riding.mounted() and not who.walking(): who.go(game.ways.nearest(game.player.global_position - game.player.forward() * 2.0), 1.8, true)
			elif who.away < 5.0:
				who.halt()
				who.face(game.player.global_position)


func _pose() -> Dictionary:
	if not is_instance_valid(steed): return {}
	return Ride.climb(steed.body, -1.0, clampf(_t / Ride.UP, 0.0, 1.0) if state == "up" else 1.0 - clampf(_t / Ride.DOWN, 0.0, 1.0))


## Level with him: slower when he is behind, faster when he is ahead.
func _along(dt: float) -> void:
	_clock -= dt
	if _clock > 0.0: return
	_clock = 0.3
	if who.steed == null:
		state = "walk"
		_t = 0.0
		return
	var p: Node3D = game.player
	var there: Dictionary = game.world.place(row.to)
	var to: Vector3 = game.ways.nearest(there.at + Basis(Vector3.UP, there.yaw) * Vector3(2.2, 0, 3.2))
	if who.global_position.distance_to(to) < 5.0:
		game.state.facts[row.who + ".rode"] = true
		who.halt()
		who.face(p.global_position)
		return
	if who.away > 70.0 and not game.crowd.in_view(who.global_position) and p.global_position.distance_to(to) < who.global_position.distance_to(to):
		who.jump_to(game.ways.nearest(p.global_position - p.forward() * 9.0))
		steed.yaw = p.yaw
	# Two independent shortest paths can go round opposite ends of a
	# field. During a lesson take the rider's line. In a race take our own.
	if not row.get("race", false) and game.riding.mounted() and p.global_position.distance_to(to) > 15.0:
		_ride_beside(game.riding.on)
		return
	if _abreast != Vector3.INF:
		who.halt()
		_abreast = Vector3.INF
	# So many metres nearer to where they go than she is.
	var ahead: float = who.global_position.distance_to(to) - p.global_position.distance_to(to)
	if ahead < (-15.0 if who.walking() else -7.0):
		who.halt()
		who.face(p.global_position)
		return
	var pace := 1.8 if ahead < -5.0 or p.speed() < 2.4 and ahead < 3.0 else (2.6 if ahead < 2.5 else (3.0 if ahead < 8.0 else 3.6))
	if row.get("race", false): pace = 3.6 if ahead > -7.0 else 3.0
	if not who.walking(): who.go(to, pace, true)
	who.pace = pace


func _ride_beside(lead: Node3D) -> void:
	var dir: Vector3 = lead.forward()
	var right := Vector3(-dir.z, 0., dir.x)
	var speed := maxf(lead.speed, 0.)
	var delta: Vector3 = who.global_position - lead.global_position
	if _side == 0.: _side = -1. if delta.dot(right) < 0. else 1.
	var position: Vector3 = lead.global_position + right * _side * 2.6
	var aim: Vector3 = game.ways.nearest(position + dir * clampf(speed * .85, 0., 8.))
	# Keep a safe gap in a narrow passage. Rejoin on the original side.
	if aim.distance_to(position + dir * clampf(speed * .85, 0., 8.)) > 2.:
		aim = game.ways.nearest(lead.global_position - dir * 3.3)
	var lag := -delta.dot(dir)
	var deficit := delta.length() - 3.0
	if speed < 0.8 and deficit < 1.7:
		who.halt()
		who.face(lead.global_position)
		_abreast = Vector3.INF
		return
	var want := speed + clampf(lag * 1.35 + maxf(0.,deficit) * .52, -3., 5.)
	var pace := 1.8 if want < 2.4 else (2.6 if want < 4.6 else (3.0 if want < 6.3 else 3.6))
	if not who.walking() or _abreast.distance_squared_to(aim) >= 4.:
		who.go(aim, pace, true)
		_abreast = aim
	who.pace = pace


func _off() -> void:
	state = "down"
	_t = 0.0
	who.halt()
	who.velocity = Vector3.ZERO
	game.riding.unseat(who)
	who.person.seat = _pose
	who.jump_to(steed.beside(-1.0, 0.72))


func _stands() -> void:
	state = "stand"
	who.person.seat = Callable()
	if is_instance_valid(steed) and steed.alive() and steed.rider == null: steed.mode = steed.LOOSE


## On his feet at once, for a scene.
func off_now() -> void:
	if not state in ["up", "ride", "down"] or not is_instance_valid(who): return
	if who.steed: game.riding.unseat(who)
	who.jump_to(game.ways.nearest(who.global_position + who.global_basis.x * -1.0))
	_stands()


func _end() -> void:
	if is_instance_valid(who):
		if state in ["up", "ride", "down"]: off_now()
		who.with_me = false
		who.stop = {}
		who.halt()
	game.scenes.along.erase(row.get("who", ""))
	if is_instance_valid(steed): steed.remove_meta("keeps")
	row = {}
	state = ""
	who = null
	steed = null
