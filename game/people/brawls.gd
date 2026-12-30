extends RefCounted
## One street dispute at a time. A drinking party takes its friends' side,
## never everybody who happens to be standing within striking distance.

const CHALLENGE := 2.65
const WALK_AWAY := 13.0
const DRINK := 1
const ASSAULT := 3
var game: Node3D
var fighters: Array[Node3D] = []
var marked: Node3D
var _provoked := false
var _charged := false
var _armed := false
var _chain_until := -1.0
var _out_of_reach := 0.0
var _company := 0
var _groups: Array[Dictionary] = []
var _street_tick := 0.0
var _next_party := 0.0
var warning: Node3D
var _linger := 0.0


func _init(of: Node3D) -> void:
	game = of


## Let the combo expire before the next queued punch can pick a passive guard.
func active_chain() -> bool:
	return not fighters.is_empty() or game.state.elapsed < _chain_until


func available(who: Variant) -> bool:
	return is_instance_valid(who) and who.visible and who.up() and not who.is_queued_for_deletion() and not who.held_by and not who.climbing and not is_instance_valid(who.steed)


func _close(who: Node3D, reach: float) -> bool:
	var p: Node3D = game.player
	return available(who) and p.global_position.distance_to(who.global_position) <= reach and game.fight._reachable(who)


## During a walk the person beside you isn't a tutorial target.
## Keep deliberate challenges available even when the hint is quiet.
func prompt_nearby() -> bool:
	if not fighters.is_empty() or game.fight.in_exchange(): return false
	var p: Node3D = game.player
	for who: Node3D in game.around(p.global_position, CHALLENGE):
		if not (who.is_in_group("townsfolk") or who.is_in_group("figures") or who.is_in_group("watch")): continue
		if who.is_in_group("figures") and game.scenes.along.has(who.row.id): continue
		if not available(who) or game.fight.hostile(who): continue
		var line: Vector3 = who.global_position - p.global_position
		if p.forward().angle_to(line * Vector3(1,0,1)) < .72 and _close(who,CHALLENGE): return true
	return false


## Pick a standing, non-hostile person directly in front of the player for a
## direct punch or slash, excluding walking companions and Act I intro visitors.
func direct_target(reach := CHALLENGE) -> Node3D:
	if game.sparring or game.yard.live() or not game.fight.drill.is_empty(): return null
	var p: Node3D = game.player
	var least := INF
	var candidate: Node3D
	for who: Node3D in game.around(p.global_position, reach):
		if not (who.is_in_group("townsfolk") or who.is_in_group("figures") or who.is_in_group("watch") or who in game.riding.folk): continue
		if who.is_in_group("figures") and game.scenes.along.has(who.row.id): continue
		if game.ford.visitor(who): continue
		if not _close(who, reach): continue
		var flat: Vector3 = (who.global_position - p.global_position) * Vector3(1, 0, 1)
		var dist: float = flat.length()
		var angle: float = 0.0 if dist < 0.001 else p.forward().angle_to(flat)
		if angle >= 0.72: continue
		var score: float = dist + angle * 2.4
		if score < least:
			candidate = who
			least = score
	if not candidate or game.fight.hostile(candidate): return null
	return candidate


## Pick only on a deliberate guard press, with the camera facing the person.
## No ambient pedestrian becomes a valid follow-up, even with a full combo.
func select() -> bool:
	var p: Node3D = game.player
	if game.sparring or p.wields != "" or not fighters.is_empty() or game.fight.in_exchange() or game.fight._wait > 0.0: return false
	var least := INF
	var candidate: Node3D
	for who: Node3D in game.around(p.global_position, CHALLENGE):
		if not (who.is_in_group("townsfolk") or who.is_in_group("figures") or who.is_in_group("watch")): continue
		if not _close(who, CHALLENGE): continue
		var line: Vector3 = who.global_position - p.global_position
		var angle: float = p.forward().angle_to(line * Vector3(1, 0, 1))
		if angle > 0.72: continue
		var score := line.length() + angle * 2.4
		if score < least:
			candidate = who
			least = score
	if not candidate or game.fight.hostile(candidate): return false
	marked = candidate
	return true


func _company_of(who: Node3D) -> Array[Node3D]:
	var group: Array[Node3D] = [who]
	if who.drinking:
		for mate: Node3D in game.crowd.people:
			if mate != who and mate.drinking == who.drinking and mate.mood == mate.Mood.DRINK and _close(mate, 10.0):
				group.append(mate)
	return group


func _fine(who: Node3D) -> int:
	return mini(int(game.state.bag.get("coin", 0)), DRINK if who.drinking else ASSAULT)


func _loses_trust(who: Node3D, ward: String) -> bool:
	return not who.drinking and game.state.trust.get(ward, -3) > -3


