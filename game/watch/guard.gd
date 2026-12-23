extends "res://game/people/walker.gd"
## One of the watch: a duty, two eyes, a memory of the last thing noticed, and
## what to do about it. Thinks a few times a second; walks every frame.

const Senses := preload("res://game/watch/senses.gd")
enum Mind { CALM, CURIOUS, CHALLENGE, SEARCH, HUNT, RETURN }

const BOW_REACH := 45.0
const BLADE_REACH := 2.2
const WINDUP := 0.8
## The part of a blow in which it can be turned aside.
const PARRY := 0.38

var mind := Mind.CALM
## How sure he is, 0 to 1.
var meter := 0.0
var known := Vector3.ZERO
var known_at := -999.0
var seen := false
## beat {points, loop, slot}, post {at, yaw}, escort {of, slot} or reserve {}.
var duty := {"kind": "reserve"}
var ranged := false
var captain := false
var mate: Node3D
var runner := false
var ward := ""
var alert := 0.0
## Seconds to the blow or the shot. Below zero, none is coming.
var striking := -1.0
var staggered := 0.0
var lantern: OmniLight3D

var _step := 0
var _back := false
var _rest := 0.0
var _clock := 0.0
var _left := 0.0
var _spot := {}
var _reload := 0.0
var _polite := 0.0
var _drumming := 0.0
var _glance := 0.0
var _missed := 0.0
var _lead := Vector3.ZERO


func arm(bow: bool, chief: bool) -> void:
	ranged = bow
	captain = chief
	title = "Captain of the watch" if chief else ("Crossbowman" if bow else "Watchman")
	person.hold("crossbow" if bow else ("sword" if chief else "spear"))


func active() -> bool:
	return mind in [Mind.CHALLENGE, Mind.SEARCH, Mind.HUNT]


# ---------------------------------------------------------------- noticing

func think(dt: float) -> void:
	if not up(): return
	_clock += dt
	staggered = maxf(0.0, staggered - dt)
	_reload = maxf(0.0, _reload - dt)
	if staggered > 0.0: return
	_look_for_player(dt)
	_glance -= dt
	if _glance <= 0.0 and away < 130.0:
		_glance = 0.5
		_look_round()
	if runner:
		_run_to_drum(dt)
		return
	match mind:
		Mind.CALM: _on_duty(dt)
		Mind.CURIOUS: _wonder(dt)
		Mind.CHALLENGE: _challenge(dt)
		Mind.SEARCH: _search(dt)
		Mind.HUNT: _hunt(dt)
		Mind.RETURN:
			if not walking(): turn_to(Mind.CALM)


func _look_for_player(dt: float) -> void:
	var p: Node3D = game.player
	var quality := 0.0
	seen = false
	if away < 70.0 and not p.hidden and not p.gone and not game.opening.sheltered():
		alert = 1.0 if active() or game.watch.alarmed(ward) else 0.0
		if game.state.fates.get("lin", "") == "dead": alert += 0.7
		quality = Senses.sight(eye(), forward(), p.chest(), game.light_on_player, p.crouched, p.speed(), alert)
		if quality > 0.0: quality *= game.exposure(eye())
	var wrong: float = game.disguise.offence
	if mind == Mind.HUNT and game.state.elapsed - known_at < 20.0: wrong = maxf(wrong, 0.3 if game.disguise.blended else 0.8)
	# In borrowed uniform, up close, among men who know each other.
	if game.state.worn == "watchman" and away < 4.0 and game.disguise.zone.rank > 1: wrong = maxf(wrong, 0.3)
	var rate: float = quality * wrong * 2.3 * game.level().sight
	if rate > 0.03:
		meter = minf(1.0, meter + rate * dt)
		if meter > 0.3:
			seen = meter >= 1.0 or mind == Mind.HUNT
			_lead = p.velocity
			_know(p.global_position)
	else:
		meter = maxf(0.0, meter - dt * (0.05 if mind == Mind.HUNT else 0.14))
	if meter >= 1.0 and mind != Mind.HUNT:
		if wrong >= 0.68 or mind == Mind.SEARCH: spot()
		elif mind != Mind.CHALLENGE: turn_to(Mind.CHALLENGE)
	elif meter > 0.35 and mind in [Mind.CALM, Mind.RETURN]:
		turn_to(Mind.CURIOUS)


func _know(at: Vector3) -> void:
	known = at
	known_at = game.state.elapsed


