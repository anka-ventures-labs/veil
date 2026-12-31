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
## Where somebody stands whom he falls against and not through, or INF.
var beside := Vector3.INF
## Let down and not struck: he goes slack at full length, not in a heap.
var slack := false
## What moves less for the same blow.
const HEAVY := [3.0, 3.0, 1.5, 1.2, 1.6, 1.6, 0.7, 0.7, 0.5, 0.5, 2.2, 2.2, 1.3, 1.3, 0.8, 0.8]
const STICKS := [[P, C], [C, N], [N, H], [SL, SR], [C, SL], [C, SR], [N, SL], [N, SR], [P, HL], [P, HR], [HL, HR], [C, HL], [C, HR], [SL, HR], [SR, HL], [SL, HL], [SR, HR], [P, SL], [P, SR],
	[SL, EL], [SR, ER], [EL, WL], [ER, WR], [HL, KL], [HR, KR], [KL, AL], [KR, AR]]
## These may bend towards one another, but not nearer than this.
const APART := [[H, P, 0.56], [SL, WL, 0.24], [SR, WR, 0.24], [HL, AL, 0.36], [HR, AR, 0.36], [KL, KR, 0.13], [AL, AR, 0.11], [WL, C, 0.20], [WR, C, 0.20], [H, C, 0.24], [KL, C, 0.26], [KR, C, 0.26]]

## What else of a fitted body keeps clear of itself: no hand in the face or in
## the belly, no elbow in the ribs.
const CLEAR := [[H, WL, 0.21], [H, WR, 0.21], [H, EL, 0.19], [H, ER, 0.19], [P, WL, 0.20], [P, WR, 0.20], [C, EL, 0.21], [C, ER, 0.21], [WL, WR, 0.13]]
## Legs never do the splits: how far knees and ankles part at most, struck and
## gone slack.
const WIDE := [[KL, KR, 0.62, 0.32], [AL, AR, 0.85, 0.42]]
## Sticks that rest on an edge between their ends, and how thick they are there.
const BEAMS := [[N, H, 0.13], [P, C, 0.15], [HL, KL, 0.08], [HR, KR, 0.08], [KL, AL, 0.07], [KR, AR, 0.07],
	[SL, EL, 0.075], [SR, ER, 0.075], [EL, WL, 0.06], [ER, WR, 0.06]]
## The bones of a trunk curve between the points and hang so far under them on a
## level floor. Bent over steps they would hang lower, and into the stone.
const SAG := 0.055

var done := false
var time := 0.0
var at := PackedVector3Array()
var was := PackedVector3Array()
var _long := PackedFloat32Array()
var _owed := 0.0
var _quiet := 0.0
var _id := PackedInt32Array()
## Where the skull was last drawn, and how high the ground is under it.
var _skull := Vector3.INF
var _floor := -INF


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


