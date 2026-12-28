extends RefCounted
## Two different levels of attack. A change of lead in the air closes a
## big gap, while the stamp stays low enough to use inside a high guard.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const Pose=preload("res://people/v25/stance.gd")

static func change_lead(p,u:float,body:Vector3) -> void:
	# Take off the right toes. Show the lead knee first and exchange
	# knees in flight, with shoulders counter-rotating for balance.
	var dip:=Pose.bell(u,.0,.224,.461)
	var lift:=Pose.hold(u,.163,.537,.998,1.662)
	var jump:=clampf((u-.278)/1.251,.0,1.)
	var rise:=4.*jump*(1.-jump)
	var first:=Pose.bell(u,.054,.515,.917)
	var send:=Pose.hold(u,.453,.965,1.149,1.79)
	var peak:=Pose.drive(u,.616,1.,1.051,1.527)
	var hit:=Pose.hold(u,.59,.95,1.123,1.49)
	var land:=Pose.bell(u,1.158,1.564,1.995)
	p.contact=hit
	p.attacking=0
	p.power=peak
	p.flight=rise
	p.grounded=rise<.001
	p.support=-1
	p.tense=dip
	p.hip=Vector3(-.046*first+.056*send,.79-.115*dip+.248*rise-.138*land,.062*first+.171*send+.099*land)
	p.pelvis=Basis(Z,-.195*first+.161*send)*Basis(Y,-.43-.38*first+.974*send)
	p.chest=Basis(Z,.195*first-.139*send)*Basis(X,.142+.332*dip-.282*rise+.294*land)*Basis(Y,-.38+.94*first-.47*send)
	p.look=Basis(Y,.078*first-.104*send)*Basis(X,.13+.166*rise+.117*land)
	var dest:=body+Vector3(-.031,.023,-.27)
	var socket:Vector3=p.hip+p.pelvis*Vector3(-.087,-.022,.0)
	var line:=dest-socket
	p.hip+=line.normalized()*clampf(line.length()-.369,-.058,.137)*hit
	# Direct the bend itself into the jacket. The ankle trails the
	# contacting knee, without pulling the calf through the other leg.
	p.foot[0]=p.foot[0].lerp(Vector3(-.214,.586,-.283),rise)
	p.foot[0]=p.foot[0].lerp(dest+Vector3(-.075,-.332,-.213),send)
	p.foot[0]=p.foot[0].lerp(Vector3(-.173,.104,.358),smoothstep(1.146,1.581,u))
	p.leg_goal[0]=dest+Vector3(-.133,-.292,-.453)*(1.-peak)
	p.knee_lock=Pose.hold(u,.43,.945,1.049,1.338)
	p.foot[1]=p.foot[1].lerp(Vector3(.161,.65,.066),first)
	var trail:=Vector3(.215,.571,-.291)
	p.foot[1]=p.foot[1].lerp(trail,send).lerp(Vector3(.16,.104,-.19),smoothstep(1.14,1.684,u))
	p.knee[0]=Vector3(-.216,.25,1.)
	p.knee[1]=Vector3(.39,.466,.877)
	p.raised=[u>.206 and u<1.555,u>.096 and u<1.653]
	p.toe[0]=Basis(Y,-.37+.217*send)*Basis(X,1.06*rise)
	p.toe[1]=Basis(Y,.284+.241*send)*Basis(X,1.08*lift)
	p.hand[0]=p.hand[0].lerp(Vector3(-.326,1.334,.489),first)
	p.hand[0]=p.hand[0].lerp(Vector3(-.537,1.159,-.045),send)
	p.hand[1]=p.hand[1].lerp(Vector3(.423,1.128,-.184),first)
	p.hand[1]=p.hand[1].lerp(Vector3(.183,1.503,.351),send)
	for i in 2:
		var s:=1. if i else -1.
		p.hand[i]=p.hand[i].lerp(Vector3(s*.245,1.115,.453),land)
		p.elbow[i]=Vector3(s*.46,-.97,-.24)
	p.fist=[.613,.78]

static func stamp(p,u:float,thigh:Vector3) -> void:
	# A short check below the hands. Stay over the standing leg and
	# retract under the body so the next strike can leave immediately.
	var load:=Pose.bell(u,.012,.382,.793)
	var kick:=Pose.drive(u,.452,1.,1.037,1.478)
	var turn:=Pose.hold(u,.134,.897,1.154,1.742)
	var tuck:=Pose.hold(u,.093,.489,1.339,1.698)
	var corner:=Pose.bell(u,.387,.74,1.)
	var hit:=Pose.hold(u,.531,.923,1.131,1.585)
	p.attacking=0
	p.power=kick
	p.contact=hit
	p.grounded=true
	p.support=1
	p.swivel=Pose.hold(u,.051,.315,1.53,1.868)
	p.tense=load
	p.hip+=Vector3(.118*tuck,-.058*load-.069*kick,.125*turn)
	p.pelvis=Basis(Y,-.44+1.148*turn)*Basis(Z,.199*turn)
	p.chest=Basis(Z,.241*turn)*Basis(X,.149-.46*turn)*Basis(Y,-.292+.725*turn)
	p.look=Basis(X,.184+.193*tuck)*Basis(Y,.104*turn)
	p.foot[1].z+=.061*tuck
	p.foot[1].x-=.104*tuck
	p.knee[1]=Basis(Y,.871*turn)*Z
	p.toe[1]=Basis(Y,.155+.931*turn)
	p.raised[0]=u>.114 and u<1.687
	var ready:=Vector3(-.062,.463,.177)
	var goal:=thigh+Vector3(-.017,.018,-.193)
	var delta:Vector3=goal-(p.hip+p.pelvis*Vector3(-.089,-.04,.0))
	p.hip+=delta.normalized()*clampf(delta.length()-.73,.0,.152)*hit
	p.foot[0]=p.foot[0].lerp(ready,tuck).lerp(goal,kick)+Vector3(-.103,.133,.085)*corner
	p.knee[0]=Vector3(-.353,.783,.31)
	p.articulated[0]=Pose.hold(u,.113,.478,1.384,1.738)
	p.plantar[0]=Vector3(.48-.42*kick,-.164*turn,.135*turn)
	p.toe[0]=Basis(Y,-.414+.391*turn)*Basis(Z,-.74*kick)*Basis(X,.584*load-.384*kick)
	p.hand[1]=p.hand[1].lerp(Vector3(.219,1.494,.192),tuck)
	p.hand[0]=p.hand[0].lerp(Vector3(-.44,1.177,.281),tuck)
	p.fist=[.274,.773]

