extends Node3D
## The watch as a body of men: who stands where, what noise reaches whom, who
## runs for the drum, what the drum brings, and how it all dies down.

const Doors := preload("res://game/doors.gd")
const Guard := preload("res://game/watch/guard.gd")
const Senses := preload("res://game/watch/senses.gd")
const Climbs := preload("res://game/watch/climbs.gd")
const Hunt := preload("res://game/watch/hunt.gd")
const Mobile := preload("res://game/mobile.gd")

const WARD_ALARM := 100.0
const CITY_ALARM := 260.0
const RESERVES := 14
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
## The watch fights hand to hand. A crossbow goes to one in three of those who
## stand over the heads of people, and to one in six of those on the ground.
const HIGH := 3.5
const BOWS_UP := 3
const BOWS_BELOW := 6
## Where masters of the inner court stand: a building -> how many of its posts
## they keep, whatever POSTS says, and the rounds that one of them leads. A
## place can name its own under `masters`.
const MASTERS := {
	"lingzhou": {"posts": {"throne": 1, "yamen_hall": 1}, "routes": ["palace_rear"]},
	"border": {"posts": {"command_hall": 1}, "routes": ["headquarters"]},
}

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
var _kept := {}
var _sentries := {true: 0, false: 0}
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
var _active_guards: Array[Node3D] = []
var _drop_keys: Array[String] = []
var _raw_scratch := {"level": 0, "seen": false, "words": "", "left": 0.0, "most": 1.0}
var _alarm_at := Vector3.ZERO
var _alarm_at_time := -999.0
var _report_at := -999.0
var _wave_cd := 0.0
var _wave_pick := 0


func _sync_active(g: Node3D, was: int, now: int) -> void:
	if now != Guard.Mind.CALM and g.up() and guards.has(g):
		if not _active_guards.has(g): _active_guards.append(g)
	elif was != Guard.Mind.CALM and now == Guard.Mind.CALM:
		_active_guards.erase(g)


func setup(of: Node3D) -> void:
	game = of
	var yard: Array = game.world.site.barracks
	barracks = Vector3(yard[0], yard[1], yard[2])
	_alarm_at = Vector3.ZERO
	_alarm_at_time = -999.0
	_report_at = -999.0
	_wave_cd = 0.0
	_wave_pick = 0
	_rng.seed = 77
	climbs = Climbs.new(game)
	hunt = Hunt.new(game)
	calls = game.story.read("calls")
	_drums = game.marks.of("drum").filter(func(d: Dictionary) -> bool: return not game.state.know("cut." + str(d.at)))
	for kind in ["hide", "chest", "hideout", "well"]:
		for m: Dictionary in game.marks.of(kind):
			if game.over(m.at) < 2.0: _spots.append({"at": m.at, "kind": kind, "looked": -999.0})
	for d: Dictionary in game.world.plan.districts: _ward_middle[d.name] = Vector3((d.box[0] + d.box[2]) * 0.5, 0, (d.box[1] + d.box[3]) * 0.5)
	if game.sparring: return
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
			if not _for_master(m.place) and (one_in == 0 or _offered[m.in] % one_in != 0): continue
		_post(m)


## Who will stand there is settled at once, also where nobody can go yet.
func _post(m: Dictionary) -> void:
	var elite: bool = m.has("in") and _for_master(m.place)
	if elite: _kept[m.place] = _kept.get(m.place, 0) + 1
	var bow := false
	if not elite:
		var high: bool = game.over(m.at) > HIGH
		bow = _sentries[high] % (BOWS_UP if high else BOWS_BELOW) == 0
		_sentries[high] += 1
	var row := {"at": m.at, "yaw": m.yaw, "bow": bow, "elite": elite, "in": m.get("in", "")}
	if _shut_off(m.at): _behind.append(row)
	else: _man(row)


func _man(row: Dictionary) -> void:
	_enlist({"kind": "post", "at": row.at, "yaw": row.yaw}, row.at, row.bow, false, row.elite)


func _masters() -> Dictionary:
	return game.world.site.get("masters", MASTERS.get(game.state.place, {}))


func _for_master(place: String) -> bool:
	return _kept.get(place, 0) < int(_masters().get("posts", {}).get(place, 0))


## Ground that nobody gets into yet needs no men. They come when it opens,
## after all others, so that a save finds everybody by the same number.
func _shut_off(at: Vector3) -> bool: return Doors.shut_off(game, at)


func _is_indoors(at: Vector3) -> bool:
	return game.world.has_method("indoors") and (game.world.indoors(at + Vector3(0, 1.0, 0)) or game.world.indoors(at + Vector3(0, 0.35, 0)))


func _room_of(at: Vector3) -> String:
	if not game.world.has_method("indoors") or game.world.get("city") == null: return ""
	var r: String = game.world.city.room_at(at + Vector3(0, 1.0, 0))
	return r if r != "" else game.world.city.room_at(at + Vector3(0, 0.35, 0))


func _in_view(at: Vector3) -> bool:
	var p: Node3D = game.player
	if p == null or p.gone: return false
	var target: Vector3 = at + Vector3(0, 1.3, 0)
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var origin: Vector3 = cam.global_position if cam != null else p.eye()
	var view_fwd: Vector3 = -cam.global_basis.z if cam != null else p.forward()
	var fov_cos: float = cos(deg_to_rad(cam.fov * 0.65 + 15.0)) if cam != null else 0.25
	var max_vis: float = 400.0 if p.scoped else 110.0
	var to: Vector3 = target - origin
	var vis_d2: float = to.length_squared()
	if vis_d2 < max_vis * max_vis and vis_d2 > 1e-6:
		if view_fwd.dot(to / sqrt(vis_d2)) > fov_cos and game.clear(origin, target): return true
	return false


## Whether a spot is safely outside the player's immediate reach, closed room,
## isolated tower, and current field of vision so a guard never pops in.
func can_spawn_at(at: Vector3, min_dist := 30.0) -> bool:
	if _is_indoors(at): return false
	var p: Node3D = game.player
	if p == null or p.gone: return true
	var me: Vector3 = p.global_position
	var d2: float = at.distance_squared_to(me)
	if d2 < min_dist * min_dist: return false
	# Never spawn onto an elevated roof, balcony, 2nd floor, or guard tower near the player.
	if (game.over(at) > 2.2 or at.y > 2.2) and (d2 < 3600.0 or ((game.over(me) > 2.2 or me.y > 2.2) and climbs.same_top(me, at))): return false
	if _in_view(at): return false
	return true


