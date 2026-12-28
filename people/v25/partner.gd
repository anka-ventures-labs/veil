extends RefCounted
## Two actors share an entry, sleeve and landing plane. Positions are
## relative to the attacker's starting line. The gameplay bodies keep
## doing their collision tests and are never teleported by a pose.
const TYPES = ["clinch","hip_throw","knee","catch_knee","wrist_palm","parry"]
const _ATTACK_ACTS := {"jab": true, "cross": true, "hook": true, "smash": true, "drive": true, "cut": true, "thrust": true, "kick": true, "rising": true}
const _LEFT_SLEEVE_FORMS := {"high_guard": true, "thread_palm": true, "pole_check": true, "pole_elbow": true}
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FLAT:=Vector3(1,0,1)
const Shape=preload("res://people/v25/stance.gd")
const RISE := .687
const UPRIGHT := .886
const CLINCH := 1.02
const FALL:=.255
const REAP_FALL:=.212

var lead:Node3D
var other:Node3D
var name:String
var form:String
var phase: float = 0.
var age: float = 0.
var lead_age: float = 0.
var other_age: float = 0.
var hit: bool = false
var continuing: bool = false
var guided: bool = false
var direction:=Vector3.ZERO
var plane:=Transform3D.IDENTITY
var launch:=Vector3.ZERO
var target:=Vector3.ZERO
var handed: float = 1.
var sleeve_side: float = 1.
var front: int = 1
var back: int = 0
var from_wrist:=Vector3.ZERO
var old_pair
var old_sleeve:=Vector3.ZERO
var old_waist:=Vector3.ZERO
var old_hand:=Vector3.ZERO
var intercept
var staff: bool = false
var thrower:=Shape.new()
var partner:=Shape.new()
var impact:=Vector3.INF
var posted:=Vector3.INF
var prints: Array[Vector3] = [Vector3.INF, Vector3.INF]
var getup:=Basis.IDENTITY
var plant_side: float = 1.
var rear_side: float = 1.
var _grip_out: Array = [Vector3.ZERO, Vector3.ZERO, 0.0, Vector3.ZERO]
var _rise_out: Array = [Vector3.ZERO, Vector3.ZERO]

func _init(a, b, clip: String, prior) -> void:
	lead = a
	other = b
	name = clip
	form = a._flow.form
	continuing = prior != null and prior.name == "clinch" and prior.other == other and prior.hit
	if continuing: old_pair = prior
	staff = (form == "pole_check" or form == "pole_elbow") and other._prop == "spear"
	if _LEFT_SLEEVE_FORMS.has(form) or (name == "catch_knee" and other._flow.last_limb == "L Hand"):
		sleeve_side = -1.
		front = 0
		back = 1
	if form == "leg_turn" or form == "lift_palm":
		intercept = preload("res://people/v25/intercept.gd").new(other.limb("R Foot"))
	from_wrist = other.limb("R Hand" if back == 0 else "L Hand")
	sync()

func sync() -> void:
	if hit: return
	var z: Vector3 = (other.global_position - lead.global_position) * FLAT
	var z_sq: float = z.length_squared()
	if z_sq < .01: return
	z /= sqrt(z_sq)
	plane = Transform3D(Basis(Y.cross(z), Y, z), lead.global_position)
	var aim: Vector3 = direction.normalized() if direction.length_squared() > .01 else (-z).rotated(Y, .70)
	var d: Vector3 = plane.basis.transposed() * aim
	handed = 1. if d.x >= 0. else -1.
	if form == "reap" or form == "leg_turn":
		target = Vector3(.365 * handed, 0., .93).normalized()
	else:
		# Even for a straight throw leave space to pass beside the hip.
		target = Vector3(handed * maxf(.55, absf(d.x)), 0., clampf(d.z, -.83, .716)).normalized()
	launch = other.global_position

# Approximate the line between the shoulders over the belt. At the
# top of the turn it can be perpendicular to the line between roots.
func silhouette() -> Vector3:
	if name != "hip_throw" or form == "reap" or form == "leg_turn": return Vector3.ZERO
	var across: Vector3 = Y.cross(target) * handed
	return (plane.basis * (target * .74 - across * .54)).normalized()

func finish() -> void:
	sync()
	hit = true
	phase = 1.
	age = 0.
	lead_age = .0
	other_age = .0

func valid(who) -> bool:
	if not is_instance_valid(lead) or not is_instance_valid(other): return false
	if lead.dead or (other.dead and (not hit or who == other)): return false
	if who == other and hit and _ATTACK_ACTS.has(other._act): return false
	if not hit: return lead._act == name and lead.global_position.distance_squared_to(other.global_position) < 14.44 # 3.8^2
	if name == "clinch":
		return age < CLINCH and (lead._act == "clinch" or lead._act == "") and lead.global_position.distance_squared_to(other.global_position) < 1.5876 # 1.26^2
	if who == other:
		if name == "hip_throw": return age < UPRIGHT
		return age < .17
	return lead._act == name and age < (.437 if name == "hip_throw" else .17)

# Wait for the free hand to post and the chest to come back up. A
# throw still counts immediately, but there is no standing target yet.
func grounded(who) -> bool:
	return name == "hip_throw" and hit and who == other and age < RISE

func bell(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1. - smoothstep(b, c, t))

