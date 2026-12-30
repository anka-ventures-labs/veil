extends RefCounted
## A cinematographer for the existing collision boom. Evaluate an arc of
## views from the current side of the action. Prefer a stable two-shot
## with space between chests, then avoid bystanders in the foreground.
const FLAT:=Vector3(1,0,1)
var turn:=0.
var aim:=0.
var address:=0.
var opening:=0.
var clear:=.0
var horizon:=.0
var focus:=.0
var angle:=.0
var floor_time:=.0
var current:Node3D
var silhouette:=Vector3.ZERO
var last_line:=Vector3.ZERO
var crane:=.0
var obstruction:=.0
var screen:=.0
var leading:=false
var air:=.0
var incline:=.0
# Stand back for a turning weapon. Held through the landing.
var wide:=.0
var hold:=.0

func reset() -> void:
	turn=0.
	air=.0
	aim=0.
	address=0.
	opening=.0
	clear=.0
	horizon=.0
	focus=.0
	floor_time=.0
	crane=.0
	silhouette=Vector3.ZERO
	last_line=Vector3.ZERO
	obstruction=.0
	screen=.0
	incline=.0
	wide=.0
	hold=.0
	current=null

func score(yaw:float,radial:Vector3,extras:Array[Vector3],landing:Vector3) -> float:
	var back:=Vector3(sin(yaw),.0,cos(yaw))
	var side:=Vector3(back.z,.0,-back.x)
	var line:=radial.normalized()
	var visible:=absf(side.dot(line))
	var cost:=(11.8 if leading else 7.68)*pow(maxf((.919 if leading else .8)-visible,0.),2.)
	if silhouette!=Vector3.ZERO:
		# Read the entry, the rotation and the breakfall from one
		# position. At full lift, shoulder separation takes priority.
		cost=5.6*pow(maxf(.57-visible,.0),2.)
		cost+=8.1*pow(maxf(.841-absf(side.dot(silhouette)),.0),2.)
	# A person in front projects larger. Test the ray to both shoulders.
	var eye:=radial.limit_length(2.6)*.402+back*3.39+side*.08
	for extra in extras:
		# Prefer a clear strip between heads in the background as
		# well. A tangent behind the pair is cheaper than an obstruction.
		var depth:=extra.dot(back)
		if depth<minf(0.,radial.dot(back)):
			var near:=absf(side.dot(extra))
			var far:=absf(side.dot(extra-radial))
			cost+=maxf(0.,1.-minf(near,far)/.52)*.103
			continue
		var to_lead:=Geometry3D.get_closest_point_to_segment(extra,eye,Vector3.ZERO)
		var to_other:=Geometry3D.get_closest_point_to_segment(extra,eye,radial)
		var d:=minf(extra.distance_to(to_lead),extra.distance_to(to_other))
		# Leave room for both raised hands and the line of contact.
		var central:=Geometry3D.get_closest_point_to_segment(extra,eye,radial*.5)
		d=minf(d,extra.distance_to(central))
		cost+=1.924*(1.-smoothstep(.124,.817,d))
	if landing.length_squared()>.1:
		cost+=1.46*pow(maxf(.857-absf(side.dot(landing.normalized())),0.),2.)
	return cost

# Predict a crossing before a shoulder hides the blow. Work with the
# actual camera and subject positions, including a boom shortened by a wall.
func crossing(view,p,who,line:Vector3) -> float:
	var eye:Vector3=(view.global_position-p.global_position)*FLAT
	var back:=eye.normalized()
	var result:=.0
	for g in view.game.around(p.global_position,5.35):
		if not is_instance_valid(g) or g==who or not g.up():continue
		var here:Vector3=(g.global_position-p.global_position)*FLAT
		var soon:Vector3=here+(g.velocity*FLAT).limit_length(4.5)*.196
		for mark:Vector3 in [Vector3.ZERO,line*.51,line]:
			var sight:Vector3=eye-mark
			if sight.length_squared()<.5:continue
			var axis:=sight.normalized()
			for extra:Vector3 in [here,soon]:
				var along:float=(extra-mark).dot(axis)
				if along<.21 or (extra-eye).dot(back)>.651:continue
				var gap:float=(extra-mark).slide(axis).length()
				var risk:float=(1.-smoothstep(.282,.967,gap))*smoothstep(.21,.796,along)
				result=maxf(result,risk)
	return result

