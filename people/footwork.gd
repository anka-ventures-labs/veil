extends RefCounted
## Two planted shoes for the duration of one combat action. The clip still
## drives the knees, heel roll and cloth. The motor owns all travel.
const Motion := preload("res://people/fight.gd")
const FLAT := Vector3(1, 0, 1)

class Shoe:
	var thigh: int
	var calf: int
	var foot: int
	var toe: Vector3
	var shin: Vector3
	var ankle: Vector3
	var anchor := Vector3.INF
	var print_axis := Vector3.ZERO

	func _init(bones: Skeleton3D, side: String) -> void:
		thigh = bones.find_bone(side + " Thigh")
		calf = bones.find_bone(side + " Calf")
		foot = bones.find_bone(side + " Foot")
		shin = bones.get_bone_rest(calf).origin
		ankle = bones.get_bone_rest(foot).origin
		toe = bones.get_bone_rest(bones.find_bone(side + " Toe0")).origin


var left: Shoe
var right: Shoe
var _bones: Skeleton3D
var _step := false
var _long := false
var _turn := false


func _init(bones: Skeleton3D) -> void:
	_bones = bones
	left = Shoe.new(bones, "L")
	right = Shoe.new(bones, "R")


func start(world: Transform3D, travel: float, turn: float) -> void:
	_turn = absf(turn) > 0.56
	_step = travel > 0.085 or _turn
	_long = travel > 0.77
	for shoe: Shoe in [left, right]:
		var foot := _bones.get_bone_global_pose(shoe.foot)
		shoe.anchor = world * foot.origin if foot.origin.y < 0.165 else Vector3.INF
		shoe.print_axis = (world.basis * (foot.basis * shoe.toe)) * FLAT


func pose(world: Transform3D, clip: String, t: float, contact: float, length: float) -> void:
	var phase := t / contact if contact > 0.0 else t / length
	var out := clampf((t - contact) / (length - contact), 0.0, 1.0)
	var lead := 0.0
	var rear := 0.0
	# Negative means the limb belongs to the authored aerial motion.
	if clip == "flying":
		lead = -1.0
		rear = _arc(phase, 0.12, 0.59, 0.11) if phase < 0.4 else (-1.0 if out < 0.32 else 0.0)
	elif clip == "hip_throw":
		# Step across, then anchor the lead foot before dropping the hip.
		lead = _arc(phase, 0.04, 0.51, 0.095)
		rear = _arc(phase, 0.27, 0.81, 0.12)
	elif clip == "tipped":
		lead = -1.0 if phase > 0.66 else 0.0
		rear = -1.0 if phase > 0.82 else _arc(phase, 0.04, 0.62, 0.10)
	elif clip == "over_hip":
		lead = -1.0 if t < 0.40 else _arc(t, 0.54, 0.79, 0.065)
		rear = -1.0 if t < 0.29 else _arc(t, 0.47, 0.72, 0.08)
	elif clip == "drive":
		lead = _arc(phase, 0.025, 0.96, 0.19)
		rear = _arc(phase, 0.20, 1.48, 0.16)
	elif clip in ["kick", "spin", "sweep_low", "catch_knee", "knee"]:
		# Step into range first, then turn around a single support leg.
		if _step: lead = _arc(phase, 0.0, 0.63, 0.10)
		if clip == "catch_knee" and phase < 0.53: rear = _arc(phase, 0.12, 0.66, 0.13)
		elif phase > 0.20 or clip == "sweep_low": rear = -1.0
	elif clip in Motion.SLIPS:
		var step_out := _arc(phase, 0.0, 0.61, 0.13)
		var follow := _arc(phase, 0.16, 0.88, 0.13)
		lead = step_out if clip == "slip_left" else follow
		rear = follow if clip == "slip_left" else step_out
	elif Motion.REACTIONS.has(clip):
		# Catch the shove with the back foot. The other shoe comes after it.
		if clip != "flinch":
			rear = _arc(phase, 0.0, 0.43, 0.135)
			lead = _arc(phase, 0.28, 0.79, 0.095)
	elif clip in ["cut", "thrust"]:
		lead = _arc(phase, 0.33, 0.91, 0.09)
		rear = _arc(phase, 0.76, 1.36, 0.06)
	else:
		if _step or clip in ["smash", "shoulder", "palm", "wrist_palm", "parry"]:
			lead = _arc(phase, 0.0, 0.84, 0.11)
			rear = _arc(phase, 0.23 if _long or _turn else 0.40, 1.32, 0.115 if _long else 0.073)
	# Settle back into stance with a short recovery step. Release both
	# anchors before handing back to locomotion.
	if contact > 0.0 and lead >= 0.0 and out > 0.43 and clip != "flying":
		lead = _arc(out, 0.43, 0.95, 0.054)
	var ease := smoothstep(0.77, 1.0, out)
	_plant(left, world, lead, ease)
	_plant(right, world, rear, ease)


