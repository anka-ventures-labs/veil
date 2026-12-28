extends RefCounted
## The physics controller declares contact and ownership. This driver solves
## the performance between contacts without sampling the older combat clips.
const Watch = preload("res://people/v25/watch.gd")
const Defence = preload("res://people/v25/defence.gd")
var defence := Defence.new()
var reader:Node3D
const Book = preload("res://people/v25/repertoire.gd")
const Hands = preload("res://people/v25/hands.gd")
const Finishes = preload("res://people/v25/finishes.gd")
const Legs = preload("res://people/v25/legs.gd")
const Steel = preload("res://people/v25/steel.gd")
const Record = preload("res://people/v25/rhythm.gd")
const Contact = preload("res://people/v25/contact.gd")
const Shape = preload("res://people/v25/stance.gd")
const Breakfall = preload("res://people/v25/breakfall.gd")
const Pair = preload("res://people/v25/partner.gd")
const Anatomy = preload("res://people/v25/anatomy.gd")
signal touched
var body
var holder: Node3D
var pair
var rig: Skeleton3D
var rest := {}
var ids := {}
var reach
var time := 0.0
var feint := -1.0
var near_hit := 0.0
var guard_bump := 0.0
var duck_side := 1.
var cover := 0.
var challenge := 0.
var shape := 1.
var tired := 0.
var close_eyes := 0.
var exhale := 0.
var strain := 0.
var impulse := 0.
var snap := 0.
var phase := 0.
var facing := 1.
var opponent: Node3D
var form: String=""
var last_form: String=""
var style:=0
var travel:=0.
var turn:=0.
var duration:=0.
var attention:=.5
var read_face:=Vector3.INF
var look_ahead:=.0
var alternate:=false
var threat:=false
var accent:=false
var spent:=0.
var span:=.0
var until_hit:=.0
var rate:=1.
var contact_target:=Vector3.INF
var committed_target:=Vector3.INF
var mark_base:=Vector3.INF
var count:=0
var direction:=Vector3.ZERO
var last_limb:=""
var last_zone:=""
var pending_form:=""
var last_motion:=""
var transition:=0.
var drift:=Vector3.ZERO
var grounded_time:=.0
var previous_form_time:=-10.


# The three masses in Atum's boxer move in world space, even if the actor
# changes facing on the very next frame. Values are Hz, damping and metres.
const SPRINGS = [[2.25,.78,.108],[3.43,.64,.085],[4.1,.61,.079],[6.35,.68,.085]]
var offset := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var speed := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var response_side := 0.

func _init(who) -> void:
	holder = who
	if DisplayServer.get_name()!="headless":
		who.add_child(preload("res://people/v25/ground.gd").new())
	style=posmod(who.seed,4)
	if who._v25_body:
		style=maxi(0,["p095","p028","p024","p071"].find(who._v25_body.get_meta("actor")))
	body = Anatomy.new(who)
	rig = who._bones
	for i in rig.get_bone_count():
		var name := rig.get_bone_name(i)
		rest[name] = rig.get_bone_rest(i).origin
		ids[name] = i
	time = fposmod(who.seed * 1.739, 7.6)
	shape = who._me.wide
	duck_side = 1. if who.seed % 2 else -1.
	reach = Contact.new(rig,ids,rest)

func owns(id: String) -> bool:
	return Book.known(id)

func active(who) -> bool:
	if who._act!="":return owns(who._act)
	return (pair!=null or who._raised in ["fists","block"] or (
		who._prop in ["sword","spear"] and (who._held in ["ready","sword","winded"] or who._v25_body and who._held=="idle"))) and not who.seat.is_valid()

func start(id: String,quick: float,step: float,delta: float) -> float:
	last_motion=form
	defence.type=""
	form=pending_form if pending_form!="" else id
	pending_form=""
	count+=1
	transition=0.
	threat=false
	accent=false
	turn=delta
	travel=step
	phase=0.
	spent=0.
	contact_target=Vector3.INF
	committed_target=Vector3.INF
	rate=clampf(quick,.4,2.3)
	if Book.BEATS.has(form):
		if id=="cut":alternate=last_form=="cut" and not alternate
		last_form=form
		previous_form_time=time
		var row: Array=Book.BEATS[form]
		until_hit=row[0]
		# The end of a pose need not coincide with the next input window.
		span=until_hit+maxf(.235,row[1]*1.47)
		if id=="hip_throw":span=until_hit+.465
	else:
		span=Book.REACTION.get(id,Book.RECEIVED.get(id,.48))
		until_hit=span*.56 if id in Book.RECEIVED else 0.
	duration=span/rate
	return duration

