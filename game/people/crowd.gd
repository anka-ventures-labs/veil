extends Node3D
## Fills the streets by the hour: how many in each field of the plan, who they
## are, where they come from, and what they do when something happens.

const Townsman := preload("res://game/people/townsman.gd")
const MOST := 58
## Share of a field's fullest hour, by what brings people there: [hour, share].
const HOURS := {
	"market": [[0, 0.0], [5.5, 0.1], [8, 0.8], [12, 1.0], [14, 0.75], [16.5, 1.0], [18.6, 0.8], [19.3, 0.08], [21, 0.0], [24, 0.0]],
	"walk": [[0, 0.0], [5, 0.3], [8, 0.8], [12, 0.8], [18, 1.0], [19.3, 0.15], [21, 0.0], [24, 0.0]],
	"work": [[0, 0.0], [5, 0.5], [7, 1.0], [12, 0.6], [16, 1.0], [18, 0.5], [19.2, 0.0], [24, 0.0]],
	"pray": [[0, 0.0], [5, 0.9], [8, 1.0], [10, 0.4], [17, 1.0], [19, 0.1], [20, 0.0], [24, 0.0]],
}
const KINDS := {
	"market": ["townsman", "townswoman", "servant", "elder", "townswoman", "townsman", "farmer"],
	"walk": ["townsman", "townswoman", "servant", "elder", "farmer"],
	"work": ["farmer", "servant", "townsman", "farmer"],
	"pray": ["elder", "townswoman", "monk", "townsman"],
}

var game: Node3D
var people: Array[Node3D] = []
var fields: Array = []
var _homes: Array[Vector3] = []
var _stalls: Array = []
var _next_id := 5000
var _clock := 0.0
var _turn := 0
var _worry := 0.0


func setup(of: Node3D) -> void:
	game = of
	fields = game.world.areas("crowd")
	for d: Dictionary in game.world.doors:
		if game.world.place(d.get("place", d.id)).get("kind", "") == "house_gate" and d.tag in ["residential", "south"]: _homes.append(d.at + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 1.5)
	if _homes.is_empty():
		for m: Dictionary in game.marks.of("chest"):
			if m.at.y < 1.0: _homes.append(m.at)
	# Behind the counter, or at the door of a shop, where the town has them.
	for m: Dictionary in game.marks.of("trader") + game.marks.of("post"):
		var of_: String = m.get("in", "")
		if of_.begins_with("stall") or of_.begins_with("shop"): _stalls.append({"at": m.at, "yaw": m.yaw + PI})
	if _stalls.is_empty(): _stalls = game.marks.of("stall")
	_stalls.shuffle()
	fill()


static func share(what: String, hour: float) -> float:
	var rows: Array = HOURS.get(what, HOURS.walk)
	for i in rows.size() - 1:
		if hour <= rows[i + 1][0]: return lerpf(rows[i][1], rows[i + 1][1], inverse_lerp(rows[i][0], rows[i + 1][0], hour))
	return 0.0


## How many belong in a field now. Fear and closed doors thin them.
func wanted(field: Dictionary) -> int:
	var n: float = field.most * share(field.what, game.state.hour)
	if game.watch.alarmed_anywhere(): n *= 0.35
	if field.what == "pray" and game.state.fates.get("qiao", "") == "dead": n *= 0.3
	if game.state.fates.get("zhao", "") == "dead": n *= 0.6
	return roundi(n * (1.0 - 0.35 * game.world.rain))


## Puts everybody straight where they belong, for a new hour.
func fill() -> void:
	for p in people.duplicate():
		if p.up() and not p.mood == p.Mood.CHAT: dismiss(p)
	for f: Dictionary in fields:
		for i in wanted(f): _bring(f, true)


func _count(field: Dictionary) -> int:
	var n := 0
	for p in people:
		if p.up() and p.field.get("id", "") == field.id and p.mood in [p.Mood.OUT, p.Mood.BUSY]: n += 1
	return n


