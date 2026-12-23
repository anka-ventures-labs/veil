extends Node3D
## One person of the city. Feet at the origin, facing -Z.
##
##   const Person := preload("res://people/person.gd")
##   var p := Person.create("guard", 7)
##   p.move(velocity, crouched)      every frame, world space, metres a second
##   p.act("thrust") -> seconds      plays once, then the held pose returns
##   p.pose("talk")                  held until another pose
##   p.look_at_point(point or null)
##   p.fall(push)                    dies away from what hit them
##   p.limp(true)                    hangs loose, for being carried
##   p.detail(0 near, 1, 2 far)
##   p.head() -> Vector3             middle of the head, world space
##
## Extras: p.wear("monk") changes clothes, p.hold("spear") puts a prop in the
## hands, p.grip("R") is a node that follows a hand.
##
## ROUGH VERSION: jointed blocks. The interface is final, the inside is not.

const ROLES := ["player", "guard", "guard_captain", "imperial", "monk", "merchant", "trader",
	"servant", "farmer", "townsman", "townswoman", "elder",
	"noble_0", "noble_1", "noble_2", "noble_3", "noble_4", "noble_5"]
const POSES := ["idle", "guard", "talk", "listen", "sit", "kneel", "sweep", "carry_pole", "carry_basket",
	"carry_body", "carried", "aim", "ready", "work", "ladder", "search", "look_around"]
## Seconds each one-shot lasts.
const ACTS := {"thrust": 1.1, "shoot": 0.9, "draw": 0.8, "cut": 0.9, "point": 1.6, "shout": 1.6,
	"look_around": 3.0, "grab": 2.2, "grabbed": 2.2, "mantle": 1.3, "door": 1.2, "pickup": 1.4,
	"search": 2.8, "throw": 1.0, "bow": 1.8, "startle": 0.7, "sit_down": 1.5, "stand_up": 1.4, "hit": 0.6}

signal act_done(name: String)

var role := "townsman"
var seed := 0
var outfit := "townsman"
var dead := false
var height := 1.7

var _body := Node3D.new()
var _bones := {}
var _held := "idle"
var _act := ""
var _act_t := 0.0
var _speed := 0.0
var _crouch := 0.0
var _phase := 0.0
var _time := 0.0
var _look = null
var _fall := -1.0
var _push := Vector3.ZERO
var _limp := false
var _level := 0


static func create(role_: String, seed_: int) -> Node3D:
	var p := new()
	p.role = role_ if role_ in ROLES else "townsman"
	p.outfit = p.role
	p.seed = seed_
	p._build()
	return p


func move(velocity: Vector3, crouched := false) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z)
	_speed = flat.length()
	_crouch = move_toward(_crouch, 1.0 if crouched else 0.0, 0.08)


func act(name_: String) -> float:
	if dead or not ACTS.has(name_): return 0.0
	_act = name_
	_act_t = 0.0
	return ACTS[name_]


func pose(name_: String) -> void:
	if name_ in POSES: _held = name_


func look_at_point(point) -> void:
	_look = point


func fall(push: Vector3) -> void:
	if dead: return
	dead = true
	_push = push
	_fall = 0.0


func limp(on := true) -> void:
	dead = true
	_limp = on
	_fall = 1.0 if not on else -1.0


func detail(level: int) -> void:
	_level = clampi(level, 0, 2)


func head() -> Vector3:
	return _bones.head.global_position + _bones.head.global_basis.y * 0.12


func grip(side: String) -> Node3D:
	return _bones["hand_" + side]


func wear(outfit_: String) -> void:
	outfit = outfit_
	for c in _body.get_children(): c.free()
	_bones.clear()
	_shape()


func hold(_prop: String) -> void:
	pass


func _build() -> void:
	name = "%s_%d" % [role, seed]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([role, seed])
	height = rng.randf_range(1.58, 1.74)
	add_child(_body)
	_shape()