func remaining() -> float:
	return maxf(.001,(span-spent)/rate)

func step_clock(who,dt: float) -> void:
	transition+=dt
	if who._act=="":
		phase=0.
		form=""
		threat=false
		accent=false
		return
	if who._strike_time>=0.:
		if who._release:
			who._release=false
			who._strike_time=-1.
	else:
		spent=minf(span,spent+dt*rate)
		phase=spent/until_hit if until_hit>.001 else 0.

func separate() -> void:
	if not pair or pair.lead!=holder:return
	if is_instance_valid(pair.other) and pair.other._flow.pair==pair:pair.other._flow.pair=null
	pair=null

func interrupt() -> void:
	if pair and not pair.hit:separate()
	phase=0.
	contact_target=Vector3.INF
	committed_target=Vector3.INF
	form=""
	threat=false

func meet(other, arm: String, zone: String) -> void:
	opponent=other
	last_limb=arm
	last_zone=zone
	var prior=pair
	pair=null
	if is_instance_valid(other) and other._flow: other._flow.reader=holder
	if holder.role!="player" or not is_instance_valid(other) or not other._flow:return
	if holder._act in Pair.TYPES or (form!="turning_elbow" and holder._act=="elbow" and prior and prior.name=="clinch" and prior.other==other):
		pair=Pair.new(holder,other,holder._act,prior)
		other._flow.pair=pair

func _pick_target() -> Vector3:
	var low:=form in Hands.LOW or form in ["flying_side","flying","switch_knee","kick","knee","catch_knee","side_kick","stab","off_stab","thrust","high_lance","shaft"]
	if not is_instance_valid(opponent) or opponent.dead:
		return holder._world()*Vector3(0.,1.14 if low else 1.518,1.08 if low else 1.)
	if form=="stamp":
		var right:Vector3=opponent.limb("R Calf")
		var left:Vector3=opponent.limb("L Calf")
		var leg:="R" if holder.global_position.distance_squared_to(right)<holder.global_position.distance_squared_to(left) else "L"
		return opponent.limb(leg+" Calf").lerp(opponent.limb(leg+" Thigh"),.237)
	if form=="sweep_low":
		var a: Vector3=opponent.limb("L Foot")
		var b: Vector3=opponent.limb("R Foot")
		return (a if holder.global_position.distance_squared_to(a)<holder.global_position.distance_squared_to(b) else b)+Vector3.UP*.102
	if low:return opponent.limb("Spine2").lerp(opponent.limb("Spine1"),.45)
	return opponent.head()-Vector3.UP*.043

func target_point(inv: Transform3D,u: float) -> Vector3:
	if contact_target==Vector3.INF:
		var aim:=_pick_target() if committed_target==Vector3.INF else committed_target
		if committed_target.is_finite() and mark_base.is_finite() and is_instance_valid(opponent) and not opponent.dead and opponent._act=="":
			# Finish the extension against the fitted pose. The chin
			# moves as the guard comes up. Keep the committed attack in
			# its lane and remove every metre the other fighter travels.
			var moved:Vector3=opponent.global_position-mark_base
			var articulation:=_pick_target()-moved-committed_target
			var planted:=1.-smoothstep(.047,.18,moved.length())
			aim+=articulation.limit_length(.132)*planted
		if u>=.9999:contact_target=aim
		return inv*aim
	return inv*contact_target

func commit_line() -> void:
	committed_target=_pick_target()
	mark_base=opponent.global_position if is_instance_valid(opponent) else Vector3.INF

func contact(where: String) -> Vector3:
	var origin:Vector3=holder.limb(where)
	if where.ends_with(" Foot") and form in Book.LEG:
		# Match sound, dust and camera impulse to the part of the
		# boot that landed, even if the shin is almost horizontal.
		var shoe:Transform3D=holder._world()*rig.get_bone_global_pose(ids[where])
		match form:
			"flying","kick":return shoe*Vector3(.0,-.092,.123)
			"stamp":return shoe*Vector3(.0,-.092,.078)
			"flying_side","side_kick","spin","axe_kick":return shoe*Vector3(.0,-.092,-.029)
			"tornado","sickle":return shoe*Vector3(.0,-.041,.153)
			"sweep_low":return shoe*Vector3(.039,-.066,.074)
	if where.ends_with(" Hand"):
		if form=="guard_palm":
			return (holder._world()*holder._hand("L")).origin
		if form in Book.STEEL:
			var t:Transform3D=holder._world()*holder._grip("L" if form in ["off_cut","off_stab"] else "R")
			if form=="shaft":
				return Geometry3D.get_closest_point_to_segment(_pick_target(),t.origin,t*(Vector3.UP*.64))
			var length:float=.255 if form in ["slash","stab","return_cut","off_cut","off_stab"] else (1.422+reach.slide_along if holder._prop=="spear" else .775)
			return t*(Vector3.UP*length)
		if form in Hands.OPEN or form in ["clinch","hip_throw"]:
			return (holder._world()*holder._hand(where.left(1))).origin
		return (holder._world()*rig.get_bone_global_pose(ids[where.left(1)+" Finger2"])).origin
	return origin

