extends RefCounted
## An arm round somebody's neck. Whoever is held stands before the player, goes
## where he goes, and stops what is shot at him. Then he is asked, put to
## sleep, let go or killed.

## Seconds until he twists loose. A captain takes half as long.
const Flight := preload("res://game/people/knockback.gd")
const LONG := 24.0
const BEFORE := 0.42

var game: Node3D
var who: Node3D
var left := 0.0


func _init(of: Node3D) -> void:
	game = of


func on() -> bool:
	return who != null


func hold(whom: Node3D) -> void:
	var p: Node3D = game.player
	who = whom
	left = LONG * (0.5 if who.get("captain") else 1.0)
	p.holding = who
	p.taking = true
	p.armed = false
	p.scoped = false
	p.crouch(false)
	p.velocity = Vector3.ZERO
	p.yaw = atan2(-(who.global_position - p.global_position).x, -(who.global_position - p.global_position).z)
	who.halt()
	who.held_by = p
	who.pose("idle")
	who.watch_point(null)
	who.act("grabbed")
	# Arms up and forward: with somebody before them they are round him.
	p.person.pose("aim")
	p.person.act("grab")
	game.cues.play("choke", who.global_position)
	game.watch.noise(who.global_position, 2.2, "struggle", who)


func tick(dt: float) -> void:
	if who == null: return
	var p: Node3D = game.player
	if not is_instance_valid(who) or not who.up():
		lost()
		return
	if p.gone or p.doing not in ["", "ask", "take"] or p.velocity.y < -3.0:
		let_go()
		return
	var at: Vector3 = p.global_position + p.forward() * BEFORE
	if not game.clear(p.chest(), p.chest() + p.forward() * 0.75): at = p.global_position + p.forward() * 0.12
	# On a slope he stands on it, and not in it.
	at.y = p.ground_at(at, at.y)
	who.global_position = at
	who._track = at
	who.rotation.y = p.yaw
	who.velocity = p.velocity
	who.person.move(p.velocity, false)
	if p.doing == "": left -= dt
	if left <= 0.0:
		game.note("He broke free.")
		let_go()


## What the hands may do now, in the words of the screen.
func offers() -> Array:
	var spot: Dictionary = game.reach._stash(game.player.global_position)
	if not spot.is_empty(): return [{"label": "Push him into the water" if spot.has("drown") else "Stuff him into the %s" % spot.get("what", "hay"), "act": stuff.bind(spot), "at": who.global_position}, {}]
	var use := {} if who.asked else {"label": "Make %s talk" % ("him" if who.kind != "townswoman" else "her"), "act": ask, "at": who.global_position}
	return [use, {}]


func ask() -> void:
	if who == null or who.asked or game.player.doing != "": return
	game.watch.noise(who.global_position, 4.0, "talk", who)
	game.player.begin("ask", 1.5, _told)


func _told() -> void:
	if who == null or not is_instance_valid(who): return
	game.player.taking = true
	game.player.person.pose("aim")
	who.asked = true
	var got: Dictionary = {}
	if game.story.has_method("question"): got = game.story.question(who)
	if got.get("line", "") == "": got = {"line": stock_line(), "gives": []}
	game.say(who, got.line, 9.0)
	game.cues.play("murmur", who.eye())
	game.story.apply(got.get("gives", []))
	left = maxf(left, 8.0)


func stock_line() -> String:
	var lines: Array = game.watch.calls["asked" if who.is_in_group("watch") else "asked_street"]
	return lines[who.id % lines.size()]


