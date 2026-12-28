extends RefCounted
## Catch a kicking shin on the outside. The kick and the catch share one
## contact at the ankle. A regular defence sends it away. On a late catch,
## the forward step drives the opposite shoulder past the supporting heel.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const Pose=preload("res://people/v25/stance.gd")

var start:=Vector3.ZERO
var lock:=.0
var carry:=.0
var follow:=.0

func _init(ankle:Vector3) -> void:
	start=ankle

# All coordinates below belong to the plane between the two fighters.
func draw(pair,a,b,gap:Vector3,travel:Vector3,fall:float,l:float,r:float) -> Array:
	var u:float=pair.phase
	var age:float=pair.age
	var toss:bool=pair.name=="hip_throw"
	var step:=smoothstep(.095,.705,u)
	var drive:=smoothstep(.507,1.,u)
	var catch:=smoothstep(.06,.54,u)
	var foot:=smoothstep(.02,.482,u)
	var dip:=Pose.bell(u,.014,.39,.939)
	var shove:=smoothstep(.0,.174,age)
	var pass_by:=smoothstep(.047,.259,age)
	var lean:=drive if toss else .0
	var force:Vector3=pair.target if toss else Z
	var face:=Basis(Y,atan2(force.x,force.z))
	var across:=Y.cross(force)
	# First remove the ribs from the line of the kick. The rear shoe
	# stays in the first footprint until the lead foot accepts the weight.
	a.hip=Vector3(-.065-.082*dip,.753*l-.142*dip,.087+.126*step)
	a.hip+=Vector3(.034,-.072,.189)*lean+Vector3(.0,-.105,.06)*pass_by
	a.pelvis=Basis(Y,-.552+.861*drive+.111*shove)
	a.chest=Basis(Z,-.232*dip)*Basis(X,.242+.273*dip+.224*lean+.304*shove)*Basis(Y,-.616+1.146*drive)
	a.look=Basis(Y,.169*dip)*Basis(X,.19+.237*dip+.484*shove)
	a.foot[1]=Vector3(.238,.102*l,.179+.346*step)+Y*(.079*sin(PI*step))
	a.foot[0]=Vector3(-.253,.103*l,-.234+.318*pass_by)+Y*(.07*sin(PI*pass_by))
	# The right hip is raised and the left foot loaded before the fall.
	var spin:float=.316*catch-.166*drive
	var pitch:=.117*step+.403*lean+1.022*fall
	b.hip=gap+Vector3(-.059*step,.771*r+.051*step-.143*lean,.004+.018*step)
	b.hip+=force*(.087*lean)
	b.hip=b.hip.lerp(gap+Y*.143*r,fall)+travel*(.522+.31*fall)
	b.chest=face*Basis(X,pitch)*Basis(Y,PI+spin)*Basis(Z,-.137*lean)
	b.look=face*Basis(X,.739*pitch)*Basis(Y,PI)
	b.pelvis=face*Basis(X,pitch*.808)*Basis(Y,PI+spin)*Basis(Z,-.157*step)
	b.foot[1]=gap+Vector3(-.202,.102*r,-.129+.165*step)
	b.foot[1]+=Y*(.147*lean)
	b.foot[1]=b.foot[1].lerp(b.hip-force*.495-across*.228,fall)
	b.foot[1].y=maxf(b.foot[1].y,.102*r)
	# Pull the boot up and out, never through the chest. Both measured
	# reaches matter on a tall kicker paired with a short defender.
	var ankle:Vector3=pair.plane.affine_inverse()*start
	var heel:=Vector3(.274,.874*r,.445)
	heel+=Vector3(.118,.146,-.043)*drive+Vector3(-.006,.034,-.013)*lean
	heel=heel.lerp(b.hip-force*.483+across*.234+Y*.396,fall)
	heel.y-=smoothstep(.169,.375,age)*.311
	var thigh:Vector3=b.hip+b.pelvis*Vector3(-.095,-.034,.0)*r
	var socket:Vector3=pair.shoulder(a,1,l)
	for i in 3:
		heel=socket+(heel-socket).limit_length(.469*l)
		heel=thigh+(heel-thigh).limit_length(.643*r)
	b.foot[0]=ankle.lerp(heel,foot)
	b.foot[0].y+=.091*sin(PI*foot)
	# Start the catch with the near elbow. On a blind-side kick,
	# avoid reaching through the back until the shoulders have turned.
	var pivot:=smoothstep(.681,2.758,absf(pair.lead._flow.turn))
	var meet:=lerpf(smoothstep(.058,.496,u),smoothstep(.219,.63,u),pivot)
	lock=meet*(1.-smoothstep(.071 if toss else .023,.175 if toss else .117,age))
	carry=1.-smoothstep(.024,.125,age)
	follow=1.-smoothstep(.147,.414,age) if toss else .0
	var swing:Vector3=b.hip+Vector3(.406,.422,.07)
	swing.y=lerpf(swing.y,.112,fall)
	var back:Vector3=b.hip+Vector3(-.371,.351,.039)
	back.y=lerpf(back.y,.112,fall)
	var lapel:Vector3=pair.shoulder(b,1,r)+Vector3(.047,-.032,-.097)
	return [swing,lapel,catch,back]

func contact(p,host:bool,frame:Transform3D,a,b,age:float) -> void:
	var local:=frame.basis.orthonormalized()
	if host:
		if follow>.0:
			# Carry both hands down in front of the body on release.
			# Returning straight to a high guard while leaning over the
			# opponent would put an elbow behind the shoulder.
			var post:=follow*smoothstep(.022,.143,age)
			p.hand[0]=p.hand[0].lerp(frame*(a.hip+Vector3(-.143,.186,.564)),post)
			p.hand[1]=p.hand[1].lerp(frame*(a.hip+Vector3(.201,.204,.486)),post)
			p.elbow[0]=p.elbow[0].lerp(local*Vector3(-.854,-.751,-.25),post)
			p.elbow[1]=p.elbow[1].lerp(local*Vector3(.787,-.724,-.29),post)
		if lock<=.0:return
		p.hand[1]=p.hand[1].lerp(frame*(b.foot[0]+Vector3(.026,-.055,-.05)),lock)
		p.palm[1]=local*Vector3(-.55,.75,.127)*lock
		p.elbow[1]=p.elbow[1].lerp(local*Vector3(.578,-.914,-.46),lock)
		p.fist[1]=lerpf(p.fist[1],.488,lock)
	elif carry>.0:
		# The leg begins at the current kick, even on a very late
		# input. Do not mix the neutral stance into this trajectory.
		p.foot[0]=p.foot[0].lerp(frame*b.foot[0],carry)
		p.raised[0]=true
		p.knee[0]=p.knee[0].lerp(local*Vector3(.345,.969,-.45),carry)
		p.toe[0]=p.toe[0].slerp(local*Basis(Y,PI-.34)*Basis(X,-.331),lock)