func margin() -> float:
	# Signed distance from the actual effector to the approximate skin
	# of the intended target. A negative number means penetration.
	if not is_instance_valid(opponent) or last_limb=="" or not Book.BEATS.has(form):return 0.
	if form in ["clinch","hip_throw","reap","leg_turn"]:return 0.
	var point:=contact(last_limb)
	var goal:=_pick_target()
	var is_core:=form in Hands.LOW or form in ["flying_side","kick","side_kick","knee","catch_knee","flying","thrust","stab","off_stab","shaft","high_lance"]
	if form=="shaft":return point.distance_to(goal)-.18
	if form=="guard_palm":return point.distance_to(goal)-.145
	if form in Book.STEEL:
		var pad:Vector3=(holder._world()*holder._hand(last_limb.left(1))).origin
		point=Geometry3D.get_closest_point_to_segment(goal,pad.lerp(point,.32),point)
		return point.distance_to(goal)-(.164 if is_core else .112)
	var radius:=.19 if is_core else .145
	if last_limb.ends_with("Forearm"):radius=.117 if form=="turning_elbow" else .164
	if last_limb.ends_with("Foot"):
		radius=.157 if is_core else .115
		if form=="sweep_low" or form=="stamp":radius=.096
	if last_limb.ends_with("Calf") or form=="shoulder":radius=.255
	return point.distance_to(goal)-radius

func flinch(amount: float, side: float) -> void:
	if amount <= near_hit: return
	near_hit = amount
	duck_side = side

func block_recoil() -> void:
	guard_bump = 1.
	close_eyes = .11

func load_up() -> void:
	if feint < 0. and near_hit < .15:
		feint = 0.

func recoil(push: Vector3, force: float, head: bool, side: float) -> void:
	body.hit(force,head,side)
	var j := push.normalized() * clampf(force / shape, .18, 2.1)
	speed[0] += j * (.51 if head else 1.17)
	speed[1] += j * (1.51 if head else 2.60)
	speed[2] += j * (3.25 if head else .63)
	impulse = maxf(impulse, minf(force,1.))
	close_eyes = maxf(close_eyes, .92 if head else .57)
	exhale = maxf(exhale, .88)
	response_side = side
	tired = minf(1., tired + .16 * force)

func landed(way: Vector3, force: float) -> void:
	speed[3] -= way.normalized() * minf(force * 1.85, 4.1)
	speed[1] -= way.normalized() * minf(force * .49, 1.05)
	snap = minf(1., force)
	exhale = maxf(exhale, .62)
	tired = minf(1., tired + .10 * force)

func integrate(dt: float) -> void:
	guard_bump = move_toward(guard_bump, 0., dt * 3.7)
	var d:=4.
	if is_instance_valid(opponent):d=opponent.global_position.distance_to(holder.global_position)
	attention=lerpf(attention,1.-smoothstep(1.27,3.67,d),1.-exp(-dt*6.))
	var steps := clampi(ceili(dt*120.), 1, 15)
	var h := minf(.125,dt)/steps
	for i in SPRINGS.size():
		var params: Array = SPRINGS[i]
		var w: float = TAU * params[0]
		var x: Vector3 = offset[i]
		var v: Vector3 = speed[i]
		if x.length_squared()+v.length_squared() < .0000001: continue
		for j in steps:
			v -= (x*(w*w) + v*(2.*w*params[1])) * h
			x += v*h
			if x.length_squared() > params[2]*params[2]:
				x = x.limit_length(params[2])
				if x.dot(v) > 0.: v -= v.project(x)
		offset[i] = x
		speed[i] = v
	time += dt
	if feint >= 0.:
		feint += dt
		if feint > .54: feint = -1.
	near_hit *= exp(-5.1*dt)
	close_eyes = maxf(0., close_eyes - dt*5.4)
	exhale *= exp(-7.*dt)
	tired *= exp(-.44*dt)
	impulse *= exp(-7.*dt)
	snap *= exp(-13.*dt)

