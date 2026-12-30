extends RefCounted
## A weapon in the hand of somebody who goes about in peace. The recorded
## gaits move his legs, trunk and free arm. The arm with the weapon swings
## less, the fist is closed, and the blade keeps its line beside the leg
## instead of following every swing of the wrist.
## In the frame of the rig: X points left and Z forward.
const Joint = preload("res://people/v25/joints.gd")
const Grip = preload("res://people/v25/grip.gd")
const LOW := Vector3(-.17, -.36, .92)
const RUNNING := Vector3(-.2, .2, .96)
const CROUCHED := Vector3(-.24, .06, .97)
const POLE := Vector3(.38, .46, .8)
## How far the butt goes through the fist when a spear is levelled.
const SLIDE := .5
var weight := 0.
## Where the weapon points now, or ZERO when the hand alone decides.
var axis := Vector3.ZERO
## How far the shaft is through the fist, eased from one clip to the next.
var slide := .0
var _run := 0.
var _low := 0.
var _rows := {}


# The right arm of a clip: [[bone, track], ...].
func _arm(who, clip: String) -> Array:
	if not _rows.has(clip):
		_rows[clip] = who.Stock.upper(clip, who._bones).filter(func(r: Array) -> bool: return who._bones.get_bone_name(r[0]) in ["R Clavicle", "R UpperArm", "R Forearm"])
	return _rows[clip]


func _lay(who, clip: String, share: float, w: float) -> void:
	if w <= .001: return
	var a: Animation = who.Stock.motions.get_animation(clip)
	for row: Array in _arm(who, clip):
		who._bones.set_bone_pose_rotation(row[0], who._bones.get_bone_pose_rotation(row[0]).slerp(a.rotation_track_interpolate(row[1], share * a.length), w))


## The combat driver goes on from the line the weapon has now.
func hand_over(who) -> void:
	weight = 0.
	axis = Vector3.ZERO
	if who._prop_node == null or not who._prop_name in ["sword", "spear"]: return
	who._flow.reach.handed = (who._world().basis * who._prop_node.basis.y).normalized()
	who._flow.reach.handed_slide = slide


func pose(who, dt: float) -> void:
	var pole: bool = who._prop == "spear"
	# The spear clips have a grip of their own.
	var note: Dictionary = who.Stock.facts.motion.get(who._clip, {})
	var on: bool = who._carries() and note.get("prop", "") != who._prop
	if pole: slide = move_toward(slide, SLIDE if on else -float(note.get("slide", 0.)), dt * 2.4)
	if not on and weight <= 0.: return
	var rig: Skeleton3D = who._bones
	if weight <= 0. and who._prop_node != null: axis = who._prop_node.basis.y.normalized()
	weight = move_toward(weight, 1. if on else 0., dt * 5.5)
	if weight <= 0.:
		axis = Vector3.ZERO
		return
	var w: float = smoothstep(0., 1., weight)
	var clip: String = who._clip
	_run = move_toward(_run, 1. if clip in ["run", "run_fast"] else 0., dt * 5.)
	_low = move_toward(_low, 1. if who._crouched else 0., dt * 4.)
	if not pole and _low < 1.:
		var share: float = who._player.current_animation_position / maxf(who._player.current_animation_length, .01)
		# The hand by the hip at a run, as with a spear. Hanging at a walk.
		_lay(who, "idle", 0., w * .55 * (1. - _run) * (1. - _low))
		_lay(who, "run_spear", share, w * .8 * _run * (1. - _low))
	var line: Vector3 = POLE if pole else LOW.lerp(RUNNING, _run).lerp(CROUCHED, _low)
	# The hips turn when he goes sideways. The chest and the weapon do not.
	line = Basis(Vector3.UP, -who._turned) * line.normalized()
	var fore: int = who._id["R Forearm"]
	var hand: int = who._b_r_hand
	var palm: Basis = who.Stock.facts.hands.R.own
	var lower: Basis = rig.get_bone_global_pose(fore).basis.orthonormalized()
	var turned: Basis = lower.transposed() * Joint.wrist(lower, palm, Joint.hold(lower, palm, line), .544)
	# The forearm takes its part of the turn, as in contact.gd.
	var bone: Vector3 = rig.get_bone_rest(hand).origin.normalized()
	var roll: float = clampf(palm.y.signed_angle_to((turned * palm.y).slide(bone), bone) * .618, -1.08, 1.08) * w
	var part := Quaternion(bone, roll)
	var wrist: Quaternion = rig.get_bone_pose_rotation(hand).slerp(turned.get_rotation_quaternion(), w)
	rig.set_bone_pose_rotation(fore, rig.get_bone_pose_rotation(fore) * part)
	rig.set_bone_pose_rotation(hand, part.inverse() * wrist)
	if on:
		who._flow.reach.curl("R", .94, true)
		Grip.oppose(rig, [who._v25_grips[1]])
	else: line = who._hand("R").basis.y.normalized()
	axis = line if axis == Vector3.ZERO else axis.slerp(line, 1. - exp(-dt * 14.)).normalized()
