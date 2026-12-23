extends RefCounted
## Finds ways over the walkable map, a few each physics frame, soonest asked
## first. Someone who runs jumps the queue.

const EACH_FRAME := 2

var map: RID
var _queue: Array = []
var _ask := NavigationPathQueryParameters3D.new()
var _got := NavigationPathQueryResult3D.new()


func _init(on: RID) -> void:
	map = on
	_ask.map = map
	# Four thousand by default, which does not reach across the city.
	_ask.path_search_max_polygons = 0


func find(from: Vector3, to: Vector3) -> PackedVector3Array:
	_ask.start_position = from
	_ask.target_position = to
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
	return NavigationServer3D.map_get_closest_point(map, p)
