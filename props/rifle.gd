extends Node3D
## The rifle. "Sniper Rifle" by awakov_dawid, CC BY 4.0 (docs/SOURCES_nature.md).
##   var r := Rifle.create()       the whole of it; muzzle to -Z, metres
##   r.cycle(t); r.reload(t)       0 to 1 through the bolt and the magazine
##   r.point("muzzle")             a Marker3D: grip, support, muzzle, eye,
##                                 shell_port, shoulder
##   Rifle.low()                   4,200 triangles, for the back and far off
##   Rifle.spent()                 an empty .300 case, standing on its base

const Moves := preload("res://addons/anka_world/weapons/moves.gd")
const Props := preload("res://props/props.gd")
const FOLDER := "res://art/rifle/"
const POINTS := {"grip": "Grip", "support": "Fore", "muzzle": "SuppressedMuzzle", "eye": "Eye", "shell_port": "Ejection", "shoulder": "Shoulder"}
## As the engine's own pictures of this model have it.
const SHEET := {"lift": 50.0, "draw": 0.1, "drop": 0.2, "pull": 12.0}

var model: Node3D
var moves: Moves
var _bolt := 0.0
var _magazine := 0.0

static func create() -> Node3D:
	var made: Node3D = load("res://props/rifle.gd").new()
	made.name = "rifle"
	made._build()
	return made

func _build() -> void:
	model = (load(FOLDER + "chassis_rifle.gltf") as PackedScene).instantiate()
	add_child(model)
	bipod(false)
	for name: String in POINTS:
		var from := model.find_child(POINTS[name], true, false) as Node3D
		var mark := Marker3D.new()
		mark.name = name
		mark.position = from.position
		add_child(mark)
	moves = Moves.new(model, SHEET)

func point(name: String) -> Marker3D:
	return get_node(name) as Marker3D

func bipod(shown: bool) -> void:
	(model.find_child("Bipod", true, false) as Node3D).visible = shown

func cycle(t: float) -> void:
	_bolt = clampf(t, 0.0, 1.0)
	_pose()

func reload(t: float) -> void:
	_magazine = clampf(t, 0.0, 1.0)
	_pose()

## How far the bolt or the magazine is from its place, for the hand on it.
func shift(part: String) -> Vector3:
	return moves.shift(part)

func _pose() -> void:
	if _bolt > 0.0: moves.pose("bolt", _bolt)
	elif _magazine > 0.0: moves.pose("reload", _magazine)
	else: moves.pose("", 0.0)

static func low() -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = "rifle_low"
	made.mesh = load(FOLDER + "rifle_low.res")
	made.material_override = Props.scanned(FOLDER + "rifle_low")
	return made

static func spent() -> MeshInstance3D:
	return Props.make("case_300") as MeshInstance3D
