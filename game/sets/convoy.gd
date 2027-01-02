extends RefCounted
## Chalk Two. Keep landmarks in the same travelling frame as the road.
const Props := preload("res://game/sets/props.gd")
const Mobile := preload("res://game/mobile.gd")
const WHEEL := Vector3(.66,1.225,.172)
const TURN := .55
const SOIL := "8f7452"
const ASH := "222a28"
const STEEL := "7d8783"
const MIL := "545741"

var road: Node3D
var interior:Node3D
var wheel:Node3D
var turn := .0
var vans := Node3D.new()
var gate := Node3D.new()
var _flags:Array[ShaderMaterial]=[]
var _watch:Node3D
var _stone:=ShaderMaterial.new()
var sky:ShaderMaterial
var _practicals:Array[Light3D]=[]
var _visor:Node3D
var _dust:Node3D
var _ridge:Node3D
var _nav:Node3D
var _hazard:Node3D
var _hauls:Array[Node3D]=[]
var _glint:OmniLight3D
var _frame:=.0
var _far_wheels:Array[Node3D]=[]
## The light that comes in by the windscreen, with the shadows of its posts.
var _window:SpotLight3D
var _shaft:SpotLight3D
var _emissive_mats := {}

func _init(stage:Node3D) -> void:
	road=stage
	sky=ShaderMaterial.new()
	sky.shader=preload("res://game/sets/road_sky.gdshader")
	road.environment.sky.sky_material=sky
	road.environment.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	road.environment.sky.radiance_size=Sky.RADIANCE_SIZE_64 if road.misty else Sky.RADIANCE_SIZE_32
	road.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	road.environment.ambient_light_color=Color("e2e7f3")
	road._sun.look_at_from_position(Vector3(-6.,1.77,-8.25),Vector3.ZERO)
	road._sun.light_color=Color("ffd49e")
	road._sun.directional_shadow_max_distance = 58. if Mobile.on() else 61.
	road._sun.shadow_bias=.041
	road._sun.shadow_normal_bias=1.1
	road.add_child(vans)
	road.add_child(gate)
	_horizon()
	_convoy()
	_pass()
	inside()
	_art()
	_window=_beam(Vector3(.62,2.02,2.9),Vector3(-.05,1.46,-.7),34.,6.4)
	_shaft=_beam(Vector3(-3.1,2.9,-.9),Vector3(.1,1.45,-.55),24.,6.)


## Build three irregular sedimentary ridges. Broader hills in silhouette,
## eroded fans of scree nearer the road. Leave a pass below the setting sun.
func _ridge_mesh(layer:int) -> void:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(0)
	var wind:=FastNoiseLite.new()
	wind.seed=339+layer*201
	wind.fractal_octaves=5
	wind.frequency=.056
	var circum := 240 if Mobile.on() else 460
	var pitch := 12 if Mobile.on() else 15
	for i in range(circum+1):
		var az:=TAU*i/circum
		var dir:=Vector3(sin(az),0.,cos(az))
		var r:float=118.+layer*119.+31.*cos(az*2.)
		var spread:=absf(dir.z)
		var base:float=wind.get_noise_2d(dir.x*69.,dir.z*56.)+.5
		var terrace:float=smoothstep(.22,.69,base)
		var x:=dir.z*r
		var z:=dir.x*r
		var crack:=wind.get_noise_2d(x,z)
		var summit:float=(.14+terrace*.46+.64*base+.31*crack)
		summit*=1.-.78*pow(spread,17.)
		summit*=1.-.69*pow(maxf(.0,dir.dot(Vector3(-.59,0,-.81))),33.)
		var height:float=(15.+14.*layer)*summit
		for j in pitch:
			var t:=j/float(pitch-1)
			var n:=wind.get_noise_3d(x*3.,z*3.,float(j)*3.)
			var h:=pow(t,1.67)*height
			var distance:=r+(t-.6)*r*.42+height*(.11*n+crack*.28+.15*base-.018*cos(h*3.))
			var pt:=dir*distance
			pt.y=-3.+h+minf(1.6,t*4.)*n+t*.73*wind.get_noise_2d(x*6.,z*6.)
			s.add_vertex(pt)
	for i in circum:
		for j in range(pitch-1):
			var k:=i*pitch+j
			for index in [k,k+pitch,k+1,k+1,k+pitch,k+pitch+1]:s.add_index(index)
	s.generate_normals()
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/sets/strata.gdshader")
	m.set_shader_parameter("layer",float(layer))
	for name_:String in ["surface_albedo","surface_relief"]:m.set_shader_parameter(name_,load("res://art/materials/%s.webp"%name_.trim_prefix("surface_")))
	var slope: MeshInstance3D = road._put(s.commit(),m,Vector3.ZERO,Vector3.ZERO,_ridge)
	slope.cast_shadow=0
	slope.layers=road.DESERT_LAYER



