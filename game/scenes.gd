extends Node3D
## Stages: people who are put somewhere for a while because the story needs
## them, and friends who walk with the player or show the way. What stands on
## each stage is in game/story/scenes.json.
##
## A stage: actors [{tag, is: watch|folk, role, title, place, off, yaw, pose,
## bow, beat: [[place, off], ...]}], things [{tag, prop, place, off}] that a bullet breaks,
## says [[second, tag, words]], breaks: the tag whose fall makes the rest run,
## stays: seconds until they leave by themselves, leaves: what the screen says
## before the time that is left, exit: where to. boss: he is shown larger, grit:
## how much he can take.
## Of an actor besides: role, how he looks. steed, the horse he sits on. alone,
## the watch has nothing to do with him. attacks, from so many metres he comes by
## himself. by, he only stands there and does not count. as, a person of the
## story whose place he takes. then {dead: [], out: []}, what follows when he falls.
## A stage with flees [[place, off], ...]: whoever `runs` on it rides or runs from
## one to the next, waits when he is far ahead, and tires. "over" instead of points:
## along the way over the roofs that the plan knows; `from`, `to`: which part of it.
## catch: laid hold of, he gives up and can be talked to. race: he waits for nobody,
## and who comes to the end first has won. With meets, a scene
## that is told when he comes near for the first time. straw: a blade breaks it.
## shades: tags of those who are dressed like the one who `swaps`: each time he has
## only such a part of his strength left there is smoke, and all of them stand
## elsewhere. over: the point of the way over the roofs where he stands. An actor `late` comes with the so-manieth smoke. ends_with: the tag with
## whom it is over for all.
## furniture [[prop, place, off, yaw in degrees], ...]: what stands about and is nobody's aim.
##
## Facts it writes: <stage>.<tag>.down, .dead, .warned (a bullet struck beside
## them), .marked (looked at through a glass for a moment), .met (the player stood before them), <stage>.clear when nobody is left standing, .ran, .left, .seen when
## one of them went for the player. Of a runner: .there who ran a race and came to its end, .won when the player did, .caught, and <friend>.led when somebody has arrived.

const Figure := preload("res://game/people/figure.gd")
const Props := preload("res://props/props.gd")
const BESIDE := 2.4

var game: Node3D
var stages := {}
## Those who run or walk off a stage and are nobody's any more.
var leaving: Array[Node3D] = []
## A friend by id: {"to": Vector3} shows the way, {} walks along.
var along := {}
var _book: Dictionary
var _next_id := 9000
var _here := Vector3.ZERO
var _banter: Array = []
## The talk on the way: {row, line, left}.
var _talk := {}
var _quiet := 4.0
var _people_buf: Array[Node3D] = []


func setup(of: Node3D) -> void:
	game = of
	_book = game.story.read("scenes")
	_banter = game.story.read("banter")
	game.rifle.flight.struck.connect(_struck)


## Everybody here who is not kept in the lists of the watch or the court.
func people() -> Array[Node3D]:
	_people_buf.clear()
	if leaving.is_empty() and stages.is_empty(): return _people_buf
	_people_buf.append_array(leaving)
	for s: Dictionary in stages.values():
		for who: Node3D in s.who.values():
			if is_instance_valid(who) and not who.is_in_group("watch"): _people_buf.append(who)
	return _people_buf


func tick(dt: float) -> void:
	if not stages.is_empty():
		for id: String in stages.keys(): _play(id, stages[id], dt)
	if not leaving.is_empty():
		var i := leaving.size() - 1
		while i >= 0:
			var who := leaving[i]
			if not is_instance_valid(who) or not who.up():
				leaving.remove_at(i)
				i -= 1
				continue
			who.stride(dt)
			if not who.walking() and (who.away > 25.0 or not game.clear(game.player.eye(), who.eye())) or who.away > 150.0:
				leaving.remove_at(i)
				game.ways.forget(who)
				who.queue_free()
			i -= 1
	if not along.is_empty():
		for id: String in along.keys(): _walk(id, dt)
	_talk_on_the_way(dt)


