extends Node3D
const Geo = preload("res://geometry.gd")
const WOOD = Color("6c3429")
const RED = Color("aa3624")
const GOLD = Color("e2a552")
const INK = Color("273140")
const TILE = Color("384958")
const RIDGE = Color("556777")
const STONE = Color("988a78")
const PLASTER = Color("e4c59b")
var g = Geo.new()
var lit = Geo.new()
var rng = RandomNumberGenerator.new()
var grid = AStarGrid2D.new()
var solids = []
var towers = [Vector3(0,0,55),Vector3(-55,0,10),Vector3(55,0,-10),Vector3(12,0,-54),Vector3(-64,0,-55),Vector3(65,0,55)]
var trader = Vector3(9,0,35)
var caches = []
var hideouts = [Vector3(-12,0,64),Vector3(81,0,-34),Vector3(-76,0,-33)]
var glow_points = []
var shelter: Node3D
var sun=DirectionalLight3D.new()
var e=Environment.new()
var hills
var night=0.
var time_offset=0.
var cycle=-1

func sunset(seconds):
	var tick=int(seconds*3.)
	if tick==cycle: return
	cycle=tick
	night=smoothstep(.14,.78,.5-.5*cos((seconds+time_offset)*TAU/420.))
	e.sky.sky_material.set_shader_parameter("night",night)
	e.fog_light_color=Color("d4a19a").lerp(Color("314768"),night)
	e.ambient_light_color=Color("94b1d9").lerp(Color("829fcf"),night)
	e.ambient_light_energy=lerpf(.61,.38,night)
	sun.light_color=Color("ffbd80").lerp(Color("93b0e5"),night)
	sun.light_energy=lerpf(1.12,.46,night)
	hills.albedo_color=Color.WHITE.lerp(Color("384b76"),night)

func environment():
	var we = WorldEnvironment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var sky_mat = ShaderMaterial.new()
	sky_mat.shader=preload("res://sky.gdshader")
	e.sky.sky_material=sky_mat
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("94b1d9")
	e.ambient_light_energy=0.61
	e.fog_enabled=true
	e.fog_mode=Environment.FOG_MODE_DEPTH
	e.fog_depth_begin=6
	e.fog_depth_end=205
	e.fog_depth_curve=0.91
	e.fog_light_color=Color("d4a19a")
	e.fog_light_energy=1.0
	e.fog_sky_affect=0.0
	we.environment=e
	add_child(we)
	add_child(sun)
	sun.light_color=Color("ffbd80")
	sun.light_energy=1.12
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=110
	sun.shadow_bias=.055
	sun.look_at(Vector3(-.34,-.45,1))

func flush():
	g.build(self)
	lit.build(self,true,"Lamplight")
	g=Geo.new()
	lit=Geo.new()

func block(p:Vector3,s:Vector3,nav:=true,holder:Node3D=null):
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	var bound=BoxShape3D.new()
	bound.size=s
	shape.shape=bound
	body.add_child(shape)
	body.position=p
	if holder: holder.add_child(body)
	else: add_child(body)
	if nav:
		var rect=Rect2(Vector2(p.x-s.x/2,p.z-s.z/2),Vector2(s.x,s.z))
		solids.append(rect)
		for x in range(ceili(rect.position.x-.4),floori(rect.end.x+.4)+1):
			for z in range(ceili(rect.position.y-.4),floori(rect.end.y+.4)+1):
				if grid.is_in_bounds(x,z): grid.set_point_solid(Vector2i(x,z))

func place(p:Vector3,a:=0.0):
	g.at(p,a)
	lit.at(p,a)

func lantern(p:Vector3,r:=.32):
	g.beam(p,p+Vector3.UP*r*2.6,.025,INK)
	for i in [-1,1]:
		var a=p+Vector3.UP*r*i*.81
		g.tube(a,a+Vector3.UP*r*i*.29,r*.65,r*.68,WOOD)
		lit.tube(a,p,r*.64,r,Color("ff6729"))
	lit.tube(p-Vector3.UP*r*.52,p+Vector3.UP*r*.52,r*.92,r*.92,Color("ffbc51"))
	g.beam(p-Vector3.UP*r,p-Vector3.UP*r*1.9,.075,RED)
	glow_points.append(g.origin+g.frame*p)

