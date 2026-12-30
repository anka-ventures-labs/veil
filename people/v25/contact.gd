extends RefCounted
## Solve the two limbs in each chain at their measured lengths. Transitions
## carry Cartesian goals across changes of facing before resolving bends.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FLAT:=Vector3(1,0,1)
const SIDE:=["R","L"]
const Joint:=preload("res://people/v25/joints.gd")
var mounts:=[Vector3.ZERO,Vector3.ZERO]
var slide_along := .35
var haft:=preload("res://people/v25/haft.gd").new()
var rig: Skeleton3D
var ids: Dictionary
var rest: Dictionary
var history:={}
var poles:={}
var rays:={}
var shoes:=[Vector3.INF,Vector3.INF]
var planted_ball := Vector3.INF
var hips:=Vector3.INF
var velocity:=Vector3.ZERO
var previous:=Vector3.INF
var phase:=0.
var clip:=""
var basis:=Basis.IDENTITY
var goal_error:=[0.,0.]
var gait:=preload("res://people/v25/steps.gd").new()
var take:=-1
var current:=.0
var locked_slot:=[Vector3.INF,Vector3.INF]
var strength:=.0
var commit:=false
var grounded_limb:=false
var lifting_off:=false
var actual_contact:=.0
var track_motion:=Vector3.ZERO
var roll_history:=[.0,.0]
var clearance:=preload("res://people/v25/clearance.gd").new()
# The line of a weapon carried in peace, in the world, for the first pose.
var handed:=Vector3.ZERO
var handed_slide:=.35


func _init(sk: Skeleton3D,keys: Dictionary,lengths: Dictionary):
	rig=sk
	ids=keys
	rest=lengths

func resume() -> void:
	previous=Vector3.INF
	take=-1

func rot(n: String,q: Quaternion) -> void:
	rig.set_bone_pose_rotation(ids[n],q.normalized())

func at(n: String) -> Vector3:
	return rig.get_bone_global_pose(ids[n]).origin

func frame(dir: Vector3,up: Vector3) -> Basis:
	var y:=dir.normalized()
	var x:=y.cross(up)
	if x.length_squared()<1e-7:x=y.cross(X if absf(y.x)<.8 else Y)
	x=x.normalized()
	return Basis(x,y,x.cross(y))