func actor(tag: String) -> Node3D:
	var s: Dictionary = stages.get(tag.get_slice(".", 0), {})
	var who: Variant = s.get("who", {}).get(tag.get_slice(".", 1))
	return who if is_instance_valid(who) else null


# -------------------------------------------------------------------- stages

## `here` puts a stage without places of its own where the player happens to be.
func set_up(id: String, own := {}, here := Vector3.INF) -> void:
	if stages.has(id): return
	var row: Dictionary = own if not own.is_empty() else _book[id]
	if id == "levy" and own.is_empty() and game.ford.modern():
		row = row.duplicate(true)
		row.erase("stays")
		row.erase("leaves")
		row.erase("says")
		row.things = [{"tag":"jar", "prop":"wine_jar_one", "place":"farm_yard", "off":[-0.6,0,-0.4]}]
	_here = here
	var s := {"row": row, "who": {}, "things": {}, "time": 0.0, "said": 0, "over": false}
	stages[id] = s
	for a: Dictionary in row.get("actors", []):
		if game.state.know("%s.%s.down" % [id, a.tag]) or a.has("late"): continue
		_enter(id, s, a)
	s.about = row.get("furniture", []).map(_furnish)
	for t: Dictionary in row.get("things", []):
		if not game.state.know("%s.%s.down" % [id, t.tag]): s.things[t.tag] = _thing(id, t)


func _enter(id: String, s: Dictionary, a: Dictionary) -> void:
	var at := _stand(a)
	var who := _watchman(a, at) if a.is == "watch" else _somebody(a, at)
	who.title = a.title
	who.set_meta("stage", "%s.%s" % [id, a.tag])
	if s.row.get("guard_post", false): who.set_meta("guard_post", true)
	if id in ["collectors", "raid", "wolves", "play"] and a.get("alone", false):
		who.set_meta("bandit", id)
	s.who[a.tag] = who
	if a.has("as"):
		_stands_for(a.as, true)
		who.set_meta("as", a.as)
	if a.has("steed"): _on_horse(who, a.steed)
	if a.has("runs"):
		s.runs = {"tag": a.tag, "pace": float(a.runs)}
		who.set_meta("runs", true)


func _watchman(a: Dictionary, at: Vector3) -> Node3D:
	var yaw := deg_to_rad(a.get("yaw", 0.0)) + float(game.world.place(a.get("place", "")).get("yaw", 0.0))
	var duty := {"kind": "post", "at": at, "yaw": yaw}
	if a.has("beat"):
		var points: Array = a.beat.map(func(p: Array) -> Vector3: return game.spot(p[0], p[1]))
		duty = {"kind": "beat", "points": points, "loop": false, "off": Vector3.ZERO, "id": a.tag, "when": [0.0, 24.0], "tag": "stage"}
	var g: Node3D = game.watch._enlist(duty, at, a.get("bow", false), a.get("captain", false))
	g.rotation.y = yaw + PI
	if a.has("pose"): g.pose(a.pose)
	if a.has("role") and not a.role in ["guard", "guard_captain", "imperial"]: g.looks_like(a.role, int(a.get("seed", hash(a.tag) % 900)))
	g.alone = a.get("alone", false)
	g.attacks = float(a.get("attacks", 0.0))
	if a.has("grit"): g.toughen(float(a.grit))
	if a.get("boss", false): g.set_meta("boss", a.title)
	return g


## Somebody of the story is on a stage as one who can be fought: meanwhile he is
## nowhere else.
func _stands_for(id: String, on: bool) -> void:
	var f: Node3D = game.court.who(id)
	if f == null or not f.up() or f.gone_away: return
	f.with_me = on
	f.visible = not on
	f.body.collision_layer = 0 if on else f.LAYER
	if not on:
		f.stop = {}
		f.keep_hours(true)


func _on_horse(who: Node3D, kind: String) -> void:
	var s: Node3D = game.riding.add(kind, hash(str(who.get_meta("stage"))) % 900)
	s.owner_of = "nobody"
	s.title = game.riding.Steed.KINDS[kind].name
	s.set_meta("staged", true)
	game.riding.seat(who, s)


