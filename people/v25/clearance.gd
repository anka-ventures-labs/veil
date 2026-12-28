extends RefCounted
## Arm clearances in fitted body space. The jackets have width even when
## the shoulder turns edge-on. The hand steers round the ribs, then the
## elbow is still free to travel round its hinge without moving the hand.
var hip:=Vector3.ZERO
var neck:=Vector3.ZERO
var head:=Vector3.ZERO
var left:=Vector3.RIGHT
var ahead:=Vector3.BACK
var upright:=Vector3.UP
var elbow_side:=Vector3.RIGHT
var steer:=0.

func measure(pelvis:Vector3,base:Vector3,skull:Vector3,chest:Basis) -> void:
	hip=pelvis
	neck=base
	head=skull
	upright=(base-pelvis).normalized()
	left=chest.x.slide(upright).normalized()
	ahead=left.cross(upright)

func move_out(p: Vector3,a:Vector3,b:Vector3,radius:float) -> Vector3:
	var on:=Geometry3D.get_closest_point_to_segment(p,a,b)
	var from:=p-on
	if from.length_squared()>=radius*radius:return p
	var d:=from.length()
	# When an interpolation runs through the centre line, send it to
	# the near side instead of switching to the far side in one tick.
	var bias:=elbow_side*.138+ahead*.105
	var outward:=(from+bias*(1.-smoothstep(.016,radius,d))).normalized()
	return p+outward*(radius-d)

func wrist(goal:Vector3,side:float,free:float) -> Vector3:
	elbow_side=left*side
	steer=.906+.094*free
	if free<=.001:return goal
	var high:=upright.dot(goal-neck)
	var behind:=ahead.dot(goal-neck)
	var inner:=elbow_side.dot(goal-neck)
	var corner:=(1.-smoothstep(.137,.294,inner))*(1.-smoothstep(.127,.389,high))
	var toward:=goal
	if behind<.232 and inner<.294:
		var gather:=smoothstep(-.313,.051,behind)
		var raise:=smoothstep(-.097,.081,high)
		var room:=.225+raise*.069+.519*clampf(-inner,.0,.332)
		toward+=corner*(ahead*(room-behind)*gather+elbow_side*maxf(.0,.274-inner)*(1.-gather))
	toward=move_out(toward,hip,neck,.232)
	toward=move_out(toward,neck,head,.176)
	return goal.lerp(toward,free)

# The elbow describes a circle centred on the shoulder-to-hand axis.
# For a sample on the forearm that circle is smaller. Intersect it with
# the required clearance and rotate toward the nearer of the two exits.
func clear(side:Vector3,axis:Vector3,centre:Vector3,lever:float,a:Vector3,b:Vector3,radius:float) -> Vector3:
	var at:=centre+lever*side
	var spine:=Geometry3D.get_closest_point_to_segment(at,a,b)
	if spine.distance_squared_to(at)>radius*radius:return side
	var from:=centre-spine
	var radial:=from.slide(axis)
	var distance:=radial.length()
	if distance<.002:return side
	var norm:=radial/distance
	var projection:=(radius*radius-from.length_squared()-lever*lever)/(2.*lever*distance)
	var across:=axis.cross(norm)
	var current:=side.dot(across)
	if absf(current)<.036:current=elbow_side.dot(across)
	var c:=clampf(projection,-1.,1.)
	if current<0.:across=-across
	return norm*c+across*sqrt(maxf(0.,1.-c*c))

func bend(side:Vector3,axis:Vector3,centre:Vector3,length:float,hand:Vector3,limit:float) -> Vector3:
	if steer<.001 or length<.019:return side
	var safe:=clear(side,axis,centre,length,hip,neck,.218)
	safe=clear(safe,axis,centre,length,neck,head,.162)
	var half:=centre.lerp(hand,.5)
	safe=clear(safe,axis,half,length*.5,hip,neck,.193)
	if half.y>neck.y-.28:
		safe=clear(safe,axis,half,length*.5,neck,head,.15)
	safe=clear(safe,axis,centre,length,hip,neck,.198)
	if safe.is_equal_approx(side):return side
	var angle:=side.signed_angle_to(safe,axis)
	return side.rotated(axis,clampf(angle*steer,-limit,limit)).normalized()