func choose(game,p,who,line:Vector3,landing:Vector3) -> float:
	var extras:Array[Vector3]=[]
	for g in game.around(p.global_position,4.86):
		if g==who or not g.up():continue
		var off:Vector3=(g.global_position-p.global_position)*FLAT
		if off.length()>.645:extras.append(off+(g.velocity*FLAT).limit_length(4.1)*.141)
	# The camera cannot swing all the way to its ideal angle in a
	# jab. Prefer the side that opens the picture *before* contact.
	var left:=Vector3(cos(p.yaw),.0,-sin(p.yaw))
	var facing:=line.normalized()
	var gap:=left.dot(facing)
	var eye:=line.limit_length(2.6)*.401+Vector3(sin(p.yaw),.0,cos(p.yaw))*3.39+left*.08
	obstruction=.0
	for extra in extras:
		var d:=minf(extra.distance_to(Geometry3D.get_closest_point_to_segment(extra,eye,Vector3.ZERO)),extra.distance_to(Geometry3D.get_closest_point_to_segment(extra,eye,line)))
		obstruction=maxf(obstruction,1.-smoothstep(.233,.814,d))
	var centre:Vector3=p.global_position+Vector3.UP+line.limit_length(2.7)*.411
	var best:=INF
	var answer:float=p.yaw
	for j in [0,-1,1,-2,2,-3,3,-4,4,-5,5,-6,6,-7,7]:
		var delta:=.172*float(j)
		var yaw:float=p.yaw+delta
		var cost:=score(yaw,line,extras,landing)+absf(delta)*.247+delta*delta*.544
		var soon:float=p.yaw+clampf(delta,-.256,.256)
		var soon_gap:=Vector3(cos(soon),.0,-sin(soon)).dot(facing)
		var coverage:=maxf(.504-absf(soon_gap),.0)
		cost+=coverage*coverage*3.57
		if absf(gap)>.151 and gap*soon_gap<.0:cost+=.47
		if delta*turn<0.:cost+=.149*minf(1.,absf(turn))
		if current==who:cost+=.214*absf(angle_difference(aim,yaw))
		if cost>=best:continue
		# Test likely eye positions as well as bodies. A composition
		# that forces the boom against a shop front loses both faces.
		var leg:=Basis.from_euler(Vector3(clampf(p.pitch,-.48,-.189),yaw,.0)).z
		if not game.clear(centre,centre+leg*3.91):
			cost+=.92 if game.clear(centre,centre+leg*2.78) else 3.19
		if cost<best:
			answer=yaw
			best=cost
	return answer