func _somebody(a: Dictionary, at: Vector3) -> Node3D:
	var f: Node3D = Figure.new()
	add_child(f)
	f.setup(game, _next_id, a.role, at, int(a.get("seed", _next_id)))
	_next_id += 1
	var stop := {"from": 0, "place": a.get("place", ""), "off": a.get("off", [0, 0, 0]) if a.has("place") else [at.x, at.y, at.z], "pose": a.get("pose", "idle"), "turn": deg_to_rad(a.get("yaw", 0.0))}
	f.begin({"id": a.tag, "name": a.title, "talk": a.get("talk", ""), "day": [stop], "refuge": stop})
	# On a roof he is nowhere that the map of ways knows of, and stays where he was put.
	if a.has("over"):
		f.with_me = true
		f.jump_to(at)
		f.pose(a.get("pose", "idle"))
		f.rotation.y = deg_to_rad(a.get("yaw", 0.0)) + PI
	return f


func _stand(a: Dictionary) -> Vector3:
	# On the way over the roofs, at one of its points.
	if a.has("over"): return _over(int(a.over), int(a.over))[0]
	if a.has("place"): return game.spot(a.place, a.get("off", [0, 0, 0]))
	return game.ways.nearest(_here + Vector3(a.off[0], a.off[1], a.off[2]))


func _thing(id: String, t: Dictionary) -> Node3D:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("stuff", "wood")
	body.set_meta("thing", "%s.%s" % [id, t.tag])
	if id=="reed_targets":
		game.missions.frontier.build_target(body)
		add_child(body)
		var site:Vector3=game.spot(t.place,t.off,false)
		site.y-=game.over(site)
		body.global_position=site
		return body
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.34, 0.42, 0.34) * (2.4 if id == "levy" else 1.0)
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	if DisplayServer.get_name() != "headless":
		var look: Node3D = load("res://props/props.gd").make(t.prop)
		if look:
			if id == "levy": look.scale *= 2.4
			body.add_child(look)
	add_child(body)
	var at: Vector3 = game.spot(t.place, t.get("off", [0, 0, 0]), false)
	# On the hills the ground is not where the place is.
	at.y -= game.over(at) if not game.world.site.streets or game.world.district(at) in ["Outside the walls", "Cloud Mountain", "Stone Ford"] else 0.0
	body.global_position = at
	return body


func _furnish(f: Array) -> Node3D:
	var from: Dictionary = game.world.place(f[1])
	var at: Vector3 = game.spot(f[1], f[2], false)
	var under: Dictionary = game.ray(at + Vector3(0, 2.5, 0), at - Vector3(0, 3.0, 0), 1)
	var node := StaticBody3D.new()
	node.collision_mask = 0
	node.set_meta("stuff", "wood")
	var solid := Props.solid(f[0])
	if solid:
		var holder := CollisionShape3D.new()
		holder.shape = solid
		holder.position = Props.solid_offset(f[0])
		node.add_child(holder)
	if DisplayServer.get_name() != "headless": node.add_child(Props.make(f[0]))
	add_child(node)
	node.global_transform = Transform3D(Basis(Vector3.UP, float(from.yaw) + deg_to_rad(float(f[3]))), under.position if under else at)
	return node


func _play(id: String, s: Dictionary, dt: float) -> void:
	s.time += dt
	var row: Dictionary = s.row
	var up := 0
	for tag: String in s.who:
		var who: Variant = s.who[tag]
		if not is_instance_valid(who): continue
		if not who.is_in_group("watch"):
			who.stride(dt)
			if (Engine.get_physics_frames() + who.id) % 24 == 0: who.think(24.0 * dt)
		if not who.up(): continue
		if not _by(row, tag): up += 1
		if row.has("meets") and who.away < 18.0 and not game.player.gone and not game.state.know(id + ".told") and not s.over:
			game.state.facts[id + ".told"] = true
			game.tales.append(row.meets)
		if who.away < 3.4 and not game.player.gone: game.state.facts["%s.%s.met" % [id, tag]] = true
		if who.is_in_group("watch") and who.mind == who.Mind.HUNT: game.state.facts[id + ".seen"] = true
	if s.has("runs"): _run_off(id, s)
	if row.has("swaps"): _vanish(id, s)
	var says: Array = row.get("says", [])
	while s.said < says.size() and float(says[s.said][0]) <= s.time:
		var line: Array = says[s.said]
		var who: Variant = s.who.get(line[1], game.court.who(line[1]))
		if is_instance_valid(who) and who.up() and not (who.is_in_group("watch") and who.active()):
			game.say(who, line[2], 160.0 if game.player.scoped else 45.0)
			who.act("point" if s.said % 2 else "shout")
		s.said += 1
	if s.over: return
	if up == 0 and not s.who.is_empty() and s.time > 0.1: _finish(id, "clear")
	elif row.has("stays") and s.time > float(row.stays) and not s.who.values().any(func(w: Variant) -> bool: return is_instance_valid(w) and w.is_in_group("watch") and w.active()):
		_finish(id, "left")
		_send_off(id, 1.3)


