extends Node
## What the hands can do here: one thing to use, one person to take hold of.

const Grab := preload("res://game/player/grab.gd")
const Props := preload("res://props/props.gd")
const NEAR := 2.4
## Metres of a fall that nobody gets up from.
const DEADLY := 5.0
## Seconds after which a held key means: take hold of him.
const HOLD := 0.30
## So long what was offered stays offered, seconds, that nothing flickers.
const LINGERS := 0.5
const LOOT := [["timber", 2, 4], ["salvage", 1, 3], ["coin", 1, 3], ["stone", 0, 2], ["rounds", 0, 2], ["cracker", 0, 1], ["medicine", 0, 1], ["bun", 0, 2]]
const REFILL := 720.0
## Halls that have cushions where one prays.
const CUSHIONS := ["hall_temple"]

var game: Node3D
## {label, act: Callable, at} and maybe {hold: [label, act]} for the key held down
var use := {}
## People only, so that a key of the fight never picks up a body: {label, who,
## how}. How: from behind, "ladder", "hay" or "ledge".
var grip := {}: get = _grip_now
var grab: RefCounted
var chests: Array = []
var _last := {}
var _last_at := -9.0
var _clock := 0.0
var _papers: Array[Dictionary] = []
var _whistled := -9.0
## After one is down, the next who has noticed nothing, and seconds to go for him.
var next: Node3D
var next_left := 0.0


## Whoever it was about may have left the world since the last look.
func _grip_now() -> Dictionary:
	if grip.has("who") and not is_instance_valid(grip.who): grip = {}
	return grip


func setup(of: Node3D) -> void:
	game = of
	grab = Grab.new(game)
	chests = game.chests.rows
	for id: String in game.story.papers:
		var p: Dictionary = game.story.papers[id]
		if p.has("place") and game.Places.of(p) == game.state.place:
			var spot_at: Vector3 = game.spot(p.place, p.get("off", [0, 0, 0]), false)
			var pl: Dictionary = game.world.place(p.place)
			var off: Variant = p.get("off", [0, 0, 0])
			if not pl.is_empty() and off is Array and off.size() >= 3:
				var raw: Vector3 = pl.at + Basis(Vector3.UP, pl.yaw) * Vector3(off[0], off[1], off[2])
				# A low ceiling/roof within 1.7 m above an upper-floor table can catch spot()'s downward ray.
				if spot_at.y > raw.y + 0.6:
					var under: Dictionary = game.ray(raw + Vector3(0, 0.35, 0), raw - Vector3(0, 0.6, 0), 1)
					spot_at = under.position + Vector3(0, 0.02, 0) if under else raw
			_papers.append({"id": id, "at": spot_at, "when": p.get("when", [])})
	if DisplayServer.get_name() != "headless":
		var sheet_box := BoxMesh.new()
		sheet_box.size = Vector3(0.2, 0.012, 0.28)
		for row in _papers:
			var sheet := MeshInstance3D.new()
			sheet.mesh = sheet_box
			add_child(sheet)
			sheet.global_position = row.at
			row.node = sheet
		var closet: Variant = game.healing.su_closet_at()
		if closet != null and Props.available("cabinet"):
			var cab: MeshInstance3D = Props.make("cabinet")
			add_child(cab)
			cab.global_position = closet
			cab.rotation.y = float(game.world.place("teahouse").get("yaw", 0.0))
		var food_spot: Variant = game.healing.food_store_at()
		if food_spot != null and Props.available("steamers"):
			var pots: MeshInstance3D = Props.make("steamers")
			add_child(pots)
			pots.global_position = food_spot
			pots.rotation.y = float(game.world.place("shop_a_001").get("yaw", 0.0))


func paper_at(id: String) -> Vector3:
	for row in _papers:
		if row.id == id: return row.at
	return Vector3.INF


func tick(dt: float) -> void:
	grab.tick(dt)
	_stones_at_lamps()
	next_left = maxf(0.0, next_left - dt)
	if next and (next_left <= 0.0 or not is_instance_valid(next) or not next.up() or game.player.armed or game.player.gone or next.mind == next.Mind.HUNT or next.seen or next.global_position.distance_squared_to(game.player.global_position) > 64.0): next = null
	_clock -= dt
	if _clock <= 0.0:
		_clock = 0.12
		# Papers, crouch interactions and doors can change while standing still.
		look()


## What E still does while somebody fights him.
const AWAY := ["Climb", "Open the gate", "Shut the gate", "Hide in the", "Jump onto", "Get on", "Untie", "Steal the", "Drive the"]


static func _is_away_label(label: String) -> bool:
	for w: String in AWAY:
		if label.begins_with(w): return true
	return false


static func _close(q: Vector3, at: Vector3, r: float = 3.0) -> bool:
	return absf(q.x - at.x) < r and absf(q.z - at.z) < r and absf(q.y - at.y) < r


## True when no solid wall or closed door stands between the player and `target`.
## Aims slightly above furniture height so desks/chests never block themselves,
## while rejecting items on the far side of a wall (especially across an
## indoors/outdoors boundary near the corner of a house).
func can_reach(target: Vector3, margin := 0.28, own: Object = null) -> bool:
	var p: Node3D = game.player
	var aim := Vector3(target.x, maxf(target.y + 0.35, p.global_position.y + 1.05), target.z)
	var same_side: bool = true
	if game.world != null and game.world.has_method("indoors"):
		same_side = game.world.indoors(p.eye()) == game.world.indoors(aim)
	for origin: Vector3 in [p.eye(), p.chest()]:
		var hit: Dictionary = game.ray(origin, aim, 1)
		if hit.is_empty(): return true
		var col: Variant = hit.get("collider")
		if own != null and (col == own or (own is Node and col is Node and own.is_ancestor_of(col))): return true
		# A long cart can be over two metres from its centre at the tail.
		# Match the hit shape, never the entire batch of wooden props.
		if same_side and col is CollisionObject3D and col.get_meta("prop", false):
			var holder: Object = col.shape_owner_get_owner(col.shape_find_owner(hit.shape))
			if holder and holder.has_meta("hay_at") and target.is_equal_approx(holder.get_meta("hay_at")): return true
		var is_prop: bool = col is Object and (col.get_meta("prop", false) or col.get_meta("stuff", "") == "straw")
		if same_side and hit.position.distance_to(aim) <= (maxf(margin, 1.9) if is_prop else margin): return true
	return false


