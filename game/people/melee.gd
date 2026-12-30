extends "res://game/people/walker.gd"
## Shared footwork, attack turns and contact clock. The watch owns pursuit
## and alarms. Street fighters use the same openings without joining it.

const Book := preload("res://people/v25/repertoire.gd")
const Fight := preload("res://game/player/fight.gd")
const Encircle := preload("res://game/people/encircle.gd")
const WIDE_FORMS := {"hook": true, "short_hook": true, "sickle": true, "sweep_low": true, "cut": true, "cleave": true, "shaft": true}
const BLADE_REACH := 2.2
const HAND_STEP := 1.972
const STEP_IN := 0.55
const RUN_GAP := 1.85
const MIXED_GAP := 0.62
const WINDUP := 0.8
const DRAW := 1.15
## The part of a blow in which it can be turned aside.
const PARRY := 0.6
## Blows he stands before he goes down, as harm, and a captain's.
const GRIT := 100.0
var _ring: Encircle = null
var _lights := 0
## Recovery after taking a hit. A second, already telegraphed weapon can
## still land. In a group the next approach can start sooner after a miss.
const APART := 0.7
const FLAT := Vector3(1, 0, 1)
const CROSS_ANGLE := 0.40 # cosine of the minimum angle between two live attacks
var meter := 0.0
var known_at := -999.0
var seen := false
var ranged := false
var captain := false
## A master of the inner court. He is a captain in all else, and better with a sword.
var master := false
var runner := false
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
var hurt_at := -99.0
var grab_after := -99.0
## More than others can take: whoever a mission ends with. See scenes.gd. Half
## beaten, he pulls himself together once and calls for the others.
var tough := 0.0
var rallied := false
var _flank_until := 0.0
var _flank_side := 0.0
var _swing_span := 0.0
var _committed := Vector3.ZERO
var _miss_left := 0.0
var _advance := 0.0
var think_time := 0.0
var _reload := 0.0
var _swing_clip := ""
var _attack_form := ""
var _ideal_gap := 0.
var _release_in := 0.
var _load_until := 0.
var _turns := 0
var _bare := true
var _braced_at := -9.0
var _peel_until := -9.0


## A crossbowman can also strike at close range. His weapon type alone
## cannot tell the prompts or counter logic which attack is coming.
func using_bow() -> bool:
	return ranged and _swing_span <= 0.0


func tell_length() -> float:
	if using_bow(): return DRAW
	return _swing_span if _swing_span > 0.0 else WINDUP


## Blinded and deaf for a while.
func stun(seconds: float) -> void:
	if not up(): return
	halt()
	striking = -1.0
	meter = 0.0
	staggered = maxf(staggered, seconds)
	act("hit")


func drive(direction: Vector3, speed: float) -> void:
	if held_by or climbing or is_instance_valid(steed) or direction.is_zero_approx(): return
	plant()
	_track = global_position
	_aside = Vector3.ZERO
	_drop = 0.0
	_shove = Vector3.ZERO
	_flight = Knockback.new(direction, speed, _track.y)
	busy = maxf(busy, speed / Knockback.DRAG)


func can_brace() -> bool:
	if using_bow() or striking >= 0.0 or _miss_left > 0.0 or busy > 0.0 or staggered > 0.0: return false
	if held_by or climbing or runner or is_instance_valid(steed) or game.fight.approaching(self): return false
	# Don't delay the fighter who can take the next turn.
	return _reload > 0.32 and game.state.elapsed - _braced_at > 1.35


func brace(at: Vector3) -> void:
	_braced_at = game.state.elapsed
	plant()
	var away_from_hit := ((global_position - at) * FLAT).normalized()
	face(at)
	person.act("brace")
	busy = 0.23
	# Catch the weight on the back foot, with room to step away.
	var to := global_position + away_from_hit * 0.34
	if not game.clear(eye(), eye() + away_from_hit * 0.65): return
	if game.ray(to + Vector3.UP * 0.28, to - Vector3.UP * 0.30, 1).is_empty(): return
	for g: Node3D in game.around(to, 0.79):
		if g != self and g.up(): return
	if to.distance_squared_to(game.player.global_position) > 0.7225: _shove = away_from_hit * 1.92


