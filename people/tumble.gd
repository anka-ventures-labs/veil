extends RefCounted
## A body that has let go: sixteen points on sticks that fall, slide and come
## to rest on whatever is there, and the bones laid along them. It goes on from
## the pose and the speed it had, so nothing jumps. Ours and not the engine's,
## whose bodies do not go with people drawn a little larger or smaller.
##
## World space, metres. Verlet: what a point did last is its speed.

const STEP := 1.0 / 60.0
const TURNS := 7
## Seconds it may take, and how slow counts as lying still.
const MOST := 4.0
const STILL := 0.045
const NAMES := ["Pelvis", "Spine2", "Neck", "Head", "L UpperArm", "R UpperArm", "L Forearm", "R Forearm", "L Hand", "R Hand", "L Thigh", "R Thigh", "L Calf", "R Calf", "L Foot", "R Foot"]
enum { P, C, N, H, SL, SR, EL, ER, WL, WR, HL, HR, KL, KR, AL, AR }
## Metres of flesh about each point.
const THICK := [0.12, 0.13, 0.07, 0.10, 0.08, 0.08, 0.05, 0.05, 0.045, 0.045, 0.10, 0.10, 0.065, 0.065, 0.06, 0.06]
# The fitted rigs have a longer neck-to-crown offset. The head
# particle is above the eyes and hands end beyond the wrist particles.
# Account for this *before* posing the rendered skeleton.
const FITTED := [.141,.166,.134,.166,.152,.152,.084,.084,.079,.079,.11,.11,.079,.079,.096,.096]
var fitted:=false
var drift:=Vector3.ZERO
var support
## What moves less for the same blow.
const HEAVY := [3.0, 3.0, 1.5, 1.2, 1.6, 1.6, 0.7, 0.7, 0.5, 0.5, 2.2, 2.2, 1.3, 1.3, 0.8, 0.8]
const STICKS := [[P, C], [C, N], [N, H], [SL, SR], [C, SL], [C, SR], [N, SL], [N, SR], [P, HL], [P, HR], [HL, HR], [C, HL], [C, HR], [SL, HR], [SR, HL], [SL, HL], [SR, HR], [P, SL], [P, SR],
	[SL, EL], [SR, ER], [EL, WL], [ER, WR], [HL, KL], [HR, KR], [KL, AL], [KR, AR]]
## These may bend towards one another, but not nearer than this.
const APART := [[H, P, 0.56], [SL, WL, 0.24], [SR, WR, 0.24], [HL, AL, 0.36], [HR, AR, 0.36], [KL, KR, 0.13], [AL, AR, 0.11], [WL, C, 0.20], [WR, C, 0.20], [H, C, 0.24], [KL, C, 0.26], [KR, C, 0.26]]

var done := false
var time := 0.0
var at := PackedVector3Array()
var was := PackedVector3Array()
var _long := PackedFloat32Array()
var _owed := 0.0
var _quiet := 0.0
var _id := PackedInt32Array()


## `push` metres a second, given most to what is near `where`.
func _init(bones: Skeleton3D, world: Transform3D, speed: Vector3, push: Vector3, where: Vector3) -> void:
	drift=speed
	for n: String in NAMES:
		var i := bones.find_bone(n)
		_id.append(i)
		var pose := bones.get_bone_global_pose(i)
		at.append(world * (pose * Vector3(0, 0.16, 0.02) if n == "Head" else pose.origin))
	for i in at.size():
		var near := clampf(1.25 - at[i].distance_to(where) * 1.1, 0.22, 1.0)
		was.append(at[i] - (speed + push * near / sqrt(HEAVY[i] * 0.5)) * STEP)
	for s: Array in STICKS: _long.append(at[s[0]].distance_to(at[s[1]]))


func tick(dt: float, space: PhysicsDirectSpaceState3D) -> void:
	_owed = minf(_owed + dt, STEP * 5.0)
	while _owed >= STEP and not done:
		_owed -= STEP
		_step(space)


func _step(space: PhysicsDirectSpaceState3D) -> void:
	time += STEP
	var most := 0.0
	for i in at.size():
		var v := (at[i] - was[i]) * 0.992
		# Nothing in a body goes faster than a fall from a roof.
		v = v.limit_length(14.0 * STEP)
		was[i] = at[i]
		at[i] += v + Vector3(0, -9.8 * STEP * STEP, 0)
	for k in TURNS:
		for s in STICKS.size():
			var a: int = STICKS[s][0]
			var b: int = STICKS[s][1]
			_hold(a, b, _long[s])
		for s: Array in APART:
			var separation: float = s[2]
			if fitted:
				if s[0] in [SL, SR]: separation = .166
				if s[0] in [HL, HR]: separation = .261
			if at[s[0]].distance_to(at[s[1]]) < separation: _hold(s[0], s[1], separation)
		if support:support.relax(self)
		_joints()
	for i in at.size():
		_meet(i, space)
		most = maxf(most, at[i].distance_to(was[i]) / STEP)
	_quiet = _quiet + STEP if most < STILL * 6.0 and time > 0.5 else 0.0
	if _quiet > 0.35 or time > MOST: done = true