func man_opened() -> void:
	var waiting := _behind
	_behind = []
	for r: Dictionary in waiting:
		var at: Vector3 = r.at if r.has("at") else Vector3(r.points[0][0], 0, r.points[0][2])
		if _shut_off(at) or not _can_man(at): _behind.append(r)
		elif r.has("points"): _beat(r)
		else: _man(r)


## Nobody appears in a room the player is near or can see into. Any other
## room can have its men, as in settle().
func _can_man(at: Vector3) -> bool:
	if not _is_indoors(at): return can_spawn_at(at, 18.0)
	var p: Node3D = game.player
	return p == null or p.gone or at.distance_squared_to(p.global_position) >= 1600.0 and not _in_view(at)


func _beat(r: Dictionary) -> void:
	var points: Array = r.points.map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
	var first: Node3D
	var men := int(r.men)
	var led: bool = men > 1 and r.id in _masters().get("routes", [])
	for i in men:
		# The third man has the bow, and on a wall the second of two.
		var bow: bool = i == 2 or r.tag == "wall" and men == 2 and i == 1
		var off := Vector3(0.7 if i % 2 else -0.7, 0, 0.5 * i)
		var g := _enlist({"kind": "beat", "points": points, "loop": r.loop, "off": off, "id": r.id, "when": r.when, "tag": r.tag}, points[0] + off, bow, i == 0 and men > 2, i == 0 and led)
		if first == null: first = g
		else:
			g.mate = first
			first.mate = g


func _enlist(duty: Dictionary, at: Vector3, bow: bool, chief: bool, elite := false) -> Node3D:
	var g: Node3D = Guard.new()
	add_child(g)
	var tag: String = game.zones.at(at, 0.0).tag
	g.setup(game, _next_id, "palace_master" if elite else "guard_captain" if chief else ("imperial" if tag == "palace" else "guard"), at, _next_id)
	_next_id += 1
	g.duty = duty
	g.arm(bow, chief, elite)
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


## Everyone back on his beat, for a new hour — never teleported next to the
## player, into a closed room they occupy, or onto their guard tower.
func settle() -> void:
	var p: Node3D = game.player
	var me: Vector3 = p.global_position if p != null and not p.gone else Vector3.INF
	var me_room: String = _room_of(me) if me != Vector3.INF else ""
	for g in guards:
		if g.up() and g.visible and g.duty.kind in ["beat", "post"]:
			var dest: Vector3 = game.ways.nearest(g._duty_place())
			if me != Vector3.INF:
				var d2: float = dest.distance_squared_to(me)
				var close: bool = d2 < 196.0
				var same_tower: bool = game.over(dest) > 2.2 and game.over(me) > 2.2 and climbs.same_top(dest, me)
				var dest_in: bool = _is_indoors(dest)
				var same_room: bool = dest_in and me_room != "" and _room_of(dest) == me_room
				if close or same_tower or (dest_in and (d2 < 1600.0 or same_room or _in_view(dest))) or (not dest_in and not can_spawn_at(dest, 18.0)): continue
			g.jump_to(dest)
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
	var mobile := Mobile.on()
	for g: Guard in guards:
		if not g.visible: continue
		g.stride(dt)
		if not g.up(): continue
		if g._swing_span > 0.0 or g._miss_left > 0.0: g.advance_blow(dt)
		g.think_time += dt
		if g.meter > 0.02 and g.away < 90.0: watchers.append(g)
		# Stagger AI sight & patrol ticks by distance and alertness; close combat runs at 10 Hz.
		var every: int
		if g.mind == Guard.Mind.HUNT:
			every = 6 if g.away < 20.0 else (10 if g.away < 45.0 else 18)
		elif g.away < 28.0 or g.mind == Guard.Mind.CHALLENGE or g.meter > 0.05 or g.runner: every = 8
		elif mobile:
			if g.away < 60.0: every = 24 if g.mind == Guard.Mind.CALM else 16
			elif g.away < 120.0: every = 60
			else: every = 120
		elif g.away < 60.0: every = 16 if g.mind == Guard.Mind.CALM else 12
		elif g.away < 120.0: every = 36
		else: every = 72
		if (_turn + g.id) % every == 0:
			# One decision can span several different impact speeds.
			g.think(g.think_time)
			g.think_time = 0.0
		if g.striking >= 0.0 and not g.using_bow(): swinging = true
	if not _heard.is_empty(): _hear(dt)
	hunt.tick(dt)
	if not unrest.is_empty():
		var dt_hr: float = dt / 60.0
		for w: String in unrest:
			var v: float = float(unrest[w]) - dt_hr
			unrest[w] = v
			if v <= 0.0: _drop_keys.append(w)
		if not _drop_keys.is_empty():
			for w: String in _drop_keys: unrest.erase(w)
			_drop_keys.clear()
	# Think, hearing and pursuit can all change minds within this tick.
	var hunting := false
	var active := false
	for i in range(_active_guards.size() - 1, -1, -1):
		var g: Variant = _active_guards[i]
		if not is_instance_valid(g) or g.is_queued_for_deletion() or g.mind == Guard.Mind.CALM or not g.up():
			_active_guards.remove_at(i)
			continue
		active = true
		if g.mind == Guard.Mind.HUNT:
			hunting = true
			if not g.alone and g.seen: _note_disturbance(g.known)
	if active or alarmed_anywhere() or _peak > 0 or _shown > 0 or crime.until > game.state.elapsed:
		if _turn % 6 == 0: _lie_low(dt * 6.0, hunting)
	if not hunting:
		if city > 0.0: city = maxf(0.0, city - dt)
		if not wards.is_empty():
			for w: String in wards:
				var v: float = float(wards[w]) - dt
				wards[w] = v
				if v <= 0.0: _drop_keys.append(w)
			if not _drop_keys.is_empty():
				for w: String in _drop_keys:
					wards.erase(w)
					if not alarmed_anywhere(): game.note("The alarm is over.")
				_drop_keys.clear()
	if not _runner_wait.is_empty():
		for w: String in _runner_wait:
			var v: float = float(_runner_wait[w]) - dt
			_runner_wait[w] = v
			if v <= 0.0: _drop_keys.append(w)
		if not _drop_keys.is_empty():
			for w: String in _drop_keys: _runner_wait.erase(w)
			_drop_keys.clear()
	_reinforce(dt)
	if _turn % 60 == 0: _roster()
	# Story notoriety must never send an extra sentry into a training
	# roster, or count a distant post as the last enemy in a round.
	if not game.sparring and _turn % 60 == 30:
		_keep_places()
		_answer_talk()