## Keep a clear approach for the next attacker. When two fighters are
## already in position the others work around the outside, facing in.
func _circle() -> bool:
	if busy > 0.0 or climbing or is_instance_valid(steed): return false
	if person._flow:
		if _ring == null: _ring = Encircle.new()
		if _ring.place(self): return true
		# Nobody is beside him to make room for. A master still will not stand
		# square to a blade while he gets his breath: he walks round it.
		if not master or _reload <= 0.42: return false
	var p: Vector3 = game.player.global_position
	var from: Vector3 = global_position
	var radial := Vector3(from.x - p.x, 0.0, from.z - p.z)
	var r_l2: float = radial.x * radial.x + radial.z * radial.z
	var r_dir: Vector3 = radial / sqrt(r_l2) if r_l2 >= 0.04 else (-forward() * FLAT).normalized()
	var side: Vector3 = r_dir.cross(Vector3.UP)
	var room := 0.0
	var others := 0
	var ahead := 0
	var fight: Node = game.fight
	for other: Node3D in game.around(p, 4.0):
		if other == self or not fight.after(other) or other.using_bow(): continue
		var o_pos: Vector3 = other.global_position
		if absf(o_pos.y - p.y) > 1.2: continue
		var ox: float = o_pos.x - p.x
		var oz: float = o_pos.z - p.z
		var o_len: float = sqrt(ox * ox + oz * oz)
		if o_len > 1e-6:
			room -= ((ox * side.x + oz * side.z) / o_len) / maxf(0.45, from.distance_to(o_pos))
		others += 1
		if other.staggered > 0.0 or other._sidestepping: continue
		if other.striking >= 0.0 or fight.approaching(other):
			ahead += 1
		elif other._reload < 0.35 and other.away <= away and (other.away < away or other.id < id):
			ahead += 1
	if others == 0 and not master: return false
	# Don't send the only available attacker away from an open lane.
	var now: float = game.state.elapsed
	var leaving: bool = now < _peel_until
	var closing: bool = ahead < 2 and _reload <= 0.35 and not leaving
	if away > (1.35 if _bare else BLADE_REACH) and closing: return false
	if _flank_side == 0.0 or absf(room) > 0.48:
		_flank_side = signf(room) if absf(room) > 0.04 else (1.0 if id % 2 == 0 else -1.0)
	var across: float = 0.46 if closing else (0.91 if leaving else 0.76)
	var radius: float = (2.60 if _bare else 3.05) if leaving else ((1.53 if _bare else 1.92) if closing else (2.56 if ahead < 2 else 2.94))
	for si: int in 2:
		var sign_: float = _flank_side if si == 0 else -_flank_side
		# The second fighter steps across the opening, still within reach.
		# Recovering fighters peel off to leave space for the next entry.
		# A spent attacker peels diagonally out of reach. The next one
		# creeps up with a shorter step, leaving the striking lane open.
		var axis: Vector3 = (r_dir + side * sign_ * across).normalized()
		var to: Vector3 = p + axis * radius
		if not game.clear(from + Vector3.UP, to + Vector3.UP): continue
		if not game.clear(p + Vector3.UP, to + Vector3.UP): continue
		var floor_hit: Dictionary = game.ray(to + Vector3.UP * 0.55, to - Vector3.UP * 0.5, 1)
		if floor_hit.is_empty(): continue
		to.y = floor_hit.position.y
		var mid: Vector3 = from.lerp(to, 0.5)
		if game.ray(mid + Vector3.UP * 0.55, mid - Vector3.UP * 0.5, 1).is_empty(): continue
		# Don't sidestep into a neighbour, or through the player.
		var blocked := false
		for g: Node3D in game.around(mid, 3.5):
			if g == self or not g.up(): continue
			var g_pos: Vector3 = g.global_position
			if g_pos.distance_squared_to(to) < 1.0:
				blocked = true
				break
			var nearest: Vector3 = Geometry3D.get_closest_point_to_segment(g_pos, from, to)
			if nearest != from and nearest.distance_squared_to(g_pos) < 0.3721:
				blocked = true
				break
			if g._sidestepping and g.walking() and g.bound_for().distance_squared_to(to) < 0.9025:
				blocked = true
				break
		if blocked: continue
		halt()
		pose("idle" if _bare else "ready")
		_sidestepping = true
		_flank_side = sign_
		_flank_until = now + (0.36 if closing else 0.72)
		pace = 2.65 if leaving else (1.78 if closing else 2.15)
		if master: pace += 0.6
		_speed = minf(_speed, pace)
		take_way(PackedVector3Array([from, to]))
		return true
	return false


