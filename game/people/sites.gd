extends RefCounted
## Where people stand together and how: at a stall, round a storyteller, in a
## queue, in talk, at prayer, at a load, or in file behind a carrying pole.
## A site is {kind, at, yaw, slots: [{at, look, pose}], long}. Nothing in it
## knows who is there.

## What stands in a field of each kind, in the order it is thought of.
const KINDS := {"market": ["stall", "stall", "talk", "teller", "stall", "talk"], "walk": ["talk", "queue", "talk"], "work": ["load", "talk"], "pray": ["pray", "queue", "talk"]}
const POSE := {"stall": "idle", "queue": "idle", "talk": "listen", "teller": "listen", "pray": "kneel", "load": "work", "file": "carry_pole"}
## Between two porters on the same way.
const APART := 1.7


## Every site a field could have, all along it.
static func of_field(field: Dictionary, stalls: Array, game: Node3D) -> Array:
	var b: Array = field.box
	var out: Array = []
	var kinds: Array = KINDS.get(field.what, KINDS.walk)
	if "stall" in kinds:
		for m: Dictionary in stalls:
			if m.at.x < b[0] - 2.0 or m.at.x > b[2] + 2.0 or m.at.z < b[1] - 3.0 or m.at.z > b[3] + 3.0: continue
			_keep(out, make("stall", m.at, m.yaw), game)
	var along_x: bool = b[2] - b[0] > b[3] - b[1]
	var from: float = b[0] if along_x else b[1]
	var long: float = (b[2] - b[0]) if along_x else (b[3] - b[1])
	var wide: float = (b[3] - b[1]) if along_x else (b[2] - b[0])
	var rest: Array = kinds.filter(func(k: String) -> bool: return k != "stall")
	var n := maxi(1, roundi(long / 9.0))
	# A square is filled by rows, a street by one.
	var rows := maxi(1, roundi(wide / 11.0))
	for i in n:
		for j in rows:
			var u := from + long * (i + 0.5) / n
			var side := wide * ((j + 0.5) / rows - 0.5 + (0.22 if i % 2 else -0.22) / rows)
			var v: float = ((b[1] + b[3]) if along_x else (b[0] + b[2])) * 0.5 + side
			var at := Vector3(u, 0, v) if along_x else Vector3(v, 0, u)
			at.y = -game.over(at)
			# Everyone in the middle, along the street.
			var yaw := (PI * 0.5 if along_x else 0.0) + (PI if i % 2 else 0.0)
			_keep(out, make(rest[(i + j) % rest.size()], at, yaw), game)
	return out


static func _keep(list: Array, site: Dictionary, game: Node3D) -> void:
	site.slots = site.slots.filter(func(s: Dictionary) -> bool:
		var on: Vector3 = game.ways.nearest(s.at)
		if Vector2(on.x - s.at.x, on.z - s.at.z).length() > 0.5 or game.over(on) > 1.6: return false
		s.at = on
		return true)
	if site.slots.size() >= 3: list.append(site)


## `yaw` is the way the first one there looks.
static func make(kind: String, at: Vector3, yaw: float) -> Dictionary:
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(-ahead.z, 0, ahead.x)
	var slots: Array = []
	var add := func(where: Vector3, look: Vector3, pose := "") -> void: slots.append({"at": where, "look": look, "pose": pose if pose else POSE[kind]})
	match kind:
		"stall":
			for i in 5: add.call(at + side * [0.0, -0.95, 0.95, -0.5, 0.5][i] - ahead * (0.0 if i < 3 else 1.05), at + ahead * 2.0)
		"queue":
			for i in 6: add.call(at - ahead * (i * 0.95 - 2.4) + side * (0.12 if i % 2 else -0.12), at + ahead * 6.0)
		"pray":
			for i in 6: add.call(at + side * ((i % 3 - 1) * 1.25) - ahead * (int(i / 3.0) * 1.5), at + ahead * 8.0)
		"teller":
			add.call(at + ahead * 1.6, at - ahead * 2.0, "talk")
			for i in 5: add.call(at + ahead * 1.6 - ahead.rotated(Vector3.UP, (i - 2) * 0.62) * (1.9 if i % 2 else 2.5), at + ahead * 1.6)
		_:
			var n := 4 if kind == "load" else 5
			for i in n:
				var out := ahead.rotated(Vector3.UP, TAU * i / n)
				add.call(at + out * (1.15 if kind == "load" else 0.95), at, "talk" if kind == "talk" and i == 0 else "")
	return {"kind": kind, "at": at, "yaw": yaw, "slots": slots}