func _horizon() -> void:
	_ridge=Node3D.new()
	road.add_child(_ridge)
	for j in 3:_ridge_mesh(j)
	for j in range(-3,6):
		var post:=Props.new()
		post.of="wood"
		post.cone(Vector3.ZERO,Vector3(0,5.6,0),.084,"66543b",.74)
		post.box(Vector3(1.5,.11,.09),Vector3(0,5.2,0),"514a40")
		post.of="moulded"
		var mobile := Mobile.on()
		var wire_r := .026 if mobile else .014
		var wire_segs := 6 if mobile else 12
		for s:float in [-.6,.6]:
			post.cone(Vector3(s,5.18,0),Vector3(s,5.39,0),.061,"808478",1.,6 if mobile else 10)
			if mobile and (j < -2 or j > 2): continue
			var pt:=Vector3(s,5.4,0)
			for n in range(1, wire_segs + 1):
				var b:=Vector3(s,5.4-.74*sin(float(n)/float(wire_segs)*PI),float(n)*(45.0/float(wire_segs)))
				post.cone(pt,b,wire_r,"353130",1.,3 if mobile else 5)
				pt=b
		post.box(Vector3(.18,.13,.18),Vector3(0,1.5,0),"e5d3af")
		var pole: MeshInstance3D = post.build(road,Vector3(-9.15,0,j*45.))
		pole.layers=road.DESERT_LAYER
		if mobile: pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hauls.append(pole)
	_dust=Node3D.new()
	road.add_child(_dust)
	var post:=Props.new()
	post.of="steel"
	for i in range(-5,10):
		for s:float in [-1.,1.]:
			var loc:=Vector3(-1.8+4.7*s,.0,i*11.)
			post.box(Vector3(.08,.74,.065),loc+Vector3(0,.37,0),"dccca9")
			post.box(Vector3(.086,.205,.069),loc+Vector3(0,.55,0),"443f34")
			post.box(Vector3(.093,.074,.078),loc+Vector3(0,.596,0),"d38042")
	var markers: MeshInstance3D = post.build(_dust)
	markers.layers=road.DESERT_LAYER
	if Mobile.on(): markers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _convoy() -> void:
	# The trucks behind are the same truck, to its last bolt, with lit
	# headlamps, dark glass and a trail of dust of their own.
	var night:=StandardMaterial3D.new()
	night.albedo_color=Color("14181a")
	night.roughness=.08
	night.metallic_specular=.8
	var mobile := Mobile.on()
	var truck_shadow: ArrayMesh = null
	if mobile:
		# One cheap shadow-only hull + 4 wheel cylinders per trailing truck (1 draw
		# each) so trucks 2 and 3 cast grounded tyre shadows onto the road.
		var sp := Props.new()
		sp.of = "paint"
		sp.box(Vector3(2.12, 0.78, 4.82), Vector3(0, 0.87, 0.01), "444444")
		sp.box(Vector3(2.04, 0.68, 2.30), Vector3(0, 1.58, -0.70), "444444")
		for wx: float in [-0.94, 0.94]:
			for wz: float in [-1.65, 1.65]:
				sp.cone(Vector3(wx - 0.19, 0.47, wz), Vector3(wx + 0.19, 0.47, wz), 0.47, "444444", 1.0, 10)
		truck_shadow = sp.mesh()
	for i in 2:
		var car:=Node3D.new()
		car.position=Vector3(.1,0.,-16.-22.*i)
		vans.add_child(car)
		var van_shell: MeshInstance3D = road._put(road.shell_mesh,null,Vector3.ZERO,Vector3.ZERO,car)
		if mobile:
			van_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sh_node: MeshInstance3D = road._put(truck_shadow, null, Vector3.ZERO, Vector3.ZERO, car)
			sh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for x:float in [-.94,.94]:
			for z:float in [-1.65,1.65]:
				var w:MeshInstance3D=road._put(road.wheel_mesh,null,Vector3(x,.47,z),Vector3(0,0. if x>0. else PI,0),car)
				if mobile: w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_far_wheels.append(w)
		var pane:=QuadMesh.new()
		pane.size=Vector2(1.84,.58)
		var wp: MeshInstance3D = road._put(pane,night,Vector3(0,1.55,.42),Vector3(-.29,0,0),car)
		if mobile: wp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var side:=QuadMesh.new()
		side.size=Vector2(1.8,.55)
		for x:float in [-1.,1.]:
			var sp: MeshInstance3D = road._put(side,night,Vector3(x*.985,1.55,-.5),Vector3(0,x*PI*.5,0),car)
			if mobile: sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b:=SphereMesh.new()
		b.radius=.1
		b.height=.19
		if mobile:
			b.radial_segments = 8
			b.rings = 4
		for s:float in [-1.,1.]:
			var lp: MeshInstance3D = road._put(b,road._lamp,Vector3(s*.74,.86,2.40),Vector3.ZERO,car)
			if mobile: lp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tail:CPUParticles3D=road._wake.duplicate()
		tail.amount = 24 if mobile else 70
		tail.emitting=true
		car.add_child(tail)
		for child in car.find_children("*", "VisualInstance3D", true, false):
			(child as VisualInstance3D).layers = road.DESERT_LAYER