func chain(a: String,b: String,c: String,goal: Vector3,hint: Vector3,arm: bool,dt: float,hook:=Vector3.ZERO,axis2:=Vector3.ZERO,grip:=.0, extra:=.0) -> Basis:
	var root:=at(a)
	var v: Vector3=rest[b]
	var w: Vector3=rest[c]
	# For a closed fist the line of the metacarpal continues the radius.
	# Solve for the knuckle, then rotate the real forearm at its true length.
	if extra>0.:w+=w.normalized()*extra
	# For elbows and knees, constrain the middle joint directly. Derive its
	# wrist/ankle and pole before the ordinary two-bone solve. No scaling.
	if grip>.001 and hook!=Vector3.ZERO:
		var upper: Vector3=(hook-root).normalized()
		if upper.is_zero_approx():upper=Z
		var middle:=root+upper*v.length()
		var lower:Vector3=axis2.normalized() if axis2!=Vector3.ZERO else (goal-middle).normalized()
		var swing:=lower.slide(upper)
		if swing.length_squared()<.00001:swing=Y.slide(upper) if absf(upper.y)<.9 else X.slide(upper)
		var along:=clampf(upper.dot(lower),-.814,.97)
		lower=upper*along+swing.normalized()*sqrt(maxf(0.,1.-along*along))
		goal=goal.lerp(middle+lower*w.length(),grip)
		hint=hint.lerp(upper*1.47,grip)
	var ray:=goal-root
	if ray.length_squared()<.0001:ray=Vector3.DOWN*.064
	var axis:=ray.normalized()
	var len1:=v.length()
	var len2:=w.length()
	var distance:=clampf(ray.length(),Joint.minimum(len1,len2,arm),len1+len2-.0015)
	if grounded_limb:
		var height:=maxf(.076 if arm else .097,goal.y)
		var y:=clampf((height-root.y)/distance,-.999,.999)
		if axis.y<y:
			var flat:=axis*FLAT
			axis=flat.normalized()*sqrt(1.-y*y)+Y*y
	# Transport the bend plane along the swing, especially when the
	# desired pole passes through the shoulder-to-hand line. Projecting
	# the raw hint alone can flip the elbow or knee 180 degrees.
	var old:=axis
	var pole:=hint
	var carry:=rays.has(a) and poles.has(a)
	if carry:
		old=(basis.transposed()*rays[a]).normalized()
		pole=(basis.transposed()*poles[a]).normalized()
		if dt>0.:
			var rate:float=(28. if arm else 23.) + 26.*haft.free + 7.*smoothstep(.19,.628,distance)
			# Before contact, gradually give control to the actual
			# endpoint. A hard angular cap until the final physics frame
			# lets the end of a fast cross get stuck behind the shoulder.
			var share:=smoothstep(.681,.986,maxf(actual_contact,grip))
			if grounded_limb:share=maxf(share,.52)
			var limit:=dt*rate
			limit=maxf(limit,old.angle_to(axis)*share)
			if axis.dot(old)<cos(minf(limit,PI)):
				axis=Joint.around(old,axis,pole,limit)
		pole=Quaternion(old,axis)*pole
	var depth:=(len1*len1-len2*len2+distance*distance)/(2.*distance)
	var side:=hint.slide(axis)
	if side.length_squared()<.0001:
		side=pole if carry else (X if absf(axis.x)<.85 else Y).slide(axis)
	side=side.normalized()
	if carry:
		var angle:=pole.signed_angle_to(side,axis)
		var limit:=(35. if arm else 18.)+30.*haft.free
		# A short reach cannot rotate the arm across the chest in a
		# single frame. At full extension prioritise the striking joint.
		if grip>.01:limit+=14.*grip
		var rate:=1.-exp(-dt*(28.+19.*strength))
		var delta:=clampf(angle*rate,-dt*limit,dt*limit)
		if dt==0.: delta=angle*grip
		side=pole.rotated(axis,delta).slide(axis).normalized()
	if arm and grip<.1:
		var reach:=sqrt(maxf(.0,len1*len1-depth*depth))
		side=clearance.bend(side,axis,root+axis*depth,reach,root+axis*distance,dt*27. if carry else 1.67)
	if grounded_limb:
		# A planted palm constrains the elbow's circle of rotation.
		# Keep the hinge on the side of the circle above the ground.
		var up:=Y.slide(axis)
		var reach:=sqrt(maxf(.0,len1*len1-depth*depth))
		var below:=(.062 if arm else .083)-(root+axis*depth).y
		if side.y*reach<below and up.length_squared()>.0001:
			var height:=clampf(below/maxf(.001,reach*up.length()),-1.,1.)
			var across:=axis.cross(up).normalized()
			if across.dot(side)<.0:across=-across
			side=up.normalized()*height+across*sqrt(maxf(.0,1.-height*height))
	if dt>0. or commit or not carry:
		poles[a]=basis*side
		rays[a]=basis*axis
	var bend:=axis*depth+side*sqrt(maxf(0.,len1*len1-depth*depth))
	var ref:=Vector3.FORWARD if arm else Z
	var one:=frame(bend,side)*frame(v,ref).transposed()
	var two:=frame(axis*distance-bend,side)*frame(w,ref).transposed()
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(ids[a])).basis.orthonormalized()
	rot(a,(parent.transposed()*one).get_rotation_quaternion())
	rot(b,(one.transposed()*two).get_rotation_quaternion())
	return two

func curl(s: String,f: float, handle := false, pinch := .0) -> void:
	# Roll the distal phalanges into the palm. A weapon needs a
	# cylindrical grip instead. Let the little finger close first.
	var axis: Vector3=rest[s+" Finger2"].normalized()
	var fold:=axis.cross(Vector3.LEFT if s=="L" else X).normalized()
	var press:=smoothstep(.561,.956,f) if not handle else .0
	for digit in range(1,5):
		var key:=s+" Finger"+str(digit)
		var clench:=clampf(f+(.31-.306*pinch)*(digit-2.5)*f*(1.-f),.0,1.)
		var knuckle:=1.18*clench+(.359-.096*float(digit==4))*press
		var middle:=1.36*clench+(.353+.061*float(digit==1))*press
		var tip:=.77*clench+(.37+.144*float(digit==1))*press
		rot(key,Quaternion(fold,knuckle))
		rot(key+"1",Quaternion(fold,middle))
		rot(key+"2",Quaternion(fold,tip))
	for j in ["","1","2"]:rot(s+" Finger0"+j,Quaternion(fold,.36*f))

func change(key: String,goal: Vector3,weight: float,world: Transform3D,dt: float) -> Vector3:
	var point:=world*goal
	if history.has(key):point=(history[key]+track_motion).lerp(point,weight)
	if dt>0. or commit:history[key]=point
	return world.affine_inverse()*point

func spin(key: String,goal: Basis,weight: float,dt: float) -> Basis:
	var facing: Basis=basis*goal
	if history.has(key): facing=history[key].slerp(facing,weight)
	if dt>0. or commit: history[key]=facing
	return basis.transposed()*facing

