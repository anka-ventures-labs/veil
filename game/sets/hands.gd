extends RefCounted
## Hands on things, for scenes that are filmed close up. Everything is worked
## out from the thing to the hand and not from the body to the hand, so it holds
## for an arm of any length and for a shot of any length: say what is held and
## where, and the arm, the wrist and each finger follow.
##
## Call it from `perform`, after the pose of the seat, every frame.
const Joint := preload("res://people/v25/joints.gd")
const Grip := preload("res://people/v25/grip.gd")
## Half a finger, and how far the middle of a gripped bar is from the palm.
const SKIN := .0085
const DEEP := .0145
## How far a finger bends at its three joints at most, and what share of it the
## first and the last one take.
const MOST := [1.36, 1.62, 1.0]
const SHARE := [.72, .92, 1.10, 1.24]
## An open hand and one with nothing to do, in degrees from the modelled hand, for
## each joint of each finger. Every body was modelled with its hands at rest, so an
## open one is those fingers raised. All four go nearly alike: the skin between two
## fingers hangs on both, and tears into notches when they part.
const OPEN := [[-18., -4., 0.], [-20., -2., 0.], [-22., -2., 6.], [-23., -13., 14.]]
const LOOSE := [[2., 2., 0.], [2., 2., 0.], [0., 2., 0.], [-9., -4., 3.]]
## Degrees to the side of the thumb, spread.
const SPREAD := [3., 0., 0., 0.]
## The fitted bodies have the ends of the two middle fingers set too low, which
## shows as a step in a straight finger.
const STEP := .006
## No wrist bends further than this, in radians.
const WRIST := .82
const STEPS := 14
## The outside of the farmhouse bowl, [height, radius] from the foot up.
const BOWL := [[-.002, .050], [.014, .053], [.022, .068], [.041, .092], [.066, .112], [.092, .1235], [.106, .1262]]


## A bar along `way` through `at`: a rim, a tube, a strap, a thigh.
static func rod(at: Vector3, way: Vector3, r: float) -> Dictionary:
	var y := way.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < .9 else Vector3.BACK).normalized()
	return {"kind": 0, "at": Transform3D(Basis(x, y, x.cross(y)), at), "r": r}


## Something as good as level under a hand: cloth over a chest, a quilt.
static func flat(at: Vector3, out: Vector3) -> Dictionary:
	var shape := rod(at, out, 0.)
	shape.kind = 1
	return shape


static func bowl(at: Transform3D) -> Dictionary:
	return {"kind": 2, "at": at.orthonormalized(), "r": 0.}


# How far `q`, in the frame of the thing, is outside of it.
static func _off(kind: int, r: float, q: Vector3) -> float:
	if kind == 0: return Vector2(q.x, q.z).length() - r
	if kind == 1: return q.y
	var out := Vector2(q.x, q.z).length()
	if q.y < BOWL[0][0]: return Vector2(maxf(0., out - BOWL[0][1]), BOWL[0][0] - q.y).length()
	for i in BOWL.size() - 1:
		var low: Array = BOWL[i]
		var top: Array = BOWL[i + 1]
		if q.y > top[0]: continue
		var side := Vector2(top[1] - low[1], top[0] - low[0]).normalized()
		return (out - low[1]) * side.y - (q.y - low[0]) * side.x
	return Vector2(out - BOWL[-1][1], q.y - BOWL[-1][0]).length() if out > BOWL[-1][1] else 1.


## How low a thing goes at `z` along it: the underside of a stock, in its frame.
static func underside(m: MeshInstance3D, z: float) -> float:
	var low := INF
	for i in m.mesh.get_surface_count():
		for v: Vector3 in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if absf(v.x) < .03 and absf(v.z - z) < .05: low = minf(low, v.y)
	return low if low < INF else 0.


## Where the middle of the palm is, in the world.
static func palm(p: Node3D, side: String) -> Vector3:
	return p._world() * p._hand(side).origin


## A sleeve cut to the arm goes with the arm. Only a wide one hangs from it.
static func sleeves(p: Node3D) -> void:
	for side: String in ["L", "R"]:
		for part: String in ["Sleeve ", "Cuff "]:
			p._bones.set_bone_pose_rotation(p._bones.find_bone(part + side), Quaternion.IDENTITY)