## Sure of an enemy.
func spot() -> void:
	meter = 1.0
	_know(game.player.global_position)
	if mind != Mind.HUNT:
		turn_to(Mind.HUNT)
		game.watch.spotted(self)


# Bodies, doors, lamps.
func _look_round() -> void:
	for r: Dictionary in game.bodies.rows:
		if r.hidden or r.found or r.who == self: continue
		if _makes_out(r.who.global_position + Vector3(0, 0.3, 0), 24.0):
			game.watch.found_body(self, r)
			return
	if mind != Mind.CALM: return
	for o: Dictionary in game.watch.oddities:
		if not o.seen and _makes_out(o.at, 15.0):
			o.seen = true
			say(o.kind)
			_know(o.at)
			_spot = o
			turn_to(Mind.CURIOUS)
			return
	if mate and not mate.up() and duty.kind == "beat":
		_missed += 0.5
		if _missed > 25.0:
			_missed = -999.0
			say("missing")
			search_at(mate.global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), 40.0)


func _makes_out(p: Vector3, reach: float) -> bool:
	var d := eye().distance_to(p)
	if d > reach * lerpf(0.35, 1.0, game.light_at(p)) + 2.0: return false
	if d > 2.0 and (p - eye()).normalized().dot(forward()) < 0.35: return false
	return game.clear(eye(), p)


## A noise reached him.
func hear(at: Vector3, how: float, loud: String) -> void:
	if not up() or runner or mind == Mind.HUNT: return
	# A cry while the cause of it stands before him: he does not turn his back.
	if loud in ["scream", "shout"] and _plain_before(game.player):
		spot()
		return
	_know(at)
	if loud in ["shot", "boom", "cracker", "shout", "scream"]:
		search_at(at, 45.0)
	elif mind in [Mind.CALM, Mind.RETURN]:
		meter = maxf(meter, 0.25 + how * 0.3)
		turn_to(Mind.CURIOUS)
	elif mind == Mind.CURIOUS and how > 0.25:
		search_at(at, 22.0)


func _plain_before(p: Node3D) -> bool:
	if not (p.armed or p.taking) or p.hidden or p.gone or away > 18.0 or game.light_on_player < 0.15: return false
	return forward().dot((p.global_position - global_position).normalized()) > 0.5 and game.clear(eye(), p.chest())


func search_at(at: Vector3, seconds: float) -> void:
	if not up() or runner: return
	_know(at)
	_left = seconds * game.level().patience
	if mind != Mind.SEARCH: turn_to(Mind.SEARCH)
	else: go(at, 2.6, true)


func turn_to(to: Mind) -> void:
	if mind == to: return
	mind = to
	_clock = 0.0
	striking = -1.0
	person.look_at_point(null)
	face(null)
	match to:
		Mind.CALM:
			pose("guard" if duty.kind == "post" else "idle")
			meter = 0.0
			_spot = {}
			_rest = 0.0
		Mind.CURIOUS:
			halt()
			face(known)
			watch_point(known + Vector3(0, 1.4, 0))
			if _spot.is_empty(): say("curious")
		Mind.CHALLENGE:
			say("challenge")
			_polite = 0.0
		Mind.SEARCH:
			pose("ready")
			_spot = {}
			go(known, 2.9, true)
			say("search")
		Mind.HUNT:
			pose("ready")
			_reload = maxf(_reload, 0.6)
			if captain: game.cues.play("sword_draw", global_position)
			say("hunt")
		Mind.RETURN:
			pose("idle")
			_spot = {}
			meter = 0.0
			say("lost")
			go(_duty_place(), 1.4)


func say(what: String) -> void:
	game.watch.call_out(self, what)


# ------------------------------------------------------------------- duties

func _duty_place() -> Vector3:
	match duty.kind:
		"beat": return duty.points[_step] + duty.off
		"post": return duty.at
		"escort": return duty.of.global_position
	return game.watch.barracks


