extends "res://game/people/melee.gd"
## One of the watch: a duty, two eyes, a memory of the last thing noticed, and
## what to do about it. Thinks a few times a second; walks every frame.

const Senses := preload("res://game/watch/senses.gd")
enum Mind { CALM, CURIOUS, CHALLENGE, SEARCH, HUNT, RETURN }
const LOUD_CRIES := {"shot": true, "boom": true, "cracker": true, "shout": true, "scream": true}

const BOW_REACH := 45.0
const TOUGH := 170.0
## One of the masters who keep the inner court, and how he answers a stroke he
## has read: seconds until his own may begin. It lands after the man he pushed
## off has his feet again, so it can be parried like any other.
const MASTER_GRIT := 250.0
const MASTER_PACE := 5.6
const ANSWER := 0.35
## A guard reads repeated light strikes from the front. Give him time to forget or change the attack.
const READ_TIME := 1.25
const SHOCK_GAP := 12.0
var _shock_cd := -INF
var shouting_shock := false
var _last_light := -9.0

var mind := Mind.CALM:
	set(value):
		if mind == value: return
		var was := mind
		mind = value
		if game != null and game.watch != null:
			game.watch._sync_active(self, was, value)
## Last known position of the player.
var known := Vector3.ZERO
## beat {points, loop, slot}, post {at, yaw}, escort {of, slot} or reserve {}.
## A man taken off his round to watch a place has {keeps, was} besides, and one
## of a dynasty that is afraid {extra}.
var duty := {"kind": "reserve"}
var mate: Node3D
var ward := ""
var alert := 0.0
## Deep in talk with somebody: he looks up for a weapon or a shot, and for nothing less.
var engrossed := false
## Why he is looking about, for the screen, and whether it has to do with the player.
var cause := ""
var about_him := true
## What he does is not the watch's business, and what is done to him neither:
## robbers on the road, or one who fights for himself. Set by scenes.gd.
var alone := false
## He goes for the player by himself from so many metres, or 0.
var attacks := 0.0
var lantern: OmniLight3D
## The two or three he goes back along the line of a shot with. See hunt.gd.
var party := {}

## A way that needs climbing, or a place to wait under one: {to, pace, urgent,
## way, up, wait}.
var _route := {}
var _then: Array = []
var _again := 0.0
var _winded := false
var _nerve := 0.0
var _passed := -999.0
var _step := 0
var _back := false
var _rest := 0.0
var _clock := 0.0
var _left := 0.0
var _spot := {}
var _polite := 0.0
var _drumming := 0.0
var _glance := 0.0
var _missed := 0.0
var _lead := Vector3.ZERO
var _investigated := false
var _shied := false


func _init() -> void:
	_bare = false


var weapon_taken := false


func arm(bow: bool, chief: bool, elite := false) -> void:
	master = elite
	if master:
		# No master was ever seen with a crossbow.
		bow = false
		chief = true
	_bare = false
	weapon_taken = false
	person.raise("")
	ranged = bow
	captain = chief
	grit = full_grit()
	title = "Inner-Court Master" if master else "Captain of the watch" if chief else ("Crossbowman" if bow else "Watchman")
	person.hold("crossbow" if bow else ("sword" if chief else "spear"))


## In other clothes than those of the watch.
func looks_like(role: String, seed_: int) -> void:
	kind = role
	person.queue_free()
	person = game.make_person(role, seed_)
	add_child(person)
	person.hold("crossbow" if ranged else "sword")


# A secured sleeve frees the weapon. A cancelled grab and a blocked
# strike cannot get here. Keep identity, grit, loot and duty intact.
func lose_weapon() -> bool:
	# A master lets go of his sword when he reels, or is half beaten.
	if master and staggered <= 0.0 and grit > full_grit() * 0.5: return false
	if _bare or ranged or not up() or is_instance_valid(steed) or (person._prop != "spear" and person._prop != "sword"): return false
	var away_from: Vector3 = ((global_position - game.player.global_position) * FLAT).normalized()
	var right: Vector3 = (person.limb("R Hand") - global_position) * FLAT
	var side := Vector3.UP.cross(away_from)
	if side.dot(right)<.0: side = -side
	person.yield_weapon(side + away_from*.27, game.cues.play)
	_bare = true
	react_shock("cqc_shock")
	pose("idle")
	return true


func pose(to: String) -> void:
	if _bare:
		person.raise("fists" if mind == Mind.HUNT and (to == "ready" or to == "idle") else "")
		if to == "ready": to = "idle"
	super(to)


func toughen(much: float) -> void:
	tough = much
	grit = much


func active() -> bool:
	return mind == Mind.CHALLENGE or mind == Mind.SEARCH or mind == Mind.HUNT


