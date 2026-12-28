extends RefCounted
## Own the practice roster separately from the campaign's crowd and guard
## schedules. A replacement joins the live exchange, keeping the camera,
## hit count, focus meter and the other fighters' timing intact.
var game: Node3D
var beaten := 0
var downs := 0
var run := 0
var best_run := 0
var _arrivals := 0
var _capacity := 4
var _wave := 1
var _next := 0.0
var _roster: Array[Node3D] = []
var _departing: Array[Dictionary] = []

func _init(of: Node3D) -> void:
	game = of

func start() -> void:
	run = 0
	_roster.clear()
	_departing.clear()
	_next = 0.0
	_wave = 2 if game._gauntlet or game._pressure else 1
	for g: Node3D in game.brawls.fighters + game.watch.guards: _roster.append(g)
	_capacity = _roster.size()

func resume_after_fall() -> void:
	# Reset the hurt player and the stage. No menu. Preserve session records,
	# including the number of different moves that found their mark.
	downs += 1
	var old: Node = game.fight
	game._market_fight(true)
	game.fight.longest = old.longest
	game.fight.contacts = old.contacts.duplicate()
	game.fight.counters = old.counters
	game.fight.slips = old.slips
	game.note("Back up  ·  %d beaten  ·  Best combo %d" % [beaten, game.fight.longest])

func _dismiss(g: Node3D) -> void:
	if not is_instance_valid(g): return
	var row: Dictionary = game.bodies.row_of(g)
	if not row.is_empty(): game.bodies.rows.erase(row)
	if g in game.watch.guards:
		game.watch.stand_down(g)
	else:
		if g in game.brawls.fighters: game.brawls.release(g)
		game.crowd.dismiss(g)

func _retire(now: float) -> void:
	# Keep the fall and the landing. Clear the body out of sight where
	# possible, and bound the cost even in a long, stationary duel.
	var changed := false
	for i in range(_departing.size() - 1, -1, -1):
		var row := _departing[i]
		var g: Node3D = row.g if is_instance_valid(row.g) else null
		if g:
			var age: float = now - row.at
			if age < 2.5: continue
			if age < 9.0 and game.view.is_position_in_frustum(g.global_position + Vector3.UP * .35): continue
			_dismiss(g)
		changed = true
		_departing.remove_at(i)
	if changed: game._sort_near()

func _entrance(sign_: int) -> Vector3:
	# Choose a clear approach on the local street, even after the player
	# has travelled well beyond the two stalls at the starting position.
	var p: Vector3 = game.player.global_position
	var single: bool = game._duel or game._weapon_room != ""
	var reach := 16.5 if game._weapon_room=="bolts" else (4.3 if single else 6.3)
	var axis := Vector3.RIGHT * sign_
	if game._weapon_room=="bolts":
		axis = Basis(Vector3.UP,game.player.yaw)*Vector3.FORWARD
	elif single: axis = (game.player.person.global_basis * Vector3.FORWARD).normalized()
	var best := p
	var cost := INF
	for i in [0, 1, -1, 2, -2, 3, -3, 4]:
		var turn: float = (.184 if _arrivals % 4 < 2 else -.184) + i * PI * .25
		var where: Vector3 = game.ways.nearest(p + axis.rotated(Vector3.UP, turn) * reach)
		var gap := p.distance_to(where)
		var penalty: float = absf(reach - gap) + absf(p.y - where.y) * 3.0 + absf(i) * .36
		if gap < 3.15: penalty += 12.
		if not game.clear(where + Vector3.UP, game.player.chest()): penalty += 9.
		for other in _roster:
			if is_instance_valid(other) and where.distance_to(other.global_position) < 1.66: penalty += 8.
		if penalty < cost:
			cost = penalty
			best = where
		if cost < .38: break
	return game._market_floor(best)

func _arrive() -> void:
	var at := _entrance(1 if _arrivals % 2 else -1)
	var p: Vector3 = game.player.global_position
	if game._pub:
		var g: Node3D = game.brawls.party(at, p, 1)[0]
		var n: int = game._cast_at
		g.person.fit_market_actor(game.SPAR_PARTS[n % 4], game.SPAR_HATS[(n + _arrivals / 2) % 4])
		game._cast_at += 1
		g.jump_to(at)
		g.rotation.y = atan2(at.x - p.x, at.z - p.z)
		game.brawls._join(g)
		if game._duel:
			g.title = "Practice partner"
			if game._finish_drill: game._prime_finish(g)
		_roster.append(g)
	else:
		var sword := _arrivals % 3 == 2
		if game._weapon_room == "disarm":
			# The first partner carries a blade. Alternate with the spear.
			# Leave the caught weapon in Tang's hand through the entire finish.
			sword = _arrivals % 2 == 1
		game._market_guard(at, sword, 1.52 if game._weapon_room != "" else .75, .09)
		_roster.append(game.watch.guards.back())
	_arrivals += 1

func tick() -> void:
	var now: float = game.state.elapsed
	_retire(now)
	if game.player.gone: return
	for i in range(_roster.size() - 1, -1, -1):
		var g := _roster[i]
		if not is_instance_valid(g) or g.is_queued_for_deletion():
			_roster.remove_at(i)
			continue
		if not g.up():
			beaten += 1
			run += 1
			best_run = maxi(best_run, run)
			_departing.append({"g":g, "at":now})
			_roster.remove_at(i)
			if game._duel or game._weapon_room != "": _next = now + .49
		elif game._pub and g not in game.brawls.fighters:
			# Leaving a fight is not a knockout.
			_roster.remove_at(i)
			_dismiss(g)
			game._sort_near()
	if now < _next or _capacity - _roster.size() < _wave: return
	for i in _wave: _arrive()
	game._sort_near()
	_next = now + .58
