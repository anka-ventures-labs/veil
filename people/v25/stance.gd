extends RefCounted
## A combat pose in the fighter's own fitted metres. X points left and Z
## forward. [0] is always the right chain. Angles are in radians.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
static var _base_pelvis: Basis = Basis(Y, -.455)
static var _base_chest: Basis = Basis(Y, -.351) * Basis(X, .136)
static var _base_look: Basis = Basis(X, .113)
static var _base_toe_0: Basis = Basis(Y, -.62)
static var _base_toe_1: Basis = Basis(Y, .145)
static var _style_open := PackedFloat32Array([.18, .44, .05, .65])
static var _style_hip_y := PackedFloat32Array([-.023, -.037, -.034, -.011])
static var _style_hip_z := PackedFloat32Array([.014, -.052, .034, -.019])
static var _style_hand_1 := PackedVector3Array([Vector3(.024, .025, -.10), Vector3(.027, .031, .081), Vector3(.068, -.007, -.127), Vector3(-.027, -.025, .055)])
static var _style_hand_0 := PackedVector3Array([Vector3(.043, -.064, .002), Vector3(.01, -.053, .042), Vector3(.022, .023, .029), Vector3(.024, -.035, .047)])
static var _style_chest: Array[Basis] = [
	Basis(Y, .17) * Basis(X, .05),
	Basis(Y, -.207) * Basis(X, .115),
	Basis(Y, .13) * Basis(X, .08),
	Basis(Y, -.083) * Basis(X, -.02),
]
static var _style_foot_1_x := PackedFloat32Array([.044, .019, .061, .07])
static var _style_foot_0_z := PackedFloat32Array([.06, -.02, .102, -.017])
var hip := Vector3(-.017,.802,-.033)
var pelvis: Basis = _base_pelvis
var chest: Basis = _base_chest
var look: Basis = _base_look
var hand := [Vector3(-.174,1.404,.211),Vector3(.134,1.363,.40)]
var elbow := [Vector3(-.254,-1.,-.28),Vector3(.366,-1.,-.42)]
var foot := [Vector3(-.186,.102,-.258),Vector3(.141,.102,.257)]
var knee := [Vector3(-.48,.0,1.),Vector3(.16,0.,1.)]
var toe := [_base_toe_0,_base_toe_1]
var fist := [.83,.54]
var palm := [Vector3.ZERO,Vector3.ZERO]
var fingers := [Vector3.ZERO,Vector3.ZERO]
var reach := [0.,0.]
var raised := [false,false]
var glove := [0.,0.]
var locked := 0.
var releasing := -1
var grounded := true
var on_floor := false
var power := .0
var side := 1.
var moving := false
var blade := false
var support := -1
# The impact point is the metacarpal, heel of the palm or shoulder.
# Extension is the preferred span of the bent arm at the instant of impact.
var knuckle:=[Vector3.INF,Vector3.INF]
var striking_palm:=[Vector3.INF,Vector3.INF]
var extension:=.0
var carry:=[Vector3.ZERO,Vector3.ZERO]
var ram:=Vector3.INF
var knee_lock:=.0
var leg_goal := [Vector3.ZERO, Vector3.ZERO]
var arm_goal := [Vector3.ZERO, Vector3.ZERO]
var wrist_axis := [Vector3.ZERO, Vector3.ZERO]
var wrist_strength := [0.,0.]
var grip_dir := [Vector3.ZERO,Vector3.ZERO]
var post := [Vector3.ZERO,Vector3.ZERO]
var foregrip := false
var blade_goal := Vector3.INF
var slice := .0
var contact := 0.
var tense := .0
var attacking := -1
var flight := 0.
var form := ""
var anchor := .0
# A raised foot follows the shin. A turning supporting foot moves the
# heel around the ball of the foot. Values stay local to this sample.
var plantar := [Vector3.ZERO, Vector3.ZERO]
var articulated := [0., 0.]
var swivel := .0
var turn := 0.
var shape := 0.
var weight := 0.