func look() -> void:
	use = {}
	grip = {}
	var p: Node3D = game.player
	# The tax men are at the gate. E must never swing it shut when the
	# player is watching for a finisher or a disarm.
	if game.ford.courtyard(): return
	if not p.gone and game.riding.mounted():
		use = game.riding.use_now()
		return
	if p.gone or (p.doing != "" and p.doing != "hide"): return
	if grab.on():
		var now: Array = grab.offers()
		use = now[0]
		grip = now[1]
		return
	if p.doing == "hide":
		use = {"label": "Climb out", "act": p.stop_doing, "at": p.hiding_at}
		if not game.watch.hunted() or game.watch.cooling() >= game.watch.HIDDEN:
			use["hold"] = ["Sleep here", game.healing.sleep_in_hiding]
		for who: Node3D in game.around(p.hiding_at, 2.1):
			if _can_be_had(who): grip = {"label": "Pull into hiding", "who": who, "how": "hay"}
		return
	if not game.chests.borne.is_empty():
		use = {"label": "Put the chest down", "act": game.chests.put_down, "at": p.global_position}
		return
	if p.carrying:
		use = {"label": "Put the body down", "act": put_down, "at": p.global_position}
		var spot := _stash(p.global_position)
		if not spot.is_empty(): use = {"label": spot.label, "act": stash.bind(spot), "at": p.global_position}
		var over: Dictionary = game.riding.place_for(p.global_position)
		if not over.is_empty(): use = {"label": over.label, "act": over.act, "at": p.global_position}
		return
	if game.brawls.fighters.is_empty(): _find_grip()
	var best := NEAR
	# In a fight E finishes. Beside that it only gets him away: nobody pays,
	# reads or sits down with a man's fist in his face.
	var fights: bool = game.fight.on()
	var p_mid: Vector3 = p.global_position + Vector3(0, 0.6, 0)
	for o in _offers():
		if fights and not o.get("away", _is_away_label(o.label)): continue
		var d: float = o.at.distance_to(p_mid) * float(o.get("weight", 1.0))
		# What the mission waits for comes before a bench or a gate.
		if wanted(o): d = d * 0.35 - 2.0
		if d < best:
			best = d
			use = o


## The thing within reach that a finger on the picture means, or nothing. `near`
## is how far beside it, in canvas units, still counts.
func under(at: Vector2, near := 95.0) -> Dictionary:
	var p: Node3D = game.player
	if p.gone or p.scoped or p.carrying or p.doing != "" or grab.on() or game.riding.mounted() or game.ford.courtyard(): return {}
	if game.glass_up > 0 or game.sparring or game.training.on() or game.yard.live() or game.bolts.lesson.live(): return {}
	if not game.chests.borne.is_empty(): return {}
	var fights: bool = game.fight.on()
	var mid: Vector3 = p.global_position + Vector3(0, 0.6, 0)
	var best := near
	var found := {}
	for o in _offers():
		if fights and not o.get("away", _is_away_label(o.label)): continue
		if o.at.distance_to(mid) * float(o.get("weight", 1.0)) >= NEAR or game.view.is_position_behind(o.at): continue
		var d: float = game.view.unproject_position(o.at).distance_to(at)
		# Somebody is touched on the body as well as on the head.
		if o.has("who") and is_instance_valid(o.who):
			var feet: Vector3 = o.who.global_position
			var top := feet + Vector3.UP * 1.7
			# A point behind the camera would be mirrored across the whole picture.
			if not game.view.is_position_behind(feet) and not game.view.is_position_behind(top):
				var body := Geometry2D.get_closest_point_to_segment(at, game.view.unproject_position(feet), game.view.unproject_position(top))
				d = minf(d, body.distance_to(at))
		if d < best and can_reach(o.at, 0.9, o.get("who")):
			best = d
			found = o
	return found


## Is this what the followed mission waits for?
func wanted(o: Dictionary) -> bool:
	if o.is_empty() or not o.has("label"): return false
	var g: Dictionary = game.beacon.goal
	if g.is_empty() or not game.beacon.inside: return false
	match g.kind:
		"use": return o.label == g.does
		"paper": return o.label == "Read: " + g.does
		"talk":
			if not o.label.begins_with("Speak to"): return false
			if g.has("who") and is_instance_valid(g.who): return o.get("who") == g.who
			return o.at.distance_squared_to(g.at) < 2.56
		"deal": return o.has("who") and o.who == g.get("who")
		"body": return o.label == "Search the body" or o.label == "Carry the body"
		"chest": return o.label == "Take back what is yours"
		"board": return o.label == "Read the notice board"
		"shelter": return "place" in o.label or "shelter" in o.label or "hideout" in o.label
	return g.has("sleep") and o.label == "Sleep"