# Brings the point `mine` of the hand to `at`. `turn` gives the way the hand
# looks for a forearm. The forearm takes its part of the roll, as everywhere.
static func _arm(p: Node3D, side: String, at: Vector3, mine: Vector3, turn: Callable, elbow: Vector3, w: float) -> void:
	var s: Skeleton3D = p._bones
	var a := s.find_bone(side + " UpperArm")
	var b := s.find_bone(side + " Forearm")
	var c := s.find_bone(side + " Hand")
	var target: Vector3 = p._world().affine_inverse() * at
	var base := s.get_bone_global_pose(a).origin
	var upper := s.get_bone_rest(b).origin
	var lower := s.get_bone_rest(c).origin
	var hand := s.get_bone_global_pose(c).basis.orthonormalized()
	var bone: Array
	for i in 8:
		bone = p.Fight._limb(base, target - hand * mine, upper, lower, elbow, Vector3.FORWARD)
		hand = turn.call(bone[1])
	var clav := s.get_bone_global_pose(s.get_bone_parent(a)).basis.orthonormalized()
	var wrist := ((bone[1] as Basis).inverse() * hand).get_rotation_quaternion()
	var part := share(p, side, wrist)
	for row: Array in [[a, (clav.inverse() * (bone[0] as Basis)).get_rotation_quaternion()], [b, ((bone[0] as Basis).inverse() * (bone[1] as Basis)).get_rotation_quaternion() * part], [c, part.inverse() * wrist]]:
		s.set_bone_pose_rotation(row[0], s.get_bone_pose_rotation(row[0]).slerp(row[1], w))


## What the forearm turns when the wrist is turned like this. All of it in the
## wrist wrings the skin there to a stalk.
static func share(p: Node3D, side: String, wrist: Quaternion) -> Quaternion:
	var bone: Vector3 = p._bones.get_bone_rest(p._bones.find_bone(side + " Hand")).origin.normalized()
	var thumb: Vector3 = p.Stock.facts.hands[side].own.y
	return Quaternion(bone, clampf(thumb.slide(bone).signed_angle_to((wrist * thumb).slide(bone), bone) * .7, -1.3, 1.3))


## A fist round a bar. `way` points where the thumb is. Returns how far the
## palm is from the place, which is nothing unless the arm is too short.
static func grip(p: Node3D, side: String, at: Vector3, way: Vector3, r: float, elbow: Vector3, memo: Dictionary, straight := false) -> float:
	var h: Dictionary = p.Stock.facts.hands[side]
	var line: Vector3 = (p._world().affine_inverse().basis * way).normalized()
	_arm(p, side, at, h.palm + h.side * (r - DEEP), func(arm: Basis) -> Basis: return Joint.hold(arm, h.own, line, straight), elbow, 1.)
	close(p, side, rod(at, way, r), 1., memo)
	_thumb(p, side, 1.)
	return (p._world() * (p._bones.get_bone_global_pose(p._bones.find_bone(side + " Hand")) * (h.palm + h.side * (r - DEEP)))).distance_to(at)


## The palm laid on a surface at `at`, whose outside is `out`, with the fingers
## along `along`. `thing` is what the fingers close on, up to `most`; without one
## the hand is open in the air, and `most` is how far it is at rest (`ease`).
static func lay(p: Node3D, side: String, at: Vector3, out: Vector3, along: Vector3, thing: Dictionary, most: float, elbow: Vector3, memo: Dictionary, w := 1.) -> float:
	var h: Dictionary = p.Stock.facts.hands[side]
	var into: Basis = p._world().affine_inverse().basis.orthonormalized()
	var n := (into * out).normalized()
	var f := (into * along).slide(n).normalized()
	var mine: Vector3 = (h.side as Vector3).slide(h.f).normalized()
	var wish := Basis(f, -n, f.cross(-n)) * Basis(h.f, mine, (h.f as Vector3).cross(mine)).transposed()
	var skin: Vector3 = h.palm - h.side * DEEP
	_arm(p, side, at, skin, func(arm: Basis) -> Basis: return Joint.wrist(arm, h.own, wish, WRIST), elbow, w)
	if thing.is_empty():
		# An open hand in the air, on nothing.
		rest(p, side, most)
		_thumb(p, side, .10)
		return 0.
	if w < 1.: rest(p, side, 1.)
	if w > 0.: close(p, side, thing, most, memo, w)
	_thumb(p, side, _outside(p, side, thing, .22 * most))
	return (p._world() * (p._bones.get_bone_global_pose(p._bones.find_bone(side + " Hand")) * skin)).distance_to(at)