# ---------------------------------------------------------------- noticing

func think(dt: float) -> void:
	if not up() or get_meta("stage", "") == "toll.sentry": return
	var elapsed: float = game.state.elapsed
	_clock += dt
	staggered = maxf(0.0, staggered - dt)
	if sway > 0.0 and elapsed - _swayed_at > 1.6: sway = maxf(0.0, sway - 0.12 * dt)
	# Left alone he gets his breath back.
	var max_grit: float = full_grit()
	if grit < max_grit and elapsed - hurt_at > 12.0: grit = minf(max_grit, grit + dt * 12.0)
	_reload = maxf(0.0, _reload - dt)
	if held_by: return
	if _winded and staggered <= 0.0:
		pose("ready" if mind == Mind.HUNT else "idle")
		_winded = false
	if staggered > 0.0:
		if not _winded and mind == Mind.HUNT and not climbing and not is_instance_valid(steed):
			_winded = true
			pose("winded")
		return
	# Somebody has just slipped past him: he looks where he was, until he turns.
	if elapsed < passed - 0.5: return
	if attacks > 0.0 and mind != Mind.HUNT and away < attacks and not game.player.gone and not game.player.hidden: spot()
	_look_for_player(dt)
	if climbing: return
	_glance -= dt
	if _glance <= 0.0 and away < 130.0:
		_glance = 0.5 if away < 45.0 or (mate and not mate.up()) else 1.5
		_look_round()
		if away <= 14.0 and active() and game.world.night > 0.5 and game.light_on_player < 0.25 and not game.player.gone:
			if game.goggles.on or mind == Mind.SEARCH or mind == Mind.HUNT or seen: react_shock("dark_demon")
	if runner:
		_run_to_drum(dt)
		return
	if not _route.is_empty(): _follow(dt)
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
	var can_see_env: bool = away < 70.0 and not p.hidden and not p.gone
	if not can_see_env and meter == 0.0: return
	var wrong: float = game.disguise.offence_at(away)
	if mind == Mind.HUNT and game.state.elapsed - known_at < 20.0:
		wrong = maxf(wrong, lerpf(0.8, 0.3, game.disguise.degree) if game.disguise.degree < 0.6 else 0.3)
	# In borrowed uniform, up close, among men who know each other.
	if game.state.worn == "watchman" and away < 4.0 and game.disguise.zone.rank > 1:
		wrong = maxf(wrong, 0.3)
	var sight_scale: float = 2.3 * game.level().sight
	var stranger := 0.0
	var base_wrong := wrong
	if can_see_env:
		stranger = _stranger() if away <= 9.0 else 0.0
		var max_wrong: float = maxf(wrong, stranger)
		# Skip sight math, smoke checks, and 3x exposure raycasts when offence cannot exceed detection threshold.
		if not (engrossed and max_wrong < 0.68) and max_wrong * sight_scale > 0.03:
			alert = 1.0 if active() or game.watch.alarmed(ward) else 0.6 * game.watch.wary(ward)
			if game.state.fates.get("lin", "") == "dead": alert += 0.7
			var from: Vector3 = eye()
			var chest: Vector3 = p.chest()
			quality = Senses.sight(from, forward(), chest, game.light_on_player, p.crouched, p.speed(), alert)
			if quality * max_wrong * sight_scale <= 0.03:
				quality = 0.0
			else:
				if game.throwing.veiled(from, chest): quality = 0.0
				if quality > 0.0:
					quality *= game.exposure(from)
					if quality > 0.0: wrong = max_wrong
	if quality <= 0.0 and meter == 0.0: return
	var rate: float = quality * wrong * sight_scale
	if engrossed and base_wrong < 0.68: rate = 0.0
	if rate > 0.03:
		# A man running a long way down a public street draws a look.
		# Footsteps and a face the guard doesn't know can't add up to
		# proof, even for somebody already checking a noise.
		var ordinary := base_wrong < 0.2 and stranger <= 0.0 and mind != Mind.HUNT
		var ceiling := 0.53 if ordinary else 1.0
		if meter > ceiling: meter = maxf(ceiling, meter - dt * 0.14)
		else: meter = minf(ceiling, meter + rate * dt)
		if meter > 0.3:
			seen = meter >= 1.0 or mind == Mind.HUNT
			_lead = p.velocity
			_know(p.global_position)
	else:
		meter = maxf(0.0, meter - dt * (0.05 if mind == Mind.HUNT else 0.14))
	if meter >= 1.0 and mind != Mind.HUNT:
		if base_wrong >= 0.68 or (mind == Mind.SEARCH and base_wrong >= 0.2): spot()
		elif mind != Mind.CHALLENGE: turn_to(Mind.CHALLENGE)
	elif meter > 0.35 and (mind == Mind.CALM or mind == Mind.RETURN):
		turn_to(Mind.CURIOUS)


