extends RefCounted
## How somebody sits on a horse, gets on it and off it. Every pose is worked
## out in the world from where the horse has its saddle, stirrups and reins at
## that moment, and person.gd lays the bones along it: seat, hands and feet are
## on the thing itself, whatever the horse does. Knows nothing of the game.
##
##   person.seat = func() -> Dictionary: return Ride.sit(horse, {...})
##   person.seat = Callable()       and he stands on his own feet again
##
## A pose: hip (the pelvis), L and R (wrists), lf and rf (ankles), all world
## points; ahead (the way his body looks, radians), turn, lean, twist, nod; le,
## re, lk, rk (which way elbows and knees point, in his own frame); w (0 the
## motion he was in, 1 this); upper (a motion for chest and arms over it) and
## wring (chest turned to the left, radians, after all else).

## Seconds from the ground into the saddle, and back.
const UP := 1.25
const DOWN := 0.95
## The ankle over the sole and behind the ball of the foot, the wrist behind the fist.
const ANKLE := Vector3(0, 0.105, 0.075)
const FIST := 0.085

## Getting on from the near side. [time, hip, turned towards the horse, lean,
## near foot, far foot, near hand, far hand]. x out to the side he comes from,
## z towards the tail, y over the back of the horse, or over the ground for
## feet with "g". S is the stirrup, R the rein, C the seat itself.
const KEYS := [
	[0.00, [0.62, "g0.94", 0.06], 0.95, 0.05, [0.56, "g0.1", -0.12], [0.72, "g0.1", 0.18], [0.12, 0.13, -0.34], [0.14, 0.10, 0.20]],
	[0.20, [0.56, "g0.88", 0.08], 1.05, 0.28, "S", [0.68, "g0.1", 0.24], [0.06, 0.15, -0.34], [0.08, 0.12, 0.20]],
	[0.44, [0.40, -0.10, 0.04], 0.95, 0.62, "S", [0.62, -0.72, 0.42], [0.04, 0.15, -0.34], [0.06, 0.12, 0.18]],
	[0.66, [0.21, 0.24, -0.02], 0.42, 0.72, "S", [0.10, 0.16, 0.66], [0.04, 0.15, -0.34], [0.02, 0.12, 0.06]],
	[0.82, [0.05, 0.19, -0.02], 0.10, 0.50, "S", [-0.34, 0.02, 0.38], [0.04, 0.16, -0.36], [-0.04, 0.15, -0.30]],
	[1.00, "C", 0.0, 0.12, "S", "S", "R", "R"]]


## At rest in the saddle and in every gait. `o`: speed, turn (radians a second),
## and what the arms do: aim (a world direction for a gun in the right hand),
## upper, wring, kick (-1 to 1: a foot to that side), low (0 to 1: bent over the
## neck), swing (seconds, for what goes on by itself).
static func sit(h: Node3D, o := {}) -> Dictionary:
	var seat: Transform3D = h.saddle()
	var b := seat.basis.orthonormalized()
	var yaw := b.get_euler().y
	var flat := Basis(Vector3.UP, yaw)
	var speed: float = o.get("speed", 0.0)
	var fast := smoothstep(7.5, 12.0, speed)
	var low: float = maxf(o.get("low", 0.0), fast * 0.75)
	# Well back in the saddle, and out of it at a gallop.
	var hip := seat.origin + flat * Vector3(0, 0.055 * fast, 0.045 - 0.09 * fast)
	# He leans into a turn, and forward with the pace. Uphill he bends to the neck.
	var slope := asin(clampf(-b.z.y, -0.6, 0.6))
	var lean := 0.05 + 0.12 * smoothstep(2.0, 6.0, speed) + 0.60 * low + maxf(0.0, slope) * 0.7 + minf(0.0, slope) * 0.6
	var out := {"hip": hip, "ahead": yaw, "turn": 0.0, "lean": lean, "twist": 0.0, "nod": -0.05 - 0.10 * low, "tilt": 0.0, "w": 1.0, "wring": o.get("wring", 0.0), "upper": o.get("upper", ""),
		"L": _wrist(h, -1.0, flat), "R": _wrist(h, 1.0, flat), "le": Vector3(0.55, -1, -0.55), "re": Vector3(-0.55, -1, -0.55),
		"lf": h.stirrup(-1) + flat * ANKLE, "rf": h.stirrup(1) + flat * ANKLE, "lk": Vector3(0.62, 0.2, 1), "rk": Vector3(-0.62, 0.2, 1), "fist": 0.85}
	if o.has("aim"):
		var way: Vector3 = o.aim
		var near := wrapf(atan2(-way.x, -way.z) - yaw, -PI, PI)
		out.twist = clampf(near * 0.62, -1.15, 1.15)
		var shoulder := hip + Vector3(0, 0.50, 0) + Basis(Vector3.UP, yaw + out.twist) * Vector3(0.17, 0, -0.06)
		out.R = shoulder + way.normalized() * 0.47 + Vector3(0, 0.02, 0)
		out.re = Vector3(-0.8, -1, 0)
		out.lean = minf(out.lean, 0.18)
	if absf(o.get("kick", 0.0)) > 0.01:
		var k: float = o.kick
		out["lf" if k < 0.0 else "rf"] = hip + flat * Vector3((0.32 + 0.62 * absf(k)) * signf(k), -0.55 + 0.42 * absf(k), -0.12)
		out.tilt = -0.15 * k
	return out


