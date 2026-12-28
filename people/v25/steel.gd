extends RefCounted
## Each weapon is built along +Y of the grip frame. Articulate the wrist
## toward the blade line and use its length to put the contact on the edge.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const Pose=preload("res://people/v25/stance.gd")

static func guard(p, pole: bool, distance:=3.) -> void:
	p.blade=true
	p.fist=[.94,.8]
	p.grip_dir[0]=Vector3(-.22,.858,.459)
	p.hand[0]=Vector3(-.32,1.088,.248)
	p.hand[1]=Vector3(.175,1.39,.296)
	if pole:
		var crowded:=1.-smoothstep(1.18,2.07,distance)
		p.grip_dir[0]=Vector3(.302,.375,.872).normalized().slerp(Vector3(.194,.931,.281).normalized(),crowded)
		p.grip_dir[1]=p.grip_dir[0]
		p.hand[0]=Vector3(-.319,1.013,-.077).lerp(Vector3(-.301,.987,.167),crowded)
		p.hand[1]=p.hand[0]+p.grip_dir[0]*.544
		p.foregrip=true

# A hurt guard carries the weapon down with him. Leave the chin
# exposed during the opening. The normal ready stance closes it.
static func winded(p,pole:bool,time:float,side:float) -> void:
	var air:=sin(time*8.13)
	p.hip+=Vector3(.069*side,-.117+.014*air,-.041)
	p.pelvis=Basis(Y,-.394+.037*air)
	p.chest=Basis(Z,.171*side)*Basis(X,.617+.057*air)*Basis(Y,-.353)
	p.look=Basis(X,.338+.092*air)*Basis(Y,-.13*side)
	p.foot[0].x-=.071
	p.hand[0]=Vector3(-.355,.719+.017*air,.236)
	p.hand[1]=Vector3(.221,.925+.017*air,.361)
	p.elbow[0]=Vector3(-.46,-.436,-.83)
	p.fist[1]=.367
	p.grip_dir[0]=Vector3(-.676,-.592,.584).normalized()
	if pole:
		var rod:=Vector3(.924,.077+.053*air,.169).normalized()
		p.hand[0]=Vector3(-.347,.769+.028*air,.401)
		p.hand[1]=p.hand[0]+rod*.513
		p.grip_dir=[rod,rod]
		p.fist[1]=.768

# When the other hand is holding a sleeve, keep the freed point
# outside both shoulders. As the owner hits the ground the shaft
# rolls across the ground instead of standing through the paving.
static func escort(p,flow,inv:Transform3D) -> void:
	if flow.holder._prop=="spear" and not flow.pair and flow.form not in flow.Book.BEATS:
		# A spear is still a rigid object during a stagger. Carry the
		# bar in both hands until the recovery brings the point round.
		var shoulder:Vector3=p.hip+p.chest*Vector3(.0,.49,.012)
		var shield:=Basis(Y,clampf(atan2(p.chest.z.x,p.chest.z.z),-.69,.65))
		p.hand[0]=shoulder+shield*Vector3(-.289,-.192,.306)
		var line:=shield*Vector3(.951,.12,.246).normalized()
		p.hand[1]=p.hand[0]+line*.496
		p.grip_dir=[line,line]
		p.fist=[.945,.887]
		p.blade=true
		p.foregrip=true
		return
	p.blade=true
	p.fist[0]=maxf(p.fist[0],.879)
	var weapon:Vector3=p.hand[0]
	if flow.form=="spin":
		# Take the hilt around with the ribs, outside the turning
		# shoulder. A balancing arm normally trails the turning hip.
		var gather:=Pose.hold(flow.phase,.041,.288,1.504,1.918)
		var orbit:Vector3=p.hip+p.chest*Vector3(-.493,.346,.234)
		p.hand[0]=weapon.lerp(orbit,gather)
		p.elbow[0]=p.elbow[0].lerp(p.chest*Vector3(-.621,-.819,-.286),gather)
		p.grip_dir[0]=(Y*.925-p.chest.x*.37).normalized()
		return
	if flow.form in ["side_kick","kick","switch_knee"]:
		# The outside hand has a different job with a long weapon.
		# Keep the shaft behind the kicking knee, raised at the hip.
		var load:=Pose.hold(flow.phase,.012,.463,1.453,1.981)
		var brace:=Vector3(-.432,1.377,-.134) if flow.form=="side_kick" else Vector3(-.491,1.202,-.069)
		p.hand[0]=Vector3(-.319,1.021,.147).lerp(brace,load)
		p.grip_dir[0]=Vector3(-.17,.871,.212).lerp(Vector3(-.076,.974,.243),load).normalized()
		return
	if flow.form in ["sword_bind","scoop","parry","lift_palm","hilt_turn"]:
		var lower:=smoothstep(1.015,1.334,flow.phase)
		p.hand[0]=weapon.lerp(Vector3(-.418,.981,.188),lower)
		weapon=p.hand[0]
	var point:Vector3=Vector3(-.397,.86,-.245)
	if is_instance_valid(flow.opponent):
		var to:Vector3=(inv*flow.opponent.global_position-weapon)*Vector3(1,0,1)
		if to.length()>.08:
			var outside:=to.normalized().cross(Y)
			if outside.x*weapon.x+outside.z*weapon.z<-.15:outside=-outside
			point=outside*.779+Y*.81-to.normalized()*.138
	if flow.holder._prop=="spear":
		var high:=smoothstep(.17,1.29,weapon.y)
		point.y=lerpf(.015,1.04,high)
	p.grip_dir[0]=point.normalized()

