extends Node
## What the hands can do here: one thing to use, one person to take hold of.

const NEAR := 2.4
## Seconds after which a held key means quietly.
const HOLD := 0.28
const LOOT := [["timber", 2, 4], ["salvage", 1, 3], ["coin", 1, 3], ["stone", 0, 2], ["rounds", 0, 2], ["cracker", 0, 1], ["medicine", 0, 1]]
const REFILL := 720.0

var game: Node3D
## {label, act: Callable, at}
var use := {}
## {label, who, body, spot}
var grip := {}
var chests: Array = []
var _press := {}
var _clock := 0.0
var _papers: Array[Dictionary] = []


func setup(of: Node3D) -> void:
	game = of
	chests = game.marks.of("chest")
	for id: String in game.story.papers:
		var p: Dictionary = game.story.papers[id]
		if p.has("place"): _papers.append({"id": id, "at": game.spot(p.place, p.get("off", [0, 0, 0]), false), "when": p.get("when", [])})
	if DisplayServer.get_name() != "headless":
		for row in _papers:
			var sheet := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.2, 0.012, 0.28)
			sheet.mesh = box
			add_child(sheet)
			sheet.global_position = row.at
			row.node = sheet


func paper_at(id: String) -> Vector3:
	for row in _papers:
		if row.id == id: return row.at
	return Vector3.INF


func tick(dt: float) -> void:
	_clock -= dt
	if _clock <= 0.0:
		_clock = 0.12
		look()
	if not _press.is_empty():
		_press.time += dt
		if _press.time >= HOLD: _take(true)


func look() -> void:
	use = {}
	grip = {}
	var p: Node3D = game.player
	if p.gone or (p.doing != "" and p.doing != "hide"): return
	if p.doing == "hide":
		use = {"label": "Climb out", "act": p.stop_doing, "at": p.hiding_at}
		return
	_find_grip()
	if p.carrying: return
	var best := NEAR
	for o in _offers():
		var d: float = o.at.distance_to(p.global_position + Vector3(0, 0.6, 0)) * o.get("weight", 1.0)
		if d < best:
			best = d
			use = o


func _find_grip() -> void:
	var p: Node3D = game.player
	var at: Vector3 = p.global_position
	if p.carrying:
		grip = {"label": "Put the body down", "act": put_down}
		var spot := _stash(at)
		if not spot.is_empty(): grip = {"label": spot.label, "act": stash.bind(spot)}
		return
	for who: Node3D in game.around(at, 2.4):
		if who.global_position.distance_to(at) > (2.4 if who.get("staggered") else 1.75) or not who.up() or not who.visible or absf(who.global_position.y - at.y) > 1.2: continue
		if can_take(who):
			grip = {"label": "Knock out", "who": who}
			return
	var down: Dictionary = game.bodies.nearest(at, 1.8)
	if not down.is_empty(): grip = {"label": "Lift the body", "act": lift.bind(down.who)}


## From behind, or while he reels from a parried blow.
func can_take(who: Node3D) -> bool:
	if who.get("staggered") != null and who.staggered > 0.0: return true
	var to: Vector3 = game.player.global_position - who.global_position
	to.y = 0.0
	return to.normalized().dot(who.forward()) < 0.1


# -------------------------------------------------------------- taking hold

func press(kill: bool) -> void:
	if not kill and _parry(): return
	if grip.has("act"):
		if not kill: grip.act.call()
	elif grip.has("who"): _press = {"kill": kill, "who": grip.who, "time": 0.0}


func let_go() -> void:
	if not _press.is_empty(): _take(false)


## A tap is quick and heard next door. A long press is slow and hardly heard.
func _take(quietly: bool) -> void:
	var who: Variant = _press.who
	var kill: bool = _press.kill
	_press = {}
	if not is_instance_valid(who): return
	if not who.up() or not can_take(who) or who.global_position.distance_to(game.player.global_position) > 2.6: return
	var p: Node3D = game.player
	p.armed = false
	p.scoped = false
	p.taking = true
	var length := 2.4 if quietly else 0.75
	who.halt()
	who.busy = length
	who.act("grabbed")
	who.busy = length
	if who.get("staggered") != null: who.staggered = length + 0.2
	p.person.act("grab")
	p.yaw = atan2(-(who.global_position - p.global_position).x, -(who.global_position - p.global_position).z)
	# The two motions are one hold: 0.42 m apart, both facing the same way.
	var ahead: Vector3 = p.forward()
	who.rotation.y = p.yaw
	var behind: Vector3 = who.global_position - ahead * 0.42
	behind.y = p.global_position.y
	p.create_tween().tween_property(p, "global_position", behind, 0.16)
	game.cues.play("choke" if quietly else "takedown", who.global_position)
	game.watch.noise(who.global_position, 2.2 if quietly else 10.0, "struggle", who)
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