## On his own thigh, as people sit.
static func lap(p: Node3D, side: String, memo: Dictionary, far := .70, thick := .088, w := 1.) -> void:
	var s: Skeleton3D = p._bones
	var to: Transform3D = p._world()
	var hip: Vector3 = to * s.get_bone_global_pose(s.find_bone(side + " Thigh")).origin
	var knee: Vector3 = to * s.get_bone_global_pose(s.find_bone(side + " Calf")).origin
	var way := (knee - hip).normalized()
	var over := Vector3.UP.slide(way).normalized()
	var r: float = thick * to.basis.get_scale().y
	var on := hip.lerp(knee, far)
	var out := (over + to.basis.x.normalized() * (.22 if side == "L" else -.22)).normalized()
	var across := to.basis.x.normalized() * (-.26 if side == "L" else .26)
	lay(p, side, on + out * r, out, way + across, rod(on, way, r), .62, Vector3(.62 if side == "L" else -.62, -.62, -.62), memo, w)


## A hand with nothing to do: from 0, open, to 1, at rest.
static func ease(p: Node3D, side: String, how := 1.) -> void:
	rest(p, side, how)


static func rest(p: Node3D, side: String, how: float) -> void:
	var s: Skeleton3D = p._bones
	var fold := _fold(p, side)
	var over := _over(p, side)
	for f in 4:
		var id := s.find_bone("%s Finger%d" % [side, f + 1])
		for j in 3: s.set_bone_pose_rotation(id + j, Quaternion(fold, deg_to_rad(lerpf(OPEN[f][j], LOOSE[f][j], how))))
		s.set_bone_pose_rotation(id, Quaternion(over, deg_to_rad(SPREAD[f]) * lerpf(1., .2, how)) * s.get_bone_pose_rotation(id))
	_ends(p, side, 1. - how)
	_thumb(p, side, .16 * how)


# The ends of the two middle fingers, in line with them when the hand is open.
static func _ends(p: Node3D, side: String, open: float) -> void:
	if p._v25_grips.is_empty(): return
	var s: Skeleton3D = p._bones
	var up := _over(p, side) * (STEP if _over(p, side).dot(p.Stock.facts.hands[side].palm) < 0. else -STEP)
	for f: int in [2, 3]:
		var id := s.find_bone("%s Finger%d" % [side, f]) + 2
		s.set_bone_pose_position(id, s.get_bone_rest(id).origin + up * open)


# As far across the palm as `how`, or less, or away from it, until the thumb
# is outside of the thing, or as far out of it as it gets.
static func _outside(p: Node3D, side: String, thing: Dictionary, how: float) -> float:
	var s: Skeleton3D = p._bones
	var id := s.find_bone(side + " Finger0")
	var to: Transform3D = (thing.at as Transform3D).affine_inverse() * p._world()
	var tip := s.get_bone_rest(id + 2).origin.normalized() * .024
	var best := how
	var most := -INF
	while how > (.0 if thing.kind == 0 else -.3):
		_thumb(p, side, how)
		var one: Vector3 = to * s.get_bone_global_pose(id + 1).origin
		var two: Vector3 = to * s.get_bone_global_pose(id + 2).origin
		var end: Vector3 = to * (s.get_bone_global_pose(id + 2) * tip)
		var clear := minf(_off(thing.kind, thing.r, two), minf(_off(thing.kind, thing.r, end), _off(thing.kind, thing.r, (one + two) * .5)))
		if clear > most:
			most = clear
			best = how
		if clear > SKIN: break
		how -= .07
	return best


static func _thumb(p: Node3D, side: String, how: float) -> void:
	var s: Skeleton3D = p._bones
	var id := s.find_bone(side + " Finger0")
	if p._v25_grips.is_empty(): # not one of the fitted bodies
		for i in 3: s.set_bone_pose_rotation(id + i, Quaternion(_fold(p, side), [.3, .5, .5][i] * how))
		return
	var row: Array = p._v25_grips[0 if side == "L" else 1]
	for i in 3:
		var q: Quaternion = row[2 + i]
		s.set_bone_pose_rotation(id + i, Quaternion(q.get_axis(), q.get_angle() * how) if q.get_angle() > .001 else q)