## Men whose hours are over go in, others come out, both out of sight.
func _roster() -> void:
	if not _behind.is_empty(): man_opened()
	for g in guards:
		if g.duty.kind != "beat" or not g.up(): continue
		var on: bool = game.state.between(game.state.hour, g.duty.when[0], g.duty.when[1])
		# The general took the wards' patrols back to the walls.
		if g.duty.tag == "city" and game.state.fates.get("wu", "") == "persuaded": on = false
		if g.visible == on: continue
		if g.active(): continue
		var check_at: Vector3 = game.ways.nearest(g.duty.points[0]) if on else g.global_position
		if can_spawn_at(check_at, 35.0):
			g.visible = on
			g.body.collision_layer = g.LAYER if on else 0
			if on: g.jump_to(check_at)
			else: g.halt()


## Takes men off their rounds to stand by a perch that was used twice, or by a
## chest of evidence, and sends them back when it is forgotten.
func _keep_places() -> void:
	var want: Array = hunt.to_be_watched()
	if not game.state.evidence.is_empty(): want.append(game.state.evidence.at)
	for g in guards:
		if not g.duty.has("was"): continue
		var keeps: Vector3 = g.duty.keeps
		var needed := false
		for p: Vector3 in want:
			if p.distance_squared_to(keeps) < 9.0:
				needed = true
				break
		if not needed:
			g.duty = g.duty.was
			if g.up() and not g.active(): g.halt()
	for at: Vector3 in want:
		var have := 0
		for g in guards:
			if g.up() and g.duty.has("keeps") and g.duty.keeps.distance_squared_to(at) < 9.0: have += 1
		if have >= 2: continue
		var best: Node3D
		var best_d2 := INF
		for g in guards:
			if not g.up() or not g.visible or g.active() or g.runner or g.has_meta("stage") or g.duty.kind != "beat" or g.duty.tag != "city": continue
			var d2: float = g.global_position.distance_squared_to(at)
			if d2 < best_d2:
				best_d2 = d2
				best = g
		if best == null: return
		var way: Dictionary = climbs.way_to(at)
		var out := Vector3(sin(at.x + have * 2.0), 0, cos(at.x + have * 2.0))
		# One on it and one under it, or both beside it.
		var foot: Vector3 = way.at if way.has("at") else at
		var stand: Vector3 = at if have == 0 and way.has("at") else game.ways.nearest(foot + out * 2.6)
		if stand.distance_squared_to(foot) > 81.0 and stand != at: return
		best.duty = {"kind": "post", "at": stand, "yaw": atan2(out.x, out.z), "keeps": at, "was": best.duty}
		best.halt()


## What talk of a ghost brings: more men about, in threes where there is fear,
## and lamps that do not stay out.
func _answer_talk() -> void:
	var fear: float = legend("fear")
	var known: float = legend("known")
	var extra: Array[Node3D] = []
	for g in guards:
		if g.duty.has("extra") and g.up(): extra.append(g)
	var posts: int = roundi(known * 8.0)
	for g: Node3D in extra:
		if g.duty.kind == "post": posts -= 1
		if not g.active() and can_spawn_at(g.global_position, 45.0) and (fear < 0.2 if g.duty.kind == "beat" else posts < 0): stand_down(g)
	if posts > 0 and extra.size() < 20:
		var spots: Array = []
		for m: Dictionary in game.marks.of("post"):
			if m.at.y < 2.0 and game.zones.at(m.at, 0.0).tag == "street" and not _is_indoors(m.at) and can_spawn_at(m.at, 45.0): spots.append(m)
		if not spots.is_empty():
			var m: Dictionary = spots[_rng.randi() % spots.size()]
			var m_at: Vector3 = m.at
			var taken_spot := false
			for g in guards:
				if g.duty.kind == "post" and g.duty.at.distance_squared_to(m_at) < 36.0:
					taken_spot = true
					break
			if not taken_spot: _enlist({"kind": "post", "at": m_at, "yaw": m.yaw, "extra": true}, m_at, false, false)
	if fear > 0.4 and extra.size() < 20:
		for g in guards:
			if g.duty.kind != "beat" or g.duty.tag != "city" or g.duty.has("extra") or not g.up() or not g.visible or g.mate == null: continue
			var spawn_at: Vector3 = game.ways.nearest(g.global_position + Vector3(0.8, 0, 0.8))
			if _is_indoors(spawn_at) or not can_spawn_at(spawn_at, 45.0): continue
			var threes := false
			var gid: Variant = g.duty.id
			for o in guards:
				if o.duty.has("extra") and o.duty.kind == "beat" and o.duty.id == gid:
					threes = true
					break
			if threes: continue
			var duty: Dictionary = g.duty.duplicate()
			duty.extra = true
			duty.off = Vector3(0, 0, 1.2)
			var third := _enlist(duty, spawn_at, false, false)
			third._step = g._step
			third.mate = g
			break
	if known > 0.3 and game.world.night > 0.4:
		var r2: float = (40.0 * known) * (40.0 * known)
		for o: Dictionary in oddities:
			if o.kind != "lamp" or o.seen: continue
			var o_at: Vector3 = o.at
			for g in guards:
				if g.up() and g.visible and g.mind == Guard.Mind.CALM and g.duty.kind != "escort" and not g.has_meta("stage") and g.global_position.distance_squared_to(o_at) < r2 and climbs.way_to(g.global_position).is_empty():
					o.seen = true
					g._know(game.ways.nearest(o_at))
					g._spot = o
					g.turn_to(Guard.Mind.CURIOUS)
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
	if kind == "step" or kind == "land":
		step_loud = loud
		step_at = game.state.elapsed
	elif kind == "stone" or kind == "impact": _break_lamp(at, at, 0.7)
	elif kind == "shot" or kind == "boom" or kind == "cracker": game.riding.heard(at, loud, kind)
	var loud2: float = loud * loud
	var rain: float = game.world.rain
	var check_walls: bool = loud < 60.0
	var at_hi := at + Vector3(0, 0.6, 0)
	var any_heard := false
	for g in guards:
		if g == by or not g.up() or not g.visible: continue
		var g_pos: Vector3 = g.global_position
		var d2: float = g_pos.distance_squared_to(at)
		if d2 > loud2: continue
		var g_eye: Vector3 = g.eye()
		var walls: bool = d2 > 16.0 and check_walls and not game.clear(g_eye, at_hi)
		var how: float = Senses.heard(g_eye, at, loud, walls, rain)
		if how > 0.02:
			_heard.append([sqrt(d2) / 340.0, g, Senses.guess(g_pos, at, 0.08, _rng), how, kind])
			any_heard = true
	if any_heard and kind == "scream":
		_report_at = game.state.elapsed
		if alarmed_anywhere() or _scaled_heat(_raw(false)).level >= 2: _note_disturbance(at)
	elif any_heard and alarmed_anywhere() and kind in ["shout", "boom", "cracker", "shot"]:
		_note_disturbance(at)