## Clear of whatever is higher than he was laid, all of him together, so that he
## comes down on it and not out of it.
func lift(space: PhysicsDirectSpaceState3D) -> void:
	var by := 0.0
	for i in at.size():
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at[i] + Vector3(0, 1.2, 0), at[i], 1))
		if hit: by = maxf(by, hit.position.y + (FITTED[i] if fitted else THICK[i]) - at[i].y)
	for i in at.size():
		at[i].y += by
		was[i].y += by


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
	# Hips and knees open while he sinks, and never all at once. Whoever is
	# struck or falls far folds first, but does not stay folded in half.
	var open := smoothstep(0.1, 1.1, time) if slack else smoothstep(0.5, 1.4, time)
	var hip := (_long[11] + _long[23]) * (0.87 if slack else 0.76)
	var knee := (_long[23] + _long[25]) * (0.8 if slack else 0.66)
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
				if s[0] in [KL, KR] and s[1] == C: separation = lerpf(.40, hip, open)
				if s[1] in [AL, AR] and s[0] in [HL, HR]: separation = lerpf(.261, knee, open)
			if at[s[0]].distance_to(at[s[1]]) < separation: _hold(s[0], s[1], separation)
		if fitted:
			for s: Array in CLEAR:
				if at[s[0]].distance_to(at[s[1]]) < s[2]: _hold(s[0], s[1], s[2])
			for s: Array in WIDE:
				var most_apart: float = lerpf(s[2], s[3], open if slack else 0.0)
				if at[s[0]].distance_to(at[s[1]]) > most_apart: _hold(s[0], s[1], most_apart)
		if support:support.relax(self)
		_joints()
	if fitted:
		_arms()
		_topple()
		for s: Array in BEAMS: _bridge(s[0], s[1], s[2], space)
		if _skull != Vector3.INF:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(_skull + Vector3(0, 0.3, 0), _skull - Vector3(0, 0.3, 0), 1))
			_floor = hit.position.y if hit else -INF
	for i in at.size():
		if beside != Vector3.INF:
			var off := (at[i] - beside) * Vector3(1, 0, 1)
			if off.length() < 0.28 and off.length() > 0.001:
				# Moved and not shoved: it gives him no speed.
				var by := off.normalized() * minf(0.28 - off.length(), 0.012)
				at[i] += by
				was[i] += by
		_meet(i, space)
		most = maxf(most, at[i].distance_to(was[i]) / STEP)
	_quiet = _quiet + STEP if most < STILL * 6.0 and time > 0.5 else 0.0
	if (_quiet > 0.35 and (not fitted or open >= 1.0)) or time > MOST: done = true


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
	if fitted:
		# No thigh goes further back than this past the hip.
		for leg: Array in [[HL, KL, AL], [HR, KR, AR]]:
			var lack := -0.14 - (at[leg[1]] - at[leg[0]]).dot(hips.z)
			if lack <= 0.0: continue
			var by := hips.z * minf(lack * 0.3, 0.02)
			for part: int in [leg[1], leg[2]]:
				at[part] += by
				was[part] += by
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


## An arm thrown up past the head goes out to its own side, not over the face.
func _arms() -> void:
	var chest := _basis(at[SL] - at[SR], at[N] - at[C])
	for row: Array in [[SL, EL, WL, 1.0], [SR, ER, WR, -1.0]]:
		var out: Vector3 = chest.x * row[3]
		for part: int in [row[1], row[2]]:
			var from: Vector3 = at[part] - at[row[0]]
			var high := smoothstep(0.0, 0.16, from.dot(chest.y))
			var lack := (from.dot(chest.y) * 0.35 - from.dot(out)) * high
			if lack <= 0.0: continue
			var by := out * minf(lack * 0.25, 0.02)
			at[part] += by
			was[part] += by


## Nobody without his senses stays sitting, propped on his own knees.
func _topple() -> void:
	if time < 0.7: return
	var trunk := at[C] - at[P]
	var upright := smoothstep(0.4, 0.7, trunk.normalized().y)
	if upright <= 0.0: return
	var aside := (at[HL] - at[HR]) * Vector3(1, 0, 1)
	if aside.length() < 0.05: return
	aside = aside.normalized() * (1.0 if trunk.dot(aside) >= 0.0 else -1.0)
	for i: int in [C, N, H, SL, SR]: at[i] += aside * 0.0016 * upright