# A cutting edge passes tangentially along the near cheek. Orient the
# grip before solving the wrist, then refine from the measured hand.
func edge_line(centre:Vector3,mark:Vector3,slice:float) -> Vector3:
	var aim:Vector3=(mark-centre).normalized()
	if slice==.0:return aim
	var tangent:=Vector3(slice,.425,.0).slide(aim).normalized()
	var offset:=asin(minf(.816,.109/maxf(.01,centre.distance_to(mark))))
	return aim*cos(offset)+tangent*sin(offset)

func collar(s:String, chest:Basis, goal:Vector3, pull:float,lock:float) -> void:
	var clav:=s+" Clavicle"
	var side:=1. if s=="L" else -1.
	var shrug:=clampf((goal.y-1.38)*.58,-.15,.23)
	var axis:=(chest.transposed()*(goal-at(clav))).normalized()
	var rest_axis:Vector3=rest[s+" UpperArm"].normalized()
	var slide:=Quaternion(rest_axis,axis)
	var amount:=clampf((goal-at(clav)).length()-.524,.0,.19)
	rot(clav,Quaternion(Z,side*(shrug+.068*pull))*Quaternion.IDENTITY.slerp(slide,minf(.44,amount*1.7+.134*pull+.068*lock)))

func body_shift(p,chest:Basis,local:Vector3,k:float) -> Vector3:
	# Solve reach through a step and weight transfer. This second pass
	# accounts for the actual collarbone and fitted spine after the turn.
	if p.attacking<0 or k<=.001:return local
	var i:int=p.attacking
	var s:String=SIDE[i]
	var upper:=s+" UpperArm"
	var delta:=Vector3.ZERO
	collar(s,chest,p.hand[i],p.reach[i],p.locked)
	if p.ram!=Vector3.INF:
		delta=(p.ram-at(upper)).limit_length(.245)
	elif p.extension>0.:
		var point:Vector3=p.knuckle[i]
		if point==Vector3.INF:point=p.striking_palm[i]-Vector3.UP*.05
		var ray:=point-at(upper)
		var preferred:float=clampf(p.extension,.38,.645)
		var plane:=ray*FLAT
		var radius:=sqrt(maxf(.022,preferred*preferred-ray.y*ray.y))
		delta=plane.normalized()*clampf(plane.length()-radius,-.15,.17)
		delta.x*=.4
	else:return local
	delta*=k
	local+=delta
	local.y=clampf(local.y,.532,.849)
	rig.set_bone_pose_position(ids.Pelvis,local)
	return local

