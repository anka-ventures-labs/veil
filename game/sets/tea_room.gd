extends "res://game/sets/ford_table.gd"
## Su reserves the middle chair by leaving one bowl turned over. Find
## the same place each time the case comes back to the teahouse.
var _filled:Node3D
var _reserved:Node3D
var _steam_trail:MeshInstance3D


func _kitchen() -> void:
	var house:=Props.new()
	var timber:="4d2119"
	var edge:="9e5829"
	var wall:="282322"
	var bronze:="c58b4d"
	var far:="718994"
	for i in range(-10,11):
		house.box(Vector3(9,.07,.37),Vector3(0,-.035,i*.371),"63381f" if i%3 else "6e4027")
	house.box(Vector3(9,.1,8),Vector3(0,3.47,0),"241c16")
	for side:float in [-1.,1.]:
		house.box(Vector3(9,3.6,.08),Vector3(0,1.72,side*3.84),far)
		house.box(Vector3(.08,3.6,8),Vector3(side*4.15,1.72,0),wall)
		for x:float in [-3.15,-1.05,1.05,3.15]:
			house.box(Vector3(2.08,.81,.07),Vector3(x,.4,side*3.74),timber)
			house.box(Vector3(2.1,.068,.34),Vector3(x,.87,side*3.71),edge)
			house.box(Vector3(2.04,.54,.09),Vector3(x,2.94,side*3.7),timber)
			for j in range(-4,5):
				house.box(Vector3(.039,1.94,.047),Vector3(x+j*.207,1.79,side*3.66),"45271e")
			for j:float in [1.04,1.45,1.55,2.23,2.34,2.58]:
				house.box(Vector3(2,.04,.043),Vector3(x,j,side*3.64),timber)
			for j in range(-2,3):
				for sign_:float in [-1.,1.]:
					house.box(Vector3(.037,.31,.032),Vector3(x+j*.41,2.83,side*3.64),bronze,Vector3(0,0,sign_*.73))
		for i in range(-2,3):
			var post:=Vector3(i*2.05,0,side*3.47)
			house.cone(post,post+Vector3.UP*3.44,.111,timber,.94,18)
			for hi:float in [.21,2.53,2.62,3.04]:
				house.disc(post+hi*Vector3.UP,.113,.012,bronze)
			house.box(Vector3(.103,.127,7.2),Vector3(i*2.05,3.31,0),"43221b")
		for j in 2:
			var shelf:=Vector3(3.91*side,0,2.1*j-1.14)
			for n in range(4):
				var y:=.41+n*.535
				house.box(Vector3(.47,.065,2.01),shelf+Vector3.UP*y,timber)
				house.box(Vector3(.024,.018,2.02),shelf+Vector3(-side*.24,y,0),bronze)
				for i in 5:
					var p:=shelf+Vector3(-side*.044,y+.037,(i-2)*.389)
					var glaze:String=["46615a","b59862","598a82","d4b480","7d4326"][(i+n+j)%5]
					house.cone(p,p+Vector3.UP*.231,.093,glaze,1.33,16)
					house.cone(p+Vector3.UP*.231,p+Vector3.UP*.32,.124,glaze,.58,16)
					house.disc(p+Vector3.UP*.318,.075,.01,"9c763e")
					house.cone(p+Vector3.UP*.313,p+Vector3.UP*.356,.079,"462921",1.1,14)
					house.box(Vector3(.009,.139,.064),p+Vector3(-side*.121,.161,0),"ac4426",Vector3(0,0,.135*side))
		for x:float in [-2.92,-1.6,1.6,2.92]:
			var where:=Vector3(x,2.29+absf(x)*.102,side*2.29)
			_lantern(house,where)
		_table_beyond(house,Vector3(side*2.42,0,-1.25))
		_table_beyond(house,Vector3(side*2.64,0,1.52))
	house.build(self)
	Props.lamp(self,Vector3(0,2.33,-2.81),"84b9ff",5.4,1.05)
	Props.lamp(self,Vector3(3,2.38,0),"ffc287",3.55,.82)
	Props.lamp(self,Vector3(-3,2.38,0),"ffc287",3.55,.82)


