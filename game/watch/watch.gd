extends Node3D
## The watch as a body of men: who stands where, what noise reaches whom, who
## runs for the drum, what the drum brings, and how it all dies down.

const Guard := preload("res://game/watch/guard.gd")
const Senses := preload("res://game/watch/senses.gd")

const WARD_ALARM := 100.0
const CITY_ALARM := 260.0
const RESERVES := 10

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
var barracks := Vector3(108, 0, -132)
var calls: Dictionary
## The surest eye on the player now, and everyone who has begun to look.
var watchers: Array[Node3D] = []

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
var _runner_wait := {}


func setup(of: Node3D) -> void:
	game = of
	_rng.seed = 77
	calls = game.story.read("calls")
	_drums = game.marks.of("drum").filter(func(d: Dictionary) -> bool: return not game.state.know("cut." + str(d.at)))
	for kind in ["hide", "chest", "hideout", "well"]:
		for m: Dictionary in game.marks.of(kind):
			if m.at.y < 2.0: _spots.append({"at": m.at, "kind": kind, "looked": -999.0})
	for d: Dictionary in game.world.plan.districts: _ward_middle[d.name] = Vector3((d.box[0] + d.box[2]) * 0.5, 0, (d.box[1] + d.box[3]) * 0.5)
	for r: Dictionary in game.world.plan.routes: _beat(r)
	var begin: Vector3 = game.marks.of("start")[0].at
	for m: Dictionary in game.marks.of("post"):
		# Nobody keeps watch on the platform the stranger wakes up on.
		if begin.distance_to(m.at) < 6.0: continue
		# The plan's own posts are all kept. The buildings offer hundreds more.
		if m.has("in"):
			var one_in: int = POSTS.get(m.in, 0)
			_offered[m.in] = _offered.get(m.in, -1) + 1
			if one_in == 0 or _offered[m.in] % one_in != 0: continue
		_enlist({"kind": "post", "at": m.at, "yaw": m.yaw}, m.at, guards.size() % 3 == 0, false)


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
	for g in guards:
		if not g.visible: continue
		g.stride(dt)
		if not g.up(): continue
		if g.meter > 0.02 and g.away < 90.0: watchers.append(g)
		# Near ones think eight times a second, far ones once.
		var every := 7 if g.away < 60.0 or g.mind == g.Mind.HUNT else (20 if g.away < 130.0 else 55)
		if (_turn + g.id) % every == 0: g.think(every * dt)
	_hear(dt)
	var hunting := hunted()
	if not hunting:
		city = maxf(0.0, city - dt)
		for w: String in wards.keys():
			wards[w] -= dt
			if wards[w] <= 0.0:
				wards.erase(w)
				if not alarmed_anywhere(): game.note("The drum is quiet again.")
	for w: String in _runner_wait.keys():
		_runner_wait[w] -= dt
		if _runner_wait[w] <= 0.0: _runner_wait.erase(w)
	if _turn % 60 == 0: _roster()


## Men whose hours are over go in, others come out, both out of sight.
func _roster() -> void:
	for g in guards:
		if g.duty.kind != "beat" or not g.up(): continue
		var on: bool = game.state.between(game.state.hour, g.duty.when[0], g.duty.when[1])
		# The general took the wards' patrols back to the walls.
		if g.duty.tag == "city" and game.state.fates.get("wu", "") == "persuaded": on = false
		if g.visible == on: continue
		if g.away > 45.0 and not g.active():
			g.visible = on
			g.body.collision_layer = g.LAYER if on else 0
			if on: g.jump_to(g.duty.points[0])
			else: g.halt()


func lanterns(night: float) -> void:
	for g in guards:
		var want: bool = night > 0.5 and g.up() and g.visible and g.away < 70.0 and g.id % 2 == 0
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
	for g in guards:
		if not g.up() or not g.visible: continue
		var ear: Vector3 = g.eye()
		var passed := Geometry3D.get_closest_point_to_segment(ear, from, to)
		var off := ear.distance_to(passed)
		var home := ear.distance_to(from)
		if home < 75.0: _heard.append([home / 340.0, g, Senses.guess(ear, from, 0.18, _rng), 1.0, "shot"])
		elif off < 170.0:
			var back := passed.lerp(from, _rng.randf_range(0.25, 0.6))
			_heard.append([off / 340.0 + 0.15, g, Senses.guess(ear, back, 0.3, _rng), 1.0, "shot"])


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
	game.disguise.describe(game.state.worn, game.state.elapsed)
	game.cues.play("spotted")
	game.crowd.fright(g.global_position, 18.0, false)
	_tell(g, g.known, true)
	send_runner(g.ward, g.global_position)


func found_body(g: Node3D, r: Dictionary) -> void:
	r.found = true
	g.say("body")
	var at: Vector3 = r.who.global_position
	if r.who.life == r.who.Life.OUT:
		r.wakes = minf(r.wakes, game.state.elapsed + 6.0)
	_tell(g, at, false)
	g.search_at(at, 55.0)
	send_runner(g.ward, at)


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


## The way up to something that is not on the ground, or nothing.
func ladder_to(at: Vector3) -> Dictionary:
	if at.y < 2.0: return {}
	for l: Dictionary in game.marks.of("ladder"):
		if Vector2(l.at.x - at.x, l.at.z - at.z).length() < 8.0: return l
	return {}


## One man leaves the fight for the drum. Stop him and it stays quiet for a
## good while.
func send_runner(ward: String, near: Vector3) -> void:
	if _drums.is_empty() or wards.has(ward) or _runner_wait.has(ward): return
	for g in guards:
		if g.runner and g.up(): return
	var drum := drum_of(ward)
	var best: Node3D
	var score := 1e9
	for g in guards:
		if not g.up() or not g.visible or g.duty.kind == "escort" or g.global_position.y > 5.0: continue
		var d: float = g.global_position.distance_to(near)
		if d > 60.0: continue
		# Nobody turns his back on a blade.
		if g.mind == g.Mind.HUNT and g.away < 16.0: continue
		var s: float = g.global_position.distance_to(drum.at) + (60.0 if g.ranged else 0.0)
		if s < score:
			score = s
			best = g
	if best == null: return
	_runner_wait[ward] = 45.0
	best.runner = true
	best.halt()
	game.note("A runner is making for the war drum.")
	best.say("runner")


## The drum is beaten.
func raise(ward: String, at: Vector3) -> void:
	var again := alarmed_anywhere()
	wards[ward] = WARD_ALARM * game.level().patience
	game.state.tally.raised += 1
	if again or ward == "Jade Palace" or ward == "Red Barracks": raise_city()
	game.note("The drum has raised %s." % ("the whole city" if city > 0.0 else ward_name(ward)))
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
	return guards.any(func(g: Node3D) -> bool: return g.up() and g.mind == g.Mind.HUNT)


func searched() -> bool:
	return guards.any(func(g: Node3D) -> bool: return g.up() and (g.mind == g.Mind.SEARCH or g.mind == g.Mind.CHALLENGE) and g.away < 70.0)


func calm() -> bool:
	return not hunted() and not searched() and not alarmed(game.ward)


func forget_all() -> void:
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
	return {"guards": guards.filter(func(g: Node3D) -> bool: return not g.has_meta("stage")).map(func(g: Node3D) -> Dictionary: return g.pack()), "wards": wards.duplicate(), "city": city, "martial_at": _martial_at}


func unpack(data: Dictionary) -> void:
	wards = data.wards.duplicate()
	city = data.city
	# Escorts are enlisted first. Extra patrols may follow any number of reserves.
	if game.state.fates.get("zhao", "") == "dead":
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