static func _wrist(h: Node3D, side: float, flat: Basis) -> Vector3:
	return h.rein(side) + flat * Vector3(0.012 * side, 0.03, FIST)


## Part of the way up, `k` 0 on the ground beside it to 1 in the saddle, from
## the side `way`: -1 left, 1 right.
static func climb(h: Node3D, way: float, k: float) -> Dictionary:
	k = clampf(k, 0.0, 1.0)
	var i := 0
	while i < KEYS.size() - 2 and KEYS[i + 1][0] < k: i += 1
	var a: Array = KEYS[i]
	var z: Array = KEYS[i + 1]
	var w := smoothstep(0.0, 1.0, (k - float(a[0])) / (float(z[0]) - float(a[0])))
	var end := sit(h)
	var at := func(key: Array, j: int, side: float) -> Vector3: return _point(h, key[j], way, side, end, j)
	var near := way
	var hip: Vector3 = (at.call(a, 1, near) as Vector3).lerp(at.call(z, 1, near), w)
	var out := end.duplicate()
	out.hip = hip
	# Towards the horse: from its left side he looks to the right.
	out.turn = lerpf(a[2], z[2], w) * way
	out.lean = lerpf(a[3], z[3], w)
	out.nod = -0.12
	out.w = smoothstep(0.0, 0.10, k)
	var one := "L" if near < 0.0 else "R"
	var two := "R" if near < 0.0 else "L"
	out[one.to_lower() + "f"] = (at.call(a, 4, near) as Vector3).lerp(at.call(z, 4, near), w)
	out[two.to_lower() + "f"] = (at.call(a, 5, -near) as Vector3).lerp(at.call(z, 5, -near), w)
	out[one] = (at.call(a, 6, near) as Vector3).lerp(at.call(z, 6, near), w)
	out[two] = (at.call(a, 7, -near) as Vector3).lerp(at.call(z, 7, -near), w)
	out.fist = 0.75
	if k < 0.75: out[two.to_lower() + "k"] = Vector3(0.3 * -signf(way) * -1.0, 0.0, 1)
	return out


static func _point(h: Node3D, what: Variant, way: float, side: float, end: Dictionary, j: int) -> Vector3:
	var limb := "L" if side < 0.0 else "R"
	if what is String: return end.hip if what == "C" else (end[limb.to_lower() + "f"] if what == "S" else end[limb])
	var here: Transform3D = h.global_transform
	var flat := Basis(Vector3.UP, end.ahead)
	var seat: Vector3 = h.saddle().origin
	var at: Vector3 = Vector3(seat.x, 0, seat.z) + flat * Vector3(float(what[0]) * way, 0, what[2])
	if what[1] is String: at.y = here.origin.y + float((what[1] as String).substr(1))
	else: at.y = seat.y + float(what[1])
	return at


## On the bench of a cart, `at` where the pelvis is, looking along its -Z. Feet
## on the board before him, the reins in both hands.
static func bench(at: Transform3D, k := 1.0, way := -1.0, ground := 0.0) -> Dictionary:
	var b := at.basis.orthonormalized()
	var yaw := b.get_euler().y
	var flat := Basis(Vector3.UP, yaw)
	var o := at.origin
	var out := {"hip": o, "ahead": yaw, "turn": 0.0, "lean": 0.16, "twist": 0.0, "nod": 0.0, "w": 1.0,
		"L": o + flat * Vector3(-0.11, 0.24, -0.36), "R": o + flat * Vector3(0.11, 0.24, -0.36), "le": Vector3(0.6, -1, -0.4), "re": Vector3(-0.6, -1, -0.4),
		"lf": o + flat * Vector3(-0.15, -0.36, -0.50), "rf": o + flat * Vector3(0.15, -0.36, -0.52), "lk": Vector3(0.25, 0.6, 1), "rk": Vector3(-0.25, 0.6, 1), "fist": 0.85}
	if k >= 1.0: return out
	# Up over the wheel: a foot on it, a hand on the board, and round into the seat.
	var foot := Vector3(o.x, ground, o.z) + flat * Vector3(1.12 * way, 0, -0.1)
	var w := smoothstep(0.0, 1.0, k)
	var hip := foot + Vector3(0, 0.94, 0)
	out.hip = hip.lerp(o, w) + Vector3(0, 0.26 * sin(PI * w), 0)
	out.turn = 1.1 * way * (1.0 - w)
	out.lean = 0.16 + 0.5 * sin(PI * w)
	out.w = smoothstep(0.0, 0.12, k)
	var near := "lf" if way < 0.0 else "rf"
	var far := "rf" if way < 0.0 else "lf"
	out[near] = (foot + flat * Vector3(0.0, 0.1, -0.12)).lerp(out[near], smoothstep(0.05, 0.5, k)) + Vector3(0, 0.2 * sin(PI * smoothstep(0.05, 0.5, k)), 0)
	out[far] = (foot + flat * Vector3(0.05 * way, 0.1, 0.12)).lerp(out[far], smoothstep(0.45, 0.95, k)) + Vector3(0, 0.35 * sin(PI * smoothstep(0.45, 0.95, k)), 0)
	return out