# The axis the fingers spread about, toward the thumb.
static func _over(p: Node3D, side: String) -> Vector3:
	var along: Vector3 = p._bones.get_bone_rest(p._bones.find_bone(side + " Finger2")).origin.normalized()
	var thumb: Vector3 = (p._bones.get_bone_rest(p._bones.find_bone(side + " Finger1")).origin - p._bones.get_bone_rest(p._bones.find_bone(side + " Finger4")).origin).slide(along)
	return along.cross(thumb).normalized()


# The axis the fingers bend about, toward the palm.
static func _fold(p: Node3D, side: String) -> Vector3:
	var along: Vector3 = p._bones.get_bone_rest(p._bones.find_bone(side + " Finger2")).origin.normalized()
	return along.cross((p.Stock.facts.hands[side].palm as Vector3).slide(along)).normalized()


## Closes each finger until it lies on the thing: the whole finger first, then
## what is beyond the joint that has touched. A hand that has not moved on the
## thing since the last time keeps its fingers.
## `w` is how much of it there is: the rest is what the fingers did before.
static func close(p: Node3D, side: String, thing: Dictionary, most: float, memo: Dictionary, w := 1.) -> void:
	var s: Skeleton3D = p._bones
	var hand := s.find_bone(side + " Hand")
	var to: Transform3D = (thing.at as Transform3D).affine_inverse() * p._world() * s.get_bone_global_pose(hand)
	var kept: Array = memo.get(side, [])
	if kept.is_empty() or kept[0] != most or kept[1] != thing.kind or not _same(kept[2], to):
		kept = [most, thing.kind, to, _closed(p, side, thing, most, to)]
		memo[side] = kept
	var fold := _fold(p, side)
	var over := _over(p, side)
	_ends(p, side, _flat(most) * w)
	for f in 4:
		var id := s.find_bone("%s Finger%d" % [side, f + 1])
		for j in 3:
			var q := Quaternion(fold, kept[3][f * 3 + j])
			if j == 0: q = Quaternion(over, deg_to_rad(SPREAD[f]) * _flat(most)) * q
			s.set_bone_pose_rotation(id + j, q if w >= 1. else s.get_bone_pose_rotation(id + j).slerp(q, w))


# How much of an open hand it is that closes only so far.
static func _flat(most: float) -> float:
	return smoothstep(.65, .35, most)


static func _same(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_squared_to(b.origin) < .000001 and a.basis.x.distance_squared_to(b.basis.x) < .0001 and a.basis.y.distance_squared_to(b.basis.y) < .0001


static func _closed(p: Node3D, side: String, thing: Dictionary, most: float, to: Transform3D) -> PackedFloat32Array:
	var s: Skeleton3D = p._bones
	var fold := _fold(p, side)
	var flat_ := _flat(most)
	var out := PackedFloat32Array()
	for f in 4:
		# Laid on a thing, a finger starts open and bends at every joint alike. Round
		# a thing it starts as it is, and goes as far as it must.
		var open := Vector3(OPEN[f][0], OPEN[f][1], OPEN[f][2]) * (PI / 180.)
		var id := s.find_bone("%s Finger%d" % [side, f + 1])
		var from := s.get_bone_rest(id).origin
		var one := s.get_bone_rest(id + 1).origin
		var two := s.get_bone_rest(id + 2).origin
		var tip := two.normalized() * .021
		var bend := Vector3(-.12, 0, 0).lerp(open, flat_)
		for first in 3:
			for k in STEPS:
				var next := bend
				for j in range(first, 3): next[j] = maxf(next[j], minf(MOST[j] * most * lerpf(1., SHARE[f], .25) + open[j] * flat_, next[j] + MOST[j] * most / STEPS))
				if next == bend: break
				var a := Quaternion(fold, next.x)
				var b := Quaternion(fold, next.x + next.y)
				var c := Quaternion(fold, next.x + next.y + next.z)
				var p1 := from + a * one
				var p2 := p1 + b * two
				var p3 := p2 + c * tip
				var near := INF
				for q: Vector3 in ([p1, (p1 + p2) * .5, p2, p3] if first == 0 else [(p1 + p2) * .5, p2, p3] if first == 1 else [(p2 + p3) * .5, p3]):
					near = minf(near, _off(thing.kind, thing.r, to * q))
				if near < SKIN: break
				bend = next
		out.append_array([bend.x, bend.y, bend.z])
	return out
