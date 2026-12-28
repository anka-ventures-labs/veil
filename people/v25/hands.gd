extends RefCounted
## The attack is drawn in space around a moving target. The lead side (left)
## keeps the bridge on entry. The other arm chambers, checks or guards.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const Pose=preload("res://people/v25/stance.gd")
# hand, release phase, loaded wrist, passing arc, waist at load, waist at contact,
# contact rib yaw, reach, drop, forward lean, elbow height, follow-through.
# X offsets are mirrored with the side. Shoulders have room to pass the chin.
const HAND={
	"jab":[1,.39,Vector3(.132,1.38,.286),Vector3(.027,.014,.018),-.16,-.58,-.78,.149,.059,.125,.12,Vector3(-.004,-.008,.021)],
	"cross":[0,.49,Vector3(.201,1.35,.134),Vector3(.05,-.048,.05),-.79,.36,.803,.174,.083,.225,.25,Vector3(-.095,-.046,.067)],
	"folding_arm":[0,.428,Vector3(.141,1.246,.081),Vector3(.008,-.088,.064),-.74,.428,.922,.113,.059,.217,.23,Vector3(-.098,.057,.067)],
	"hook":[1,.523,Vector3(.291,1.274,.15),Vector3(.311,-.017,.074),.03,-.843,-1.26,.118,.087,.146,.995,Vector3(-.281,-.038,-.078)],
	"short_hook":[1,.475,Vector3(.303,1.103,.18),Vector3(.226,-.198,.119),.112,-.92,-1.246,.108,.142,.17,.769,Vector3(-.208,.112,-.013)],
	"backfist":[1,.483,Vector3(-.158,1.309,.271),Vector3(-.18,.084,.084),.07,-.72,-1.031,.113,.052,.186,.823,Vector3(.236,.068,-.049)],
	"rib":[1,.407,Vector3(.253,1.123,.117),Vector3(.101,-.107,.029),-.035,-.649,-.953,.153,.161,.397,.18,Vector3(-.045,.049,.053)],
	"low_cross":[0,.506,Vector3(.32,1.093,-.035),Vector3(.133,-.135,.025),-.914,.44,.855,.173,.171,.406,.3,Vector3(-.115,.044,.045)],
	"rising":[0,.482,Vector3(.197,.932,.122),Vector3(.064,-.317,.173),-.953,.418,.857,.127,.231,.152,.155,Vector3(-.072,.222,-.064)],
	"shovel":[0,.526,Vector3(.297,.82,.082),Vector3(.212,-.359,.15),-1.009,.557,.924,.169,.274,.192,.44,Vector3(-.118,.239,-.051)],
	"drive":[0,.541,Vector3(.22,1.211,.051),Vector3(.081,-.054,.052),-.993,.463,.872,.229,.149,.316,.29,Vector3(-.095,-.031,.072)],
	"chase":[0,.51,Vector3(.144,1.145,-.061),Vector3(-.068,-.19,.104),-1.11,.53,1.038,.219,.226,.214,.21,Vector3(-.153,.117,.059)],
	"turn_left":[0,.452,Vector3(.266,1.312,.04),Vector3(.382,.072,.151),-.84,.58,1.01,.175,.166,.218,.885,Vector3(-.337,-.057,-.08)],
	"turn_right":[1,.452,Vector3(.258,1.371,.118),Vector3(.356,.04,.148),.198,-.923,-1.16,.149,.153,.204,.921,Vector3(-.333,-.07,-.061)],
	"smash":[0,.604,Vector3(.282,1.821,.012),Vector3(.175,.238,.085),-.89,.44,.802,.186,.115,.361,.903,Vector3(-.154,-.295,.027)],
	"overhand":[0,.564,Vector3(.224,1.696,-.076),Vector3(.325,.212,.093),-.923,.476,1.01,.183,.118,.326,1.045,Vector3(-.233,-.206,-.046)],
	"hammer":[0,.644,Vector3(.147,1.966,.072),Vector3(.07,.309,.156),-1.03,.48,.955,.209,.175,.372,.901,Vector3(-.129,-.308,.047)],
	"palm":[0,.565,Vector3(.114,1.083,.072),Vector3(.03,-.066,.062),-.87,.41,.644,.172,.136,.25,.34,Vector3(-.047,.014,.111)],
	"double_palm":[0,.609,Vector3(.156,.997,.163),Vector3(.041,-.042,.067),-.656,-.113,.026,.215,.15,.294,.27,Vector3(.074,.02,.12)],
	"long_palm":[0,.48,Vector3(.289,1.14,.011),Vector3(.035,.039,.098),-.97,.46,.86,.211,.116,.269,.43,Vector3(-.118,.064,.099)],
	"centre_left":[1,.269,Vector3(.045,1.212,.338),Vector3(-.034,.021,.023),-.178,-.299,-.438,.107,.033,.195,.114,Vector3(-.032,.044,.029)],
	"centre_right":[0,.297,Vector3(.087,1.254,.327),Vector3(-.027,-.046,.034),-.226,.182,.328,.118,.047,.253,.117,Vector3(-.021,-.027,.031)],
	"pole_check":[1,.481,Vector3(.196,1.507,.125),Vector3(.109,.136,.094),.37,-.63,-.895,.125,.106,.232,.408,Vector3(-.078,-.112,.072)],
	"sword_bind":[0,.49,Vector3(.312,1.029,.034),Vector3(-.127,-.044,.077),-.961,.387,.794,.142,.139,.209,.314,Vector3(.105,.113,.04)],
	"hilt_turn":[0,.584,Vector3(.362,1.34,.126),Vector3(.091,.128,.076),-.793,.493,1.14,.16,.115,.261,1.132,Vector3(-.188,-.19,.04)],
	"short_elbow":[1,.511,Vector3(.303,1.016,.196),Vector3(.144,-.156,.075),.324,-.78,-1.25,.17,.123,.184,.951,Vector3(-.251,.065,-.111)],
	"pole_elbow":[1,.587,Vector3(.307,1.409,.162),Vector3(.091,.104,.093),.587,-.571,-1.078,.164,.149,.257,.954,Vector3(-.118,-.127,.107)],
	"lift_palm":[0,.615,Vector3(.235,1.251,.022),Vector3(.085,.125,-.021),-.949,.377,.798,.127,.204,.241,.195,Vector3(-.051,-.076,.079)],
	"thread_palm":[1,.484,Vector3(.205,1.268,.112),Vector3(-.146,-.052,.091),.27,-.489,-.773,.141,.111,.178,.272,Vector3(.101,.109,.012)],
	"scoop":[0,.499,Vector3(.12,.918,.196),Vector3(.081,-.181,.04),-.876,.369,.785,.163,.184,.295,.161,Vector3(-.095,.158,-.029)],
	"wrist_palm":[0,.511,Vector3(.28,1.113,.083),Vector3(.086,-.114,.077),-.723,.36,.761,.146,.148,.156,.25,Vector3(-.106,.175,.015)],
	"parry":[0,.43,Vector3(.167,1.304,.131),Vector3(.079,-.079,.072),-.676,.478,.831,.106,.094,.211,.277,Vector3(-.082,-.03,.042)],
	"high_guard":[1,.593,Vector3(.242,1.54,.093),Vector3(.19,.153,.046),-.689,.451,.927,.161,.109,.244,.925,Vector3(-.19,-.115,.024)],
	"elbow":[0,.496,Vector3(.24,1.202,.237),Vector3(.094,.044,.053),-.94,.61,1.133,.143,.119,.252,1.1,Vector3(-.224,.006,-.046)],
	"reverse_elbow":[0,.559,Vector3(-.117,1.324,.294),Vector3(-.117,.076,.143),-.828,.424,.922,.144,.102,.222,.9,Vector3(.266,.024,-.054)],
	"catch_elbow":[0,.564,Vector3(.33,1.28,.14),Vector3(.097,-.078,.082),-.925,.477,.93,.155,.139,.187,.836,Vector3(-.194,.064,.06)],
	"shoulder":[1,.577,Vector3(.166,1.101,.211),Vector3(.17,-.043,.048),-.28,-.926,-1.357,.234,.229,.466,.442,Vector3(-.103,-.034,.127)],
}
const LOW=["palm","double_palm","long_palm","rib","shoulder","low_cross","lift_palm","centre_right"]
const OPEN=["palm","double_palm","long_palm","wrist_palm","thread_palm","lift_palm","pole_check"]
const ELBOW=["elbow","reverse_elbow","catch_elbow","hilt_turn","pole_elbow","short_elbow"]

