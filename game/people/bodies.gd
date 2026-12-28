extends RefCounted
## Everyone who is down: who they are, whether they are put away, who has seen
## them, and when the ones that breathe wake up.

const SLEEP := 480.0
## The great have doctors.
const NAP := 150.0
## So much longer for one whom nobody finds.
const DEEP := 300.0
## Metres round one that is found within which the others are found with it.
const AROUND := 25.0
## Whoever has lain longer than this was not killed by anybody who is still about.
const OLD := 300.0
## Seconds from being found until the dead are carried away, once nobody looks.
const CLEARED := 60.0

var game: Node3D
## {who, hidden, found, wakes, stripped, since}, and once found also `at`, when.
## `cleared` is one of the dead who has been carried away.
var rows: Array[Dictionary] = []
## Ward -> when a body was last found there.
var _finds := {}


func _init(of: Node3D) -> void:
	game = of


func add(who: Node3D) -> void:
	if row_of(who).is_empty():
		rows.append({"who": who, "hidden": false, "found": false, "wakes": game.state.elapsed + (NAP if who.is_in_group("figures") else SLEEP), "stripped": false, "since": game.state.elapsed})


func row_of(who: Node3D) -> Dictionary:
	for r in rows:
		if r.who == who: return r
	return {}


## Self-defence against the extortionists and the highwaymen is
## lawful. Killing one of them still leaves a body the watch reports.
func unreported(r: Dictionary) -> bool:
	return r.who.life == r.who.Life.OUT and (game.culprit(r.who) or r.who.has_meta("bandit"))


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


## One of them is found, and with it all that lie about: that is one find, not
## one for each. Answers whether it is news. It is not if this one lay there
## already when they last found somebody in the ward, or has lain for long.
func find(r: Dictionary) -> bool:
	var ward: String = game.world.district(r.who.global_position)
	var now: float = game.state.elapsed
	var news: bool = now - r.since < OLD and r.since > _finds.get(ward, -INF) and not unreported(r)
	for o in rows:
		if o.hidden or o.found or o.who == game.player.carrying or unreported(o): continue
		if o == r or o.who.global_position.distance_to(r.who.global_position) < AROUND:
			o.found = true
			o.at = now
	_finds[ward] = now
	return news


## The dead do not lie in the street for ever. Behind the player's back, so
## that nobody vanishes before his eyes. People of the story stay: he may still
## want what they carry.
func _carry_away() -> void:
	for r in rows:
		if not r.found or r.hidden or r.who.life != r.who.Life.DEAD or r.who.is_in_group("figures") or r.who == game.player.carrying: continue
		if game.state.elapsed - r.get("at", 0.0) < CLEARED or r.who.away < 12.0 or r.who.away < 70.0 and _watched(r.who.global_position): continue
		clear(r)


func _watched(at: Vector3) -> bool:
	return game.view.is_position_in_frustum(at) and game.crowd.in_view(at)


func clear(r: Dictionary) -> void:
	r.cleared = true
	hide(r)


func tick() -> void:
	_carry_away()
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
	if r.who.has_meta("bandit") and game.scenes.concede(r.who): return
	if r.who.has_method("came_round"): r.who.came_round()


func pack() -> Array:
	var out := []
	for r in rows:
		var d := {"id": r.who.id, "hidden": r.hidden, "found": r.found, "wakes": r.wakes, "stripped": r.stripped, "since": r.since, "at": r.get("at", 0.0), "cleared": r.get("cleared", false)}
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
		r.since = d.get("since", r.since)
		r.at = d.get("at", 0.0)
		r.cleared = d.get("cleared", false)
		if d.hidden: hide(r)
