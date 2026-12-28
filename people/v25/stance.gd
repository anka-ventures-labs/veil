extends RefCounted
## A combat pose in the fighter's own fitted metres. X points left and Z
## forward. [0] is always the right chain. Angles are in radians.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var hip := Vector3(-.017,.802,-.033)
var pelvis := Basis(Y,-.455)
var chest := Basis(Y,-.351)*Basis(X,.136)
var look := Basis(X,.113)
var hand := [Vector3(-.174,1.404,.211),Vector3(.134,1.363,.40)]
var elbow := [Vector3(-.254,-1.,-.28),Vector3(.366,-1.,-.42)]
var foot := [Vector3(-.186,.102,-.258),Vector3(.141,.102,.257)]
var knee := [Vector3(-.48,.0,1.),Vector3(.16,0.,1.)]
var toe := [Basis(Y,-.62),Basis(Y,.145)]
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

static func bell(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))
static func hold(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))
static func drive(t: float, start: float, peak: float, let_go: float, end: float) -> float:
	# Accelerate into contact. The ease out comes *after* hitting, so the
	# last 1/30 s carries speed even when physics runs at 120 Hz.
	var x:=clampf((t-start)/maxf(.001,peak-start),0.,1.)
	return (x*x*(2.28-1.28*x))*(1.-smoothstep(let_go,end,t))

func guard(flow,block: bool,stride: bool) -> void:
	var k: PackedFloat32Array=flow.rhythm()
	var frame: Array=flow.body.build
	var s: float=flow.duck_side
	var shift: float=flow.cover*s
	var lead: float=flow.challenge
	var tight: float=1. if block else flow.cover*.81
	var breath: float=sin(flow.time*(3.31+flow.tired*.7))
	var ready: float=flow.attention
	var bounce:=sin(float(flow.time)*5.1+float(flow.style))*.5+.5
	var style: int=flow.style
	var player: bool=flow.holder.role=="player"
	var turn_in: float=clampf(flow.holder._leading,-2.,2.)
	var open: float=(.85 if player else [.18,.44,.05,.65][style])*(1.-tight)
	if not player:
		# A boxer, an open-handed guard, a high shell, and a loose long guard.
		# Each keeps a different negative space between wrists and face.
		hip.y+=[-.023,-.037,-.034,-.011][style]
		hip.z+=[.014,-.052,.034,-.019][style]
		hand[1]+= [Vector3(.024,.025,-.10),Vector3(.027,.031,.081),Vector3(.068,-.007,-.127),Vector3(-.027,-.025,.055)][style]
		hand[0]+= [Vector3(.043,-.064,.002),Vector3(.01,-.053,.042),Vector3(.022,.023,.029),Vector3(.024,-.035,.047)][style]
		chest*=Basis(Y,[.17,-.207,.13,-.083][style])*Basis(X,[.05,.115,.08,-.02][style])
		foot[1].x+=[.044,.019,.061,.07][style]
		foot[0].z+=[.06,-.02,.102,-.017][style]
		hand[0].y-=.057*(1.-ready)
		hand[1].y-=.081*(1.-ready)
		fist[0]=.991-.135*open
		fist[1]=.993-.143*open
	else:
		# Forward measuring palm with the rear fist beneath the cheek.
		hand[1]+=Vector3(-.037,-.031,.092)
		hand[0]+=Vector3(.047,-.066,.062)
		palm[1]=Vector3(-.76,.07,.65)*open
		fist[1]=.077
		fist[0]=.976
		glove[0]=-.12
	hip+=Vector3(k[0]*.82+.064*shift,k[1]+.007*breath-.082*tight+.016*bounce,k[2]+.048*lead-.014*breath)
	pelvis*=Basis(Y,k[3]-.10*lead-.085*turn_in)
	chest*=Basis.from_euler(Vector3(k[4]+.127*tight,k[5]-.16*shift-.21*lead+.126*turn_in,k[6]-.147*shift))
	look*=Basis(X,.117*tight+.024*breath)
	for i in 2:
		var sign_x:=1. if i else -1.
		hand[i]+=Vector3(shift*.097+sign_x*(frame[0]-42.)*.002,k[7+2*i]+breath*.01-.047*flow.tired,k[8+2*i]+lead*.076*i+frame[4]*.003)
		foot[i].x+=(frame[3]-96.)*.0018*sign_x
		hand[i]=hand[i].lerp(Vector3(.112*sign_x+shift*.16,1.49-.018*i,.24+.067*i),tight)
		elbow[i].x*=1.-tight*.74
		fist[i]=lerpf(fist[i],.98,tight)
		toe[i]*=Basis(X,k[11+i]*.76)
	if block and flow.guard_bump>0.:
		# Absorb the strike with the forearms, keeping both fists
		# between the brows and the incoming hand as the weight shifts.
		var check:=bell(1.-flow.guard_bump,.0,.28,1.)
		hip+=Vector3(.012,-.063,-.09)*check
		chest*=Basis(X,-.18*check)
		look*=Basis(X,-.106*check)
		for i in 2:
			hand[i]+=Vector3(.012,-.067,-.134)*check
			elbow[i].z-=.238*check
		contact=check*.86
	moving=stride
	tense=tight

