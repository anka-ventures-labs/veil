extends Node3D
## Supper and the two stamped orders are filmed at the same table.
## Coordinates are local to the table. Nothing here alters world collision.
const Props := preload("res://game/sets/props.gd")
const TOP := .757
var environment := Environment.new()
var _wick: OmniLight3D
var _flame: MeshInstance3D
var _steam := ShaderMaterial.new()
var _time := 0.0
var _rice := RandomNumberGenerator.new()
var _restore: Array[Node] = []


func setup(game: Node3D) -> void:
	if DisplayServer.get_name() == "headless": return
	_rice.seed = 183
	var day = game.world.get("daylight")
	if day:
		for node: Node in [day.rig.sun, day.moon]:
			if node.visible:
				node.visible = false
				_restore.append(node)
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("263342")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c7b9bb")
	environment.ambient_light_energy = .55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_kitchen()
	_table()
	_wick = Props.lamp(self,Vector3(-.45,1.24,-.37),"ffb65f",3.35,1.68)
	Props.lamp(self,Vector3(1.28,2.2,1.1),"ffd2a1",4.75,1.48)
	Props.lamp(self,Vector3(-1.75,1.81,1.42),"ffe0c1",4.6,.89)
	Props.lamp(self,Vector3(.21,2.25,-2.15),"8dbadd",4.5,2.23)
	var lamp := Props.new()
	lamp.cone(Vector3.ZERO,.12*Vector3.UP,.053,"563f25",.56,22)
	lamp.disc(.012*Vector3.UP,.093,.023,"423121")
	lamp.disc(.12*Vector3.UP,.079,.041,"ab763c")
	lamp.cone(.137*Vector3.UP,.164*Vector3.UP,.009,"281d1c")
	var rest := Vector3(-.48,TOP,-.37)
	lamp.build(self,rest)
	var fire := Props.new()
	fire.oval(Vector3.ZERO,Vector3(.016,.043,.016),"ffca6a")
	_flame=fire.build(self,rest+Vector3.UP*.196)
	var light:=StandardMaterial3D.new()
	light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color=Color(1.96,1.39,.53)
	_flame.material_override=light
	_service(game.cinema.id)


func _service(id: String) -> void:
	if id=="compare_seals":
		_order(-.15,-.065,true)
		_order(.161,.062,false)
		_thread(Vector3(.44,TOP+.014,-.12))
	else:
		_steam.shader=preload("res://game/sets/steam.gdshader")
		_bowl(Vector3(-.553,TOP,.038),1.53,"9fb8ab")
		_bowl(Vector3(.554,TOP,-.038),-1.64,"987357")
		_bowl(Vector3(.046,TOP,.375),.055,"735d47")
		_bowl(Vector3(-.025,TOP,-.367),3.17,"41362d")
		if id == "end_supper":
			_letter(Vector3(-.044,TOP+.002,-.009))
			_receiver()


func _exit_tree() -> void:
	for n: Node in _restore:
		if is_instance_valid(n): n.visible = true


func show_shot(_wanted: Dictionary, _k: float, dt: float) -> void:
	if not _wick: return
	_time += dt
	_wick.light_energy=1.64+.061*sin(7.7*_time)+.046*sin(_time*17.6)
	_flame.rotation.z=.12*cos(_time*5.4)+.055*sin(_time*19.1)
	_flame.scale.y=.96+.087*sin(_time*12.5)
	if _steam.shader: _steam.set_shader_parameter("clock",_time)


