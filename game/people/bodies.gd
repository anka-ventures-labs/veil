extends RefCounted
## Everyone who is down: who they are, whether they are put away, who has seen
## them, and when the ones that breathe wake up.

const SLEEP := 150.0

var game: Node3D
## {who, hidden, found, wakes, stripped}
var rows: Array[Dictionary] = []


func _init(of: Node3D) -> void:
	game = of


func add(who: Node3D) -> void:
	if row_of(who).is_empty():
		rows.append({"who": who, "hidden": false, "found": false, "wakes": game.state.elapsed + SLEEP, "stripped": false})


func row_of(who: Node3D) -> Dictionary:
	for r in rows:
		if r.who == who: return r
	return {}


func nearest(p: Vector3, reach: float) -> Dictionary:
	var best := {}
	for r in rows:
		if r.hidden or r.who == game.player.carrying: continue
		var d: float = r.who.global_position.distance_to(p)
		if d < reach:
			reach = d
			best = r
	return best


func hide(r: Dictionary) -> void:
	r.hidden = true
	r.who.visible = false


func tick() -> void:
	for r in rows.duplicate():
		if r.who.life != r.who.Life.OUT or r.hidden or r.who == game.player.carrying: continue
		if game.state.elapsed > r.wakes: rouse(r)


## Comes round, by himself or shaken by a friend, and remembers.
func rouse(r: Dictionary) -> void:
	rows.erase(r)
	r.who.wake()
	if r.who.has_method("came_round"): r.who.came_round()


func pack() -> Array:
	return rows.map(func(r: Dictionary) -> Dictionary: return {"id": r.who.id, "hidden": r.hidden, "found": r.found, "wakes": r.wakes, "stripped": r.stripped})


func unpack(data: Array, by_id: Dictionary) -> void:
	for d: Dictionary in data:
		if not by_id.has(d.id): continue
		var r := row_of(by_id[d.id])
		if r.is_empty(): continue
		r.found = d.found
		r.wakes = d.wakes
		r.stripped = d.stripped
		if d.hidden: hide(r)