func window(x: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start,peak,x)*(1.-smoothstep(peak,end,x))

func aim_throw(v: Vector3) -> void:
	if pair and pair.name=="hip_throw":pair.direction=v

func set_phase(who,u: float) -> void:
	phase=clampf(u,.0,1.)
	spent=phase*until_hit
	if pair and pair.lead==who and not pair.hit:
		pair.phase=clampf(u,0.,1.)

func connect_hit(who) -> void:
	if pair and pair.lead==who and pair.valid(who):pair.finish()

func contact_frame(who) -> void:
	if pair and pair.lead==who and pair.valid(who):
		var other=pair.other
		other._place()
		other._flow.perform(other,0.)
	perform(who,0.)
	who._place()
	if Book.BEATS.has(form):touched.emit()

var fall_pose: Array[Quaternion]=[]
var fall_hip := Vector3.ZERO
var falling_pair


func capture_fall() -> void:
	fall_hip=rig.get_bone_pose_position(ids.Pelvis)
	fall_pose.clear()
	for k in rig.get_bone_count():fall_pose.append(rig.get_bone_pose_rotation(k))


# The catch is physically committed. Keep controlling the shoulder
# while it still rests on the hip, even if the receiver has no grit
# left. In a confined space use the collision solver from the start.
func throw_lane(who) -> bool:
	var axis:Vector3=pair.plane.basis*pair.target
	var side:=Vector3.UP.cross(axis)
	var space:PhysicsDirectSpaceState3D=who.get_world_3d().direct_space_state
	var from:Vector3=pair.plane*Vector3(.0,.712,.389)
	for offset in [-.334,.0,.334]:
		var to:Vector3=from+axis*1.05+side*offset
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1)).is_empty():return false
		var down:=space.intersect_ray(PhysicsRayQueryParameters3D.create(to,to-Vector3.UP*1.119,1))
		if down.is_empty() or absf(down.position.y-pair.plane.origin.y)>.133:return false
	return true


func follow_throw(who,fall,dt:float) -> bool:
	if not falling_pair:return false
	var link=falling_pair
	if not is_instance_valid(link.lead) or not link.lead.is_inside_tree():
		falling_pair=null
		link.guided=false
		return false
	var pose:=Shape.new()
	var world:Transform3D=who._world()
	link.setup(who,pose,world,dt)
	reach.pose(who,pose,dt,.0)
	body.tick(dt,.0,pose.locked,.64,.0)
	# Seed each Verlet particle from its own position and velocity.
	# Do not apply the launch impulse again at ground contact.
	for j in fall.at.size():
		var bone:Transform3D=rig.get_bone_global_pose(ids[fall.NAMES[j]])
		var point:Vector3=world*(bone*Vector3(.0,.16,.02) if fall.NAMES[j]=="Head" else bone.origin)
		var speed:Vector3=((point-fall.at[j])/maxf(.0001,dt)).limit_length(4.1)
		fall.at[j]=point
		fall.was[j]=point-speed*fall.STEP*.587
	var till:float=Pair.REAP_FALL if link.form in ["reap","leg_turn"] else Pair.FALL
	if link.age>=till:
		capture_fall()
		link.guided=false
		falling_pair=null
		pair=null
	return true


func release_fall(who,fall,push: Vector3,where: Vector3) -> void:
	fall.fitted=true
	falling_pair=null
	capture_fall()
	if not pair or pair.other!=who or pair.name!="hip_throw" or not pair.hit:
		fall.support=Breakfall.new()
		fall.support.balance(fall,push,where)
		return
	if throw_lane(who):
		pair.guided=true
		falling_pair=pair
		return
	# The receiver is already rotating when the ragdoll takes over.
	# Continue on the same arc with no second upward launch.
	var along := (push*Vector3(1,0,1)).normalized()
	var axis := Vector3.UP.cross(along)
	for i in fall.at.size():
		var radius: Vector3=fall.at[i]-fall.at[0]
		var speed:=along*3.45+Vector3.DOWN*1.18+axis.cross(radius)*3.12
		fall.was[i]=fall.at[i]-speed*fall.STEP