## Does he only stand by?
static func _by(row: Dictionary, tag: String) -> bool:
	for a: Dictionary in row.actors:
		if a.tag == tag and a.get("by", false): return true
	return false


## From one point of the way to the next, on a horse if he has one. He sets off
## when the player can follow, and nobody is lost for good: far ahead he waits.
func _flee(id: String, s: Dictionary, who: Node3D) -> void:
	if s.row.flees is String:
		_flee_over(id, s, who)
		return
	if not s.has("leg"):
		if s.time < 3.0 or game.player.doing != "ride" and who.away > 14.0: return
		s.leg = 0
		s.fled = s.time
		game.say(who, s.row.get("cry", "Stay away from me!"), 120.0)
	var way: Array = s.row.flees
	if who.away > 130.0:
		if who.walking(): who.halt()
		return
	var to: Vector3 = game.spot(way[int(s.leg) % way.size()][0], way[int(s.leg) % way.size()][1])
	if who.global_position.distance_to(to) < 9.0: s.leg = int(s.leg) + 1
	# All it has at first, and then less.
	var quick: float = s.runs.pace if s.time - s.fled < 40.0 else s.runs.pace * 0.8
	if not who.walking() or who.pace != quick or who.bound_for().distance_to(to) > 6.0: who.go(to, quick, true)


## Somebody with a purse goes from corner to corner until he is caught.
func _run_off(id: String, s: Dictionary) -> void:
	var who: Variant = s.who.get(s.runs.tag)
	if not is_instance_valid(who) or not who.up(): return
	who.with_me = true
	if s.row.has("flees"):
		_flee(id, s, who)
		return
	if who.away < 1.5: _catch(id, s, who)
	elif not who.walking():
		var off: Vector3 = (who.global_position - game.player.global_position).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
		who.go(game.ways.nearest(who.global_position + off * 24.0), s.runs.pace, true)


func _catch(id: String, s: Dictionary, who: Node3D) -> void:
	game.state.facts["%s.%s.caught" % [id, s.runs.tag]] = true
	who.halt()
	who.pose("kneel")
	who.face(game.player.global_position)
	s.erase("runs")


## Over the roofs, where there is no map of ways: along the points of the plan, on
## whatever is under them. He looks round, and slows down so that he is not lost.
func _flee_over(id: String, s: Dictionary, who: Node3D) -> void:
	var row: Dictionary = s.row
	if not s.has("leg"):
		if s.time < float(row.get("waits", 1.5)) or who.away > 16.0 and not row.has("race"): return
		s.leg = 0
		s.fled = s.time
		who.pose("idle")
		game.say(who, row.get("cry", "Stay away from me!"), 60.0)
		who.take_way(_over(int(row.get("from", 0)), int(row.get("to", 999))))
	if row.has("catch") and who.away < 1.7:
		game.say(who, row.catch, 40.0)
		_catch(id, s, who)
		return
	if not who.walking():
		game.state.facts[id + ".there"] = true
		if row.has("race"): s.erase("runs")
		else: who.pose("kneel")
		return
	var tired: bool = s.time - s.fled > float(row.get("tires", 25.0)) and not row.has("race")
	who.pace = s.runs.pace * (0.72 if tired else 1.0) * (0.45 if who.away > 26.0 and not row.has("race") else 1.0)
	who.breath = 1.0


