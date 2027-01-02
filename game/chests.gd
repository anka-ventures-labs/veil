extends Node3D
## Every chest of the city, as a thing that can be searched, picked up, carried
## off and put down somewhere else, with or without somebody in it. There is
## room for one.

const Props := preload("res://props/props.gd")
const LOOKS := "chest_iron"
const BOX := Vector3(0.894, 0.614, 0.522)
## How much larger than the model they stand here, and one that is a safehouse: a
## man with his knees up needs about 1.4 by 0.9 by 0.9 metres.
const LARGE := 1.18
const HOUSE := Vector3(1.62, 1.50, 1.70)
## Seconds to have it up, and metres before him that he carries it.
const LIFT := 0.7
const BEFORE := 0.52
const HIGH := 0.72
const _INV_CELL := 1.0 / 16.0

var game: Node3D
## {at, yaw, body: who lies in it or null, node, solid}. The first are those of
## the plan, in its order, since saves know what was emptied by number.
var rows: Array[Dictionary] = []
## The one in his arms.
var borne := {}
var _grid: Dictionary[int, Array] = {}
var _with_body: Array[Dictionary] = []
var _last_stashes := -1


func setup(of: Node3D) -> void:
	game = of
	for m: Dictionary in game.world.marks("chest"): _add(m.at, m.yaw)
	# One up on every lookout. The first has had its own from the beginning.
	for l: Dictionary in game.marks.of("ladder"):
		if l.get("bare", false): continue
		var out := Vector3(sin(l.yaw), 0, cos(l.yaw))
		var at: Vector3 = l.at - out * 5.9 + Vector3(out.z, 0, -out.x) * 1.7 + Vector3(0, l.height, 0)
		var clash := false
		for r: Dictionary in rows:
			if (r.at as Vector3).distance_squared_to(at) < 25.0:
				clash = true
				break
		if not clash: _add(at, l.yaw)


func _cell_key(at: Vector3) -> int:
	return ((floori(at.x * _INV_CELL) + 32768) << 16) + (floori(at.z * _INV_CELL) + 32768)


func _grid_add(r: Dictionary) -> void:
	var key := _cell_key(r.at)
	r.cell = key
	var bucket: Variant = _grid.get(key)
	if bucket != null: (bucket as Array).append(r)
	else: _grid[key] = [r]


func _grid_move(r: Dictionary, old_key: int) -> void:
	var new_key := _cell_key(r.at)
	if new_key == old_key: return
	var old_b: Variant = _grid.get(old_key)
	if old_b != null: (old_b as Array).erase(r)
	_grid_add(r)


func _add(at: Vector3, yaw: float) -> void:
	var node := Node3D.new()
	add_child(node)
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("stuff", "wood")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = BOX * LARGE
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	node.add_child(body)
	if DisplayServer.get_name() != "headless":
		var look: MeshInstance3D = Props.make(LOOKS)
		var mobile := preload("res://game/mobile.gd").on()
		look.visibility_range_end = 36.0 if mobile else 110.0
		look.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if mobile:
			look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			look.lod_bias = 0.16
		look.scale = Vector3.ONE * LARGE
		look.name = "look"
		node.add_child(look)
	var row := {"at": at, "yaw": yaw, "body": null, "node": node, "solid": shape, "house": false, "idx": rows.size(), "cell": 0}
	rows.append(row)
	_grid_add(row)


func _put(r: Dictionary, at: Vector3, yaw: float) -> void:
	var was: Vector3 = r.at
	var old_key: int = int(r.cell)
	r.at = at
	r.yaw = yaw
	_grid_move(r, old_key)
	r.node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	if is_instance_valid(r.body): r.body.global_position = at
	game.watch.moved(was, at)


## The evidence of the watch stays where it is.
func fixed(r: Dictionary) -> bool:
	var kept: Dictionary = game.state.evidence
	return not kept.is_empty() and (kept.at as Vector3).distance_squared_to(r.at) < 1.0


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


func nearest(at: Vector3, reach: float) -> Dictionary:
	var best := {}
	var best_sq := reach * reach
	for r: Dictionary in near(at, reach):
		if is_same(r, borne): continue
		var d2: float = (r.at as Vector3).distance_squared_to(at)
		if d2 < best_sq:
			best_sq = d2
			best = r
	return best


# ----------------------------------------------------------------- carrying

func lift(r: Dictionary) -> void:
	var p: Node3D = game.player
	if p.doing != "" or p.carrying or p.holding or not borne.is_empty(): return
	p.wields = ""
	game.reach.at_it(r.at, 0.62, "lift", LIFT, "", func() -> void:
		borne = r
		r.solid.disabled = true
		game.throwing.held = false
		game.reach.look())
	game.cues.play("body_lift", r.at)


## Down before him, if there is room for it.
func put_down(anyhow := false) -> bool:
	if borne.is_empty(): return false
	var p: Node3D = game.player
	var yaw: float = p.person.global_rotation.y
	var at: Vector3 = p.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, -0.72)
	var under: Dictionary = game.ray(at + Vector3(0, 1.1, 0), at - Vector3(0, 2.6, 0), 1)
	var room := false
	if under:
		at = under.position
		var ask := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = BOX * LARGE * 0.9
		ask.shape = box
		ask.transform = Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, BOX.y * LARGE * 0.5 + 0.06, 0))
		ask.collision_mask = 1
		room = get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty()
	if not room:
		if not anyhow:
			game.note("There is no room for the chest here.")
			return false
		at = game.ways.nearest(p.global_position)
	var r := borne
	borne = {}
	r.solid.disabled = false
	_put(r, at, yaw)
	game.cues.play("chest", at)
	game.watch.noise(at, 5.0, "chest")
	game.reach.look()
	return true