func _kitchen() -> void:
	var p := Props.new()
	p.box(Vector3(7,.09,6.6),Vector3(0,-.045,0),"584431")
	p.box(Vector3(7,.24,6.6),Vector3(0,3.12,0),"33231a")
	for side:float in [-1.,1.]:
		p.box(Vector3(.18,3,6.6),Vector3(side*3.52,1.48,0),"b08a63")
		p.box(Vector3(7,3,.18),Vector3(0,1.48,side*3.31),"ac8966")
		for j in range(-2,3):
			p.box(Vector3(.16,3,.16),Vector3(1.49*j,1.5,side*3.18),"614126")
			p.box(Vector3(.16,3,.16),Vector3(side*3.39,1.5,1.55*j),"59391e")
		for h in [.09,.67,2.62]:
			p.box(Vector3(7,.11,.11),Vector3(0,h,side*3.16),"715039")
			p.box(Vector3(.11,.11,6.62),Vector3(side*3.42,h,0),"714728")
		for j in range(29):
			p.box(Vector3(.225,.52,.056),Vector3((j-14)*.237,.369,side*3.18),"82583b" if j%3 else "81502f")
	for i in 13:
		p.box(Vector3(.065,.21,6.56),Vector3((i-6)*.552,2.91,0),"4d301c")
	# Paper screens. Cool light behind a dark lattice.
	for col in [-.76,.76]:
		p.box(Vector3(1.275,1.37,.07),Vector3(col,1.61,-3.134),"a8bec2")
		for j in range(-5,6):
			p.box(Vector3(.029,1.4,.044),Vector3(col+j*.121,1.61,-3.067),"402b1b")
		for j in range(-3,4):
			p.box(Vector3(1.26,.035,.056),Vector3(col,1.61+.221*j,-3.067),"503c28")
		for v in [-.56,.56]: p.box(Vector3(.03,1.38,.038),Vector3(col+v,1.61,-3.03),"55301b")
	p.build(self)
	# Crockery on shelves, broken up by colour and height.
	var shelf := Props.new()
	for n in range(3):
		var y := .51+n*.444
		shelf.box(Vector3(.47,.05,2.31),Vector3(3.13,y,-.35),"704a30")
		for j in range(5):
			var at := Vector3(3.125,y+.03,j*.437-1.22)
			var h := .22+sin(n*2.+j)*.04
			var glaze:String=["71564d","ada583","4e6255","8c432d"][(j+3*n)%4]
			shelf.cone(at,at+Vector3.UP*h*.71,.088,glaze,1.54,14)
			shelf.cone(at+Vector3.UP*h*.71,at+Vector3.UP*h,.137,glaze,.57,14)
			shelf.disc(at+Vector3.UP*h,.084,.027,"4e3525")
	shelf.build(self)


func _table() -> void:
	var p := Props.new()
	for i in range(-3,4):
		p.box(Vector3(1.55,.065,.166),Vector3(0,TOP-.0325,.168*i),"835730" if i%3 else "92623d")
	for x in [-.645,.645]:
		p.box(Vector3(.08,.096,1.1),Vector3(x,TOP-.109,0),"573a22")
		for z in [-.49,.49]:
			p.box(Vector3(.082,.73,.082),Vector3(x,.363,z),"57361f")
			p.box(Vector3(.115,.079,.115),Vector3(x,.068,z),"402e1b")
	for z in [-.49,.49]:
		p.box(Vector3(1.32,.116,.058),Vector3(0,TOP-.112,z),"613d25")
	for place:Vector3 in [Vector3(-1.048,0,0),Vector3(1.048,0,0),Vector3(0,0,.874),Vector3(0,0,-.874)]:
		p.cone(place+Vector3.UP*.385,place+Vector3.UP*.451,.208,"794729",1.,28)
		p.disc(place+Vector3.UP*.421,.205,.072,"7f4d2d")
		for i in range(3):
			var off:=Vector3(.172,0,0).rotated(Vector3.UP,i*TAU/3)
			p.cone(place+off,place+off*.8+Vector3.UP*.396,.025,"53341e")
	p.build(self)