## The part of the way over the roofs from one of its points to another, with
## what is under it found out step by step.
func _over(from: int, to: int) -> PackedVector3Array:
	var way: Array = game.world.plan.over
	var out := PackedVector3Array()
	var step := 1 if to >= from else -1
	var i := clampi(from, 0, way.size() - 1)
	var last := clampi(to, 0, way.size() - 1)
	var high := -INF
	while i != last:
		var a := Vector2(way[i][0], way[i][1])
		var b := Vector2(way[i + step][0], way[i + step][1])
		var n := maxi(1, ceili(a.distance_to(b) / 0.6))
		for k in n: high = _roof(out, a.lerp(b, float(k) / n), high)
		i += step
	_roof(out, Vector2(way[last][0], way[last][1]), high)
	return out


func _roof(out: PackedVector3Array, at: Vector2, high: float) -> float:
	var hit: Dictionary = game.ray(Vector3(at.x, 40.0, at.y), Vector3(at.x, 0.0, at.y), 1)
	# Over a gap he jumps.
	if hit and hit.position.y > high - 1.6: high = hit.position.y
	out.append(Vector3(at.x, high, at.y))
	return high


## One who fights like an actor: smoke, and he stands where another stood.
func _vanish(id: String, s: Dictionary) -> void:
	var row: Dictionary = s.row
	var n: int = s.get("smokes", 0)
	var lord: Variant = s.who.get(row.ends_with)
	if n >= row.swaps.size() or s.over or not is_instance_valid(lord) or not lord.up() or lord.held_by: return
	if lord.grit > lord.full_grit() * float(row.swaps[n]): return
	s.smokes = n + 1
	for a: Dictionary in row.actors: if int(a.get("late", 0)) == n + 1:
		_enter(id, s, a)
		s.who[a.tag].spot()
	var all: Array = [lord]
	for tag: String in row.shades: if is_instance_valid(s.who.get(tag)) and s.who[tag].up() and not s.who[tag].held_by: all.append(s.who[tag])
	var spots: Array = all.map(func(w: Node3D) -> Vector3: return w.global_position)
	var mid := Vector3.ZERO
	for at: Vector3 in spots:
		game.fx.dust(at + Vector3(0, 0.8, 0), Vector3.UP, 2.0)
		mid += at / spots.size()
	game.throwing._smoke(mid, 4.0)
	# Everybody on, and the one who counts never stays where he was.
	for i in all.size():
		all[i].jump_to(spots[(i + 1) % spots.size()])
		all[i].striking = -1.0
		all[i].staggered = 0.0
		all[i].busy = 0.5
	game.fight.lock(false)
	if row.has("cries"): game.say(lord, row.cries[n % row.cries.size()], 40.0)


func _finish(id: String, how: String) -> void:
	stages[id].over = true
	stages[id].over_at = game.state.elapsed
	game.state.facts["%s.%s" % [id, how]] = true
	game.state.facts[id + ".over"] = true


## The rest of a stage goes: at a run when somebody has just died of nothing.
func _send_off(id: String, pace: float) -> void:
	var s: Dictionary = stages[id]
	var exit: Array = s.row.get("exit", [game.world.site.exit, [0, 0, 0]])
	if game.world.place(exit[0]).is_empty(): exit = [game.world.site.exit, [0, 0, 0]]
	for tag: String in s.who.keys():
		var who: Variant = s.who[tag]
		if not is_instance_valid(who) or not who.up(): continue
		s.who.erase(tag)
		if is_instance_valid(who.steed) and who.away > 80.0:
			var horse: Node3D = who.steed
			game.riding.unseat(who)
			game.riding.remove(horse)
		if who == game.player.holding:
			# He goes nowhere with an arm round his neck. Let go, he is one more of the watch.
			who.remove_meta("stage")
			if who.is_in_group("watch"): who.duty = {"kind": "reserve"}
			continue
		if who.is_in_group("watch"):
			game.watch.guards.erase(who)
			who.remove_from_group("watch")
		who.pose("idle")
		who.face(null)
		who.go(game.spot(exit[0], exit[1]), pace, true)
		leaving.append(who)