## A supersonic bullet cracks along its whole way. Whoever it passes hears that
## louder than the muzzle and looks for the shooter along the wrong line. Only
## men close to the rifle hear where it stood.
func shot(from: Vector3, to: Vector3) -> void:
	_break_lamp(from, to, 0.28)
	game.riding.heard(from, 90.0, "shot")
	game.riding.heard(to, 14.0, "crack")
	var heard: Array = []
	var near: Variant = null
	var near_d2 := INF
	var crier: Node3D
	var crier_d2 := INF
	for g in guards:
		if not g.up() or not g.visible: continue
		var ear: Vector3 = g.eye()
		var passed := Geometry3D.get_closest_point_to_segment(ear, from, to)
		var off2: float = ear.distance_squared_to(passed)
		var home2: float = ear.distance_squared_to(from)
		if home2 < 5625.0:
			var guess: Vector3 = hunt.likely(Senses.guess(ear, from, 0.18, _rng))
			_heard.append([sqrt(home2) / 340.0, g, guess, 1.0, "shot"])
			heard.append(g)
			# The nearest of them is believed.
			var gd2: float = guess.distance_squared_to(from)
			if gd2 < near_d2:
				near_d2 = gd2
				near = guess
			var cd2: float = g.global_position.distance_squared_to(to)
			if cd2 < crier_d2:
				crier_d2 = cd2
				crier = g
		elif off2 < 28900.0:
			heard.append(g)
			var back := passed.lerp(from, _rng.randf_range(0.25, 0.6))
			_heard.append([sqrt(off2) / 340.0 + 0.15, g, Senses.guess(ear, back, 0.3, _rng), 1.0, "shot"])
			var cd2: float = g.global_position.distance_squared_to(to)
			if cd2 < crier_d2:
				crier_d2 = cd2
				crier = g
	if heard.is_empty(): return
	_note_disturbance(near if near != null else to)
	alert_ward(game.world.district(to), "shot")
	hunt.shot(from, to, heard, near)
	if heard.size() > 3: send_runner(crier.ward, crier.global_position)


## A lamp on the way of a bullet, or where a stone came down, goes out.
func _break_lamp(a: Vector3, b: Vector3, reach: float) -> bool:
	if game.world.night < 0.05: return false
	var min_x: float = minf(a.x, b.x) - reach
	var max_x: float = maxf(a.x, b.x) + reach
	var min_y: float = minf(a.y, b.y) - reach
	var max_y: float = maxf(a.y, b.y) + reach
	var min_z: float = minf(a.z, b.z) - reach
	var max_z: float = maxf(a.z, b.z) + reach
	var reach2: float = reach * reach
	var lamps: Array = game.world.lamps
	for i: int in lamps.size():
		var lamp: Dictionary = lamps[i]
		if not lamp.lit: continue
		var lat: Vector3 = lamp.at
		if lat.x < min_x or lat.x > max_x or lat.z < min_z or lat.z > max_z or lat.y < min_y or lat.y > max_y: continue
		if Geometry3D.get_closest_point_to_segment(lat, a, b).distance_squared_to(lat) < reach2:
			game.reach.douse(i)
			return true
	return false


## Draws one or two men who are close and have nothing better to do. The
## others hear a fellow whistling.
func whistle(at: Vector3) -> int:
	var near: Array[Node3D] = []
	for g in guards:
		if not g.up() or not g.visible or g.runner or g.held_by or g.duty.kind == "escort": continue
		if g.mind != Guard.Mind.CALM and g.mind != Guard.Mind.CURIOUS and g.mind != Guard.Mind.RETURN: continue
		var pos: Vector3 = g.global_position
		if absf(pos.y - at.y) < 4.0 and pos.distance_squared_to(at) < 196.0: near.append(g)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	# The second only comes if he is of the same round.
	var come: Array = near.slice(0, 1)
	if near.size() > 1 and near[1] == near[0].mate: come.append(near[1])
	for g: Node3D in come: _heard.append([0.15, g, at, 0.4, "whistle"])
	return come.size()


func _hear(dt: float) -> void:
	# Deliver simultaneous sounds in arrival order. Replies wait until next tick.
	var n: int = _heard.size()
	var i := 0
	while i < n:
		var row: Array = _heard[i]
		row[0] -= dt
		if row[0] <= 0.0:
			_heard.remove_at(i)
			n -= 1
			if is_instance_valid(row[1]) and row[1].up():
				row[1].hear(game.ways.nearest(row[2]), row[3], row[4])
		else:
			i += 1


## Words over a man's head and in the ears of his friends.
func call_out(g: Node3D, what: String) -> void:
	var now: float = game.state.elapsed
	if now < _spoke.get(what, -9.0) + 2.5 or now < _spoke.get(g.id, -9.0) + 1.5: return
	_spoke[what] = now
	_spoke[g.id] = now
	var lines: Array = calls.get(what, [])
	if lines.is_empty(): return
	var loud := what.trim_prefix("master_") in ["hunt", "body", "challenge", "unreachable", "woke"]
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
		var g_pos: Vector3 = g.global_position
		for other in guards:
			if other != g and other.alone and other.up() and other.mind != Guard.Mind.HUNT and other.global_position.distance_squared_to(g_pos) < 1600.0: other.spot()
		return
	game.disguise.describe(game.state.worn, game.state.elapsed, game.disguise.remember_secs(game.state))
	game.disguise.mark_wanted(game.state.worn, game.state)
	game.cues.play("spotted")
	game.crowd.fright(g.global_position, 18.0, false)
	_note_disturbance(g.known)
	_tell(g, g.known, true)
	send_runner(g.ward, g.global_position)


