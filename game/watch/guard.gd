extends "res://game/people/walker.gd"
## One of the watch: a duty, two eyes, a memory of the last thing noticed, and
## what to do about it. Thinks a few times a second; walks every frame.

const Senses := preload("res://game/watch/senses.gd")
enum Mind { CALM, CURIOUS, CHALLENGE, SEARCH, HUNT, RETURN }

const BOW_REACH := 45.0
const BLADE_REACH := 2.2
const STEP_IN := 0.55
const RUN_GAP := 1.85
const MIXED_GAP := 0.62
const WINDUP := 0.8
const DRAW := 1.15
## The part of a blow in which it can be turned aside.
const PARRY := 0.6
## Blows he stands before he goes down, as harm, and a captain's.
const GRIT := 100.0
const TOUGH := 170.0
## A guard reads repeated light strikes from the front. Give him time to forget or change the attack.
const READ_TIME := 1.25
var _lights := 0
var _last_light := -9.0
## Recovery after taking a hit. A second, already telegraphed weapon can
## still land. In a group the next approach can start sooner after a miss.
const APART := 0.7
const FLAT := Vector3(1, 0, 1)
const CROSS_ANGLE := 0.40 # cosine of the minimum angle between two live attacks

var mind := Mind.CALM
## How sure he is, 0 to 1.
var meter := 0.0
var known := Vector3.ZERO
var known_at := -999.0
var seen := false
## beat {points, loop, slot}, post {at, yaw}, escort {of, slot} or reserve {}.
## A man taken off his round to watch a place has {keeps, was} besides, and one
## of a dynasty that is afraid {extra}.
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
## What is left in him for a fight with the hands. See struck_by_hand.
var grit := GRIT
## How far his balance is gone, 0 to 1. At 1 he stands open for some seconds.
var sway := 0.0
var _swayed_at := -9.0
## Until when he does not know that the player is behind him.
var passed := -9.0
## This blow cannot be turned, only stepped out of.
var red := false
## Deep in talk with somebody: he looks up for a weapon or a shot, and for nothing less.
var engrossed := false
## Why he is looking about, for the screen, and whether it has to do with the player.
var cause := ""
var about_him := true
var hurt_at := -99.0
var grab_after := -99.0
## More than others can take: whoever a mission ends with. See scenes.gd. Half
## beaten, he pulls himself together once and calls for the others.
var tough := 0.0
var rallied := false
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
var _flank_until := 0.0
var _flank_side := 0.0
var _swing_span := 0.0
var _committed := Vector3.ZERO
var _miss_left := 0.0
var _advance := 0.0
var think_time := 0.0
var _winded := false
var _nerve := 0.0
var _passed := -999.0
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
	grit = full_grit()
	title = "Captain of the watch" if chief else ("Crossbowman" if bow else "Watchman")
	person.hold("crossbow" if bow else ("sword" if chief else "spear"))


## In other clothes than those of the watch.
func looks_like(role: String, seed_: int) -> void:
	kind = role
	person.queue_free()
	person = game.make_person(role, seed_)
	add_child(person)
	person.hold("crossbow" if ranged else "sword")


func toughen(much: float) -> void:
	tough = much
	grit = much


func active() -> bool:
	return mind in [Mind.CHALLENGE, Mind.SEARCH, Mind.HUNT]


# ---------------------------------------------------------------- noticing