func roof_point(x:float,z:float,w:float,d:float,h:float):
	var t=maxf(absf(z)/d,maxf(0,(absf(x)-w+d)/d))
	return Vector3(x,h*pow(1-t,1.65)+h*.33*pow(absf(x)/w,5)*pow(absf(z)/d,3),z)

func roof(w:float,d:float,h:float,y:float,palace:=false):
	var offset=Vector3.UP*y
	var trim=GOLD if palace else RIDGE
	var tile=Color("bd6b26") if palace else TILE
	var ridge=maxf(.05,w-d)
	for side in [-1,1]:
		for end in [-1,1]:
			# Curved tile courses on each of four hips.
			var prev_a=Vector3(ridge*end,h,0)+offset
			var prev_b=prev_a
			for j in range(1,7):
				var f=j/6.0
				var a=roof_point((ridge+f*d)*end,f*d*side,w,d,h)+offset
				var b=roof_point(0,f*d*side,w,d,h)+offset
				var c=roof_point((ridge+f*d)*end,0,w,d,h)+offset
				if j==1: prev_b=Vector3(0,h+y,0)
				var prev_c=Vector3(prev_a.x,prev_b.y,0)
				g.quad(prev_b,prev_a,a,b,tile.lightened(j*.012))
				g.quad(prev_a,prev_c,c,a,tile.darkened(.09))
				g.beam(prev_a,a,.17,trim)
				if j==6:
					g.beam(a,b,.17,trim)
					g.beam(c,a,.17,trim)
					g.beam(a,a+Vector3(.34*end,.53,.34*side),.15,trim)
				prev_a=a
				prev_b=b
			g.beam(offset+Vector3(ridge*end,h,0),offset+Vector3((ridge+.42)*end,h+.31,0),.18,trim)
		for i in range(-int(w*2.5),int(w*2.5)+1):
			var x=i*.395
			var a=roof_point(x,.65*d*side,w,d,h)+offset
			var b=roof_point(x,d*side,w,d,h)+offset
			g.beam(a,b,.062,trim.darkened(.14))
	g.beam(Vector3(-ridge,y+h,0),Vector3(ridge,y+h,0),.24,trim)
	g.box(Vector3(0,y-.08,0),Vector3(w*2-.7,.18,d*2-.7),INK)
	g.box(Vector3(0,y-.25,0),Vector3(w*2-1.65,.22,d*2-1.65),WOOD)

func house(p:Vector3,w:float,d:float,levels:int,angle:=0.0,royal:=false):
	place(p,angle)
	var wall=[PLASTER,Color("bc8062"),Color("d4ad89"),Color("b35236")][rng.randi()%4]
	var post=RED if royal else WOOD
	var y=0.0
	var base_size=(g.frame*Vector3(w,1,d)).abs()
	for level in levels:
		var h=4.7 if royal else 3.95
		g.box(Vector3(0,y+h*.5,0),Vector3(w,h,d),RED if royal else wall)
		g.box(Vector3(0,y+.28,0),Vector3(w+.46,.56,d+.46),STONE)
		g.box(Vector3(0,y+h-.62,0),Vector3(w+.4,.27,d+.4),post)
		for sign_x in [-1,1]:
			var xx=sign_x*(w*.5+.055)
			for sign_z in [-1,1]:
				var zz=d*.24*sign_z
				g.box(Vector3(xx,y+2.1,zz),Vector3(.15,1.86,1.44),WOOD)
				lit.box(Vector3(xx+sign_x*.082,y+2.1,zz),Vector3(.02,1.64,1.29),Color("ea9446"))
				for n in [-1,0,1]:
					g.box(Vector3(xx+sign_x*.11,y+2.1,zz+n*.32),Vector3(.052,1.7,.061),post)
					g.box(Vector3(xx+sign_x*.11,y+2.1+n*.52,zz),Vector3(.052,.068,1.36),post)
		var bays=5 if w>12 else 3
		for side in [-1,1]:
			var z=side*(d*.5+.08)
			for i in range(bays+1):
				var x=w*(float(i)/bays-.5)
				g.box(Vector3(x,y+h*.5,z),Vector3(.23,h,.25),post)
				g.box(Vector3(x,y+h-.6,z),Vector3(.56,.14,.52),GOLD)
				if i==bays: break
				var cx=x+w*.5/bays
				if i==bays/2 and level==0:
					g.box(Vector3(cx,y+1.46,z),Vector3(2.21,2.91,.2),INK)
					for j in [-1,1]:
						g.box(Vector3(cx+j*.52,y+1.43,z+side*.12),Vector3(.99,2.72,.06),post)
						g.box(Vector3(cx+j*.18,y+1.38,z+side*.18),Vector3(.1,.24,.09),GOLD)
				else:
					var q=minf(w/bays-.5,2.55)
					g.box(Vector3(cx,y+2.03,z),Vector3(q,1.8,.15),WOOD)
					lit.box(Vector3(cx,y+2.03,z+side*.085),Vector3(q-.22,1.58,.02),Color("ffb451") if rng.randf()>.37 else Color("685050"))
					for j in [-1,0,1]:
						g.box(Vector3(cx+j*q*.22,y+2.03,z+side*.12),Vector3(.065,1.6,.055),WOOD)
						g.box(Vector3(cx,y+2.03+j*.55,z+side*.12),Vector3(q,.066,.055),WOOD)
			if level==0:
				for sx in [-1,1]: lantern(Vector3(sx*1.63,y+h-1.4,z+.82*side),.37)
			for j in [-1,0,1]:
				g.box(Vector3(w*.5*side,y+h*.5,j*d*.365),Vector3(.19,h,.2),post)
		y+=h
		roof(w*.5+1.42,d*.5+1.29,2.9 if royal else 2.0,y,royal)
		w*=.86
		d*=.86
		y+=.96
	block(p+Vector3.UP*(y*.5),Vector3(base_size.x+.22,y,base_size.z+.22))

