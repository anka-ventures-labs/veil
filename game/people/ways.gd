extends RefCounted
## Finds ways over the walkable map, a few each physics frame, soonest asked
## first. Someone who runs jumps the queue.

const EACH_FRAME := 2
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


func _init(on: RID, within: Rect2) -> void:
	map = on
	town = within
	for region: RID in NavigationServer3D.map_get_regions(map): _regions.append([region, NavigationServer3D.region_get_bounds(region)])
	_regions.sort_custom(func(a: Array, b: Array) -> bool: return a[1].get_volume() < b[1].get_volume())
	if _regions.size() < 2: return
	for row: Array in _regions:
		var box: AABB = row[1]
		if not _town.is_valid() and Rect2(box.position.x, box.position.z, box.size.x, box.size.z).encloses(town): _town = row[0]
	_ask.map = map
	# Four thousand by default, which does not reach across the city.
	_ask.path_search_max_polygons = 0


func find(from: Vector3, to: Vector3) -> PackedVector3Array:
	_ask.start_position = from
	_ask.target_position = to
	var within: Array[RID] = []
	if _town.is_valid() and town.has_point(Vector2(from.x, from.z)) and town.has_point(Vector2(to.x, to.z)): within.append(_town)
	_ask.included_regions = within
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
	_queue = _queue.filter(func(row: Array) -> bool: return row[0] != walker)


func forget_all() -> void:
	_queue.clear()


func tick() -> void:
	for i in mini(EACH_FRAME, _queue.size()):
		var row: Array = _queue.pop_front()
		if is_instance_valid(row[0]): row[0].take_way(find(row[0].global_position, row[1]))


func nearest(p: Vector3) -> Vector3:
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