func think(dt: float) -> void:
	if not up(): return
	_clock += dt
	staggered = maxf(0.0, staggered - dt)
	if game.state.elapsed - _swayed_at > 1.6: sway = maxf(0.0, sway - 0.12 * dt)
	# Left alone he gets his breath back.
	if grit < full_grit() and game.state.elapsed - hurt_at > 12.0: grit = minf(full_grit(), grit + dt * 12.0)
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
	if game.state.elapsed < passed - 0.5: return
	if attacks > 0.0 and mind != Mind.HUNT and away < attacks and not game.player.gone and not game.player.hidden: spot()
	_look_for_player(dt)
	if climbing: return
	_glance -= dt
	if _glance <= 0.0 and away < 130.0:
		_glance = 0.5
		_look_round()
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
	if away < 70.0 and not p.hidden and not p.gone:
		alert = 1.0 if active() or game.watch.alarmed(ward) else 0.6 * game.watch.wary(ward)
		if game.state.fates.get("lin", "") == "dead": alert += 0.7
		quality = Senses.sight(eye(), forward(), p.chest(), game.light_on_player, p.crouched, p.speed(), alert)
		if quality > 0.0 and game.throwing.veiled(eye(), p.chest()): quality = 0.0
		if quality > 0.0: quality *= game.exposure(eye())
	var wrong: float = game.disguise.offence_at(away)
	if mind == Mind.HUNT and game.state.elapsed - known_at < 20.0: wrong = maxf(wrong, lerpf(0.8, 0.3, game.disguise.degree) if game.disguise.degree < 0.6 else 0.3)
	# In borrowed uniform, up close, among men who know each other.
	if game.state.worn == "watchman" and away < 4.0 and game.disguise.zone.rank > 1: wrong = maxf(wrong, 0.3)
	if quality > 0.0: wrong = maxf(wrong, _stranger())
	var rate: float = quality * wrong * 2.3 * game.level().sight
	if engrossed and wrong < 0.68: rate = 0.0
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
			_missed = 0.0
			say("missing")
			# Once for each, and it is nobody's fault that he can see.
			search_at(mate.global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), 40.0, "A guard misses his partner")
			about_him = false
			mate = null


func _makes_out(p: Vector3, reach: float) -> bool:
	var d := eye().distance_to(p)
	if d > reach * lerpf(0.35, 1.0, game.light_at(p)) + 2.0: return false
	if d > 2.0 and (p - eye()).normalized().dot(forward()) < 0.35: return false
	return game.clear(eye(), p)


## A noise reached him.
func hear(at: Vector3, how: float, loud: String) -> void:
	if not up() or runner or mind == Mind.HUNT: return
	if engrossed and not loud in ["shot", "boom", "cracker", "shout", "scream"]: return
	# A cry while the cause of it stands before him: he does not turn his back.
	if loud in ["scream", "shout"] and _plain_before(game.player):
		spot()
		return
	_know(at)
	if loud == "shot" and _bolts(): return
	if loud in ["shot", "boom", "cracker", "shout", "scream"]:
		search_at(at, 45.0, {"shot": "They heard a shot", "scream": "Somebody screamed", "shout": "Somebody shouted"}.get(loud, "They heard a bang"))
	elif mind in [Mind.CALM, Mind.RETURN]:
		meter = maxf(meter, 0.25 + how * 0.3)
		turn_to(Mind.CURIOUS)
	elif mind == Mind.CURIOUS and how > 0.25:
		search_at(at, 22.0, "A guard heard something")


## At night, alone, with what they say about the lightning: he runs.
func _bolts() -> bool:
	if game.world.night < 0.5 or duty.kind == "escort" or has_meta("stage") or randf() > game.watch.legend("fear") * 0.55 - 0.1: return false
	if game.around(global_position, 9.0).any(func(o: Node3D) -> bool: return o != self and o.is_in_group("watch") and o.up()): return false
	turn_to(Mind.RETURN)
	say("afraid")
	go(game.watch.barracks, 4.6, true)
	return true


func _plain_before(p: Node3D) -> bool:
	if not (away < game.disguise.shown() or p.taking) or p.hidden or p.gone or away > 18.0 or game.light_on_player < 0.15: return false
	return forward().dot((p.global_position - global_position).normalized()) > 0.5 and game.clear(eye(), p.chest())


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
	# The words of the watch are not his.
	if alone: return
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
			if mate and mate.up() and game.world.night > 0.5 and game.watch.legend("fear") > 0.3 and randf() < 0.12: say("whisper")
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
	if _shies():
		if _clock > 9.0: turn_to(Mind.RETURN)
		return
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