func _pass() -> void:
	# Beyond the storm, in the same place as the road. Enough of the
	# opposing view to suggest that the sighting works both ways.
	var p:=Props.new()
	for s:float in [-1.,1.]:
		p.box(Vector3(83.,11.,8.),Vector3(48.*s,4.,0),"544d4a")
		p.box(Vector3(83.,.48,8.31),Vector3(48.*s,9.276,0),"635953")
		p.box(Vector3(83.,.36,.41),Vector3(48.*s,8.633,-4.09),"3e3633")
		p.box(Vector3(83.,.54,.62),Vector3(48.*s,9.6,-3.86),"61514a")
		for i in 30:
			var x:float=(7.4+i*2.76)*s
			p.box(Vector3(1.6,1.35,.87),Vector3(x,10.,-3.73),"554e48")
			p.box(Vector3(1.67,.125,.946),Vector3(x,10.689,-3.73),"877769")
		p.box(Vector3(4.19,13.22,12.),Vector3(s*5.33,6.5,0),"514547")
		for i in 7:
			p.box(Vector3(.89,.635,.92),Vector3(s*3.45,.367+.67*i,-5.66),"917c68" if i%3 else "705955")
		p.box(Vector3(3.26,8.1,.35),Vector3(s*1.65,3.826,-4.69),"3a201e")
		p.box(Vector3(.21,7.73,.42),Vector3(s*.14,3.731,-4.79),"291916")
		for i in 7:
			for j in 5:
				p.oval(Vector3(s*(.43+.55*j),.66+.907*i,-4.915),Vector3(.11,.11,.074),"ba9456",Vector3.ZERO,5)
	# Keystones and soldier course.
	for i in 17:
		var a:=PI*i/17.
		var b:=PI*(i+1.)/17.
		p.bar(Vector3(cos(a)*3.45,4.72+sin(a)*3.45,-5.703),Vector3(cos(b)*3.45,4.72+sin(b)*3.45,-5.703),.91,1.25,"8a7969" if i%3 else "ad9782")
	p.box(Vector3(14.,5.42,12.),Vector3(0,10.528,0),"493b3b")
	for j in 2:
		var at:=13.+j*6.
		var span:=8.-1.75*j
		var width:=span+1.
		p.box(Vector3(width*2.,.56,12.54),Vector3(.0,at,0),"593d34")
		p.box(Vector3(width*2.,.21,12.65),Vector3(.0,at+.12,0),"765337")
		p.box(Vector3(width*2.,.21,12.5),Vector3(.0,at-.421,0),"3a2524")
		for x in range(-3,4):
			for z:float in [-4.5,4.5]:
				var cx:=x*span/3.
				p.cone(Vector3(cx,at,z),Vector3(cx,at+4.8,z),.291,"883322")
				for h:float in [.33,3.393,3.688]:
					p.cone(Vector3(cx,at+h,z),Vector3(cx,at+h+.18,z),.339,"b28b41")
				p.box(Vector3(1.339,.41,.91),Vector3(cx,at+3.59,z),"763823")
		for x in range(-18,19):
			p.box(Vector3(.08,.97,.1),Vector3(x*width/18.,at+.645,-5.7),"772f21")
		for h:float in [.57,1.04]:
			p.box(Vector3(width*2.,.115,.143),Vector3(0,at+h,-5.7),"8c4726")
		p.box(Vector3(span*2.,.62,10.),Vector3(0,at+3.97,0),"5f3021")
		p.box(Vector3(span*2.-.48,3.66,6.7),Vector3(0,at+2.,-.116),"1d1e1f")
		# Each hipped roof rises to a bent eave, with individual tiles
		# picked out against the strip of sky below it.
		var top:=at+4.32
		p.box(Vector3(2.*span+5.8,.345,12.4),Vector3(0,top,0),"30282b")
		p.box(Vector3(span*2.-5.,.42,.5),Vector3(0,top+2.951,0),"68462e")
		var dx:=(span+3.)/21.
		for i in range(-21,22):
			var x:=dx*i
			var bend:float=pow(absf(float(i))/21.,7.)
			for side:float in [-1.,1.]:
				var eave:=Vector3(x,top+.024+bend*1.41,side*6.65)
				var joist:=Vector3(x*.955,top+.98+bend*.73,side*3.24)
				var ridge:=Vector3(x*(span-2.5)/(span+3.),top+2.817,0)
				p.bar(eave,joist,dx*1.12,.22,"323338",Vector3.UP)
				p.bar(joist,ridge,dx*1.18,.237,"373739",Vector3.UP)
				p.oval(eave,Vector3(.128,.155,.11),"a3835d",Vector3.ZERO,6)
				p.cone(eave+Vector3.UP*.118,joist+Vector3.UP*.118,.082,"66605c",.92,5)
				p.cone(joist+Vector3.UP*.118,ridge+Vector3.UP*.125,.077,"625a58",.94,5)
				if i%2==0:p.bar(eave-Vector3.UP*.317,eave+Vector3(.0,-.53,-side*2.2),.29,.278,"6b3322",Vector3.UP)
		for s:float in [-1.,1.]:
			for side:float in [-1.,1.]:
				var origin:=Vector3(s*(span+2.284),top+.98,side*6.551)
				p.cone(origin,origin+Vector3(s*1.45,1.12,side*.41),.365,"383639",.34)
				p.cone(origin+Vector3(s*1.45,1.12,side*.41),origin+Vector3(s*1.81,2.13,side*.73),.166,"ad7d49",.31)
			p.cone(Vector3((span-2.51)*s,top+2.91,.0),Vector3((span-1.94)*s,top+3.89,.0),.357,"83603e",.61)
		for x in [-7.,-3.,.0,3.,7.]:
			var place:=Vector3(x*span/8.,at+3.62,-5.89)
			p.cone(place,place-Vector3.UP*.87,.033,"5b2a1f")
			p.oval(place-Vector3.UP*.905,Vector3(.294,.39,.308),"c23b20")
			p.cone(place-Vector3.UP*1.2,place-Vector3.UP*1.73,.074,"c58643")
	for i in [-9,-6,4,6,8]:
		var point:=Vector3(3.023*i,9.524,-3.576)
		p.oval(point+Vector3(0,1.67,0),Vector3(.158,.181,.173),"201e1b")
		p.cone(point,point+Vector3.UP*1.47,.313,"201e1d",.735)
		p.cone(point+Vector3.RIGHT*.26,point+Vector3(.58,3.,0),.051,"131716")
		if i in [-6,4]:
			p.cone(point,point+Vector3(0.,6.586,0),.071,"252322")
			_banner(point+Vector3(-1.48,4.263,-.063))
	var castle:MeshInstance3D=p.build(gate)
	castle.layers=road.DESERT_LAYER
	if Mobile.on(): castle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stone.shader=preload("res://game/sets/fort.gdshader")
	castle.material_override=_stone
	for name_:String in ["surface_albedo","surface_relief"]:_stone.set_shader_parameter(name_,load("res://art/materials/%s.webp"%name_.trim_prefix("surface_")))
	gate.rotation.y=.28
	_watch=road.game.make_person("guard",734)
	gate.add_child(_watch)
	_watch.position=Vector3(-11.52,9.53,-3.28)
	_watch.hold("crossbow")
	_watch.pose("ready")
	_watch.detail(0)
	_watch.look_at_point(road.global_position+Vector3.UP*1.89)
	Props.lamp(gate,Vector3(-12.79,12.91,-5.94),"f4bb7e",7.4,1.64)
	Props.lamp(gate,Vector3(-9.03,11.49,-3.86),"9acad0",6.,1.63)


