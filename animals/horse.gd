extends Node3D
## A horse, mule or ox. Feet at the origin, facing -Z, metres.
## STAND-IN: boxes with the interface that riding is written against. The body follows.
##
##   const Horse := preload("res://animals/horse.gd")
##   var h := Horse.create("pony", 7)        pony courier war mule ox
##   h.move(velocity, turn)                  every frame, world space, metres and radians a second
##   h.act("rear") -> seconds                rear kick shy graze drink whinny fall mount_dip
##   h.pose("graze")                         stand graze rest tied down, held until another
##   h.look_at_point(point or null)
##   h.saddle() -> Transform3D               the rider's pelvis in the world, -Z ahead
##   h.stirrup(side), h.rein(side), h.mouth()   side -1 left, 1 right (or "L", "R")
##   h.tack(on), h.detail(level), h.size     size has length, height, width

signal act_done(name: String)

const Self := preload("res://animals/horse.gd")
# Withers height. Pony: Guizhou and Yunnan ponies stand 1.1 to 1.25 m.
const KINDS := {"pony": 1.25, "courier": 1.42, "war": 1.50, "mule": 1.35, "ox": 1.32}
const ACTS := {"rear": 2.2, "kick": 1.1, "shy": 0.9, "graze": 4.0, "drink": 4.0, "whinny": 1.8, "fall": 1.6, "mount_dip": 0.9}
const POSES := ["stand", "graze", "rest", "tied", "down"]
const GAITS := ["stand", "walk", "trot", "canter", "gallop"]

var kind := "pony"
var seed := 0
var size := {}
var gait := "stand"
var _tall := 1.25
var _body: Node3D
var _legs: Array[Node3D] = []
var _tack: Node3D
var _phase := 0.0
var _speed := 0.0
var _act := ""
var _left := 0.0
var _held := "stand"


static func create(of: String, number: int) -> Node3D:
	var h := Self.new()
	h.kind = of if KINDS.has(of) else "pony"
	h.seed = number
	h._build()
	return h


func _build() -> void:
	_tall = KINDS[kind]
	size = {"length": _tall * 1.55, "height": _tall * 0.97, "width": _tall * 0.36}
	_body = Node3D.new()
	add_child(_body)
	var hair := StandardMaterial3D.new()
	hair.albedo_color = Color(0.22, 0.11, 0.05)
	_box(_body, Vector3(0.32, 0.38, 1.02), Vector3(0, 0.78, 0.0), hair)
	_box(_body, Vector3(0.16, 0.62, 0.26), Vector3(0, 1.12, -0.62), hair).rotation.x = -0.75
	_box(_body, Vector3(0.15, 0.20, 0.46), Vector3(0, 1.28, -0.98), hair).rotation.x = -0.75
	_box(_body, Vector3(0.08, 0.55, 0.08), Vector3(0, 0.70, 0.56), hair)
	_tack = Node3D.new()
	_body.add_child(_tack)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.09, 0.05, 0.03)
	_box(_tack, Vector3(0.35, 0.06, 0.42), Vector3(0, 0.98, -0.08), leather)
	for z in [-0.38, 0.40]:
		for x in [-0.11, 0.11]:
			var leg := Node3D.new()
			leg.position = Vector3(x, 0.62, z) * _tall
			add_child(leg)
			_box(leg, Vector3(0.09, 0.62, 0.10), Vector3(0, -0.31, 0), hair)
			_legs.append(leg)


func _box(to: Node3D, of: Vector3, at: Vector3, skin: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = of * _tall
	m.mesh = b
	m.position = at * _tall
	m.material_override = skin
	to.add_child(m)
	return m


func move(velocity: Vector3, _turn := 0.0) -> void:
	_speed = Vector2(velocity.x, velocity.z).length()
	gait = "stand" if _speed < 0.1 else "walk" if _speed < 2.3 else "trot" if _speed < 5.2 else "canter" if _speed < 9.0 else "gallop"


func act(name: String) -> float:
	if not ACTS.has(name): return 0.0
	_act = name
	_left = ACTS[name]
	return _left


func pose(name: String) -> void:
	_held = name if name in POSES else "stand"


func look_at_point(_point: Variant) -> void: pass
func detail(_level: int) -> void: pass
func tack(on: bool) -> void: _tack.visible = on


func saddle() -> Transform3D: return _of(Vector3(0, 1.06, -0.08))
func stirrup(side: Variant) -> Vector3: return _of(Vector3(0.24 * _side(side), 0.52, -0.14)).origin
func rein(side: Variant) -> Vector3: return _of(Vector3(0.07 * _side(side), 1.16, -0.34)).origin
func mouth() -> Vector3: return _of(Vector3(0, 1.14, -1.14)).origin
func _side(s: Variant) -> float: return (-1.0 if s == "L" else 1.0) if s is String else signf(float(s))


func _of(at: Vector3) -> Transform3D:
	var here := global_transform if is_inside_tree() else transform
	return here * _body.transform * Transform3D(Basis.IDENTITY, at * _tall)


func _process(dt: float) -> void:
	var beat: float = {"stand": 0.0, "walk": 1.0, "trot": 1.4, "canter": 1.7, "gallop": 2.2}[gait]
	_phase = fposmod(_phase + beat * dt, 1.0)
	var up := 0.0
	var pitch := 0.0
	if _act != "":
		_left -= dt
		var k := sin(PI * clampf(_left / ACTS[_act], 0.0, 1.0))
		if _act == "rear": pitch = 0.7 * k; up = 0.3 * k
		elif _act == "kick": pitch = -0.35 * k; up = 0.12 * k
		elif _act == "mount_dip": up = -0.03 * k
		if _left <= 0.0:
			var was := _act
			_act = ""
			if was == "fall": _held = "down"
			act_done.emit(was)
	if _held == "down" or _act == "fall": up = -0.5 * _tall
	up += 0.03 * sin(TAU * _phase * 2.0) * minf(_speed, 4.0) / 4.0
	_body.position = Vector3(0, up, 0)
	_body.rotation.x = pitch
	for i in 4: _legs[i].rotation.x = 0.45 * minf(1.0, _speed / 3.0) * sin(TAU * (_phase + [0.0, 0.5, 0.5, 0.0][i]))