## Afraid of the dark, and nobody to go into it with. He calls one over.
func _shies() -> bool:
	if walking() or game.watch.legend("fear") * 1.2 < fposmod(id * 0.377, 1.0) + 0.2 or game.light_at(known + Vector3(0, 1, 0)) > 0.3: return false
	if global_position.distance_to(known) < 5.0: return false
	for o: Node3D in game.around(global_position, 8.0):
		if o != self and o.is_in_group("watch") and o.up(): return false
	if _clock < 1.6:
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
		if not walking() or bound_for().distance_to(p.global_position) > 2.5: go(p.global_position, 2.4, true)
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
				if global_position.distance_to(party.at) > 9.0: keep_line()
				else: face(global_position * 2.0 - party.at)
			return
	_left -= dt
	if _left <= 0.0:
		turn_to(Mind.RETURN)
		return
	if walking(): return
	if busy > 0.0: return
	# He saw where he went in.
	if game.player.hidden and known.distance_to(game.player.hiding_at) < 1.8 and global_position.distance_to(game.player.hiding_at) < 3.5:
		act("search")
		game.player.dragged_out()
		spot()
		return
	if not _spot.is_empty():
		var spot_now := _spot
		_spot = {}
		if global_position.distance_to(spot_now.at) < 3.5:
			act("search")
			if game.player.hidden and game.player.hiding_at.distance_to(spot_now.at) < 1.6:
				game.player.dragged_out()
				spot()
			return
	# Nothing up here. Down, and look about the foot of it.
	if game.over(global_position) > 2.2 and _clock > 8.0 and party.is_empty() and not game.watch.climbs.same_top(global_position, _duty_place()):
		_know(game.watch.hunt.on_ground(known))
		go(game.ways.nearest(known), 2.0)
		return
	# Two by two: the second man keeps by the first and faces out.
	if party.is_empty() and mate and mate.up() and mate.mind == Mind.SEARCH and mate.id < id and mate.global_position.distance_to(global_position) < 40.0:
		var by: Vector3 = mate.bound_for() + Vector3(1.6, 0, 1.2)
		if global_position.distance_to(by) > 2.5: go(by, 2.3)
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
	if _spares() or _braces(): return
	if ranged and away > 3.0: _shoot(dt)
	else: _strike(dt)


## One of their own is held in front of the man. Nobody strikes through him.
func _spares() -> bool:
	var shield: Node3D = game.player.holding
	if shield == null or shield == self: return false
	if (global_position - game.player.global_position).normalized().dot(game.player.forward()) < 0.2: return false
	striking = -1.0
	if away < 5.0: halt()
	elif not walking(): go(known, 1.6, true)
	say("spare")
	return true


## A rider comes at him: he sets his spear and stands. A horse that is afraid
## of it stops, and one that is not runs him down.
func _braces() -> bool:
	var p: Node3D = game.player
	if p.doing != "ride" or ranged or captain or is_instance_valid(steed) or away > 14.0 or away < 2.4 or p.velocity.length() < 4.0: return false
	if p.velocity.normalized().dot((global_position - p.global_position).normalized()) < 0.8: return false
	striking = -1.0
	halt()
	pose("aim")
	return true


## Whoever runs after a rider runs to where he will be.
func _ahead_of_him() -> Vector3:
	var p: Node3D = game.player
	return known + p.velocity * clampf(away / 9.0, 0.0, 2.2) if p.doing == "ride" else known


## A crossbowman can also strike at close range. His weapon type alone
## cannot tell the prompts or counter logic which attack is coming.
func using_bow() -> bool:
	return ranged and _swing_span <= 0.0


func tell_length() -> float:
	if using_bow(): return DRAW
	return _swing_span if _swing_span > 0.0 else WINDUP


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
		striking = -1.0
		_reload = randf_range(4.2, 5.6)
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
	if heavy or sharp or not facing or game.state.elapsed - _last_light > READ_TIME: _lights = 0
	if not heavy and not sharp and facing:
		_lights += 1
		_last_light = game.state.elapsed
	if ready and _lights >= (2 if captain or tough > 0.0 else 3):
		_lights = 0
		_shove = push * 0.6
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
	return tough if tough > 0.0 else (TOUGH if captain else GRIT)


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
		if g != self and g.up() and g.has_meta("stage") and g.global_position.distance_to(global_position) < 30.0: g.spot()
	spot()


## Blinded and deaf for a while.
func stun(seconds: float) -> void:
	if not up(): return
	halt()
	striking = -1.0
	meter = 0.0
	staggered = maxf(staggered, seconds)
	act("hit")