# Find one wrist position that can actually be reached by both fitted
# actors. The hand of the person holding the sleeve sits a palm behind it.
func outside_body(pos: Vector3, q: Shape, s: float, radius: float) -> Vector3:
	var grip: Vector3 = q.chest.transposed() * (pos - q.hip)
	var axis: Vector3 = Vector3(.0, clampf(grip.y, .0, .587), .0)
	var delta: Vector3 = grip - axis
	var d_sq: float = delta.length_squared()
	if d_sq >= radius * radius: return pos
	var out: Vector3 = (delta + Vector3(.056 * s, .0, .139) * (1. - smoothstep(.035, radius, sqrt(d_sq)))).normalized()
	return q.hip + q.chest * (axis + out * radius)

func bridge(pos: Vector3, a: Vector3, b: Vector3) -> Vector3:
	var rolling: bool = form == "hip_throw" and phase > .303
	var lim_b: float = .497 * other._scale
	var lim_a: float = .497 * lead._scale
	for i in (5 if rolling else 3):
		if rolling:
			pos = outside_body(pos, partner, -1., .269)
			pos = outside_body(pos, thrower, 1., .266)
		pos = b + (pos - b).limit_length(lim_b)
		pos = a + (pos - a).limit_length(lim_a)
	return pos

func shoulder(q: Shape, i: int, k: float) -> Vector3:
	return q.hip + q.chest * Vector3(.197 if i else -.197, .516, -.024) * k

func inherit_stance(now: Shape, then: Shape, share: float) -> void:
	now.hip = then.hip.lerp(now.hip, share)
	now.chest = then.chest.slerp(now.chest, share)
	now.pelvis = then.pelvis.slerp(now.pelvis, share)
	now.look = then.look.slerp(now.look, share)
	now.foot[0] = (then.foot[0] as Vector3).lerp(now.foot[0], share)
	now.foot[1] = (then.foot[1] as Vector3).lerp(now.foot[1], share)

