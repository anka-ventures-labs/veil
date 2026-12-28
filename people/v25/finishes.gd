extends RefCounted
## Three E endings. Fight drives u to exactly 1 on the damage frame.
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
