extends Node3D
## The player's own forearms and gloved hands on a long gun, for the first
## person. Add it beside the weapon and call follow() every frame:
##
##   var arms := Arms.create()
##   holder.add_child(gun); holder.add_child(arms)
##   arms.follow(gun, "bolt", 0.4)    doing: "", "bolt" or "reload"; 0 to 1
##
## The hands go to two nodes on the weapon called "grip" and "support", muzzle
## to -Z. A weapon without them gets the places of the stand-in rifle. Nodes
## called "Bolt" and "Magazine" lead the hand that works them. Nothing here is
## recorded: each arm is solved from shoulder to wrist every frame.

const Stock := preload("res://people/stock.gd")
## From the holder's origin; right is the hand on the trigger.
const SHOULDER := {"R": Vector3(0.05, -0.10, 0.50), "L": Vector3(-0.36, -0.12, 0.44)}
const POLE := {"R": Vector3(0.75, -0.80, 0.10), "L": Vector3(-0.55, -0.95, 0.10)}
const PLAIN := {"grip": Vector3(0, -0.09, 0.08), "support": Vector3(0, -0.034, -0.12), "Bolt": Vector3(0, 0.03, 0.1), "Magazine": Vector3(0, -0.055, -0.06)}
## The ball of the bolt handle and the belly of the magazine, from their nodes.
const KNOB := Vector3(0.056, -0.008, 0.112)
const BOX := Vector3(0, -0.060, -0.0)
## Degrees each joint bends, first finger to last; then the thumb's swing
## across the palm and its bend.
const CURL := {
	"trigger": [[34, 38, 20], [58, 72, 38], [62, 74, 40], [64, 72, 40], 0.62, 26],
	"pinch": [[46, 62, 30], [52, 66, 32], [56, 70, 36], [58, 70, 36], 0.55, 22],
	"cradle": [[30, 44, 24], [32, 46, 24], [34, 46, 24], [36, 46, 24], 0.10, 14],
	"clasp": [[42, 48, 24], [44, 50, 24], [46, 50, 26], [48, 50, 26], 0.40, 16],
}

var _bones: Skeleton3D
var _id := {}
var _curl := {"L": {}, "R": {}}


static func create() -> Node3D:
	Stock.open()
	var a := new()
	a.name = "arms"
	a._build()
	return a


func _build() -> void:
	_bones = Stock.skeleton("m")
	# The rig faces +Z, a weapon points along -Z.
	_bones.rotation.y = PI
	add_child(_bones)
	for i in _bones.get_bone_count(): _id[_bones.get_bone_name(i)] = i
	var m := MeshInstance3D.new()
	m.mesh = Stock.mesh("dress_arms")
	m.material_override = Stock.cloth
	m.skin = load("res://art/people/meshes/skin_m.res")
	m.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	_bones.add_child(m)
	m.skeleton = NodePath("..")
	var look := Stock.look("player", 0, Stock.body("player", 0))
	for k in ["main", "under", "trim", "sash", "legs", "shoe", "metal", "extra", "hat", "band"]:
		m.set_instance_shader_parameter("dye_" + k, Stock.linear(look[k]))
	m.set_instance_shader_parameter("worn", Vector4(look.worn, look.dirt, 0, 0.0))


func follow(model: Node3D, doing := "", phase := 0.0) -> void:
	var to := model.transform
	# The trigger hand: thumb over the back of the grip, fingers forward.
	var slope := Vector3(0, 1, -0.30).normalized()
	var r := _on(to * _spot(model, "grip"), to.basis * slope, to.basis * Vector3(-0.10, 0, -1), "R", 1.0)
	var r_curl := {"trigger": 1.0}
	var l := _under(to * (_spot(model, "support") + Vector3(0, -0.004, 0)), to.basis, 0.0)
	var l_curl := {"cradle": 1.0}
	if doing == "bolt":
		var w := smoothstep(0.0, 0.09, phase) * (1.0 - smoothstep(0.90, 1.0, phase))
		var knob := _part(model, "Bolt", KNOB)
		var hand := _on(to * knob, to.basis * Vector3(0.15, 0.55, 0.80), to.basis * Vector3(-0.78, -0.12, -0.60), "R", 0.0)
		# Out and round the grip, not through it.
		r = r.interpolate_with(hand, w)
		r.origin += to.basis * Vector3(0.045, 0.0, 0.01) * sin(PI * w)
		r_curl = {"trigger": 1.0 - w, "pinch": w}
	elif doing == "reload":
		var w := smoothstep(0.0, 0.10, phase) * (1.0 - smoothstep(0.88, 1.0, phase))
		var box := _part(model, "Magazine", BOX)
		var hand := _under(to * (box + Vector3(0, -0.055, 0.0)), to.basis, 1.0)
		# Down to the pouch and back while the well is empty.
		hand.origin += Vector3(-0.05, -0.20, 0.12) * smoothstep(0.34, 0.46, phase) * (1.0 - smoothstep(0.50, 0.62, phase))
		l = l.interpolate_with(hand, w)
		l.origin += Vector3(-0.05, -0.03, 0.0) * sin(PI * w)
		l_curl = {"cradle": 1.0 - w, "clasp": w}
	_arm("R", r)
	_arm("L", l)
	_fingers("R", r_curl)
	_fingers("L", l_curl)


