extends Node3D
## A horse, mule or ox. Feet at the origin, facing -Z, metres.
##
##   const Horse := preload("res://animals/horse.gd")
##   var h := Horse.create("pony", 7)        pony courier war mule ox
##   h.move(velocity, turn)                  every frame, world space, metres and radians a second
##   h.act("rear") -> seconds                rear kick shy graze drink whinny fall mount_dip
##   h.pose("graze")                         stand graze rest tied down, held until another
##   h.look_at_point(point or null)
##   h.saddle() -> Transform3D               the rider's pelvis in the world, -Z ahead
##   h.stirrup(side), h.rein(side), h.mouth()   side -1 left, 1 right (or "L", "R")
##   h.tack(on), h.detail(level), h.size     size: length, height (of the back), width, withers, saddle
##   h.wear("grey")                          another coat, see coats.gd
##
## There are no recorded clips. Every hoof that comes down is pinned to the place
## where it landed until its turn to leave comes, so feet cannot slide whatever the
## speed; the legs are then solved between hoof and trunk the way a horse's bend: the
## knee locks straight while it carries, and stifle and hock fold and open together.
## The trunk's rise, pitch and roll, the neck and the back go by the same stride.
## stride.gd holds the measured part, coats.gd the colours, make/ how the body was made.

signal act_done(name: String)
## A hoof came down: which (0 right fore, 1 left fore, 2 right hind, 3 left hind), where, how hard (0 to 1).
signal hoof(foot: int, at: Vector3, hard: float)

const Self := preload("res://animals/horse.gd")
const Stride := preload("res://animals/stride.gd")
const Coats := preload("res://animals/coats.gd")
const KINDS := ["pony", "courier", "war", "mule", "ox"]
const ACTS := {"rear": 2.4, "kick": 1.15, "shy": 1.0, "graze": 4.0, "drink": 4.0, "whinny": 1.9, "fall": 1.7, "mount_dip": 0.9}
const POSES := ["stand", "graze", "rest", "tied", "down"]
const GAITS := ["stand", "walk", "trot", "canter", "gallop"]
## Frames between two updates by level, and when nobody can see it.
const EVERY := [1, 2, 4]
const UNSEEN := 10
const FEET := ["FR", "FL", "HR", "HL"]
## The body above the legs is these numbers, each eased towards what gait, pose
## and act ask for. Angles in radians, more than 0: nose up, neck up, leg ahead.
enum { UP, AHEAD, ASIDE, PITCH, YAW, ROLL, PELVIS, CHEST, NECK1, NECK2, NECK3, HEAD, NOD_YAW, EAR, JAW, LID, TAIL, BEND, COUNT }

var kind := "pony"
var seed := 0
var size := {}
var gait := "stand"
var coat := ""

static var _stock := {}

var _me: Dictionary
var _tall := 1.25
var _bones: Skeleton3D
var _meshes := {}
var _seen := VisibleOnScreenNotifier3D.new()
var _id := {}
var _rest := PackedVector3Array()
var _legs: Array[Leg] = []
var _reach := 0.0
var _stoop := 0.0
var _rng := RandomNumberGenerator.new()

var _level := 0
var _owed := 0.0
var _count := 0
var _time := 0.0
var _velocity := Vector3.ZERO
var _turn := 0.0
var _speed := 0.0
var _going := 0.0
var _phase := 0.0
var _off := PackedFloat32Array([0.75, 0.25, 0.5, 0.0])
var _share := 0.65
var _lift := Vector2(0.08, 0.06)
var _fold := Vector2(38, 24)
var _sink := 7.0
## 1: the right side leads, -1: the left.
var _lead := 1
var _now := PackedFloat32Array()
var _want := PackedFloat32Array()
var _beat := PackedFloat32Array()
var _act := ""
var _act_time := 0.0
var _held := "stand"
var _fallen := false
var _side := 1.0
var _look: Variant = null
var _gaze := Vector2.ZERO
var _tail := PackedVector2Array()
var _tail_v := PackedVector2Array()
var _was_velocity := Vector3.ZERO
var _was_yaw := 0.0
var _here := Transform3D.IDENTITY
var _blink := 0.0
var _next_blink := 2.0
var _glance := Vector2.ZERO
var _next_glance := 1.0
## The trunk, the chest and the croup in his own space, and back into them.
var _trunk := Transform3D.IDENTITY
var _front := Transform3D.IDENTITY
var _back := Transform3D.IDENTITY
var _into_front := Transform3D.IDENTITY
var _into_back := Transform3D.IDENTITY
var _out := Transform3D.IDENTITY
var _lean_front := 0.0
var _lean_back := 0.0
var _body := 0
var _chest := 0
var _croup := 0
var _slope := 0.0
var _raised := 0.0
var _spine := PackedInt32Array()
var _tails := PackedInt32Array()


## One leg: what it is made of, in the plane it walks in (x ahead, y up), and where it is.
class Leg:
	var fore := true
	var ids := PackedInt32Array()
	var trunk := 0                 # the bone it hangs from
	var root := Vector3.ZERO       # its first joint, from that bone
	var part := PackedVector2Array()
	var sole := Vector3.ZERO
	var coffin := Vector2.ZERO     # from the middle of the sole: the coffin joint,
	var toe := Vector2.ZERO        # and the point of the toe
	var aside := 0.0
	var stand := Vector3.ZERO      # where it stands when nothing moves
	var middle := Vector3.ZERO     # what it swings about at a gait
	var hang := Vector2.ZERO       # fore: from the first joint to the fetlock, at rest
	var far := PackedFloat32Array() # hind: how long the leg is for every bend of the stifle,
	var way := PackedFloat32Array() # and on what line
	var down := true
	var began := false
	var early := false
	var felt := false
	var u := 0.0
	var last := 0.0
	var height := 0.0
	var goal := 0.0
	var floor := 0.0               # how high it stands, from the origin
	var free := 0.0
	var from := Vector3.ZERO
	var at := Vector3.ZERO


static func create(of: String, number: int, coat_ := "") -> Node3D:
	var h := Self.new()
	h.kind = of if of in KINDS else "pony"
	h.seed = number
	h.coat = coat_
	h._build()
	return h


# ---------------------------------------------------------------- asked from outside

func move(velocity: Vector3, turn := 0.0) -> void:
	_velocity = velocity
	_turn = turn