func gate(p:Vector3,royal:bool):
	place(p)
	for side in [-1,1]:
		for x in [5.0,9.2]:
			var q=Vector3(side*x,0,0)
			g.tube(q,q+Vector3.UP*8,.42,.37,RED,10)
			g.box(q+Vector3.UP*.48,Vector3(1.1,.96,1.1),STONE)
			block(p+q+Vector3.UP*4,Vector3(.87,8,.87))
			for h in [1.1,5.1,6.7]: g.tube(q+Vector3.UP*h,q+Vector3.UP*(h+.19),.45,.45,GOLD)
		for h in [4.4,5.5]:
			g.box(Vector3(side*7.1,h,0),Vector3(5,.34,.54),RED)
		for z in [-1,1]:
			lantern(Vector3(side*3.72,4.75,z*.49),.55)
			g.box(Vector3(side*7,3.5,z*.42),Vector3(1.52,3.7,.07),RED)
			g.box(Vector3(side*7,3.6,z*.49),Vector3(.85,.85,.06),GOLD,Basis(Vector3.BACK,PI/4))
			g.box(Vector3(side*7,3.6,z*.54),Vector3(.54,.54,.06),RED,Basis(Vector3.BACK,PI/4))
		place(p+Vector3(side*8,0,0))
		roof(3.6,2.28,1.48,6,royal)
		place(p)
	g.box(Vector3(0,6.9,0),Vector3(12.6,1.66,.64),RED)
	g.box(Vector3(0,6.9,0),Vector3(4.8,1.52,.9),GOLD)
	g.box(Vector3(0,6.9,0),Vector3(4.58,1.34,1),INK)
	for x in [-1,0,1]:
		g.box(Vector3(x*1.13,6.9,0),Vector3(.57,.57,1.1),GOLD,Basis(Vector3.BACK,.785))
	roof(7.6,3.5,2.7,8,royal)
	block(p+Vector3.UP*7.48,Vector3(13,3,2),false)