static func draw(p,flow,u: float,target: Vector3) -> void:
	var name: String=flow.form
	var row: Array=HAND[name]
	var i: int=row[0]
	var other:=1-i
	var s:=1. if i else -1.
	var start:float=row[1]
	var sweeping:=name in ["turn_left","turn_right","hook","short_hook","backfist","smash","overhand","hammer","high_guard"]
	var low:=name in LOW
	var rising:=name in ["rising","shovel","chase","wrist_palm","scoop"]
	var close:=name in ELBOW
	var narrow:=name in ["centre_left","centre_right"]
	var jab:=name=="jab" or narrow
	var fwd:float=row[7]
	var level:float=row[8]
	var from: Vector3=row[2]
	var swing: Vector3=row[3]
	var end: Vector3=row[11]
	from.x*=s
	swing.x*=s
	end.x*=s
	# The spine releases from the floor up. The elbow leads the hand.
	var coil:=Pose.hold(u,.015,start*.80,start-.022,start+.204)
	var plant:=Pose.hold(u,.04 if jab else start*.372,.791 if jab else .851,1.12,1.91)
	var body:=Pose.hold(u,start*.62,.946,1.095,1.844)
	var fire:=Pose.drive(u,start,1.,1.058,1.609 if not jab else 1.48)
	var through:=Pose.bell(u,.984,1.216,1.644)
	var arc:=Pose.bell(u,start*.933,.807 if not rising else .727,1.013)
	var wind:=Pose.hold(u,0.,start*.858,.76,1.027)
	var heavy:=name in ["smash","hammer","overhand","double_palm"]
	var shift:=Pose.bell(u,.0,.286,.727)*clampf(float(flow.turn)/2.,-1.,1.)
	var under:=Pose.hold(u,.163,.526,.771,1.425)
	p.power=fire
	p.side=-s
	p.contact=Pose.hold(u,start+.018,.928,1.099,1.43)
	p.tense=coil
	p.attacking=i
	var dip:=.017 if jab else .052
	p.hip+=Vector3(-s*.051*coil+s*.047*plant-.055*shift,-level*(coil*.73+under*.19),-dip*coil+fwd*plant+.04*through)
	p.hip.y+=.044*body if rising else (-.091*body if low else -.013*body)
	if name=="shoulder":p.hip.y-=.042*body
	if heavy:p.hip.y+=.101*coil-.062*through
	p.hip.y=clampf(p.hip.y,.493,.858)
	var hips:=lerpf(-.475,float(row[4]),coil)
	var ribs:=hips-s*.085
	hips=lerpf(hips,row[5],plant)-s*.061*through
	ribs=lerpf(ribs,row[6],body)-s*(.236 if sweeping or close else .122)*through
	p.pelvis=Basis(Y,hips-.205*shift)
	var cant:=s*(.16*coil-.133*body-.156*through)
	var lean:=lerpf(.148+.137*coil,float(row[9]),body)+(.14 if heavy else .07)*through
	if rising:lean+=.238*coil-.086*through
	p.chest=Basis(Z,cant)*Basis(X,lean)*Basis(Y,ribs-.113*shift)
	p.look=Basis(Y,.487*shift+.076*ribs)*Basis(X,.123+.104*coil+.12*float(low)*body)*Basis(Z,cant*.48)
	# On a long step the plant is a catch. In the pocket the heel pivots.
	p.support=1
	var stride:float=clampf(absf(flow.travel)*.337,0.,.175)
	var take:=Pose.bell(u,.023,start*.758,.731)
	p.foot[1]+=Vector3(s*.042*plant,.066*take,(fwd*.621+stride)*plant)
	p.raised[1]=take>.131
	var pivot:=.502*plant if i==0 else .224*plant
	p.foot[0]+=Vector3(-.038*plant,.123*pivot,-.014*coil+fwd*.55*plant)
	p.toe[0]=Basis(Y,-.61+plant*(hips+.405))*Basis(X,pivot)
	p.toe[1]=Basis(Y,.145+.32*hips*plant)
	for j in 2:p.knee[j]=p.toe[j]*Z
	# Keep a clear line around the eyes even at full extension.
	p.hand[other]=p.hand[other].lerp(Vector3(-s*.186,1.429-level*.41,.257),plant)
	p.hand[other]+=Vector3(-s*.034,-.05,-.06)*absf(shift)
	p.fist[other]=.65+.228*body
	p.fist[i]=.35+.63*Pose.hold(u,.103,.581,1.21,1.716)
	if name in ["drive","chase","hammer","folding_arm","parry","high_guard"]:
		var parry:=Pose.hold(u,.0,.36,.459,.964)
		p.hand[other]=p.hand[other].lerp(Vector3(-s*.271,1.44+.18*float(name=="high_guard"),.571),parry)
		p.palm[other]=Vector3(s,.16,.37)*parry
		p.fist[other]=lerpf(p.fist[other],.132,parry)
		p.hand[other].z-=.16*through
	if name in ["pole_check","pole_elbow"]:
		# The checking hand pins the wood clear of the ribs. The
		# striking arm travels above the shaft on the other side.
		p.hand[0]=p.hand[0].lerp(Vector3(-.284,1.18,.496),wind)
		p.hip.x+=.052*coil
		p.foot[1].x+=.117*plant
		p.elbow[1].y+=.518*coil
	if name in ["hilt_turn","sword_bind"]:
		p.hand[1]=p.hand[1].lerp(Vector3(.21,1.646,.365),wind)
		p.hip.x-=.106*coil
		p.foot[1].x-=.063*plant
	if name=="lift_palm":
		p.hip.x-=.078*coil
		p.chest=Basis(Z,-.297*coil)*p.chest
		p.hand[1]=p.hand[1].lerp(Vector3(.263,.827,.468),wind)
	if name=="thread_palm":
		# Step to the outside of a left straight. Thread the free palm
		# straight up the inside of the attacking elbow.
		p.hip.x-=.068*coil
		p.foot[1].x-=.087*plant
		p.hand[other]=p.hand[other].lerp(Vector3(-.278,1.45,.452),wind)
		p.palm[other]=Vector3(.521,-.611,.205)*wind
	if name=="scoop":
		p.hip.x+=.083*coil
		p.chest=Basis(Z,.211*coil)*p.chest
		p.hand[other]=p.hand[other].lerp(Vector3(.283,.945,.553),wind)
		p.palm[other]=-Y*wind
	if name=="hammer":
		p.hand[other]=p.hand[other].lerp(from+Vector3(.177,-.115,.226),coil*.843)
	if name=="double_palm":
		p.hand[other]=p.hand[other].lerp(Vector3(.159,1.067,.16),wind)
	# Pick the near side of the target along the incoming strike, not
	# the target origin. A hook must stop at the side of the cheek.
	var axis:=Vector3(s*(.813 if name=="backfist" else (-.711 if sweeping else -.126)),.525 if rising else (-.428 if heavy else -.02),1.).normalized()
	var depth:=.267 if low else .225
	var dest:=target-axis*depth
	dest.x=clampf(dest.x,-.352,.352)
	dest.z=clampf(dest.z,.324,1.008)
	dest.y=clampf(dest.y,.876 if low else 1.048,1.644)
	# Last stretch comes from the stance. Never stretch a joint.
	var shoulder:Vector3=p.hip+p.chest*Vector3(s*.202,.532,-.02)
	var line:=dest-shoulder
	var reach:=clampf(line.length()-.524,0.,.167)
	if not close and name!="shoulder":
		var n:=line.normalized()*reach*fire
		p.hip+=n*Vector3(.57,.42,1.)
		p.foot[1].z+=n.z*.79
	p.hand[i]=p.hand[i].lerp(from,wind).lerp(dest,fire)+swing*arc+end*through
	p.elbow[i]=p.elbow[i].lerp(Vector3(s*(row[10]+.13),-.991+row[10],-.37),body)
	p.reach[i]=body
	p.glove[i]=(.65 if sweeping else -.09)*body
	if rising:p.glove[i]=-1.08*body
	if name in OPEN:
		p.fist[i]=.42-.28*body
		p.palm[i]=Vector3(-s*.065,.022,1.)*body
		if name=="double_palm":
			p.hand[0].x-=.112*fire
			p.hand[1]=p.hand[1].lerp(p.hand[0]+Vector3(.214,.078,-.028),fire)
			p.fist[1]=p.fist[0]
			p.palm[1]=Z*body
			p.reach[1]=body
	if not close and name!="shoulder":
		# Drive all the way to the surface. A second interpolation
		# toward the contact point would brake the hand before impact.
		p.carry[i]=p.hand[i]-dest
		if name=="double_palm":
			p.carry[other]=p.hand[other]-dest-Vector3(.102,.078,-.028)
			p.carry[i].x+=.112
		var straight:=narrow or name in ["jab","cross","drive","chase","parry","low_cross","rib"]
		var aim:=target
		if straight:
			axis=(aim-shoulder).normalized()
			p.hip.z-=float(.066 if low else .039)*plant
		if name=="backfist":axis=Vector3(s*.74,.094,.735).normalized()
		if name in OPEN:
			var palm_low:=name in LOW
			var pressure:=Vector3(.0,.007,.18 if palm_low else .138)
			p.striking_palm[i]=aim-pressure
			p.extension=.547
			if name=="double_palm":
				p.striking_palm[0]+=Vector3(-.092,-.032,.015)
				p.striking_palm[1]=aim-pressure+Vector3(.092,.032,.015)
				p.extension=.52
		else:
			p.knuckle[i]=aim-axis*(.186 if low else .139)
			p.extension=.583 if jab else .639 if straight else (.564 if heavy or name in ["backfist","high_guard"] else .443)
			if straight:
				p.elbow[i]=p.elbow[i].lerp(Vector3(s*.344,-.792,-.027),body)
				p.glove[i]=-.85*body
	if narrow:
		# The elbows stay inside the ribs. Replace one vertical fist
		# with the next, without drawing either hand back to the waist.
		p.glove[i]=.09*body
		p.elbow[i]=Vector3(s*.108,-1.,-.08)
		p.fist[i]=.918
		p.foot[0].x+=.043*body
		p.foot[1].x-=.062*body
		var clear:=Pose.hold(u,.012,.266,.749,1.348)
		p.hand[other]=p.hand[other].lerp(Vector3(-s*.095,1.192 if i else 1.442,.512-.147*fire),clear)
		p.fist[other]=.215+.263*fire
		p.elbow[other]=Vector3(-s*.182,-1.,-.068)
	if close:
		# Lead the contact with the olecranon. A wrist target alone lets
		# the elbow fold behind the shoulder while still scoring a hit.
		var reverse:=name=="reverse_elbow"
		var point:=target-Vector3(-s*(.036 if reverse else .077),.014,.154)
		point.y=clampf(point.y,1.09,1.615)
		var advance:=point-shoulder
		var extra:=advance.normalized()*clampf(advance.length()-.283,-.076,.171)*body
		p.hip+=extra
		p.foot[1].z+=extra.z*.67
		p.arm_goal[i]=point+Vector3(.215*s if not reverse else .211,.101 if name=="hilt_turn" else -.014,-.053)*arc+end*through
		p.wrist_strength[i]=Pose.hold(u,.476,.933,1.142,1.532)
		p.wrist_axis[i]=Vector3(-s*.86,-.17,-.58) if not reverse else Vector3(-.73,.06,-.663)
		var tight:=Pose.bell(u,.48,.806,1.033)
		p.wrist_axis[i].z+=.681*tight
		p.hand[i].z+=.166*tight
		p.hand[i]=p.hand[i].lerp(Vector3(-s*.132,1.36,.283),fire)
		p.elbow[i]=Vector3(s*.82,.24,.74)
		if name=="short_elbow":
			# Close over the left foot with the elbow rising inside.
			# Carry the sword, knife or staff out past the right hip.
			p.hand[0]=Vector3(-.32,1.093,.249).lerp(Vector3(-.42,.947,-.23),body)
			p.fist[0]=.955
			p.blade=true
			p.grip_dir[0]=Vector3(-.358,.937,-.142).normalized()
			p.arm_goal[i]+=Vector3(.0,-.152,.0)*arc
	if name=="overhand":
		p.elbow[i]=p.elbow[i].lerp(p.chest*Vector3(-.811,-.754,.097),Pose.hold(u,.985,1.34,1.683,2.14))
	if name=="shoulder":
		# Step outside the line and tuck the head behind the far collar.
		p.hip.x-=.124*body
		p.hip.z+=.074*body
		p.ram=target-Vector3(.081,.003,.237+.177*(1.-fire)-.026*through)
		p.foot[1]+=Vector3(-.068,0.,.163)*body
		p.chest=Basis(Z,.407*body)*Basis(X,.386*body)*Basis(Y,ribs)
		p.look=Basis(Y,-.91*body)*Basis(X,.292*body)
		# Fold the lead arm across the ribs and pull the other elbow
		# back. The collar is the contact, both hands stay short.
		var wrap:=Pose.hold(u,.132,.592,1.233,1.821)
		p.hand[i]=p.hand[i].lerp(p.hip+p.chest*Vector3(.057,.302,.32),wrap)
		p.hand[other]=p.hand[other].lerp(p.hip+p.chest*Vector3(-.302,.273,.104),wrap)
		p.elbow[i]=p.chest*Vector3(.691,-.885,-.247)
		p.elbow[other]=p.chest*Vector3(-.531,-.637,-.75)
		p.reach[i]=.5*body
	# Give the person being attacked time to read a distinct silhouette.
	# All preparation offsets are gone before the impact solve.
	var signal_load:=Pose.hold(u,.011,start*.65,start*.96,.89)
	if flow.threat:
		var wind_side:=s*signal_load
		if heavy:
			p.chest*=Basis(X,-.264*signal_load)*Basis(Y,s*.231*signal_load)
			p.hand[i]+=Vector3(s*.132,.077,-.083)*signal_load
			p.elbow[i].x+=wind_side*.374
			p.hip.z-=.086*signal_load
		elif name in ["hook","short_hook"]:
			p.hand[i]+=Vector3(s*.209,-.066,.003)*signal_load
			p.elbow[i]=p.elbow[i].lerp(Vector3(s*.935,.031,-.491),signal_load)
			p.chest*=Basis(Y,.362*wind_side)
		elif rising or name=="low_cross":
			p.hip+=Vector3(-s*.084,-.081,-.028)*signal_load
			p.chest*=Basis(Z,.272*wind_side)
			p.hand[i].y-=.098*signal_load
		else:
			p.hip.z-=.054*signal_load
			p.hand[i]+=Vector3(s*.108,.03,-.064)*signal_load
			p.hand[other].z+=.121*signal_load
	elif flow.accent and not name in ["parry","wrist_palm","high_guard","catch_elbow"]:
		p.hip+=Vector3(-s*.016,-.04,-.029)*signal_load
		p.chest*=Basis(Y,.178*s*signal_load)
