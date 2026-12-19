extends RefCounted
const Geo=preload("res://geometry.gd")
const DARK=Color("17202a")
const STEEL=Color("36444c")
const BRASS=Color("d7a95e")
const SCARLET=Color("b43823")
const SKIN=Color("cc9269")
const LEATHER=Color("614033")

static func rifle(g,p:Vector3,b:Basis):
	g.origin=p
	g.frame=b
	g.box(Vector3(.0,.0,-.09),Vector3(.094,.135,.52),DARK)
	g.box(Vector3(0,.033,-.4),Vector3(.117,.096,.38),Color("526054"))
	g.box(Vector3(0,-.15,-.075),Vector3(.075,.2,.12),STEEL,Basis(Vector3.RIGHT,.14))
	g.box(Vector3(0,-.1,.12),Vector3(.069,.17,.078),DARK,Basis(Vector3.RIGHT,-.23))
	g.box(Vector3(0,-.033,.32),Vector3(.08,.1,.33),Color("485346"))
	g.box(Vector3(0,-.061,.5),Vector3(.097,.164,.045),DARK)
	for i in 15: g.box(Vector3(0,.085,-.55+i*.038),Vector3(.088,.027,.02),STEEL)
	g.tube(Vector3(0,.04,-.57),Vector3(0,.04,-.92),.032,.025,STEEL)
	g.tube(Vector3(0,.04,-.88),Vector3(0,.04,-1.1),.047,.047,DARK)
	for z in [-.21,.03]:
		g.box(Vector3(0,.14,z),Vector3(.078,.14,.048),DARK)
		g.tube(Vector3(0,.2,z),Vector3(0,.2,z+.04),.089,.089,STEEL,16)
	g.tube(Vector3(0,.2,-.43),Vector3(0,.2,.19),.072,.072,DARK,16)
	g.tube(Vector3(0,.2,.1),Vector3(0,.2,.23),.088,.095,STEEL,16)
	g.tube(Vector3(0,.2,.23),Vector3(0,.2,.242),.089,.089,DARK,16)
	g.tube(Vector3(0,.2,.242),Vector3(0,.2,.244),.069,.069,Color("295665"),16)
	g.tube(Vector3(0,.2,-.32),Vector3(0,.2,-.48),.075,.109,STEEL,16)
	g.tube(Vector3(0,.2,-.49),Vector3(0,.2,-.47),.11,.11,BRASS,16)
	g.tube(Vector3(0,.2,-.49),Vector3(0,.2,-.495),.096,.096,DARK,16)
	g.tube(Vector3(0,.23,-.1),Vector3(0,.32,-.1),.048,.048,STEEL,12)
	g.tube(Vector3(.04,.2,-.1),Vector3(.124,.2,-.1),.054,.054,STEEL,12)
	for i in 6: g.box(Vector3(.06,.03,-.22-i*.056),Vector3(.008,.043,.032),DARK)
	g.at(Vector3.ZERO)

static func hands(parent):
	var g=Geo.new()
	rifle(g,Vector3.ZERO,Basis.IDENTITY)
	g.beam(Vector3(-.47,-.37,.24),Vector3(-.066,-.061,-.38),.122,Color("455346"))
	g.beam(Vector3(-.148,-.121,-.28),Vector3(-.037,-.04,-.41),.125,DARK)
	g.beam(Vector3(.024,-.13,.13),Vector3(.19,-.32,.42),.15,Color("455346"))
	return g.build(parent,false,"Marksman rifle")

