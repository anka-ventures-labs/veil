extends RefCounted
## Ways up to where no path leads: the ladder of a lookout, or a leg up onto a
## low roof. Who may take one, and where the others stand meanwhile.

## Above this one is on something, not on the ground.
const HIGH := 2.2
## As far as one man lifts another.
const LEG_UP := 4.4
## So many go up after somebody. The rest keep the foot, or cover with bows.
const PARTY := 2

var game: Node3D
var _ways := {}
var _tops: Array[Vector3] = []
var _claims := {}
var _rest := {}


func _init(of: Node3D) -> void:
	game = of


## How to get to a place: {} on foot, or {key, at, yaw, height} by climbing, or
## {key "none"} not at all.
func way_to(at: Vector3) -> Dictionary:
	if game.over(at) < HIGH: return {}
	var cell := Vector3i(roundi(at.x / 2.0), roundi(at.y / 1.5), roundi(at.z / 2.0))
	if not _ways.has(cell):
		if _ways.size() > 2000: _ways.clear()
		_ways[cell] = _look_for(at)
	return _ways[cell]


## Both up on the same thing, or both on the ground.
func same_top(a: Vector3, b: Vector3) -> bool:
	return way_to(a).get("key", "") == way_to(b).get("key", "")


func _look_for(at: Vector3) -> Dictionary:
	# Asked from above: what cannot be left is small and soon walked over.
	var first: Array = game.world.plan.routes[0].points[0]
	var street := Vector3(first[0], 0, first[2])
	var path: PackedVector3Array = game.ways.find(at, street)
	if not path.is_empty() and Vector2(path[-1].x - street.x, path[-1].z - street.z).length() < 1.5 and path[-1].y < 1.5: return {}
	var key := _name_of(at)
	for l: Dictionary in game.marks.of("ladder"):
		if Vector2(l.at.x - at.x, l.at.z - at.z).length() < 8.0 and absf(l.at.y + l.height - at.y) < 1.5: return {"key": key, "at": l.at, "yaw": l.yaw, "height": l.height, "lean": l.get("lean", 0.0)}
	return _leg_up(at, key)


## The same roof has one name wherever on it one asks.
func _name_of(at: Vector3) -> String:
	for n: Vector3 in _tops:
		if n.distance_to(at) > 25.0: continue
		var path: PackedVector3Array = game.ways.find(at, n)
		if not path.is_empty() and path[-1].distance_to(n) < 1.0: return str(n)
	_tops.append(game.ways.nearest(at))
	return str(_tops[-1])


## Outwards over the roof to its edge, where the ground is near enough below.
## Only succeeds for open exterior low roofs — never indoor 2nd-floor rooms or
## roofed balconies/galleries under eaves.
func _leg_up(at: Vector3, key: String) -> Dictionary:
	if game.world.has_method("indoors") and game.world.indoors(at + Vector3(0, 1.0, 0)):
		return {"key": "none"}
	if not game.clear(at + Vector3(0, 0.8, 0), at + Vector3(0, 6.0, 0)):
		return {"key": "none"}
	var best := {"key": "none"}
	var least := 99.0
	for i in 12:
		var out := Vector3.BACK.rotated(Vector3.UP, TAU * i / 12.0)
		var edge := at.y
		for k in 14:
			var p := at + out * (0.7 * (k + 1))
			var hit: Dictionary = game.ray(p + Vector3(0, 2.5, 0), p - Vector3(0, 12.0, 0), 1)
			if hit.is_empty(): break
			if hit.position.y > edge - 1.2:
				edge = hit.position.y
				continue
			var foot: Vector3 = game.ways.nearest(hit.position + out * 0.3)
			var rise: float = edge - hit.position.y
			if absf(foot.y - hit.position.y) < 0.9 and game.over(foot) < 1.5 and Vector2(foot.x - hit.position.x, foot.z - hit.position.z).length() < 1.0 and rise < LEG_UP and k < least:
				var top_edge := Vector3(foot.x, hit.position.y + rise + 0.45, foot.z)
				var landing := Vector3(foot.x, hit.position.y + rise, foot.z) - out * 1.45
				if game.world.has_method("indoors") and game.world.indoors(landing + Vector3(0, 1.0, 0)): break
				if not game.clear(foot + Vector3(0, 0.8, 0), top_edge): break
				if not game.clear(top_edge, landing + Vector3(0, 0.8, 0)): break
				if not game.clear(landing + Vector3(0, 0.8, 0), landing + Vector3(0, 6.0, 0)): break
				least = k
				best = {"key": key, "at": Vector3(foot.x, hit.position.y, foot.z), "yaw": atan2(out.x, out.z), "height": rise}
			break
	return best


