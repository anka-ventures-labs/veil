extends Node3D
## The crossbow in the player's hands, what flies out of it, and the knife when
## it is thrown. What misses can be picked up again.

const SPEED := 58.0
const THROWN := 21.0
## Seconds to wind it, and to have it at the shoulder.
const WIND := 2.4
const RAISE := 0.28
## Seconds after which a thrown knife is replaced from the kit, wherever it lies.
const SPARE := 45.0
const FALL := 9.8

var game: Node3D
## Winding, seconds still to go. Below zero: not.
var winding := -1.0
var up := 0.0
## Enter brings it closer once, as the scope does.
var close := false
var near := 0.0
## The knife was thrown and is not back yet.
var knife_out := false
var _air: Array[Dictionary] = []
## Lying or sticking somewhere: {kind, at, node, left}
var drops: Array[Dictionary] = []


func setup(of: Node3D) -> void:
	game = of


func held() -> bool:
	return game.player.wields == "crossbow"


func ready_to() -> bool:
	return held() and game.state.wound and winding < 0.0


func raise(on: bool) -> void:
	var p: Node3D = game.player
	if on and (not held() or not p.able() or p.carrying): return
	p.drawn = on
	if not on: close = false
	p.person.pose("aim" if on else "idle")


func look_closer() -> void:
	if not game.player.drawn:
		raise(true)
		close = game.player.drawn
	else: close = not close
	game.cues.play("focus")


func wind() -> void:
	if not held() or game.state.wound or winding >= 0.0: return
	if not game.state.has("bolt") and not game.missions.frontier.at_line():
		game.note("You have no crossbow bolts. Search crossbowmen, or buy some from Ma Kuan.")
		return
	winding = WIND
	raise(false)
	game.player.person.pose("work")
	game.cues.play("bow_draw", game.player.eye())


## Where the middle of the picture meets something, or far off.
func _mark() -> Vector3:
	var hit: Dictionary = game.view.aim
	return hit.position if hit else game.view.global_position - game.view.global_basis.z * 90.0


func loose() -> void:
	if not held() or not game.player.able(): return
	var padded: bool = game.missions.frontier.padded()
	if not game.state.has("bolt") and not padded: game.state.wound=false
	if not game.state.wound:
		wind()
		return
	if winding >= 0.0 or up < 0.9 and game.player.drawn: return
	var from: Vector3 = game.player.eye() + game.player.forward() * 0.55 - Vector3(0, 0.12, 0)
	var to := _mark()
	# From the hip it goes where it likes.
	if not game.player.drawn: to += Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * from.distance_to(to) * 0.035
	_fly("bolt", from, to, SPEED)
	game.state.wound = false
	if padded:
		_air[-1].felt=true
		_air[-1].sighted=game.player.drawn and up>=.9
	else: game.state.give("bolt", -1)
	game.player.person.act("shoot")
	game.cues.play("twang", from, 6.0)
	game.view.jolt(0.14)
	# A string is quiet, but not silent.
	if not padded: game.watch.noise(from, 9.0, "swing")


func throw_knife() -> void:
	var p: Node3D = game.player
	if not p.knife or p.doing != "": return
	p.person.act("throw")
	p.wields = ""
	knife_out = true
	_fly("knife", p.eye() + p.forward() * 0.4, _mark(), THROWN)
	game.cues.play("swing", p.eye())


func _fly(kind: String, from: Vector3, to: Vector3, speed: float) -> void:
	var time := from.distance_to(to) / speed
	var node: Node3D
	if kind == "knife": node = load("res://people/knife.gd").make()
	else:
		node = MeshInstance3D.new()
		var shaft := BoxMesh.new()
		shaft.size = Vector3(0.016, 0.016, 0.40)
		(node as MeshInstance3D).mesh = shaft
	add_child(node)
	node.global_position = from
	_air.append({"kind": kind, "node": node, "at": from, "v": (to + Vector3(0, 0.5 * FALL * time * time, 0) - from).normalized() * speed, "left": 3.0, "turn": 0.0})


