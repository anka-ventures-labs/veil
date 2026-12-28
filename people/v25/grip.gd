extends RefCounted
## Oppose each thumb across the folded index instead of curling it around
## the finger hinge. Targets are directions in hand space and are mirrored.
static func build(rig: Skeleton3D) -> Array:
	var data := []
	for side in ["L", "R"]:
		var thumb := rig.find_bone(side + " Finger0")
		var sign_x := 1.0 if side == "L" else -1.0
		var a := rig.get_bone_rest(thumb + 1).origin.normalized()
		var b := rig.get_bone_rest(thumb + 2).origin.normalized()
		var first := Quaternion(a, Vector3(-.658 * sign_x, -.731, .18).normalized())
		var second := Quaternion(b, Vector3(-.503 * sign_x, -.694, -.514).normalized())
		var tip := Quaternion(b, Vector3(.094 * sign_x, -.175, -.98).normalized())
		# Roll across the folded index, short of the knuckle. Keep a
		# separate thumb position for a shaft between fingers and palm.
		var a1 := Quaternion(a, Vector3(-.666 * sign_x, -.704, .284).normalized())
		var a2 := Quaternion(b, Vector3(-.49 * sign_x, -.856, -.16).normalized())
		var a3 := Quaternion(b, Vector3(.09 * sign_x, -.523, -.85).normalized())
		data.append([thumb, rig.find_bone(side + " Finger1"), first, first.inverse() * second, second.inverse() * tip, a1, a1.inverse() * a2, a2.inverse() * a3])
	return data

static func oppose(rig: Skeleton3D, grips: Array) -> void:
	for grip: Array in grips:
		# Veil opens the hand for the clinch and closes it for a strike.
		var angle:=rig.get_bone_pose_rotation(grip[1]).get_angle()
		var curl := smoothstep(.28, 1.15, angle)
		var empty:=smoothstep(1.18,1.445,angle)
		if curl <= .001: continue
		for i in 3:
			var joint: int = grip[0] + i
			var goal:Quaternion=grip[2+i].slerp(grip[5+i],empty)
			rig.set_bone_pose_rotation(joint, rig.get_bone_pose_rotation(joint).slerp(goal, curl))
