extends Node3D
## The watch as a body of men: who stands where, what noise reaches whom, who
## runs for the drum, what the drum brings, and how it all dies down.

const Doors := preload("res://game/doors.gd")
const Guard := preload("res://game/watch/guard.gd")
const Senses := preload("res://game/watch/senses.gd")
const Climbs := preload("res://game/watch/climbs.gd")
const Hunt := preload("res://game/watch/hunt.gd")

const WARD_ALARM := 100.0
const CITY_ALARM := 260.0
const RESERVES := 10
## Hours for which a ward stays on its guard after a drum, a body and a shot,
## and the most that can add up.
const WARY := {"drum": 14.0, "body": 10.0, "shot": 6.0}
const MOST_WARY := 60.0
## What the watch does to a man it has beaten to the ground.
const KNOWN_DAYS := 1.0
const CONFISCATED := ["rounds", "pistol", "thunder", "cracker", "flash", "smoke", "spear", "sword", "crossbow", "bolt"]
## A gun in the chest, beside `pistol`, which is its rounds.
const GUN_IN_CHEST := {"rifle": "rifle", "pistol": "sidearm"}

## Of the places to stand that a kind of building offers, one in how many is
## manned. What is not named here is not.
const POSTS := {"hall_throne": 1, "hall_yamen": 2, "palace_side": 2, "pagoda": 1, "lookout": 2, "city_bastion": 5, "city_corner": 4}

var game: Node3D
var guards: Array[Node3D] = []
## Seconds of alarm left in each ward, and in the whole city.
var wards := {}
var city := 0.0
## Things out of place: {at, kind, seen, undo}.
var oddities: Array[Dictionary] = []
var barracks := Vector3.ZERO
var calls: Dictionary
## The surest eye on the player now, and everyone who has begun to look.
var watchers: Array[Node3D] = []

var climbs: RefCounted
var hunt: RefCounted
## Hours of wariness left in each ward. Waiting it out takes that long.
var unrest := {}
## How far the last footstep of the player carried, and when it fell.
var step_loud := 0.0
var step_at := -9.0
## When a blow last fell on the player.
var blow_at := -9.0
## A short memory of the last approach, even if it was interrupted.
## This belongs to the encounter, never to a saved guard or a global timer.
var attack_axis := Vector3.ZERO
var attack_at := -9.0
## Reserved through the end of a melee swing, including an interrupted one.
var melee_until := -9.0
var swinging := false
var attack_run := 0
var since_red := 0
## The worst that anybody has told of him or seen: stars, until when, and what it was.
var crime := {"stars": 0, "until": -1.0, "words": ""}
## Who can see the player now: {guards, people}. Counted a few times a second.
var eyes := {"guards": 0, "people": 0}
## Stands in for game.legend in tests.
var told: RefCounted

var _drums: Array = []
var _spots: Array = []
var _offered := {}
var _ward_middle := {}
var _next_id := 1000
var _martial_at := -1
var _rng := RandomNumberGenerator.new()
var _heard: Array = []
var _spoke := {}
var _turn := 0
## Rounds and posts on ground that is still sealed.
var _behind: Array = []
var _runner_wait := {}


func setup(of: Node3D) -> void:
	game = of
	var yard: Array = game.world.site.barracks
	barracks = Vector3(yard[0], yard[1], yard[2])
	_rng.seed = 77
	climbs = Climbs.new(game)
	hunt = Hunt.new(game)
	calls = game.story.read("calls")
	_drums = game.marks.of("drum").filter(func(d: Dictionary) -> bool: return not game.state.know("cut." + str(d.at)))
	for kind in ["hide", "chest", "hideout", "well"]:
		for m: Dictionary in game.marks.of(kind):
			if game.over(m.at) < 2.0: _spots.append({"at": m.at, "kind": kind, "looked": -999.0})
	for d: Dictionary in game.world.plan.districts: _ward_middle[d.name] = Vector3((d.box[0] + d.box[2]) * 0.5, 0, (d.box[1] + d.box[3]) * 0.5)
	for r: Dictionary in game.world.plan.routes:
		if _shut_off(Vector3(r.points[0][0], 0, r.points[0][2])): _behind.append(r)
		else: _beat(r)
	var begin: Vector3 = game.marks.of("start")[0].at
	for m: Dictionary in game.marks.of("post"):
		# Nobody keeps watch on the platform the stranger wakes up on.
		if begin.distance_to(m.at) < 6.0: continue
		# The plan's own posts are all kept. The buildings offer hundreds more.
		if m.has("in"):
			var one_in: int = game.world.site.posts.get(m.in, POSTS.get(m.in, 0))
			_offered[m.in] = _offered.get(m.in, -1) + 1
			if one_in == 0 or _offered[m.in] % one_in != 0: continue
		if _shut_off(m.at):
			_behind.append(m)
			continue
		_enlist({"kind": "post", "at": m.at, "yaw": m.yaw}, m.at, guards.size() % 3 == 0, false)


## Ground that nobody gets into yet needs no men. They come when it opens,
## after all others, so that a save finds everybody by the same number.
func _shut_off(at: Vector3) -> bool: return Doors.shut_off(game, at)


func man_opened() -> void:
	var waiting := _behind
	_behind = []
	for r: Dictionary in waiting:
		if _shut_off(r.at if r.has("at") else Vector3(r.points[0][0], 0, r.points[0][2])): _behind.append(r)
		elif r.has("points"): _beat(r)
		else: _enlist({"kind": "post", "at": r.at, "yaw": r.yaw}, r.at, guards.size() % 3 == 0, false)


func _beat(r: Dictionary) -> void:
	var points: Array = r.points.map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
	var first: Node3D
	for i in int(r.men):
		var off := Vector3(0.7 if i % 2 else -0.7, 0, 0.5 * i)
		var g := _enlist({"kind": "beat", "points": points, "loop": r.loop, "off": off, "id": r.id, "when": r.when, "tag": r.tag}, points[0] + off, i % 2 == 1, i == 0 and r.men > 2)
		if first == null: first = g
		else:
			g.mate = first
			first.mate = g