func found_body(g: Node3D, r: Dictionary) -> void:
	if game.bodies.unreported(r): return
	var news: bool = game.bodies.find(r)
	var at: Vector3 = r.who.global_position
	var around2: float = game.bodies.AROUND * game.bodies.AROUND
	var lying: Array[Dictionary] = []
	for o: Dictionary in game.bodies.rows:
		if o.found and not o.hidden and o.who.global_position.distance_squared_to(at) < around2: lying.append(o)
	g.say("body")
	# Those who only sleep are shaken awake one after the other.
	var n := 0
	var dead := 0
	for o: Dictionary in lying:
		if o.who.life == o.who.Life.OUT:
			o.wakes = minf(o.wakes, game.state.elapsed + 6.0 + n * 4.0)
			n += 1
		elif o.who.life == o.who.Life.DEAD:
			dead += 1
	if not news:
		# He looks about. There is no new alarm for what is known or long past.
		if g.mind != Guard.Mind.HUNT: g.search_at(at, 20.0, "A guard found a body")
		return
	# One who is dead they look for whoever did it, harder than for one who sleeps.
	if dead > 0: _accuse(2, "They found %d bodies." % dead if dead > 1 else ("They found a dead guard." if r.who.is_in_group("watch") else "They found a body."), false)
	alert_ward(game.world.district(at), "body")
	_tell(g, at, false)
	# With the man before him he does not stop to look for him.
	if g.mind != Guard.Mind.HUNT: g.search_at(at, 55.0, "A guard found a body")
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
	var p_chest: Vector3 = p.chest()
	var p_crouched: bool = p.crouched
	var p_speed: float = p.speed()
	var light: float = game.light_on_player
	for g in guards:
		if g == whom or not g.up() or not g.visible or g.away > 45.0 or g.held_by or g.alone: continue
		var g_eye: Vector3 = g.eye()
		if Senses.sight(g_eye, g.forward(), p_chest, light, p_crouched, p_speed, 0.6) < 0.06 or not game.clear(g_eye, p_chest): continue
		saw = true
		g.spot()
	var stars: int = (4 if dead else 2) if watchman else (3 if dead and not game.culprit(whom) else 2)
	if saw:
		_note_disturbance(whom.global_position)
		_accuse(stars, "A guard saw you %s %s." % ["kill" if dead else "attack", "a guard" if watchman else ("a thief" if game.culprit(whom) else "somebody")])
	for who: Node3D in game.around(p.global_position, 20.0):
		if who != whom and who.is_in_group("townsfolk") and who.up() and sees(who): who.fright(whom.global_position, true)


func _accuse(stars: int, words: String, knows := true) -> void:
	if knows: game.disguise.mark_wanted(game.state.worn, game.state)
	if stars >= int(crime.stars) or crime.until < game.state.elapsed: crime = {"stars": stars, "until": game.state.elapsed + 75.0 * game.level().patience, "words": words}


## Somebody of the street reached a guard with it.
func reported(at := Vector3.INF, by: Node3D = null) -> void:
	_accuse(2, "Somebody told the guards about you.")
	game.note("A witness has told a guard about you.")
	_report_at = game.state.elapsed
	if at == Vector3.INF: return
	_note_disturbance(at)
	var center: Vector3 = by.global_position if by != null and is_instance_valid(by) else at
	for g in guards:
		if g == by or not g.up() or not g.visible or g.alone or g.active() or g.runner or g.duty.kind == "escort" or g.has_meta("stage"): continue
		if game.over(g.global_position) >= 2.5: continue
		if g.global_position.distance_squared_to(center) <= 3025.0:
			g.search_at(at, 45.0, "A witness told the guards")


## Is this one of the street looking at the player?
func sees(who: Node3D) -> bool:
	var p: Node3D = game.player
	if p.hidden or p.gone or game.light_on_player <= 0.12: return false
	var to: Vector3 = p.global_position - who.global_position
	var d2: float = to.length_squared()
	return (d2 < 2.25 or who.forward().dot(to) > 0.1 * sqrt(d2)) and game.clear(who.eye(), p.chest())


## Those of the street who are on their way to a guard.
func tellers() -> Array:
	var out: Array = []
	for w: Variant in game.crowd.people:
		if is_instance_valid(w) and not w.is_queued_for_deletion() and w.up() and w.mood == w.Mood.TELL: out.append(w)
	for w: Variant in game.riding.folk:
		if is_instance_valid(w) and not w.is_queued_for_deletion() and w.up() and w.mood == w.Mood.TELL: out.append(w)
	return out


func count_eyes() -> void:
	var p: Node3D = game.player
	eyes = {"guards": 0, "people": 0}
	if p.hidden or p.gone: return
	var p_pos: Vector3 = p.global_position
	var p_chest: Vector3 = p.chest()
	var p_crouched: bool = p.crouched
	var p_speed: float = p.speed()
	var light: float = game.light_on_player
	for who: Node3D in game.around(p_pos, 40.0):
		if not who.up() or who.held_by or who.get("alone") == true: continue
		if who.is_in_group("watch"):
			var w_eye: Vector3 = who.eye()
			if Senses.sight(w_eye, who.forward(), p_chest, light, p_crouched, p_speed, 0.0) > 0.02 and game.clear(w_eye, p_chest): eyes.guards += 1
		elif who.is_in_group("townsfolk") and who.away < 18.0 and sees(who): eyes.people += 1


# Shouting carries thirty metres, and a moment passes before anybody moves.
func _tell(g: Node3D, at: Vector3, hunt: bool) -> void:
	var g_pos: Vector3 = g.global_position
	var max_d2: float = 1156.0 if hunt else 484.0
	for other in guards:
		if other == g or not other.up() or not other.visible: continue
		var d2: float = other.global_position.distance_squared_to(g_pos)
		if d2 < max_d2: _heard.append([0.5 + sqrt(d2) / 60.0, other, at, 1.0, "shout"])


func lost(g: Node3D) -> void:
	for other: Variant in _active_guards:
		if is_instance_valid(other) and other != g and other.mind == Guard.Mind.HUNT and other.seen: return
	game.cues.play("lost")


func drum_of(ward: String) -> Dictionary:
	var at: Vector3 = _ward_middle.get(ward, Vector3.ZERO)
	var best: Dictionary = _drums[0]
	var best_d2: float = best.at.distance_squared_to(at)
	for d: Dictionary in _drums:
		var d2: float = d.at.distance_squared_to(at)
		if d2 < best_d2:
			best_d2 = d2
			best = d
	return best


## A chest was carried somewhere else, and is looked into there.
func moved(from: Vector3, to: Vector3) -> void:
	for s: Dictionary in _spots:
		if s.kind == "chest" and s.at.distance_squared_to(from) < 0.09: s.at = to


## The way up to something that is not on the ground, or nothing.
func ladder_to(at: Vector3) -> Dictionary:
	if at.y < 2.0: return {}
	for l: Dictionary in game.marks.of("ladder"):
		var dx: float = l.at.x - at.x
		var dz: float = l.at.z - at.z
		if dx * dx + dz * dz < 64.0: return l
	return {}