## Keep a clear approach for the next attacker. When two guards are
## already in position the others work around the outside, facing in.
func _circle() -> bool:
	if busy > 0.0 or climbing or is_instance_valid(steed): return false
	var p: Vector3 = game.player.global_position
	var radial := (global_position - p) * Vector3(1, 0, 1)
	if radial.length() < 0.2: radial = -forward()
	var side := radial.normalized().cross(Vector3.UP)
	var room := 0.0
	var others := 0
	var ahead := 0
	for other: Node3D in game.around(p, 4.0):
		if other == self or not game.fight.after(other) or other.using_bow(): continue
		var offset: Vector3 = (other.global_position - p) * Vector3(1, 0, 1)
		if absf(other.global_position.y - p.y) > 1.2: continue
		room -= offset.normalized().dot(side) / maxf(0.45, global_position.distance_to(other.global_position))
		others += 1
		if other.staggered > 0.0 or other._sidestepping: continue
		if other.striking >= 0.0 or game.fight.approaching(other):
			ahead += 1
		elif other._reload < 0.35 and other.away <= away and (other.away < away or other.id < id):
			ahead += 1
	if others == 0: return false
	# Don't send the only available attacker away from an open lane.
	var closing := ahead < 2 and _reload <= 0.35
	if away > BLADE_REACH and closing: return false
	if _flank_side == 0.0 or absf(room) > 0.48:
		_flank_side = signf(room) if absf(room) > 0.04 else (1.0 if id % 2 == 0 else -1.0)
	for sign_ in [_flank_side, -_flank_side]:
		# The second fighter steps across the opening, still within reach.
		# Recovering fighters peel off to leave space for the next entry.
		var axis := (radial.normalized() + side * float(sign_) * (0.46 if closing else 0.76)).normalized()
		var to: Vector3 = p + axis * (1.92 if closing else (2.56 if ahead < 2 else 2.94))
		var from := global_position
		if not game.clear(from + Vector3.UP, to + Vector3.UP): continue
		if not game.clear(p + Vector3.UP, to + Vector3.UP): continue
		var floor_hit: Dictionary = game.ray(to + Vector3.UP * 0.55, to - Vector3.UP * 0.5, 1)
		if floor_hit.is_empty(): continue
		to.y = floor_hit.position.y
		var mid := from.lerp(to, 0.5)
		if game.ray(mid + Vector3.UP * 0.55, mid - Vector3.UP * 0.5, 1).is_empty(): continue
		# Don't sidestep into a neighbour, or through the player.
		var blocked := false
		for g: Node3D in game.around(mid, 3.5):
			if g == self or not g.up(): continue
			var nearest := Geometry3D.get_closest_point_to_segment(g.global_position, from, to)
			if g.global_position.distance_to(to) < 1.0 or (nearest != from and nearest.distance_to(g.global_position) < 0.61):
				blocked = true
				break
			if g.get("_sidestepping") == true and g.walking() and g.bound_for().distance_to(to) < 0.95:
				blocked = true
				break
		if blocked: continue
		halt()
		pose("ready")
		_sidestepping = true
		_flank_side = sign_
		_flank_until = game.state.elapsed + (0.36 if closing else 0.72)
		pace = 2.15
		_speed = minf(_speed, pace)
		take_way(PackedVector3Array([from, to]))
		return true
	return false


## Yield to an open flank, not just to whoever happens to think first.
## Never reserve a turn for somebody behind a wall or stuck in recovery.
func _ready_across(axis: Vector3, p: Vector3) -> bool:
	if not seen or busy > 0.0 or _reload > 0.0 or staggered > 0.0 or runner or held_by or climbing: return false
	if game.state.elapsed < passed - 0.5 or game.fight.approaching(self): return false
	var line := global_position - p
	return line.length() <= BLADE_REACH and (line * FLAT).normalized().dot(axis) < CROSS_ANGLE and game.clear(eye(), game.player.chest())


func _my_turn() -> bool:
	var p: Vector3 = game.player.global_position
	var watch: Node3D = game.watch
	var now: float = game.state.elapsed
	# Reserve one turn across the whole fight, even if the player travels
	# beyond the original attacker's neighbourhood during the wind-up.
	var hard: bool = int(game.level().crowd) >= 2
	if not hard and now < watch.melee_until: return false
	if now - watch.blow_at < APART or not game.clear(eye(), game.player.chest()): return false
	var axis := ((global_position - p) * FLAT).normalized()
	var live: Node3D
	var company := false
	var fresh_side := false
	for g: Node3D in game.around(p, 5.5):
		if g == self or not game.fight.after(g) or g.using_bow() or absf(g.global_position.y - p.y) > 1.3: continue
		if g.striking >= 0.0:
			# No third weapon, and no thrust through another attacker's back.
			if live or axis.dot(((g.global_position - p) * FLAT).normalized()) > CROSS_ANGLE: return false
			live = g
		elif g._ready_across(watch.attack_axis, p):
			fresh_side = true
		if not g.runner and not g.held_by and g.staggered <= 0.0: company = true

	var recent: bool = now - watch.attack_at < RUN_GAP
	var press: bool = company and game.state.difficulty != "traveller" and not is_instance_valid(steed)
	if recent and fresh_side and axis.dot(watch.attack_axis) > CROSS_ANGLE: return false
	if recent and press and hard:
		# A short breather every third entry. A new attacker can prepare
		# while a counter lands, but cannot answer on that same beat.
		var interval := 0.78 if watch.attack_run % 3 == 0 else 0.27
		if now - watch.attack_at < interval: return false
	# Captains can change the rhythm, but always leave at least one
	# ordinary attack between unblockable blows.
	var normals := 1 if captain and watch.attack_run % 3 != 1 else 2
	var power: bool = press and recent and watch.since_red >= normals
	if live:
		if not press or not hard: return false
		# Time by predicted contact, including faster rallied weapons.
		# A pair of ordinary thrusts can be swept aside together. Mixed
		# attacks have separate response windows on the same button.
		var span := _windup(power)
		var separation := 0.31
		if live.red or power: separation = MIXED_GAP
		if span - live.striking < separation: return false
	elif not press:
		power = randf() < (0.4 if captain else (0.14 if game.fight.flow >= 4 else 0.0))
	red = power and not game.view.is_position_behind(eye())
	return true


