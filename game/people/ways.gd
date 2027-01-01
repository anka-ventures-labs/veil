extends RefCounted
## Finds ways over the walkable map, a few each physics frame, soonest asked
## first. Someone who runs jumps the queue.

const EACH_FRAME := 2
## Once so many microseconds are spent on them the rest wait for the next frame:
## in a large city a single way takes as long as two in a small one.
const SPENT := 2000
const Mobile := preload("res://game/mobile.gd")
## Well inside the region of the town. Between two points in here nobody goes
## round by the hills, and asking so costs a third.
var town: Rect2

var map: RID
var _queue: Array = []
var _ask := NavigationPathQueryParameters3D.new()
var _got := NavigationPathQueryResult3D.new()


## The regions of the map, the smaller ones first: [[RID, AABB], ...].
var _regions: Array = []
var _town: RID
var _within_town: Array[RID] = []
var _within_empty: Array[RID] = []
const SQUARE := 24.0
const INV_SQUARE := 1.0 / 24.0
const AROUND: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
var _index: RID
var _squares := {}


func _init(on: RID, within: Rect2) -> void:
	map = on
	town = within
	for region: RID in NavigationServer3D.map_get_regions(map): _regions.append([region, NavigationServer3D.region_get_bounds(region)])
	_regions.sort_custom(func(a: Array, b: Array) -> bool: return a[1].get_volume() < b[1].get_volume())
	if _regions.size() < 2: return
	for row: Array in _regions:
		var box: AABB = row[1]
		if not _town.is_valid() and Rect2(box.position.x, box.position.z, box.size.x, box.size.z).encloses(town): _town = row[0]
	if _town.is_valid(): _within_town = [_town]
	_ask.map = map
	# Four thousand by default, which does not reach across the city.
	_ask.path_search_max_polygons = 0


func find(from: Vector3, to: Vector3) -> PackedVector3Array:
	_ask.start_position = from
	_ask.target_position = to
	if _town.is_valid() and town.has_point(Vector2(from.x, from.z)) and town.has_point(Vector2(to.x, to.z)):
		_ask.included_regions = _within_town
	else:
		_ask.included_regions = _within_empty
	NavigationServer3D.query_path(_ask, _got)
	return _got.path


func ask(walker: Node3D, to: Vector3, urgent: bool) -> void:
	for row: Array in _queue:
		if row[0] == walker:
			row[1] = to
			return
	if urgent: _queue.push_front([walker, to])
	else: _queue.append([walker, to])


func forget(walker: Node3D) -> void:
	for i in range(_queue.size() - 1, -1, -1):
		if _queue[i][0] == walker:
			_queue.remove_at(i)


func forget_all() -> void:
	_queue.clear()


func tick() -> void:
	var began := Time.get_ticks_usec()
	var mobile := Mobile.on()
	var each := 1 if mobile else EACH_FRAME
	var spent := 1000 if mobile else SPENT
	for i in mini(each, _queue.size()):
		if i > 0 and Time.get_ticks_usec() - began > spent: return
		var row: Array = _queue.pop_front()
		if is_instance_valid(row[0]): row[0].take_way(find(row[0].global_position, row[1]))


## The same map as `mesh` once more, cut into squares of its own, only to ask
## what is nearest. The engine looks through every polygon of a region for
## that, which in a large city takes a millisecond, and dozens ask.
func lay_out(mesh: NavigationMesh) -> void:
	var points := mesh.vertices
	var cells := {}
	for i in mesh.get_polygon_count():
		var p := mesh.get_polygon(i)
		var mid := Vector3.ZERO
		for a in p: mid += points[a]
		mid /= p.size()
		var cell := Vector2i(floori(mid.x / SQUARE), floori(mid.z / SQUARE))
		if not cells.has(cell): cells[cell] = []
		cells[cell].append(p)
	_index = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_index, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_index, mesh.cell_height)
	NavigationServer3D.map_set_use_edge_connections(_index, false)
	NavigationServer3D.map_set_use_async_iterations(_index, false)
	NavigationServer3D.map_set_active(_index, true)
	for cell: Vector2i in cells:
		var part := NavigationMesh.new()
		part.cell_size = mesh.cell_size
		part.cell_height = mesh.cell_height
		var to := {}
		var own := PackedVector3Array()
		for p: PackedInt32Array in cells[cell]:
			for k in p.size():
				if not to.has(p[k]):
					to[p[k]] = own.size()
					own.append(points[p[k]])
				p[k] = to[p[k]]
			part.add_polygon(p)
		part.vertices = own
		var region := NavigationServer3D.region_create()
		NavigationServer3D.region_set_use_async_iterations(region, false)
		NavigationServer3D.region_set_map(region, _index)
		NavigationServer3D.region_set_navigation_mesh(region, part)
		_squares[cell] = region
	NavigationServer3D.map_force_update(_index)


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or not _index.is_valid(): return
	for cell: Vector2i in _squares: NavigationServer3D.free_rid(_squares[cell])
	NavigationServer3D.free_rid(_index)


func _by_squares(p: Vector3) -> Vector3:
	var cell := Vector2i(floori(p.x * INV_SQUARE), floori(p.z * INV_SQUARE))
	var best := Vector3.INF
	var least := INF
	for i in AROUND.size():
		var q: Vector2i = cell + AROUND[i]
		var reg: Variant = _squares.get(q)
		if reg == null: continue
		# How far off that square begins. Polygons hang over its edge by a few metres at most.
		var gx: float = maxf(maxf(q.x * SQUARE - p.x, p.x - (q.x + 1) * SQUARE), 0.0)
		var gz: float = maxf(maxf(q.y * SQUARE - p.z, p.z - (q.y + 1) * SQUARE), 0.0)
		var gap: float = sqrt(gx * gx + gz * gz)
		if gap - 8.0 > least: continue
		var on := NavigationServer3D.region_get_closest_point(reg, p)
		var far := on.distance_to(p)
		if far < least:
			least = far
			best = on
	return best if least < SQUARE * 0.5 else Vector3.INF


func nearest(p: Vector3) -> Vector3:
	if not _squares.is_empty():
		var on := _by_squares(p)
		if on != Vector3.INF: return on
	if _regions.size() < 2: return NavigationServer3D.map_get_closest_point(map, p)
	var best := p
	var least := INF
	for row: Array in _regions:
		if not row[1].grow(maxf(4.0, minf(least, 400.0))).has_point(p) and least < INF: continue
		var on := NavigationServer3D.region_get_closest_point(row[0], p)
		var far := on.distance_to(p)
		if far < least:
			least = far
			best = on
		# As good as standing on it.
		if least < 0.9: break
	return best