func act(name_: String) -> float:
	if not ACTS.has(name_) or _fallen: return 0.0
	if kind == "ox" and name_ in ["rear", "whinny"]: name_ = "shy"
	_act = name_
	_act_time = 0.0
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	if name_ == "fall": _side = 1.0 if _turn <= 0.0 else -1.0
	return ACTS[name_]


func pose(name_: String) -> void:
	if not name_ in POSES: return
	if name_ != _held or name_ != "down": _fallen = _fallen and name_ == "down"
	if _act in ["graze", "drink"]: _act = ""
	_held = name_


func look_at_point(point: Variant) -> void: _look = point


func detail(level: int) -> void:
	level = clampi(level, 0, 2)
	if level == _level: return
	_level = level
	for m: MeshInstance3D in _meshes.values(): m.lod_bias = [1.0, 0.6, 0.35][level]
	if _meshes.has("hair"): _meshes.hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func tack(on: bool) -> void: _meshes.tack.visible = on
func tacked() -> bool: return _meshes.tack.visible


func wear(coat_: String) -> void:
	coat = coat_
	var of := Coats.pick(kind, seed, _tall, coat)
	coat = of.name
	for m: MeshInstance3D in _meshes.values(): Coats.put(m, of, kind, seed, _tall, _me.poll)


func saddle() -> Transform3D:
	var t := _bone("Body")
	return Transform3D(t.basis, t * (_vec(_me.seat) + Vector3(0, 0.10, 0) - _rest[_id.Body]))


func stirrup(side: Variant) -> Vector3: return _bone("Body") * (_sided(_me.stirrup, side) - _rest[_id.Body])
func rein(side: Variant) -> Vector3: return _bone("Chest") * (_sided(_me.rein, side) - _rest[_id.Chest])
func bit(side: Variant) -> Vector3: return _bone("Head") * (_sided(_me.bit, side) - _rest[_id.Head])
func mouth() -> Vector3: return _bone("Head") * (_vec(_me.mouth) - _rest[_id.Head])
## Where a hoof is: the middle of the sole. 0 right fore, 1 left fore, 2 right hind, 3 left hind.
func sole(foot: int) -> Vector3: return _bone(FEET[foot] + "Hoof") * (_legs[foot].sole - _rest[_id[FEET[foot] + "Hoof"]])
func planted(foot: int) -> bool: return _legs[foot].down


func _vec(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])


func _sided(a: Array, side: Variant) -> Vector3:
	var s: float = (-1.0 if side == "L" else 1.0) if side is String else signf(float(side))
	return Vector3(a[0] * s, a[1], a[2])


func _bone(name_: String) -> Transform3D:
	return _world() * _bones.get_bone_global_pose(_id[name_])


func _world() -> Transform3D: return global_transform if is_inside_tree() else transform


# ---------------------------------------------------------------- putting together

static func _shared(of: String) -> Dictionary:
	if _stock.has(of): return _stock[of]
	if not _stock.has("coat"):
		for s in ["coat", "hair", "tack"]:
			var m := ShaderMaterial.new()
			m.shader = load("res://animals/%s.gdshader" % s)
			_stock[s] = m
		_stock.hair.set_shader_parameter("strands", load("res://art/animals/strands.png"))
	var file := FileAccess.open("res://art/animals/%s.json" % of, FileAccess.READ)
	_stock[of] = {"scene": load("res://art/animals/%s.glb" % of), "me": JSON.parse_string(file.get_as_text())}
	return _stock[of]


func _build() -> void:
	name = "%s_%d" % [kind, seed]
	_rng.seed = hash([kind, seed, "life"])
	var of := _shared(kind)
	_me = of.me
	_tall = _me.withers
	var body: Node3D = of.scene.instantiate()
	add_child(body)
	_bones = body.find_children("*", "Skeleton3D")[0]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D"):
		_meshes[String(m.name)] = m
		m.material_override = _stock[{"hide": "coat"}.get(String(m.name), String(m.name))]
		m.custom_aabb = AABB(Vector3(-1.0, -0.2, -1.7) * _tall, Vector3(2.0, 2.4, 3.1) * _tall)
	for i in _bones.get_bone_count():
		_id[_bones.get_bone_name(i)] = i
		_rest.append(_bones.get_bone_global_rest(i).origin)
	_me.poll = _rest[_id.EarL].y
	_body = _id.Body
	_chest = _id.Chest
	_croup = _id.Pelvis
	_spine = [_id.Neck1, _id.Neck2, _id.Neck3, _id.Head]
	_tails = [_id.Tail1, _id.Tail2, _id.Tail3, _id.Tail4, _id.Tail5]
	wear(coat)
	for f in FEET: _legs.append(_leg(f))
	size = {"length": _me.length, "height": _me.back, "width": _me.width, "withers": _tall, "saddle": _me.seat[1] + 0.10, "nose": _me.nose, "rump": _me.rump}
	_now.resize(COUNT)
	_want.resize(COUNT)
	_beat.resize(COUNT)
	_tail.resize(5)
	_tail_v.resize(5)
	_reach = _graze_reach()
	_seen.aabb = AABB(Vector3(-0.7, -0.1, -1.0) * _tall, Vector3(1.4, 1.8, 2.0) * _tall)
	add_child(_seen)
	_time = _rng.randf() * 50.0
	_count = _rng.randi() % 60
	_phase = _rng.randf()
	_next_blink = _rng.randf_range(0.5, 5.0)
	_place(0.001)