func reset() -> void:
	hip = Vector3(-.017, .802, -.033)
	pelvis = _base_pelvis
	chest = _base_chest
	look = _base_look
	hand[0] = Vector3(-.174, 1.404, .211); hand[1] = Vector3(.134, 1.363, .40)
	elbow[0] = Vector3(-.254, -1., -.28); elbow[1] = Vector3(.366, -1., -.42)
	foot[0] = Vector3(-.186, .102, -.258); foot[1] = Vector3(.141, .102, .257)
	knee[0] = Vector3(-.48, .0, 1.); knee[1] = Vector3(.16, 0., 1.)
	toe[0] = _base_toe_0; toe[1] = _base_toe_1
	fist[0] = .83; fist[1] = .54
	palm[0] = Vector3.ZERO; palm[1] = Vector3.ZERO
	fingers[0] = Vector3.ZERO; fingers[1] = Vector3.ZERO
	reach[0] = 0.; reach[1] = 0.
	raised[0] = false; raised[1] = false
	glove[0] = 0.; glove[1] = 0.
	locked = 0.
	releasing = -1
	grounded = true
	on_floor = false
	power = .0
	side = 1.
	moving = false
	blade = false
	support = -1
	knuckle[0] = Vector3.INF; knuckle[1] = Vector3.INF
	striking_palm[0] = Vector3.INF; striking_palm[1] = Vector3.INF
	extension = .0
	carry[0] = Vector3.ZERO; carry[1] = Vector3.ZERO
	ram = Vector3.INF
	knee_lock = .0
	leg_goal[0] = Vector3.ZERO; leg_goal[1] = Vector3.ZERO
	arm_goal[0] = Vector3.ZERO; arm_goal[1] = Vector3.ZERO
	wrist_axis[0] = Vector3.ZERO; wrist_axis[1] = Vector3.ZERO
	wrist_strength[0] = 0.; wrist_strength[1] = 0.
	grip_dir[0] = Vector3.ZERO; grip_dir[1] = Vector3.ZERO
	post[0] = Vector3.ZERO; post[1] = Vector3.ZERO
	foregrip = false
	blade_goal = Vector3.INF
	slice = .0
	contact = 0.
	tense = .0
	attacking = -1
	flight = 0.
	form = ""
	anchor = .0
	plantar[0] = Vector3.ZERO; plantar[1] = Vector3.ZERO
	articulated[0] = 0.; articulated[1] = 0.
	swivel = .0
	turn = 0.
	shape = 0.
	weight = 0.

static func bell(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))
static func hold(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))
static func drive(t: float, start: float, peak: float, let_go: float, end: float) -> float:
	# Accelerate into contact. The ease out comes *after* hitting, so the
	# last 1/30 s carries speed even when physics runs at 120 Hz.
	var x: float = clampf((t-start)/maxf(.001,peak-start),0.,1.)
	return (x*x*(2.28-1.28*x))*(1.-smoothstep(let_go,end,t))

