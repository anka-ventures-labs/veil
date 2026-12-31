extends Node3D
## Talk that is not meant for the player. An exchange belongs to a place and
## some hours, or to any two people in the street. It is set up out of sight,
## begins when somebody could hear it, and counts once it is heard to the end.

const EARSHOT := 9.0
const SET_UP := 48.0

var game: Node3D
## What can be overheard in this place.
var rows: Array = []
var _scenes: Array[Dictionary] = []
var _clock := 2.0
var _street := 12.0
## Where each exchange belongs. Found once: asking the map costs a millisecond.
var _places := {}
var _after := {}
var _kept: Variant = null
## How far he had heard one that broke off: they take it up again from there.
var _reached := {}


func setup(of: Node3D) -> void:
	game = of
	if game.sparring or game.title_stage: return
	rows = game.story.here(game.story.gossip)
	for x: Dictionary in rows:
		if x.has("place"): _places[x.id] = game.spot(x.place, x.get("off", [0, 0, 0]))


func tick(dt: float) -> void:
	_clock -= dt
	_street -= dt
	if _clock <= 0.0:
		_clock = 1.0
		# When it is what he has been sent for, nobody keeps him waiting.
		if _street > 1.0 and game.missions.now(game.missions.followed().get("id", "")).get("mark", {}).has("talkers"): _street = 1.0
		_seek()
	if not _scenes.is_empty():
		for i in range(_scenes.size() - 1, -1, -1):
			if i < _scenes.size(): _play(_scenes[i], dt)


func _has_watch(x: Dictionary) -> bool:
	for role: Variant in x.get("who", []):
		if role in ["guard", "guard_captain", "imperial"]: return true
	return false


## What a mission waits for is there whenever he comes, however he comes, unless
## he is being chased.
func _needed() -> void:
	var at: Vector3 = game.player.global_position
	var me_room: String = game.watch._room_of(at)
	for x: Dictionary in rows:
		if not x.has("must") or x.id in game.state.heard or not game.story.holds(x.when): continue
		var spot: Vector3 = _places[x.id]
		var d: float = spot.distance_to(at)
		if d > 70.0 or _scenes.any(func(s: Dictionary) -> bool: return s.x.id == x.id): continue
		var tracked: String = game.missions.followed().get("id", "")
		var is_tracked: bool = tracked != "" and game.missions.step_of(tracked).get("mark", {}).get("listen", "") == x.id
		if d < 3.0 and not x.has("wait_for"):
			# A wait or a reload can put him in the circle before the
			# speakers arrive. Do not make him leave and come back.
			if not is_tracked: continue
		if _has_watch(x) and not is_tracked and me_room != "" and game.watch._room_of(spot) == me_room: continue
		# Where somebody was just frightened off, others come after a while.
		if game.state.elapsed < float(_after.get(x.id, 0.0)): continue
		_stage(x, spot)


func place_of(id: String) -> Variant:
	for s in _scenes: if s.x.id == id and is_instance_valid(s.who[0]): return (s.who[0].global_position + s.who[1].global_position) * 0.5
	return _places.get(id)


## Two who talk, or who stand as if they might, near enough to walk to.
func nearest_talk() -> Variant:
	var at: Vector3 = game.player.global_position
	var best: Variant = null
	var least := 90.0
	for s in _scenes:
		if is_instance_valid(s.who[0]) and s.who[0].global_position.distance_to(at) < least:
			least = s.who[0].global_position.distance_to(at)
			best = s.who[0].global_position
	if best != null: return best
	# The same as before for as long as they stand there.
	if is_instance_valid(_kept) and _kept.up() and _kept.mood == _kept.Mood.BUSY and _kept.global_position.distance_to(at) < 60.0: return _kept.global_position
	_kept = null
	for p: Node3D in game.crowd.people:
		if p.up() and p.mood == p.Mood.BUSY and p.stall.is_empty() and p.global_position.distance_to(at) < least and game.around(p.global_position, 3.4).any(func(o: Node3D) -> bool: return o != p and o.up() and o.is_in_group("townsfolk")):
			least = p.global_position.distance_to(at)
			best = p.global_position
			_kept = p
	return best


# The play runs below the gallery. A listener on the ground is within
# earshot in metres, but cannot sit in on the merchants' business.
func _invited(s: Dictionary) -> bool:
	if s.x.id=="guild_talk" and game.missions.capital:
		if not game.state.know("gallery.seated") or game.state.worn!="silk": return false
		if absf(game.player.global_position.y-_places[s.x.id].y)>1.1: return false
		if not game.story.holds(s.x.when): return false
	return not s.x.has("wait_for") or game.state.know(s.x.wait_for)


## The talk that he is near, for the screen: {line, of, part, away, reach, must}.
func hearing() -> Dictionary:
	var at: Vector3 = game.player.global_position
	for s in _scenes:
		if not is_instance_valid(s.who[0]): continue
		if not _invited(s): continue
		var d: float = s.who[0].global_position.distance_to(at)
		if d < EARSHOT + 14.0 and s.x.has("must") or d < EARSHOT and s.line >= 0:
			return {"line": maxi(0, s.line), "of": s.x.lines.size(), "away": d, "reach": EARSHOT, "must": s.x.has("must")}
	return {}