func _enlist(duty: Dictionary, at: Vector3, bow: bool, chief: bool) -> Node3D:
	var g: Node3D = Guard.new()
	add_child(g)
	var tag: String = game.zones.at(at, 0.0).tag
	g.setup(game, _next_id, "guard_captain" if chief else ("imperial" if tag == "palace" else "guard"), at, _next_id)
	_next_id += 1
	g.duty = duty
	g.arm(bow, chief)
	g.ward = game.world.district(at)
	g.add_to_group("watch")
	guards.append(g)
	return g


func escort(lord: Node3D, men: int) -> void:
	for i in men:
		_enlist({"kind": "escort", "of": lord, "slot": i}, lord.global_position + Vector3(1.2 if i % 2 else -1.2, 0, 1.5), i == 2, false)


## Another man on every round, once there is no emperor.
func martial() -> void:
	_martial_at = _next_id
	for r: Dictionary in game.world.plan.routes:
		if r.tag == "wall": continue
		var extra: Dictionary = r.duplicate()
		extra.men = 1
		_beat(extra)


## A slit drum says nothing.
func silence(drum: Dictionary) -> void:
	_drums.erase(drum)
	if _drums.is_empty():
		for g in guards:
			if g.runner:
				g.runner = false
				g.search_at(g.known, 30.0)


## Everyone back on his beat, for a new hour.
func settle() -> void:
	for g in guards:
		if g.up() and g.visible and g.duty.kind in ["beat", "post"]: g.jump_to(game.ways.nearest(g._duty_place()))
	_roster()


func by_id(id: int) -> Node3D:
	for g in guards:
		if g.id == id: return g
	return null


# ------------------------------------------------------------------- moving

func tick(dt: float) -> void:
	_turn += 1
	watchers.clear()
	swinging = false
	for g: Guard in guards:
		if not g.visible: continue
		g.stride(dt)
		if not g.up(): continue
		g.advance_blow(dt)
		g.think_time += dt
		if g.meter > 0.02 and g.away < 90.0: watchers.append(g)
		# Near ones think eight times a second, far ones once.
		var every := 7 if g.away < 60.0 or g.mind == g.Mind.HUNT else (20 if g.away < 130.0 else 55)
		if (_turn + g.id) % every == 0:
			# One decision can span several different impact speeds.
			g.think(g.think_time)
			g.think_time = 0.0
		if g.striking >= 0.0 and not g.using_bow(): swinging = true
	if not _heard.is_empty(): _hear(dt)
	hunt.tick(dt)
	for w: String in unrest.keys():
		unrest[w] -= dt / 60.0
		if unrest[w] <= 0.0: unrest.erase(w)
	var hunting := hunted()
	_lie_low(dt, hunting)
	if not hunting:
		city = maxf(0.0, city - dt)
		for w: String in wards.keys():
			wards[w] -= dt
			if wards[w] <= 0.0:
				wards.erase(w)
				if not alarmed_anywhere(): game.note("The alarm is over.")
	for w: String in _runner_wait.keys():
		_runner_wait[w] -= dt
		if _runner_wait[w] <= 0.0: _runner_wait.erase(w)
	if _turn % 60 == 0: _roster()
	if _turn % 60 == 30:
		_keep_places()
		_answer_talk()


## Men whose hours are over go in, others come out, both out of sight.
func _roster() -> void:
	for g in guards:
		if g.duty.kind != "beat" or not g.up(): continue
		var on: bool = game.state.between(game.state.hour, g.duty.when[0], g.duty.when[1])
		# The general took the wards' patrols back to the walls.
		if g.duty.tag == "city" and game.state.fates.get("wu", "") == "persuaded" and not game.state.know("wu.dead"): on = false
		if g.visible == on: continue
		if g.away > 45.0 and not g.active():
			g.visible = on
			g.body.collision_layer = g.LAYER if on else 0
			if on: g.jump_to(g.duty.points[0])
			else: g.halt()


## Takes men off their rounds to stand by a perch that was used twice, or by a
## chest of evidence, and sends them back when it is forgotten.
func _keep_places() -> void:
	var want: Array = hunt.to_be_watched()
	if not game.state.evidence.is_empty(): want.append(game.state.evidence.at)
	for g in guards:
		if g.duty.has("was") and not want.any(func(p: Vector3) -> bool: return p.distance_to(g.duty.keeps) < 3.0):
			g.duty = g.duty.was
			if g.up() and not g.active(): g.halt()
	for at: Vector3 in want:
		var have: int = guards.filter(func(g: Node3D) -> bool: return g.up() and g.duty.has("keeps") and g.duty.keeps.distance_to(at) < 3.0).size()
		if have >= 2: continue
		var best: Node3D
		for g in guards:
			if not g.up() or not g.visible or g.active() or g.runner or g.has_meta("stage") or g.duty.kind != "beat" or g.duty.tag != "city": continue
			if best == null or g.global_position.distance_to(at) < best.global_position.distance_to(at): best = g
		if best == null: return
		var way: Dictionary = climbs.way_to(at)
		var out := Vector3(sin(at.x + have * 2.0), 0, cos(at.x + have * 2.0))
		# One on it and one under it, or both beside it.
		var foot: Vector3 = way.at if way.has("at") else at
		var stand: Vector3 = at if have == 0 and way.has("at") else game.ways.nearest(foot + out * 2.6)
		if stand.distance_to(foot) > 9.0 and stand != at: return
		best.duty = {"kind": "post", "at": stand, "yaw": atan2(out.x, out.z), "keeps": at, "was": best.duty}
		best.halt()