func _banner(at:Vector3) -> void:
	var fabric:=QuadMesh.new()
	fabric.size=Vector2(3.03,3.46)
	fabric.subdivide_width = 10 if Mobile.on() else 22
	fabric.subdivide_depth = 6 if Mobile.on() else 12
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sets/standard.gdshader")
	mat.set_shader_parameter("different",at.x*.92)
	_flags.append(mat)
	var cloth:=MeshInstance3D.new()
	cloth.mesh=fabric
	cloth.rotation.y=PI
	cloth.position=at
	cloth.material_override=mat
	cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	gate.add_child(cloth)



func inside() -> void:
	interior=road._car
	wheel=Node3D.new()
	wheel.position=WHEEL
	wheel.rotation.x=-TURN
	interior.add_child(wheel)
	var steering:=Props.new()
	steering.of="moulded"
	steering.disc(Vector3.ZERO,.178,.016,ASH,Vector3(PI*.5,0,0))
	for s in [PI*.5,-PI*.5,PI]:
		steering.bar(Vector3.ZERO,Vector3(sin(s)*.17,cos(s)*.17,0.),.036,.022,"373932")
	steering.cone(Vector3(0,0,-.032),Vector3(0,0,.036),.066,ASH,1.,22)
	steering.cone(Vector3(0,0,-.034),Vector3(0,0,-.039),.042,"6e7066",1.,18)
	var mobile := Mobile.on()
	var steering_mesh: MeshInstance3D = steering.build(wheel)
	if mobile: steering_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p:=Props.new()
	p.of="steel"
	p.dusty=.4
	p.cone(WHEEL+Vector3(0,0,.02),Vector3(.66,1.05,.42),.042,ASH)
	p.box(Vector3(1.94,.079,.24),Vector3(0,1.265,.394),ASH)
	for x:float in [-.66,.66]:
		for z:float in [-.104,-1.004]:
			_seat(p,Vector3(x,1.186,z-.32))
		p.of="paint"
		p.box(Vector3(.12,.62,.15),Vector3(signf(x)*.995,1.53,-.43),"574f3d")
		p.box(Vector3(.15,.045,1.94),Vector3(signf(x)*.95,1.24,-.43),"62553f")
		# Quilted liner under the roof, stitched in squares.
		p.of="cloth"
		for i in 4:
			for j in 6:p.box(Vector3(.205,.026,.178),Vector3(x*.81+(i-1.5)*.212,1.826,-.44+(j-2.5)*.184),"554c38")
		p.of="steel"
		p.box(Vector3(.07,.064,1.84),Vector3(x*1.34,1.781,-.53),ASH)
		p.box(Vector3(.092,.062,1.84),Vector3(x*.46,1.78,-.53),MIL)
		for z:float in [-1.14,-.165]:
			var loc:=Vector3(signf(x)*.947,1.12,z)
			p.of="web"
			for i in 5:p.box(Vector3(.016,.028,.52),loc+Vector3(-signf(x)*.022,-.085+i*.046,0),"57503c")
			p.of="cloth"
			p.box(Vector3(.052,.15,.17),loc+Vector3(-signf(x)*.03,-.05,-.13),"5f573f")
			p.box(Vector3(.058,.055,.176),loc+Vector3(-signf(x)*.03,.012,-.13),"6d6448")
			p.of="steel"
			p.box(Vector3(.04,.23,.54),loc,"443e31")
			p.box(Vector3(.036,.047,.24),loc+Vector3(-signf(x)*.036,.034,.04),"201f19")
			p.box(Vector3(.021,.036,.09),loc+Vector3(-signf(x)*.054,.033,.039),STEEL)
	# Drain holes, rivets and a seam along the sills and the roof ribs.
	p.of="bare"
	for x:float in [-1.,1.]:
		for i in 14:
			p.cone(Vector3(x*.872,1.264,.47-i*.142),Vector3(x*.872,1.268,.47-i*.142),.0058,"6d675a",.8,8)
			if i<12:p.cone(Vector3(x*.31,1.747,.33-i*.15),Vector3(x*.31,1.743,.33-i*.15),.0062,"6d675a",.8,8)
	p.of="moulded"
	# Instrument cluster, map screen, radio, cable and heat shielding.
	p.box(Vector3(.47,.074,1.53),Vector3(0.,.997,-.491),"454335")
	p.box(Vector3(.37,.18,.42),Vector3(0.,1.106,-.18),"2e3329")
	p.box(Vector3(.31,.24,.11),Vector3(0.,1.224,.215),ASH)
	p.box(Vector3(.274,.198,.032),Vector3(0.,1.224,.151),"171f1e")
	for i in range(5):
		p.box(Vector3(.243,.003,.056),Vector3(-.65,1.12+i*.022,.292),"171e1d")
		for s:float in [-1.,1.]:
			p.box(Vector3(.151,.016,.02),Vector3(.17*s,1.094,i*.055-.39),MIL)
	var dial_sides := 8 if mobile else 18
	var tick_step := 2 if mobile else 1
	for i in range(6):
		var at:=Vector3(.262+i*.115,1.182,.302)
		p.cone(at,at+Vector3.FORWARD*.022,.052,STEEL,1.,dial_sides)
		p.cone(at,at+Vector3.FORWARD*.025,.048,"161815",1.,dial_sides)
		p.box(Vector3(.004,.053,.004),at+Vector3(0,.006,-.027),"be833e",Vector3(0,0,.62*i))
		for j in range(0, 8, tick_step):
			var a:=j*.62+.69
			p.box(Vector3(.006,.006,.003),at+Vector3(cos(a)*.037,-sin(a)*.037,-.029),"fff1d1")
	# A ruggedised set: rubber corners, keys down both sides, and its screws.
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			p.of="rubber"
			p.box(Vector3(.038,.038,.05),Vector3(sx*.146,1.224+sy*.107,.166),"1c1b18")
			p.of="bare"
			p.cone(Vector3(sx*.146,1.224+sy*.107,.141),Vector3(sx*.146,1.224+sy*.107,.138),.0052,"8d8a80",1.,6)
		p.of="moulded"
		for i in 6:p.box(Vector3(.012,.017,.010),Vector3(sx*.1435,1.166+i*.0232,.139),"3a3d38" if i%3 else "7d3b22")
	p.of="moulded"
	if mobile:
		var prev_c := Vector3(-.21, 1.227, .25)
		for i in range(1, 11):
			var a := i * .048
			var cur_c := Vector3(-.21 - .093 * sin(a * 7), 1.227 - .31 * sin(a * 5.93), .25 - a * .96)
			p.cone(prev_c, cur_c, .011, ASH, 1., 6)
			prev_c = cur_c
	else:
		for i in range(27):
			var a:=i*.018
			p.disc(Vector3(-.21-.093*sin(a*7),1.227-.31*sin(a*5.93),.25-a*.96),.013,.0037,ASH,Vector3(PI*.5,0,0))
	_front_detail(p)
	var cab_mesh: MeshInstance3D = p.build(interior)
	if mobile: cab_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nav=Node3D.new()
	interior.add_child(_nav)
	_nav.position=Vector3(0,1.222,.13)
	_nav.rotation.y=PI
	_emissive(_nav,Vector3.ZERO,Vector2(.257,.17),"164948",1.5)
	_emissive(_nav,Vector3(.024,0,.002),Vector2(.0032,.165),"91ecc3",1.9,.204)
	if not mobile:
		for i in 8:
			_emissive(_nav,Vector3(0,i*.019-.068,.001),Vector2(.229,.001),"346560",1.21)
	_legend(_nav,"17 12   |   W",Vector3(-.047,.052,.004),"a9ffda",.022)
	_legend(_nav,"CH 2",Vector3(.075,-.049,.005),"9df8db",.023)
	_hazard=Node3D.new()
	interior.add_child(_hazard)
	_hazard.transform=_nav.transform
	_emissive(_hazard,Vector3.ZERO,Vector2(.26,.171),"360900",1.01)
	_legend(_hazard,"NO SIGNAL",Vector3(0,0,.003),"ffc396",.031)
	_practicals.append(Props.lamp(interior,Vector3(-.16,1.44,.27),"fff4dc",1.9,1.27))
	_practicals.append(Props.lamp(interior,Vector3(.04,1.556,-.53),"ffdcab",1.47,.91))
	_practicals.append(Props.lamp(interior,Vector3(-.41,1.48,-1.36),"bfd9fc",1.36,.83))
	_practicals.append(Props.lamp(interior,Vector3(.76,1.64,-.54),"ccf0ff",1.54,.417))
	_glint=Props.lamp(interior,Vector3(-.3,1.26,-.52),"d5faff",1.44,0.)