func _table_beyond(p: RefCounted, at: Vector3) -> void:
	p.box(Vector3(1.27,.077,.84),at+Vector3.UP*.767,"835133")
	for x:float in [-.55,.55]:
		for z:float in [-.34,.34]:
			p.box(Vector3(.065,.74,.065),at+Vector3(x,.37,z),"592f21")
	p.cone(at+Vector3.UP*.805,at+Vector3.UP*.91,.049,"9ca786",1.6,16)
	p.cone(at+Vector3(-.24,.805,.035),at+Vector3(-.24,.91,.035),.053,"aab99e",1.43,16)
	for s:float in [-.67,.67]:
		p.box(Vector3(.994,.112,.26),at+Vector3(0,.423,s),"884724")
		for x:float in [-.41,.41]:
			p.box(Vector3(.09,.41,.148),at+Vector3(x,.206,s),"682f1e")


func _lantern(p:RefCounted,at:Vector3)->void:
	p.cone(at+Vector3.UP*.21,Vector3(at.x,3.45,at.z),.009,"2e221a")
	p.oval(at,Vector3(.207,.297,.207),"cb4823")
	for j in range(-5,6):
		var r:=.209*sqrt(1.-pow(j*.05/.297,2.))
		p.disc(at+Vector3.UP*j*.05,r,.004,"8a311e")
	for s:float in [-1.,1.]:p.cone(at+Vector3.UP*.259*s,at+Vector3.UP*.308*s,.112,"452514",1.12,16)
	p.cone(at-Vector3.UP*.31,at-Vector3.UP*.51,.016,"c89051",1.65,13)


func _cup(at:Vector3,glaze:String,inverted:=false)->Node3D:
	var p:=Props.new()
	p.cone(Vector3.UP*.009,Vector3.UP*.03,.037,glaze,1.24,32)
	p.cone(Vector3.UP*.03,Vector3.UP*.094,.046,glaze,1.57,32)
	p.disc(Vector3.UP*.094,.07,.004,"ccac6d")
	p.disc(Vector3.UP*.082,.066,.0019,"e9d9ad")
	p.disc(Vector3.UP*.01,.034,.006,"bacaaf")
	p.disc(Vector3.UP*.011,.043,.0028,"4c7979")
	for i in 14:
		var a:=TAU*float(i)/14.
		var off:=Vector3(.058,.059,0).rotated(Vector3.UP,a)
		p.oval(off,Vector3(.002,.012,.007),"164d57",Vector3(0,a,0),8)
	if not inverted:
		p.cone(Vector3.UP*.094,Vector3.UP*.096,.066,"804324",1.,32)
		p.disc(Vector3.UP*.096,.064,.0015,"bf8b53")
	return p.build(self,at+Vector3.UP*.097 if inverted else at,Vector3(PI if inverted else 0.,0,0))