## What one leg is made of, in the plane it walks in: x ahead, y up.
func _leg(f: String) -> Leg:
	var fore := f[0] == "F"
	var names := ["Scap", "Hum", "Fore", "Cann", "Past", "Hoof"] if fore else ["Thigh", "Shin", "Shank", "Past", "Hoof"]
	var at := PackedVector3Array()
	var ids := PackedInt32Array()
	for n: String in names:
		ids.append(_id[f + n])
		at.append(_rest[_id[f + n]])
	var part := PackedVector2Array()
	for i in range(1, at.size()):
		var d := at[i] - at[i - 1]
		part.append(Vector2(-d.z, d.y))
	var end := "F" if fore else "H"
	var toe: float = -_me.toe[end]
	var heel: float = -_me.heel[end]
	var mid := (toe + heel) * 0.5
	var joint: Vector3 = at[-1]
	var leg := Leg.new()
	leg.fore = fore
	leg.ids = ids
	leg.trunk = _id["Chest" if fore else "Pelvis"]
	leg.root = at[0] - _rest[leg.trunk]
	leg.part = part
	leg.sole = Vector3(joint.x, 0.0, -mid)
	leg.coffin = Vector2(-joint.z - mid, joint.y)
	leg.toe = Vector2(toe - mid, 0.0)
	leg.aside = joint.x - at[0].x
	# Where it stands when nothing moves. Source horses are built camped out behind.
	leg.stand = leg.sole + (Vector3(0, 0, -0.050) if not fore else Vector3(0, 0, 0.010)) * _tall
	# What it swings about at a gait: under the shoulder, under the hip.
	leg.middle = Vector3(joint.x * (0.90 if fore else 0.86), 0.0, (at[0].z - 0.062 * _tall) if fore else at[0].z + 0.05 * _tall)
	if fore: leg.hang = part[0] + part[1] + part[2] + part[3]
	else:
		# How far hip and fetlock are apart, and on what line, for every bend of the
		# stifle, the hock folding with it.
		var far := PackedFloat32Array()
		var way := PackedFloat32Array()
		for i in 65:
			var q := lerpf(-0.42, 2.1, i / 64.0)
			var v: Vector2 = part[0] + Stride.turned(part[1], -q) + Stride.turned(part[2], -q + q * 0.98)
			far.append(v.length())
			way.append(v.angle())
		leg.far = far
		leg.way = way
	return leg


## How far the neck has to come down until the lips are on the grass: 1 is the
## shape in _neck_down.
func _graze_reach() -> float:
	var best := 1.0
	var low := INF
	for i in 42:
		var k := 0.4 + i * 0.02
		var y := _lips(k) - 0.02 * _tall
		if y < low:
			low = y
			best = k
		if y <= 0.0: break
	# What the neck lacks he gets by sinking between his forelegs.
	_stoop = maxf(low, 0.0) / _tall
	return best


const NECK_DOWN := [-1.06, -0.24, 0.02, 0.62]


func _lips(k: float) -> float:
	var at := Vector2(-_rest[_id.Neck1].z, _rest[_id.Neck1].y)
	var a := -0.10 * k
	var c := Vector2(-_rest[_id.Chest].z, _rest[_id.Chest].y)
	at = c + Stride.turned(at - c, a) - Vector2(0, 0.02 * _tall * k)
	var chain := ["Neck1", "Neck2", "Neck3", "Head"]
	for i in 4:
		a += NECK_DOWN[i] * k
		var next: Vector3 = _rest[_id[chain[i + 1]]] if i < 3 else _vec(_me.mouth)
		var d := next - _rest[_id[chain[i]]]
		at += Stride.turned(Vector2(-d.z, d.y), a)
	return at.y


# ---------------------------------------------------------------- every frame

static var _headless := DisplayServer.get_name() == "headless"

func _process(dt: float) -> void:
	_owed += dt
	_count += 1
	var every: int = UNSEEN if is_inside_tree() and not _seen.is_on_screen() and not _headless else EVERY[_level]
	if _count % every: return
	_place(_owed)
	_owed = 0.0


func _place(dt: float) -> void:
	_time += dt
	_here = _world().orthonormalized()
	_out = _here.affine_inverse()
	if _act != "":
		_act_time += dt
		if _act_time >= ACTS[_act]:
			var was := _act
			_act = ""
			if was == "fall":
				_fallen = true
				_held = "down"
			act_done.emit(was)
	_choose(dt)
	_bodily(dt)
	_level_with(dt)
	_carry(dt)
	for i in 4: _step(i, dt)
	_front = _trunk * Transform3D(Basis(_bones.get_bone_pose_rotation(_chest)), _rest[_chest] - _rest[_body])
	_back = _trunk * Transform3D(Basis(_bones.get_bone_pose_rotation(_croup)), _rest[_croup] - _rest[_body])
	_into_front = _front.affine_inverse()
	_into_back = _back.affine_inverse()
	_lean_front = _front.basis.get_euler(EULER_ORDER_YXZ).x
	_lean_back = _back.basis.get_euler(EULER_ORDER_YXZ).x
	for i in 4: _bend(i)
	_hang(dt)
	_live(dt)


## Which gait, and everything about it eased from the last one.
func _choose(dt: float) -> void:
	var still := _fallen or _held == "down" or _act in ["fall", "rear", "kick"]
	var speed := 0.0 if still else Vector2(_velocity.x, _velocity.z).length()
	_speed = lerpf(_speed, speed, 1.0 - exp(-9.0 * dt)) if _going > 0.0 else speed
	var was := gait
	gait = Stride.gait_for(speed, gait)
	_going = move_toward(_going, 0.0 if gait == "stand" else 1.0, dt * 3.5)
	if gait == "stand":
		return
	if was == "stand": _phase = 0.92 if _rng.randf() < 0.5 else 0.42
	if gait == "canter" and was in ["walk", "trot", "stand"]:
		# He leads with the leg on the inside of the turn. At a trot the two sides are
		# half a stride apart and nothing else, so they can change places unseen.
		var lead := -1 if _turn > 0.05 else 1 if _turn < -0.05 else (_lead if _rng.randf() < 0.5 else -_lead)
		if lead != _lead:
			_lead = lead
			_phase = fposmod(_phase + 0.5, 1.0)
	var ease := 1.0 - exp(-7.0 * dt)
	if was == "stand": ease = 1.0
	var down: Array = Stride.DOWN[gait]
	for i in 4: _off[i] = lerpf(_off[i], down[i], ease)
	_share = lerpf(_share, Stride.down_share(gait, _speed, _tall), ease)
	_lift = _lift.lerp(Vector2(Stride.LIFT[gait][0], Stride.LIFT[gait][1]), ease)
	_fold = _fold.lerp(Vector2(Stride.FOLD[gait][0], Stride.FOLD[gait][1]), ease)
	_sink = lerpf(_sink, Stride.SINK[gait], ease)
	_phase = fposmod(_phase + Stride.rate(_speed, _tall) * dt, 1.0)


## Which of the four numbers of a gait is this leg's: the sides change with the lead.
func _slot(i: int) -> int: return i if _lead > 0 else i ^ 1


func _along(i: int) -> float: return fposmod(_phase - _off[_slot(i)], 1.0)


