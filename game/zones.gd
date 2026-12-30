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


func _init(of: Node3D) -> void:
	world = of
	rules = {"country": [-INF, -INF, INF, INF], "wall": [-INF, -INF, INF, INF], "high": 4.0, "open": [], "more": [], "rank": {}, "roofs": [], "perches": []}.merged(world.site.zones, true)
	for kind in ["court", "yard", "drill", "garden"]: _areas.append_array(world.areas(kind))
	_areas.append_array(rules.more)


static func inside(box: Array, p: Vector3, grow := 0.0) -> bool:
	return p.x >= box[0] - grow and p.z >= box[1] - grow and p.x <= box[2] + grow and p.z <= box[3] + grow


## {rank, tag, box}. The walls and their walk are forbidden to all but the watch.
func at(p: Vector3, hour: float) -> Dictionary:
	# Past the walls the land is anybody's, however high it lies.
	if not inside(rules.country, p): return _outside(p, hour)
	if rules.perches.any(func(b: Array) -> bool: return inside(b, p)): return _in_areas(p, hour, "street")
	if not inside(rules.wall, p) or rules.has("walls") and p.y > rules.high and rules.walls.any(func(b: Array) -> bool: return inside(b, p)):
		return {"rank": 3 if p.y > rules.high else 0, "tag": "wall", "box": []}
	return _in_areas(p, hour, "street")


## Whether people go over the roofs here.
func over_roofs(p: Vector3) -> bool:
	return rules.roofs.any(func(b: Array) -> bool: return inside(b, p))


## Camps and yards that lie out in the land.
func _outside(p: Vector3, hour: float) -> Dictionary:
	return _in_areas(p, hour, "country") if rules.has("walls") else {"rank": 0, "tag": "country", "box": []}


func _in_areas(p: Vector3, hour: float, otherwise: String) -> Dictionary:
	for a: Dictionary in _areas:
		if not inside(a.box, p): continue
		for o: Array in rules.open:
			if o[0] == a.tag and hour >= o[1] and hour < o[2] and (o[3] == null or inside(o[3], p)): return {"rank": 0, "tag": a.tag, "box": a.box}
		return {"rank": int(a.get("rank", rules.rank.get(a.tag, RANK.get(a.tag, 1)))), "tag": a.tag, "box": a.box}
	return {"rank": 0, "tag": otherwise, "box": []}
