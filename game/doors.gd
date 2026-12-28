extends Node3D
## The gates and doors the world has: which stand open, who may open them, and
## what is noticed when one is left wrong. By day compounds stand open. At the
## evening drum they are shut and barred from inside.

const SWING := 1.65
const LAYER := 1
## A gate has a beam across it. A door only has a lock.
const GATES := ["house_gate", "palace_gate", "city_gate", "water_gate"]
const PICKING := 4.0

var game: Node3D
## {id, tag, at, yaw, width, height, leaves, open, want, block, mine, wait}
var rows: Array[Dictionary] = []
var _shut := false
## Ground that nobody gets into yet: see `sealed` in places/places.gd.
var _barred: Array = []


func setup(of: Node3D) -> void:
	game = of
	for d: Dictionary in game.world.doors:
		# The same hinges outlive every campaign.
		if not d.has("rest"): d.rest = d.leaves.map(func(l: Node3D) -> Basis: return l.basis)
		var row := d.duplicate()
		var block := StaticBody3D.new()
		block.collision_layer = LAYER
		block.collision_mask = 0
		block.set_meta("stuff", "wood")
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(d.width, d.height, 0.12)
		shape.shape = box
		shape.position.y = d.height * 0.5
		block.add_child(shape)
		block.transform = Transform3D(Basis(Vector3.UP, d.yaw), d.at)
		add_child(block)
		row.merge({"open": 1.0, "want": 1.0, "block": block, "mine": false, "wait": 0.0, "shape": shape})
		rows.append(row)
	_seal()
	_shut = _night()
	for row in rows:
		if _keeps_hours(row): row.want = 0.0 if _shut else 1.0
		if sealed(row): row.want = 0.0
		row.open = row.want
		_place(row)


## Whether a spot lies on ground that nobody gets into yet.
static func shut_off(of: Node3D, at: Vector3) -> bool:
	return of.world.site.sealed.any(func(s: Dictionary) -> bool: return s.has("box") and not of.state.know(s.until) and of.zones.inside(s.box, at))


## A gate that stays shut to everybody until a fact of the story holds.
func sealed(row: Dictionary) -> bool:
	return game.world.site.sealed.any(func(s: Dictionary) -> bool: return s.gate == row.id and not game.state.know(s.until))


## Over the wall is no way in either: a body that only the player meets, where
## the row has a `box`.
func _seal() -> void:
	for body: Node in _barred: body.queue_free()
	_barred = []
	for s: Dictionary in game.world.site.sealed:
		if game.state.know(s.until) or not s.has("box"): continue
		var body := StaticBody3D.new()
		body.collision_layer = 16
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(s.box[2] - s.box[0], 80.0, s.box[3] - s.box[1])
		shape.shape = box
		body.position = Vector3((s.box[0] + s.box[2]) * 0.5, 0, (s.box[1] + s.box[3]) * 0.5)
		body.add_child(shape)
		add_child(body)
		_barred.append(body)


func _night() -> bool:
	return not game.state.between(game.state.hour, 5.0, 19.0)


func _keeps_hours(row: Dictionary) -> bool:
	return row.tag not in game.world.site.homes and row.tag not in game.world.site.open_house


func tick(dt: float) -> void:
	# The story may open sealed ground while he stands before it.
	if _barred.size() > 0 and Engine.get_physics_frames() % 30 == 0:
		var still: int = game.world.site.sealed.filter(func(s: Dictionary) -> bool: return s.has("box") and not game.state.know(s.until)).size()
		if still < _barred.size():
			_seal()
			for row in rows: if _keeps_hours(row) and not sealed(row): row.want = 0.0 if _shut else 1.0
			game.watch.man_opened()
			game.crowd.people_opened()
	var night := _night()
	if night != _shut:
		_shut = night
		for row in rows:
			if _keeps_hours(row): row.want = 0.0 if night else 1.0
	for i in rows.size():
		var row := rows[i]
		if row.want > 0.0 and sealed(row): row.want = 0.0
		if (Engine.get_physics_frames() + i) % 12 == 0 and _shut and _keeps_hours(row):
			# Anybody of the house is let through and it is shut after them.
			var through := false
			for who: Node3D in game.around(row.at, 2.6):
				if who.up() and who.walking(): through = true
			if through:
				row.want = 1.0
				row.wait = 2.5
			elif row.wait > 0.0 and not row.mine:
				row.wait -= dt * 12.0
				if row.wait <= 0.0: row.want = 0.0
		if row.open != row.want:
			if row.open < 0.02 and game.player.global_position.distance_to(row.at) < 40.0: game.cues.play("gate", row.at)
			var was: float = row.open
			row.open = move_toward(row.open, row.want, dt * 0.8)
			if was > 0.0 and row.open == 0.0 and game.player.global_position.distance_to(row.at) < 40.0: game.cues.play("door_shut", row.at)
			_place(row)


func _place(row: Dictionary) -> void:
	row.shape.disabled = row.open > 0.35
	for k in row.leaves.size():
		var side := -1.0 if k == 0 else 1.0
		row.leaves[k].basis = row.rest[k] * Basis(Vector3.UP, -side * SWING * row.open)


## Barred at night, but only from within.
func can_open(row: Dictionary, from: Vector3) -> bool:
	if sealed(row): return false
	# Somebody has been paid to leave it so.
	if game.world.site.sealed.any(func(s: Dictionary) -> bool: return s.gate == row.id and s.get("left", false)): return true
	if not _shut or not _keeps_hours(row): return true
	var open: Dictionary = game.world.site.left_open
	if open.has(row.id) and game.story.holds(open[row.id]): return true
	var out := Vector3(sin(row.yaw), 0, cos(row.yaw))
	return (from - row.at).dot(out) < 0.0 or game.state.know("key." + row.tag)


func has_lock(row: Dictionary) -> bool:
	return not game.world.place(row.get("place", row.id)).get("kind", "") in GATES


## Quietly, and slowly, with a bent nail.
func pick(row: Dictionary) -> void:
	var lesson: String = game.missions.needs_lesson("lock")
	if not lesson.is_empty():
		game.note(lesson)
		return
	work_lock(row.at, func()->void: use(row))


## Su's box and a door at night use the same approach, time and noise.
func work_lock(at: Vector3, open: Callable) -> void:
	game.reach.at_it(at, 0.55, "busy", PICKING, "fiddle", func() -> void:
		game.watch.noise(at, 4.0, "door")
		open.call())
	game.cues.play("pick", at)


func use(row: Dictionary) -> void:
	row.want = 0.0 if row.want > 0.5 else 1.0
	row.mine = row.want > 0.5 and _shut
	game.watch.noise(row.at, 6.0, "door")
	if row.mine: game.watch.disturb(row.at + Vector3(0, 1, 0), "gate", func() -> void:
		row.want = 0.0
		row.mine = false)


func pack() -> Array:
	return rows.map(func(r: Dictionary) -> Array: return [r.want, r.mine])


func unpack(data: Array) -> void:
	_shut = _night()
	for i in mini(data.size(), rows.size()):
		rows[i].want = data[i][0]
		rows[i].mine = data[i][1]
		rows[i].open = rows[i].want
		_place(rows[i])