func tree(p:Vector3,scale:float):
	place(p,rng.randf()*TAU)
	var leaf=[Color("ca4022"),Color("da6725"),Color("e29939"),Color("24585a"),Color("546431")][rng.randi()%5]
	var fork=Vector3(.21,2.6,0)*scale
	g.tube(Vector3.ZERO,fork,.27*scale,.16*scale,Color("483536"),6)
	for i in 8:
		var a=i*2.4
		var tip=Vector3(cos(a)*rng.randf_range(.75,2.24),3.4+i*.32,sin(a)*1.76)*scale
		g.tube(fork,tip,.14*scale,.05,Color("513532"),5)
		for j in 3:
			var q=tip+Vector3(rng.randf_range(-.96,.96),rng.randf_range(-.26,.67),rng.randf_range(-.82,.83))*scale
			var r=scale*rng.randf_range(.83,1.68)
			var shade=leaf.lightened(rng.randf_range(-.19,.18))
			g.tube(q-Vector3.UP*r*.42,q,r*.26,r,shade.darkened(.12),6)
			g.tube(q,q+Vector3.UP*r*.6,r,r*.29,shade,6)
			for k in 4:
				var l=q+Vector3(sin(k*1.57)*r,r*.13,cos(k*1.57)*r)
				g.tube(l-Vector3.UP*r*.21,l+Vector3.UP*r*.14,r*.24,r*.49,shade.lightened(k*.031),5)
				g.tube(l+Vector3.UP*r*.14,l+Vector3.UP*r*.43,r*.49,r*.11,shade,5)
	block(p+Vector3.UP*1.6,Vector3(.5,3.2,.5))

func lookout(p:Vector3):
	place(p)
	for x in [-1,1]:
		for z in [-1,1]:
			var pos=Vector3(x*2.84,0,z*2.84)
			g.box(pos+Vector3.UP*4.6,Vector3(.36,9.2,.36),WOOD)
			g.box(pos+Vector3.UP*.4,Vector3(.7,.8,.7),STONE)
			block(p+pos+Vector3.UP*4,Vector3(.43,8,.43))
			g.beam(pos+Vector3.UP*1,Vector3(-pos.x,7.65,pos.z),.2,WOOD)
			g.beam(pos+Vector3.UP*1,Vector3(pos.x,7.65,-pos.z),.2,WOOD)
		g.box(Vector3(x*3,8.85,0),Vector3(.19,.18,6.32),RED)
		g.box(Vector3(x*3,8.43,0),Vector3(.12,.1,6.32),WOOD)
		for j in range(-4,5): g.box(Vector3(x*3,8.42,j*.64),Vector3(.09,.84,.09),WOOD)
		lantern(Vector3(3.19*x,7.04,-2.94),.47)
		g.box(Vector3(.48*x,4.05,2.95),Vector3(.11,8.1,.14),GOLD)
	for j in 20:
		g.box(Vector3(0,7.905,(j-9.5)*.33),Vector3(6.59,.19,.32),WOOD.lightened(rng.randf()*.12))
		g.box(Vector3(0,.21+j*.4,2.96),Vector3(1,.09,.09),GOLD)
	block(p+Vector3.UP*7.82,Vector3(6.6,.36,6.6),false)

func stall(p:Vector3,a:float):
	place(p,a)
	for side in [-1,1]:
		g.box(Vector3(side*1.92,1.35,0),Vector3(.13,2.7,.13),WOOD)
		lantern(Vector3(side*1.86,1.95,1.04),.23)
	for j in 9:
		var c=RED if j%2==0 else Color("edb364")
		g.box(Vector3((j-4)*.51,2.74,0),Vector3(.51,.085,2.86),c,Basis(Vector3.RIGHT,.17))
		g.box(Vector3((j-4)*.51,2.32,1.38),Vector3(.51,.4,.075),c)
	g.box(Vector3(0,.49,0),Vector3(4,.98,1.47),WOOD)
	g.box(Vector3(0,1,0),Vector3(4.2,.13,1.61),PLASTER)
	for i in 3:
		for j in 12:
			var q=Vector3((i-1)*1.24+(j%4-1.5)*.252,1.08,(j/4-1)*.29)
			g.tube(q,q+Vector3.UP*.21,.13,.089,[RED,GOLD,Color("6f9045")][i],6)
	block(p+Vector3.UP*.56,(g.frame*Vector3(4.1,1.12,1.54)).abs())