## One man leaves the fight for the drum. Stop him and it stays quiet for a
## good while.
func send_runner(ward: String, near: Vector3) -> void:
	if game.sparring or _drums.is_empty() or wards.has(ward) or _runner_wait.has(ward): return
	for g in guards:
		if g.runner and g.up(): return
	var drum := drum_of(ward)
	var drum_at: Vector3 = drum.at
	var best: Node3D
	var score := 1e9
	for g in guards:
		if not g.up() or not g.visible or g.alone or g.duty.kind == "escort" or game.over(g.global_position) > 5.0: continue
		# The toll and wagon detail must defend their post. Sending one
		# to a distant drum takes the objective out of the fight. Other
		# patrols can still carry the alarm, including when combat starts.
		if g.has_meta("guard_post") or g.has_meta("stage") and not g.active(): continue
		var g_pos: Vector3 = g.global_position
		if g_pos.distance_squared_to(near) > 3600.0: continue
		# Nobody turns his back on a blade.
		if g.mind == Guard.Mind.HUNT and g.away < 16.0: continue
		var s: float = g_pos.distance_to(drum_at) + (60.0 if g.ranged or g.master else 0.0)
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
		if g.up() and g.visible and (g.ward == ward or city > 0.0) and g.duty.kind != "escort" and g.global_position.distance_squared_to(at) < 8100.0 and not g.active(): g.search_at(at, 40.0)
	var men := 2 if game.state.fates.has("wu") else 5
	if city > 0.0: men += 2
	_note_disturbance(at)
	_turn_out(men, at)
	_wave_cd = 16.0 if city > 0.0 else 24.0


func raise_city() -> void:
	city = CITY_ALARM * game.level().patience


func _note_disturbance(at: Vector3) -> void:
	if game == null or at == Vector3.INF: return
	_alarm_at = at
	_alarm_at_time = game.state.elapsed


## Picks a ground-level spawn origin outside the player's immediate field of
## vision and closed rooms/towers so reserves run in from off-screen instead
## of materializing beside the player. Prefers the barracks when nearby and out
## of view; otherwise picks among the closest reachable off-screen streets.
func _reserve_origin(target: Vector3) -> Variant:
	var goal: Vector3 = hunt.on_ground(target) if game.over(target) > 2.2 else target
	var goal_on: Vector3 = game.ways.nearest(goal)
	var home: Vector3 = game.ways.nearest(barracks)
	if home.distance_to(target) <= 135.0 and game.over(home) < 2.0 and not _shut_off(home) and not _is_indoors(home) and can_spawn_at(home, 32.0):
		var home_path: PackedVector3Array = game.ways.find(home, goal_on)
		if not home_path.is_empty() and home_path[-1].distance_squared_to(goal_on) <= 225.0:
			return home
	var candidates: Array[Vector3] = []
	for r: Dictionary in game.world.plan.routes:
		if r.get("tag", "") == "wall" or r.points.is_empty(): continue
		var n: int = r.points.size()
		for idx in [0, n / 2, n - 1]:
			var p: Array = r.points[idx]
			if float(p[1]) < 2.0: candidates.append(Vector3(p[0], p[1], p[2]))
	for m: Dictionary in game.marks.of("post"):
		if m.at.y < 2.0 and game.zones.at(m.at, 0.0).rank == 0: candidates.append(m.at)
	var scored: Array = []
	for raw: Vector3 in candidates:
		var spot: Vector3 = game.ways.nearest(raw)
		if spot.distance_squared_to(raw) > 16.0 or game.over(spot) >= 1.8 or _shut_off(spot) or _is_indoors(spot): continue
		if not can_spawn_at(spot, 36.0): continue
		var d: float = spot.distance_to(target)
		if d < 28.0: continue
		# Prefer a close off-screen street/gate approach (roughly 45-95 m) so reserves arrive briskly.
		var score: float = absf(d - 68.0) if (d >= 45.0 and d <= 95.0) else (27.0 + minf(absf(d - 45.0), absf(d - 95.0)) * 1.5)
		scored.append([score, spot])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var picks: Array[Vector3] = []
	var best_score := INF
	for row: Array in scored:
		var s: float = float(row[0])
		if not picks.is_empty() and s > best_score + 45.0: break
		var spot: Vector3 = row[1]
		var too_close := false
		for prev: Vector3 in picks:
			if prev.distance_squared_to(spot) < 324.0:
				too_close = true
				break
		if too_close: continue
		var path: PackedVector3Array = game.ways.find(spot, goal_on)
		if path.is_empty() or path[-1].distance_squared_to(goal_on) > 225.0: continue
		if picks.is_empty(): best_score = s
		picks.append(spot)
		if picks.size() >= 3: break
	if picks.is_empty(): return null
	var chosen: Vector3 = picks[_wave_pick % picks.size()]
	_wave_pick += 1
	return chosen


func _reclaim_reserves(at: Vector3, include_stale := true) -> void:
	var now: float = game.state.elapsed
	for g in guards.duplicate():
		if g.duty.kind != "reserve" or not g.up() or not g.visible or g.mind == Guard.Mind.HUNT: continue
		var d2: float = g.global_position.distance_squared_to(at)
		var stale: bool = include_stale and d2 > 22500.0 and can_spawn_at(g.global_position, 60.0)
		var stranded := false
		if not stale and g.has_meta("reserve_at"):
			var age: float = now - float(g.get_meta("reserve_at"))
			var start_d: float = float(g.get_meta("reserve_start_d"))
			var cur_d: float = sqrt(d2)
			if age > 18.0 and cur_d > 35.0 and (not g.walking() or cur_d >= start_d - 6.0) and can_spawn_at(g.global_position, 32.0):
				stranded = true
		if stale or stranded: stand_down(g)


## Reserves form up out of sight (nearby barracks yard by default, or an
## off-screen reachable street approach) and run in on foot.
func _turn_out(men: int, at: Vector3) -> void:
	# Reclaim stale or stranded off-screen reserves left far behind or unable to reach the target.
	_reclaim_reserves(at)
	var out := 0
	var reserve_masters := 0
	for g in guards:
		if g.duty.kind == "reserve" and g.up() and g.visible:
			out += 1
			if g.master: reserve_masters += 1
	var need: int = mini(men, RESERVES - out)
	if need <= 0: return
	var origin: Variant = _reserve_origin(at)
	if origin == null: return
	var base: Vector3 = origin
	var first: Node3D
	var brisk: bool = hunted() or alarmed_anywhere()
	var travel_secs: float = maxf(75.0, base.distance_to(at) / 2.6 + 35.0)
	for i in need:
		var slot: Vector3 = game.ways.nearest(base + Vector3(i % 3 * 1.5, 0, int(i / 3.0) * 1.5))
		if game.over(slot) >= 2.0 or _is_indoors(slot) or not can_spawn_at(slot, 30.0): slot = base
		var elite: bool = i == 0 and city > 0.0 and not game.sparring and reserve_masters < 2
		var bow: bool = not elite and i % 5 == 3
		var g := _enlist({"kind": "reserve"}, slot, bow, i == 0, elite)
		g.set_meta("reserve_at", game.state.elapsed)
		g.set_meta("reserve_start_d", slot.distance_to(at))
		if elite: reserve_masters += 1
		if first == null: first = g
		else: g.mate = first
		g.search_at(at, travel_secs)
		if brisk: g.go(at, 4.4 if elite else (4.1 if i == 0 else 3.8), true)


