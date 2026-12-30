extends RefCounted
## Places that mean something, by kind. What the world lists itself comes
## first; the rest is read from the plan's props and buildings.

const FROM_PROPS := {"war_drum": "drum", "incense_burner": "pray", "notice_board": "notice", "wooden_barrel": "barrel", "barrel_wine": "barrel", "barrel_old": "barrel", "vat_lidded": "barrel"}
const FROM_BUILDINGS := {"stall_a": "stall", "stall_b": "stall", "stall_c": "stall", "well": "well", "lookout": "ladder"}
## How far in front of the thing one stands.
const BEFORE := {"drum": 0.0, "pray": 1.4, "notice": 0.8, "stall": 1.7, "well": 0.0, "barrel": 0.0, "ladder": 3.55}
const _CELL := 16.0
const _INV_CELL := 1.0 / 16.0

static var _EMPTY_ARR: Array = []
static var _EMPTY_IDX := PackedInt32Array()

var _all := {}
var _made := {}
var _grid := {}


func _init(world: Node3D) -> void:
	for p: Dictionary in world.plan.props:
		if FROM_PROPS.has(p.name): _add(FROM_PROPS[p.name], p)
	for b: Dictionary in world.plan.buildings:
		if FROM_BUILDINGS.has(b.type): _add(FROM_BUILDINGS[b.type], b)
	_all = {"": world}


func _add(kind: String, from: Dictionary) -> void:
	if not _made.has(kind): _made[kind] = []
	var out := Vector3(sin(from.yaw), 0, cos(from.yaw)) * float(BEFORE[kind])
	_made[kind].append({"kind": kind, "at": Vector3(from.at[0], from.at[1], from.at[2]) + out, "yaw": from.yaw + (PI if kind in ["stall", "pray"] else 0.0), "height": 8.0, "place": from.get("id", "")})


func of(kind: String) -> Array:
	if not _all.has(kind):
		# A well's or a stall's own mark is better than one guessed from where it
		# stands, but a drum on the drill ground is a drum besides those in towers.
		var given: Array = _all[""].marks(kind)
		if given.is_empty() or kind in FROM_PROPS.values(): given = given + _made.get(kind, [])
		# Those of the towers lean in by 28 cm on their eight metres.
		if kind == "ladder": for m: Dictionary in given: if not m.has("lean"): m.lean = 0.035
		_all[kind] = given
	return _all[kind]


func _grid_of(kind: String) -> Dictionary:
	var g: Variant = _grid.get(kind)
	if g != null: return g
	var buckets: Dictionary[int, PackedInt32Array] = {}
	var list: Array = of(kind)
	for i in list.size():
		var at: Vector3 = list[i].at
		var key: int = ((floori(at.x * _INV_CELL) + 32768) << 16) + (floori(at.z * _INV_CELL) + 32768)
		var arr: PackedInt32Array = buckets.get(key, PackedInt32Array())
		arr.append(i)
		buckets[key] = arr
	_grid[kind] = buckets
	return buckets


## Marks of `kind` within `radius` metres in XZ (plus optional vertical check by caller).
func near(kind: String, at: Vector3, radius: float) -> Array:
	var list: Array = of(kind)
	var n := list.size()
	if n == 0: return _EMPTY_ARR
	var r2 := radius * radius
	var ax := at.x
	var az := at.z
	var x0: int = floori((ax - radius) * _INV_CELL) + 32768
	var x1: int = floori((ax + radius) * _INV_CELL) + 32768
	var z0: int = floori((az - radius) * _INV_CELL) + 32768
	var z1: int = floori((az + radius) * _INV_CELL) + 32768
	var out: Array = []
	if n <= 12 or (x1 - x0 + 1) * (z1 - z0 + 1) >= n:
		for m: Dictionary in list:
			var mat: Vector3 = m.at
			var dx := mat.x - ax
			var dz := mat.z - az
			if dx * dx + dz * dz <= r2: out.append(m)
		return out if not out.is_empty() else _EMPTY_ARR
	var buckets: Dictionary = _grid_of(kind)
	for cx in range(x0, x1 + 1):
		var row_key: int = cx << 16
		for cz in range(z0, z1 + 1):
			var bucket: Variant = buckets.get(row_key + cz)
			if bucket == null: continue
			for idx: int in (bucket as PackedInt32Array):
				var m: Dictionary = list[idx]
				var mat: Vector3 = m.at
				var dx := mat.x - ax
				var dz := mat.z - az
				if dx * dx + dz * dz <= r2: out.append(m)
	return out if not out.is_empty() else _EMPTY_ARR


## Indices into `of(kind)` within `radius` metres in 3D (for discovery & indexed lookups).
func near_indices(kind: String, at: Vector3, radius: float) -> PackedInt32Array:
	var list: Array = of(kind)
	var n := list.size()
	if n == 0: return _EMPTY_IDX
	var r2 := radius * radius
	var x0: int = floori((at.x - radius) * _INV_CELL) + 32768
	var x1: int = floori((at.x + radius) * _INV_CELL) + 32768
	var z0: int = floori((at.z - radius) * _INV_CELL) + 32768
	var z1: int = floori((at.z + radius) * _INV_CELL) + 32768
	var out := PackedInt32Array()
	if n <= 12 or (x1 - x0 + 1) * (z1 - z0 + 1) >= n:
		for i in n:
			if (list[i].at as Vector3).distance_squared_to(at) <= r2: out.append(i)
		return out if not out.is_empty() else _EMPTY_IDX
	var buckets: Dictionary = _grid_of(kind)
	for cx in range(x0, x1 + 1):
		var row_key: int = cx << 16
		for cz in range(z0, z1 + 1):
			var bucket: Variant = buckets.get(row_key + cz)
			if bucket == null: continue
			for idx: int in (bucket as PackedInt32Array):
				if (list[idx].at as Vector3).distance_squared_to(at) <= r2: out.append(idx)
	return out if not out.is_empty() else _EMPTY_IDX