func camp(index:int,level:int):
	if shelter: shelter.queue_free()
	shelter=Node3D.new()
	add_child(shelter)
	var pos=hideouts[index]
	place(pos)
	g.box(Vector3(0,.58,0),Vector3(2.4,.18,1.2),WOOD)
	for side in [-1,1]:
		g.box(Vector3(side,.27,0),Vector3(.2,.54,1),INK)
		g.box(Vector3(side*3,1.67,-1),Vector3(.25,3.34,.25),WOOD)
		lantern(Vector3(side*2.56,2.34,.7))
		g.box(Vector3(side*1.58,3.53,-1),Vector3(3.44,.18,5),Color("52614e"),Basis(Vector3.BACK,-side*.29))
	g.box(Vector3(0,1.42,-3.1),Vector3(6.15,2.84,.27),WOOD)
	block(pos+Vector3(0,1.42,-3.1),Vector3(6.15,2.84,.27),true,shelter)
	if level>=2:
		for side in [-1,1]:
			var q=Vector3(side*3,1.55,-1)
			g.box(q,Vector3(.48,3.1,4.8),INK)
			block(pos+q,Vector3(.48,3.1,4.8),true,shelter)
			for j in 5:
				g.box(Vector3(1.7*side,.18+j*.37,1.1),Vector3(1.31,.33,.68),STONE)
		g.box(Vector3(0,3.3,-1),Vector3(7,.7,5.7),TILE)
		block(pos+Vector3(0,3.3,-1),Vector3(7,.7,5.7),false,shelter)
	g.build(shelter)
	lit.build(shelter,true)
	g=Geo.new()
	lit=Geo.new()

func landscape():
	var mountains=Geo.new()
	for j in 3:
		var radius=320-64*j
		var last=Vector3.ZERO
		for i in 181:
			var a=i*TAU/180
			var y=(.145+.04*cos(a*17+j*3)+.043*sin(a*8-j*3)+.013*sin(a*37)-j*.028)*radius
			var summit=Vector3(cos(a)*radius,y,sin(a)*radius)
			if i>0:
				mountains.quad(last,summit,summit-Vector3.UP*112,last-Vector3.UP*112,[Color("df9982"),Color("bb7d78"),Color("846577")][j])
			if j==2 and i in [13,40,84,124,154,167]:
				var ink=Color("846577")
				mountains.box(summit+Vector3.UP*6,Vector3(5,24,5),ink)
				for k in 5:
					var tip=summit+Vector3.UP*(18.-k*4.)
					mountains.tube(tip,tip+Vector3.UP*3,5.5+k*.45,1.,ink)
				mountains.tube(summit+Vector3.UP*20,summit+Vector3.UP*27,.8,0.,ink)
			last=summit
	var m=mountains.build(self,true,"Distant hills")
	hills=m.mesh.surface_get_material(0)
	hills.disable_fog=true
	g.box(Vector3(0,-.12,0),Vector3(267,.2,267),Color("908069"))
	block(Vector3(0,-.52,0),Vector3(267,1,267),false)
	for i in range(-3,4):
		for angle in [0,PI*.5]:
			place(Vector3.ZERO,angle)
			var x=i*32.0
			g.box(Vector3(x,-.04,0),Vector3(10,.06,212),Color("b29e87"))
			for side in [-1,1]:
				g.box(Vector3(x+side*4.95,.015,0),Vector3(.32,.07,212),STONE)
			for j in range(-52,53):
				for k in range(-1,2):
					var q=Vector3(x+k*2.95,-.026,j*2+(k%2)*.74)
					g.box(q,Vector3(2.925,.05,1.97),STONE.lightened(rng.randf_range(.04,.28)))
	place(Vector3.ZERO)
	for i in 3800:
		var p=Vector3(rng.randf_range(-104,104),.021,rng.randf_range(-104,104))
		g.box(p,Vector3(rng.randf_range(.05,.29),.012,.105),[GOLD,RED,WOOD][i%3],Basis(Vector3.UP,rng.randf()*6))
	flush()

