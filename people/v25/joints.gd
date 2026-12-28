extends RefCounted
## Limb limits for the fitted chain. The forward line of the hand is
## measured from the wrist through the middle knuckle. The thumb line
## of a grip is perpendicular to it. A weapon can sit at a slant in
## the fist without folding the hand back onto the radius.
const Y := Vector3.UP
const Z := Vector3.BACK
const MAX_ARM := 2.51
const MAX_LEG := 2.52
static var _two_cos_arm: float = 2.0 * cos(MAX_ARM)
static var _two_cos_leg: float = 2.0 * cos(MAX_LEG)

static func minimum(a: float, b: float, arm: bool) -> float:
	return sqrt(maxf(.001, a * a + b * b + a * b * (_two_cos_arm if arm else _two_cos_leg)))

static func around(ray: Vector3, where: Vector3, bias: Vector3, limit: float) -> Vector3:
	var side: Vector3 = where.slide(ray)
	var len_sq: float = side.length_squared()
	if len_sq < .00001:
		side = bias.slide(ray)
		len_sq = side.length_squared()
	var theta: float = minf(limit, ray.angle_to(where))
	if len_sq > .0:
		side /= sqrt(len_sq)
	return ray * cos(theta) + side * sin(theta)

static func orient(f: Vector3, thumb: Vector3) -> Basis:
	var across: Vector3 = thumb.cross(f)
	var len_sq: float = across.length_squared()
	if len_sq < .00001:
		across = (Y if absf(f.y) < .89 else Z).cross(f)
		len_sq = across.length_squared()
	if len_sq > .0:
		across /= sqrt(len_sq)
	return Basis(across, f.cross(across), f)

static func wrist(arm: Basis, grip: Basis, wanted: Basis, angle: float) -> Basis:
	var neutral: Basis = arm * grip
	var aim: Basis = wanted * grip
	var ahead: Vector3 = around(neutral.z, aim.z, neutral.y, angle)
	var thumb: Vector3 = Quaternion(neutral.z, ahead) * neutral.y
	var wish: Vector3 = aim.y.slide(ahead)
	var wish_sq: float = wish.length_squared()
	if wish_sq > .00001:
		var roll: float = thumb.signed_angle_to(wish / sqrt(wish_sq), ahead)
		thumb = thumb.rotated(ahead, clampf(roll, -1.75, 1.75))
	return orient(ahead, thumb) * grip.transposed()

static func hold(arm: Basis, grip: Basis, shaft: Vector3, brace := false) -> Basis:
	# Roll the forearm first. Then incline the grip toward the shaft.
	# For a thrust, the handle runs diagonally between fingers and palm.
	var hand: Basis = arm * grip
	var hand_z: Vector3 = hand.z
	var crosswise: Vector3 = shaft.slide(hand_z)
	var roll: float = .0
	var cw_sq: float = crosswise.length_squared()
	if cw_sq > .00001:
		var cw_len: float = sqrt(cw_sq)
		roll = hand.y.signed_angle_to(crosswise / cw_len, hand_z)
		roll *= smoothstep(.06, .45, cw_len)
	var thumb: Vector3 = hand.y.rotated(hand_z, clampf(roll, -1.72, 1.72))
	var forward: Vector3 = hand_z
	if not brace:
		var angle: float = clampf(asin(clampf(shaft.dot(hand_z), -1., 1.)), -.512, .512)
		forward = hand_z * cos(angle) - thumb * sin(angle)
	return orient(forward, thumb) * grip.transposed()

static func socket(grip: Transform3D, axis: Vector3) -> Transform3D:
	var dir: Vector3 = axis.normalized()
	var edge: Vector3 = grip.basis.z.slide(dir)
	var edge_sq: float = edge.length_squared()
	if edge_sq < .0001:
		edge = grip.basis.x.slide(dir)
		edge_sq = edge.length_squared()
	if edge_sq > .0:
		edge /= sqrt(edge_sq)
	return Transform3D(Basis(dir.cross(edge), dir, edge), grip.origin)