## Does he stand by some who talk about what he has been sent to hear?
func listens() -> bool:
	return _scenes.any(func(s: Dictionary) -> bool: return s.x.has("must") and _invited(s) and is_instance_valid(s.who[0]) and s.who[0].global_position.distance_to(game.player.global_position) < EARSHOT + 4.0)


func _seek() -> void:
	_needed()
	if _scenes.size() >= 2 or not game.watch.calm(): return
	var at: Vector3 = game.player.global_position
	for x: Dictionary in rows:
		if x.has("must") or x.id in game.state.heard or _scenes.any(func(s: Dictionary) -> bool: return s.x.id == x.id): continue
		if x.has("place"):
			var spot: Vector3 = _places[x.id]
			var d := spot.distance_to(at)
			if d > SET_UP or d < 13.0 or not game.story.holds(x.when): continue
			if d < 30.0 and game.clear(game.player.eye(), spot + Vector3(0, 1.5, 0)): continue
			if _has_watch(x) and not game.watch.can_spawn_at(spot, 18.0): continue
			_stage(x, spot)
			return
	if _street > 0.0: return
	var pair := _two_near(at)
	if pair.is_empty(): return
	for x: Dictionary in rows:
		if x.has("place") or x.id in game.state.heard or not game.story.holds(x.when): continue
		_street = 40.0
		_scenes.append({"x": x, "who": pair, "line": -1, "left": 0.0, "lost": 0.0, "own": false})
		for p: Node3D in pair:
			p.halt()
			p.mood = p.Mood.CHAT
		return


func _stage(x: Dictionary, spot: Vector3) -> void:
	var who: Array[Node3D] = []
	var many: int = x.who.size()
	for i in many:
		var role: String = x.who[i]
		var at: Vector3 = game.ways.nearest(spot + Vector3(-0.65, 0, 0).rotated(Vector3.UP, TAU * i / many) * (1.0 if many < 3 else 1.25))
		var p: Node3D
		if role in ["guard", "guard_captain", "imperial"]:
			p = game.watch._enlist({"kind": "post", "at": at, "yaw": 0.0}, at, false, role == "guard_captain")
		else:
			p = game.crowd.add(role, at)
			p.field = {"id": "", "what": "walk", "box": [at.x - 6, at.z - 6, at.x + 6, at.z + 6]}
			p.home = game.crowd._home_near(p.field)
			p.title = p.NAMES.get(role, "a townsman")
			p.add_to_group("townsfolk")
			p.mood = p.Mood.CHAT
		who.append(p)
	_scenes.append({"x": x, "who": who, "line": int(_reached.get(x.id, 0)) - 1, "left": 0.0, "lost": 0.0, "own": true})


func _two_near(at: Vector3) -> Array:
	var near: Array = game.around(at, 11.0).filter(func(p: Node3D) -> bool: return p.up() and p.is_in_group("townsfolk") and p.stall.is_empty() and p.mood == p.Mood.BUSY)
	for a: Node3D in near:
		for b: Node3D in near:
			if a != b and a.global_position.distance_to(b.global_position) < 3.5: return [a, b]
	return []


func _play(s: Dictionary, dt: float) -> void:
	if s.who.any(func(p: Variant) -> bool: return not is_instance_valid(p) or not p.up() or _upset(p)):
		_end(s)
		return
	for p: Node3D in s.who: if p.is_in_group("watch"): p.engrossed = true
	var a: Node3D = s.who[0]
	for p: Node3D in s.who.slice(1): p.face(a.global_position)
	a.face(s.who[1].global_position)
	var d: float = a.global_position.distance_to(game.player.global_position)
	if d > 75.0:
		_end(s)
		return
	if d > EARSHOT or game.player.gone:
		s.lost += dt
		if s.line >= 0 and s.lost > 20.0: _end(s)
		return
	s.lost = 0.0
	if not _invited(s): return
	s.left -= dt
	if s.left > 0.0: return
	s.line += 1
	if s.line >= s.x.lines.size():
		game.state.heard.append(s.x.id)
		game.state.facts["did.listened"] = true
		game.story.apply(s.x.get("gives", []))
		_end(s)
		return
	var line: Array = s.x.lines[s.line]
	var who: Node3D = s.who[int(line[0])]
	who.pose("talk")
	for p: Node3D in s.who:
		if p != who: p.pose("listen")
	game.say(who, line[1], EARSHOT + 3.0)
	game.cues.play("murmur", who.eye())
	s.left = 1.3 + line[1].length() * 0.052


static func _upset(p: Node3D) -> bool:
	if p.is_in_group("watch"): return p.mind in [p.Mind.HUNT, p.Mind.SEARCH, p.Mind.CHALLENGE]
	return p.mood in [p.Mood.FLEE, p.Mood.TELL, p.Mood.BRAWL]


func _end(s: Dictionary) -> void:
	_scenes.erase(s)
	_after[s.get("x", {}).get("id", "")] = game.state.elapsed + 12.0
	_reached[s.get("x", {}).get("id", "")] = maxi(0, int(s.get("line", 0)))
	for p: Variant in s.who:
		if not is_instance_valid(p) or not p.up(): continue
		p.pose("idle")
		p.face(null)
		if p.is_in_group("watch"):
			p.engrossed = false
			if s.own and not p.active(): p.duty = {"kind": "reserve"}
		elif not _upset(p): p.leave()