func setup(who, pose, world: Transform3D, dt: float) -> void:
	var host: bool = who == lead
	# The scene tree can visit the hero *or* the opponent first.
	# Advance to the same beat for both without consuming dt twice.
	# Either fighter may be interrupted or handed off to physics.
	if hit:
		if host: lead_age += dt
		else: other_age += dt
		age = maxf(lead_age, other_age)
	if not hit: sync()
	var inv_plane: Transform3D = plane.affine_inverse()
	var frame: Transform3D = world.affine_inverse() * plane
	var orient: Basis = frame.basis.orthonormalized()
	var gap: Vector3 = inv_plane * launch
	var u: float = phase
	var close_knee: bool = name == "knee" or name == "catch_knee"
	var counter: bool = name == "catch_knee" or name == "wrist_palm" or name == "parry"
	var toss: bool = name == "hip_throw"
	var reap: bool = form == "reap" or form == "leg_turn"
	var held: bool = name == "clinch"
	var hand: float = sleeve_side
	var l: float = lead._scale
	var r: float = other._scale
	var k: float = minf(l, r)
	var width: float = float(other._flow.body.build[0]) * .005
	var grip_h: float = 1.335 * k
	var enter: float = smoothstep(.097, .705, u)
	if continuing: enter = 1.
	if toss and not continuing: enter = smoothstep(.062, .509, u)
	var cinch: float = smoothstep(.09 if counter else .206, .475 if counter else .796, u)
	if continuing: cinch = 1.
	if counter and not continuing:
		# A hand coming from behind the shoulder must get round the
		# turning body before reaching for a wrist in the new plane.
		var crossing: float = smoothstep(.73, 2.54, absf(lead._flow.turn))
		cinch = lerpf(cinch, smoothstep(.285, .724, u), crossing)
	var pull: float = smoothstep(.36, .966, u)
	var withdraw: float = smoothstep(.036, .168, age)
	var control: float = cinch * (1. - withdraw)
	var lead_body: float = 0.
	var follow_body: float = enter * (1. - withdraw)
	var a: Shape = thrower
	var b: Shape = partner
	a.hip = Vector3(-.024 * hand, .745 * l, .105)
	b.hip = gap + Vector3(.028 * hand, .768 * r, -.037)
	a.pelvis = Basis(Y, -.362 * hand)
	b.pelvis = Basis(Y, PI + .192 * hand)
	a.chest = Basis(X, .216) * Basis(Y, -.163 * hand)
	b.chest = Basis(X, -.17) * Basis(Y, PI + .234 * hand)
	a.look = Basis(X, .149)
	b.look = Basis(Y, PI) * Basis(X, .224)
	a.foot[0] = Vector3(-.214, .102 * l, -.158); a.foot[1] = Vector3(.184, .102 * l, .308)
	b.foot[0] = gap + Vector3(.213, .102 * r, .178); b.foot[1] = gap + Vector3(-.19, .102 * r, -.263)
	var wrist: Vector3 = Vector3((width + .021) * hand, grip_h - .134, .382)
	var free: Vector3 = gap + Vector3(-.286 * hand, 1.264 * r, -.242)
	var collar: Vector3 = shoulder(b, front, r) + Vector3(.01 * hand, -.035, -.052)
	var step: float = smoothstep(.04, .53, u)
	if held:
		# Close the distance with a reaching step, trap, then pull to the
		# hip with the rear heel down. The head stays outside the arm.
		enter = smoothstep(.013, .856, u) * (1. - smoothstep(CLINCH - .156, CLINCH, age))
		cinch *= 1. - smoothstep(CLINCH - .101, CLINCH, age)
		control = cinch
		lead_body = enter
		follow_body = enter
		var draw: float = smoothstep(.71, 1., u) * .21 + smoothstep(.0, .133, age) * .79
		var reach: float = bell(u, .076, .58, 1.)
		a.hip += Vector3(-.066, .018 * reach - .068 * draw, .054 * reach - .046 * draw)
		a.chest = Basis(Z, .199) * Basis(X, .294 + .066 * reach - .126 * draw) * Basis(Y, -.359 + .305 * draw)
		a.foot[1] = (a.foot[1] as Vector3) + Vector3(-.06, .074 * bell(u, .02, .388, .73), .046) * step
		b.hip += Vector3(.024, -.044 * draw, -.064 * draw)
		b.chest *= Basis(X, .152 * draw) * Basis(Y, .164 * draw)
		b.look *= Basis(X, .185 * draw)
		wrist += Vector3(.046, -.148, -.094) * draw
		free += Vector3(-.047, -.101, -.043) * draw
		collar = shoulder(b, front, r) + Vector3(.055, .017, -.171 + .012 * draw)
	elif toss:
		var motion: Vector3 = plane.basis.transposed() * (other.global_position - launch)
		var landing: float = REAP_FALL if reap else FALL
		var ground: Vector3 = gap + motion
		# The capsule sweeps a clear lane ahead, while the hand on the
		# sleeve brakes the upper body. Let the last part of the travel
		# out through the shoulder roll after the breakfall.
		if not reap and hit:
			var followed: float = minf(age, .468)
			var slide: Vector3 = motion * FLAT
			var slide_len: float = slide.length()
			var hold_back: float = maxf(.0, slide_len - followed * (3.52 - 3.75 * followed))
			if slide_len > .00001 and hold_back > .0:
				motion -= (slide / slide_len) * minf(.482, hold_back) * (1. - smoothstep(.209, .466, age))
		var post: float = smoothstep(.01, landing, age)
		lead_body = enter * (1. - smoothstep(landing + .009, .436, age))
		follow_body = enter * (1. - smoothstep(.697, UPRIGHT, age))
		control = cinch * (1. - smoothstep(landing - .006, landing + .111, age))
		var grip_res: Array
		if intercept: grip_res = intercept.draw(self, a, b, gap, motion, post, l, r)
		elif reap: grip_res = outside_reap(a, b, gap, motion, post, l, r)
		else: grip_res = hip_turn(a, b, gap, motion, post, l, r)
		var g_w: float = grip_res[2]
		wrist = wrist.lerp(grip_res[0], g_w)
		collar = collar.lerp(grip_res[1], g_w)
		free = free.lerp(grip_res[3], g_w)
		if hit and age >= landing and not other.dead:
			var hands: Array = rise(b, ground, landing, r, wrist, free)
			wrist = hands[0]
			free = hands[1]
	else:
		if continuing: lead_body = 1. - smoothstep(.024, .532, u)
		var tug: float = smoothstep(.125, .839, u)
		if intercept:
			var limbs: Array = intercept.draw(self, a, b, gap, Vector3.ZERO, .0, l, r)
			wrist = limbs[0]
			free = limbs[3]
			follow_body = smoothstep(.02, .537, u) * (1. - smoothstep(.026, .17, age))
		elif staff:
			# Step inside the point. Keep the shaft transverse as the
			# player checks the front hand and strikes over the wood.
			var press: float = smoothstep(.26, .935, u)
			b.hip += Vector3(.034, -.035, .03) * press
			b.chest = Basis(X, -.096) * Basis(Y, PI + .115 - .32 * press)
			var press_in: float = .094 if form == "pole_check" else .044
			wrist = Vector3(-.283, 1.215 - .292 * press, gap.z - .398 - press_in * press)
			free = wrist + Vector3(.544, -.068 + .126 * press, .065)
		elif close_knee:
			b.hip += Vector3(-.045 * hand, -.065, -.062) * pull
			b.chest *= Basis(X, .326 * pull) * Basis(Z, .195 * hand * pull)
			b.look *= Basis(X, .356 * pull)
			collar = shoulder(b, front, r) + Vector3(.032 * hand, .036, -.105)
			wrist += Vector3(.115 * hand, -.091, -.094) * pull
			free += Vector3(.021 * hand, -.094, -.042) * pull
		else:
			# Lift a hook over the temple or turn a straight down and out
			# while the other elbow or palm takes the open line.
			var high: bool = form == "high_guard"
			var gate: float = bell(u, .022, .312, .797)
			wrist += Vector3(.206 * hand, -.129, -.064) * tug
			if form == "sword_bind" or form == "hilt_turn":
				wrist.x += .178 * gate
				wrist.y += .536 * gate + .181 * tug
				wrist.z += .111 * tug
			elif form == "scoop":
				wrist.y -= gate * .201
				wrist.x += hand * .033 * tug
			elif form == "thread_palm":
				wrist.y += gate * .288 - .142 * tug
				wrist.x -= hand * .046 * gate
			else:
				wrist.y += gate * (.508 if high else .204)
			wrist.x += hand * .059 * gate
			b.chest *= Basis(Y, -.55 * hand * tug) * Basis(Z, .105 * hand * tug)
			b.hip += Vector3(-hand * .049, -.052, -.035) * tug
			free += Vector3(.073 * hand, .163, -.051) * tug
	if continuing and u < .485:
		var blend: float = smoothstep(.0, .485, u)
		inherit_stance(a, old_pair.thrower, blend)
		inherit_stance(b, old_pair.partner, blend)
		wrist = old_pair.old_sleeve.lerp(wrist, blend)
		collar = old_pair.old_waist.lerp(collar, blend)
		free = old_pair.old_hand.lerp(free, blend)
	if not continuing:
		wrist = (inv_plane * from_wrist).lerp(wrist, cinch)
	old_sleeve = wrist
	old_waist = collar
	old_hand = free
	var cap: Vector3 = shoulder(a, front, l)
	if counter and not toss and not staff:
		# The shoulder swings away on a punch. Draw the arm into that
		# side of the chest, out of the line of the returning fist.
		var turn_out: float = .16 if not close_knee else .017
		cap.z -= turn_out * pull
		cap.x -= .087 * hand * pull
		wrist.z -= turn_out * pull
		wrist.x -= hand * .046 * pull
	var arm: Vector3 = shoulder(b, back, r)
	var shared: Vector3 = wrist if intercept or staff else bridge(wrist, cap, arm)
	var grip: Vector3 = shared + Vector3(.032 * hand, .011, -.055)
	# Catch on the outside of the cuff. The checking hand must slide
	# past the knuckles before closing, as the wrist turns palm down.
	var claim: float = .0
	var across: Vector3 = Vector3(.049 * hand, .043, -.077)
	var aim: Vector3 = Vector3(.029 * hand, .462, 1.)
	var over: float = 1.216
	if not staff and not intercept:
		claim = 1. if held or close_knee else .0
		if continuing or toss: claim = 1. - smoothstep(.266, .747, u)
		if close_knee:
			claim = 1.
			var drag: float = smoothstep(.025, .592, u) if continuing else 1.
			across = across.lerp(Vector3(.07 * hand, .055, -.052), drag)
			aim = aim.lerp(Vector3(-.028 * hand, .161, 1.), drag)
			over = lerpf(over, .811, drag)
		grip = grip.lerp(shared + across, claim)
	if staff:
		var other_w: Transform3D = other._world()
		var live: Vector3 = inv_plane * (other_w * other._hand("L")).origin
		var axis: Vector3 = plane.basis.transposed() * (other_w * other._grip("R")).basis.y
		# Clamp the wood just ahead of the supporting fist. A shared
		# point for both palms would put one hand inside the other.
		grip = live + axis.normalized() * .088 + Vector3(-.034, .046, -.031)
	var held_at: Vector3 = shared.lerp(wrist, 1. - control)
	var q: Shape = a if host else b
	var core: float = lead_body if host else follow_body
	if core > .0001:
		pose.hip = pose.hip.lerp(frame * q.hip, core)
		var q_pelvis: Basis = orient * q.pelvis
		pose.pelvis = pose.pelvis.slerp(q_pelvis, core)
		pose.chest = pose.chest.slerp(orient * q.chest, core)
		pose.look = pose.look.slerp(orient * q.look, core)
		var land_t: float = REAP_FALL if reap else FALL
		for i in 2:
			pose.foot[i] = (pose.foot[i] as Vector3).lerp(frame * (q.foot[i] as Vector3), core)
			var knee: Basis = q_pelvis * Basis(Y, .195 if i else -.195)
			pose.knee[i] = (pose.knee[i] as Vector3).lerp(knee * Z, core)
			pose.toe[i] = (pose.toe[i] as Basis).slerp(Basis(Y, atan2(knee.z.x, knee.z.z)), core)
			if toss and not host and u > (.65 if reap else .465) and age < .737:
				pose.raised[i] = true
				pose.knee[i] = (orient * (q.chest.z * .71 + Y * .85 + X * (.16 if i else -.16))).lerp(knee * Z, smoothstep(.402, .626, age))
				pose.toe[i] = knee * Basis(X, .292)
				if not reap:
					var w_leg: float = smoothstep(.481, .82, u) * (1. - smoothstep(.266, .581, age))
					pose.knee[i] = (pose.knee[i] as Vector3).lerp(q_pelvis * Vector3(.251 if i else -.251, .0, .971), w_leg)
					pose.toe[i] = (pose.toe[i] as Basis).slerp(q_pelvis * Basis(X, .524), w_leg)
				if hit and age >= land_t:
					recover_leg(pose, orient, i, land_t)
				pose.grounded = false
			elif toss and host and form == "reap" and i == 0 and u > .37 and age < .295:
				pose.raised[i] = true
				pose.toe[i] = (pose.toe[i] as Basis) * Basis(X, .976)
	pose.locked = maxf(core, control * (.521 if host and counter and not toss else 1.))
	if host:
		var a_chest_o: Basis = orient * a.chest
		if toss and hit and not intercept:
			# Keep the return hand in front as the chest folds over
			# the falling partner. Relax the sleeve only on landing.
			var post_h: Vector3 = a.hip + a.chest * Vector3(.275 * hand, .357, .367)
			pose.hand[front] = (pose.hand[front] as Vector3).lerp(frame * post_h, core)
			pose.elbow[front] = (pose.elbow[front] as Vector3).lerp(a_chest_o * Vector3(.713 * hand, -.758, -.283), core)
		if not intercept: pose.hand[front] = (pose.hand[front] as Vector3).lerp(frame * grip, control)
		pose.fist[front] = lerpf(float(pose.fist[front]), .648, control)
		pose.elbow[front] = (pose.elbow[front] as Vector3).lerp(a_chest_o * Vector3(.655 * hand, -.998, -.176), control)
		pose.palm[front] = orient * (-X * hand - Y * over * claim).normalized() * control
		pose.fingers[front] = orient * aim.normalized() * claim * control
		if continuing and not (toss or held or close_knee):
			# The checking hand is still on the sleeve. The other one
			# must leave the collar and fold into the elbow strike.
			pose.releasing = back
		if toss or held or close_knee:
			var stop: float = control * (1. - smoothstep(.021, .153, age)) if toss else control
			if toss and hit:
				# Let the belt go first. The sleeve supports the breakfall.
				var balance: Vector3 = pose.hip + pose.chest * Vector3(-.466 * hand, .403, .317)
				pose.hand[back] = (pose.hand[back] as Vector3).lerp(balance, core)
				pose.elbow[back] = (pose.elbow[back] as Vector3).lerp(a_chest_o * Vector3(-.76 * hand, -.684, -.296), core)
			pose.hand[back] = (pose.hand[back] as Vector3).lerp(frame * collar, stop)
			pose.fist[back] = lerpf(float(pose.fist[back]), .614, stop)
			pose.palm[back] = orient * (X * hand) * stop
			if held or close_knee:
				pose.fingers[back] = orient * Vector3(.097 * hand, -.01, .994).normalized() * stop
			if form == "reap" and (lead._blade or lead._prop == "sword" or lead._prop == "spear"):
				# The left hand owns the sleeve while the leg reaps.
				# Take the armed hand out to balance the weight transfer.
				var stretch: float = smoothstep(.052, .68, u) * (1. - smoothstep(.131, .369, age))
				var free_hand: Vector3 = Vector3(-.338, 1.028, .121).lerp(Vector3(-.507, 1.06, -.154), stretch)
				pose.hand[0] = frame * free_hand
				pose.fist[0] = .962
				pose.palm[0] = Vector3.ZERO
				pose.grip_dir[0] = orient * Vector3(-.359, .836, -.297).normalized()
				pose.blade = true
	else:
		var b_chest_o: Basis = orient * b.chest
		pose.hand[back] = (pose.hand[back] as Vector3).lerp(frame * held_at, core)
		pose.hand[front] = (pose.hand[front] as Vector3).lerp(frame * free, core)
		pose.elbow[back] = (pose.elbow[back] as Vector3).lerp(b_chest_o * Vector3(-hand * .675, -.99, -.218), core)
		pose.fist[0] = .34
		pose.fist[1] = .218
		if toss and u > .65:
			pose.on_floor = hit and age > .144
			# The elbows travel with the shoulders as the spine rolls over.
			pose.elbow[front] = b_chest_o * Vector3(hand * 1.264, -.37, .028)
			pose.elbow[back] = b_chest_o * Vector3(-hand * 1.264, -.37, .028)
			if hit and not other.dead:
				var down: float = smoothstep(.337, .515, age)
				var og: Basis = orient * getup
				var out_b: float = bell(age, .089, .247, .584)
				for i in 2:
					var s: float = 1. if i else -1.
					var brace: float = bell(age, .314, .496, .682) if s == plant_side else .0
					var el: Vector3 = (pose.elbow[i] as Vector3).lerp(og * Vector3(.583 * s, -.91, -.543), down * (1. - brace))
					el = el.lerp(og * Vector3(.657 * s, -.049, -.978), brace)
					pose.palm[i] = -Y * brace
					if s == plant_side:
						var outside: Vector3 = orient * (b.chest.x * (s * 1.42) + b.chest.y * .16 + Y * .18)
						el = el.lerp(outside, out_b)
						pose.post[i] = og * Vector3(s * .453, .0, .891)
					pose.elbow[i] = el

	if staff and not host:
		pose.blade = true
		pose.foregrip = true
		pose.fist[0] = .946
		pose.fist[1] = .89
		var axis: Vector3 = orient * (wrist - free).normalized()
		pose.grip_dir[0] = axis
		pose.grip_dir[1] = axis
	if intercept: intercept.contact(pose, host, frame, a, b, age)