func _windup(power: bool) -> float:
	return WINDUP * (1.36 if power else (0.88 if rallied else 1.0))


## Set the feet when someone commits to a strike. A live attack can still
## land first. Running a new pursuit path through contact makes both slide.
func plant() -> void:
	if not is_instance_valid(steed) and not climbing and not held_by:
		_flank_until = 0.0
		_sidestepping = false
		halt()
		_speed = 0.0
		if striking < 0.0 or _committed == Vector3.ZERO: face(game.player.global_position)


## Catch up from the flank with one step, never a longer hitbox. A
## guard who cannot see the whole lane uses the ordinary pursuit path.
func _can_step(distance: float) -> bool:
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
	var pursue := distance > BLADE_REACH and not _can_step(distance)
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
		if not walking() or bound_for().distance_to(there) > (1.2 if _route.is_empty() else 2.5): go(there, 4.7 if not captain else 5.2, true)
		if (waiting_below() or not walking()) and _clock > 4.0:
			_clock = 0.0
			say("unreachable")
		return
	# On a horse he strikes in passing.
	if is_instance_valid(steed): super.go(game.ways.nearest(_ahead_of_him()), 5.0, true)
	elif not _sidestepping: halt()
	if _reload > 0.0:
		if _reload > 0.4 and away > 1.4 and game.fight.before != self: _circle()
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
	plant()
	var watch: Node3D = game.watch
	if game.state.elapsed - watch.attack_at >= RUN_GAP:
		watch.attack_run = 0
		watch.since_red = 0
	watch.attack_axis = ((global_position - game.player.global_position) * FLAT).normalized()
	watch.attack_at = game.state.elapsed
	watch.attack_run += 1
	watch.since_red = 0 if red else watch.since_red + 1
	_swing_span = _windup(red)
	# Let the player complete the reply. Other guards keep circling.
	var recovery := 0.34 if game.state.difficulty == "traveller" else 0.18
	watch.melee_until = maxf(watch.melee_until, watch.attack_at + _swing_span + recovery)
	striking = _swing_span
	_committed = Vector3.ZERO
	_advance = STEP_IN if distance > BLADE_REACH else 0.0
	var clip := "cut" if captain else "thrust"
	act(clip)
	person.strike_frame(clip, 0.0)
	if red: game.cues.play("shout", eye())


## Per physics step, independent of the staggered sight and navigation ticks.
## Aim during the tell. The weapon cannot follow someone who slips past
## once the arm starts its final extension.
func advance_blow(dt: float) -> void:
	if _miss_left > 0.0:
		_miss_left = maxf(0.0, _miss_left - dt)
		if mind != Mind.HUNT or held_by or staggered > 0.0 or game.player.gone:
			_miss_left = 0.0
			person.interrupt_strike()
			return
		_extend(_miss_left)
		return
	if _swing_span <= 0.0: return
	var p: Node3D = game.player
	if striking < 0.0 or mind != Mind.HUNT or held_by or staggered > 0.0 or p.gone:
		_swing_span = 0.0
		striking = -1.0
		red = false
		person.interrupt_strike()
		return
	var was := striking
	striking = maxf(0.0, striking - dt)
	if _advance > 0.0:
		_step_in(was, striking)
	_extend(striking)
	if striking > 0.0: return
	striking = -1.0
	_swing_span = 0.0
	_reload = randf_range(1.1, 1.9) * (0.65 if rallied else 1.0)
	var delta: Vector3 = p.global_position - global_position
	var flat := delta * Vector3(1, 0, 1)
	var on_line := _committed.dot(flat.normalized()) > (0.45 if captain else 0.77)
	if on_line and flat.length() < BLADE_REACH + 0.5 and absf(delta.y) < 1.6 and game.clear(eye(), p.chest()):
		if p.struck_at(38.0 if red else 26.0, global_position, red):
			game.watch.blow_at = game.state.elapsed
	red = false