func _bring(field: Dictionary, now: bool) -> Node3D:
	var alive := 0
	for p in people: alive += int(p.up())
	if alive >= MOST: return null
	var kinds: Array = KINDS.get(field.what, KINDS.walk)
	var stall := {}
	if field.what == "market" and randf() < 0.5:
		for s: Dictionary in _stalls:
			if game.zones.inside(field.box, s.at, 3.0) and not people.any(func(p: Node3D) -> bool: return p.stall == s): stall = s
	var from := _home_near(field)
	var who := add("merchant" if not stall.is_empty() else kinds[randi() % kinds.size()], from)
	who.stall = stall
	who.errands = randi_range(2, 6)
	who.begin(field, from, now)
	return who


func add(kind: String, at: Vector3) -> Node3D:
	var who: Node3D = Townsman.new()
	add_child(who)
	who.setup(game, _next_id, kind, at, _next_id)
	_next_id += 1
	people.append(who)
	return who


func _home_near(field: Dictionary) -> Vector3:
	var middle := Vector3((field.box[0] + field.box[2]) * 0.5, 0, (field.box[1] + field.box[3]) * 0.5)
	var best := _homes[0]
	var score := 1e9
	for h in _homes:
		var d := h.distance_to(middle) + randf() * 60.0
		# Nobody appears out of nothing before one's eyes.
		if h.distance_to(game.player.global_position) < 30.0: d += 500.0
		if d < score:
			score = d
			best = h
	return best


func dismiss(who: Node3D) -> void:
	people.erase(who)
	game.ways.forget(who)
	who.queue_free()


func nearest_guard(at: Vector3) -> Node3D:
	var best: Node3D
	var reach := 90.0
	for g: Node3D in game.watch.guards:
		if not g.up() or not g.visible: continue
		var d: float = g.global_position.distance_to(at)
		if d < reach:
			reach = d
			best = g
	return best


func tick(dt: float) -> void:
	_turn += 1
	for p in people.duplicate():
		p.stride(dt)
		var every := 14 if p.away < 60.0 else 50
		if (_turn + p.id) % every == 0: p.think(every * dt)
	_clock -= dt
	if _clock <= 0.0:
		_clock = 1.6
		var gap := 0
		var where := {}
		for f: Dictionary in fields:
			var short := wanted(f) - _count(f)
			if short > gap:
				gap = short
				where = f
			elif short < -1:
				for p in people:
					if p.up() and p.field.get("id", "") == f.id and p.mood == p.Mood.BUSY:
						p.leave()
						break
		if gap > 0: _bring(where, false)
	_worry -= dt
	if _worry <= 0.0:
		_worry = 0.4
		_notice()


## What the player does in plain view, and bodies left lying.
func _notice() -> void:
	var p: Node3D = game.player
	var open: bool = (p.armed or p.carrying or p.taking) and not p.gone and not game.opening.sheltered()
	for who: Node3D in game.around(p.global_position, 16.0):
		if not open: break
		if who.up() and who.is_in_group("townsfolk") and who.forward().dot((p.global_position - who.global_position).normalized()) > 0.0 and game.clear(who.eye(), p.chest()):
			who.fright(p.global_position, true)
			game.cues.play("scream", who.eye())
			game.watch.noise(who.global_position, 22.0, "scream")
	for r: Dictionary in game.bodies.rows:
		if r.hidden or r.found: continue
		var at: Vector3 = r.who.global_position
		for who: Node3D in game.around(at, 9.0):
			if who.up() and who.is_in_group("townsfolk") and game.clear(who.eye(), at + Vector3(0, 0.4, 0)):
				r.found = true
				game.cues.play("scream", who.eye())
				game.watch.noise(at, 32.0, "scream")
				fright(at, 16.0, false)
				break


func fright(at: Vector3, reach: float, saw: bool) -> void:
	for who: Node3D in game.around(at, reach):
		if who.is_in_group("townsfolk"): who.fright(at, saw and game.clear(who.eye(), game.player.chest()))


## Everybody under the bullet's way hears it. Few know where from.
func shot(from: Vector3, to: Vector3) -> void:
	for who in people:
		if not who.up(): continue
		var off := Geometry3D.get_closest_point_to_segment(who.global_position, from, to).distance_to(who.global_position)
		if off < 45.0 or who.global_position.distance_to(from) < 55.0:
			who.fright(to, who.global_position.distance_to(from) < 14.0 and game.clear(who.eye(), from))
