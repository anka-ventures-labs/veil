extends RefCounted
## Whose ground is this? 0 street, 1 private, 2 restricted, 3 forbidden. Read
## from the walled areas of the plan.

const NAMES := ["Street", "Private ground", "Restricted", "Forbidden"]
const RANK := {"residential": 1, "south": 1, "gardens": 1, "yamen": 2, "exchange": 2, "archive": 2, "temple": 2, "barracks": 3, "palace": 3}

var world: Node3D
## Of this place, from its place.json: `country` and `wall`, the boxes past
## which the land is anybody's and the wall begins; `high`, metres over which
## that wall is forbidden; `open`, ground that anybody may walk for part of the
## day: [tag, from, to, box or null]; `more` areas; `rank` by tag, and any area
## of the plan may name a `rank` of its own; `roofs`, boxes where the poor go
## over the roofs themselves and nobody minds one more; `perches`, boxes by the
## wall that are no part of it, though they stand as high.
var rules: Dictionary
var _areas: Array = []
var _cx0 := -INF
var _cz0 := -INF
var _cx1 := INF
var _cz1 := INF
var _wx0 := -INF
var _wz0 := -INF
var _wx1 := INF
var _wz1 := INF
var _high := 4.0
var _has_walls := false
var _perches := PackedFloat32Array()
var _walls := PackedFloat32Array()
var _roofs := PackedFloat32Array()
# Pre-unpacked area entries: [x0, z0, x1, z1, rank, tag, box, opens]
var _fast_areas: Array = []


static func _pack_boxes(src: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(src.size() * 4)
	for i in src.size():
		var b: Array = src[i]
		var base := i * 4
		out[base] = float(b[0])
		out[base + 1] = float(b[1])
		out[base + 2] = float(b[2])
		out[base + 3] = float(b[3])
	return out


static func _in_packed(arr: PackedFloat32Array, px: float, pz: float) -> bool:
	var n := arr.size()
	var i := 0
	while i < n:
		if px >= arr[i] and pz >= arr[i + 1] and px <= arr[i + 2] and pz <= arr[i + 3]:
			return true
		i += 4
	return false


func _init(of: Node3D) -> void:
	world = of
	rules = {"country": [-INF, -INF, INF, INF], "wall": [-INF, -INF, INF, INF], "high": 4.0, "open": [], "more": [], "rank": {}, "roofs": [], "perches": []}.merged(world.site.zones, true)
	for kind in ["court", "yard", "drill", "garden"]: _areas.append_array(world.areas(kind))
	_areas.append_array(rules.more)
	var cb: Array = rules.country
	_cx0 = float(cb[0]); _cz0 = float(cb[1]); _cx1 = float(cb[2]); _cz1 = float(cb[3])
	var wb: Array = rules.wall
	_wx0 = float(wb[0]); _wz0 = float(wb[1]); _wx1 = float(wb[2]); _wz1 = float(wb[3])
	_high = float(rules.high)
	_has_walls = rules.has("walls")
	_perches = _pack_boxes(rules.perches)
	if _has_walls: _walls = _pack_boxes(rules.walls)
	_roofs = _pack_boxes(rules.roofs)
	var open_rules: Array = rules.open
	var rank_rules: Dictionary = rules.rank
	for a: Dictionary in _areas:
		var box: Array = a.box
		var tag: String = a.tag
		var r: int = int(a.get("rank", rank_rules.get(tag, RANK.get(tag, 1))))
		var opens: Array = []
		for o: Array in open_rules:
			if o[0] == tag:
				var ob: Variant = o[3]
				if ob == null:
					opens.append([float(o[1]), float(o[2]), false, 0.0, 0.0, 0.0, 0.0])
				else:
					opens.append([float(o[1]), float(o[2]), true, float(ob[0]), float(ob[1]), float(ob[2]), float(ob[3])])
		_fast_areas.append([float(box[0]), float(box[1]), float(box[2]), float(box[3]), r, tag, box, opens])


static func inside(box: Array, p: Vector3, grow := 0.0) -> bool:
	return p.x >= box[0] - grow and p.z >= box[1] - grow and p.x <= box[2] + grow and p.z <= box[3] + grow


## {rank, tag, box}. The walls and their walk are forbidden to all but the watch.
func at(p: Vector3, hour: float) -> Dictionary:
	var px := p.x
	var pz := p.z
	# Past the walls the land is anybody's, however high it lies.
	if px < _cx0 or pz < _cz0 or px > _cx1 or pz > _cz1:
		return _in_areas(px, pz, hour, "country") if _has_walls else {"rank": 0, "tag": "country", "box": []}
	if not _perches.is_empty() and _in_packed(_perches, px, pz):
		return _in_areas(px, pz, hour, "street")
	if px < _wx0 or pz < _wz0 or px > _wx1 or pz > _wz1 or (_has_walls and p.y > _high and _in_packed(_walls, px, pz)):
		return {"rank": 3 if p.y > _high else 0, "tag": "wall", "box": []}
	return _in_areas(px, pz, hour, "street")


## Whether people go over the roofs here.
func over_roofs(p: Vector3) -> bool:
	return not _roofs.is_empty() and _in_packed(_roofs, p.x, p.z)


func _in_areas(px: float, pz: float, hour: float, otherwise: String) -> Dictionary:
	for a: Array in _fast_areas:
		if px < a[0] or pz < a[1] or px > a[2] or pz > a[3]: continue
		var opens: Array = a[7]
		for o: Array in opens:
			if hour >= o[0] and hour < o[1]:
				if not o[2] or (px >= o[3] and pz >= o[4] and px <= o[5] and pz <= o[6]):
					return {"rank": 0, "tag": a[5], "box": a[6]}
		return {"rank": a[4], "tag": a[5], "box": a[6]}
	return {"rank": 0, "tag": otherwise, "box": []}