## Dispatches ongoing reinforcement waves toward the last reported disturbance
## during active alarms or open trouble, pausing cleanly while hidden/sheltered.
func _reinforce(dt: float) -> void:
	if _wave_cd > 0.0: _wave_cd = maxf(0.0, _wave_cd - dt)
	if game.sparring or game.player == null or game.player.gone: return
	if _alarm_at_time < -100.0 or game.state.elapsed - _alarm_at_time > 35.0: return
	if cooling() >= HIDDEN or sheltered(): return
	if _wave_cd > 0.0: return
	_reclaim_reserves(_alarm_at, false)
	var level: int = _scaled_heat(_raw(false)).level
	var target := 0
	if city > 0.0 or level >= 5: target = 10
	elif level >= 4: target = 7
	elif not wards.is_empty() or level >= 3: target = 5
	elif level >= 2 and (game.state.elapsed - _report_at <= 25.0 or not tellers().is_empty()): target = 4
	if target <= 0: return
	var local_active := 0
	var idle_near: Array = []
	for g in guards:
		if not g.up() or not g.visible or g.alone or g.duty.kind == "escort": continue
		var d2: float = g.global_position.distance_squared_to(_alarm_at)
		if d2 <= 12100.0 and (g.mind == Guard.Mind.HUNT or g.mind == Guard.Mind.SEARCH):
			local_active += 1
		elif d2 <= 13225.0 and not g.active() and not g.runner and not g.has_meta("stage") and not g.has_meta("guard_post") and game.over(g.global_position) < 2.2:
			idle_near.append([d2, g])
	if local_active >= target:
		_wave_cd = 4.0
		return
	idle_near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for row: Array in idle_near:
		if local_active >= target: break
		var g: Node3D = row[1]
		g.search_at(_alarm_at, 55.0)
		g.go(_alarm_at, 3.8, true)
		local_active += 1
	if local_active < target:
		_turn_out(mini(4, target - local_active), _alarm_at)
	_wave_cd = 16.0 if city > 0.0 else 24.0


## A departing scene actor can stay on screen after leaving the watch.
func dismiss(g: Node3D) -> void:
	guards.erase(g)
	_active_guards.erase(g)
	g.remove_from_group("watch")


func stand_down(g: Node3D) -> void:
	dismiss(g)
	game.ways.forget(g)
	g.queue_free()


func ward_name(ward: String) -> String:
	return ward if ward.begins_with("The ") else "the " + ward


func alarmed(ward: String) -> bool:
	return city > 0.0 or wards.has(ward)


func alarmed_anywhere() -> bool:
	return city > 0.0 or not wards.is_empty()


func hunted() -> bool:
	for g: Variant in _active_guards:
		if is_instance_valid(g) and g.mind == Guard.Mind.HUNT and g.up(): return true
	return false


## By the watch, and not only by some who fight for themselves.
func wanted() -> bool:
	for g: Variant in _active_guards:
		if is_instance_valid(g) and g.mind == Guard.Mind.HUNT and not g.alone and g.up(): return true
	return false


func searched() -> bool:
	for g: Variant in _active_guards:
		if is_instance_valid(g) and g.away < 70.0 and (g.mind == Guard.Mind.SEARCH and g.about_him or g.mind == Guard.Mind.CHALLENGE) and g.up(): return true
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
	var inside := false
	if p.hidden:
		var hiding_at: Vector3 = p.hiding_at
		for r: Dictionary in game.chests.rows:
			if game.chests.is_stash(r) and r.at.distance_squared_to(hiding_at) < 1.0:
				inside = true
				break
		if not inside and game.healing.su_closet_open():
			var closet: Variant = game.healing.su_closet_at()
			if closet != null and closet.distance_squared_to(hiding_at) < 2.25:
				inside = true
	if not inside and not game.at_home() and not game.at_the_farm() and not game.healing.at_su_closet(): return false
	var now: float = game.state.elapsed
	for g: Variant in _active_guards:
		if not is_instance_valid(g) or not g.active() or not g.up(): continue
		if g.seen or now - g.known_at < 2.0 or g.known.distance_squared_to(at) < 144.0: return false
	return true


## How many times as fast the search dies down now: in a place of his own, in
## any hiding place, or only out of everybody's sight.
func cooling() -> float:
	if sheltered(): return HOME
	if game.player.gone or eyes.guards + eyes.people > 0: return 1.0
	var now: float = game.state.elapsed
	for g: Variant in _active_guards:
		if not is_instance_valid(g) or not g.active() or not g.up(): continue
		if g.seen or now - g.known_at < 2.0: return 1.0
	return HIDDEN if game.player.hidden else UNSEEN


## Those he has won over send the watch the wrong way: so much faster it gives up.
func helped() -> float:
	var out := 1.0
	for fact: String in game.world.site.helpers: if game.state.know(fact): out = maxf(out, float(game.world.site.helpers[fact]))
	return out


## Effective cooling boost from allies: only applies while actually hidden or
## sheltered (not walking openly in the street) and softened for high-heat chases.
func _help_boost(fast: float) -> float:
	if fast < HIDDEN: return 1.0
	var h: float = helped()
	return 1.0 + (h - 1.0) * 0.5 if h > 1.0 else 1.0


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
		var out: Array[Node3D] = []
		for g: Variant in _active_guards:
			if is_instance_valid(g) and g.up() and g.mind == Guard.Mind.SEARCH and g.about_him: out.append(g)
		out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.away > b.away)
		for i in int(out.size() / 3.0): out[i]._left = 0.0
	_shown = shown