## Whom or what a mission waits for is there. If they went, or were lost in some
## way that nobody thought of, they come again.
func needed(id: String) -> void:
	if not _book.has(id): return
	if stages.has(id):
		var s: Dictionary = stages[id]
		if not s.over and middle(id) != null: return
		if s.over and (game.state.know(id + ".clear") or game.state.know(id + ".ran")): return
		# It has only just ended, and the mission has not looked yet: Kou once left and stood there again.
		if s.over and game.state.elapsed - float(s.get("over_at", -99.0)) < 4.0: return
		strike(id)
	for how: String in ["over", "left", "seen"]: game.state.facts.erase("%s.%s" % [id, how])
	set_up(id)
	# All of them down, and yet it is not done: from the beginning.
	if middle(id) == null:
		strike(id)
		for a: Dictionary in _book[id].get("actors", []) + _book[id].get("things", []): game.state.facts.erase("%s.%s.down" % [id, a.tag])
		set_up(id)


## Off with them until they are wanted again, if he does not see it and nothing
## has begun yet.
func dismiss(id: String) -> void:
	if not stages.has(id) or stages[id].over: return
	for who: Variant in stages[id].who.values():
		if is_instance_valid(who) and (who.away < 60.0 and game.crowd.in_view(who.global_position) or who.is_in_group("watch") and who.active() or not who.up()): return
	strike(id)


## How many of a stage still stand, and of how many.
func standing(id: String) -> Array:
	if not stages.has(id): return [0, 0]
	var row: Dictionary = stages[id].row
	var all: int = row.get("things", []).size()
	for a: Dictionary in row.get("actors", []):
		if not a.get("by", false): all += 1
	var n := 0
	for who: Variant in _meant(id): if is_instance_valid(who) and (not who.has_method("up") or who.up()): n += 1
	return [n, all]


## [words, seconds left] for a stage that leaves by itself and says so.
func stay(id: String) -> Array:
	if id == "levy" and game.ford.clock() >= 0.0: return ["Stop Kou in", game.ford.clock()]
	var s: Dictionary = stages.get(id, {})
	if s.is_empty() or s.over or not s.row.has("leaves"): return []
	return [s.row.leaves, maxf(0.0, float(s.row.stays) - s.time)]


## Somebody was looked at through a glass for a moment.
func looked_at(who: Node3D) -> void:
	if who.is_in_group("figures") and who.row.has("fates"): game.state.facts["seen." + who.row.id] = true
	if who.has_meta("stage"): game.state.facts[who.get_meta("stage") + ".marked"] = true


## Sends a stage home by its own exit.
func leave(id: String, pace: float) -> void:
	if not stages.has(id): return
	if not stages[id].over: _finish(id, "left")
	_send_off(id, pace)


## Where a stage is, for the mark on the screen: the first who stands, or the
## first thing.
func middle(id: String) -> Variant:
	if not stages.has(id): return null
	for who: Variant in _meant(id):
		if is_instance_valid(who) and (not who.has_method("up") or who.up()): return who.global_position
	return null


## Those on a stage whom it is about.
func _meant(id: String) -> Array:
	var s: Dictionary = stages[id]
	var out: Array = []
	for t: String in s.who:
		if not _by(s.row, t): out.append(s.who[t])
	for thing: Variant in s.things.values():
		out.append(thing)
	return out


## A blade or a foot from the saddle against what stands there to be hit.
func cut_down(at: Vector3, reach: float) -> bool:
	for id: String in stages: for thing: Variant in stages[id].things.values():
		if not is_instance_valid(thing) or not stages[id].row.get("straw", false) or thing.global_position.distance_to(at) > reach: continue
		_struck({"from_saddle":true}, {"collider": thing, "position": thing.global_position + Vector3(0, 1.0, 0)})
		return true
	return false