## On a slope forehand and croup stand at two heights, and the trunk goes by both.
func _level_with(dt: float) -> void:
	var y := [0.0, 0.0]
	for i in 4:
		var leg := _legs[i]
		if leg.down: leg.floor = (_out * leg.at).y
		y[i >> 1] += leg.floor * 0.5
	var k := 1.0 - exp(-7.0 * dt)
	_slope = lerpf(_slope, atan((y[0] - y[1]) / (_legs[2].middle.z - _legs[0].middle.z)), k)
	_raised = lerpf(_raised, clampf((y[0] + y[1]) * 0.5, -0.4 * _tall, 0.4 * _tall), k)


## What pose, act and gait ask of the body; _now is what it does.
func _bodily(dt: float) -> void:
	var w := _want
	w.fill(0.0)
	var b := _beat
	b.fill(0.0)
	var g := _going * smoothstep(0.0, 1.2, _speed)
	var p := TAU * _phase
	var s := float(_lead)
	var H := _tall / 1.6
	var quick := 6.0
	# --- standing about
	if gait == "stand":
		var breath := sin(_time * 1.5)
		b[UP] += 0.0025 * breath
		b[NECK1] += 0.012 * breath + 0.02 * sin(_time * 0.31 + seed)
		match _held if _act != "fall" else "":
			"graze": _neck_down(1.0, true)
			"rest":
				w[NECK1] = -0.24
				w[NECK2] = -0.10
				w[HEAD] = -0.12
				w[ROLL] = 0.028 * _rest_side()
				w[PELVIS] = -0.03
				w[ASIDE] = 0.02 * _rest_side() * _tall
				w[EAR] = -0.35
				w[LID] = 0.55
			"tied":
				w[NECK1] = -0.05
				w[EAR] = 0.25 * sin(_time * 0.7 + seed)
				w[NOD_YAW] = 0.25 * sin(_time * 0.23 + seed * 1.7)
			"down":
				if _fallen: _lying(1.0)
				else:
					# On the breastbone with the legs folded under, as they lie awake.
					w[UP] = -(_rest[_id.Body].y - (0.300 if kind != "ox" else 0.385) * _tall)
					w[ROLL] = 0.13 * _side
					w[NECK1] = 0.10
					w[NECK2] = 0.12
					w[HEAD] = -0.20
					w[TAIL] = 0.62
					quick = 2.6
	# --- going
	match gait:
		"walk":
			var c := cos(2.0 * p - 2.0 * TAU * 0.31)
			var f := cos(2.0 * p - 2.0 * TAU * 0.06)
			_heave((0.022 * f + 0.008 * c) * H * g, 0.030 * H * c * g)
			b[NECK1] += (0.055 * f - 0.02) * g
			b[HEAD] -= 0.025 * f * g
			b[ROLL] += 0.028 * sin(p - 0.9) * s * g
			b[BEND] += 0.030 * sin(p + 0.6) * s * g
			b[ASIDE] += 0.014 * H * sin(p - 0.9) * s * g
			w[NECK1] -= 0.10
			w[UP] = -0.008 * _tall
			w[HEAD] -= 0.02
		"trot":
			var c := cos(2.0 * p - 2.0 * TAU * _share * 0.5)
			_heave(-0.034 * H * c * g, -0.030 * H * c * g)
			b[NECK1] += 0.020 * c * g
			b[ROLL] += 0.012 * sin(p) * s * g
			b[PELVIS] += 0.03 * sin(2.0 * p) * g
			w[NECK1] = 0.02
			w[UP] = -0.022 * _tall
		"canter":
			_heave(0.058 * H * cos(p - TAU * 0.13) * g, 0.046 * H * cos(p - TAU * 0.76) * g)
			b[PELVIS] += 0.095 * cos(p - TAU * 0.93) * g
			b[CHEST] += -0.030 * cos(p - TAU * 0.93) * g
			b[NECK1] += (0.075 * cos(p - TAU * 0.10)) * g
			b[NECK2] += (0.025 * cos(p - TAU * 0.14)) * g
			b[HEAD] += -0.055 * cos(p - TAU * 0.10) * g
			b[YAW] += -0.03 * s * g
			w[NECK1] = -0.05
			w[UP] = -0.034 * _tall
		"gallop":
			_heave(0.036 * H * cos(p - TAU * 0.16) * g, 0.050 * H * cos(p - TAU * 0.78) * g)
			b[PELVIS] += (0.17 * cos(p - TAU * 0.95) + 0.02) * g
			b[CHEST] += -0.055 * cos(p - TAU * 0.95) * g
			b[NECK1] += 0.090 * cos(p - TAU * 0.10) * g
			b[NECK2] += 0.040 * cos(p - TAU * 0.14) * g
			b[HEAD] += -0.055 * cos(p - TAU * 0.12) * g
			b[YAW] += -0.025 * s * g
			w[NECK1] = -0.30
			w[NECK2] = -0.10
			w[HEAD] = 0.26
			w[UP] = -0.052 * _tall
			w[EAR] = -0.45
	if gait in ["trot", "canter", "gallop"]: w[TAIL] = clampf(_speed * 0.05, 0.0, 0.62)
	# Into the turn: the neck first, the back after it, and the whole horse leans.
	var turn := clampf(_turn, -2.5, 2.5)
	w[NOD_YAW] += clampf(turn * 0.30, -0.62, 0.62)
	w[BEND] += clampf(turn * 0.10, -0.20, 0.20)
	var lean := clampf(atan(_speed * turn / 9.8) * 0.70, -0.32, 0.32)
	w[ROLL] += lean
	w[UP] -= absf(lean) * 0.10 * _tall
	if _act != "": quick = _acting(quick)
	var k := 1.0 - exp(-quick * dt)
	for i in COUNT: _now[i] = lerpf(_now[i], w[i], k)


## Lifts withers and croup, each by its own metres.
func _heave(withers: float, croup: float) -> void:
	_beat[UP] += (withers + croup) * 0.5
	_beat[PITCH] += (withers - croup) / (0.62 * _tall)


func _rest_side() -> float: return 1.0 if posmod(seed + int(_time / 47.0), 2) == 0 else -1.0


