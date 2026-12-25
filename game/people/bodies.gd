extends RefCounted
## Everyone who is down: who they are, whether they are put away, who has seen
## them, and when the ones that breathe wake up.

const SLEEP := 480.0
## The great have doctors.
const NAP := 150.0
## So much longer for one whom nobody finds.
const DEEP := 300.0

var game: Node3D
## {who, hidden, found, wakes, stripped, since}
var rows: Array[Dictionary] = []


func _init(of: Node3D) -> void:
	game = of


func add(who: Node3D) -> void:
	if row_of(who).is_empty():
		rows.append({"who": who, "hidden": false, "found": false, "wakes": game.state.elapsed + (NAP if who.is_in_group("figures") else SLEEP), "stripped": false, "since": game.state.elapsed})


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
		if r.who.life != r.who.Life.OUT or r.who == game.player.carrying or game.state.elapsed <= r.wakes: continue
		if r.hidden:
			# Out of a barrel or the hay he climbs by himself, but a good while later.
			if r.who.is_in_group("watch"):
				if game.state.elapsed <= r.wakes + DEEP: continue
				r.who.visible = true
				rouse(r)
				r.who.jump_to(game.ways.nearest(r.who.global_position + Vector3(0, 0, 1.2)))
				continue
			if not r.who.is_in_group("figures") or r.who.gone_away: continue
			if r.who.row.id == "jin" and game.state.know("captive.jin") and game.state.office_held("jin"): continue
		rouse(r)
		if r.hidden: r.who.keep_hours(true)


## Comes round, by himself or shaken by a friend, and remembers.
func rouse(r: Dictionary) -> void:
	rows.erase(r)
	r.who.wake()
	if r.who.has_method("came_round"): r.who.came_round()


func pack() -> Array:
	var out := []
	for r in rows:
		var d := {"id": r.who.id, "hidden": r.hidden, "found": r.found, "wakes": r.wakes, "stripped": r.stripped}
		if r.who.is_in_group("townsfolk"):
			d.citizen = r.who.pack()
			d.kind = r.who.kind
		out.append(d)
	return out


func unpack(data: Array, by_id: Dictionary) -> void:
	for d: Dictionary in data:
		if d.has("citizen"):
			var p: Node3D = game.crowd.add(d.kind, d.citizen.at)
			p.add_to_group("townsfolk")
			p.title = p.NAMES.get(p.kind, "a townsman")
			p.home = game.crowd._homes[0]
			p.mood = p.Mood.HOME
			p.unpack(d.citizen)
			by_id[d.id] = p
		if not by_id.has(d.id): continue
		var r := row_of(by_id[d.id])
		if r.is_empty(): continue
		r.found = d.found
		r.wakes = d.wakes
		r.stripped = d.stripped
		if d.hidden: hide(r)