func fall_frame(dt: float,elapsed: float) -> void:
	if not fall_pose.is_empty():
		var w:=smoothstep(0.,.116,elapsed)
		rig.set_bone_pose_position(ids.Pelvis,fall_hip.lerp(rig.get_bone_pose_position(ids.Pelvis),smoothstep(0.,.064,elapsed)))
		for k in fall_pose.size():
			rot_fall(k,fall_pose[k].slerp(rig.get_bone_pose_rotation(k),w))
		if w>=1.:fall_pose.clear()
	body.tick(dt,0.,0.,0.,0.)

func rot_fall(k: int,q: Quaternion):
	rig.set_bone_pose_rotation(k,q.normalized())

func rhythm() -> PackedFloat32Array:
	var f:=fposmod(time*Record.RATE/shape,float(Record.KEYS.size()))
	var i:=floori(f)
	var a: Array=Record.KEYS[i]
	var b: Array=Record.KEYS[(i+1)%Record.KEYS.size()]
	var k:=PackedFloat32Array()
	for j in a.size():k.append(lerpf(a[j],b[j],f-i))
	return k

# Let the eyes arrive before the chin. A tucked shoulder protects the
# jaw on a ram or a throw. Keep that pose, and keep looking in the
# direction of the turn until the opponent comes back into view.
func _spot(p,inv:Transform3D,acting:bool,receiving:bool,u:float,dt:float) -> void:
	read_face=Vector3.INF
	var subject=opponent
	if not acting and is_instance_valid(reader) and reader._flow and reader._flow.threat:
		subject=reader
	if pair:
		subject=pair.other if holder==pair.lead else pair.lead
	if not is_instance_valid(subject) or subject.dead or not subject.is_inside_tree():return
	if receiving and (not pair or pair.hit):return
	var target:Vector3=subject.head()
	var distance:float=holder.global_position.distance_to(target)
	if distance>5.3:return
	var mark:=target-Vector3.UP*(.028 if distance<1.91 else .072)
	if form=="sweep_low" and acting:mark=mark.lerp(subject.global_position,.4)
	var eyes:Vector3=p.hip+p.chest*Vector3(.0,.596,.013)+p.look*Vector3(.0,.129,.099)
	var dir:Vector3=inv*mark-eyes
	if dir.length()<.1:return
	var where:Vector3=p.look.transposed()*dir.normalized()
	var forward:=smoothstep(-.18,.436,where.z)
	if acting and form in ["shoulder","hip_throw","reap"]:forward*=1.-smoothstep(.21,.674,u)
	if pair and holder==pair.other:
		forward*=1.-smoothstep(.23,.648,pair.phase)
	if dt>0.:look_ahead=lerpf(look_ahead,forward,1.-exp(-dt*17.5))
	var on_target:=minf(forward,look_ahead)
	if on_target<.015:return
	read_face=mark
	var close:=acting and form in ["knee","clinch","catch_knee","double_palm"]
	var raise:=clampf(asin(clampf(where.y,-1.,1.)),-.764 if close else -.66,.362)
	var turn_head:=clampf(atan2(where.x,where.z),-.625,.625)
	var settle:=on_target*(.698 if acting else .452)
	if close:settle+=on_target*.124*smoothstep(.254,.521,absf(raise))
	p.look*=Basis(Vector3.UP,turn_head*settle)*Basis(Vector3.RIGHT,-raise*settle)

