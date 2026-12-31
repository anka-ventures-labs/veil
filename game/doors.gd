extends Node3D
## The gates and doors the world has: which stand open, who may open them, and
## what is noticed when one is left wrong. By day compounds stand open. At the
## evening drum they are shut and barred from inside.

const SWING := 1.65
const LAYER := 1
## A gate has a beam across it. A door only has a lock.
const GATES := ["house_gate", "palace_gate", "city_gate", "water_gate"]
## Doors the story itself unlocks and opens once its facts hold: place -> {door_id: [conditions]}.
const STORY_OPEN := {
	"border": {"prison_2": ["meng.freed"]},
}
const PICKING := 4.0
const _INV_CELL := 1.0 / 16.0

var game: Node3D
## {id, tag, at, yaw, width, height, leaves, open, want, block, mine, wait}
var rows: Array[Dictionary] = []
var _shut := false
## Ground that nobody gets into yet: see `sealed` in places/places.gd.
var _barred: Array = []
var _hours_rows: Array[Dictionary] = []
var _sealed_rows: Array[Dictionary] = []
var _story_rows: Array[Dictionary] = []
var _moving: Array[Dictionary] = []
var _grid: Dictionary[int, Array] = {}
var _max_reach := 2.0


func setup(of: Node3D) -> void:
	game = of
	var sealed_by_gate := {}
	var sealed_left := {}
	for s: Dictionary in game.world.site.sealed:
		var g: String = s.gate
		if not sealed_by_gate.has(g): sealed_by_gate[g] = []
		sealed_by_gate[g].append(s.until)
		if s.get("left", false): sealed_left[g] = true
	for d: Dictionary in game.world.doors:
		# The same hinges outlive every campaign.
		if not d.has("rest"):
			var rests: Array = []
			for l: Node3D in d.leaves: rests.append(l.basis)
			d.rest = rests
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
		var kh := _keeps_hours(row)
		var s_untils: Array = sealed_by_gate.get(row.id, [])
		row.merge({
			"open": 1.0, "want": 1.0, "block": block, "mine": false, "wait": 0.0, "shape": shape,
			"keeps_hours": kh, "sealed_untils": s_untils, "sealed_left": sealed_left.has(row.id), "moving": false,
			"player_shut": false, "story_opened": false, "nx": sin(d.yaw), "nz": cos(d.yaw),
		})
		_max_reach = maxf(_max_reach, float(d.width) * 0.5 + 0.5)
		rows.append(row)
		if kh: _hours_rows.append(row)
		if not s_untils.is_empty(): _sealed_rows.append(row)
		if not _story_conds(row).is_empty(): _story_rows.append(row)
		var key: int = ((floori(row.at.x * _INV_CELL) + 32768) << 16) + (floori(row.at.z * _INV_CELL) + 32768)
		var bucket: Variant = _grid.get(key)
		if bucket != null: (bucket as Array).append(row)
		else: _grid[key] = [row]
	_seal()
	_shut = _night()
	for row in rows:
		if row.keeps_hours: row.want = 0.0 if _shut else 1.0
		if sealed(row) or _story_locked(row): row.want = 0.0
		if _story_open(row):
			row.want = 1.0
			row.story_opened = true
		row.open = row.want
		_place(row)
	if game.missions and not game.missions.stepped.is_connected(_on_mission_step):
		game.missions.stepped.connect(_on_mission_step)


func _on_mission_step(_r: Dictionary, _s: Dictionary) -> void:
	_sync_story(false)


func _story_conds(row: Dictionary) -> Array:
	return STORY_OPEN.get(game.state.place, {}).get(row.id, [])


func _story_open(row: Dictionary) -> bool:
	var conds := _story_conds(row)
	return not conds.is_empty() and game.story.holds(conds)


func _story_locked(row: Dictionary) -> bool:
	var conds := _story_conds(row)
	return not conds.is_empty() and not game.story.holds(conds)


func _sync_story(immediate := false) -> void:
	for row in _story_rows:
		if not _story_open(row):
			row.story_opened = false
			continue
		if row.get("story_opened", false) and not immediate: continue
		row.story_opened = true
		if row.want < 0.5 and not row.get("player_shut", false):
			row.want = 1.0
			row.player_shut = false
			row.mine = false
			if immediate:
				row.open = 1.0
				_place(row)
			else:
				row.open = maxf(row.open, 0.45)
				_place(row)
				_mark_moving(row)


func _mark_moving(row: Dictionary) -> void:
	if row.open != row.want and not row.moving:
		row.moving = true
		_moving.append(row)