# Both hands drive the wood. The shoulder and hip travel together
# while the inside foot catches the weight. No thrust at this range.
static func bar(p,u:float,target:Vector3) -> void:
	var load:=Pose.hold(u,.0,.366,.494,.842)
	var step:=Pose.hold(u,.147,.807,1.108,1.827)
	var hit:=Pose.drive(u,.5,1.,1.054,1.66)
	var chamber:=Vector3(-.334,.941,.141)
	var goal:=target-Vector3(.284,.066,.247)
	goal.z=clampf(goal.z,.307,.861)
	var rear:=Vector3(-.301,.987,.167)
	var ready:=Vector3(.194,.931,.281).normalized()
	p.hip+=Vector3(.025*step,-.093*load-.07*step,-.119*load+.241*step)
	p.pelvis=Basis(Y,-.431-.303*load+.531*step)
	p.chest=Basis(X,.124+.137*hit)*Basis(Y,-.472-.332*load+.411*step+.191*hit)
	p.look=Basis(X,.189)*Basis(Y,-.145*load)
	p.contact=Pose.hold(u,.642,.964,1.131,1.428)
	p.tense=load
	p.attacking=0
	p.support=1
	p.power=hit
	p.blade=true
	p.foregrip=true
	p.reach=[hit,hit]
	p.fist=[.942,.931]
	p.hand[0]=rear.lerp(chamber,load).lerp(goal,hit)
	p.grip_dir[0]=ready.lerp(Vector3(.887,.086,.243),load).lerp(Vector3(.978,.208,.012),hit).normalized()
	p.grip_dir[1]=p.grip_dir[0]
	p.hand[1]=p.hand[0]+p.grip_dir[0]*.554
	p.foot[1]+=Vector3(.06,.139*Pose.bell(u,.14,.484,.728),.176*step)
	p.foot[0]+=Vector3(.0,.059*hit,.069*step)
	p.toe[0]=Basis(Y,-.723+.339*step)*Basis(X,.393*hit)