func _parry() -> bool:
	for g: Node3D in game.around(game.player.global_position, 3.0):
		if g.get("striking") == null or g.ranged: continue
		if g.striking >= 0.0 and g.striking <= g.PARRY:
			g.parried()
			game.cues.play("parry", g.eye())
			game.fx.spark(g.eye() + g.forward() * 0.6, 0.5)
			game.view.jolt(0.4)
			look()
			return true
	return false


func lift(who: Node3D) -> void:
	var p: Node3D = game.player
	p.armed = false
	p.scoped = false
	p.crouch(false)
	game.cues.play("body_lift", who.global_position)
	p.begin("lift", 0.9, carry.bind(who))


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
	who.global_position = game.ways.nearest(p.global_position + p.forward() * 0.7) if p.global_position.y < 2.0 else p.global_position
	var floor_: Dictionary = game.ray(who.global_position + Vector3(0, 0.8, 0), who.global_position - Vector3(0, 1.5, 0), 1)
	if floor_: who.global_position.y = floor_.position.y
	who.person.limp(false)
	game.cues.play("body_fall", who.global_position)
	game.captive(who)


func _stash(at: Vector3) -> Dictionary:
	for m: Dictionary in game.marks.of("hide"):
		if m.at.distance_to(at) < 2.6: return {"label": "Hide the body in the hay", "at": m.at}
	for m: Dictionary in chests:
		if m.at.distance_to(at) < 2.0: return {"label": "Hide the body in the chest", "at": m.at}
	for a: Dictionary in game.world.areas("water"):
		if game.zones.inside(a.box, at, 2.2) and at.y < 1.0: return {"label": "Let the body into the canal", "at": Vector3(at.x, -1.8, clampf(at.z, a.box[1] + 2.0, a.box[3] - 2.0)), "drown": true}
	return {}


func stash(spot: Dictionary) -> void:
	var who: Node3D = game.player.carrying
	put_down()
	who.global_position = spot.at
	if spot.has("drown"):
		game.cues.play("splash", spot.at)
		if who.life == who.Life.OUT: game.killed(who, Vector3.DOWN, "drowned")
	else: game.cues.play("hay", spot.at)
	game.bodies.hide(game.bodies.row_of(who))
	look()


# --------------------------------------------------------- things to be used

func _offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p: Node3D = game.player
	var at: Vector3 = p.global_position
	var close := func(q: Vector3, r := 3.0) -> bool: return absf(q.x - at.x) < r and absf(q.z - at.z) < r and absf(q.y - at.y) < r
	var low := Vector3(0, 0.6, 0)
	for row in _papers:
		if row.has("node"): row.node.visible = not row.id in game.state.papers and game.story.holds(row.when)
		if close.call(row.at) and not row.id in game.state.papers and game.story.holds(row.when):
			out.append({"label": "Read: " + game.story.papers[row.id].title, "act": game.read_paper.bind(row.id), "at": row.at, "weight": 0.5})
	for i in chests.size():
		if close.call(chests[i].at) and game.state.emptied.get(i, 0.0) <= game.state.elapsed:
			out.append({"label": "Search the chest", "act": loot.bind(i), "at": chests[i].at + low})
	for l: Dictionary in game.marks.of("ladder"):
		if close.call(l.at): out.append({"label": "Climb the ladder", "act": p.take_ladder.bind(l), "at": l.at + low})
		var top: Vector3 = l.at - Vector3(sin(l.yaw), 0, cos(l.yaw)) * 1.2 + Vector3(0, l.height, 0)
		if close.call(top): out.append({"label": "Climb down", "act": p.take_ladder.bind(l), "at": top + low})
	for d: Dictionary in game.doors.rows:
		if not close.call(d.at, 3.4): continue
		if d.id == "south_gate": continue
		if game.doors.can_open(d, at): out.append({"label": "Shut the gate" if d.want > 0.5 else "Open the gate", "act": game.doors.use.bind(d), "at": d.at + low, "weight": 1.2})
		else: out.append({"label": "Barred from inside", "act": func() -> void: game.cues.play("refuse"), "at": d.at + low, "weight": 1.2})
	if absf(at.x) < 5.0 and at.z > 160.0 and at.y < 4.0: out.append({"label": "Leave Lingzhou for good", "act": game.leave, "at": at + low})
	for m: Dictionary in game.marks.of("hide"):
		if close.call(m.at, 3.6): out.append({"label": "Hide in the hay", "act": _hide.bind(m.at), "at": m.at + low})
	for m: Dictionary in game.marks.of("pray"):
		if close.call(m.at): out.append({"label": "Pray at the burner", "act": _settle.bind("pray", "kneel", m), "at": m.at + low})
	for m: Dictionary in game.marks.of("seat"):
		if close.call(m.at): out.append({"label": "Sit", "act": _settle.bind("sit", "sit", m), "at": m.at + low, "weight": 1.3})
	if game.state.worn in ["servant", "monk"] and game.disguise.zone.rank > 0:
		out.append({"label": "Sweep the court", "act": _settle.bind("sweep", "sweep", {"at": at, "yaw": p.yaw}), "at": at + Vector3(0, 0.6, 1.9)})
	for m: Dictionary in game.marks.of("hideout"):
		if close.call(m.at, 4.0): out.append({"label": "Go into the hideout" if game.state.base == m.id else ("Look over this place" if game.state.base < 0 else "An empty shelter"), "act": game.open_hideout.bind(int(m.id)), "at": m.at + low})
	for m: Dictionary in game.marks.of("drum"):
		if close.call(m.at) and not game.state.know("cut." + str(m.at)) and p.crouched:
			out.append({"label": "Slit the drum skin", "act": game.cut_drum.bind(m), "at": m.at + low})
	for m: Dictionary in game.marks.of("notice"):
		if close.call(m.at): out.append({"label": "Read the notice board", "act": game.read_board, "at": m.at + low})
	if game.world.night > 0.4: _lamps(out, at)
	_people(out, at)
	var down: Dictionary = game.bodies.nearest(at, 1.8)
	if not down.is_empty() and not down.stripped: out.append({"label": "Search the body", "act": strip.bind(down), "at": down.who.global_position + low, "weight": 0.8})
	return out