func _neck_down(k: float, crop: bool) -> void:
	_want[UP] = -_stoop * _tall * 0.55 * k
	_want[PITCH] = -_stoop * 0.95 * k
	k *= _reach
	_want[CHEST] = -0.10 * k
	_want[UP] -= 0.02 * _tall * k
	_want[NECK1] = NECK_DOWN[0] * k
	_want[NECK2] = NECK_DOWN[1] * k
	_want[NECK3] = NECK_DOWN[2] * k
	_want[HEAD] = NECK_DOWN[3] * k
	_want[EAR] = 0.15
	if crop:
		# Tears at the grass, chews, and moves on to the next tuft.
		_beat[JAW] += 0.05 * maxf(0.0, sin(_time * 6.6))
		_beat[HEAD] += 0.030 * maxf(0.0, sin(_time * 3.3)) * smoothstep(0.1, 0.5, sin(_time * 0.8))
		_want[NOD_YAW] = 0.16 * sin(_time * 0.37 + seed) + 0.06 * sin(_time * 1.1)


func _lying(k: float) -> void:
	_want[ROLL] = 1.50 * _side * k
	_want[UP] = -(_rest[_id.Body].y - 0.200 * _tall) * k
	_want[ASIDE] = 0.30 * _tall * _side * k
	_want[NECK1] = -0.42 * k
	_want[NECK2] = -0.16 * k
	_want[HEAD] = 0.10 * k
	_want[LID] = 0.9 * k
	_want[JAW] = 0.06 * k
	# The head is thinner than the trunk and sinks to the ground.
	_want[NOD_YAW] = 0.24 * _side * k
	_want[EAR] = -0.4 * k


## The act of the moment on top of all that. Returns how quickly the body follows.
func _acting(quick: float) -> float:
	var w := _want
	var t := _act_time
	var long: float = ACTS[_act]
	var k := t / long
	match _act:
		"rear":
			var up := smoothstep(0.10, 0.36, k) * smoothstep(0.98, 0.70, k)
			w[PITCH] = 0.92 * up
			w[UP] = 0.225 * _tall * up - 0.05 * _tall * smoothstep(0.0, 0.10, k) * smoothstep(0.22, 0.10, k)
			w[AHEAD] = -0.10 * _tall * up
			w[NECK1] = -0.20 * up + 0.20 * smoothstep(0.0, 0.10, k) * (1.0 - up)
			w[NECK2] = -0.12 * up
			w[HEAD] = -0.25 * up
			w[PELVIS] = 0.10 * up
			w[EAR] = -0.9
			w[JAW] = 0.20 * up
			_beat[PITCH] += 0.035 * sin(t * 9.0) * up
			return 11.0
		"kick":
			var gather := smoothstep(0.0, 0.20, k) * smoothstep(0.42, 0.24, k)
			var out := smoothstep(0.20, 0.42, k) * smoothstep(0.92, 0.56, k)
			w[PITCH] = -0.34 * out - 0.06 * gather
			w[UP] = 0.055 * _tall * out - 0.03 * _tall * gather
			w[PELVIS] = 0.20 * gather - 0.10 * out
			w[NECK1] = -0.55 * out - 0.15 * gather
			w[NECK2] = -0.15 * out
			w[HEAD] = 0.15 * out
			w[EAR] = -1.0
			w[TAIL] = 0.5 * out
			return 16.0
		"shy":
			var jump := smoothstep(0.0, 0.14, k) * smoothstep(1.0, 0.45, k)
			w[ROLL] += 0.13 * _side * jump
			w[UP] -= 0.045 * _tall * jump
			w[AHEAD] -= 0.05 * _tall * jump
			w[NECK1] = 0.42 * jump
			w[NECK2] = 0.10 * jump
			w[HEAD] = -0.10 * jump
			w[NOD_YAW] = -0.35 * _side * jump
			w[BEND] = 0.14 * _side * jump
			w[EAR] = 0.7
			w[TAIL] = 0.35 * jump
			return 15.0
		"graze", "drink":
			var low := smoothstep(0.0, 0.24, k) * smoothstep(1.0, 0.78, k)
			_neck_down(low, _act == "graze")
			if _act == "drink":
				# Lips in the water, and at each swallow the ears go.
				w[EAR] = 0.25 + 0.45 * sin(t * 5.6) * low
				_beat[JAW] += 0.035 * maxf(0.0, sin(t * 5.6)) * low
			return 6.0
		"whinny":
			var up := smoothstep(0.0, 0.16, k) * smoothstep(1.0, 0.75, k)
			w[NECK1] = 0.24 * up
			w[NECK2] = 0.08 * up
			w[HEAD] = 0.20 * up
			w[JAW] = 0.22 * up
			w[EAR] = 0.7
			_beat[JAW] += 0.05 * sin(t * 26.0) * up
			_beat[HEAD] += 0.014 * sin(t * 26.0) * up
			_beat[UP] += 0.003 * sin(t * 26.0) * up
			return 9.0
		"fall":
			# The forehand gives way, he goes down on his knees and over on his side.
			var knees := smoothstep(0.0, 0.32, k) * smoothstep(0.75, 0.45, k)
			var over := smoothstep(0.28, 0.72, k)
			_lying(over * over)
			w[UP] = lerpf(-0.26 * _tall * knees, w[UP], over)
			w[PITCH] = -0.30 * knees
			w[NECK1] += -0.25 * knees + 0.45 * sin(PI * smoothstep(0.4, 0.95, k))
			w[TAIL] = 0.3 * knees
			return 13.0
		"mount_dip":
			var low := smoothstep(0.0, 0.35, k) * smoothstep(1.0, 0.55, k)
			w[ROLL] += -0.055 * low
			w[UP] -= 0.016 * _tall * low
			w[ASIDE] -= 0.018 * _tall * low
			w[NOD_YAW] += 0.20 * low
			w[NECK1] += 0.08 * low
			w[EAR] = -0.35 * low
			return 10.0
	return quick


func _val(i: int) -> float: return _now[i] + _beat[i]


## Trunk, chest, croup and neck.
func _carry(_dt: float) -> void:
	var body := Basis.from_euler(Vector3(_val(PITCH) + _slope, _val(YAW), _val(ROLL)), EULER_ORDER_YXZ)
	var at := _rest[_body] + Vector3(_val(ASIDE), _val(UP) + _raised, -_val(AHEAD))
	# A lean is about the feet, not about the middle of the trunk.
	if not _fallen and _held != "down" and _act != "fall": at.x -= sin(_val(ROLL)) * _rest[_body].y * 0.85
	_trunk = Transform3D(body, at)
	_bones.set_bone_pose_position(_body, at)
	_bones.set_bone_pose_rotation(_body, body.get_rotation_quaternion())
	var bend := _val(BEND)
	_turn_bone(_chest, _val(CHEST), bend)
	_turn_bone(_croup, _val(PELVIS), -bend)
	var yaw := _now[NOD_YAW] + _gaze.x
	var nod := _gaze.y
	_turn_bone(_spine[0], _val(NECK1) + nod * 0.35, yaw * 0.30)
	_turn_bone(_spine[1], _val(NECK2) + nod * 0.15, yaw * 0.28)
	_turn_bone(_spine[2], _val(NECK3), yaw * 0.22)
	_turn_bone(_spine[3], _val(HEAD) + nod * 0.5, yaw * 0.20)