# The captain folds the blade up past his right ear as his free
# palm comes through. The sword never needs to enter the other body.
static func check(p,u:float,target:Vector3) -> void:
	var load:=Pose.hold(u,.0,.32,.451,.849)
	var legs:=Pose.hold(u,.117,.713,1.155,1.735)
	var hit:=Pose.drive(u,.411,1.,1.037,1.773)
	var pivot:=Pose.hold(u,.259,.945,1.131,1.763)
	p.hip+=Vector3(.064*legs,-.045*load-.081*legs,-.071*load+.164*legs)
	p.pelvis=Basis(Y,-.388+.229*load-.221*legs)
	p.chest=Basis(X,.142+.097*pivot)*Basis(Y,-.282+.446*load-.417*pivot)
	p.look=Basis(X,.113)*Basis(Y,-.152*pivot)
	p.support=1
	p.contact=Pose.hold(u,.575,.964,1.079,1.325)
	p.power=hit
	p.tense=load
	p.attacking=1
	p.side=-1.
	p.reach[1]=pivot
	p.blade=true
	p.grip_dir[0]=Vector3(-.22,.858,.459).lerp(Vector3(-.49,.798,-.374),legs).normalized()
	p.hand[0]=Vector3(-.32,1.088,.248).lerp(Vector3(-.393,1.339,-.074),legs)
	var palm:=target-Vector3(.0,.013,.139)
	p.hand[1]=p.hand[1].lerp(Vector3(.226,1.169,.17),load).lerp(palm,hit)
	p.carry[1]=p.hand[1]-palm
	p.striking_palm[1]=palm
	p.palm[1]=Z*pivot
	p.extension=.525
	p.fist=[.966,.211]
	p.foot[1]+=Vector3(.056,.128*Pose.bell(u,.116,.322,.791),.114*legs)
	p.foot[0].y+=.071*hit
	p.toe[0]=Basis(Y,-.738)*Basis(X,.412*hit)

# Draw with the left as the right hand rolls the long weapon to the
# outside. Press off the rear foot and carry the knife across the body.
# The turn back into guard brings the left hand back onto the shaft.
static func offhand(p,flow,u:float,target:Vector3) -> void:
	var stab:bool=flow.form=="off_stab"
	var spear:bool=flow.holder._prop=="spear"
	var gather:=Pose.hold(u,.0,.382,.554,.963)
	var shift:=Pose.hold(u,.142,.875,1.179,1.823)
	var fire:=Pose.drive(u,.436,1.,1.061,1.713)
	var open:=Pose.hold(u,.0,.427,1.398,1.876)
	var arc:=Pose.bell(u,.485,.779,1.)
	var carry:=Pose.bell(u,1.,1.281,1.744)
	var turn:=.64*gather-.594*shift if stab else .782*gather-.885*shift-.368*carry
	p.hip+=Vector3(-.062*gather+.075*shift,-.057*gather-.059*shift,.199*shift-.04*gather)
	p.pelvis=Basis(Y,-.491+turn*.526)
	p.chest=Basis(X,.149+.193*fire)*Basis(Y,-.295+turn)
	p.look=Basis(Y,turn*.176)*Basis(X,.137+.095*fire)
	p.support=1
	p.foot[1]+=Vector3(.084*shift,.118*Pose.bell(u,.103,.31,.706),.235*shift)
	p.toe[1]=Basis(Y,.147-.318*shift)
	p.foot[0]+=Vector3(-.058,.072,.11)*shift
	p.toe[0]=Basis(Y,-.571-.42*shift)*Basis(X,.464*shift)
	p.knee[0]=p.toe[0]*Z
	p.contact=Pose.hold(u,.625,.944,1.082,1.41)
	p.tense=gather
	p.attacking=1
	p.power=fire
	p.blade=true
	p.side=-1.
	p.reach[1]=shift
	p.fist=[.956,.969]
	var ready:=Vector3(-.302,1.024,.141)
	p.hand[0]=ready.lerp(Vector3(-.421,1.028,-.162 if spear else -.066),open)
	p.grip_dir[0]=Vector3(-.171,.895,.31).lerp(Vector3(-.197,.943,-.276),open).normalized()
	var draw:=Vector3(.369,.997,.068) if stab else Vector3(.454,1.304,.145)
	var corner:=Vector3(.066,1.148,.708) if stab else Vector3(.107,1.382,.672)
	var dir:=(target-corner).normalized()
	var point:=target-dir*(.455 if stab else .295)
	point.z=clampf(point.z,.382,.921)
	p.hand[1]=Vector3(.221,1.128,.349).lerp(draw,gather).lerp(point,fire)
	if not stab:
		p.hand[1]+=Vector3(.212,.124,.074)*arc+Vector3(-.394,-.189,-.088)*carry
		dir=Basis(Y,.67*arc-.86*carry)*dir
		p.slice=1.
	p.grip_dir[1]=Vector3(.31,.322,.851).lerp(dir,clampf(fire+arc*.51+carry,.0,1.)).normalized()
	p.blade_goal=target