## A slung seat: canvas in five sewn rolls, on a tube, with its belt.
func _seat(p:RefCounted,at:Vector3) -> void:
	var mobile := Mobile.on()
	var lean:=Basis(Vector3.RIGHT,-.13)
	p.of="cloth"
	for i in 5:p.oval(at+lean*Vector3((i-2)*.094,0,.012),Vector3(.054,.292,.052),MIL,Vector3(-.13,0,0),8 if mobile else 14)
	p.box(Vector3(.44,.50,.05),at+lean*Vector3(0,0,-.018),"474a37",Vector3(-.13,0,0))
	p.oval(at+lean*Vector3(0,.300,.0),Vector3(.196,.060,.054),"5d5f48",Vector3(-.13,0,0),8 if mobile else 16)
	p.of="web"
	for s:float in [-1.,1.]:p.bar(at+lean*Vector3(s*.115,.30,.052),at+lean*Vector3(s*.150,-.27,.074),.046,.004,"4a4734")
	p.of="bare"
	for s:float in [-1.,1.]:p.cone(at+lean*Vector3(s*.252,-.28,-.02),at+lean*Vector3(s*.252,.29,-.02),.0125,"4d4c44",1.,6 if mobile else 12)
	p.cone(at+lean*Vector3(-.252,.29,-.02),at+lean*Vector3(.252,.29,-.02),.0125,"4d4c44",1.,6 if mobile else 12)
	p.of="steel"


