extends RefCounted
## Places that mean something, by kind. What the world lists itself comes
## first; the rest is read from the plan's props and buildings.

const FROM_PROPS := {"war_drum": "drum", "incense_burner": "pray", "notice_board": "notice", "wooden_barrel": "barrel", "barrel_wine": "barrel", "barrel_old": "barrel", "vat_lidded": "barrel"}
const FROM_BUILDINGS := {"stall_a": "stall", "stall_b": "stall", "stall_c": "stall", "well": "well", "lookout": "ladder"}
## How far in front of the thing one stands.
const BEFORE := {"drum": 0.0, "pray": 1.4, "notice": 0.8, "stall": 1.7, "well": 0.0, "barrel": 0.0, "ladder": 3.55}

var _all := {}
var _made := {}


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