## The edge of a step or a bench holds up what lies across it.
func _bridge(a: int, b: int, r: float, space: PhysicsDirectSpaceState3D) -> void:
	var on := (at[a] + at[b]) * 0.5
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(on + Vector3(0, 0.25, 0), on - Vector3(0, r, 0), 1))
	if hit.is_empty() or hit.normal.y < 0.5: return
	var by := Vector3(0, minf(r - (on.y - hit.position.y), 0.05), 0)
	if by.y <= 0.0: return
	for i: int in [a, b]:
		at[i] += by
		was[i] += by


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
	var up := (back.basis * Vector3.UP).normalized()
	if fitted:
		var end := hips * bones.get_bone_rest(bones.find_bone("Spine")).origin
		for row: Array in [["Spine1", 0.34], ["Spine2", 0.67]]: end += Basis(from.slerp(to, row[1])) * bones.get_bone_rest(bones.find_bone(row[0])).origin
		var low := (p[C] - p[P] - end).dot(up) - SAG
		if low > 0.0:
			from = Quaternion(end.normalized(), (end + up * low).normalized()) * from
			hips = Basis(from)
			bones.set_bone_pose_rotation(_id[P], from)
			last = hips
		# No neck bends further back or aside than this.
		var bent := to.angle_to(head.get_rotation_quaternion())
		if bent > 0.85: head = Basis(to.slerp(head.get_rotation_quaternion(), 0.85 / bent))
	for row: Array in [["Spine", 0.34], ["Spine1", 0.67], ["Spine2", 1.0]]:
		var b := Basis(from.slerp(to, row[1]))
		bones.set_bone_pose_rotation(bones.find_bone(row[0]), (last.inverse() * b).get_rotation_quaternion())
		last = b
	var neck := Basis(to.slerp(head.get_rotation_quaternion(), 0.5))
	if fitted:
		var skull := bones.get_bone_rest(_id[H]).origin
		var there: Vector3 = bones.get_bone_global_pose(_id[C]) * bones.get_bone_rest(_id[N]).origin + neck * skull
		var low := (p[N].lerp(p[H], skull.length() / (skull.length() + 0.16)) - there).dot(up) - SAG
		if _floor > -INF: low = maxf(low, _floor + 0.09 - (world * there).y)
		if low > 0.0:
			# Raised by just so much, the neck being as long as it is.
			var now := neck * skull
			var high := minf(now.dot(up) + low, skull.length() * 0.95)
			var flat := now.slide(up)
			flat = flat.normalized() if flat.length() > 0.001 else chest.y.slide(up).normalized()
			neck = Basis(Quaternion(now.normalized(), (flat * sqrt(maxf(0.0, skull.length_squared() - high * high)) + up * high).normalized())) * neck
		_skull = world * (bones.get_bone_global_pose(_id[C]) * bones.get_bone_rest(_id[N]).origin + neck * skull)
	bones.set_bone_pose_rotation(_id[N], (chest.inverse() * neck).get_rotation_quaternion())
	bones.set_bone_pose_rotation(_id[H], (neck.inverse() * head).get_rotation_quaternion())
	_cloak(bones, chest, up)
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
		var high := (hips.inverse() * (leg[0] as Basis)).get_rotation_quaternion()
		var low := ((leg[0] as Basis).inverse() * (leg[1] as Basis)).get_rotation_quaternion()
		bones.set_bone_pose_rotation(_id[row[1]], high)
		bones.set_bone_pose_rotation(_id[row[2]], low)
		bones.set_bone_pose_rotation(_id[row[3]], Quaternion(Vector3.RIGHT, 0.45))
		# Cloth goes with a shin that lies, and does not stand up with one that
		# points into the air.
		var falls := 1.0 - smoothstep(0.1, 0.6, p[row[2]].direction_to(p[row[3]]).dot(up))
		for cloth: Array in [["F", 0.9], ["B", 0.7]]:
			bones.set_bone_pose_rotation(bones.find_bone("Skirt " + row[0] + cloth[0]), Quaternion.IDENTITY.slerp(high, cloth[1]))
			bones.set_bone_pose_rotation(bones.find_bone("Hem " + row[0] + cloth[0]), Quaternion.IDENTITY.slerp(low, cloth[1] * falls))


## A cloak falls along the back, and past the hips onto the ground. Kept as it
## was in the last step before the fall it would stand out like a board.
func _cloak(bones: Skeleton3D, chest: Basis, up: Vector3) -> void:
	var one := bones.find_bone("Cloak 1")
	var two := bones.find_bone("Cloak 2")
	if one < 0 or two < 0: return
	# On his back he lies on it.
	var free := smoothstep(-0.4, 0.4, -chest.z.dot(up))
	var hang := (-chest.y - up * 1.1 * free).normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(-chest.y, hang), 0.9)
	bones.set_bone_pose_rotation(one, bones.get_bone_pose_rotation(one).slerp(Quaternion.IDENTITY, 0.2))
	bones.set_bone_pose_rotation(two, bones.get_bone_pose_rotation(two).slerp((chest.inverse() * Basis(turn) * chest).get_rotation_quaternion(), 0.2))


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
