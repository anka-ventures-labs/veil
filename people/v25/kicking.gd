extends RefCounted
## Rear-leg kicks. Load on the left, lift the right knee under a quiet
## guard, send the lower leg last, fold it before the landing. A single
## normalized contact time is shared by the cue, damage and reaction.
const Pose := preload("res://people/v25/stance.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# Turn on the pad of the lead foot. Its knee follows the same arc.
static func plant(p,u:float,shoe:float,roll:float,balance:float) -> void:
	p.support=1
	p.attacking=0
	p.side=1.
	p.swivel=Pose.hold(u,.094,.395,1.688,2.074)
	p.toe[1]=Basis(Y,shoe)*Basis(X,roll)
	p.knee[1]=Basis(Y,shoe-.137*balance)*Z
	p.foot[1].y+=.134*sin(roll)
	p.foot[1].z+=.134*(1.-cos(shoe))*balance
	p.foot[1].x-=.134*sin(shoe)*balance

static func reach(p,ankle:Vector3,span:float,weight:float) -> Vector3:
	# Move the belt over the supporting shoe, with a soft knee at contact.
	# Cap the shift so a missed kick cannot stretch or chase a dodge.
	var joint:Vector3=p.pelvis*Vector3(-.088,0.,0.)
	var delta:Vector3=ankle-p.hip-joint
	var ahead:=sqrt(maxf(.096,span*span-delta.y*delta.y-delta.x*delta.x))
	var aim:float=clampf(ankle.z-joint.z-ahead,.095,.446)
	p.hip.z=lerpf(p.hip.z,aim,weight)
	return p.hip+joint

static func draw(p,flow,u:float,target:Vector3) -> void:
	var roundhouse:bool=flow.form=="sickle"
	var side:bool=flow.form=="side_kick"
	var angle:=2.215 if side else (1.837 if roundhouse else .467)
	var load:=Pose.bell(u,.012,.267,.589)
	var balance:=Pose.hold(u,.038,.646,1.291,1.935)
	var chamber:=Pose.hold(u,.134,.668,1.317,1.888)
	var extend:=Pose.drive(u,.586 if roundhouse else .639,1.,1.066,1.439)
	var release:=Pose.hold(u,1.061,1.37,1.458,1.856)
	var swivel:=Pose.hold(u,.153,.862,1.138,1.958)
	var coil:=Pose.bell(u,.061,.438,.944)
	var drive:=Pose.hold(u,.335,.947,1.15,1.914)
	var follow:=Pose.bell(u,1.,1.159,1.497)
	var land:=Pose.bell(u,1.467,1.845,2.128)
	var high:bool=flow.threat and flow.accent
	p.power=extend
	p.tense=load
	p.contact=Pose.hold(u,.645,.966,1.106,1.472)
	p.raised[0]=u>.138 and u<1.827
	# A light rear heel during the load lets the supporting leg rotate
	# without driving a straight knee into the ground.
	var roll:=Pose.hold(u,.147,.563,1.144,1.692)*(.136 if side or roundhouse else .044)
	var shoe:=lerpf(.129,angle,swivel)
	plant(p,u,shoe,roll,balance)
	var yaw:=1.42 if side else (1.22 if roundhouse else .26)
	var belt:=lerpf(-.451,yaw,drive)+.152*follow
	var tip:=.562 if roundhouse else (.352 if side else .111)
	p.pelvis=Basis(X,-(.162 if roundhouse else .1)*balance)*Basis(Y,belt)*Basis(Z,-tip*balance)
	p.hip+=Vector3(.113*balance,-.044*load+.08*balance-.078*land,.246*balance+.03*load)
	if roundhouse:p.hip.y+=(.023+.021*smoothstep(1.39,1.564,target.y))*balance
	var lean:=.648 if roundhouse else (.535 if side else .323)
	var shoulder:float=.994 if side else (.62 if roundhouse else .014)
	p.chest=Basis(Z,.105*balance)*Basis(X,.122+.085*load-lean*drive)*Basis(Y,-.316-.142*coil+shoulder*drive+.215*follow)
	p.look=Basis(Y,.079*drive)*Basis(X,.108-.085*coil+.067*land)
	var ankle:=target-Vector3(0.,.023,.271)
	if side:ankle=target+Vector3(-.037,.027,-.218)
	elif roundhouse:
		# With a high target the instep rises well above the ankle.
		# The bottom of the shin can aim lower and still reach the cheek.
		var rise:=smoothstep(1.271,1.538,target.y)
		ankle=target+Vector3(-.09,-.041-.066*rise,-.199+.011*rise)
	ankle.x=clampf(ankle.x,-.318,.379)
	ankle.y=clampf(ankle.y,.752,1.563)
	ankle.z=clampf(ankle.z,.37,1.192)
	var span:=.783 if side else .779
	var socket:=reach(p,ankle,span,Pose.hold(u,.425,.943,1.121,1.573))
	var fold:=Vector3(-.066,-.319,.189)
	var again:=Vector3(-.086,-.311,.227)
	if side:
		fold=Vector3(-.219,-.214,.14)
		again=Vector3(-.226,-.207,.218)
	elif roundhouse:
		fold=Vector3(-.309,-.269,.018)
		again=Vector3(-.266,-.205,.197)
	var ready:=socket+fold.lerp(again,release)
	# Clear the supporting knee before opening the hip. The lower leg
	# accelerates through the last third of the approach.
	var line:Vector3=p.foot[0].lerp(ready,chamber).lerp(ankle,extend)
	var rise:=Pose.bell(u,.195,.393,.692)
	var drop:=Pose.bell(u,1.348,1.643,1.862)
	line+=Vector3(-.008,.043,.032)*rise+Vector3(-.052,.048,.102)*drop
	if roundhouse:
		line+=Vector3(-.063*(1.+float(high)),.094,.032)*rise
		line+=Vector3(-.228,.14,.128)*Pose.bell(u,.611,.812,1.)
		line+=Vector3(.178,-.053,.033)*follow
	elif side:
		line+=Vector3(-.05,.078,.082)*Pose.bell(u,.395,.759,1.)
		line+=Vector3(.006,-.024,.049)*follow
	else:
		line+=Vector3(.0,.061,.062)*Pose.bell(u,.663,.852,1.)
		line+=Vector3(.0,.028,.034)*follow
	p.foot[0]=line
	var plane:=line-socket
	var forward:=Vector3(-.041,plane.z,-plane.y).normalized()
	var across:=Vector3(.946,.329,-.113) if roundhouse else Vector3(.863,.452,.12)
	var open:=Pose.hold(u,.298,.814,1.187,1.757)
	var orient:=forward.lerp(across,open) if roundhouse or side else forward
	p.knee[0]=p.knee[0].lerp(orient,Pose.hold(u,.0,.484,1.622,2.02))
	# Keep the ankle and the knee on the same hinge. Point the instep
	# around the arc, or pull the toes back to present a heel or ball.
	var flex:=.783 if roundhouse else (.02 if side else .351)
	p.articulated[0]=Pose.hold(u,.17,.534,1.494,1.868)
	p.plantar[0]=Vector3(lerpf(.374,flex,extend),-.048*drive,-.052*drive)
	p.toe[0]=Basis(Y,-.493+.565*chamber)*Basis(X,.459*chamber)
	# Keep the checking hand between the face and the opponent. The
	# opposite elbow opens just enough to counter the leg's momentum.
	var swing:=Pose.hold(u,.167,.941,1.229,1.861)
	var rear:=Vector3(-.215,.574,.213)
	var lead:=Vector3(.129,.528,.408)
	if roundhouse:
		rear=Vector3(-.543,.348,.187)
		lead=Vector3(.091,.545,.366)
	elif side:
		rear=Vector3(-.278,.556,.227)
		lead=Vector3(.423,.362,.351)
	var a:Vector3=p.hip+p.chest*rear
	var b:Vector3=p.hip+p.chest*lead
	var show:=Pose.bell(u,.097,.452,.808)*(.176 if high else .073)
	a+=Vector3(-.04,.062,.074)*coil
	b+=Vector3(.02,show,.092*coil)
	p.hand[0]=p.hand[0].lerp(a,swing)
	p.hand[1]=p.hand[1].lerp(b,swing)
	p.elbow[0]=p.chest*Vector3(-.361,-.93,-.327)
	p.elbow[1]=p.chest*Vector3(.268,-.81,-.34)
	p.fist[0]=.898-.244*swing
	p.fist[1]=.721

static func wheel(p,u:float,target:Vector3) -> void:
	# Spot over the right shoulder before clearing the kicking heel.
	# Lead with the shoulders, then let the hip overtake as the heel
	# sweeps the face. Carry the heel on past the jaw before folding.
	var sink:=Pose.bell(u,.0,.212,.491)
	var lift:=Pose.hold(u,.163,.711,1.364,1.924)
	var wind:=Pose.hold(u,.04,.332,1.464,1.904)
	var release:=Pose.hold(u,.519,.948,1.154,1.691)
	var drive:=Pose.drive(u,.517,1.,1.289,1.687)
	var hook:=Pose.bell(u,.978,1.316,1.751)
	var settle:=Pose.bell(u,1.391,1.763,2.17)
	var swivel:=-TAU*smoothstep(.077,1.787,u)+.134
	var tilt:=.233*lift
	plant(p,u,swivel,tilt,lift)
	p.raised[0]=u>.187 and u<1.799
	p.tense=sink
	p.power=drive
	p.contact=Pose.hold(u,.582,.934,1.154,1.512)
	var around:=-TAU*smoothstep(.099,1.679,u)
	var ribs:=-TAU*smoothstep(.022,1.497,u)
	var spot:=-TAU*smoothstep(.012,1.129,u)
	p.hip+=Vector3(.119*lift-.164*hook,-.085*sink+.055*lift+.059*release-.09*settle,.256*lift+.093*wind)
	p.pelvis=Basis(X,-.197*release)*Basis(Y,around-.452)*Basis(Z,-.589*release)
	p.chest=Basis(Z,-.217*release)*Basis(X,.146+.144*sink-.852*release)*Basis(Y,ribs-.319)
	p.look=Basis(Y,spot)*Basis(X,.136+.113*wind-.12*release+.102*settle)
	var goal:=target+Vector3(.066,-.003,-.182)
	goal=goal.clamp(Vector3(-.362,1.06,.394),Vector3(.381,1.583,1.182))
	var socket:=reach(p,goal,.782,Pose.hold(u,.598,.938,1.176,1.576))
	var gather:=Pose.hold(u,.181,.538,1.351,1.856)
	var heel:Vector3=p.foot[0]
	var folded:=socket+Basis(Y,around)*Vector3(-.171,-.454,-.131)
	var close:=socket+Vector3(-.276,-.339,.17)
	var tucked:=folded.lerp(close,smoothstep(.898,1.457,u))
	heel=heel.lerp(tucked,gather)
	var arc:=1.436*(1.-smoothstep(.463,1.11,u))-1.631*smoothstep(.952,1.488,u)
	arc-=.036
	var sweep:=socket+Basis(Y,arc)*(goal-socket)
	# Stretch across a second face at the edge of the arc. The
	# arc stays centred over the supporting foot as the belt turns.
	sweep.y-=.238*hook
	var across:=Vector3(sweep.x-socket.x,0.,sweep.z-socket.z).normalized()
	sweep+=across*.268*hook
	heel=heel.lerp(sweep,drive)
	heel+=Vector3(-.02,.081,.064)*Pose.bell(u,1.395,1.615,1.807)
	p.foot[0]=heel
	p.knee[0]=Basis(Y,around-.436)*Vector3(-.115,.158,1.)
	p.knee[0]=p.knee[0].lerp(Vector3(1.,-.134,-.014),release)
	p.plantar[0]=Vector3(.456-.337*drive,.037,-.08)
	p.articulated[0]=Pose.hold(u,.116,.396,1.488,1.878)
	p.toe[0]=Basis(Y,around-.539)*Basis(X,.72*gather)
	var elbow:=Vector3(-.143,.554,.28).lerp(Vector3(-.249,.408,.331),release)
	var open:=Vector3(.213,.526,.31).lerp(Vector3(.629,.363,.128),release)
	p.hand[0]=p.hand[0].lerp(p.hip+p.chest*elbow,wind)
	p.hand[1]=p.hand[1].lerp(p.hip+p.chest*open,wind)
	p.elbow[0]=p.chest*Vector3(-.364,-.909,-.21)
	p.elbow[1]=p.chest*Vector3(.639,-.963,-.367)
	p.fist[0]=.864
	p.fist[1]=.715-.412*release

static func axe(p,u:float,target:Vector3,warning:bool) -> void:
	# Lift outside the guard before turning the heel down onto it.
	# Keep the shin long past the chin. A knee bending too early
	# reads as a front kick, especially from behind the player.
	var load:=Pose.bell(u,.012,.213,.503)
	var lift:=Pose.hold(u,.135,.683,1.161,1.798)
	var rise:=smoothstep(.166,.806,u)
	var turn:=Pose.hold(u,.122,.713,1.157,1.802)
	var climb:=Pose.hold(u,.307,.743,.924,1.312)
	var drive:=Pose.drive(u,.737,1.,1.069,1.458)
	var throw_down:=Pose.bell(u,.927,1.273,1.553)
	var fold:=Pose.hold(u,.158,.518,1.327,1.788)
	var land:=Pose.bell(u,1.381,1.788,2.051)
	var show:=Pose.bell(u,.044,.443,.737) if warning else .0
	plant(p,u,.124+1.138*turn,.31*climb+.136*lift,lift)
	p.power=drive
	p.tense=load
	p.raised[0]=u>.136 and u<1.815
	p.contact=Pose.hold(u,.573,.955,1.137,1.44)
	p.hip+=Vector3(.095*lift,-.081*load+.067*lift+.076*climb+.024*Pose.bell(u,.533,.784,.987)-.096*land,.204*lift+.093*climb)
	p.pelvis=Basis(X,-.398*climb)*Basis(Y,-.434+.754*turn)*Basis(Z,-.438*lift)
	p.chest=Basis(Z,.141*lift)*Basis(X,.13+.128*load-.582*climb+.125*throw_down-.122*show)*Basis(Y,-.319-.442*lift+.407*drive)
	p.look=Basis(Y,.058*lift)*Basis(X,.12-.217*climb+.331*throw_down)
	var goal:Vector3=(target+Vector3(.016,.092,-.182)).clamp(Vector3(-.298,1.095,.378),Vector3(.311,1.684,1.046))
	var socket:=reach(p,goal,.781,Pose.hold(u,.735,.963,1.138,1.489))
	var theta:=lerpf(-1.443,1.303,rise)
	var span:=.608-.173*sin(PI*rise)+.177*rise
	var heel:=socket+Vector3(-.116-.224*sin(PI*rise),sin(theta)*span,cos(theta)*span)
	var swing:=heel.lerp(goal,drive)
	swing+=Vector3(-.034,-.216,.12)*throw_down
	var tuck:=socket+Vector3(-.156,-.372,.187)
	swing=swing.lerp(tuck,smoothstep(1.025,1.432,u))
	p.foot[0]=p.foot[0].lerp(swing,fold)
	var plane:Vector3=p.foot[0]-socket
	p.knee[0]=Vector3(-.279,plane.z,-plane.y).normalized()
	p.plantar[0]=Vector3(.363+.249*climb-.547*drive,.092,-.054)
	p.articulated[0]=Pose.hold(u,.163,.562,1.436,1.759)
	p.toe[0]=Basis(Y,-.397+.31*turn)*Basis(X,.646*fold)
	p.hand[0]=p.hand[0].lerp(p.hip+p.chest*Vector3(-.446,.374,.216),lift)
	p.hand[1]=p.hand[1].lerp(p.hip+p.chest*Vector3(.538,.475,.316),lift)
	p.hand[0]+=Vector3(-.143,.09,.044)*show
	p.hand[1]+=Vector3(.143,.111,.014)*show
	p.elbow[0]=p.chest*Vector3(-.392,-.886,-.29)
	p.elbow[1]=p.chest*Vector3(.44,-.889,-.15)
	p.fist=[.847-.438*lift,.83]