func near(at: Vector3, radius: float) -> Array:
	var out: Array = []
	var x0: int = floori((at.x - radius) * _INV_CELL) + 32768
	var x1: int = floori((at.x + radius) * _INV_CELL) + 32768
	var z0: int = floori((at.z - radius) * _INV_CELL) + 32768
	var z1: int = floori((at.z + radius) * _INV_CELL) + 32768
	for cx in range(x0, x1 + 1):
		var row_key: int = cx << 16
		for cz in range(z0, z1 + 1):
			var bucket: Variant = _grid.get(row_key + cz)
			if bucket == null: continue
			for r: Dictionary in (bucket as Array):
				var rat: Vector3 = r.at
				if absf(rat.x - at.x) < radius and absf(rat.z - at.z) < radius and absf(rat.y - at.y) < radius:
					out.append(r)
	return out


## Returns the closed door row (open < 0.45) if moving from `from` to `to`
## crosses or enters within `pad` of the door plane inside its width/height.
func closed_between(from: Vector3, to: Vector3, pad := 0.32) -> Dictionary:
	if _grid.is_empty(): return {}
	var reach: float = _max_reach + pad
	var x0: int = floori((minf(from.x, to.x) - reach) * _INV_CELL) + 32768
	var x1: int = floori((maxf(from.x, to.x) + reach) * _INV_CELL) + 32768
	var z0: int = floori((minf(from.z, to.z) - reach) * _INV_CELL) + 32768
	var z1: int = floori((maxf(from.z, to.z) + reach) * _INV_CELL) + 32768
	var y_lo: float = minf(from.y, to.y)
	var y_hi: float = maxf(from.y, to.y)
	for cx in range(x0, x1 + 1):
		var row_key: int = cx << 16
		for cz in range(z0, z1 + 1):
			var bucket: Variant = _grid.get(row_key + cz)
			if bucket == null: continue
			for r: Dictionary in (bucket as Array):
				if float(r.open) >= 0.45: continue
				var rat: Vector3 = r.at
				var h: float = float(r.height)
				if y_hi + 1.5 < rat.y or y_lo + 0.2 > rat.y + h: continue
				var nx: float = float(r.nx)
				var nz: float = float(r.nz)
				var tx: float = nz
				var tz: float = -nx
				var d0x: float = from.x - rat.x
				var d0z: float = from.z - rat.z
				var d1x: float = to.x - rat.x
				var d1z: float = to.z - rat.z
				var v0: float = d0x * nx + d0z * nz
				var v1: float = d1x * nx + d1z * nz
				var half_w: float = float(r.width) * 0.5 + 0.18
				if (v0 > 0.0 and v1 <= 0.0) or (v0 < 0.0 and v1 >= 0.0):
					var denom: float = v0 - v1
					var t: float = v0 / denom if absf(denom) > 1e-6 else 0.5
					var u0: float = d0x * tx + d0z * tz
					var u1: float = d1x * tx + d1z * tz
					if absf(lerpf(u0, u1, t)) <= half_w: return r
				elif absf(v1) < pad and (absf(v1) < absf(v0) or absf(v1) < 0.14):
					var u1: float = d1x * tx + d1z * tz
					if absf(u1) <= half_w: return r
	return {}


## Whether an NPC is allowed to open a closed door, swinging it open if so.
func try_npc_open(row: Dictionary, who: Node3D) -> bool:
	if sealed(row) or _story_locked(row): return false
	var is_hours: bool = row.get("keeps_hours", _keeps_hours(row))
	var p_shut: bool = row.get("player_shut", false)
	if p_shut or not is_hours:
		var hunting := false
		if who != null and who.is_in_group("watch"):
			var mind_val: Variant = who.get("mind")
			if mind_val != null and int(mind_val) == who.Mind.HUNT:
				var is_seen: bool = who.get("seen") == true
				var known_val: Variant = who.get("known_at")
				var known_at: float = float(known_val) if known_val != null else -999.0
				hunting = is_seen or (game.state.elapsed - known_at < 3.0)
		if not hunting or not can_open(row, who.global_position): return false
		row.want = 1.0
		row.player_shut = false
		row.wait = maxf(float(row.wait), 3.0)
		_mark_moving(row)
		return true
	if _shut:
		row.want = 1.0
		row.wait = maxf(float(row.wait), 2.5)
		_mark_moving(row)
		return true
	if float(row.want) > 0.5:
		_mark_moving(row)
		return true
	return false


## Whether a spot lies on ground that nobody gets into yet.
static func shut_off(of: Node3D, at: Vector3) -> bool:
	for s: Dictionary in of.world.site.sealed:
		if s.has("box") and not of.state.know(s.until) and of.zones.inside(s.box, at): return true
	return false


## A gate that stays shut to everybody until a fact of the story holds.
func sealed(row: Dictionary) -> bool:
	var untils: Variant = row.get("sealed_untils")
	if untils != null:
		for u: String in (untils as Array):
			if not game.state.know(u): return true
		return false
	for s: Dictionary in game.world.site.sealed:
		if s.gate == row.id and not game.state.know(s.until): return true
	return false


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
	return row.tag != "shelter" and row.tag not in game.world.site.homes and row.tag not in game.world.site.open_house


