extends "res://game/sets/ford_table.gd"
## The back room of Lu's store. The lamp, seats and height of the
## table repeat the Tians' kitchen. The crop on the two pages matches
## the columns in the receipt that Tang and Su studied in Lingzhou.

func _kitchen() -> void:
	var p := Props.new()
	p.box(Vector3(7.7,.11,7.4), Vector3(0,-.056,0),"4d3b2c")
	for i in range(-11,12):
		p.box(Vector3(7.6,.13,.14),Vector3(0,3.05,i*.32),"513221")
		p.box(Vector3(.316,.005,7.4),Vector3(i*.32,0,0),"674831" if i%3 else "68452a")
	for s:float in [-1.,1.]:
		for j in 17:
			var h:=.096+j*.185
			var tone:String=["53372b","62432c","5a3a29"][j%3]
			p.box(Vector3(.1,.181,7.4),Vector3(3.8*s,h,0),tone)
			p.box(Vector3(7.72,.181,.1),Vector3(0,h,s*3.65),tone)
		for z:float in [-3.45,-1.8,0.,1.8,3.45]:
			var pt:= Vector3(s*3.6,0,z)
			p.cone(pt,pt+3.1*Vector3.UP,.129,"412415",1.,16)
			p.disc(pt+Vector3.UP*.12,.148,.18,"39291e")
		for x in [-1.63,0.,1.63]:
			p.box(Vector3(.17,3.1,.16),Vector3(x,1.54,3.52*s),"482e1e")
		# Slotted shutters on the side that faces the canal.
		for z in [-.79,.79]:
			p.box(Vector3(.066,1.46,1.43),Vector3(s*3.64,1.71,z),"6c8d9d")
			for i in range(-4,5):
				p.box(Vector3(.083,.051,1.46),Vector3(s*3.58,1.65+i*.154,z),"36251f")
				p.box(Vector3(.081,1.46,.037),Vector3(s*3.565,1.71,z+i*.14),"482a1a")
		for x in range(4):
			var at:=Vector3(s*(1.38+x*.5),0,-3.13+.103*sin(.83*x))
			var h:=.71+.076*(x%2)
			p.cone(at,at+h*Vector3.UP,.212,"ac885b",1.12,16)
			p.cone(at+h*Vector3.UP,at+(h+.135)*Vector3.UP,.238,"967149",.15,16)
			p.disc(at+Vector3.UP*(h+.126),.068,.035,"56291a")
			p.cone(at+(h+.14)*Vector3.UP,at+(h+.216)*Vector3.UP,.044,"bb9767",2.04,10)
			for a in [.25,.295]:
				p.disc(at+a*Vector3.UP,.227,.022,"564427")
		for i in range(-2,3):
			var pos:=Vector3(2.6*s,.49,i*.55+1.68)
			for j in range(4):
				var place:=pos+Vector3(.034*j,.219*j-.36,0)
				p.box(Vector3(1.145,.213,.53),place,["483023","43251a"][j%2])
				for z:float in [-.22,.22]:
					p.box(Vector3(1.153,.067,.023),place+Vector3(0,0,z),"a0783e")
	p.build(self)
	# A strip of light under the door makes the location distinct from the inn.
	Props.lamp(self,Vector3(-.8,1.65,-2.79),"81aac8",2.44,2.1)
	Props.lamp(self,Vector3(2.74,1.7,-1.43),"ffd686",2.54,.84)


func _volume(block:RefCounted,base:Vector3,size_:Vector2,colour:String)->void:
	var cover:=Vector3(size_.x,.004,size_.y)
	block.box(cover,base,colour)
	for n in range(5):
		block.box(Vector3(size_.x-.005,.0048,size_.y-.004),base+Vector3(0,.004+n*.0052,0),"af8b5a" if n%2 else "ecd4a5")
	block.box(cover,base+Vector3.UP*.032,colour)
	block.box(Vector3(.021,.044,size_.y+.001),base+Vector3(.5*size_.x-.009,.016,0),colour)
	for j in 5:
		block.box(Vector3(.024,.041,.003),base+Vector3(.5*size_.x-.01,.016,(j-2)*size_.y*.21),"d9be77")
	block.box(Vector3(.031,.0026,size_.y*.51),base+Vector3(-.27*size_.x,.035,-size_.y*.136),"edd49d")
	for j in 6:
		block.box(Vector3(.01+j%3*.002,.002,.004),base+Vector3(-.27*size_.x,.0364,(-.315+j*.068)*size_.y),"392311")


func _service(_id:String) -> void:
	for i in 2:
		var pile:=Props.new()
		for j in range(4+i*2):
			_volume(pile,Vector3(.017*sin(3.78*j),.038*j,.011*sin(2.3*j)),Vector2(.165,.248),["18333c","2f393c","613025"][(j+i)%3])
		pile.build(self,Vector3(.626 if i else -.627,TOP+.004,.308 if i else .207),Vector3(0,.16-i*.23,0))
	# Ink stone, water pot, a red lacquer brush rest.
	var p:=Props.new()
	p.box(Vector3(.207,.019,.124),Vector3(.37,TOP+.011,-.368),"25211c")
	p.oval(Vector3(.35,TOP+.019,-.357),Vector3(.068,.008,.042),"171311")
	p.disc(Vector3(.501,TOP+.04,-.29),.054,.074,"47605b")
	p.disc(Vector3(.501,TOP+.078,-.29),.041,.002,"283533")
	p.bar(Vector3(.48,TOP+.053,-.358),Vector3(.28,TOP+.037,-.379),.008,.009,"c29963")
	p.cone(Vector3(.28,TOP+.037,-.379),Vector3(.237,TOP+.031,-.382),.006,"542925",.05,10)
	p.box(Vector3(.03,.044,.061),Vector3(.436,TOP+.022,-.364),"731b17")
	p.build(self)
	for i in 2:
		var sheet:=Props.new()
		for j in range(3):
			sheet.box(Vector3(.262,.002,.342),Vector3(.001*j,.002*j,-.0012*j),"efd5a1" if i==1 else "dabc8c",Vector3(0,.006*(j-2),0))
		var stack:=sheet.build(self,Vector3(.139 if i==0 else -.139,TOP+.002,0),Vector3(0,.039 if i==0 else -.041,0))
		var ink:=Sprite3D.new()
		ink.texture=preload("res://game/sets/imperial_pay.svg") if i==1 else preload("res://game/sets/same_seal.svg")
		ink.pixel_size=1.0/3000.0
		ink.shaded=true
		ink.double_sided=false
		ink.position=Vector3(.002,.0055,-.0024)
		ink.rotation.x=-PI*.5
		stack.add_child(ink)



func show_shot(wanted:Dictionary,k:float,dt:float) -> void:
	super.show_shot(wanted,k,dt)
	if _wick: _wick.light_energy*=.64