## What talk of a ghost brings: more men about, in threes where there is fear,
## and lamps that do not stay out.
func _answer_talk() -> void:
	var fear := legend("fear")
	var known := legend("known")
	var extra: Array = guards.filter(func(g: Node3D) -> bool: return g.duty.has("extra") and g.up())
	var posts := roundi(known * 8.0)
	for g: Node3D in extra:
		if g.duty.kind == "post": posts -= 1
		if g.away > 50.0 and not g.active() and (fear < 0.2 if g.duty.kind == "beat" else posts < 0): stand_down(g)
	if posts > 0 and extra.size() < 20:
		var spots: Array = game.marks.of("post").filter(func(m: Dictionary) -> bool: return m.at.y < 2.0 and game.zones.at(m.at, 0.0).tag == "street" and m.at.distance_to(game.player.global_position) > 50.0)
		if not spots.is_empty():
			var m: Dictionary = spots[_rng.randi() % spots.size()]
			var yaw: float = m.yaw
			if not guards.any(func(g: Node3D) -> bool: return g.duty.kind == "post" and g.duty.at.distance_to(m.at) < 6.0): _enlist({"kind": "post", "at": m.at, "yaw": yaw, "extra": true}, m.at, false, false)
	if fear > 0.4 and extra.size() < 20:
		for g in guards:
			if g.duty.kind != "beat" or g.duty.tag != "city" or g.duty.has("extra") or not g.up() or not g.visible or g.away < 50.0 or g.mate == null: continue
			var threes: bool = guards.any(func(o: Node3D) -> bool: return o.duty.has("extra") and o.duty.kind == "beat" and o.duty.id == g.duty.id)
			if threes: continue
			var duty: Dictionary = g.duty.duplicate()
			duty.extra = true
			duty.off = Vector3(0, 0, 1.2)
			var third := _enlist(duty, game.ways.nearest(g.global_position + Vector3(0.8, 0, 0.8)), false, false)
			third._step = g._step
			third.mate = g
			break
	if known > 0.3 and game.world.night > 0.4:
		for o: Dictionary in oddities:
			if o.kind != "lamp" or o.seen: continue
			for g in guards:
				if g.up() and g.visible and g.mind == g.Mind.CALM and g.duty.kind != "escort" and not g.has_meta("stage") and g.global_position.distance_to(o.at) < 40.0 * known and climbs.way_to(g.global_position).is_empty():
					o.seen = true
					g._know(game.ways.nearest(o.at))
					g._spot = o
					g.turn_to(g.Mind.CURIOUS)
					return


## What is told of him, 0 to 1: `fear` and `known`. Nothing before there is talk.
func legend(what: String) -> float:
	var l: Variant = told if told else game.get("legend")
	if not l is Object: return 0.0
	var much: Variant = l.get(what)
	return clampf(much, 0.0, 1.0) if much is float or much is int else 0.0


func wary(ward: String) -> float:
	return clampf(unrest.get(ward, 0.0) / 24.0, 0.0, 1.0)


func alert_ward(ward: String, why: String) -> void:
	unrest[ward] = minf(MOST_WARY, unrest.get(ward, 0.0) + WARY[why])


func suspicion_of(at: Vector3) -> float:
	return maxf(hunt.suspicion_of(at), wary(game.world.district(at)) * 0.2)


func lanterns(night: float) -> void:
	for g in guards:
		var want: bool = night > 0.5 and g.up() and g.visible and g.away < 70.0 and g.id % 2 == 0 and not str(g.get_meta("stage", "")).begins_with("salt_blackout.")
		if want and g.lantern == null:
			g.lantern = OmniLight3D.new()
			g.lantern.position = Vector3(0.35, 1.1, -0.3)
			g.lantern.omni_range = 7.0
			g.lantern.light_color = Color("ffb870")
			g.lantern.light_energy = 0.9
			g.add_child(g.lantern)
		if g.lantern: g.lantern.visible = want


# ------------------------------------------------------------------- noise

## `loud` is how many metres it carries over open ground.
func noise(at: Vector3, loud: float, kind: String, by: Node3D = null) -> void:
	if kind in ["step", "land"]:
		step_loud = loud
		step_at = game.state.elapsed
	elif kind in ["stone", "impact"]: _break_lamp(at, at, 0.85 if kind == "impact" else 0.7)
	elif kind in ["shot", "boom", "cracker"]: game.riding.heard(at, loud, kind)
	for g in guards:
		if g == by or not g.up() or not g.visible: continue
		var d: float = g.global_position.distance_to(at)
		if d > loud: continue
		var walls: bool = d > 4.0 and loud < 60.0 and not game.clear(g.eye(), at + Vector3(0, 0.6, 0))
		var how := Senses.heard(g.eye(), at, loud, walls, game.world.rain)
		if how > 0.02: _heard.append([d / 340.0, g, Senses.guess(g.global_position, at, 0.08, _rng), how, kind])


## A supersonic bullet cracks along its whole way. Whoever it passes hears that
## louder than the muzzle and looks for the shooter along the wrong line. Only
## men close to the rifle hear where it stood.
func shot(from: Vector3, to: Vector3) -> void:
	_break_lamp(from, to, 0.28)
	game.riding.heard(from, 90.0, "shot")
	game.riding.heard(to, 14.0, "crack")
	var heard: Array = []
	var near: Variant = null
	for g in guards:
		if not g.up() or not g.visible: continue
		var ear: Vector3 = g.eye()
		var passed := Geometry3D.get_closest_point_to_segment(ear, from, to)
		var off := ear.distance_to(passed)
		var home := ear.distance_to(from)
		if home < 75.0:
			var guess: Vector3 = hunt.likely(Senses.guess(ear, from, 0.18, _rng))
			_heard.append([home / 340.0, g, guess, 1.0, "shot"])
			heard.append(g)
			# The nearest of them is believed.
			if near == null or guess.distance_to(from) < near.distance_to(from): near = guess
		elif off < 170.0:
			heard.append(g)
			var back := passed.lerp(from, _rng.randf_range(0.25, 0.6))
			_heard.append([off / 340.0 + 0.15, g, Senses.guess(ear, back, 0.3, _rng), 1.0, "shot"])
	if heard.is_empty(): return
	alert_ward(game.world.district(to), "shot")
	hunt.shot(from, to, heard, near)
	var crier: Node3D = heard.reduce(func(a: Node3D, b: Node3D) -> Node3D: return a if a.global_position.distance_to(to) < b.global_position.distance_to(to) else b)
	if heard.size() > 3: send_runner(crier.ward, crier.global_position)