func tick(dt: float) -> void:
	var frame: int = Engine.get_physics_frames()
	# The story may open sealed ground while he stands before it.
	if _barred.size() > 0 and frame % 30 == 0:
		var still := 0
		for s: Dictionary in game.world.site.sealed:
			if s.has("box") and not game.state.know(s.until): still += 1
		if still < _barred.size():
			_seal()
			for row in _hours_rows:
				if not sealed(row):
					row.want = 0.0 if _shut else 1.0
					_mark_moving(row)
			game.watch.man_opened()
			game.crowd.people_opened()
	var night := _night()
	if night != _shut:
		_shut = night
		var target := 0.0 if night else 1.0
		for row in rows:
			row.player_shut = false
		for row in _hours_rows:
			if _story_open(row): continue
			row.want = target
			_mark_moving(row)
	if frame % 15 == 0:
		for row in _sealed_rows:
			if row.want > 0.0 and sealed(row):
				row.want = 0.0
				_mark_moving(row)
		if not _story_rows.is_empty():
			_sync_story(false)
	if _shut:
		var phase := frame % 12
		var n := _hours_rows.size()
		var i := (12 - phase) % 12
		while i < n:
			var row := _hours_rows[i]
			if sealed(row) or row.get("player_shut", false):
				i += 12
				continue
			# Anybody of the house is let through and it is shut after them.
			var through := false
			for who: Node3D in game.around(row.at, 2.6):
				if who.up() and who.walking():
					through = true
					break
			if through:
				row.want = 1.0
				row.wait = 2.5
				_mark_moving(row)
			elif row.wait > 0.0 and not row.mine:
				row.wait -= dt * 12.0
				if row.wait <= 0.0:
					row.want = 0.0
					_mark_moving(row)
			i += 12
	if not _moving.is_empty():
		var p_pos: Vector3 = game.player.global_position
		var k := _moving.size() - 1
		while k >= 0:
			var row := _moving[k]
			if row.open == row.want:
				row.moving = false
				_moving.remove_at(k)
				k -= 1
				continue
			if row.open < 0.02 and p_pos.distance_squared_to(row.at) < 1600.0: game.cues.play("gate", row.at)
			var was: float = row.open
			row.open = move_toward(row.open, row.want, dt * 0.8)
			if was > 0.0 and row.open == 0.0 and p_pos.distance_squared_to(row.at) < 1600.0: game.cues.play("door_shut", row.at)
			_place(row)
			if row.open == row.want:
				row.moving = false
				_moving.remove_at(k)
			k -= 1


func _place(row: Dictionary) -> void:
	row.shape.disabled = row.open > 0.35
	for k in row.leaves.size():
		var side := -1.0 if k == 0 else 1.0
		row.leaves[k].basis = row.rest[k] * Basis(Vector3.UP, -side * SWING * row.open)


## Barred at night, but only from within.
func can_open(row: Dictionary, from: Vector3) -> bool:
	if sealed(row) or _story_locked(row): return false
	if _story_open(row): return true
	# Somebody has been paid to leave it so.
	if row.get("sealed_left", false): return true
	if not _shut or not row.get("keeps_hours", _keeps_hours(row)): return true
	var open: Dictionary = game.world.site.left_open
	if open.has(row.id) and game.story.holds(open[row.id]): return true
	if game.state.place == "lingzhou" and row.get("place", row.id) == "palace_gate" and game.state.know("zhao.ill") and game.state.worn == "servant": return true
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
	row.player_shut = row.want < 0.5
	row.mine = row.want > 0.5 and _shut
	_mark_moving(row)
	game.watch.noise(row.at, 6.0, "door")
	if row.mine: game.watch.disturb(row.at + Vector3(0, 1, 0), "gate", func() -> void:
		row.want = 0.0
		row.mine = false
		_mark_moving(row))


func pack() -> Array:
	var out: Array = []
	out.resize(rows.size())
	for i in rows.size():
		var r := rows[i]
		out[i] = [r.want, r.mine]
	return out


func unpack(data: Array) -> void:
	_shut = _night()
	_moving.clear()
	_seal()
	for r in rows:
		r.moving = false
		r.player_shut = false
		r.story_opened = false
	for i in mini(data.size(), rows.size()):
		rows[i].want = data[i][0]
		rows[i].mine = data[i][1]
		rows[i].open = rows[i].want
		_place(rows[i])
	for r in _story_rows:
		if _story_locked(r):
			r.want = 0.0
			r.open = 0.0
			_place(r)
	_sync_story(true)