## Yield to an open flank, not just to whoever happens to think first.
## Never reserve a turn for somebody behind a wall or stuck in recovery.
func _ready_across(axis: Vector3, p: Vector3) -> bool:
	if not seen or busy > 0.0 or _reload > 0.0 or staggered > 0.0 or runner or held_by or climbing: return false
	if game.state.elapsed < passed - 0.5 or game.fight.approaching(self): return false
	var line: Vector3 = global_position - p
	var max_r: float = (HAND_STEP if person._flow else 1.35) if _bare else BLADE_REACH
	if line.length_squared() > max_r * max_r: return false
	var fl2: float = line.x * line.x + line.z * line.z
	if fl2 > 1e-12 and (line.x * axis.x + line.z * axis.z) >= CROSS_ANGLE * sqrt(fl2): return false
	return game.clear(eye(), game.player.chest())


func _my_turn() -> bool:
	var p_node: Node3D = game.player
	if p_node.person._flow: person.prepare_combat()
	var p: Vector3 = p_node.global_position
	var my_pos: Vector3 = global_position
	var watch: Node3D = game.watch
	var now: float = game.state.elapsed
	# Reserve one turn across the whole fight, even if the player travels
	# beyond the original attacker's neighbourhood during the wind-up.
	# A second, staggered weapon is specific to the hardest campaign.
	# In the ring everyone follows a single shared attack reservation.
	var hard: bool = not game.sparring and not _bare and int(game.level().crowd) >= 2
	if not hard and now < watch.melee_until: return false
	if now - watch.blow_at < APART or not game.clear(eye(), p_node.chest()): return false
	var axis := Vector3(my_pos.x - p.x, 0.0, my_pos.z - p.z).normalized()
	var fight: Node = game.fight
	if person._flow:
		# Leave the active fighter a clear lane as the ring closes. Nobody
		# can wind up behind another body or during an unresolved throw.
		var f_form: String = fight.form
		if (f_form == "reap" or f_form == "hip_throw" or f_form == "leg_turn") and (fight.striking() or fight._swung < .201): return false
		var my_limit: float = my_pos.distance_to(p) - .09
		for g: Node3D in game.around(my_pos, 3.3):
			if g == self or not g.up() or g.held_by: continue
			var g_pos: Vector3 = g.global_position
			var ox: float = g_pos.x - p.x
			var oz: float = g_pos.z - p.z
			var along: float = ox * axis.x + oz * axis.z
			if along > .11 and along < my_limit:
				var sx: float = ox - axis.x * along
				var sz: float = oz - axis.z * along
				if sx * sx + sz * sz < .174724:
					return false
	var live: Node3D
	var company := false
	var fresh_side := false
	for g: Node3D in game.around(p, 5.5):
		if g == self or not fight.after(g) or g.using_bow(): continue
		var g_pos: Vector3 = g.global_position
		if absf(g_pos.y - p.y) > 1.3: continue
		if g.striking >= 0.0:
			# No third weapon, and no thrust through another attacker's back.
			if live: return false
			var gx: float = g_pos.x - p.x
			var gz: float = g_pos.z - p.z
			var gl2: float = gx * gx + gz * gz
			if gl2 > 1e-12 and (axis.x * gx + axis.z * gz) > CROSS_ANGLE * sqrt(gl2): return false
			live = g
		elif not fresh_side and g._ready_across(watch.attack_axis, p):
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
	var normals := 1 if master or captain and watch.attack_run % 3 != 1 else 2
	var power: bool = press and recent and watch.since_red >= normals
	if person._flow and press:
		# In the practice ring a long throw or crossing should not reset
		# the number of ordinary attacks since the last red attack.
		power = watch.since_red >= (1 if master else 2)
	if live:
		if not press or not hard or live._bare: return false
		# Time by predicted contact, including faster rallied weapons.
		# A pair of ordinary thrusts can be swept aside together. Mixed
		# attacks have separate response windows on the same button.
		var span := _windup(power)
		var separation := 0.31
		if live.red or power: separation = MIXED_GAP
		if span - live.striking < separation: return false
	elif not press:
		# Alone he does not wait for others to open the way, but there is
		# always a stroke that can be turned between two that cannot.
		if master: power = watch.since_red >= 1 and randf() < 0.55
		else: power = randf() < (0.4 if captain else (0.14 if game.fight.flow >= 4 else 0.0))
	red = power and not game.view.is_position_behind(eye())
	return true