func _front_detail(p:RefCounted) -> void:
	p.of="paint"
	for s:float in [-1.,1.]:
		for i in range(15):
			p.box(Vector3(.304,.023,.038),Vector3(s*.47,1.238-.0049*i,.86+i*.049),"302c23",Vector3(.09,0,0))
		for z:float in [.0,-.94]:
			for y:float in [.78,1.176]:
				p.box(Vector3(.046,.056,.135),Vector3(s*1.115,y,z+.368),SOIL)
				p.cone(Vector3(s*1.141,y-.055,z+.383),Vector3(s*1.141,y+.055,z+.383),.024,"494231")
			p.box(Vector3(.026,.105,.78),Vector3(s*1.108,.928,z),"745c40")
		for j in range(3):
			p.box(Vector3(.127,.066,.046),Vector3(s*(.39+j*.18),1.084,-2.418),"862715")
		p.box(Vector3(.08,.194,.214),Vector3(1.27*s,1.438,.395),ASH,Vector3(0,-s*.33,0))
		p.box(Vector3(.018,.167,.194),Vector3(1.246*s,1.434,.374),"88918c",Vector3(0,-s*.33,0))
		var e:=Vector3(s*.118,1.298,.567)
		p.cone(e,e+Vector3(s*.61,.05,-.025),.011,ASH)
		p.cone(e+Vector3(s*.28,.036,-.011),e+Vector3(s*.492,.263,-.093),.008,ASH)
		for j in range(4):
			p.cone(Vector3(s*1.01,.56,2.5-j*.13),Vector3(s*1.08,.56,2.5-j*.13),.021,"49463a")
	for i in [-1,0,1]:
		p.box(Vector3(1.62,.05,.06),Vector3(0,.719+i*.116,2.58),ASH)
	for s:float in [-.84,-.568,.568,.84]:
		p.cone(Vector3(s,.55,2.577),Vector3(s,1.06,2.577),.03,ASH)
	p.box(Vector3(.54,.169,.046),Vector3(0,.57,2.615),"312c20")
	Props.ink(interior,"2    /    07",Vector3(0,.569,2.64),"d3ccaf",.132)
	for s:float in [-1.,1.]:
		Props.ink(interior,"0 2",Vector3(s*1.126,.91,.06),"d4c8a9",.172,Vector3(0,s*PI*.5,0))


func _emissive(on:Node3D,at:Vector3,size:Vector2,tint:String,brightness:float,rot:=.0) -> void:
	var panel:=QuadMesh.new()
	var key := "%s|%.3f" % [tint, brightness]
	var m: StandardMaterial3D = _emissive_mats.get(key)
	if m == null:
		m = StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(tint)*brightness
		_emissive_mats[key] = m
	panel.size=size
	road._put(panel,m,at,Vector3(.0,.0,rot),on).cast_shadow=0


func _legend(on:Node3D,words:String,at:Vector3,colour:String,h:float) -> void:
	var mark:=Props.ink(on,words,at,colour,h)
	mark.shaded=false
	mark.modulate*=1.5