## Travel only as the front shoe lifts. Recheck the moving lane and
## floor. Losing the opening costs the step, even if the weapon misses.
func _step_in(was: float, left: float) -> void:
	var start := _swing_span * 0.67
	var amount := smoothstep(0.13, start, was) - smoothstep(0.13, start, left)
	if amount <= 0.0: return
	var delta := forward() * (_advance * amount)
	var to := global_position + delta
	var floor_hit: Dictionary = game.ray(to + Vector3.UP * 0.32, to - Vector3.UP * 0.36, 1)
	var blocked: bool = floor_hit.is_empty() or not game.clear(eye(), eye() + forward() * 0.4)
	for other: Node3D in game.around(to, 0.67):
		if other != self and other.up(): blocked = true
	if blocked or to.distance_to(game.player.global_position) < 1.42:
		_advance = 0.0
		return
	_track += delta
	to.y = floor_hit.position.y
	global_position = to


## A perfect slip disarms the hit immediately. The arm still travels
## along its old line and releases into the ordinary recovery animation.
func slipped(reply: float) -> void:
	if _swing_span > 0.0:
		_miss_left = striking
		if _committed == Vector3.ZERO:
			_committed = forward()
			face(global_position + _committed)
			game.cues.play("swing" if captain else "spear", global_position)
		_swing_span = 0.0
	striking = -1.0
	red = false
	_reload = reply
	unbalance(0.45)


func _extend(left: float) -> void:
	var release := 0.23 if captain else 0.18
	var chamber := 0.58 if captain else 0.51
	var phase: float
	if left > release and _committed == Vector3.ZERO:
		face(game.player.global_position)
		phase = chamber * (1.0 - (left - release) / (_swing_span - release))
	else:
		if _committed == Vector3.ZERO:
			_committed = forward()
			face(global_position + _committed)
			game.cues.play("swing" if captain else "spear", global_position)
		phase = lerpf(chamber, 1.0, maxf(0.0, 1.0 - left / release))
	person.strike_frame("cut" if captain else "thrust", phase)


## His balance goes, a little with each blow. All of it gone, he stands open.
func unbalance(much: float, deflect := false) -> void:
	if not up() or staggered > 0.0: return
	sway += much * (0.65 if captain else 1.0)
	_swayed_at = game.state.elapsed
	if sway < 1.0: return
	sway = 0.0
	striking = -1.0
	staggered = 3.4
	_reload = maxf(_reload, 1.0)
	if not deflect:
		act("hit")
		game.cues.play("parry", eye())


## Deflection and the returning fist are separate events. The opening
## is immediate, but damage belongs to the actual contact frame.
func deflected(perfect: bool, opening := "opened") -> void:
	_swing_span = 0.0
	striking = -1.0
	red = false
	_lights = 0
	_reload = 1.3
	plant()
	act(opening)
	unbalance(1.6 if perfect else 0.6, true)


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


## Somebody is past him before he can turn.
func lose_sight(seconds: float) -> void:
	striking = -1.0
	red = false
	busy = maxf(busy, seconds)
	_reload = maxf(_reload, seconds + 0.3)
	seen = false
	known_at = game.state.elapsed - 2.5
	passed = game.state.elapsed + seconds + 0.5
	halt()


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
	_swing_span = 0.0
	_sidestepping = false
	runner = false
	striking = -1.0
	party = {}
	if climbing: game.watch.climbs.fell(rungs)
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
		"ranged": ranged, "captain": captain, "ward": ward, "reserve": duty.kind == "reserve" or duty.has("extra"), "passed": _passed})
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
	if not up(): return
	known = data.known
	known_at = data.known_at
	meter = data.meter
	mind = Mind.CALM
	if data.mind != Mind.CALM: turn_to(data.mind)
	_left = data.left
	runner = data.runner