## Once there is talk of a ghost, a man by himself whom he does not know is
## stopped and looked over.
func _stranger() -> float:
	var talk: float = game.watch.legend("known")
	# Whoever stands and listens among others is only standing there.
	if game.gossip.listens(): return 0.0
	if talk < 0.25 or away > 9.0 or game.disguise.degree >= 0.6 or game.state.worn == "watchman" or game.state.elapsed - _passed < 150.0: return 0.0
	return 0.19 * talk


func _know(at: Vector3) -> void:
	known = at
	known_at = game.state.elapsed


## Sure of an enemy.
func spot() -> void:
	meter = 1.0
	_know(game.player.global_position)
	if mind != Mind.HUNT:
		party = {}
		turn_to(Mind.HUNT)
		game.watch.spotted(self)


# Bodies, doors, lamps.
func _look_round() -> void:
	# Robbers know who lies there.
	# Do not break an exchange to revive somebody at the player's feet.
	if alone or game.sparring or (mind == Mind.HUNT and away < 6.0 and seen): return
	var bodies_rows: Array = game.bodies.rows
	if bodies_rows.is_empty() and (mind != Mind.CALM or (game.watch.oddities.is_empty() and (not mate or mate.up()))):
		return
	for r: Dictionary in bodies_rows:
		if r.hidden or r.found or r.who == self or game.bodies.unreported(r): continue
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
			_missed = 0.0
			say("missing")
			# Once for each, and it is nobody's fault that he can see.
			search_at(mate.global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), 40.0, "A guard misses his partner")
			about_him = false
			mate = null


func _makes_out(p: Vector3, reach: float) -> bool:
	var from: Vector3 = eye()
	var diff: Vector3 = p - from
	var d2: float = diff.length_squared()
	var max_r: float = reach + 2.0
	if d2 > max_r * max_r: return false
	var d: float = sqrt(d2)
	if d > 2.0 and diff.dot(forward()) < 0.35 * d: return false
	if d > reach * lerpf(0.35, 1.0, game.light_at(p)) + 2.0: return false
	return game.clear(from, p)


## A noise reached him.
func hear(at: Vector3, how: float, loud: String) -> void:
	if get_meta("stage", "") == "toll.sentry": return
	if not up() or runner or mind == Mind.HUNT: return
	var is_loud: bool = LOUD_CRIES.has(loud)
	if engrossed and not is_loud: return
	# A cry while the cause of it stands before him: he does not turn his back.
	if (loud == "scream" or loud == "shout") and _plain_before(game.player):
		spot()
		return
	_know(at)
	if loud == "shot" and _bolts(): return
	if is_loud:
		search_at(at, 45.0, {"shot": "They heard a shot", "scream": "Somebody screamed", "shout": "Somebody shouted"}.get(loud, "They heard a bang"))
	elif mind == Mind.CALM or mind == Mind.RETURN:
		meter = maxf(meter, 0.25 + how * 0.3)
		turn_to(Mind.CURIOUS)
	elif mind == Mind.CURIOUS and how > 0.25:
		if loud == "step" and game.disguise.zone.rank == 0 and game.disguise.offence_at(away) < 0.2: return
		search_at(at, 22.0, "A guard heard something")


## At night, alone, with what they say about the Ghost: he runs.
func _bolts() -> bool:
	if game.world.night < 0.5 or duty.kind == "escort" or has_meta("stage") or randf() > game.watch.legend("fear") * 0.55 - 0.1: return false
	for o: Node3D in game.around(global_position, 9.0):
		if o != self and o.is_in_group("watch") and o.up(): return false
	turn_to(Mind.RETURN)
	say("afraid")
	go(game.watch.barracks, 4.6, true)
	return true


func _plain_before(p: Node3D) -> bool:
	if p.hidden or p.gone or away > 18.0 or game.light_on_player < 0.15 or not (away < game.disguise.shown() or p.taking): return false
	var diff: Vector3 = p.global_position - global_position
	var d: float = diff.length()
	return d > 1e-6 and forward().dot(diff) > 0.5 * d and game.clear(eye(), p.chest())


func search_at(at: Vector3, seconds: float, why := "Guards are searching") -> void:
	if not up() or runner or held_by: return
	cause = why
	about_him = true
	party = {}
	_know(at)
	_left = seconds * game.level().patience
	if mind != Mind.SEARCH: turn_to(Mind.SEARCH)
	else: go(at, 2.6, true)


