extends RefCounted
## An arm round somebody's neck. Whoever is held stands before the player, goes
## where he goes, and stops what is shot at him. Then he is asked, put to
## sleep, let go or killed.

## Seconds until he twists loose. A captain takes half as long.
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
	who.global_position = at
	who._track = at
	who.rotation.y = p.yaw
	who.velocity = p.velocity
	who.person.move(p.velocity, false)
	if p.doing == "": left -= dt
	if left <= 0.0:
		game.note("He twists out of your arm.")
		let_go()


## What the hands may do now, in the words of the screen.
func offers() -> Array:
	var use := {} if who.asked else {"label": "Make %s talk" % ("him" if who.kind != "townswoman" else "her"), "act": ask, "at": who.global_position}
	return [use, {"label": "Put to sleep", "act": finish.bind(false)}]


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


## To sleep, or with the knife.
func finish(kill: bool) -> void:
	if who == null or game.player.doing != "": return
	who.act("grabbed")
	game.player.person.act("grab")
	game.player.begin("take", 0.7 if kill else 1.9, _done.bind(kill))


func _done(kill: bool) -> void:
	var whom := who
	lost()
	if whom == null or not is_instance_valid(whom) or not whom.up(): return
	var push: Vector3 = game.player.forward() * 0.4
	if kill:
		game.cues.play("knife", whom.global_position)
		game.killed(whom, push, "knife")
	else: game.knocked(whom, push)
	game.reach.look()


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