## In one's arms everything is quiet, and one move is enough. Choked, he sleeps
## for a while and nothing worse has been done. Killed, he does not wake, and
## whoever hears of it takes it otherwise: the throat, or with no knife the neck.
func finish(kill: bool) -> void:
	if who == null or game.player.doing != "": return
	var p: Node3D = game.player
	var whom := who
	var blade: bool = kill and game.has_hand("knife")
	if blade: p.person.knife(true)
	whom.person.act("slit_by" if blade else "grabbed", 1.7 if blade else 1.4)
	p.person.act("slit" if blade else ("snap" if kill else "grab"), 1.7 if blade else (1.0 if kill else 1.4))
	game.cues.play("choke" if not kill or blade else "cloth", whom.global_position)
	if kill: game.get_tree().create_timer(0.36 if blade else 0.52).timeout.connect(func() -> void:
		if not is_instance_valid(whom) or p.doing != "take": return
		game.view.jolt(0.2)
		if blade:
			game.cues.play("knife", whom.global_position)
			game.fx.blood(whom.eye() + whom.forward() * 0.14 - Vector3(0, 0.16, 0), whom.forward(), 1.3)
		else:
			game.cues.play("impact_wood", whom.eye(), 12.0)
			whom.person.reel(whom.global_basis.x, 3.0, "side"))
	p.begin("take", (0.85 if blade else 0.72) if kill else 1.4, func() -> void:
		if p.wields != "knife": p.person.knife(false)
		_done(kill))


func _done(kill: bool) -> void:
	var whom := who
	lost()
	if whom == null or not is_instance_valid(whom) or not whom.up(): return
	var push: Vector3 = game.player.forward() * 0.4
	if kill: game.killed(whom, push, "knife")
	else: game.knocked(whom, push)
	game.reach.look()
	game.reach._look_for_next(whom)


## Into the hay, a chest or the canal with him, just as he is.
func stuff(spot: Dictionary) -> void:
	if who == null or game.player.doing != "": return
	var whom := who
	game.player.person.act("grab", 1.6)
	game.player.begin("take", 0.9, func() -> void:
		lost()
		if not is_instance_valid(whom) or not whom.up(): return
		game.knocked(whom, Vector3.ZERO)
		game.reach.put_away(whom, spot)
		game.note("He is out cold and out of sight."))


## From in front, at one who sees it coming. He may throw the arm off: less
## likely the more he has taken already, and never while he reels.
func reach_for(whom: Node3D) -> void:
	var p: Node3D = game.player
	if who != null or not game.fight.able() or p.doing != "": return
	var odds: float = 0.35 + 0.5 * (1.0 - clampf(whom.grit / whom.full_grit(), 0.0, 1.0)) + 0.05 * game.fight.flow
	if whom.captain: odds *= 0.6
	if whom.get("master"): odds *= 0.6
	if whom.staggered > 0.0: odds = 1.0
	var to: Vector3 = whom.global_position - p.global_position
	to.y = 0.0
	p.facing = atan2(-to.x, -to.z)
	p.person.act("grab", 2.4)
	p.slide_to(whom.global_position - to.normalized() * 0.95, 0.2)
	game.cues.play("cloth", p.global_position)
	p.begin("reach", 0.26, func() -> void:
		if not is_instance_valid(whom) or not whom.up(): return
		if randf() < odds:
			whom.striking = -1.0
			# Keep the original resistance roll. A successful reach from
			# the front frees the weapon. A quiet hold from behind still
			# offers questioning immediately and makes no dropped noise.
			var steel: String = whom.person._prop
			if game.blade(): game.equip("")
			var freed: bool = game.in_hand() == "" and whom.lose_weapon()
			hold(whom)
			if freed: game.fight.snatch.offer(game.fight, whom, steel, true)
			# He knows what is happening to him, and works on it.
			left = 9.0 if not whom.captain else 5.0
			return
		_thrown_off(whom, to.normalized()))


func _thrown_off(whom: Node3D, way: Vector3) -> void:
	whom.act("cross")
	whom._reload = maxf(whom._reload, 0.5)
	game.player.person.reel(-way, 1.5, "body")
	game.fight.shoved(-way)
	game.cues.play("hit", whom.eye())
	game.view.jolt(0.4)
	game.stop_short(0.06)
	game.ui.hud.tell("He pushed you off")