func turn_to(to: Mind) -> void:
	if mind == to: return
	mind = to
	_sidestepping = false
	_flank_until = 0.0
	_clock = 0.0
	striking = -1.0
	_nerve = 0.0
	person.look_at_point(null)
	face(null)
	match to:
		Mind.CALM:
			pose("guard" if duty.kind == "post" else "idle")
			meter = 0.0
			_spot = {}
			_rest = 0.0
		Mind.CURIOUS:
			_investigated = false
			_shied = false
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


func react_shock(kind: String) -> void:
	var now: float = game.state.elapsed
	if alone or not up() or now < _shock_cd or now - game.watch.shock_at < SHOCK_GAP: return
	_shock_cd = now + 2.0 * SHOCK_GAP
	game.watch.shock_at = now
	# A startled cry takes precedence over the routine hunt/search bark
	# that noticing the very same event may just have produced.
	game.watch._spoke.erase(id)
	shouting_shock = true
	say(kind)
	shouting_shock = false


func say(what: String) -> void:
	# The words of the watch are not his.
	if alone: return
	if master and game.watch.calls.has("master_" + what): what = "master_" + what
	game.watch.call_out(self, what)


# ------------------------------------------------------------------ climbing

## Goes there, by a ladder or a friend's hands where no path leads.
func go(to: Vector3, at_pace := 1.3, urgent := false) -> void:
	if climbing:
		_then = [to, at_pace, urgent]
		return
	_route = {}
	if game.over(to) < 2.2 and game.over(global_position) < 2.2:
		super(to, at_pace, urgent)
		return
	# Nobody rides up a ladder.
	if is_instance_valid(steed): game.riding.unseat(self)
	var climbs: RefCounted = game.watch.climbs
	var here: Dictionary = climbs.way_to(global_position)
	var there: Dictionary = climbs.way_to(game.ways.nearest(to))
	var from: String = here.get("key", "")
	var goal: String = there.get("key", "")
	# A sentry up on his platform stays there and shouts.
	if from == goal or from == "none" or from != "" and duty.kind == "post" and climbs.same_top(global_position, duty.at):
		super(to, at_pace, urgent)
		return
	if from == "" and goal == "none":
		super(to, at_pace, urgent)
		return
	_route = {"to": to, "pace": at_pace, "urgent": urgent, "way": here if from != "" else there, "up": from == ""}
	if _route.up and active() and not climbs.claim(self, there): _wait_under()
	else: _follow(0.0)


func _wait_under() -> void:
	_route.wait = game.watch.climbs.stand_by(self, _route.way, _route.to)
	_again = randf_range(1.5, 2.5)
	super.go(_route.wait, _route.pace, _route.urgent)


func _follow(dt: float) -> void:
	var climbs: RefCounted = game.watch.climbs
	var way: Dictionary = _route.way
	if _route.has("wait"):
		if super.walking(): return
		face(_route.to)
		watch_point(_route.to)
		pose("aim" if ranged else "ready")
		_again -= dt
		if _again > 0.0: return
		_again = 2.0
		if not climbs.claim(self, way): return
		_route.erase("wait")
	var goal: Vector3 = way.at if _route.up else climbs.top(way)
	if absf(goal.y - global_position.y) > 1.6 or Vector2(goal.x - global_position.x, goal.z - global_position.z).length() > 1.5:
		if not super.walking(): super.go(goal, _route.pace, _route.urgent)
		return
	if _route.up:
		# Nobody likes to be first up a ladder with that man at the top of it.
		_nerve += dt
		if not climbs.clear_for(self, way) or active() and _nerve < 4.0 * game.watch.legend("fear"):
			super.halt()
			face(_route.to)
			return
	elif not climbs.clear_for(self, way): return
	_then = [_route.to, _route.pace, _route.urgent]
	pose("idle")
	climb(way, _route.up, _climbed)


func _climbed() -> void:
	# The eaves of a roof are lower than the roof.
	var under: Dictionary = game.ray(global_position + Vector3(0, 1.8, 0), global_position - Vector3(0, 0.8, 0), 1)
	if under: jump_to(under.position)
	pose("ready" if active() else "idle")
	if not _then.is_empty(): go(_then[0], _then[1], _then[2])
	_then = []


## Is he on the way up by this?
func bound_up(key: String) -> bool:
	return not _route.is_empty() and _route.up and not _route.has("wait") and _route.way.key == key or climbing != null and rungs.get("key", "") == key


func waiting_below() -> bool:
	return _route.has("wait")


func halt() -> void:
	_route = {}
	super()


func walking() -> bool:
	return climbing != null or not _route.is_empty() or super()