func _hold(a: int, b: int, long: float) -> void:
	var d := at[b] - at[a]
	var now := d.length()
	if now < 0.0001: return
	var off := d * ((now - long) / now)
	var share: float = HEAVY[b] / (HEAVY[a] + HEAVY[b])
	at[a] += off * share
	at[b] -= off * (1.0 - share)


## Knees bend forward and elbows back.
func _joints() -> void:
	var hips := _basis(at[HL] - at[HR], at[C] - at[P])
	var chest := _basis(at[SL] - at[SR], at[N] - at[C])
	for row: Array in [[HL, KL, AL, hips.z], [HR, KR, AR, hips.z], [SL, EL, WL, -chest.z], [SR, ER, WR, -chest.z]]:
		# An elbow in a closed guard can be well in front of the
		# ribcage. Its hinge follows the humerus, not the chest.
		if fitted and row[1] in [EL, ER]: continue
		var on := Geometry3D.get_closest_point_to_segment(at[row[1]], at[row[0]], at[row[2]])
		var wrong: float = (at[row[1]] - on).dot(row[3])
		if wrong < 0.0:
			var adjust := -(row[3] as Vector3) * wrong
			if fitted:
				adjust *= .39
				# A pose correction must not manufacture a velocity.
				was[row[1]] += adjust
				at[row[1]] += adjust
			else:
				at[row[1]] += adjust * 1.2


func _meet(i: int, space: PhysicsDirectSpaceState3D) -> void:
	var r: float = FITTED[i] if fitted else THICK[i]
	var way := at[i] - was[i]
	var ask := PhysicsRayQueryParameters3D.create(was[i], at[i] + way.normalized() * r, 1)
	var hit := space.intersect_ray(ask)
	if hit.is_empty():
		# What lies still still has the ground under it.
		ask = PhysicsRayQueryParameters3D.create(at[i] + Vector3(0, 0.25, 0), at[i] - Vector3(0, r, 0), 1)
		hit = space.intersect_ray(ask)
		if hit.is_empty(): return
	var out: Vector3 = hit.normal
	var deep: float = r - (at[i] - hit.position).dot(out)
	if deep <= 0.0: return
	at[i] += out * minf(deep, 0.2)
	var v := at[i] - was[i]
	var along := v - out * v.dot(out)
	# It does not bounce, and it soon stops sliding.
	was[i] = at[i] - along * 0.55


static func _basis(left: Vector3, up: Vector3) -> Basis:
	var y := up.normalized()
	var z := left.cross(y)
	z = z.normalized() if z.length() > 0.001 else Vector3.FORWARD
	return Basis(y.cross(z), y, z)