func preview() -> String:
	var number := _company_of(marked).size()
	var opponent: String = "%d drunk townsmen" % number if number > 1 else marked.title
	var fine := _fine(marked)
	var cost := "%d coin%s" % [fine, "" if fine == 1 else "s"]
	if _loses_trust(marked, game.world.district(marked.global_position)): cost += " and 1 local trust"
	return "Fight %s  ·  %s" % [opponent, cost]


func challenge(heavy: bool) -> bool:
	if not is_instance_valid(marked): return false
	var who := marked
	marked = null
	if not fighters.is_empty() or not _close(who, CHALLENGE) or not game.fight.able() or game.in_hand() != "" or game.fight.in_exchange(): return true
	start(who, true)
	game.fight.open_street(who, heavy)
	return true


func start(who: Node3D, provoked: bool) -> void:
	marked = null
	warning = null
	_linger = 0.0
	_out_of_reach = 0.0
	_provoked = provoked
	_charged = false
	_armed = false
	for mate: Node3D in _company_of(who): _join(mate)
	if not provoked and not game.sparring:
		game.say(who, "I told you to move!", 12.0)
		game.note("They started it. Use your fists or walk away.")


func _join(who: Node3D) -> void:
	if fighters.is_empty(): _out_of_reach = 0.0
	if who.is_in_group("townsfolk"):
		who.site = {}
		who.stall = {}
		who.mood = who.Mood.BRAWL
	if game.player.person._flow: who.person.prepare_combat()
	who.join_brawl(0.25 + fighters.size() * 0.45)
	fighters.append(who)


## A warning, a miss or simply holding C never costs anything. A party
## incurs one charge, even if the player knocks out every member.
func contact(who: Node3D, sharp: bool) -> void:
	if who.has_meta("partner"): return
	_chain_until = game.state.elapsed + game.fight.COOLS
	if game.sparring: return
	if sharp and not _armed:
		_armed = true
		game.watch.witnessed(who, false, "knife")
		game.note("You drew blood. Witnesses can report an armed assault.")
	if _charged or not _provoked or _armed: return
	_charged = true
	var cheap: bool = who.drinking != 0
	var fine := _fine(who)
	game.state.give("coin", -fine)
	var ward: String = game.world.district(who.global_position)
	var distrust := _loses_trust(who, ward)
	if distrust: game.state.shift_trust(ward, -1)
	var words := "Street brawl" if cheap else "You started a fight"
	if fine: words += "  ·  −%d coin%s" % [fine, "" if fine == 1 else "s"]
	if distrust: words += "  ·  −1 trust in " + ward
	game.note(words)
	if not cheap: game.watch.street_assault(who)


func release(who: Variant) -> void:
	fighters.erase(who)
	if not is_instance_valid(who): return
	who.leave_brawl()
	if who in game.riding.folk:
		who.mood = who.Mood.OUT
	elif who.is_in_group("townsfolk"):
		who.mood = who.Mood.HOME
		who.drinking = 0
		if who.up() and not who.held_by: who.leave()
	elif who.up() and not who.with_me and not who.gone_away:
		who.stop = {}
		who.keep_hours(false)


## Friends yield so a brawl cannot block a quest. A stablekeeper has a
## separate wake-up routine which reports a horse theft, so also yields.
func knocked(who: Node3D, push: Vector3) -> void:
	contact(who, false)
	if game.friendly(who) or who in game.riding.folk:
		release(who)
		who.act("hit")
		game.say(who, "Enough. We're done.", 12.0)
		return
	if _armed: game.watch.witnessed(who, false, "hand")
	who.go_down(false, push)
	game.scenes.fell(who, false)
	game.state.tally.knocked += 1
	var body: Dictionary = game.bodies.row_of(who)
	if not _armed:
		body.found = true  # An acknowledged fistfight isn't a murder scene.
		body.wakes = game.state.elapsed + 32.0
	release(who)


func reset() -> void:
	stop()
	_groups.clear()
	_next_party = 0.0
	_chain_until = -1.0


func stop() -> void:
	marked = null
	warning = null
	_linger = 0.0
	for who: Variant in fighters.duplicate(): release(who)


func tick(dt: float) -> void:
	var p: Node3D = game.player
	if is_instance_valid(marked) and (not _close(marked, CHALLENGE) or game.in_hand() != "" or game.fight.in_exchange()): marked = null
	if not fighters.is_empty():
		if p.gone or p.hidden or game.riding.on or p.doing in ["hide", "ride"]:
			stop()
			return
		var in_reach := false
		for who: Variant in fighters.duplicate():
			if fighters.is_empty(): break
			if not available(who) or who.global_position.distance_to(p.global_position) > WALK_AWAY:
				release(who)
				continue
			if _close(who, 5.0): in_reach = true
			who.box(dt)
			if who.striking >= 0.0: game.watch.swinging = true
		_out_of_reach = 0.0 if in_reach else _out_of_reach + dt
		# A street fight ends if the player walks away. In a training ring
		# the next pair may still be running in when this timer elapses.
		if not game.ring and _out_of_reach > 3.5: stop()
	_street_tick -= dt
	if _street_tick <= 0.0:
		_street_tick = 0.4
		_street()