func _lie_low(dt: float, hunting: bool) -> void:
	_count_down()
	var fast := cooling()
	if fast <= 1.0: return
	fast *= _help_boost(fast)
	var more := dt * (fast - 1.0)
	for g: Variant in _active_guards:
		if not is_instance_valid(g): continue
		if g.mind == Guard.Mind.HUNT: g.known_at -= more
		elif g.mind == Guard.Mind.SEARCH: g._left -= more
	crime.until -= more
	if game.disguise.wanted_until > 0.0:
		game.disguise.wanted_until = maxf(0.0, game.disguise.wanted_until - more)
	if hunting: return
	city = maxf(0.0, city - more)
	for w: String in wards: wards[w] -= more
	var now: float = game.state.elapsed
	for k: String in game.disguise.described.keys():
		var left: float = float(game.disguise.described[k]) - now
		if left > 0.0 and left <= game.disguise.REMEMBERED + 1.0:
			game.disguise.described[k] = maxf(now, float(game.disguise.described[k]) - more)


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
	var elapsed: float = game.state.elapsed
	for g: Variant in _active_guards:
		# Robbers and duelists are no matter of the law.
		if not is_instance_valid(g) or g.mind == Guard.Mind.CALM or g.alone or not g.up(): continue
		match g.mind:
			Guard.Mind.HUNT:
				hunters += 1
				sees = sees or g.seen
				gap = minf(gap, elapsed - g.known_at)
			Guard.Mind.CHALLENGE when g.away < 40.0: asks = true
			Guard.Mind.SEARCH when g.away < 70.0 and g.about_him:
				looks = true
				why = g.cause
				left = maxf(left, g._left)
	var out: Dictionary
	if words:
		out = {"level": 0, "seen": sees, "words": "", "left": 0.0, "most": 1.0}
	else:
		out = _raw_scratch
		out.level = 0
		out.seen = sees
		out.words = ""
		out.left = 0.0
		out.most = 1.0
	var loud := alarmed(game.ward)
	if hunters > 0: out.level = 2 if hunters < 3 else 3
	elif asks or looks: out.level = 1
	if loud: out.level = 5 if city > 0.0 else (4 if hunters > 0 else 3)
	# What was seen or told counts for as long as they look for him.
	if crime.until > elapsed and (out.level > 0 or hunters > 0): out.level = maxi(out.level, crime.stars)
	if out.level == 0: return out
	out.why = crime.words if crime.until > elapsed else ""
	if sees: out.words = "They see you. Run or fight."
	else:
		var search: float = 50.0 * game.level().patience
		if hunters > 0: left = maxf(0.0, 14.0 - gap) + search
		out.left = left + (maxf(city, wards.get(game.ward, 0.0)) if loud else 0.0)
		if not words: return out
		out.most = search + 14.0 + ((CITY_ALARM if city > 0.0 else WARD_ALARM) * game.level().patience if loud else 0.0)
		if hunters > 0: out.words = "They lost sight of you. Get away."
		elif asks: out.words = "A guard is coming to question you."
		elif looks: out.words = (why if not why.is_empty() else "A guard is looking for you") + ". Stay out of sight."
		else: out.words = "%s alarm. Stay out of sight." % ("City" if city > 0.0 else "District")
		var fast := cooling()
		if fast > 1.0 and not asks: out.words = {HOME: "Nobody knows you are here. Cooling 4x as fast.", HIDDEN: "Hidden. Cooling 3x as fast."}.get(fast, "Nobody sees you. Cooling 2x as fast.")
		var help_boost := _help_boost(fast)
		if fast > 1.0 and not asks and help_boost > 1.0: out.words = out.words.get_slice(".", 0) + ". Your friends lead them the wrong way: %dx as fast." % roundi(fast * help_boost)
	return out


func calm() -> bool:
	if city > 0.0 or wards.has(game.ward): return false
	for g: Variant in _active_guards:
		if not is_instance_valid(g) or g.mind == Guard.Mind.CALM or not g.up(): continue
		if g.mind == Guard.Mind.HUNT: return false
		if g.away < 70.0 and ((g.mind == Guard.Mind.SEARCH and g.about_him) or g.mind == Guard.Mind.CHALLENGE): return false
	return true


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
		if r.hidden or r.found or r.who == game.player.carrying or game.bodies.unreported(r): continue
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
	game.disguise.clear_wanted()
	wards.clear()
	city = 0.0
	_heard.clear()
	_alarm_at = Vector3.ZERO
	_alarm_at_time = -999.0
	_report_at = -999.0
	_wave_cd = 0.0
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
	game.disguise.clear_wanted()
	crime = {"stars": 0, "until": -1.0, "words": ""}
	return {"uniform": coat, "cause": cause, "place": state.evidence.get("place", ""), "name": state.evidence.get("name", ""), "items": items, "coin": coin, "hours": 24.0,
		"clothes": state.worn if state.worn != "field" else "", "days": KNOWN_DAYS}


## The yamen or the barracks, whichever is nearer, and the chest that stands in it.
func strongroom(from: Vector3) -> Dictionary:
	var best := {}
	var least2 := INF
	for row: Array in game.world.site.strongrooms:
		for m: Dictionary in game.marks.of("chest"):
			var m_at: Vector3 = m.at
			if m_at.y > 2.0: continue
			var d2: float = m_at.distance_squared_to(from)
			if d2 >= least2 or game.zones.at(m_at, 0.0).tag != row[0]: continue
			least2 = d2
			best = {"place": row[0], "name": row[1], "at": m_at, "items": {}}
	return best if not best.is_empty() else {"place": game.world.site.strongrooms[-1][0], "name": game.world.site.strongrooms[-1][1], "at": game.ways.nearest(barracks), "items": {}}


## Is it locked up? Ask before he draws it.
func seized(what: String) -> bool:
	return game.state.evidence.get("items", {}).has(GUN_IN_CHEST.get(what, what))


## Everything out of the evidence chest and back where it belongs.
func recover() -> Array:
	var items: Dictionary = game.state.evidence.get("items", {})
	for what: String in items:
		if game.state.bag.has(what): game.state.give(what, items[what])
	game.state.evidence = {}
	game.state.facts.erase("evidence.held")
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
	var p_eye: Vector3 = game.player.eye()
	var g_pos: Vector3 = g.global_position
	for i in 6:
		var p: Vector3 = g_pos + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0 + g.id) * 4.5
		if game.clear(p_eye, p + Vector3(0, 1.2, 0)): continue
		var on: Vector3 = game.ways.nearest(p)
		if on.distance_squared_to(p) < 1.44: return on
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
	_alarm_at = Vector3.ZERO
	_alarm_at_time = -999.0
	_report_at = -999.0
	_wave_cd = 0.0
	hunt.unpack(data.get("hunt", {}))
	# Escorts are enlisted first. Extra patrols may follow any number of reserves.
	if game.world.site.martial and game.state.fates.get("zhao", "") == "dead":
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
			g = _enlist({"kind": "reserve"}, d.at, d.ranged, d.captain, d.get("master", false))
			g.id = d.id
			_next_id = maxi(_next_id, d.id + 1)
		g.unpack(d)
		if _drums.is_empty(): g.runner = false