func _service(id:String)->void:
	# Same glaze and screen direction on each visit, even in the insert.
	var brush:=Props.new()
	var tray:=Props.new()
	tray.box(Vector3(.703,.024,.318),Vector3(.015,.012,.355),"4a211b")
	tray.box(Vector3(.665,.007,.288),Vector3(.015,.025,.355),"6b3527")
	for z:float in [.196,.51]:
		tray.box(Vector3(.701,.019,.009),Vector3(.015,.031,z),"ae7346")
	tray.build(self,Vector3.UP*TOP)
	_reserved=_cup(Vector3(.144,TOP+.031,.351),"b4d6cf",true)
	_filled=_cup(Vector3(.144,TOP+.031,.351),"b4d6cf")
	_filled.visible=false
	_cup(Vector3(-.56,TOP,.07),"86ab9e")
	_cup(Vector3(.57,TOP,.041),"8ba99e")
	# An earthen teapot with a bamboo handle and gold repair.
	for side:float in [-1.,1.]:
		var a:=Vector3(.132*side,.084,0)
		brush.cone(a,a+Vector3(-.016*side,.146,0),.0065,"bf935a")
		for i in 3:brush.disc(a+Vector3(-.002*side,.013+i*.008,0),.008,.003,"644229")
	brush.cone(Vector3(-.115,.228,0),Vector3(.115,.228,0),.008,"bf935a")
	brush.cone(Vector3(-.082,.228,0),Vector3(.082,.228,0),.014,"5a3520")
	brush.oval(Vector3(0,.075,0),Vector3(.136,.078,.123),"843626")
	brush.cone(Vector3(0,.02,0),Vector3(0,.006,0),.091,"492922",.9,28)
	brush.disc(Vector3(0,.137,0),.083,.006,"57281f")
	brush.cone(Vector3(0,.137,0),Vector3(0,.159,0),.086,"944832",.31,26)
	brush.oval(Vector3(0,.166,0),Vector3(.019,.016,.019),"9d4831")
	brush.cone(Vector3(.071,.049,.05),Vector3(.171,.094,.104),.037,"85442c",.61,18)
	brush.cone(Vector3(.172,.094,.104),Vector3(.197,.142,.117),.024,"984530",.78,16)
	brush.cone(Vector3(.153,.074,.065),Vector3(.195,.141,.118),.013,"351e1b")
	brush.build(self,Vector3(-.164,TOP+.032,.34),Vector3(0,-.14,0))
	# The clerk’s pencilled leaf is visible under the seal only after the climb.
	if id=="end_teahouse": _order(.14,-.13,true)
	elif id=="end_back_way": _drawing()
	elif id=="end_second_column": _ledger()
	elif id=="end_strings": _strings()
	elif id.begins_with("end_stroke_"): _two_signatures()
	elif id.begins_with("end_last_cup"):
		_letter(Vector3(.108,TOP+.032,.246))
		_thread(Vector3(.343,TOP+.006,-.21))
	elif id.begins_with("end_empty_granary"): _two_signatures(true)
	_steam.shader=preload("res://game/sets/steam.gdshader")
	_steam_trail=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2(.18,.26)
	_steam_trail.mesh=q
	_steam_trail.material_override=_steam
	_steam_trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam_trail.position=Vector3.UP*.215
	_filled.add_child(_steam_trail)


func show_shot(what: Dictionary, k:float, dt:float)->void:
	super.show_shot(what,k,dt)
	if not _filled:return
	if what.has("tea"):
		_filled.visible=what.tea
		_reserved.visible=not what.tea


func _stroke(p:RefCounted, a:Vector2, b:Vector2, tint:="38312b",width:=.0025)->void:
	p.bar(Vector3(a.x,.003,a.y),Vector3(b.x,.003,b.y),width,.00085,tint,Vector3.UP)


func _stick(p:RefCounted, base: Vector2, scale_: float, angle: float)->void:
	var chin:=base+Vector2(.0,-.121).rotated(angle)*scale_
	var centre:=chin+Vector2(.0,-.025).rotated(angle)*scale_
	var hip:=base+Vector2(.0,-.057).rotated(angle)*scale_
	_stroke(p,chin,hip)
	for side:float in [-1.,1.]:
		_stroke(p,hip,base+Vector2(.029*side,.0).rotated(angle)*scale_)
		_stroke(p,chin.lerp(hip,.22),chin+Vector2(.047*side,-.004).rotated(angle)*scale_)
		var dot:=centre+Vector2(.008*side,.0).rotated(angle)*scale_
		_stroke(p,dot,dot+Vector2(.0,.005), "39241a",.0033)
	var last:=centre+Vector2(.021,0)*scale_
	for i in range(1,19):
		var end:=centre+Vector2(.021+.001*sin(5.*i),0).rotated(i*TAU/18.)*scale_
		_stroke(p,last,end)
		last=end
	_stroke(p,centre+Vector2(-.005,.011).rotated(angle)*scale_, centre+Vector2(.006,.012).rotated(angle)*scale_, "63362b",.0019)


