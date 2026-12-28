extends RefCounted
## World-space heel and toe placement. At walking speed the rear leg
## unloads only after the other shoe has acquired a patch of floor.
const X:=Vector3.RIGHT
const FLAT:=Vector3(1,0,1)
const Y:=Vector3.UP
var previous:=Vector3.INF
var at:=[Vector3.INF,Vector3.INF]
var start:=Vector3.ZERO
var finish:=Vector3.ZERO
var swing:=-1
var last:=0
var elapsed:=0.
var period:=.15
var speed:=Vector3.ZERO
var walk:=0.
var twist:=0.
var last_basis:=Basis.IDENTITY
var cover:=0.
var landing:=0.
var front_take:=-1
var from_print:=Vector3.ZERO
var to_print:=Vector3.ZERO
var land_at:=.0
var lift:=.0
var stride_take:=-1
var catch_take:=-1
var catch_origin:=Vector3.ZERO
var progress:=0.
var distance:=0.
var prints:=[Vector3.ZERO,Vector3.ZERO]
var crossing:=false
var pivoting:=false
var direction:=Vector3.BACK
var right:=Vector3.LEFT
var destination:=Vector3.ZERO

# A step into range starts at the previous print, not the new facing.
# Let the front foot pass the body and catch the weight at a point in
# the world. The collision capsule stays in charge of where we can go.
func approach(who,other:Vector3,spacing:float) -> void:
	var m=who._flow
	progress=0.
	var to:Vector3=(other-who.global_position)*FLAT
	var travel:=to.length()-spacing
	if to.length()<.11:return
	distance=travel
	if m.pair:
		if m.pair.lead==who and m.accent and not m.pair.continuing and (absf(m.turn)>.612 or travel>.478):
			catch_take=m.count
			catch_origin=who.global_position
			for i in 2:prints[i]=who.limb("L Foot" if i else "R Foot")
		return
	crossing=travel>.932 or m.form in m.Book.LEAP
	pivoting=absf(m.turn)>1.081
	if crossing or pivoting:
		stride_take=m.count
		direction=to.normalized()
		right=direction.cross(Y)
		destination=other-direction*spacing
		for i in 2:prints[i]=who.limb("L Foot" if i else "R Foot")
		return
	if travel<-.392 or m.form in ["spin","twin","knee","catch_knee","sweep_low","axe_kick"]:return
	if absf(travel)<.086 and absf(m.turn)<.39:return
	from_print=who.limb("L Foot")
	if from_print.y-who.global_position.y>.316:return
	var front:=to.normalized()
	var left:=Y.cross(front)
	var kick:bool=m.form in m.Book.LEG
	var ahead:=.184 if kick else (.386 if m.form in ["drive","chase","long_palm"] else .343)
	var span:float=who._scale*who._me.wide
	to_print=who.global_position+front*travel+(left*.146+front*ahead)*span+Y*.102*who._scale
	var length:=((to_print-from_print)*FLAT).length()
	if length<.087 or length>1.158:return
	front_take=m.count
	land_at=.519 if kick else (.839 if travel>.675 else .756)
	lift=clampf(.064+.123*length,.069,.164)

func footfall(who,world:Transform3D,p) -> bool:
	var m=who._flow
	if m.count!=front_take or m.form=="" or m.phase>1.58 or m.pair:return false
	var u:float=m.phase
	var t:=clampf(u/land_at,.0,1.)
	var roll:=sin(PI*t)
	var s:=smoothstep(.0,1.,t)
	var where:=from_print.lerp(to_print,s)
	where.y=lerpf(from_print.y,world.origin.y+.102*who._scale,s)
	where.y+=lift*roll
	var point:=world.affine_inverse()*where
	if ((point-p.hip)*FLAT).length()>.678:
		# An obstacle may have stopped the actual approach.
		front_take=-1
		return false
	p.foot[1]=point
	p.toe[1]*=Basis(X,.356*roll*(1.-1.73*t))
	p.raised[1]=t<.98
	p.anchor=0.
	p.hip.y-=.028*roll
	return true

