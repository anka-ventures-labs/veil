extends RefCounted
## Things that happen in the street without being asked for: a thief, a guard
## with his hand out, somebody who runs from a list. One at a time, some
## minutes apart, put just out of sight ahead of the player. What he does about
## it is his affair, and so is walking on.

const BETWEEN := Vector2(150.0, 330.0)
const AGAIN := 40.0

var game: Node3D
var rows: Array
var now := {}
var _clock := 90.0
var _after := 0.0


func _init(of: Node3D) -> void:
	game = of
	rows = of.story.read("encounters")


func tick(dt: float) -> void:
	if not now.is_empty():
		_follow(dt)
		return
	_clock -= dt
	if _clock > 0.0: return
	_clock = 4.0
	if game.player.gone or game.missions.act() < 2 or not game.scenes.along.is_empty() or game.world.district(game.player.global_position) == "Outside the walls": return
	var hour: float = game.state.day * 24.0 + game.state.hour
	var fit: Array = game.story.here(rows).filter(func(r: Dictionary) -> bool: return game.story.holds(r.when) and hour - float(game.state.met_with.get(r.id, -999.0)) > AGAIN)
	if fit.is_empty(): return
	var row: Dictionary = fit.pick_random()
	var at := _round_the_corner(row.get("crowd", false))
	if at != Vector3.INF: begin(row, at)


## 14 to 34 metres off, on open ground at street level, where he does not look.
func _round_the_corner(crowd: bool) -> Vector3:
	var p: Node3D = game.player
	for i in 14:
		var at: Vector3 = game.ways.nearest(p.global_position + p.forward().rotated(Vector3.UP, randf_range(-1.3, 1.3)) * randf_range(14.0, 34.0))
		if absf(at.y - p.global_position.y) > 1.5 or at.distance_to(p.global_position) < 12.0: continue
		if game.zones.at(at, game.state.hour).rank > 0 or game.clear(p.eye(), at + Vector3(0, 1.5, 0)) and not crowd: continue
		if crowd and game.around(at, 7.0).size() < 2: continue
		return at
	return Vector3.INF


func begin(row: Dictionary, at: Vector3) -> void:
	now = row
	for a: Dictionary in row.actors: for end: String in ["down", "dead", "warned", "met", "caught"]: game.state.facts.erase("%s.%s.%s" % [row.id, a.tag, end])
	for end: String in ["clear", "over", "left", "ran", "seen"]: game.state.facts.erase("%s.%s" % [row.id, end])
	var stage := row.duplicate()
	stage.erase("stays")
	game.scenes.set_up(row.id, stage, at)
	game.state.met_with[row.id] = game.state.day * 24.0 + game.state.hour
	_after = 0.0
	if row.note != "": game.note(row.note)


## What the hands may do about it, near those it is about.
func offers(at: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if now.is_empty(): return out
	var middle: Variant = game.scenes.middle(now.id)
	if middle == null or middle.distance_to(at) > 4.0: return out
	for u: Dictionary in now.get("use", []):
		if game.story.holds(u.get("when", [])): out.append({"label": u.label, "act": game.story.apply.bind(u.do), "at": at + Vector3(0, 0.6, 0), "weight": 0.6})
	return out


## Whom it is about, for the marker: {who, name, left, most}, or {}.
func marked() -> Dictionary:
	if now.is_empty() or not now.has("mark"): return {}
	var who: Node3D = game.scenes.actor("%s.%s" % [now.id, now.mark])
	if who == null or not who.up(): return {}
	return {"who": who, "name": now.goal, "left": maxf(0.0, float(now.stays) - _after), "most": float(now.stays)}


func _follow(dt: float) -> void:
	_after += dt
	var good: bool = now.good.any(func(way: Array) -> bool: return way.all(func(f: String) -> bool: return game.state.know(f if game.state.know(f) else now.id + "." + f)))
	var middle: Variant = game.scenes.middle(now.id)
	var lost: bool = _after > float(now.stays) or middle == null or middle.distance_to(game.player.global_position) > 90.0
	if not good and not lost: return
	var words: Array = now.get("words" if good else "sorry", [])
	if words.size() == 2:
		var who: Node3D = game.scenes.actor("%s.%s" % [now.id, words[0]])
		if who and who.up(): game.say(who, words[1], 14.0)
	if good:
		var here: String = game.world.district(game.player.global_position)
		game.story.apply(now.then.map(func(l: String) -> String: return l.replace("trust here", "trust " + here)))
		game.state.tally.helped += 1
		# Thanks one can hold in the hand.
		var got: Array = []
		for item: String in now.get("gives", {}):
			game.state.give(item, int(now.gives[item]))
			got.append("%s x%d" % [game.Spoils.title(item, game.story.goods), int(now.gives[item])])
		game.note(("They thank you: " + ", ".join(got) + ". " if got else "") + "People here trust you more.")
		game.cues.play("coin")
	game.scenes.strike(now.id)
	now = {}
	_clock = randf_range(BETWEEN.x, BETWEEN.y)