func bound_for() -> Vector3:
	return _route.to if not _route.is_empty() else super()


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
			if global_position.distance_squared_to(duty.at) > 1.44:
				if not walking(): go(duty.at, 1.4)
			elif not walking():
				pose("guard")
				if away < 50.0:
					var out := Vector3(sin(duty.yaw), 0, cos(duty.yaw))
					# Eyes left and right now and then. It is a long watch.
					face(global_position + out.rotated(Vector3.UP, sin(_clock * 0.23 + id) * 0.8) * 5.0)
		"beat":
			if walking(): return
			_rest -= dt
			if _rest > 0.0: return
			if mate and mate.up() and game.world.night > 0.5 and game.watch.legend("fear") > 0.3 and randf() < 0.12: say("whisper")
			_step = _next_step()
			_rest = randf_range(1.0, 4.0)
			go(duty.points[_step] + duty.off, 1.6 if game.watch.alarmed(ward) else 1.25)
		"escort":
			var lord: Node3D = duty.of
			if not lord.up() or lord.gone_away:
				duty = {"kind": "post", "at": global_position, "yaw": rotation.y + PI}
				return
			if not lord.visible: return
			# Two behind his shoulders, any others before him.
			var side := -1.2 if duty.slot % 2 == 0 else 1.2
			var place: Vector3 = lord.global_position + lord.global_basis * Vector3(side, 0, 1.4 if duty.slot < 2 else -2.2)
			var gap2: float = global_position.distance_squared_to(place)
			if gap2 > 2.56 and _clock > 0.6:
				_clock = 0.0
				go(place, clampf(1.2 + (sqrt(gap2) - 2.0) * 0.4, 1.1, 3.2))
			elif gap2 < 2.56 and not lord.walking(): face(global_position + lord.global_basis * Vector3(side, 0, -0.5) * 4.0)
		"reserve":
			if not walking():
				if global_position.distance_squared_to(game.watch.barracks) < 64.0 or away > 60.0: game.watch.stand_down(self)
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
	if _shies():
		if _clock > 9.0: turn_to(Mind.RETURN)
		return
	if not _investigated:
		_investigated = true
		if not walking() and global_position.distance_squared_to(known) > 6.25:
			go(known, 1.55)
			return
	if walking(): return
	if _clock > 6.0 or global_position.distance_squared_to(known) < 9.0:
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


## Afraid of the dark, and nobody to go into it with. He calls one over.
func _shies() -> bool:
	if walking() or game.watch.legend("fear") * 1.2 < fposmod(id * 0.377, 1.0) + 0.2 or global_position.distance_squared_to(known) < 25.0 or game.light_at(known + Vector3(0, 1, 0)) > 0.3: return false
	for o: Node3D in game.around(global_position, 8.0):
		if o != self and o.is_in_group("watch") and o.up(): return false
	if not _shied:
		_shied = true
		say("afraid")
		for o: Node3D in game.around(global_position, 30.0):
			if o != self and o.is_in_group("watch") and o.up() and o.mind == Mind.CALM and o.duty.kind == "beat":
				o._know(known)
				o.turn_to(Mind.CURIOUS)
				break
	return true


# Order somebody off. He has a few seconds in which to put it right.
func _challenge(dt: float) -> void:
	var p: Node3D = game.player
	watch_point(p.chest())
	face(p.global_position)
	if away > 3.2:
		if not walking() or bound_for().distance_squared_to(p.global_position) > 6.25: go(p.global_position, 2.4, true)
	else: halt()
	var fine: bool = game.disguise.offence_at(away) < 0.2
	_polite += dt
	if fine and _polite > 1.2:
		say("dismiss")
		_passed = game.state.elapsed
		turn_to(Mind.RETURN)
	elif game.disguise.offence_at(away) > 0.7 and meter >= 1.0: spot()
	elif _polite > 6.5 and away < 9.0 and meter > 0.4: spot()
	elif meter <= 0.05 and _polite > 4.0: search_at(known, 25.0)


## The line abreast: each to his own place in it.
func keep_line() -> void:
	var slot: float = party.men.find(self) - (party.men.size() - 1) * 0.5
	var to: Vector3 = party.at
	if game.over(to) < 2.2: to = game.ways.nearest(to + party.side * slot)
	go(to, 2.8)