## A page from Grace's sketch pad taped behind the visor. The pencil
## marks, fold and crayon are actual geometry, readable in the insert.
func _art() -> void:
	var g:=Props.new()
	g.of="paper"
	g.dusty=.06
	g.box(Vector3(.214,.136,.003),Vector3.ZERO,"fff1cd")
	g.box(Vector3(.002,.135,.001),Vector3(.03,0,.0015),"dbc8a7")
	for s:float in [-1.,1.]:
		g.box(Vector3(.043,.016,.002),Vector3(.084*s,.063,.002),"d3bb83",Vector3(0,0,s*.36))
	g.oval(Vector3(.074,.036,.0019),Vector3(.014,.014,.0008),"eebb32")
	for i in 9:
		var a:=TAU*i/9.
		var d:=Vector3(cos(a),sin(a),0.)
		var at:=Vector3(.074,.036,.0023)
		g.cone(at+d*.016,at+d*.023,.00096,"e49b25",.74,5)
	var red:="b53629"
	var green:="477445"
	var blue:="235a8c"
	# Rotor, bubble and skids.
	_pencil(g,[[-.079,.02],[-.089,.03],[-.093,.041],[-.091,.045],[-.083,.043],[-.076,.033],[-.048,.026],[-.044,.035],[-.026,.037],[-.015,.032],[-.009,.024],[-.007,.016],[-.009,.011],[-.041,.009],[-.054,.019],[-.079,.02]],blue)
	_pencil(g,[[-.031,.036],[-.033,.047]],blue)
	_pencil(g,[[-.067,.043],[-.039,.047],[-.013,.049],[.002,.053]],blue)
	_pencil(g,[[-.04,.011],[-.043,.004],[-.021,.005],[-.016,.012]],blue)
	_pencil(g,[[-.03,.035],[-.027,.022],[-.008,.02]],blue)
	_pencil(g,[[-.099,-.043],[-.035,-.04],[.009,-.043],[.059,-.04],[.086,-.041]],green)
	for x:float in [-.032,.004]:
		var r:=.009 if x<.0 else .006
		var y:=.003-r*.97
		var z:=y-r*1.5
		g.disc(Vector3(x,y-.012,.0027),r,.00086,red if x>0 else "5e3a21",Vector3(PI*.5,0,0))
		_pencil(g,[[x,y-.012-r],[x,z-.02],[x-r,-.04]],green)
		_pencil(g,[[x,z-.02],[x+r,-.04]],green)
		_pencil(g,[[x-.013,z-.011],[x,z-.014],[x+.014,z-.009]],red)
		for u:float in [-1.,1.]:
			g.oval(Vector3(x+u*r*.38,y-.010,.0025),Vector3(.0009,.0012,.001),"4a392a",Vector3.ZERO,6)
		_pencil(g,[[x-.003,y-.014],[x,y-.016],[x+.004,y-.013]],red)
	# A strawberry cake with four candles.
	g.box(Vector3(.035,.011,.001),Vector3(.06,-.028,.002),"d86362")
	_pencil(g,[[.039,-.034],[.06,-.035],[.08,-.032]],blue)
	for i in 4:
		var x:=.049+i*.007
		_pencil(g,[[x,-.024],[x-.0008,-.011]],blue)
		g.oval(Vector3(x-.0008,-.008,.0028),Vector3(.0017,.0029,.001),"df772b",Vector3.ZERO,6)
	_visor=Node3D.new()
	interior.add_child(_visor)
	var page:=g.build(_visor,Vector3(.255,1.69,.288),Vector3(-.13,PI,-.045))
	Props.ink(page,"G R A C E",Vector3(-.065,-.053,.003),"874635",.014)
	Props.ink(page,"4",Vector3(.083,-.018,.003),"b5392b",.021)
	var holder:=Props.new()
	holder.of="cloth"
	holder.box(Vector3(.313,.164,.023),Vector3.ZERO,"3f4532")
	var hmesh: MeshInstance3D = holder.build(_visor,Vector3(.265,1.69,.309),Vector3(-.13,PI,-.045))
	if Mobile.on():
		page.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hmesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _beam(from:Vector3,to:Vector3,angle:float,reach:float) -> SpotLight3D:
	var l:=SpotLight3D.new()
	l.spot_angle=angle
	l.spot_range=reach
	l.spot_attenuation=.7
	l.spot_angle_attenuation=.6
	l.shadow_enabled = not Mobile.on()
	l.light_cull_mask &= ~road.DESERT_LAYER
	l.shadow_caster_mask &= ~road.DESERT_LAYER
	l.shadow_bias=.03
	l.shadow_blur=2.2
	l.light_specular=.55
	interior.add_child(l)
	l.position=from
	l.basis=Basis.looking_at(to-from,Vector3.UP)
	return l


func _pencil(g:RefCounted,points:Array,tint:String) -> void:
	for i in range(1,points.size()):
		var a:Array=points[i-1]
		var b:Array=points[i]
		g.cone(Vector3(a[0],a[1],.0026),Vector3(b[0],b[1],.0027),.00121,tint,.84,6)