# Where a named place on the weapon is, in the weapon's own space.
func _spot(model: Node3D, name_: String) -> Vector3:
	var n := model.get_node_or_null(name_) as Node3D
	return n.position if n else PLAIN[name_]


# A point on a moving part, in the weapon's own space.
func _part(model: Node3D, name_: String, at: Vector3) -> Vector3:
	var n := model.find_child(name_, true, false) as Node3D
	if n == null: return PLAIN[name_] + at * Vector3(1, 1, 0)
	var t := Transform3D.IDENTITY
	while n != model:
		t = n.transform * t
		n = n.get_parent()
	return t * at


# A wrist whose fist closes round `at`. bar: toward the thumb. out: the way
# the fingers would point. deep 1: in the palm, 0: between thumb and first finger.
func _on(at: Vector3, bar: Vector3, out: Vector3, side: String, deep: float) -> Transform3D:
	var h: Dictionary = Stock.facts.hands[side]
	var b := _frame(bar, out) * (h.own as Basis).transposed()
	var hold: Vector3 = h.palm if deep > 0.5 else h.f * 0.092 + h.thumb * 0.034 + h.side * 0.050
	return Transform3D(b, at - b * hold)


# The left hand under the stock, palm up. round 1: about the magazine.
func _under(at: Vector3, on: Basis, round_: float) -> Transform3D:
	var h: Dictionary = Stock.facts.hands.L
	var f := (on * Vector3(0.62, 0.30, -0.70).lerp(Vector3(0.55, 0.62, -0.55), round_)).normalized()
	var down := on * Vector3(0.0, -1.0, 0.0).lerp(Vector3(-0.75, -0.65, 0.0), round_)
	down = (down - f * down.dot(f)).normalized()
	var own := Basis(h.f, -h.side, (h.f as Vector3).cross(-h.side))
	var b := Basis(f, down, f.cross(down)) * own.transposed()
	return Transform3D(b, at - b * (h.palm as Vector3))


static func _frame(y: Vector3, z: Vector3) -> Basis:
	y = y.normalized()
	var x := y.cross(z).normalized()
	return Basis(x, y, x.cross(y))


# Shoulder, elbow, wrist. The wrist is given in the holder's space.
func _arm(side: String, wrist: Transform3D) -> void:
	var to := _bones.transform.affine_inverse()
	var hand := to * wrist
	var root := to * (SHOULDER[side] as Vector3)
	var upper: int = _id[side + " UpperArm"]
	var fore: int = _id[side + " Forearm"]
	var end: int = _id[side + " Hand"]
	var a := _bones.get_bone_rest(fore).origin
	var b := _bones.get_bone_rest(end).origin
	var gap := hand.origin - root
	var far := clampf(gap.length(), 0.15, (a.length() + b.length()) * 0.997)
	var way := gap.normalized()
	# Too far off: the shoulder comes along, the hand stays on the gun.
	root = hand.origin - way * far
	var pole := to.basis * (POLE[side] as Vector3)
	var bend := (pole - way * pole.dot(way)).normalized()
	var c := clampf((a.length_squared() + far * far - b.length_squared()) / (2.0 * a.length() * far), -1.0, 1.0)
	var elbow := root + (way * c + bend * sqrt(1.0 - c * c)) * a.length()
	var up := Basis(Quaternion(a.normalized(), (elbow - root).normalized()))
	var now := (up * b).normalized()
	var low := Basis(Quaternion(now, (hand.origin - elbow).normalized())) * up
	# Half of the wrist's roll belongs to the forearm.
	var q := (low.transposed() * hand.basis).get_rotation_quaternion()
	var axis := b.normalized()
	var roll := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)
	low = low * Basis(axis, roll * 0.55)
	var above := _bones.get_bone_global_pose(_bones.get_bone_parent(upper))
	_bones.set_bone_pose(upper, above.affine_inverse() * Transform3D(up, root))
	_bones.set_bone_pose_rotation(fore, (up.transposed() * low).get_rotation_quaternion())
	_bones.set_bone_pose_rotation(end, (low.transposed() * hand.basis).get_rotation_quaternion())


func _fingers(side: String, mix: Dictionary) -> void:
	if mix == _curl[side]: return
	_curl[side] = mix
	var h: Dictionary = Stock.facts.hands[side]
	var f: Vector3 = h.f
	var inward: Vector3 = h.side
	var k := f.cross(inward)
	var across := (h.thumb as Vector3).cross(inward)
	for finger in 5:
		for j in 3:
			var turn := Vector3.ZERO
			for how: String in mix:
				var t: Array = CURL[how]
				if finger > 0: turn += k * deg_to_rad(t[finger - 1][j]) * mix[how]
				elif j == 0: turn += (across * t[4] * 0.55 + f * t[4] * (-0.35 if side == "L" else 0.35)) * mix[how]
				else: turn += across * deg_to_rad(t[5]) * (0.8 if j == 1 else 1.0) * mix[how]
			var b: int = _id["%s Finger%d%s" % [side, finger, ["", "1", "2"][j]]]
			_bones.set_bone_pose_rotation(b, Quaternion(turn.normalized(), turn.length()) if turn.length() > 1e-5 else Quaternion.IDENTITY)