func _on_duty(dt: float) -> void:
	match duty.kind:
		"post":
			if global_position.distance_to(duty.at) > 1.2:
				if not walking(): go(duty.at, 1.4)
			elif not walking():
				pose("guard")
				var out := Vector3(sin(duty.yaw), 0, cos(duty.yaw))
				# Eyes left and right now and then. It is a long watch.
				face(global_position + out.rotated(Vector3.UP, sin(_clock * 0.23 + id) * 0.8) * 5.0)
		"beat":
			if walking(): return
			_rest -= dt
			if _rest > 0.0: return
			_step = _next_step()
			_rest = randf_range(1.0, 4.0)
			go(duty.points[_step] + duty.off, 1.6 if game.watch.alarmed(ward) else 1.25)
		"escort":
			var lord: Node3D = duty.of
			if not lord.up() or not lord.visible:
				duty = {"kind": "post", "at": global_position, "yaw": rotation.y + PI}
				return
			# Two behind his shoulders, any others before him.
			var side := -1.2 if duty.slot % 2 == 0 else 1.2
			var place: Vector3 = lord.global_position + lord.global_basis * Vector3(side, 0, 1.4 if duty.slot < 2 else -2.2)
			var gap := global_position.distance_to(place)
			if gap > 1.6 and _clock > 0.6:
				_clock = 0.0
				go(place, clampf(1.2 + (gap - 2.0) * 0.4, 1.1, 3.2))
			elif gap < 1.6 and not lord.walking(): face(global_position + lord.global_basis * Vector3(side, 0, -0.5) * 4.0)
		"reserve":
			if not walking():
				if global_position.distance_to(game.watch.barracks) < 8.0 or away > 60.0: game.watch.stand_down(self)
				else: go(game.watch.barracks, 1.5)


func _next_step() -> int:
	var n: int = duty.points.size()
	if duty.loop: return (_step + 1) % n
	if _step >= n - 1: _back = true
	elif _step <= 0: _back = false
	return clampi(_step + (-1 if _back else 1), 0, n - 1)


# ------------------------------------------------------- something is wrong

func _wonder(_dt: float) -> void:
	if _clock < 1.3: return
	if _clock < 1.6 and not walking() and global_position.distance_to(known) > 2.5:
		go(known, 1.55)
		return
	if walking(): return
	if _clock > 6.0 or global_position.distance_to(known) < 3.0:
		if not _spot.is_empty():
			game.watch.put_right(_spot)
			act("door")
			_spot = {}
			search_at(known, 14.0)
			return
		if busy <= 0.0 and _clock < 40.0:
			act("look_around")
			_clock = 40.0
		elif busy <= 0.0: turn_to(Mind.RETURN)


# Order somebody off. He has a few seconds in which to put it right.
func _challenge(dt: float) -> void:
	var p: Node3D = game.player
	watch_point(p.chest())
	face(p.global_position)
	if away > 3.2:
		if not walking() or bound_for().distance_to(p.global_position) > 2.5: go(p.global_position, 2.4, true)
	else: halt()
	var fine: bool = game.disguise.offence < 0.2
	_polite += dt
	if fine and _polite > 1.2:
		say("dismiss")
		turn_to(Mind.RETURN)
	elif game.disguise.offence > 0.7 and meter >= 1.0: spot()
	elif _polite > 6.5 and away < 9.0 and meter > 0.4: spot()
	elif meter <= 0.05 and _polite > 4.0: search_at(known, 25.0)


func _search(dt: float) -> void:
	_left -= dt
	if _left <= 0.0:
		turn_to(Mind.RETURN)
		return
	if walking(): return
	if busy > 0.0: return
	if not _spot.is_empty():
		var spot_now := _spot
		_spot = {}
		if global_position.distance_to(spot_now.at) < 3.5:
			act("search")
			if game.player.hidden and game.player.hiding_at.distance_to(spot_now.at) < 1.6:
				game.player.dragged_out()
				spot()
			return
	# Two by two: the second man keeps by the first and faces out.
	if mate and mate.up() and mate.mind == Mind.SEARCH and mate.id < id and mate.global_position.distance_to(global_position) < 40.0:
		var by: Vector3 = mate.bound_for() + Vector3(1.6, 0, 1.2)
		if global_position.distance_to(by) > 2.5: go(by, 2.3)
		else:
			face(global_position * 2.0 - mate.global_position)
			act("look_around")
		return
	_spot = game.watch.next_spot(self)
	if _spot.is_empty():
		var away_to := known + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
		go(away_to, 2.2)
		if randf() < 0.3: act("look_around")
	else: go(_spot.at, 2.3)


func _hunt(dt: float) -> void:
	var p: Node3D = game.player
	var gap: float = game.state.elapsed - known_at
	# After twenty seconds he has lost them, even if there is no way to the place.
	if not seen and gap > 2.5 and (not walking() or gap > 20.0):
		if global_position.distance_to(known) < 4.0 or gap > 14.0:
			game.watch.lost(self)
			search_at(known + _lead * 1.5, 50.0)
			return
	if not seen:
		striking = -1.0
		if not walking() or bound_for().distance_to(known) > 2.0: go(known, 3.9, true)
		return
	face(p.global_position)
	watch_point(p.chest())
	if ranged and away > 3.0: _shoot(dt)
	else: _strike(dt)