func _find_grip() -> void:
	var p: Node3D = game.player
	var at: Vector3 = p.global_position
	var sits: Node3D = game.riding.to_drag(at)
	if sits:
		grip = {"label": "Drag him off the horse", "who": sits, "how": "saddle"}
		return
	var climber: Node3D = game.watch.climbs.below(at)
	if climber:
		grip = {"label": "Kick him off, to his death" if climber.global_position.y - climber.rungs.at.y > DEADLY else "Kick him off the ladder", "who": climber, "how": "ladder"}
		return
	var near: Array[Node3D] = game.around(at, 5.5)
	var on_floor: bool = p.is_on_floor()
	var p_chest: Vector3 = p.chest()
	if on_floor:
		var p_eye: Vector3 = p.eye()
		var p_in: bool = game.world != null and game.world.has_method("indoors") and game.world.indoors(p_eye)
		for who: Node3D in near:
			# Under a ledge, with his back or his thoughts elsewhere.
			var w_pos: Vector3 = who.global_position
			var under: float = at.y - w_pos.y
			if under > 1.6 and under < 5.0:
				var dx: float = w_pos.x - at.x
				var dz: float = w_pos.z - at.z
				if dx * dx + dz * dz < 3.61 and _can_be_had(who):
					var w_eye: Vector3 = who.eye()
					if p_in and not game.world.indoors(w_eye): continue
					var drop_top: Vector3 = p_chest + Vector3(dx, 0.0, dz)
					if game.clear(p_chest, drop_top) and game.clear(drop_top, w_eye) and game.clear(p_eye, w_eye):
						grip = {"label": "Drop takedown", "who": who, "how": "ledge"}
						return
	var elapsed: float = game.state.elapsed
	for who: Node3D in near:
		if not who.up() or not who.visible: continue
		var w_pos: Vector3 = who.global_position
		if absf(w_pos.y - at.y) > 1.2: continue
		var max_r2: float = 9.0 if who.get("staggered") else 4.6225
		if w_pos.distance_squared_to(at) > max_r2: continue
		# A perfect counter opens the grip during the last part of the return.
		# Keep that prompt out of ordinary attack strings.
		if who.is_in_group("watch") and who.mind == who.Mind.HUNT and who.staggered > 0.0:
			if game.fight.approaching(who) and not game.fight.counter_open(who): continue
			if elapsed < who.grab_after: continue
		if can_take(who) and who.steed == null and game.clear(p_chest, who.eye()):
			grip = {"label": "", "who": who, "how": ""}
			_last = grip
			_last_at = elapsed
			return
	if elapsed - _last_at < LINGERS and is_instance_valid(_last.who) and _can_be_had(_last.who) and can_take(_last.who) and _last.who.global_position.distance_squared_to(at) < 5.76 and game.clear(p_chest, _last.who.eye()): grip = _last


func _can_be_had(who: Node3D) -> bool:
	return not game.friendly(who) and who.up() and who.visible and not who.climbing and not who.held_by and not (who.is_in_group("watch") and who.mind == who.Mind.HUNT and who.seen)


## From behind, if he does not know that there is anybody, or while he reels.
func can_take(who: Node3D) -> bool:
	if game.friendly(who): return false
	if who.climbing or who.held_by: return false
	if who.get("staggered") != null and who.staggered > 0.0: return true
	# Just gone past him: he does not know yet where he is.
	if who.get("passed") != null and who.passed > game.state.elapsed:
		var by: Vector3 = (game.player.global_position - who.global_position) * Vector3(1, 0, 1)
		return by.normalized().dot(who.forward()) < 0.25
	# He who fights turns about all the time. That is not showing his back.
	if who.is_in_group("watch") and who.mind == who.Mind.HUNT and (who.seen or game.state.elapsed - who.known_at < 2.0): return false
	var to: Vector3 = game.player.global_position - who.global_position
	to.y = 0.0
	return to.normalized().dot(who.forward()) < 0.25


# -------------------------------------------------------------- taking hold

## The takedown of whoever is in reach, or the rush to the next one. With a
## blade he dies, without a sound; with bare hands he is out, and next door hears it.
func take(kill: bool) -> void:
	if grip.has("who"):
		var who: Node3D = grip.who
		var to: Vector3 = game.player.global_position - who.global_position
		if grip.how == "" and who.is_in_group("watch") and who.staggered > 0.0 and to.normalized().dot(who.forward()) > 0.0: game.fight.finish(who, kill)
		else: _take(who, grip.how, kill, false)
	elif next and is_instance_valid(next): _go_on(kill)


## An arm round his neck, and what becomes of him is chosen after. See grab.gd.
func seize() -> void:
	if grip.has("who"): _take(grip.who, grip.get("how", ""), false, true)


func _take(who: Variant, how: String, kill: bool, quietly: bool) -> void:
	if not is_instance_valid(who): return
	if how != "":
		_from_elsewhere(who, how, kill, quietly)
		return
	# What was offered is done, though he has begun to turn since.
	if not who.up() or not (_can_be_had(who) or can_take(who)) or who.global_position.distance_squared_to(game.player.global_position) > 6.76: return
	if quietly and not kill:
		grab.hold(who)
		look()
		return
	var p: Node3D = game.player
	# With a blade it is the throat, without a sound. With the bare arm he is put to sleep.
	var blade: bool = kill and game.state.know("has.knife")
	p.armed = false
	p.scoped = false
	p.taking = true
	if blade: p.wields = "knife"
	var length := 1.35 if blade else (2.4 if quietly else 1.15)
	who.halt()
	who.busy = length
	who.act("slit_by" if blade else "grabbed")
	who.busy = length
	if who.is_in_group("watch"): who.staggered = length + 0.2
	p.person.act("slit" if blade else "grab")
	p.yaw = atan2(-(who.global_position - p.global_position).x, -(who.global_position - p.global_position).z)
	# The two motions are one hold: 0.42 m apart, both facing the same way.
	var ahead: Vector3 = p.forward()
	who.rotation.y = p.yaw
	var behind: Vector3 = who.global_position - ahead * 0.42
	behind.y = p.global_position.y
	p.create_tween().tween_property(p, "global_position", behind, 0.16)
	game.cues.play("choke" if quietly or blade else "takedown", who.global_position)
	game.watch.noise(who.global_position, 2.2 if quietly or blade else 4.5, "struggle", who)
	if blade: get_tree().create_timer(0.58).timeout.connect(func() -> void:
		if is_instance_valid(who) and game.player.doing == "take":
			game.cues.play("knife", who.global_position)
			if game.settings.of("blood"): game.fx.blood(who.eye() + who.forward() * 0.14 - Vector3(0, 0.16, 0), who.forward(), 1.3))
	p.begin("take", length, _finish.bind(who, kill, quietly))