func _windup(power: bool) -> float:
	if _bare: return 1.15 if power else 0.91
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


func _begin_blow(distance: float) -> void:
	plant()
	var watch: Node3D = game.watch
	if game.state.elapsed - watch.attack_at >= RUN_GAP and not person._flow:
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
	_advance = STEP_IN if not _bare and distance > BLADE_REACH else 0.0
	_swing_clip = "cut" if captain else "thrust"
	if _bare:
		_swing_clip = "smash" if red else ("cross" if (id + watch.attack_run) % 2 else "hook")
	_attack_form = _swing_clip
	_ideal_gap = 0.
	if person._flow:
		_turns += 1
		if _bare:
			var drunk:bool=not game.sparring and get("drinking")!=null and get("drinking")!=0
			var turn:int=watch.attack_run+_turns-1
			var move:=Book.drunken(person._flow.style,turn,red) if drunk else Book.threat(person._flow.style,turn,red)
			if move[1]==person._flow.last_form:
				move=Book.drunken(person._flow.style,turn+1,red) if drunk else Book.threat(person._flow.style,turn+1,red)
			_swing_clip = move[0]
			_attack_form = move[1]
		else:
			_attack_form = Book.armed(_swing_clip, person._prop, distance, red)
		person._flow.pending_form = _attack_form
		_ideal_gap = Book.spacing(_attack_form, person, game.player.person)
		if _attack_form == "thrust" and person._prop == "spear": _ideal_gap = 2.071
		_advance = clampf(distance - _ideal_gap, .0, 1.205 if _bare else STEP_IN)
		# The tell takes most of the time. Use the last short interval
		# for a crisp release regardless of which difficulty is active.
		_release_in = clampf(Book.BEATS[_attack_form][0] * .631, .121, .221)
		_load_until = .594 if red else .45
		if _attack_form == "jab" or _attack_form == "backfist": _load_until = .361
		elif _attack_form == "sickle" or _attack_form == "axe_kick": _load_until = .643
		elif _attack_form == "kick": _load_until = .541
	act(_swing_clip)
	if person._flow:
		var feel:Array=Book.EFFECT.get(_attack_form, Fight.FEEL[_swing_clip])
		person._flow.threat = true
		person._flow.accent = red
		person._flow.travel = _advance
		person._flow.meet(game.player.person, feel[2], feel[0])
	person.strike_frame(_swing_clip, 0.0)
	if red: game.cues.play("shout", eye())


## Per physics step, independent of the staggered sight and navigation ticks.
## Aim during the tell. The weapon cannot follow someone who slips past
## once the arm starts its final extension.
func advance_blow(dt: float) -> void:
	if _miss_left > 0.0:
		_miss_left = maxf(0.0, _miss_left - dt)
		if not game.fight.after(self) or held_by or staggered > 0.0 or game.player.gone:
			_miss_left = 0.0
			person.interrupt_strike()
			return
		_extend(_miss_left)
		return
	if _swing_span <= 0.0: return
	var p: Node3D = game.player
	if striking < 0.0 or not game.fight.after(self) or held_by or staggered > 0.0 or p.gone:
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
	_reload = randf_range(1.1, 1.9) * (0.65 if rallied else 1.0) * (0.75 if master else 1.0)
	_peel_until = game.state.elapsed + 0.88
	var delta: Vector3 = p.global_position - global_position
	var reach: float = (_ideal_gap + (.203 if _bare else .315)) if person._flow else (1.62 if _bare else BLADE_REACH + 0.5)
	var flat_l2: float = delta.x * delta.x + delta.z * delta.z
	if absf(delta.y) < 1.6 and flat_l2 < reach * reach:
		var flat := Vector3(delta.x, 0.0, delta.z)
		var flat_len: float = sqrt(flat_l2)
		var on_line: bool = (_committed.dot(flat) > (0.45 if captain else 0.77) * flat_len) if flat_len > 1e-6 else false
		if on_line and person._flow:
			# The final extension along the committed line cannot home in on
			# a target that has already stepped completely to the side.
			var width: float = .625 if WIDE_FORMS.has(_attack_form) else .436
			if flat.slide(_committed).length_squared() > width * width: on_line = false
		if on_line and game.clear(eye(), p.chest()):
			var harm: float = (17.0 if red else 10.0) if _bare else (38.0 if red else 26.0)
			var zone: String = person._flow.last_zone if person._flow and p.person._flow else ""
			if has_meta("partner"):
				game.yard.received(self)
				red = false
				return
			if p.struck_at(harm, global_position, red, _bare, zone):
				game.watch.blow_at = game.state.elapsed
				if person._flow:
					var contact: Vector3 = person._flow.contact(person._flow.last_limb)
					var power: float = 1.7 if red else 1.03
					if game.fight.absorbed:
						game.hit_pulse(.73)
						game.cues.grip(contact)
						person._flow.landed(_committed, .49)
						game.view.jolt(.063)
					else:
						var stagger: String = "buckle" if red else ("fold" if person._flow.last_zone == "body" else ("reel_right" if person._flow.last_zone == "side" else "flinch"))
						if p.person._flow and p.able() and not p.gone: p.person.act(stagger)
						person._flow.landed(_committed, power)
						game.hit_pulse(power)
						game.cues.strike(_attack_form, contact, power, not _bare and _attack_form != "shaft" and _attack_form != "guard_palm", false)
						game.fx.impact_at(contact, _committed, power)
	red = false