# A counter cancels an attack immediately. When the previous move
# left a leg in the air or the kick is behind us, turn through a short
# gathering step before putting the heel down in the new stance.
func receive(who,world:Transform3D,p) -> bool:
	var m=who._flow
	if m.count!=catch_take or not m.pair or m.pair.hit or progress>=.895:return false
	var t:=progress
	var inv:=world.affine_inverse()
	var angle:float=m.turn
	var turn:=smoothstep(.0,.781,t)
	var sprint:=smoothstep(.261,1.21,distance)
	var first:=1 if angle>0. else 0
	for i in 2:
		if p.raised[i] and p.foot[i].y>.334 and m.form in ["catch_knee","knee"]:continue
		var moving:=i==first
		var lift:=smoothstep(.0 if moving else .106,.719 if moving else .893,t)
		var arc:=sin(PI*lift)
		var start:Vector3=prints[i]-catch_origin
		var folded:Vector3=(start*FLAT).limit_length(.192)
		var path:Vector3=(start*FLAT).lerp(folded,smoothstep(.0,.304,t)).rotated(Y,angle*turn)
		var old:Vector3=prints[i]-world.origin
		path=path.lerp((old*FLAT).limit_length(.422),(1.-smoothstep(.0,.199,t))*(.43 if moving else .91))
		var f:Vector3=inv*(world.origin+path)
		f.y=lerpf(start.y/maxf(who._scale,.01),.103,smoothstep(.0,.416,t))
		f=f.lerp(p.foot[i],smoothstep(.186 if moving else .234,.727 if moving else .886,t))
		f.y+=arc*(.081+.087*sprint)
		p.foot[i]=f
		p.toe[i]*=Basis(X,arc*(.483 if i==0 else -.248))
		p.raised[i]=arc>.061 or f.y>.147
	p.anchor=.0
	return true

func striding(who) -> bool:
	var m=who._flow
	return m.count==stride_take and m.form!="" and m.phase<1.524 and m.pair==null