func _drawing()->void:
	var p:=Props.new()
	p.box(Vector3(.39,.002,.346),Vector3.ZERO,"d8b778")
	p.box(Vector3(.003,.0005,.341),Vector3(.037,.001,0),"b08e5c")
	_stick(p,Vector2(.01,.149),1.21,-.07)
	_stick(p,Vector2(-.057,.025),.69,-.39)
	_stick(p,Vector2(.07,.02),.66,.33)
	# A child's cart, one wheel larger than the other.
	for x:float in [-.146,-.085]:
		p.disc(Vector3(x,.002,.119),.027 if x<-.1 else .021,.0016,"645036")
	_stroke(p,Vector2(-.174,.093),Vector2(-.033,.093))
	_stroke(p,Vector2(-.174,.093),Vector2(-.187,.06))
	_stroke(p,Vector2(-.187,.06),Vector2(-.106,.06))
	p.build(self,Vector3(.038,TOP+.004,-.027),Vector3(0,-.083,0))


func _ledger()->void:
	var p:=Props.new()
	p.box(Vector3(.558,.036,.337),Vector3.ZERO,"333630")
	p.box(Vector3(.546,.034,.329),Vector3.UP*.013,"d7c49e")
	for x:float in [-.126,.126]:
		p.box(Vector3(.244,.002,.318),Vector3(x,.031,0),"e8d0a0")
		for i in range(-3,4):
			p.box(Vector3(.0015,.001,.301),Vector3(x+i*.032,.033,0),"ae663d")
			for n in 10:
				var at:=Vector3(x+i*.032+.012,.033,n*.026-.14)
				for j in 4:
					var bar:=Vector3((j-1)*.0022,.0,.002*j)
					p.box(Vector3(.0017,.001,.010),at+bar,"46403a",Vector3(0,[.14,.93,1.57,-.45][(n+i+3+j)%4],0))
	var wheel:=Vector3(.041,.034,.116)
	p.disc(wheel,.039,.0028,"6a4c37")
	for i in 8:p.cone(wheel,wheel+Vector3(.04,0,0).rotated(Vector3.UP,i*PI/4),.0014,"6a4c37")
	p.build(self,Vector3(.0,TOP+.019,-.006),Vector3(0,.035,0))


func _strings()->void:
	var p:=Props.new()
	p.box(Vector3(.298,.007,.239),Vector3.ZERO,"9f3725")
	for i in 6:
		p.disc(Vector3(.005*i,.007+i*.002,0),.09-i*.004,.002,"eed8a8")
	p.box(Vector3(.043,.028,.025),Vector3(.014,.008,.083),"ba5c26")
	p.build(self,Vector3(.081,TOP+.005,-.032),Vector3(0,.319,0))



## An old receipt and the order from Last Well. Su recognizes the pen
## lifting twice at the end of the same word on two otherwise unrelated pages.
func _two_signatures(grain := false) -> void:
	for copy in 2:
		var sheet := Props.new()
		var faded := copy == 0
		sheet.box(Vector3(.262,.004,.342),Vector3.ZERO,"cba571" if faded else "eed4a0")
		for x: float in [-.122, .122]:
			_stroke(sheet,Vector2(x,-.162),Vector2(x,.162),"ad6244",.0011)
		if not grain:
			var mark := "973118" if faded else "a32b19"
			for n in 2:
				var size := .025-.004*n
				var corners := [Vector2(-size,-size),Vector2(size,-size),Vector2(size,size),Vector2(-size,size)]
				var o := Vector2(-.057,.102)
				for i in 4: _stroke(sheet,o+corners[i],o+corners[(i+1)%4],mark,.0021)
				for i in 3:
					var a := o + Vector2(-.014 + .012*i,-.014+.022*n)
					_stroke(sheet,a,a+Vector2(.006,.008),mark,.0034)
		var leaf := sheet.build(self,Vector3(-.14+copy*.28,TOP+.005,.006),Vector3(0,.046 if faded else -.031,0))

		if grain:
			_inscribe(leaf, preload("res://game/sets/grain_actual.svg") if faded else preload("res://game/sets/grain_empty.svg"))
		else:
			_inscribe(leaf, preload("res://game/sets/refund.svg") if faded else preload("res://game/sets/pay_order.svg"))