func _turn_bone(bone: int, up: float, yaw: float) -> void:
	_bones.set_bone_pose_rotation(bone, Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, up))


# ---------------------------------------------------------------- feet

## Moves one hoof: pinned while it carries, through the air to where it will be wanted.
func _step(i: int, dt: float) -> void:
	var leg := _legs[i]
	var loose := _loose(i)
	leg.free = move_toward(leg.free, 1.0 if loose else 0.0, dt * (7.0 if loose else 4.0))
	var ahead := Vector3(0, 0, 0)
	var home: Vector3 = _here * leg.stand.lerp(leg.middle, _going)
	if not leg.began or home.distance_to(leg.at) > 2.2 * _tall and leg.down:
		# New here, or carried off by the game: he simply stands.
		leg.began = true
		leg.at = _ground(_here * leg.stand)
		leg.down = true
	var flat := Vector3(_velocity.x, 0, _velocity.z)
	if gait != "stand":
		var along := _along(i)
		var rate := Stride.rate(_speed, _tall)
		# A foot that comes down within this frame is down.
		var due := along < _share or along > 1.0 - rate * dt * 0.6
		if leg.down:
			var back: float = (_here.basis.inverse() * (leg.at - home)).z
			# At a change of pace a foot may be left behind: then it leaves early.
			if not due or back > 0.52 * _tall and along > 0.12:
				_leave(leg, home)
				leg.early = due
		if not leg.down:
			leg.early = leg.early and due
			var left := (1.0 - along) / rate if not due or leg.early else 0.0
			var stance := _share / rate
			# It comes down ahead of its place by half of what the hoof will then travel.
			var there := _here.basis.inverse() * flat * stance * 0.5
			leg.u += dt * (1.0 - leg.u) / maxf(left, dt)
			if left <= dt * 0.5: leg.u = 1.0
			_fly(i, leg, home, there.rotated(Vector3.UP, clampf(_turn * stance * 0.5, -0.4, 0.4)))
		return
	# Standing: a foot that is out of place is picked up and put right, one at a time.
	if leg.down:
		var off: float = Vector2(home.x - leg.at.x, home.z - leg.at.z).length()
		if off > 0.075 * _tall and leg.free == 0.0:
			var busy := false
			for j in 4: busy = busy or not _legs[j].down and j != (i ^ 3)
			if not busy: _leave(leg, home)
	if not leg.down:
		leg.u = minf(1.0, leg.u + dt / 0.42)
		_fly(i, leg, home, Vector3.ZERO)


func _leave(leg: Leg, home: Vector3) -> void:
	leg.down = false
	leg.u = 0.0
	leg.last = 0.0
	leg.from = _here.basis.inverse() * (leg.at - home)


## Through the air, from where it left to `to`, both seen from the place under the trunk
## that is this foot's, so that the leg swings evenly whatever the speed.
func _fly(i: int, leg: Leg, home: Vector3, to: Vector3) -> void:
	var u: float = leg.u
	# It stays behind for a moment, swings through, reaches out and comes back a
	# little before it is set down, so that it meets the ground at the ground's speed.
	var s := smoothstep(0.0, 1.0, (u - 0.05) / 0.80) * 1.09 - 0.09 * smoothstep(0.80, 1.0, u)
	if _going < 0.5: s = smoothstep(0.0, 1.0, u)
	var at: Vector3 = home + _here.basis * leg.from.lerp(to, s)
	if leg.last == 0.0: leg.goal = leg.at.y
	if u > 0.6 and not leg.felt:
		leg.felt = true
		leg.goal = _ground(home + _here.basis * to).y
	leg.at = Vector3(at.x, lerpf(leg.at.y, leg.goal, smoothstep(0.5, 1.0, u)), at.z)
	if u >= 0.999: leg.at.y = _ground(leg.at).y
	leg.felt = leg.felt and u < 0.999
	leg.height = _raise(u) * (_lift.x if leg.fore else _lift.y) * _tall / 1.6 * lerpf(0.55, 1.0, _going)
	leg.last = u
	if u >= 0.999:
		leg.down = true
		leg.last = 0.0
		leg.height = 0.0
		hoof.emit(i, leg.at, clampf(_speed / 12.0 + 0.1, 0.0, 1.0))


static func _raise(u: float) -> float: return pow(sin(PI * pow(u, 0.80)), 1.25)


## The ground under a point: what stands there to walk on, or his own level.
func _ground(p: Vector3) -> Vector3:
	var level := _here.origin.y
	if is_inside_tree() and _level < 2:
		var space := get_world_3d().direct_space_state
		if space:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, level + 0.45 * _tall, p.z), Vector3(p.x, level - 0.45 * _tall, p.z), 1)
			var hit := space.intersect_ray(ray)
			if hit and hit.normal.y > 0.6: level = hit.position.y
	return Vector3(p.x, level, p.z)


## Whether an act or a pose has this foot off the ground.
func _loose(i: int) -> bool:
	if _fallen or _held == "down" and gait == "stand" and _act != "fall": return true
	var k := _act_time / float(ACTS.get(_act, 1.0))
	match _act:
		"rear": return i < 2 and k > 0.12 and k < 0.84
		"kick": return i > 1 and k > 0.10 and k < 0.70
		"fall": return k > (0.06 if i < 2 else 0.30)
	return false