## A lamp on the way of a bullet, or where a stone came down, goes out.
## Picks the nearest eligible lit lamp along the clipped ray segment.
func _break_lamp(a: Vector3, b: Vector3, reach: float) -> bool:
	if game.world.night < 0.05: return false
	var best := -1
	var best_t := INF
	var ab := b - a
	var len_sq := ab.length_squared()
	for i in game.world.lamps.size():
		var lamp: Dictionary = game.world.lamps[i]
		if not lamp.lit or lamp.get("kind", "") == "window": continue
		var near := Geometry3D.get_closest_point_to_segment(lamp.at, a, b)
		if near.distance_to(lamp.at) >= reach: continue
		var t := (near - a).dot(ab) / len_sq if len_sq > 1e-6 else near.distance_to(lamp.at)
		if t < best_t:
			best_t = t
			best = i
	if best < 0: return false
	game.reach.douse(best)
	return true


## Draws one or two men who are close and have nothing better to do. The
## others hear a fellow whistling.
func whistle(at: Vector3) -> int:
	var near: Array = guards.filter(func(g: Node3D) -> bool: return g.up() and g.visible and not g.runner and not g.held_by and g.duty.kind != "escort" and g.mind in [g.Mind.CALM, g.Mind.CURIOUS, g.Mind.RETURN] and g.global_position.distance_to(at) < 14.0 and absf(g.global_position.y - at.y) < 4.0)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(at) < b.global_position.distance_to(at))
	# The second only comes if he is of the same round.
	var come: Array = near.slice(0, 1)
	if near.size() > 1 and near[1] == near[0].mate: come.append(near[1])
	for g: Node3D in come: _heard.append([0.15, g, at, 0.4, "whistle"])
	return come.size()


func _hear(dt: float) -> void:
	for row: Array in _heard.duplicate():
		row[0] -= dt
		if row[0] > 0.0: continue
		_heard.erase(row)
		if is_instance_valid(row[1]) and row[1].up():
			row[1].hear(game.ways.nearest(row[2]), row[3], row[4])


## Words over a man's head and in the ears of his friends.
func call_out(g: Node3D, what: String) -> void:
	var now: float = game.state.elapsed
	if now < _spoke.get(what, -9.0) + 2.5 or now < _spoke.get(g.id, -9.0) + 1.5: return
	_spoke[what] = now
	_spoke[g.id] = now
	var lines: Array = calls.get(what, [])
	if lines.is_empty(): return
	var loud := what in ["hunt", "body", "challenge", "unreachable", "woke"]
	# What is read is what was said, where there is a recording of it.
	var said: String = game.cues.speak(what, g.eye(), hash(g.id))
	if said == "":
		said = lines[_rng.randi() % lines.size()]
		game.cues.play("shout" if loud else "mutter", g.eye())
	game.say(g, said, 45.0 if loud else 18.0)


# ------------------------------------------------------------------- alarms

func spotted(g: Node3D) -> void:
	if g.alone:
		# Only those who came with him hear of it.
		game.cues.play("spotted")
		for other in guards:
			if other != g and other.alone and other.up() and other.mind != other.Mind.HUNT and other.global_position.distance_to(g.global_position) < 40.0: other.spot()
		return
	game.disguise.describe(game.state.worn, game.state.elapsed)
	game.disguise.wanted_in = game.state.worn
	game.cues.play("spotted")
	game.crowd.fright(g.global_position, 18.0, false)
	_tell(g, g.known, true)
	send_runner(g.ward, g.global_position)


func found_body(g: Node3D, r: Dictionary) -> void:
	var news: bool = game.bodies.find(r)
	var at: Vector3 = r.who.global_position
	var lying: Array = game.bodies.rows.filter(func(o: Dictionary) -> bool: return o.found and not o.hidden and o.who.global_position.distance_to(at) < game.bodies.AROUND)
	g.say("body")
	# Those who only sleep are shaken awake one after the other.
	var n := 0
	for o: Dictionary in lying:
		if o.who.life != o.who.Life.OUT: continue
		o.wakes = minf(o.wakes, game.state.elapsed + 6.0 + n * 4.0)
		n += 1
	if not news:
		# He looks about. There is no new alarm for what is known or long past.
		if g.mind != g.Mind.HUNT: g.search_at(at, 20.0, "A guard found a body")
		return
	# One who is dead they look for whoever did it, harder than for one who sleeps.
	var dead: int = lying.filter(func(o: Dictionary) -> bool: return o.who.life == o.who.Life.DEAD).size()
	if dead > 0: _accuse(2, "They found %d bodies." % dead if dead > 1 else ("They found a dead guard." if r.who.is_in_group("watch") else "They found a body."), false)
	alert_ward(game.world.district(at), "body")
	_tell(g, at, false)
	# With the man before him he does not stop to look for him.
	if g.mind != g.Mind.HUNT: g.search_at(at, 55.0, "A guard found a body")
	send_runner(g.ward, at)


func street_assault(who: Node3D) -> void:
	# One witness investigates. No alarm, no pursuit or second charge.
	for g in guards:
		if g.alone or g.held_by or not g.up() or not g.visible or g.away > 18.0 or g.active() or not sees(g): continue
		g.search_at(who.global_position, 15.0, "A guard saw you start a fight")
		_accuse(1, "A guard saw you start a fight.", false)
		return