func reaction(id: String,t: float,s: float,strength: float) -> void:
	# Receipt, delayed catch step, then re-stack the spine above the hips.
	var slip:=id in ["slip_left","slip_right","dodge"]
	var shield:=slip or id=="brace"
	var wind:=id in ["buckle","fold","drawn","over_hip"]
	var high:=id in ["lifted","rock","flinch","hit"]
	var lateral:=id in ["reel_left","reel_right","opened","bound_arm"]
	if id in ["reel_left","slip_left"]:s=1.
	if id in ["reel_right","slip_right"]:s=-1.
	var pop:=hold(t,0.,.188,.229,.82)
	var mass:=hold(t,.045,.335,.49,1.)
	var trail:=bell(t,.14,.48,.942)
	var catch:=bell(t,.15,.301,.51)
	var energy:=lerpf(.82,1.08,minf(1.,strength))
	var tilt:=.16
	var down:=.081
	var yaw:=.0
	var lift:=.0
	var rock:=-.155
	var aside:=.0
	var face:=0.
	var head_yaw:=0.
	match id:
		"flinch":
			down=.031; tilt=-.226; head_yaw=.452*s; rock=-.061; face=-.284
		"hit","rock":
			tilt=-.39; head_yaw=.379*s; rock=-.17; face=-.48; aside=.068*s
		"lifted":
			down=-.045; tilt=-.5; face=-.69; lift=.112; rock=-.146; yaw=.26*s
		"buckle","over_hip":
			down=.351; tilt=.524; face=.457; yaw=-.36*s; rock=-.12; aside=.095*s
		"fold","drawn","tipped":
			down=.18; tilt=.712; face=.65; rock=-.183; yaw=.143*s
		"reel_left","reel_right","opened","bound_arm":
			tilt=-.069; face=-.159; yaw=1.14*s; aside=.191*s; head_yaw=1.29*s
		"brace":
			down=.108; rock=-.156; tilt=.293; face=.298; head_yaw=.327*s
		"dodge","slip_left","slip_right":
			pop=hold(t,0.,.29,.52,.923)
			mass=hold(t,0.,.25,.55,.94)
			aside=.214*s; tilt=.381; face=.22; down=.265; rock=.074; yaw=.55*s; head_yaw=-.175*s
	contact=pop*.84
	hip+=Vector3(aside,-down,rock)*mass
	pelvis*=Basis(Y,yaw*.55*trail)*Basis(Z,-aside*.58*mass)
	chest*=Basis(Y,yaw*pop)*Basis(X,tilt*energy*pop)*Basis(Z,-aside*1.67*pop)
	look*=Basis(Y,head_yaw*pop)*Basis(X,face*energy*pop+.13*trail)*Basis(Z,-aside*1.26*pop)
	for i in 2:
		var q:=1. if i else -1.
		var dest:=Vector3(.458*q,1.28-down,.14)
		if shield:dest=Vector3(.138*q+aside,1.427-down,.26+.093*i)
		elif wind:dest=Vector3(.153*q+.26*aside,1.026-down,.363)
		elif high:dest=Vector3((.32+.2*lift)*q,1.246+lift,.255-.142*trail)
		elif lateral:dest=Vector3(.525*q,1.098+.213*q*s,(-.351*q*s+.072))
		hand[i]=hand[i].lerp(dest,pop*.74+trail*.26)
		fist[i]=.91 if shield else .84-.671*pop
		elbow[i].x+=q*.218*pop
		var step:=i==(1 if s>0. else 0) if lateral or slip else i==0
		if step:
			foot[i].x+=aside*1.46*mass
			foot[i].z+=(.21 if slip else -.218)*mass
			foot[i].y+=.135*catch
			raised[i]=catch>.04
			toe[i]*=Basis(Y,yaw*.585*trail)
			support=1-i
		elif wind:foot[i].x+=q*.129*mass
	if id=="buckle":knee[0]=Vector3(.21,0.,1.)