func _search(dt: float) -> void:
	if not party.is_empty():
		_left = maxf(_left, 20.0)
		if party.going:
			if not walking():
				if global_position.distance_squared_to(party.at) > 81.0: keep_line()
				else: face(global_position * 2.0 - party.at)
			return
	_left -= dt
	if _left <= 0.0:
		turn_to(Mind.RETURN)
		return
	if walking(): return
	if busy > 0.0: return
	# He saw where he went in.
	if game.player.hidden and known.distance_squared_to(game.player.hiding_at) < 3.24 and global_position.distance_squared_to(game.player.hiding_at) < 12.25:
		act("search")
		game.player.dragged_out()
		spot()
		return
	if not _spot.is_empty():
		var spot_now := _spot
		_spot = {}
		if global_position.distance_squared_to(spot_now.at) < 12.25:
			act("search")
			if game.player.hidden and game.player.hiding_at.distance_squared_to(spot_now.at) < 2.56:
				game.player.dragged_out()
				spot()
			return
	# Nothing up here. Down, and look about the foot of it.
	if game.over(global_position) > 2.2 and _clock > 8.0 and party.is_empty() and not game.watch.climbs.same_top(global_position, _duty_place()):
		_know(game.watch.hunt.on_ground(known))
		go(game.ways.nearest(known), 2.0)
		return
	# Two by two: the second man keeps by the first and faces out.
	if party.is_empty() and mate and mate.up() and mate.mind == Mind.SEARCH and mate.id < id and mate.global_position.distance_squared_to(global_position) < 1600.0:
		var by: Vector3 = mate.bound_for() + Vector3(1.6, 0, 1.2)
		if global_position.distance_squared_to(by) > 6.25: go(by, 2.3)
		else:
			face(global_position * 2.0 - mate.global_position)
			act("look_around")
		return
	_spot = game.watch.next_spot(self)
	if _spot.is_empty():
		var away_to := known + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
		if game.over(known) > 2.2 or game.over(global_position) > 2.2: act("look_around")
		else: go(away_to, 2.2)
		if randf() < 0.3: act("look_around")
	else: go(_spot.at, 2.3)


func _hunt(dt: float) -> void:
	var p: Node3D = game.player
	if _miss_left > 0.0: return
	if _swing_span > 0.0 and striking >= 0.0:
		_spares()
		return
	if _sidestepping and (not seen or game.state.elapsed >= _flank_until):
		_sidestepping = false
		halt()
	var gap: float = game.state.elapsed - known_at
	# After twenty seconds he has lost them, even if there is no way to the place.
	if not seen and gap > 2.5 and (not walking() or gap > 20.0):
		if global_position.distance_squared_to(known) < 16.0 or gap > 14.0:
			game.watch.lost(self)
			search_at(known + _lead * 1.5, 50.0)
			return
	if not seen:
		striking = -1.0
		if not walking() or bound_for().distance_squared_to(known) > 4.0: go(known, 3.9, true)
		return
	face(p.global_position)
	watch_point(p.chest())
	if _spares() or _braces(): return
	if ranged and away > 3.0: _shoot(dt)
	else: _strike(dt)


## One of their own is held in front of the man. Nobody strikes through him.
func _spares() -> bool:
	var shield: Node3D = game.player.holding
	if shield == null or shield == self: return false
	var diff: Vector3 = global_position - game.player.global_position
	var d: float = diff.length()
	if d <= 1e-6 or diff.dot(game.player.forward()) < 0.2 * d: return false
	striking = -1.0
	if away < 5.0: halt()
	elif not walking(): go(known, 1.6, true)
	say("spare")
	return true


## A rider comes at him: he sets his spear and stands. A horse that is afraid
## of it stops, and one that is not runs him down.
func _braces() -> bool:
	var p: Node3D = game.player
	if p.doing != "ride" or ranged or captain or is_instance_valid(steed) or away > 14.0 or away < 2.4 or p.velocity.length_squared() < 16.0: return false
	if p.velocity.normalized().dot((global_position - p.global_position).normalized()) < 0.8: return false
	striking = -1.0
	halt()
	pose("aim")
	return true


## Whoever runs after a rider runs to where he will be.
func _ahead_of_him() -> Vector3:
	var p: Node3D = game.player
	return known + p.velocity * clampf(away / 9.0, 0.0, 2.2) if p.doing == "ride" else known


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
		striking = DRAW
		game.cues.play("bow_draw", global_position)
	striking -= dt
	if striking <= 0.0:
		if not game.bolts.opening(away):
			striking=.21
			return
		striking = -1.0
		_reload = 1.97 if game.sparring and game._weapon_room=="bolts" else randf_range(4.2, 5.6)
		act("shoot")
		pose("ready")
		game.bolts.loose(self, eye() + forward() * 0.6, game.player.chest(), game.player.velocity)