func guard(flow, block: bool, stride: bool) -> void:
	var k: PackedFloat32Array = flow.rhythm()
	var frame: Array = flow.body.build
	var s: float = flow.duck_side
	var cover_: float = flow.cover
	var shift: float = cover_ * s
	var lead: float = flow.challenge
	var tight: float = 1. if block else cover_ * .81
	var flow_time: float = flow.time
	var tired_: float = flow.tired
	var breath: float = sin(flow_time * (3.31 + tired_ * .7))
	var ready: float = flow.attention
	var style: int = flow.style
	var bounce: float = sin(flow_time * 5.1 + float(style)) * .5 + .5
	var player: bool = flow.holder.role == "player"
	var turn_in: float = clampf(flow.holder._leading, -2., 2.)
	var open: float = (.85 if player else _style_open[style]) * (1. - tight)
	if not player:
		# A boxer, an open-handed guard, a high shell, and a loose long guard.
		# Each keeps a different negative space between wrists and face.
		hip.y += _style_hip_y[style]
		hip.z += _style_hip_z[style]
		hand[1] = (hand[1] as Vector3) + _style_hand_1[style]
		hand[0] = (hand[0] as Vector3) + _style_hand_0[style]
		chest *= _style_chest[style]
		foot[1].x += _style_foot_1_x[style]
		foot[0].z += _style_foot_0_z[style]
		var unready: float = 1. - ready
		hand[0].y -= .057 * unready
		hand[1].y -= .081 * unready
		fist[0] = .991 - .135 * open
		fist[1] = .993 - .143 * open
	else:
		# Forward measuring palm with the rear fist beneath the cheek.
		hand[1] = (hand[1] as Vector3) + Vector3(-.037, -.031, .092)
		hand[0] = (hand[0] as Vector3) + Vector3(.047, -.066, .062)
		palm[1] = Vector3(-.76, .07, .65) * open
		fist[1] = .077
		fist[0] = .976
		glove[0] = -.12
	hip += Vector3(k[0] * .82 + .064 * shift, k[1] + .007 * breath - .082 * tight + .016 * bounce, k[2] + .048 * lead - .014 * breath)
	pelvis *= Basis(Y, k[3] - .10 * lead - .085 * turn_in)
	chest *= Basis.from_euler(Vector3(k[4] + .127 * tight, k[5] - .16 * shift - .21 * lead + .126 * turn_in, k[6] - .147 * shift))
	look *= Basis(X, .117 * tight + .024 * breath)
	var f0_off: float = (float(frame[0]) - 42.) * .002
	var f3_off: float = (float(frame[3]) - 96.) * .0018
	var f4_off: float = float(frame[4]) * .003
	var breath_y: float = breath * .01 - .047 * tired_
	var elbow_scale: float = 1. - tight * .74
	for i in 2:
		var sign_x: float = 1. if i else -1.
		var h: Vector3 = (hand[i] as Vector3) + Vector3(shift * .097 + sign_x * f0_off, k[7 + 2 * i] + breath_y, k[8 + 2 * i] + lead * .076 * float(i) + f4_off)
		foot[i].x += f3_off * sign_x
		hand[i] = h.lerp(Vector3(.112 * sign_x + shift * .16, 1.49 - .018 * float(i), .24 + .067 * float(i)), tight)
		elbow[i].x *= elbow_scale
		fist[i] = lerpf(float(fist[i]), .98, tight)
		toe[i] = (toe[i] as Basis) * Basis(X, k[11 + i] * .76)
	var bump: float = flow.guard_bump
	if block and bump > 0.:
		# Absorb the strike with the forearms, keeping both fists
		# between the brows and the incoming hand as the weight shifts.
		var check: float = bell(1. - bump, .0, .28, 1.)
		hip += Vector3(.012, -.063, -.09) * check
		chest *= Basis(X, -.18 * check)
		look *= Basis(X, -.106 * check)
		var hand_off: Vector3 = Vector3(.012, -.067, -.134) * check
		var elbow_off: float = .238 * check
		hand[0] = (hand[0] as Vector3) + hand_off
		hand[1] = (hand[1] as Vector3) + hand_off
		elbow[0].z -= elbow_off
		elbow[1].z -= elbow_off
		contact = check * .86
	moving = stride
	tense = tight

