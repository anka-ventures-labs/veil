extends RefCounted
## Whose ground is this? 0 street, 1 private, 2 restricted, 3 forbidden. Read
## from the walled areas of the plan.

const NAMES := ["Street", "Private ground", "Restricted", "Forbidden"]
const RANK := {"residential": 1, "south": 1, "gardens": 1, "yamen": 2, "exchange": 2, "archive": 2, "temple": 2, "barracks": 3, "palace": 3}
## Ground that is open to anybody for part of the day: [tag, from, to, box or null].
const OPEN := [["temple", 5.0, 19.0, [-114, -36, -66, 24]], ["yamen", 14.0, 17.0, null], ["gardens", 5.0, 19.0, null]]

var world: Node3D
var _areas: Array = []


func _init(of: Node3D) -> void:
	world = of
	for kind in ["court", "yard", "drill", "garden"]: _areas.append_array(world.areas(kind))
	_areas.append({"tag": "exchange", "box": [79, 61, 142, 82]})


static func inside(box: Array, p: Vector3, grow := 0.0) -> bool:
	return p.x >= box[0] - grow and p.z >= box[1] - grow and p.x <= box[2] + grow and p.z <= box[3] + grow


## {rank, tag, box}. The walls and their walk are forbidden to all but the watch.
func at(p: Vector3, hour: float) -> Dictionary:
	# Past the walls the land is anybody's, however high it lies.
	if absf(p.x) > 162.0 or absf(p.z) > 182.0: return {"rank": 0, "tag": "country", "box": []}
	if absf(p.x) > 145.0 or absf(p.z) > 163.0:
		return {"rank": 3 if p.y > 4.0 else 0, "tag": "wall", "box": []}
	for a: Dictionary in _areas:
		if not inside(a.box, p): continue
		for o: Array in OPEN:
			if o[0] == a.tag and hour >= o[1] and hour < o[2] and (o[3] == null or inside(o[3], p)): return {"rank": 0, "tag": a.tag, "box": a.box}
		return {"rank": RANK.get(a.tag, 1), "tag": a.tag, "box": a.box}
	return {"rank": 0, "tag": "street", "box": []}