## Something was done to somebody. A guard who saw it needs nobody to tell him:
## he comes. People run, or run to a guard, and until one gets there it is not
## known. Whom nobody saw, nobody looks for.
func witnessed(whom: Node3D, dead: bool, how: String) -> void:
	var p: Node3D = game.player
	# A shot from far off is another matter: hunt.gd.
	if how == "shot" and whom.away > 25.0: return
	# Whoever stops a thief does their work for them.
	if not dead and game.culprit(whom) or whom.get("alone") == true: return
	var watchman: bool = whom.is_in_group("watch")
	var saw := false
	for g in guards:
		if g == whom or not g.up() or not g.visible or g.away > 45.0 or g.held_by or g.alone: continue
		var alert_ := 0.6
		if Senses.sight(g.eye(), g.forward(), p.chest(), game.light_on_player, p.crouched, p.speed(), alert_) < 0.06 or not game.clear(g.eye(), p.chest()): continue
		saw = true
		g.spot()
	var stars: int = (4 if dead else 2) if watchman else (3 if dead and not game.culprit(whom) else 2)
	if saw: _accuse(stars, "A guard saw you %s %s." % ["kill" if dead else "attack", "a guard" if watchman else ("a thief" if game.culprit(whom) else "somebody")])
	for who: Node3D in game.around(p.global_position, 20.0):
		if who != whom and who.is_in_group("townsfolk") and who.up() and sees(who): who.fright(whom.global_position, true)


func _accuse(stars: int, words: String, knows := true) -> void:
	if knows: game.disguise.wanted_in = game.state.worn
	if stars >= int(crime.stars) or crime.until < game.state.elapsed: crime = {"stars": stars, "until": game.state.elapsed + 75.0 * game.level().patience, "words": words}


## Somebody of the street reached a guard with it.
func reported() -> void:
	_accuse(2, "Somebody told the guards about you.")
	game.note("A witness has told a guard about you.")


## Is this one of the street looking at the player?
func sees(who: Node3D) -> bool:
	var p: Node3D = game.player
	if p.hidden or p.gone: return false
	var to: Vector3 = p.global_position - who.global_position
	return (to.length() < 1.5 or who.forward().dot(to.normalized()) > 0.1) and game.light_on_player > 0.12 and game.clear(who.eye(), p.chest())


## Those of the street who are on their way to a guard.
func tellers() -> Array:
	return (game.crowd.people + game.riding.folk).filter(func(w: Node3D) -> bool: return is_instance_valid(w) and w.up() and w.mood == w.Mood.TELL)


func count_eyes() -> void:
	var p: Node3D = game.player
	eyes = {"guards": 0, "people": 0}
	if p.hidden or p.gone: return
	for who: Node3D in game.around(p.global_position, 40.0):
		if not who.up() or who.held_by or who.get("alone") == true: continue
		if who.is_in_group("watch"):
			if Senses.sight(who.eye(), who.forward(), p.chest(), game.light_on_player, p.crouched, p.speed(), 0.0) > 0.02 and not game.throwing.veiled(who.eye(), p.chest()) and game.clear(who.eye(), p.chest()): eyes.guards += 1
		elif who.is_in_group("townsfolk") and who.away < 18.0 and sees(who): eyes.people += 1


## Awake guards — including isolated encounter attackers (`alone`) — who have
## direct sight on the player right now. Used by ui/trouble.gd.
func hostile_seeing() -> int:
	var p: Node3D = game.player
	if p.hidden or p.gone: return 0
	var n := 0
	for g in guards:
		if not g.up() or not g.visible or g.held_by: continue
		if not (g.seen or g.mind == g.Mind.HUNT): continue
		if g.away < 70.0 and not game.throwing.veiled(g.eye(), p.chest()) and game.clear(g.eye(), p.chest()):
			n += 1
	return n


# Shouting carries thirty metres, and a moment passes before anybody moves.
func _tell(g: Node3D, at: Vector3, hunt: bool) -> void:
	for other in guards:
		if other == g or not other.up() or not other.visible: continue
		var d: float = other.global_position.distance_to(g.global_position)
		if d < (34.0 if hunt else 22.0): _heard.append([0.5 + d / 60.0, other, at, 1.0, "shout"])


func lost(g: Node3D) -> void:
	for other in guards:
		if other != g and other.mind == other.Mind.HUNT and other.seen: return
	game.cues.play("lost")


func drum_of(ward: String) -> Dictionary:
	var at: Vector3 = _ward_middle.get(ward, Vector3.ZERO)
	var best: Dictionary = _drums[0]
	for d: Dictionary in _drums:
		if d.at.distance_to(at) < best.at.distance_to(at): best = d
	return best


## A chest was carried somewhere else, and is looked into there.
func moved(from: Vector3, to: Vector3) -> void:
	for s: Dictionary in _spots:
		if s.kind == "chest" and s.at.distance_to(from) < 0.3: s.at = to


## The way up to something that is not on the ground, or nothing.
func ladder_to(at: Vector3) -> Dictionary:
	if at.y < 2.0: return {}
	for l: Dictionary in game.marks.of("ladder"):
		if Vector2(l.at.x - at.x, l.at.z - at.z).length() < 8.0: return l
	return {}


## One man leaves the fight for the drum. Stop him and it stays quiet for a
## good while.
func send_runner(ward: String, near: Vector3) -> void:
	if game.sparring or _drums.is_empty() or wards.has(ward) or _runner_wait.has(ward): return
	for g in guards:
		if g.runner and g.up(): return
	var drum := drum_of(ward)
	var best: Node3D
	var score := 1e9
	for g in guards:
		if not g.up() or not g.visible or g.alone or g.duty.kind == "escort" or game.over(g.global_position) > 5.0: continue
		# Men on a stage have their own part in it, unless they are already in this.
		if g.has_meta("stage") and not g.active(): continue
		var d: float = g.global_position.distance_to(near)
		if d > 60.0: continue
		# Nobody turns his back on a blade.
		if g.mind == g.Mind.HUNT and g.away < 16.0: continue
		var s: float = g.global_position.distance_to(drum.at) + (60.0 if g.ranged else 0.0)
		if s < score:
			score = s
			best = g
	if best == null: return
	best.party = {}
	_runner_wait[ward] = 45.0
	best.runner = true
	best.halt()
	game.note("A guard is running to raise the alarm. Stop him!")
	best.say("runner")