func generate():
	rng.seed=1820
	grid.region=Rect2i(-105,-105,211,211)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	environment()
	landscape()
	for i in 4:
		var a=i*PI/2.0
		place(Vector3.ZERO,a)
		g.box(Vector3(0,3.5,108),Vector3(220,7,4),TILE)
		g.box(Vector3(0,6.8,108),Vector3(220,.45,4.65),STONE)
		block(g.frame*Vector3(0,3.5,108),(g.frame*Vector3(220,7,4)).abs())
		for j in range(-43,44): g.box(Vector3(j*2.5,7.54,108),Vector3(1.53,1.2,3),TILE)
		for j in range(-3,4):
			var q=Basis(Vector3.UP,a)*Vector3(j*32,7,108)
			place(q,a)
			g.box(Vector3(0,2,0),Vector3(8,4,6),RED)
			roof(5.6,4.1,2.45,4)
	flush()
	for x in range(-80,81,32):
		for z in range(-80,81,32):
			if abs(x)==16 and (z==-80 or z==16 or z==48): continue
			if abs(x)==48 and abs(z)==16: continue
			for s in [-1,1]:
				var p=Vector3(x,0,z+s*5.85)
				if towers.any(func(q): return p.distance_to(q)<11): continue
				house(p,rng.randf_range(13,17.5),8.1,1 if rng.randf()<.54 else 2,PI if s<0 else 0.0)
		flush()
	house(Vector3(0,0,-84),24,14,4,0,true)
	for s in [-1,1]:
		house(Vector3(18*s,0,-81),8,7,2,0,true)
		house(Vector3(50*s,0,0),13,11,5 if s<0 else 3,-s*PI*.5,s<0)
		house(Vector3(17*s,0,15),11,9,2,-s*PI*.5)
		house(Vector3(18*s,0,48),12,8,1,-s*PI*.5)
		for z in [23,35,41]: stall(Vector3(9*s,0,z),-PI*.5*s)
		for z in [-64,-32,0,32,64]:
			for x in [-64,-32,0,32,64]:
				var p=Vector3(x+s*6,0,z+6)
				tree(p,rng.randf_range(.74,1.35))
	for p in towers: lookout(p)
	flush()
	gate(Vector3(0,0,4),false)
	gate(Vector3(0,0,-61),true)
	for s in [-1,1]:
		gate(Vector3(s*65,0,-33),false)
		for z in range(-50,55,16):
			var p=Vector3(5.65*s,0,z)
			place(p)
			g.box(Vector3(0,2,0),Vector3(.16,4,.16),WOOD)
			g.box(Vector3(0,4,0),Vector3(1.86,.16,.19),WOOD)
			lantern(Vector3(-s*.72,3.19,0),.42)
	for z in [18,30,46]:
		place(Vector3(0,0,z))
		for j in range(-6,7):
			var a=Vector3(j*1.55,5.1+j*j*.049,0)
			var b=Vector3((j+1)*1.55,5.1+(j+1)*(j+1)*.049,0)
			g.beam(a,b,.038,INK)
			lantern(a-Vector3.UP*.51,.28)
	for p in hideouts:
		place(p)
		g.box(Vector3(0,.23,0),Vector3(2.4,.46,1.2),WOOD)
		g.box(Vector3(0,.47,0),Vector3(2.5,.07,1.24),GOLD)
		g.box(Vector3(1,1.25,0),Vector3(.09,2.5,.09),INK)
		g.box(Vector3(.54,1.99,0),Vector3(.85,.89,.07),Color("36897a"))
	flush()
	for i in 64:
		var p=Vector3(rng.randi_range(-3,3)*32+rng.randf_range(-4,4),0,rng.randi_range(-98,98))
		if i<4: p=[Vector3(3,0,52),Vector3(-6,0,58),Vector3(-9,0,62),Vector3(6,0,43)][i]
		if i==4: p=Vector3(1.6,8,54)
		place(p)
		g.box(Vector3(0,.32,0),Vector3(.87,.64,.72),Color("a57244"))
		for s in [-1,1]: g.box(Vector3(.27*s,.32,0),Vector3(.082,.69,.75),INK)
		lit.box(Vector3(0,.39,0),Vector3(.19,.18,.77),GOLD)
		var mesh=g.build(self)
		var detail=lit.build(self,true)
		caches.append({"pos":p,"mesh":mesh,"detail":detail,"until":0.0})
		g=Geo.new()
		lit=Geo.new()
	halos()

func halos():
	var mesh=QuadMesh.new()
	mesh.size=Vector2(2.65,2.65)
	var m=ShaderMaterial.new()
	m.shader=preload("res://glow.gdshader")
	mesh.material=m
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.instance_count=glow_points.size()
	for i in glow_points.size(): batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,glow_points[i]))
	var node=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