func _lamps(out: Array[Dictionary], at: Vector3) -> void:
	for i in game.world.lamps.size():
		var lamp: Dictionary = game.world.lamps[i]
		var up: float = lamp.at.y - at.y
		if lamp.lit and up > 0.0 and up < 3.0 and Vector2(lamp.at.x - at.x, lamp.at.z - at.z).length() < 1.6:
			out.append({"label": "Put out the lamp", "at": Vector3(lamp.at.x, at.y + 0.6, lamp.at.z), "act": douse.bind(i)})


func _people(out: Array[Dictionary], at: Vector3) -> void:
	if game.player.armed or game.watch.hunted(): return
	for who: Node3D in game.around(at, 2.6):
		if not who.up() or not who.visible: continue
		if who.is_in_group("watch"):
			if who.mind == who.Mind.CHALLENGE and game.state.has("coin", 3): out.append({"label": "Press 3 coin into his hand", "act": game.bribe.bind(who), "at": who.global_position + Vector3(0, 0.6, 0), "weight": 0.5})
		elif who.has_method("talk_id") and who.talk_id() != "": out.append({"label": "Speak to " + who.title, "act": game.talk.bind(who), "at": who.global_position + Vector3(0, 0.6, 0), "weight": 0.7})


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
	p.armed = false
	p.yaw = m.yaw + PI if what != "sweep" else m.yaw
	p.begin(what, -1.0)
	p.person.pose(how)


func loot(i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([i, int(game.state.elapsed / REFILL)])
	var got: Array = []
	for row: Array in LOOT:
		var n := rng.randi_range(row[1], row[2])
		if n <= 0: continue
		game.state.give(row[0], n)
		got.append("%d %s" % [n, game.story.goods.items[row[0]].name.to_lower()])
	# The one on the first lookout holds what a stranger needs.
	if chests[i].at.y > 4.0 and not "townsman" in game.state.clothes:
		game.state.clothes.append("townsman")
		got.push_front("a townsman's winter coat")
	game.state.emptied[i] = game.state.elapsed + REFILL
	game.cues.play("chest", chests[i].at)
	game.note("Found " + ", ".join(got) + ".")
	look()


func strip(r: Dictionary) -> void:
	r.stripped = true
	var who: Node3D = r.who
	var got: Array = []
	if who.is_in_group("watch"):
		game.state.give("coin", 2)
		got.append("2 coin")
		if not "watchman" in game.state.clothes:
			game.state.clothes.append("watchman")
			got.append("a watchman's coat and cap")
		if who.captain:
			game.state.facts["key." + game.zones.at(who.global_position, 0.0).tag] = true
	else:
		game.state.give("coin", 1)
		got.append("1 coin")
	if who.has_method("pockets"): got.append_array(who.pockets())
	game.cues.play("pick")
	game.note("Took " + ", ".join(got) + ".")
	look()