# Vault the space with a push, passing knee and a catch step. Lock the
# planted shoe in world space as the torso finishes turning. Always test
# the true distance left. A wall can shorten any part of this stride.
func bound(who,world:Transform3D,p) -> void:
	var m=who._flow
	var fly:bool=m.form in m.Book.LEAP
	var kick:bool=m.form in m.Book.LEG
	var u:float=m.phase
	var t:=progress if u<=1. else u
	var inv:=world.affine_inverse()
	var turn:float=clampf(m.turn*.49,-1.,1.)
	var take:=sin(PI*smoothstep(.017,.43,t))
	var airborne:=sin(PI*smoothstep(.093,.824,t))
	var arc:=sin(PI*smoothstep(.06,.726,t))
	var scale:float=who._scale*who._me.wide
	var y:float=world.origin.y+.102*who._scale
	var step:=.171 if kick else .367
	var front:=destination+direction*(step*scale)-right*.146*scale
	front.y=y
	var strength:=.0 if not crossing else clampf((distance-.598)/1.78,.12,1.)
	var knee:=smoothstep(.074,.555,t)
	var twist:=sin(PI*smoothstep(.0,.817,t))
	var lead:=smoothstep(.0,.734,t)
	if pivoting:
		# The gaze leads the rib cage. The rear knee unloads while the
		# planted shoe pivots instead of twisting the ankle in place.
		p.look=Basis(Y,turn*.624*twist)*p.look
		p.chest=Basis(Y,turn*.166*twist)*p.chest
		p.hip.y-=.051*twist
	if crossing:
		p.hip.y-=.052*take
		if not fly:
			p.hip.y+=.084*airborne*strength
			p.chest=Basis(X,.126*arc)*p.chest
		p.hip.x+=.035*arc
	# Let the rear foot push first, then tuck back as the knee drives.
	var lead_foot:=0 if m.form=="tornado" else 1
	if pivoting and not crossing and not kick and turn<.0:
		lead_foot=0
	for i in 2:
		var front_leg:bool=i==lead_foot
		var side:=.173 if i==1 else -.192
		var loaded:Vector3=inv*prints[i]
		var offset:Vector3=loaded-p.hip
		if (offset*FLAT).length()>.406:
			var clamp_to:Vector3=p.hip+(offset*FLAT).limit_length(.406)
			loaded.x=clamp_to.x
			loaded.z=clamp_to.z
		loaded.y=lerpf(loaded.y,.102,smoothstep(.0,.212,t))
		var f:Vector3=p.foot[i]
		if fly:
			if m.form in ["flying_side","tornado"]:
				# Unlike a switch knee the two finishes carry the lead knee
				# past the launching ankle. Keep the drive foot low until
				# takeoff and let the authored fold take over in the air.
				var plant:=.407 if m.form=="tornado" else .317
				var near:=smoothstep(.372,.96,distance)
				var send:=smoothstep(.125 if front_leg else plant-.067,plant+.181,u)
				var trail:=Vector3(side,.102,-.243)
				if front_leg: trail=Vector3(side,.102+.273*knee,-.072)
				trail.y+=.073*near*arc
				var passing:=smoothstep(.036 if front_leg else .153,.436,t)*near
				p.foot[i]=loaded.lerp(trail,passing).lerp(f,send)
				p.raised[i]=p.raised[i] or (near>.35 and t>(.077 if front_leg else .22) and u<plant)
				continue
			# The launching ankle trails well behind. The other knee
			# lifts first and opens from the chamber into the kick.
			var aim:=Vector3(side,.102+(knee*.331 if front_leg else .055*arc),lerpf(.13,-.086,knee) if front_leg else -.29)
			var pass_at:=smoothstep(.02 if front_leg else .113,.387,t)
			var through:=smoothstep(.206,.552,u)
			var base:=loaded.lerp(aim,pass_at).lerp(f,through)
			base.y+=.109*arc*(1.-through)
			p.foot[i]=base
			p.raised[i]=p.raised[i] or (t>.037 if front_leg else t>.152) and u<1.418
			if u<.48:p.toe[i]*=Basis(X,(-.269 if front_leg else .762)*arc)
			continue
		if kick and not front_leg:
			# Do not pull a raised kicking leg back to the floor.
			var lock:=1.-smoothstep(.026,.272,u)
			p.foot[i]=f.lerp(loaded,lock)
			continue
		var height:=.155 if crossing else .117
		var change:=lead if front_leg else smoothstep(.173,.931,t)
		if front_leg and crossing and not kick:
			# Keep the leading heel clear until the print is within
			# a leg's reach. Sliding a low ankle reads as skating.
			var span:=clampf(distance*.034,.025,.115)
			change=smoothstep(.0,.769+span,t)
		var heel:Vector3=inv*front if i==1 else Vector3(-.168,.102,-.205)
		var lift_leg:=sin(PI*change)
		var middle:Vector3=Vector3(side+.093*turn*(1. if i==0 else -1.),.102,.186 if front_leg else -.31)
		if pivoting:middle.x+=signf(side)*.086
		if (heel*FLAT).length()>.613:
			var reach:Vector3=(heel*FLAT).limit_length(.613)
			heel.x=reach.x
			heel.z=reach.z
		var catch:=smoothstep(.382 if front_leg else .503,.805 if front_leg else .935,t)
		var foot:=loaded.lerp(middle,smoothstep(.0,.308,change)).lerp(heel,catch)
		foot.y+=lift_leg*height*(.748+strength*.48)
		if not front_leg:foot.y+=.044*lift_leg
		p.raised[i]=lift_leg>.102
		p.foot[i]=foot.lerp(f,smoothstep(1.151,1.514,t))
		p.toe[i]*=Basis(X,lift_leg*(-.248 if front_leg else .716))
		p.knee[i]=p.knee[i].lerp(Vector3(side*1.48,.127,1.),lift_leg*.56)
	p.anchor=0.
	p.moving=false

func clear() -> void:
	previous=Vector3.INF
	at=[Vector3.INF,Vector3.INF]
	swing=-1
	speed=Vector3.ZERO
	elapsed=0.
	cover=0.
	twist=0.
	landing=0.