func _finish(who: Variant, kill: bool, quietly: bool) -> void:
	game.player.taking = false
	if not is_instance_valid(who) or not who.up(): return
	var push: Vector3 = game.player.forward() * 0.5
	if kill:
		game.cues.play("knife", who.global_position)
		game.killed(who, push, "knife")
	else: game.knocked(who, push)
	if not quietly: game.cues.play("body_fall", who.global_position)
	look()
	_look_for_next(who)


func _can_rush(who: Node3D) -> bool:
	if not is_instance_valid(who) or not who.up() or not who.visible or who.climbing or who.held_by: return false
	var p: Node3D = game.player
	var start: Vector3 = p.global_position
	var goal: Vector3 = who.global_position
	if absf(goal.y - start.y) >= 1.2: return false
	if not game.clear(p.chest(), goal + Vector3(0, 1.2, 0)) or not game.clear(p.eye(), who.eye()): return false
	var to: Vector3 = goal - start
	to.y = 0.0
	var dist := to.length()
	var there: Vector3 = goal - (to / dist) * 0.55 if dist > 0.55 else start
	there.y = goal.y
	if not game.doors.closed_between(start, goal).is_empty() or not game.doors.closed_between(start, there).is_empty(): return false
	var tall: float = p.LOW if p.crouched else p.STAND
	var steps := maxi(1, ceili(start.distance_to(there) / 0.45))
	for i in range(1, steps + 1):
		var sample: Vector3 = start.lerp(there, float(i) / float(steps)) + Vector3(0, 0.08, 0)
		if not p._room(sample, tall): return false
	return true


## Somebody within a few steps who has noticed nothing: straight on to him.
func _look_for_next(after: Node3D) -> void:
	next = null
	var least2 := 42.25
	var after_pos: Vector3 = after.global_position
	for g: Node3D in game.around(after_pos, 6.5):
		if g == after or not g.is_in_group("watch") or not g.up() or not g.visible or g.climbing or g.held_by or g.striking >= 0.0: continue
		if g.mind not in [g.Mind.CALM, g.Mind.CURIOUS, g.Mind.RETURN] or g.seen or g.meter >= 0.75: continue
		var g_pos: Vector3 = g.global_position
		var d2: float = g_pos.distance_squared_to(after_pos)
		if d2 < least2 and _can_rush(g):
			least2 = d2
			next = g
	if next: next_left = 2.2


## In one rush, and he is down before he has turned round.
func _go_on(kill: bool) -> void:
	var who := next
	var p: Node3D = game.player
	next = null
	if not _can_rush(who): return
	p.taking = true
	p.scoped = false
	p.armed = false
	who.halt()
	who.busy = 1.2
	# Too late for his own blow.
	who.striking = -1.0
	who.staggered = 1.2
	var to: Vector3 = who.global_position - p.global_position
	to.y = 0.0
	p.yaw = atan2(-to.x, -to.z)
	var there: Vector3 = who.global_position - to.normalized() * 0.55
	var time := clampf(to.length() / 9.0, 0.16, 0.6)
	p.create_tween().tween_property(p, "global_position", there, time)
	game.watch.noise(who.global_position, 5.0, "struggle", who)
	p.person.act("stab" if kill else "hook")
	p.begin("take", time + 0.22, func() -> void:
		p.taking = false
		if not is_instance_valid(who) or not who.up(): return
		var push: Vector3 = to.normalized() * 1.5
		game.cues.play("knife" if kill else "hit", who.eye())
		game.view.jolt(0.35)
		if kill: game.killed(who, push, "knife")
		else: game.knocked(who, push)
		look()
		_look_for_next(who))


