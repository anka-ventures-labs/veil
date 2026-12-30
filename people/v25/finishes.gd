extends RefCounted
## The E endings. Fight drives u to exactly 1 on the damage frame.
## The entry and exit are in fitted metres, including the flight of
## the belt. No second hit or cut to a canned two-character animation.
const Pose := preload("res://people/v25/stance.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static func draw(p,flow,u:float,target:Vector3) -> void:
	match flow.form:
		"flying_side": side_kick(p,u,target)
		"tornado": tornado(p,u,target)
		"turning_elbow": elbow(p,u,target)
		_: armed(p,flow,u,target)

# Compression, takeoff from one foot, free flight, load on the catch.
# The receiving knee flexes before the second foot touches the floor.
static func leap(p,u:float,start:float,end:float,rise:float,first:int) -> void:
	var t:=clampf((u-start)/(end-start),0.,1.)
	var load:=Pose.bell(u,.0,start*.45,start)
	var catch:=Pose.bell(u,end-.093,end+.112,2.142)
	var spring:=Pose.hold(u,.142,start,end,1.875)
	p.hip.y+=.061*spring+4.*rise*t*(1.-t)-.104*load-.13*catch
	p.support=first
	p.grounded=u<=start or u>=end
	p.raised[first]=u>.115 and u<end
	p.raised[1-first]=u>start-.034 and u<1.882
	p.tense=load+.67*catch
	p.contact=Pose.hold(u,.699,.964,1.101,1.463)
	p.attacking=1-first
	p.side=1. if first==1 else -1.
	p.fist=[.935,.94]

static func extension(p,ankle:Vector3,amount:float) -> Vector3:
	var joint:Vector3=p.pelvis*Vector3(-.088*p.side,.0,.0)
	var delta:Vector3=ankle-p.hip-joint
	var span:=sqrt(maxf(.104,.784*.784-delta.x*delta.x-delta.y*delta.y))
	var z:=clampf(ankle.z-joint.z-span,.043,.433)
	p.hip.z=lerpf(p.hip.z,z,amount)
	return p.hip+joint

static func guard(p,u:float,right:Vector3,left:Vector3) -> void:
	var pose:=Pose.hold(u,.0,.343,1.432,2.096)
	p.hand[0]=p.hand[0].lerp(p.hip+p.chest*right,pose)
	p.hand[1]=p.hand[1].lerp(p.hip+p.chest*left,pose)
	p.elbow[0]=p.chest*Vector3(-.574,-.852,-.263)
	p.elbow[1]=p.chest*Vector3(.386,-.824,-.327)

# Left knee leads. As the left foot tucks under, the rear knee passes
# it and the near heel drives straight through the breastbone.
static func side_kick(p,u:float,target:Vector3) -> void:
	leap(p,u,.317,1.519,.338,1)
	var lift:=Pose.hold(u,.112,.572,1.116,1.502)
	var top:=Pose.hold(u,.286,.86,1.142,1.682)
	var coil:=Pose.bell(u,.0,.373,.701)
	var follow:=Pose.bell(u,1.,1.149,1.421)
	var snap:=Pose.drive(u,.626,1.,1.062,1.503)
	var belt:=Pose.hold(u,.329,.981,1.092,1.892)
	p.power=snap
	p.hip+=Vector3(.041*top-.048*coil,.0,.155*top+.079*coil)
	p.pelvis=Basis(X,-.189*top)*Basis(Y,-.455-.211*coil+1.973*belt)*Basis(Z,-.223*top)
	p.chest=Basis(X,.136+.245*coil-.979*top)*Basis(Y,-.351-.179*coil+1.232*belt)*Basis(Z,.173*top)
	p.look=Basis(Y,.313*top)*Basis(X,.113+.104*coil+.115*top)*Basis(Z,.275*top)
	var ankle:=target+Vector3(-.02,.014,-.231)
	ankle.x=clampf(ankle.x,-.316,.328)
	ankle.y=clampf(ankle.y,.942,1.459)
	ankle.z=clampf(ankle.z,.379,1.255)
	var joint:=extension(p,ankle,Pose.hold(u,.505,.954,1.122,1.525))
	var chamber:=joint+Vector3(-.212,-.209,.192)
	var fold:=Pose.hold(u,.318,.712,1.436,1.887)
	p.foot[0]=p.foot[0].lerp(chamber,fold).lerp(ankle,snap)
	p.foot[0]+=Vector3(-.04,.06,.163)*Pose.bell(u,1.349,1.642,1.887)+Vector3(0.,-.028,.054)*follow
	p.knee[0]=p.knee[0].lerp(Vector3(.812,.553,.424),top)
	p.articulated[0]=Pose.hold(u,.289,.601,1.51,1.858)
	p.plantar[0]=Vector3(.507-.53*snap,-.088*top,-.056*top)
	var tuck:=Pose.hold(u,.439,.943,1.069,1.531)
	var trail:Vector3=p.hip+Vector3(.09,-.351,.143).lerp(Vector3(.018,-.227,-.406),tuck)
	p.foot[1]=p.foot[1].lerp(trail,lift)
	p.knee[1]=p.knee[1].lerp(Vector3(.75,-.357,.404),tuck)
	p.articulated[1]=Pose.hold(u,.187,.501,1.309,1.535)
	p.plantar[1]=Vector3(.485,.076,0.)
	var pull:=Vector3(-.157,.549,.326).lerp(Vector3(-.227,.731,.258),top)
	var steer:=Vector3(.118,.718,.457).lerp(Vector3(.671,.313,-.069),top)
	guard(p,u,pull,steer)
	# Open the space between the knuckles and the cheek. The arm
	# in front balances the heel and the trailing hand opens out.
	p.hand[0]=p.hand[0].lerp(p.hip+Vector3(-.281,.496,.267),top)
	p.hand[1]=p.hand[1].lerp(p.hip+Vector3(.291,.174,-.716),top)
	p.fist[1]-=.61*top

# Throw the shoulder first. Spot the target over it before the hips
# come round. Trade the raised right leg for a high left instep, then
# catch the floor with the right while the striking leg folds across.
static func tornado(p,u:float,target:Vector3) -> void:
	leap(p,u,.407,1.483,.302,0)
	var load:=Pose.bell(u,.0,.189,.417)
	var turn:=smoothstep(.191,.959,u)
	var recover:=smoothstep(1.096,1.964,u)
	var air:=Pose.hold(u,.448,.833,1.142,1.705)
	var sweep:=Pose.bell(u,.649,.859,1.)
	var follow:=Pose.bell(u,1.,1.235,1.591)
	var snap:=Pose.drive(u,.657,1.,1.041,1.526)
	var body:=-.455+.467*load-TAU*turn-.763*(turn-recover)-.407*follow
	var chest:=-.351+.584*load-TAU*smoothstep(.134,.864,u)-.304*air-.46*follow
	var head:=.398*load-TAU*smoothstep(.101,.795,u)-.296*follow
	p.power=snap
	p.hip+=Vector3(.091*load-.067*air,.0,.102*load+.138*air)
	p.pelvis=Basis(X,-.178*air)*Basis(Y,body)*Basis(Z,.487*air)
	p.chest=Basis(X,.136+.181*load-.688*air)*Basis(Y,chest)*Basis(Z,-.187*air)
	p.look=Basis(Y,head)*Basis(X,.113+.149*load)*Basis(Z,-.123*air)
	var ankle:=target+Vector3(.088,-.089,-.207)
	ankle.x=clampf(ankle.x,-.26,.369)
	ankle.y=clampf(ankle.y,1.252,1.669)
	ankle.z=clampf(ankle.z,.446,1.24)
	var joint:=extension(p,ankle,Pose.hold(u,.633,.959,1.12,1.46))
	var tuck:=Pose.hold(u,.362,.699,1.398,1.861)
	var heel:Vector3=joint+p.pelvis*Vector3(.137,-.49,-.092)
	var ready:=joint+Vector3(.341,-.163,.075).lerp(Vector3(-.24,-.266,.217),smoothstep(.989,1.324,u))
	heel=heel.lerp(ready,smoothstep(.493,.794,u))
	p.foot[1]=p.foot[1].lerp(heel,tuck).lerp(ankle,snap)
	p.foot[1]+=Vector3(.38,.18,-.104)*sweep+Vector3(-.401,-.034,-.098)*follow
	p.knee[1]=p.knee[1].lerp(p.pelvis*Z,turn).lerp(Vector3(-.901,.324,.087),air)
	p.articulated[1]=Pose.hold(u,.32,.593,1.552,1.85)
	p.plantar[1]=Vector3(.451+.328*snap,.055*air,.036*air)
	p.toe[1]=Basis(Y,.145-1.57*Pose.hold(u,.187,.463,.697,1.381))
	var wind:=Pose.hold(u,.192,.537,1.089,1.488)
	var fold:=Vector3(-.201,-.298,.139).lerp(Vector3(-.219,-.523,-.369),air)
	p.foot[0]=p.foot[0].lerp(p.hip+p.pelvis*fold,wind)
	p.knee[0]=p.knee[0].lerp(p.pelvis*Vector3(-.415,.019,1.),wind)
	p.articulated[0]=Pose.hold(u,.19,.52,1.24,1.496)
	p.plantar[0]=Vector3(.487,.0,.0)
	var arms:=Pose.bell(u,.152,.493,.75)
	var hook:=Vector3(-.186,.561,.341)+Vector3(-.346,.149,.02)*arms
	var reach:=Vector3(.213,.581,.281)+Vector3(.239,.006,-.094)*arms
	guard(p,u,hook,reach.lerp(Vector3(.706,.228,-.264),air))
	p.hand[0]=p.hand[0].lerp(p.hip+Vector3(-.304,.497,.241),air)
	p.fist[1]-=.529*air

# Turn inside the guard. Keep the hand folded and take the contact
# on the back of the elbow. The opposite arm protects the ribs.
static func elbow(p,u:float,target:Vector3) -> void:
	var wind:=Pose.bell(u,.0,.244,.485)
	var step:=Pose.hold(u,.085,.594,1.321,1.978)
	var exit:=smoothstep(1.012,1.887,u)
	var load:=Pose.bell(u,.083,.411,.852)
	var contact:=Pose.hold(u,.551,.97,1.044,1.68)
	var pass_by:=Pose.bell(u,.587,.838,1.018)
	var through:=Pose.bell(u,1.,1.242,1.531)
	var turn:=smoothstep(.165,1.075,u)
	var hip:=-.455-3.908*turn-2.375*exit
	var body:=-.351+.224*wind-4.141*smoothstep(.115,1.032,u)-2.142*exit-.341*through
	p.power=Pose.drive(u,.683,1.,1.055,1.422)
	p.attacking=0
	p.side=1.
	p.tense=load
	p.contact=Pose.hold(u,.67,.963,1.105,1.427)
	p.pelvis=Basis(Y,hip)
	p.chest=Basis(X,.136+.124*load+.078*contact)*Basis(Y,body)*Basis(Z,-.154*contact)
	p.look=Basis(Y,-5.526*smoothstep(.073,.902,u)-.757*exit)*Basis(X,.113+.134*load)
	p.hip+=Vector3(.087*load-.067*contact,.059*contact-.094*load,.129*step+.031*contact)
	p.support=1
	p.swivel=Pose.hold(u,.083,.383,.759,1.161)
	var pivot:=Pose.hold(u,.105,.591,1.063,1.722)
	p.toe[1]=Basis(Y,.145-2.087*pivot)*Basis(X,.268*pivot)
	p.foot[1]+=Vector3(.112,.036,-.041)*pivot
	p.knee[1]=p.toe[1]*Z
	var swing:=Pose.hold(u,.077,.338,.553,.907)
	p.raised[0]=u>.094 and u<.885 or u>1.244 and u<1.901
	var stride:=Pose.hold(u,.373,.895,1.256,1.879)
	var step_out:=Pose.bell(u,1.191,1.496,1.87)
	p.foot[0]+=Vector3(.093,.0,.527)*stride
	p.foot[0]+=Vector3(.227,.126,.081)*swing+Vector3(-.108,.127,-.073)*step_out
	p.foot[0].z+=.28*Pose.bell(u,.121,.472,.756)
	p.foot[0].x+=.031*Pose.bell(u,.425,.579,.877)
	p.knee[0]=Basis(Y,hip)*Z
	p.toe[0]=Basis(Y,-.62+1.706*stride-.358*swing)*Basis(X,.27*swing)
	guard(p,u,Vector3(-.117,.561,.284),Vector3(.208,.485,.237))
	# The sleeve ends only a few centimetres beyond the joint.
	# Meet the cheek on a raised chin and carry through a lower jaw.
	# Placing the joint a forearm's width away leaves daylight on profile.
	var face_depth:=lerpf(.105,.121,smoothstep(1.409,1.457,target.y))
	var mark:=target+Vector3(.019,-.018,-face_depth)
	mark.y=clampf(mark.y,1.166,1.6)
	var joint:Vector3=p.hip+p.chest*Vector3(-.192,.499,.0)
	var shift:=mark-joint
	p.hip+=shift.normalized()*clampf(shift.length()-.287,-.078,.201)*contact
	p.arm_goal[0]=mark+Vector3(.328,-.102,-.144)*pass_by+Vector3(-.319,-.107,-.105)*through
	p.wrist_strength[0]=Pose.hold(u,.579,.891,1.093,1.524)
	p.wrist_axis[0]=Vector3(.911,-.1,-.472)
	p.elbow[0]=p.elbow[0].lerp(Vector3(-.242,.309,1.),contact)

# ------------------------------------------------------------ armed endings
# Six endings out of the old sword pictures. A row is one pose on the way:
#   time, turn, lift, hip, pelvis, chest, look, right hand, line of the
#   weapon, reel, left hand, right foot, left foot, front hand, hold
# Angles are (pitch, yaw, roll). Hands are in the ribs' own frame, from the
# belt. Feet, belt and the line of the weapon belong to the stance before
# the turn, so a whole revolution never has to be written out by hand.
# `reel` rolls the shaft over the fist, `hold` slides the fist along it.
# Time 1 is the contact frame. The clock after it is the recovery's.
const HIP := Vector3(-.017,.802,-.033)
const HEEL := Vector3(-.186,.102,-.258)
const LEAD := Vector3(.141,.102,.257)
const PELVIS := Vector3(.0,-.455,.0)
const RIBS := Vector3(.136,-.351,.0)
const EYES := Vector3(.113,.0,.0)
const EDGE := Vector3(-.22,.858,.459)
const POINT := Vector3(.302,.375,.872)
const SWORD_HAND := Vector3(-.19,.27,.36)
const SPEAR_HAND := Vector3(-.295,.21,.066)
const FREE_HAND := Vector3(.06,.53,.35)
const TURN := TAU
const REST_SWORD := [0.,0.,HIP,PELVIS,RIBS,EYES,SWORD_HAND,EDGE,0.,FREE_HAND,HEEL,LEAD,0.,.35]
const REST_SPEAR := [0.,0.,HIP,PELVIS,RIBS,EYES,SPEAR_HAND,POINT,0.,FREE_HAND,HEEL,LEAD,1.,.35]

# The turning point of a wheel on the ground is the ball of the left shoe.
const PIVOT := {"crescent_cut":Vector3(.141,.0,.257),"crescent_drop":Vector3(.141,.0,.257)}
static var STEEL := {
	# Up off the left leg, once round with the blade at full stretch, and
	# down through the collar on the way back to the ground.
	"whirlwind_slash":[
		[.0]+REST_SWORD,
		[.17,-.5,.0,Vector3(-.02,.62,-.05),Vector3(.1,-.5,.0),Vector3(.33,-.75,.0),Vector3(.1,.45,.0),Vector3(-.42,.3,-.1),Vector3(-.55,.45,-.7),0.,Vector3(.22,.48,.34),HEEL,Vector3(.16,.102,.25),0.,.35],
		[.3,-.1,.16,Vector3(.0,.85,.0),Vector3(.0,-.3,.0),Vector3(.0,-.35,.0),Vector3(.1,.3,.0),Vector3(-.55,.62,.05),Vector3(-.85,.45,-.2),0.,Vector3(.45,.66,.15),Vector3(-.15,.14,-.34),Vector3(.15,.45,.3),0.,.35],
		[.5,2.5,.92,Vector3(.0,.84,.0),Vector3(-.1,-.2,-.12),Vector3(.1,.0,-.15),Vector3(.1,.35,.0),Vector3(-.68,.56,.05),Vector3(-.95,.12,-.28),0.,Vector3(.66,.6,-.05),Vector3(-.24,.42,-.42),Vector3(.12,.5,.28),0.,.35],
		[.66,4.9,1.06,Vector3(.0,.84,.0),Vector3(-.12,-.1,-.1),Vector3(-.05,-.2,-.05),Vector3(.12,.3,.0),Vector3(-.5,.85,.0),Vector3(-.6,.65,-.45),0.,Vector3(.6,.66,.05),Vector3(-.24,.42,-.44),Vector3(.13,.46,.28),0.,.35],
		[.82,6.1,.97,Vector3(.0,.84,-.02),Vector3(-.15,-.2,.0),Vector3(-.25,-.5,.0),Vector3(.25,.3,.0),Vector3(-.22,1.,-.08),Vector3(-.15,.45,-.88),0.,Vector3(.35,.72,.3),Vector3(-.2,.38,-.4),Vector3(.14,.4,.3),0.,.35],
		[1.,TURN+.1,.58,Vector3(.0,.82,.04),Vector3(.15,.1,.0),Vector3(.42,.2,.0),Vector3(.2,.0,.0),Vector3(-.05,.55,.48),Vector3(.1,-.2,.97),0.,Vector3(.45,.35,-.1),Vector3(-.2,.28,-.42),Vector3(.15,.17,.36),0.,.35],
		[1.2,TURN+.2,.0,Vector3(.02,.55,.06),Vector3(.2,.15,.0),Vector3(.5,.45,.0),Vector3(-.2,-.2,.0),Vector3(.16,.26,.4),Vector3(.85,-.2,.45),0.,Vector3(.42,.45,-.25),Vector3(-.2,.102,-.46),Vector3(.17,.102,.42),0.,.35],
		[1.55,TURN+.2,.0,Vector3(.02,.56,.05),Vector3(.15,.15,.0),Vector3(.36,.4,.0),Vector3(-.2,-.2,.0),Vector3(.2,.34,.36),Vector3(.93,.02,.3),0.,Vector3(.42,.52,-.25),Vector3(-.2,.102,-.46),Vector3(.17,.102,.42),0.,.35],
		[2.176,TURN]+REST_SWORD.slice(1)],
	# Under the guard on a bent leg, round it once with the edge climbing,
	# and out through the far shoulder into the flourish.
	"crescent_cut":[
		[.0]+REST_SWORD,
		[.16,-.6,.0,Vector3(.04,.56,.06),Vector3(.1,-.4,.0),Vector3(.45,-.55,.0),Vector3(-.1,.5,.0),Vector3(-.4,.22,.05),Vector3(-.75,.1,-.65),0.,Vector3(.1,.42,.34),HEEL,LEAD,0.,.35],
		[.36,.9,.0,Vector3(.08,.52,.16),Vector3(.1,-.3,.0),Vector3(.4,.0,.0),Vector3(-.1,.5,.0),Vector3(-.6,.3,.15),Vector3(-.95,.1,-.2),0.,Vector3(.5,.55,-.1),Vector3(-.42,.17,.1),LEAD,0.,.35],
		[.56,3.3,.0,Vector3(.09,.52,.2),Vector3(.08,-.2,.0),Vector3(.3,.1,.0),Vector3(-.1,.5,.0),Vector3(-.62,.42,.15),Vector3(-.93,.25,-.1),0.,Vector3(.55,.55,-.1),Vector3(-.4,.17,.12),LEAD,0.,.35],
		[.78,5.3,.0,Vector3(.07,.68,.12),Vector3(.0,-.2,.0),Vector3(.0,-.3,.0),Vector3(.0,.4,.0),Vector3(-.5,.8,.05),Vector3(-.6,.7,-.3),0.,Vector3(.5,.5,.15),Vector3(-.32,.16,-.06),LEAD,0.,.35],
		[1.,TURN,.0,Vector3(.04,.66,.05),Vector3(.1,.0,.0),Vector3(.3,.1,.0),Vector3(.1,.0,.0),Vector3(-.1,.56,.5),Vector3(.1,-.1,.98),0.,Vector3(.5,.5,-.1),Vector3(-.2,.102,-.38),Vector3(.16,.102,.4),0.,.35],
		[1.17,TURN+.2,.0,Vector3(.04,.6,.05),Vector3(.1,.1,.0),Vector3(.4,.55,.0),Vector3(.0,-.3,.0),Vector3(.2,.24,.4),Vector3(.85,-.1,.5),0.,Vector3(.45,.45,-.2),Vector3(-.2,.102,-.42),Vector3(.16,.102,.4),0.,.35],
		[1.33,TURN+.1,.0,Vector3(.0,.61,.01),Vector3(.05,-.25,.0),Vector3(.18,-.1,.0),Vector3(.0,.2,.0),Vector3(-.16,.56,.48),Vector3(.55,.3,.8),0.,Vector3(.4,.5,.15),Vector3(-.2,.102,-.4),Vector3(.15,.102,.36),0.,.35],
		[1.5,TURN,.0,Vector3(-.04,.62,-.04),Vector3(.0,-.6,.0),Vector3(.05,-.75,.0),Vector3(.0,.65,.0),Vector3(-.32,.8,-.08),Vector3(.3,.12,.94),0.,Vector3(.24,.5,.46),Vector3(-.2,.102,-.36),LEAD,0.,.35],
		[1.86,TURN,.0,Vector3(-.04,.63,-.04),Vector3(.0,-.6,.0),Vector3(.05,-.75,.0),Vector3(.0,.65,.0),Vector3(-.32,.8,-.08),Vector3(.3,.12,.94),0.,Vector3(.24,.5,.46),Vector3(-.2,.102,-.36),LEAD,0.,.35],
		[2.176,TURN]+REST_SWORD.slice(1)],
	# Hand and hilt meet at the left hip. One long step draws the edge
	# through the line and the legs carry him out behind the shoulder.
	"swallow_cut":[
		[.0]+REST_SWORD,
		[.26,.0,.0,Vector3(-.02,.57,-.14),Vector3(.1,.2,.0),Vector3(.48,.6,.0),Vector3(-.25,-.5,.0),Vector3(.24,.1,.24),Vector3(.55,.05,-.84),0.,Vector3(.3,.18,.16),Vector3(-.19,.102,-.32),LEAD,0.,.35],
		[.62,.0,.0,Vector3(.0,.57,.05),Vector3(.12,.2,.0),Vector3(.6,.65,.0),Vector3(-.35,-.6,.0),Vector3(.24,.12,.24),Vector3(.55,.05,-.84),0.,Vector3(.3,.18,.16),Vector3(-.18,.13,-.42),Vector3(.15,.102,.42),0.,.35],
		[.82,.0,.0,Vector3(.0,.6,.09),Vector3(.12,.1,.0),Vector3(.5,.4,.0),Vector3(-.25,-.3,.0),Vector3(.12,.34,.42),Vector3(.8,.1,.55),0.,Vector3(.4,.3,.05),Vector3(-.18,.102,-.46),Vector3(.15,.102,.46),0.,.35],
		[1.,.0,.0,Vector3(.0,.62,.12),Vector3(.1,-.1,.0),Vector3(.3,.0,.0),Vector3(-.1,.0,.0),Vector3(-.1,.5,.52),Vector3(.0,.02,1.),0.,Vector3(.5,.45,-.1),Vector3(-.18,.102,-.5),Vector3(.15,.102,.48),0.,.35],
		[1.17,.0,.0,Vector3(.0,.56,.12),Vector3(.1,-.4,.0),Vector3(.28,-.6,.0),Vector3(-.15,.5,.0),Vector3(-.6,.52,.2),Vector3(-.92,.12,.1),0.,Vector3(.46,.55,-.05),Vector3(-.18,.102,-.52),Vector3(.15,.102,.5),0.,.35],
		[1.6,.0,.0,Vector3(.0,.55,.1),Vector3(.1,-.45,.0),Vector3(.24,-.7,.0),Vector3(-.15,.6,.0),Vector3(-.58,.5,.12),Vector3(-.9,-.12,-.35),0.,Vector3(.4,.6,.2),Vector3(-.18,.102,-.5),Vector3(.15,.102,.48),0.,.35],
		[2.176]+REST_SWORD],
	# Butt on the stones, up the shaft hand over hand, once round over the
	# other man and down behind the point with the whole weight.
	"vault_spear":[
		[.0]+REST_SPEAR,
		[.18,.0,.0,Vector3(-.02,.64,.0),Vector3(.1,-.2,.0),Vector3(.3,-.1,.0),Vector3(-.1,.1,.0),Vector3(-.05,.55,.4),Vector3(.0,.97,-.22),0.,FREE_HAND,HEEL,LEAD,1.,.0],
		[.36,.0,.45,Vector3(.0,.84,.0),Vector3(-.1,-.1,.0),Vector3(.0,-.1,.0),Vector3(.0,.1,.0),Vector3(-.06,.42,.46),Vector3(.0,.99,.08),0.,FREE_HAND,Vector3(-.17,.35,-.25),Vector3(.14,.5,.25),1.,-.35],
		[.53,.5,1.12,Vector3(.0,.84,.0),Vector3(-.2,.1,.0),Vector3(.1,.0,.0),Vector3(.15,.1,.0),Vector3(-.2,.5,.4),Vector3(-.1,.8,.5),0.,FREE_HAND,Vector3(-.2,.45,-.3),Vector3(.14,.55,.24),0.,-.1],
		[.7,3.5,1.24,Vector3(.0,.84,.0),Vector3(-.1,.0,-.1),Vector3(.05,-.1,-.1),Vector3(.25,.2,.0),Vector3(-.3,.86,.06),Vector3(-.2,.15,.97),0.,Vector3(.6,.6,.05),Vector3(-.22,.45,-.42),Vector3(.14,.52,.26),0.,.1],
		[.86,6.,1.05,Vector3(.0,.84,-.02),Vector3(-.1,-.2,.0),Vector3(-.2,-.4,.0),Vector3(.45,.3,.0),Vector3(-.28,.95,-.05),Vector3(.05,-.5,.86),0.,FREE_HAND,Vector3(-.2,.42,-.42),Vector3(.14,.45,.28),1.,.0],
		[1.,TURN,.6,Vector3(.0,.82,.04),Vector3(.2,.0,.0),Vector3(.5,-.1,.0),Vector3(.2,.0,.0),Vector3(-.12,.56,.36),Vector3(.0,-.65,.75),0.,FREE_HAND,Vector3(-.2,.3,-.42),Vector3(.16,.2,.3),1.,.0],
		[1.2,TURN,.0,Vector3(.02,.55,.04),Vector3(.2,-.1,.0),Vector3(.5,-.1,.0),Vector3(.0,.0,.0),Vector3(-.36,.46,.24),Vector3(.12,-.4,.9),0.,FREE_HAND,Vector3(-.22,.102,-.44),Vector3(.17,.102,.4),1.,.1],
		[1.55,TURN,.0,Vector3(.02,.56,.04),Vector3(.2,-.1,.0),Vector3(.45,-.15,.0),Vector3(.0,.0,.0),Vector3(-.36,.44,.2),Vector3(.12,-.32,.92),0.,FREE_HAND,Vector3(-.22,.102,-.44),Vector3(.17,.102,.4),1.,.2],
		[2.176,TURN]+REST_SPEAR.slice(1)],
	# The shaft rolls twice over the wrist, once outside each hip. The
	# last quarter turn drops it into both hands behind a long lunge.
	"dragon_spin":[
		[.0]+REST_SPEAR,
		[.13,.0,.0,Vector3(-.03,.72,-.05),Vector3(.0,-.5,.0),Vector3(.0,-.5,.0),Vector3(.1,.4,.0),Vector3(-.46,.52,.16),Vector3(.0,.25,.97),0.,Vector3(.4,.5,.2),HEEL,LEAD,0.,-.1],
		[.34,.0,.0,Vector3(-.04,.74,-.04),Vector3(.0,-.5,.0),Vector3(-.05,-.35,.0),Vector3(.1,.3,.0),Vector3(-.52,.55,.12),Vector3(.0,.0,1.),TURN*.85,Vector3(.5,.5,.0),HEEL,LEAD,0.,-.12],
		[.5,.0,.0,Vector3(.0,.74,.0),Vector3(.0,-.1,.0),Vector3(.0,.35,.0),Vector3(.1,-.3,.0),Vector3(-.05,.58,.46),Vector3(.0,.0,1.),TURN*1.4,Vector3(.5,.4,-.2),HEEL,LEAD,0.,-.12],
		[.64,.0,.0,Vector3(.03,.72,.02),Vector3(.0,.2,.0),Vector3(.0,.8,.0),Vector3(.1,-.7,.0),Vector3(.12,.56,.46),Vector3(.0,.0,1.),TURN*1.8,Vector3(.42,.3,-.3),HEEL,LEAD,0.,-.1],
		[.81,.0,.0,Vector3(-.05,.64,-.16),Vector3(.0,-.6,.0),Vector3(.1,-.7,.0),Vector3(.1,.6,.0),Vector3(-.46,.34,-.05),Vector3(.2,.05,.98),TURN*2.,FREE_HAND,HEEL,Vector3(.15,.12,.2),1.,.35],
		[1.,.0,.0,Vector3(.02,.6,.2),Vector3(.05,.0,.0),Vector3(.2,-.15,.0),Vector3(.0,.15,.0),Vector3(-.33,.4,.34),Vector3(.12,.05,1.),TURN*2.,FREE_HAND,Vector3(-.2,.102,-.44),Vector3(.16,.102,.5),1.,.5],
		[1.4,.0,.0,Vector3(.02,.58,.2),Vector3(.05,.0,.0),Vector3(.2,-.15,.0),Vector3(.0,.15,.0),Vector3(-.33,.4,.34),Vector3(.12,.05,1.),TURN*2.,FREE_HAND,Vector3(-.2,.102,-.44),Vector3(.16,.102,.5),1.,.5],
		[2.176]+REST_SPEAR.slice(0,8)+[TURN*2.]+REST_SPEAR.slice(9)],
	# Low round the pivot foot with the shaft at the shins, straight up
	# out of the crouch, and the whole length of it down over the crown.
	"crescent_drop":[
		[.0]+REST_SPEAR,
		[.12,-.6,.0,Vector3(.04,.54,.1),Vector3(.1,-.4,.0),Vector3(.4,-.5,.0),Vector3(-.1,.5,.0),Vector3(-.45,.18,.1),Vector3(-.9,-.12,-.3),0.,Vector3(.2,.4,.3),HEEL,LEAD,0.,.35],
		[.27,2.,.0,Vector3(.08,.5,.16),Vector3(.1,-.3,.0),Vector3(.4,.0,.0),Vector3(-.1,.4,.0),Vector3(-.54,.14,.2),Vector3(-.98,-.14,.0),0.,Vector3(.55,.5,-.1),Vector3(-.42,.15,.1),LEAD,0.,.35],
		[.41,4.8,.0,Vector3(.08,.56,.18),Vector3(.1,-.3,.0),Vector3(.3,-.1,.0),Vector3(-.1,.4,.0),Vector3(-.54,.3,.15),Vector3(-.95,.05,-.2),0.,Vector3(.55,.55,.0),Vector3(-.4,.16,.05),LEAD,0.,.3],
		[.54,6.1,.1,Vector3(.04,.76,.08),Vector3(.0,-.3,.0),Vector3(.0,-.4,.0),Vector3(.1,.3,.0),Vector3(-.36,.66,.12),Vector3(-.35,.8,-.45),0.,FREE_HAND,Vector3(-.2,.13,-.2),Vector3(.15,.3,.3),0.,.2],
		[.71,TURN,.92,Vector3(.0,.84,.0),Vector3(-.2,-.25,.0),Vector3(-.3,-.3,.0),Vector3(.3,.2,.0),Vector3(-.16,.98,.05),Vector3(-.05,.4,-.9),0.,FREE_HAND,Vector3(-.2,.5,-.42),Vector3(.15,.55,-.2),1.,.1],
		[.86,TURN,.9,Vector3(.0,.84,.0),Vector3(-.15,-.2,.0),Vector3(-.2,-.25,.0),Vector3(.35,.2,.0),Vector3(-.14,.98,.12),Vector3(.0,.94,-.3),0.,FREE_HAND,Vector3(-.2,.45,-.42),Vector3(.15,.5,.05),1.,.2],
		[1.,TURN,.52,Vector3(.0,.82,.04),Vector3(.15,.0,.0),Vector3(.5,.0,.0),Vector3(.1,.0,.0),Vector3(-.12,.55,.42),Vector3(.0,-.12,.98),0.,FREE_HAND,Vector3(-.2,.3,-.42),Vector3(.16,.2,.3),1.,.3],
		[1.2,TURN,.0,Vector3(.02,.54,.06),Vector3(.2,-.1,.0),Vector3(.5,-.1,.0),Vector3(-.2,.0,.0),Vector3(-.36,.34,.26),Vector3(.12,-.24,.97),0.,FREE_HAND,Vector3(-.22,.102,-.44),Vector3(.17,.102,.42),1.,.35],
		[1.55,TURN,.0,Vector3(.02,.56,.05),Vector3(.2,-.15,.0),Vector3(.42,-.15,.0),Vector3(-.2,.05,.0),Vector3(-.36,.36,.22),Vector3(.12,-.2,.97),0.,FREE_HAND,Vector3(-.22,.102,-.44),Vector3(.17,.102,.42),1.,.35],
		[2.176,TURN]+REST_SPEAR.slice(1)],
}

# A cubic through every row, with the speed at each taken from its two
# neighbours. The blade is still travelling on the frame that it lands.
static func between(rows:Array,i:int,k:float,n:int) -> Variant:
	var a:Array=rows[i]
	var b:Array=rows[i+1]
	var span:float=b[0]-a[0]
	var flat:Variant=a[n]*0.
	var m0:Variant=flat if i==0 else (b[n]-rows[i-1][n])*(span/(b[0]-rows[i-1][0]))
	var m1:Variant=flat if i+2>=rows.size() else (rows[i+2][n]-a[n])*(span/(rows[i+2][0]-a[0]))
	var q:=k*k
	var c:=q*k
	return a[n]*(2.*c-3.*q+1.)+m0*(c-2.*q+k)+b[n]*(3.*q-2.*c)+m1*(c-q)

static func turned(v:Vector3) -> Basis:
	return Basis(Y,v.y)*Basis(X,v.x)*Basis(Z,v.z)

static func armed(p,flow,u:float,target:Vector3) -> void:
	var rows:Array=STEEL[flow.form]
	var pole:bool=flow.holder._prop=="spear"
	u=clampf(u,.0,2.176)
	var i:=0
	while i<rows.size()-2 and u>rows[i+1][0]:i+=1
	var k:float=(u-rows[i][0])/(rows[i+1][0]-rows[i][0])
	var row:=[]
	for n in range(1,15):row.append(between(rows,i,k,n))
	var spin:float=row[0]
	var lift:=maxf(.0,row[1])
	var turn:=Basis(Y,spin)
	var centre:Vector3=PIVOT.get(flow.form,Vector3.ZERO)*(1.-smoothstep(.02,.4,lift))
	var up:=Y*lift
	p.hip=centre+turn*(row[2]-centre)+up
	p.pelvis=turn*turned(row[3])
	p.chest=turn*turned(row[4])
	p.look=turned(row[5])
	p.look=turn*turned(row[4]*.35)*p.look
	var strike:=Pose.drive(u,.76,1.,1.03,1.42)
	p.hand[0]=p.hip+p.chest*row[6]
	p.hand[1]=p.hip+p.chest*row[9]
	p.elbow[0]=p.chest*Vector3(-.62,-.76,-.3)
	p.elbow[1]=p.chest*Vector3(.56,-.78,-.3)
	var line:Vector3=turn*(Basis(X,row[8])*row[7].normalized())
	for j in 2:
		var foot:Vector3=row[10+j]
		p.foot[j]=centre+turn*(foot-centre)+up
		p.raised[j]=lift>.03 or foot.y>.13
		var bend:Basis=turn*Basis(Y,-.35 if j==0 else .12)
		p.knee[j]=bend*Z
		p.toe[j]=turn*Pose._base_toe_1 if j else turn*Pose._base_toe_0
		var loose:=smoothstep(.12,.3,foot.y+lift)
		p.articulated[j]=loose
		p.plantar[j]=Vector3(.52,.0,.0)*loose
	p.grounded=lift<=.03
	p.support=1
	p.swivel=smoothstep(.1,.5,absf(spin)) if centre!=Vector3.ZERO and u<1. else .0
	p.tense=.94
	p.power=strike
	p.attacking=0
	p.side=1.
	p.contact=Pose.hold(u,.74,.985,1.06,1.42)
	p.blade=true
	p.fist=[.97,.2]
	p.reach=[strike*.6,.0]
	# Meet the man where he is now. The table only knows the average one.
	p.blade_goal=target
	if pole:
		p.foregrip=row[12]>.5
		if p.foregrip:p.fist[1]=.93
		flow.choke=row[13]
		p.slice=1. if flow.form=="crescent_drop" and u<=1. else .0
	else:
		p.slice=-1. if flow.form!="swallow_cut" else 1.
		var shoulder:Vector3=p.hip+p.chest*Vector3(-.192,.499,.0)
		var to:=target-Vector3(.0,.02,.1)
		var way:=(to-shoulder).normalized()
		var palm:=shoulder+(to-way*.64-shoulder).limit_length(.52)
		p.hand[0]=p.hand[0].lerp(palm,strike)
	# Once it has landed the weapon carries on through. It does not go on
	# pointing at a head that is no longer there while the hands come down.
	var aim:=strike*strike*(1.-smoothstep(1.01,1.13,u))
	p.grip_dir[0]=line.lerp((target-p.hand[0]).normalized(),aim).normalized()
	p.grip_dir[1]=p.grip_dir[0]
	# The feet are ours from the first step to the last.
	p.flight=1. if flow.form!="swallow_cut" or u>.62 else .0
	flow.whirl=Pose.hold(u,.0,.1,1.3,1.7)
