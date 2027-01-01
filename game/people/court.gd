extends Node3D
## Those who hold offices and those who will talk to a stranger, as far as they
## are in this place.

const Figure := preload("res://game/people/figure.gd")
const Mobile := preload("res://game/mobile.gd")

var game: Node3D
var six: Array[Node3D] = []
var folk: Array[Node3D] = []
var _all: Array[Node3D] = []
var _by_id: Dictionary = {}
var _turn := 0


func setup(of: Node3D) -> void:
	game = of
	if game.sparring and Mobile.on(): return
	# Saves know everybody by his number. Where somebody was put in or taken out, the
	# row after him says its own, so that all others keep theirs.
	var number := 100
	for data: Dictionary in game.story.court:
		if data.has("number"): number = int(data.number)
		if not game.Places.of(data) == game.state.place:
			number += 1
			continue
		var f := _add(data, number)
		six.append(f)
		_all.append(f)
		_by_id[data.id] = f
		if data.get("escort", 0) > 0: game.watch.escort(f, int(data.escort))
		number += 1
	for data: Dictionary in game.story.folk:
		if data.has("number"): number = int(data.number)
		if not game.Places.of(data) == game.state.place:
			number += 1
			continue
		var f := _add(data, number)
		folk.append(f)
		_all.append(f)
		_by_id[data.id] = f
		number += 1
	game.story.fated.connect(_fated)


func _add(data: Dictionary, number: int) -> Node3D:
	var f: Node3D = Figure.new()
	add_child(f)
	f.setup(game, number, data.role, game.spot(data.day[0].place, data.day[0].get("off", [0, 0, 0])), number)
	var cast := preload("res://people/v32/cast.gd")
	if data.id in cast.PRINCIPALS:
		cast.assign(f.person, cast.PRINCIPALS[data.id])
		f.person.background_cast = false
	f.begin(data)
	return f


func who(id: String) -> Node3D:
	return _by_id.get(id, null)


func tick(dt: float) -> void:
	_turn += 1
	var mobile := Mobile.on()
	for f: Node3D in _all:
		if f.visible or f.walking(): f.stride(dt)
		var every: int = (36 if f.away < 35.0 else 90) if mobile else (24 if f.away < 50.0 else 60)
		if (_turn + f.id) % every == 0: f.think(every * dt)


## Straight to where everybody belongs, after sleeping or waiting.
func settle() -> void:
	for f in _all:
		if f.up() and not f.gone_away: f.keep_hours(true)
	for g: Node3D in game.watch.guards:
		if g.up() and g.duty.kind == "escort" and is_instance_valid(g.duty.of): g.jump_to(game.ways.nearest(g.duty.of.global_position + Vector3(1.2 if g.duty.slot % 2 else -1.2, 0, 1.4)))


## A shot nearby, a drum: the great ones go indoors.
func alarm(at: Vector3, reach: float) -> void:
	for f in six:
		if f.up() and f.visible and not f.wary() and f.global_position.distance_to(at) < reach: f.scare()


func pockets(id: String) -> Array:
	var got: Array = []
	for data: Dictionary in game.story.court:
		if data.id != id: continue
		for p: String in data.get("carries", []):
			if not p in game.state.papers:
				game.story.learn(p)
				got.append("a paper: " + game.story.papers[p].title)
	return got


## Someone left office without dying: they go home once more, then are gone.
func _fated(id: String, how: String) -> void:
	var f := who(id)
	if f == null or how == "dead": return
	if how == "ransomed":
		var r: Dictionary = game.bodies.row_of(f)
		if not r.is_empty():
			game.bodies.rows.erase(r)
			f.wake()
			f.keep_hours(true)
	if f.row.get("stays", []).has(how): return
	f.gone_away = true
	if f.away > 35.0:
		f.visible = false
		f.body.collision_layer = 0
	else:
		f.halt()
		f.pose("idle")
		f.go(game.spot(f.row.refuge.place, f.row.refuge.get("off", [0, 0, 0])), 1.2)


func tidy() -> void:
	for f in six:
		if f.gone_away and f.visible and f.up() and not f.walking() and f.away > 20.0:
			f.visible = false
			f.body.collision_layer = 0


func pack() -> Array:
	return _all.map(func(f: Node3D) -> Dictionary: return f.pack())


func unpack(data: Array) -> void:
	for d: Dictionary in data:
		var f := who(d.id)
		if f: f.unpack(d)