## Travel only as the front shoe lifts. Recheck the moving lane and
## floor. Losing the opening costs the step, even if the weapon misses.
func _step_in(was: float, left: float) -> void:
	var start: float = _swing_span * 0.67
	var end: float = _release_in if person._flow else .13
	var amount: float = smoothstep(end, start, was) - smoothstep(end, start, left)
	if amount <= 0.0: return
	var my_pos: Vector3 = global_position
	var p_pos: Vector3 = game.player.global_position
	var fwd: Vector3 = forward()
	var delta: Vector3 = fwd * (_advance * amount)
	if person._flow:
		var line := Vector3(p_pos.x - my_pos.x, 0.0, p_pos.z - my_pos.z)
		var line_len: float = sqrt(line.x * line.x + line.z * line.z)
		if line_len > 1e-6:
			delta = (line / line_len) * minf(_advance * amount, maxf(.0, line_len - _ideal_gap))
		else:
			delta = Vector3.ZERO
	var to: Vector3 = my_pos + delta
	var clearance: float = _ideal_gap - .025 if person._flow else 1.42
	if to.distance_squared_to(p_pos) < clearance * clearance:
		_advance = 0.0
		return
	var floor_hit: Dictionary = game.ray(to + Vector3.UP * 0.32, to - Vector3.UP * 0.36, 1)
	var blocked: bool = floor_hit.is_empty() or not game.clear(eye(), eye() + fwd * 0.4)
	if not blocked:
		for other: Node3D in game.around(to, 0.67):
			if other != self and other.up():
				blocked = true
				break
	if blocked:
		_advance = 0.0
		return
	_track += delta
	if person._flow:
		_track.y = floor_hit.position.y
		_drop = 0.0
	to.y = floor_hit.position.y
	global_position = to


## A perfect slip disarms the hit immediately. The arm still travels
## along its old line and releases into the ordinary recovery animation.
func slipped(reply: float) -> void:
	if _swing_span > 0.0:
		_miss_left = striking
		if _committed == Vector3.ZERO:
			_commit_blow()
		_swing_span = 0.0
	striking = -1.0
	red = false
	_reload = reply
	unbalance(0.45)


func _commit_blow() -> void:
	_committed = forward()
	face(global_position+_committed)
	if person._flow:
		person._flow.commit_line()
		game.cues.wind_up(_attack_form, global_position)
	else: game.cues.play("swing" if captain or _bare else "spear",global_position)


func _extend(left: float) -> void:
	var release := _release_in if person._flow else (0.23 if captain else 0.18)
	var chamber := _load_until if person._flow else (0.58 if captain else 0.51)
	var phase: float
	if left > release and _committed == Vector3.ZERO:
		face(game.player.global_position)
		phase = chamber * (1.0 - (left - release) / (_swing_span - release))
		if person._flow:
			phase = chamber * smoothstep(.0, .926, phase / chamber)
	else:
		if _committed == Vector3.ZERO:
			_commit_blow()
		phase = lerpf(chamber, 1.0, maxf(0.0, 1.0 - left / release))
	person.strike_frame(_swing_clip, phase)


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