## One that has become a safehouse is a big trunk, and one that was given up is not.
func _grow(r: Dictionary) -> void:
	var house := is_stash(r)
	if r.house == house: return
	r.house = house
	var much := HOUSE if house else Vector3.ONE * LARGE
	var box := BoxShape3D.new()
	box.size = BOX * much
	r.solid.shape = box
	r.solid.position.y = box.size.y * 0.5
	var look: Node3D = r.node.get_node_or_null("look")
	if look: look.scale = much


## Into the trunk and the lid down. Works on any empty chest, safehouse or not.
func climb_in(r: Dictionary) -> void:
	if r.body != null:
		game.note("There is already a body inside this chest.")
		return
	game.open("")
	game.reach._hide(r.at)
	game.cues.play("chest", r.at)


func tick() -> void:
	var stashes_n: int = game.state.stashes.size()
	if stashes_n != _last_stashes:
		_last_stashes = stashes_n
		for r in rows: _grow(r)
	if not _with_body.is_empty():
		var k := _with_body.size() - 1
		while k >= 0:
			var r := _with_body[k]
			if r.body == null or not is_instance_valid(r.body) or r.body.up():
				r.body = null
				_with_body.remove_at(k)
			k -= 1
	if borne.is_empty(): return
	var p: Node3D = game.player
	if p.gone or not (p.doing == "" or p.doing == "lift"):
		put_down(true)
		return
	var yaw: float = p.person.global_rotation.y
	borne.node.global_transform = Transform3D(Basis(Vector3.UP, yaw), p.global_position + Basis(Vector3.UP, yaw) * Vector3(0, HIGH, -BEFORE))


# -------------------------------------------------------------------- bodies

func stow(r: Dictionary, who: Node3D) -> void:
	r.body = who
	if not _with_body.has(r): _with_body.append(r)
	who.global_position = r.at


func take_out(r: Dictionary) -> void:
	var who: Variant = r.body
	r.body = null
	_with_body.erase(r)
	if not is_instance_valid(who): return
	var row: Dictionary = game.bodies.row_of(who)
	if not row.is_empty(): row.hidden = false
	who.visible = true
	who.global_position = game.player.global_position
	game.cues.play("chest", r.at)
	game.reach.carry(who)


# --------------------------------------------------------------- safehouses

## Any chest with nobody in it can be made one: a place of one's own in the
## city, with a stash the watch does not know of. What it holds is in
## state.stashes, by the number of the chest.
const FOUND := {"timber": 4, "salvage": 2}
const MOST := 5
const KEEPS := ["rounds", "pistol", "bolt", "sword", "spear", "crossbow", "flash", "smoke", "thunder", "cracker", "medkit", "medicine", "ration", "timber", "salvage", "coin"]


func number(r: Dictionary) -> int:
	if r.has("idx"): return int(r.idx)
	for i in rows.size(): if is_same(rows[i], r): return i
	return -1


func is_stash(r: Dictionary) -> bool:
	return game.state.stashes.has(number(r))


func found_house(r: Dictionary) -> bool:
	if is_stash(r) or r.body != null or game.state.stashes.size() >= MOST: return false
	for item: String in FOUND: if not game.state.has(item, FOUND[item]): return false
	for item: String in FOUND: game.state.give(item, -FOUND[item])
	game.state.stashes[number(r)] = {}
	_grow(r)
	_last_stashes = game.state.stashes.size()
	game.cues.play("build")
	game.note("Safehouse ready. It is marked with a green house on your maps.")
	return true


## Moves all there is of a thing in or out. "uniform" is the guard's coat.
func move(r: Dictionary, item: String, into: bool) -> void:
	var kept: Dictionary = game.state.stashes[number(r)]
	if item == "uniform":
		if into and "watchman" in game.state.clothes and game.state.worn != "watchman":
			game.state.clothes.erase("watchman")
			kept.uniform = 1
		elif not into and kept.has("uniform"):
			kept.erase("uniform")
			if not "watchman" in game.state.clothes: game.state.clothes.append("watchman")
		return
	if into:
		var n: int = game.state.bag.get(item, 0)
		if n <= 0: return
		if game.player.wields == item or game.throwing.held: game.equip("")
		if item == "crossbow": game.state.wound = false
		kept[item] = int(kept.get(item, 0)) + n
		game.state.give(item, -n)
	elif kept.has(item):
		game.state.give(item, kept[item])
		kept.erase(item)


# --------------------------------------------------------------------- saves

func pack() -> Array:
	var out: Array = []
	out.resize(rows.size())
	for i in rows.size():
		var r := rows[i]
		out[i] = [r.at if not is_same(r, borne) else game.player.global_position, r.yaw, r.body.id if is_instance_valid(r.body) else -1]
	return out


func unpack(data: Array, people: Dictionary) -> void:
	_with_body.clear()
	for i in mini(data.size(), rows.size()):
		if (rows[i].at as Vector3).distance_squared_to(data[i][0]) > 0.0025: _put(rows[i], data[i][0], data[i][1])
		var who: Variant = people.get(data[i][2])
		rows[i].body = who
		if who != null: _with_body.append(rows[i])
	_last_stashes = -1