static func person(parent,role:String,c:Color):
	var rig=Node3D.new()
	parent.add_child(rig)
	var g=Geo.new()
	var op=role=="player"
	var guard=role=="guard"
	var noble=role=="noble"
	var torso=Color("35483e") if op else c
	var belt=Color("283133") if op else LEATHER
	g.tube(Vector3.UP*.86,Vector3.UP*1.43,.217,.276,torso,8)
	g.tube(Vector3.UP*.94,Vector3.UP*1.04,.248,.239,belt)
	g.box(Vector3(0,.99,-.236),Vector3(.119,.074,.039),BRASS)
	g.tube(Vector3.UP*1.41,Vector3.UP*1.55,.134,.138,SKIN)
	g.tube(Vector3.UP*1.5,Vector3.UP*1.76,.129,.164,SKIN)
	g.tube(Vector3.UP*1.72,Vector3.UP*1.84,.171,.117,DARK)
	for s in [-1,1]:
		g.box(Vector3(s*.064,1.667,-.143),Vector3(.053,.021,.015),DARK)
		g.beam(Vector3(s*.165,1.433,-.166),Vector3(-s*.146,1.075,-.218),.046,BRASS if noble else belt)
	if op:
		var cloth=Color("2c3b38")
		g.tube(Vector3.UP*1.52,Vector3.UP*1.616,.148,.166,DARK)
		g.tube(Vector3.UP*1.70,Vector3.UP*1.866,.216,.168,cloth)
		g.tube(Vector3.UP*1.866,Vector3.UP*1.937,.168,.051,cloth)
		g.tube(Vector3(0,1.5,.067),Vector3(0,1.77,.04),.182,.183,cloth,10)
		for s in [-1,1]:
			g.beam(Vector3(s*.153,1.77,-.118),Vector3(s*.162,1.5,-.025),.092,cloth)
			g.box(Vector3(.239*s,.93,0),Vector3(.108,.2,.147),LEATHER)
		g.tube(Vector3.UP*1.39,Vector3.UP*1.535,.33,.198,SCARLET)
		g.tube(Vector3.UP*1.467,Vector3.UP*1.488,.272,.268,Color("70201b"))
		for j in range(-3,4):
			var x=j*.107
			var e=.75-absf(x)*.47+sin(j*28)*.064
			var a=Vector3(x,1.423,.284-absf(x)*.48)
			var b=Vector3(x*1.16,e,.39-absf(x)*.31)
			g.beam(a,b,.119,cloth.lightened((j+3)*.012),.093)
			g.beam(b,b+Vector3.UP*.027,.112,BRASS,.097)
		g.beam(Vector3(-.18,1.445,.21),Vector3(-.315,.88,.383),.106,SCARLET,.05)
		rifle(g,Vector3(0,1.065,.433),Basis(Vector3.BACK,-.58)*Basis(Vector3.RIGHT,PI/2))
	elif guard:
		g.tube(Vector3.UP*1.72,Vector3.UP*1.91,.222,.07,DARK)
		g.tube(Vector3.UP*1.721,Vector3.UP*1.753,.222,.222,BRASS)
		g.tube(Vector3.UP*1.9,Vector3.UP*2.09,.052,.019,SCARLET)
		g.tube(Vector3.UP*1.061,Vector3.UP*1.363,.249,.295,STEEL)
		for i in 4:
			var r=.254+i*.012
			g.tube(Vector3.UP*(1.07+i*.079),Vector3.UP*(1.092+i*.079),r,r,BRASS if i==3 else DARK)
		g.beam(Vector3(.38,.05,-.16),Vector3(.38,2.34,-.16),.046,LEATHER)
		g.tube(Vector3(.38,2.33,-.16),Vector3(.38,2.67,-.16),.096,0,Color("bdccd4"))
		g.tube(Vector3(.38,2.08,-.16),Vector3(.38,2.31,-.16),.087,.039,SCARLET)
	else:
		g.tube(Vector3.UP*.26,Vector3.UP*.969,.332,.213,c)
		g.tube(Vector3.UP*.262,Vector3.UP*.305,.334,.33,BRASS if noble else belt)
		if noble:
			g.box(Vector3(0,1.842,0),Vector3(.315,.235,.31),DARK)
			g.box(Vector3(0,1.898,0),Vector3(.806,.046,.089),DARK)
			g.box(Vector3(0,1.858,-.161),Vector3(.076,.076,.019),BRASS)
			g.box(Vector3(0,1.243,-.258),Vector3(.211,.21,.026),BRASS)
		else:
			g.tube(Vector3.UP*1.766,Vector3.UP*2.012,.42,.041,Color("c59558"))
	var body=g.build(rig)
	var legs=[]
	var arms=[]
	for side in [-1,1]:
		g=Geo.new()
		g.beam(Vector3.ZERO,Vector3(0,-.694,0),.17,cloth_color(op))
		g.box(Vector3(0,-.619,0),Vector3(.18,.286,.191),belt)
		g.box(Vector3(0,-.78,-.045),Vector3(.19,.14,.301),DARK)
		var leg=g.build(rig)
		leg.position=Vector3(side*.123,.85,0)
		legs.append(leg)
		g=Geo.new()
		g.tube(Vector3.ZERO,Vector3(side*.056,-.435,0),.138,.106,torso)
		g.tube(Vector3(side*.056,-.395,0),Vector3(side*.056,-.566,-.098),.106,.078,belt)
		g.box(Vector3(side*.055,-.577,-.106),Vector3(.133,.158,.125),DARK if op else SKIN)
		if guard or op:
			g.tube(Vector3.UP*.035,Vector3.DOWN*.148,.126,.164,STEEL if guard else belt)
			g.tube(Vector3.DOWN*.152,Vector3.DOWN*.172,.166,.166,BRASS)
		var arm=g.build(rig)
		arm.position=Vector3(.286*side,1.373,0)
		arms.append(arm)
	return {"node":rig,"body":body,"legs":legs,"arms":arms,"stride":0.0}

static func cloth_color(op): return Color("495547") if op else Color("35313a")

static func animate(rig,ds:float,crouch:=false):
	rig.stride+=ds*3.7
	var swing=sin(rig.stride)*.51 if ds>0 else 0.
	for i in 2:
		var s=1 if i==0 else -1
		rig.legs[i].rotation.x=s*swing
		rig.arms[i].rotation.x=-s*swing*.67+.09
	rig.node.scale.y=.66 if crouch else 1.
	rig.body.position.y=abs(swing)*.056