func hip_turn(a: Shape, b: Shape, gap: Vector3, travel: Vector3, fall: float, l: float, r: float) -> Array:
	var u: float = phase
	var turn: float = smoothstep(.07, .866, u)
	var sink: float = bell(u, .033, .541, .973)
	var lift: float = smoothstep(.488, .977, u)
	var across: Vector3 = Y.cross(target)
	var out: Vector3 = across * handed
	var yaw: float = atan2(target.x, target.z)
	var face: Basis = Basis(Y, yaw)
	var fold: float = smoothstep(.008, .247, age)
	var turn_in: float = bell(u, .12, .515, .935)
	var side: float = clampf((float(other._flow.body.build[2]) - 80.) * .0015, -.014, .024)
	var feet: Vector3 = Z * .367 + out * (.177 + side) - target * .04
	var edge: Vector3 = Z * .408 - out * .039 + target * .012
	var drop: Vector3 = Y * (.19 * sink + .138 * fold)
	# Sink under the belt, step across the standing foot, then drive off
	# both heels while the upper body keeps travelling down and forward.
	a.hip = a.hip.lerp(feet + Y * (.697 * l) + target * (.049 * fold) + out * (.064 * turn_in) - drop, turn)
	# Turn *beside* the receiver before he bends over the belt.
	var entry: float = bell(u, .186, .51, .833)
	a.hip -= X * (handed * .121 * entry) + Z * (.112 * bell(u, .104, .376, .709))
	var forward: float = maxf(.0, target.z)
	var lane: Vector3 = travel * FLAT
	var lane_len: float = lane.length()
	var lane_n: Vector3 = lane / lane_len if lane_len > .00001 else Vector3.ZERO
	var adjust: Vector3 = (lane_n - target) * forward * smoothstep(.0, .39, lane_len)
	# The belt has to go around the hip. Follow the actual landing
	# lane with a passing step as the receiver clears the waist.
	var step_in: Vector3 = target * (.268 * forward + .105) + adjust * .641
	a.hip += step_in * fold
	face = Basis(Y, yaw + fold * atan2(adjust.dot(across), 1. + adjust.dot(target)) * .808)
	a.hip.y -= .086 * turn_in
	var cross_grip: float = smoothstep(.0, .67, handed)
	# Reach across the right hip when throwing off the far shoulder.
	# The near shoulder turns with the fall. The sleeve stays in reach.
	var pass_over: float = bell(age, .0, .185, .43) * cross_grip
	a.hip -= out * (.122 * pass_over)
	var tilt: float = .23 + .531 * lift + .465 * fold
	a.pelvis = a.pelvis.slerp(Basis(Y, .942 * yaw) * Basis(X, .196 * lift + .179 * fold), turn)
	a.chest = a.chest.slerp(face * Basis(Y, -.478 * pass_over) * Basis(Z, -handed * (.228 + .078 * fold) + .292 * pass_over) * Basis(X, tilt), turn)
	a.look = a.look.slerp(face * Basis(X, .165 + .603 * lift + .373 * fold), turn)
	for i in 2:
		var side_x: float = 1. if i else -1.
		var first: bool = side_x == handed
		var step: float = smoothstep(.062 if first else .218, .54 if first else .848, u)
		var to: Vector3 = feet + face * Vector3(side_x * .227, .104 * l, .124 if first else -.092)
		to += step_in * (fold * (.927 if first else .139))
		if first: to.y += .052 * bell(age, .0, .114, .23)
		a.foot[i] = (a.foot[i] as Vector3).lerp(to, step) + Y * (sin(PI * step) * (.096 if first else .116))
	# Roll over the back, then turn the receiving shoulder out so the
	# back and the free arm take the landing together.
	var go: float = smoothstep(.162, .929, u)
	var rotation: float = PI + angle_difference(PI, yaw) * smoothstep(.298, .91, u)
	# Roll over a transverse axis, with a little side bend for the
	# breakfall. The legs pass *above* the belt. A roll around the spine
	# would leave them trailing at hip height through the whole throw.
	var t: float = clampf(age / FALL, .0, 1.)
	var fly: float = t * t * (2.294 - 1.294 * t)
	var pitch: float = .23 + 1.262 * smoothstep(.394, 1.062, u) + 3.257 * fly
	var tip: float = .883 * smoothstep(.031, .161, age) - .116 * fall
	var frame: Basis = Basis(Y, rotation)
	var skew: Basis = Basis(Z, handed * tip)
	b.chest = frame * Basis(X, pitch) * skew * Basis(Y, handed * (.217 * go + .084 * fall))
	b.pelvis = frame * Basis(X, pitch - .121 * lift - .31 * bell(t, .0, .417, .99)) * Basis(Z, handed * tip * .884)
	b.look = b.chest * Basis(X, .197 + .347 * bell(t, .05, .6, 1.116) + .23 * fall)
	b.hip = b.hip.lerp(edge + Y * (.741 * r) + Z * .101 - out * (.094 * turn_in), turn)
	b.hip = b.hip.lerp(edge + Y * (.989 * l), lift)
	b.hip += (X * (handed * .109) + Z * .039) * entry
	if hit:
		var arc: Vector3 = edge + target * (1.043 * t + .033 * fall) - out * ((.275 - .194 * cross_grip) * fall - .021 * pass_over)
		arc.y = .989 * l + .121 * sin(PI * t) - (.989 * l - .171) * t * t
		b.hip = arc
	var leg_bell: float = .218 * bell(t, .2, .527, .89)
	var leg_lift: float = .345 * bell(t, .01, .519, .994)
	var leg_settle: float = smoothstep(.261, .383, age)
	var leg_z_rot: Basis = Basis(Z, handed * tip * .719)
	for i in 2:
		var side_x: float = 1. if i else -1.
		var scissor: float = side_x * handed
		var throw_leg: float = pitch - .225 + .427 * scissor - leg_bell
		var shin: Basis = frame * Basis(X, throw_leg) * leg_z_rot
		var ankle: Vector3 = b.hip + shin * Vector3(side_x * .207, -.694, .098) * r
		ankle.y += leg_lift
		ankle.y = lerpf(maxf(.108 * r, ankle.y), .128 * r, leg_settle)
		b.foot[i] = (b.foot[i] as Vector3).lerp(ankle, smoothstep(.428 if scissor > 0. else .557, 1., u))
	var v: Vector3 = b.hip + target * lerpf(.362, -.262, fall) + out * .15 + Y * lerpf(.042, .373, fall)
	# Guide the caught arm beside the belt while it turns over.
	var sleeve: Vector3 = b.hip + b.chest * Vector3(-.376, .408, .171)
	var swing: float = smoothstep(.019, .118, age) if handed < 0. else smoothstep(.426, .883, u)
	var fly_arm: float = swing * (1. - smoothstep(.152, .26, age))
	v = v.lerp(sleeve, fly_arm)
	if hit and handed > 0.:
		# Once the back clears the belt, the turning hips run ahead of
		# both hands. Keep the sleeve between the shoulder sockets.
		var guide: Vector3 = shoulder(a, 1, l).lerp(shoulder(b, 0, r), .5)
		var travel_arm: float = smoothstep(.033, .232, age)
		guide += Y * lerpf(-.294, .019, travel_arm)
		guide += target * lerpf(-.083, .178, travel_arm) - across * (.043 + .028 * fly_arm)
		v = v.lerp(guide, smoothstep(.007, .096, age))
	# When the turn goes across the opposite hip, draw the upper
	# sleeve across the chest. The free arm never reaches through it.
	var waist: Vector3 = b.hip + target * .059 - out * .107 + Y * .077
	if handed < 0.:
		var wing: Vector3 = a.hip + a.chest * Vector3(.029, .338, .313)
		waist = waist.lerp(wing, smoothstep(.217, .614, u))
	var slap: Vector3 = b.hip + b.chest * Vector3(.537, .293, .174) * r
	if hit: slap.y = lerpf(slap.y, .118, smoothstep(.142, .253, age))
	_grip_out[0] = v
	_grip_out[1] = waist
	_grip_out[2] = smoothstep(.229, .938, u)
	_grip_out[3] = slap
	return _grip_out