static func top(way: Dictionary) -> Vector3:
	return way.at - Vector3(sin(way.yaw), 0, cos(way.yaw)) * 1.45 + Vector3(0, way.height, 0)


## May this man go up, or are enough on their way?
func claim(g: Node3D, way: Dictionary) -> bool:
	var raw: Array = _claims.get(way.key, [])
	var men: Array = []
	for o: Variant in raw:
		if is_instance_valid(o) and o != g and o.up() and (o.bound_up(way.key) or (o.active() and way_to(o.global_position).get("key", "") == way.key)):
			men.append(o)
	_claims[way.key] = men
	if men.size() >= PARTY: return false
	# Bowmen are worth more below, while there is a blade to send.
	if g.ranged:
		var wat: Vector3 = way.at
		for o: Node3D in game.watch.guards:
			if o != g and not o.ranged and o.up() and o.visible and o.active() and o.global_position.distance_squared_to(wat) < 2025.0:
				return false
	men.append(g)
	return true


## One at a time on the rungs, and nobody straight after a man who fell.
func clear_for(g: Node3D, way: Dictionary) -> bool:
	if _rest.get(str(way.at.round()), 0.0) > game.state.elapsed: return false
	var p: Node3D = game.player
	var wat: Vector3 = way.at
	var dx: float = p.global_position.x - wat.x
	var dz: float = p.global_position.z - wat.z
	if p.doing == "ladder" and dx * dx + dz * dz < 4.0: return false
	for o: Node3D in game.watch.guards:
		if o != g and o.climbing != null and not o.rungs.is_empty() and o.rungs.at.distance_squared_to(wat) < 2.25:
			return false
	return true


func fell(way: Dictionary) -> void:
	if way.has("at"): _rest[str(way.at.round())] = game.state.elapsed + 5.0 + 12.0 * game.watch.legend("fear")


## Where a man waits who is not going up: blades about the foot, bows further
## off with the top in view.
func stand_by(g: Node3D, way: Dictionary, at: Vector3) -> Vector3:
	var best: Vector3 = g.global_position
	var least := 1e9
	for i in 8:
		var far := (13.0 if i % 2 else 9.0) if g.ranged else 4.5
		var p: Vector3 = way.at + Vector3(far, 0, 0).rotated(Vector3.UP, TAU * i / 8.0 + g.id * 0.7)
		var on: Vector3 = game.ways.nearest(p)
		if on.distance_to(p) > 2.5 or game.over(on) > HIGH: continue
		var cost: float = on.distance_to(g.global_position)
		if g.ranged and not game.clear(on + Vector3(0, 1.5, 0), at + Vector3(0, 1.3, 0)): cost += 60.0
		for o: Node3D in game.watch.guards:
			if o != g and o.global_position.distance_to(on) < 1.6: cost += 20.0
		if cost < least:
			least = cost
			best = on
	return best


## The man coming up below someone who stands at the top, if any.
func below(p: Vector3) -> Node3D:
	for g: Node3D in game.watch.guards:
		if g.climbing == null or not g.up() or g.rungs.is_empty(): continue
		var head := top(g.rungs)
		if absf(p.y - head.y) < 1.3 and Vector2(p.x - head.x, p.z - head.z).length() < 2.4 and g.global_position.y < p.y - 0.4 and g.global_position.y > p.y - 3.4: return g
	return null