func _bowl(at:Vector3, yaw:float, tint:String) -> void:
	var cup := Props.new()
	cup.cone(Vector3.ZERO,Vector3.UP*.091,.058,tint,1.86,28)
	cup.disc(Vector3.UP*.091,.111,.006,"dfc792")
	cup.disc(Vector3.UP*.068,.095,.002,"262a22")
	cup.cone(Vector3.UP*.091,Vector3.UP*.093,.099,"cead76",1.,28)
	for i in 134:
		var a:=_rice.randf_range(0.,TAU)
		var r:=sqrt(_rice.randf())*.091
		var p:=Vector3(r*cos(a),.094+_rice.randf_range(0.,.001),r*sin(a))
		if i%8==0: cup.box(Vector3(.006,.002,.017),p,"546936",Vector3(0,a,.03))
		else: cup.oval(p,Vector3(.002,.0019,.0046),"efe0be" if i%3 else "ecd39e",Vector3(0,a,0),5)
	for x:float in [.139,.155]:
		cup.cone(Vector3(x,.006,-.14),Vector3(x,.009,.096),.0028,"43250d",1.6)
		cup.cone(Vector3(x,.009,.072),Vector3(x,.009,.096),.0048,"be7b47")
	var piece := cup.build(self,at,Vector3(0,yaw,0))
	var vapour := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size=Vector2(.225,.29)
	vapour.mesh=quad
	vapour.material_override=_steam
	vapour.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vapour.position=Vector3(0,.23,0)
	piece.add_child(vapour)


func _order(x:float, yaw:float, old:bool) -> void:
	var page:=Props.new()
	var shade := "c5a66b" if old else "ddc497"
	page.box(Vector3(.274,.004,.383),Vector3.ZERO,shade)
	for i in 2:
		var z:=.121*(i*2-1)
		page.box(Vector3(.274,.001,.002),Vector3(0,.002,z),"c1a576")
		page.box(Vector3(.274,.001,.001),Vector3(0,.0024,z+.001),"f2ddad")
	# Inked columns and a drawing of the three stitches on the grain sack.
	for j in range(7):
		var n:=_rice.randi_range(8,15)
		for i in range(n):
			var p:=Vector3(.103-.026*j,.003,-.151+i*.017)
			var strokes:=_rice.randi_range(3,8)
			for t in strokes:
				var dot:=p+Vector3(_rice.randf_range(-.004,.004),0,_rice.randf_range(-.005,.005))
				page.box(Vector3(.0019,.0007,_rice.randf_range(.003,.01)),dot,"403622",Vector3(0,[-.2,1.57,.93,-1.2,0.][t%5],0))
	if not old:
		for i in 3:
			page.box(Vector3(.007,.001,.038),Vector3(.018+i*.025,.003,.113),"a33b26",Vector3(0,.56,0))
	for j in [0.,.004]:
		for side: float in [-1.,1.]:
			page.box(Vector3(.068-2*j,.001,.0025),Vector3(-.077,.003,.116+side*(.034-j)),"a43421")
			page.box(Vector3(.0025,.001,.068-2*j),Vector3(-.077+side*(.034-j),.003,.116),"a43421")
	for i in 6:
		var p:=Vector3(-.096+.008*i,.0031,.115)
		page.box(Vector3(.004,.001,.039),p,"b53521")
		page.box(Vector3(.009,.001,.004),p+Vector3(.002,0,.019*(1 if i%2 else -1)),"b53521")
	page.box(Vector3(.021,.0014,.013),Vector3(-.048,.00385,.146),shade)
	page.build(self,Vector3(x,TOP+.003,.013),Vector3(0,yaw,0))


func _thread(at:Vector3)->void:
	var p:=Props.new()
	p.cone(Vector3.ZERO,Vector3.UP*.118,.023,"9f7a4e")
	p.cone(Vector3.UP*.016,Vector3.UP*.099,.038,"8a2518")
	for i in 17: p.disc(Vector3.UP*(.015+i*.005),.038,.0025,"bd4b27" if i%3 else "ae301e")
	var last:=Vector3(-.037,.022,0)
	for i in range(1,29):
		var point:=Vector3(-i*.004-.037,maxf(-.011,.022-.008*i),.16*sin(.117*i)*.49+i*.008)
		p.cone(last,point,.0018,"be3021")
		last=point
	p.build(self,at)


