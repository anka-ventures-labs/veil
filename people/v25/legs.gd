extends RefCounted
## Drives from the hip are authored in the fighter's fitted metres.
## Each form passes through u=1 at the gameplay contact, including when
## the incoming or outgoing move has been cut short by a counter.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const Pose:=preload("res://people/v25/stance.gd")
const Kick:=preload("res://people/v25/kicking.gd")
const Entry:=preload("res://people/v25/entries.gd")

static func draw(p,flow,u:float,target:Vector3) -> void:
	match flow.form:
		"kick","sickle","side_kick":Kick.draw(p,flow,u,target)
		"spin":Kick.wheel(p,u,target)
		"axe_kick":Kick.axe(p,u,target,flow.threat and flow.accent)
		"switch_knee":Entry.change_lead(p,u,target)
		"stamp":Entry.stamp(p,u,target)
		"flying":Entry.fly(p,u,target)
		"sweep_low":sweep(p,u,target)
		"knee","catch_knee":knee(p,u,target)

static func knee(p, u: float, target: Vector3) -> void:
	var coil: float = Pose.bell(u, .0, .294, .648)
	var lift: float = Pose.hold(u, .16, .676, 1.137, 1.862)
	var chamber: float = Pose.hold(u, .152, .552, 1.197, 1.752)
	var snap: float = Pose.drive(u, .552, 1., 1.063, 1.414)
	var pass_by: float = Pose.bell(u, .982, 1.168, 1.532)
	var out: float = Pose.bell(u, .445, .787, .996)
	var landing: float = Pose.bell(u, 1.256, 1.676, 1.994)
	var pivot: float = Pose.hold(u, .23, .857, 1.116, 1.858)
	Kick.plant(p, u, .139 + .394 * pivot, .079 * pivot, lift)
	p.power = snap
	p.tense = coil
	p.contact = Pose.hold(u, .552, .939, 1.12, 1.55)
	var hip: Vector3 = Vector3(.083 * lift, .798 - .108 * coil - .076 * landing + .039 * lift, .133 * lift - .039 * coil)
	var pelvis: Basis = Basis(Y, -.42 + .294 * pivot) * Basis(Z, -.162 * lift)
	p.pelvis = pelvis
	p.chest = Basis(Z, .216 * pivot) * Basis(X, .122 + .21 * lift + .137 * coil) * Basis(Y, -.267 + .235 * pivot + .384 * pass_by)
	p.look = Basis(Y, .179 * pivot) * Basis(X, .139 + .15 * landing)
	p.raised[0] = u > .167 and u < 1.75
	var point: Vector3 = target - Vector3(.021, .033, .244)
	var joint: Vector3 = hip + pelvis * Vector3(-.088, 0., 0.)
	var ray: Vector3 = point - joint
	var diff: Vector3 = ray.normalized() * clampf(ray.length() - .397, -.147, .121) * snap
	hip += diff * Vector3(1., .61, 1.)
	hip.y += .015 * snap
	p.hip = hip
	p.knee_lock = Pose.hold(u, .223, .617, 1.147, 1.47)
	p.leg_goal[0] = point + Vector3(-.077, -.074, -.068) * out + Vector3(.0, -.226, -.212) * (1. - snap)
	p.foot[0] = (p.foot[0] as Vector3).lerp(Vector3(-.174, .397, -.137), chamber).lerp(point + Vector3(-.038, -.366, -.156), snap)
	p.knee[0] = Vector3(.048, .31, 1.)
	p.toe[0] = Basis(X, .951 * lift)
	p.articulated[0] = Pose.hold(u, .174, .542, 1.281, 1.703)
	p.plantar[0] = Vector3(.516, .063, .0)
	p.chest *= Basis(X, -.229 * snap)
	p.hand[0] = (p.hand[0] as Vector3).lerp(Vector3(-.221, 1.306, .372), lift)
	p.hand[1] = (p.hand[1] as Vector3).lerp(Vector3(.229, 1.343, .426), lift)
	p.elbow[0] = Vector3(-.49, -.94, -.316)
	p.elbow[1] = Vector3(.4, -.92, -.29)
	p.fist[0] = .78 - .54 * lift
	p.fist[1] = .79

