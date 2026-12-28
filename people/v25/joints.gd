extends RefCounted
## Limb limits for the fitted chain. The forward line of the hand is
## measured from the wrist through the middle knuckle. The thumb line
## of a grip is perpendicular to it. A weapon can sit at a slant in
## the fist without folding the hand back onto the radius.
const Y := Vector3.UP
const Z := Vector3.BACK
const MAX_ARM := 2.51
const MAX_LEG := 2.52

static func minimum(a: float, b: float, arm: bool) -> float:
	return sqrt(maxf(.001,a*a+b*b+2.*a*b*cos(MAX_ARM if arm else MAX_LEG)))

static func around(ray: Vector3, where: Vector3, bias: Vector3, limit: float) -> Vector3:
	var side := where.slide(ray)
	if side.length_squared()<.00001: side = bias.slide(ray)
	var theta := minf(limit, ray.angle_to(where))
	return ray*cos(theta) + side.normalized()*sin(theta)

static func orient(f: Vector3, thumb: Vector3) -> Basis:
	var across:=thumb.cross(f)
	if across.length_squared()<.00001: across=(Y if absf(f.y)<.89 else Z).cross(f)
	across=across.normalized()
	return Basis(across,f.cross(across),f)

static func wrist(arm: Basis, grip: Basis, wanted: Basis, angle: float) -> Basis:
	var neutral:=arm*grip
	var aim:=wanted*grip
	var ahead:=around(neutral.z,aim.z,neutral.y,angle)
	var thumb := Quaternion(neutral.z,ahead)*neutral.y
	var wish:=aim.y.slide(ahead)
	if wish.length_squared()>.00001:
		var roll:=thumb.signed_angle_to(wish.normalized(),ahead)
		thumb=thumb.rotated(ahead,clampf(roll,-1.75,1.75))
	return orient(ahead,thumb)*grip.transposed()

static func hold(arm: Basis,grip: Basis,shaft: Vector3,brace:=false) -> Basis:
	# Roll the forearm first. Then incline the grip toward the shaft.
	# For a thrust, the handle runs diagonally between fingers and palm.
	var hand:=arm*grip
	var crosswise:=shaft.slide(hand.z)
	var roll:=.0
	if crosswise.length_squared()>.00001:
		roll=hand.y.signed_angle_to(crosswise.normalized(),hand.z)
		roll*=smoothstep(.06,.45,crosswise.length())
	var thumb:=hand.y.rotated(hand.z,clampf(roll,-1.72,1.72))
	var angle:=0. if brace else clampf(asin(clampf(shaft.dot(hand.z),-1.,1.)),-.512,.512)
	var forward:=hand.z*cos(angle)-thumb*sin(angle)
	return orient(forward,thumb)*grip.transposed()

static func socket(grip: Transform3D, axis: Vector3) -> Transform3D:
	var dir:=axis.normalized()
	var edge:=grip.basis.z.slide(dir)
	if edge.length_squared()<.0001:edge=grip.basis.x.slide(dir)
	edge=edge.normalized()
	return Transform3D(Basis(dir.cross(edge),dir,edge),grip.origin)