func step(now:Dictionary,dt:float) -> void:
	_visor.visible=now.get("visor",1.)>.5
	var wind:float=now.storm
	var night:=smoothstep(.20,.92,wind)
	var dim:=smoothstep(.46,.78,wind)
	var brake:float=now.get("brake",0.)
	_frame+=dt
	wheel.rotation=Vector3(-TURN,0,0)
	turn=.041*sin(_frame*2.18)+.032*sin(_frame*.79)+brake*.26
	wheel.rotate_object_local(Vector3.BACK,turn)
	var drop:float=now.get("end",1100.)
	road._ground.set_shader_parameter("road_end",drop)
	road._ground.set_shader_parameter("stubble",float(now.get("grain",0.)))
	road._ground.set_shader_parameter("drift",smoothstep(.16,.56,wind))
	var env:Environment=road.environment
	var deep:=smoothstep(.66,.95,wind)
	env.fog_density=.0013+.0016*night+(.030+.022*deep if road.misty else .085)*dim*dim
	env.ambient_light_energy=lerpf(.52,.30,night)
	env.ambient_light_color=Color("e6dfd6").lerp(Color("d49a72"),dim)
	env.fog_light_color=Color("e4ba86").lerp(Color("8d5032"),dim).lerp(Color("5e3324"),deep*.7).lerp(Color("9cc0e6"),.72*road._flash)
	env.fog_light_energy=lerpf(1.10,.56,night)+.9*road._flash
	env.tonemap_exposure=1.12
	if road.misty:
		env.volumetric_fog_density=lerpf(.0035,.012,night)+.050*dim+.022*deep
		env.volumetric_fog_albedo=Color("f2d3a8").lerp(Color("c98154"),dim)
		env.volumetric_fog_emission=Color("a9572c").lerp(Color("b9d4ff"),road._flash)
		env.volumetric_fog_emission_energy=.012*dim+.35*road._flash
		env.volumetric_fog_ambient_inject=lerpf(.3,.8,dim)
	# What the unlit distance is lost in is the very colour of the fog.
	var air:=(env.fog_light_color.srgb_to_linear()*env.fog_light_energy).linear_to_srgb()
	sky.set_shader_parameter("veil",dim)
	sky.set_shader_parameter("air",air)
	road._front.set_shader_parameter("air",air)
	road._front.set_shader_parameter("clock",_frame)
	road._glass.set_shader_parameter("air",Color("e2b684").lerp(Color("8f5232"),dim))
	road._sun.light_energy=lerpf(3.1,.35,night)
	road._sun.light_volumetric_fog_energy=1.4
	road._wall.visible=wind>.115 and wind<.72
	road._wall.position.z=lerpf(1100.,15.,smoothstep(.18,.671,wind))
	for b in road._beams:b.light_volumetric_fog_energy=.9*dim
	# Poles and dust go by between the sun and the glass; the storm eats it,
	# and what is left comes from the ring in the air.
	var passing:float=1.-.26*smoothstep(.72,.98,sin(_frame*2.4)*.5+.5)*(1.-dim)
	var alone:float=now.get("shine",.0)
	_window.light_color=Color("ffe3bd").lerp(Color("e58a50"),night).lerp(Color("c77a50"),dim).lerp(Color("9fd0ff"),clampf(alone*.32+road._flash,0.,1.))
	_window.light_energy=(lerpf(1.25,1.0,night)+.25*sin(_frame*1.7)*dim)*passing+2.6*road._flash
	_shaft.light_color=Color("ffc07a").lerp(Color("d9713a"),night)
	_shaft.light_energy=lerpf(2.6,.35,night)*passing
	_shaft.light_volumetric_fog_energy=2.2
	var rear:float=now.get("convoy",.0)
	vans.visible=rear<.994
	vans.position=Vector3(.52*sin(_frame*.37)+.07,0.,-rear*rear*356.)
	_ridge.visible=wind<.70
	for j in _ridge.get_child_count():
		var slope:MeshInstance3D=_ridge.get_child(j)
		slope.position.z=-minf(road._gone/(26.+9.*j),48.)
		slope.material_override.set_shader_parameter("veil",smoothstep(.18,.64,wind))
		slope.material_override.set_shader_parameter("air",air)
	for j in _hauls.size():
		var p:Node3D=_hauls[j]
		p.position.z=fposmod(45.*j-road._gone+12.,405.)-132.
		p.visible=p.position.z < drop
	_dust.position.z=-fposmod(road._gone,11.)
	_dust.visible=drop>120.
	gate.visible=now.get("gate",0.)>.0
	var form:float=now.get("gate",0.)
	gate.position=Vector3(27.+(1.-form)*38.,.18,92.+(1.-form)*106.)
	if gate.visible:
		for flag in _flags:flag.set_shader_parameter("beat",_frame)
		_stone.set_shader_parameter("heat",1.-form)
		_watch.rotation.y=.97-1.14*smoothstep(.65,.96,form)
		_watch.look_at_point(road.global_position+Vector3.UP*1.89)
	var lost:float=now.get("lost",.0)
	_nav.visible=lost<.5
	_hazard.visible=not _nav.visible
	for j in _practicals.size():
		var l:=_practicals[j]
		var flicker:=.045*sin(_frame*5.+j)+.024*sin(_frame*9.6)
		l.light_color=Color(["fff4dc","ffdaa8","aecffa","e4f5fc"][j]).lerp(Color(["f58652","fd8747","83cae3","a9d1e5"][j]),night)
		l.light_energy=([.30,.30,.28,.22][j]+flicker*.6)*lerpf(.9,.62,night)
	_glint.light_energy=alone*.62+road._flash*.15
	_glint.visible=_glint.light_energy>.001
	for w in _far_wheels:w.rotate_object_local(Vector3.RIGHT,(1. if absf(w.rotation.y)<1. else -1.)*now.speed*dt/.47)
	if wind>.56:
		road._car.rotation.x=-.041*brake
		road._car.position.y-=.024*brake