func prepare(who,world:Transform3D,p,dt:float) -> void:
	var here:=world.origin
	var basis:=world.basis.orthonormalized()
	if previous==Vector3.INF or previous.distance_to(here)>1.2:
		clear()
		previous=here
		last_basis=basis
		for i in 2:at[i]=world*p.foot[i]
	if dt<=0.:return
	var delta:=(here-previous)*FLAT
	var next_v:Vector3=delta/dt
	speed=speed.lerp(next_v.limit_length(11.),1.-exp(-dt*21.))
	var turn:=last_basis.z.signed_angle_to(basis.z,Y)
	twist=lerpf(twist,clampf(turn/dt,-9.,9.),1.-exp(-dt*20.))
	var pace:=speed.length()
	walk+=delta.length()
	last_basis=basis
	previous=here
	if striding(who) or p.locked>.035 or p.flight>.01:
		swing=-1
		return
	var local:=world.affine_inverse()
	var advance:Vector3=local.basis*speed
	# Long crossings have a separate drive and catch step. The ordinary
	# planted kick, paired throw and take-off own their own legs.
	var lunge:bool=p.attacking>=0 and not p.raised[p.attacking] and p.contact<.76 and who._flow.travel>.48
	var move:bool=(p.moving or (p.form=="" and (pace>.21 or absf(twist)>1.27))) or lunge
	var weave:bool=p.form in ["slip_left","slip_right","dodge"]
	var stride:bool=move or weave
	if not stride and (p.form!="" or swing<0):
		swing=-1
		return
	if lunge:
		var fraction:float=who._flow.phase
		var pump:=sin(PI*smoothstep(.04,.79,fraction))
		var side:=1. if advance.x>=0. else -1.
		p.hip.y-=.057*pump
		p.chest*=Basis(X,.15*pump)
		p.foot[0].z-=.108*pump
		p.foot[1].x+=side*.058*pump
	var targets:=[Vector3.ZERO,Vector3.ZERO]
	var biggest:=.0
	var candidate:=-1
	for i in 2:
		var wanted:Vector3=world*p.foot[i]
		wanted.y=here.y+.102*who._scale
		var diff:Vector3=(wanted-at[i])*FLAT
		var turn_side:=float(i==int(twist<0.))*.018*minf(1.,absf(twist))
		var score:=diff.length()+turn_side-(.071 if i==last else 0.)
		if score>biggest:
			biggest=score
			candidate=i
		targets[i]=wanted
	if swing<0 and candidate!=-1 and biggest>(.113 if pace<.5 else .083):
		swing=candidate
		if pace>.5 and biggest<.26 and swing==last:swing=1-last
		start=at[swing]
		period=clampf(.205-.032*pace-.006*absf(twist),.087,.211)
		elapsed=0.
		finish=targets[swing]+(speed*period*.81).limit_length(.505)
	if swing>=0:
		elapsed+=dt
		var r:=minf(1.,elapsed/period)
		var aim: Vector3=targets[swing]+(speed*period*(1.025-r*.71)).limit_length(.518)
		finish=finish.lerp(aim,(1.-smoothstep(.31,.85,r))*(1.-exp(-dt*26.)))
		at[swing]=start.lerp(finish,smoothstep(0.,1.,r))
		var arc:=sin(PI*r)
		at[swing].y+=arc*clampf(.058+.018*pace,.055,.176)
		p.toe[swing]*=Basis(X,.397*arc*(1.-1.68*r))
		p.raised[swing]=r<.965
		p.support=1-swing
		p.hip.y+=.021*arc
		p.hip.x+=(-.038 if swing==1 else .038)*arc
		if r>=1.:
			last=swing
			swing=-1
	for i in 2:
		var point: Vector3=local*at[i]
		var maximum:=.381 if weave else .454
		var centred:Vector3=(point-p.hip)*FLAT
		if centred.length()>maximum:
			var aim:Vector3=p.hip+centred.limit_length(maximum)
			point.x=aim.x
			point.z=aim.z
			if pace>3.2 and i!=swing:point.y+=.046
		if i!=swing:point.y=.102
		p.foot[i]=p.foot[i].lerp(point,1.-p.contact)
	p.moving=false

func record(shoes:Array) -> void:
	for i in 2:
		if i!=swing and shoes[i]!=Vector3.INF:at[i]=shoes[i]