## Lays the bones along the points. `world` is where the skeleton is.
func pose(bones: Skeleton3D, world: Transform3D) -> void:
	var back := world.affine_inverse()
	var p := PackedVector3Array()
	for q in at: p.append(back * q)
	var hips := _basis(p[HL] - p[HR], p[C] - p[P])
	var chest := _basis(p[SL] - p[SR], p[N] - p[C])
	var head := _basis(chest.x, p[H] - p[N])
	bones.set_bone_pose_position(_id[P], p[P])
	bones.set_bone_pose_rotation(_id[P], hips.get_rotation_quaternion())
	var last := hips
	var from := hips.get_rotation_quaternion()
	var to := chest.get_rotation_quaternion()
	for row: Array in [["Spine", 0.34], ["Spine1", 0.67], ["Spine2", 1.0]]:
		var b := Basis(from.slerp(to, row[1]))
		bones.set_bone_pose_rotation(bones.find_bone(row[0]), (last.inverse() * b).get_rotation_quaternion())
		last = b
	var neck := Basis(to.slerp(head.get_rotation_quaternion(), 0.5))
	bones.set_bone_pose_rotation(_id[N], (chest.inverse() * neck).get_rotation_quaternion())
	bones.set_bone_pose_rotation(_id[H], (neck.inverse() * head).get_rotation_quaternion())
	for row: Array in [["L", SL, EL, WL], ["R", SR, ER, WR]]:
		var clav := bones.find_bone(row[0] + " Clavicle")
		bones.set_bone_pose_rotation(clav, Quaternion.IDENTITY)
		var upper:Vector3=bones.get_bone_global_pose(_id[row[1]]).origin if fitted else p[row[1]]
		var arm := _limb(upper, p[row[2]], p[row[3]], bones, _id[row[2]], _id[row[3]], -chest.z, Vector3(0, 0, -1),fitted)
		bones.set_bone_pose_rotation(_id[row[1]], (chest.inverse() * (arm[0] as Basis)).get_rotation_quaternion())
		bones.set_bone_pose_rotation(_id[row[2]], ((arm[0] as Basis).inverse() * (arm[1] as Basis)).get_rotation_quaternion())
		bones.set_bone_pose_rotation(_id[row[3]], Quaternion.IDENTITY)
	for row: Array in [["L", HL, KL, AL], ["R", HR, KR, AR]]:
		var thigh:Vector3=bones.get_bone_global_pose(_id[row[1]]).origin if fitted else p[row[1]]
		var leg := _limb(thigh, p[row[2]], p[row[3]], bones, _id[row[2]], _id[row[3]], hips.z, Vector3(0, 0, 1),fitted)
		var up := (hips.inverse() * (leg[0] as Basis)).get_rotation_quaternion()
		var low := ((leg[0] as Basis).inverse() * (leg[1] as Basis)).get_rotation_quaternion()
		bones.set_bone_pose_rotation(_id[row[1]], up)
		bones.set_bone_pose_rotation(_id[row[2]], low)
		bones.set_bone_pose_rotation(_id[row[3]], Quaternion(Vector3.RIGHT, 0.45))
		for cloth: Array in [["F", 0.9], ["B", 0.7]]:
			bones.set_bone_pose_rotation(bones.find_bone("Skirt " + row[0] + cloth[0]), Quaternion.IDENTITY.slerp(up, cloth[1]))
			bones.set_bone_pose_rotation(bones.find_bone("Hem " + row[0] + cloth[0]), Quaternion.IDENTITY.slerp(low, cloth[1]))


static func _limb(a: Vector3, b: Vector3, c: Vector3, bones: Skeleton3D, lower: int, end: int, pole: Vector3, rest_pole: Vector3, fit:=false) -> Array:
	var on := Geometry3D.get_closest_point_to_segment(b, a, c)
	var side := b - on
	# Straight, it keeps the side the joint has by nature.
	side = pole.lerp(side.normalized(), clampf(side.length() / 0.05, 0.0, 1.0)) if side.length() > 0.001 else pole
	var one := bones.get_bone_rest(lower).origin
	var two := bones.get_bone_rest(end).origin
	# A shoulder particle follows a rounded outline. The real socket
	# can be centimetres away. Solve from the rendered socket, keeping
	# the hand or heel at the point that actually touched the ground.
	if fit:
		var axis := a.direction_to(c)
		var l:=one.length()
		var m:=two.length()
		var d:=clampf(c.distance_to(a),absf(l-m)+.02,l+m-.001)
		var along:=(d*d+l*l-m*m)/(2.*d)
		var bend:=side.slide(axis)
		if bend.length_squared()<.0001:bend=pole.slide(axis)
		var mid:=a+axis*along
		var r:=sqrt(maxf(.0,l*l-along*along))
		var at_joint:=mid+bend.normalized()*r
		if at_joint.y < b.y-.019:
			# Roll around the shoulder-wrist axis until the elbow
			# clears the surface its particle landed on.
			var up:=Vector3.UP.slide(axis)
			if up.length_squared()>.001:
				var v:=clampf((b.y-.019-mid.y)/maxf(.001,r*up.length()),-1.,1.)
				var out:=up.normalized()
				var across:=axis.cross(out)
				if across.dot(bend)<.0:across=-across
				var guide:=out*v+across*sqrt(maxf(.0,1.-v*v))
				at_joint=mid+guide*r
				side=guide
		b=at_joint
		c=a+axis*d
	return [_frame(b - a, side) * _frame(one, rest_pole).transposed(), _frame(c - b, side) * _frame(two, rest_pole).transposed()]


static func _frame(along: Vector3, pole: Vector3) -> Basis:
	var y := along.normalized()
	var x := y.cross(pole)
	x = x.normalized() if x.length() > 0.001 else y.cross(Vector3(0.3, 0.9, 0.1)).normalized()
	return Basis(x, y, x.cross(y))