func _shape() -> void:
	var k := height / 1.7
	var tint := Color.from_hsv(fposmod(hash([seed, outfit]) * 0.137, 1.0), 0.25, 0.35)
	var skin := Color("b98a68")
	var hips := _bone("hips", _body, Vector3(0, 0.92 * k, 0))
	_part(hips, Vector3(0, -0.12, 0), 0.19, 0.62, tint)
	var chest := _bone("chest", hips, Vector3(0, 0.16, 0))
	_part(chest, Vector3(0, 0.16, 0), 0.18, 0.5, tint)
	var neck := _bone("head", chest, Vector3(0, 0.46 * k, 0))
	_part(neck, Vector3(0, 0.12, 0), 0.095, 0.25, skin)
	_part(neck, Vector3(0, 0.21, 0.01), 0.1, 0.2, Color("1a1613"))
	for s in [["L", -1.0], ["R", 1.0]]:
		var arm := _bone("arm_" + s[0], chest, Vector3(0.2 * s[1], 0.33 * k, 0))
		_part(arm, Vector3(0, -0.14, 0), 0.06, 0.34, tint)
		var fore := _bone("fore_" + s[0], arm, Vector3(0, -0.28 * k, 0))
		_part(fore, Vector3(0, -0.12, 0), 0.055, 0.3, tint)
		var hand := _bone("hand_" + s[0], fore, Vector3(0, -0.27 * k, 0))
		_part(hand, Vector3(0, -0.06, 0), 0.035, 0.17, skin)
		var thigh := _bone("thigh_" + s[0], hips, Vector3(0.1 * s[1], -0.04, 0))
		_part(thigh, Vector3(0, -0.2, 0), 0.08, 0.5, tint)
		var shin := _bone("shin_" + s[0], thigh, Vector3(0, -0.42 * k, 0))
		_part(shin, Vector3(0, -0.2, 0), 0.06, 0.48, tint.darkened(0.4))
		var foot := _bone("foot_" + s[0], shin, Vector3(0, -0.41 * k, 0))
		_part(foot, Vector3(0, -0.01, -0.06), 0.045, 0.24, Color("1b1917"), true)


func _bone(id: String, parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	_bones[id] = n
	return n


func _part(parent: Node3D, at: Vector3, radius: float, tall: float, color: Color, flat := false) -> void:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = maxf(tall, radius * 2.0)
	c.radial_segments = 12
	c.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	c.material = mat
	m.mesh = c
	m.position = at
	if flat: m.rotation.x = PI * 0.5
	parent.add_child(m)


func _process(delta: float) -> void:
	_time += delta
	if _act != "":
		_act_t += delta
		if _act_t >= ACTS[_act]:
			var done := _act
			_act = ""
			act_done.emit(done)
	_animate(delta)


func _animate(delta: float) -> void:
	var gait := clampf(_speed / 1.4, 0.0, 1.0)
	_phase = fmod(_phase + delta * _speed / maxf(lerpf(1.3, 2.4, clampf((_speed - 1.5) / 3.0, 0, 1)), 0.1), 1.0)
	var swing := sin(_phase * TAU) * gait * lerpf(0.45, 0.8, clampf((_speed - 1.5) / 3.0, 0, 1))
	var drop := _crouch * 0.3
	var bend := _crouch * 0.9
	var sit: bool = _held == "sit" and _act == ""
	if _held == "kneel" or _held == "sit":
		drop = 0.42
	_body.position.y = -drop if _fall < 0.0 else 0.0
	for s in [["L", 1.0], ["R", -1.0]]:
		var th: Node3D = _bones["thigh_" + s[0]]
		var sh: Node3D = _bones["shin_" + s[0]]
		th.rotation.x = swing * s[1] + bend + (1.5 if sit else 0.0)
		sh.rotation.x = -maxf(0.0, -cos(_phase * TAU) * s[1]) * gait * 0.9 - bend * 1.7 - (1.5 if sit else 0.0)
		if _held == "kneel": sh.rotation.x = -1.6
		_bones["arm_" + s[0]].rotation = Vector3(-swing * s[1] * 0.7, 0, -s[1] * 0.08)
		_bones["fore_" + s[0]].rotation.x = 0.15 + gait * 0.2
	_bones.chest.rotation.x = -_crouch * 0.45 + sin(_time * 1.7 + seed) * 0.01
	if _held == "aim" or _held == "ready" or _held == "guard" or _held == "talk":
		var up := {"aim": 1.45, "ready": 0.7, "guard": 0.5, "talk": 0.4 + 0.3 * sin(_time * 2.1)}[_held] as float
		_bones.arm_R.rotation.x = up
		if _held != "guard": _bones.arm_L.rotation.x = up
	if _act != "": _bones.arm_R.rotation.x = sin(_act_t / ACTS[_act] * PI) * 1.6
	if _look != null and not dead and is_inside_tree():
		var to: Vector3 = _bones.chest.global_transform.affine_inverse() * (_look as Vector3) - _bones.head.position
		_bones.head.rotation = Vector3(clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6), clampf(atan2(-to.x, -to.z), -1.2, 1.2), 0)
	if _fall >= 0.0:
		_fall = minf(_fall + delta / 0.8, 1.0)
		var away := global_basis.inverse() * _push if is_inside_tree() else _push
		var back := away.z > 0.0
		_body.rotation.x = (1.0 if back else -1.0) * PI * 0.5 * _fall * _fall
		_body.position.y = 0.15 * _fall
	elif _limp:
		_body.rotation.x = -PI * 0.5