func tick(dt: float) -> void:
	var p: Node3D = game.player
	up = move_toward(up, 1.0 if p.drawn else 0.0, dt / RAISE)
	if not p.drawn: close = false
	near = move_toward(near, 1.0 if close else 0.0, dt / 0.2)
	if winding >= 0.0:
		winding -= dt
		if not held() or not p.able(): winding = -1.0
		elif winding < 0.0:
			game.state.wound = true
			game.cues.play("click", p.eye())
			p.person.pose("aim" if p.drawn else "idle")
	for b in _air.duplicate():
		b.left -= dt
		b.v.y -= FALL * dt
		var next: Vector3 = b.at + b.v * dt
		var hit: Dictionary = game.ray(b.at, next, 3 | 16)
		if hit: _meets(b, hit)
		if hit or b.left <= 0.0:
			_air.erase(b)
			if not hit:
				b.node.queue_free()
				# Over the roofs and away: he has another.
				if b.kind == "knife": knife_out = false
			continue
		b.at = next
		b.node.global_position = next
		if b.kind == "bolt": b.node.look_at(next + b.v)
		else:
			b.turn += dt * 22.0
			b.node.global_basis = Basis(Vector3.UP, atan2(-b.v.x, -b.v.z)) * Basis(Vector3.RIGHT, -b.turn)
	for d in drops.duplicate():
		d.left -= dt
		if d.left <= 0.0: _gone(d)


func _meets(b: Dictionary, hit: Dictionary) -> void:
	if b.get("felt",false):
		b.node.queue_free()
		game.missions.frontier.lands(hit,b)
		return
	if hit.collider.has_meta("horse"): game.riding.shot(hit.collider.get_meta("horse"), 38.0, b.at, hit.position)
	if hit.collider.has_meta("who"):
		var who: Node3D = hit.collider.get_meta("who")
		b.node.queue_free()
		if b.kind == "knife": _lies("knife", who.global_position + Vector3(0, 0.05, 0), null)
		if not who.up(): return
		_hurts(who, b, hit)
		return
	game.cues.play("bolt_hit", hit.position)
	game.watch.noise(hit.position, 8.0, "stone")
	b.node.global_position = hit.position - b.v.normalized() * (0.14 if b.kind == "bolt" else 0.10)
	if b.kind == "knife": b.node.global_basis = Basis.looking_at(b.v.normalized()) * Basis(Vector3.RIGHT, -PI * 0.5)
	_lies(b.kind, hit.position, b.node)


## Whoever suspects nothing dies of it. One who fights wears plates, and it
## takes a second, unless it finds the head.
func _hurts(who: Node3D, b: Dictionary, hit: Dictionary) -> void:
	var way: Vector3 = b.v.normalized()
	game.cues.play("impact_body", hit.position)
	if game.settings.of("blood"): game.fx.blood(hit.position, way, 1.2)
	who.struck_on = hit.position
	if game.friendly(who): return
	var awake: bool = who.is_in_group("watch") and who.mind == who.Mind.HUNT
	var head: bool = hit.position.y > who.eye().y - 0.16
	if not awake or head:
		game.killed(who, way * 1.0, b.kind)
		return
	if who.struck_by_hand(95.0 if b.kind == "bolt" else 60.0, true, true, way) == "down": game.killed(who, way * 1.2, b.kind)


func _lies(kind: String, at: Vector3, node: Node3D) -> void:
	drops.append({"kind": kind, "at": at, "node": node, "left": SPARE if kind == "knife" else 240.0})


func _gone(d: Dictionary) -> void:
	drops.erase(d)
	if d.node and is_instance_valid(d.node): d.node.queue_free()
	if d.kind == "knife": knife_out = false


func pick_up(d: Dictionary) -> void:
	if d.kind == "bolt": game.state.give("bolt", 1)
	_gone(d)
	game.cues.play("pick")


func offers(at: Vector3) -> Array:
	var out: Array = []
	for d in drops:
		if d.at.distance_to(at + Vector3(0, 0.8, 0)) < 2.2: out.append({"label": "Take your knife" if d.kind == "knife" else "Take the bolt", "act": pick_up.bind(d), "at": d.at, "weight": 0.9})
	return out

