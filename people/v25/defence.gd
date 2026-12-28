extends RefCounted
## The response comes from the line of the incoming move. A slip and
## a hop have the same input and protection as a sidestep. The body
## travels with the normal CharacterBody3D collision and floor checks.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const Pose = preload("res://people/v25/stance.gd")
var type := ""
var hand := 1.
var arrive := .184

func enter(clip: String, incoming: String, slip: float, until: float, around: bool) -> void:
	type = "back" if clip=="dodge" else "weave"
	hand = slip
	arrive = clampf(until, .113, .266)
	match incoming:
		"sweep_low": type = "skip"
		"bolt": type = "bolt"
		"side_kick","thrust","drive","axe_kick","high_lance": type = "outside"
		"hammer","overhand": type = "weave"
		"sickle","cut","twin": type = "under"
	if around: type = "circle"

func draw(p, elapsed: float, span: float) -> void:
	var t := elapsed / span
	var side := hand
	var left := int(side > 0.)
	var step := Pose.hold(t, .0, .324, .517, .997)
	var up := Pose.bell(t,.0,.166,.448)
	var push := Pose.bell(t,.006,.217,.623)
	var stop := Pose.bell(t,.455,.716,.947)
	var open := Pose.bell(t,.33,.582,.937)
	var lean := .233
	var shift := .156
	var turn := .453
	var go := .067
	var sink := .217
	var high := .037
	var skip := type=="skip"
	match type:
		"under":
			sink=.313
			lean=.469
			shift=.136
			turn=.765
			high=.186
		"bolt":
			# Pull the near shoulder clear as the opposite foot drives.
			# For a late input the head leads the hip out of the line.
			var lead:=clampf(arrive/span,.16,.41)
			step=Pose.hold(t,.0,lead,.58,.995)
			lean=-.215
			shift=.191
			turn=1.133
			sink=.142
			go=-.123
			high=.051
		"outside":
			lean=-.41
			sink=.079
			shift=.185
			turn=.82
			go=-.199
			high=.062
		"circle":
			lean=.394
			shift=.121
			sink=.233
			turn=1.237
			go=.159
		"back":
			lean=-.273
			sink=.119
			shift=.052
			turn=.218
			go=-.155
		"skip":
			sink=.026
			lean=-.126
			shift=.071
			turn=.273
			high=-.172
	var yaw:=side*(-turn*step+.221*stop)
	p.hip+=Vector3(side*shift*step, -sink*step-.069*up-.079*stop, go*step)
	p.pelvis*=Basis(Y,yaw*.614)
	p.chest=Basis(Z,-side*.275*step)*Basis(X,.171+lean*step+.198*stop)*Basis(Y,-.365+yaw)
	p.look=Basis(Y,.272*yaw)*Basis(X,.158+.239*push)*Basis(Z,-side*.22*step)
	p.support=1-left
	p.contact=.51*step
	for i in 2:
		var s:= 1. if i else -1.
		var far := i!=left
		var block := Vector3(side*shift + s*(.19 if far else .143),1.45-sink+high,.313 if far else .187)
		if type=="outside" and not far: block = Vector3(side*.483,1.238,.472)
		p.hand[i]=p.hand[i].lerp(block,step)
		p.hand[i]+=Vector3(s*.133,-.173,-.271)*open if far else Vector3(.0,-.041,.115)*stop
		p.fist[i]=.82-.497*open
		p.elbow[i].x+=s*.209*push
		p.foot[i].x+=side*(step*.135 if far else step*.287)
		p.foot[i].z+=step*(go-.18 if far else go+.133)
		p.foot[i].y+=.168*(stop if far else push)
		p.toe[i]*=Basis(Y,yaw*.429)
	if not skip:return
	# Lift the lead foot first. The second comes up under the hip just
	# before the sweep crosses. Both soles return before the chase.
	var air := Pose.bell(elapsed,.027,arrive,.377)
	p.flight = air
	p.hip.y+=.222*air
	p.chest*=Basis(X,.236*air)
	p.grounded=air<.02
	for i in 2:
		var lift:=Pose.bell(elapsed,.008 if i==left else .047,arrive,.332 if i==left else .376)
		p.foot[i].y+=lift*(.357 if i==left else .279)
		p.foot[i].z-=lift*(.148 if i==left else .228)
		p.toe[i]*=Basis(X,.739*lift)
		p.knee[i]=Vector3(.113 if i else -.29,.169,1.)
		p.raised[i]=lift>.021
		p.hand[i].y+=air*(.392 if i==left else -.082)
	p.contact=maxf(p.contact,air*.907)

# A fighter can see the entry. His near hand reaches for the advancing
# forearm, the other covers. A successful strike parts the guard before
# the pose receives any impact impulse.
static func read(p, who, source: Node3D, armed:=false) -> void:
	if not is_instance_valid(source) or source.dead or not source._flow: return
	var drive = source._flow
	if drive.opponent!=who or not drive.Book.BEATS.has(drive.form):return
	if drive.phase<=.09 or drive.phase>1.11 or source.global_position.distance_squared_to(who.global_position)>3.24:return
	var to:Vector3=who._world().affine_inverse()*source.global_position
	if to.z<.16:return
	var u:float=drive.phase
	var guard:=smoothstep(.091,.391,u)*(1.-smoothstep(.55,.923,u))
	var clear:=smoothstep(.339,.939,u)
	var s:=1. if drive.last_limb.begins_with("R") else -1.
	var arm:=int(s>0.)
	var low:bool=drive.last_zone=="body"
	# Retract the chin and pull the weapon out of the path of a high
	# entry. The attack is aimed at the resulting pose every frame.
	if not low:
		var chin:=smoothstep(.19,.726,u)
		p.hip.z-=.032*chin
		p.chest=Basis(X,-.061*chin)*p.chest
		p.look*=Basis(X,.118*chin)
	if armed:
		for i in 2:
			p.hand[i]+=Vector3(-.098,.072,-.144)*clear
		p.grip_dir[0]=Basis(X,-.564*clear)*p.grip_dir[0]
		if p.foregrip:p.grip_dir[1]=p.grip_dir[0]
		return
	p.hand[arm]+=Vector3(-.065*s,-.26 if low else .031,.078)*guard
	p.hand[arm]+=Vector3(.253*s,.061 if low else -.103,-.077)*clear
	p.hand[1-arm]+=Vector3(-.067*s,.061,-.087)*clear
	p.elbow[arm].x+=s*.491*clear
	p.fist[arm]=lerpf(p.fist[arm],.25,guard)
	p.palm[arm]=Z*guard
	p.hip.y-=.028*guard
	p.chest*=Basis(Y,-s*.138*clear)*Basis(X,.058*guard)
	p.look*=Basis(X,.12*guard)