## Hit with a fist, a foot, a gun's butt or a blade. Returns "hit", "blocked"
## or "down"; the player's fight.gd sees to the rest.
func struck_by_hand(harm: float, heavy: bool, sharp: bool, push: Vector3) -> String:
	var facing: bool = (game.player.global_position - global_position).normalized().dot(forward()) > 0.3
	var ready: bool = mind == Mind.HUNT and facing and staggered <= 0.0 and busy <= 0.0 and striking < 0.0
	hurt_at = game.state.elapsed
	grab_after = hurt_at + 0.4
	_know(game.player.global_position)
	# A grab can interrupt a swing, but a guard who has already
	# read two quick punches can brush away a third reach.
	# A master brushes off the first one too, until he is half beaten. A
	# heavy blow or a parry opens him to it like anybody else.
	var reads: bool = _lights >= 2 and hurt_at-_last_light <= READ_TIME or master and grit > full_grit() * 0.5
	if ready and reads and game.fight.form=="clinch" and game.fight.approaching(self):
		_lights = 0
		_shove = push*.6
		return "blocked"
	# Steel is quicker than most can read. Not than a master.
	var plain: bool = not heavy and (not sharp or master)
	if not plain or not facing or game.state.elapsed - _last_light > READ_TIME: _lights = 0
	if plain and facing:
		_lights += 1
		_last_light = game.state.elapsed
	if ready and _lights >= (2 if captain or tough > 0.0 else 3):
		_lights = 0
		_shove = push * 0.6
		if master: _turn_aside(push)
		return "blocked"
	# Whoever had no idea takes it worse.
	grit -= harm * (1.0 if active() else 2.0)
	if tough > 0.0 and not rallied and grit <= tough * 0.5:
		grit = maxf(1.0, grit)
		_rally(push)
		return "rallied"
	if grit <= 0.0: return "down"
	_shove = push * (3.2 if heavy else 1.3)
	# A blade can interrupt a committed ordinary attack. A late punch
	# trades hits, and only a heavy can interrupt a red attack.
	if heavy or striking < 0.0 or (not red and (sharp or striking > 0.25)):
		striking = -1.0
		# Chest and head answer every blow: person.reel. Only a heavy one takes his feet too.
		if heavy: act("hit")
		else: busy = maxf(busy, 0.28)
		_reload = maxf(_reload, 0.45 if not heavy else 0.8)
	if mind != Mind.HUNT: spot()
	return "hit"


func full_grit() -> float:
	if game and game.sparring and tough <= 0.0:
		if game._weapon_room != "": return 620.0
		return 310.0 if captain else 200.0
	return tough if tough > 0.0 else (MASTER_GRIT if master else (TOUGH if captain else GRIT))


## A master has read the stroke: steel on steel, and the other goes back a step.
func _turn_aside(push: Vector3) -> void:
	_shove = push * 0.25
	person.act("brace")
	busy = 0.2
	_reload = ANSWER
	game.fight.shoved(-push.normalized())
	if not _bare:
		game.fx.spark(eye().lerp(game.player.chest(), 0.45), 0.8)
		game.cues.play("sword_draw", eye())
	say("turned")


## He throws off whoever is at him, and whoever came with him joins in.
func _rally(push: Vector3) -> void:
	rallied = true
	staggered = 0.0
	striking = -1.0
	_shove = Vector3.ZERO
	act("shout")
	game.fight.shoved(-push.normalized())
	game.say(self, "Get up! Hold him! All of you!", 60.0)
	game.cues.play("shout", eye())
	for g: Node3D in game.watch.guards:
		if g != self and g.up() and g.has_meta("stage") and g.global_position.distance_squared_to(global_position) < 900.0: g.spot()
	spot()


## Catch up from the flank with one step, never a longer hitbox. A
## guard who cannot see the whole lane uses the ordinary pursuit path.
func _can_step(distance: float) -> bool:
	if _bare: return false
	if distance > BLADE_REACH + STEP_IN or _reload > 0.0 or busy > 0.0 or ranged or is_instance_valid(steed): return false
	if game.state.difficulty == "traveller" or game.state.elapsed - game.watch.attack_at >= RUN_GAP: return false
	var p: Vector3 = game.player.global_position
	var way := ((p - global_position) * FLAT).normalized()
	if absf(p.y - global_position.y) > 0.45 or forward().dot(way) < 0.65: return false
	if way.dot(-game.watch.attack_axis) > CROSS_ANGLE: return false
	var to := global_position + way * STEP_IN
	if not game.clear(global_position + Vector3.UP, to + Vector3.UP): return false
	if game.ray(to + Vector3.UP * 0.36, to - Vector3.UP * 0.38, 1).is_empty(): return false
	for other: Node3D in game.around(to, 0.88):
		if other != self and other.up(): return false
	return true