func reaction(id: String, t: float, s: float, strength: float) -> void:
	# Receipt, delayed catch step, then re-stack the spine above the hips.
	var slip := false
	var shield := false
	var wind := false
	var high := false
	var lateral := false
	var pop: float = hold(t, 0., .188, .229, .82)
	var mass: float = hold(t, .045, .335, .49, 1.)
	var trail: float = bell(t, .14, .48, .942)
	var catch: float = bell(t, .15, .301, .51)
	var energy: float = lerpf(.82, 1.08, minf(1., strength))
	var tilt: float = .16
	var down: float = .081
	var yaw: float = .0
	var lift: float = .0
	var rock: float = -.155
	var aside: float = .0
	var face: float = 0.
	var head_yaw: float = 0.
	match id:
		"flinch":
			high = true
			down = .031; tilt = -.226; head_yaw = .452 * s; rock = -.061; face = -.284
		"hit", "rock":
			high = true
			tilt = -.39; head_yaw = .379 * s; rock = -.17; face = -.48; aside = .068 * s
		"lifted":
			high = true
			down = -.045; tilt = -.5; face = -.69; lift = .112; rock = -.146; yaw = .26 * s
		"buckle", "over_hip":
			wind = true
			down = .351; tilt = .524; face = .457; yaw = -.36 * s; rock = -.12; aside = .095 * s
		"fold", "drawn":
			wind = true
			down = .18; tilt = .712; face = .65; rock = -.183; yaw = .143 * s
		"tipped":
			down = .18; tilt = .712; face = .65; rock = -.183; yaw = .143 * s
		"reel_left":
			lateral = true; s = 1.
			tilt = -.069; face = -.159; yaw = 1.14 * s; aside = .191 * s; head_yaw = 1.29 * s
		"reel_right":
			lateral = true; s = -1.
			tilt = -.069; face = -.159; yaw = 1.14 * s; aside = .191 * s; head_yaw = 1.29 * s
		"opened", "bound_arm":
			lateral = true
			tilt = -.069; face = -.159; yaw = 1.14 * s; aside = .191 * s; head_yaw = 1.29 * s
		"brace":
			shield = true
			down = .108; rock = -.156; tilt = .293; face = .298; head_yaw = .327 * s
		"slip_left":
			slip = true; shield = true; s = 1.
			pop = hold(t, 0., .29, .52, .923)
			mass = hold(t, 0., .25, .55, .94)
			aside = .214 * s; tilt = .381; face = .22; down = .265; rock = .074; yaw = .55 * s; head_yaw = -.175 * s
		"slip_right":
			slip = true; shield = true; s = -1.
			pop = hold(t, 0., .29, .52, .923)
			mass = hold(t, 0., .25, .55, .94)
			aside = .214 * s; tilt = .381; face = .22; down = .265; rock = .074; yaw = .55 * s; head_yaw = -.175 * s
		"dodge":
			slip = true; shield = true
			pop = hold(t, 0., .29, .52, .923)
			mass = hold(t, 0., .25, .55, .94)
			aside = .214 * s; tilt = .381; face = .22; down = .265; rock = .074; yaw = .55 * s; head_yaw = -.175 * s
	contact = pop * .84
	hip += Vector3(aside, -down, rock) * mass
	pelvis *= Basis(Y, yaw * .55 * trail) * Basis(Z, -aside * .58 * mass)
	chest *= Basis(Y, yaw * pop) * Basis(X, tilt * energy * pop) * Basis(Z, -aside * 1.67 * pop)
	look *= Basis(Y, head_yaw * pop) * Basis(X, face * energy * pop + .13 * trail) * Basis(Z, -aside * 1.26 * pop)
	var hand_w: float = pop * .74 + trail * .26
	var fist_v: float = .91 if shield else .84 - .671 * pop
	var step_idx: int = (1 if s > 0. else 0) if (lateral or slip) else 0
	for i in 2:
		var q: float = 1. if i else -1.
		var dest: Vector3
		if shield: dest = Vector3(.138 * q + aside, 1.427 - down, .26 + .093 * float(i))
		elif wind: dest = Vector3(.153 * q + .26 * aside, 1.026 - down, .363)
		elif high: dest = Vector3((.32 + .2 * lift) * q, 1.246 + lift, .255 - .142 * trail)
		elif lateral: dest = Vector3(.525 * q, 1.098 + .213 * q * s, -.351 * q * s + .072)
		else: dest = Vector3(.458 * q, 1.28 - down, .14)
		hand[i] = (hand[i] as Vector3).lerp(dest, hand_w)
		fist[i] = fist_v
		elbow[i].x += q * .218 * pop
		if i == step_idx:
			foot[i].x += aside * 1.46 * mass
			foot[i].z += (.21 if slip else -.218) * mass
			foot[i].y += .135 * catch
			raised[i] = catch > .04
			toe[i] = (toe[i] as Basis) * Basis(Y, yaw * .585 * trail)
			support = 1 - i
		elif wind:
			foot[i].x += q * .129 * mass
	if id == "buckle": knee[0] = Vector3(.21, 0., 1.)