## The drum is beaten.
func raise(ward: String, at: Vector3) -> void:
	var again := alarmed_anywhere()
	wards[ward] = WARD_ALARM * game.level().patience
	game.state.tally.raised += 1
	alert_ward(ward, "drum")
	if again or ward in game.world.site.strict: raise_city()
	game.note("Alarm raised: %s." % (game.world.site.whole if city > 0.0 else ward_name(ward)))
	for g in guards:
		if g.up() and g.visible and (g.ward == ward or city > 0.0) and g.duty.kind != "escort" and g.global_position.distance_to(at) < 90.0 and not g.active(): g.search_at(at, 40.0)
	var men := 2 if game.state.fates.has("wu") else 5
	if city > 0.0: men += 2
	_turn_out(men, at)


func raise_city() -> void:
	city = CITY_ALARM * game.level().patience


## Reserves form up in the barracks yard and come through its gate on foot.
func _turn_out(men: int, at: Vector3) -> void:
	var out := guards.filter(func(g: Node3D) -> bool: return g.duty.kind == "reserve" and g.up() and g.visible).size()
	var first: Node3D
	for i in mini(men, RESERVES - out):
		var g := _enlist({"kind": "reserve"}, game.ways.nearest(barracks + Vector3(i % 3 * 1.5, 0, int(i / 3.0) * 1.5)), i % 2 == 0, i == 0)
		if first == null: first = g
		else: g.mate = first
		g.search_at(at, 70.0)


func stand_down(g: Node3D) -> void:
	guards.erase(g)
	game.ways.forget(g)
	g.queue_free()


func ward_name(ward: String) -> String:
	return ward if ward.begins_with("The ") else "the " + ward


func alarmed(ward: String) -> bool:
	return city > 0.0 or wards.has(ward)


func alarmed_anywhere() -> bool:
	return city > 0.0 or not wards.is_empty()


func hunted() -> bool:
	for g: Guard in guards:
		if g.mind == Guard.Mind.HUNT and g.up(): return true
	return false


## By the watch, and not only by some who fight for themselves.
func wanted() -> bool:
	for g: Guard in guards:
		if g.mind == Guard.Mind.HUNT and not g.alone and g.up(): return true
	return false


func searched() -> bool:
	for g: Guard in guards:
		if g.away < 70.0 and (g.mind == Guard.Mind.SEARCH and g.about_him or g.mind == Guard.Mind.CHALLENGE) and g.up(): return true
	return false


## How hard they are after him, as stars: {level 0 to 5, seen, words, left and
## most: seconds until it is over, if he stays out of sight}.
## How many times as fast they give up while he is where nobody looks for him.
const HOME := 4.0
const HIDDEN := 3.0
const UNSEEN := 2.0

## How many stars it was when they lost him, and how long it would last from then on.
var _peak := 0
var _whole := 0.0
var _shown := 0


## In his own chest, at the hideout, or with the Tians: and none of them saw him
## go in, or has him anywhere near there in mind.
func sheltered() -> bool:
	var p: Node3D = game.player
	if p.gone: return false
	var at: Vector3 = p.global_position
	var inside: bool = p.hidden and game.chests.rows.any(func(r: Dictionary) -> bool: return game.chests.is_stash(r) and r.at.distance_to(p.hiding_at) < 1.0)
	if not inside and not game.at_home() and not game.at_the_farm(): return false
	for g: Guard in guards:
		if g.mind not in [Guard.Mind.HUNT, Guard.Mind.SEARCH, Guard.Mind.CHALLENGE] or not g.up(): continue
		if g.seen or game.state.elapsed - g.known_at < 2.0 or g.known.distance_to(at) < 12.0: return false
	return true


## How many times as fast the search dies down now: in a place of his own, in
## any hiding place, or only out of everybody's sight.
func cooling() -> float:
	if sheltered(): return HOME
	if game.player.gone or eyes.guards + eyes.people > 0: return 1.0
	for g: Guard in guards:
		if g.mind not in [Guard.Mind.HUNT, Guard.Mind.SEARCH, Guard.Mind.CHALLENGE] or not g.up(): continue
		if g.seen or game.state.elapsed - g.known_at < 2.0: return 1.0
	return HIDDEN if game.player.hidden else UNSEEN


## Those he has won over send the watch the wrong way: so much faster it gives up.
func helped() -> float:
	var out := 1.0
	for fact: String in game.world.site.helpers: if game.state.know(fact): out = maxf(out, float(game.world.site.helpers[fact]))
	return out


## The stars go out one after the other as the time runs down. Seen again, he
## has as many as it is worth.
func _count_down() -> void:
	var now := _raw(false)
	if now.level == 0 or now.seen or now.left <= 0.0:
		_peak = now.level
		_whole = 0.0
	elif _whole <= 0.0 or now.left > _whole + 0.5 or now.level > _peak:
		_peak = maxi(now.level, _peak if now.left <= _whole + 0.5 else 0)
		_whole = maxf(now.left, 1.0)
	var shown: int = _scaled_heat(now).level
	# With each star the farthest third of those who search go home.
	if shown < _shown and shown > 0:
		var out := guards.filter(func(g: Node3D) -> bool: return g.up() and g.mind == g.Mind.SEARCH and g.about_him)
		out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.away > b.away)
		for i in int(out.size() / 3.0): out[i]._left = 0.0
	_shown = shown


func _lie_low(dt: float, hunting: bool) -> void:
	_count_down()
	var fast := cooling()
	if fast <= 1.0: return
	fast *= helped()
	var more := dt * (fast - 1.0)
	for g: Guard in guards:
		if g.mind == g.Mind.HUNT: g.known_at -= more
		elif g.mind == g.Mind.SEARCH: g._left -= more
	crime.until -= more
	if hunting: return
	city = maxf(0.0, city - more)
	for w: String in wards: wards[w] -= more


func heat() -> Dictionary:
	return _scaled_heat(_raw())


func _scaled_heat(out: Dictionary) -> Dictionary:
	if out.level == 0 or out.seen or out.left <= 0.0: return out
	if _whole > 0.0 and out.level <= _peak and out.left <= _whole + 0.5:
		out.most = _whole
		out.level = clampi(ceili(_peak * out.left / _whole), 1, _peak)
	return out