static func draw(p,flow,u: float,target: Vector3) -> void:
	var id: String=flow.form
	if id in ["off_cut","off_stab"]:
		offhand(p,flow,u,target)
		return
	if id=="shaft":
		bar(p,u,target)
		return
	if id=="guard_palm":
		check(p,u,target)
		return
	var high:=id=="high_lance"
	var chop:=id=="cleave"
	var pole: bool=(id=="thrust" or high) and flow.holder._prop=="spear"
	var dual:=id=="twin"
	if id in ["cut","cleave","thrust","high_lance"]:
		guard(p,pole,target.z)
	var push:=id in ["thrust","stab","high_lance"]
	var short:=id in ["slash","stab","return_cut"]
	var back:bool=id=="return_cut" or (id=="cut" and flow.alternate)
	var s:float=1. if back else -1.
	var load:=Pose.hold(u,.0,.447,.578,.93)
	var legs:=Pose.hold(u,.176,.816,1.144,1.882)
	var body:=Pose.hold(u,.244,.979,1.102,1.726)
	var fire:=Pose.drive(u,.563 if not short else .467,1.,1.035,1.711)
	var arc:=Pose.bell(u,.464,.763,1.)
	var follow:=Pose.bell(u,.965,1.262,1.771)
	var pivot:=TAU*smoothstep(-.091,1.087,u) if dual else .0
	var spin:=Basis(Y,pivot)
	var yaw:float=-.486-.482*load+.758*legs if push else -.397+s*(.75*load-.92*legs-.32*follow)
	var trunk:float=-.232-.574*load+.904*body if push else -.325+s*(.874*load-1.254*body-.388*follow)
	if dual:
		# Feed the sword round at the same rate as the ribs. A second
		# wind-up inside the turn would force the wrist to catch up to
		# the rotating shoulder in the last two frames before impact.
		var carry:=Pose.hold(u,-.121,.983,1.071,1.787)
		trunk=-.325+1.427*carry
		yaw=-.486+.831*carry
	if back:
		# The right shoulder first carries the hand across to the
		# opposite cheek. Unwind after the blade clears the collar.
		var reel:=Pose.hold(u,.074,.459,.69,1.221)
		var finish:=Pose.hold(u,.719,1.234,1.356,1.904)
		trunk=-.232+1.037*reel-.481*finish
		yaw=-.376+.742*reel-.336*finish
	p.pelvis=spin*Basis(Y,yaw)
	p.chest=spin*Basis(X,.153+.166*body)*Basis(Y,trunk)
	p.look=Basis(Y,TAU*smoothstep(.0,.783,u) if dual else .172*trunk)*Basis(X,.171)
	p.hip+=Vector3(-.033*load,.0-.095*legs-.046*load,-.085*load+.225*legs+.051*follow)
	p.support=1
	p.foot[1]+=Vector3(.059,.114*Pose.bell(u,.17,.426,.736),.217*legs)
	p.foot[0]+=Vector3(-.042*body,.066*body,.109*legs)
	p.toe[0]=Basis(Y,yaw)*Basis(X,.461*legs)
	p.toe[1]=Basis(Y,.17+.175*body)
	p.knee[0]=p.toe[0]*Z
	p.contact=Pose.hold(u,.631,.951,1.09,1.429)
	p.tense=load
	p.attacking=0
	p.power=fire
	p.blade=true
	p.side=1.
	p.reach[0]=body
	p.fist=[.981,.934 if dual or pole else .346]
	var reach:float=.235 if short else (.693 if not pole else 1.72)
	var to:=target-Vector3(.0,.02,.132)
	var point:=Vector3(-.133,1.223,.753)
	if push:
		point=Vector3(-.146 if not pole else -.246,1.13,.766 if not pole else .467)
	var line:=(to-point).normalized()
	if push and not pole or short:line=(line+Vector3(.064,.239 if not push else .019,.214)).normalized()
	var goal:=to-line*reach
	goal.z=clampf(goal.z,-.087 if pole else .26,.886)
	if pole:
		# Choke up for a short thrust. Draw the rear wrist back as
		# the distance closes to keep the point on the near surface.
		goal=Vector3(-.326,1.426 if high else 1.056,clampf(target.z-1.918,-.435,.384))
	elif push:goal.z-=.121 if not short else .11
	if id=="return_cut":goal.z+=.041
	p.blade_goal=target
	if not push:p.slice=s
	line=(to-goal).normalized()
	var start:=Vector3(s*.448,1.239 if short else 1.759,.125)
	if push:start=Vector3(-.417,.91,-.126)
	if pole:start=Vector3(-.373,1.699 if high else 1.004,-.196)
	if chop:start=Vector3(-.289,1.846,-.101)
	if dual:start=spin*Vector3(-.546,1.28,-.086)
	var ready:=Vector3(s*.193,.92,.227) if not push else Vector3(.29,.25,.916)
	if id in ["cut","cleave","thrust"] and not pole:
		var carry:Vector3=p.grip_dir[0].normalized()
		var raised:=Vector3(-.298,.638,-.711) if chop else ready
		ready=carry.slerp(raised.normalized(),load)
		if u>1.:
			ready=carry.slerp(Vector3(-.386,.367,.846).normalized(),follow)
	p.hand[0]=p.hand[0].lerp(start,load).lerp(goal,fire)
	if not push:
		p.hand[0]+=Vector3(s*.222,.105,.139)*arc+Vector3(-s*.386,-.188,-.143)*follow
		if id=="cut":p.hand[0].z+=.142*Pose.bell(u,1.09,1.39,1.789)
		if chop:
			p.hand[0]+=Vector3(.091,.197,-.037)*arc+Vector3(-.198,-.135,.073)*follow
			p.hand[0]+=Vector3(-.062,.032,.072)*Pose.bell(u,.746,.94,1.224)
			line=Basis(X,-1.117*arc+.795*follow)*line
		else:line=Basis(Y,s*(.729*arc-.989*follow))*line
	p.grip_dir[0]=ready.lerp(line,clampf(fire+arc*.49+follow,.0,1.)).normalized()
	if pole:
		# Keep the shaft outside the hip on both the draw and return.
		p.hand[0]=Vector3(-.319,1.013,-.077).lerp(start,load).lerp(goal,fire)
		p.grip_dir[0]=Vector3(.302,.375,.872).normalized().lerp(Vector3(.483,-.342 if high else .086,.853),load).lerp(line,fire).normalized()
		p.chest*=Basis(Y,-.326*body)
		p.elbow[0]=Vector3(-.546,-.776,-.77)
	p.hand[1]=p.hand[1].lerp(p.hip+p.chest*Vector3(.38,.411,.175),body)
	p.hand[1].y+=.058*load
	if not pole:p.elbow[0]=Vector3(-.656,-.589,-.353)
	if pole:
		p.foregrip=true
		p.hand[1]=p.hand[0]+p.grip_dir[0]*.564
		p.grip_dir[1]=p.grip_dir[0]
		p.reach[1]=body
	elif dual:
		# Finish the cross cut beyond the other shoulder. Bring the
		# pommel back below the chin, keeping the point outside.
		var draw:=smoothstep(1.186,1.707,u)
		p.hand[0]=p.hand[0].lerp(Vector3(-.287,1.036,.381),draw)
		p.hand[0].z+=.131*Pose.bell(u,1.117,1.373,1.791)
		# Keep the cutting wrist outside the ribs until the shoulders
		# face across the street. The fist traces an arc, not a chord.
		var clear:=Pose.bell(u,.237,.711,1.076)
		var spin_out:Vector3=p.hip+p.chest*Vector3(-.402,.49+.089*clear,.201+.073*clear)
		p.hand[0]=p.hand[0].lerp(spin_out,Pose.hold(u,.18,.411,.945,1.39))
		p.elbow[0]=p.chest*Vector3(-.597,-.714,-.217)
		p.grip_dir[0]=p.grip_dir[0].lerp(Vector3(-.251,.624,.824),draw).normalized()
		p.hand[1]=spin*Vector3(.487,1.095,.269)
		p.grip_dir[1]=-(spin*Vector3(.782,.319,.553))
		p.foot[0]=p.foot[0].lerp(spin*Vector3(-.206,.171,-.084),load)
		p.toe[1]=spin*p.toe[1]