## Away with him, with a boot behind it: into a wall, into his friends, or over
## an edge.
func shove() -> void:
	if who == null or game.player.doing != "": return
	var whom := who
	var p: Node3D = game.player
	var way: Vector3 = p.forward()
	lost()
	p.person.act("kick", 1.3)
	whom.jump_to(whom.global_position)
	game.cues.play("takedown", whom.global_position)
	game.watch.noise(whom.global_position, 7.0, "struggle", whom)
	whom.person.reel(way, 1.6, "body")
	game.view.punch(0.6)
	if not whom.is_in_group("watch"):
		var civ_edge := Flight.edge_drop(game, whom.global_position, way, 2.4)
		if not civ_edge.is_empty():
			Flight.launch_over(game, whom, way, civ_edge)
			return
		whom.fright(p.global_position, true)
		return
	var origin: Vector3 = whom.global_position
	var edge := Flight.edge_drop(game, origin, way, 2.4)
	whom.staggered = 2.4
	whom._shove = way * 7.0
	if not edge.is_empty():
		# Towards the opening, which may be a step along the wall.
		var gate: Vector3 = (edge.gate - origin) * Vector3(1, 0, 1)
		whom._shove = gate.normalized() * 7.0 if gate.length() > 0.12 else Vector3.ZERO
	if edge.is_empty():
		whom._know(p.global_position)
		whom.spot()
	var chest: Vector3 = origin + Vector3(0, 1.0, 0)
	var wall: Dictionary = {} if not edge.is_empty() else game.ray(chest, chest + way * 2.4, 1)
	var on: Vector3 = origin + way * 2.2
	var delay := 0.22
	if not edge.is_empty():
		# The foot arrives, he is driven to the wall, and goes over it.
		delay = clampf(((edge.gate - origin) * Vector3(1, 0, 1)).length() / 7.0, 0.08, 0.22)
	elif wall:
		delay = clampf(chest.distance_to(wall.position) / 7.0, 0.05, 0.4)
	game.get_tree().create_timer(delay).timeout.connect(func() -> void:
		if not is_instance_valid(whom) or not whom.up(): return
		if not edge.is_empty():
			Flight.launch_over(game, whom, way, edge)
			return
		if wall:
			game.cues.play("impact_body", whom.global_position)
			game.fx.dust(wall.position, wall.normal, 0.8)
			game.view.jolt(0.45)
			game.stop_short(0.09)
			game.knocked(whom, way * 0.8)
			return
		if game.reach.water_at(on):
			game.cues.play("splash", on)
			game.knocked(whom, way)
			game.reach.put_away(whom, {"at": Vector3(on.x, -1.8, on.z), "drown": true})
			return
		for g: Node3D in game.around(whom.global_position, 1.7):
			if g == whom or not g.is_in_group("watch") or not g.up(): continue
			g.striking = -1.0
			g.staggered = 2.0
			g.person.reel(way, 1.3, "body")
			g._shove = way * 3.0
			game.cues.play("impact_body", g.global_position))


## The arm is empty, whatever became of him.
func lost() -> void:
	if is_instance_valid(who): who.held_by = null
	who = null
	if game.player.holding: game.player.person.pose("idle")
	game.player.holding = null
	game.player.taking = false


## He gets his breath back first. Then a guard calls out, unless he is more
## afraid than angry, and anyone else runs.
func let_go() -> void:
	var whom := who
	lost()
	if whom == null or not is_instance_valid(whom) or not whom.up(): return
	whom.jump_to(game.ways.nearest(whom.global_position) if game.over(whom.global_position) < 2.2 else whom.global_position)
	game.cues.play("takedown", whom.global_position)
	if not whom.is_in_group("watch"):
		if whom.has_method("fright"): whom.fright(game.player.global_position, true)
		return
	if randf() < game.watch.legend("fear") * 0.8:
		whom.turn_to(whom.Mind.RETURN)
		whom.say("afraid")
		whom.go(game.watch.barracks, 4.6, true)
		return
	whom.staggered = 1.6
	whom._know(game.player.global_position)
	whom.turn_to(whom.Mind.SEARCH)
	whom.meter = 0.95