func pose(who,p,dt: float,phase_hit: float) -> void:
	grounded_limb=p.on_floor
	actual_contact=p.contact
	var world: Transform3D=who._world()
	basis=world.basis.orthonormalized()
	track_motion=Vector3.ZERO
	if previous.is_finite() and previous.distance_to(world.origin)<.7 and dt>0.:
		track_motion=((world.origin-previous)*FLAT)*(.884*(1.-p.locked))
	if previous.distance_to(world.origin)>1.2 or dt>.17:
		history.clear()
		gait.clear()
		haft.clear()
		roll_history=[.0,.0]
		rays.clear()
		poles.clear()
		hips=Vector3.INF
		shoes=[Vector3.INF,Vector3.INF]
		velocity=Vector3.ZERO
	if handed!=Vector3.ZERO:
		# The guard takes the weapon from where it is seen.
		haft.seen=handed
		haft.last=handed
		haft.held=who._prop
		haft.travel=handed_slide
		handed=Vector3.ZERO
	gait.prepare(who,world,p,dt)
	var stepping:bool=gait.footfall(who,world,p)
	var bound:bool=gait.striding(who)
	if bound:gait.bound(who,world,p)
	var gathering:=gait.receive(who,world,p)
	if clip!=who._clip or take!=who._flow.count:
		take=who._flow.count
		locked_slot=shoes.duplicate()
		planted_ball=Vector3.INF
		# Incoming wrist targets start at the rendered wrist. A finished
		# punch may still have a palm or a knuckle as its last goal.
		for side:String in SIDE:
			var wrist:=side+" Hand"
			history[wrist]=who.limb(wrist)
		hips=who.limb("Pelvis")
		lifting_off=who.role=="player" and previous.is_finite() and hips.y-world.origin.y<.472 and not p.on_floor
		clip=who._clip
		phase=0.
	phase+=dt
	var match_pose:=maxf(phase_hit,p.locked*.87)
	# Rise out of a low sweep through the arm already on the ground.
	# Release the posted palm before chambering the following strike.
	var pace:=lerpf(18.,37.,smoothstep(.0,.15,phase))
	var whirl:float=who._flow.whirl
	pace=lerpf(pace,88.,whirl)
	haft.free=whirl
	if lifting_off:
		pace=lerpf(3.6,pace,smoothstep(.0,.126,phase))
	var blend:=lerpf(1.-exp(-dt*pace),1.,match_pose)
	var guide:=phase_hit if p.blade_goal!=Vector3.INF or p.form=="shaft" else .0
	var gripping:=haft.support(p,dt,guide)
	if dt==0.:blend=1.
	strength=match_pose
	commit=dt==0. and strength>.99
	# Driving legs and displaced hips must arrive ahead of the fist.
	var root_blend:=lerpf(blend,1.,maxf(p.tense*.604,phase_hit))
	var pelvis:=spin("base",p.pelvis,root_blend,dt)
	var chest:=spin("trunk",p.chest,root_blend,dt)
	var head:=spin("face",p.look,blend,dt)
	var point: Vector3=world*p.hip
	if hips!=Vector3.INF and dt>0.:
		var ground:Vector3=(world.origin-previous)*FLAT if previous.is_finite() else Vector3.ZERO
		var stride:float=smoothstep(.031,.146,ground.length())
		var lead:=hips+velocity*dt*.41
		lead+=((ground-velocity*dt*.41)*FLAT)*stride
		# During a crossing let the hips ride with the stepping foot.
		# An arbitrary limit on the carried offset pops the pelvis out
		# of an extended jab when the next shoulder starts to load.
		var travel:=.0
		if stepping:
			travel=smoothstep(.07,.539,who._flow.phase)*.887
		var carry:=maxf(blend,travel)
		point+=((lead-point)*(1.-carry)).limit_length(.445)
		velocity=velocity.lerp(((point-hips)/dt).limit_length(6.),1.-exp(-dt*26.))
	if dt>0.:
		hips=point
		previous=world.origin
	var local:=world.affine_inverse()*point
	if p.grounded and not p.moving:
		for i in 2:
			if p.raised[i]:continue
			var leg: String=SIDE[i]
			var socket: Vector3=pelvis*rest[leg+" Thigh"]
			var reach: float=rest[leg+" Calf"].length()+rest[leg+" Foot"].length()-.005
			local.y=minf(local.y,p.foot[i].y+reach-socket.y)
	rig.set_bone_pose_position(ids.Pelvis,local)
	rot("Pelvis",pelvis.get_rotation_quaternion())
	var trunk:=(pelvis.transposed()*chest).get_rotation_quaternion()
	for b in ["Spine","Spine1","Spine2"]:rot(b,Quaternion.IDENTITY.slerp(trunk,1./3.))
	var neck:=(chest.transposed()*head).get_rotation_quaternion()
	rot("Neck",Quaternion.IDENTITY.slerp(neck,.48))
	rot("Head",Quaternion.IDENTITY.slerp(neck,.52))
	local=body_shift(p,chest,local,phase_hit)
	if dt>0. or commit:hips=world*local
	clearance.measure(local,at("Neck"),at("Head")+head*Vector3(.0,.089,.037),chest)
	for i in 2:
		var s: String=SIDE[i]
		var sign_x:=1. if i else -1.
		var thigh:=s+" Thigh"
		var calf:=s+" Calf"
		var foot:=s+" Foot"
		if not p.moving:
			var sole: Vector3=world*p.foot[i]
			var prev: Vector3=Vector3.INF if (stepping and i==1) or bound or gathering and p.raised[i] else shoes[i]
			if shoes[i]!=Vector3.INF and p.raised[i] and dt>0. and phase_hit<.982 and (p.locked<.07 or gathering):
				# Release from the last planted position as the sole lifts
				# off. Preserve the snap of a fully extended kicking leg.
				var carried:Vector3=shoes[i]
				var catch:=smoothstep(.642,.885,gait.progress) if gathering else smoothstep(.22,.912,phase_hit)
				if whirl>.0 or p.form in ["axe_kick","flying","switch_knee","flying_side","tornado"] or bound or gathering:carried+=track_motion
				var distance:float=carried.distance_to(sole)
				var peak:float=dt*maxf(17.5*whirl,13.6 if bound else (14.25 if p.form=="axe_kick" else 9.5))
				if distance>peak:
					sole=carried.lerp(sole,lerpf(peak/distance,1.,catch))
			var pivot:bool=p.support==i and p.swivel>.001 and p.grounded and not p.raised[i] and not p.on_floor and p.locked<.01
			var heel:Basis=p.toe[i]
			if pivot:
				# Keep the metatarsals on the same spot, allowing the heel
				# to travel. Constraining the ankle here skids the toes in
				# a wide arc and opposes the knee as the hip opens.
				var ball:=Vector3(0.,-.091,.135)
				heel=spin(foot,p.toe[i],blend,dt)
				var across:=world.basis*heel*ball
				if not planted_ball.is_finite():
					planted_ball=world*(rig.get_bone_global_pose(ids[foot])*ball)
					if shoes[i].is_finite() and history.has(foot):
						planted_ball=shoes[i]+across
					if not planted_ball.is_finite() or planted_ball.distance_to(sole)>.49:
						planted_ball=sole+across
				var centre:=planted_ball-across
				centre.y=world.origin.y+.011*who._scale-across.y
				if ((centre-sole)*FLAT).length()>.391:
					planted_ball+=((sole-centre)*FLAT).limit_length(.124)
					centre.x=planted_ball.x-across.x
					centre.z=planted_ball.z-across.z
				sole=sole.lerp(centre,p.swivel)
				prev=Vector3.INF
			if not pivot and p.support==i and p.anchor>.77 and p.locked<.01 and dt>0.:
				var place:Vector3=locked_slot[i]
				if place!=Vector3.INF and (place-sole).length()<.124:
					sole.x=place.x
					sole.z=place.z
				else:locked_slot[i]=sole
			# Sampling the precise impact before rendering must not
			# teleport a planted shoe to a different authored footprint.
			if prev!=Vector3.INF and p.grounded and not p.raised[i] and commit and p.locked<.05:
				sole.x=prev.x
				sole.z=prev.z
			if prev!=Vector3.INF and p.grounded and not p.raised[i] and dt>0.:
				var drift:=((sole-prev)*FLAT).length()
				if drift<.067 and p.foot[i].y<.122 and prev.y-world.origin.y<.125:
					sole.x=prev.x
					sole.z=prev.z
				else:
					sole=prev.lerp(sole,lerpf(1.-exp(-dt*18.),.95,p.locked))
					sole.y+=.049*smoothstep(.084,.32,drift)
			if p.grounded and not p.raised[i]:
				sole.y=maxf(sole.y,world.origin.y+.098*who._scale)
			var goal:=world.affine_inverse()*sole
			if p.grounded and not p.raised[i] and (p.foot[i].y<=.123 or pivot):
				# Keep the shoe on the floor. If its old print is out of
				# reach, finish the step directly below the available leg arc.
				if not pivot:goal.y=lerpf(goal.y,p.foot[i].y,maxf(phase_hit,p.locked))
				var socket:=at(thigh)
				var limit: float=rest[calf].length()+rest[foot].length()-.003
				var extent:=sqrt(maxf(.0,limit*limit-pow(socket.y-goal.y,2.)))
				var delta:=((goal-socket)*FLAT).limit_length(extent)
				goal.x=socket.x+delta.x
				goal.z=socket.z+delta.z
			var shin:=chain(thigh,calf,foot,goal,p.knee[i],false,dt,p.leg_goal[i],Vector3.ZERO,p.knee_lock)
			if not p.raised[i] and p.grounded:
				var toe_axis:Vector3=rest[s+" Toe0"]
				var lowest:float=(p.toe[i]*toe_axis).y+at(foot).y
				if lowest<.003:p.toe[i]*=Basis(X,-clampf((.003-lowest)*6.71,0.,.63))
			if p.articulated[i]>.0:
				# Plantar flexion belongs to the tibia, independent of the
				# plane in which the knee happens to be bending.
				var joint:Basis=shin*Basis.from_euler(p.plantar[i])
				p.toe[i]=p.toe[i].slerp(joint,p.articulated[i])
			var shoe:=heel if pivot else spin(foot,p.toe[i],blend,dt)
			if p.articulated[i]>0. and at(foot).y<.247:
				# Roll the lifting / landing toes flat before the ankle
				# gets to the floor, including rapid combo transitions.
				var pad:=shoe*Vector3(0.,-.083,.156)
				var min_y:=.002-at(foot).y
				if pad.y<min_y:
					var h:=clampf(min_y/pad.length(),-.999,.999)
					var plane:=pad.slide(Y).normalized()
					if not plane.is_zero_approx():
						var raised:=Y*h+plane*sqrt(1.-h*h)
						shoe=Basis(Quaternion(pad.normalized(),raised))*shoe
						if dt>0. or commit:history[foot]=basis*shoe
			if grounded_limb:
				var vector:Vector3=shoe*rest[s+" Toe0"]
				var y:=clampf((.007-at(foot).y)/vector.length(),-.999,.999)
				if vector.normalized().y<y:
					var out:=vector.slide(Y).normalized()
					var safe:=y*Y+out*sqrt(1.-y*y)
					shoe=Basis(Quaternion(vector.normalized(),safe))*shoe
			rot(foot,(shin.transposed()*shoe).get_rotation_quaternion())
			rot(s+" Toe0",Quaternion.IDENTITY)
			var a:=rig.get_bone_pose_rotation(ids[thigh])
			var b:=rig.get_bone_pose_rotation(ids[calf])
			# Follow the knee without winding the coat around the thigh.
			# The front bunches at the belt, the back travels with the leg.
			var swing:=Quaternion(Vector3.DOWN,(a*Vector3.DOWN).normalized())
			var twist:=swing.inverse()*a
			var free:=1.-smoothstep(2.21,PI,Quaternion.IDENTITY.angle_to(twist))
			var bend:=swing.get_angle()/PI
			# A split work jacket has more room over the thigh than a long robe.
			# Lift the back hem with the leg instead of stretching the thigh.
			var split:bool=who._v25_body!=null and who.outfit=="townsman"
			var lift:=smoothstep(.645,1.777,bend*PI) if split else .0
			var ease:=1.-(.139 if split else .316)*bend*bend
			for row in [["F",.826],["B",1.]]:
				var reach:=lerpf(row[1],.848 if row[0]=="F" else 1.082,lift)*ease
				var panel:=Quaternion.IDENTITY.slerp(swing,reach)
				panel*=Quaternion.IDENTITY.slerp(twist,lerpf(.557,.491,lift)*free*reach)
				rot("Skirt "+s+row[0],panel.normalized())
				rot("Hem "+s+row[0],Quaternion.IDENTITY.slerp(b,row[1]*.76))
		if dt>0. or commit:shoes[i]=world*at(foot)
		var wrist:=s+" Hand"
		if i==1 and p.foregrip:
			# Reach the shaft that the rear hand actually holds. Slide
			# the front hand along it if the elbow runs out of room.
			var grip:Transform3D=who._hand("R")
			var line:Vector3=mounts[0]
			var offset:=at("L UpperArm")-grip.origin
			var perp:=offset.slide(line)
			var span:=sqrt(maxf(.001,.549*.549-perp.length_squared()))
			var slide:=clampf(line.dot(offset)+span,.265,.586)
			var pad:Vector3=grip.origin+line*slide
			p.hand[1]=pad
			p.grip_dir[1]=line
		var brace:bool=p.foregrip and i==1
		var carry:=lerpf(blend,1.,gripping) if brace else blend
		if p.releasing==i and dt>0.:
			carry=lerpf(1.-exp(-dt*20.),1.,phase_hit)
		if p.form=="spin" and i==0 and who._prop in ["sword","spear"]:
			carry=maxf(carry,1.-exp(-dt*55.))
		var goal:=change(wrist,p.hand[i],carry,world,dt)
		var upper:=s+" UpperArm"
		var fore:=s+" Forearm"
		var reserved:float=p.locked
		if i==p.attacking:reserved=maxf(reserved,p.contact)
		if p.foregrip or grounded_limb:reserved=1.
		goal=clearance.wrist(goal,sign_x,1.-reserved)
		var fist:bool=p.knuckle[i]!=Vector3.INF
		var push:bool=p.striking_palm[i]!=Vector3.INF
		var pull:=float(p.reach[i])
		collar(s,chest,goal,pull,p.locked)
		var extra:=.084*gripping if brace else .0
		var impact:float=p.contact
		if fist:
			extra=rest[s+" Finger2"].length()*impact
			goal=goal.lerp(p.knuckle[i]+p.carry[i],impact)
		if push:
			goal=goal.lerp(p.striking_palm[i]+Vector3(sign_x*.006,-.065,-.036)+p.carry[i],impact)
		# A stepping fighter must carry the chamber in front of the
		# shoulder socket. Going behind it lets a straight punch fold
		# across the ribs and flips the elbow on the final extension.
		if (fist or push) and p.form not in ["backfist","folding_arm","hook","short_hook","turn_left","turn_right"]:
			var socket:=at(upper)
			var reach:=goal-socket
			var outside:=1.-smoothstep(.36,.95,impact)
			var gap:=float(.142 if push else .121)
			if lifting_off:gap*=smoothstep(.019,.119,phase)
			reach.z=maxf(reach.z,gap*outside)
			var amount:=maxf(.0,.223-reach.length())
			goal=socket+reach+Vector3(sign_x*.133,.0,.99)*amount*outside
		var lower:=chain(upper,fore,wrist,goal,p.elbow[i],true,dt,p.arm_goal[i],p.wrist_axis[i],p.wrist_strength[i],extra)
		goal_error[i]=absf(goal.distance_to(at(wrist))-extra)
		var adjust:=Basis(Z,sign_x*.11)*Basis(X,.084)
		var dir: Vector3=p.palm[i]
		if dir.length_squared()>.01:
			var normal:=lower*(X*-sign_x)
			var swing:=Quaternion(normal,dir.normalized())
			var amount_palm:=minf(1.,1.28/maxf(.001,swing.get_angle()))*minf(1.,dir.length())
			adjust=lower.transposed()*Basis(Quaternion.IDENTITY.slerp(swing,amount_palm))*lower
		adjust*=Basis(Y,p.glove[i]*sign_x)
		if fist:
			var straight:=Basis(rest[wrist].normalized(),-p.glove[i]*sign_x)
			adjust=adjust.slerp(straight,impact)
		elif push:
			var fit:Basis=who.Stock.facts.hands[s].own
			# Finger direction upwards, heel through the opponent.
			var out:=Vector3(-sign_x*.16,.08,.982).normalized()
			var side:Vector3=-sign_x*out
			var fingers:=Y.slide(side).normalized()
			var flat:=Basis(side,fingers.cross(side),fingers)
			adjust=adjust.slerp(lower.transposed()*flat*fit.transposed(),impact)
		var blade:Vector3=p.grip_dir[i]
		mounts[i]=Vector3.ZERO
		var palm:Basis=who.Stock.facts.hands[s].own
		if blade.length_squared()>.001:
			var line:=blade.normalized()
			if i==p.attacking and p.blade_goal!=Vector3.INF:
				var grip:Vector3=who.Stock.facts.hands[s].palm
				var centre:=at(wrist)+Joint.hold(lower,palm,line)*grip
				# The edge of a cut grazes the side of the jaw. For a
				# thrust the point follows the axis into the jacket.
				var toward:=edge_line(centre,p.blade_goal,p.slice)
				line=line.lerp(toward,phase_hit*phase_hit).normalized()
			if i==0 and who._prop in ["sword","spear"] and p.form!="twin":
				var centre:Vector3=at(wrist)+Joint.hold(lower,palm,line)*who.Stock.facts.hands[s].palm
				line=haft.solve(who,p,world,centre,line,dt,phase_hit if (p.blade_goal!=Vector3.INF and p.attacking==0) or p.form=="shaft" else .0)
			adjust=lower.transposed()*Joint.hold(lower,palm,line,brace)
			mounts[i]=line
		var wanted:=lower*adjust
		var aim:Vector3=p.fingers[i]
		if aim.length_squared()>.0001 and blade==Vector3.ZERO:
			# Keep the pinch on the outside of the cloth as the elbow
			# folds back. The fingers point along the fold of the sleeve.
			var out:=aim.normalized()
			var side:Vector3=(-sign_x*dir).slide(out).normalized()
			if side.length_squared()>.01:
				var close:=Basis(side,out.cross(side),out)*palm.transposed()
				wanted=wanted.slerp(close,minf(1.,aim.length()))
		var desired:=spin(wrist+" attitude",wanted,1. if brace else maxf(.36,blend),dt)
		var limit:=1.133 if push else (.666 if dir.length_squared()>.01 else .544)
		if grounded_limb and at(wrist).y<.24:
			var open:=1.-smoothstep(.118,.24,at(wrist).y)
			var ahead:=(lower*palm).z.slide(Y).normalized()
			if ahead.length_squared()<.01:ahead=Z
			if p.post[i]!=Vector3.ZERO:ahead=p.post[i].slide(Y).normalized()
			var beside:=sign_x*Y
			var flat:=Basis(beside,ahead.cross(beside),ahead)
			desired=desired.slerp(flat*palm.transposed(),open)
			limit=lerpf(limit,1.362,open)
			p.fist[i]*=1.-open
		var palm_angle:=Joint.wrist(lower,palm,desired,limit)
		# Share pronation between forearm and hand. Twisting on the
		# wrist-to-elbow axis leaves every joint position unchanged.
		var axis:Vector3=rest[wrist].normalized()
		var local_delta:=lower.transposed()*palm_angle
		var pronation:=palm.y.signed_angle_to((local_delta*palm.y).slide(axis),axis)
		var roll:=clampf(pronation*.618,-1.08,1.08)
		# The projected thumb can cross the wrap at +/- PI. Never
		# let that flip the forearm inside its sleeve on one tick.
		var last:float=roll_history[i]
		roll=move_toward(last,roll,dt*(16.4+20.*whirl))
		if dt>0.:roll_history[i]=roll
		var share:=Basis(axis,roll)
		rot(fore,rig.get_bone_pose_rotation(ids[fore])*share.get_rotation_quaternion())
		rot(wrist,(share.transposed()*local_delta).get_rotation_quaternion())
		if mounts[i]!=Vector3.ZERO and (who._prop in ["sword","spear"] or who._blade):
			var centre:Vector3=who._hand(s).origin
			var pole:bool=who._prop=="spear" and i==0
			var edge:bool=i==p.attacking and p.blade_goal!=Vector3.INF
			var keep:float=phase_hit*phase_hit if edge else .0
			if edge and p.slice!=.0 and keep>.534:
				var toward:=edge_line(centre,p.blade_goal,p.slice)
				mounts[i]=mounts[i].lerp(toward,smoothstep(.534,1.,keep)).normalized()
			if i==0 and who._prop in ["sword","spear"]:
				mounts[0]=haft.clear_body(self,centre,mounts[0],pole,haft.spare,keep)
				mounts[0]=haft.arc(world,mounts[0],dt,pole,guide if pole else keep)
			elif i==1 and p.form=="twin":
				mounts[1]=-haft.clear_body(self,centre,-mounts[1],false,.0,.0)
		curl(s,p.fist[i],blade!=Vector3.ZERO,minf(1.,aim.length()))
		var hang:=Quaternion.IDENTITY.slerp(lower.get_rotation_quaternion().inverse(),.468)
		rot("Sleeve "+s,hang)
		rot("Cuff "+s,Quaternion.IDENTITY.slerp(hang,.52))
	if p.foregrip:
		var rear:Transform3D=who._hand("R")
		var front:Transform3D=who._hand("L")
		var axis:Vector3=(front.origin-rear.origin).normalized()
		if axis.dot(mounts[0])>.38:
			# A reaction may have an equally sharp accent. Only a real
			# attack needs the edge or point to overrule the front hand.
			var steer:=gripping*gripping*(1.-guide*guide)
			var aimed:Vector3=mounts[0].lerp(axis,steer).normalized()
			mounts[0]=haft.arc(world,aimed,dt,true,guide)
			mounts[1]=mounts[0]
		# The grip slides down the shaft on the thrust. Respect both
		# the actual 1.422 m forward half of the mesh and its butt.
		var thrust:=.35
		if p.blade_goal!=Vector3.INF:
			thrust=clampf(rear.origin.distance_to(p.blade_goal)-1.422-.163,lerpf(.19,-.36,whirl),.714)
		slide_along=lerpf(haft.spare,thrust,phase_hit)
	else:slide_along=haft.spare
	if who._prop=="spear" and mounts[0]!=Vector3.ZERO:
		var palm_pos:Vector3=who._hand("R").origin
		if not p.foregrip:
			mounts[0]=haft.outside(self,who,world,palm_pos,mounts[0],slide_along,dt)
		# The turn into a spear counter can bring the other chest
		# into the path of the old shaft before the grip has caught up.
		# Verify the final two-hand axis against both ends of the wood.
		var pair=who._flow.pair
		if pair and pair.staff and pair.other==who and is_instance_valid(pair.lead):
			var sternum:Vector3=world.affine_inverse()*pair.lead.limb("Spine2")
			mounts[0]=haft.tangent(mounts[0],sternum-palm_pos,.158,slide_along-1.18,slide_along+1.422)
			if p.foregrip:mounts[1]=mounts[0]
		var height:float=palm_pos.y
		var floor_pitch:=clampf((.036-height)/(1.422+slide_along),-1.,.0)
		if mounts[0].y<floor_pitch:
			var flat:Vector3=mounts[0].slide(Y).normalized()
			if flat.length_squared()<.1:flat=Vector3.LEFT
			mounts[0]=flat*sqrt(1.-floor_pitch*floor_pitch)+Y*floor_pitch
		var pitch:float=mounts[0].y
		# The shaft extends 1.18 m behind the mesh origin. Keep the
		# butt above the paving when the wrist lowers during a fall.
		if pitch>.09:
			var minimum:=clampf(1.18-(height-.043)/pitch,-.5*whirl,1.123)
			slide_along=maxf(slide_along,minimum)
	elif who._prop=="sword" and mounts[0]!=Vector3.ZERO and p.form=="spin":
		mounts[0]=haft.outside(self,who,world,who._hand("R").origin,mounts[0],.0,dt)
	if dt>0. or commit:
		if who._prop in ["sword","spear"] and mounts[0]!=Vector3.ZERO:
			haft.seen=(world.basis*mounts[0]).normalized()
			haft.last=haft.seen
			haft.travel=slide_along if who._prop=="spear" else .35
		else:haft.seen=Vector3.ZERO
		gait.record(shoes)