## Where a foot is that is not on the ground: from the middle of its place under the
## trunk, metres ahead and up; then how far fetlock and hoof are folded, radians.
func _held_up(i: int) -> Vector4:
	var k := _act_time / float(ACTS.get(_act, 1.0))
	var t := _tall
	var right := 1.0 if i % 2 == 0 else -1.0
	match _act:
		"rear":
			var paw := sin(_act_time * 7.5 + (0.0 if i == 0 else 2.2))
			return Vector4((0.05 + 0.10 * paw) * t, (0.36 + 0.07 * paw) * t, -1.25, -1.6)
		"kick":
			var out := smoothstep(0.22, 0.42, k) * smoothstep(0.76, 0.52, k)
			return Vector4(lerpf(0.16, -0.60, out) * t, lerpf(0.20, 0.44, out) * t, lerpf(-0.9, -1.75, out), lerpf(-1.1, -1.95, out))
	if _fallen or _act == "fall":
		# Dead weight: the upper legs sag a little lower than the ones beneath.
		if _act == "fall" and k < 0.45 and i < 2: return Vector4(-0.10 * t, 0.26 * t, -1.5, -1.7)
		var upper := right * _side < 0.0
		return Vector4((0.10 if i < 2 else -0.02) * t + (0.05 * t if upper else 0.0), (0.07 if upper else 0.03) * t, -0.55, -0.75)
	# Folded under him as he rests.
	if i < 2: return Vector4(-0.06 * t, (0.30 if right * _side > 0.0 else 0.26) * t, -2.0, -2.5)
	return Vector4(0.30 * t, 0.315 * t, -0.10, -0.2)


# ---------------------------------------------------------------- legs

func _bend(i: int) -> void:
	var leg := _legs[i]
	var fore: bool = leg.fore
	var up := _front if fore else _back
	var into := _into_front if fore else _into_back
	var root := leg.root
	# --- where the hoof is and how it and the pastern are turned, in his own space
	var hoof_turn := 0.0
	var past := 0.0
	var tall: float = leg.height if not leg.down else 0.0
	var point: Vector3 = _out * leg.at
	point.y += tall
	var pivot := Vector2.ZERO
	var swing := 0.0
	if gait != "stand" and leg.down:
		var along := _along(i)
		var share := clampf(along / _share, 0.0, 1.0) if along < 0.5 * (1.0 + _share) else 0.0
		past = deg_to_rad(_sink) * pow(sin(PI * clampf(share * 1.05, 0.0, 1.0)), 1.2) * _going
		# Heel first off the ground: the hoof rolls over its toe.
		var over := smoothstep(0.72, 1.0, share) * _going
		hoof_turn = -deg_to_rad(38.0) * over
		past -= deg_to_rad(30.0) * over
		pivot = leg.toe
	elif not leg.down:
		var u: float = leg.u
		var fold: float = deg_to_rad(_fold.x if fore else _fold.y) * lerpf(0.5, 1.0, _going)
		var bell := pow(sin(PI * pow(u, 0.82)), 1.3)
		var start := smoothstep(0.45, 0.0, u) * _going
		hoof_turn = -deg_to_rad(38.0) * start - fold * 1.35 * bell + 0.10 * smoothstep(0.75, 0.97, u) * smoothstep(1.0, 0.97, u)
		past = -deg_to_rad(30.0) * start - fold * bell
		swing = bell
		pivot = leg.toe * start
	elif _held == "rest" and gait == "stand" and _act == "" and not fore and (i == 2) == (_rest_side() > 0.0):
		# One hind foot rests on its toe.
		hoof_turn = -0.62
		past = -0.50
		pivot = leg.toe
		point += Vector3(0, 0, -0.03 * _tall)
	var coffin: Vector2 = pivot + Stride.turned(leg.coffin - pivot, hoof_turn)
	var hold := into * (point + Vector3(0, coffin.y, -coffin.x))
	# Where the trunk is pitched, the angles of the foot are still the ground's.
	var lean := _lean_front if fore else _lean_back
	hoof_turn -= lean
	past -= lean
	var free: float = leg.free
	if free > 0.0:
		var f := _held_up(i)
		var s: Vector3 = leg.stand - _rest[leg.trunk]
		var c := s + Vector3(0, leg.coffin.y + f.y, -f.x - leg.coffin.x)
		# Over the root when the trunk came to lie.
		hold = hold.lerp(c, free)
		# Not into the ground, whatever the trunk does.
		var there := up * hold
		var least := leg.coffin.y * 0.6
		if there.y < least: hold = into * Vector3(there.x, least, there.z)
		past = lerp_angle(past, f.z, free)
		hoof_turn = lerp_angle(hoof_turn, f.w, free)
		swing = maxf(swing, free)
	# --- into the plane of the leg
	var part: PackedVector2Array = leg.part
	var d := hold - root
	var across := Vector2(d.x, d.y)
	var side: float = leg.aside
	var deep := sqrt(maxf(across.length_squared() - side * side, 0.0004))
	var out := atan2(d.x, -d.y) - atan2(side, deep)
	if d.y > 0.0: out = 0.0
	var goal := Vector2(-d.z, -deep) - Stride.turned(part[part.size() - 1], past)
	var ids: PackedInt32Array = leg.ids
	var turns := PackedFloat32Array()
	if fore:
		# The shoulder blade glides on the ribs: a third of the way the leg goes, more
		# when it goes back, or the leg would be too short to push off with.
		var way := atan2(goal.x, -goal.y) - atan2(leg.hang.x, -leg.hang.y)
		var blade := clampf(way * (0.62 if way < 0.0 else 0.36), -0.42, 0.34)
		var elbow_from := Stride.turned(part[0], blade)
		var need := goal - elbow_from
		var strut := part[2] + part[3]
		var arm := _hinge(part[1], strut, need)
		# Off the ground the elbow comes up and forward and the knee folds for it.
		var bent := lerpf(arm.x, clampf(arm.x, blade - 0.30, blade + 0.55) + 0.12 * swing, swing)
		var rest := need - Stride.turned(part[1], bent)
		var a := part[2].length()
		var b := part[3].length()
		var far := clampf(rest.length(), absf(a - b) + 0.01, a + b - 0.0005)
		var knee := 0.0
		var line := part[2].angle()
		if swing > 0.001 or rest.length() < strut.length() - 0.004:
			knee = PI - acos(clampf((a * a + b * b - far * far) / (2.0 * a * b), -1.0, 1.0))
			line += 0.0
			# Straight is how it stands: the bones are not quite in line at rest.
			var own := part[2].angle_to(part[3])
			var v := part[2] + Stride.turned(part[3], -knee - own)
			var fr := rest.angle() - v.angle()
			turns = [blade, bent, fr, fr - knee - own]
		else:
			turns = [blade, bent, rest.angle() - strut.angle(), rest.angle() - strut.angle()]
		turns.append(past)
		turns.append(hoof_turn)
	else:
		var far: PackedFloat32Array = leg.far
		var way: PackedFloat32Array = leg.way
		var long := goal.length()
		var j := 1
		while j < 63 and far[j] > long: j += 1
		var k := clampf((far[j - 1] - long) / maxf(far[j - 1] - far[j], 0.0001), 0.0, 1.0)
		var q := lerpf(-0.42, 2.1, (j - 1 + k) / 64.0)
		var thigh := goal.angle() - lerp_angle(way[j - 1], way[j], k)
		turns = [thigh, thigh - q, thigh - q + q * 0.98, past, hoof_turn]
	var before := 0.0
	for n in ids.size():
		var a: float = wrapf(turns[n] - before, -PI, PI)
		var turn := Quaternion(Vector3.RIGHT, a)
		if n == 0: turn = Quaternion(Vector3.BACK, out) * turn
		_bones.set_bone_pose_rotation(ids[n], turn)
		before = turns[n]