## Leave the same door, pause at the same stalls and wait for stragglers.
## The party belongs to the crowd, including when someone reports a crime.
func party(at: Vector3, to: Vector3, count: int) -> Array[Node3D]:
	_company += 1
	var people: Array[Node3D] = []
	for i in count:
		var where := _place(at, to, i)
		var who: Node3D = game.crowd.add("townsman", where)
		who.add_to_group("townsfolk")
		who.title = "a drunk townsman"
		who.drinking = _company
		who.home = at
		who.mood = who.Mood.DRINK
		who.go(_place(to, at, i), 1.12)
		people.append(who)
	if not game.sparring: _groups.append({"people": people, "from": at, "to": to, "wait": 3.2, "until": game.state.elapsed + 125.0})
	return people


func _place(at: Vector3, to: Vector3, i: int) -> Vector3:
	var way := (to - at).normalized()
	return game.ways.nearest(at + Vector3.UP.cross(way) * (0.72 if i % 2 else -0.72) + way * (1.45 * (i / 2)))


func _street() -> void:
	if game.sparring: return
	var p: Node3D = game.player
	var open: bool = game.state.hour >= 16.0 and game.state.hour < 22.0 and not game.crowd.shut
	var free: bool = (open and game.page == "" and not p.hidden and not game.riding.on
			and game.fight.able() and game.watch.calm() and fighters.is_empty()
			and game.encounters.now.is_empty() and game.scenes.along.is_empty())
	var near: Node3D
	for gi in range(_groups.size() - 1, -1, -1):
		var group: Dictionary = _groups[gi]
		var walking := false
		var alive := 0
		# A pedestrian may have gone home since the last street tick.
		for who: Variant in group.people:
			if not available(who) or who.mood != who.Mood.DRINK: continue
			if not open or who.away > 85.0 or game.state.elapsed >= group.until:
				who.drinking = 0
				who.leave()
				continue
			alive += 1
			walking = walking or who.walking()
			if free and _close(who, 2.85) and (not near or who.away < near.away): near = who
		if not alive:
			_groups.remove_at(gi)
			continue
		if walking or (near and near in group.people): continue
		group.wait -= 0.4
		if group.wait > 0.0: continue
		group.wait = 3.2
		var dest: Vector3 = group.from
		group.from = group.to
		group.to = dest
		for i in group.people.size():
			var who: Variant = group.people[i]
			if available(who) and who.mood == who.Mood.DRINK:
				who.pose("idle")
				who.face(null)
				who.go(_place(dest, group.from, i), 1.12)
	if not near:
		warning = null
		_linger = 0.0
	elif not is_instance_valid(warning):
		warning = near
		_linger = 0.0
		game.say(near, "You looking for trouble? Keep walking." if _company_of(near).size() > 1 else "Out of my way. I won’t ask twice.", 10.0)
		for mate: Node3D in _company_of(near):
			mate.halt()
			mate.face(p.global_position)
		near.act("point")
	elif _close(warning, 3.4) and warning.mood == warning.Mood.DRINK:
		_linger += 0.4
		if _linger >= 2.4: start(warning, false)
	else: warning = null
	if free and _groups.is_empty() and game.state.elapsed >= _next_party:
		_next_party = game.state.elapsed + 6.0
		_find_street(p)


func _find_street(p: Node3D) -> void:
	var crowd: Node3D = game.crowd
	var count := [3, 1, 4, 1][_company % 4] as int
	for field: Dictionary in crowd.fields:
		if field.what not in ["market", "walk"]: continue
		var box: Array = field.box
		var end: Vector3 = crowd.on_street(clampf(p.global_position.x, box[0], box[2]), clampf(p.global_position.z, box[1], box[3]))
		if end.distance_to(p.global_position) > 18.0: continue
		for i in 8:
			var at: Vector3 = game.ways.nearest(end + Vector3.FORWARD.rotated(Vector3.UP, i * PI / 4.0) * 17.0)
			if at.distance_to(p.global_position) < 14.0 or absf(at.y - end.y) > 1.5: continue
			if game.view.is_position_in_frustum(at + Vector3.UP) and crowd.in_view(at): continue
			if game.zones.at(at, game.state.hour).rank > 0 or game.zones.at(end, game.state.hour).rank > 0: continue
			var path: PackedVector3Array = game.ways.find(at, end)
			if path.size() < 2 or path[-1].distance_to(end) > 1.5: continue
			if not crowd.room_for_party(count): return
			party(at, end, count)
			_next_party = game.state.elapsed + 55.0
			return