func frame(view,p,foe:Node3D,pending:Node3D,landing:Vector3,dt:float) -> void:
	var active:bool=is_instance_valid(foe)
	var fight:Node=view.game.fight
	var manual:bool=view._left_alone<.79 or (p.wish.length()>.51 and not fight.locked)
	var real_dt:=1./Engine.physics_ticks_per_second if dt>0. else .0
	var pace:=minf(dt*1.687,real_dt)
	# Hold onto a falling partner until the shoulder reaches the floor.
	var floor_focus:bool=not fight._falls.is_empty()
	# Frame the full arc of the kick. A new threat or the player's
	# hand takes precedence over the finishing camera.
	var vault:bool=fight._finisher and fight.form in fight.Book.LEAP and not manual and not pending
	var rising:=smoothstep(.086,.618,p.person._flow.phase) if vault else .0
	air=lerpf(air,rising,1.-exp(-real_dt*(15.6 if rising>air else 4.86)))
	var armed:bool=fight.Book.is_armed(fight.form) and (fight._finisher or fight._swung<.4) and not manual and not pending
	hold=.24 if armed else maxf(.0,hold-real_dt)
	wide=lerpf(wide,1. if hold>.0 else .0,1.-exp(-real_dt*(9.2 if hold>.0 else 3.4)))
	floor_time=move_toward(floor_time,1. if floor_focus else .0,pace*5.9)
	var pair:bool=fight.striking() or fight.clinched() or fight._swung<.322 or floor_focus
	silhouette=Vector3.ZERO
	var grip=p.person._flow.pair
	if grip and grip.lead==p.person and grip.age<.207:
		silhouette=grip.silhouette()
		if silhouette!=Vector3.ZERO:landing=grip.plane.basis*grip.target
	var stage:Node3D=pending if pending and not pair else foe
	if pending and not active:stage=pending
	var close:=.0
	var open:=.0
	var line:=Vector3.ZERO
	if is_instance_valid(stage):
		line=(stage.global_position-p.global_position)*FLAT
		var right:=Vector3(cos(p.yaw),.0,-sin(p.yaw))
		angle=absf(line.normalized().dot(right))
		if silhouette!=Vector3.ZERO:angle=minf(angle,absf(silhouette.dot(right)))
		close=(1.-smoothstep(1.53,3.51,line.length()))*(1. if pair else .51)
		open=smoothstep(1.78,4.37,line.length())
		open=maxf(open,.5 if pending and pending!=stage else .0)
		if close>.0:close*=.84+.16*angle
	if not active and not pending:close=.0
	leading=vault or armed or fight.form in ["spin","sickle","side_kick","kick","flying","sweep_low","axe_kick","leg_turn","hip_throw"]
	var danger:=crossing(view,p,stage,line) if is_instance_valid(stage) and not manual else .0
	screen=lerpf(screen,danger,1.-exp(-real_dt*(14.1 if danger>screen else 4.91)))
	var occluded:=maxf(screen,maxf(obstruction,1.-smoothstep(.102,.802 if leading else .665,angle)))
	if silhouette!=Vector3.ZERO:occluded=maxf(occluded,.39)
	crane=lerpf(crane,occluded,1.-exp(-real_dt*(9.18 if occluded>crane else 3.89)))
	horizon=lerpf(horizon,occluded,1.-exp(-pace*5.67))
	focus=lerpf(focus,close,1.-exp(-real_dt*(9.7 if close>focus else 4.28)))
	clear=lerpf(clear,open,1.-exp(-real_dt*(10.31 if open>clear else 5.28)))
	if not active or manual or line.length()>5.15 or not foe.up():
		address=0.
		turn=0.
		obstruction=.0
		incline=.0
		current=null
		return
	address-=real_dt
	if stage!=current or address<=.0 or last_line!=silhouette:
		last_line=silhouette
		aim=choose(view.game,p,stage,line,landing)
		current=stage
		address=lerpf(.169,.069,occluded)
	var d:=angle_difference(p.yaw,aim)
	var speed:=lerpf(1.221,1.77,occluded)+air*.67
	var rate:=clampf(d*4.94,-speed,speed)
	# The framing may continue into hit-stop. The control axes must not
	# rotate under held movement or snap by 180 degrees between partners.
	turn=move_toward(turn,rate,pace*(22.23 if occluded>.55 else 10.71))
	# Preserve the screen direction during a queued change of target.
	# On lock-on let the pan translate the pair first, then ease the
	# orbit back in. Keep a little freedom if one body hides the other.
	var hold:=smoothstep(.041,.201,view._switch)
	if fight.pivoting() or (fight.striking() and absf(fight._turn_arc)>1.03 and fight.flow>0):hold=1.
	var limit:=.168 if fight.locked else lerpf(.483,2.42,occluded)
	if not fight.locked and silhouette!=Vector3.ZERO:limit=2.29
	var steer:=pace*lerpf(turn,clampf(turn,-limit,limit),hold)
	if absf(steer)>absf(d) and turn*d>=.0:steer=d
	p.yaw=wrapf(p.yaw+steer,-PI,PI)
	var lift:=clampf(.215+.094*float(view._crowded)+crane*.273+clear*.059-.122*focus,.121,.563)
	lift=maxf(lift-.102*air*(1.-crane),.113-.093*air+.578*screen)
	# A short rise gives an unobstructed view over a passing shoulder.
	# Settle down to eye level progressively when the path opens again.
	var inclination:float=-lift-p.pitch
	var climb:=clampf(inclination*(4.851+screen*2.57),-1.203,.786)
	incline=move_toward(incline,climb,10.16*real_dt)
	p.pitch+=incline*real_dt

func space(view,p,subject:Node3D,alert:Node3D,wanted:float,dt:float) -> float:
	if view._left_alone<.61 or view._fighting<.177 or view._boom.length<1.04:
		opening=.0
		return wanted
	# Compute the angle subtended by the featured heads before zooming.
	# The pending attacker must also be on screen when the key first lights.
	var size:Vector2=view.get_viewport().get_visible_rect().size
	var ratio:float=size.x/maxf(1.,size.y)
	var inv:Transform3D=view.global_transform.affine_inverse()
	var slope:=.0
	for g in [p,subject,alert]:
		if not is_instance_valid(g):continue
		if g!=p and g!=subject and not g.up():continue
		var relative:Vector3=inv*(g.person.head()+Vector3.UP*.112)
		if relative.z>-.67:continue
		var horiz:=(absf(relative.x)+.061)/(ratio*.818)
		var vert:=maxf(relative.y/.783,-relative.y/.822)
		slope=maxf(slope,maxf(horiz,vert)/-relative.z)
		if g==p or g==subject:
			var sole:Vector3=inv*(g.global_position+Vector3.UP*.032)
			var margin:=.854 if g==p else .932
			if sole.z<-.78:slope=maxf(slope,-sole.y/(-sole.z*margin))
	var cramped:=1.-smoothstep(1.37,2.88,view._boom.length)
	var needed:=minf(68.+cramped*8.,rad_to_deg(2.*atan(slope)))
	# Ease back slowly after a crossing to avoid pumping the lens.
	if opening<wanted and needed>wanted:opening=wanted
	opening=move_toward(opening,needed,(134. if needed>opening else 28.)*dt)
	return maxf(wanted,opening)