func _shoot(dt: float) -> void:
	if away > BOW_REACH:
		striking = -1.0
		if not walking(): go(known, 3.7, true)
		return
	if _reload > 0.0:
		striking = -1.0
		# Wind the bow behind something.
		if _reload > 3.0 and not walking() and _clock > 1.0:
			_clock = 0.0
			var cover: Variant = game.watch.cover_near(self)
			if cover != null: go(cover, 3.4, true)
		return
	halt()
	pose("aim")
	if striking < 0.0:
		striking = 1.15
		game.cues.play("bow_draw", global_position)
	striking -= dt
	if striking <= 0.0:
		striking = -1.0
		_reload = randf_range(4.2, 5.6)
		act("shoot")
		pose("ready")
		game.bolts.loose(self, eye() + forward() * 0.6, game.player.chest(), game.player.velocity)


func _strike(dt: float) -> void:
	if away > BLADE_REACH:
		striking = -1.0
		if not walking() or bound_for().distance_to(known) > 1.2: go(known, 4.7 if not captain else 5.2, true)
		if not walking() and _clock > 4.0:
			_clock = 0.0
			say("unreachable")
		return
	halt()
	if _reload > 0.0: return
	if striking < 0.0:
		striking = WINDUP
		act("cut" if captain else "thrust")
		game.cues.play("swing" if captain else "spear", global_position)
	striking -= dt
	if striking <= 0.0:
		striking = -1.0
		_reload = randf_range(0.9, 1.6)
		if away < BLADE_REACH + 0.5 and absf(game.player.global_position.y - global_position.y) < 1.6: game.player.hurt(26.0, global_position)


## The player turned the blow.
func parried() -> void:
	striking = -1.0
	staggered = 1.7
	_reload = 1.0
	act("hit")


func _run_to_drum(dt: float) -> void:
	var drum: Dictionary = game.watch.drum_of(ward)
	if climbing: return
	if global_position.distance_to(drum.at) > 2.6:
		# Most drums hang on a lookout: to its ladder, and up.
		var ladder: Dictionary = game.watch.ladder_to(drum.at)
		if ladder.is_empty():
			if not walking(): go(drum.at, 4.3, true)
		elif global_position.distance_to(ladder.at) < 1.3: climb(ladder, true, func() -> void: jump_to(global_position.move_toward(Vector3(drum.at.x, global_position.y, drum.at.z), maxf(0.0, global_position.distance_to(drum.at) - 1.0))))
		elif not walking(): go(ladder.at, 4.3, true)
		return
	halt()
	face(drum.at)
	pose("work")
	_drumming += dt
	if int(_drumming * 2.0) != int((_drumming - dt) * 2.0): game.cues.play("drum", drum.at)
	if _drumming > 3.0:
		_drumming = 0.0
		game.watch.raise(ward, known)
		var ladder: Dictionary = game.watch.ladder_to(drum.at)
		var join := func() -> void:
			runner = false
			search_at(known, 30.0)
		if ladder.is_empty(): join.call()
		else: climb(ladder, false, join)


func go_down(dead: bool, push: Vector3) -> void:
	runner = false
	striking = -1.0
	super(dead, push)
	if lantern: lantern.visible = false


## Awake again after a blow on the head, and he knows who gave it.
func came_round() -> void:
	arm(ranged, captain)
	mind = Mind.CALM
	game.disguise.describe(game.state.worn, game.state.elapsed)
	say("woke")
	search_at(global_position, 60.0)
	game.watch.send_runner(ward, global_position)


func pack() -> Dictionary:
	var out := super()
	out.merge({"mind": mind, "meter": meter, "known": known, "known_at": known_at, "step": _step, "left": _left, "runner": runner,
		"ranged": ranged, "captain": captain, "ward": ward, "reserve": duty.kind == "reserve"})
	return out


func unpack(data: Dictionary) -> void:
	_step = data.step
	super(data)
	if not up(): return
	known = data.known
	known_at = data.known_at
	meter = data.meter
	mind = Mind.CALM
	if data.mind != Mind.CALM: turn_to(data.mind)
	_left = data.left
	runner = data.runner