## A beaten extortionist can be searched, hidden or carried. When he
## recovers the street is already won, even if the player hasn't yet
## reported back. Never restore a guard post or send a watch runner.
func concede(who: Node3D) -> bool:
	var id: String = who.get_meta("bandit", "")
	if id == "" or not game.state.know(id + ".clear"): return false
	var tag: String = who.get_meta("stage", "").get_slice(".",1)
	if stages.has(id) and stages[id].who.get(tag) == who:
		stages[id].who.erase(tag)
	who.remove_meta("stage")
	game.watch.guards.erase(who)
	who.remove_from_group("watch")
	who.mind = who.Mind.CALM
	who.attacks = 0.0
	who.go(game.spot(game.world.site.exit, [0,0,0]), 1.7, true)
	leaving.append(who)
	return true


func strike(id: String) -> void:
	if not stages.has(id): return
	var s: Dictionary = stages[id]
	for a: Dictionary in s.row.get("actors", []): if a.has("as"): _stands_for(a.as, false)
	_send_off(id, 1.4)
	if id in ["doormen", "collector"]:
		for who: Variant in s.who.values(): game.ford.withdraw(id, who)
	for thing: Variant in s.things.values() + s.get("about", []):
		if is_instance_valid(thing): thing.queue_free()
	stages.erase(id)


## Main tells of everyone who falls.
func fell(who: Node3D, dead: bool) -> void:
	if not who.has_meta("stage"): return
	var tag: String = who.get_meta("stage")
	game.state.facts[tag + ".down"] = true
	if dead: game.state.facts[tag + ".dead"] = true
	var id := tag.get_slice(".", 0)
	if not stages.has(id): return
	var s: Dictionary = stages[id]
	for a: Dictionary in s.row.get("actors", []):
		if a.tag != tag.get_slice(".", 1): continue
		if a.has("as") and game.court.who(a.as): game.court.who(a.as).gone_away = true
		if a.has("then"): game.story.apply(a.then.get("dead" if dead else "out", []))
	if s.row.get("ends_with", "") == tag.get_slice(".", 1):
		_finish(id, "clear")
		_send_off(id, 3.0)
		return
	if s.row.get("breaks", "") == tag.get_slice(".", 1) and dead and not game.state.know(id + ".seen"):
		_finish(id, "ran")
		for other: Variant in s.who.values():
			if is_instance_valid(other) and other != who and other.up():
				game.say(other, s.row.get("cry", "Thunder! Thunder, out of a clear sky!"), 200.0)
				break
		_send_off(id, 4.6)


## A bullet that strikes beside a man is a message.
func _struck(_shot: Dictionary, hit: Dictionary) -> void:
	var what: Object = hit.collider
	if what and what.has_meta("thing"):
		var tag: String = what.get_meta("thing")
		if tag.begins_with("reed_targets."): return
		if tag.begins_with("drill_posts."):
			if not _shot.get("from_saddle",false):
				game.note("The bolt sticks. Hu wants to see you strike from the saddle.")
				return
			game.note("Straw flying. %d of 3." % (4 - stages.drill_posts.things.size()))
		game.state.facts[tag + ".down"] = true
		game.fx.dust(hit.position, Vector3.UP, 0.8)
		what.queue_free()
		var id := tag.get_slice(".", 0)
		if stages.has(id):
			stages[id].things.erase(tag.get_slice(".", 1))
			if tag == "levy.jar" and not stages[id].over:
				game.legend.spared()
				game.state.facts["levy.spared"] = true
				_finish(id, "ran")
				_send_off(id, 4.6)
				return
			if stages[id].things.is_empty() and stages[id].who.is_empty(): _finish(id, "clear")
		return
	if what and what.has_meta("who"): return
	for id: String in stages:
		for tag: String in stages[id].who:
			var who: Variant = stages[id].who[tag]
			var fact := "%s.%s.warned" % [id, tag]
			if not is_instance_valid(who) or not who.up() or game.state.know(fact): continue
			if who.global_position.distance_to(hit.position) > BESIDE and who.eye().distance_to(hit.position) > BESIDE: continue
			game.state.facts[fact] = true
			who.act("startle")
			game.legend.spared()
			if stages[id].row.get("breaks", "") == tag:
				game.state.facts[id + ".spared"] = true
				_finish(id, "ran")
				game.say(who, stages[id].row.get("cry", "Thunder! Thunder, out of a clear sky!"), 200.0)
				_send_off(id, 4.6)
			return


