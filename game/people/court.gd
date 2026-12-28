extends Node3D
## Those who hold offices and those who will talk to a stranger, as far as they
## are in this place.

const Figure := preload("res://game/people/figure.gd")

var game: Node3D
var six: Array[Node3D] = []
var folk: Array[Node3D] = []
var _turn := 0


func setup(of: Node3D) -> void:
	game = of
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
		if data.get("escort", 0) > 0: game.watch.escort(f, int(data.escort))
		number += 1
	for data: Dictionary in game.story.folk:
		if data.has("number"): number = int(data.number)
		if not game.Places.of(data) == game.state.place:
			number += 1
			continue
		folk.append(_add(data, number))
		number += 1
	game.story.fated.connect(_fated)


func _add(data: Dictionary, number: int) -> Node3D:
	var f: Node3D = Figure.new()
	add_child(f)
	f.setup(game, number, data.role, game.spot(data.day[0].place, data.day[0].get("off", [0, 0, 0])), number)
	f.begin(data)
	if game.state.know("%s.dead" % data.id): _silence_dead(f)
	return f


func _silence_dead(f: Node3D) -> void:
	f.gone_away = true
	if f.up(): f.go_down(true, Vector3.ZERO)
	var r: Dictionary = game.bodies.row_of(f)
	if not r.is_empty(): game.bodies.hide(r)
	f.visible = false
	f.body.collision_layer = 0


func who(id: String) -> Node3D:
	for f in six + folk:
		if f.row.id == id: return f
	return null


func tick(dt: float) -> void:
	_turn += 1
	for f in six + folk:
		f.stride(dt)
		if (_turn + f.id) % 24 == 0: f.think(24 * dt)


## Straight to where everybody belongs, after sleeping or waiting.
func settle() -> void:
	for f in six + folk:
		if game.state.know("%s.dead" % f.row.id):
			if f.up(): _silence_dead(f)
		elif f.up() and not f.gone_away: f.keep_hours(true)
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
	return (six + folk).map(func(f: Node3D) -> Dictionary: return f.pack())


func unpack(data: Array) -> void:
	for d: Dictionary in data:
		var f := who(d.id)
		if f == null: continue
		if d.life != f.Life.UP:
			var r: Dictionary = game.bodies.row_of(f)
			if not r.is_empty(): r.hidden = false
		f.unpack(d)
		# An earlier save retired the real Yan even for a nonlethal takedown.
		if d.id == "yan" and f.gone_away and f.up() and not game.state.know("yan.dead"):
			f.gone_away = false
			f.keep_hours(true)
		if game.state.know("%s.dead" % f.row.id) and d.life == f.Life.UP:
			_silence_dead(f)