func _raw(words := true) -> Dictionary:
	var hunters := 0
	var sees := false
	var asks := false
	var looks := false
	var gap := 1e9
	var why := ""
	var left := 0.0
	for g: Guard in guards:
		# Robbers and duelists are no matter of the law.
		if g.mind == Guard.Mind.CALM or g.alone or not g.up(): continue
		match g.mind:
			g.Mind.HUNT:
				hunters += 1
				sees = sees or g.seen
				gap = minf(gap, game.state.elapsed - g.known_at)
			g.Mind.CHALLENGE when g.away < 40.0: asks = true
			g.Mind.SEARCH when g.away < 70.0 and g.about_him:
				looks = true
				why = g.cause
				left = maxf(left, g._left)
	var out := {"level": 0, "seen": sees, "words": "", "left": 0.0, "most": 1.0}
	var loud := alarmed(game.ward)
	if hunters > 0: out.level = 2 if hunters < 3 else 3
	elif asks or looks: out.level = 1
	if loud: out.level = 5 if city > 0.0 else (4 if hunters > 0 else 3)
	# What was seen or told counts for as long as they look for him.
	if crime.until > game.state.elapsed and (out.level > 0 or hunters > 0): out.level = maxi(out.level, crime.stars)
	if out.level == 0: return out
	out.why = crime.words if crime.until > game.state.elapsed else ""
	if sees: out.words = "They see you. Run or fight."
	else:
		var search: float = 50.0 * game.level().patience
		if hunters > 0: left = maxf(0.0, 14.0 - gap) + search
		out.left = left + (maxf(city, wards.get(game.ward, 0.0)) if loud else 0.0)
		if not words: return out
		out.most = search + 14.0 + ((CITY_ALARM if city > 0.0 else WARD_ALARM) * game.level().patience if loud else 0.0)
		if asks: out.words = "A guard is coming to question you."
		elif hunters > 0: out.words = "They lost sight of you. Get away."
		elif looks: out.words = why + ". Stay out of sight."
		else: out.words = "%s alarm. Stay out of sight." % ("City" if city > 0.0 else "District")
		var fast := cooling()
		if fast > 1.0 and not asks: out.words = {HOME: "Nobody knows you are here. Cooling 4x as fast.", HIDDEN: "Hidden. Cooling 3x as fast."}.get(fast, "Nobody sees you. Cooling 2x as fast.")
		if fast > 1.0 and not asks and helped() > 1.0: out.words = out.words.get_slice(".", 0) + ". Your friends lead them the wrong way: %dx as fast." % roundi(fast * helped())
	return out


func calm() -> bool:
	return not hunted() and not searched() and not alarmed(game.ward)


## Hours go by without anybody looking. The hunt goes home. The drum, the
## wariness and what they know of a face run down by the hour and no faster,
## and what was left lying about is found.
func pass_hours(hours: float) -> void:
	if hours < 0.25: return
	for g in guards:
		if g.runner and g.up():
			wards[g.ward] = WARD_ALARM * game.level().patience
			alert_ward(g.ward, "drum")
			game.state.tally.raised += 1
	hunt.call_off()
	_find_left(hours)
	var left := {}
	for w: String in wards:
		if wards[w] > hours * 60.0: left[w] = wards[w] - hours * 60.0
	var town := maxf(0.0, city - hours * 60.0)
	forget_all()
	wards = left
	city = town
	for w: String in unrest.keys():
		unrest[w] -= hours
		if unrest[w] <= 0.0: unrest.erase(w)
	hunt.fade(hours)
	_keep_places()


## Rounds and neighbours come by. A body in a lit street is found within the
## hour, one on a roof or in a dark corner may lie for days.
func _find_left(hours: float) -> void:
	var found := 0
	for r: Dictionary in game.bodies.rows:
		if r.hidden or r.found or r.who == game.player.carrying: continue
		var at: Vector3 = r.who.global_position
		if _rng.randf() < pow(1.0 - chance_found(at), hours): continue
		var before: int = game.bodies.rows.filter(func(o: Dictionary) -> bool: return o.found).size()
		if game.bodies.find(r): alert_ward(game.world.district(at), "body")
		found += game.bodies.rows.filter(func(o: Dictionary) -> bool: return o.found).size() - before
	for r: Dictionary in game.bodies.rows: if r.found and not r.hidden and r.who.life == r.who.Life.DEAD and r.who != game.player.carrying and not r.who.is_in_group("figures"): game.bodies.clear(r)
	if found > 0: game.note("They have found a body." if found == 1 else "They have found %d bodies." % found)


## How likely something lying there is found in an hour.
func chance_found(at: Vector3) -> float:
	if game.over(at) > 2.2 and not climbs.way_to(at).is_empty(): return 0.02
	var much := 0.06
	for g in guards:
		if not g.up() or g.duty.kind == "escort" or g.duty.kind == "reserve": continue
		var way: Array = g.duty.points if g.duty.kind == "beat" else [g.duty.at]
		for i in way.size():
			if Geometry3D.get_closest_point_to_segment(at, way[i], way[(i + 1) % way.size()]).distance_to(at) < 14.0: much = 0.55
	return much * lerpf(0.3, 1.0, game.light_at(at + Vector3(0, 0.3, 0)))


func forget_all() -> void:
	hunt.call_off()
	wards.clear()
	city = 0.0
	_heard.clear()
	for g in guards.duplicate():
		if g.duty.kind == "reserve" and g.up(): stand_down(g)
		elif g.up():
			g.runner = false
			g.meter = 0.0
			g.mind = g.Mind.SEARCH
			g.turn_to(g.Mind.RETURN)


# ------------------------------------------------------------- being taken