## The same red thread that marked the sacks binds the carbon copy. The
## radio beside it is the only object in the house that has a green light.
func _letter(at:Vector3, closed:=true) -> void:
	var p:=Props.new()
	for i in 5:
		p.box(Vector3(.287,.002,.163),Vector3(i*.0007,i*.002,0),"c6a377" if i%2 else "ebd49d")
	p.box(Vector3(.197,.001,.155),Vector3(-.041,.01,0),"f6dda5")
	p.box(Vector3(.001,.0005,.156),Vector3(.056,.011,0),"a8875d")
	for i in 5:
		for j in 6:
			p.box(Vector3(.007,.001,.012),Vector3(.034-.017*i,.011,-.051+j*.016),"5b452f")
			if (i+j)%3==1:
				p.box(Vector3(.008,.0008,.002),Vector3(.032-.017*i,.012,-.052+j*.016),"efd49e")
	if closed:
		for i in 3:
			p.cone(Vector3(.082+i*.004,.011,-.083),Vector3(.083+i*.003,.011,.083),.0018,"a5271c")
		p.oval(Vector3(.088,.014,.012),Vector3(.009,.004,.008),"a32920")
		for side:float in [-1.,1.]:
			p.cone(Vector3(.088,.013,.015),Vector3(.089+.038*side,.014,.051),.0017,"b33928")
			var last:=Vector3(.087,.014,.015)
			for j in range(1,13):
				var a:float=j*PI/6.
				var pt:=Vector3(.087+side*.018*(1.-cos(a)),.014+.006*(1.-cos(a)),.015+.007*sin(a)-.009*(1.-cos(a)))
				p.cone(last,pt,.0017,"ae211b")
				last=pt
	p.build(self,at,Vector3(0,-.13,0))


func _receiver() -> void:
	var p:=Props.new()
	p.box(Vector3(.097,.047,.188),Vector3.UP*.024,"191f1d")
	p.box(Vector3(.084,.021,.169),Vector3.UP*.044,"25312c")
	p.box(Vector3(.067,.008,.04),Vector3(0,.055,-.004),"131414")
	p.box(Vector3(.059,.001,.03),Vector3(0,.0595,-.004),"80ae75")
	for i in 8:
		p.box(Vector3(.003,.001,.004+.0009*i),Vector3(-.021+i*.0058,.0603,-.005),"2b3d2e")
		p.box(Vector3(.064,.004,.0033),Vector3(0,.055,-.079+i*.006),"141716")
	for i in 3:
		for j in 4:
			p.box(Vector3(.013,.004,.011),Vector3(-.026+i*.022,.056,.031+j*.015),"333d38")
			p.box(Vector3(.005,.001,.0018),Vector3(-.026+i*.022,.0585,.031+j*.015),"b3b2a3")
	for i in 4:
		for side:float in [-1.,1.]:
			p.box(Vector3(.009,.049,.015),Vector3(.046*side,.026,-.076+i*.05),"101812")
	p.disc(Vector3(.03,.055,.062),.005,.006,"67ff8e")
	for side:float in [-1.,1.]:
		p.cone(Vector3(.029*side,.024,-.093),Vector3(.029*side,.024,-.12),.013,"252526",.9,14)
	p.cone(Vector3(.029,.024,-.12),Vector3(.029,.024,-.305),.0057,"141813",.81,12)
	p.build(self,Vector3(.222,TOP+.001,.118),Vector3(0,-.27,0))


func _inscribe(leaf: Node3D, words: Texture2D) -> void:
	var ink := Sprite3D.new()
	ink.texture = words
	ink.pixel_size = 1. / 3000.
	ink.shaded = true
	ink.double_sided = false
	ink.position.y = .0033
	ink.rotation.x = -PI/2.
	leaf.add_child(ink)