## Two bones end to end: how each is turned so that they reach `to`, the bend behind.
static func _hinge(a: Vector2, b: Vector2, to: Vector2) -> Vector2:
	var la := a.length()
	var lb := b.length()
	var far := clampf(to.length(), absf(la - lb) + 0.001, la + lb - 0.001)
	var inner := acos(clampf((la * la + far * far - lb * lb) / (2.0 * la * far), -1.0, 1.0))
	var line := to.angle() - inner
	var first := line - a.angle()
	var rest := to.normalized() * far - Vector2.from_angle(line) * la
	return Vector2(wrapf(first, -PI, PI), wrapf(rest.angle() - b.angle(), -PI, PI))


# ---------------------------------------------------------------- tail, ears, eyes

const TAIL_FOLLOWS := [0.75, 0.55, 0.25, 0.05, -0.12]
const TAIL_BOUNCE := [0.2, 0.6, 1.0, 1.4, 1.8]
const TAIL_STIFF := [90.0, 60.0, 42.0, 30.0, 24.0]
const TAIL_CALM := [13.0, 9.0, 7.0, 5.5, 5.0]


func _hang(dt: float) -> void:
	if not _id.has("Tail1"): return
	var gain := (_velocity - _was_velocity) / maxf(dt, 0.004)
	_was_velocity = _velocity
	var own := _here.basis.inverse() * gain.limit_length(12.0)
	var want := Vector2(_now[TAIL] + clampf(-own.z * 0.02, -0.15, 0.2), -_turn * 0.10)
	# Now and then he swishes at a fly.
	if gait == "stand": want.y += 0.42 * sin(_time * 5.2) * smoothstep(0.55, 0.9, sin(_time * 0.43 + seed * 2.1))
	var h := minf(dt, 0.05)
	for i in 5:
		var reach: Vector2 = want * TAIL_FOLLOWS[i]
		reach.x += _beat[UP] * -3.0 * TAIL_BOUNCE[i] / maxf(_tall, 1.0)
		_tail_v[i] += ((reach - _tail[i]) * TAIL_STIFF[i] - _tail_v[i] * TAIL_CALM[i]) * h
		_tail[i] += _tail_v[i] * h
		var q := Quaternion(Vector3.BACK, clampf(_tail[i].y, -0.7, 0.7)) * Quaternion(Vector3.RIGHT, clampf(-_tail[i].x, -0.9, 0.35))
		# It hangs by its own weight, whatever the croup does.
		if i == 0: q = Quaternion(Vector3.RIGHT, -(_val(PITCH) + _val(PELVIS)) * (0.8 if not _fallen else 0.0)) * q
		_bones.set_bone_pose_rotation(_tails[i], q)
	if _meshes.has("hair"):
		var back := clampf(_speed * 0.0065, 0.0, 0.075) * _tall
		Coats.tint(_meshes.hair, "air", Vector4(0.0, -_beat[UP] * 0.9, back, 0.002 + clampf(_speed * 0.0022, 0.0, 0.016)))


func _live(dt: float) -> void:
	# --- the look
	var to := Vector2.ZERO
	var free := _act in ["", "mount_dip"] and not _fallen and _held in ["stand", "tied", "rest"]
	if _look != null and free:
		var eyes := _rest[_id.Head]
		var d: Vector3 = _here.affine_inverse() * (_look as Vector3) - eyes
		to = Vector2(clampf(atan2(-d.x, -d.z), -1.25, 1.25), clampf(atan2(d.y, Vector2(d.x, d.z).length()) * 0.6, -0.5, 0.35))
		if absf(atan2(-d.x, -d.z)) > 2.5: to = Vector2.ZERO
	elif free and gait == "stand":
		_next_glance -= dt
		if _next_glance < 0.0:
			_next_glance = _rng.randf_range(2.5, 9.0)
			_glance = Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.12, 0.08)) if _rng.randf() < 0.55 else Vector2.ZERO
		to = _glance
	_gaze = _gaze.lerp(to * (1.0 if gait == "stand" else 0.45), 1.0 - exp(-2.6 * dt))
	# --- ears: each for itself, to what it hears
	var ear := _now[EAR]
	for s: float in [-1.0, 1.0]:
		var own := 0.0
		if gait == "stand" and _act == "": own = 0.45 * smoothstep(0.35, 0.8, sin(_time * (0.61 + 0.13 * s) + seed * (1.0 + s)))
		var back := clampf(-ear, 0.0, 1.0)
		_bones.set_bone_pose_rotation(_id["EarL" if s < 0.0 else "EarR"], Quaternion(Vector3.UP, (own + 0.9 * back) * -s) * Quaternion(Vector3.RIGHT, back * 0.85 - 0.18 * maxf(ear, 0.0)))
	_bones.set_bone_pose_rotation(_id.Jaw, Quaternion(Vector3.RIGHT, -maxf(_val(JAW), 0.0)))
	# --- lids
	_next_blink -= dt
	if _next_blink < 0.0:
		_next_blink = _rng.randf_range(1.5, 6.0)
		_blink = 1.0
	_blink = maxf(0.0, _blink - dt / 0.30)
	var shut := maxf(_now[LID], sin(PI * _blink))
	for s: float in [-1.0, 1.0]:
		_bones.set_bone_pose_rotation(_id["LidL" if s < 0.0 else "LidR"], Quaternion(Vector3.BACK, -s * 0.95 * shut))