## What the watch keeps of a man it has beaten down, taken from him at once:
## the weapon in his hands and all he had to load it with, locked up in the
## nearest strongroom until he comes for it, half his coin, a day, and the
## clothes he was seen in. Main decides where he wakes.
func taken(cause := "beaten") -> Dictionary:
	var state: RefCounted = game.state
	var items := {}
	for what: String in CONFISCATED:
		if state.bag.get(what, 0) > 0: items[what] = state.bag[what]
		state.bag[what] = 0
	if state.bag.crossbow == 0: state.wound = false
	game.player.wields = ""
	# Both guns, whichever was in the hand: a gun without its rounds is no use to him.
	for gun: String in GUN_IN_CHEST: if game.rifle.have(gun): items[GUN_IN_CHEST[gun]] = 1
	var loaded: Dictionary = game.rifle.unload()
	for what: String in loaded: items[what] = items.get(what, 0) + loaded[what]
	game.rifle.store()
	var coin: int = state.bag.coin if state.bag.coin <= 5 else maxi(5, ceili(state.bag.coin * 0.5))
	state.give("coin", -coin)
	if not items.is_empty():
		if state.evidence.is_empty(): state.evidence = strongroom(game.player.global_position)
		for what: String in items: state.evidence.items[what] = state.evidence.items.get(what, 0) + items[what]
	game.disguise.describe(state.worn, state.elapsed, KNOWN_DAYS * 1440.0)
	# Their own coat they take back, on him or in his bag. One in a safehouse is
	# safe, and the next one is on the next guard.
	var coat: bool = "watchman" in state.clothes or state.worn == "watchman"
	state.clothes.erase("watchman")
	if state.worn == "watchman":
		state.worn = "townsman" if "townsman" in state.clothes else "field"
		game.player.dress(state.worn)
	crime = {"stars": 0, "until": -1.0, "words": ""}
	return {"uniform": coat, "cause": cause, "place": state.evidence.get("place", ""), "name": state.evidence.get("name", ""), "items": items, "coin": coin, "hours": 24.0,
		"clothes": state.worn if state.worn != "field" else "", "days": KNOWN_DAYS}


## The yamen or the barracks, whichever is nearer, and the chest that stands in it.
func strongroom(from: Vector3) -> Dictionary:
	var best := {}
	var least := 1e9
	for row: Array in game.world.site.strongrooms:
		for m: Dictionary in game.marks.of("chest"):
			if m.at.y > 2.0 or game.zones.at(m.at, 0.0).tag != row[0] or m.at.distance_to(from) >= least: continue
			least = m.at.distance_to(from)
			best = {"place": row[0], "name": row[1], "at": m.at, "items": {}}
	return best if not best.is_empty() else {"place": game.world.site.strongrooms[-1][0], "name": game.world.site.strongrooms[-1][1], "at": game.ways.nearest(barracks), "items": {}}


## Is it locked up? Ask before he draws it.
func seized(what: String) -> bool:
	return game.has_confiscated(what)


## Everything out of the evidence chest and back where it belongs.
func recover() -> Array:
	var items: Dictionary = game.state.evidence.get("items", {})
	for what: String in items:
		if game.state.bag.has(what): game.state.give(what, items[what])
	game.state.evidence = {}
	var more := false
	for d: Dictionary in game.state.elsewhere.values():
		if not d.get("evidence", {}).get("items", {}).is_empty():
			more = true
			break
	if not more: game.state.facts.erase("evidence.held")
	game.rifle.never_lost(true)
	_keep_places()
	return items.keys()


# ----------------------------------------------------------------- the search

## The likeliest unlooked-at hiding place round what he knows.
func next_spot(g: Node3D) -> Dictionary:
	var best := {}
	var score := 26.0
	for s: Dictionary in _spots:
		if game.state.elapsed - s.looked < 60.0: continue
		var d: float = s.at.distance_to(g.known) + 0.4 * s.at.distance_to(g.global_position)
		if d < score:
			score = d
			best = s
	if not best.is_empty(): best.looked = game.state.elapsed
	return best


## Somewhere close that the player cannot see, for winding a crossbow.
func cover_near(g: Node3D) -> Variant:
	for i in 6:
		var p: Vector3 = g.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0 + g.id) * 4.5
		if game.clear(game.player.eye(), p + Vector3(0, 1.2, 0)): continue
		var on: Vector3 = game.ways.nearest(p)
		if on.distance_to(p) < 1.2: return on
	return null


## Something is not as it was left.
func disturb(at: Vector3, kind: String, undo: Callable) -> void:
	oddities.append({"at": at, "kind": kind, "seen": false, "undo": undo})
	if oddities.size() > 24: oddities.pop_front()


func put_right(o: Dictionary) -> void:
	if o.has("undo"):
		o.undo.call()
		oddities.erase(o)


func pack() -> Dictionary:
	# Men on a stage are put there again by their mission.
	return {"guards": guards.filter(func(g: Node3D) -> bool: return not g.has_meta("stage")).map(func(g: Node3D) -> Dictionary: return g.pack()), "wards": wards.duplicate(), "city": city, "martial_at": _martial_at,
		"unrest": unrest.duplicate(), "hunt": hunt.pack()}


func unpack(data: Dictionary) -> void:
	wards = data.wards.duplicate()
	city = data.city
	unrest = data.get("unrest", {}).duplicate()
	hunt.unpack(data.get("hunt", {}))
	# Escorts are enlisted first. Extra patrols may follow any number of reserves.
	if game.world.site.martial and (game.state.fates.get("zhao", "") == "dead" or game.state.know("zhao.dead")):
		if data.has("martial_at"): _next_id = maxi(_next_id, data.martial_at)
		else:
			for d: Dictionary in data.guards:
				if d.id >= _next_id and not d.reserve:
					_next_id = d.id
					break
		martial()
	for d: Dictionary in data.guards:
		var g := by_id(d.id)
		if g == null:
			# A guard brought in for an overheard conversation can go home too.
			g = _enlist({"kind": "reserve"}, d.at, d.ranged, d.captain)
			g.id = d.id
			_next_id = maxi(_next_id, d.id + 1)
		g.unpack(d)
		if _drums.is_empty(): g.runner = false