func _strike(dt: float) -> void:
	if using_bow() and striking >= 0.0:
		# Abandon a half-drawn shot before choosing a close attack.
		striking = -1.0
		pose("ready")
	if game.fight.approaching(self) and striking < 0.0:
		plant()
		return
	var distance := global_position.distance_to(game.player.global_position)
	var pursue := distance > (1.35 if _bare else BLADE_REACH) and not _can_step(distance)
	if away < 1.25 and not is_instance_valid(steed):
		plant()
		if away < 0.94 and _shove.length_squared() < 0.25:
			_shove = (global_position - game.player.global_position).normalized() * 1.75
	elif striking < 0.0 and away < 3.5 and game.state.elapsed < _flank_until:
		if pursue or _reload > 0.0: return
	if pursue:
		striking = -1.0
		if away < 3.95 and _circle(): return
		var there := _ahead_of_him()
		if there != known: there = game.ways.nearest(there)
		var repath2: float = 1.44 if _route.is_empty() else 6.25
		if not walking() or bound_for().distance_squared_to(there) > repath2: go(there, MASTER_PACE if master else (5.2 if captain else 4.7), true)
		if (waiting_below() or not walking()) and _clock > 4.0:
			_clock = 0.0
			say("unreachable")
		return
	# On a horse he strikes in passing.
	if is_instance_valid(steed): super.go(game.ways.nearest(_ahead_of_him()), 5.0, true)
	elif not _sidestepping: halt()
	if _reload > 0.0:
		if _reload > 0.4 and away > 1.4 and (master or game.fight.before != self): _circle()
		return
	if busy > 0.0: return
	if striking < 0.0 and not _my_turn():
		if game.state.elapsed >= _flank_until: _circle()
		return
	if striking >= 0.0: return
	if _nerve < 1.5 * game.watch.legend("fear"):
		_nerve += dt
		return
	_nerve = 0.0
	_begin_blow(distance)


func counter_hit(way: Vector3) -> String:
	grit -= 26.0
	hurt_at = game.state.elapsed
	grab_after = hurt_at
	if tough > 0.0 and not rallied and grit <= tough * 0.5:
		grit = maxf(1.0, grit)
		_rally(way)
		return "rallied"
	_shove = way * 2.4
	return "down" if grit <= 0.0 else "hit"


## The player turned the blow.
func parried() -> void:
	striking = -1.0
	staggered = 2.2
	_shove = -forward() * 1.4
	_reload = 1.0
	act("hit")


func _run_to_drum(dt: float) -> void:
	var drum: Dictionary = game.watch.drum_of(ward)
	if climbing: return
	if global_position.distance_squared_to(drum.at) > 6.76:
		# Most drums hang on a lookout: to its ladder, and up.
		var ladder: Dictionary = game.watch.ladder_to(drum.at)
		if ladder.is_empty():
			if not walking(): go(drum.at, 4.3, true)
		elif global_position.distance_squared_to(ladder.at) < 1.69: climb(ladder, true, func() -> void: jump_to(global_position.move_toward(Vector3(drum.at.x, global_position.y, drum.at.z), maxf(0.0, global_position.distance_to(drum.at) - 1.0))))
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
	_swing_span = 0.0
	_sidestepping = false
	runner = false
	striking = -1.0
	party = {}
	if climbing: game.watch.climbs.fell(rungs)
	super(dead, push)
	if game != null and game.watch != null: game.watch._active_guards.erase(self)
	if lantern: lantern.visible = false


## Awake again after a blow on the head, and he knows who gave it.
func came_round() -> void:
	arm(ranged, captain, master)
	mind = Mind.CALM
	game.disguise.describe(game.state.worn, game.state.elapsed)
	say("woke")
	search_at(global_position, 60.0)
	game.watch.send_runner(ward, global_position)


func pack() -> Dictionary:
	var out := super()
	out.merge({"mind": mind, "meter": meter, "known": known, "known_at": known_at, "step": _step, "left": _left, "runner": runner,
		"ranged": ranged, "captain": captain, "master": master, "disarmed": _bare, "weapon_taken": weapon_taken, "ward": ward, "reserve": duty.kind == "reserve" or duty.has("extra"), "passed": _passed})
	# Between the rungs is no place to come back to.
	if climbing and rungs.has("at"): out.at = rungs.at
	if duty.has("was"): out.keeps = {"at": duty.at, "yaw": duty.yaw, "keeps": duty.keeps}
	return out


func unpack(data: Dictionary) -> void:
	_step = data.step
	super(data)
	if data.has("keeps"):
		var was: Dictionary = duty
		duty = {"kind": "post"}
		duty.merge(data.keeps)
		duty.was = was
	_passed = data.get("passed", -999.0)
	weapon_taken = data.get("weapon_taken", false)
	if weapon_taken and has_meta("spoils"):
		get_meta("spoils").erase("sword")
		get_meta("spoils").erase("spear")
	if data.get("disarmed", false) and not ranged:
		_bare = true
		person.hold("")
	if not up(): return
	known = data.known
	known_at = data.known_at
	meter = data.meter
	mind = Mind.CALM
	if data.mind != Mind.CALM: turn_to(data.mind)
	_left = data.left
	runner = data.runner
