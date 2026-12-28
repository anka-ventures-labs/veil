extends RefCounted
## Carry the force of a hit into the loose body. Speeds are in world
## space. Limbs give up tension in stages, well before coming to rest.
var fold:=.0
var turn:=.0
var heave:=.0
var knocked_low:=.0
var drop:=.0

# Give the skeleton one linear and one angular impulse. Independent
# impulses at both fists used to spin a straight punch into a face plant.
func balance(fall,push:Vector3,where:Vector3) -> void:
	var centre:Vector3=fall.at[fall.P]
	var offset:=where-centre
	var line:=push*Vector3(1.,0.,1.)
	var way:=line.normalized()
	var force:=minf(line.length()*.241,1.18)
	var across:Vector3=(fall.at[fall.SL]-fall.at[fall.SR]).normalized()
	var near:=signf(across.dot(offset))
	if absf(across.dot(offset))<.041:near=signf(across.dot(way))
	if near==.0:near=1.
	var low:=1.-smoothstep(-.52,-.173,offset.y)
	var high:=smoothstep(.235,.529,offset.y)
	var upper:=smoothstep(1.12,1.94,push.y)
	var hammer:=smoothstep(.44,1.41,-push.y)*(1.-low)
	var angle:=clampf(offset.cross(way).y*6.15,-1.85,1.85)
	turn=near
	heave=upper
	knocked_low=low
	drop=hammer
	fold=(1.-maxf(high,low))*.85+hammer*.59
	var drive:=lerpf(2.426,1.69,high)*force
	var pitch:=lerpf(.672,3.117,high)*force
	var lift:=push.y*.737-.51*(1.-high)
	var spin:=Vector3.UP.cross(way)*pitch+Vector3.UP*angle*force
	spin+=way*(near*(.51+hammer*.86)*force)
	var translation:Vector3=fall.drift*.574+way*drive+Vector3.UP*lift
	for i in fall.at.size():
		var radius:Vector3=fall.at[i]-centre
		var side:=clampf(radius.dot(across)*near*5.,-1.,1.)
		var base:=1.-smoothstep(-.62,.016,radius.y)
		var v:Vector3=translation+spin.cross(radius)
		if i in [fall.AL,fall.AR]:
			v=v.lerp(fall.drift*.3+way*maxf(.0,drive-pitch*.715),.88)
			v.y=maxf(.0,upper*(.497+side*.35)-hammer*.86)
		elif i in [fall.KL,fall.KR]:
			v-=way*(1.67-side*.74)*force
			v.y-=.62+hammer
		elif i in [fall.EL,fall.ER,fall.WL,fall.WR]:
			var hand:bool=i in [fall.WL,fall.WR]
			# Hands trail a driven chest and open when the shoulders hit.
			v=v.lerp(fall.drift,.81 if hand else .49)
			v+=across*near*side*(.744 if hand else .563)*force
			v.y+=.17+upper*.871 if hand else -.88
		elif i in [fall.H,fall.N]:
			v+=way*(.97 if i==fall.H else .41)*high
			v.y+=.386*upper
		if low>.0:
			var whip:Vector3=way*(base*(3.86+side*.984)-1.276)+Vector3.UP*(2.66*base-.66)
			v=v.lerp(whip,low*.89)
			if i in [fall.WL,fall.WR]:v-=way*(1.69-side*.67)*low
		fall.was[i]=fall.at[i]-v.limit_length(7.5)*fall.STEP

# Elbows trail the fists. One knee folds before the other.
# Only resist extension, never make the leg open from a crouch.
func relax(fall) -> void:
	var t:float=fall.time
	if t>=.636:return
	for left in [true,false]:
		var side:=1. if left else -1.
		var near:=maxf(.0,side*turn)
		var hip:int=fall.HL if left else fall.HR
		var foot:int=fall.AL if left else fall.AR
		var shoulder:int=fall.SL if left else fall.SR
		var hand:int=fall.WL if left else fall.WR
		var knee:=smoothstep(.016,.171+near*.098,t)*(1.-smoothstep(.275,.605,t))
		var crumple:float=(.146+.059*fold+.072*drop)*knee
		var knee_limit:=.718-crumple*(1.-.857*near)*(1.-knocked_low)
		var elbow:float=.529-(.081+.089*heave+.07*near)*(1.-smoothstep(.066,.376,t))
		limit(fall,hip,foot,knee_limit)
		limit(fall,shoulder,hand,elbow)

func limit(fall,first:int,last:int,dist:float) -> void:
	var d:float=fall.at[first].distance_to(fall.at[last])
	if d>dist:fall._hold(first,last,lerpf(d,dist,.184))