static func sweep(p, u: float, target: Vector3) -> void:
	# Post on the left hand and tuck that knee outside the path of
	# the right leg. Carve a single arc into the ankle, brake the
	# heel in front of the planted leg, fold back on the same side.
	var drop: float = Pose.hold(u, .124, .718, 1.229, 1.916)
	var turn: float = Pose.hold(u, .178, .874, 1.163, 1.812)
	var step: float = Pose.hold(u, .042, .473, 1.435, 1.919)
	var plant: float = Pose.hold(u, .167, .674, 1.244, 1.729)
	var extend: float = Pose.hold(u, .341, .753, 1.274, 1.629)
	var whip: float = Pose.drive(u, .587, 1., 1.078, 1.467)
	var exit: float = Pose.bell(u, .987, 1.235, 1.632)
	var sink: float = Pose.bell(u, .0, .281, .569)
	var wind: float = Pose.bell(u, .225, .552, .904)
	var catch: float = Pose.bell(u, 1.249, 1.606, 1.923)
	p.support = 1
	p.attacking = 0
	p.side = 1.
	p.power = whip
	p.tense = sink
	p.on_floor = plant > .592
	p.contact = Pose.hold(u, .57, .939, 1.114, 1.537)
	p.raised[0] = u > .149 and u < 1.721
	p.raised[1] = u > .045 and u < .433
	p.anchor = step
	var hip: Vector3 = p.hip + Vector3(.096 * drop - .038 * exit, -.464 * drop - .06 * sink - .05 * catch, .078 * drop - .053 * wind)
	var pelvis: Basis = Basis(Y, -.452 - .36 * wind + 1.053 * turn + .304 * exit) * Basis(Z, .09 * drop)
	p.pelvis = pelvis
	p.chest = Basis(Z, -1.321 * drop) * Basis(X, .264 * drop + .272 * sink) * Basis(Y, -.353 + .648 * turn + .247 * exit)
	p.look = Basis(Z, -.688 * drop) * Basis(X, .155 + .324 * drop)
	var f1: Vector3 = (p.foot[1] as Vector3).lerp(Vector3(.32, .129, -.009), step)
	f1.y += .094 * Pose.bell(u, .032, .237, .481)
	p.foot[1] = f1
	p.toe[1] = Basis(Y, .11 + 1.115 * step) * Basis(X, .237 * step)
	p.knee[1] = Vector3(.258, .017, 1.).lerp(Vector3(.877, .718, .646), step)
	var goal: Vector3 = Vector3(clampf(target.x - .014, -.236, .216), .179, clampf(target.z - .123, .438, .943))
	var hip_off: Vector3 = pelvis * Vector3(-.088, .0, .0)
	var socket: Vector3 = hip + hip_off
	var delta: Vector3 = goal - socket
	hip += delta.normalized() * clampf(delta.length() - .771, -.078, .14) * whip
	p.hip = hip
	socket = hip + hip_off
	var arc: float = -1.762 * (1. - smoothstep(.493, 1.115, u)) + 1.378 * smoothstep(.939, 1.347, u) + .054
	var swing: Vector3 = socket + Basis(Y, arc) * (goal - socket)
	swing.y = .189 + .014 * wind
	swing.x = minf(swing.x, .519)
	# Pass low in front of the post. Slide the returning foot clear of
	# the supporting shin before bringing it towards the hip.
	var pass_by: float = Pose.hold(u, 1.076, 1.262, 1.396, 1.644)
	swing.z = lerpf(swing.z, maxf(.524, swing.z), pass_by)
	swing.x -= .21 * Pose.bell(u, 1.29, 1.519, 1.645)
	var set_down: Vector3 = Vector3(-.388, .173, -.05).lerp(Vector3(-.316, .228, .358), smoothstep(.974, 1.45, u))
	var f0: Vector3 = (p.foot[0] as Vector3).lerp(set_down, Pose.hold(u, .118, .53, 1.449, 1.809)).lerp(swing, extend)
	f0.x -= .103 * catch
	p.foot[0] = f0
	p.knee[0] = Vector3(-.456, .0, 1.).lerp(Vector3(-.361, 1., .025), drop)
	p.toe[0] = Basis(Y, -.427 + .846 * turn) * Basis(X, .416 * catch)
	p.articulated[0] = Pose.hold(u, .13, .525, 1.369, 1.75)
	p.plantar[0] = Vector3(.371 + .068 * whip, .126, .157)
	# Keep the palm outside the base and post through the fingers.
	var h1: Vector3 = (p.hand[1] as Vector3).lerp(Vector3(.633, .052, -.159), plant)
	h1.z -= .112 * Pose.bell(u, .267, .461, .643)
	h1.x += .221 * Pose.bell(u, .222, .442, .67) + .119 * Pose.bell(u, 1.216, 1.479, 1.685)
	p.hand[1] = h1
	p.palm[1] = Vector3.DOWN * plant
	p.post[1] = Vector3(.885, .0, .32) * plant
	p.fist[1] = lerpf(.84, .041, plant)
	p.elbow[1] = Vector3(.453, .314, -.891)
	p.hand[0] = (p.hand[0] as Vector3).lerp(Vector3(-.139, .824, .407), plant)
	p.elbow[0] = Vector3(-.752, -.51, -.261)
	p.fist[0] = .814 - .222 * turn