func outside_reap(a: Shape, b: Shape, gap: Vector3, travel: Vector3, fall: float, l: float, r: float) -> Array:
	var u: float = phase
	var step: float = smoothstep(.027, .62, u)
	var sweep: float = smoothstep(.566, 1., u)
	var follow: float = smoothstep(.0, .206, age)
	var launch_foot: float = bell(u, .21, .624, .985)
	var face: Basis = Basis(Y, atan2(target.x, target.z))
	var across: Vector3 = Y.cross(target)
	a.hip += Vector3(.173, -.063, .19) * step + Vector3(.058, .045, .106) * sweep
	# Step past the hip and follow the fall. Both shoulders need
	# to stay within a real arm's length of the shared sleeve.
	var pass_step: float = smoothstep(.014, .229, age)
	var over: float = smoothstep(.0, .21, age)
	a.hip += Vector3(.009, -.109, .038) * follow
	a.hip += Vector3(-.092, -.073, .175) * pass_step
	a.pelvis = Basis(Y, -.416 + .762 * step - .848 * sweep)
	a.chest = Basis(Z, -.306 * step) * Basis(X, .195 - .157 * step + .62 * sweep + .291 * follow + .148 * over) * Basis(Y, -.27 + .518 * step - .721 * sweep)
	a.look = Basis(Y, -.438) * Basis(X, .16 + .405 * sweep + .35 * follow)
	var af1: Vector3 = Vector3(.318, .105 * l, .492) + Vector3(-.082, .0, .187) * pass_step
	af1.y += .057 * sin(PI * pass_step)
	a.foot[1] = af1
	var af0: Vector3 = (a.foot[0] as Vector3).lerp(Vector3(-.257, .317, .974), step)
	af0 += Vector3(.04, .113, -.71) * sweep + Y * (.084 * launch_foot)
	a.foot[0] = af0.lerp(Vector3(-.17, .103, .087), smoothstep(.094, .273, age))
	var lean: float = .972 * sweep + .564 * fall
	b.hip += target * (.058 * step) - Y * (.15 * sweep)
	b.hip = b.hip.lerp(gap + Y * .149, fall) + travel * (.453 + .33 * fall)
	b.hip.y -= .051 * bell(age, .177, .22, .263)
	var face_pi: Basis = face * Basis(X, lean) * Basis(Y, PI)
	b.chest = face_pi * Basis(Z, -.163 * sweep)
	b.look = face * Basis(X, lean - .26) * Basis(Y, PI)
	b.pelvis = face * Basis(X, lean * .934) * Basis(Y, PI)
	b.foot[1] = (b.foot[1] as Vector3) + Vector3(-.044, .38, -.428) * sweep
	b.foot[0] = (b.foot[0] as Vector3) + Vector3(.082, .096, -.18) * sweep
	for i in 2:
		var ankle: Vector3 = b.hip - target * (.568 if i else .43) + across * (.18 if i == 0 else -.18)
		ankle.y = .105 * r
		b.foot[i] = (b.foot[i] as Vector3).lerp(ankle, fall)
	var wrist: Vector3 = b.hip + Vector3(.29, .39, -.109) + target * (.412 * fall)
	var collar: Vector3 = shoulder(b, front, r) + Vector3(.014, -.062, -.07)
	var slap: Vector3 = b.hip + Vector3(-.336, .363, .13) + target * .196
	slap.y = lerpf(slap.y, .126, fall)
	_grip_out[0] = wrist
	_grip_out[1] = collar
	_grip_out[2] = step
	_grip_out[3] = slap
	return _grip_out