# ------------------------------------------------------------------- friends

## Walks with the player, or shows the way to a place and waits for them.
func walk_with(id: String, to := "") -> void:
	var f: Node3D = game.court.who(id)
	if f == null: return
	f.with_me = true
	f.visible = true
	f.body.collision_layer = f.LAYER
	f.pose("idle")
	f.face(null)
	along[id] = {"to": game.spot(to, [0, 0, 0])} if to != "" else {}
	if to != "": game.state.facts.erase(id + ".led")


func go_home(id: String) -> void:
	along.erase(id)
	var f: Node3D = game.court.who(id)
	if f == null: return
	f.with_me = false
	f.stop = {}
	f.halt()


## Two people on a road talk. Each exchange comes once, in its turn, and waits
## while they are apart, hunted, or somebody else is speaking.
func hush() -> void:
	_talk.clear()
	_quiet = 3.8
	game.spoken.clear()


func _talk_on_the_way(dt: float) -> void:
	if not game.tales.is_empty() or not game.endings.is_empty(): return
	if not _talk.is_empty() and not game.story.holds(_talk.row.when):
		hush()
		return
	_quiet -= dt
	if _talk.is_empty():
		if _quiet > 0.0 or along.is_empty(): return
		_quiet = 1.0
		for row: Dictionary in _banter:
			if game.state.know("said." + row.id) or not along.has(row.who) or not game.story.holds(row.when): continue
			if game.court.who(row.who).away > 6.0: continue
			_talk = {"row": row, "line": -1, "left": 0.0}
			game.state.facts["said." + row.id] = true
			return
		return
	var f: Node3D = game.court.who(_talk.row.who)
	if f == null or not f.up() or not along.has(_talk.row.who):
		_talk = {}
		return
	if f.away > 9.0 or game.watch.hunted(): return
	_talk.left -= dt
	if _talk.left > 0.0: return
	_talk.line += 1
	if _talk.line >= _talk.row.lines.size():
		_talk = {}
		_quiet = 7.0
		return
	var line: Array = _talk.row.lines[_talk.line]
	var who: Node3D = game.player if line[0] == "you" else f
	game.say(who, line[1], 20.0)
	game.cues.play("murmur", who.eye())
	if who == f: f.watch_point(game.player.eye())
	_talk.left = 1.2 + line[1].length() * 0.056


func _walk(id: String, _dt: float) -> void:
	var f: Node3D = game.court.who(id)
	if f == null or not f.up() or f.gone_away:
		along.erase(id)
		return
	if (Engine.get_physics_frames() + f.id) % 20: return
	var me: Vector3 = game.player.global_position
	var row: Dictionary = along[id]
	# On a horse beside him: riding/company.gd.
	if row.has("ride"): return
	if row.has("to"):
		var f_dist: float = f.global_position.distance_to(row.to)
		var me_dist: float = me.distance_to(row.to)
		var player_ahead: bool = me_dist < f_dist + 4.0
		if f_dist < 2.5:
			game.state.facts[id + ".led"] = true
			f.face(me)
		elif not player_ahead and f.away > 14.0:
			if f.walking(): f.halt()
			f.face(me)
		else:
			var pace: float = clampf(1.55 + maxf(0.0, f.away - 8.0) * 0.14, 1.55, 3.4) if player_ahead else 1.55
			if not f.walking() or absf(f.pace - pace) > 0.45:
				f.go(row.to, pace, true)
		return
	# Beside him, a little behind. Close enough is close enough.
	if f.away > 60.0 and not game.clear(game.player.eye(), f.eye()): f.jump_to(game.ways.nearest(me - game.player.forward() * 6.0))
	elif f.away > 3.2 and (not f.walking() or f.bound_for().distance_to(me) > 3.5):
		f.go(me - game.player.forward() * 1.2 + game.player.forward().cross(Vector3.UP), clampf(f.away * 0.5, 1.3, 4.6), true)
	elif f.away <= 2.2 and f.walking() and game.player.speed() < 0.4: f.halt()