static func fly(p,u:float,body:Vector3) -> void:
	# The rear foot supplies the push. A short parabolic flight carries
	# the folded back leg, while the lead knee opens into a sole strike.
	# Catch the weight on the rear foot and only then return to guard.
	var dip:=Pose.bell(u,.0,.195,.408)
	var lift:=Pose.hold(u,.062,.526,1.313,1.78)
	var progress:=clampf((u-.214)/1.257,.0,1.)
	var rise:=4.*progress*(1.-progress)
	var drive:=Pose.hold(u,.307,.965,1.139,1.624)
	var extend:=Pose.drive(u,.597,1.,1.064,1.466)
	var release:=Pose.bell(u,1.036,1.302,1.591)
	var land:=Pose.bell(u,1.282,1.611,2.073)
	var wind:=Pose.bell(u,.0,.346,.712)
	var push:=Pose.hold(u,.032,.212,.311,.776)
	p.side=-1.
	p.attacking=1
	p.power=extend
	p.tense=dip
	p.contact=Pose.hold(u,.594,.949,1.117,1.489)
	p.flight=rise
	p.grounded=rise<.001
	p.raised=[u>.209 and u<1.48,u>.064 and u<1.703]
	p.hip=Vector3(-.096*wind+.055*drive,.799-.079*dip+.211*rise-.122*land,.098*lift+.146*drive+.128*land)
	p.pelvis=Basis(X,-.159*drive)*Basis(Y,-.435+.234*wind-.383*drive)*Basis(Z,.239*drive)
	p.chest=Basis(Z,-.126*drive)*Basis(X,.138+.307*dip-.562*drive+.234*land)*Basis(Y,-.317-.302*wind+.489*drive)
	p.look=Basis(X,.13+.137*drive+.106*land)*Basis(Y,-.077*drive)
	var ankle:Vector3=(body+Vector3(.04,-.071,-.251)).clamp(Vector3(-.31,.74,.481),Vector3(.377,1.332,1.153))
	var joint:Vector3=p.pelvis*Vector3(.088,.0,.0)
	var ray:Vector3=ankle-p.hip-joint
	p.hip+=ray.normalized()*clampf(ray.length()-.778,-.11,.147)*drive
	var socket:Vector3=p.hip+joint
	var fold:=socket+Vector3(.099,-.391,.146)
	var tuck:=socket+Vector3(.147,-.304,.28)
	var foot:Vector3=p.foot[1].lerp(fold.lerp(tuck,release),lift).lerp(ankle,extend)
	foot+=Vector3(.021,.071,.022)*Pose.bell(u,.582,.791,1.)
	p.foot[1]=foot
	var leg:=foot-socket
	p.knee[1]=Vector3(.199,leg.z,-leg.y).normalized()
	p.toe[1]=Basis(Y,.116)*Basis(X,.571*lift)
	p.articulated[1]=Pose.hold(u,.098,.456,1.439,1.769)
	p.plantar[1]=Vector3(.481-.344*extend,.056,.023)
	var lift_back:=Pose.hold(u,.178,.749,1.063,1.496)
	p.foot[0]=p.foot[0].lerp(Vector3(-.166,.125,.047),smoothstep(.862,1.512,u))
	p.foot[0].y+=.093*push
	p.foot[0]=p.foot[0].lerp(p.hip+Vector3(-.208,-.449,-.469),lift_back)
	p.foot[0].z-=.134*push
	p.knee[0]=Vector3(-.47,-.216,1.)
	p.toe[0]=Basis(Y,-.51+.203*lift_back)*Basis(X,.832*push+.31*lift_back)
	p.articulated[0]=Pose.hold(u,.207,.518,1.128,1.501)
	p.plantar[0]=Vector3(.451,-.07,.052)
	var open:=Pose.hold(u,.098,.838,1.238,1.767)
	p.hand[0]=p.hand[0].lerp(p.hip+p.chest*Vector3(-.119,.542,.294),open)
	p.hand[1]=p.hand[1].lerp(p.hip+p.chest*Vector3(.627,.215,.012),open)
	p.hand[0]+=Vector3(.022,.041,.126)*wind
	p.hand[1]+=Vector3(.115,.067,-.04)*wind
	p.elbow[0]=p.chest*Vector3(-.318,-.96,-.191)
	p.elbow[1]=p.chest*Vector3(.485,-.886,-.291)
	p.fist=[.813,.818-.448*open]
