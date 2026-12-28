extends Node3D
## Three crosses picked out in red on the last sack. This is the same
## seam on the carter's load, in the yard and on the barrow for the mill.
const Props := preload("res://game/sets/props.gd")
const OAK := "794324"
const RED := "c02016"
var body := StaticBody3D.new()
var p := Props.new()

func load_up(where: Vector3, turn: float, kind: String, short: bool) -> void:
	position = where
	rotation.y = turn
	var shape := BoxShape3D.new()
	var box := CollisionShape3D.new()
	var front:=0.
	match kind:
		"cart":
			_cart()
			shape.size=Vector3(1.41,1.16,1.98)
			front=.75
			_sack(Vector3(.31,front,.62),true)
			for i in 5: _sack(Vector3(-.295 if i%2==0 else .306,front,.62-.61*floorf(i*.5)),false)
		"mill":
			_barrow()
			shape.size=Vector3(.85,.8,1.13)
			_sack(Vector3(0,.482,.177),true)
		"yard":
			shape.size=Vector3(1.18,.57 if short else 1.21,1.05)
			for side: float in [-.3,.3]:
				_sack(Vector3(side,.032,-.275),false)
				_sack(Vector3(side,.032,.28),side<0)
			if not short:
				_sack(Vector3(.23,.61,-.17),false)
				_sack(Vector3(-.24,.61,.15),true)
	p.build(self)
	p=null
	body.collision_layer=1
	body.collision_mask=0
	add_child(body)
	body.add_child(box)
	box.shape=shape
	box.position.y=shape.size.y*.5

func _sack(foot:Vector3, marked:bool) -> void:
	var light: String = "d2ac71" if marked else "b59161"
	var dark: String = "ad7e4b" if marked else "966637"
	p.oval(foot+Vector3(0,.266,0),Vector3(.287,.34,.286),light,Vector3(.05,0.,-.09),24)
	p.oval(foot+Vector3(0,.091,.017),Vector3(.272,.146,.264),light,Vector3(-.03,0,.03),18)
	p.cone(foot+Vector3(.02,.477,0),foot+Vector3(.063,.6,-.013),.203,dark,.22,15)
	p.cone(foot+Vector3(.061,.571,-.013),foot+Vector3(.068,.686,-.007),.055,light,2.41,11)
	for i in 3: p.disc(foot+Vector3(.063,.577+i*.011,-.013),.081,.008,"705129")
	for side: float in [-1.,1.]:
		p.cone(foot+Vector3(.069,.612,.07),foot+Vector3(.069+.065*side,.5,.18),.006,"76522d")
		p.cone(foot+Vector3(.069+.065*side,.5,.18),foot+Vector3(.089+.08*side,.38,.249),.006,"76522d")
	# Lay the cotton on the curved surface instead of drawing a flat patch.
	for i in 18:
		var a:=_seam(foot,-.56+i*.064,-.011)
		var b:=_seam(foot,-.56+i*.064+.06,.011)
		p.cone(a,b,.004,dark)
	if not marked:return
	for i in 3:
		var f: float = .35*(i-1)
		for side:float in [-1.,1.]:
			for j in 5:
				var x1:=f-.108+.0432*j
				var x2:=x1+.0432
				p.cone(_seam(foot,x1,(x1-f)*.314*side),_seam(foot,x2,(x2-f)*.314*side),.009,RED,1.,8)

func _seam(foot:Vector3, t:float, height:float)-> Vector3:
	var y:=.293+height
	var front:=sqrt(maxf(.0,1.-pow((y-.266)/.34,2.)))
	return foot+Vector3(.286*front*sin(t),y,.287*front*cos(t)+.005)

func _wheel(hub:Vector3,r:float) -> void:
	p.disc(hub,r-.029,.034,OAK,Vector3(0,0,PI*.5))
	p.disc(hub,r-.002,.011,"40382e",Vector3(0,0,PI*.5))
	for i in 10:
		var a := TAU*i/10.
		p.cone(hub,hub+Vector3(0,sin(a),cos(a))*(r-.041),.022,"965d30",.63,7)
	p.cone(hub-Vector3(.106,0,0),hub+Vector3(.106,0,0),.074,"b77948",1.,12)
	p.cone(hub-Vector3(.112,0,0),hub+Vector3(.112,0,0),.035,"544d42",1.,12)

func _cart() -> void:
	for x: float in [-.71,.71]: _wheel(Vector3(x,.44,0),.451)
	for i in 10:
		p.box(Vector3(1.26,.08,.199),Vector3(0,.71,(i-4.5)*.2),"a96a3c" if i%3 else "9b6339")
	p.cone(Vector3(-.8,.45,0),Vector3(.8,.45,0),.058,OAK)
	for sign_:float in [-1.,1.]:
		var x:=sign_*.53
		p.box(Vector3(.091,.136,2.11),Vector3(x,.63,0),OAK)
		p.box(Vector3(.081,.141,.17),Vector3(x,.502,0),"583926")
		p.bar(Vector3(x,.635,-.62),Vector3(x*.88,.432,-2.13),.063,.063,"8e582e")
		p.cone(Vector3(x,.58,.65),Vector3(x,.009,.76),.046,OAK)
		for i in 3:
			p.box(Vector3(.06,.59,.06),Vector3(.596*sign_,.961,.922*(i-1)),OAK)
			p.box(Vector3(.071,.064,.072),Vector3(.596*sign_,1.22,.922*(i-1)),"453128")
		for i in 2:
			p.box(Vector3(.045,.092,2.015),Vector3(.65*sign_,.91+i*.207,0),"996536")
	p.box(Vector3(1.31,.068,.061),Vector3(0,.811,.972),"805538")
	for x:float in [-.48,0.,.48]:
		p.cone(Vector3(x,.82,.997),Vector3(x,.82,1.012),.012,"302923")

func _barrow() -> void:
	_wheel(Vector3(0,.312,-.54),.32)
	for i in 6: p.box(Vector3(.8,.045,.146),Vector3(0,.46,(i-2.5)*.148),"a8793d" if i%2 else "895528")
	for side: float in [-1.,1.]:
		p.bar(Vector3(side*.19,.294,-.593),Vector3(side*.33,.613,1.19),.057,.056,OAK)
		p.cone(Vector3(side*.286,.506,.345),Vector3(side*.324,.009,.365),.035,OAK)
		p.box(Vector3(.048,.116,.978),Vector3(side*.39,.537,0),"845835")