## Off a ladder, into the hay, or from a ledge above.
func _from_elsewhere(who: Node3D, how: String, kill: bool, quietly: bool) -> void:
	var p: Node3D = game.player
	if not who.up() or p.gone: return
	p.armed = false
	p.scoped = false
	match how:
		"saddle":
			game.riding.drag(who)
			return
		"ladder":
			if who.climbing == null: return
			var way: Dictionary = who.rungs
			var out := Vector3(sin(way.yaw), 0, cos(way.yaw))
			if quietly and not kill:
				who.jump_to(game.watch.climbs.top(way))
				grab.hold(who)
				look()
				return
			var drop: float = who.global_position.y - way.at.y
			game.cues.play("takedown", who.global_position)
			game.watch.noise(way.at, 14.0, "struggle", who)
			p.person.act("grab")
			# A man lives through a storey, not through two.
			if kill or drop > DEADLY: game.killed(who, out * 1.5, "fall")
			else: game.knocked(who, out * 1.5)
			game.cues.play("body_fall", way.at)
		"hay":
			if not p.hidden or who.global_position.distance_squared_to(p.hiding_at) > 6.76: return
			game.cues.play("hay", p.hiding_at)
			game.watch.noise(p.hiding_at, 5.0, "struggle", who)
			if kill: game.killed(who, Vector3.ZERO, "knife")
			else: game.knocked(who, Vector3.ZERO)
			who.global_position = p.hiding_at
			game.bodies.hide(game.bodies.row_of(who))
		"ledge":
			if not _can_be_had(who): return
			p.taking = true
			who.halt()
			who.busy = 0.6
			p.velocity = Vector3.ZERO
			p.create_tween().tween_property(p, "global_position", who.global_position - who.forward() * 0.35 + Vector3(0, 0.05, 0), 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			p.begin("take", 0.45, func() -> void:
				p._fall = 0.0
				game.cues.play("land_mid", p.global_position)
				game.watch.noise(p.global_position, 9.0, "struggle", who)
				_finish(who, kill, false))
	look()


## Two notes between the teeth. Whoever is near and idle comes to see.
func whistle() -> void:
	var p: Node3D = game.player
	if p.gone or p.doing not in ["", "hide", "ride"] or grab.on() or game.state.elapsed - _whistled < 2.0: return
	_whistled = game.state.elapsed
	game.cues.play("whistle", p.eye())
	if p.doing == "": p.person.act("whistle")
	var came: int = game.watch.whistle(p.global_position)
	if game.missions.step_of("red_thread").get("id", "") == "signal" and game.story.holds(["near farm_well 6"]):
		game.state.facts["ford.signal"] = true
		game.note("Lan waves back from the field.")
		if came == 0: return
	game.ui.hud.whistled(came)
	if came == 0: game.note("You whistle. No guard is close enough to hear it (14 m).")
	else: game.note("You whistle. %s coming to look." % ("A guard is" if came == 1 else "%d guards are" % came))


## A stone in the air puts out the lamp it goes through.
func _stones_at_lamps() -> void:
	if game.throwing._air.is_empty() or game.world.night < 0.05: return
	for t: Dictionary in game.throwing._air:
		if t.kind != "stone" or not t.has("at"): continue
		if game.watch._break_lamp(t.at, t.at + t.v / 60.0, 0.4): t.v *= 0.2


## Is a blow on its way that could be turned now?
func coming() -> bool:
	for g: Node3D in game.around(game.player.global_position, 3.0):
		if g.get("striking") != null and not g.using_bow() and not g.red and g.striking >= 0.0 and g.striking <= g.PARRY: return true
	return false


func lift(who: Node3D) -> void:
	var p: Node3D = game.player
	p.armed = false
	p.scoped = false
	p.crouch(false)
	game.cues.play("body_lift", who.global_position)
	at_it(who.global_position, 0.45, "lift", 0.9, "", carry.bind(who))


func carry(who: Node3D) -> void:
	if not is_instance_valid(who) or who.up(): return
	game.player.carrying = who
	who.person.limp(true)
	game.player.person.pose("carry_body")


func put_down() -> void:
	var p: Node3D = game.player
	var who: Node3D = p.carrying
	if who == null: return
	p.carrying = null
	p.person.pose("idle")
	who.global_position = game.ways.nearest(p.global_position + p.forward() * 0.7) if game.over(p.global_position) < 2.0 else p.global_position
	var floor_: Dictionary = game.ray(who.global_position + Vector3(0, 0.8, 0), who.global_position - Vector3(0, 1.5, 0), 1)
	if floor_: who.global_position.y = floor_.position.y
	who.person.limp(false)
	game.cues.play("body_fall", who.global_position)
	game.captive(who)


## Where somebody can be put out of sight here: whatever one could hide in
## oneself, if nobody is in it yet, and any water.
func _stash(at: Vector3) -> Dictionary:
	for m: Dictionary in game.marks.near("hide", at, 2.6):
		if (m.at as Vector3).distance_squared_to(at) < 6.76 and room_in(m.at, 2): return {"label": "Hide the body in the hay", "at": m.at, "what": "hay"}
	var chest: Dictionary = game.chests.nearest(at, 2.0)
	if not chest.is_empty() and chest.body == null and not game.chests.fixed(chest) and not game.chests.is_stash(chest): return {"label": "Hide the body in the chest", "at": chest.at, "chest": chest, "what": "chest"}
	for m: Dictionary in game.marks.near("barrel", at, 1.9):
		if (m.at as Vector3).distance_squared_to(at) < 3.61 and room_in(m.at, 1): return {"label": "Hide the body in the barrel", "at": m.at, "what": "barrel"}
	if at.y < 1.0:
		for a: Dictionary in game.world.areas("water"):
			if game.zones.inside(a.box, at, 2.2): return {"label": "Drop the body into the water", "at": Vector3(clampf(at.x, a.box[0] + 1.0, a.box[2] - 1.0), -1.8, clampf(at.z, a.box[1] + 1.0, a.box[3] - 1.0)), "drown": true}
		for a: Dictionary in game.world.areas("pond"):
			if game.zones.inside(a.box, at, 2.2): return {"label": "Drop the body into the water", "at": Vector3(clampf(at.x, a.box[0] + 1.0, a.box[2] - 1.0), -1.8, clampf(at.z, a.box[1] + 1.0, a.box[3] - 1.0)), "drown": true}
	return {}


func room_in(at: Vector3, most: int) -> bool:
	var n := 0
	for r: Dictionary in game.bodies.rows:
		if r.hidden and not r.get("cleared", false) and is_instance_valid(r.who) and r.who.global_position.distance_squared_to(at) < 0.36:
			n += 1
			if n >= most: return false
	return true


func water_at(at: Vector3) -> bool:
	for a: Dictionary in game.world.areas("water"): if game.zones.inside(a.box, at): return true
	for a: Dictionary in game.world.areas("pond"): if game.zones.inside(a.box, at): return true
	return false


func stash(spot: Dictionary) -> void:
	var who: Node3D = game.player.carrying
	if who == null: return
	put_down()
	put_away(who, spot)
	look()


## Out of sight with somebody who is down.
func put_away(who: Node3D, spot: Dictionary) -> void:
	who.global_position = spot.at
	if spot.has("drown"):
		game.cues.play("splash", spot.at)
		if who.life == who.Life.OUT: game.killed(who, Vector3.DOWN, "drowned")
	else: game.cues.play("chest" if spot.has("chest") else "hay", spot.at)
	game.bodies.hide(game.bodies.row_of(who))
	if spot.has("chest"): game.chests.stow(spot.chest, who)


# --------------------------------------------------------- things to be used

func _offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p: Node3D = game.player
	var at: Vector3 = p.global_position
	var low := Vector3(0, 0.6, 0)
	for row in _papers:
		if row.id in game.state.papers:
			if row.has("node") and row.node.visible: row.node.visible = false
			continue
		var near_paper := _close(row.at, at)
		if not near_paper and not row.has("node"): continue
		var show_paper: bool = game.story.holds(row.when)
		if row.has("node") and row.node.visible != show_paper: row.node.visible = show_paper
		if show_paper and near_paper and can_reach(row.at):
			out.append({"label": "Read: " + game.story.papers[row.id].title, "act": game.read_paper.bind(row.id), "at": row.at, "weight": 0.5})
	var elapsed: float = game.state.elapsed
	for c: Dictionary in game.chests.near(at, 3.0):
		var i: int = game.chests.number(c)
		if not _close(c.at, at) or game.chests.fixed(c) or not can_reach(c.at, 0.28, c.get("node")): continue
		if game.chests.is_stash(c):
			out.append({"label": "Open your safehouse", "act": _open_chest.bind(c), "hold": ["Hide inside", game.chests.climb_in.bind(c)], "at": c.at + low})
			continue
		var it := {"label": "Open the chest", "act": _open_chest.bind(c), "hold": ["Carry the chest", game.chests.lift.bind(c)], "at": c.at + low}
		if c.body != null: it.merge({"label": "Take the body out", "act": game.chests.take_out.bind(c)}, true)
		elif game.fight.on() or game.watch.heat().level > 0: it.merge({"label": "Hide in the chest", "act": game.chests.climb_in.bind(c)}, true)
		elif game.state.emptied.get(i, 0.0) <= elapsed: it.merge({"label": "Search the chest", "act": loot.bind(i)}, true)
		out.append(it)
	var kept: Dictionary = game.state.evidence
	if not kept.is_empty() and _close(kept.at, at) and can_reach(kept.at): out.append({"label": "Take back what is yours", "act": _take_back, "at": kept.at + low, "weight": 0.5})
	for l: Dictionary in game.marks.near("ladder", at, 6.4):
		var lat: Vector3 = l.at
		if absf(lat.x - at.x) >= 4.5 or absf(lat.z - at.z) >= 4.5: continue
		if _close(lat, at): out.append({"label": "Climb the ladder", "act": p.take_ladder.bind(l), "at": lat + low})
		var top: Vector3 = lat - Vector3(sin(l.yaw), 0, cos(l.yaw)) * 1.2 + Vector3(0, l.height, 0)
		if _close(top, at): out.append({"label": "Climb down", "act": p.take_ladder.bind(l), "at": top + low})
	for d: Dictionary in game.doors.near(at, 3.4):
		if game.doors.can_open(d, at): out.append({"label": "Shut the gate" if d.want > 0.5 else "Open the gate", "act": game.doors.use.bind(d), "at": d.at + low, "weight": 1.2})
		elif game.doors.has_lock(d):
			if game.doors._story_locked(d): out.append({"label": "Locked", "act": func() -> void: game.cues.play("refuse"), "at": d.at + low, "weight": 1.2})
			else: out.append({"label": "Pick the lock" if game.missions.needs_lesson("lock").is_empty() else "Locked", "act": game.doors.pick.bind(d), "at": d.at + low, "weight": 1.2})
		else:
			var message := "Barred from inside"
			if not game.doors.sealed(d) and game.doors._night() and game.doors._keeps_hours(d):
				message += "  ·  " + game.Controls.hint("wait") + "  Wait for 05:00"
			out.append({"label": message, "act": func() -> void: game.cues.play("refuse"), "at": d.at + low, "weight": 1.2})
	for m: Dictionary in game.marks.near("hide", at, 5.15):
		if _close(m.at, at, 3.6) and can_reach(m.at, 0.45):
			# The cart's tail and the player's capsule can put its centre beyond NEAR.
			out.append({"label": "Hide in the hay", "act": _hide.bind(m.at), "at": m.at + low, "weight": 0.85 if m.get("what") == "hay_cart" else 1.0})
	for m: Dictionary in game.marks.near("barrel", at, 2.3):
		if _close(m.at, at, 1.6) and room_in(m.at, 1) and can_reach(m.at, 0.45): out.append({"label": "Hide in the barrel", "act": _hide.bind(m.at), "at": m.at + low, "weight": 1.5})
	for m: Dictionary in game.marks.near("pray", at, 4.3):
		if _close(m.at, at) and can_reach(m.at): out.append({"label": "Pray at the burner", "act": _settle.bind("pray", "kneel", m), "at": m.at + low})
	for m: Dictionary in game.marks.near("seat", at, 4.3):
		if _close(m.at, at) and can_reach(m.at): out.append({"label": "Sit", "act": _settle.bind("sit", "sit", m), "at": m.at + low, "weight": 1.3})
	if (game.state.worn == "servant" or game.state.worn == "monk") and game.disguise.zone.rank > 0:
		out.append({"label": "Sweep the court", "act": _settle.bind("sweep", "sweep", {"at": at, "yaw": p.yaw}), "at": at + Vector3(0, 0.6, 1.9)})
	var shelters: Array = game.marks.of("hideout")
	for i: int in game.marks.near_indices("hideout", at, 7.0):
		var s_at: Vector3 = shelters[i].at
		if not _close(s_at, at, 4.0): continue
		var lesson_site: bool = game.has_building_supplies() and game.state.know("camp.counted") and s_at.distance_squared_to(game.find({"hideout": "hermitage"})) < 1.0
		if lesson_site or game.state.base == i or game.state.know("has.rifle"): out.append({"label": "Go into the hideout" if game.state.base == i else ("Look over this place" if game.state.base < 0 else "An empty shelter"), "act": game.open_hideout.bind(i), "at": s_at + low})
	if p.crouched:
		for m: Dictionary in game.marks.near("drum", at, 4.3):
			if _close(m.at, at) and not game.state.know("cut." + str(m.at)):
				out.append({"label": "Slit the drum skin", "act": game.cut_drum.bind(m), "at": m.at + low})
	for m: Dictionary in game.marks.near("notice", at, 4.3):
		if _close(m.at, at) and can_reach(m.at, 0.45): out.append({"label": "Read the notice board", "act": game.read_board, "at": m.at + low})
	if game.state.has("hook") and game.missions.needs_lesson("hook").is_empty():
		var line: Dictionary = p.rope()
		if not line.is_empty(): out.append({"label": "Climb" if line.up else "Climb down", "act": p.take_rope.bind(line), "at": at + low, "weight": 2.4})
	if game.world.night > 0.4: _lamps(out, at)
	out.append_array(game.errands(at))
	out.append_array(game.bow.offers(at))
	out.append_array(game.riding.offers(at))
	var bed: Variant = game.healing.bed(at)
	if bed != null and not game.watch.hunted() and not game.healing.at_su_closet() and can_reach(bed, 0.45): out.append({"label": "Sleep", "act": game.open.bind("sleep"), "at": bed + low, "weight": 1.1})
	if game.healing.su_closet_open():
		var closet: Variant = game.healing.su_closet_at()
		if closet != null and _close(closet, at) and can_reach(closet, 0.45):
			out.append({"label": "Su Yin's closet", "act": game.open.bind("su_closet"), "hold": ["Hide inside", _hide.bind(closet)], "at": closet + low, "weight": 0.65})
	if not game.watch.hunted():
		var tea_spot: Variant = game.healing.tea_at()
		if tea_spot != null and _close(tea_spot, at, 3.0) and can_reach(tea_spot, 0.45):
			var at_su: bool = game.state.place == "lingzhou" and not game.state.know("su.dead")
			var free_cup: bool = at_su and (game.healing.su_closet_open() or game.regard.much("su") >= 3)
			out.append({"label": "Drink tea (free)" if free_cup else "Drink tea (%d coin)" % game.healing.TEA_COST, "act": game.healing.drink_tea.bind(at_su), "at": tea_spot + low, "weight": 0.85})
		var inn_spot: Variant = game.healing.inn_at()
		if inn_spot != null and _close(inn_spot, at, 3.2) and can_reach(inn_spot, 0.45):
			out.append({"label": "Sleep at the inn (%d coins)" % game.healing.INN_COST, "act": game.healing.rent_inn, "hold": ["Buy food", game.open.bind("food")], "at": inn_spot + low, "weight": 0.85})
		var food_spot: Variant = game.healing.food_store_at()
		if food_spot != null and _close(food_spot, at, 3.2) and can_reach(food_spot, 0.45):
			out.append({"label": "Buy food", "act": game.open.bind("food"), "at": food_spot + low, "weight": 0.8})
	_people(out, at)
	var down: Dictionary = game.bodies.nearest(at, 1.8) if not game.fight.hot() else {}
	# Not while he is still falling.
	if not down.is_empty() and elapsed - down.get("since", -9.0) > 1.0 and _at_hand(down):
		var it := {"label": "Carry the body", "act": lift.bind(down.who), "at": Vector3(down.spot.x, clampf(down.who.global_position.y, at.y - 0.9, at.y + 0.9), down.spot.z) + low, "weight": 0.8}
		if not down.stripped: it.merge({"label": "Search the body", "act": strip.bind(down), "hold": [it.label, it.act]}, true)
		out.append(it)
	return out


## Any part of a body that a hand gets to is enough: a post or the foot of a
## wall may stand before the rest.
func _at_hand(down: Dictionary) -> bool:
	if can_reach(down.spot): return true
	for q: Vector3 in game.bodies._line(down):
		if can_reach(q): return true
	return false


func _lamps(out: Array[Dictionary], at: Vector3) -> void:
	var lamps: Array = game.world.lamps
	for i: int in game.lamps_near(at, 2.0):
		var lamp: Dictionary = lamps[i]
		if not lamp.lit: continue
		var lat: Vector3 = lamp.at
		var up: float = lat.y - at.y
		if up <= 0.0 or up >= 3.0: continue
		var dx: float = lat.x - at.x
		var dz: float = lat.z - at.z
		if dx * dx + dz * dz < 2.56 and can_reach(Vector3(lat.x, at.y + 0.6, lat.z), 0.45):
			out.append({"label": "Put out the lamp", "at": Vector3(lat.x, at.y + 0.6, lat.z), "act": douse.bind(i)})


func _people(out: Array[Dictionary], at: Vector3) -> void:
	if game.player.armed or game.watch.hunted(): return
	for who: Node3D in game.around(at, 2.6):
		if not who.up() or not who.visible or not can_reach(who.global_position + Vector3(0, 1.15, 0)): continue
		if who.is_in_group("watch"):
			if who.get_meta("stage","") == "bao.bao" and not who.active() and not game.state.missions.get("original_river",false) and game.missions.step_of("mei_debt").get("id","")=="bao":
				out.append({"label":"Speak to Bao", "who":who, "act":game.talk_about.bind("coat_bao",who), "at":who.global_position + Vector3.UP*.6, "weight":.46})
			if who.mind == who.Mind.CHALLENGE and game.state.has("coin", 3): out.append({"label": "Press 3 coin into his hand", "act": game.bribe.bind(who), "at": who.global_position + Vector3(0, 0.6, 0), "weight": 0.5})
		elif who.has_method("talk_id") and who.talk_id() != "": out.append({"label": "Speak to " + who.title, "who":who, "act": game.talk.bind(who), "at": who.global_position + Vector3(0, 0.6, 0), "weight": 0.7})


func douse(i: int) -> void:
	game.set_lamp(i, false)
	var at: Vector3 = game.world.lamps[i].at
	game.cues.play("lamp_out", at)
	game.watch.disturb(at, "lamp", func() -> void: game.set_lamp(i, true))


func _hide(at: Vector3) -> void:
	# Climbing in under a guard's eyes hides nothing.
	for g: Node3D in game.watch.guards:
		if g.up() and g.seen:
			g._know(at)
	game.player.hide_in(at)


func _settle(what: String, how: String, m: Dictionary) -> void:
	var p: Node3D = game.player
	if what == "sweep":
		p.settle(what, how, p.global_position, m.yaw)
		return
	# A thing's yaw is the way it looks, and so does he who sits on it. He who
	# prays looks at it, and its mark is turned already.
	var to: float = m.yaw + PI
	var at: Vector3 = m.at
	var under: Dictionary = game.ray(at + Vector3(0, 0.4, 0), at - Vector3(0, 0.8, 0), 1)
	if under: at.y = under.position.y
	if what == "sit":
		# Not with the knees in a wall, if there is room the other way.
		var knees := func(a: float) -> bool: return game.clear(at + Vector3(0, 0.55, 0), at + Vector3(0, 0.55, 0) + Basis(Vector3.UP, a) * Vector3(0, 0, -0.6))
		if not knees.call(to) and knees.call(to + PI): to += PI
	# In the halls there is a cushion before him: on it, not behind it.
	if what == "pray" and m.has("in") and m.in in CUSHIONS: at += Basis(Vector3.UP, to) * Vector3(0, 0.12, -0.25)
	p.settle(what, how, at, to)


## Up to a thing, `short` of it by so many metres, turned to it, and then busy
## with it for a while.
func at_it(where: Vector3, short: float, what: String, seconds: float, how: String, after: Callable) -> void:
	var p: Node3D = game.player
	var off: Vector3 = p.global_position - where
	off.y = 0.0
	if off.length() < 0.05: off = -p.forward()
	var to: Vector3 = where + off.normalized() * short
	if how == "frisk": to = _beside(where, short, to)
	to.y = p.global_position.y
	# Where there is no room he does it from where he is.
	if off.length() < short or not p._room(to + Vector3(0, 0.03, 0), p.STAND): to = p.global_position
	p.armed = false
	off = to - where if how == "frisk" and (to - where).length() > 0.05 else off
	p.step_to(to, atan2(off.x, off.z), func() -> void:
		p.begin(what, seconds, after)
		p.heading = atan2(off.x, off.z)
		if how != "": p.person.pose(how))


## Whoever comes from the head or the feet goes to the nearer side of the body
## to kneel, not onto it.
func _beside(where: Vector3, short: float, to: Vector3) -> Vector3:
	for r: Dictionary in game.bodies.rows:
		if r.hidden or r.who.global_position != where: continue
		var line: PackedVector3Array = game.bodies._line(r)
		var side := (line[1] - line[2]).cross(Vector3.UP).normalized() * short
		if side == Vector3.ZERO: break
		if side.dot(to - where) < 0.0: side = -side
		var middle := line[1].lerp(line[2], 0.5)
		for way: Vector3 in [side, -side]:
			var there := Vector3(middle.x + way.x, game.player.global_position.y, middle.z + way.z)
			if game.player._room(there + Vector3(0, 0.03, 0), game.player.STAND) and game.clear(game.player.chest(), there + Vector3(0, 0.9, 0)): return there
		break
	return to


func _open_chest(c: Dictionary) -> void:
	game.cues.play("chest", c.at)
	at_it(c.at, 0.75, "search", 0.6, "lid", func() -> void:
		game.chest_open = c
		game.open("chest"))


func loot(i: int) -> void:
	at_it(chests[i].at, 0.75, "search", 1.3, "lid", _found.bind(i))
	game.cues.play("chest", chests[i].at)


func _found(i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([i, int(game.state.elapsed / REFILL)])
	var got: Array = []
	for row: Array in LOOT:
		var n := rng.randi_range(row[1], row[2])
		if n <= 0: continue
		game.state.give(row[0], n)
		got.append("%d %s" % [n, game.story.goods.items[row[0]].name.to_lower()])
	game.state.emptied[i] = game.state.elapsed + REFILL
	game.note("Found " + ", ".join(got) + ".")
	look()


func _take_back() -> void:
	at_it(game.state.evidence.at, 0.75, "search", 2.2, "lid", func() -> void:
		game.watch.recover()
		game.cues.play("chest", game.player.global_position)
		game.watch.noise(game.player.global_position, 5.0, "chest")
		game.note("You have your weapons back.")
		look())


func strip(r: Dictionary) -> void:
	# Papers in the pockets of the great are found by whoever puts a hand in them.
	if r.who.has_method("pockets"):
		var got: Array = r.who.pockets()
		if not got.is_empty(): game.note("Found " + ", ".join(got) + ".")
	game.loot(r.who)
	look()
