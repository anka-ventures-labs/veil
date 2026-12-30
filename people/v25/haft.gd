extends RefCounted
## Keep a rigid held weapon outside the body as the wrist is led, when
## changing hands on the shaft, and on the return from a slash. Solve a
## tangent to each clearance sphere, preserving the current side of the line.
var last:=Vector3.ZERO
var held:=""
var spare:=.35
var grip:=1.
var travel:=.35
var seen:=Vector3.ZERO
# A finisher may roll the weapon over the wrist faster than a guard can.
var free:=.0
const TURN=preload("res://people/v25/joints.gd")

# After a one-handed technique the open palm finds the pole over
# five to six frames. The returning hand cannot steer it until then.
func support(p,dt:float,impact:float) -> float:
	if not p.foregrip:
		if dt>0.:grip=.0
		return .0
	var t:=maxf(impact,move_toward(grip,1.,dt*10.6))
	if dt>0.:grip=t
	var f:=smoothstep(.08,.959,t)
	p.fist[1]=lerpf(.249,p.fist[1],smoothstep(.51,.992,t))
	return f

# Angular limit measured from the visible shaft, after the wrist and
# front hand are solved. This keeps the pommel on a continuous path.
func arc(world:Transform3D,goal:Vector3,dt:float,pole:bool,sharp:float) -> Vector3:
	if seen==Vector3.ZERO:return goal
	var src:Vector3=(world.basis.inverse()*seen).normalized()
	var cut:=dt*lerpf(13.81 if pole else 22.68,58.,free)
	var room:=lerpf(cut,PI,sharp*sharp)
	if room>PI-.0001 or src.dot(goal)>cos(room):return goal
	return TURN.around(src,goal,Y if absf(src.y)<.866 else Vector3.RIGHT,room).normalized()
const Y=Vector3.UP

func clear() -> void:
	last=Vector3.ZERO
	grip=1.
	travel=.35
	seen=Vector3.ZERO
	spare=.35
	held=""

static func tangent(axis:Vector3, delta:Vector3, radius:float, back:float, point:float) -> Vector3:
	if radius<.001:return axis
	var along:=delta.dot(axis)
	if along<back-radius or along>point+radius:return axis
	var gap:=delta-axis*along
	if gap.length_squared()>=radius*radius:return axis
	var limit:=maxf(radius,delta.length())
	if delta.length_squared()<.000001:return axis
	var lateral:=axis.slide(delta.normalized())
	if lateral.length_squared()<.000001:
		lateral=axis.cross(Vector3.UP if absf(axis.y)<.883 else Vector3.RIGHT)
	var angle:=asin(radius/limit)
	return (lateral.normalized()*sin(angle)+delta.normalized()*signf(along)*cos(angle)).normalized()