static func _arc(phase: float, up: float, down: float, height: float) -> float:
	var u := clampf((phase - up) / (down - up), 0.0, 1.0)
	return 4.0 * height * u * (1.0 - u)


func _plant(shoe: Shoe, world: Transform3D, lift: float, ease: float) -> void:
	var foot := _bones.get_bone_global_pose(shoe.foot)
	var ankle := foot.origin
	if lift < 0.0 or ankle.y > 0.27:
		shoe.anchor = Vector3.INF
		return
	var hip := _bones.get_bone_global_pose(shoe.thigh).origin
	var knee := _bones.get_bone_global_pose(shoe.calf).origin
	var now := world * ankle
	# The sole sits at the root's ground height. Keep the toe clear when
	# the heel rolls up, without pulling a kicked leg back to the ground.
	var height := maxf(0.10, 0.007 - (foot.basis * shoe.toe).y)
	var goal := ankle
	if lift > 0.001 or ankle.y > 0.18:
		# Unroll off the old print before swinging through. On the way
		# down the ankle follows the clip all the way to its new print.
		if shoe.anchor != Vector3.INF:
			var push := smoothstep(0.0, 0.052, maxf(lift, ankle.y - 0.10))
			goal = (world.affine_inverse() * shoe.anchor).lerp(ankle, push)
			if push >= 1.0: shoe.anchor = Vector3.INF
		goal.y = maxf(ankle.y, height + lift)
	else:
		var axis := (world.basis * (foot.basis * shoe.toe)) * FLAT
		if shoe.anchor == Vector3.INF or (shoe.anchor - now).length() > 0.64:
			shoe.anchor = now
			shoe.print_axis = axis
		# On a fast change of direction the heel turns around the ball
		# of the foot. Keep the print through the pivot, within leg reach.
		var pivot := (shoe.print_axis - axis).limit_length(0.11) * 0.65 if _turn else Vector3.ZERO
		goal = world.affine_inverse() * (shoe.anchor + pivot)
		goal.y = height
		# Do not stretch the bones if a push or a wall invalidates the step.
		var reach := shoe.shin.length() + shoe.ankle.length() - 0.005
		var dy := hip.y - goal.y
		var across := sqrt(maxf(0.0, reach * reach - dy * dy))
		var offset := (goal - hip) * FLAT
		if offset.length() > across:
			goal += offset.limit_length(across) - offset
			shoe.anchor = world * goal - pivot
	goal = goal.lerp(ankle, ease)
	if goal.distance_squared_to(ankle) < 0.000001: return
	# Keep the bend plane from the blended pose, including during a pivot.
	var pole := (knee - hip).slide((ankle - hip).normalized())
	if pole.length_squared() < 0.000001: return
	var leg := Motion._limb(hip, goal, shoe.shin, shoe.ankle, pole.normalized(), Vector3.BACK)
	var parent := _bones.get_bone_global_pose(_bones.get_bone_parent(shoe.thigh)).basis
	_bones.set_bone_pose_rotation(shoe.thigh, (parent.inverse() * leg[0]).get_rotation_quaternion())
	_bones.set_bone_pose_rotation(shoe.calf, (leg[0].inverse() * leg[1]).get_rotation_quaternion())
	_bones.set_bone_pose_rotation(shoe.foot, (leg[1].inverse() * foot.basis).get_rotation_quaternion())