# A shoulder rolls across the paving before the free hand posts. Tuck
# the rear knee under the belt and drive off the other foot. Positions
# are measured in the same fixed world frame as the throw. Only the
# collision capsule knows how far the slide will actually carry.
func rise(b: Shape, ground: Vector3, landing: float, r: float, wrist: Vector3, free: Vector3) -> Array:
	var t: float = age - landing
	var reap: bool = form == "reap" or form == "leg_turn"
	if not impact.is_finite():
		impact = b.hip
		plant_side = 1. if reap else handed
		rear_side = -1. if reap else handed
	var arrive: float = 1. - pow(1. - clampf(t / .395, .0, 1.), 1.38)
	var across: Vector3 = (ground - impact) * FLAT
	var waist: Vector3 = impact + across * arrive
	var origin: Vector3 = ground.lerp(waist, .28)
	getup = Basis(Y, atan2(-origin.x, -origin.z))
	var sit: float = smoothstep(.012, .313, t)
	var rock: float = bell(t, .0, .264, .526)
	var knee: float = bell(t, .116, .354, .606)
	var push: float = smoothstep(.239, .562, t)
	var uncoil: float = smoothstep(.108, .411, t)
	var lean: float = plant_side
	var landing_hip: Vector3 = b.hip
	var base: Vector3 = getup * Vector3(lean * .095 * rock, .0, -.071 * rock + .069 * knee)
	b.hip = waist + base * r
	b.hip.y = lerpf(impact.y, ground.y + .149 * r, smoothstep(.014, .082, t))
	b.hip.y += (.031 * rock + .144 * knee + .583 * push) * r
	# Come up over one shoulder, chin first. Hold the belt low until
	# the boot can carry it. Let the spine uncoil after the pelvis.
	var roll: Basis = getup * Basis(Y, -.211 * lean) * Basis(Z, -lean * (.604 * rock + .143 * knee)) * Basis(X, -.427 + .591 * smoothstep(.16, .294, t) + .668 * knee)
	b.chest = b.chest.slerp(roll, sit)
	b.look = b.look.slerp(getup * Basis(Z, -lean * .29 * rock) * Basis(X, -.24 + .426 * sit + .345 * knee), smoothstep(.0, .249, t))
	b.pelvis = b.pelvis.slerp(getup * Basis(Y, lean * .354) * Basis(X, .273 * knee) * Basis(Z, -lean * .176 * rock), uncoil)
	var aim_flat: Vector3 = (b.hip - ground) * FLAT
	var settle_p: float = smoothstep(.41, .633, t)
	for i in 2:
		var s: float = 1. if i else -1.
		var post: bool = s == rear_side
		var tap: float = .366 if post else .241
		var load: float = smoothstep(.018 if post else .0, tap, t)
		var rear: float = bell(t, .124, .332, .532) if post else .0
		var heel: Vector3 = ground + getup * Vector3(s * (.216 + .084 * rear), .102 * r, -.349 if post else .318)
		if t >= tap:
			if not prints[i].is_finite(): prints[i] = heel
			heel = prints[i].lerp(heel, settle_p)
		heel.y += .086 * rear
		# The heel passes round the folded thigh, not through it.
		var shoe: Vector3 = b.foot[i]
		var out: Vector3 = (shoe - landing_hip) * FLAT
		var steady: float = smoothstep(.083, tap, t)
		var to: Vector3 = (heel - b.hip + aim_flat * (1. - steady)) * FLAT
		var out_len: float = out.length()
		var radius: float = minf(.689, lerpf(out_len, to.length(), load))
		var out_n: Vector3 = out / out_len if out_len > .00001 else Vector3.ZERO
		var axis: Vector3 = out_n.rotated(Y, out.signed_angle_to(to, Y) * load)
		var sin_load: float = sin(PI * load)
		var sweep: float = maxf(radius, (.446 if post else .387) * sin_load)
		var place: Vector3 = b.hip + axis * sweep
		place.y = lerpf(shoe.y, heel.y, load) + (.035 if post else .011) * sin_load
		b.foot[i] = place
	# The downstage hand blocks the fall and stays put for the push.
	_rise_out[0] = wrist
	_rise_out[1] = free
	var s_palm: float = smoothstep(.036, .17, t)
	var arc_h: float = smoothstep(.253, .529, t)
	var sin_arc: float = sin(PI * arc_h)
	var let_go: float = smoothstep(.018, .123, t)
	var prepare: float = smoothstep(.133, .336, t)
	for i in 2:
		var s: float = 1. if i else -1.
		var post: bool = s == lean
		var at: Vector3 = shoulder(b, i, r) + b.chest * Vector3(s * .085, .058 + .039 * push, .266 if post else .332) * r
		if post:
			var palm: Vector3 = waist + getup * Vector3(.483 * lean, .0, .375)
			palm.y = ground.y + .082 * r
			if t >= .174:
				if not posted.is_finite(): posted = palm
				palm = posted
			var where: Vector3 = (_rise_out[i] as Vector3).lerp(palm, s_palm)
			_rise_out[i] = where.lerp(at, arc_h) + getup * Vector3(lean * .099, .0, .157) * sin_arc
		else:
			# Tuck the free hand to the shoulder as the back heels over.
			# Its path follows the ribs rather than cutting across them.
			var lead_h: Vector3 = b.hip + b.chest * Vector3(.448 * s, .388, .239) * r
			at += getup * Vector3(.129 * s, -.102, .116) * rock
			_rise_out[i] = (_rise_out[i] as Vector3).lerp(lead_h, let_go).lerp(at, prepare)
	return _rise_out

func recover_leg(p: Shape, orient: Basis, i: int, landing: float) -> void:
	if other.dead: return
	var s: float = 1. if i else -1.
	var back_foot: bool = s == rear_side
	var t: float = age - landing
	var frame: Basis = orient * getup
	var fold: float = bell(t, .13, .342, .519) if back_foot else .0
	var leg: Basis = frame * Basis(Y, s * .318) * Basis(X, 1.21 * fold)
	var turn: float = smoothstep(.001, .361 if back_foot else .217, t)
	var pole: Vector3 = frame * Vector3(s * (.337 + .444 * fold), .762 - .956 * fold, .91)
	p.knee[i] = (p.knee[i] as Vector3).lerp(pole, turn)
	p.toe[i] = (p.toe[i] as Basis).slerp(leg, turn)