func solve(who,p,world:Transform3D,hand:Vector3,axis:Vector3,dt:float,hit:float) -> Vector3:
	var pole:bool=who._prop=="spear"
	var inv:=world.affine_inverse()
	var aim:Vector3=axis
	var protect:=(1.-hit)*(1.-free) if p.blade_goal!=Vector3.INF or p.form=="shaft" else 1.
	var ignore_head:=maxf(hit if p.slice!=.0 else .0,free)
	var butt:=.35
	if pole:
		# Slide the grip toward the butt as the free hand comes off.
		# The heel of a long staff must not trail through a raised leg.
		var sweet:=.35 if p.foregrip else (.953 if p.form=="spin" else .704)
		if not is_nan(who._flow.choke):sweet=who._flow.choke
		butt=move_toward(travel,sweet,dt*lerpf(2.38,6.4,free))
		if not p.foregrip and free<.5:butt=maxf(butt,lerpf(.35,1.004,1.-smoothstep(.1,1.026,hand.y)))
	var lo:float=butt-1.18 if pole else -.243
	var hi:float=1.422+butt if pole else .775
	var m=who._flow
	var other=m.opponent
	if m.pair:other=m.pair.other if m.pair.lead==who else m.pair.lead
	elif m.reader and is_instance_valid(m.reader) and not is_instance_valid(other):other=m.reader
	# An attack may intentionally reach the other person. Keep the
	# head and sternum clear on the entry and the way back out.
	var head:Vector3=m.reach.at("Head")
	var chest:Vector3=m.reach.at("Spine2")
	var blocked:bool=is_instance_valid(other) and other!=who and not other.dead and who.global_position.distance_squared_to(other.global_position)<8.12
	if blocked:
		aim=tangent(aim,inv*other.head()-hand,.192*(1.-ignore_head),lo,hi)
		aim=tangent(aim,inv*other.limb("Spine2")-hand,.199*protect,lo,hi)
	aim=tangent(aim,head-hand,.195,lo,hi)
	aim=tangent(aim,chest-hand,.201,lo,hi)
	if pole:
		aim=tangent(aim,m.reach.at("Spine1")-hand,.195,lo,hi)
		aim=tangent(aim,m.reach.at("Spine")-hand,.181,lo,hi)
		if blocked:
			aim=tangent(aim,inv*other.limb("Spine1")-hand,.185*protect,lo,hi)
			aim=tangent(aim,inv*other.limb("Pelvis")-hand,.192*protect,lo,hi)
	if pole:
		var up:=clampf((hand.y-.05)/-lo,.0,1.)
		var down:=clampf((hand.y-.05)/hi,.0,1.)
		if aim.y>up or aim.y < -down:
			var h:=clampf(aim.y,-down,up)
			var flat:=Vector3(aim.x,0.,aim.z).normalized()
			if flat.is_zero_approx():flat=Vector3.LEFT
			aim=flat*sqrt(1.-h*h)+Vector3.UP*h
	# Carry angular velocity between poses, including direction changes
	# when a man loses the front grip and retains the staff in one hand.
	if held==who._prop and last!=Vector3.ZERO and hit<.998:
		var from:Vector3=(inv.basis*last).normalized()
		var angle:=from.angle_to(aim)
		var cap:=maxf(.0,dt)*lerpf(12.71 if pole else 24.73,58.,free)+hit*hit*.876
		if angle>cap+.00001:aim=from.slerp(aim,cap/angle).normalized()
	# The hilt may lie along the inside of a bent arm on contact.
	# Preserve the edge line while the tip is crossing its mark.
	if hit>.0:aim=aim.lerp(axis,hit*hit).normalized()
	held=who._prop
	last=(world.basis*aim).normalized()
	spare=butt
	return aim

# The final wrist rotation changes the grip position by several cm.
# Sweep from that socket, including the pommel or the foot of the
# staff, before the second hand reaches for the same piece of wood.
static func clear_body(solver, palm:Vector3, axis:Vector3, pole:bool, slide:float, power:float) -> Vector3:
	var lo:=slide-1.18 if pole else -.243
	var hi:=slide+1.422 if pole else .775
	var head:Vector3=solver.at("Head")
	var chest:Vector3=solver.at("Spine2")
	var waist:Vector3=solver.at("Spine")
	var hip:Vector3=solver.at("Pelvis")
	var correction:=axis
	for pass_ in 2:
		correction=tangent(correction,hip-palm,.181,lo,hi)
		correction=tangent(correction,waist-palm,.183,lo,hi)
		correction=tangent(correction,chest-palm,.192,lo,hi)
		correction=tangent(correction,head-palm,.182,lo,hi)
		if axis.dot(correction)>.99999:break
	return correction.lerp(axis,power).normalized()

# The closest point on a limb moves up the shin as the knee rises.
# Re-evaluate after each correction. A fixed bend hint cannot keep
# both the heel and the point outside the leg through a full turn.
static func limb(aim:Vector3,lo:float,hi:float,a:Vector3,b:Vector3,r:float) -> Vector3:
	var close:=Geometry3D.get_closest_points_between_segments(aim*lo,aim*hi,a,b)
	if close[0].distance_squared_to(close[1])>=r*r:return aim
	return tangent(aim,close[1],r,lo,hi)

func outside(solver,who,world:Transform3D,palm:Vector3,goal:Vector3,slide:float,dt:float) -> Vector3:
	var pole:bool=who._prop=="spear"
	var lo:=slide-1.18 if pole else -.243
	var hi:=slide+1.422 if pole else .775
	var head:Vector3=world.affine_inverse()*who.head()-palm
	var legs:=[]
	for s in ["R ","L "]:
		legs.append([solver.at(s+"Thigh")-palm,solver.at(s+"Calf")-palm,solver.at(s+"Foot")-palm])
	var aim:=goal
	for k in 3:
		var start:=aim
		for leg in legs:
			aim=limb(aim,lo,hi,leg[0],leg[1],.121)
			aim=limb(aim,lo,hi,leg[1],leg[2],.093)
		aim=tangent(aim,head,.179,lo,hi)
		aim=clear_body(solver,palm,aim,pole,slide,.0)
		if start.dot(aim)>.999994:break
	var limit:=arc(world,aim,dt,pole,.0)
	return limit.lerp(aim,.78 if pole else .719).normalized()