func perform(who,dt: float) -> bool:
	# A mission or the practice ring can retire the other fighter while we
	# are still in guard. A freed Node fails the typed call to Defence.read
	# before its own checks can run. Drop both roles before solving the pose.
	if not is_instance_valid(reader) or reader.is_queued_for_deletion():reader=null
	if not is_instance_valid(opponent) or opponent.is_queued_for_deletion():opponent=null
	if dt>0.:integrate(dt)
	if pair and not pair.valid(who):pair=null
	if pair and pair.other==who and not pair.hit and pair.lead._flow.pair!=pair:pair=null
	var clip: String=who._act
	var attack:bool=clip!="" and Book.BEATS.has(form)
	var reaction:bool=clip in Book.REACTION or clip in Book.RECEIVED
	var world:Transform3D=who._world()
	var inv:=world.affine_inverse()
	var u:=phase
	if attack and pair and pair.lead==who and not pair.hit:u=pair.phase
	# Preserve a full extension for a readable pose, then return briskly.
	# This only changes the path after contact, never the next input time.
	if attack and u>1.:
		var recovery:float=Book.BEATS[form][1]
		u=1.+(spent-until_hit)/maxf(.116,recovery*1.25)
	cover=lerpf(cover,near_hit,1.-exp(-dt*29.))
	challenge=window(feint,.01,.17,.48)
	var p:=Shape.new()
	p.form=form
	p.turn=turn
	if not (attack or reaction or pair):
		p.guard(self,who._raised=="block",who._pace()>.15)
		if who._raised!="block":Watch.live(p,self,who._prop in ["sword","spear"])
		if who._prop in ["sword","spear"]:
			var other=opponent if is_instance_valid(opponent) else reader
			var space:float=other.global_position.distance_to(who.global_position) if is_instance_valid(other) else 3.
			Steel.guard(p,who._prop=="spear",space)
			if who._held=="winded":Steel.winded(p,who._prop=="spear",time,duck_side)
			else:Defence.read(p,who,reader,true)
		elif who._raised!="block":Defence.read(p,who,reader)
		if is_instance_valid(opponent) and not opponent.dead:
			var line:Vector3=inv.basis*(opponent.global_position-who.global_position)
			p.look=Basis(Vector3.UP,clampf(atan2(line.x,line.z),-.52,.52))*p.look
	elif attack:
		var target:=target_point(inv,u)
		if form in Book.FINISHES:Finishes.draw(p,self,u,target)
		elif form in Hands.HAND:Hands.draw(p,self,u,target)
		elif form in Book.LEG:Legs.draw(p,self,u,target)
		elif form in Book.STEEL:Steel.draw(p,self,u,target)
	elif reaction and not pair and defence.type!="":
		defence.draw(p,spent,span)
	elif reaction and (not pair or pair.hit and not (pair.name in ["clinch","hip_throw"])):
		# Begin receiving a hit under the trapping hand. Blend the
		# remaining grip away on top of the growing reaction.
		p.reaction(clip,spent/maxf(.001,span),response_side if response_side!=0. else duck_side,impulse)
		# An interrupted catch can release the sleeve in the middle
		# of this pose. There is no impact point left to snap to.
		if clip in Book.RECEIVED:p.contact=.0
	if pair:pair.setup(who,p,world,dt)
	_spot(p,inv,attack,reaction,u,dt)
	if not p.blade and who._prop in ["sword","spear"]:Steel.escort(p,self,inv)
	if who._blade and not p.blade:
		# Retain a closed, outward-facing grip between knife strikes.
		p.fist[0]=.962
		p.grip_dir[0]=Vector3(-.667,.624,.273).normalized()
		if not attack and not pair and not reaction:p.hand[0]=Vector3(-.279,1.103,.273)
	if attack:facing=p.side
	var local:=world.basis.orthonormalized().transposed()
	var root: Vector3=local*offset[0]
	var ribs: Vector3=local*offset[1]
	var skull: Vector3=local*offset[2]
	var arm: Vector3=local*offset[3]
	var free: float=1.-p.locked
	p.hip+=root*free
	p.hip.y-=absf(root.z)*.62*free
	p.chest*=Basis.from_euler(Vector3(ribs.z*2.5+body.press*3.,response_side*impulse*.11,-ribs.x*2.2)*free)
	p.look*=Basis.from_euler(Vector3(skull.z*3.5,skull.x*3.,-skull.x*2.67)*free)
	p.hand[0 if facing>0. else 1]+=arm*free
	for i in 2:
		p.reach[i]+=.103*body.effort[i]
	var grip: float=p.locked if pair else 0.
	strain=maxf(impulse,maxf(snap,maxf(grip*.78,p.power)))
	if who._catch_left > .0 and not attack and not reaction:
		var toward: Vector3 = inv * who._catch_from.origin
		var take_weight := smoothstep(.0, .137, who._catch_left)
		toward = p.hand[0] + (toward - p.hand[0]).limit_length(.31)
		p.hand[0] = p.hand[0].lerp(toward,take_weight)
		p.fist[0] = 1. - .64 * take_weight
	var focus:=p.contact
	reach.pose(who,p,dt,focus)
	body.tick(dt,p.power,grip,impulse,facing)
	return true

func expression(who) -> void:
	var jaw:=maxf(who._jaw,.029+.022*tired+.117*exhale)
	rig.set_bone_pose_rotation(ids.MJaw,Quaternion(Vector3.RIGHT,jaw))
	var face: MeshInstance3D=who._v25_face
	if not face: return
	face.set_blend_shape_value(0,maxf(face.get_blend_shape_value(0),close_eyes))
	face.set_blend_shape_value(2,minf(jaw*2.6,.42))
	face.set_blend_shape_value(1,clampf(.19+.63*strain+.15*cover+.17*exhale,0.,1.))
